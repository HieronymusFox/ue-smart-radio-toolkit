// backup.rs - radiolink's part for the full backup of a radio: the boot loader, the whole UBI area, every UBI volume and the two writable stores as tar files are read to the PC with commands that only read; each item's md5 on the PC is compared with one the radio takes of the same read, and an item that never agrees stops the backup. The folder is written as "<when>.partial" and renamed when everything agreed. Nothing is written on the radio.
use crate::apps::{Radio, SshRadio};
use crate::{close, Identity, LinkError};
use std::cell::Cell;
use std::net::Ipv4Addr;
use std::path::{Path, PathBuf};
use std::time::{Duration, Instant};

/// How long one read may take (the UBI area is 133 MB at about 0.6 MB/s).
pub(crate) const READ_SECONDS: u64 = 1800;
/// How often one item is read before the backup gives up on it.
const TRIES: usize = 3;
/// What a backup answers when the user stopped it: nothing went wrong, and nothing is kept.
pub const STOPPED: &str = "stopped";
/// What a file of unknown size counts as toward the progress until it has been read.
const GUESS: u64 = 20 << 20;
/// The row is told of newly arrived bytes at most this often: a read brings many packets a second.
const SHOW_EVERY: Duration = Duration::from_millis(250);
/// The time left is said once the backup has run this long and is this far: before that it is a guess.
const TELL_AFTER: Duration = Duration::from_secs(20);
const TELL_FROM: f64 = 0.02;

/// Where a backup is, for the line under the row's title.
#[derive(Clone, Debug, PartialEq)]
pub(crate) struct Status<'a> {
    /// The file being read, without its folder.
    pub name: &'a str,
    /// Its place among the files, and how many there are.
    pub number: usize,
    pub of: usize,
    /// The radio is taking its checksum of the file; false while the file is read.
    pub checking: bool,
    /// The bytes that have arrived, of how many in all (files of unknown size counted as a guess).
    pub received: u64,
    pub total: u64,
    /// The speed of the reads in bytes a second, the checksums left out; none before the first bytes.
    pub speed: Option<f64>,
    /// How long the backup has run, and the time the rest is expected to take once there is enough to tell from.
    pub elapsed: Duration,
    pub left: Option<Duration>,
}

/// A number of bytes as bytes, kB or MB.
fn format_bytes(bytes: u64) -> String {
    if bytes >= 1 << 20 {
        format!("{:.1} MB", bytes as f64 / (1 << 20) as f64)
    } else if bytes >= 1 << 10 {
        format!("{:.1} kB", bytes as f64 / (1 << 10) as f64)
    } else {
        format!("{} bytes", bytes)
    }
}

/// Bytes a second as B/s, kB/s or MB/s.
fn format_speed(bps: f64) -> String {
    if bps >= 1_048_576.0 {
        format!("{:.1} MB/s", bps / 1_048_576.0)
    } else if bps >= 1024.0 {
        format!("{:.1} kB/s", bps / 1024.0)
    } else {
        format!("{:.0} B/s", bps)
    }
}

/// A time as "Xs" or "Xm Ys".
fn format_time(time: Duration) -> String {
    let s = time.as_secs();
    if s >= 60 {
        format!("{}m {}s", s / 60, s % 60)
    } else {
        format!("{}s", s)
    }
}

/// The four lines the row shows for a status: the file and its place, the bytes, the speed, the times. A number
/// that is not known yet is shown as "--", so the row has the same height all through the backup.
pub(crate) fn status_text(s: &Status) -> String {
    format!(
        "{} {} (file {} of {})\nreceived {} of max. {}\naverage transfer speed {}\nelapsed: {}  remaining: {}",
        if s.checking { "Verifying" } else { "Reading" },
        s.name,
        s.number,
        s.of,
        format_bytes(s.received),
        format_bytes(s.total),
        s.speed.map(format_speed).unwrap_or_else(|| "-- B/s".to_string()),
        format_time(s.elapsed),
        s.left.map(format_time).unwrap_or_else(|| "--".to_string())
    )
}

/// How far a backup is. A file's work is its bytes twice: read to the PC, then read again by the radio for its
/// checksum, which takes the radio about as long (about four minutes each for the UBI area). The bar and the time
/// left go by that, so neither stands still while a checksum is taken.
struct Tally {
    began: Instant,
    /// The bytes of all files; a file of unknown size counts as `GUESS` until it has been read.
    total: Cell<u64>,
    /// The bytes of the files that are finished.
    done: Cell<u64>,
    /// The bytes that have arrived of the file being read, in this read of it.
    item: Cell<u64>,
    /// When this read of the file began, and when the radio began its checksum of it (none while it is read).
    reading: Cell<Instant>,
    checking: Cell<Option<Instant>>,
    /// Every byte that has arrived and the time the reads took, the checksums left out: the speed of a read.
    read_bytes: Cell<u64>,
    read_time: Cell<Duration>,
    /// When the row was last told.
    shown: Cell<Option<Instant>>,
}

impl Tally {
    fn new(began: Instant, total: u64) -> Tally {
        Tally { began, total: Cell::new(total), done: Cell::new(0), item: Cell::new(0), reading: Cell::new(began), checking: Cell::new(None), read_bytes: Cell::new(0), read_time: Cell::new(Duration::ZERO), shown: Cell::new(None) }
    }

    /// A read of a file begins: the first, or another after a checksum that did not agree (what the read before
    /// brought no longer counts toward the file).
    fn read_begins(&self, now: Instant) {
        self.item.set(0);
        self.checking.set(None);
        self.reading.set(now);
    }

    fn received(&self, bytes: u64) {
        self.item.set(self.item.get() + bytes);
        self.read_bytes.set(self.read_bytes.get() + bytes);
    }

    /// The radio begins its checksum; true the first time this is said for a read.
    fn check_begins(&self, now: Instant) -> bool {
        if self.checking.get().is_some() {
            return false;
        }
        self.read_time.set(self.read_time.get() + now.duration_since(self.reading.get()));
        self.checking.set(Some(now));
        true
    }

    /// A file is finished: it counts with the size it had, in place of the size it was expected to have.
    fn finished(&self, expected: u64, bytes: u64) {
        self.total.set(self.total.get().saturating_sub(expected) + bytes);
        self.done.set(self.done.get() + bytes);
        self.item.set(0);
        self.checking.set(None);
    }

    /// How much of the whole is done, 0 to 1. During a checksum the radio is taken to read at the speed it read
    /// at before: it says nothing of how far it is.
    fn part(&self, now: Instant) -> f64 {
        let item = self.item.get() as f64;
        let read = self.read_time.get().as_secs_f64();
        let checked = match self.checking.get() {
            Some(since) if read > 0.0 => (now.duration_since(since).as_secs_f64() * self.read_bytes.get() as f64 / read).min(item),
            _ => 0.0,
        };
        ((2.0 * self.done.get() as f64 + item + checked) / (2.0 * self.total.get().max(1) as f64)).min(1.0)
    }

    /// The bytes that have arrived: the finished files and what there is of the file being read.
    fn received_in_all(&self) -> u64 {
        self.done.get() + self.item.get()
    }

    /// The speed of the reads in bytes a second: the time of the read under way counts, a checksum's does not.
    fn speed(&self, now: Instant) -> Option<f64> {
        let under_way = if self.checking.get().is_none() { now.duration_since(self.reading.get()) } else { Duration::ZERO };
        let time = (self.read_time.get() + under_way).as_secs_f64();
        (time >= 0.001 && self.read_bytes.get() > 0).then(|| self.read_bytes.get() as f64 / time)
    }

    /// The time the rest takes if it goes as it went so far; none while that is too little to tell from.
    fn left(&self, now: Instant) -> Option<Duration> {
        let (elapsed, part) = (now.duration_since(self.began), self.part(now));
        (elapsed >= TELL_AFTER && part >= TELL_FROM).then(|| elapsed.mul_f64((1.0 - part) / part))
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

/// How the command lines of the reads a backup starts begin, as a shell `case` pattern: the flash areas
/// (`nanddump -q`), the volumes (`dd` from this program's own device node) and the two stores (`tar` from them).
const READERS: &str = "\"nanddump -q \"*|\"dd if=/tmp/.tk_bv\"*|\"tar cf - -C /tmp/.tk_store \"*|\"tar cf - -C /mnt/sbdata \"*";

/// The command that lets go of STORE_DIR.
pub(crate) fn close_store_command() -> String {
    format!("sync; grep -q \" {STORE_DIR} \" /proc/mounts && umount {STORE_DIR}; rmdir {STORE_DIR} 2>/dev/null; exit 0")
}

/// As `close_store_command`, for after a stopped backup. A Stop during a checksum closes the command's channel,
/// but the radio goes on reading for the checksum until it is through (measured: `nanddump` and `md5sum` still
/// there 20 seconds after a Stop, for up to four minutes with the UBI area). So the reads a backup starts are
/// ended first, each found by the very command line this program gave it (`READERS`), never by a name alone; the
/// checksum after them ends by itself when its input does. A read that was stopped may also hold STORE_DIR for a
/// moment more, and it cannot be let go of while it is held, so that is tried up to five times, two seconds apart.
pub(crate) fn close_store_patiently_command() -> String {
    format!("for p in /proc/[0-9]*; do c=`tr '\\0' ' ' < $p/cmdline 2>/dev/null`; case \"$c\" in {READERS}) kill ${{p#/proc/}} 2>/dev/null;; esac; done; sync; for i in 1 2 3 4 5; do grep -q \" {STORE_DIR} \" /proc/mounts || break; umount {STORE_DIR} 2>/dev/null || sleep 2; done; rmdir {STORE_DIR} 2>/dev/null; exit 0")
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

/// What a read tells its caller while it runs. Each answers true when the read is to stop.
pub(crate) struct Watch<'a> {
    /// A read of the item begins: the first, or another after a checksum that did not agree.
    pub reading: &'a dyn Fn() -> bool,
    /// This many more bytes of it have arrived.
    pub received: &'a dyn Fn(usize) -> bool,
    /// The radio takes its checksum of the item: said when that begins and at each sign of life after it.
    pub checking: &'a dyn Fn() -> bool,
}

impl Watch<'static> {
    /// For a read that nobody watches and nothing stops.
    pub(crate) fn quiet() -> Watch<'static> {
        fn go_on() -> bool {
            false
        }
        fn bytes(_: usize) -> bool {
            false
        }
        Watch { reading: &go_on, received: &bytes, checking: &go_on }
    }
}

/// Reads one item until the PC's md5 and the radio's agree; the bytes, the md5 and the number of reads it took.
/// `watch` hears how the read goes and can stop it, which answers `STOPPED`.
pub(crate) async fn read_item<R: Radio>(radio: &mut R, item: &Item, watch: &Watch<'_>) -> Result<(Vec<u8>, String, usize), String> {
    let lost = |e: LinkError| match e {
        LinkError::Stopped => STOPPED.to_string(),
        e => format!("the connection to the radio was lost while reading ({e}). The backup was not finished"),
    };
    for attempt in 1..=TRIES {
        if (watch.reading)() {
            return Err(STOPPED.to_string());
        }
        let (code, bytes) = radio.exec(&item.command, None, READ_SECONDS, watch.received).await.map_err(lost)?;
        if code != Some(0) || bytes.is_empty() {
            // for whoever looks into it: the window shows none of this (a program started from a terminal does)
            eprintln!("the read of {} ended with exit code {:?} after {} bytes (read {} of {})", item.file, code, bytes.len(), attempt, TRIES);
        }
        // no exit code: the connection ended before the radio said how its read went, so what arrived may be cut short
        if code.is_none() {
            return Err(lost(LinkError::Other("it ended before the radio answered".to_string())));
        }
        if code != Some(0) || bytes.is_empty() {
            return Err(format!("the radio could not read {} (the part named {}). The backup was not finished", item.file.rsplit('/').next().unwrap_or(""), item.file));
        }
        let pc = md5_of(&bytes);
        if (watch.checking)() {
            return Err(STOPPED.to_string());
        }
        // the radio prints a dot every five seconds while it reads: each is a sign of life, and a moment to stop at
        let (code, sum) = radio.exec(&sum_command(&item.command), None, READ_SECONDS, &|_| (watch.checking)()).await.map_err(lost)?;
        if code == Some(0) && text(&sum).lines().last().and_then(|l| l.strip_prefix("md5=")) == Some(pc.as_str()) {
            return Ok((bytes, pc, attempt));
        }
    }
    Err(format!("{} changed while it was read, {} times in a row. Stop what the radio is playing and try again. The backup was not finished", item.file, TRIES))
}

/// Makes one full backup of the radio in `folder` (a radio's own folder), named `when`. `step` hears what is being
/// read and how far along the whole is (0 to 1). `stopped` is asked at every file, at every packet of a read and at
/// every sign of life during a checksum; when it says true the backup ends with `STOPPED` and its unfinished folder
/// is removed. Returns the finished backup's folder.
pub async fn backup_on<R: Radio>(radio: &mut R, id: &Identity, folder: &Path, when: &str, step: &dyn Fn(&str, f32), stopped: &dyn Fn() -> bool) -> Result<PathBuf, String> {
    let cannot = |e: std::io::Error| format!("the backup could not be written on this PC ({e})");
    let done = folder.join(when);
    let partial = folder.join(format!("{when}.partial"));
    if done.exists() {
        return Err("a backup with this minute's name is already there. Wait a minute and try again".to_string());
    }
    step("Looking at the radio's flash.", 0.01);
    let (code, out) = match radio.exec(LAYOUT, None, 60, &|_| stopped()).await {
        Ok(r) => r,
        Err(LinkError::Stopped) => return Err(STOPPED.to_string()),
        Err(e) => return Err(format!("the radio did not answer ({e}). Nothing was read")),
    };
    if code != Some(0) {
        return Err("the radio's flash layout could not be read. Nothing was read".to_string());
    }
    if stopped() {
        return Err(STOPPED.to_string());
    }
    let layout = String::from_utf8_lossy(&out).to_string();
    let list = items(&layout)?;
    std::fs::create_dir_all(partial.join("flash")).map_err(cannot)?;
    std::fs::create_dir_all(partial.join("files")).map_err(cannot)?;
    let weight = |i: &Item| i.bytes.unwrap_or(GUESS);
    let tally = Tally::new(Instant::now(), list.iter().map(weight).sum());
    let mut table = String::from("file\tbytes\tmd5\treads\tcommand\n");
    for (n, item) in list.iter().enumerate() {
        let name = item.file.rsplit('/').next().unwrap_or(&item.file);
        // tells the row where the backup is: at once when what is being done changes, otherwise not too often
        let show = |at_once: bool| {
            let now = Instant::now();
            if !at_once && tally.shown.get().is_some_and(|t| now.duration_since(t) < SHOW_EVERY) {
                return;
            }
            tally.shown.set(Some(now));
            let status = Status {
                name,
                number: n + 1,
                of: list.len(),
                checking: tally.checking.get().is_some(),
                received: tally.received_in_all(),
                total: tally.total.get(),
                speed: tally.speed(now),
                elapsed: now.duration_since(tally.began),
                left: tally.left(now),
            };
            step(&status_text(&status), (0.02 + 0.96 * tally.part(now)) as f32);
        };
        let watch = Watch {
            reading: &|| {
                tally.read_begins(Instant::now());
                show(true);
                stopped()
            },
            received: &|bytes| {
                tally.received(bytes as u64);
                show(false);
                stopped()
            },
            checking: &|| {
                show(tally.check_begins(Instant::now()));
                stopped()
            },
        };
        let (bytes, md5, reads) = match read_item(radio, item, &watch).await {
            Ok(r) => r,
            Err(why) => {
                // the unfinished folder is this program's own, written a moment ago: it is not left behind
                let _ = std::fs::remove_dir_all(&partial);
                return Err(why);
            }
        };
        tally.finished(weight(item), bytes.len() as u64);
        let to = partial.join(item.file.replace('/', std::path::MAIN_SEPARATOR_STR));
        std::fs::write(&to, &bytes).map_err(cannot)?;
        // what is on the PC's disk is what was read
        if std::fs::read(&to).map(|b| md5_of(&b)).ok().as_deref() != Some(md5.as_str()) {
            return Err(format!("{} did not read back from this PC's disk as written. The backup was not finished", item.file));
        }
        table.push_str(&format!("{}\t{}\t{}\t{}\t{}\n", item.file, bytes.len(), md5, reads, item.command));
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
/// folder, named `when`. Blocks for about 17 minutes over Wi-Fi; call it from a background thread. `stopped` is
/// asked all through the backup (see `backup_on`); when it says true the answer is `STOPPED`.
pub fn backup(address: Ipv4Addr, password: &str, expected: &Identity, data: &Path, when: &str, step: &dyn Fn(&str, f32), stopped: &dyn Fn() -> bool) -> Result<PathBuf, String> {
    let runtime = tokio::runtime::Builder::new_current_thread().enable_all().build().map_err(|e| e.to_string())?;
    runtime.block_on(async {
        let mut radio = SshRadio { address, password: password.to_string(), expected: expected.clone(), session: None };
        radio.reconnect().await.map_err(|e| format!("{e}. Nothing was read"))?;
        let result = backup_on(&mut radio, expected, &folder_for(data, &expected.hardware_address), when, step, stopped).await;
        // the second mount of the writable layer, when the settings were read, is let go of on every way out. A
        // stopped backup may have left the radio still reading from it for a moment, so there it is tried again.
        let let_go = if matches!(&result, Err(why) if why == STOPPED) { close_store_patiently_command() } else { close_store_command() };
        let _ = radio.exec(&let_go, None, 30, &|_| false).await;
        if let Some(s) = radio.session.take() {
            close(s).await;
        }
        result
    })
}

/// What a backup that was stopped or cut short may have left on the radio, as the radio prints it: the second
/// mount of the writable layer, the device nodes and the folder made in the RAM disk, and reads that still run.
/// Nothing when the radio is as it was. It only reads; it is for checking a Stop.
pub fn left_on_radio(address: Ipv4Addr, password: &str, expected: &Identity) -> Result<String, String> {
    let look = format!("grep \" {STORE_DIR} \" /proc/mounts; ls -d /tmp/.tk_bv* {STORE_DIR} 2>/dev/null; ps | grep -E \"nanddump|md5sum|dd if=|tar cf\" | grep -v grep; true");
    let runtime = tokio::runtime::Builder::new_current_thread().enable_all().build().map_err(|e| e.to_string())?;
    runtime.block_on(async {
        let mut radio = SshRadio { address, password: password.to_string(), expected: expected.clone(), session: None };
        radio.reconnect().await.map_err(|e| e.to_string())?;
        let answer = radio.exec(&look, None, 30, &|_| false).await.map_err(|e| e.to_string());
        if let Some(s) = radio.session.take() {
            close(s).await;
        }
        answer.map(|(_, out)| String::from_utf8_lossy(&out).to_string())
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
        async fn exec(&mut self, command: &str, _input: Option<&[u8]>, _seconds: u64, progress: &dyn Fn(usize) -> bool) -> Result<(Option<u32>, Vec<u8>), LinkError> {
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
            let out = match summed {
                // as the radio answers: dots while it reads, then the sum on the last line
                Some(c) if self.wrong_sum.as_deref() == Some(c) => b".\n.\n\nmd5=00000000000000000000000000000000\n".to_vec(),
                Some(_) => format!(".\n.\n\nmd5={}\n", md5_of(&bytes)).into_bytes(),
                None => bytes,
            };
            // the answer arrives in two packets, and the caller can stop the command at either
            for packet in out.chunks(out.len().div_ceil(2).max(1)) {
                if progress(packet.len()) {
                    return Err(LinkError::Stopped);
                }
            }
            Ok((Some(0), out))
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

    /// After a Stop the radio's reads are ended by their command lines: every read a backup starts is one of them.
    #[test]
    fn a_stop_knows_every_read_a_backup_starts() {
        let begins: Vec<&str> = READERS.split('|').map(|p| p.trim_end_matches('*').trim_matches('"')).collect();
        assert_eq!(begins, ["nanddump -q ", "dd if=/tmp/.tk_bv", "tar cf - -C /tmp/.tk_store ", "tar cf - -C /mnt/sbdata "]);
        for item in items(LAYOUT_OUT).unwrap() {
            assert!(begins.iter().any(|b| item.command.contains(b)), "{}", item.command);
        }
        let stop = close_store_patiently_command();
        assert!(stop.contains("case \"$c\" in \"nanddump -q \"*|") && stop.contains(") kill ${p#/proc/} 2>/dev/null;; esac") && stop.ends_with("exit 0"));
        // a plain end of a backup stops nothing on the radio
        assert!(!close_store_command().contains("kill"));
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

    /// Stop, at every moment a backup asks whether to stop (after the layout, at each file, at each packet of a
    /// read, at each sign of life during a checksum): the answer is `STOPPED` and nothing is left on the PC.
    #[test]
    fn a_stopped_backup_leaves_nothing() {
        let dir = work("stopped");
        let runtime = tokio::runtime::Builder::new_current_thread().enable_all().build().unwrap();
        let mut finished_at = None;
        for stop_at in 0..200usize {
            let asked = Cell::new(0usize);
            let stopped = || {
                asked.set(asked.get() + 1);
                asked.get() > stop_at
            };
            let result = runtime.block_on(backup_on(&mut Fake::new(), &Identity::default(), &dir, "2026-12-03 2041", &|_, _| {}, &stopped));
            if result.is_ok() {
                finished_at = Some(stop_at);
                break;
            }
            assert_eq!(result, Err(STOPPED.to_string()), "stopped at asking {stop_at}");
            assert!(!dir.join("2026-12-03 2041").exists() && !dir.join("2026-12-03 2041.partial").exists(), "stopped at asking {stop_at}");
        }
        // the layout's two packets and once after it; then eight files, each asked about at its start, at its two
        // packets, at the checksum's start and at the checksum's two packets
        assert_eq!(finished_at, Some(3 + 8 * 6));
        let _ = std::fs::remove_dir_all(&dir);
    }

    /// What the row is told: each file as it is read and as it is checked, with its place among the files.
    #[test]
    fn the_row_is_told_where_the_backup_is() {
        let dir = work("told");
        let told = std::cell::RefCell::new(Vec::new());
        let runtime = tokio::runtime::Builder::new_current_thread().enable_all().build().unwrap();
        runtime.block_on(backup_on(&mut Fake::new(), &Identity::default(), &dir, "2026-12-03 2041", &|text, part| told.borrow_mut().push((text.to_string(), part)), &|| false)).unwrap();
        let told = told.into_inner();
        // the first line of each: what is being done to which file
        let mut texts: Vec<&str> = told.iter().map(|(t, _)| t.lines().next().unwrap()).collect();
        texts.dedup();
        let mut expected = vec!["Looking at the radio's flash.".to_string()];
        for (n, item) in items(LAYOUT_OUT).unwrap().iter().enumerate() {
            let name = item.file.rsplit('/').next().unwrap();
            expected.push(format!("Reading {name} (file {} of 8)", n + 1));
            expected.push(format!("Verifying {name} (file {} of 8)", n + 1));
        }
        expected.push("Done.".to_string());
        assert_eq!(texts, expected);
        // every line of a file has the row's four lines, so the row keeps its height
        assert!(told[1..told.len() - 1].iter().all(|(t, _)| t.lines().count() == 4));
        // the last file is all there while it is verified: 8 files of 1000 to 1007 bytes
        assert!(told[told.len() - 2].0.contains("\nreceived 7.8 kB of max. "));
        // told when what is being done changes and a few times a second, not at every packet (34 packets here)
        assert!(told.len() < 34);
        assert!(told.iter().all(|(_, part)| (0.0..=1.0).contains(part)) && told.last().unwrap().1 == 1.0);
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn the_line_of_a_status() {
        let mut s = Status { name: "mtd1_ubi.bin", number: 3, of: 8, checking: false, received: 43_200_000, total: 167_772_160, speed: Some(629_146.0), elapsed: Duration::from_secs(125), left: Some(Duration::from_secs(250)) };
        assert_eq!(status_text(&s), "Reading mtd1_ubi.bin (file 3 of 8)\nreceived 41.2 MB of max. 160.0 MB\naverage transfer speed 614.4 kB/s\nelapsed: 2m 5s  remaining: 4m 10s");
        // what is not known yet is shown as "--", in the same four lines
        s = Status { checking: true, received: 900, total: 2048, speed: None, elapsed: Duration::from_secs(4), left: None, ..s };
        assert_eq!(status_text(&s), "Verifying mtd1_ubi.bin (file 3 of 8)\nreceived 900 bytes of max. 2.0 kB\naverage transfer speed -- B/s\nelapsed: 4s  remaining: --");
        assert_eq!(format_speed(2.5 * 1_048_576.0), "2.5 MB/s");
        assert_eq!(format_speed(12.0), "12 B/s");
    }

    /// How far a backup is: a file counts once read and once checked; a second read of a file starts the file
    /// again; the check goes at the speed of the reads; the time left is told once there is enough to go by.
    #[test]
    fn how_far_a_backup_is() {
        let t0 = Instant::now();
        let at = |s: u64| t0 + Duration::from_secs(s);
        let tally = Tally::new(t0, 2000);
        tally.read_begins(t0);
        tally.received(500);
        assert_eq!(tally.part(at(5)), 0.125);
        assert_eq!(tally.left(at(5)), None);
        // a checksum that did not agree: the file is read again from its start
        tally.check_begins(at(5));
        tally.read_begins(at(5));
        assert_eq!(tally.part(at(5)), 0.0);
        tally.received(1000);
        assert_eq!(tally.part(at(15)), 0.25);
        // 1500 bytes in 15 seconds of reading: the checksum is taken to go at 100 bytes a second, up to the file's size
        assert!(tally.check_begins(at(15)) && !tally.check_begins(at(20)));
        assert_eq!(tally.part(at(20)), 0.375);
        assert_eq!(tally.part(at(60)), 0.5);
        // the speed is that of the reads: the time of the checksum does not count toward it
        assert_eq!((tally.speed(at(15)), tally.speed(at(60)), tally.received_in_all()), (Some(100.0), Some(100.0), 1000));
        assert_eq!(tally.left(at(20)).map(|d| d.as_secs()), Some(33));
        // the file had 1000 bytes where 1200 were expected: the whole is 1800 now
        tally.finished(1200, 1000);
        assert_eq!(tally.part(at(60)), 1000.0 / 1800.0);
        tally.read_begins(at(60));
        tally.received(800);
        tally.check_begins(at(68));
        tally.finished(800, 800);
        assert_eq!(tally.part(at(80)), 1.0);
        assert_eq!(tally.left(at(80)), Some(Duration::ZERO));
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
