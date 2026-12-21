// main.rs - the UE Smart Radio Toolkit: a program for Windows and Linux that finds UE Smart Radio and Squeezebox Radio units on the local network (or takes an address), reads each one over its Remote Login, lists them in a table, and for the radio picked shows what it has and what can be put on it: the Wi-Fi update, firmware, apps and a kernel. The program holds no package: the cards are drawn from the packages found in the data folder's `Packages` (each a zip that describes itself) and from what each package's own state script says about the radio; "Select package" lists what the folder holds for a card, and the package's installer is run by radiolink's one engine. Copies of everything an installer removes or replaces are kept in the user's data folder. A typed password stays in memory; the only thing written to disk is the last change made to each radio, in the user's data folder.
#![cfg_attr(windows, windows_subsystem = "windows")]

use eframe::egui;
use egui::{vec2, Align, Align2, Color32, FontId, Layout, RichText, Sense, Stroke};
use radiofind::Radio;
use radiolink::apps;
use radiolink::engine;
use radiolink::firmware;
use radiolink::kernel;
use radiolink::package::{self, After, Kind, Listed};
use radiolink::wifi;
use radiolink::{Identity, LinkError};
use std::net::Ipv4Addr;
use std::path::{Path, PathBuf};
use std::collections::HashMap;
use std::sync::{Arc, Mutex};
use std::sync::atomic::{AtomicBool, Ordering};
use std::time::{Duration, Instant};

const VERSION: &str = env!("CARGO_PKG_VERSION");

const INK: Color32 = Color32::from_rgb(28, 28, 27);
const INK2: Color32 = Color32::from_rgb(85, 84, 79);
const INK3: Color32 = Color32::from_rgb(138, 137, 130);
const LINE: Color32 = Color32::from_rgb(220, 218, 210);
const PAGE: Color32 = Color32::from_rgb(244, 243, 238);
const BAND: Color32 = Color32::from_rgb(250, 249, 245);
const HEAD: Color32 = Color32::from_rgb(32, 32, 31);
const HEAD2: Color32 = Color32::from_rgb(52, 52, 49);
const HEAD_INK: Color32 = Color32::from_rgb(241, 239, 232);
const ACC: Color32 = Color32::from_rgb(15, 138, 106);
const ACC_LINE: Color32 = Color32::from_rgb(159, 225, 203);
const ACC_BG: Color32 = Color32::from_rgb(227, 244, 238);
const ACC_INK: Color32 = Color32::from_rgb(8, 80, 65);
const WARN_BG: Color32 = Color32::from_rgb(250, 238, 218);
const WARN_INK: Color32 = Color32::from_rgb(154, 91, 6);
const GRAY_BG: Color32 = Color32::from_rgb(236, 234, 227);
const SEL: Color32 = Color32::from_rgb(234, 244, 240);
const RED: Color32 = Color32::from_rgb(170, 60, 40);

/// What the Toolkit knows about a radio in the table.
#[derive(Clone)]
enum Known {
    Reading,
    Read(Box<Identity>),
    PasswordNeeded,
    LoginOff,
    NotARadio,
    NoAnswer,
    Failed,
}

#[derive(Clone)]
struct Row {
    radio: Radio,
    known: Known,
    /// The password the radio was read with, in memory only.
    password: String,
    /// How many times this row's radio has been read since the row was made: when it changes, the window
    /// takes away what a finished operation left written in the radio's rows.
    reads: u32,
}

#[derive(Default)]
struct Shared {
    searching: bool,
    rows: Vec<Row>,
    /// The passwords typed in this run for radios with a password of their own (asked
    /// per radio), in memory only: a radio that refuses the password radios come with is tried
    /// with each, so one typed for a radio also opens the others that have it.
    typed: Vec<String>,
    /// The radios at work (set by the window every frame): a search or a look leaves their rows as they are.
    working: Vec<Ipv4Addr>,
    /// The radios found since the Toolkit started, each with the address it was last found at: a search
    /// asks each of them directly, so a radio that was off is found again when it is back.
    seen: Vec<([u8; 6], Ipv4Addr)>,
    /// What was last read from each radio in this run, by hardware address: a new search shows it at once
    /// and puts the new reading in its place when it comes.
    last: Vec<([u8; 6], Identity)>,
    /// The addresses the search under way has already taken up.
    started: Vec<Ipv4Addr>,
    /// The radios an action ended on before they were back: each is read again, without a search, as soon
    /// as it answers.
    awaited: Vec<Ipv4Addr>,
}

/// Whether the Toolkit asks a radio again by itself: after a radio reboots and
/// becomes available, the Toolkit searches again so that the screens update automatically.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Watch {
    /// Nothing to wait for.
    No,
    /// Read once it has been away and answers again: something on it waits for a restart.
    WhenBack,
    /// Read as soon as it answers: an action ended before it was back, or it gave no answer.
    Now,
}

/// What the watcher does with a row of the table. `awaited`: an action ended on this radio before it was back.
fn watch_of(row: &Row, awaited: bool) -> Watch {
    if awaited {
        return Watch::Now;
    }
    if row.radio.hardware[..3] != radiofind::LOGITECH_PREFIX {
        return Watch::No;
    }
    match &row.known {
        Known::NoAnswer | Known::Failed => Watch::Now,
        Known::Read(id) if id.states.values().any(|s| !s.restart.is_empty()) => Watch::WhenBack,
        _ => Watch::No,
    }
}

/// How many seconds the watcher leaves a radio alone after its `failed`th reading in a row that gave nothing: 10, 20,
/// 40, then 60. A radio that answers but cannot be read is not logged in to every five seconds.
fn watch_pause(failed: u32) -> u64 {
    (10u64 << failed.saturating_sub(1).min(3)).min(60)
}

/// What the packages folder holds: listed when the Toolkit starts and at each Search.
#[derive(Default)]
struct Folder {
    /// The packages, newest first within each kind.
    packages: Vec<Listed>,
    /// The firmware files, newest first.
    firmware: Vec<firmware::Found>,
    /// How many times the folder has been listed: a selection made before the last listing is dropped.
    listing: u64,
    /// The firmware files of that listing are in (they take longer to read than the packages).
    firmware_listed: bool,
    /// What the folder held when it was listed, to tell whether it has changed since.
    stamp: Stamp,
}

/// What tells whether a folder has changed: its files' names, sizes and times of last change, in order.
type Stamp = Vec<(String, u64, Option<std::time::SystemTime>)>;

fn folder_stamp(folder: &Path) -> Stamp {
    let mut stamp: Stamp = std::fs::read_dir(folder)
        .into_iter()
        .flatten()
        .flatten()
        .filter_map(|e| {
            let about = e.metadata().ok()?;
            about.is_file().then(|| (e.file_name().to_string_lossy().to_string(), about.len(), about.modified().ok()))
        })
        .collect();
    stamp.sort();
    stamp
}

/// A card of the radio picked that takes a package from the folder.
#[derive(Clone, Copy, PartialEq, Eq, Hash, Debug)]
enum Slot {
    Package(Kind),
    Firmware,
}

impl Slot {
    /// The name in the "Select package" list: "Wi-Fi", "Firmware", "Apps", "Kernel".
    fn name(self) -> &'static str {
        match self {
            Slot::Package(kind) => kind.name(),
            Slot::Firmware => "Firmware",
        }
    }
}

/// One line of the "Select package" list.
#[derive(Clone, PartialEq, Debug, Default)]
struct Line {
    /// What the line says at the left: "Standalone Radio Apps 1.2.3", "Modified kernel 1.2.3 (2.6.26.8-rt16 hf)".
    name: String,
    /// What it says at the right: "newest", "on this radio", "needs Toolkit 4.5.6 or newer", or nothing.
    note: String,
    /// False for a package that names a newer Toolkit than this one: grey, and it cannot be selected.
    selectable: bool,
    /// The Toolkit can install it: a package that names no newer Toolkit and holds nothing this Toolkit does not
    /// know, or a firmware made for this radio.
    valid: bool,
    /// The first valid line.
    newest: bool,
    /// It is what the radio has.
    on_radio: bool,
    path: PathBuf,
    /// Which of the package's items the line is.
    item: usize,
    version: String,
    /// What the Install button names: "1.2.2", "Modified kernel 1.2.3", "9.0.2".
    what: String,
}

/// The package selected in a card, for one radio: the line as it was in the listing it was selected from.
#[derive(Clone)]
struct Choice {
    listing: u64,
    line: Line,
}

/// The "Select package" list, open for one card.
#[derive(Clone)]
struct SelectDialog {
    slot: Slot,
    listing: u64,
    picked: Option<usize>,
}

/// One question before an install: its title, its text, the argument a yes adds to the command, and the word of no.
#[derive(Clone, PartialEq, Debug)]
struct Question {
    ask: String,
    text: String,
    argument: String,
    no: &'static str,
}

/// An install that waits for its questions, then runs.
#[derive(Clone)]
struct Pending {
    kind: Kind,
    path: PathBuf,
    command: String,
    after: After,
    version: String,
    /// The item's name when the package names its items (a kernel); empty otherwise.
    item: String,
    /// For the record of changes: "Wi-Fi update", "Standalone Radio Apps", the item's name.
    record: String,
    questions: Vec<Question>,
}

/// A Remove as the package describes it (or, with no package of that kind in the folder, as `fallback_removal`
/// gives it).
#[derive(Clone, PartialEq, Debug)]
struct Removal {
    kind: Kind,
    /// The package in the folder; none when only the installer kept on the radio can serve.
    path: Option<PathBuf>,
    run: String,
    kept: String,
    ask: String,
    ask_text: String,
    option: Option<package::RemoveOption>,
    after: After,
    record: String,
}

/// What is happening in the Wi-Fi, Apps or Kernel card of the radio picked.
#[derive(Clone)]
enum Work {
    Idle,
    /// Update or Install was pressed and the package or the radio's state has a question.
    Ask(Pending),
    /// Remove was pressed; the package's one choice, ticked or not.
    ConfirmRemove(Removal, bool),
    /// Update or Install was pressed for a package that holds something this Toolkit does not know.
    NotSupported,
    /// The message of the step under way, how far along it is (0 to 1), and when that step began.
    Running { text: String, part: f32, since: Instant },
    Done { good: bool, text: String },
}

/// The rename of the radio picked.
#[derive(Clone)]
enum RenameWork {
    Idle,
    Running(Ipv4Addr),
    Failed(Ipv4Addr, String),
}

/// What is happening in the Backup row of the radio picked.
#[derive(Clone)]
enum BackupWork {
    Idle,
    /// `restore`: the work is a Restore, which cannot be stopped.
    Running { text: String, part: f32, restore: bool },
    Done { good: bool, text: String },
}

/// The firmware file selected for a radio and then asked for, if any: it is opened and checked whole before it is sent.
enum Fw {
    None,
    Checking(String),
    Good(Box<firmware::Image>),
    Bad(String, String),
}

/// A firmware offered from this PC to one radio: the radio finds this PC as a music library and lists the
/// update in its own Settings, Advanced, Software Update menu; a person picks it with the knob. Nothing is put on the
/// radio's storage. Dropping it stops the offer.
struct Offering {
    offer: radiolink::offer::Offer,
    radio: Ipv4Addr,
    /// "Community Firmware 9.0.2"
    name: String,
    /// The radio's firmware before, so that the new one is seen after its restart.
    before: String,
    /// Set by the watcher once the radio came back.
    result: Option<(bool, String)>,
}

/// This PC's address on the network that reaches the radio (no packet is sent: a UDP socket only picks the route).
fn local_ip_for(radio: Ipv4Addr) -> Option<Ipv4Addr> {
    let s = std::net::UdpSocket::bind("0.0.0.0:0").ok()?;
    s.connect((radio, 3483)).ok()?;
    match s.local_addr().ok()?.ip() {
        std::net::IpAddr::V4(a) if !a.is_unspecified() => Some(a),
        _ => None,
    }
}

/// Installing the opened firmware file on the radio picked.
#[derive(Clone)]
enum FwSend {
    Idle,
    /// The step under way and how far along the whole install is (0 to 1).
    Installing(String, f32),
    Installed(String),
    Failed(String),
}

struct Toolkit {
    firmware: Arc<Mutex<Fw>>,
    fw_send: Arc<Mutex<FwSend>>,
    /// The firmware offered to one radio from this PC, shown in the radio's own Software Update menu.
    offer: Arc<Mutex<Option<Offering>>>,
    shared: Arc<Mutex<Shared>>,
    /// What the packages folder holds.
    folder: Arc<Mutex<Folder>>,
    /// The Wi-Fi, Apps and Kernel cards of the radio picked.
    work: Arc<Mutex<Work>>,
    apps: Arc<Mutex<Work>>,
    kernel: Arc<Mutex<Work>>,
    backup: Arc<Mutex<BackupWork>>,
    /// Set when the user presses Stop while a backup runs; checked by `radiolink::backup::backup` before each item.
    stop_backup: Arc<AtomicBool>,
    /// The package selected in each card of the radio picked, and its "Select package" list when it is open.
    choices: HashMap<Slot, Choice>,
    select: Option<SelectDialog>,
    /// A card whose list was asked for when the packages folder had changed: the list opens once the folder's
    /// listing number has passed this one. Another radio picked meanwhile drops it.
    select_wait: Option<(Slot, u64)>,
    /// UESR_FAKE_RADIO's `show.` lines (for pictures) have been done once.
    show_hook_done: bool,
    /// The "Data Folder" window, while it is open ("Change" in the bottom line; `show.data_folder=yes` of that file).
    data_window: Option<DataWindow>,
    /// A move of the data that window started, as its background thread shares it.
    data_move: Arc<Mutex<MoveState>>,
    /// The backups of the radio picked, newest first, with the radio's hardware address and how many folders
    /// there were when they were read: read again when either changes.
    backup_list: Option<(String, String, Vec<radiolink::backup::Summary>)>,
    /// The window's close was asked for while a radio works: the question is open; and the user said close.
    close_asked: bool,
    close_anyway: bool,
    /// The Restore dialog, open for one radio.
    restore_dialog: Option<RestoreDialog>,

    /// The "Restart radio" button under "About this radio": the radio whose question is open, and the radios that are
    /// restarting (None) or did not come back (the sentence).
    restart_ask: Option<Ipv4Addr>,
    restarts: Arc<Mutex<HashMap<Ipv4Addr, Option<String>>>>,
    /// The radios being read again from the arrow at the end of their line.
    refreshing: Arc<Mutex<Vec<Ipv4Addr>>>,
    /// The rows' state of every radio but the one picked, and which radio the Toolkit's own fields belong to.
    slots: HashMap<Ipv4Addr, RadioSlots>,
    /// Each radio's count of readings as the window last saw it (see `Row::reads`).
    reads_seen: HashMap<Ipv4Addr, u32>,
    current: Option<Ipv4Addr>,
    /// The test hooks' progress, and a Backup the hook has asked to start.
    test_stage: u8,
    test_backup_go: Option<Ipv4Addr>,
    test_since: Option<Instant>,
    /// UESR_SHOW_RESTORE (for pictures and tests: a radio's address) has opened its dialog once.
    restore_hook_done: bool,
    /// The name being typed for the radio picked (the Rename box is open), and the rename under way.
    renaming: Option<(Ipv4Addr, String)>,
    /// The Rename box has just opened and takes the keyboard.
    rename_focus: bool,
    rename: Arc<Mutex<RenameWork>>,
    selected: Option<Ipv4Addr>,
    adding: bool,
    address: String,
    address_error: String,
    typed_password: String,
    ctx: egui::Context,
    logo: egui::TextureHandle,
    photo: egui::TextureHandle,
}

/// The folder the program's executable is in.
fn exe_dir() -> Option<PathBuf> {
    Some(std::env::current_exe().ok()?.parent()?.to_path_buf())
}

/// Opens `folder` in the system's file manager: `explorer` on Windows, `xdg-open` elsewhere.
fn open_folder(folder: &Path) {
    let _ = if cfg!(windows) {
        std::process::Command::new("explorer").arg(folder).spawn()
    } else {
        std::process::Command::new("xdg-open").arg(folder).spawn()
    };
}

/// The rule of where the Toolkit keeps its data: the folder used when the user has chosen none, and whether portable
/// mode is on. `named` is the folder a test names (UESR_DATA_DIR), which wins over everything; `portable_file`: a
/// `portable.ini` is beside the executable, whose folder is `beside`; `appdata` is the user's application data.
/// In portable mode the folder is `Data` beside the executable and a chosen folder does not count.
fn data_rule(named: Option<&Path>, portable_file: bool, beside: &Path, appdata: Option<&Path>) -> Option<(PathBuf, bool)> {
    match named {
        Some(named) => Some((named.to_path_buf(), false)),
        None if portable_file => Some((beside.join("Data"), true)),
        None => Some((appdata?.join("Hieronymus Fox").join("UE Smart Radio Toolkit"), false)),
    }
}

/// `data_rule` of this run: the folder with no choice made (not created here), and whether portable mode is on.
fn data_base() -> Option<(PathBuf, bool)> {
    let beside = exe_dir()?;
    // for tests and pictures: UESR_DATA_DIR names the folder, so that the user's own is neither read nor written
    let named = std::env::var_os("UESR_DATA_DIR").filter(|v| !v.is_empty()).map(PathBuf::from);
    let appdata = app_data_dir();
    data_rule(named.as_deref(), beside.join("portable.ini").exists(), &beside, appdata.as_deref())
}

/// Portable mode is on: `portable.ini` is beside the executable (and no test names the folder).
fn portable_mode() -> bool {
    data_base().is_some_and(|(_, portable)| portable)
}

/// The folder for what the Toolkit keeps when the user has chosen none: `Data` beside the program when
/// `portable.ini` is there, else the user's application data.
fn default_data_dir() -> Option<PathBuf> {
    let (dir, _) = data_base()?;
    std::fs::create_dir_all(&dir).ok()?;
    Some(dir)
}

/// The user's application data directory: `APPDATA` on Windows, `XDG_DATA_HOME` (falling back to `~/.local/share`)
/// elsewhere.
fn app_data_dir() -> Option<PathBuf> {
    #[cfg(windows)]
    {
        std::env::var_os("APPDATA").map(PathBuf::from)
    }
    #[cfg(not(windows))]
    {
        std::env::var_os("XDG_DATA_HOME")
            .filter(|v| !v.is_empty())
            .map(PathBuf::from)
            .or_else(|| std::env::var_os("HOME").map(|h| PathBuf::from(h).join(".local").join("share")))
    }
}

/// The data folder of one answer of `data_rule` (the folder with no choice made, and portable mode): the user's own
/// choice when portable mode is off and `settings.ini` in that folder names one that can be made, else that folder.
/// Both are made when they are not there.
fn data_place((base, portable): (PathBuf, bool)) -> Option<PathBuf> {
    std::fs::create_dir_all(&base).ok()?;
    let chosen = if portable { None } else { std::fs::read_to_string(base.join("settings.ini")).ok() }
        .and_then(|t| t.lines().find_map(|l| l.strip_prefix("data_folder=").map(|v| PathBuf::from(v.trim()))))
        .filter(|p| !p.as_os_str().is_empty() && std::fs::create_dir_all(p).is_ok());
    Some(chosen.unwrap_or(base))
}

/// The data folder there would be with portable mode off: where the data goes when the portable checkbox is unticked.
fn data_dir_not_portable() -> Option<PathBuf> {
    let named = std::env::var_os("UESR_DATA_DIR").filter(|v| !v.is_empty()).map(PathBuf::from);
    let appdata = app_data_dir();
    data_place(data_rule(named.as_deref(), false, &exe_dir()?, appdata.as_deref())?)
}

/// The data folder in use: the user's own choice when `settings.ini` in the folder
/// above names one (`data_folder=<path>`) and it can be made, else the folder above. In portable mode it is the
/// folder above whatever a `settings.ini` there says. It holds `Packages` (the package
/// files the cards are drawn from), `Full Backup` (a radio's complete copies) and `Changes` (what
/// each package run changed, a folder per package). A `restore` folder of an earlier layout becomes `Changes\Apps` by a
/// rename.
fn data_dir() -> Option<PathBuf> {
    let dir = data_place(data_base()?)?;
    for name in ["Packages", "Full Backup", "Changes"] {
        let _ = std::fs::create_dir_all(dir.join(name));
    }
    let (old, new) = (dir.join("restore"), dir.join("Changes").join("Apps"));
    if old.is_dir() && !new.exists() {
        let _ = std::fs::rename(&old, &new);
    }
    Some(dir)
}

/// Makes `folder` the data folder from now on (nothing is moved); with none, back to the folder the program starts
/// with. False when the choice could not be written, and in portable mode, where no folder is chosen.
fn choose_data_dir(folder: Option<&std::path::Path>) -> bool {
    if portable_mode() {
        return false;
    }
    let Some(base) = default_data_dir() else { return false };
    let line = folder.map(|f| format!("data_folder={}\r\n", f.display())).unwrap_or_default();
    std::fs::write(base.join("settings.ini"), line).is_ok()
}

/// Whether a file can be made in `folder`: one is made there and taken away again, so nothing is left behind.
fn can_write(folder: &Path) -> bool {
    let probe = folder.join("portable.ini.test");
    match std::fs::OpenOptions::new().write(true).create_new(true).open(&probe) {
        Ok(file) => {
            drop(file);
            let _ = std::fs::remove_file(&probe);
            true
        }
        // one left by a run that was stopped between the two steps: it is taken away now
        Err(why) => why.kind() == std::io::ErrorKind::AlreadyExists && std::fs::remove_file(&probe).is_ok(),
    }
}

/// Switches portable mode: on makes an empty `portable.ini` in `beside` (the executable's folder), off removes
/// exactly that file; the `Data` folder and what is in it stay. False when it could not be done.
fn set_portable(beside: &Path, on: bool) -> bool {
    let file = beside.join("portable.ini");
    if on {
        std::fs::OpenOptions::new().write(true).create_new(true).open(&file).is_ok() || file.is_file()
    } else {
        std::fs::remove_file(&file).is_ok() || !file.exists()
    }
}

/// What a move of the data folder takes along: the three folders and the Toolkit's
/// own files, the record of changes and the radios it has found. `settings.ini` (it names the chosen folder and must
/// keep working) and `portable.ini` are never moved, and nothing else that lies in the folder is touched: a data
/// folder can be one that holds other things (the executable's own folder is where the Windows window opens).
const MOVED: [&str; 5] = ["Packages", "Full Backup", "Changes", "history.tsv", "radios.tsv"];

/// How a move of the data ended: the switch to the new folder was made, and something is still in the old folder.
#[derive(Clone, Copy, PartialEq, Debug)]
struct Moved {
    switched: bool,
    left: bool,
}

/// Makes `dir` and notes in `made` every folder that was not there before, the outer ones first.
fn make_dirs(dir: &Path, made: &mut Vec<PathBuf>) -> bool {
    let mut missing: Vec<PathBuf> = dir.ancestors().take_while(|p| !p.as_os_str().is_empty() && !p.exists()).map(Path::to_path_buf).collect();
    missing.reverse();
    let ok = std::fs::create_dir_all(dir).is_ok();
    made.extend(missing.into_iter().filter(|p| p.is_dir()));
    ok
}

/// Copies one file and checks the copy: written beside its place under a name ending in `.moving`, read back and
/// compared with the original byte for byte, and only then given its name. A file already at `to` is never
/// overwritten. `tick` is told of every piece written and compared. False when the copy could not be made or is not
/// equal; what was written is taken away again then.
fn copy_checked(from: &Path, to: &Path, tick: &mut dyn FnMut(u64)) -> bool {
    use std::io::{Read, Write};
    let part = PathBuf::from(format!("{}.moving", to.display()));
    let fill = |f: &mut std::fs::File, buf: &mut [u8]| -> std::io::Result<usize> {
        let mut n = 0;
        while n < buf.len() {
            match f.read(&mut buf[n..])? {
                0 => break,
                k => n += k,
            }
        }
        Ok(n)
    };
    let mut copy = || -> std::io::Result<bool> {
        if to.symlink_metadata().is_ok() {
            return Ok(false);
        }
        let (mut a, mut b) = (vec![0u8; 1 << 20], vec![0u8; 1 << 20]);
        let mut source = std::fs::File::open(from)?;
        let mut target = std::fs::File::create(&part)?;
        loop {
            let n = fill(&mut source, &mut a)?;
            if n == 0 {
                break;
            }
            target.write_all(&a[..n])?;
            tick(n as u64);
        }
        // the copy keeps the original's time
        if let Ok(when) = source.metadata().and_then(|m| m.modified()) {
            let _ = target.set_modified(when);
        }
        target.sync_all()?;
        drop(target);
        // the check: both read again from the disk and compared
        let (mut source, mut target) = (std::fs::File::open(from)?, std::fs::File::open(&part)?);
        if source.metadata()?.len() != target.metadata()?.len() {
            return Ok(false);
        }
        loop {
            let (n, m) = (fill(&mut source, &mut a)?, fill(&mut target, &mut b)?);
            if n != m || a[..n] != b[..m] {
                return Ok(false);
            }
            if n == 0 {
                break;
            }
            tick(n as u64);
        }
        drop(target);
        std::fs::rename(&part, to)?;
        Ok(true)
    };
    let ok = copy().unwrap_or(false);
    if !ok {
        let _ = std::fs::remove_file(&part);
    }
    ok
}

/// Moves the data of the folder `old` to the folder `new`, in this order: every
/// file is copied and its copy checked (`copy_checked`); then `switch` makes the new folder the data folder; only then
/// the originals are removed, and after them the folders of the old place that are empty. A file whose name is
/// already in the new folder is not copied: the one there is kept and the old one stays where it is. When a copy
/// cannot be made or the switch fails, nothing is switched, the copies made here are taken away again and every
/// original is where it was. No original is removed before its copy is checked, so a move that is cut off loses
/// nothing. `said` is told what it is on ("Full Backup, 2 of 3.": the files of that folder) and how far along it is.
fn move_data(old: &Path, new: &Path, switch: &mut dyn FnMut() -> bool, said: &dyn Fn(&str, f32)) -> Moved {
    fn walk(old: &Path, rel: &Path, group: usize, dirs: &mut Vec<PathBuf>, files: &mut Vec<(usize, PathBuf, u64)>) {
        let Ok(meta) = old.join(rel).symlink_metadata() else { return };
        if meta.is_file() {
            files.push((group, rel.to_path_buf(), meta.len()));
        } else if meta.is_dir() {
            dirs.push(rel.to_path_buf());
            let mut names: Vec<_> = std::fs::read_dir(old.join(rel)).map(|r| r.filter_map(|e| e.ok()).map(|e| e.file_name()).collect()).unwrap_or_default();
            names.sort();
            for name in names {
                walk(old, &rel.join(name), group, dirs, files);
            }
        }
    }
    // what is there, listed before anything is written
    let (mut dirs, mut files) = (Vec::new(), Vec::new());
    for (group, name) in MOVED.iter().enumerate() {
        walk(old, Path::new(name), group, &mut dirs, &mut files);
    }
    let total = (files.iter().map(|f| f.2).sum::<u64>() * 2).max(1);
    let in_group = |group: usize| files.iter().filter(|f| f.0 == group).count();
    let (mut made, mut copied, mut done) = (Vec::new(), Vec::new(), 0u64);
    let mut ok = make_dirs(new, &mut made);
    for dir in &dirs {
        ok = ok && make_dirs(&new.join(dir), &mut made);
    }
    let (mut group, mut nth) = (usize::MAX, 0);
    for (g, rel, size) in &files {
        if !ok {
            break;
        }
        nth = if *g == group { nth + 1 } else { 1 };
        group = *g;
        // the Toolkit's own two files are in no folder to name
        let what = if old.join(MOVED[group]).is_dir() { format!("{}, {} of {}.", MOVED[group], nth, in_group(group)) } else { String::new() };
        said(&what, done as f32 / total as f32);
        let to = new.join(rel);
        if to.symlink_metadata().is_ok() {
            // the file in the new folder is kept, the one in the old folder stays there
            done += size * 2;
            continue;
        }
        let before = done;
        ok = copy_checked(&old.join(rel), &to, &mut |n| {
            done += n;
            said(&what, done as f32 / total as f32);
        });
        done = before + size * 2;
        if ok {
            copied.push(rel);
        }
    }
    if ok {
        ok = switch();
    }
    if !ok {
        // not switched: the copies made here go again (each only while its original is there), and the folders made
        for rel in copied.iter().rev() {
            if old.join(rel).is_file() {
                let _ = std::fs::remove_file(new.join(rel));
            }
        }
        for dir in made.iter().rev() {
            let _ = std::fs::remove_dir(dir);
        }
        return Moved { switched: false, left: true };
    }
    said("", 1.0);
    // the originals, each one's copy checked above; then the folders of the old place, only those that are empty
    for rel in &copied {
        let _ = std::fs::remove_file(old.join(rel));
    }
    for dir in dirs.iter().rev() {
        let _ = std::fs::remove_dir(old.join(dir));
    }
    let _ = std::fs::remove_dir(old);
    Moved { switched: true, left: MOVED.iter().any(|name| old.join(name).symlink_metadata().is_ok()) }
}

/// Whether two paths are the same folder.
fn same_folder(a: &Path, b: &Path) -> bool {
    a == b || matches!((a.canonicalize(), b.canonicalize()), (Ok(x), Ok(y)) if x == y)
}

/// A move of the data, as the "Data Folder" window and its background thread share it.
#[derive(Clone, Default)]
struct MoveState {
    /// It runs: what it is on ("Full Backup, 2 of 3.", or nothing) and how far along it is (0 to 1).
    running: bool,
    what: String,
    part: f32,
    /// It has ended and the window has not taken note yet.
    ended: bool,
    /// The old folder, when something is still in it; kept until the window is closed.
    left: Option<PathBuf>,
    /// The portable switch could not be made: the executable's folder cannot be written.
    unwritable: bool,
}

/// How a move's background thread makes the new folder the data folder.
enum Switch {
    /// `settings.ini` names the folder (none: the default); the second is what it named before, for the way back.
    Choose(Option<PathBuf>, Option<PathBuf>),
    /// `portable.ini` is made or removed.
    Portable(bool),
}

/// What the "Data Folder" window is drawn from: `in_use` is the data folder in use and `default` the one used when
/// none is chosen; `beside` is the executable's folder, `portable` whether portable mode is on, `writable` whether a
/// file can be made in the executable's folder; `move_data` is the box "Move the existing data along with the folder";
/// `moving` is a move under way (what it is on, how far along); `left` is the old folder of a move that left
/// something in it.
#[derive(Clone, Copy)]
struct DataState<'a> {
    in_use: &'a Path,
    default: &'a Path,
    beside: &'a Path,
    portable: bool,
    writable: bool,
    move_data: bool,
    moving: Option<(&'a str, f32)>,
    left: Option<&'a Path>,
}


/// What the "Data Folder" window shows.
#[derive(Clone, PartialEq, Debug)]
struct DataView {
    /// The small words over the path: "Default data path" or "Data path".
    label: &'static str,
    /// The data folder in use, in the box.
    path: String,
    /// The small line under the box while a chosen folder is in use: "Default: <the default folder>".
    default_line: Option<String>,
    /// While the data is moved: the line in place of the three rows ("Moving your data. Full Backup, 2 of 3.") and
    /// how full the bar under it is.
    moving: Option<(String, f32)>,
    /// After a move that left something: the sentence where the moving line was, until the window is closed.
    left: Option<String>,
    /// The three rows are there.
    rows: bool,
    /// "Change data folder" can be pressed.
    change_enabled: bool,
    /// "Use the default" is there, and can be pressed.
    use_default: bool,
    use_default_enabled: bool,
    /// The box "Move the existing data along with the folder": ticked, and whether it can be changed.
    move_data: bool,
    move_enabled: bool,
    /// The portable checkbox: ticked, and whether it can be changed.
    portable: bool,
    portable_enabled: bool,
    /// The small line under the checkbox.
    located: String,
    /// The small line under that one when the executable's folder cannot be written.
    read_only: Option<&'static str>,
    /// "Close" can be pressed.
    close_enabled: bool,
}

/// The sentence for an executable's folder that cannot be written.
const READ_ONLY: &str = "Portable mode is unavailable because the executable is in a read-only folder.";

/// The rules of the "Data Folder" window.
fn data_view(s: &DataState) -> DataView {
    let chosen = !s.portable && s.in_use != s.default;
    let still = s.moving.is_none();
    DataView {
        label: if s.portable || chosen { "Data path" } else { "Default data path" },
        path: if s.portable { s.beside.join("Data") } else { s.in_use.to_path_buf() }.display().to_string(),
        // (no "Default:" line while the data is moved)
        default_line: (chosen && still).then(|| format!("Default: {}", s.default.display())),
        moving: s.moving.map(|(what, part)| (if what.is_empty() { "Moving your data.".to_string() } else { format!("Moving your data. {}", what) }, part.clamp(0.0, 1.0))),
        left: s.left.filter(|_| still).map(|old| format!("Couldn't move everything. What is left is still in {}.", old.display())),
        rows: still,
        change_enabled: !s.portable && still,
        use_default: chosen,
        use_default_enabled: chosen && still,
        move_data: s.move_data,
        move_enabled: still,
        portable: s.portable,
        portable_enabled: s.writable && still,
        located: format!("The executable is currently located in {}", s.beside.display()),
        read_only: (!s.writable).then_some(READ_ONLY),
        close_enabled: still,
    }
}

/// The "Data Folder" window, open: whether the executable's folder can be written (asked once, when it opens, and
/// set to no when the portable switch could not be made), and its box "Move the existing data along with the
/// folder", ticked when the window opens.
#[derive(Clone, Copy)]
struct DataWindow {
    writable: bool,
    move_data: bool,
}

impl DataWindow {
    fn open() -> DataWindow {
        DataWindow { writable: exe_dir().is_some_and(|d| can_write(&d)), move_data: true }
    }
}

/// What was asked for in the "Data Folder" window in one frame.
#[derive(Clone, PartialEq, Debug)]
enum DataAsk {
    Nothing,
    Close,
    /// "Open" of a row: that folder of the data folder.
    Open(&'static str),
    Change,
    UseDefault,
    /// The box "Move the existing data along with the folder", as it is to be.
    MoveData(bool),
    /// The portable checkbox, as it is to be.
    Portable(bool),
}

/// The folder for what one package run changes and prints: `Changes\<package>\<radio>\<when> <what>`. The
/// installer's copies of what it removed or replaced go there, and what it printed.
fn change_folder(package: &str, hardware: &str, what: &str) -> Option<PathBuf> {
    let when = chrono::Local::now().format("%Y-%m-%d %H%M%S");
    Some(data_dir()?.join("Changes").join(package).join(hardware.replace(':', "")).join(format!("{when} {what}")))
}

/// Keeps what one package run printed, in its folder: `installer.txt`.
fn record_change(folder: &Path, lines: &[String]) {
    if std::fs::create_dir_all(folder).is_ok() {
        let _ = std::fs::write(folder.join("installer.txt"), lines.join("\r\n") + "\r\n");
    }
}

/// The file UESR_FAKE_RADIO names (for tests and pictures), read: no radio and no network is touched while it is set.
fn fake_radio_file() -> Option<String> {
    let path = std::env::var_os("UESR_FAKE_RADIO").filter(|v| !v.is_empty())?;
    Some(std::fs::read_to_string(path).unwrap_or_default())
}

/// The one radio of UESR_FAKE_RADIO's file as a row that has been read: the lines a radio's reading gives
/// (`model=`, `revision=`, `firmware=`, ...), `state.<kind>.<key>=<value>` lines for what the packages' state scripts
/// would say (`state.Apps.installed=1.2.3`), and `address=` for the address shown.
fn fake_row(text: &str) -> Row {
    let mut id = Identity::from_lines(text);
    for kind in Kind::ALL {
        let prefix = format!("state.{}.", kind.name());
        let lines: Vec<&str> = text.lines().filter_map(|l| l.trim().strip_prefix(prefix.as_str())).collect();
        if !lines.is_empty() {
            id.states.insert(kind, package::parse_state(&lines.join("\n")));
        }
    }
    let value = |key: &str| text.lines().find_map(|l| l.trim().strip_prefix(key).and_then(|v| v.strip_prefix('='))).map(|v| v.trim().to_string());
    let address = value("address").and_then(|a| a.parse().ok()).unwrap_or(Ipv4Addr::new(192, 168, 1, 85));
    let hardware = radiofind::parse_hardware(&id.hardware_address).unwrap_or([0; 6]);
    Row { radio: Radio { address, hardware, answered_discovery: true, remote_login: true, ssh_banner: String::new() }, known: Known::Read(Box::new(id)), password: String::new(), reads: 0 }
}


// ---- what the cards, the "Select package" list and the list of radios say ------------------------------
// Plain functions, so that each case is tested without a window.

/// Whether the Toolkit can install this package: it names no newer Toolkit and holds nothing this Toolkit does not know.
fn valid(p: &Listed) -> bool {
    !p.needs_toolkit && !p.description.unknown
}

/// The newest package of a kind the Toolkit can install; its state script is the one radios are read with, and its
/// description says how a Remove is done.
fn newest_valid(kind: Kind, packages: &[Listed]) -> Option<&Listed> {
    packages.iter().find(|p| p.description.kind == kind && valid(p))
}

/// What `radiolink::set_state_scripts` is given each time the folder is listed.
fn state_scripts(packages: &[Listed]) -> Vec<(Kind, Vec<u8>, bool)> {
    Kind::ALL.into_iter().filter_map(|kind| newest_valid(kind, packages).map(|p| (kind, p.state_script.clone(), p.description.slow))).collect()
}

/// "Update available": the folder holds a package of this kind that the Toolkit can install, for this radio, newer
/// than what is installed. Where a version number cannot say so (a kernel), the package's own state says it
/// (`update=yes`: the package holds a newer build of what the radio has), and a valid package of the kind must be in
/// the folder.
fn update_available(kind: Kind, state: Option<&package::State>, packages: &[Listed]) -> bool {
    state.is_some_and(|s| {
        let newer = !s.installed.is_empty() && packages.iter().any(|p| p.description.kind == kind && valid(p) && package::newer(&p.description.version, &s.installed));
        s.fits && (newer || (s.update && newest_valid(kind, packages).is_some()))
    })
}

/// The same for firmware: a file in the folder made for this radio and newer than the radio's.
fn firmware_update(id: &Identity, found: &[firmware::Found]) -> bool {
    found.iter().any(|f| f.fits(id) && package::newer(&f.version, &id.firmware))
}

/// A firmware version by the name the Toolkit gives firmware files: "Community Firmware 9.0.2".
fn firmware_name(version: &str) -> String {
    firmware::Image { file_name: String::new(), machine: String::new(), version: version.to_string(), revisions: Vec::new(), size: 0, kernel_size: 0, root_size: 0, data: Arc::new(Vec::new()) }.name()
}

/// An item's name without what stands in brackets after it: "Modified kernel 1.2.3 (2.6.26.8-rt16 hf)" gives
/// "Modified kernel 1.2.3".
fn short_item(name: &str) -> String {
    name.split(" (").next().unwrap_or(name).trim().to_string()
}

/// Sets what each line says at the right. The first valid line is the newest; the first line that is what the radio
/// has says so (also when it is the newest: one line says one thing).
fn note_lines(mut lines: Vec<Line>, needs: &[String]) -> Vec<Line> {
    if let Some(first) = lines.iter_mut().find(|l| l.valid) {
        first.newest = true;
    }
    let mut said = false;
    for (line, needs) in lines.iter_mut().zip(needs) {
        if !line.selectable {
            line.on_radio = false;
            line.note = format!("needs Toolkit {} or newer", needs);
        } else if line.on_radio && !said {
            said = true;
            line.note = "on this radio".to_string();
        } else {
            line.on_radio = false;
            if line.newest {
                line.note = "newest".to_string();
            }
        }
    }
    lines
}

/// The lines of the "Select package" list of a Wi-Fi, Apps or Kernel card: one per thing a package of that kind
/// installs, newest first.
fn package_lines(kind: Kind, state: Option<&package::State>, packages: &[Listed]) -> Vec<Line> {
    let mut lines = Vec::new();
    let mut needs = Vec::new();
    for p in packages.iter().filter(|p| p.description.kind == kind) {
        let d = &p.description;
        for (i, ((name, _), item)) in p.lines().into_iter().zip(&d.install.items).enumerate() {
            let on_radio = state.is_some_and(|s| if item.name.is_empty() { !s.installed.is_empty() && s.installed == d.version } else { s.current == item.name });
            let what = if item.name.is_empty() { d.version.clone() } else { short_item(&item.name) };
            lines.push(Line { name, note: String::new(), selectable: !p.needs_toolkit, valid: valid(p), newest: false, on_radio, path: p.path.clone(), item: i, version: d.version.clone(), what });
            needs.push(d.toolkit.clone());
        }
    }
    note_lines(lines, &needs)
}

/// The lines of the Firmware card's list: one per firmware file, newest first.
fn firmware_lines(id: &Identity, found: &[firmware::Found]) -> Vec<Line> {
    let lines: Vec<Line> = found
        .iter()
        .map(|f| Line {
            name: f.name.clone(),
            note: String::new(),
            selectable: true,
            valid: f.fits(id),
            newest: false,
            on_radio: f.version.trim() == id.firmware.trim(),
            path: f.path.clone(),
            item: 0,
            version: f.version.clone(),
            what: f.version.split_whitespace().next().unwrap_or("").to_string(),
        })
        .collect();
    let needs = vec![String::new(); lines.len()];
    note_lines(lines, &needs)
}

/// The line first selected when the list opens: the newest valid one.
fn first_pick(lines: &[Line]) -> Option<usize> {
    lines.iter().position(|l| l.newest)
}

/// The words of the button a selection adds to its card: "Update" when the newest valid package was selected and it
/// is newer than what the radio has (by its version, or by the state's own `update`), else "Install" with what was
/// selected.
fn action_label(line: &Line, installed: &str, update: bool) -> String {
    if line.newest && (update || (!installed.is_empty() && package::newer(&line.version, installed))) {
        "Update".to_string()
    } else {
        format!("Install {}", line.what)
    }
}

/// THE FALLBACK, the one place a package's words stay in the program: how a Remove is done for a Wi-Fi or Apps
/// package that was installed before packages described themselves. Such a package keeps its installer on the radio
/// and no description beside it; these are the commands and the questions the window had for it. It is used
/// only when neither the folder holds a valid package of that kind nor the radio keeps a description (`Identity.kept`).
fn fallback_removal(kind: Kind) -> Option<Removal> {
    let (kept, ask, ask_text, record) = match kind {
        Kind::Wifi => ("/etc/ar6000/install.sh", "Remove the Wi-Fi update?", "The radio will restart.", "Wi-Fi update"),
        Kind::Apps => ("/etc/standaloneradioapps/install.sh", "Remove Standalone Radio Apps?", "Deletes the apps, your stations and their settings. The radio restarts twice.", "Standalone Radio Apps"),
        Kind::Kernel => return None,
    };
    kind.kept_folder()?;
    Some(Removal { kind, path: None, run: "sh install.sh --uninstall".to_string(), kept: kept.to_string(), ask: ask.to_string(), ask_text: ask_text.to_string(), option: None, after: After::Restart, record: record.to_string() })
}

/// What a package is called in the record of changes ("Last change"): the card's own name for the Wi-Fi update,
/// else the package's name.
fn record_name(d: &package::Description) -> String {
    if d.kind == Kind::Wifi { "Wi-Fi update".to_string() } else { d.name.clone() }
}

/// How this radio's package of a kind is removed; none when nothing is there to remove or nothing says how. A
/// package that is installed can be removed whether or not it still fits the radio (a radio whose firmware changed).
/// Who says how, in this order: the newest valid package of that kind in the folder; the description the installed
/// package keeps on the radio; for a package from before descriptions, `fallback_removal`.
fn removal(kind: Kind, id: &Identity, packages: &[Listed]) -> Option<Removal> {
    let s = id.states.get(&kind)?;
    if s.installed.is_empty() && !s.removable {
        return None;
    }
    let by = |d: &package::Description, path: Option<PathBuf>| {
        d.remove.as_ref().map(|r| Removal { kind, path, run: r.run.clone(), kept: r.kept.clone(), ask: r.ask.clone(), ask_text: r.ask_text.clone(), option: r.option.clone(), after: r.after, record: record_name(d) })
    };
    match (newest_valid(kind, packages), id.kept.get(&kind)) {
        (Some(p), _) => by(&p.description, Some(p.path.clone())),
        (None, Some(d)) => by(d, None),
        (None, None) => fallback_removal(kind),
    }
}

/// The Remove command: `{option}` is the option's argument when it is ticked and nothing when not.
fn remove_command(r: &Removal, ticked: bool) -> String {
    let argument = r.option.as_ref().filter(|_| ticked).map(|o| o.argument.as_str()).unwrap_or("");
    r.run.replace("{option}", argument).split_whitespace().collect::<Vec<_>>().join(" ")
}

/// The package's own sentence for a Remove that was done with its choice ticked; empty when the choice was not
/// ticked or the package gives none.
fn done_sentence(r: &Removal, ticked: bool) -> String {
    r.option.as_ref().filter(|_| ticked).map(|o| o.done.clone()).unwrap_or_default()
}

/// The questions before an install, in order: the package's own (`{item}` is the line's name), then the one the
/// radio's state asks for, whose yes adds its argument to the command.
fn questions(d: &package::Description, line_name: &str, state: Option<&package::State>) -> Vec<Question> {
    let mut out = Vec::new();
    if !d.install.ask.is_empty() {
        out.push(Question { ask: d.install.ask.replace("{item}", line_name), text: d.install.ask_text.replace("{item}", line_name), argument: String::new(), no: "Not now" });
    }
    if let Some((argument, ask, text)) = state.and_then(|s| s.confirm_install.clone()) {
        out.push(Question { ask, text, argument, no: "Cancel" });
    }
    out
}

/// The folder under `Changes` for a kind's runs, named by the kind.
fn changes_name(kind: Kind) -> &'static str {
    match kind {
        Kind::Wifi => "Wifi",
        Kind::Apps => "Apps",
        Kind::Kernel => "Kernel",
    }
}

/// What pressing the button of a selection starts: the package's command for the line selected, with the argument
/// the radio's state adds without asking, and the questions to ask first. None for a package the Toolkit cannot
/// install (it holds something this Toolkit does not know): nothing is installed, and the card says so.
fn pending(kind: Kind, line: &Line, state: Option<&package::State>, packages: &[Listed]) -> Option<Pending> {
    let p = packages.iter().find(|p| p.description.kind == kind && p.path == line.path).filter(|p| valid(p))?;
    let d = &p.description;
    let item = d.install.items.get(line.item)?;
    Some(Pending {
        kind,
        path: p.path.clone(),
        command: with_argument(&item.command, state.map(|s| s.add_install.as_str()).unwrap_or("")),
        after: d.install.after,
        version: d.version.clone(),
        item: item.name.clone(),
        record: if item.name.is_empty() { record_name(d) } else { item.name.clone() },
        questions: questions(d, &line.name, state),
    })
}

/// A command with one more argument; an empty argument adds nothing.
fn with_argument(command: &str, argument: &str) -> String {
    if argument.trim().is_empty() { command.to_string() } else { format!("{} {}", command, argument.trim()) }
}

/// What a card shows of a radio that is read and free: its sentence and its buttons, left to right "Remove",
/// "Select package", then the button of a selection.
#[derive(Clone, PartialEq, Debug, Default)]
struct Card {
    text: String,
    /// False: the card has no button at all (not for this radio and nothing of the package on it).
    open: bool,
    remove: bool,
    select: bool,
    /// The words of the button a selection added; none before a selection.
    action: Option<String>,
    /// The item that is on the radio and is used after a restart: the card has the Restart button alone.
    restart: Option<String>,
}

/// The Wi-Fi, Apps or Kernel card of the radio `id` (what the package's state script said about it is in
/// `id.states`). `chosen`: the line selected in this card.
fn package_card(kind: Kind, id: &Identity, packages: &[Listed], chosen: Option<&Line>) -> Card {
    let state = id.states.get(&kind);
    let Some(s) = state else {
        // nothing could be asked: no package of this kind in the folder and none kept on the radio
        let unread = kind == Kind::Kernel && id.states_unread;
        let text = match kind {
            Kind::Kernel if unread => "One moment.".to_string(),
            // with no kernel package to ask, the Toolkit's own few facts name the kernel;
            // a kernel they do not know gets no sentence
            Kind::Kernel => radiolink::kernel::name(id).map(|name| format!("{} is installed.", name)).unwrap_or_default(),
            _ => "Not installed.".to_string(),
        };
        return Card { text, open: true, select: !unread, action: chosen.map(|l| action_label(l, "", false)), ..Card::default() };
    };
    if !s.fits {
        // not for this radio: the package's own sentence, nothing to select or install; what is installed can
        // still be removed
        let remove = removal(kind, id, packages).is_some();
        return Card { text: s.why.clone(), open: remove, remove, ..Card::default() };
    }
    if !s.restart.is_empty() {
        return Card { text: format!("The {} is on this radio. It is used after the radio restarts.", s.restart), open: true, restart: Some(s.restart.clone()), ..Card::default() };
    }
    let mut text = if !s.status.is_empty() {
        s.status.clone()
    } else if !s.installed.is_empty() {
        format!("Version {} is installed.", s.installed)
    } else if !s.current.is_empty() {
        format!("{} is installed.", s.current)
    } else if kind == Kind::Kernel {
        String::new()
    } else {
        "Not installed.".to_string()
    };
    if update_available(kind, state, packages) {
        text = format!("{} Update available.", text).trim().to_string();
    }
    Card { text, open: true, remove: removal(kind, id, packages).is_some(), select: true, action: chosen.map(|l| action_label(l, &s.installed, s.update)), restart: None }
}

/// The Firmware card's sentence and the button of a selection ("Select package" is always there).
fn firmware_card(id: &Identity, found: &[firmware::Found], chosen: Option<&Line>) -> (String, Option<String>) {
    let mut text = format!("{} is installed.", firmware_name(&id.firmware));
    if firmware_update(id, found) {
        text.push_str(" Update available.");
    }
    (text, chosen.map(|l| action_label(l, &id.firmware, false)))
}

/// What the list of radios says of a kind for a radio that is read: "Update available", else the version that is
/// installed, else "Not installed"; "Not supported" where the package is not for this radio. With the tone of its
/// pill: 0 grey, 1 green, 2 amber.
fn list_label(kind: Kind, state: Option<&package::State>, packages: &[Listed]) -> (String, u8) {
    match state {
        Some(s) if !s.fits => ("Not supported".to_string(), 0),
        Some(_) if update_available(kind, state, packages) => ("Update available".to_string(), 2),
        Some(s) if !s.installed.is_empty() => (s.installed.clone(), 1),
        _ => ("Not installed".to_string(), 0),
    }
}


/// The list's Firmware label, in the style of the Wi-Fi and Apps labels: "Update available" when the folder holds a firmware file made for this radio
/// and newer than the radio's, else the radio's version. With the tone of its pill, as `list_label`.
fn firmware_label(id: &Identity, found: &[firmware::Found]) -> (String, u8) {
    if firmware_update(id, found) {
        ("Update available".to_string(), 2)
    } else {
        (id.firmware.split_whitespace().next().unwrap_or("").to_string(), 1)
    }
}

/// The list's Kernel label, the same way: "Update available" when the Kernel card says so, else the kernel's number.
fn kernel_label(id: &Identity, packages: &[Listed]) -> (String, u8) {
    if update_available(Kind::Kernel, id.states.get(&Kind::Kernel), packages) {
        ("Update available".to_string(), 2)
    } else {
        (kernel::number(id), 1)
    }
}

/// What a finished install says, from the radio as it was read afterward: the words and whether it went well; none
/// when the card's own sentence says it (an item that waits for a restart the Toolkit did not make, or a state the
/// Toolkit has no words for).
fn install_result(p: &Pending, state: Option<&package::State>) -> Option<(bool, String)> {
    let s = state?;
    if !p.item.is_empty() {
        // a named item (a kernel): the radio runs it; or it was restarted for it and came back on another
        return if s.current == p.item {
            Some((true, format!("Done. This radio now runs the {}.", p.item)))
        } else if p.after == After::Restart {
            Some((false, format!("The {} is on the radio, but the radio did not start on it. Turn the radio off and on, then search again.", p.item)))
        } else {
            None
        };
    }
    if s.installed != p.version {
        return None;
    }
    // the package's own sentence when what it installed is not in use ("... installed but not running. Restart the radio.")
    Some(if s.status.is_empty() { (true, format!("Installed version {}.", p.version)) } else { (false, s.status.clone()) })
}

/// What a finished Remove says: "Removed.", or the package's own sentence (`done`, see `done_sentence`) when it has
/// one for this Remove; none when the radio still has something of the package (the card says what).
fn remove_result(state: Option<&package::State>, done: &str) -> Option<(bool, String)> {
    match state {
        Some(s) if !s.installed.is_empty() || s.removable => None,
        _ => Some((true, if done.is_empty() { "Removed.".to_string() } else { done.to_string() })),
    }
}


/// The Windows window for choosing a folder, opened in `start`; none when the user closes it without choosing.
/// The window is Windows' own file window in its pick-a-folder form (IFileOpenDialog with FOS_PICKFOLDERS), because that
/// one can be told where to open: `IFileDialog::SetFolder` is the call that sets the start folder. (The tree window,
/// SHBrowseForFolder, shows no hidden folder, and the data folder is under one, AppData.)
/// On other systems the desktop's helper program shows its folder window (`zenity`, then `kdialog`); where neither
/// is installed no folder is picked, and `UESR_DATA_DIR` or `settings.ini` names the folder instead.
fn pick_folder(title: &str, start: Option<&Path>) -> Option<PathBuf> {
    #[cfg(windows)]
    {
        use std::ffi::{c_void, OsStr};
        use std::os::windows::ffi::OsStrExt;
        use std::ptr::null_mut;
        #[repr(C)]
        struct Guid(u32, u16, u16, [u8; 8]);
        #[link(name = "ole32")]
        extern "system" {
            fn CoInitializeEx(reserved: *mut c_void, model: u32) -> i32;
            fn CoUninitialize();
            fn CoCreateInstance(class: *const Guid, outer: *mut c_void, context: u32, interface: *const Guid, out: *mut *mut c_void) -> i32;
            fn CoTaskMemFree(p: *mut c_void);
        }
        #[link(name = "shell32")]
        extern "system" {
            fn SHCreateItemFromParsingName(path: *const u16, bind: *mut c_void, interface: *const Guid, out: *mut *mut c_void) -> i32;
        }
        // CLSID_FileOpenDialog, IID_IFileOpenDialog, IID_IShellItem
        const FILE_OPEN_DIALOG: Guid = Guid(0xDC1C_5A9C, 0xE88A, 0x4DDE, [0xA5, 0xA1, 0x60, 0xF8, 0x2A, 0x20, 0xAE, 0xF7]);
        const I_FILE_OPEN_DIALOG: Guid = Guid(0xD57C_7288, 0xD4AD, 0x4768, [0xBE, 0x02, 0x9D, 0x96, 0x95, 0x32, 0xD9, 0x60]);
        const I_SHELL_ITEM: Guid = Guid(0x4382_6D1E, 0xE718, 0x42EE, [0xBC, 0x55, 0xA1, 0xE2, 0x61, 0xC3, 0x7B, 0xFE]);
        /// The method at `index` of a COM object's table. IFileDialog: 3 Show, 9 SetOptions, 12 SetFolder, 17 SetTitle,
        /// 20 GetResult; IShellItem: 5 GetDisplayName; every object: 2 Release.
        unsafe fn method(object: *mut c_void, index: usize) -> *const c_void {
            *(*(object as *const *const *const c_void)).add(index)
        }
        unsafe fn release(object: *mut c_void) {
            let f: unsafe extern "system" fn(*mut c_void) -> u32 = std::mem::transmute(method(object, 2));
            f(object);
        }
        let wide = |s: &OsStr| -> Vec<u16> { s.encode_wide().chain(std::iter::once(0)).collect() };
        let (title, start) = (wide(OsStr::new(title)), start.map(|p| wide(p.as_os_str())));
        let mut chosen = None;
        unsafe {
            // apartment threaded, as the window's own thread is; an answer below 0 means COM is up in another way already
            let init = CoInitializeEx(null_mut(), 0x2);
            let mut dialog: *mut c_void = null_mut();
            if CoCreateInstance(&FILE_OPEN_DIALOG, null_mut(), 1, &I_FILE_OPEN_DIALOG, &mut dialog) >= 0 && !dialog.is_null() {
                let show: unsafe extern "system" fn(*mut c_void, isize) -> i32 = std::mem::transmute(method(dialog, 3));
                let set_options: unsafe extern "system" fn(*mut c_void, u32) -> i32 = std::mem::transmute(method(dialog, 9));
                let set_folder: unsafe extern "system" fn(*mut c_void, *mut c_void) -> i32 = std::mem::transmute(method(dialog, 12));
                let set_title: unsafe extern "system" fn(*mut c_void, *const u16) -> i32 = std::mem::transmute(method(dialog, 17));
                let get_result: unsafe extern "system" fn(*mut c_void, *mut *mut c_void) -> i32 = std::mem::transmute(method(dialog, 20));
                // FOS_PICKFOLDERS | FOS_FORCEFILESYSTEM: folders only, real ones
                set_options(dialog, 0x20 | 0x40);
                set_title(dialog, title.as_ptr());
                if let Some(start) = &start {
                    let mut item: *mut c_void = null_mut();
                    if SHCreateItemFromParsingName(start.as_ptr(), null_mut(), &I_SHELL_ITEM, &mut item) >= 0 && !item.is_null() {
                        // where the window opens
                        set_folder(dialog, item);
                        release(item);
                    }
                }
                if show(dialog, 0) >= 0 {
                    let mut item: *mut c_void = null_mut();
                    if get_result(dialog, &mut item) >= 0 && !item.is_null() {
                        let get_name: unsafe extern "system" fn(*mut c_void, u32, *mut *mut u16) -> i32 = std::mem::transmute(method(item, 5));
                        let mut name: *mut u16 = null_mut();
                        // SIGDN_FILESYSPATH
                        if get_name(item, 0x8005_8000, &mut name) >= 0 && !name.is_null() {
                            let len = (0..).take_while(|i| *name.add(*i) != 0).count();
                            chosen = Some(PathBuf::from(String::from_utf16_lossy(std::slice::from_raw_parts(name, len))));
                            CoTaskMemFree(name as *mut c_void);
                        }
                        release(item);
                    }
                }
                release(dialog);
            }
            if init >= 0 {
                CoUninitialize();
            }
        }
        chosen
    }
    #[cfg(not(windows))]
    {
        // the desktop's own helper is asked for its folder window: GNOME's (zenity), then KDE's (kdialog). One that
        // is not installed cannot be started, and the next is tried; with neither, no folder is picked.
        let start = start.map(Path::to_path_buf).or_else(|| std::env::var_os("HOME").map(PathBuf::from)).unwrap_or_default();
        let mut zenity = std::process::Command::new("zenity");
        zenity.args(["--file-selection", "--directory", "--title", title]).arg(format!("--filename={}/", start.display()));
        let mut kdialog = std::process::Command::new("kdialog");
        kdialog.arg("--getexistingdirectory").arg(&start).args(["--title", title]);
        [zenity, kdialog].into_iter().find_map(folder_from).flatten()
    }
}

/// Runs one helper program that shows a folder window and prints the folder picked. None: the program could not be
/// started (it is not installed). Some(None): it ran and no folder was picked (the window was closed). Otherwise the
/// folder, which is the one line it printed.
#[cfg(not(windows))]
fn folder_from(mut ask: std::process::Command) -> Option<Option<PathBuf>> {
    let out = ask.output().ok()?;
    let chosen = String::from_utf8_lossy(&out.stdout).trim_end_matches(['\r', '\n']).to_string();
    Some((out.status.success() && !chosen.is_empty()).then(|| PathBuf::from(chosen)))
}

/// Adds one line to the record of changes: the radio's hardware address, then what was done and when.
fn remember(hardware: &str, what: &str) {
    if let Some(dir) = data_dir() {
        use std::io::Write;
        let when = chrono::Local::now().format("%B %-d at %-I:%M %p");
        if let Ok(mut f) = std::fs::OpenOptions::new().create(true).append(true).open(dir.join("history.tsv")) {
            let _ = writeln!(f, "{}\t{}, {}", hardware, what, when);
        }
    }
}

/// The radios this PC has found before, for a search to ask directly: those of `radios.tsv` (hardware
/// address, then the address last found at; written after every search) and those of the record of changes
/// (hardware address only).
fn radios_on_record() -> Vec<([u8; 6], Option<Ipv4Addr>)> {
    let Some(dir) = data_dir() else { return Vec::new() };
    let mut found: Vec<([u8; 6], Option<Ipv4Addr>)> = Vec::new();
    for line in std::fs::read_to_string(dir.join("radios.tsv")).unwrap_or_default().lines() {
        if let Some((h, a)) = line.split_once('\t') {
            if let (Some(m), Ok(a)) = (radiofind::parse_hardware(h), a.trim().parse::<Ipv4Addr>()) {
                if !found.iter().any(|(k, _)| *k == m) {
                    found.push((m, Some(a)));
                }
            }
        }
    }
    for line in std::fs::read_to_string(dir.join("history.tsv")).unwrap_or_default().lines() {
        if let Some(m) = line.split_once('\t').and_then(|(h, _)| radiofind::parse_hardware(h)) {
            if !found.iter().any(|(k, _)| *k == m) {
                found.push((m, None));
            }
        }
    }
    found
}

/// Keeps where each radio was last found (`radios.tsv`), so that the next start of the Toolkit can ask it there.
fn record_radios(seen: &[([u8; 6], Ipv4Addr)]) {
    if let Some(dir) = data_dir() {
        let mut all = radios_on_record();
        for (m, a) in seen {
            match all.iter_mut().find(|(k, _)| k == m) {
                Some(entry) => entry.1 = Some(*a),
                None => all.push((*m, Some(*a))),
            }
        }
        let text: String = all
            .iter()
            .filter_map(|(m, a)| a.map(|a| format!("{}\t{}\n", m.iter().map(|b| format!("{:02X}", b)).collect::<Vec<_>>().join(":"), a)))
            .collect();
        let _ = std::fs::write(dir.join("radios.tsv"), text);
    }
}

fn last_change(hardware: &str) -> Option<String> {
    let text = std::fs::read_to_string(data_dir()?.join("history.tsv")).ok()?;
    text.lines().rev().find_map(|l| l.split_once('\t').filter(|(h, _)| *h == hardware).map(|(_, w)| w.to_string()))
}

/// A built-in picture as a texture; with `cut`, the plain white around the subject (reached from the four corners)
/// is made clear, so the picture sits on any background.
fn texture(ctx: &egui::Context, name: &str, bytes: &[u8], cut: bool) -> egui::TextureHandle {
    let mut img = image::load_from_memory(bytes).expect("a built-in picture").to_rgba8();
    let (w, h) = (img.width(), img.height());
    if cut {
        let white = |p: &image::Rgba<u8>| p.0[0] > 236 && p.0[1] > 236 && p.0[2] > 236 && p.0[3] > 0;
        let mut todo = vec![(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)];
        while let Some((x, y)) = todo.pop() {
            if white(img.get_pixel(x, y)) {
                img.put_pixel(x, y, image::Rgba([255, 255, 255, 0]));
                if x > 0 { todo.push((x - 1, y)); }
                if y > 0 { todo.push((x, y - 1)); }
                if x + 1 < w { todo.push((x + 1, y)); }
                if y + 1 < h { todo.push((x, y + 1)); }
            }
        }
    }
    ctx.load_texture(name, egui::ColorImage::from_rgba_unmultiplied([w as usize, h as usize], img.as_raw()), egui::TextureOptions::LINEAR)
}

fn picture(tex: &egui::TextureHandle, height: f32) -> egui::Image<'static> {
    let s = tex.resolution_vec2();
    egui::Image::new(egui::load::SizedTexture::new(tex.id(), vec2(s.x * height / s.y, height)))
}

fn main_button(ui: &mut egui::Ui, text: &str) -> egui::Response {
    ui.add(egui::Button::new(RichText::new(text).color(Color32::WHITE).strong()).fill(ACC).min_size(vec2(96.0, 34.0)).corner_radius(6))
}

/// A button of a card: "Remove" and "Select package" plain and as wide as each other, the button of a
/// selection green and as wide as its words.
fn card_button(ui: &mut egui::Ui, text: &str, main: bool) -> egui::Response {
    let label = RichText::new(text).color(if main { Color32::WHITE } else { INK });
    let button = if main { egui::Button::new(label.strong()).fill(ACC) } else { egui::Button::new(label).fill(Color32::WHITE).stroke(Stroke::new(1.0, Color32::from_rgb(180, 178, 169))) };
    ui.add(button.min_size(vec2(CARD_BUTTON, 34.0)).corner_radius(6))
}

/// The least width of a card's button, and the room `text` takes as one.
const CARD_BUTTON: f32 = 100.0;

fn card_button_width(ui: &egui::Ui, text: &str) -> f32 {
    let font = egui::TextStyle::Button.resolve(ui.style());
    let words = ui.painter().layout_no_wrap(text.to_string(), font, INK).size().x;
    (words + 2.0 * ui.spacing().button_padding.x).max(CARD_BUTTON) + ui.spacing().item_spacing.x
}

/// The room the Backup row keeps for its Stop button while a backup runs: the button's least width and a gap.
const STOP_ROOM: f32 = 110.0;

fn plain_button(ui: &mut egui::Ui, text: &str) -> egui::Response {
    ui.add(egui::Button::new(RichText::new(text).color(INK)).fill(Color32::WHITE).stroke(Stroke::new(1.0, Color32::from_rgb(180, 178, 169))).min_size(vec2(96.0, 34.0)).corner_radius(6))
}

fn head_button(ui: &mut egui::Ui, text: &str, enabled: bool) -> egui::Response {
    ui.add_enabled(enabled, egui::Button::new(RichText::new(text).color(HEAD_INK)).fill(HEAD2).stroke(Stroke::new(1.0, Color32::from_rgb(68, 68, 65))).min_size(vec2(0.0, 32.0)).corner_radius(6))
}

/// The Restore dialog of one radio: the backup picked (0 is the newest) and the parts ticked.
#[derive(Clone)]
struct RestoreDialog {
    hardware: String,
    picked: usize,
    parts: radiolink::restore::Parts,
}

/// What one radio's rows are doing (radios can be changed while one works, one operation per
/// radio). The window works on the radio picked through the Toolkit's own fields; picking another radio puts those
/// into this, keyed by the radio's address, and takes that radio's out. A background thread holds its own radio's handles
/// from its start, so it goes on writing there while another radio is picked.
struct RadioSlots {
    work: Arc<Mutex<Work>>,
    apps: Arc<Mutex<Work>>,
    kernel: Arc<Mutex<Work>>,
    backup: Arc<Mutex<BackupWork>>,
    firmware: Arc<Mutex<Fw>>,
    fw_send: Arc<Mutex<FwSend>>,
    choices: HashMap<Slot, Choice>,
    select: Option<SelectDialog>,
    restore_dialog: Option<RestoreDialog>,
}

impl RadioSlots {
    fn fresh() -> RadioSlots {
        RadioSlots {
            work: Arc::new(Mutex::new(Work::Idle)),
            apps: Arc::new(Mutex::new(Work::Idle)),
            kernel: Arc::new(Mutex::new(Work::Idle)),
            backup: Arc::new(Mutex::new(BackupWork::Idle)),
            firmware: Arc::new(Mutex::new(Fw::None)),
            fw_send: Arc::new(Mutex::new(FwSend::Idle)),
            choices: HashMap::new(),
            select: None,
            restore_dialog: None,
        }
    }

    /// The operation running on this radio, in a few words, and how far along it is; none when the radio is free.
    fn running(&self) -> Option<(&'static str, f32)> {
        running_of(&self.work, &self.apps, &self.kernel, &self.backup, &self.fw_send)
    }
}

fn running_of(work: &Mutex<Work>, apps: &Mutex<Work>, kernel: &Mutex<Work>, backup: &Mutex<BackupWork>, fw: &Mutex<FwSend>) -> Option<(&'static str, f32)> {
    if let BackupWork::Running { part, restore, .. } = &*backup.lock().unwrap() {
        return Some((if *restore { "Restoring" } else { "Backing up" }, *part));
    }
    if let Work::Running { part, .. } = &*work.lock().unwrap() {
        return Some(("Updating Wi-Fi", *part));
    }
    if let Work::Running { part, .. } = &*apps.lock().unwrap() {
        return Some(("Working on apps", *part));
    }
    if let Work::Running { part, .. } = &*kernel.lock().unwrap() {
        return Some(("Installing kernel", *part));
    }
    if let FwSend::Installing(_, part) = &*fw.lock().unwrap() {
        return Some(("Installing firmware", *part));
    }
    None
}

/// Puts the rows' state of the radio that was picked (`current`) away, `here`, and gives back the state of the radio
/// now picked (`selected`): its own when it had one, else a fresh one.
fn swap_slots(map: &mut HashMap<Ipv4Addr, RadioSlots>, current: Option<Ipv4Addr>, selected: Option<Ipv4Addr>, here: RadioSlots) -> RadioSlots {
    if let Some(a) = current {
        map.insert(a, here);
    }
    selected.and_then(|a| map.remove(&a)).unwrap_or_else(RadioSlots::fresh)
}

/// The question when the window is closed while a radio works: `what` is "<name> is still backing up".
/// Returns (keep the window open, close anyway).
fn close_modal(ctx: &egui::Context, what: &str) -> (bool, bool) {
    let (mut keep, mut close) = (false, false);
    let modal = egui::Modal::new(egui::Id::unique("close_question"))
        .frame(egui::Frame::NONE.fill(Color32::WHITE).corner_radius(14).inner_margin(egui::Margin::same(24)))
        .show(ctx, |ui| {
            ui.set_width(420.0);
            ui.add(egui::Label::new(RichText::new(what).size(18.0).strong().color(INK)).wrap());
            ui.add_space(4.0);
            ui.label(RichText::new("Closing the Toolkit now stops it partway.").size(13.0).color(INK2));
            ui.add_space(18.0);
            ui.with_layout(Layout::right_to_left(Align::Center), |ui| {
                keep = main_button(ui, "Keep open").clicked();
                close = ui.add(egui::Button::new(RichText::new("Close anyway").color(RED)).fill(Color32::WHITE).stroke(Stroke::new(1.0, Color32::from_rgb(180, 178, 169))).min_size(vec2(96.0, 34.0)).corner_radius(6)).clicked();
            });
        });
    (keep || modal.should_close(), close)
}

/// The question of the "Restart radio" button: "Restart <name>?". Returns (restart, close without restarting).
fn restart_modal(ctx: &egui::Context, name: &str) -> (bool, bool) {
    let (mut yes, mut no) = (false, false);
    let modal = egui::Modal::new(egui::Id::unique("restart_question"))
        .frame(egui::Frame::NONE.fill(Color32::WHITE).corner_radius(14).inner_margin(egui::Margin::same(24)))
        .show(ctx, |ui| {
            ui.set_width(380.0);
            ui.add(egui::Label::new(RichText::new(format!("Restart {}?", name)).size(18.0).strong().color(INK)).wrap());
            ui.add_space(4.0);
            ui.label(RichText::new("The radio will restart.").size(13.5).color(INK2));
            ui.add_space(18.0);
            ui.with_layout(Layout::right_to_left(Align::Center), |ui| {
                yes = main_button(ui, "Yes, restart").clicked();
                no = plain_button(ui, "Not now").clicked();
            });
        });
    (yes, no || modal.should_close())
}

/// A backup's date and time, short: the day ("Today", "Yesterday", or "3 Dec 2026"), a comma and the time in 24-hour form.
fn short_when(when: &str) -> String {
    let Ok(day) = chrono::NaiveDate::parse_from_str(when.get(..10).unwrap_or(""), "%Y-%m-%d") else { return when.to_string() };
    let time = match (when.get(11..13), when.get(13..15)) {
        (Some(h), Some(m)) => format!("{h}:{m}"),
        _ => String::new(),
    };
    let today = chrono::Local::now().date_naive();
    let date = if day == today {
        "Today".to_string()
    } else if Some(day) == today.pred_opt() {
        "Yesterday".to_string()
    } else {
        day.format("%-d %b %Y").to_string()
    };
    if time.is_empty() { date } else { format!("{date}, {time}") }
}

/// One part of a backup in the Restore dialog: the row's picture, its name, what the backup holds, and its tick on the
/// right; `extra` adds under the text. Clicking anywhere on the tile ticks or unticks it.
fn restore_tile(ui: &mut egui::Ui, icon: usize, name: &str, line: &str, on: &mut bool, extra: impl FnOnce(&mut egui::Ui)) {
    let ink = if *on { INK } else { INK2 };
    let resp = egui::Frame::NONE
        .fill(if *on { Color32::WHITE } else { PAGE })
        .stroke(Stroke::new(1.0, if *on { ACC_LINE } else { LINE }))
        .corner_radius(10)
        .inner_margin(egui::Margin::symmetric(12, 10))
        .show(ui, |ui| {
            ui.set_width(ui.available_width());
            ui.horizontal(|ui| {
                let (r, _) = ui.allocate_exact_size(vec2(34.0, 34.0), Sense::hover());
                ui.painter().rect_filled(r, 8.0, Color32::WHITE);
                ui.painter().rect_stroke(r, 8.0, Stroke::new(1.0, LINE), egui::StrokeKind::Inside);
                if let Some(icons) = ICONS.get() {
                    let tint = if *on { Color32::WHITE } else { Color32::from_white_alpha(110) };
                    ui.painter().image(icons[icon].id(), r.shrink(1.0), egui::Rect::from_min_max(egui::pos2(0.0, 0.0), egui::pos2(1.0, 1.0)), tint);
                }
                ui.add_space(8.0);
                // the text a fixed width, the tick in the 40 points left over: every tile as wide as the others
                let text_w = (ui.available_width() - 40.0).max(120.0);
                ui.allocate_ui_with_layout(vec2(text_w, 0.0), Layout::top_down(Align::Min), |ui| {
                    ui.set_width(text_w);
                    ui.label(RichText::new(name).size(14.5).strong().color(ink));
                    ui.label(RichText::new(line).size(12.5).color(INK2));
                    extra(ui);
                });
                ui.with_layout(Layout::right_to_left(Align::Center), |ui| {
                    ui.checkbox(on, "");
                });
            });
        })
        .response;
    if ui.interact(resp.rect, resp.id.with("tick"), Sense::click()).clicked() {
        *on = !*on;
    }
    ui.add_space(8.0);
}


/// The Restore dialog (the newest backup picked, older ones in a list, what to put back ticked by part, one Restore): the backups on the left,
/// the one picked on the right as three tiles. Returns the dialog as it stays (none: closed) and a restore to start.
fn restore_modal(ctx: &egui::Context, radio: &str, list: &[radiolink::backup::Summary], mut d: RestoreDialog) -> (Option<RestoreDialog>, Option<(PathBuf, String, radiolink::restore::Parts)>) {
    if list.is_empty() {
        return (None, None);
    }
    d.picked = d.picked.min(list.len() - 1);
    let mut close = false;
    let mut start = None;
    let modal = egui::Modal::new(egui::Id::unique("restore_dialog"))
        .frame(egui::Frame::NONE.fill(Color32::WHITE).corner_radius(14).inner_margin(egui::Margin::same(24)))
        .show(ctx, |ui| {
            ui.set_width(700.0);
            ui.spacing_mut().item_spacing.y = 4.0;
            ui.label(RichText::new(format!("Restore {}", radio)).size(20.0).strong().color(INK));
            ui.label(RichText::new("Pick a backup, then what to put back.").size(13.0).color(INK2));
            ui.add_space(14.0);
            ui.horizontal_top(|ui| {
                // the backups, newest first
                ui.allocate_ui_with_layout(vec2(210.0, 330.0), Layout::top_down(Align::Min), |ui| {
                    ui.set_width(210.0);
                    egui::ScrollArea::vertical().max_height(330.0).auto_shrink([false, true]).show(ui, |ui| {
                        for (i, s) in list.iter().enumerate() {
                            let (r, resp) = ui.allocate_exact_size(vec2(200.0, 56.0), Sense::click());
                            let picked = i == d.picked;
                            let fill = if picked { SEL } else if resp.hovered() { BAND } else { Color32::WHITE };
                            ui.painter().rect_filled(r, 10.0, fill);
                            if picked {
                                ui.painter().rect_stroke(r, 10.0, Stroke::new(1.5, ACC), egui::StrokeKind::Inside);
                            }
                            ui.painter().text(egui::pos2(r.left() + 14.0, r.top() + 11.0), Align2::LEFT_TOP, short_when(&s.when), FontId::proportional(14.5), INK);
                            ui.painter().text(egui::pos2(r.left() + 14.0, r.top() + 32.0), Align2::LEFT_TOP, format!("{:.0} MB", s.bytes as f64 / 1_048_576.0), FontId::proportional(12.0), INK2);
                            if resp.clicked() {
                                d.picked = i;
                            }
                            if resp.hovered() {
                                ui.ctx().set_cursor_icon(egui::CursorIcon::PointingHand);
                            }
                            ui.add_space(4.0);
                        }
                    });
                });
                ui.add_space(14.0);
                // what the backup picked holds
                let right = ui.available_width();
                ui.allocate_ui_with_layout(vec2(right, 0.0), Layout::top_down(Align::Min), |ui| {
                    ui.set_width(right);
                    let s = &list[d.picked];
                    let probe = Identity { firmware: s.firmware.clone(), kernel_build: s.kernel_build.clone(), ..Identity::default() };
                    let kind = kernel::kind(&probe);
                    let firmware = s.firmware.split_whitespace().next().unwrap_or("").to_string();
                    let fw_line = if kind.is_empty() { firmware } else { format!("{} · {} kernel", firmware, kind) };
                    let wifi = wifi::short_version(&s.wifi_package);
                    let set_line = format!("{} · {}", s.name, if wifi.is_empty() { "the radio's own Wi-Fi".to_string() } else { format!("Wi-Fi update {}", wifi) });
                    let apps_v = apps::short_version(&s.apps_package);
                    let apps_line = if !apps_v.is_empty() { format!("Standalone Radio Apps {}", apps_v) } else if s.apps.is_empty() { "No apps".to_string() } else { format!("{} apps", s.apps.len()) };
                    restore_tile(ui, 1, "Firmware", &fw_line, &mut d.parts.firmware, |_| {});
                    restore_tile(ui, 0, "Settings", &set_line, &mut d.parts.settings, |_| {});
                    let names = s.apps.clone();
                    restore_tile(ui, 2, "Apps", &apps_line, &mut d.parts.apps, |ui| {
                        if names.is_empty() {
                            return;
                        }
                        // the apps as small rounded names, laid out in rows no wider than the text
                        ui.add_space(4.0);
                        let width = ui.available_width();
                        let galleys: Vec<_> = names.iter().map(|n| ui.painter().layout_no_wrap(n.clone(), FontId::proportional(11.5), INK)).collect();
                        let (mut x, mut y, h, gap) = (0.0_f32, 0.0_f32, 20.0_f32, 4.0_f32);
                        let mut places = Vec::new();
                        for g in &galleys {
                            let w = g.size().x + 16.0;
                            if x > 0.0 && x + w > width {
                                x = 0.0;
                                y += h + gap;
                            }
                            places.push((x, y, w));
                            x += w + gap;
                        }
                        let (r, _) = ui.allocate_exact_size(vec2(width, y + h), Sense::hover());
                        for (g, (x, y, w)) in galleys.into_iter().zip(places) {
                            let chip = egui::Rect::from_min_size(egui::pos2(r.left() + x, r.top() + y), vec2(w, h));
                            ui.painter().rect_filled(chip, 10.0, GRAY_BG);
                            let at = egui::pos2(chip.left() + 8.0, chip.center().y - g.size().y / 2.0);
                            ui.painter().galley(at, g, INK);
                        }
                    });
                });
            });
            ui.add_space(10.0);
            ui.painter().hline(ui.min_rect().x_range(), ui.cursor().top(), Stroke::new(1.0, LINE));
            ui.add_space(14.0);
            ui.horizontal(|ui| {
                if ui.add(egui::Button::new(RichText::new("Show in folder").size(12.5).color(INK2)).frame(false)).clicked() {
                    open_folder(&list[d.picked].folder);
                }
                ui.with_layout(Layout::right_to_left(Align::Center), |ui| {
                    let any = d.parts.firmware || d.parts.settings || d.parts.apps;
                    if ui.add_enabled(any, egui::Button::new(RichText::new("Restore").color(Color32::WHITE).strong()).fill(ACC).min_size(vec2(96.0, 34.0)).corner_radius(6)).clicked() {
                        start = Some((list[d.picked].folder.clone(), short_when(&list[d.picked].when), d.parts));
                    }
                    if plain_button(ui, "Cancel").clicked() {
                        close = true;
                    }
                    ui.add_space(6.0);
                    ui.label(RichText::new("The radio restarts when it is done.").size(12.0).color(INK2));
                });
            });
        });
    if close || start.is_some() || modal.should_close() {
        (None, start)
    } else {
        (Some(d), None)
    }
}

/// What the "Select package" list is after a frame: still open (with the line picked), closed, or a line selected.
enum Selecting {
    Open(Option<usize>),
    Closed,
    Selected(usize),
}

/// The "Select package" list: what the packages folder holds for one card,
/// newest first, the newest valid line picked at first. `name` is the card's: "Apps" gives "Apps packages". The
/// folder's path under the title opens the folder. A line that cannot be selected is grey.
fn select_modal(ctx: &egui::Context, name: &str, folder: &Path, lines: &[Line], picked: Option<usize>) -> Selecting {
    let mut picked = picked.filter(|i| lines.get(*i).is_some_and(|l| l.selectable));
    let (mut close, mut select) = (false, false);
    let modal = egui::Modal::new(egui::Id::unique("select_package"))
        .frame(egui::Frame::NONE.fill(Color32::WHITE).corner_radius(14).inner_margin(egui::Margin::same(24)))
        .show(ctx, |ui| {
            ui.set_width(470.0);
            ui.spacing_mut().item_spacing.y = 4.0;
            ui.label(RichText::new(format!("{} packages", name)).size(18.0).strong().color(INK));
            let path = ui.add(egui::Label::new(RichText::new(folder.display().to_string()).size(12.5).color(INK3)).wrap().sense(Sense::click()));
            if path.hovered() {
                ui.ctx().set_cursor_icon(egui::CursorIcon::PointingHand);
                ui.painter().hline(path.rect.x_range(), path.rect.bottom() - 1.0, Stroke::new(1.0, INK3));
            }
            if path.clicked() {
                open_folder(&folder);
            }
            ui.add_space(10.0);
            if lines.is_empty() {
                ui.add(egui::Label::new(RichText::new(format!("No {} packages are available. None were found in the packages folder.", name)).size(13.5).color(INK2)).wrap());
            }
            egui::ScrollArea::vertical().max_height(330.0).show(ui, |ui| {
                for (i, line) in lines.iter().enumerate() {
                    let (r, resp) = ui.allocate_exact_size(vec2(ui.available_width(), 36.0), if line.selectable { Sense::click() } else { Sense::hover() });
                    let (fill, edge, ink, ink2) = if !line.selectable {
                        (PAGE, LINE, INK3, INK3)
                    } else if picked == Some(i) {
                        (SEL, ACC_LINE, INK, INK2)
                    } else {
                        (if resp.hovered() { BAND } else { Color32::WHITE }, LINE, INK, INK2)
                    };
                    ui.painter().rect_filled(r, 6.0, fill);
                    ui.painter().rect_stroke(r, 6.0, Stroke::new(1.0, edge), egui::StrokeKind::Inside);

                    // a round mark at the left, filled on the selected line, so that the selection is seen at once also
                    // when the list has one line
                    let mark = egui::pos2(r.left() + 18.0, r.center().y);
                    if picked == Some(i) {
                        ui.painter().circle_stroke(mark, 6.5, Stroke::new(1.5, ACC));
                        ui.painter().circle_filled(mark, 3.5, ACC);
                    } else {
                        ui.painter().circle_stroke(mark, 6.5, Stroke::new(1.5, if line.selectable { INK3 } else { LINE }));
                    }
                    // the note at the right keeps its room: a name too long for the line is cut off before it (a long
                    // package name would run under "newest")
                    let note = ui.painter().text(egui::pos2(r.right() - 12.0, r.center().y), Align2::RIGHT_CENTER, &line.note, FontId::proportional(13.5), ink2);
                    let room = egui::Rect::from_min_max(egui::pos2(r.left() + 34.0, r.top()), egui::pos2(note.left() - 10.0, r.bottom()));
                    ui.painter().with_clip_rect(room).text(egui::pos2(room.left(), r.center().y), Align2::LEFT_CENTER, &line.name, FontId::proportional(13.5), ink);
                    if line.selectable {
                        if resp.clicked() {
                            picked = Some(i);
                        }
                        if resp.hovered() {
                            ui.ctx().set_cursor_icon(egui::CursorIcon::PointingHand);
                        }
                    }
                    ui.add_space(2.0);
                }
            });
            ui.add_space(12.0);
            ui.with_layout(Layout::right_to_left(Align::Center), |ui| {
                if lines.is_empty() {
                    close = main_button(ui, "Close").clicked();
                } else {
                    let button = egui::Button::new(RichText::new("Select").color(Color32::WHITE).strong()).fill(ACC).min_size(vec2(96.0, 34.0)).corner_radius(6);
                    select = ui.add_enabled(picked.is_some(), button).clicked();
                    if plain_button(ui, "Cancel").clicked() {
                        close = true;
                    }
                }
            });
        });
    match picked {
        Some(i) if select => Selecting::Selected(i),
        _ if close || modal.should_close() => Selecting::Closed,
        _ => Selecting::Open(picked),
    }
}

/// A checkbox as the "Data Folder" window draws it: green with a white tick when it is on, a white box with a grey
/// edge when it is off; grey as a whole when it cannot be changed. True when it was changed.
fn tick_box(ui: &mut egui::Ui, enabled: bool, on: &mut bool, words: &str) -> bool {
    ui.scope(|ui| {
        let widgets = &mut ui.visuals_mut().widgets;
        for v in [&mut widgets.noninteractive, &mut widgets.inactive, &mut widgets.hovered, &mut widgets.active] {
            v.bg_fill = if *on { ACC } else { Color32::WHITE };
            v.bg_stroke = Stroke::new(1.5, if *on { ACC } else { INK3 });
            v.fg_stroke = Stroke::new(2.0, Color32::WHITE);
            v.expansion = 0.0;
        }
        ui.add_enabled(enabled, egui::Checkbox::new(on, RichText::new(words).size(13.5).color(if enabled { INK } else { INK3 }))).changed()
    })
    .inner
}

/// The three folders of the data folder as the "Data Folder" window lists them: the folder's name and what it holds.
const DATA_ROWS: [(&str, &str); 3] = [("Packages", "The package files you download"), ("Full Backup", "Backups of your radios"), ("Changes", "What each install replaced")];

/// The "Data Folder" window: the data
/// folder in use, its three folders each with "Open", the button that changes it, the way back to the default, and
/// the portable checkbox. Returns what was asked for in this frame.
fn data_folder_modal(ctx: &egui::Context, view: &DataView) -> DataAsk {
    let mut ask = DataAsk::Nothing;
    let edge = Stroke::new(1.0, Color32::from_rgb(180, 178, 169));
    let modal = egui::Modal::new(egui::Id::unique("data_folder"))
        .frame(egui::Frame::NONE.fill(Color32::WHITE).corner_radius(14).inner_margin(egui::Margin::same(24)))
        .show(ctx, |ui| {
            ui.set_width(560.0);
            ui.spacing_mut().item_spacing.y = 4.0;
            ui.label(RichText::new("Data Folder").size(18.0).strong().color(INK));
            ui.add_space(6.0);
            ui.label(RichText::new(view.label).size(12.5).color(INK3));
            egui::Frame::NONE.fill(PAGE).stroke(Stroke::new(1.0, LINE)).corner_radius(6).inner_margin(egui::Margin::symmetric(11, 8)).show(ui, |ui| {
                ui.set_width(ui.available_width());
                ui.add(egui::Label::new(RichText::new(&view.path).size(14.0).color(INK)).wrap());
            });
            if let Some(line) = &view.default_line {
                ui.add(egui::Label::new(RichText::new(line).size(12.5).color(INK3)).wrap());
            }
            ui.add_space(10.0);
            if let Some((line, part)) = &view.moving {
                ui.label(RichText::new(line).size(13.5).color(INK2));
                ui.add_space(2.0);
                ui.add(egui::ProgressBar::new(*part).desired_height(6.0).fill(ACC));
            }
            if let Some(line) = &view.left {
                ui.add(egui::Label::new(RichText::new(line).size(13.5).color(INK2)).wrap());
                ui.add_space(6.0);
            }
            if view.rows {
                ui.label(RichText::new("The Toolkit keeps everything in this folder:").size(13.5).color(INK2));
                ui.add_space(2.0);
            }
            for (name, holds) in DATA_ROWS.into_iter().filter(|_| view.rows) {
                let (r, _) = ui.allocate_exact_size(vec2(ui.available_width(), 36.0), Sense::hover());
                ui.painter().rect_stroke(r, 6.0, Stroke::new(1.0, LINE), egui::StrokeKind::Inside);
                ui.painter().text(egui::pos2(r.left() + 12.0, r.center().y), Align2::LEFT_CENTER, name, FontId::proportional(13.5), INK);
                ui.painter().text(egui::pos2(r.left() + 128.0, r.center().y), Align2::LEFT_CENTER, holds, FontId::proportional(13.5), INK2);
                let spot = egui::Rect::from_min_max(egui::pos2(r.right() - 58.0, r.top() + 4.0), egui::pos2(r.right() - 6.0, r.bottom() - 4.0));
                let open = ui.put(spot, egui::Button::new(RichText::new("Open").size(13.5).color(ACC_INK)).frame(false));
                if open.hovered() {
                    ui.ctx().set_cursor_icon(egui::CursorIcon::PointingHand);
                }
                if open.clicked() {
                    ask = DataAsk::Open(name);
                }
                ui.add_space(2.0);
            }
            ui.add_space(8.0);
            ui.horizontal(|ui| {
                let ink = if view.change_enabled { INK } else { INK3 };
                let change = egui::Button::new(RichText::new("Change data folder").color(ink)).fill(Color32::WHITE).stroke(edge).min_size(vec2(96.0, 34.0)).corner_radius(6);
                if ui.add_enabled(view.change_enabled, change).clicked() {
                    ask = DataAsk::Change;
                }
                if view.use_default {
                    let ink = if view.use_default_enabled { INK } else { INK3 };
                    let back = egui::Button::new(RichText::new("Use the default").color(ink)).fill(Color32::WHITE).stroke(edge).min_size(vec2(96.0, 34.0)).corner_radius(6);
                    if ui.add_enabled(view.use_default_enabled, back).clicked() {
                        ask = DataAsk::UseDefault;
                    }
                }
            });
            ui.add_space(10.0);
            let mut along = view.move_data;
            if tick_box(ui, view.move_enabled, &mut along, "Move the existing data along with the folder") {
                ask = DataAsk::MoveData(along);
            }
            ui.add_space(4.0);
            let mut ticked = view.portable;
            if tick_box(ui, view.portable_enabled, &mut ticked, "Run in portable mode from the executable's folder.") {
                ask = DataAsk::Portable(ticked);
            }
            ui.horizontal(|ui| {
                ui.add_space(ui.spacing().icon_width + ui.spacing().icon_spacing);
                ui.vertical(|ui| {
                    ui.add(egui::Label::new(RichText::new(&view.located).size(12.5).color(INK3)).wrap());
                    if let Some(words) = view.read_only {
                        ui.add(egui::Label::new(RichText::new(words).size(12.5).color(INK3)).wrap());
                    }
                });
            });
            ui.add_space(12.0);
            ui.with_layout(Layout::right_to_left(Align::Center), |ui| {
                if view.close_enabled {
                    if main_button(ui, "Close").clicked() {
                        ask = DataAsk::Close;
                    }
                } else {
                    ui.add_enabled(false, egui::Button::new(RichText::new("Close").color(INK3)).fill(Color32::WHITE).stroke(edge).min_size(vec2(96.0, 34.0)).corner_radius(6));
                }
            });
        });
    if ask == DataAsk::Nothing && view.close_enabled && modal.should_close() {
        ask = DataAsk::Close;
    }
    ask
}

/// The rows' pictures: Wi-Fi, Firmware, Apps, Kernel and Backup,
/// for the letters W, F, A, K and B; set once when the window opens.
static ICONS: std::sync::OnceLock<[egui::TextureHandle; 5]> = std::sync::OnceLock::new();

/// One white row of the radio picked: its picture on a white tile (a letter in a dark square where there is no
/// picture), a title, a line of text, and what `right` adds at the end of the row (`reserve` is the room kept for it);
/// `below` adds under the text (a progress bar).
#[allow(clippy::too_many_arguments)]
fn item(ui: &mut egui::Ui, open: bool, letter: &str, title: &str, text: &str, color: Color32, reserve: f32, right: impl FnOnce(&mut egui::Ui), below: impl FnOnce(&mut egui::Ui)) {
    egui::Frame::NONE
        .fill(Color32::WHITE)
        .stroke(Stroke::new(1.0, if open { ACC_LINE } else { LINE }))
        .corner_radius(8)
        .inner_margin(egui::Margin::symmetric(14, 12))
        .show(ui, |ui| {
            ui.set_width(ui.available_width());
            ui.horizontal(|ui| {

                // every card at least as tall as a title with two lines of text, its contents centred, so that the rows have the same height
                ui.set_min_height(52.0);
                let (r, _) = ui.allocate_exact_size(vec2(34.0, 34.0), Sense::hover());
                let picture = ICONS.get().and_then(|icons| match letter {
                    "W" => Some(&icons[0]),
                    "F" => Some(&icons[1]),
                    "A" => Some(&icons[2]),
                    "K" => Some(&icons[3]),
                    "B" => Some(&icons[4]),
                    _ => None,
                });
                match picture {
                    // the "Reading this radio" card: a turning wait sign, no row's picture
                    None if letter == "..." => {
                        ui.painter().rect_filled(r, 8.0, Color32::WHITE);
                        ui.painter().rect_stroke(r, 8.0, Stroke::new(1.0, LINE), egui::StrokeKind::Inside);
                        egui::Spinner::new().size(20.0).color(INK2).paint_at(ui, r.shrink(7.0));
                    }
                    Some(tex) => {
                        ui.painter().rect_filled(r, 8.0, Color32::WHITE);
                        ui.painter().rect_stroke(r, 8.0, Stroke::new(1.0, LINE), egui::StrokeKind::Inside);
                        ui.painter().image(tex.id(), r.shrink(1.0), egui::Rect::from_min_max(egui::pos2(0.0, 0.0), egui::pos2(1.0, 1.0)), Color32::WHITE);
                    }
                    None => {
                        ui.painter().rect_filled(r, 8.0, HEAD);
                        ui.painter().text(r.center(), Align2::CENTER_CENTER, letter, FontId::proportional(15.0), Color32::from_rgb(93, 202, 165));
                    }
                }
                ui.add_space(6.0);

                // less the gap before what stands at the right. A progress bar fills the room, and with the
                // gap after it the card would come out wider than the others, and every card below it too.
                let room = (ui.available_width() - reserve - ui.spacing().item_spacing.x).max(160.0);
                ui.vertical(|ui| {
                    ui.set_max_width(room);
                    ui.label(RichText::new(title).color(INK).strong().size(15.0));
                    ui.add(egui::Label::new(RichText::new(text).color(color).size(13.5)).wrap());
                    below(ui);
                });
                ui.with_layout(Layout::right_to_left(Align::Center), right);
            });
        });
    ui.add_space(10.0);
}

impl Toolkit {
    fn new(cc: &eframe::CreationContext<'_>) -> Self {
        let mut visuals = egui::Visuals::light();
        visuals.panel_fill = PAGE;
        visuals.override_text_color = Some(INK);
        cc.egui_ctx.set_visuals(visuals);
        // the rows' pictures
        let _ = ICONS.set([
            texture(&cc.egui_ctx, "icon_wifi", include_bytes!("../../assets/icon_wifi.png"), false),
            texture(&cc.egui_ctx, "icon_firmware", include_bytes!("../../assets/icon_firmware.png"), false),
            texture(&cc.egui_ctx, "icon_apps", include_bytes!("../../assets/icon_apps.png"), false),
            texture(&cc.egui_ctx, "icon_kernel", include_bytes!("../../assets/icon_kernel.png"), false),
            texture(&cc.egui_ctx, "icon_backup", include_bytes!("../../assets/icon_backup.png"), false),
        ]);
        let t = Toolkit {
            firmware: Arc::new(Mutex::new(Fw::None)),
            fw_send: Arc::new(Mutex::new(FwSend::Idle)),
            offer: Arc::new(Mutex::new(None)),
            shared: Arc::new(Mutex::new(Shared::default())),
            folder: Arc::new(Mutex::new(Folder::default())),
            work: Arc::new(Mutex::new(Work::Idle)),
            apps: Arc::new(Mutex::new(Work::Idle)),
            kernel: Arc::new(Mutex::new(Work::Idle)),
            backup: Arc::new(Mutex::new(BackupWork::Idle)),
            stop_backup: Arc::new(AtomicBool::new(false)),
            choices: HashMap::new(),
            select: None,
            select_wait: None,
            show_hook_done: false,
            data_window: None,
            data_move: Arc::new(Mutex::new(MoveState::default())),
            renaming: None,
            rename_focus: false,
            backup_list: None,
            close_asked: false,
            close_anyway: false,
            restore_dialog: None,
            restore_hook_done: false,
            slots: HashMap::new(),
            reads_seen: HashMap::new(),
            current: None,
            test_stage: 0,
            test_backup_go: None,
            test_since: None,
            rename: Arc::new(Mutex::new(RenameWork::Idle)),
            selected: None,
            adding: false,
            address: String::new(),
            address_error: String::new(),
            typed_password: String::new(),
            restart_ask: None,
            restarts: Arc::new(Mutex::new(HashMap::new())),
            refreshing: Arc::new(Mutex::new(Vec::new())),
            ctx: cc.egui_ctx.clone(),
            logo: texture(&cc.egui_ctx, "logo", include_bytes!("../../assets/lyrion_logo.png"), false),
            photo: texture(&cc.egui_ctx, "radio", include_bytes!("../../assets/ue_smart_radio_photo.png"), true),
        };
        t.start_search();
        if fake_radio_file().is_none() {
            let (shared, restarts, ctx) = (t.shared.clone(), t.restarts.clone(), t.ctx.clone());
            std::thread::spawn(move || Self::watch_radios(shared, restarts, ctx));
        }
        t
    }

    /// Names a radio to the watcher: an action ended on it before it was back.
    fn await_radio(shared: &Arc<Mutex<Shared>>, address: Ipv4Addr) {
        let mut s = shared.lock().unwrap();
        if !s.awaited.contains(&address) {
            s.awaited.push(address);
        }
    }

    /// Reads again, without a search, the radios the Toolkit waits for (see `Watch`); runs for as long as the
    /// Toolkit does, in a thread of its own. Every five seconds it asks each such radio whether its Remote Login
    /// answers (a connection, no login); a radio is logged in to and read only when that says it is there, and for a
    /// radio with something that waits for a restart only after it has been away. No time limit: a radio that takes
    /// ten minutes, or is switched on an hour later, is read when it comes. A search and a radio at work are left
    /// alone.
    fn watch_radios(shared: Arc<Mutex<Shared>>, restarts: Arc<Mutex<HashMap<Ipv4Addr, Option<String>>>>, ctx: egui::Context) {
        let mut away: Vec<Ipv4Addr> = Vec::new();
        let mut failed: HashMap<Ipv4Addr, (u32, Instant)> = HashMap::new();
        loop {
            std::thread::sleep(Duration::from_secs(5));
            let watched: Vec<(Ipv4Addr, String, Watch)> = {
                let s = shared.lock().unwrap();
                if s.searching {
                    continue;
                }
                s.rows
                    .iter()
                    .filter(|r| !s.working.contains(&r.radio.address))
                    .map(|r| (r.radio.address, r.password.clone(), watch_of(r, s.awaited.contains(&r.radio.address))))
                    .filter(|(_, _, w)| *w != Watch::No)
                    .collect()
            };
            away.retain(|a| watched.iter().any(|(w, _, _)| w == a));
            failed.retain(|a, _| watched.iter().any(|(w, _, _)| w == a));
            for (address, password, watch) in watched {
                if !radiofind::login_at(address).0 {
                    if !away.contains(&address) {
                        away.push(address);
                    }
                    continue;
                }
                if watch == Watch::WhenBack && !away.contains(&address) {
                    continue;
                }
                if failed.get(&address).is_some_and(|(_, next)| Instant::now() < *next) {
                    continue;
                }
                let password = if password.is_empty() { radiolink::DEFAULT_PASSWORD.to_string() } else { password };
                if Self::read_quietly(&shared, address, &password) {
                    away.retain(|a| *a != address);
                    failed.remove(&address);
                    shared.lock().unwrap().awaited.retain(|a| *a != address);
                    // the "Restart radio" button's line that the radio had not come back
                    let mut r = restarts.lock().unwrap();
                    if matches!(r.get(&address), Some(Some(_))) {
                        r.remove(&address);
                    }
                    drop(r);
                    ctx.request_repaint();
                } else {
                    let n = failed.get(&address).map_or(1, |(n, _)| n + 1);
                    failed.insert(address, (n, Instant::now() + Duration::from_secs(watch_pause(n))));
                }
            }
        }
    }

    /// The watcher's reading of one radio: the row stays as it is until the reading is in, so a radio that is
    /// still starting keeps showing what was read before. True when there is nothing more to wait for: the radio was
    /// read, or it refuses every password the Toolkit has (its row then asks for one).
    fn read_quietly(shared: &Arc<Mutex<Shared>>, address: Ipv4Addr, password: &str) -> bool {
        let mut tries = vec![password.to_string()];
        tries.extend(shared.lock().unwrap().typed.iter().filter(|p| p.as_str() != password).cloned());
        for p in tries {
            match radiolink::identify(address, &p) {
                Ok(id) => {
                    let mut s = shared.lock().unwrap();
                    // an action began on this radio meanwhile: its own reading follows
                    if s.working.contains(&address) {
                        return false;
                    }
                    let Some(hardware) = s.rows.iter().find(|r| r.radio.address == address).map(|r| r.radio.hardware) else { return true };
                    if hardware != [0u8; 6] {
                        s.last.retain(|(m, _)| *m != hardware);
                        s.last.push((hardware, id.clone()));
                    }
                    if let Some(row) = s.rows.iter_mut().find(|r| r.radio.address == address) {
                        row.radio.remote_login = true;
                        row.known = Known::Read(Box::new(id));
                        row.password = p;
                        row.reads = row.reads.wrapping_add(1);
                    }
                    return true;
                }
                Err(LinkError::WrongPassword) => continue,
                Err(_) => return false,
            }
        }
        Self::set_known(shared, address, Known::PasswordNeeded, "");
        true
    }

    fn set_known(shared: &Arc<Mutex<Shared>>, address: Ipv4Addr, known: Known, password: &str) {
        let mut s = shared.lock().unwrap();
        if let Some(row) = s.rows.iter_mut().find(|r| r.radio.address == address) {
            row.known = known;
            row.password = password.to_string();
        }
    }

    /// Logs in to one radio of the table and reads it; runs in the caller's background thread.
    fn read(shared: &Arc<Mutex<Shared>>, address: Ipv4Addr, password: &str) {
        {
            // a row that shows what was read before keeps showing it until the new reading is in
            let mut s = shared.lock().unwrap();
            if let Some(row) = s.rows.iter_mut().find(|r| r.radio.address == address) {
                if !matches!(row.known, Known::Read(_)) {
                    row.known = Known::Reading;
                }
                row.password = password.to_string();
            }
        }
        // a radio that keeps an earlier kernel shows what the first reading gave while its kernel is read
        // (10.9 s on a radio that was playing)
        // the password given, then the ones typed in this run, until one is not refused
        let mut tries = vec![password.to_string()];
        tries.extend(shared.lock().unwrap().typed.iter().filter(|p| p.as_str() != password).cloned());
        let mut used = password.to_string();
        let mut result = Err(LinkError::WrongPassword);
        for p in tries {
            let first = |id: &Identity| Self::set_known(shared, address, Known::Read(Box::new(id.clone())), &p);
            result = radiolink::identify_in_steps(address, &p, first);
            used = p;
            if !matches!(result, Err(LinkError::WrongPassword)) {
                break;
            }
        }
        let password = used.as_str();
        let known = match result {
            Ok(id) => {
                let mut s = shared.lock().unwrap();
                if let Some(hardware) = s.rows.iter().find(|r| r.radio.address == address).map(|r| r.radio.hardware) {
                    if hardware != [0u8; 6] {
                        s.last.retain(|(m, _)| *m != hardware);
                        s.last.push((hardware, id.clone()));
                    }
                }
                Known::Read(Box::new(id))
            }
            Err(LinkError::WrongPassword) => Known::PasswordNeeded,
            Err(LinkError::NoAnswer(_)) => Known::NoAnswer,
            Err(_) => Known::Failed,
        };
        Self::set_known(shared, address, known, password);
        if let Some(row) = shared.lock().unwrap().rows.iter_mut().find(|r| r.radio.address == address) {
            row.reads = row.reads.wrapping_add(1);
        }
    }

    /// Takes away what a finished operation left written in a radio's Wi-Fi, Apps and Kernel rows. Such a
    /// line would stay until the Toolkit was closed, also the ones that say "Search again": after the search the radio
    /// has been read, and the line would still stand in place of what the radio has.
    fn clear_done(&mut self, address: Ipv4Addr) {
        let (work, apps, kernel) = if self.current == Some(address) {
            (self.work.clone(), self.apps.clone(), self.kernel.clone())
        } else if let Some(s) = self.slots.get(&address) {
            (s.work.clone(), s.apps.clone(), s.kernel.clone())
        } else {
            return;
        };
        let mut w = work.lock().unwrap();
        if matches!(*w, Work::Done { .. }) {
            *w = Work::Idle;
        }
        let mut a = apps.lock().unwrap();
        if matches!(*a, Work::Done { .. }) {
            *a = Work::Idle;
        }
        let mut k = kernel.lock().unwrap();
        if matches!(*k, Work::Done { .. }) {
            *k = Work::Idle;
        }
    }

    /// What a radio that was looked at starts as in the table, and whether it is worth logging in to.
    fn first_state(radio: &Radio) -> (Known, bool) {
        let known = radio.hardware != [0u8; 6];
        if known && radio.hardware[..3] != radiofind::LOGITECH_PREFIX {
            (Known::NotARadio, false) // another device: no password is ever sent to it
        } else if !radio.remote_login {
            (if known { Known::LoginOff } else { Known::NoAnswer }, false)
        } else {
            (Known::Reading, true)
        }
    }

    /// The password radios are read with first: the one radios come with. A radio with a password of its own asks for
    /// it in its own panel.
    fn login_password(&self) -> String {
        radiolink::DEFAULT_PASSWORD.to_string()
    }

    /// Lists the data folder's `Packages` and sets the packages' state scripts for the readings that follow;
    /// the firmware files, each read and checked whole, are listed in a thread of their own. Runs in the caller's
    /// background thread: at every search, and when the "Data Folder" window has changed the data folder.
    fn list_folder(folder: &Arc<Mutex<Folder>>, ctx: &egui::Context) {
        let packages_dir = data_dir().map(|d| d.join("Packages"));
        // taken before the files are read: a file that changes meanwhile makes the folder count as changed
        let stamp = packages_dir.as_deref().map(folder_stamp).unwrap_or_default();
        let packages = packages_dir.as_deref().map(|d| package::list_folder(d, VERSION)).unwrap_or_default();
        radiolink::set_state_scripts(state_scripts(&packages));
        let listing = {
            let mut f = folder.lock().unwrap();
            f.stamp = stamp;
            f.packages = packages;
            f.listing += 1;
            f.firmware_listed = false;
            f.listing
        };
        ctx.request_repaint();
        let (folder, ctx) = (folder.clone(), ctx.clone());
        std::thread::spawn(move || {
            let found = packages_dir.as_deref().map(firmware::list_folder).unwrap_or_default();
            let mut f = folder.lock().unwrap();
            // the folder listed again meanwhile (the data folder was changed): that listing brings its own files
            if f.listing == listing {
                f.firmware = found;
                f.firmware_listed = true;
            }
            ctx.request_repaint();
        });
    }

    /// Asked when a card's "Select package" list is to open: whether the packages folder still holds what was
    /// listed. When it does not (a file was put there or taken away while the Toolkit runs), the folder is listed
    /// again in the background, as at a search, and the answer is false: the list opens when that listing is in
    /// (`select_wait`, in `rows_of`). A folder that has not changed is not listed again, so the packages selected in
    /// the other cards stay, and the firmware files are never read in the window's own thread.
    fn folder_as_listed(&mut self) -> bool {
        let now = data_dir().map(|d| folder_stamp(&d.join("Packages"))).unwrap_or_default();
        if self.folder.lock().unwrap().stamp == now {
            return true;
        }
        let (folder, ctx) = (self.folder.clone(), self.ctx.clone());
        std::thread::spawn(move || Self::list_folder(&folder, &ctx));
        false
    }

    /// Opens a card's "Select package" list, with the lines it has now; after the folder has been listed again
    /// when it had changed.
    fn open_select(&mut self, slot: Slot, listing: u64, lines: &[Line]) {
        if self.folder_as_listed() {
            self.select = Some(SelectDialog { slot, listing, picked: first_pick(lines) });
        } else {
            self.select_wait = Some((slot, listing));
        }
    }

    /// The data folder is another one from now on (the "Data Folder" window): its `Packages` is listed, and the
    /// backups are read again. Nothing is moved or copied.
    fn data_folder_changed(&mut self) {
        self.backup_list = None;
        let (folder, ctx) = (self.folder.clone(), self.ctx.clone());
        std::thread::spawn(move || Self::list_folder(&folder, &ctx));
    }

    /// The "Data Folder" window, while it is open, and what is asked for in it.
    fn data_folder_window(&mut self, ctx: &egui::Context) {
        let Some(mut window) = self.data_window else { return };
        let (Some(beside), Some(default), Some(in_use)) = (exe_dir(), default_data_dir(), data_dir()) else {
            self.data_window = None;
            return;
        };
        let state = {
            let mut s = self.data_move.lock().unwrap();
            let state = s.clone();
            s.ended = false;
            state
        };
        if state.ended {
            // a move has ended (its background thread has listed the new folder): the backups are read again
            self.backup_list = None;
            if state.unwritable {
                window.writable = false;
                self.data_window = Some(window);
            }
        }
        let mut view = data_view(&DataState {
            in_use: &in_use,
            default: &default,
            beside: &beside,
            portable: portable_mode(),
            writable: window.writable,
            move_data: window.move_data,
            moving: state.running.then_some((state.what.as_str(), state.part)),
            left: state.left.as_deref(),
        });
        // (a folder a test names wins over portable mode; the checkbox still says whether the file is there)
        view.portable = beside.join("portable.ini").is_file();
        // the folder that was in use, for the way back when a chosen folder cannot be used
        let before = (in_use != default).then(|| in_use.clone());
        match data_folder_modal(ctx, &view) {
            DataAsk::Nothing => {}
            DataAsk::Close => {
                self.data_window = None;
                self.data_move.lock().unwrap().left = None;
            }
            DataAsk::Open(name) => {
                open_folder(&in_use.join(name));
            }
            DataAsk::MoveData(on) => self.data_window = Some(DataWindow { move_data: on, ..window }),
            DataAsk::Change => {
                // the Windows window opens in the folder the program is in
                if let Some(folder) = pick_folder("Data Folder", Some(&beside)) {
                    // the default folder chosen is the default
                    let wanted = (folder != default).then(|| folder.clone());
                    if window.move_data && !same_folder(&in_use, &folder) {
                        self.start_move(in_use, folder, Switch::Choose(wanted, before));
                    } else {
                        if !(choose_data_dir(wanted.as_deref()) && data_dir().as_deref() == Some(folder.as_path())) {
                            // that folder cannot be used: back to what was in use before
                            let _ = choose_data_dir(before.as_deref());
                        }
                        self.data_folder_changed();
                    }
                }
            }
            DataAsk::UseDefault => {
                if window.move_data {
                    self.start_move(in_use, default, Switch::Choose(None, before));
                } else {
                    let _ = choose_data_dir(None);
                    self.data_folder_changed();
                }
            }
            DataAsk::Portable(on) => {
                // where the data is from then on: `Data` beside the executable, or what was in use before portable mode
                let new = if on { Some(beside.join("Data")) } else { data_dir_not_portable() };
                match new.filter(|new| window.move_data && !same_folder(&in_use, new)) {
                    Some(new) => self.start_move(in_use, new, Switch::Portable(on)),
                    None if set_portable(&beside, on) => self.data_folder_changed(),
                    None => self.data_window = Some(DataWindow { writable: false, ..window }),
                }
            }
        }
    }

    /// Starts the move of the data from the folder `old` to the folder `new` in a thread of its own; `switch` is how
    /// the new folder becomes the data folder once every copy is checked. The "Data Folder" window shows how far it
    /// is and waits for its end.
    fn start_move(&self, old: PathBuf, new: PathBuf, switch: Switch) {
        let (state, folder, ctx) = (self.data_move.clone(), self.folder.clone(), self.ctx.clone());
        *state.lock().unwrap() = MoveState { running: true, ..MoveState::default() };
        std::thread::spawn(move || {
            let said = |what: &str, part: f32| {
                let mut s = state.lock().unwrap();
                if s.what != what {
                    s.what = what.to_string();
                }
                s.part = part;
                ctx.request_repaint();
            };
            let mut unwritable = false;
            let moved = move_data(
                &old,
                &new,
                &mut || match &switch {
                    Switch::Choose(wanted, before) => {
                        let taken = choose_data_dir(wanted.as_deref()) && data_dir().is_some_and(|d| same_folder(&d, &new));
                        if !taken {
                            // that folder cannot be used: back to what was in use before
                            let _ = choose_data_dir(before.as_deref());
                        }
                        taken
                    }
                    Switch::Portable(on) => {
                        let made = exe_dir().is_some_and(|beside| set_portable(&beside, *on));
                        unwritable = !made;
                        made
                    }
                },
                &said,
            );
            Self::list_folder(&folder, &ctx);
            let mut s = state.lock().unwrap();
            *s = MoveState { ended: true, left: moved.left.then(|| old.clone()), unwritable, ..MoveState::default() };
            ctx.request_repaint();
        });
    }


    /// Finds the radios and reads them. The radios found before are asked first and are in the table as soon
    /// as they answer, in well under a second; the search of the whole network runs on behind them for radios not
    /// met before. Every radio is read in a thread of its own, so the wait is the slowest radio's and not the sum,
    /// and does not grow with the number of radios.
    fn start_search(&self) {
        let shared = self.shared.clone();
        let password = self.login_password();
        {
            let mut s = shared.lock().unwrap();
            if s.searching {
                return;
            }
            s.searching = true;
            s.started.clear();
        }
        let (folder, ctx) = (self.folder.clone(), self.ctx.clone());
        std::thread::spawn(move || {
            // the packages folder is listed first, because every radio is read with the packages' own state
            // scripts; the firmware files, each read and checked whole, are listed beside the search
            Self::list_folder(&folder, &ctx);
            // for tests and pictures: UESR_FAKE_RADIO names a file that stands for one radio; nothing is searched
            if let Some(text) = fake_radio_file() {
                let mut s = shared.lock().unwrap();
                if s.rows.is_empty() {
                    s.rows.push(fake_row(&text));
                }
                s.searching = false;
                ctx.request_repaint();
                return;
            }
            // the radios found before (in this run, or on record from an earlier one) are asked directly
            let mut known: Vec<([u8; 6], Option<Ipv4Addr>)> = shared.lock().unwrap().seen.iter().map(|(m, a)| (*m, Some(*a))).collect();
            for (m, a) in radios_on_record() {
                if !known.iter().any(|(k, _)| *k == m) {
                    known.push((m, a));
                }
            }
            let quick = radiofind::ask_known(&known).unwrap_or_default();
            Self::found(&shared, &quick, &password, false);
            let checked: Vec<[u8; 6]> = quick.iter().map(|r| r.hardware).collect();
            let mut all = radiofind::find_rest(&known, &checked).unwrap_or_default();
            for radio in quick {
                if !all.iter().any(|r| r.hardware == radio.hardware) {
                    all.push(radio);
                }
            }
            Self::found(&shared, &all, &password, true);
        });
    }

    /// Puts the radios just found into the table and starts the reading of each. `whole`: this is the whole
    /// search's list (Remote Login already tried on the radios not taken up before; rows of radios no longer found
    /// go); otherwise it is the first, quick list, whose radios have their Remote Login tried here.
    fn found(shared: &Arc<Mutex<Shared>>, radios: &[Radio], password: &str, whole: bool) {
        let mut start: Vec<Radio> = Vec::new();
        {
            let mut s = shared.lock().unwrap();
            for radio in radios {
                if radio.hardware[..3] == radiofind::LOGITECH_PREFIX {
                    match s.seen.iter_mut().find(|(m, _)| *m == radio.hardware) {
                        Some(entry) => entry.1 = radio.address,
                        None => s.seen.push((radio.hardware, radio.address)),
                    }
                }
            }
            record_radios(&s.seen);
            // a radio at work keeps its row as it is, found again or not (it may be restarting)
            let working = s.working.clone();
            for radio in radios {
                if working.contains(&radio.address) || s.started.contains(&radio.address) {
                    continue;
                }
                let before = s.last.iter().find(|(m, _)| *m == radio.hardware).map(|(_, id)| Known::Read(Box::new(id.clone())));
                let known = if whole {
                    match Self::first_state(radio) {
                        (_, true) => before.unwrap_or(Known::Reading),
                        (state, false) => state,
                    }
                } else {
                    before.unwrap_or(Known::Reading)
                };
                s.rows.retain(|r| r.radio.address != radio.address);
                s.rows.push(Row { radio: radio.clone(), known, password: String::new(), reads: 0 });
                s.started.push(radio.address);
                start.push(radio.clone());
            }
            if whole {
                s.rows.retain(|r| working.contains(&r.radio.address) || radios.iter().any(|x| x.address == r.radio.address));
                s.searching = false;
            }
            s.rows.sort_by_key(|r| r.radio.address);
        }
        for mut radio in start {
            let (shared, password) = (shared.clone(), password.to_string());
            std::thread::spawn(move || {
                if !whole {
                    let (on, banner) = radiofind::login_at(radio.address);
                    radio.remote_login = on;
                    radio.ssh_banner = banner;
                }
                let (state, login) = Self::first_state(&radio);
                {
                    let mut s = shared.lock().unwrap();
                    if let Some(row) = s.rows.iter_mut().find(|r| r.radio.address == radio.address) {
                        row.radio = radio.clone();
                        if !login {
                            row.known = state;
                        }
                    }
                }
                if login {
                    Self::read(&shared, radio.address, &password);
                }
            });
        }
    }

    /// Looks at one address (typed by the user, or a radio whose Remote Login was off) and puts it in the table.
    fn look(&self, address: Ipv4Addr) {
        if fake_radio_file().is_some() {
            return;
        }
        let shared = self.shared.clone();
        let password = self.login_password();
        {
            let mut s = shared.lock().unwrap();
            // a radio at work is not looked at again
            if s.working.contains(&address) {
                return;
            }
            let radio = Radio { address, hardware: [0; 6], answered_discovery: false, remote_login: false, ssh_banner: String::new() };
            match s.rows.iter_mut().find(|r| r.radio.address == address) {
                Some(row) => row.known = Known::Reading,
                None => s.rows.push(Row { radio, known: Known::Reading, password: String::new(), reads: 0 }),
            }
        }
        std::thread::spawn(move || {
            let radio = radiofind::probe(address);
            let (known, login) = Self::first_state(&radio);
            {
                let mut s = shared.lock().unwrap();
                if let Some(row) = s.rows.iter_mut().find(|r| r.radio.address == address) {
                    row.radio = radio;
                    row.known = known;
                }
            }
            if login {
                Self::read(&shared, address, &password);
            }
        });
    }

    fn header(&mut self, ui: &mut egui::Ui, searching: bool) {
        egui::Frame::NONE.fill(HEAD).inner_margin(egui::Margin::symmetric(18, 12)).show(ui, |ui| {
            ui.horizontal(|ui| {
                ui.add(picture(&self.logo, 40.0));
                ui.add_space(8.0);
                // the name alone, centered beside the logo; no line under it
                ui.label(RichText::new("UE Smart Radio Toolkit").size(18.0).strong().color(HEAD_INK));
                ui.with_layout(Layout::right_to_left(Align::Center), |ui| {
                    if head_button(ui, "  Add by address  ", true).clicked() {
                        self.adding = !self.adding;
                        self.address_error.clear();
                    }
                    if head_button(ui, if searching { "  Searching...  " } else { "  Search again  " }, !searching).clicked() {
                        self.start_search();
                    }
                });
            });
        });
        if self.adding {
            egui::Frame::NONE.fill(BAND).inner_margin(egui::Margin::symmetric(18, 8)).show(ui, |ui| {
                ui.horizontal(|ui| {
                    ui.label("Your radio's address:");
                    ui.add(egui::TextEdit::singleline(&mut self.address).desired_width(150.0).hint_text("192.168.1.100"));
                    if plain_button(ui, "Add").clicked() {
                        match self.address.trim().parse::<Ipv4Addr>() {
                            Ok(a) => {
                                self.look(a);
                                // picking it keeps every radio's work as it is
                                self.selected = Some(a);
                                self.renaming = None;
                                *self.rename.lock().unwrap() = RenameWork::Idle;
                                self.adding = false;
                                self.address.clear();
                            }
                            Err(_) => self.address_error = "Type an address like 192.168.1.100. The radio shows it under Settings > Advanced > Diagnostics.".to_string(),
                        }
                    }
                    ui.colored_label(RED, &self.address_error);
                    ui.allocate_space(vec2(ui.available_width(), 1.0));
                });
            });
        }
    }

    /// The hardware version as the radio gives it (shown where the model would be, since
    /// the models are always the same).
    fn hardware(id: &Identity) -> String {
        id.hardware_revision.map(|r| r.to_string()).unwrap_or_default()
    }

    /// The short state shown in the table's Wi-Fi column: text, background, text color.
    fn pill(row: &Row, packages: &[Listed]) -> (String, Color32, Color32) {
        let said = |text: &str, bg: Color32, ink: Color32| (text.to_string(), bg, ink);
        match &row.known {
            Known::Reading => said("Reading...", GRAY_BG, INK2),
            Known::PasswordNeeded => said("Password needed", WARN_BG, WARN_INK),
            Known::LoginOff => said("Remote Login is off", WARN_BG, WARN_INK),
            Known::NotARadio => said("Not a radio", GRAY_BG, INK2),
            Known::NoAnswer | Known::Failed => said("No answer", GRAY_BG, INK2),
            Known::Read(id) => Self::package_pill(Kind::Wifi, id, packages),
        }
    }

    /// The Wi-Fi or Apps column of a radio that is read: "Update available", else the
    /// version that is installed, else "Not installed".
    fn package_pill(kind: Kind, id: &Identity, packages: &[Listed]) -> (String, Color32, Color32) {
        Self::toned(list_label(kind, id.states.get(&kind), packages))
    }

    /// A label of the list with the colors of its tone: 1 green (what is installed), 2 amber ("Update available"),
    /// else grey.
    fn toned((text, tone): (String, u8)) -> (String, Color32, Color32) {
        match tone {
            1 => (text, ACC_BG, ACC_INK),
            2 => (text, WARN_BG, WARN_INK),
            _ => (text, GRAY_BG, INK2),
        }
    }


    /// A state in a rounded pill whose middle is at `x` in the row whose middle is `y`.
    fn draw_pill(ui: &egui::Ui, x: f32, y: f32, (text, bg, ink): (String, Color32, Color32)) {
        let galley = ui.painter().layout_no_wrap(text, FontId::proportional(12.5), ink);
        let pill = egui::Rect::from_center_size(egui::pos2(x, y), vec2(galley.size().x + 20.0, 20.0));
        ui.painter().rect_filled(pill, 10.0, bg);
        ui.painter().galley(egui::pos2(pill.left() + 10.0, y - galley.size().y / 2.0), galley, ink);
    }

    fn table(&mut self, ui: &mut egui::Ui, rows: &[Row], searching: bool) {
        let width = ui.available_width();
        let (packages, found) = {
            let f = self.folder.lock().unwrap();
            (f.packages.clone(), f.firmware.clone())
        };



        // Backup is the last column, and Firmware and Kernel are labels like Wi-Fi's and Apps', each with
        // room for "Update available"
        // each label stands in the middle of its column with the
        // value in the middle under it, and a thin line runs between the columns through the labels and the rows.
        // The radio's name stays at the left; the refresh arrow keeps the last 60 units, without a label or a line.
        let edges = [0.19, 0.30, 0.41, 0.50, 0.63, 0.76, 0.88].map(|part| (width * part).round());
        let middle = |i: usize| (edges[i - 1] + if i < 7 { edges[i] } else { width - 60.0 }) / 2.0;
        // the Radio column's left edge, then the middle of each column after it
        let cols = [18.0, middle(1), middle(2), middle(3), middle(4), middle(5), middle(6), middle(7)];
        // `from`: the first line drawn (1 leaves out the one after the name, where a name being typed has its box)
        let lines = |ui: &egui::Ui, r: egui::Rect, from: usize| {
            for x in &edges[from..] {
                ui.painter().vline(r.left() + x, r.y_range(), Stroke::new(1.0, LINE));
            }
        };
        let (r, _) = ui.allocate_exact_size(vec2(width, 32.0), Sense::hover());
        ui.painter().rect_filled(r, 0.0, BAND);
        for (i, name) in ["Radio", "Hardware version", "Address", "Firmware", "Kernel", "Wi-Fi update", "Apps", "Backup"].into_iter().enumerate() {
            let side = if i == 0 { Align2::LEFT_CENTER } else { Align2::CENTER_CENTER };
            ui.painter().text(egui::pos2(r.left() + cols[i], r.center().y), side, name, FontId::proportional(12.5), INK);
        }
        lines(ui, r, 0);
        ui.painter().hline(r.x_range(), r.bottom(), Stroke::new(1.0, LINE));
        if rows.is_empty() {
            let (r, _) = ui.allocate_exact_size(vec2(width, 64.0), Sense::hover());
            ui.painter().rect_filled(r, 0.0, Color32::WHITE);
            let text = if searching {
                "Looking for radios on your network..."
            } else {
                "No radios found. Check the radio is on and on the same network, then search again."
            };
            ui.painter().text(egui::pos2(r.left() + 18.0, r.center().y), Align2::LEFT_CENTER, text, FontId::proportional(14.0), INK2);
            ui.painter().hline(r.x_range(), r.bottom(), Stroke::new(1.0, LINE));
        }
        for row in rows {
            let (r, resp) = ui.allocate_exact_size(vec2(width, 46.0), Sense::click());
            let picked = self.selected == Some(row.radio.address);
            ui.painter().rect_filled(r, 0.0, if picked { SEL } else { Color32::WHITE });
            if picked {
                ui.painter().rect_filled(egui::Rect::from_min_size(r.min, vec2(4.0, r.height())), 0.0, ACC);
            }
            let y = r.center().y;
            let at = |x: f32| egui::pos2(r.left() + x, y);
            let id = if let Known::Read(id) = &row.known { Some(id) } else { None };
            let is_radio = !matches!(row.known, Known::NotARadio);
            if is_radio {
                let s = self.photo.resolution_vec2();
                let size = vec2(s.x * 30.0 / s.y, 30.0);
                picture(&self.photo, 30.0).paint_at(ui, egui::Rect::from_min_size(egui::pos2(r.left() + cols[0], y - 15.0), size));
            }
            let name = id.map(|i| i.name.clone()).unwrap_or_else(|| if is_radio { "Radio".to_string() } else { "Another device".to_string() });
            let font = FontId::proportional(14.0);

            // the name, and beside it a small pencil that turns it into a box with Save
            let name_x = r.left() + cols[0] + 62.0;
            let rename_state = self.rename.lock().unwrap().clone();
            let focus = self.rename_focus;
            let (mut begin, mut save, mut cancel, mut in_box) = (false, None::<String>, false, false);
            match (&mut self.renaming, id) {
                (Some((who, typed)), Some(_)) if *who == row.radio.address => {
                    in_box = true;
                    let field = egui::Rect::from_min_size(egui::pos2(name_x - 5.0, y - 12.0), vec2(150.0, 24.0));
                    // drawn in a layer of its own over the row, so the rows below keep their places
                    let mut over = ui.new_child(egui::UiBuilder::new().max_rect(r));
                    let ui = &mut over;
                    let edit = ui.put(field, egui::TextEdit::singleline(typed).font(font.clone()).char_limit(63));
                    if focus {
                        edit.request_focus();
                    }
                    let good = radiolink::valid_name(typed);
                    let enter = edit.lost_focus() && ui.input(|i| i.key_pressed(egui::Key::Enter));
                    let escape = ui.input(|i| i.key_pressed(egui::Key::Escape));
                    let save_at = egui::Rect::from_min_size(egui::pos2(field.right() + 6.0, y - 11.0), vec2(46.0, 22.0));
                    let button = egui::Button::new(RichText::new("Save").size(12.5).color(Color32::WHITE)).fill(if good.is_ok() { ACC } else { LINE }).corner_radius(4);
                    let pressed = ui.put(save_at, button).clicked();
                    let cancel_at = egui::Rect::from_min_size(egui::pos2(save_at.right() + 4.0, y - 11.0), vec2(22.0, 22.0));
                    cancel = ui.put(cancel_at, egui::Button::new(RichText::new("\u{2715}").size(12.5).color(INK2)).frame(false)).on_hover_text("Keep the old name").clicked() || escape;
                    match &good {
                        Ok(name) if pressed || enter => save = Some(name.clone()),
                        // what is wrong with the name, below the box, small
                        Err(why) if !typed.is_empty() => {
                            ui.painter().text(egui::pos2(field.left() + 5.0, field.bottom() - 1.0), Align2::LEFT_TOP, why, FontId::proportional(10.5), RED);
                        }
                        _ => {}
                    }
                }
                _ => {
                    let waiting = matches!(&rename_state, RenameWork::Running(a) if *a == row.radio.address);
                    // a radio at work says so under its name, with a thin bar along the row's foot
                    let at_work = self.running_on(row.radio.address);
                    let name_y = if at_work.is_some() { y - 8.0 } else { y };
                    let shown = ui.painter().text(egui::pos2(r.left() + cols[0] + 62.0, name_y), Align2::LEFT_CENTER, if waiting { "Renaming...".to_string() } else { name.clone() }, font.clone(), if waiting { INK2 } else { INK });
                    if let Some((word, part)) = at_work {
                        let part = part.clamp(0.0, 1.0);
                        ui.painter().text(egui::pos2(name_x, y + 3.0), Align2::LEFT_TOP, format!("{} · {:.0}%", word, part * 100.0), FontId::proportional(11.5), ACC_INK);
                        let foot = egui::Rect::from_min_size(egui::pos2(r.left(), r.bottom() - 3.0), vec2(r.width() * part, 3.0));
                        ui.painter().rect_filled(foot, 0.0, ACC);
                    }
                    if id.is_some() && at_work.is_none() && !waiting {
                        let spot = egui::Rect::from_center_size(egui::pos2(shown.right() + 15.0, name_y), vec2(22.0, 22.0));
                        let pencil = ui.interact(spot, ui.scope_id().with(("rename", row.radio.address)), Sense::click()).on_hover_text("Rename this radio");
                        if pencil.hovered() {
                            ui.painter().rect_filled(spot, 4.0, BAND);
                            ui.ctx().set_cursor_icon(egui::CursorIcon::PointingHand);
                        }
                        // a small pencil drawn in grey (the font's own pencil is bright orange)
                        let (c, ink) = (spot.center(), if pencil.hovered() { INK } else { INK2 });
                        ui.painter().line_segment([egui::pos2(c.x - 2.5, c.y + 2.5), egui::pos2(c.x + 4.5, c.y - 4.5)], Stroke::new(3.2, ink));
                        ui.painter().add(egui::Shape::convex_polygon(vec![egui::pos2(c.x - 6.0, c.y + 6.0), egui::pos2(c.x - 4.6, c.y + 1.4), egui::pos2(c.x - 1.4, c.y + 4.6)], ink, Stroke::NONE));
                        begin = pencil.clicked();
                    }
                    if let RenameWork::Failed(a, why) = &rename_state {
                        if *a == row.radio.address {
                            ui.painter().text(egui::pos2(name_x, y + 9.0), Align2::LEFT_TOP, why, FontId::proportional(10.5), RED);
                        }
                    }
                }
            }
            self.rename_focus = false;
            if begin {
                self.renaming = Some((row.radio.address, name.clone()));
                self.rename_focus = true;
                *self.rename.lock().unwrap() = RenameWork::Idle;
            } else if cancel {
                self.renaming = None;
            } else if let (Some(new), Some(id)) = (save, id) {
                self.renaming = None;
                if new != id.name && fake_radio_file().is_none() {
                    let (shared, work, address, password, id) = (self.shared.clone(), self.rename.clone(), row.radio.address, row.password.clone(), id.as_ref().clone());
                    let ctx = self.ctx.clone();
                    *work.lock().unwrap() = RenameWork::Running(address);
                    std::thread::spawn(move || {
                        match radiolink::rename(address, &password, &id, &new) {
                            Ok(now) => {
                                remember(&now.hardware_address, &format!("Renamed {}", new));
                                Self::set_known(&shared, address, Known::Read(Box::new(now)), &password);
                                *work.lock().unwrap() = RenameWork::Idle;
                            }
                            Err(e) => *work.lock().unwrap() = RenameWork::Failed(address, format!("Not renamed: {}.", e)),
                        }
                        ctx.request_repaint();
                    });
                }
            }
            ui.painter().text(at(cols[1]), Align2::CENTER_CENTER, id.map(|i| Self::hardware(i)).unwrap_or_default(), font.clone(), INK);
            ui.painter().text(at(cols[2]), Align2::CENTER_CENTER, row.radio.address.to_string(), font.clone(), INK);
            if let Some(i) = id {
                // the firmware: its version, or "Update available"
                let firmware = firmware_label(i, &found);
                if !firmware.0.is_empty() {
                    Self::draw_pill(ui, r.left() + cols[3], y, Self::toned(firmware));
                }
                // the kernel: its number ("hf" after the Modified kernel's), or "Update available"; the label
                // alone (the word Custom, Stock or Community is not needed in this line)
                let number = kernel_label(i, &packages);
                if !number.0.is_empty() {
                    Self::draw_pill(ui, r.left() + cols[4], y, Self::toned(number));
                }
            }
            Self::draw_pill(ui, r.left() + cols[5], y, Self::pill(row, &packages));
            if let Some(i) = id {
                Self::draw_pill(ui, r.left() + cols[6], y, Self::package_pill(Kind::Apps, i, &packages));
            }
            // the newest backup of the radio on this PC, and how many there are
            if let Some(i) = id {
                let (last, n) = Self::backup_cell(&i.hardware_address);
                if n == 0 {
                    ui.painter().text(at(cols[7]), Align2::CENTER_CENTER, "None", FontId::proportional(14.0), INK2);
                } else {
                    ui.painter().text(egui::pos2(r.left() + cols[7], y - 1.0), Align2::CENTER_BOTTOM, last, FontId::proportional(14.0), INK);
                    ui.painter().text(egui::pos2(r.left() + cols[7], y + 1.0), Align2::CENTER_TOP, if n == 1 { "1 backup".to_string() } else { format!("{} backups", n) }, FontId::proportional(11.5), INK2);
                }
            }

            // a circular arrow at the far right of each radio's line: reads this one radio again, without a search. Not there
            // while the radio is at work or a search runs; a turning wait sign while it is read.
            let mut refresh = false;
            if is_radio && !searching && self.running_on(row.radio.address).is_none() && !self.restarting(row.radio.address) {
                let spot = egui::Rect::from_center_size(egui::pos2(r.right() - 30.0, y), vec2(26.0, 26.0));
                if self.refreshing.lock().unwrap().contains(&row.radio.address) {
                    egui::Spinner::new().size(18.0).color(INK2).paint_at(ui, spot.shrink(4.0));
                    ui.ctx().request_repaint_after(Duration::from_millis(100));
                } else {
                    let arrow = ui.interact(spot, ui.scope_id().with(("refresh", row.radio.address)), Sense::click()).on_hover_text("Refresh this radio");
                    if arrow.hovered() {
                        ui.painter().rect_filled(spot, 4.0, BAND);
                        ui.ctx().set_cursor_icon(egui::CursorIcon::PointingHand);
                    }
                    let (c, ink, radius) = (spot.center(), if arrow.hovered() { INK } else { INK2 }, 8.0_f32);
                    let on_circle = |degrees: f32| egui::pos2(c.x + radius * degrees.to_radians().cos(), c.y + radius * degrees.to_radians().sin());
                    // an open circle, the gap at the right, and a head at its end that points along the turn
                    let arc: Vec<egui::Pos2> = (0..=28).map(|i| on_circle(40.0 + i as f32 * 10.0)).collect();
                    ui.painter().add(egui::Shape::line(arc, Stroke::new(1.8, ink)));
                    let (end, a) = (on_circle(320.0), 320.0_f32.to_radians());
                    let (along, across) = (vec2(-a.sin(), a.cos()), vec2(a.cos(), a.sin()));
                    ui.painter().add(egui::Shape::convex_polygon(vec![end + along * 5.0, end + across * 3.8, end - across * 3.8], ink, Stroke::NONE));
                    refresh = arrow.clicked();
                }
            }
            if refresh {
                self.start_refresh(row);
            }
            lines(ui, r, if in_box { 1 } else { 0 });
            ui.painter().hline(r.x_range(), r.bottom(), Stroke::new(1.0, LINE));
            // another radio can be picked while one works; each keeps its own rows (swapped in ui())
            if resp.clicked() && !picked && !begin && !in_box && !refresh {
                self.selected = Some(row.radio.address);
                self.typed_password.clear();
                self.renaming = None;
                *self.rename.lock().unwrap() = RenameWork::Idle;
            }
            if resp.hovered() {
                ui.ctx().set_cursor_icon(egui::CursorIcon::PointingHand);
            }
        }
    }

    /// Reads one radio of the table again (the arrow at the end of its line), in a background thread: whether its
    /// Remote Login answers, then the reading, as a search does it for every radio. The line keeps what it shows
    /// until the new reading is in.
    fn start_refresh(&self, row: &Row) {
        if fake_radio_file().is_some() {
            return;
        }
        let (shared, refreshing, ctx, mut radio) = (self.shared.clone(), self.refreshing.clone(), self.ctx.clone(), row.radio.clone());
        let password = if row.password.is_empty() { self.login_password() } else { row.password.clone() };
        {
            let mut now = refreshing.lock().unwrap();
            if now.contains(&radio.address) {
                return;
            }
            now.push(radio.address);
        }
        std::thread::spawn(move || {
            let (on, banner) = radiofind::login_at(radio.address);
            radio.remote_login = on;
            radio.ssh_banner = banner;
            let (state, login) = Self::first_state(&radio);
            {
                let mut s = shared.lock().unwrap();
                // a search or an action that began meanwhile reads the radio itself
                let taken = s.searching || s.working.contains(&radio.address);
                if let Some(row) = s.rows.iter_mut().find(|r| r.radio.address == radio.address).filter(|_| !taken) {
                    row.radio = radio.clone();
                    if !login {
                        row.known = state;
                    }
                }
            }
            if login {
                Self::read(&shared, radio.address, &password);
            }
            refreshing.lock().unwrap().retain(|a| *a != radio.address);
            ctx.request_repaint();
        });
    }

    /// One line of the panel of facts: a name and what the radio says; nothing when the radio gave no value.
    fn fact(ui: &mut egui::Ui, name: &str, value: &str) {
        Self::fact_in(ui, name, value, INK);
    }

    fn fact_in(ui: &mut egui::Ui, name: &str, value: &str, color: Color32) {
        if value.trim().is_empty() {
            return;
        }
        ui.horizontal_top(|ui| {
            ui.allocate_ui_with_layout(vec2(120.0, 18.0), Layout::top_down(Align::Min), |ui| {
                ui.set_width(120.0);
                ui.label(RichText::new(name).size(13.0).color(INK2));
            });
            ui.add(egui::Label::new(RichText::new(value).size(13.5).color(color)).wrap());
        });
        ui.add_space(5.0);
    }

    /// The panel on the right: what the radio says about itself.
    fn facts(ui: &mut egui::Ui, row: &Row, id: &Identity) {
        egui::Frame::NONE.fill(Color32::WHITE).stroke(Stroke::new(1.0, LINE)).corner_radius(8).inner_margin(egui::Margin::symmetric(14, 12)).show(ui, |ui| {
            ui.set_width(ui.available_width());
            ui.label(RichText::new("About this radio").color(INK).strong().size(15.0));
            ui.add_space(8.0);
            Self::fact(ui, "Name", &id.name);

            Self::fact(ui, "Model", if id.model.contains("Baby") { "UE Smart Radio / Squeezebox Radio" } else { id.model.trim() });
            Self::fact(ui, "Hardware version", &Self::hardware(id));
            Self::fact(ui, "Address", &row.radio.address.to_string());
            Self::fact(ui, "Hardware address", &id.hardware_address);
            Self::fact(ui, "Firmware", &id.firmware);
            Self::fact(ui, "Wi-Fi network", &id.network);
            Self::fact(ui, "Wi-Fi signal", &id.signal_dbm.map(|d| format!("{} ({} dBm)", id.signal_word(), d)).unwrap_or_default());

            // the radio's own Wi-Fi software is called "Stock"; an installed update shows just its version
            let software = if id.wifi_running.contains("/etc/ar6000/") || id.wifi_running.contains("/custom/") {
                wifi::short_version(&id.wifi_package)
            } else {
                "Stock".to_string()
            };
            Self::fact(ui, "Wi-Fi software", &software);
            Self::fact(ui, "Apps", &id.streaming_apps.join(", "));
            let free = match (id.free_applets_kb, id.free_storage_kb) {
                (Some(a), Some(s)) => format!("{:.1} MB for apps, {} KB for settings", a as f64 / 1024.0, s),
                _ => String::new(),
            };
            Self::fact(ui, "Free space", &free);
            // the flash, read only: the short words alone, red when no spares remain
            let (flash, warn) = id.flash_words();
            Self::fact_in(ui, "Flash", &flash, if warn { RED } else { INK });
            Self::fact(ui, "Last change", &last_change(&id.hardware_address).unwrap_or_default());
        });
    }

    /// The radio picked: who it is, then its rows on the left and what it says about itself on the right.
    fn detail(&mut self, ui: &mut egui::Ui, row: &Row) {
        let id = if let Known::Read(id) = &row.known { Some(id.as_ref()) } else { None };

        // no picture here: the radio's picture is in the list above, and so is the rename (a small pencil beside the name)
        ui.horizontal(|ui| {
            ui.vertical(|ui| {
                ui.label(RichText::new(id.map(|i| i.name.as_str()).unwrap_or("Radio")).size(20.0).strong().color(INK));
                let hardware = id.map(|i| Self::hardware(i)).filter(|h| !h.is_empty()).map(|h| format!("Hardware version {} · ", h)).unwrap_or_default();
                ui.label(RichText::new(format!("{}{}", hardware, row.radio.address)).size(13.5).color(INK2));
            });
        });
        ui.add_space(12.0);
        let nothing = |_: &mut egui::Ui| {};
        match &row.known {
            Known::Read(id) => {
                let left = (ui.available_width() * 0.56).floor();
                ui.horizontal_top(|ui| {
                    ui.allocate_ui_with_layout(vec2(left, 10.0), Layout::top_down(Align::Min), |ui| {
                        ui.set_width(left);
                        self.rows_of(ui, row, id);
                    });
                    ui.add_space(6.0);
                    let right = ui.available_width();
                    ui.allocate_ui_with_layout(vec2(right, 10.0), Layout::top_down(Align::Min), |ui| {
                        ui.set_width(right);
                        Self::facts(ui, row, id);
                        // "Restart radio", under "About this radio" at the right; not shown while this radio is at
                        // work, as the cards' buttons
                        ui.add_space(10.0);
                        let state = self.restarts.lock().unwrap().get(&row.radio.address).cloned();
                        ui.allocate_ui_with_layout(vec2(right, 34.0), Layout::right_to_left(Align::Center), |ui| match state {
                            Some(None) => {
                                ui.label(RichText::new("The radio is restarting. Waiting for it to come back.").size(13.5).color(INK2));
                            }
                            other => {
                                if self.running_on(row.radio.address).is_none() && plain_button(ui, "Restart radio").clicked() {
                                    self.restart_ask = Some(row.radio.address);
                                }
                                if let Some(Some(why)) = other {
                                    ui.label(RichText::new(why).size(13.5).color(RED));
                                }
                            }
                        });
                    });
                });
            }
            Known::Reading => item(ui, false, "...", "Reading this radio", "One moment.", INK2, 0.0, nothing, nothing),
            Known::PasswordNeeded => {
                let mut go = false;
                let typed = &mut self.typed_password;
                item(ui, true, "P", "This radio has its own password", "Type the radio's Remote Login password.", INK2, 290.0, |ui| {
                    go = main_button(ui, "Connect").clicked();
                    ui.add(egui::TextEdit::singleline(typed).password(true).desired_width(150.0));
                }, nothing);
                if go && !self.typed_password.is_empty() {
                    let (shared, address, password) = (self.shared.clone(), row.radio.address, std::mem::take(&mut self.typed_password));
                    // kept for this run, and tried on the other radios that ask for a password
                    let others: Vec<Ipv4Addr> = {
                        let mut s = shared.lock().unwrap();
                        if !s.typed.contains(&password) {
                            s.typed.push(password.clone());
                        }
                        s.rows.iter().filter(|r| r.radio.address != address && matches!(r.known, Known::PasswordNeeded)).map(|r| r.radio.address).collect()
                    };
                    Self::set_known(&shared, address, Known::Reading, "");
                    std::thread::spawn(move || {
                        Self::read(&shared, address, &password);
                        for other in others {
                            let shared = shared.clone();
                            std::thread::spawn(move || Self::read(&shared, other, radiolink::DEFAULT_PASSWORD));
                        }
                    });
                }
            }
            Known::LoginOff => {
                let mut again = false;
                item(ui, true, "R", "Remote Login is off on this radio",
                    "Turn it on at the radio: Home > Settings > Advanced > Remote Login > Enable SSH.",
                    INK2, 130.0, |ui| again = plain_button(ui, "Look again").clicked(), nothing);
                if again {
                    self.look(row.radio.address);
                }
            }
            Known::NotARadio => item(ui, false, "?", "This is not a UE Smart Radio or Squeezebox Radio", "The Toolkit leaves other devices alone.", INK2, 0.0, nothing, nothing),
            Known::NoAnswer | Known::Failed => {
                let mut again = false;


                item(ui, false, "?", "Nothing answered at this address",
                    "Check the radio is on and on the same network.",
                    INK2, 130.0, |ui| again = plain_button(ui, "Look again").clicked(), nothing);
                if again {
                    self.look(row.radio.address);
                }
            }
        }
    }

    /// Opens the firmware file selected for the radio picked and checks it whole, in a background thread; the Firmware card
    /// shows the answer and, when the file is good, goes on to show it on the radio.
    fn open_firmware(&self, path: PathBuf) {
        let (slot, ctx) = (self.firmware.clone(), self.ctx.clone());
        *self.fw_send.lock().unwrap() = FwSend::Idle;
        let name = path.file_name().map(|n| n.to_string_lossy().to_string()).unwrap_or_default();
        *slot.lock().unwrap() = Fw::Checking(name.clone());
        std::thread::spawn(move || {
            *slot.lock().unwrap() = match firmware::open(&path) {
                Ok(image) => Fw::Good(Box::new(image)),
                Err(why) => Fw::Bad(name, why),
            };
            ctx.request_repaint();
        });
    }

    /// Offers the opened firmware to the radio picked, from this PC (the update shows in the
    /// radio's own menu and is picked with the knob). A watcher reads
    /// the radio again once it has the whole update and has restarted.
    fn offer_firmware(&self, row: &Row, id: &Identity, image: radiolink::firmware::Image) {
        if fake_radio_file().is_some() {
            return;
        }
        let radio = row.radio.address;
        let Some(ip) = local_ip_for(radio) else {
            *self.fw_send.lock().unwrap() = FwSend::Failed("This PC can't reach the radio's network.".to_string());
            return;
        };
        match radiolink::offer::start(&image, ip, "UE Smart Radio Toolkit", Some(radio)) {
            Err(why) => *self.fw_send.lock().unwrap() = FwSend::Failed(why),
            Ok(offer) => {
                *self.fw_send.lock().unwrap() = FwSend::Idle;
                *self.offer.lock().unwrap() = Some(Offering { offer, radio, name: image.name(), before: id.firmware.clone(), result: None });
                let (slot, shared, ctx, password) = (self.offer.clone(), self.shared.clone(), self.ctx.clone(), row.password.clone());
                let (hw, version, name) = (id.hardware_address.clone(), image.version.clone(), image.name());
                std::thread::spawn(move || Self::watch_offer(slot, shared, ctx, radio, password, hw, version, name));
            }
        }
    }

    /// Waits for the radio to have the whole update, then reads it until it answers with the new firmware.
    #[allow(clippy::too_many_arguments)]
    fn watch_offer(slot: Arc<Mutex<Option<Offering>>>, shared: Arc<Mutex<Shared>>, ctx: egui::Context, radio: Ipv4Addr, password: String, hw: String, version: String, name: String) {
        loop {
            std::thread::sleep(Duration::from_secs(1));
            ctx.request_repaint();
            let guard = slot.lock().unwrap();
            let Some(o) = guard.as_ref() else { return };
            if o.radio != radio {
                return;
            }
            if o.offer.status().downloaded.contains(&radio) {
                break;
            }
            if !o.offer.running() {
                return;
            }
        }
        // the radio now checks the update, writes it and restarts by itself: about two to five minutes
        let finish = |good: bool, text: String| {
            if let Some(o) = slot.lock().unwrap().as_mut() {
                o.offer.stop();
                o.result = Some((good, text));
            }
            ctx.request_repaint();
        };
        let begin = Instant::now();
        std::thread::sleep(Duration::from_secs(60));
        while begin.elapsed() < Duration::from_secs(15 * 60) {
            if slot.lock().unwrap().is_none() {
                return;
            }
            if let Ok(now) = radiolink::identify(radio, &password) {
                if now.hardware_address == hw && now.firmware.trim() == version.trim() {
                    remember(&hw, &format!("{} installed", name));
                    Self::set_known(&shared, radio, Known::Read(Box::new(now)), &password);
                    finish(true, format!("Your radio now has {}.", name));
                    return;
                }
            }
            std::thread::sleep(Duration::from_secs(10));
        }
        Self::await_radio(&shared, radio);
        finish(false, "No new firmware after 15 minutes. Check the radio's screen. If it shows an error, it kept its old firmware.".to_string());
    }


    /// Installs the opened firmware file on the radio picked, in a background thread, with nobody at the radio; the radio is read
    /// again afterward. Not offered in the window (the radio's own menu is used); `radiolink <address> firmware-install <file>` runs it.
    #[allow(dead_code)]
    fn install_firmware(&self, row: &Row, id: &Identity, image: radiolink::firmware::Image) {
        let (shared, slot, ctx, address, password, id) = (self.shared.clone(), self.fw_send.clone(), self.ctx.clone(), row.radio.address, row.password.clone(), id.clone());
        *slot.lock().unwrap() = FwSend::Installing("Starting".to_string(), 0.0);
        std::thread::spawn(move || {
            let step = |text: &str, part: f32| {
                *slot.lock().unwrap() = FwSend::Installing(text.to_string(), part);
                ctx.request_repaint();
            };
            *slot.lock().unwrap() = match radiolink::firmware::install(address, &password, &id, &image, &step) {
                Ok(now) => {
                    let done = format!("{} installed", image.name());
                    remember(&now.hardware_address, &done);
                    Self::set_known(&shared, address, Known::Read(Box::new(now)), &password);
                    FwSend::Installed(format!("{}. Installed.", done))
                }
                Err(why) => FwSend::Failed(why),
            };
            ctx.request_repaint();
        });
    }

    fn take_off_firmware(&self, row: &Row) {
        if fake_radio_file().is_some() {
            return;
        }
        let (shared, slot, ctx, address, password) = (self.shared.clone(), self.fw_send.clone(), self.ctx.clone(), row.radio.address, row.password.clone());
        std::thread::spawn(move || {
            *slot.lock().unwrap() = match radiolink::firmware::take_off(address, &password) {
                Ok(now) => {
                    Self::set_known(&shared, address, Known::Read(Box::new(now)), &password);
                    FwSend::Idle
                }
                Err(why) => FwSend::Failed(why),
            };
            ctx.request_repaint();
        });
    }

    /// The cards of the radio picked: Backup, Wi-Fi update, Firmware, Apps, Kernel.
    fn rows_of(&mut self, ui: &mut egui::Ui, row: &Row, id: &Identity) {
        let (packages, found, listing, firmware_listed) = {
            let f = self.folder.lock().unwrap();
            (f.packages.clone(), f.firmware.clone(), f.listing, f.firmware_listed)
        };
        // a selection belongs to the listing it was made from: the folder listed again drops it
        self.choices.retain(|_, c| c.listing == listing);
        if self.select.as_ref().is_some_and(|d| d.listing != listing) {
            self.select = None;
        }
        // a list that was asked for when the folder had changed opens now that the folder has been listed again
        if let Some((slot, before)) = self.select_wait {
            if listing > before && (slot != Slot::Firmware || firmware_listed) {
                self.select_wait = None;
                self.select = Some(SelectDialog { slot, listing, picked: first_pick(&Self::lines_of(slot, id, &packages, &found)) });
            }
        }
        self.show_hooks(id, &packages, &found, listing, firmware_listed);
        // the Backup row is the first
        let others = self.busy_but(None) || self.restarting(row.radio.address);
        self.backup_row(ui, row, id, others);
        self.package_row(ui, row, id, Kind::Wifi, &packages, listing);
        // the Apps row comes after the Firmware row
        self.firmware_row(ui, row, id, &found, listing, firmware_listed);
        self.package_row(ui, row, id, Kind::Apps, &packages, listing);
        self.package_row(ui, row, id, Kind::Kernel, &packages, listing);
        // the "Select package" list of the card it was opened from
        if let Some(d) = self.select.clone() {
            let lines = Self::lines_of(d.slot, id, &packages, &found);
            let folder = data_dir().map(|d| d.join("Packages")).unwrap_or_default();
            match select_modal(ui.ctx(), d.slot.name(), &folder, &lines, d.picked) {
                Selecting::Open(picked) => self.select = Some(SelectDialog { picked, ..d }),
                Selecting::Closed => self.select = None,
                Selecting::Selected(i) => {
                    self.select = None;
                    self.choices.insert(d.slot, Choice { listing, line: lines[i].clone() });
                }
            }
        }
    }

    /// The lines of a card's "Select package" list.
    fn lines_of(slot: Slot, id: &Identity, packages: &[Listed], found: &[firmware::Found]) -> Vec<Line> {
        match slot {
            Slot::Package(kind) => package_lines(kind, id.states.get(&kind), packages),
            Slot::Firmware => firmware_lines(id, found),
        }
    }

    /// For pictures: the `show.` lines of UESR_FAKE_RADIO's file, done once after the folder has been listed.
    /// `show.select=Apps` opens that card's "Select package" list; `show.choice.Apps=2` selects the list's second line
    /// in that card; `show.press=Apps` presses the button that selection added; `show.data_folder=yes` opens the
    /// "Data Folder" window, as "Change" in the bottom line does, and `show.moving=yes` opens it as it is while
    /// the data is moved (drawn only: nothing is moved); `show.backup=0.4 Reading mtd1_ubi.bin, 3 of 8.` draws the
    /// Backup row as it is while a backup runs, and `show.backup=stopping` as it is after Stop. The cards are named as their lists
    /// are: Wi-Fi, Firmware, Apps, Kernel. Nothing is ever started on a radio while the fake radio is set.
    fn show_hooks(&mut self, id: &Identity, packages: &[Listed], found: &[firmware::Found], listing: u64, firmware_listed: bool) {
        if self.show_hook_done || listing == 0 || !firmware_listed {
            return;
        }
        self.show_hook_done = true;
        let Some(text) = fake_radio_file() else { return };
        let slot_of = |name: &str| [Slot::Package(Kind::Wifi), Slot::Firmware, Slot::Package(Kind::Apps), Slot::Package(Kind::Kernel)].into_iter().find(|s| s.name() == name.trim());
        for (key, value) in text.lines().filter_map(|l| l.trim().split_once('=')) {
            if let Some(slot) = key.strip_prefix("show.choice.").and_then(slot_of) {
                let lines = Self::lines_of(slot, id, packages, found);
                if let Some(line) = value.trim().parse::<usize>().ok().and_then(|n| lines.get(n.wrapping_sub(1))).filter(|l| l.selectable) {
                    self.choices.insert(slot, Choice { listing, line: line.clone() });
                }
            } else if key == "show.select" {
                if let Some(slot) = slot_of(value) {
                    self.select = Some(SelectDialog { slot, listing, picked: first_pick(&Self::lines_of(slot, id, packages, found)) });
                }
            } else if key == "show.data_folder" {
                if value.trim() == "yes" {
                    self.data_window = Some(DataWindow::open());
                }
            } else if key == "show.moving" {
                // the window as it is while the data is moved, drawn only: nothing is moved, and it does not end
                if value.trim() == "yes" {
                    self.data_window = Some(DataWindow::open());
                    *self.data_move.lock().unwrap() = MoveState { running: true, what: "Full Backup, 2 of 3.".to_string(), part: 0.58, ..MoveState::default() };
                }
            } else if key == "show.backup" {
                // the Backup row as it is while a backup runs, drawn only: how far along (0 to 1) and the row's
                // line, or "stopping" for the row after Stop was pressed
                let (part, line) = value.trim().split_once(' ').unwrap_or((value.trim(), ""));
                if part == "stopping" {
                    self.stop_backup.store(true, Ordering::SeqCst);
                }
                *self.backup.lock().unwrap() = BackupWork::Running { text: line.replace("\\n", "\n"), part: part.parse().unwrap_or(0.4), restore: line.starts_with("Restoring") };
            } else if key == "show.press" {
                if let (Some(Slot::Package(kind)), Some(c)) = (slot_of(value), slot_of(value).and_then(|s| self.choices.get(&s))) {
                    // as the card's own button does it, short of starting anything
                    *self.card_work(kind).lock().unwrap() = match pending(kind, &c.line, id.states.get(&kind), packages) {
                        None => Work::NotSupported,
                        Some(p) if !p.questions.is_empty() => Work::Ask(p),
                        Some(_) => Work::Idle,
                    };
                }
            }
        }
    }

    /// The state of the Wi-Fi, Apps or Kernel card of the radio picked.
    fn card_work(&self, kind: Kind) -> Arc<Mutex<Work>> {
        match kind {
            Kind::Wifi => self.work.clone(),
            Kind::Apps => self.apps.clone(),
            Kind::Kernel => self.kernel.clone(),
        }
    }

    /// True while a Wi-Fi, Apps or Kernel card of the radio picked works, the card of `kind` left out.
    fn busy_but(&self, kind: Option<Kind>) -> bool {
        Kind::ALL.into_iter().filter(|k| Some(*k) != kind).any(|k| matches!(*self.card_work(k).lock().unwrap(), Work::Running { .. }))
    }

    /// The Wi-Fi, Apps or Kernel card: all three are drawn the same
    /// way, from what the package's own state script said about the radio and from the packages in the folder. The
    /// sentence says what the radio has; the buttons are Remove, Select package, and after a selection Update or
    /// Install.
    fn package_row(&mut self, ui: &mut egui::Ui, row: &Row, id: &Identity, kind: Kind, packages: &[Listed], listing: u64) {
        let (letter, title) = match kind {
            Kind::Wifi => ("W", "Wi-Fi update"),
            Kind::Apps => ("A", "Apps"),
            Kind::Kernel => ("K", "Kernel"),
        };
        let slot = self.card_work(kind);
        let work = slot.lock().unwrap().clone();
        // nothing starts here while another card of this radio works
        let others_busy = self.busy_but(Some(kind)) || self.backup_busy() || matches!(*self.fw_send.lock().unwrap(), FwSend::Installing(..));
        let state = id.states.get(&kind);
        let nothing = |_: &mut egui::Ui| {};
        let mut next: Option<Work> = None;
        let mut install: Option<Pending> = None;
        let mut remove: Option<(Removal, bool)> = None;
        let mut restart: Option<String> = None;
        let mut open_list = false;
        match &work {
            Work::Running { text, part, since } => {
                // a step creeps forward a little while it runs, so the bar is seen to be alive
                let part = (part + (since.elapsed().as_secs_f32() * 0.004).min(0.10)).min(0.97);
                item(ui, true, letter, title, text, INK2, 0.0, nothing, |ui| {
                    ui.add_space(6.0);
                    ui.add(egui::ProgressBar::new(part).desired_height(6.0).fill(ACC));
                });
            }
            Work::Ask(p) if !p.questions.is_empty() => {
                // the question is the package's, or the one the radio's state asks for
                let q = p.questions[0].clone();
                item(ui, true, letter, &q.ask, &q.text, INK2, 230.0, |ui| {
                    // right to left: the main button first
                    if main_button(ui, "Yes, install").clicked() {
                        let mut p = p.clone();
                        p.command = with_argument(&p.command, &q.argument);
                        p.questions.remove(0);
                        if p.questions.is_empty() {
                            install = Some(p);
                        } else {
                            next = Some(Work::Ask(p));
                        }
                    }
                    if plain_button(ui, q.no).clicked() {
                        next = Some(Work::Idle);
                    }
                }, nothing);
            }
            Work::ConfirmRemove(r, ticked) => {
                let ticked = *ticked;
                let text = match &r.option {
                    Some(o) if ticked => o.text.clone(),
                    _ => r.ask_text.clone(),
                };
                let mut toggled = None;
                item(ui, true, letter, &r.ask, &text, INK2, 230.0, |ui| {
                    if main_button(ui, "Yes, remove").clicked() {
                        remove = Some((r.clone(), ticked));
                    }
                    if plain_button(ui, "Keep it").clicked() {
                        next = Some(Work::Idle);
                    }
                }, |ui| {
                    if let Some(o) = &r.option {
                        ui.add_space(6.0);
                        let mut t = ticked;
                        if ui.checkbox(&mut t, RichText::new(&o.label).color(INK)).changed() {
                            toggled = Some(t);
                        }
                    }
                });
                if let Some(t) = toggled {
                    next = Some(Work::ConfirmRemove(r.clone(), t));
                }
            }
            Work::NotSupported => {
                // a package that holds something this Toolkit does not know is never installed
                item(ui, true, letter, "This package contains information not supported by this Toolkit version.", "Check for an updated Toolkit or package.", INK2, 120.0, |ui| {
                    if main_button(ui, "Cancel").clicked() {
                        next = Some(Work::Idle);
                    }
                }, nothing);
            }
            Work::Idle | Work::Done { .. } | Work::Ask(_) => {
                let chosen = self.choices.get(&Slot::Package(kind)).map(|c| c.line.clone());
                let card = package_card(kind, id, packages, chosen.as_ref());
                let (text, color) = match &work {
                    Work::Done { good, text } => (text.clone(), if *good { ACC_INK } else { RED }),
                    _ => (card.text.clone(), INK2),
                };
                // left to right: Remove, Select package, then the button of a selection; or Restart alone
                let mut buttons: Vec<(String, bool)> = Vec::new();
                if !others_busy && card.open {
                    if card.restart.is_some() {
                        buttons.push(("Restart".to_string(), true));
                    } else {
                        if card.remove {
                            buttons.push(("Remove".to_string(), false));
                        }
                        if card.select {
                            buttons.push(("Select package".to_string(), false));
                        }
                        if let Some(a) = &card.action {
                            buttons.push((a.clone(), true));
                        }
                    }
                }
                let reserve: f32 = buttons.iter().map(|(b, _)| card_button_width(ui, b)).sum();
                let mut pressed: Option<usize> = None;
                // the green edge where the radio has something of this kind
                let has = match state {
                    Some(s) => !s.installed.is_empty() || !s.current.is_empty() || !s.restart.is_empty(),
                    None => kind == Kind::Kernel && kernel::name(id).is_some(),
                };
                item(ui, has && !buttons.is_empty(), letter, title, &text, color, reserve, |ui| {
                    // right to left: the last button first
                    for (i, (b, main)) in buttons.iter().enumerate().rev() {
                        if card_button(ui, b, *main).clicked() {
                            pressed = Some(i);
                        }
                    }
                }, nothing);
                match pressed.map(|i| buttons[i].0.as_str()) {
                    Some("Restart") => restart = card.restart.clone(),
                    Some("Remove") => {
                        if let Some(r) = removal(kind, id, packages) {
                            // a Remove that did not finish is run again as it is; otherwise the package's question
                            // first, its choice ticked as it comes
                            if r.ask.is_empty() || state.is_some_and(|s| s.installed.is_empty()) {
                                remove = Some((r, false));
                            } else {
                                let ticked = r.option.is_some();
                                next = Some(Work::ConfirmRemove(r, ticked));
                            }
                        }
                    }
                    Some("Select package") => open_list = true,
                    Some(_) => {
                        if let Some(line) = &chosen {
                            match pending(kind, line, state, packages) {
                                None => next = Some(Work::NotSupported),
                                Some(p) if p.questions.is_empty() => install = Some(p),
                                Some(p) => next = Some(Work::Ask(p)),
                            }
                        }
                    }
                    None => {}
                }
            }
        }
        if open_list {
            self.open_select(Slot::Package(kind), listing, &package_lines(kind, state, packages));
        }
        // the selection is dropped once its action starts
        if let Some(p) = install {
            self.choices.remove(&Slot::Package(kind));
            self.start_install(row, id, p);
        } else if let Some((r, ticked)) = remove {
            self.choices.remove(&Slot::Package(kind));
            self.start_remove(row, id, r, ticked);
        } else if let Some(name) = restart {
            self.start_restart(row, id, kind, name);
        } else if let Some(w) = next {
            *slot.lock().unwrap() = w;
        }
    }

    /// The Firmware card (made like the other three). The sentence says what the radio has; "Select package"
    /// lists the folder's firmware files; the button of a selection opens and checks the file, then shows it on the
    /// radio (the radio's own Software Update menu).
    fn firmware_row(&mut self, ui: &mut egui::Ui, row: &Row, id: &Identity, found: &[firmware::Found], listing: u64, listed: bool) {
        let nothing = |_: &mut egui::Ui| {};
        let busy = self.busy_but(None) || self.backup_busy();
        // a file that was selected and asked for has been opened and checked: it is shown on the radio
        let ready = {
            // one lock for the look and the taking (a second lock inside a `match` on the first would never return)
            let mut slot = self.firmware.lock().unwrap();
            if matches!(*slot, Fw::Good(_)) {
                match std::mem::replace(&mut *slot, Fw::None) {
                    Fw::Good(image) => Some(image),
                    _ => None,
                }
            } else {
                None
            }
        };
        if let Some(image) = ready {
            match image.fits(id) {
                Ok(()) => self.offer_firmware(row, id, *image),
                Err(why) => *self.fw_send.lock().unwrap() = FwSend::Failed(format!("{} is {}. {}", image.file_name, image.name(), why)),
            }
        }
        let sending = self.fw_send.lock().unwrap().clone();
        let (checking, bad) = match &*self.firmware.lock().unwrap() {
            Fw::Checking(name) => (Some(name.clone()), None),
            Fw::Bad(name, why) => (None, Some(format!("{}: {}", name, why))),
            _ => (None, None),
        };
        let (mut open_list, mut go, mut take_off) = (false, false, false);
        // the firmware offered to this radio from this PC
        let mut stop_offer = false;
        let mut offering = false;
        if let Some(o) = self.offer.lock().unwrap().as_ref().filter(|o| o.radio == row.radio.address) {
            offering = true;
            self.ctx.request_repaint_after(Duration::from_secs(1));
            let st = o.offer.status();
            let pct = o.offer.events(0).iter().rev().find_map(|e| match e {
                radiolink::offer::Event::DownloadProgress(a, sent, size) if *a == o.radio && *size > 0 => Some(*sent as f32 / *size as f32),
                radiolink::offer::Event::DownloadStarted(a, _) if *a == o.radio => Some(0.0),
                _ => None,
            });
            let ended = o.offer.events(0).iter().rev().find_map(|e| if let radiolink::offer::Event::Ended(why) = e { Some(why.clone()) } else { None });
            let (text, color, bar) = if let Some((good, text)) = &o.result {
                (text.clone(), if *good { ACC_INK } else { RED }, None)
            } else if st.downloaded.contains(&o.radio) {
                (format!("Installing {}. The radio restarts on its own in a few minutes. Keep this window open.", o.name), INK2, Some(1.0))
            } else if st.downloading.contains(&o.radio) {
                (format!("Downloading ({:.0}%).", pct.unwrap_or(0.0) * 100.0), INK2, pct)
            } else if !st.running {
                (ended.unwrap_or_else(|| "The offer stopped.".to_string()), RED, None)
            } else if st.seen.contains(&o.radio) {
                (format!("The radio sees {}. On the radio: Home > Settings > Advanced > Software Update, then choose it.", o.name), ACC_INK, None)
            } else {
                (format!("On the radio: Home > Settings > Advanced > Software Update. {} shows up there within a minute. Keep this window open.", o.name), INK2, None)
            };
            let _ = &o.before;
            let done = o.result.is_some() || !st.running;
            item(ui, true, "F", "Firmware", &text, color, 130.0, |ui| {
                stop_offer = plain_button(ui, if done { "Close" } else { "Stop" }).clicked();
            }, |ui| {
                if let Some(p) = bar {
                    ui.add_space(6.0);
                    ui.add(egui::ProgressBar::new(p.min(1.0)).desired_height(6.0).fill(ACC));
                }
            });
        }
        if stop_offer {
            // dropping the offer stops it; the watcher then ends by itself
            *self.offer.lock().unwrap() = None;
        }
        if offering {
        } else if let FwSend::Installing(text, part) = &sending {
            item(ui, true, "F", "Firmware", text, INK2, 0.0, nothing, |ui| {
                ui.add_space(6.0);
                ui.add(egui::ProgressBar::new(part.min(0.99)).desired_height(6.0).fill(ACC));
            });
        } else if let Some(name) = &checking {
            item(ui, true, "F", "Firmware", &format!("Checking {}.", name), INK2, 0.0, nothing, nothing);
        } else if !id.firmware_file.is_empty() {
            let text = format!("{} is on your radio from an earlier visit and takes room for apps. Take it off, or open the file again here to install it.", id.firmware_file);
            // no button while the radio is at other work (as below)
            item(ui, true, "F", "Firmware", &text, ACC_INK, if busy { 0.0 } else { 130.0 }, |ui| {
                if !busy {
                    take_off = plain_button(ui, "Take it off").clicked();
                }
            }, nothing);
        } else {
            // the offer goes to one radio at a time; another radio waits until that one is done
            let other_offer = self.offer.lock().unwrap().as_ref().is_some_and(|o| o.radio != row.radio.address && o.result.is_none() && o.offer.status().running);
            let chosen = self.choices.get(&Slot::Firmware).map(|c| c.line.clone());
            let (plain, action) = firmware_card(id, found, chosen.as_ref());
            let (text, color) = if other_offer {
                ("Busy with another radio. Try again when it's done.".to_string(), INK2)
            } else {
                match (&sending, &bad) {
                    (FwSend::Failed(why), _) => (why.clone(), RED),
                    (FwSend::Installed(done), _) => (done.clone(), ACC_INK),
                    (_, Some(why)) => (why.clone(), RED),
                    _ => (plain, INK2),
                }
            };
            let action = action.filter(|_| !busy && !other_offer);

            // while the radio is at other work (an install, a Remove, a restart, a backup) the Firmware card has no
            // button either, as the other cards
            let select = listed && !busy && !other_offer;
            let reserve = if select { card_button_width(ui, "Select package") } else { 0.0 } + action.as_ref().map(|a| card_button_width(ui, a)).unwrap_or(0.0);
            item(ui, true, "F", "Firmware", &text, color, reserve, |ui| {
                // right to left: the button of a selection first
                if let Some(a) = &action {
                    go = card_button(ui, a, true).clicked();
                }
                // the firmware files are read after the packages: the list opens once they are in
                if select {
                    open_list = card_button(ui, "Select package", false).clicked();
                }
            }, nothing);
        }
        if open_list {
            *self.fw_send.lock().unwrap() = FwSend::Idle;
            *self.firmware.lock().unwrap() = Fw::None;
            self.open_select(Slot::Firmware, listing, &firmware_lines(id, found));
        }
        if go {
            // the selection is dropped once its action starts
            if let Some(c) = self.choices.remove(&Slot::Firmware) {
                self.open_firmware(c.line.path);
            }
        }
        if take_off {
            self.take_off_firmware(row);
        }
    }

    /// Runs a package's installer on the radio of `row` in a background thread, through radiolink's engine; the card
    /// shows each step the engine tells. Copies of what the installer removes or replaces, and what it printed, go to
    /// the data folder's `Changes`.
    fn start_install(&self, row: &Row, id: &Identity, p: Pending) {
        if fake_radio_file().is_some() {
            return;
        }
        let (shared, work, address, password, id) = (self.shared.clone(), self.card_work(p.kind), row.radio.address, row.password.clone(), id.clone());
        let ctx = self.ctx.clone();
        *work.lock().unwrap() = Work::Running { text: "Connecting to the radio.".to_string(), part: 0.02, since: Instant::now() };
        std::thread::spawn(move || {
            let done = |good: bool, text: String| {
                *work.lock().unwrap() = Work::Done { good, text };
                ctx.request_repaint();
            };
            let show = |text: &str, part: f32| {
                *work.lock().unwrap() = Work::Running { text: text.to_string(), part, since: Instant::now() };
                ctx.request_repaint();
            };
            let Some(pc) = change_folder(changes_name(p.kind), &id.hardware_address, "install") else {
                return done(false, "Couldn't write to the data folder. Nothing changed.".to_string());
            };
            let opened = match package::open(&p.path) {
                Ok(o) => o,
                Err(why) => return done(false, why),
            };
            let restarts = p.after == After::Restart;
            let job = engine::Job { opened: Some(&opened), command: p.command.clone(), kept: None, restart_after: restarts };
            let (report, after) = match engine::run(address, &password, &id, &job, &pc, &show) {
                Ok(r) => r,
                Err(e) => {
                    // whatever the radio has now is read by itself as soon as it answers
                    Self::await_radio(&shared, address);
                    return done(false, e.to_string());
                }
            };
            record_change(&pc, &report.lines);
            let Some(now) = after else {
                Self::await_radio(&shared, address);
                return done(false, if restarts { "The radio hasn't come back yet. Search again in a minute." } else { "Lost the connection to the radio. Search again." }.to_string());
            };
            let result = install_result(&p, now.states.get(&p.kind));
            if matches!(result, Some((true, _))) {
                remember(&now.hardware_address, &if p.item.is_empty() { format!("{} installed", p.record) } else { p.record.clone() });
            }
            Self::set_known(&shared, address, Known::Read(Box::new(now)), &password);
            match result {
                Some((good, text)) => done(good, text),
                // the card says it from what the radio has now (a kernel that waits for its restart)
                None => {
                    *work.lock().unwrap() = Work::Idle;
                    ctx.request_repaint();
                }
            }
        });
    }

    /// Removes a package from the radio of `row` in a background thread, through radiolink's engine: by the installer the
    /// package keeps on the radio when it is there, else by the package in the folder.
    fn start_remove(&self, row: &Row, id: &Identity, r: Removal, ticked: bool) {
        if fake_radio_file().is_some() {
            return;
        }
        let (shared, work, address, password, id) = (self.shared.clone(), self.card_work(r.kind), row.radio.address, row.password.clone(), id.clone());
        let ctx = self.ctx.clone();
        *work.lock().unwrap() = Work::Running { text: "Connecting to the radio.".to_string(), part: 0.02, since: Instant::now() };
        std::thread::spawn(move || {
            let done = |good: bool, text: String| {
                *work.lock().unwrap() = Work::Done { good, text };
                ctx.request_repaint();
            };
            let show = |text: &str, part: f32| {
                *work.lock().unwrap() = Work::Running { text: text.to_string(), part, since: Instant::now() };
                ctx.request_repaint();
            };
            let Some(pc) = change_folder(changes_name(r.kind), &id.hardware_address, "remove") else {
                return done(false, "Couldn't write to the data folder. Nothing changed.".to_string());
            };
            let opened = match r.path.as_deref().map(package::open) {
                Some(Ok(o)) => Some(o),
                Some(Err(why)) => return done(false, why),
                None => None,
            };
            let restarts = r.after == After::Restart;
            let job = engine::Job { opened: opened.as_ref(), command: remove_command(&r, ticked), kept: Some(r.kept.clone()).filter(|k| !k.is_empty()), restart_after: restarts };
            let (report, after) = match engine::run(address, &password, &id, &job, &pc, &show) {
                Ok(r) => r,
                Err(e) => {
                    // whatever the radio has now is read by itself as soon as it answers
                    Self::await_radio(&shared, address);
                    return done(false, e.to_string());
                }
            };
            record_change(&pc, &report.lines);
            let Some(now) = after else {
                Self::await_radio(&shared, address);
                return done(false, if restarts { "The radio hasn't come back yet. Search again in a minute." } else { "Lost the connection to the radio. Search again." }.to_string());
            };
            let result = remove_result(now.states.get(&r.kind), &done_sentence(&r, ticked));
            if result.is_some() {
                remember(&now.hardware_address, &format!("{} removed", r.record));
            }
            Self::set_known(&shared, address, Known::Read(Box::new(now)), &password);
            match result {
                Some((good, text)) => done(good, text),
                None => {
                    *work.lock().unwrap() = Work::Idle;
                    ctx.request_repaint();
                }
            }
        });
    }

    /// Restarts the radio of `row` in a background thread and reads it again: the Restart button of a card whose package
    /// put something on the radio that is used after a restart (a kernel). `name` is that item.
    fn start_restart(&self, row: &Row, id: &Identity, kind: Kind, name: String) {
        if fake_radio_file().is_some() {
            return;
        }
        let (shared, work, address, password, id) = (self.shared.clone(), self.card_work(kind), row.radio.address, row.password.clone(), id.clone());
        let ctx = self.ctx.clone();
        *work.lock().unwrap() = Work::Running { text: "Restarting the radio.".to_string(), part: 0.44, since: Instant::now() };
        std::thread::spawn(move || {
            let waiting = std::cell::Cell::new(None::<Instant>);
            let quiet = |s: &str| {
                if s.starts_with("Restarting") || s.starts_with("Waiting") {
                    // from the moment the restart is ordered: the order itself can take 10 s to return, and the
                    // radio is already going down by then
                    let began = waiting.get().unwrap_or_else(|| {
                        let now = Instant::now();
                        waiting.set(Some(now));
                        now
                    });
                    let part = 0.50 + (began.elapsed().as_secs_f32() / 50.0).min(1.0) * 0.46;
                    *work.lock().unwrap() = Work::Running { text: "Restarting the radio.".to_string(), part, since: Instant::now() };
                    ctx.request_repaint();
                }
            };
            let (good, text) = match wifi::reboot(address, &password, &id, &quiet) {
                Ok(now) => {
                    let good = now.states.get(&kind).is_some_and(|s| s.current == name);
                    let text = if good {
                        format!("Done. This radio now runs the {}.", name)
                    } else {
                        format!("The {} is on the radio, but the radio did not start on it. Turn the radio off and on, then search again.", name)
                    };
                    if good {
                        remember(&now.hardware_address, &name);
                    }
                    Self::set_known(&shared, address, Known::Read(Box::new(now)), &password);
                    (good, text)
                }
                Err(_) => {
                    Self::await_radio(&shared, address);
                    (false, "The radio hasn't come back yet. Search again in a minute.".to_string())
                }
            };
            *work.lock().unwrap() = Work::Done { good, text };
            ctx.request_repaint();
        });
    }

    /// Makes the Toolkit's own row fields those of the radio picked; called every frame, it does nothing
    /// unless the radio picked changed.
    fn ensure_slots(&mut self) {
        if self.current == self.selected {
            return;
        }
        let here = RadioSlots {
            work: self.work.clone(),
            apps: self.apps.clone(),
            kernel: self.kernel.clone(),
            backup: self.backup.clone(),
            firmware: self.firmware.clone(),
            fw_send: self.fw_send.clone(),
            choices: std::mem::take(&mut self.choices),
            select: self.select.take(),
            restore_dialog: self.restore_dialog.take(),
        };
        let next = swap_slots(&mut self.slots, self.current, self.selected, here);
        self.work = next.work;
        self.apps = next.apps;
        self.kernel = next.kernel;
        self.backup = next.backup;
        self.firmware = next.firmware;
        self.fw_send = next.fw_send;
        self.choices = next.choices;
        self.select = next.select;
        self.select_wait = None;
        self.restore_dialog = next.restore_dialog;
        self.current = self.selected;
    }

    /// The operation running on the radio at `address`, in a few words, and how far along; none when it is free.
    fn running_on(&self, address: Ipv4Addr) -> Option<(&'static str, f32)> {
        if self.current == Some(address) {
            running_of(&self.work, &self.apps, &self.kernel, &self.backup, &self.fw_send)
        } else {
            self.slots.get(&address).and_then(|s| s.running())
        }
    }

    /// UESR_TEST_BACKUP and UESR_TEST_PICK, for driving the window in a test: see ui().
    fn test_hooks(&mut self, rows: &[Row]) {
        let addr = |k: &str| std::env::var(k).ok().and_then(|a| a.parse::<Ipv4Addr>().ok());
        match self.test_stage {
            0 => {
                if let Some(a) = addr("UESR_TEST_BACKUP").filter(|a| rows.iter().any(|r| r.radio.address == *a && matches!(r.known, Known::Read(_)))) {
                    self.selected = Some(a);
                    self.ensure_slots();
                    self.test_backup_go = Some(a);
                    self.test_stage = 1;
                }
            }
            1 => {
                if let (Some(b), Some(p)) = (addr("UESR_TEST_BACKUP"), addr("UESR_TEST_PICK")) {
                    if self.running_on(b).is_some() && rows.iter().any(|r| r.radio.address == p && matches!(r.known, Known::Read(_))) {
                        self.selected = Some(p);
                        self.ensure_slots();
                        self.test_stage = 2;
                        self.test_since = Some(Instant::now());
                    }
                }
            }
            // UESR_TEST_BACK_AFTER (seconds): the backup's radio is picked again that long after the other was
            2 => {
                let after = std::env::var("UESR_TEST_BACK_AFTER").ok().and_then(|s| s.parse::<u64>().ok());
                if let (Some(secs), Some(since), Some(b)) = (after, self.test_since, addr("UESR_TEST_BACKUP")) {
                    if since.elapsed() >= Duration::from_secs(secs) {
                        self.selected = Some(b);
                        self.ensure_slots();
                        self.test_stage = 3;
                    }
                }
            }
            _ => {}
        }
    }

    /// The addresses of every radio at work.
    fn working(&self) -> Vec<Ipv4Addr> {
        let mut out: Vec<Ipv4Addr> = self.slots.iter().filter(|(_, s)| s.running().is_some()).map(|(a, _)| *a).collect();
        if let Some(a) = self.current.filter(|a| self.running_on(*a).is_some()) {
            out.push(a);
        }
        // a radio restarting from the "Restart radio" button keeps its row too
        out.extend(self.restarts.lock().unwrap().iter().filter(|(_, s)| s.is_none()).map(|(a, _)| *a));
        out
    }

    /// The backups of one radio, newest first; read again only when the radio or the number of its folders changes.
    fn backups_of(&mut self, hardware: &str) -> Vec<radiolink::backup::Summary> {
        let Some(folder) = data_dir().map(|d| radiolink::backup::folder_for(&d, hardware)) else { return Vec::new() };
        // the folder names, not their number: a finished backup is its ".partial" folder renamed, so the number
        // stays the same and the list (and the Restore button) would not appear until another radio was picked
        let mut names: Vec<String> = std::fs::read_dir(&folder).map(|r| r.filter_map(|e| e.ok()).map(|e| e.file_name().to_string_lossy().to_string()).collect()).unwrap_or_default();
        names.sort();
        let names = names.join("\n");
        match &self.backup_list {
            Some((h, n, list)) if h == hardware && *n == names => list.clone(),
            _ => {
                let list = radiolink::backup::list(&folder);
                self.backup_list = Some((hardware.to_string(), names, list.clone()));
                list
            }
        }
    }

    /// The table's Backup column: the newest finished backup's day and time ("4 Dec", then the time in 24-hour form) and how many there are.
    fn backup_cell(hardware: &str) -> (String, usize) {
        let Some(folder) = data_dir().map(|d| radiolink::backup::folder_for(&d, hardware)) else { return (String::new(), 0) };
        let mut names: Vec<String> = std::fs::read_dir(&folder)
            .map(|r| r.filter_map(|e| e.ok()).filter(|e| e.path().join("BACKUP.tsv").is_file()).map(|e| e.file_name().to_string_lossy().to_string()).filter(|n| !n.ends_with(".partial")).collect())
            .unwrap_or_default();
        names.sort();
        let n = names.len();
        let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
        let words = names.last().map(|w| match (w.len(), w.get(5..7).and_then(|m| m.parse::<usize>().ok()), w.get(8..10).and_then(|d| d.parse::<u32>().ok())) {
            (15, Some(m), Some(d)) if (1..=12).contains(&m) => format!("{} {} {}:{}", d, months[m - 1], &w[11..13], &w[13..]),
            _ => w.clone(),
        });
        (words.unwrap_or_default(), n)
    }

    fn backup_busy(&self) -> bool {
        // a restart from the "Restart radio" button keeps the cards' buttons away as a backup does
        matches!(*self.backup.lock().unwrap(), BackupWork::Running { .. }) || self.current.is_some_and(|a| self.restarting(a))
    }

    /// Whether the radio at `address` is restarting from the "Restart radio" button.
    fn restarting(&self, address: Ipv4Addr) -> bool {
        matches!(self.restarts.lock().unwrap().get(&address), Some(None))
    }

    /// Restarts the radio of `row` (the "Restart radio" button, after its question) in a background thread and reads it
    /// again.
    fn start_plain_restart(&self, row: &Row, id: &Identity) {
        if fake_radio_file().is_some() {
            return;
        }
        let (shared, restarts, address, password, id, ctx) = (self.shared.clone(), self.restarts.clone(), row.radio.address, row.password.clone(), id.clone(), self.ctx.clone());
        restarts.lock().unwrap().insert(address, None);
        std::thread::spawn(move || {
            match wifi::reboot(address, &password, &id, &|_: &str| {}) {
                Ok(now) => {
                    Self::set_known(&shared, address, Known::Read(Box::new(now)), &password);
                    restarts.lock().unwrap().remove(&address);
                }
                Err(_) => {
                    Self::await_radio(&shared, address);
                    restarts.lock().unwrap().insert(address, Some("The radio hasn't come back yet. Search again in a minute.".to_string()));
                }
            }
            ctx.request_repaint();
        });
    }

    /// The Backup row, the first row: one complete copy of the radio on
    /// this PC, in the data folder's `Full Backup`. Every backup of the radio is listed
    /// below it, newest first, with when it was taken and what the radio had then, and Restore for each.
    fn backup_row(&mut self, ui: &mut egui::Ui, row: &Row, id: &Identity, others_busy: bool) {
        use radiolink::restore::Parts;
        let state = self.backup.lock().unwrap().clone();
        let mut go = false;
        let next: Option<BackupWork> = None;
        let mut restore: Option<(PathBuf, String, Parts)> = None;
        let mut open_dialog = false;
        let list = self.backups_of(&id.hardware_address);
        match &state {
            BackupWork::Running { text, part, restore } => {
                // once Stop is pressed the row says so until the backup has let go of the radio (a few seconds)
                let stop = self.stop_backup.clone();
                let stopping = !*restore && stop.load(Ordering::SeqCst);

                // Room is kept for Stop, so the text and the bar end before it. A Restore has no Stop: it cannot be
                // stopped.
                let reserve = if *restore { 0.0 } else { STOP_ROOM };
                item(ui, true, "B", "Backup", if stopping { "Stopping." } else { text }, INK2, reserve, |ui| {
                    if !*restore && !stopping && plain_button(ui, "Stop").clicked() {
                        stop.store(true, Ordering::SeqCst);
                    }
                }, |ui| {
                    ui.add_space(6.0);
                    ui.add(egui::ProgressBar::new(*part).desired_height(6.0).fill(ACC));
                    ui.add_space(4.0);
                });
            }
            _ => {
                // the row says only when the last backup was; Restore opens a dialog
                let (text, color) = match (&state, list.first()) {
                    (BackupWork::Done { good, text }, _) => (text.clone(), if *good { ACC_INK } else { RED }),
                    (_, Some(s)) if list.len() > 1 => (format!("Last backup {}. {} backups on this PC.", short_when(&s.when), list.len()), INK2),
                    (_, Some(s)) => (format!("Last backup {}.", short_when(&s.when)), INK2),
                    _ => ("No backup yet. A backup takes about 15 minutes.".to_string(), INK2),
                };
                let shown = if others_busy { 0.0 } else if list.is_empty() { 1.0 } else { 2.0 };
                item(ui, !others_busy, "B", "Backup", &text, color, 115.0 * shown, |ui| {
                    if others_busy {
                        return;
                    }
                    // right to left: Back up, then Restore beside it
                    if main_button(ui, "Back up").clicked() {
                        go = true;
                    }
                    if !list.is_empty() && plain_button(ui, "Restore").clicked() {
                        open_dialog = true;
                    }
                }, |_| {});
            }
        }
        if open_dialog {
            self.restore_dialog = Some(RestoreDialog { hardware: id.hardware_address.clone(), picked: 0, parts: Parts::ALL });
        }
        if let Some(d) = self.restore_dialog.clone().filter(|d| d.hardware == id.hardware_address) {
            let (kept, start) = restore_modal(ui.ctx(), &id.name, &list, d);
            self.restore_dialog = kept;
            restore = start;
        }
        if let Some(w) = next {
            *self.backup.lock().unwrap() = w;
        }
        if self.test_backup_go == Some(row.radio.address) && !others_busy && !matches!(state, BackupWork::Running { .. }) {
            self.test_backup_go = None;
            go = true;
        }
        if let Some((folder, when, parts)) = restore.filter(|_| fake_radio_file().is_none()) {
            let (work, shared, address, password, id) = (self.backup.clone(), self.shared.clone(), row.radio.address, row.password.clone(), id.clone());
            let ctx = self.ctx.clone();
            *work.lock().unwrap() = BackupWork::Running { text: "Connecting to the radio.".to_string(), part: 0.0, restore: true };
            std::thread::spawn(move || {
                let done = |good: bool, text: String| {
                    *work.lock().unwrap() = BackupWork::Done { good, text };
                    ctx.request_repaint();
                };
                let Some(data) = data_dir() else {
                    return done(false, "Couldn't find the data folder. Nothing changed.".to_string());
                };
                let pc = data.join("Changes").join("Restore").join(id.hardware_address.replace(':', "")).join(chrono::Local::now().format("%Y-%m-%d %H%M%S").to_string());
                let show = |text: &str, part: f32| {
                    *work.lock().unwrap() = BackupWork::Running { text: format!("Restoring {}. {}", when, text), part, restore: true };
                    ctx.request_repaint();
                };
                match radiolink::restore::restore(address, &password, &id, &folder, parts, &pc, &show) {
                    Ok((report, after)) => {
                        remember(&id.hardware_address, &format!("Restored the backup of {}", when));
                        if let Some(now) = after {
                            Self::set_known(&shared, address, Known::Read(Box::new(now)), &password);
                        }
                        done(true, format!("Done. {}", report));
                    }
                    Err(why) => done(false, format!("That did not work: {}.", why)),
                }
            });
        }
        if go && fake_radio_file().is_none() {
            let (work, stop_backup, address, password, id) = (
                self.backup.clone(),
                self.stop_backup.clone(),
                row.radio.address,
                row.password.clone(),
                id.clone(),
            );
            let ctx = self.ctx.clone();
            stop_backup.store(false, Ordering::SeqCst);
            *work.lock().unwrap() = BackupWork::Running { text: "Connecting to the radio.".to_string(), part: 0.0, restore: false };
            std::thread::spawn(move || {
                let done = |good: bool, text: String| {
                    *work.lock().unwrap() = BackupWork::Done { good, text };
                    ctx.request_repaint();
                };
                let Some(data) = data_dir() else {
                    return done(false, "Couldn't write to the data folder. Nothing was read.".to_string());
                };
                let when = chrono::Local::now().format("%Y-%m-%d %H%M").to_string();
                let show = |text: &str, part: f32| {
                    *work.lock().unwrap() = BackupWork::Running { text: format!("{}", text), part, restore: false };
                    ctx.request_repaint();
                };
                let stopped = move || stop_backup.load(Ordering::SeqCst);
                match radiolink::backup::backup(address, &password, &id, &data, &when, &show, &stopped) {
                    Ok(folder) => match radiolink::backup::verify(&folder) {
                        Ok(n) => {
                            remember(&id.hardware_address, "Backed up");
                            done(true, format!("Backed up and checked ({} parts).", n));
                        }
                        Err(why) => done(false, format!("The backup didn't check out: {}.", why)),
                    },
                    // stopped by the user: nothing went wrong and nothing was kept, so the row is as it was before
                    Err(why) if why == radiolink::backup::STOPPED => {
                        *work.lock().unwrap() = BackupWork::Idle;
                        ctx.request_repaint();
                    }
                    Err(why) => done(false, format!("That did not work: {}.", why)),
                }
            });
        }
    }

}

impl eframe::App for Toolkit {
    fn ui(&mut self, ui: &mut egui::Ui, _frame: &mut eframe::Frame) {
        egui::CentralPanel::default().frame(egui::Frame::NONE.fill(PAGE)).show(ui, |ui| {
            ui.spacing_mut().item_spacing.y = 0.0;
            let (searching, rows) = {
                let s = self.shared.lock().unwrap();
                (s.searching, s.rows.clone())
            };
            // a radio read again (or listed anew by a search) loses its rows' finished messages
            for row in &rows {
                let seen = self.reads_seen.insert(row.radio.address, row.reads);
                if seen.is_some() && seen != Some(row.reads) {
                    self.clear_done(row.radio.address);
                }
            }
            // busy is any radio at work; it holds back only what every radio's work depends on (Password, the
            // data folder). A search leaves the rows of radios at work as they are.
            let working = self.working();
            let busy = !working.is_empty();
            self.shared.lock().unwrap().working = working.clone();

            // closing the window while a radio works asks first (a backup would end partway when the program is closed)
            let ctx = ui.ctx().clone();
            if ctx.input(|i| i.viewport().close_requested()) && busy && !self.close_anyway {
                ctx.send_viewport_cmd(egui::ViewportCommand::CancelClose);
                self.close_asked = true;
            }
            if self.close_asked {
                if !busy {
                    // the work ended while the question was open: nothing to warn about any more
                    self.close_asked = false;
                } else {
                    let said: Vec<String> = working
                        .iter()
                        .map(|a| {
                            let name = rows.iter().find(|r| r.radio.address == *a).and_then(|r| if let Known::Read(id) = &r.known { Some(id.name.clone()) } else { None }).unwrap_or_else(|| a.to_string());
                            let word = self.running_on(*a).map(|(w, _)| w).unwrap_or("working");
                            format!("{} is still {}{}", name, word[..1].to_lowercase(), &word[1..])
                        })
                        .collect();
                    let (keep, close) = close_modal(&ctx, &said.join(", and "));
                    if keep {
                        self.close_asked = false;
                    }
                    if close {
                        self.close_asked = false;
                        self.close_anyway = true;
                        ctx.send_viewport_cmd(egui::ViewportCommand::Close);
                    }
                }
            }
            // with one radio there is nothing to choose
            if self.selected.map_or(true, |a| !rows.iter().any(|r| r.radio.address == a)) {
                self.selected = if rows.len() == 1 { Some(rows[0].radio.address) } else { None };
            }
            self.ensure_slots();
            // for tests and pictures: UESR_SHOW_RESTORE names a radio's address; once it is read, it is picked and its
            // Restore dialog opens
            if !self.restore_hook_done {
                if let Some(want) = std::env::var("UESR_SHOW_RESTORE").ok().and_then(|a| a.parse::<Ipv4Addr>().ok()) {
                    if let Some(Known::Read(id)) = rows.iter().find(|r| r.radio.address == want).map(|r| &r.known) {
                        self.selected = Some(want);
                        self.ensure_slots();
                        self.restore_dialog = Some(RestoreDialog { hardware: id.hardware_address.clone(), picked: 0, parts: radiolink::restore::Parts::ALL });
                        self.restore_hook_done = true;
                    }
                }
            }
            // for tests: UESR_TEST_BACKUP names a radio whose Backup starts once it is read; UESR_TEST_PICK names the
            // radio picked once that backup runs (a Backup only reads the radio)
            self.test_hooks(&rows);
            self.header(ui, searching);
            self.table(ui, &rows, searching);
            let picked = self.selected.and_then(|a| rows.iter().find(|r| r.radio.address == a).cloned());
            // five rows are taller than a small window: the radio's page scrolls
            egui::ScrollArea::vertical().auto_shrink([false, false]).max_height((ui.available_height() - 30.0).max(0.0)).show(ui, |ui| {
                egui::Frame::NONE.inner_margin(egui::Margin::symmetric(22, 16)).show(ui, |ui| {
                    ui.spacing_mut().item_spacing.y = 3.0;
                    match &picked {
                        Some(row) => self.detail(ui, row),
                        None if rows.len() > 1 => {
                            ui.label(RichText::new("Pick a radio.").color(INK2));
                        }
                        None => {}
                    }
                });
            });
            let rest = ui.available_height() - 30.0;
            if rest > 0.0 {
                ui.add_space(rest);
            }
            let (r, _) = ui.allocate_exact_size(vec2(ui.available_width(), 30.0), Sense::hover());
            ui.painter().rect_filled(r, 0.0, BAND);
            ui.painter().hline(r.x_range(), r.top(), Stroke::new(1.0, LINE));
            let radios = rows.iter().filter(|r| !matches!(r.known, Known::NotARadio)).count();
            let found = match (searching, radios) {
                (true, _) => "Searching...".to_string(),
                (_, 0) => "No radio found".to_string(),
                (_, 1) => "1 radio found".to_string(),
                (_, n) => format!("{} radios found", n),
            };
            let found_at = ui.painter().text(egui::pos2(r.left() + 18.0, r.center().y), Align2::LEFT_CENTER, found, FontId::proportional(12.0), INK3);
            let version_at = ui.painter().text(egui::pos2(r.right() - 18.0, r.center().y), Align2::RIGHT_CENTER, format!("Toolkit {}", VERSION), FontId::proportional(12.0), INK3);

            // the copyright line, to the left of the Toolkit's version on the bottom bar
            ui.painter().text(egui::pos2(version_at.left() - 28.0, r.center().y), Align2::RIGHT_CENTER, "\u{a9} 2026 Hieronymus Fox", FontId::proportional(12.0), INK3);

            // the data folder, at the bottom of the window ("Data Folder:" with the main path), with a small Change
            // beside it. The Data Folder window's "Use the default" returns to the default folder, and takes the data
            // along.
            let now = data_dir();
            let path = now.as_ref().map(|d| d.display().to_string()).unwrap_or_default();
            let shown = ui.painter().text(egui::pos2(found_at.right() + 28.0, r.center().y), Align2::LEFT_CENTER, format!("Data Folder: {}", path), FontId::proportional(12.0), INK2);
            let link = |ui: &mut egui::Ui, x: f32, word: &str| -> (bool, f32) {
                let galley = ui.painter().layout_no_wrap(word.to_string(), FontId::proportional(12.0), ACC_INK);
                let spot = egui::Rect::from_min_size(egui::pos2(x, r.center().y - 9.0), vec2(galley.size().x, 18.0));
                let resp = ui.interact(spot, ui.scope_id().with(("data folder", word)), Sense::click());
                if resp.hovered() {
                    ui.ctx().set_cursor_icon(egui::CursorIcon::PointingHand);
                    ui.painter().hline(spot.x_range(), spot.bottom() - 2.0, Stroke::new(1.0, ACC_INK));
                }
                ui.painter().galley(egui::pos2(x, r.center().y - galley.size().y / 2.0), galley, ACC_INK);
                (resp.clicked() && !busy, spot.right())
            };
            let (change, _) = link(ui, shown.right() + 12.0, "Change");
            if change {
                // the Toolkit's own "Data Folder" window, not the Windows folder window
                self.data_window = Some(DataWindow::open());
            }
            self.data_folder_window(&ctx);
            if let Some(address) = self.restart_ask {
                match rows.iter().find(|r| r.radio.address == address) {
                    Some(row) => {
                        if let Known::Read(id) = &row.known {
                            let (yes, no) = restart_modal(&ctx, &id.name);
                            if yes {
                                self.start_plain_restart(row, id);
                            }
                            if yes || no {
                                self.restart_ask = None;
                            }
                        } else {
                            self.restart_ask = None;
                        }
                    }
                    None => self.restart_ask = None,
                }
            }
            let reading = rows.iter().any(|r| matches!(r.known, Known::Reading));
            if searching || reading || busy {
                ui.ctx().request_repaint_after(Duration::from_millis(200));
            }
        });
    }
}

/// The main screen's work area (the screen without the taskbar) in the units the window is sized in: left, top,
/// width, height. None when the platform does not say (Windows only).
fn work_area() -> Option<(f32, f32, f32, f32)> {
    #[cfg(windows)]
    {
        #[repr(C)]
        struct Rect {
            left: i32,
            top: i32,
            right: i32,
            bottom: i32,
        }
        #[link(name = "user32")]
        extern "system" {
            fn SystemParametersInfoW(action: u32, param: u32, out: *mut std::ffi::c_void, flags: u32) -> i32;
            fn GetDpiForSystem() -> u32;
        }
        let mut r = Rect { left: 0, top: 0, right: 0, bottom: 0 };
        // SPI_GETWORKAREA
        if unsafe { SystemParametersInfoW(0x0030, 0, &mut r as *mut Rect as *mut std::ffi::c_void, 0) } == 0 {
            return None;
        }
        let scale = (unsafe { GetDpiForSystem() } as f32 / 96.0).max(1.0);
        Some((r.left as f32 / scale, r.top as f32 / scale, (r.right - r.left) as f32 / scale, (r.bottom - r.top) as f32 / scale))
    }
    #[cfg(not(windows))]
    {
        None
    }
}

fn main() -> eframe::Result {
    let title = format!("UE Smart Radio Toolkit {}", VERSION);
    // the window opens whole on the screen: no taller or
    // wider than the work area with room for its title bar and edges, and centered in it
    // wide enough for the list's eight columns
    let (mut w, mut h) = (1140.0_f32, 840.0_f32);
    let mut viewport = egui::ViewportBuilder::default();
    if let Some((left, top, sw, sh)) = work_area() {
        w = w.min(sw - 20.0).max(400.0);
        h = h.min(sh - 50.0).max(300.0);
        viewport = viewport.with_position([left + ((sw - w) / 2.0).max(0.0), top + ((sh - 50.0 - h) / 2.0).max(0.0)]);
    }
    // the program's own picture for the title bar and the taskbar: a radio, drawn for 16 pixels and kept here four
    // times as large, so that it stays sharp at 16, 32 and 64
    if let Ok(icon) = eframe::icon_data::from_png_bytes(include_bytes!("../../assets/icon_window.png")) {
        viewport = viewport.with_icon(std::sync::Arc::new(icon));
    }
    let options = eframe::NativeOptions {
        viewport: viewport.with_inner_size([w, h]).with_min_inner_size([w.min(1000.0), h.min(560.0)]),
        ..Default::default()
    };
    eframe::run_native(&title, options, Box::new(|cc| Ok(Box::new(Toolkit::new(cc)))))
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Two radios, one operation on each: picking the other radio keeps each radio's work, a background thread writes its own
    /// radio's state while the other is picked, and a radio picked for the first time starts free.
    #[test]
    fn each_radio_keeps_its_own_work() {
        let (a, b): (Ipv4Addr, Ipv4Addr) = ("192.168.1.85".parse().unwrap(), "192.168.1.73".parse().unwrap());
        let mut map = HashMap::new();
        // radio A picked; its backup starts, and its thread keeps a handle on A's state
        let here = swap_slots(&mut map, None, Some(a), RadioSlots::fresh());
        *here.backup.lock().unwrap() = BackupWork::Running { text: "Reading mtd1_ubi.bin.".to_string(), part: 0.3, restore: false };
        let worker_a = here.backup.clone();
        assert_eq!(here.running(), Some(("Backing up", 0.3)));
        // radio B picked: free
        let here = swap_slots(&mut map, Some(a), Some(b), here);
        assert_eq!(here.running(), None);
        assert_eq!(map[&a].running(), Some(("Backing up", 0.3)));
        // B's apps install starts; A's thread goes on meanwhile
        *here.apps.lock().unwrap() = Work::Running { text: "Installing.".to_string(), part: 0.5, since: Instant::now() };
        *worker_a.lock().unwrap() = BackupWork::Running { text: "Reading vol_1_cramfs.bin.".to_string(), part: 0.6, restore: false };
        // back to A: its backup where it now is, B's install untouched
        let here = swap_slots(&mut map, Some(b), Some(a), here);
        assert_eq!(here.running(), Some(("Backing up", 0.6)));
        assert_eq!(map[&b].running(), Some(("Working on apps", 0.5)));
        // A's backup ends while B is picked; picking A again shows its result
        let here = swap_slots(&mut map, Some(a), Some(b), here);
        *worker_a.lock().unwrap() = BackupWork::Done { good: true, text: "Done.".to_string() };
        let here = swap_slots(&mut map, Some(b), Some(a), here);
        assert!(matches!(&*here.backup.lock().unwrap(), BackupWork::Done { good: true, .. }));
        assert_eq!(here.running(), None);
        // a restore reads as one, and nothing picked gives a fresh, free state
        *here.backup.lock().unwrap() = BackupWork::Running { text: "Restoring the backup of Today, 10:12.".to_string(), part: 0.1, restore: true };
        assert_eq!(here.running(), Some(("Restoring", 0.1)));
        let none = swap_slots(&mut map, Some(a), None, here);
        assert_eq!(none.running(), None);
        assert_eq!(map[&a].running(), Some(("Restoring", 0.1)));
    }


    // ---- the cards, the "Select package" list and the list of radios, case by case -------------------------------

    fn apps_ini(version: &str, toolkit: &str) -> String {
        format!("[package]\nkind = Apps\nname = Standalone Radio Apps\nversion = {version}\ntoolkit = {toolkit}\nstate = state.sh\nsums = MD5SUMS\n[send first]\nfiles = install.sh\n[install]\nrun = sh install.sh\nafter = restart\n[remove]\nask = Remove Standalone Radio Apps?\nask_text = Deletes the apps, your stations and their settings. The radio restarts twice.\noption = --keep-volume | Keep my apps and stations on the radio | The radio restarts. Your apps and stations stay on it for later.\nrun = sh install.sh --uninstall {{option}}\nkept = /etc/standaloneradioapps/install.sh\nafter = restart\n")
    }

    fn wifi_ini(version: &str) -> String {
        format!("[package]\nkind = Wi-Fi\nname = Custom Wi-Fi Package\nversion = {version}\ntoolkit = 0.1.45\nstate = state.sh\nsums = MD5SUMS\n[send first]\nfiles = install.sh\n[install]\nrun = sh install.sh\nafter = restart\n[remove]\nask = Remove the Wi-Fi update?\nask_text = The radio will restart.\nrun = sh install.sh --uninstall\nkept = /etc/ar6000/install.sh\nafter = restart\n")
    }

    const KERNEL_INI: &str = "[package]\nkind = Kernel\nname = Kernels\nversion = 0.1.4\ntoolkit = 0.1.45\nstate = state.sh\nsums = MD5SUMS\nslow = yes\n[send first]\nfiles = install.sh\n[install]\nitem = Modified kernel 0.1.4 (2.6.26.8-rt16 hf) | sh install.sh\nitem = Community 9.0.2 kernel (Original) | sh install.sh --original\nask = Install the {item}?\nask_text = The radio will restart.\nafter = button\n";
    const MODIFIED: &str = "Modified kernel 0.1.4 (2.6.26.8-rt16 hf)";
    const ORIGINAL: &str = "Community 9.0.2 kernel (Original)";

    /// A package as the folder's listing gives it, for the Toolkit version these tests use.
    fn listed(ini: &str) -> Listed {
        let description = package::parse(ini).expect("a package");
        let needs_toolkit = package::newer(&description.toolkit, "0.1.45");
        Listed { path: PathBuf::from(format!("{}_{}.zip", description.kind.name(), description.version)), description, needs_toolkit, state_script: b"echo fits=yes\n".to_vec() }
    }

    /// The test folder: three apps packages, a newer Wi-Fi package, the kernel package; newest first.
    fn folder() -> Vec<Listed> {
        vec![listed(&wifi_ini("2.2.1.381_hf")), listed(&apps_ini("0.1.12", "0.1.45")), listed(&apps_ini("0.1.11", "0.1.45")), listed(&apps_ini("0.1.10", "0.1.45")), listed(KERNEL_INI)]
    }

    fn state(text: &str) -> package::State {
        package::parse_state(text)
    }

    /// A radio that was read, with what the state script of `kind` said about it.
    fn read(kind: Kind, state: Option<&package::State>, unread: bool) -> Identity {
        let mut id = Identity { states_unread: unread, ..Identity::default() };
        if let Some(s) = state {
            id.states.insert(kind, s.clone());
        }
        id
    }

    fn card_of(kind: Kind, state: Option<&package::State>, unread: bool, packages: &[Listed], chosen: Option<&Line>) -> Card {
        package_card(kind, &read(kind, state, unread), packages, chosen)
    }

    fn removal_of(kind: Kind, state: Option<&package::State>, packages: &[Listed]) -> Option<Removal> {
        removal(kind, &read(kind, state, false), packages)
    }

    fn radio(firmware: &str) -> Identity {
        Identity { model: "Logitech MX25 Baby Board".to_string(), hardware_revision: Some(5), firmware: firmware.to_string(), ..Identity::default() }
    }

    fn firmware_file(version: &str, revisions: &[u32]) -> firmware::Found {
        firmware::Found { path: PathBuf::from(format!("baby_{}.bin", version.replace(' ', "_"))), name: firmware_name(version), version: version.to_string(), machine: "baby".to_string(), revisions: revisions.to_vec() }
    }

    /// Each card says what the radio has; "Update available." only where the folder holds a newer one;
    /// Remove then Select package; no Update or Install button before a selection.
    #[test]
    fn picture_1_the_cards_say_what_the_radio_has() {
        let folder = folder();
        let wifi = card_of(Kind::Wifi, Some(&state("fits=yes\ninstalled=2.2.1.380_hf\n")), false, &folder, None);
        assert_eq!(wifi, Card { text: "Version 2.2.1.380_hf is installed. Update available.".to_string(), open: true, remove: true, select: true, action: None, restart: None });
        let apps = card_of(Kind::Apps, Some(&state("fits=yes\ninstalled=0.1.11\n")), false, &folder, None);
        assert_eq!(apps, Card { text: "Version 0.1.11 is installed. Update available.".to_string(), open: true, remove: true, select: true, action: None, restart: None });
        // a kernel has no Remove, and a kernel package is no update of the kernel the radio has
        let kernel = card_of(Kind::Kernel, Some(&state(&format!("fits=yes\ncurrent={ORIGINAL}\n"))), false, &folder, None);
        assert_eq!(kernel, Card { text: "Community 9.0.2 kernel (Original) is installed.".to_string(), open: true, remove: false, select: true, action: None, restart: None });
        // firmware: the radio's own version by the name firmware files get; nothing about updates with no newer one
        let id = radio("9.0.2 r17160");
        assert_eq!(firmware_card(&id, &[firmware_file("9.0.2 r17160", &[5]), firmware_file("7.7.3 r16676", &[5])], None), ("Community Firmware 9.0.2 is installed.".to_string(), None));
        assert_eq!(firmware_card(&radio("7.7.3 r16676"), &[], None).0, "Logitech firmware 7.7.3 is installed.");
        assert_eq!(firmware_card(&radio("10.0.0 r16857"), &[], None).0, "UE Smart Radio firmware 10.0.0 is installed.");
    }

    /// The known-wrong cases of "Update available.": each of these must not say it.
    #[test]
    fn no_update_available_without_a_newer_valid_package_for_this_radio() {
        let installed = state("fits=yes\ninstalled=0.1.11\n");
        let plain = "Version 0.1.11 is installed.";
        // the folder holds the same version and older ones only
        let same = vec![listed(&apps_ini("0.1.11", "0.1.45")), listed(&apps_ini("0.1.10", "0.1.45"))];
        assert_eq!(card_of(Kind::Apps, Some(&installed), false, &same, None).text, plain);
        // the only newer package names a newer Toolkit
        let needs = vec![listed(&apps_ini("0.2.1", "0.1.60")), listed(&apps_ini("0.1.11", "0.1.45"))];
        assert!(needs[0].needs_toolkit);
        assert_eq!(card_of(Kind::Apps, Some(&installed), false, &needs, None).text, plain);
        assert_eq!(list_label(Kind::Apps, Some(&installed), &needs).0, "0.1.11");
        // the only newer package holds a line this Toolkit does not know
        let unknown = vec![listed(&format!("{}[package]\nicon = a.png\n", apps_ini("0.1.13", "0.1.45")))];
        assert!(unknown[0].description.unknown);
        assert_eq!(card_of(Kind::Apps, Some(&installed), false, &unknown, None).text, plain);
        // the newer package is of another kind
        assert_eq!(card_of(Kind::Apps, Some(&installed), false, &[listed(&wifi_ini("2.2.1.381_hf"))], None).text, plain);
        // the package is not for this radio: the card says why, and nothing about an update
        let unfit = state("fits=no\nwhy=Not for this radio's system software.\ninstalled=0.1.11\n");
        assert_eq!(card_of(Kind::Apps, Some(&unfit), false, &folder(), None).text, "Not for this radio's system software.");
        assert_eq!(list_label(Kind::Apps, Some(&unfit), &folder()), ("Not supported".to_string(), 0));
        // nothing installed: nothing to update
        assert_eq!(card_of(Kind::Apps, Some(&state("fits=yes\ninstalled=\n")), false, &folder(), None).text, "Not installed.");
        // firmware: a newer file made for another hardware version, and an older file
        let id = radio("7.7.3 r16676");
        assert_eq!(firmware_card(&id, &[firmware_file("9.0.2 r17160", &[7]), firmware_file("7.7.2 r9000", &[5])], None).0, "Logitech firmware 7.7.3 is installed.");
        // and the known-right one
        assert_eq!(firmware_card(&id, &[firmware_file("9.0.2 r17160", &[5])], None).0, "Logitech firmware 7.7.3 is installed. Update available.");
    }

    /// The list of one card only, newest first, "newest" and "on this radio" beside their lines,
    /// the newest picked at first; a kernel package gives one line per kernel; no line when the folder has none.
    #[test]
    fn picture_2_and_6_the_select_package_list() {
        let folder = folder();
        let lines = package_lines(Kind::Apps, Some(&state("fits=yes\ninstalled=0.1.11\n")), &folder);
        let said: Vec<(&str, &str, bool)> = lines.iter().map(|l| (l.name.as_str(), l.note.as_str(), l.selectable)).collect();
        assert_eq!(said, [("Standalone Radio Apps 0.1.12", "newest", true), ("Standalone Radio Apps 0.1.11", "on this radio", true), ("Standalone Radio Apps 0.1.10", "", true)]);
        assert_eq!(first_pick(&lines), Some(0));
        let lines = package_lines(Kind::Kernel, Some(&state(&format!("fits=yes\ncurrent={ORIGINAL}\n"))), &folder);
        let said: Vec<(&str, &str)> = lines.iter().map(|l| (l.name.as_str(), l.note.as_str())).collect();
        assert_eq!(said, [(MODIFIED, "newest"), (ORIGINAL, "on this radio")]);
        assert_eq!(first_pick(&lines), Some(0));
        // none of that kind
        let none = package_lines(Kind::Wifi, None, &[listed(KERNEL_INI)]);
        assert!(none.is_empty());
        assert_eq!(first_pick(&none), None);
        assert_eq!(Slot::Package(Kind::Wifi).name(), "Wi-Fi");
        assert_eq!(Slot::Firmware.name(), "Firmware");
        // firmware files the same way
        let lines = firmware_lines(&radio("7.7.3 r16676"), &[firmware_file("9.0.2 r17160", &[5]), firmware_file("7.7.3 r16676", &[5])]);
        let said: Vec<(&str, &str)> = lines.iter().map(|l| (l.name.as_str(), l.note.as_str())).collect();
        assert_eq!(said, [("Community Firmware 9.0.2", "newest"), ("Logitech firmware 7.7.3", "on this radio")]);
        // a radio that has the newest: the one line says one thing
        let lines = package_lines(Kind::Apps, Some(&state("fits=yes\ninstalled=0.1.12\n")), &folder);
        assert_eq!((lines[0].note.as_str(), lines[0].newest), ("on this radio", true));
    }

    /// After a selection its button; "Update" only for the newest when it is newer than what the radio
    /// has, else "Install" with what was selected. Known-wrong: no such button before a selection.
    #[test]
    fn picture_3_the_button_of_a_selection() {
        let folder = folder();
        let wifi_state = state("fits=yes\ninstalled=2.2.1.380_hf\n");
        let wifi = package_lines(Kind::Wifi, Some(&wifi_state), &folder);
        assert_eq!(card_of(Kind::Wifi, Some(&wifi_state), false, &folder, Some(&wifi[0])).action.as_deref(), Some("Update"));
        let kernel_state = state(&format!("fits=yes\ncurrent={ORIGINAL}\n"));
        let kernel = package_lines(Kind::Kernel, Some(&kernel_state), &folder);
        let card = card_of(Kind::Kernel, Some(&kernel_state), false, &folder, Some(&kernel[0]));
        assert_eq!((card.text.as_str(), card.action.as_deref(), card.remove), ("Community 9.0.2 kernel (Original) is installed.", Some("Install Modified kernel 0.1.4"), false));
        assert_eq!(action_label(&kernel[1], "", false), "Install Community 9.0.2 kernel");
        let apps_state = state("fits=yes\ninstalled=0.1.11\n");
        let apps = package_lines(Kind::Apps, Some(&apps_state), &folder);
        let card = card_of(Kind::Apps, Some(&apps_state), false, &folder, Some(&apps[2]));
        assert_eq!((card.text.as_str(), card.action.as_deref()), ("Version 0.1.11 is installed. Update available.", Some("Install 0.1.10")));
        assert_eq!(action_label(&apps[0], "0.1.11", false), "Update");
        // the one the radio has can be installed again, by its version
        assert_eq!(action_label(&apps[1], "0.1.11", false), "Install 0.1.11");
        // the newest selected on a radio that has a newer one still: not an update
        assert_eq!(action_label(&apps[0], "0.1.13", false), "Install 0.1.12");
        // firmware: the newest, newer than the radio's, is an update; any other is installed by its number
        let id = radio("7.7.3 r16676");
        let found = [firmware_file("9.0.2 r17160", &[5]), firmware_file("7.7.3 r16676", &[5])];
        let lines = firmware_lines(&id, &found);
        assert_eq!(firmware_card(&id, &found, Some(&lines[0])).1.as_deref(), Some("Update"));
        assert_eq!(firmware_card(&id, &found, Some(&lines[1])).1.as_deref(), Some("Install 7.7.3"));
        assert_eq!(firmware_card(&radio("9.0.2 r17160"), &found, Some(&lines[0])).1.as_deref(), Some("Install 9.0.2"));
        // before a selection: none
        assert_eq!(card_of(Kind::Apps, Some(&apps_state), false, &folder, None).action, None);
        assert_eq!(firmware_card(&id, &found, None).1, None);
    }

    /// Nothing installed: "Not installed.", Select package alone; the newest selected is "Install" with its version.
    #[test]
    fn picture_4_a_radio_with_nothing_installed() {
        let folder = folder();
        let s = state("fits=yes\ninstalled=\n");
        assert_eq!(card_of(Kind::Apps, Some(&s), false, &folder, None), Card { text: "Not installed.".to_string(), open: true, remove: false, select: true, action: None, restart: None });
        let lines = package_lines(Kind::Apps, Some(&s), &folder);
        assert_eq!(card_of(Kind::Apps, Some(&s), false, &folder, Some(&lines[0])).action.as_deref(), Some("Install 0.1.12"));
        // nothing could be asked of the radio (no package in the folder, none kept on the radio): the same
        assert_eq!(card_of(Kind::Apps, None, false, &[], None), Card { text: "Not installed.".to_string(), open: true, select: true, ..Card::default() });
        assert_eq!(list_label(Kind::Apps, None, &[]), ("Not installed".to_string(), 0));
    }

    /// The radio has the apps and the folder is empty: what the radio has, nothing about the folder, and
    /// Remove by the installer kept on the radio (the fallback).
    #[test]
    fn picture_5_installed_and_the_folder_empty() {
        let s = state("fits=yes\ninstalled=0.1.11\n");
        assert_eq!(card_of(Kind::Apps, Some(&s), false, &[], None), Card { text: "Version 0.1.11 is installed.".to_string(), open: true, remove: true, select: true, action: None, restart: None });
        let r = removal_of(Kind::Apps, Some(&s), &[]).unwrap();
        assert_eq!((r.path.clone(), r.kept.as_str(), remove_command(&r, true).as_str(), r.ask.as_str(), r.option.is_none()), (None, "/etc/standaloneradioapps/install.sh", "sh install.sh --uninstall", "Remove Standalone Radio Apps?", true));
        let r = removal_of(Kind::Wifi, Some(&state("fits=yes\ninstalled=2.2.1.380_hf\n")), &[]).unwrap();
        assert_eq!((r.kept.as_str(), r.run.as_str(), r.ask.as_str(), r.ask_text.as_str()), ("/etc/ar6000/install.sh", "sh install.sh --uninstall", "Remove the Wi-Fi update?", "The radio will restart."));
        // with a package in the folder the Remove is the package's own, its choice and all
        let folder = folder();
        let r = removal_of(Kind::Apps, Some(&s), &folder).unwrap();
        assert_eq!(r.path.as_deref(), Some(Path::new("Apps_0.1.12.zip")));
        assert_eq!(r.option.as_ref().map(|o| o.label.as_str()), Some("Keep my apps and stations on the radio"));
        assert_eq!(remove_command(&r, true), "sh install.sh --uninstall --keep-volume");
        assert_eq!(remove_command(&r, false), "sh install.sh --uninstall");
        // known-wrong: no Remove with nothing installed, none for a kernel
        assert!(removal_of(Kind::Apps, Some(&state("fits=yes\ninstalled=\n")), &folder).is_none());
        assert!(removal_of(Kind::Apps, None, &folder).is_none());
        assert!(removal_of(Kind::Kernel, Some(&state(&format!("fits=yes\ncurrent={ORIGINAL}\n"))), &folder).is_none());
        assert!(removal_of(Kind::Kernel, Some(&state("fits=yes\ninstalled=1\n")), &[]).is_none());
        // a Remove that did not finish is offered again though nothing is installed, with the package's sentence
        let half = state("fits=yes\ninstalled=\nremovable=yes\nstatus=A Remove didn't finish. Press Remove again.\n");
        let card = card_of(Kind::Apps, Some(&half), false, &folder, None);
        assert_eq!((card.text.as_str(), card.remove), ("A Remove didn't finish. Press Remove again.", true));
    }

    /// A package that names a newer Toolkit is listed, grey, says so, cannot be selected and is never the
    /// newest; the newest valid one is picked at first.
    #[test]
    fn picture_7_a_package_that_needs_a_newer_toolkit() {
        let folder = vec![listed(&apps_ini("0.2.1", "0.1.60")), listed(&apps_ini("0.1.12", "0.1.45")), listed(&apps_ini("0.1.11", "0.1.45"))];
        let s = state("fits=yes\ninstalled=0.1.11\n");
        let lines = package_lines(Kind::Apps, Some(&s), &folder);
        let said: Vec<(&str, &str, bool)> = lines.iter().map(|l| (l.name.as_str(), l.note.as_str(), l.selectable)).collect();
        assert_eq!(said, [("Standalone Radio Apps 0.2.1", "needs Toolkit 0.1.60 or newer", false), ("Standalone Radio Apps 0.1.12", "newest", true), ("Standalone Radio Apps 0.1.11", "on this radio", true)]);
        assert_eq!(first_pick(&lines), Some(1));
        // the update the card knows of is the newest valid package's, and the radios are read with its script, not the script of the newer package that needs a newer Toolkit
        assert_eq!(card_of(Kind::Apps, Some(&s), false, &folder, None).text, "Version 0.1.11 is installed. Update available.");
        assert_eq!(newest_valid(Kind::Apps, &folder).map(|p| p.description.version.as_str()), Some("0.1.12"));
        assert_eq!(state_scripts(&folder).iter().map(|(k, _, slow)| (*k, *slow)).collect::<Vec<_>>(), [(Kind::Apps, false)]);
        // it is never offered, also when it is what a selection would name
        assert!(pending(Kind::Apps, &lines[0], Some(&s), &folder).is_none());
    }

    /// A package that holds something this Toolkit does not know can be selected, is never "newest" or an
    /// "Update", and pressing its button installs nothing (the card says it is not supported instead).
    #[test]
    fn picture_8_a_package_with_information_this_toolkit_does_not_know() {
        let folder = vec![listed(&format!("{}[verify]\nrun = x\n", apps_ini("0.1.13", "0.1.45"))), listed(&apps_ini("0.1.12", "0.1.45"))];
        let s = state("fits=yes\ninstalled=0.1.11\n");
        let lines = package_lines(Kind::Apps, Some(&s), &folder);
        assert_eq!((lines[0].selectable, lines[0].valid, lines[0].note.as_str()), (true, false, ""));
        assert_eq!(lines[1].note, "newest");
        assert_eq!(action_label(&lines[0], "0.1.11", false), "Install 0.1.13");
        assert!(pending(Kind::Apps, &lines[0], Some(&s), &folder).is_none());
        // the known-right one beside it runs the package's command, with no question
        let p = pending(Kind::Apps, &lines[1], Some(&s), &folder).unwrap();
        assert_eq!((p.command.as_str(), p.after, p.version.as_str(), p.item.as_str(), p.record.as_str(), p.questions.len()), ("sh install.sh", After::Restart, "0.1.12", "", "Standalone Radio Apps", 0));
    }

    /// The questions before an install are the package's and the radio's state's, and the arguments reach the command.
    #[test]
    fn the_questions_and_arguments_of_an_install() {
        let folder = folder();
        // a kernel: the package's own question with the kernel's name; `after = button`
        let s = state(&format!("fits=yes\ncurrent={ORIGINAL}\n"));
        let lines = package_lines(Kind::Kernel, Some(&s), &folder);
        let p = pending(Kind::Kernel, &lines[0], Some(&s), &folder).unwrap();
        assert_eq!((p.command.as_str(), p.after, p.item.as_str(), p.record.as_str()), ("sh install.sh", After::Button, MODIFIED, MODIFIED));
        assert_eq!(p.questions, [Question { ask: format!("Install the {MODIFIED}?"), text: "The radio will restart.".to_string(), argument: String::new(), no: "Not now" }]);
        assert_eq!(pending(Kind::Kernel, &lines[1], Some(&s), &folder).unwrap().command, "sh install.sh --original");
        // a kernel that is neither of the package's: the state adds its argument without a question of its own
        let other = state("fits=yes\nstatus=This radio has a kernel unsupported by this toolkit.\nadd.install=--accept-unknown\n");
        assert_eq!(card_of(Kind::Kernel, Some(&other), false, &folder, None).text, "This radio has a kernel unsupported by this toolkit.");
        let p = pending(Kind::Kernel, &lines[1], Some(&other), &folder).unwrap();
        assert_eq!((p.command.as_str(), p.questions.len()), ("sh install.sh --original --accept-unknown", 1));
        // the apps on a radio with a Standalone Base of another making: the state's question, whose yes adds its argument
        let replace = state("fits=yes\ninstalled=\nconfirm.install=--accept-bad-blocks | Replace Standalone Base? | The apps on this radio will be replaced. Your settings and stations stay.\n");
        let lines = package_lines(Kind::Apps, Some(&replace), &folder);
        let p = pending(Kind::Apps, &lines[0], Some(&replace), &folder).unwrap();
        assert_eq!(p.questions, [Question { ask: "Replace Standalone Base?".to_string(), text: "The apps on this radio will be replaced. Your settings and stations stay.".to_string(), argument: "--accept-bad-blocks".to_string(), no: "Cancel" }]);
        assert_eq!(with_argument(&p.command, &p.questions[0].argument), "sh install.sh --accept-bad-blocks");
        assert_eq!(with_argument("sh install.sh", " "), "sh install.sh");
        // the Wi-Fi package is recorded under the card's name
        let w = state("fits=yes\ninstalled=2.2.1.380_hf\n");
        let lines = package_lines(Kind::Wifi, Some(&w), &folder);
        assert_eq!(pending(Kind::Wifi, &lines[0], Some(&w), &folder).unwrap().record, "Wi-Fi update");
    }

    /// The states only a package knows: its own sentence in place of the plain one, a kernel that waits for a
    /// restart (the sentence and the Restart button), a kernel still being read.
    #[test]
    fn the_packages_own_sentences_and_the_restart() {
        let folder = folder();
        let s = state("fits=yes\ninstalled=0.1.11\nstatus=Version 0.1.11 is installed but not running. Restart the radio.\n");
        let card = card_of(Kind::Apps, Some(&s), false, &folder, None);
        assert_eq!((card.text.as_str(), card.remove), ("Version 0.1.11 is installed but not running. Restart the radio. Update available.", true));
        assert_eq!(card_of(Kind::Apps, Some(&s), false, &[], None).text, "Version 0.1.11 is installed but not running. Restart the radio.");
        let waits = state(&format!("fits=yes\nrestart={MODIFIED}\n"));
        let lines = package_lines(Kind::Kernel, Some(&waits), &folder);
        let card = card_of(Kind::Kernel, Some(&waits), false, &folder, Some(&lines[1]));
        assert_eq!(card, Card { text: format!("The {MODIFIED} is on this radio. It is used after the radio restarts."), open: true, remove: false, select: false, action: None, restart: Some(MODIFIED.to_string()) });
        // the kernel's state is read after the rest of the radio
        assert_eq!(card_of(Kind::Kernel, None, true, &folder, None), Card { text: "One moment.".to_string(), open: true, ..Card::default() });
        // no kernel package anywhere: no sentence of the Toolkit's own
        assert_eq!(card_of(Kind::Kernel, None, false, &[], None), Card { text: String::new(), open: true, select: true, ..Card::default() });
    }

    /// The list of radios says "Update available", else the version that is installed, else "Not installed".
    #[test]
    fn picture_9_the_list_of_radios() {
        let folder = folder();
        assert_eq!(list_label(Kind::Wifi, Some(&state("fits=yes\ninstalled=2.2.1.380_hf\n")), &folder), ("Update available".to_string(), 2));
        assert_eq!(list_label(Kind::Apps, Some(&state("fits=yes\ninstalled=0.1.11\n")), &[]), ("0.1.11".to_string(), 1));
        assert_eq!(list_label(Kind::Apps, Some(&state("fits=yes\ninstalled=0.1.12\n")), &folder), ("0.1.12".to_string(), 1));
        assert_eq!(list_label(Kind::Wifi, Some(&state("fits=yes\ninstalled=\n")), &folder), ("Not installed".to_string(), 0));
        assert_eq!(list_label(Kind::Apps, None, &folder), ("Not installed".to_string(), 0));
        // known-wrong: nothing installed is never "Update available", whatever the folder holds
        assert_ne!(list_label(Kind::Apps, Some(&state("fits=yes\ninstalled=\n")), &folder).0, "Update available");
        // a radio that is not read keeps the labels it had
        let row = |known: Known| Row { radio: Radio { address: Ipv4Addr::new(192, 168, 1, 85), hardware: [0; 6], answered_discovery: false, remote_login: false, ssh_banner: String::new() }, known, password: String::new(), reads: 0 };
        assert_eq!(Toolkit::pill(&row(Known::Reading), &folder).0, "Reading...");
        assert_eq!(Toolkit::pill(&row(Known::PasswordNeeded), &folder).0, "Password needed");
        let mut id = radio("9.0.2 r17160");
        id.states.insert(Kind::Wifi, state("fits=yes\ninstalled=2.2.1.381_hf\n"));
        assert_eq!(Toolkit::pill(&row(Known::Read(Box::new(id))), &folder).0, "2.2.1.381_hf");
    }

    /// A card at work, with its
    /// progress bar, is as wide as a card that only says something, and so is every card after it.
    #[test]
    fn a_card_at_work_is_as_wide_as_the_others() {
        let rights = std::cell::RefCell::new(Vec::new());
        egui::__run_test_ui(|ui| {
            ui.set_width(600.0);
            let nothing = |_: &mut egui::Ui| {};
            let mut out = Vec::new();
            item(ui, false, "B", "Backup", "Last backup 4 Dec 2026, 12:08.", INK2, 0.0, nothing, nothing);
            out.push(ui.min_rect().right());
            item(ui, true, "A", "Apps", "Copying the package to the radio.", INK2, 0.0, nothing, |ui| {
                ui.add_space(6.0);
                ui.add(egui::ProgressBar::new(0.3).desired_height(6.0).fill(ACC));
            });
            out.push(ui.min_rect().right());
            item(ui, false, "K", "Kernel", "Modified kernel 0.1.5 (2.6.26.8-rt16 hf) is installed.", INK2, 0.0, nothing, nothing);
            out.push(ui.min_rect().right());
            *rights.borrow_mut() = out;
        });
        let r = rights.borrow();
        assert_eq!(r.len(), 3);
        assert!((r[1] - r[0]).abs() < 0.5 && (r[2] - r[0]).abs() < 0.5, "the cards' right edges: {:?}", *r);
    }

    /// Which radios the Toolkit asks again by itself, and how long it leaves one alone that cannot be read.
    #[test]
    fn the_radios_read_again_without_a_search() {
        let row = |hardware: [u8; 6], known: Known| Row { radio: Radio { address: Ipv4Addr::new(192, 168, 1, 85), hardware, answered_discovery: false, remote_login: false, ssh_banner: String::new() }, known, password: String::new(), reads: 0 };
        let ours = [0x00, 0x04, 0x20, 0xaa, 0xbb, 0xcc];
        let other = [0x10, 0x20, 0x30, 0x40, 0x50, 0x60];
        let with = |text: &str| {
            let mut id = radio("9.0.2 r17160");
            id.states.insert(Kind::Kernel, state(text));
            Known::Read(Box::new(id))
        };
        // a radio that gave no answer is read as soon as it answers
        assert_eq!(watch_of(&row(ours, Known::NoAnswer), false), Watch::Now);
        assert_eq!(watch_of(&row(ours, Known::Failed), false), Watch::Now);
        // a radio with something that waits for a restart is read once it has been away
        assert_eq!(watch_of(&row(ours, with(&format!("fits=yes\nrestart={MODIFIED}\n"))), false), Watch::WhenBack);
        // an action that ended before the radio was back: read as soon as it answers, whatever the row says
        assert_eq!(watch_of(&row(ours, with("fits=yes\ncurrent=x\n")), true), Watch::Now);
        assert_eq!(watch_of(&row([0; 6], Known::Reading), true), Watch::Now);
        // known-wrong: a radio that was read and waits for nothing is left alone, and so is everything that is not
        // a radio, a radio whose Remote Login is off, and one that asks for its password
        assert_eq!(watch_of(&row(ours, with("fits=yes\ncurrent=x\n")), false), Watch::No);
        assert_eq!(watch_of(&row(other, Known::NoAnswer), false), Watch::No);
        assert_eq!(watch_of(&row(other, Known::NotARadio), false), Watch::No);
        assert_eq!(watch_of(&row(ours, Known::LoginOff), false), Watch::No);
        assert_eq!(watch_of(&row(ours, Known::PasswordNeeded), false), Watch::No);
        assert_eq!(watch_of(&row(ours, Known::Reading), false), Watch::No);
        assert_eq!([1, 2, 3, 4, 5, 50].map(watch_pause), [10, 20, 40, 60, 60, 60]);
    }

    /// What a finished install or Remove says, from the radio read afterward.
    #[test]
    fn what_a_finished_run_says() {
        let folder = folder();
        let s = state("fits=yes\ninstalled=0.1.11\n");
        let lines = package_lines(Kind::Apps, Some(&s), &folder);
        let p = pending(Kind::Apps, &lines[0], Some(&s), &folder).unwrap();
        assert_eq!(install_result(&p, Some(&state("fits=yes\ninstalled=0.1.12\n"))), Some((true, "Installed version 0.1.12.".to_string())));
        assert_eq!(install_result(&p, Some(&state("fits=yes\ninstalled=0.1.12\nstatus=Version 0.1.12 is installed but not running. Restart the radio.\n"))), Some((false, "Version 0.1.12 is installed but not running. Restart the radio.".to_string())));
        // the radio still has the old one, or could not be asked: nothing is claimed
        assert_eq!(install_result(&p, Some(&s)), None);
        assert_eq!(install_result(&p, None), None);
        let k = state(&format!("fits=yes\ncurrent={ORIGINAL}\n"));
        let lines = package_lines(Kind::Kernel, Some(&k), &folder);
        let p = pending(Kind::Kernel, &lines[0], Some(&k), &folder).unwrap();
        assert_eq!(install_result(&p, Some(&state(&format!("fits=yes\nrestart={MODIFIED}\n")))), None);
        assert_eq!(install_result(&p, Some(&state(&format!("fits=yes\ncurrent={MODIFIED}\n")))), Some((true, format!("Done. This radio now runs the {MODIFIED}."))));
        assert_eq!(remove_result(Some(&state("fits=yes\ninstalled=\n")), ""), Some((true, "Removed.".to_string())));
        assert_eq!(remove_result(None, ""), Some((true, "Removed.".to_string())));
        assert_eq!(remove_result(Some(&s), ""), None);
        assert_eq!(remove_result(Some(&state("fits=yes\ninstalled=\nremovable=yes\n")), ""), None);
    }

    /// UESR_FAKE_RADIO's file: a radio's own lines, the states by kind, the address.
    #[test]
    fn the_fake_radio_is_read_from_its_lines() {
        let row = fake_row("model= Logitech MX25 Baby Board\nrevision= 0005\nfirmware=9.0.2 r17160\nname=Radio-1\nhardware_address=00:04:20:aa:bb:cc\naddress=192.168.1.99\nstate.Wi-Fi.fits=yes\nstate.Wi-Fi.installed=2.2.1.380_hf\nstate.Kernel.fits=yes\nstate.Kernel.current=Community 9.0.2 kernel (Original)\nshow.select=Apps\n");
        let Known::Read(id) = &row.known else { panic!("not read") };
        assert_eq!((row.radio.address, row.radio.hardware[..3].to_vec()), (Ipv4Addr::new(192, 168, 1, 99), vec![0x00, 0x04, 0x20]));
        assert_eq!((id.name.as_str(), id.hardware_revision, id.hardware_address.as_str()), ("Radio-1", Some(5), "00:04:20:AA:BB:CC"));
        assert_eq!(id.states[&Kind::Wifi].installed, "2.2.1.380_hf");
        assert_eq!(id.states[&Kind::Kernel].current, ORIGINAL);
        assert!(!id.states.contains_key(&Kind::Apps));
    }

    // ---- corrections, each with its known-wrong case ------------------

    /// With no kernel package to ask, the Kernel card names the kernel by the Toolkit's own facts.
    #[test]
    fn correction_1_the_kernel_card_without_a_kernel_package() {
        let radio = |firmware: &str, build: &str| Identity { model: "Logitech MX25 Baby Board".to_string(), firmware: firmware.to_string(), kernel: "2.6.26.8-rt16".to_string(), kernel_build: build.to_string(), ..Identity::default() };
        let original = radio("9.0.2 r17160", "#1 PREEMPT RT Tue Nov 3 12:29:36 EST 2026");
        assert_eq!(package_card(Kind::Kernel, &original, &[], None), Card { text: "Community 9.0.2 kernel (Original) is installed.".to_string(), open: true, select: true, ..Card::default() });
        let modified = radio("9.0.2 r17160", "#2 PREEMPT RT hf Sun Dec 06 22:17 EST 2026");
        assert_eq!(package_card(Kind::Kernel, &modified, &[], None).text, "Modified kernel (2.6.26.8-rt16 hf) is installed.");
        // known-wrong: a kernel the facts do not know gets no sentence, and no other card borrows the kernel's name
        assert_eq!(package_card(Kind::Kernel, &radio("9.0.2 r17160", "#2 PREEMPT RT by hand"), &[], None).text, "");
        assert_eq!(package_card(Kind::Kernel, &radio("7.7.3 r16676", "#1 PREEMPT RT 2012"), &[], None).text, "");
        assert_eq!(package_card(Kind::Apps, &original, &[], None).text, "Not installed.");
        // and a kernel package's own answer is used in place of the facts, also when it names no kernel
        let mut asked = original.clone();
        asked.states.insert(Kind::Kernel, state(&format!("fits=yes\ncurrent={MODIFIED}\n")));
        assert_eq!(package_card(Kind::Kernel, &asked, &folder(), None).text, format!("{MODIFIED} is installed."));
        asked.states.insert(Kind::Kernel, state("fits=yes\n"));
        assert_eq!(package_card(Kind::Kernel, &asked, &folder(), None).text, "");
        asked.states.insert(Kind::Kernel, state("fits=no\nwhy=These kernels are made for Community Firmware 9.0.2 only.\n"));
        assert_eq!(package_card(Kind::Kernel, &asked, &folder(), None).text, "These kernels are made for Community Firmware 9.0.2 only.");
    }

    /// What is installed can be removed on a radio the package no longer fits: the card says why, has Remove,
    /// and nothing to select or install.
    #[test]
    fn correction_2_remove_on_a_radio_the_package_no_longer_fits() {
        let folder = folder();
        let why = "Standalone Radio Apps needs Community Firmware 9.0.2. Put that firmware on the radio first (Firmware, below).";
        let unfit = state(&format!("fits=no\nwhy={why}\ninstalled=0.1.11\n"));
        let lines = package_lines(Kind::Apps, Some(&unfit), &folder);
        // also with a line selected before: no Update or Install
        assert_eq!(card_of(Kind::Apps, Some(&unfit), false, &folder, Some(&lines[0])), Card { text: why.to_string(), open: true, remove: true, select: false, action: None, restart: None });
        assert!(removal_of(Kind::Apps, Some(&unfit), &folder).is_some());
        assert!(removal_of(Kind::Apps, Some(&state("fits=no\nwhy=x\ninstalled=\nremovable=yes\n")), &folder).is_some());
        // and with nothing in the folder
        assert_eq!(card_of(Kind::Apps, Some(&unfit), false, &[], None), Card { text: why.to_string(), open: true, remove: true, ..Card::default() });
        // known-wrong: not for this radio and nothing installed: no button at all; a kernel never has Remove
        assert_eq!(card_of(Kind::Apps, Some(&state(&format!("fits=no\nwhy={why}\ninstalled=\n"))), false, &folder, Some(&lines[0])), Card { text: why.to_string(), ..Card::default() });
        assert_eq!(card_of(Kind::Kernel, Some(&state("fits=no\nwhy=These kernels are made for Community Firmware 9.0.2 only.\n")), false, &folder, None), Card { text: "These kernels are made for Community Firmware 9.0.2 only.".to_string(), ..Card::default() });
        // the list of radios still says "Not supported"
        assert_eq!(list_label(Kind::Apps, Some(&unfit), &folder), ("Not supported".to_string(), 0));
    }

    /// With no valid package of the kind in the folder, a Remove is done as the description kept on the radio
    /// says; the constants serve only a package that keeps none.
    #[test]
    fn correction_3_the_description_kept_on_the_radio() {
        let s = state("fits=yes\ninstalled=0.1.11\n");
        let mut id = read(Kind::Apps, Some(&s), false);
        id.kept.insert(Kind::Apps, package::parse(&apps_ini("0.1.11", "0.1.45").replace("ask = Remove Standalone Radio Apps?", "ask = Remove the apps (as kept on the radio)?")).unwrap());
        let r = removal(Kind::Apps, &id, &[]).unwrap();
        assert_eq!((r.path.clone(), r.ask.as_str(), r.kept.as_str(), r.record.as_str()), (None, "Remove the apps (as kept on the radio)?", "/etc/standaloneradioapps/install.sh", "Standalone Radio Apps"));
        assert_eq!(r.option.as_ref().map(|o| o.label.as_str()), Some("Keep my apps and stations on the radio"));
        assert_eq!(remove_command(&r, true), "sh install.sh --uninstall --keep-volume");
        assert!(package_card(Kind::Apps, &id, &[], None).remove);
        // a package in the folder that needs a newer Toolkit does not say how: the kept description still does
        assert_eq!(removal(Kind::Apps, &id, &[listed(&apps_ini("0.2.1", "0.1.60"))]).unwrap().ask, "Remove the apps (as kept on the radio)?");
        // known-wrong: a valid package in the folder comes first, and with no kept description the constants serve
        let r = removal(Kind::Apps, &id, &folder()).unwrap();
        assert_eq!((r.path.as_deref(), r.ask.as_str()), (Some(Path::new("Apps_0.1.12.zip")), "Remove Standalone Radio Apps?"));
        let r = removal(Kind::Apps, &read(Kind::Apps, Some(&s), false), &[]).unwrap();
        assert_eq!((r.ask.as_str(), r.option.is_none(), remove_command(&r, true).as_str()), ("Remove Standalone Radio Apps?", true, "sh install.sh --uninstall"));
        // a kept description that describes no Remove offers none (the constants are not for it)
        let mut none = read(Kind::Apps, Some(&s), false);
        let without = apps_ini("0.1.11", "0.1.45");
        none.kept.insert(Kind::Apps, package::parse(&without[..without.find("[remove]").unwrap()]).unwrap());
        assert!(removal(Kind::Apps, &none, &[]).is_none());
    }

    /// A Remove done with the package's choice ticked ends with the package's own sentence for that.
    #[test]
    fn correction_4_the_sentence_of_a_remove_with_its_choice_ticked() {
        let kept_for_later = "Removed. Your apps and stations are kept for later.";
        let ini = apps_ini("0.1.12", "0.1.45").replace("stay on it for later.\n", &format!("stay on it for later. | {kept_for_later}\n"));
        let s = state("fits=yes\ninstalled=0.1.11\n");
        let r = removal_of(Kind::Apps, Some(&s), &[listed(&ini)]).unwrap();
        assert_eq!(done_sentence(&r, true), kept_for_later);
        let gone = state("fits=yes\ninstalled=\n");
        assert_eq!(remove_result(Some(&gone), &done_sentence(&r, true)), Some((true, kept_for_later.to_string())));
        // known-wrong: the box not ticked, a package whose choice has no such sentence, a Remove with no choice
        assert_eq!(remove_result(Some(&gone), &done_sentence(&r, false)), Some((true, "Removed.".to_string())));
        let plain = removal_of(Kind::Apps, Some(&s), &folder()).unwrap();
        assert_eq!(remove_result(Some(&gone), &done_sentence(&plain, true)), Some((true, "Removed.".to_string())));
        let wifi = removal_of(Kind::Wifi, Some(&state("fits=yes\ninstalled=2.2.1.380_hf\n")), &folder()).unwrap();
        assert_eq!(done_sentence(&wifi, true), "");
        // and no sentence at all while the radio still has the package
        assert_eq!(remove_result(Some(&s), &done_sentence(&r, true)), None);
    }

    /// A kernel install that restarts the radio by itself (`after = restart`) ends with the sentence of the
    /// radio's answer: it runs the kernel, or it did not start on it.
    #[test]
    fn correction_5_a_kernel_install_that_restarts_by_itself() {
        let restarts = vec![listed(&KERNEL_INI.replace("after = button", "after = restart"))];
        let before = state(&format!("fits=yes\ncurrent={ORIGINAL}\n"));
        let lines = package_lines(Kind::Kernel, Some(&before), &restarts);
        let p = pending(Kind::Kernel, &lines[0], Some(&before), &restarts).unwrap();
        assert_eq!((p.after, p.item.as_str()), (After::Restart, MODIFIED));
        let did_not = format!("The {MODIFIED} is on the radio, but the radio did not start on it. Turn the radio off and on, then search again.");
        assert_eq!(install_result(&p, Some(&state(&format!("fits=yes\ncurrent={MODIFIED}\n")))), Some((true, format!("Done. This radio now runs the {MODIFIED}."))));
        assert_eq!(install_result(&p, Some(&before)), Some((false, did_not.clone())));
        assert_eq!(install_result(&p, Some(&state(&format!("fits=yes\nrestart={MODIFIED}\n")))), Some((false, did_not)));
        // known-wrong: nothing is claimed of a radio that could not be asked, nor of one the Toolkit did not restart
        assert_eq!(install_result(&p, None), None);
        let button = folder();
        let p = pending(Kind::Kernel, &package_lines(Kind::Kernel, Some(&before), &button)[0], Some(&before), &button).unwrap();
        assert_eq!((p.after, install_result(&p, Some(&before))), (After::Button, None));
        // the Restart button is the state's `restart` case only
        assert_eq!(card_of(Kind::Kernel, Some(&state(&format!("fits=yes\nrestart={MODIFIED}\n"))), false, &restarts, None).restart.as_deref(), Some(MODIFIED));
        assert_eq!(card_of(Kind::Kernel, Some(&before), false, &restarts, None).restart, None);
    }

    // ---- the list's labels ------------------------------------------------------------------

    /// The list's four labels: each says "Update available" by its card's rule, else what is installed.
    #[test]
    fn the_lists_four_labels() {
        let folder = folder();
        // Firmware: a file made for this radio and newer than the radio's; else the version
        let old = radio("7.7.3 r16676");
        assert_eq!(firmware_label(&old, &[firmware_file("9.0.2 r17160", &[5])]), ("Update available".to_string(), 2));
        // known-wrong: a newer file that does not fit, a file that is not newer, no file
        assert_eq!(firmware_label(&old, &[firmware_file("9.0.2 r17160", &[7])]), ("7.7.3".to_string(), 1));
        assert_eq!(firmware_label(&radio("9.0.2 r17160"), &[firmware_file("9.0.2 r17160", &[5]), firmware_file("7.7.3 r16676", &[5])]), ("9.0.2".to_string(), 1));
        assert_eq!(firmware_label(&old, &[]), ("7.7.3".to_string(), 1));
        // Kernel: the state's own `update` with a valid kernel package in the folder; else the kernel's number
        let ours = "Modified kernel (2.6.26.8-rt16 hf)";
        let mut id = Identity { kernel: "2.6.26.8-rt16".to_string(), kernel_build: "#2 PREEMPT RT hf Sun Dec 06 22:17 EST 2026".to_string(), ..radio("9.0.2 r17160") };
        id.states.insert(Kind::Kernel, state(&format!("fits=yes\ncurrent={ours}\nupdate=yes\n")));
        assert_eq!(kernel_label(&id, &folder), ("Update available".to_string(), 2));
        // known-wrong: a state with no `update`; `update` with no valid kernel package in the folder; no state
        let mut same = id.clone();
        same.states.insert(Kind::Kernel, state(&format!("fits=yes\ncurrent={ours}\n")));
        assert_eq!(kernel_label(&same, &folder), ("2.6.26.8-rt16 hf".to_string(), 1));
        assert_eq!(kernel_label(&id, &[]), ("2.6.26.8-rt16 hf".to_string(), 1));
        assert_eq!(kernel_label(&id, &[listed(&KERNEL_INI.replace("toolkit = 0.1.45", "toolkit = 0.1.60"))]), ("2.6.26.8-rt16 hf".to_string(), 1));
        assert_eq!(kernel_label(&Identity { kernel: "2.6.26.8-rt16".to_string(), ..radio("7.7.3 r16676") }, &folder), ("2.6.26.8-rt16".to_string(), 1));
        // Wi-Fi and Apps: by the version; a state's `update` is not needed for them
        assert_eq!(list_label(Kind::Wifi, Some(&state("fits=yes\ninstalled=2.2.1.380_hf\n")), &folder), ("Update available".to_string(), 2));
        assert_eq!(list_label(Kind::Apps, Some(&state("fits=yes\ninstalled=0.1.12\n")), &folder), ("0.1.12".to_string(), 1));
        // the tones are the same colors in every column
        assert_eq!(Toolkit::toned(("9.0.2".to_string(), 1)), ("9.0.2".to_string(), ACC_BG, ACC_INK));
        assert_eq!(Toolkit::toned(("Update available".to_string(), 2)), ("Update available".to_string(), WARN_BG, WARN_INK));
    }

    /// The Kernel card with the state's `update`: "Update available." after what the radio has, and "Update" for the
    /// newest line selected.
    #[test]
    fn the_kernel_card_when_the_package_holds_a_newer_build() {
        let folder = folder();
        let ours = "Modified kernel (2.6.26.8-rt16 hf)";
        let newer = state(&format!("fits=yes\ncurrent={ours}\nupdate=yes\n"));
        let lines = package_lines(Kind::Kernel, Some(&newer), &folder);
        assert_eq!(card_of(Kind::Kernel, Some(&newer), false, &folder, None), Card { text: format!("{ours} is installed. Update available."), open: true, remove: false, select: true, action: None, restart: None });
        assert_eq!(card_of(Kind::Kernel, Some(&newer), false, &folder, Some(&lines[0])).action.as_deref(), Some("Update"));
        // the other kernel of the package is installed by its name
        assert_eq!(card_of(Kind::Kernel, Some(&newer), false, &folder, Some(&lines[1])).action.as_deref(), Some("Install Community 9.0.2 kernel"));
        // known-wrong: no `update` in the state, or no valid kernel package in the folder: nothing about an update
        let same = state(&format!("fits=yes\ncurrent={ours}\n"));
        let card = card_of(Kind::Kernel, Some(&same), false, &folder, Some(&lines[0]));
        assert_eq!((card.text, card.action.as_deref()), (format!("{ours} is installed."), Some("Install Modified kernel 0.1.4")));
        assert_eq!(card_of(Kind::Kernel, Some(&newer), false, &[], None).text, format!("{ours} is installed."));
        assert!(!update_available(Kind::Kernel, Some(&state("fits=no\nwhy=x\nupdate=yes\n")), &folder));
    }

    // ---- the "Data Folder" window ------------------

    #[cfg(windows)]
    const APPDATA: &str = r"X:\AppData\Roaming";
    const DEFAULT: &str = r"X:\AppData\Roaming\Hieronymus Fox\UE Smart Radio Toolkit";
    const BESIDE: &str = r"D:\Tools\UE Smart Radio Toolkit";
    const LOCATED: &str = r"The executable is currently located in D:\Tools\UE Smart Radio Toolkit";

    /// Where the data folder is: the user's application data; `Data` beside the executable in portable mode, where a
    /// chosen folder does not count; a folder a test names before either.
    #[test]
    #[cfg(windows)]
    fn the_data_folder_rule() {
        let (beside, appdata) = (Path::new(BESIDE), Path::new(APPDATA));
        assert_eq!(data_rule(None, false, beside, Some(appdata)), Some((PathBuf::from(DEFAULT), false)));
        assert_eq!(data_rule(None, true, beside, Some(appdata)), Some((PathBuf::from(r"D:\Tools\UE Smart Radio Toolkit\Data"), true)));
        // portable mode needs no application data folder
        assert_eq!(data_rule(None, true, beside, None), Some((beside.join("Data"), true)));
        // a named folder wins over everything, and is not portable mode
        assert_eq!(data_rule(Some(Path::new(r"T:\scene")), true, beside, Some(appdata)), Some((PathBuf::from(r"T:\scene"), false)));
        assert_eq!(data_rule(Some(Path::new(r"T:\scene")), false, beside, None), Some((PathBuf::from(r"T:\scene"), false)));
        // known-wrong: without `portable.ini` the folder is not beside the executable, and with no application data
        // folder there is none
        assert_ne!(data_rule(None, false, beside, Some(appdata)).unwrap().0, beside.join("Data"));
        assert_eq!(data_rule(None, false, beside, None), None);
    }

    /// The window's state for a test: the folder in use, portable mode, and whether the executable's folder can be
    /// written; the move box ticked as the window opens, nothing moving.
    fn shown<'a>(in_use: &'a str, portable: bool, writable: bool) -> DataState<'a> {
        DataState { in_use: Path::new(in_use), default: Path::new(DEFAULT), beside: Path::new(BESIDE), portable, writable, move_data: true, moving: None, left: None }
    }

    /// The window with nothing chosen: what every other state is told apart from.
    fn default_view() -> DataView {
        DataView {
            label: "Default data path",
            path: DEFAULT.to_string(),
            default_line: None,
            moving: None,
            left: None,
            rows: true,
            change_enabled: true,
            use_default: false,
            use_default_enabled: false,
            move_data: true,
            move_enabled: true,
            portable: false,
            portable_enabled: true,
            located: LOCATED.to_string(),
            read_only: None,
            close_enabled: true,
        }
    }

    const CHOSEN: &str = r"E:\Radio Toolkit Data";
    const PORTABLE_DATA: &str = r"D:\Tools\UE Smart Radio Toolkit\Data";

    /// The default folder in use.
    #[test]
    fn data_folder_window_with_the_default_folder() {
        let v = data_view(&shown(DEFAULT, false, true));
        assert_eq!(v, default_view());
        // known-wrong: no "Use the default", no "Default:" line and not the label "Data path" in this state
        assert!(!v.use_default && v.default_line.is_none());
        assert_ne!(v.label, "Data path");
        // the move box is as the window has it, and changes nothing else
        assert_eq!(data_view(&DataState { move_data: false, ..shown(DEFAULT, false, true) }), DataView { move_data: false, ..default_view() });
    }

    /// A chosen folder in use.
    #[test]
    fn data_folder_window_with_a_chosen_folder() {
        let v = data_view(&shown(CHOSEN, false, true));
        assert_eq!(v, DataView { label: "Data path", path: CHOSEN.to_string(), default_line: Some(format!("Default: {DEFAULT}")), use_default: true, use_default_enabled: true, ..default_view() });
        // known-wrong: the label is not the default's, and the path in the box is not the default one
        assert_ne!(v.label, "Default data path");
        assert_ne!(v.path, DEFAULT);
    }

    /// Portable mode.
    #[test]
    #[cfg(windows)]
    fn data_folder_window_in_portable_mode() {
        let v = data_view(&DataState { default: Path::new(PORTABLE_DATA), ..shown(PORTABLE_DATA, true, true) });
        assert_eq!(v, DataView { label: "Data path", path: PORTABLE_DATA.to_string(), change_enabled: false, portable: true, ..default_view() });
        // known-wrong: "Change data folder" is not enabled, and there is no "Use the default" and no "Default:" line,
        // also when the folders given differ (a chosen folder does not count in portable mode)
        let v = data_view(&shown(CHOSEN, true, true));
        assert!(!v.change_enabled && !v.use_default && !v.use_default_enabled && v.default_line.is_none());
        assert_eq!((v.label, v.path.as_str()), ("Data path", PORTABLE_DATA));
    }

    /// The executable's folder cannot be written: the checkbox grey, a sentence under the
    /// line that says where the executable is; everything else as it is.
    #[test]
    fn data_folder_window_with_a_read_only_executable_folder() {
        let sentence = "Portable mode is unavailable because the executable is in a read-only folder.";
        let v = data_view(&shown(DEFAULT, false, false));
        assert_eq!(v, DataView { portable_enabled: false, read_only: Some(sentence), ..default_view() });
        // a portable copy whose folder has become read-only stays ticked, and grey
        let v = data_view(&shown(PORTABLE_DATA, true, false));
        assert_eq!((v.portable, v.portable_enabled, v.read_only, v.change_enabled), (true, false, Some(sentence), false));
        // known-wrong: the sentence does not show for a folder that can be written, in any of the three states
        for (in_use, portable) in [(DEFAULT, false), (CHOSEN, false), (PORTABLE_DATA, true)] {
            let v = data_view(&shown(in_use, portable, true));
            assert_eq!((v.read_only, v.portable_enabled), (None, true));
        }
    }

    /// While the data is moved the three rows give way to the moving line and its bar, and the buttons,
    /// both checkboxes and "Close" wait. Afterwards, the sentence of what is left, when something is.
    #[test]
    fn data_folder_window_while_the_data_is_moved() {
        let v = data_view(&DataState { moving: Some(("Full Backup, 2 of 3.", 0.6)), ..shown(CHOSEN, false, true) });
        assert_eq!(
            v,
            DataView {
                label: "Data path",
                path: CHOSEN.to_string(),
                moving: Some(("Moving your data. Full Backup, 2 of 3.".to_string(), 0.6)),
                rows: false,
                change_enabled: false,
                use_default: true,
                use_default_enabled: false,
                move_enabled: false,
                portable_enabled: false,
                close_enabled: false,
                ..default_view()
            }
        );
        // with nothing to name (the Toolkit's own files), the line alone; the bar never past its ends
        assert_eq!(data_view(&DataState { moving: Some(("", 1.4)), ..shown(DEFAULT, false, true) }).moving, Some(("Moving your data.".to_string(), 1.0)));
        // a folder that cannot be written keeps its sentence while the data is moved
        assert_eq!(data_view(&DataState { moving: Some(("", 0.1)), ..shown(DEFAULT, false, false) }).read_only, Some(READ_ONLY));
        // something left: the sentence with the old folder's path, the rows back, everything to press again
        let left = data_view(&DataState { left: Some(Path::new(CHOSEN)), ..shown(DEFAULT, false, true) });
        assert_eq!(left, DataView { left: Some(r"Couldn't move everything. What is left is still in E:\Radio Toolkit Data.".to_string()), ..default_view() });
        // known-wrong: nothing moving and nothing left says nothing; and while a second move runs, the first one's
        // sentence is not there
        let v = data_view(&shown(CHOSEN, false, true));
        assert!(v.moving.is_none() && v.left.is_none() && v.rows && v.close_enabled && v.move_enabled);
        assert_eq!(data_view(&DataState { moving: Some(("", 0.0)), left: Some(Path::new(CHOSEN)), ..shown(DEFAULT, false, true) }).left, None);
    }

    // ---- the move of the data, on folders of the test's own in the user's
    // temporary folder, removed afterwards ----------------------------------------------------------------------

    /// A fresh folder for one test, with an old data folder in it: packages, a backup, a change, the Toolkit's two
    /// files, `settings.ini` and a `portable.ini`, and a file that is not the Toolkit's.
    fn move_scene(name: &str) -> (PathBuf, PathBuf, PathBuf) {
        let top = std::env::temp_dir().join(format!("uesr_move_{}_{}", name, std::process::id()));
        let _ = std::fs::remove_dir_all(&top);
        let (old, new) = (top.join("old"), top.join("new place"));
        for (file, text) in [
            ("Packages/apps-0.1.12.zip", "apps"),
            ("Packages/wifi-2.2.1.381_hf.zip", "wifi"),
            ("Full Backup/000420123456/2026-12-07 1012/BACKUP.tsv", "table"),
            ("Full Backup/000420123456/2026-12-07 1012/flash/mtd1_ubi.bin", "flash"),
            ("Full Backup/000420123456/2026-12-07 1012/radio.txt", "about"),
            ("Changes/Apps/000420123456/2026-12-07 101500 install/installer.txt", "printed"),
            ("history.tsv", "00:04:20:12:34:56\tApps installed\n"),
            ("radios.tsv", "00:04:20:12:34:56\t192.168.1.85\n"),
            ("settings.ini", "data_folder=somewhere\r\n"),
            ("portable.ini", ""),
            ("notes of my own.txt", "mine"),
        ] {
            std::fs::create_dir_all(old.join(file).parent().unwrap()).unwrap();
            std::fs::write(old.join(file), text).unwrap();
        }
        // a big file, over the size of one piece, and an empty folder
        std::fs::write(old.join("Full Backup/000420123456/2026-12-07 1012/flash/mtd3.bin"), vec![7u8; (1 << 20) + 4321]).unwrap();
        std::fs::create_dir_all(old.join("Changes/Wi-Fi/empty")).unwrap();
        (top, old, new)
    }

    /// Every file under a folder, with what is in it, sorted: `Packages/apps-0.1.12.zip`.
    fn tree(dir: &Path) -> Vec<(String, Vec<u8>)> {
        fn walk(top: &Path, dir: &Path, out: &mut Vec<(String, Vec<u8>)>) {
            for e in std::fs::read_dir(dir).into_iter().flatten().flatten() {
                let p = e.path();
                if p.is_dir() {
                    walk(top, &p, out);
                } else {
                    out.push((p.strip_prefix(top).unwrap().to_string_lossy().replace('\\', "/"), std::fs::read(&p).unwrap()));
                }
            }
        }
        let mut out = Vec::new();
        walk(dir, dir, &mut out);
        out.sort();
        out
    }

    fn names(dir: &Path) -> Vec<String> {
        tree(dir).into_iter().map(|(n, _)| n).collect()
    }

    /// Everything arrives equal, the originals are gone, the emptied folders too; what is not the Toolkit's data
    /// stays: `settings.ini`, `portable.ini`, a file of the user's own.
    #[test]
    fn a_move_takes_everything_along() {
        let (top, old, new) = move_scene("all");
        let before: Vec<_> = tree(&old).into_iter().filter(|(n, _)| !["settings.ini", "portable.ini", "notes of my own.txt"].contains(&n.as_str())).collect();
        assert_eq!(before.len(), 9);
        let said = std::sync::Mutex::new(Vec::new());
        let mut switched_with = Vec::new();
        let moved = move_data(&old, &new, &mut || { switched_with = names(&old); true }, &|what, part| said.lock().unwrap().push((what.to_string(), part)));
        assert_eq!(moved, Moved { switched: true, left: false });
        assert_eq!(tree(&new), before);
        assert_eq!(names(&old), ["notes of my own.txt", "portable.ini", "settings.ini"]);
        assert!(new.join("Changes/Wi-Fi/empty").is_dir() && !old.join("Packages").exists() && !old.join("Full Backup").exists() && !old.join("Changes").exists());
        // the order: when the switch was made every original was still in its place
        assert_eq!(switched_with.len(), 12);
        // what it said: the folder's name and the file's place among that folder's files, never past the end
        let said = said.into_inner().unwrap();
        for what in ["Packages, 1 of 2.", "Packages, 2 of 2.", "Full Backup, 1 of 4.", "Full Backup, 4 of 4.", "Changes, 1 of 1.", ""] {
            assert!(said.iter().any(|(w, _)| w == what), "{what:?} was not said");
        }
        assert!(said.iter().all(|(_, part)| (0.0..=1.0).contains(part)) && said.windows(2).all(|w| w[0].1 <= w[1].1));
        // known-wrong: no ".moving" file is left, nothing was said of a folder with a count past its files, and a
        // second move of the emptied folder moves nothing and leaves nothing
        assert!(names(&new).iter().all(|n| !n.ends_with(".moving")) && !said.iter().any(|(w, _)| w == "Packages, 3 of 2."));
        assert_eq!(move_data(&old, &new, &mut || true, &|_, _| {}), Moved { switched: true, left: false });
        assert_eq!(tree(&new), before);
        let _ = std::fs::remove_dir_all(&top);
    }

    /// A file of the same name in the new folder is kept as it is, and the old one stays in the old folder; the
    /// rest moves.
    #[test]
    fn a_move_overwrites_nothing() {
        let (top, old, new) = move_scene("same_name");
        std::fs::create_dir_all(new.join("Packages")).unwrap();
        std::fs::write(new.join("Packages/apps-0.1.12.zip"), "the one that was there").unwrap();
        std::fs::write(new.join("history.tsv"), "another PC's\n").unwrap();
        let moved = move_data(&old, &new, &mut || true, &|_, _| {});
        assert_eq!(moved, Moved { switched: true, left: true });
        assert_eq!(std::fs::read(new.join("Packages/apps-0.1.12.zip")).unwrap(), b"the one that was there");
        assert_eq!(std::fs::read(new.join("history.tsv")).unwrap(), b"another PC's\n");
        assert_eq!(std::fs::read(old.join("Packages/apps-0.1.12.zip")).unwrap(), b"apps");
        assert_eq!(std::fs::read(old.join("history.tsv")).unwrap(), b"00:04:20:12:34:56\tApps installed\n");
        // the rest moved
        assert_eq!(std::fs::read(new.join("Packages/wifi-2.2.1.381_hf.zip")).unwrap(), b"wifi");
        assert_eq!(names(&old), ["Packages/apps-0.1.12.zip", "history.tsv", "notes of my own.txt", "portable.ini", "settings.ini"]);
        // known-wrong: the folder that still holds the file was not removed, the emptied ones were
        assert!(old.join("Packages").is_dir() && !old.join("Full Backup").exists());
        let _ = std::fs::remove_dir_all(&top);
    }

    /// A copy that cannot be made (a file stands where a folder is needed): nothing is switched, every original is
    /// in its place, and the new folder is as it was.
    #[test]
    fn a_move_that_cannot_be_made_leaves_every_original() {
        let (top, old, new) = move_scene("cannot");
        std::fs::create_dir_all(&new).unwrap();
        std::fs::write(new.join("Full Backup"), "a file, not a folder").unwrap();
        let before = tree(&old);
        let mut switched = false;
        let moved = move_data(&old, &new, &mut || { switched = true; true }, &|_, _| {});
        assert_eq!((moved, switched), (Moved { switched: false, left: true }, false));
        assert_eq!(tree(&old), before);
        assert_eq!(names(&new), ["Full Backup"]);
        assert!(!new.join("Packages").exists());
        // the same when every copy is made and the switch itself fails
        let (top2, old2, new2) = move_scene("no_switch");
        let before = tree(&old2);
        assert_eq!(move_data(&old2, &new2, &mut || false, &|_, _| {}), Moved { switched: false, left: true });
        assert_eq!(tree(&old2), before);
        assert!(!new2.exists());
        // known-wrong: with the file out of the way the same move is made
        std::fs::remove_file(new.join("Full Backup")).unwrap();
        assert_eq!(move_data(&old, &new, &mut || true, &|_, _| {}), Moved { switched: true, left: false });
        assert_eq!(names(&old), ["notes of my own.txt", "portable.ini", "settings.ini"]);
        let _ = std::fs::remove_dir_all(&top);
        let _ = std::fs::remove_dir_all(&top2);
    }

    /// `settings.ini` and `portable.ini` are never moved, nor a file that is not the Toolkit's; one file's copy is
    /// checked against its original, and a file in the way is not overwritten.
    #[test]
    fn a_move_never_takes_the_settings_or_the_portable_file() {
        let (top, old, new) = move_scene("settings");
        assert_eq!(move_data(&old, &new, &mut || true, &|_, _| {}), Moved { switched: true, left: false });
        assert!(old.join("settings.ini").is_file() && old.join("portable.ini").is_file());
        assert!(!new.join("settings.ini").exists() && !new.join("portable.ini").exists() && !new.join("notes of my own.txt").exists());
        assert_eq!(std::fs::read(old.join("settings.ini")).unwrap(), b"data_folder=somewhere\r\n");
        // known-wrong: the Toolkit's own two files did move
        assert!(new.join("history.tsv").is_file() && new.join("radios.tsv").is_file() && !old.join("history.tsv").exists());
        // one file's copy: equal, with nothing left beside it; and never over a file that is there
        let (from, to) = (old.join("settings.ini"), top.join("copy.ini"));
        let mut pieces = 0u64;
        assert!(copy_checked(&from, &to, &mut |n| pieces += n));
        assert_eq!((std::fs::read(&to).unwrap(), pieces), (b"data_folder=somewhere\r\n".to_vec(), 46));
        std::fs::write(&to, "kept").unwrap();
        assert!(!copy_checked(&from, &to, &mut |_| {}));
        assert_eq!(std::fs::read(&to).unwrap(), b"kept");
        assert!(!top.join("copy.ini.moving").exists() && from.is_file());
        let _ = std::fs::remove_dir_all(&top);
    }

    /// The portable switch makes an empty `portable.ini` and removes exactly that file; the probe leaves nothing.
    #[test]
    fn the_portable_switch_and_the_probe() {
        // a folder of the test's own, beside the test program (in the build folder)
        let beside = exe_dir().unwrap().join(format!("uesr_portable_{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&beside);
        std::fs::create_dir_all(beside.join("Data").join("Packages")).unwrap();
        std::fs::write(beside.join("Data").join("Packages").join("kept.zip"), b"x").unwrap();
        let names = |dir: &Path| {
            let mut n: Vec<String> = std::fs::read_dir(dir).unwrap().map(|e| e.unwrap().file_name().to_string_lossy().to_string()).collect();
            n.sort();
            n
        };
        assert!(can_write(&beside));
        assert_eq!(names(&beside), ["Data"]);
        assert!(set_portable(&beside, true));
        assert_eq!(std::fs::read(beside.join("portable.ini")).unwrap(), b"");
        assert_eq!(names(&beside), ["Data", "portable.ini"]);
        // on again changes nothing
        assert!(set_portable(&beside, true));
        assert!(set_portable(&beside, false));
        assert_eq!(names(&beside), ["Data"]);
        assert_eq!(std::fs::read(beside.join("Data").join("Packages").join("kept.zip")).unwrap(), b"x");
        assert!(set_portable(&beside, false));
        // known-wrong: a folder that is not there cannot be written, and the switch says it could not be made
        let missing = beside.join("none");
        assert!(!can_write(&missing));
        assert!(!set_portable(&missing, true));
        assert!(!beside.join("none").exists());
        let _ = std::fs::remove_dir_all(&beside);
    }

    /// The folder window's helper on Linux: the folder it prints is taken as printed, spaces and all; a window that
    /// was closed gives no folder; a helper that is not installed is told apart, so that the next one is asked.
    #[test]
    #[cfg(not(windows))]
    fn a_folder_is_taken_from_the_helper_program() {
        let sh = |script: &str| {
            let mut c = std::process::Command::new("sh");
            c.args(["-c", script]);
            c
        };
        assert_eq!(folder_from(sh("echo '/home/you/My Radio Data'")), Some(Some(PathBuf::from("/home/you/My Radio Data"))));
        assert_eq!(folder_from(sh("exit 1")), Some(None));
        assert_eq!(folder_from(sh("echo /tmp/x; exit 1")), Some(None));
        assert_eq!(folder_from(sh("true")), Some(None));
        assert_eq!(folder_from(std::process::Command::new("no-such-folder-helper-program")), None);
    }

    /// The packages folder counts as changed when a file is put there, taken away or written anew, and as the same
    /// when nothing was: a "Select package" list then opens without the folder being listed again.
    #[test]
    fn a_changed_folder_is_told_from_the_same_one() {
        let dir = std::env::temp_dir().join(format!("uesr_toolkit_stamp_{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        // a folder that is not there holds nothing
        assert!(folder_stamp(&dir).is_empty());
        std::fs::create_dir_all(dir.join("a folder inside")).unwrap();
        std::fs::write(dir.join("wifi-2.2.1.383_hf.zip"), "wifi").unwrap();
        let first = folder_stamp(&dir);
        assert_eq!(first.len(), 1);
        assert_eq!(folder_stamp(&dir), first);
        std::fs::write(dir.join("apps-1.0.14.zip"), "apps").unwrap();
        let second = folder_stamp(&dir);
        assert!(second != first && second.len() == 2 && second[0].0 == "apps-1.0.14.zip");
        // the same name with other contents
        std::fs::write(dir.join("apps-1.0.14.zip"), "apps, another build").unwrap();
        assert_ne!(folder_stamp(&dir), second);
        std::fs::remove_file(dir.join("apps-1.0.14.zip")).unwrap();
        assert_eq!(folder_stamp(&dir), first);
        let _ = std::fs::remove_dir_all(&dir);
    }
}
