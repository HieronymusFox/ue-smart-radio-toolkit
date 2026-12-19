// restore.rs - radiolink's Restore: puts a full backup back on the radio it was taken from, while the radio runs. The parts are the firmware (the kernel and system volumes), the settings (/mnt/storage) and the apps (/mnt/sbdata); all three by default, each may be left out. A firmware volume that differs is written to a new volume, read back and switched in by one rename, one volume at a time; the backup firmware, the boot loader and volumes the backup does not have are never touched. What the radio has in the two stores is first copied to this PC. Then the radio restarts and is compared with the backup.
use crate::apps::{Radio, SshRadio};
use crate::backup::{md5_of, read_item, sum_command, text, verify, volume_command, Item, READ_SECONDS};
use crate::{close, Identity, LinkError};
use std::collections::{BTreeMap, BTreeSet};
use std::net::Ipv4Addr;
use std::path::Path;
use std::sync::atomic::AtomicU64;
use std::sync::Arc;

/// The usable bytes of one flash block, as UBI counts them on these radios.
pub const LEB: u64 = 129024;
const UBI: &str = "/usr/sbin";
/// The firmware volumes Restore puts back, in this order (the kernel is not in use while the radio runs, the system is).
const FIRMWARE: [&str; 2] = ["kernel", "cramfs"];
/// The two stores: the part, where it is mounted, its tar file in the backup.
const STORES: [(&str, &str, &str); 2] = [("settings", "/mnt/storage", "files/storage.tar"), ("apps", "/mnt/sbdata", "files/sbdata.tar")];

/// Where a store's files are read and written: the settings in the writable layer itself, mounted a second
/// time (backup::STORE_DIR), because inside the radio's union the path /mnt/storage is the union's view and a file put
/// there lands in a folder within the layer, not where the radio reads it; the apps volume is a
/// mount of its own.
fn access(mount: &str) -> &str {
    if mount == "/mnt/storage" { crate::backup::STORE_DIR } else { mount }
}

/// Opens the writable layer at backup::STORE_DIR when the settings are part of the work.
async fn open_store<R: Radio>(radio: &mut R, parts: Parts) -> Result<(), String> {
    if parts.settings {
        let (ok, _) = run(radio, &crate::backup::open_store_command(), None, 60).await?;
        if !ok {
            return Err("the radio's settings store could not be opened".to_string());
        }
    }
    Ok(())
}

/// Which parts are put back.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Parts {
    pub firmware: bool,
    pub settings: bool,
    pub apps: bool,
}

impl Parts {
    pub const ALL: Parts = Parts { firmware: true, settings: true, apps: true };

    fn wants(&self, store: &str) -> bool {
        if store == "settings" { self.settings } else { self.apps }
    }
}

/// One read-only command: the start line, the free blocks, the volumes, the stores mounted, the firmware.
const STATE: &str = "echo \"cmdline=`cat /proc/cmdline`\"; echo \"avail=`cat /sys/class/ubi/ubi0/avail_eraseblocks`\"; for d in /sys/class/ubi/ubi0_*; do [ -f $d/name ] && echo \"vol ${d##*ubi0_} `cat $d/name` `cat $d/data_bytes`\"; done; for m in /mnt/storage /mnt/sbdata; do grep -q \" $m \" /proc/mounts && echo \"mounted $m\"; done; echo \"firmware=`head -n 1 /etc/squeezeos.version 2>/dev/null`\"";

#[derive(Debug, Default)]
struct State {
    cmdline: String,
    avail: u64,
    /// name -> (volume number, bytes)
    vols: BTreeMap<String, (String, u64)>,
    mounted: Vec<String>,
    firmware: String,
}

fn parse_state(out: &str) -> State {
    let mut s = State::default();
    for l in out.lines() {
        if let Some(v) = l.strip_prefix("cmdline=") {
            s.cmdline = v.to_string();
        } else if let Some(v) = l.strip_prefix("avail=") {
            s.avail = v.trim().parse().unwrap_or(0);
        } else if let Some(v) = l.strip_prefix("firmware=") {
            s.firmware = v.trim().to_string();
        } else if let Some(m) = l.strip_prefix("mounted ") {
            s.mounted.push(m.to_string());
        } else if let Some(v) = l.strip_prefix("vol ") {
            let p: Vec<&str> = v.split_whitespace().collect();
            if p.len() == 3 {
                s.vols.insert(p[1].to_string(), (p[0].to_string(), p[2].parse().unwrap_or(0)));
            }
        }
    }
    s
}

fn quote(s: &str) -> String {
    format!("'{}'", s.replace('\'', "'\\''"))
}

fn mkvol_command(name: &str, bytes: u64) -> String {
    format!("{UBI}/ubimkvol /dev/ubi0 -N {name} -s {bytes}")
}

/// Writes standard input into volume `n` through a device node made in the RAM disk (a new volume has no /dev entry).
fn write_command(n: &str, bytes: usize) -> String {
    format!("read mm < /sys/class/ubi/ubi0_{n}/dev; rm -f /tmp/.tk_rv; mknod /tmp/.tk_rv c ${{mm%%:*}} ${{mm##*:}} && {UBI}/ubiupdatevol /tmp/.tk_rv -s {bytes} -; r=$?; rm -f /tmp/.tk_rv; [ $r = 0 ]")
}

fn rename_command(pairs: &[(&str, &str)]) -> String {
    let p: Vec<String> = pairs.iter().map(|(a, b)| format!("{a} {b}")).collect();
    format!("{UBI}/ubirename /dev/ubi0 {}", p.join(" "))
}

fn rmvol_command(name: &str) -> String {
    format!("{UBI}/ubirmvol /dev/ubi0 -N {name}")
}

fn list_command(mount: &str) -> String {
    format!("cd {mount} && find . ! -type d")
}

fn sums_command(mount: &str) -> String {
    format!("cd {mount} && find . -type f | while read f; do md5sum \"$f\"; done")
}

fn rm_command(mount: &str, paths: &[String]) -> String {
    let q: Vec<String> = paths.iter().map(|p| quote(&format!("./{p}"))).collect();
    format!("cd {mount} && rm -f -- {}", q.join(" "))
}

fn untar_command(mount: &str) -> String {
    format!("tar xf - -C {mount} && sync")
}

fn tar_command(mount: &str) -> String {
    format!("tar cf - -C {mount} . 2>/dev/null")
}

type Lost = fn(LinkError) -> String;
const LOST: Lost = |e| format!("the connection to the radio was lost ({e}). Press Restore again: it goes on from where it stopped");

async fn run<R: Radio>(radio: &mut R, command: &str, input: Option<&[u8]>, seconds: u64) -> Result<(bool, String), String> {
    let (code, out) = radio.exec(command, input, seconds, &|_| false).await.map_err(LOST)?;
    Ok((code == Some(0), String::from_utf8_lossy(&out).to_string()))
}

async fn state<R: Radio>(radio: &mut R) -> Result<State, String> {
    let (ok, out) = run(radio, STATE, None, 60).await?;
    if !ok && !out.contains("avail=") {
        return Err("the radio's flash could not be read".to_string());
    }
    Ok(parse_state(&out))
}

/// The md5 the radio takes of volume `n`, read whole.
async fn volume_md5<R: Radio>(radio: &mut R, n: &str) -> Result<String, String> {
    let (_, out) = run(radio, &sum_command(&volume_command(n)), None, READ_SECONDS).await?;
    text(out.as_bytes()).lines().last().and_then(|l| l.strip_prefix("md5=")).map(str::to_string).ok_or_else(|| format!("the radio could not read its volume {n}"))
}

/// Removes what an interrupted Restore left (an unfinished new volume) and the volumes it set aside; a set-aside system
/// volume still in use stays until the radio has restarted.
async fn tidy<R: Radio>(radio: &mut R) -> Result<(), String> {
    let s = state(radio).await?;
    for name in FIRMWARE {
        for leftover in [format!("{name}_rst"), format!("{name}_was")] {
            if s.vols.contains_key(&leftover) {
                run(radio, &rmvol_command(&leftover), None, 120).await?;
            }
        }
    }
    Ok(())
}

/// The files of one store as the radio has them: path -> md5.
async fn radio_sums<R: Radio>(radio: &mut R, mount: &str) -> Result<BTreeMap<String, String>, String> {
    let (_, out) = run(radio, &sums_command(mount), None, 600).await?;
    Ok(out.lines().filter_map(|l| l.split_once("  ")).map(|(m, p)| (p.trim_start_matches("./").to_string(), m.to_string())).collect())
}

/// The backup's list: file -> (bytes, md5).
fn table(backup: &Path) -> Result<BTreeMap<String, (u64, String)>, String> {
    let t = std::fs::read_to_string(backup.join("BACKUP.tsv")).map_err(|_| "this backup has no list (BACKUP.tsv)".to_string())?;
    Ok(t.lines().skip(1).filter_map(|l| {
        let p: Vec<&str> = l.split('\t').collect();
        Some((p.first()?.to_string(), (p.get(1)?.parse().ok()?, p.get(2)?.to_string())))
    }).collect())
}

/// Puts the backup in `backup` back on the radio. `hardware` is the radio's hardware address; `pc` is the folder
/// where what the radio has now is kept (it is made here). Returns what was done, in plain words.
pub async fn restore_on<R: Radio>(radio: &mut R, backup: &Path, hardware: &str, parts: Parts, pc: &Path, step: &dyn Fn(&str, f32)) -> Result<String, String> {
    if !(parts.firmware || parts.settings || parts.apps) {
        return Err("nothing was chosen to put back".to_string());
    }
    // 1. the backup: whole, of this radio
    step("Checking the backup on this PC.", 0.01);
    verify(backup).map_err(|why| format!("{why}. Nothing was changed"))?;
    let summary = crate::backup::summary(backup).ok_or("this backup cannot be read. Nothing was changed")?;
    if summary.hardware_address.is_empty() || !summary.hardware_address.eq_ignore_ascii_case(hardware) {
        return Err(format!("this backup is of another radio ({}). A backup goes back only on the radio it was taken from. Nothing was changed", summary.hardware_address));
    }
    let files = table(backup)?;
    // "flash/vol_0_kernel.bin" is the kernel's (not "vol_6_kernel_prev.bin")
    let vol_file = |name: &str| files.keys().find(|f| f.strip_prefix("flash/vol_").and_then(|r| r.strip_suffix(".bin")).and_then(|r| r.split_once('_')).is_some_and(|(_, n)| n == name)).cloned();

    // 2. the radio: not in the middle of an update; firmware to fit the settings and apps
    step("Looking at the radio.", 0.03);
    let s = state(radio).await?;
    if s.vols.contains_key("kernel_upg") || s.vols.contains_key("cramfs_upg") {
        return Err("a firmware update is under way on the radio. Let it finish first. Nothing was changed".to_string());
    }
    if !parts.firmware && s.firmware != summary.firmware {
        return Err(format!("the radio has firmware {} and the backup was made on {}. Put the firmware back too, or the settings and apps may not fit it. Nothing was changed", s.firmware, summary.firmware));
    }
    for (part, mount, _) in STORES {
        if parts.wants(part) && !s.mounted.iter().any(|m| m == mount) {
            return Err(format!("the radio's {part} store is not there. Nothing was changed"));
        }
    }
    tidy(radio).await?;
    let s = state(radio).await?;

    // 3. which firmware volumes differ, and room for each
    let mut firmware: Vec<(String, String, u64, String)> = Vec::new(); // name, backup file, bytes, md5
    if parts.firmware {
        for name in FIRMWARE {
            let file = vol_file(name).ok_or(format!("this backup has no {name} volume. Nothing was changed"))?;
            let (bytes, md5) = files[&file].clone();
            let (n, _) = s.vols.get(name).cloned().ok_or(format!("the radio has no volume named {name}. Nothing was changed"))?;
            step(&format!("Comparing the radio's {} with the backup.", if name == "kernel" { "kernel" } else { "system" }), 0.05);
            if volume_md5(radio, &n).await? == md5 {
                continue;
            }
            let need = bytes.div_ceil(LEB);
            if need > s.avail {
                return Err(format!("the radio's flash has room for {} blocks, and its {} needs {} to be written beside the one it runs. Nothing was changed", s.avail, if name == "kernel" { "kernel" } else { "system" }, need));
            }
            firmware.push((name.to_string(), file, bytes, md5));
        }
    }

    // 4. what the radio has now in the stores, to this PC
    std::fs::create_dir_all(pc).map_err(|e| format!("the copy of the radio could not be written on this PC ({e}). Nothing was changed"))?;
    open_store(radio, parts).await.map_err(|why| format!("{why}. Nothing was changed"))?;
    for (part, mount, file) in STORES {
        if parts.wants(part) {
            step(&format!("Copying the radio's {part} to this PC first."), 0.10);
            let item = Item { file: file.to_string(), command: tar_command(access(mount)), bytes: None };
            let (bytes, _, _) = read_item(radio, &item, step, &|| false, &|_| false, &|_| false, &|_, _, _| String::new(), &Arc::new(AtomicU64::new(0)), &Arc::new(AtomicU64::new(0)), &Arc::new(AtomicU64::new(0)), 1, 1).await.map_err(|why| format!("{why}. Nothing was changed"))?;
            std::fs::write(pc.join(file.rsplit('/').next().unwrap_or(file)), bytes).map_err(|e| format!("the copy of the radio could not be written on this PC ({e}). Nothing was changed"))?;
        }
    }

    // 5. the firmware volumes, one at a time
    let mut said = Vec::new();
    for (name, file, bytes, md5) in &firmware {
        let words = if name == "kernel" { "kernel" } else { "system" };
        step(&format!("Writing the {words} to the radio's flash."), if name == "kernel" { 0.25 } else { 0.35 });
        let data = std::fs::read(backup.join(file.replace('/', std::path::MAIN_SEPARATOR_STR))).map_err(|e| format!("{file} could not be read on this PC ({e})"))?;
        let new = format!("{name}_rst");
        let (ok, _) = run(radio, &mkvol_command(&new, *bytes), None, 120).await?;
        let n = state(radio).await?.vols.get(&new).map(|v| v.0.clone());
        let Some(n) = n.filter(|_| ok) else { return Err(format!("the radio could not make a new volume for its {words}. The {words} it has is untouched")) };
        let (ok, _) = run(radio, &write_command(&n, data.len()), Some(&data), READ_SECONDS).await?;
        if !ok || volume_md5(radio, &n).await? != *md5 {
            run(radio, &rmvol_command(&new), None, 120).await?;
            return Err(format!("the {words} did not read back from the radio's flash as written (the new volume is removed). The {words} it has is untouched"));
        }
        let was = format!("{name}_was");
        let (ok, _) = run(radio, &rename_command(&[(name, &was), (&new, name)]), None, 120).await?;
        if !ok || state(radio).await?.vols.get(name.as_str()).map(|v| v.0.as_str()) != Some(n.as_str()) {
            return Err(format!("the switch to the {words} from the backup did not happen. Press Restore again"));
        }
        // the kernel set aside is not in use; the system set aside is, until the restart
        if name == "kernel" {
            run(radio, &rmvol_command(&was), None, 120).await?;
        }
        said.push(words);
    }

    // 6. the stores: files the backup does not have are removed (they are in the copy on this PC), then the backup's put
    let mut removed = 0;
    open_store(radio, parts).await?;
    for (part, mount, file) in STORES {
        if !parts.wants(part) {
            continue;
        }
        let mount = access(mount);
        step(&format!("Putting back the {part}."), if part == "settings" { 0.55 } else { 0.65 });
        let tar = std::fs::read(backup.join(file.replace('/', std::path::MAIN_SEPARATOR_STR))).map_err(|e| format!("{file} could not be read on this PC ({e})"))?;
        let entries = crate::tar::read(&tar).map_err(|why| format!("{file} in the backup cannot be read: {why}"))?;
        let keep: BTreeSet<String> = entries.iter().filter(|e| e.kind != crate::tar::Kind::Dir).map(|e| e.path.clone()).collect();
        let (_, out) = run(radio, &list_command(mount), None, 300).await?;
        let extra: Vec<String> = out.lines().map(|l| l.trim_start_matches("./").to_string()).filter(|p| !p.is_empty() && !keep.contains(p)).collect();
        for chunk in extra.chunks(40) {
            run(radio, &rm_command(mount, chunk), None, 120).await?;
        }
        removed += extra.len();
        let (ok, _) = run(radio, &untar_command(mount), Some(&tar), 900).await?;
        if !ok {
            return Err(format!("the radio could not unpack its {part} from the backup. Press Restore again"));
        }
        said.push(part);
    }

    // 7. restart, the system set aside removed, then compared with the backup
    step("The radio is restarting.", 0.85);
    radio.restart(step).await.map_err(|e| format!("the radio did not come back after its restart ({e}). Everything was put back before the restart; search again"))?;
    tidy(radio).await?;
    step("Comparing the radio with the backup.", 0.97);
    let s = state(radio).await?;
    let mut differ = Vec::new();
    for (name, _, _, md5) in &firmware {
        if let Some((n, _)) = s.vols.get(name) {
            if volume_md5(radio, &n.clone()).await? != *md5 {
                differ.push(format!("the {}", if name == "kernel" { "kernel" } else { "system" }));
            }
        }
    }
    let mut changed_since = 0;
    // (the restart let go of the second mount: opened again for the comparison, then let go of)
    open_store(radio, parts).await?;
    for (part, mount, file) in STORES {
        if !parts.wants(part) {
            continue;
        }
        let tar = std::fs::read(backup.join(file.replace('/', std::path::MAIN_SEPARATOR_STR))).unwrap_or_default();
        let want: BTreeMap<String, String> = crate::tar::read(&tar).unwrap_or_default().into_iter().filter(|e| e.kind == crate::tar::Kind::File).map(|e| (e.path, md5_of(&e.data))).collect();
        let have = radio_sums(radio, access(mount)).await?;
        changed_since += want.iter().filter(|(p, m)| have.get(*p) != Some(*m)).count();
    }
    let _ = run(radio, &crate::backup::close_store_command(), None, 30).await;
    if !differ.is_empty() {
        return Err(format!("after the restart {} differs from the backup", differ.join(" and ")));
    }
    let firmware_words = if parts.firmware && firmware.is_empty() { " The firmware was already the backup's." } else { "" };
    let what = if said.is_empty() { "Nothing needed changing".to_string() } else { format!("Put back: {}", said.join(", ")) };
    let extra = if removed > 0 { format!(" {} file{} the backup did not have {} removed.", removed, if removed == 1 { "" } else { "s" }, if removed == 1 { "was" } else { "were" }) } else { String::new() };
    let since = if changed_since > 0 { format!(" {} file{} changed again as the radio started.", changed_since, if changed_since == 1 { "" } else { "s" }) } else { String::new() };
    Ok(format!("{what}.{firmware_words}{extra}{since} What the radio had before is kept in {}.", pc.display()))
}

/// Restores the backup in `backup` on the radio at `address` (the radio read before: `expected`), keeping what the
/// radio has now in `pc`. Also returns the radio read afterward. Blocks for several minutes; call it from a background thread.
pub fn restore(address: Ipv4Addr, password: &str, expected: &Identity, backup: &Path, parts: Parts, pc: &Path, step: &dyn Fn(&str, f32)) -> Result<(String, Option<Identity>), String> {
    let runtime = tokio::runtime::Builder::new_current_thread().enable_all().build().map_err(|e| e.to_string())?;
    runtime.block_on(async {
        let mut radio = SshRadio { address, password: password.to_string(), expected: expected.clone(), session: None };
        radio.reconnect().await.map_err(|e| format!("{e}. Nothing was changed"))?;
        let result = restore_on(&mut radio, backup, &expected.hardware_address, parts, pc, step).await;
        let mut after = None;
        if let Some(s) = radio.session.take() {
            after = crate::read_identity(&s).await.ok();
            close(s).await;
        }
        result.map(|r| (r, after))
    })
}

#[cfg(test)]
mod tests;
