// package.rs - radiolink's reader of packages: a package is one zip that holds its own description (package.ini), a read-only state script and a list of md5 sums; this module lists the zips of a folder by kind, says which are not valid for this Toolkit, opens one for an install, and reads what a state script printed. No package is built into the program.
use crate::firmware::{content, members};
use std::collections::BTreeMap;
use std::path::{Path, PathBuf};

/// The kinds of package this Toolkit installs. A package of any other kind is not listed.
#[derive(Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Debug, Hash)]
pub enum Kind {
    Wifi,
    Apps,
    Kernel,
}

impl Kind {
    pub const ALL: [Kind; 3] = [Kind::Wifi, Kind::Apps, Kind::Kernel];

    /// The kind as a package writes it and as the window shows it.
    pub fn name(self) -> &'static str {
        match self {
            Kind::Wifi => "Wi-Fi",
            Kind::Apps => "Apps",
            Kind::Kernel => "Kernel",
        }
    }

    fn from_name(name: &str) -> Option<Kind> {
        Kind::ALL.into_iter().find(|k| k.name() == name)
    }

    /// Where an installed package of this kind keeps its installer, its description and its state script on the
    /// radio; none for a kind that keeps nothing.
    pub fn kept_folder(self) -> Option<&'static str> {
        match self {
            Kind::Wifi => Some("/etc/ar6000"),
            Kind::Apps => Some("/etc/standaloneradioapps"),
            Kind::Kernel => None,
        }
    }
}

/// What the Toolkit does once an installer has ended well.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum After {
    /// The Toolkit restarts the radio.
    Restart,
    /// The card shows a Restart button.
    Button,
    Nothing,
}

/// One thing a package can install: its name in the list and the command that installs it.
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct Item {
    pub name: String,
    pub command: String,
}

#[derive(Clone, PartialEq, Eq, Debug)]
pub struct Install {
    /// One item with an empty name for a package that installs one thing; the named items otherwise.
    pub items: Vec<Item>,
    pub ask: String,
    pub ask_text: String,
    pub after: After,
}

/// A checkbox in the Remove question: the argument it adds, its label, the text shown while it is ticked.
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct RemoveOption {
    pub argument: String,
    pub label: String,
    pub text: String,
    /// The sentence the card shows once a Remove with the box ticked is done; empty when the package gives none.
    pub done: String,
}

#[derive(Clone, PartialEq, Eq, Debug)]
pub struct Remove {
    pub run: String,
    pub ask: String,
    pub ask_text: String,
    pub option: Option<RemoveOption>,
    /// The installer the package keeps on the radio; when it is there it is run and nothing is copied.
    pub kept: String,
    pub after: After,
}

/// A package's description, as package.ini gives it.
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct Description {
    pub kind: Kind,
    pub name: String,
    pub version: String,
    /// The oldest Toolkit that can install the package.
    pub toolkit: String,
    pub state: String,
    pub sums: String,
    pub slow: bool,
    /// The groups of files to send ("first", "payload", ...), each a list of paths or `folder/**`.
    pub send: BTreeMap<String, Vec<String>>,
    pub install: Install,
    pub remove: Option<Remove>,
    /// True when the description holds a section or a key this Toolkit does not know: the package is not valid and
    /// is never installed.
    pub unknown: bool,
}

/// The numbers in a version, for comparing: "2.2.1.380_hf" gives 2, 2, 1, 380.
pub fn version_numbers(version: &str) -> Vec<u64> {
    version.split(|c: char| !c.is_ascii_digit()).filter(|p| !p.is_empty()).filter_map(|p| p.parse().ok()).collect()
}

/// Whether version `a` is newer than version `b`.
pub fn newer(a: &str, b: &str) -> bool {
    version_numbers(a) > version_numbers(b)
}

fn parts(value: &str) -> Vec<String> {
    value.split('|').map(|p| p.trim().to_string()).collect()
}

fn after_of(value: &str) -> Option<After> {
    match value {
        "restart" => Some(After::Restart),
        "button" => Some(After::Button),
        "none" => Some(After::Nothing),
        _ => None,
    }
}

/// Reads a package.ini. None when it does not describe a package of a kind this Toolkit installs.
pub fn parse(text: &str) -> Option<Description> {
    let mut section = String::new();
    let mut unknown = false;
    let mut package: BTreeMap<String, String> = BTreeMap::new();
    let mut send: BTreeMap<String, Vec<String>> = BTreeMap::new();
    let (mut run, mut items, mut ask, mut ask_text, mut after) = (None, Vec::new(), String::new(), String::new(), None);
    let (mut r_run, mut r_ask, mut r_text, mut r_option, mut r_kept, mut r_after, mut has_remove) = (None, String::new(), String::new(), None, String::new(), None, false);
    for line in text.lines() {
        let line = line.trim();
        if line.is_empty() || line.starts_with(';') || line.starts_with('#') {
            continue;
        }
        if let Some(name) = line.strip_prefix('[').and_then(|l| l.strip_suffix(']')) {
            section = name.trim().to_string();
            match section.as_str() {
                "package" | "install" => {}
                "remove" => has_remove = true,
                s if s.starts_with("send ") && !s[5..].trim().is_empty() => {
                    send.entry(s[5..].trim().to_string()).or_default();
                }
                _ => unknown = true,
            }
            continue;
        }
        let Some((key, value)) = line.split_once('=').map(|(k, v)| (k.trim(), v.trim())) else {
            unknown = true;
            continue;
        };
        match (section.as_str(), key) {
            ("package", "kind" | "name" | "version" | "toolkit" | "state" | "sums" | "slow") => {
                package.insert(key.to_string(), value.to_string());
            }
            (s, "files") if s.starts_with("send ") => {
                send.entry(s[5..].trim().to_string()).or_default().extend(value.split_whitespace().map(|p| p.to_string()));
            }
            ("install", "run") => run = Some(value.to_string()),
            ("install", "item") => match parts(value).as_slice() {
                [name, command] if !name.is_empty() && !command.is_empty() => items.push(Item { name: name.clone(), command: command.clone() }),
                _ => unknown = true,
            },
            ("install", "ask") => ask = value.to_string(),
            ("install", "ask_text") => ask_text = value.to_string(),
            ("install", "after") => after = after_of(value).or_else(|| { unknown = true; None }),
            ("remove", "run") => r_run = Some(value.to_string()),
            ("remove", "ask") => r_ask = value.to_string(),
            ("remove", "ask_text") => r_text = value.to_string(),
            ("remove", "kept") => r_kept = value.to_string(),
            ("remove", "after") => r_after = after_of(value).or_else(|| { unknown = true; None }),
            ("remove", "option") => match parts(value).as_slice() {
                [argument, label, text] if !argument.is_empty() && !label.is_empty() => r_option = Some(RemoveOption { argument: argument.clone(), label: label.clone(), text: text.clone(), done: String::new() }),
                [argument, label, text, done] if !argument.is_empty() && !label.is_empty() => r_option = Some(RemoveOption { argument: argument.clone(), label: label.clone(), text: text.clone(), done: done.clone() }),
                _ => unknown = true,
            },
            _ => unknown = true,
        }
    }
    let get = |k: &str| package.get(k).cloned().unwrap_or_default();
    let kind = Kind::from_name(&get("kind"))?;
    let (name, version, toolkit) = (get("name"), get("version"), get("toolkit"));
    if name.is_empty() || version_numbers(&version).is_empty() || version_numbers(&toolkit).is_empty() {
        return None;
    }
    if let Some(run) = run {
        if !items.is_empty() {
            unknown = true;
        }
        items.insert(0, Item { name: String::new(), command: run });
    }
    // what a valid package must have: something to install, a state script, the sums, the first files
    if items.is_empty() || get("state").is_empty() || get("sums").is_empty() || send.get("first").is_none_or(|f| f.is_empty()) {
        unknown = true;
    }
    let remove = match (has_remove, r_run) {
        (true, Some(run)) => Some(Remove { run, ask: r_ask, ask_text: r_text, option: r_option, kept: r_kept, after: r_after.unwrap_or(After::Restart) }),
        (true, None) => {
            unknown = true;
            None
        }
        _ => None,
    };
    Some(Description {
        kind,
        name,
        version,
        toolkit,
        state: get("state"),
        sums: get("sums"),
        slow: get("slow") == "yes",
        send,
        install: Install { items, ask, ask_text, after: after.unwrap_or(After::Restart) },
        remove,
        unknown,
    })
}

/// One package found in the folder.
#[derive(Clone, Debug)]
pub struct Listed {
    pub path: PathBuf,
    pub description: Description,
    /// The package names a newer Toolkit than this one: it is shown and cannot be selected.
    pub needs_toolkit: bool,
    /// The state script, for reading a radio.
    pub state_script: Vec<u8>,
}

impl Listed {
    /// The lines this package gives the "Select package" list: one per item, its name and command.
    pub fn lines(&self) -> Vec<(String, String)> {
        let d = &self.description;
        d.install.items.iter().map(|i| (if i.name.is_empty() { format!("{} {}", d.name, d.version) } else { i.name.clone() }, i.command.clone())).collect()
    }
}

/// The zip's one top folder and its description; none when the file is not a package.
fn describe(data: &[u8]) -> Option<(String, Description, Vec<u8>)> {
    let list = members(data)?;
    let top = list.iter().find_map(|m| m.name.strip_suffix("/package.ini").filter(|t| !t.contains('/')).map(|t| t.to_string()))?;
    let get = |rel: &str| list.iter().find(|m| m.name == format!("{top}/{rel}")).and_then(|m| content(data, m));
    let description = parse(&String::from_utf8_lossy(&get("package.ini")?))?;
    let script = get(&description.state).unwrap_or_default();
    Some((top, description, script))
}

/// The packages in `folder` (its zips that hold a description of a kind this Toolkit installs), newest first within
/// each kind. `toolkit` is this program's version.
pub fn list_folder(folder: &Path, toolkit: &str) -> Vec<Listed> {
    let mut found = Vec::new();
    let Ok(entries) = std::fs::read_dir(folder) else { return found };
    for path in entries.flatten().map(|e| e.path()) {
        if !path.extension().is_some_and(|e| e.eq_ignore_ascii_case("zip")) {
            continue;
        }
        let Ok(data) = std::fs::read(&path) else { continue };
        if let Some((_, mut description, state_script)) = describe(&data) {
            if state_script.is_empty() {
                description.unknown = true;
            }
            let needs_toolkit = newer(&description.toolkit, toolkit);
            found.push(Listed { path, description, needs_toolkit, state_script });
        }
    }
    found.sort_by(|a, b| a.description.kind.cmp(&b.description.kind).then(version_numbers(&b.description.version).cmp(&version_numbers(&a.description.version))));
    found
}

/// One file of an opened package: its path below the package's top folder, its md5, its bytes.
#[derive(Clone, Debug)]
pub struct File {
    pub path: String,
    pub md5: String,
    pub bytes: Vec<u8>,
}

/// A package opened for an install: its description and every file its `[send ...]` sections name, each checked
/// against the package's own sums.
#[derive(Clone, Debug)]
pub struct Opened {
    pub description: Description,
    pub groups: BTreeMap<String, Vec<File>>,
}

fn md5_of(bytes: &[u8]) -> String {
    format!("{:x}", md5::compute(bytes))
}

/// Opens the package at `path`. The error is a whole plain sentence.
pub fn open(path: &Path) -> Result<Opened, String> {
    let data = std::fs::read(path).map_err(|_| "The file could not be read.".to_string())?;
    open_bytes(&data)
}

pub fn open_bytes(data: &[u8]) -> Result<Opened, String> {
    const DAMAGED: &str = "This file is damaged. Download it again.";
    let (top, description, _) = describe(data).ok_or(DAMAGED)?;
    let list = members(data).ok_or(DAMAGED)?;
    let below = |name: &str| name.strip_prefix(&format!("{top}/")).map(|r| r.to_string());
    let get = |rel: &str| list.iter().find(|m| m.name == format!("{top}/{rel}")).and_then(|m| content(data, m));
    let sums: BTreeMap<String, String> = String::from_utf8_lossy(&get(&description.sums).ok_or(DAMAGED)?)
        .lines()
        .filter_map(|l| l.split_once(char::is_whitespace).map(|(m, p)| (p.trim().trim_start_matches('*').trim_start_matches("./").to_string(), m.to_lowercase())))
        .collect();
    let mut groups = BTreeMap::new();
    for (group, patterns) in &description.send {
        let mut files: Vec<File> = Vec::new();
        for pattern in patterns {
            let names: Vec<String> = match pattern.strip_suffix("/**") {
                Some(folder) => list.iter().filter(|m| !m.name.ends_with('/')).filter_map(|m| below(&m.name)).filter(|r| r.starts_with(&format!("{folder}/"))).collect(),
                None => vec![pattern.clone()],
            };
            if names.is_empty() {
                return Err(DAMAGED.to_string());
            }
            for rel in names {
                if rel.split('/').any(|p| p == ".." || p.is_empty()) || files.iter().any(|f| f.path == rel) {
                    continue;
                }
                let bytes = get(&rel).ok_or(DAMAGED)?;
                let md5 = md5_of(&bytes);
                if sums.get(&rel) != Some(&md5) {
                    return Err(DAMAGED.to_string());
                }
                files.push(File { path: rel, md5, bytes });
            }
        }
        groups.insert(group.clone(), files);
    }
    Ok(Opened { description, groups })
}

/// What a package's state script printed about a radio.
#[derive(Clone, PartialEq, Eq, Debug, Default)]
pub struct State {
    pub fits: bool,
    /// Why the package is not for this radio: a plain sentence of the package's own.
    pub why: String,
    /// The installed version; empty when the package is not on the radio.
    pub installed: String,
    /// A sentence of the package's own that replaces the card's.
    pub status: String,
    /// The item the radio has, by its name.
    pub current: String,
    /// The item that is on the radio and is used after a restart.
    pub restart: String,
    /// Remove is offered though nothing is installed.
    pub removable: bool,
    /// What the installer needs agreed first: the argument, the question, its text.
    pub confirm_install: Option<(String, String, String)>,
    /// An argument the install command gets without a question (the user has chosen what to install already).
    pub add_install: String,
    /// The package holds a newer build of what the radio has, where a version number cannot say so (the kernel
    /// package, for a radio that runs an earlier build of the Modified kernel).
    pub update: bool,
}

/// Reads the `key=value` lines of a state script.
pub fn parse_state(text: &str) -> State {
    let mut s = State::default();
    for (key, value) in text.lines().filter_map(|l| l.split_once('=')).map(|(k, v)| (k.trim(), v.trim())) {
        match key {
            "fits" => s.fits = value == "yes",
            "why" => s.why = value.to_string(),
            "installed" => s.installed = value.to_string(),
            "status" => s.status = value.to_string(),
            "current" => s.current = value.to_string(),
            "restart" => s.restart = value.to_string(),
            "removable" => s.removable = value == "yes",
            "add.install" => s.add_install = value.to_string(),
            "update" => s.update = value == "yes",
            "confirm.install" => {
                if let [argument, ask, text] = parts(value).as_slice() {
                    s.confirm_install = Some((argument.clone(), ask.clone(), text.clone()));
                }
            }
            _ => {}
        }
    }
    s
}

#[cfg(test)]
mod tests {
    use super::*;

    const APPS: &str = "; a comment\n[package]\nkind = Apps\nname = Standalone Radio Apps\nversion = 0.1.12\ntoolkit = 0.1.45\nstate = state.sh\nsums = MD5SUMS\n\n[send first]\nfiles = install.sh VERSION\n\n[send payload]\nfiles = payload/**\n\n[install]\nrun = sh install.sh\nafter = restart\n\n[remove]\nask = Remove Standalone Radio Apps?\nask_text = Deletes the apps.\noption = --keep-volume | Keep my apps and stations on the radio | The radio restarts.\nrun = sh install.sh --uninstall {option}\nkept = /etc/standaloneradioapps/install.sh\nafter = restart\n";

    #[test]
    fn a_description_is_read() {
        let d = parse(APPS).unwrap();
        assert_eq!((d.kind, d.name.as_str(), d.version.as_str(), d.toolkit.as_str()), (Kind::Apps, "Standalone Radio Apps", "0.1.12", "0.1.45"));
        assert!(!d.unknown && !d.slow);
        assert_eq!(d.send["first"], ["install.sh", "VERSION"]);
        assert_eq!(d.send["payload"], ["payload/**"]);
        assert_eq!(d.install.items, [Item { name: String::new(), command: "sh install.sh".into() }]);
        let r = d.remove.unwrap();
        assert_eq!(r.option.as_ref().unwrap().argument, "--keep-volume");
        assert_eq!(r.option.unwrap().done, "");
        let with_done = parse(&APPS.replace("| The radio restarts.\n", "| The radio restarts. | Removed. Kept for later.\n")).unwrap();
        assert!(!with_done.unknown);
        assert_eq!(with_done.remove.unwrap().option.unwrap().done, "Removed. Kept for later.");
        assert_eq!(r.kept, "/etc/standaloneradioapps/install.sh");
    }

    #[test]
    fn a_kernel_package_has_items() {
        let d = parse("[package]\nkind = Kernel\nname = Kernels\nversion = 0.1.5\ntoolkit = 0.1.45\nstate = state.sh\nsums = MD5SUMS\nslow = yes\n[send first]\nfiles = VERSION install.sh Image Image.original\n[install]\nitem = Modified kernel 0.1.5 (2.6.26.8-rt16 hf) | sh install.sh\nitem = Community 9.0.2 kernel (Original) | sh install.sh --original\nask = Install the {item}?\nask_text = The radio will restart.\nafter = button\n").unwrap();
        assert!(!d.unknown && d.slow && d.remove.is_none());
        assert_eq!(d.install.items.len(), 2);
        assert_eq!(d.install.items[1].command, "sh install.sh --original");
        assert_eq!(d.install.after, After::Button);
    }

    #[test]
    fn what_this_toolkit_does_not_know_makes_a_package_not_valid() {
        // a key, a section, a value of `after`, a line that is no key: each is known-wrong
        for extra in ["[package]\nicon = a.png\n", "[verify]\nrun = x\n", "[install]\nafter = later\n", "[package]\nhello\n"] {
            assert!(parse(&format!("{APPS}{extra}")).unwrap().unknown, "{extra}");
        }
        // and the known-correct one is valid
        assert!(!parse(APPS).unwrap().unknown);
    }

    #[test]
    fn a_kind_this_toolkit_does_not_install_is_not_a_package() {
        assert!(parse(&APPS.replace("kind = Apps", "kind = Spotify")).is_none());
        assert!(parse(&APPS.replace("version = 0.1.12", "version = new")).is_none());
        assert!(parse("hello").is_none());
    }

    #[test]
    fn versions_compare_by_their_numbers() {
        assert!(newer("0.1.12", "0.1.9"));
        assert!(newer("2.2.1.381_hf", "2.2.1.380_hf"));
        assert!(!newer("0.1.12", "0.1.12"));
        assert!(newer("0.2", "0.1.60"));
        assert!(!newer("0.1.45", "0.1.45"));
    }

    /// A package zip the project builds, by its path below the build output folder.
    fn built(rel: &str) -> PathBuf {
        Path::new(env!("CARGO_MANIFEST_DIR")).join("../../../_build").join(rel)
    }

    const APPS_ZIP: &str = "standaloneradioapps/0.1.12/release/standaloneradioapps-0.1.12.zip";
    const KERNEL_ZIP: &str = "packages/kernel-0.1.5.zip";
    const WIFI_ZIP: &str = "packages/wifi-2.2.1.381_hf.zip";

    /// The three packages as the project builds them (build them first), read by this reader. Run with
    /// `cargo test -p radiolink built_packages -- --ignored`.
    #[test]
    #[ignore]
    fn built_packages_open_and_are_valid() {
        let apps = open(&built(APPS_ZIP)).expect("the apps package");
        let d = &apps.description;
        assert_eq!((d.kind, d.version.as_str(), d.unknown, d.slow), (Kind::Apps, "0.1.12", false, false));
        assert_eq!(apps.groups["first"].iter().map(|f| f.path.as_str()).collect::<Vec<_>>(), ["install.sh", "VERSION", "package.ini", "state.sh", "payload/mnt/sbdata/applets/StandaloneBase/sbdata-empty.ubifs"]);
        assert!(apps.groups["payload"].len() > 100 && apps.groups["payload"].iter().all(|f| f.path.starts_with("payload/")));
        let r = d.remove.as_ref().expect("the apps package has a Remove");
        assert_eq!((r.kept.as_str(), r.option.as_ref().unwrap().argument.as_str()), ("/etc/standaloneradioapps/install.sh", "--keep-volume"));
        println!("apps {}: first {} files, payload {} files", d.version, apps.groups["first"].len(), apps.groups["payload"].len());

        let kernel = open(&built(KERNEL_ZIP)).expect("the kernel package");
        let d = &kernel.description;
        assert_eq!((d.kind, d.version.as_str(), d.unknown, d.slow, d.remove.is_none()), (Kind::Kernel, "0.1.5", false, true, true));
        assert_eq!(d.install.items.iter().map(|i| i.name.as_str()).collect::<Vec<_>>(), ["Modified kernel 0.1.5 (2.6.26.8-rt16 hf)", "Community 9.0.2 kernel (Original)"]);
        // the radio restarts by itself after a kernel install
        assert_eq!(d.install.after, After::Restart);
        assert_eq!(kernel.groups["first"].len(), 4);

        let wifi = open(&built(WIFI_ZIP)).expect("the Wi-Fi package");
        let d = &wifi.description;
        assert_eq!((d.kind, d.version.as_str(), d.unknown, d.slow), (Kind::Wifi, "2.2.1.381_hf", false, false));
        assert!(wifi.groups["first"].iter().any(|f| f.path == "install/etc/ar6000/athwlan.bin") && wifi.groups["first"].iter().any(|f| f.path == "state.sh"));
        assert_eq!(d.remove.as_ref().unwrap().kept, "/etc/ar6000/install.sh");
        println!("wifi {}: first {} files", d.version, wifi.groups["first"].len());
    }

    /// The folder's list: the three kinds in order, each package valid for the Toolkit version given and marked as needing a
    /// newer Toolkit by an older version; a zip that is no package and a cut-off zip are not listed; a package with one byte
    /// changed in a file it sends does not open.
    #[test]
    #[ignore]
    fn a_folder_of_built_packages_is_listed() {
        let folder = std::env::temp_dir().join(format!("uesr_list_{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&folder);
        std::fs::create_dir_all(&folder).unwrap();
        for z in [APPS_ZIP, KERNEL_ZIP, WIFI_ZIP] {
            std::fs::copy(built(z), folder.join(Path::new(z).file_name().unwrap())).expect(z);
        }
        let apps = std::fs::read(built(APPS_ZIP)).unwrap();
        std::fs::write(folder.join("cut_off.zip"), &apps[..apps.len() / 2]).unwrap();
        std::fs::write(folder.join("notes.zip"), b"not a zip at all").unwrap();
        let list = list_folder(&folder, "0.1.45");
        assert_eq!(list.iter().map(|l| l.description.kind).collect::<Vec<_>>(), [Kind::Wifi, Kind::Apps, Kind::Kernel]);
        assert!(list.iter().all(|l| !l.needs_toolkit && !l.description.unknown && !l.state_script.is_empty()));
        assert!(list_folder(&folder, "0.1.44").iter().all(|l| l.needs_toolkit));
        assert_eq!(list[2].lines().len(), 2);
        assert_eq!(list[1].lines()[0].0, "Standalone Radio Apps 0.1.12");
        // known-wrong: one byte of a stored member changed
        let mut bad = apps.clone();
        let at = bad.len() / 3;
        bad[at] ^= 0x55;
        assert!(open_bytes(&bad).is_err(), "a damaged package opened");
        assert!(open_bytes(&apps).is_ok());
        let _ = std::fs::remove_dir_all(&folder);
    }

    #[test]
    fn a_state_is_read() {
        let s = parse_state("fits=yes\ninstalled=0.1.11\nconfirm.install=--accept-bad-blocks | Install on this flash? | It has 1 bad block.\nsomething=else\n");
        assert!(s.fits && !s.removable && s.add_install.is_empty() && !s.update);
        assert!(parse_state("fits=yes\ncurrent=Modified kernel (2.6.26.8-rt16 hf)\nupdate=yes\n").update);
        assert_eq!(parse_state("fits=yes\nadd.install=--accept-unknown\n").add_install, "--accept-unknown");
        assert_eq!(s.installed, "0.1.11");
        assert_eq!(s.confirm_install.unwrap().0, "--accept-bad-blocks");
        let s = parse_state("fits=no\nwhy=This device is not a UE Smart Radio or Squeezebox Radio.\n");
        assert!(!s.fits && s.installed.is_empty());
        assert_eq!(s.why, "This device is not a UE Smart Radio or Squeezebox Radio.");
    }
}
