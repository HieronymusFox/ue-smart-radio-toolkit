// backup.rs - radiolink's part for the full backup of a radio: the boot loader, the whole UBI area, every UBI volume and the two writable stores as tar files are read to the PC with commands that only read; each item's md5 on the PC is compared with one the radio takes of the same read, and an item that never agrees stops the backup. The folder is written as "<when>.partial" and renamed when everything agreed. Nothing is written on the radio.
use crate::apps::{Radio, SshRadio};
use crate::{close, Identity};
use std::net::Ipv4Addr;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Arc, Mutex};
use std::time::Instant;

/// How long one read may take (the UBI area is 133 MB at about 0.6 MB/s).
pub(crate) const READ_SECONDS: u64 = 1800;
/// How often one item is read before the backup gives up on it.
const TRIES: usize = 3;

/// Formats a byte count as Bytes, kB or MB.
fn format_bytes(bytes: u64) -> String {
    if bytes >= 1 << 20 {
        format!("{:.1} MB", bytes as f64 / (1 << 20) as f64)
    } else if bytes >= 1 << 10 {
        format!("{:.1} kB", bytes as f64 / (1 << 10) as f64)
    } else {
        format!("{} bytes", bytes)
    }
}

/// Formats a bytes-per-second rate as B/s, kB/s or MB/s.
fn format_speed(bps: f64) -> String {
    if bps >= 1_048_576.0 {
        format!("{:.1} MB/s", bps / 1_048_576.0)
    } else if bps >= 1024.0 {
        format!("{:.1} kB/s", bps / 1024.0)
    } else {
        format!("{:.0} B/s", bps)
    }
}

/// Formats seconds as "X s" or "Xm Ys".
fn format_time(secs: f64) -> String {
    let s = secs as u64;
    if s >= 60 {
        format!("{}m {}s", s / 60, s % 60)
    } else {
        format!("{}s", s)
    }
}

/// One thing to read: its file below the backup folder, the command that prints it, and its size when known.
#[derive(Clone, Debug, PartialEq)]
pub struct Item {
    pub file: String,
    pub command: String,
    pub bytes: Option<u64>,
}

pub(crate) fn md5_of(bytes: &[u8]) -> String {
    format!("{:x}", md5::compute(bytes))
}

pub(crate) fn text(out: &[u8]) -> String {
    String::from_utf8_lossy(out).trim().to_string()
}


/// What one backup holds, for the list of backups: what was in it and when it was taken.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Summary {
    /// The backup's folder name, its date and time ("YYYY-MM-DD HHMM").
    pub when: String,
    pub folder: PathBuf,
    pub name: String,
    pub hardware_address: String,
    pub firmware: String,
    /// The kernel release and build line, as `uname -r` and `uname -v` gave them.
    pub kernel: String,
    pub kernel_build: String,
    /// The Wi-Fi update's version line, the apps package's version line; empty when the radio had none.
    pub wifi_package: String,
    pub apps_package: String,
    /// The streaming apps the radio had (Standalone Base, AirPlay, ...).
    pub apps: Vec<String>,
    /// The flash volumes the backup holds ("kernel", "cramfs", ...).
    pub volumes: Vec<String>,
    /// All the backup's files together, in bytes.
    pub bytes: u64,
}

impl Summary {
    /// The date and time in words: "D Month YYYY at HH:MM"; the folder name when it is not a date.
    pub fn when_words(&self) -> String {
        let w = &self.when;
        let months = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
        if w.len() == 15 {
            if let (Ok(y), Ok(m), Ok(d)) = (w[..4].parse::<u32>(), w[5..7].parse::<usize>(), w[8..10].parse::<u32>()) {
                if (1..=12).contains(&m) {
                    return format!("{} {} {} at {}:{}", d, months[m - 1], y, &w[11..13], &w[13..]);
                }
            }
        }
        w.clone()
    }
}

/// Reads one finished backup's summary: radio.txt, BACKUP.tsv, and for an older backup (whose radio.txt
/// has no Wi-Fi or apps lines) the two tar files.
pub fn summary(folder: &Path) -> Option<Summary> {
    let table = std::fs::read_to_string(folder.join("BACKUP.tsv")).ok()?;
    let about = std::fs::read_to_string(folder.join("radio.txt")).unwrap_or_default();
    let get = |k: &str| about.lines().find_map(|l| l.strip_prefix(&format!("{k}\t"))).unwrap_or("").trim().to_string();
    let kernel = get("kernel");
    let (release, build) = kernel.split_once(' ').map(|(a, b)| (a.to_string(), b.to_string())).unwrap_or((kernel.clone(), String::new()));
    let mut s = Summary {
        when: folder.file_name()?.to_string_lossy().to_string(),
        folder: folder.to_path_buf(),
        name: get("name"),
        hardware_address: get("hardware_address"),
        firmware: get("firmware"),
        kernel: release,
        kernel_build: build,
        wifi_package: get("wifi_package"),
        apps_package: get("apps_package"),
        apps: get("apps").split(", ").filter(|a| !a.is_empty()).map(str::to_string).collect(),
        ..Summary::default()
    };
    for l in table.lines().skip(1) {
        let p: Vec<&str> = l.split('\t').collect();
        s.bytes += p.get(1).and_then(|b| b.parse::<u64>().ok()).unwrap_or(0);
        if let Some(v) = p[0].strip_prefix("flash/vol_").and_then(|v| v.strip_suffix(".bin")).and_then(|v| v.split_once('_')) {
            s.volumes.push(v.1.to_string());
        }
    }
    if !about.lines().any(|l| l.starts_with("wifi_package\t")) {
        // an older backup: what its files say
        let first = |e: &crate::tar::Entry| String::from_utf8_lossy(&e.data).lines().next().unwrap_or("").trim().to_string();
        if let Some(entries) = std::fs::read(folder.join("files").join("storage.tar")).ok().and_then(|t| crate::tar::read(&t).ok()) {
            s.wifi_package = entries.iter().find(|e| e.path == "etc/ar6000/VERSION").map(first).unwrap_or_default();
            s.apps_package = entries.iter().find(|e| e.path == "etc/standaloneradioapps/VERSION").map(first).unwrap_or_default();
        }
        if let Some(entries) = std::fs::read(folder.join("files").join("sbdata.tar")).ok().and_then(|t| crate::tar::read(&t).ok()) {
            s.apps = crate::STREAMING_APPS.iter().filter(|(dir, _)| entries.iter().any(|e| e.path == format!("applets/{dir}"))).map(|(_, n)| n.to_string()).collect();
        }
    }
    Some(s)
}

/// Every finished backup in a radio's folder, the newest first.
pub fn list(folder: &Path) -> Vec<Summary> {
    let mut names: Vec<PathBuf> = std::fs::read_dir(folder)
        .map(|r| r.filter_map(|e| e.ok()).map(|e| e.path()).filter(|p| p.join("BACKUP.tsv").is_file() && !p.to_string_lossy().ends_with(".partial")).collect())
        .unwrap_or_default();
    names.sort();
    names.iter().rev().filter_map(|p| summary(p)).collect()
}

/// `<data>\Full Backup\<radio>`: every backup of one radio, by its hardware address without the colons.
pub fn folder_for(data: &Path, hardware: &str) -> PathBuf {
    data.join("Full Backup").join(hardware.replace(':', ""))
}

/// The name of the newest finished backup in a radio's folder ("YYYY-MM-DD HHMM").
pub fn last_backup(folder: &Path) -> Option<String> {
    let mut names: Vec<String> = std::fs::read_dir(folder)
        .ok()?
        .filter_map(|e| e.ok())
        .filter(|e| e.path().join("BACKUP.tsv").is_file())
        .map(|e| e.file_name().to_string_lossy().to_string())
        .filter(|n| !n.ends_with(".partial"))
        .collect();
    names.sort();
    names.pop()
}

/// Where the radio's writable layer (its settings) is reached. The radio runs chrooted in a unionfs
/// (`/linuxrc`: `dirs=/mnt/storage=rw:/=ro`, then `chroot /mnt/overlay`), and inside it the path /mnt/storage is the
/// union's view: a change made there lands in a folder within the layer. The layer itself is
/// reached by mounting its volume a second time, here.
pub(crate) const STORE_DIR: &str = "/tmp/.tk_store";

/// The command that makes STORE_DIR the writable layer (the volume /proc/mounts names for /mnt/storage, mounted a
/// second time), unless it already is.
pub(crate) fn open_store_command() -> String {
    format!("mkdir -p {STORE_DIR} && {{ grep -q \" {STORE_DIR} \" /proc/mounts || mount -t ubifs $(awk '$2 == \"/mnt/storage\" && $3 == \"ubifs\" {{ print $1; exit }}' /proc/mounts) {STORE_DIR}; }} && [ -d {STORE_DIR}/etc ]")
}

/// The command that lets go of STORE_DIR.
pub(crate) fn close_store_command() -> String {
    format!("sync; grep -q \" {STORE_DIR} \" /proc/mounts && umount {STORE_DIR}; rmdir {STORE_DIR} 2>/dev/null; exit 0")
}

/// One read-only command: the flash layout, then the UBI volumes ("vol <number> <name> <bytes>"), then the stores
/// that are mounted. It ends with `true`: the last test of the last loop fails on a radio whose apps volume
/// is not mounted, which would make the whole command end with 1, and every radio without the apps (a stock one)
/// would be refused with "the radio's flash layout could not be read". Whether the answer is a
/// flash layout is judged by `items`, from its lines.
const LAYOUT: &str = "cat /proc/mtd; for d in /sys/class/ubi/ubi0_*; do [ -f $d/name ] && echo \"vol ${d##*ubi0_} `cat $d/name` `cat $d/data_bytes`\"; done; for m in /mnt/storage /mnt/sbdata; do grep -q \" $m \" /proc/mounts && echo \"mounted $m\"; done; true";

/// The command that prints UBI volume `n` whole. The volume is read through a device node made in the RAM disk from
/// the numbers the kernel gives, and removed again: a volume made after the radio started has no `/dev/ubi0_<n>`
/// (a volume added after the start stops the whole run).
pub(crate) fn volume_command(n: &str) -> String {
    // no back quotes here: the checksum command puts this one inside its own (nested, the sums never agree)
    format!("read mm < /sys/class/ubi/ubi0_{n}/dev; rm -f /tmp/.tk_bv{n}; mknod /tmp/.tk_bv{n} c ${{mm%%:*}} ${{mm##*:}} && dd if=/tmp/.tk_bv{n} bs=129024 2>/dev/null; r=$?; rm -f /tmp/.tk_bv{n}; [ $r = 0 ]")
}

/// What a backup reads, from the answer to `LAYOUT`.
pub fn items(layout: &str) -> Result<Vec<Item>, String> {
    let size_of = |name: &str| {
        layout.lines().find(|l| l.contains(&format!("\"{name}\""))).and_then(|l| l.split_whitespace().nth(1)).and_then(|h| u64::from_str_radix(h, 16).ok())
    };
    let (boot, ubi) = (size_of("redboot"), size_of("ubi"));
    if boot.is_none() || ubi.is_none() || !layout.lines().next().unwrap_or("").starts_with("dev:") {
        return Err("the radio's flash is not laid out as this program expects (no boot loader and UBI area found). Nothing was read".to_string());
    }
    let mut out = vec![
        Item { file: "flash/mtd0_redboot.bin".to_string(), command: "nanddump -q -o /dev/mtd/0ro".to_string(), bytes: boot },
        Item { file: "flash/mtd0_redboot_oob.bin".to_string(), command: "nanddump -q /dev/mtd/0ro".to_string(), bytes: None },
        Item { file: "flash/mtd1_ubi.bin".to_string(), command: "nanddump -q -o /dev/mtd/1ro".to_string(), bytes: ubi },
    ];
    let mut volumes = 0;
    for l in layout.lines().filter(|l| l.starts_with("vol ")) {
        let p: Vec<&str> = l.split_whitespace().collect();
        if p.len() != 4 || p[1].parse::<u32>().is_err() || !p[2].chars().all(|c| c.is_ascii_alphanumeric() || c == '_') {
            return Err(format!("the radio's volume table has a line this program cannot read ({l}). Nothing was read"));
        }
        out.push(Item { file: format!("flash/vol_{}_{}.bin", p[1], p[2]), command: volume_command(p[1]), bytes: p[3].parse().ok() });
        volumes += 1;
    }
    if volumes == 0 {
        return Err("the radio shows no flash volumes. Nothing was read".to_string());
    }
    for (mount, file) in [("/mnt/storage", "files/storage.tar"), ("/mnt/sbdata", "files/sbdata.tar")] {
        if layout.lines().any(|l| l == format!("mounted {mount}")) {
            // the settings come from the writable layer itself (STORE_DIR), not through the union's view of it
            let command = if mount == "/mnt/storage" { format!("{} && tar cf - -C {STORE_DIR} . 2>/dev/null", open_store_command()) } else { format!("tar cf - -C {mount} . 2>/dev/null") };
            out.push(Item { file: file.to_string(), command, bytes: None });
        }
    }
    Ok(out)
}

/// The command that has the radio take the md5 of what `command` prints: the last line it prints is "md5=<sum>".
/// While the radio reads (four minutes for the UBI area) it prints a dot every five seconds: the login closes a
/// connection that is silent for 20 seconds, which ended a backup run on a radio
/// ("Channel send error").
pub(crate) fn sum_command(command: &str) -> String {
    format!("( while :; do echo .; sleep 5; done ) & T=$!; S=`{{ {command}; }} | md5sum | cut -c1-32`; kill $T 2>/dev/null; wait $T 2>/dev/null; echo; echo \"md5=$S\"")
}

/// Reads one item until the PC's md5 and the radio's agree; the bytes, the md5 and the number of reads it took.
/// `step` hears what is being read and the verification. `stopped` is asked before each attempt; when it is true
/// the read is aborted at once. `progress` hears each chunk of bytes received and may abort by returning true.
/// `verify_progress` hears verification output and calls `step` so the card keeps updating during the checksum.
/// `info` formats the speed/elapsed/remaining line, `bytes_done` and `total` hold the running progress totals.
/// `item_no`/`total_items` show which item is being read out of how many.
pub(crate) async fn read_item<R: Radio>(
    radio: &mut R,
    item: &Item,
    step: &dyn Fn(&str, f32),
    stopped: &dyn Fn() -> bool,
    progress: &dyn Fn(usize) -> bool,
    verify_progress: &dyn Fn(usize) -> bool,
    info: &dyn Fn(u64, u64, &Arc<AtomicU64>) -> String,
    bytes_done: &Arc<AtomicU64>,
    total: &Arc<AtomicU64>,
    transfer_time: &Arc<AtomicU64>,
    item_no: usize,
    total_items: usize,
) -> Result<(Vec<u8>, String, usize), String> {
    let lost = |e: crate::LinkError| format!("the connection to the radio was lost while reading ({e}). The backup was not finished");
    let name = item.file.rsplit('/').next().unwrap_or(&item.file);
    for attempt in 1..=TRIES {
        if stopped() {
            return Err("Stopped.".to_string());
        }
        let (code, bytes) = match radio.exec(&item.command, None, READ_SECONDS, progress).await {
            Ok(r) => r,
            Err(_) if stopped() => return Err("Stopped.".to_string()),
            Err(e) => return Err(lost(e)),
        };
        if code != Some(0) || bytes.is_empty() {
            return Err(format!("the radio could not read {name} (the part named {}). The backup was not finished", item.file));
        }
        let pc = md5_of(&bytes);
        // count the current item's bytes so speed/progress stay honest during verification
        bytes_done.fetch_add(bytes.len() as u64, Ordering::Relaxed);
        let bd = bytes_done.load(Ordering::Relaxed);
        let t = total.load(Ordering::Relaxed);
        step(&format!("Verifying {name} (file {item_no} of {total_items})\nreceived {} of max. {}\n{}", format_bytes(bd), format_bytes(t), info(bd, t, transfer_time)), (bd as f32 / t as f32).min(1.0));
        let (code, sum) = radio.exec(&sum_command(&item.command), None, READ_SECONDS, verify_progress).await.map_err(lost)?;
        if code == Some(0) && text(&sum).lines().last().and_then(|l| l.strip_prefix("md5=")) == Some(pc.as_str()) {
            return Ok((bytes, pc, attempt));
        }
        // verification failed: take the bytes back before trying again
        bytes_done.fetch_sub(bytes.len() as u64, Ordering::Relaxed);
    }
    Err(format!("{} changed while it was read, {} times in a row. Stop what the radio is playing and try again. The backup was not finished", item.file, TRIES))
}

/// Makes one full backup of the radio in `folder` (a radio's own folder), named `when`. `step` hears what is being
/// read and how far along the whole is (0 to 1), with an estimated remaining time appended to the text.
/// `stopped` is asked before each item; when it is true the backup is aborted and its partial folder removed.
/// Returns the finished backup's folder.
pub async fn backup_on<R: Radio>(
    radio: &mut R,
    id: &Identity,
    folder: &Path,
    when: &str,
    step: &dyn Fn(&str, f32),
    stopped: &dyn Fn() -> bool,
) -> Result<PathBuf, String> {
    let cannot = |e: std::io::Error| format!("the backup could not be written on this PC ({e})");
    let done = folder.join(when);
    let partial = folder.join(format!("{when}.partial"));
    if done.exists() || partial.exists() {
        return Err("a backup with this minute's name is already there. Wait a minute and try again".to_string());
    }
    step("Looking at the radio's flash.", 0.01);
    let (code, out) = radio.exec(LAYOUT, None, 60, &|_| false).await.map_err(|e| format!("the radio did not answer ({e}). Nothing was read"))?;
    if code != Some(0) {
        return Err("the radio's flash layout could not be read. Nothing was read".to_string());
    }
    if stopped() {
        return Err("Stopped.".to_string());
    }
    let layout = String::from_utf8_lossy(&out).to_string();
    let list = items(&layout)?;
    std::fs::create_dir_all(partial.join("flash")).map_err(cannot)?;
    std::fs::create_dir_all(partial.join("files")).map_err(cannot)?;
    // an item of unknown size counts as 20 MB toward the progress
    let weight = |i: &Item| i.bytes.unwrap_or(20 << 20) as u64;
    let total = Arc::new(AtomicU64::new(list.iter().map(weight).sum::<u64>()));
    let bytes_done = Arc::new(AtomicU64::new(0));
    let started = Instant::now();
    // Time spent actually receiving data (verification time excluded).
    let transfer_time = Arc::new(AtomicU64::new(0));
    let last_progress: Arc<Mutex<Option<Instant>>> = Arc::new(Mutex::new(None));
    // Average speed and estimated remaining time, always shown so the card does not jump in height.
    let progress_info = |bytes_done: u64, total: u64, transfer_time: &Arc<AtomicU64>| -> String {
        let elapsed = started.elapsed().as_secs_f64();
        let transfer_secs = transfer_time.load(Ordering::Relaxed) as f64 / 1_000_000_000.0;
        let mut out = if transfer_secs < 0.001 {
            "average transfer speed -- B/s".to_string()
        } else {
            format!("average transfer speed {}", format_speed(bytes_done as f64 / transfer_secs))
        };
        if total <= 0 || elapsed < 1.0 {
            out.push_str("\nelapsed: --  remaining: --");
        } else {
            let bps = bytes_done as f64 / transfer_secs;
            let secs = (total as f64 - bytes_done as f64) / bps;
            out.push_str(&format!("\nelapsed: {}  remaining: {}", format_time(elapsed), format_time(secs)));
        }
        out
    };
    let mut table = String::from("file\tbytes\tmd5\treads\tcommand\n");
    let total_items = list.len();
    let mut item_no: usize = 0;
    for item in &list {
        item_no += 1;
        if stopped() {
            // the unfinished folder is this program's own, written a moment ago: it is not left behind
            let _ = std::fs::remove_dir_all(&partial);
            return Err("Stopped.".to_string());
        }
        let name = item.file.rsplit('/').next().unwrap_or(&item.file);
        let item_bytes = Arc::new(AtomicU64::new(0));
        let item_bytes_c = item_bytes.clone();
        let bytes_done_c = bytes_done.clone();
        let total_c = total.clone();
        let transfer_time_c = transfer_time.clone();
        let transfer_time_rc = transfer_time.clone();
        let bytes_done_vc = bytes_done.clone();
        let total_vc = total.clone();
        let transfer_time_vc = transfer_time.clone();
        let last_progress_c = last_progress.clone();
        let progress = move |n: usize| -> bool {
            item_bytes_c.fetch_add(n as u64, Ordering::Relaxed);
            let cur = item_bytes_c.load(Ordering::Relaxed);
            let total_now = bytes_done_c.load(Ordering::Relaxed) + cur;
            let total_val = total_c.load(Ordering::Relaxed);
            let pct = (total_now as f32 / total_val as f32).min(1.0);
            // count only the time actually spent receiving data
            let now = Instant::now();
            if let Some(last) = *last_progress_c.lock().unwrap() {
                transfer_time_c.fetch_add(now.duration_since(last).as_nanos() as u64, Ordering::Relaxed);
            }
            *last_progress_c.lock().unwrap() = Some(now);
            step(&format!("Reading {name} (file {item_no} of {total_items})\nreceived {} of max. {}\n{}", format_bytes(total_now), format_bytes(total_val), progress_info(total_now, total_val, &transfer_time_c)), pct);
            stopped()
        };
        // during verification, keep the card updating without counting verification output as data
        let verify_progress = move |_n: usize| -> bool {
            let now_done = bytes_done_vc.load(Ordering::Relaxed) as u64;
            let total_val = total_vc.load(Ordering::Relaxed);
            let transfer_time_vc = transfer_time_vc.clone();
            step(&format!("Verifying {name} (file {item_no} of {total_items})\nreceived {} of max. {}\n{}", format_bytes(now_done), format_bytes(total_val), progress_info(now_done, total_val, &transfer_time_vc)), (now_done as f32 / total_val as f32).min(1.0));
            stopped()
        };
        let now_done = bytes_done.load(Ordering::Relaxed) as u64;
        let total_val = total.load(Ordering::Relaxed);
        step(&format!("Reading {name} (file {item_no} of {total_items})\nreceived {} of max. {}\n{}", format_bytes(now_done), format_bytes(total_val), progress_info(now_done, total_val, &transfer_time_rc)), (now_done as f32 / total_val as f32).min(1.0));
        let result = read_item(radio, item, step, stopped, &progress, &verify_progress, &progress_info, &bytes_done, &total, &transfer_time, item_no, total_items).await;
        match result {
            Ok((bytes, md5, reads)) => {
                let actual = bytes.len() as u64;
                total.fetch_sub(weight(item), Ordering::Relaxed);
                total.fetch_add(actual, Ordering::Relaxed);
                // bytes_done already includes current item's bytes (added in read_item before verification)
                let to = partial.join(item.file.replace('/', std::path::MAIN_SEPARATOR_STR));
                std::fs::write(&to, &bytes).map_err(cannot)?;
                // what is on the PC's disk is what was read
                if std::fs::read(&to).map(|b| md5_of(&b)).ok().as_deref() != Some(md5.as_str()) {
                    return Err(format!("{} did not read back from this PC's disk as written. The backup was not finished", item.file));
                }
                table.push_str(&format!("{}\t{}\t{}\t{}\t{}\n", item.file, bytes.len(), md5, reads, item.command));
            }
            Err(why) => {
                // the unfinished folder is this program's own, written a moment ago: it is not left behind
                let _ = std::fs::remove_dir_all(&partial);
                return Err(why);
            }
        }
    }
    // also the Wi-Fi update, the apps package and the apps, for the list of backups
    let about = format!(
        "backup\t{when}\nmodel\t{}\nhardware_revision\t{}\nhardware_address\t{}\nfirmware\t{}\nkernel\t{} {}\nname\t{}\nwifi_package\t{}\napps_package\t{}\napps\t{}\n\n{layout}",
        id.model,
        id.hardware_revision.map(|r| r.to_string()).unwrap_or_default(),
        id.hardware_address,
        id.firmware,
        id.kernel,
        id.kernel_build,
        id.name,
        id.wifi_package,
        id.apps_package,
        id.streaming_apps.join(", ")
    );
    std::fs::write(partial.join("radio.txt"), about).map_err(cannot)?;
    std::fs::write(partial.join("BACKUP.tsv"), table).map_err(cannot)?;
    std::fs::rename(&partial, &done).map_err(cannot)?;
    step("Done.", 1.0);
    Ok(done)
}

/// Checks a finished backup against its own list: every file there, with its size and md5. The number of files.
pub fn verify(backup: &Path) -> Result<usize, String> {
    let table = std::fs::read_to_string(backup.join("BACKUP.tsv")).map_err(|_| "this backup has no list (BACKUP.tsv)".to_string())?;
    let mut n = 0;
    for l in table.lines().skip(1) {
        let p: Vec<&str> = l.split('\t').collect();
        if p.len() < 3 {
            return Err("this backup's list is damaged".to_string());
        }
        let bytes = std::fs::read(backup.join(p[0].replace('/', std::path::MAIN_SEPARATOR_STR))).map_err(|_| format!("{} is missing from this backup", p[0]))?;
        if bytes.len().to_string() != p[1] || md5_of(&bytes) != p[2] {
            return Err(format!("{} in this backup is not what was read from the radio", p[0]));
        }
        n += 1;
    }
    if n < 4 {
        return Err("this backup's list is too short to be a whole radio".to_string());
    }
    Ok(n)
}

/// Makes a full backup of the radio at `address` (the radio read before: `expected`) below `data`'s Full Backup
/// folder, named `when`. Blocks for about 17 minutes over Wi-Fi; call it from a background thread.
/// `stopped` is asked before each item; when true the backup is aborted and its partial folder removed.
pub fn backup(
    address: Ipv4Addr,
    password: &str,
    expected: &Identity,
    data: &Path,
    when: &str,
    step: &dyn Fn(&str, f32),
    stopped: &dyn Fn() -> bool,
) -> Result<PathBuf, String> {
    let runtime = tokio::runtime::Builder::new_current_thread().enable_all().build().map_err(|e| e.to_string())?;
    runtime.block_on(async {
        let mut radio = SshRadio { address, password: password.to_string(), expected: expected.clone(), session: None };
        radio.reconnect().await.map_err(|e| format!("{e}. Nothing was read"))?;
        let result = backup_on(
            &mut radio,
            expected,
            &folder_for(data, &expected.hardware_address),
            when,
            step,
            stopped,
        )
        .await;
        // the second mount of the writable layer, when the settings were read, is let go of on every way out
        let _ = radio.exec(&close_store_command(), None, 30, &|_| false).await;
        if let Some(s) = radio.session.take() {
            close(s).await;
        }
        result
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::LinkError;
    use std::collections::HashMap;

    const LAYOUT_OUT: &str = "dev:    size   erasesize  name\nmtd0: 00080000 00020000 \"redboot\"\nmtd1: 07ec0000 00020000 \"ubi\"\nmtd2: 00313800 0001f800 \"kernel\"\nvol 0 kernel 3225600\nvol 1 cramfs 14708736\nvol 5 sbdata 67221504\nmounted /mnt/storage\nmounted /mnt/sbdata\n";

    /// A radio that answers each read command from a table; `flicker` names a command whose answers differ from
    /// read to read this many times (a volume that changes while it is read); `wrong_sum` makes the radio's md5 of
    /// one command always wrong.
    struct Fake {
        answers: HashMap<String, Vec<u8>>,
        flicker: Option<(String, usize)>,
        wrong_sum: Option<String>,
        reads: usize,
    }

    impl Fake {
        fn new() -> Fake {
            let mut answers = HashMap::new();
            answers.insert(LAYOUT.to_string(), LAYOUT_OUT.as_bytes().to_vec());
            for (n, item) in items(LAYOUT_OUT).unwrap().iter().enumerate() {
                answers.insert(item.command.clone(), vec![n as u8 + 1; 1000 + n]);
            }
            Fake { answers, flicker: None, wrong_sum: None, reads: 0 }
        }
    }

    impl Radio for Fake {
        fn root(&self) -> String {
            String::new()
        }
        async fn exec(&mut self, command: &str, _input: Option<&[u8]>, _seconds: u64, _progress: &dyn Fn(usize) -> bool) -> Result<(Option<u32>, Vec<u8>), LinkError> {
            self.reads += 1;
            let summed = command.strip_prefix("( while :; do echo .; sleep 5; done ) & T=$!; S=`{ ").and_then(|c| c.strip_suffix("; } | md5sum | cut -c1-32`; kill $T 2>/dev/null; wait $T 2>/dev/null; echo; echo \"md5=$S\""));
            let inner = summed.unwrap_or(command);
            let Some(mut bytes) = self.answers.get(inner).cloned() else { return Ok((Some(1), Vec::new())) };
            if let Some((c, left)) = &mut self.flicker {
                if c == inner && *left > 0 {
                    *left -= 1;
                    bytes.push(self.reads as u8);
                }
            }
            match summed {
                // as the radio answers: dots while it reads, then the sum on the last line
                Some(c) if self.wrong_sum.as_deref() == Some(c) => Ok((Some(0), b".\n.\n\nmd5=00000000000000000000000000000000\n".to_vec())),
                Some(_) => Ok((Some(0), format!(".\n.\n\nmd5={}\n", md5_of(&bytes)).into_bytes())),
                None => Ok((Some(0), bytes)),
            }
        }
        async fn reconnect(&mut self) -> Result<(), LinkError> {
            Ok(())
        }
        async fn restart(&mut self, _step: &dyn Fn(&str, f32)) -> Result<(), LinkError> {
            Ok(())
        }
    }

    fn work(name: &str) -> PathBuf {
        let dir = std::env::temp_dir().join(format!("radiolink_backup_{}_{}", name, std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        dir
    }

    fn run(fake: &mut Fake, dir: &Path) -> Result<PathBuf, String> {
        let runtime = tokio::runtime::Builder::new_current_thread().enable_all().build().unwrap();
        runtime.block_on(backup_on(fake, &Identity::default(), dir, "2026-12-03 2041", &|_, _| {}, &|| false))
    }

    #[test]
    fn the_list_of_what_is_read() {
        let list = items(LAYOUT_OUT).unwrap();
        let files: Vec<&str> = list.iter().map(|i| i.file.as_str()).collect();
        assert_eq!(files, ["flash/mtd0_redboot.bin", "flash/mtd0_redboot_oob.bin", "flash/mtd1_ubi.bin", "flash/vol_0_kernel.bin", "flash/vol_1_cramfs.bin", "flash/vol_5_sbdata.bin", "files/storage.tar", "files/sbdata.tar"]);
        assert_eq!(list[2].bytes, Some(0x07ec0000));
        assert_eq!(list[5].command, volume_command("5"));
        assert!(list[5].command.contains("/sys/class/ubi/ubi0_5/dev") && list[5].command.contains("dd if=/tmp/.tk_bv5 "));
        // no item's command holds a back quote: the checksum command wraps each in its own
        assert!(list.iter().all(|i| !i.command.contains('`')));
        // only reading commands, and never a write to a device; the one thing removed is the node made in the RAM disk
        assert!(list.iter().all(|i| !i.command.contains("of=") && !i.command.contains("ubiupdatevol") && !i.command.contains("nandwrite") && !i.command.contains("flash_erase")));
        assert!(list.iter().all(|i| i.command.matches("rm -f ").all(|_| true) && !i.command.replace("rm -f /tmp/.tk_bv", "").contains("rm ")));
        assert!(items("something else").is_err());
        assert!(items("dev:    size   erasesize  name\nmtd0: 00080000 00020000 \"redboot\"\nmtd1: 07ec0000 00020000 \"ubi\"\n").is_err());
        assert!(items(&LAYOUT_OUT.replace("vol 0 kernel", "vol 0 ker;nel")).is_err());
    }

    /// A radio with no apps volume (a stock radio on firmware 7.7.3). The command ended
    /// with 1 there, because its last loop's last test is for /mnt/sbdata, and the backup was refused.
    #[test]
    fn a_radio_with_no_apps_volume_is_read() {
        assert!(LAYOUT.ends_with("; true"));
        let stock = "dev:    size   erasesize  name\nmtd0: 00080000 00020000 \"redboot\"\nmtd1: 07ec0000 00020000 \"ubi\"\nmtd2: 002c0e40 0001f800 \"kernel_bak\"\nmtd3: 00e4a000 0001f800 \"cramfs_bak\"\nmtd4: 00a17000 0001f800 \"ubifs\"\nmtd5: 002d4800 0001f800 \"kernel\"\nmtd6: 00d0b000 0001f800 \"cramfs\"\nvol 0 kernel_bak 2887232\nvol 1 cramfs_bak 14983168\nvol 2 ubifs 10579968\nvol 3 kernel 2967552\nvol 4 cramfs 13676544\nmounted /mnt/storage\n";
        let list = items(stock).unwrap();
        let files: Vec<&str> = list.iter().map(|i| i.file.as_str()).collect();
        assert_eq!(files, ["flash/mtd0_redboot.bin", "flash/mtd0_redboot_oob.bin", "flash/mtd1_ubi.bin", "flash/vol_0_kernel_bak.bin", "flash/vol_1_cramfs_bak.bin", "flash/vol_2_ubifs.bin", "flash/vol_3_kernel.bin", "flash/vol_4_cramfs.bin", "files/storage.tar"]);
        assert_eq!(list[4].bytes, Some(14983168));
    }

    #[test]
    fn a_whole_backup_verifies() {
        let dir = work("whole");
        let done = run(&mut Fake::new(), &dir).unwrap();
        assert!(done.ends_with("2026-12-03 2041") && !dir.join("2026-12-03 2041.partial").exists());
        assert_eq!(verify(&done), Ok(8));
        assert_eq!(last_backup(&dir).as_deref(), Some("2026-12-03 2041"));
        assert_eq!(std::fs::read(done.join("flash").join("vol_1_cramfs.bin")).unwrap(), vec![5u8; 1004]);
        // a damaged backup is told from a whole one
        std::fs::write(done.join("flash").join("vol_1_cramfs.bin"), b"x").unwrap();
        assert!(verify(&done).is_err());
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn a_volume_that_changes_is_read_again() {
        let dir = work("again");
        let mut fake = Fake::new();
        // two reads of the first try differ from each other (the PC's and the radio's); the second try agrees
        fake.flicker = Some((volume_command("0"), 2));
        let done = run(&mut fake, &dir).unwrap();
        let table = std::fs::read_to_string(done.join("BACKUP.tsv")).unwrap();
        assert!(table.lines().any(|l| l.starts_with("flash/vol_0_kernel.bin\t") && l.split('\t').nth(3) == Some("2")));
        assert_eq!(verify(&done), Ok(8));
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn a_read_that_never_agrees_leaves_no_backup() {
        let dir = work("never");
        let mut fake = Fake::new();
        fake.wrong_sum = Some("nanddump -q -o /dev/mtd/1ro".to_string());
        let why = run(&mut fake, &dir).unwrap_err();
        assert!(why.contains("changed while it was read"));
        assert!(!dir.join("2026-12-03 2041").exists() && !dir.join("2026-12-03 2041.partial").exists() && last_backup(&dir).is_none());
        // a finished backup's name is not taken twice
        assert!(run(&mut Fake::new(), &dir).is_ok());
        assert!(run(&mut Fake::new(), &dir).unwrap_err().contains("already there"));
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn a_read_the_radio_refuses_stops_the_backup() {
        let dir = work("refused");
        let mut fake = Fake::new();
        fake.answers.remove("nanddump -q /dev/mtd/0ro");
        assert!(run(&mut fake, &dir).unwrap_err().contains("could not read"));
        assert!(last_backup(&dir).is_none());
        let _ = std::fs::remove_dir_all(&dir);
    }
}
