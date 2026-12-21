// lib.rs - radiolink: logs in to a radio over SSH (user root, a password) and reads what it is with one read-only shell command: model, hardware revision, firmware, kernel, name, the Wi-Fi package's state, the applets installed, free space. The module wifi copies the Wi-Fi package to the radio's RAM disk and runs the package's own installer there. The password is used for the login and kept nowhere here.
pub mod apps;
pub mod restore;
pub mod tar;
pub mod backup;
pub mod engine;
pub mod firmware;
pub mod kernel;
pub mod offer;
pub mod package;
pub mod wifi;

use russh::client;
use russh::keys::PublicKeyOrCertificate;
use russh::ChannelMsg;
use std::collections::BTreeMap;
use std::net::Ipv4Addr;
use std::sync::Arc;
use std::time::Duration;

/// The password the radio's firmware ships with (public: it is in the firmware's own documentation).
pub const DEFAULT_PASSWORD: &str = "1234";

/// One read-only command; every line it prints is "key=value".
const IDENTIFY: &str = concat!(
    "echo \"model=`grep -i '^Hardware' /proc/cpuinfo | cut -d: -f2-`\"; ",
    "echo \"revision=`grep -i '^Revision' /proc/cpuinfo | cut -d: -f2-`\"; ",
    "echo \"firmware=`head -n 1 /etc/squeezeos.version 2>/dev/null`\"; ",
    "echo \"kernel=`uname -r`\"; ",
    "echo \"kernel_build=`uname -v`\"; ",
    "echo \"name=`hostname`\"; ",
    "echo \"hardware_address=`cat /sys/class/net/eth1/address 2>/dev/null`\"; ",
    // from 2.2.1.378_hf the package is in /etc/ar6000; versions before it kept it in /lib/atheros/custom
    "echo \"wifi_package=`{ head -n 1 /etc/ar6000/VERSION || head -n 1 /lib/atheros/custom/VERSION; } 2>/dev/null`\"; ",
    "echo \"wifi_package_on=`[ -e /etc/ar6000.custom ] && echo yes || echo no`\"; ",
    "echo \"wifi_running=`cat /tmp/fw_in_use 2>/dev/null`\"; ",
    "echo \"wifi_gate=`head -n 1 /tmp/ar6000.gate 2>/dev/null`\"; ",
    "echo \"wifi_guard=`head -n 1 /tmp/ar6000.guard 2>/dev/null`\"; ",
    "echo \"wifi_set=`cut -d' ' -f1 /tmp/ar6000.set 2>/dev/null`\"; ",
    "echo \"wifi_starts=`cat /etc/ar6000.boots 2>/dev/null`\"; ",
    "echo \"wifi_stock_forced=`[ -e /etc/ar6000.stock ] && echo yes || echo no`\"; ",
    "echo \"boot_id=`cat /proc/sys/kernel/random/boot_id 2>/dev/null`\"; ",
    // Standalone Radio Apps: its version line, its switch, the originals an earlier Remove kept, a Remove half done,
    // and whether its applets are laid over the firmware's at this start
    "echo \"apps_package=`head -n 1 /etc/standaloneradioapps/VERSION 2>/dev/null`\"; ",
    "echo \"apps_on=`[ -e /etc/standaloneradioapps/on ] && echo yes || echo no`\"; ",
    "echo \"apps_kept=`[ -d /etc/standaloneradioapps/own ] && echo yes || echo no`\"; ",
    "echo \"apps_remove_pending=`[ -e /etc/standaloneradioapps/remove-volume ] && echo yes || echo no`\"; ",
    "echo \"apps_laid=`grep -q ' /usr/share/jive/applets ' /proc/mounts && echo yes || echo no`\"; ",
    // the package line of the applets in use now (the installer writes it into each applet tree it makes; a
    // new tree is used only from the next start, so until then this is the older line)
    "echo \"apps_running=`head -n 1 /usr/share/jive/applets/.package 2>/dev/null`\"; ",
    // the flash (read only): the bad blocks the radio's flash layer (UBI) has set aside, and the spare blocks it
    // keeps for blocks that go bad later
    "echo \"flash_bad=`cat /sys/class/ubi/ubi0/bad_peb_count 2>/dev/null`\"; ",
    "echo \"flash_spare=`cat /sys/class/ubi/ubi0/reserved_for_bad 2>/dev/null`\"; ",
    // the kernel package: whether an earlier kernel is kept beside the radio's (the volume
    // kernel_prev: the package's installer has run), and only then what the kernel volume holds, as the md5 of its
    // first bytes at the sizes of the two kernels this program carries (a test holds them equal to the package's).
    // The volume is read through a device node made in the RAM disk and removed.
    // The volume itself is read in a step of its own (`kernel::volume_script`). Read here, twice over, it
    // took 24 s on a radio that was playing, past this script's 20 s.
    "KO=; for d in /sys/class/ubi/ubi0_*; do n=`cat $d/name 2>/dev/null`; [ \"$n\" = kernel_prev ] && KO=yes; done; ",
    "echo \"kernel_kept=$KO\"; ",
    "echo \"applets=`ls /usr/share/jive/applets 2>/dev/null | tr '\\n' ' '`\"; ",
    "echo \"free_storage_kb=`df -k /mnt/storage 2>/dev/null | tail -n 1 | awk '{print $4}'`\"; ",
    "echo \"free_applets_kb=`df -k /usr/share/jive/applets 2>/dev/null | tail -n 1 | awk '{print $4}'`\"; ",
    "echo \"firmware_file=`ls /media/toolkit/ 2>/dev/null | grep '\\.bin$' | head -n 1`\"; ",
    "echo \"network=`wpa_cli -i eth1 status 2>/dev/null | grep '^ssid=' | cut -d= -f2-`\"; ",
    "echo \"signal_dbm=`iwconfig eth1 2>/dev/null | grep -o 'Signal level[:=]-[0-9]*' | grep -o -e '-[0-9]*'`\""
);

/// The applets this project's streaming apps install, by folder name and the name shown.
pub const STREAMING_APPS: [(&str, &str); 9] = [
    ("StandaloneBase", "Standalone Base"),
    ("StandaloneRadio", "Standalone Radio"),
    ("AirPlay", "AirPlay"),
    ("SiriusXM", "SiriusXM"),
    ("Pandora", "Pandora"),
    ("LiveOne", "LiveOne"),
    ("IHeartRadio", "iHeartRadio"),
    ("SoundCloud", "SoundCloud"),
    ("Bandcamp", "Bandcamp"),
];

#[derive(Clone, Debug, Default)]
pub struct Identity {
    pub model: String,
    pub hardware_revision: Option<u32>,
    pub firmware: String,
    pub kernel: String,
    pub kernel_build: String,
    pub name: String,
    pub hardware_address: String,
    /// The first line of the Wi-Fi package's version file; empty when the package is not installed.
    pub wifi_package: String,
    pub wifi_package_on: bool,
    pub wifi_running: String,
    /// Why the package's load script left the last Wi-Fi start to the radio's own (the package's gate, from the
    /// radio itself: kernel, hardware, firmware, its scripts); empty when it did not.
    pub wifi_gate: String,
    /// What the package's guard found at this boot: "in place", "returns at the next restart ...", "waiting: ...";
    /// empty when the package is off or older than 2.2.1.378_hf.
    pub wifi_guard: String,
    /// Which driver and firmware set the last Wi-Fi start loaded: "custom", "stock", or empty (no package).
    pub wifi_set: String,
    /// The package's start counter; empty when there is none (cleared).
    pub wifi_starts: String,
    /// The user keeps the radio on its stock set by hand (/etc/ar6000.stock).
    pub wifi_stock_forced: bool,
    /// Changes at every boot of the radio.
    pub boot_id: String,
    /// The first line of Standalone Radio Apps' version file; empty when it is not installed.
    pub apps_package: String,
    pub apps_on: bool,
    /// The originals an earlier Remove ("Keep my apps and stations") left in /etc/standaloneradioapps/own.
    pub apps_kept: bool,
    /// A full Remove waits for a restart to take the apps volume away.
    pub apps_remove_pending: bool,
    /// The apps' applet folder is laid over the firmware's at this start.
    pub apps_laid: bool,
    /// The package line of the applets the radio is using now; empty when the tree has none.
    pub apps_running: String,
    /// Bad blocks of the flash, set aside by UBI (none when it could not be read).
    pub flash_bad: Option<u32>,
    /// Spare blocks UBI keeps for blocks that go bad later.
    pub flash_spare: Option<u32>,
    /// An earlier kernel is kept beside the radio's (the volume kernel_prev exists).
    pub kernel_kept: bool,
    /// What the kernel volume holds: the md5 of its first bytes at the size of the Modified kernel, and the md5 of
    /// the bytes from there to the size of the Original one (one pass over the volume); read only when
    /// `kernel_kept`.
    pub kernel_md5: String,
    pub kernel_md5_tail: String,
    /// The kernel volume is still to be read: the first reading is in, the two md5s are not.
    pub kernel_unread: bool,
    pub streaming_apps: Vec<String>,
    pub free_storage_kb: Option<u64>,
    pub free_applets_kb: Option<u64>,
    /// A firmware file the Toolkit put on the radio for the radio's own Software Update menu; empty when there is none.
    pub firmware_file: String,
    /// The name of the Wi-Fi network the radio is on; empty when it is not on Wi-Fi.
    pub network: String,
    /// The Wi-Fi signal the radio reports, in dBm (nearer to 0 is stronger).
    pub signal_dbm: Option<i32>,
    /// What each kind of package's own state script said about this radio; a kind is missing when no
    /// script of it could be run (none in the packages folder, none kept on the radio).
    pub states: BTreeMap<package::Kind, package::State>,
    /// The state scripts that read a lot are still to be run: the first reading is in, theirs is not.
    pub states_unread: bool,
    /// The description an installed package keeps on the radio beside its installer, by kind: what a Remove
    /// needs when the packages folder holds no package of that kind.
    pub kept: BTreeMap<package::Kind, package::Description>,
}

/// The state scripts of the packages in the folder, one per kind (the newest valid package's), with whether each
/// reads a lot. The window sets them each time it lists the folder; every reading of a radio runs them.
static STATE_SCRIPTS: std::sync::RwLock<Vec<(package::Kind, Vec<u8>, bool)>> = std::sync::RwLock::new(Vec::new());

pub fn set_state_scripts(scripts: Vec<(package::Kind, Vec<u8>, bool)>) {
    *STATE_SCRIPTS.write().unwrap() = scripts;
}

/// Runs the state scripts on the radio, read only: for each kind the folder's script (sent on standard input), or
/// with none in the folder the one an installed package keeps on the radio. `slow` picks the scripts that read a
/// lot, or the others.
async fn read_states(session: &Session, id: &mut Identity, slow: bool) {
    let scripts = STATE_SCRIPTS.read().unwrap().clone();
    for kind in package::Kind::ALL {
        let folder = scripts.iter().find(|(k, _, _)| *k == kind);
        if folder.map(|s| s.2).unwrap_or(false) != slow {
            continue;
        }
        let out = match (folder, kind.kept_folder()) {
            (Some((_, script, _)), _) => exec(session, "sh", Some(script), if slow { 60 } else { 20 }, &|_| false).await.ok(),
            (None, Some(kept)) => exec(session, &format!("[ -f {kept}/state.sh ] && sh {kept}/state.sh"), None, 20, &|_| false).await.ok(),
            (None, None) => None,
        };
        let text = out.map(|(_, o)| String::from_utf8_lossy(&o).to_string()).unwrap_or_default();
        if text.lines().any(|l| l.starts_with("fits=")) {
            id.states.insert(kind, package::parse_state(&text));
        }
    }
    if !slow {
        for kind in package::Kind::ALL {
            let Some(folder) = kind.kept_folder() else { continue };
            if let Ok((_, out)) = exec(session, &format!("cat {folder}/package.ini 2>/dev/null"), None, 20, &|_| false).await {
                if let Some(d) = package::parse(&String::from_utf8_lossy(&out)).filter(|d| d.kind == kind) {
                    id.kept.insert(kind, d);
                }
            }
        }
        // a package installed before packages described themselves keeps no state script: with none in the folder
        // either, its version file still says what is there
        for (kind, installed) in [(package::Kind::Wifi, wifi::short_version(&id.wifi_package)), (package::Kind::Apps, apps::short_version(&id.apps_package))] {
            if !id.states.contains_key(&kind) && !installed.is_empty() {
                id.states.insert(kind, package::State { fits: true, installed, ..Default::default() });
            }
        }
    }
}

impl Identity {
    /// A radio as the `key=value` lines of a reading give it (public for the window's test hook, which shows a radio
    /// from a file).
    pub fn from_lines(text: &str) -> Identity {
        let map: BTreeMap<&str, &str> = text.lines().filter_map(|l| l.split_once('=')).map(|(k, v)| (k.trim(), v.trim())).collect();
        let get = |k: &str| map.get(k).copied().unwrap_or("").to_string();
        let applets = get("applets");
        Identity {
            model: get("model"),
            hardware_revision: u32::from_str_radix(get("revision").trim_start_matches("0x"), 16).ok(),
            firmware: get("firmware"),
            kernel: get("kernel"),
            kernel_build: get("kernel_build"),
            name: get("name"),
            hardware_address: get("hardware_address").to_uppercase(),
            wifi_package: get("wifi_package"),
            wifi_package_on: get("wifi_package_on") == "yes",
            wifi_running: get("wifi_running"),
            wifi_gate: get("wifi_gate"),
            wifi_guard: get("wifi_guard"),
            wifi_set: get("wifi_set"),
            wifi_starts: get("wifi_starts"),
            wifi_stock_forced: get("wifi_stock_forced") == "yes",
            boot_id: get("boot_id"),
            apps_package: get("apps_package"),
            apps_on: get("apps_on") == "yes",
            apps_kept: get("apps_kept") == "yes",
            apps_remove_pending: get("apps_remove_pending") == "yes",
            apps_laid: get("apps_laid") == "yes",
            apps_running: get("apps_running"),
            flash_bad: get("flash_bad").parse().ok(),
            flash_spare: get("flash_spare").parse().ok(),
            kernel_kept: get("kernel_kept") == "yes",
            kernel_md5: get("kernel_md5"),
            kernel_md5_tail: get("kernel_md5_tail"),
            kernel_unread: false,
            streaming_apps: STREAMING_APPS.iter().filter(|(dir, _)| applets.split_whitespace().any(|a| a == *dir)).map(|(_, n)| n.to_string()).collect(),
            free_storage_kb: get("free_storage_kb").parse().ok(),
            free_applets_kb: get("free_applets_kb").parse().ok(),
            firmware_file: get("firmware_file"),
            network: get("network"),
            signal_dbm: get("signal_dbm").parse().ok(),
            states: BTreeMap::new(),
            states_unread: false,
            kept: BTreeMap::new(),
        }
    }

    /// The Wi-Fi signal in a word; empty when the radio gave none.
    pub fn signal_word(&self) -> &'static str {
        match self.signal_dbm {
            Some(d) if d >= -60 => "Good",
            Some(d) if d >= -72 => "Fair",
            Some(_) => "Weak",
            None => "",
        }
    }

    /// The flash in a few plain words (read only), and whether it needs a warning: bad blocks with no spare left.
    /// Empty when the radio gave no figures.
    pub fn flash_words(&self) -> (String, bool) {
        let plural = |n: u32, one: &str, many: &str| if n == 1 { format!("1 {one}") } else { format!("{n} {many}") };
        match (self.flash_bad, self.flash_spare) {
            (Some(0), _) => ("No bad blocks".to_string(), false),
            // the wording is "x bad blocks, xx spares remaining", with no "set aside"
            (Some(b), Some(0)) => (format!("{}, no spares remaining", plural(b, "bad block", "bad blocks")), true),
            (Some(b), Some(s)) => (format!("{}, {} remaining", plural(b, "bad block", "bad blocks"), plural(s, "spare", "spares")), false),
            (Some(b), None) => (plural(b, "bad block", "bad blocks"), false),
            _ => (String::new(), false),
        }
    }

}

#[derive(Debug)]
pub enum LinkError {
    /// Nothing answered on the SSH port: Remote Login is off, or the address is wrong.
    NoAnswer(String),
    /// The radio refused the password.
    WrongPassword,
    /// The caller asked for the command to be stopped (see `exec`). The connection is still good.
    Stopped,
    Other(String),
}

impl std::fmt::Display for LinkError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            LinkError::NoAnswer(e) => write!(f, "the radio did not answer on its Remote Login port ({})", e),
            LinkError::WrongPassword => write!(f, "the radio did not accept the password"),
            LinkError::Stopped => write!(f, "stopped"),
            LinkError::Other(e) => write!(f, "{}", e),
        }
    }
}

struct Accept;

impl client::Handler for Accept {
    type Error = russh::Error;

    // The radio's host key is taken as it comes: the radio is found on the user's own network by its hardware address,
    // and a radio's key changes with every firmware reload. A later build may remember and compare it.
    async fn check_server_key(&mut self, _key: &PublicKeyOrCertificate) -> Result<bool, Self::Error> {
        Ok(true)
    }
}

type Session = client::Handle<Accept>;

/// The methods offered at login: russh's modern ones first, so a radio that has them (Community Firmware's
/// dropbear 2025) uses them as before, then the old ones the last Logitech firmware's dropbear 0.49 has
/// (its only key exchange is diffie-hellman-group1-sha1). The Toolkit talks only to radios on
/// the user's own network.
fn preferred() -> russh::Preferred {
    use russh::{cipher, kex, mac};
    let base = russh::Preferred::default();
    let mut kexes: Vec<kex::Name> = base.kex.to_vec();
    // the extension names stay last; the old exchanges go before them
    let at = kexes.iter().position(|k| k.as_ref().starts_with("ext-info") || k.as_ref().starts_with("kex-strict")).unwrap_or(kexes.len());
    kexes.splice(at..at, [kex::DH_G14_SHA1, kex::DH_G1_SHA1]);
    let mut ciphers: Vec<cipher::Name> = base.cipher.to_vec();
    ciphers.extend([cipher::AES_128_CBC, cipher::AES_256_CBC, cipher::TRIPLE_DES_CBC]);
    let mut macs: Vec<mac::Name> = base.mac.to_vec();
    macs.push(mac::HMAC_SHA1);
    let mut keys = base.key.to_vec();
    keys.push(russh::keys::Algorithm::Dsa);
    russh::Preferred { kex: kexes.into(), cipher: ciphers.into(), mac: macs.into(), key: keys.into(), ..base }
}

async fn login(address: Ipv4Addr, password: &str) -> Result<Session, LinkError> {
    let config = Arc::new(client::Config { inactivity_timeout: Some(Duration::from_secs(20)), preferred: preferred(), ..Default::default() });
    let connect = client::connect(config, (address, 22), Accept);
    // 30 s: the last Logitech firmware's dropbear 0.49 waits about 9 s before its first line,
    // then the old key exchange is slow on the radio's processor
    let mut session = match tokio::time::timeout(Duration::from_secs(30), connect).await {
        Err(_) => return Err(LinkError::NoAnswer("no answer in 30 seconds".to_string())),
        Ok(Err(e)) => return Err(LinkError::NoAnswer(e.to_string())),
        Ok(Ok(s)) => s,
    };
    let auth = match tokio::time::timeout(Duration::from_secs(15), session.authenticate_password("root", password)).await {
        Err(_) => return Err(LinkError::Other("the radio stopped answering".to_string())),
        Ok(r) => r.map_err(|e| LinkError::Other(e.to_string()))?,
    };
    if !auth.success() {
        return Err(LinkError::WrongPassword);
    }
    Ok(session)
}

/// Runs one command, with `input` as its standard input; returns its exit code (none when the connection ended before
/// the radio gave one) and what it printed. Stops after `seconds`. `progress` hears each chunk of bytes received, as
/// they arrive, so a long read can show continuous progress. When `progress` returns true the command's channel is
/// closed and the answer is `LinkError::Stopped`: the connection stays, so that the caller can still tidy up on the
/// radio.
async fn exec(session: &Session, command: &str, input: Option<&[u8]>, seconds: u64, progress: &dyn Fn(usize) -> bool) -> Result<(Option<u32>, Vec<u8>), LinkError> {
    let run = async {
        let other = |e: russh::Error| LinkError::Other(e.to_string());
        let mut channel = session.channel_open_session().await.map_err(other)?;
        channel.exec(true, command).await.map_err(other)?;
        if let Some(bytes) = input {
            channel.data(bytes).await.map_err(other)?;
        }
        channel.eof().await.map_err(other)?;
        let (mut out, mut code) = (Vec::new(), None);
        while let Some(msg) = channel.wait().await {
            match msg {
                ChannelMsg::Data { ref data } => {
                    out.extend_from_slice(data);
                    if progress(data.len()) {
                        let _ = channel.close().await;
                        return Err(LinkError::Stopped);
                    }
                }
                ChannelMsg::ExitStatus { exit_status } => code = Some(exit_status),
                _ => {}
            }
        }
        Ok((code, out))
    };
    match tokio::time::timeout(Duration::from_secs(seconds), run).await {
        Ok(r) => r,
        Err(_) => Err(LinkError::Other("the radio stopped answering".to_string())),
    }
}

/// The first reading: everything but what the kernel volume holds; `kernel_unread` says that is still to come.
async fn read_first(session: &Session) -> Result<Identity, LinkError> {
    // the script goes on standard input: the last Logitech firmware's dropbear 0.49 answers nothing to a command
    // line this long (10 short file names answered, 25 did not)
    let (_, out) = exec(session, "sh", Some(IDENTIFY.as_bytes()), 20, &|_| false).await?;
    let mut id = Identity::from_lines(&String::from_utf8_lossy(&out));
    if id.model.is_empty() {
        return Err(LinkError::Other("the radio's answer was incomplete".to_string()));
    }
    read_states(session, &mut id, false).await;
    id.states_unread = STATE_SCRIPTS.read().unwrap().iter().any(|s| s.2);
    // the same thing under its older name: something is still to be read
    id.kernel_unread = id.states_unread;
    Ok(id)
}

/// The second reading, only where an earlier kernel is kept: what the kernel volume holds. 60 s: one pass
/// took 10.9 s on a radio that was playing.
async fn read_kernel_volume(session: &Session, id: &mut Identity) -> Result<(), LinkError> {
    if id.states_unread {
        read_states(session, id, true).await;
        id.states_unread = false;
        id.kernel_unread = false;
    }
    Ok(())
}

async fn read_identity(session: &Session) -> Result<Identity, LinkError> {
    let mut id = read_first(session).await?;
    read_kernel_volume(session, &mut id).await?;
    Ok(id)
}

async fn close(session: Session) {
    let _ = session.disconnect(russh::Disconnect::ByApplication, "", "English").await;
}

async fn identify_async(address: Ipv4Addr, password: &str, first: impl FnOnce(&Identity)) -> Result<Identity, LinkError> {
    let session = login(address, password).await?;
    let id = match read_first(&session).await {
        Ok(mut id) => {
            if id.kernel_unread {
                first(&id);
                // the kernel volume not read: the first reading stands, and the kernel is judged by the one that runs
                if read_kernel_volume(&session, &mut id).await.is_err() {
                    id.kernel_unread = false;
                }
            }
            Ok(id)
        }
        Err(e) => Err(e),
    };
    close(session).await;
    id
}

/// Logs in and reads what the radio is. Blocks for up to about 60 seconds; call it from a background thread.
impl Identity {
    /// Whether the apps the radio is using are the installed package's. After an install the radio goes on
    /// with the applets it started with until it restarts: the package says the new version while the old apps run
    /// (seen on a radio whose update lost its connection before the restart: "This is the newest", and
    /// the two new apps not there). False too when no applets are laid over the firmware at this start.
    pub fn apps_started(&self) -> bool {
        self.apps_laid && (self.apps_running.is_empty() || self.apps_running == self.apps_package)
    }
}

pub fn identify(address: Ipv4Addr, password: &str) -> Result<Identity, LinkError> {
    identify_in_steps(address, password, |_| {})
}

/// As `identify`, in two steps where the radio keeps an earlier kernel: `first` is given the reading without
/// what the kernel volume holds (`kernel_unread` set) as soon as it is in; the whole reading is what comes back.
/// Blocks for up to about 150 seconds.
pub fn identify_in_steps(address: Ipv4Addr, password: &str, first: impl FnOnce(&Identity)) -> Result<Identity, LinkError> {
    let runtime = tokio::runtime::Builder::new_current_thread().enable_all().build().map_err(|e| LinkError::Other(e.to_string()))?;
    runtime.block_on(async {
        match tokio::time::timeout(Duration::from_secs(150), identify_async(address, password, first)).await {
            Ok(r) => r,
            Err(_) => Err(LinkError::Other("the radio stopped answering".to_string())),
        }
    })
}

/// A name a radio can carry on the network (its host name), trimmed: 1 to 63 letters, digits and hyphens, no hyphen
/// first or last. Otherwise a sentence that says what is wrong, in plain words.
pub fn valid_name(typed: &str) -> Result<String, String> {
    let name = typed.trim();
    if name.is_empty() {
        return Err("Type a name.".to_string());
    }
    if name.len() > 63 {
        return Err("The name can be 63 characters at most.".to_string());
    }
    if !name.chars().all(|c| c.is_ascii_alphanumeric() || c == '-') {
        return Err("Use only letters, digits and hyphens, with no spaces.".to_string());
    }
    if name.starts_with('-') || name.ends_with('-') {
        return Err("The name cannot begin or end with a hyphen.".to_string());
    }
    Ok(name.to_string())
}

/// Gives the radio a new name: writes `/etc/hostname` through a new file and a rename, sets the running
/// host name from it, and reads the radio again. The radio is not restarted. Blocks for up to about a minute.
pub fn rename(address: Ipv4Addr, password: &str, expected: &Identity, name: &str) -> Result<Identity, LinkError> {
    let name = valid_name(name).map_err(LinkError::Other)?;
    let runtime = tokio::runtime::Builder::new_current_thread().enable_all().build().map_err(|e| LinkError::Other(e.to_string()))?;
    runtime.block_on(async {
        let work = async {
            let session = login(address, password).await?;
            wifi::same_radio(&session, expected).await?;
            // the name holds only letters, digits and hyphens (checked above), so it needs no quoting
            let command = format!("echo {name} > /etc/hostname.new && mv /etc/hostname.new /etc/hostname && hostname -F /etc/hostname && sync && cat /etc/hostname");
            let (code, out) = exec(&session, &command, None, 30, &|_| false).await?;
            if code != Some(0) || String::from_utf8_lossy(&out).trim() != name {
                close(session).await;
                return Err(LinkError::Other("the radio did not take the name".to_string()));
            }
            let now = read_identity(&session).await;
            close(session).await;
            now
        };
        match tokio::time::timeout(Duration::from_secs(60), work).await {
            Ok(r) => r,
            Err(_) => Err(LinkError::Other("the radio stopped answering".to_string())),
        }
    })
}

#[cfg(test)]
mod tests {
    use super::Identity;

    #[test]
    fn names() {
        assert_eq!(super::valid_name("  Kitchen-Radio2 "), Ok("Kitchen-Radio2".to_string()));
        for bad in ["", "   ", "Kitchen Radio", "-kitchen", "kitchen-", "caf\u{e9}", "a;reboot", "a$(reboot)", &"x".repeat(64)] {
            assert!(super::valid_name(bad).is_err(), "{bad}");
        }
    }

    #[test]
    fn identity_reads_the_gate_and_the_guard() {
        let id = Identity::from_lines("model= Logitech MX25 Baby Board\nrevision= 0007\nfirmware=9.0.2 r17157\nwifi_package=package 2.2.1.378_hf (the custom firmware/driver package)\nwifi_gate=the kernel is 2.6.99 (the driver is built for 2.6.26.8-rt16)\nwifi_guard=returns at the next restart (firmware 9.0.2 r17157)\n");
        assert_eq!(id.hardware_revision, Some(7));
        assert!(id.wifi_gate.starts_with("the kernel is"));
        assert!(id.wifi_guard.starts_with("returns at the next restart"));
        assert_eq!(crate::wifi::short_version(&id.wifi_package), "2.2.1.378_hf");
    }
}
