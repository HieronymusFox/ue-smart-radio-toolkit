// firmware.rs - radiolink's part for a radio firmware file the user opens: reads the image as it is published (a zip holding jive.version, board.version, upgrade.md5, a kernel and root.cramfs), checks it the way the radio's own updater does (the members there, board.version first, every member's CRC, the kernel and root image against upgrade.md5) and says what it is and whether it is made for a given radio; sends it to the radio; and installs it with nobody at the radio, through the ToolkitAgent applet and the radio's own updater.
use crate::{close, exec, login, read_identity, Identity, LinkError, Session};
use russh::ChannelMsg;
use std::io::Read;
use std::net::Ipv4Addr;
use std::path::Path;
use std::sync::Arc;
use std::time::Duration;

/// Where a firmware file goes on the radio: the apps volume, which has the room and keeps it over a restart.
const DIR: &str = "/mnt/sbdata/.toolkit_firmware";
/// The folder the radio's own Software Update menu looks in (every folder under /media): a link to DIR.
const LINK: &str = "/media/toolkit";

const NOT_FIRMWARE: &str = "This is not a firmware file for the radio.";
const DAMAGED: &str = "This file is damaged. Download it again.";

/// A firmware image that passed every check.
#[derive(Clone)]
pub struct Image {
    pub file_name: String,
    /// The hardware name the image is for ("baby" is the UE Smart Radio and Squeezebox Radio).
    pub machine: String,
    /// The first line of jive.version, for example "9.0.2 r17160".
    pub version: String,
    /// The hardware revisions board.version lists for that machine.
    pub revisions: Vec<u32>,
    pub size: u64,
    /// The unpacked sizes of the kernel and the root image: what the radio's updater writes to its flash.
    pub kernel_size: u64,
    pub root_size: u64,
    /// The image itself (taken out of its outer zip when it came in one), as it is sent to a radio.
    pub data: Arc<Vec<u8>>,
}

impl Image {
    /// "Community Firmware 9.0.2", "Logitech firmware 7.7.3" (Logitech's last Squeezebox release) or "UE Smart Radio
    /// firmware 10.0.0" (Logitech's own UE line, 10.x, built 2012 to 2014).
    pub fn name(&self) -> String {
        let number = self.version.split_whitespace().next().unwrap_or("");
        let major: u32 = number.split('.').next().and_then(|m| m.parse().ok()).unwrap_or(0);
        match major {
            10.. => format!("UE Smart Radio firmware {}", number),
            8 | 9 => format!("Community Firmware {}", number),
            _ => format!("Logitech firmware {}", number),
        }
    }

    /// Whether the image is made for this radio, and if not, why, as a whole plain sentence.
    pub fn fits(&self, id: &Identity) -> Result<(), String> {
        if self.machine != "baby" || !id.model.contains("Baby") {
            return Err("This firmware is for a different device.".to_string());
        }
        match id.hardware_revision {
            Some(r) if self.revisions.contains(&r) => Ok(()),
            _ => Err("This firmware is not made for this version of the radio.".to_string()),
        }
    }
}

pub(crate) struct Member {
    pub(crate) name: String,
    method: usize,
    crc: u32,
    packed: usize,
    size: usize,
    /// Where the member's local header begins: the order of the members in the file.
    pub(crate) at: usize,
}

fn le(data: &[u8], at: usize, bytes: usize) -> Option<usize> {
    let part = data.get(at..at + bytes)?;
    Some(part.iter().rev().fold(0usize, |v, b| (v << 8) | *b as usize))
}

/// The members of a zip archive, from its central directory; none when the file is not a zip.
pub(crate) fn members(data: &[u8]) -> Option<Vec<Member>> {
    let from = data.len().saturating_sub(65_557);
    let end = (from..data.len().saturating_sub(21)).rev().find(|&i| data[i..i + 4] == [0x50, 0x4b, 0x05, 0x06])?;
    let (count, mut at) = (le(data, end + 10, 2)?, le(data, end + 16, 4)?);
    let mut list = Vec::new();
    for _ in 0..count {
        if data.get(at..at + 4)? != [0x50, 0x4b, 0x01, 0x02] {
            return None;
        }
        let (name_len, extra_len, comment_len) = (le(data, at + 28, 2)?, le(data, at + 30, 2)?, le(data, at + 32, 2)?);
        list.push(Member {
            name: String::from_utf8_lossy(data.get(at + 46..at + 46 + name_len)?).to_string(),
            method: le(data, at + 10, 2)?,
            crc: le(data, at + 16, 4)? as u32,
            packed: le(data, at + 20, 4)?,
            size: le(data, at + 24, 4)?,
            at: le(data, at + 42, 4)?,
        });
        at += 46 + name_len + extra_len + comment_len;
    }
    Some(list)
}

/// A member's content, unpacked and checked against its CRC; none when it cannot be read or does not match.
pub(crate) fn content(data: &[u8], m: &Member) -> Option<Vec<u8>> {
    if data.get(m.at..m.at + 4)? != [0x50, 0x4b, 0x03, 0x04] || m.size > 64 << 20 {
        return None;
    }
    let begin = m.at + 30 + le(data, m.at + 26, 2)? + le(data, m.at + 28, 2)?;
    let packed = data.get(begin..begin + m.packed)?;
    let out = match m.method {
        0 => packed.to_vec(),
        8 => {
            let mut out = Vec::with_capacity(m.size);
            flate2::read::DeflateDecoder::new(packed).take(m.size as u64 + 1).read_to_end(&mut out).ok()?;
            out
        }
        _ => return None,
    };
    (out.len() == m.size && crc32fast::hash(&out) == m.crc).then_some(out)
}

/// Opens a firmware file and checks it. The error is a whole plain sentence for the user.
pub fn open(path: &Path) -> Result<Image, String> {
    let mut data = std::fs::read(path).map_err(|_| "The file could not be read.".to_string())?;
    // a file that begins as a zip but has lost its end was cut off on the way
    let whole = |data: &[u8]| members(data).ok_or(if data.starts_with(b"PK\x03\x04") { DAMAGED } else { NOT_FIRMWARE });
    let mut list = whole(&data)?;
    // the image is often downloaded inside one more zip: the image in it is opened without the user unpacking it
    let inner: Vec<&Member> = list.iter().filter(|m| m.name.to_lowercase().ends_with(".bin")).collect();
    if inner.len() == 1 && !list.iter().any(|m| m.name == "root.cramfs") {
        data = content(&data, inner[0]).ok_or(DAMAGED)?;
        list = whole(&data)?;
    }
    let find = |name: &str| list.iter().find(|m| m.name == name);
    let kernel = list.iter().find(|m| m.name.starts_with("zImage") || m.name.starts_with("Image")).ok_or(NOT_FIRMWARE)?;
    let (board, sums, root) = (find("board.version").ok_or(NOT_FIRMWARE)?, find("upgrade.md5").ok_or(NOT_FIRMWARE)?, find("root.cramfs").ok_or(NOT_FIRMWARE)?);
    // the radio's updater checks the board when the kernel or the root image begins, so board.version comes first
    if board.at > kernel.at.min(root.at) {
        return Err("This firmware file is put together in a way the radio's updater does not accept.".to_string());
    }
    let text = |m: &Member| content(&data, m).map(|b| String::from_utf8_lossy(&b).to_string()).ok_or(DAMAGED);
    let boards = text(board)?;
    let machine = boards.lines().find_map(|l| l.trim().split_once(':').map(|(m, _)| m.to_string())).ok_or(NOT_FIRMWARE)?;
    let revisions = boards.lines().filter_map(|l| l.trim().split_once(':')).filter(|(m, _)| *m == machine).filter_map(|(_, r)| r.parse().ok()).collect();
    let stated = text(sums)?;
    for member in [kernel, root] {
        let want = stated.lines().find_map(|l| {
            let mut parts = l.split_whitespace();
            match (parts.next(), parts.next()) {
                (Some(sum), Some(name)) if name == member.name => Some(sum.to_lowercase()),
                _ => None,
            }
        });
        let bytes = content(&data, member).ok_or(DAMAGED)?;
        if want.as_deref() != Some(format!("{:x}", md5::compute(&bytes)).as_str()) {
            return Err(DAMAGED.to_string());
        }
    }
    let version = match find("jive.version") {
        Some(m) => text(m)?.lines().next().unwrap_or("").trim().to_string(),
        None => String::new(),
    };
    if version.is_empty() {
        return Err(NOT_FIRMWARE.to_string());
    }
    Ok(Image {
        file_name: path.file_name().map(|n| n.to_string_lossy().to_string()).unwrap_or_default(),
        machine,
        version,
        revisions,
        size: data.len() as u64,
        kernel_size: kernel.size as u64,
        root_size: root.size as u64,
        data: Arc::new(data),
    })
}

/// A firmware file found in the packages folder: what the list shows. The file is opened whole when it is selected.
#[derive(Clone, Debug)]
pub struct Found {
    pub path: std::path::PathBuf,
    /// "Community Firmware 9.0.2", as `Image::name` gives it.
    pub name: String,
    /// The first line of jive.version, for example "9.0.2 r17160".
    pub version: String,
    pub machine: String,
    pub revisions: Vec<u32>,
}

impl Found {
    /// Whether the image is made for this radio.
    pub fn fits(&self, id: &Identity) -> bool {
        self.machine == "baby" && id.model.contains("Baby") && id.hardware_revision.is_some_and(|r| self.revisions.contains(&r))
    }
}

/// The firmware files in `folder` (`.bin`, or one inside a `.zip`) that pass every check of `open`, newest first.
pub fn list_folder(folder: &Path) -> Vec<Found> {
    let mut found = Vec::new();
    let Ok(entries) = std::fs::read_dir(folder) else { return found };
    for path in entries.flatten().map(|e| e.path()) {
        if !path.extension().is_some_and(|e| e.eq_ignore_ascii_case("bin") || e.eq_ignore_ascii_case("zip")) {
            continue;
        }
        if let Ok(image) = open(&path) {
            found.push(Found { path, name: image.name(), version: image.version.clone(), machine: image.machine.clone(), revisions: image.revisions.clone() });
        }
    }
    found.sort_by(|a, b| crate::package::version_numbers(&b.version).cmp(&crate::package::version_numbers(&a.version)));
    found
}

impl Image {
    /// The name the radio's updater wants: <machine>_<version>_r<revision>.bin; none when the version has no revision.
    pub fn radio_name(&self) -> Option<String> {
        let (number, rev) = self.version.split_once(" r")?;
        let rev: String = rev.chars().take_while(|c| c.is_ascii_digit()).collect();
        (!number.contains(char::is_whitespace) && !rev.is_empty()).then(|| format!("{}_{}_r{}.bin", self.machine, number, rev))
    }
}

/// Writes `data` to the standard input of one command on the radio, telling `progress` how far it is (0 to 1).
async fn put(session: &Session, command: &str, data: &[u8], progress: &dyn Fn(f32)) -> Result<bool, LinkError> {
    let other = |e: russh::Error| LinkError::Other(e.to_string());
    let mut channel = session.channel_open_session().await.map_err(other)?;
    channel.exec(true, command).await.map_err(other)?;
    let mut sent = 0usize;
    for chunk in data.chunks(32 * 1024) {
        let step = tokio::time::timeout(Duration::from_secs(60), channel.data(chunk)).await;
        step.map_err(|_| LinkError::Other("the radio stopped answering".to_string()))?.map_err(other)?;
        sent += chunk.len();
        progress(sent as f32 / data.len() as f32);
    }
    channel.eof().await.map_err(other)?;
    let mut code = None;
    while let Ok(Some(msg)) = tokio::time::timeout(Duration::from_secs(120), channel.wait()).await {
        if let ChannelMsg::ExitStatus { exit_status } = msg {
            code = Some(exit_status);
        }
    }
    Ok(code == Some(0))
}

async fn send_async(address: Ipv4Addr, password: &str, expected: &Identity, image: &Image, progress: &dyn Fn(f32)) -> Result<Identity, String> {
    let plain = |e: LinkError| format!("That did not work: {}.", e);
    image.fits(expected)?;
    let name = image.radio_name().ok_or("This firmware file does not say which build it is, so the radio would not list it.")?;
    let session = login(address, password).await.map_err(plain)?;
    let now = read_identity(&session).await.map_err(plain)?;
    if now.hardware_address.is_empty() || now.hardware_address != expected.hardware_address {
        return Err("Another radio answers at this address now. Search again.".to_string());
    }
    // an earlier file goes first; then the room is read
    let ready = format!("mkdir -p {DIR} /media && rm -f {DIR}/* && rm -f {LINK} && ln -s {DIR} {LINK} && df -k {DIR} | tail -n 1 | awk '{{print $4}}'");
    let (code, out) = exec(&session, &ready, None, 30, &|_| false).await.map_err(plain)?;
    let free_kb: u64 = String::from_utf8_lossy(&out).trim().parse().unwrap_or(0);
    let need_kb = image.size / 1024 + 4096;
    if code != Some(0) || free_kb < need_kb {
        return Err(format!("The radio does not have room for this file. It needs {} MB free for apps and has {} MB.", need_kb / 1024 + 1, free_kb / 1024));
    }
    let sent = put(&session, &format!("cat > {DIR}/{name}.part"), &image.data, progress).await.map_err(plain)?;
    let (_, out) = exec(&session, &format!("md5sum {DIR}/{name}.part | cut -c1-32"), None, 120, &|_| false).await.map_err(plain)?;
    let same = String::from_utf8_lossy(&out).trim() == format!("{:x}", md5::compute(&image.data[..]));
    if !sent || !same {
        let _ = exec(&session, &format!("rm -f {DIR}/* {LINK}"), None, 30, &|_| false).await;
        return Err("The file did not arrive on the radio in one piece, so it was taken off again. Try once more.".to_string());
    }
    exec(&session, &format!("mv {DIR}/{name}.part {DIR}/{name} && sync"), None, 60, &|_| false).await.map_err(plain)?;
    let after = read_identity(&session).await.map_err(plain)?;
    close(session).await;
    Ok(after)
}

async fn take_off_async(address: Ipv4Addr, password: &str) -> Result<Identity, String> {
    let plain = |e: LinkError| format!("That did not work: {}.", e);
    let session = login(address, password).await.map_err(plain)?;
    exec(&session, &format!("rm -f {DIR}/* {LINK}; rmdir {DIR} 2>/dev/null; sync; exit 0"), None, 60, &|_| false).await.map_err(plain)?;
    let after = read_identity(&session).await.map_err(plain)?;
    close(session).await;
    Ok(after)
}

fn block<T>(work: impl std::future::Future<Output = Result<T, String>>) -> Result<T, String> {
    let runtime = tokio::runtime::Builder::new_current_thread().enable_all().build().map_err(|e| e.to_string())?;
    runtime.block_on(work)
}

/// Puts a checked firmware file on the radio, where the radio's own Software Update menu lists it, and reads the copy
/// back by its checksum. Nothing is installed: a person starts that on the radio. Returns the radio read afterward.
/// The error is a whole plain sentence. Blocks for about a minute; call it from a background thread.
pub fn send(address: Ipv4Addr, password: &str, expected: &Identity, image: &Image, progress: &dyn Fn(f32)) -> Result<Identity, String> {
    block(send_async(address, password, expected, image, progress))
}

/// Takes the firmware file the Toolkit put on the radio off again.
pub fn take_off(address: Ipv4Addr, password: &str) -> Result<Identity, String> {
    block(take_off_async(address, password))
}

// ---- The install with nobody at the radio ----
// A small applet on the radio, ToolkitAgent, takes a command from a file on the radio's RAM disk every 2 s and hands
// the file to the radio's own updater (SetupFirmwareUpgrade), which does every step of the flash work as it does from
// its menu: the board check, the write to spare volumes, the checksum, the switch in one rename, the restart.

/// The folder on the radio that holds the agent's files.
const AGENT_DIR: &str = "/usr/share/jive/applets/ToolkitAgent";
const AGENT_FILES: [(&str, &[u8]); 2] = [
    ("ToolkitAgentMeta.lua", include_bytes!("../../radio_agent/ToolkitAgentMeta.lua")),
    ("ToolkitAgentApplet.lua", include_bytes!("../../radio_agent/ToolkitAgentApplet.lua")),
];
const AGENT_CMD: &str = "/tmp/toolkit_agent.cmd";
const AGENT_STATUS: &str = "/tmp/toolkit_agent.status";

/// The flash as the radio's UBI tool reports it: the size of one block, the blocks free, and each volume's blocks.
#[derive(Debug, Default, PartialEq)]
pub struct Ubi {
    pub block: u64,
    pub free: u64,
    pub volumes: std::collections::BTreeMap<String, u64>,
}

/// Reads the output of `ubinfo /dev/ubi0 -a`; none when it is not that.
pub fn ubi_layout(text: &str) -> Option<Ubi> {
    let first_number = |s: &str| s.split_whitespace().next().and_then(|n| n.parse::<u64>().ok());
    let mut ubi = Ubi::default();
    let mut size = None;
    for line in text.lines() {
        let Some((key, value)) = line.split_once(':') else { continue };
        match key.trim() {
            "Logical eraseblock size" => ubi.block = first_number(value)?,
            "Amount of available logical eraseblocks" => ubi.free = first_number(value)?,
            "Size" => size = first_number(value),
            "Name" => {
                if let (Some(blocks), Some(name)) = (size.take(), value.split_whitespace().next()) {
                    ubi.volumes.insert(name.to_string(), blocks);
                }
            }
            _ => {}
        }
    }
    (ubi.block > 0 && ubi.volumes.contains_key("kernel") && ubi.volumes.contains_key("cramfs")).then_some(ubi)
}

impl Ubi {
    /// Whether the radio's updater has room for an image whose kernel and root image unpack to these sizes. The
    /// updater first removes the backup slot (kernel_bak, cramfs_bak) and any spare volumes a failed install left
    /// (kernel_upg, cramfs_upg); their blocks count as free.
    pub fn has_room(&self, kernel: u64, root: u64) -> bool {
        let freed: u64 = ["kernel_bak", "cramfs_bak", "kernel_upg", "cramfs_upg"].iter().filter_map(|v| self.volumes.get(*v)).sum();
        let need = kernel.div_ceil(self.block) + root.div_ceil(self.block);
        self.free + freed >= need
    }
}

/// What the agent said, in a whole plain sentence for the user.
fn agent_refusal(line: &str) -> String {
    match line.split_whitespace().nth(1).unwrap_or("") {
        "battery-low" => "The radio's battery is low. Plug the radio in and try again.".to_string(),
        "running-from-backup-slot" => "The radio is running its backup firmware, and an install now would leave it with no way back. Start the radio normally first.".to_string(),
        "already-updating" => "The radio is already installing firmware.".to_string(),
        "no-such-file" | "not-an-image-path" => "The radio could not find the firmware file the Toolkit sent. Try once more.".to_string(),
        _ => format!("The radio did not start the install ({}).", line.trim()),
    }
}

async fn agent_status(session: &Session) -> Result<String, LinkError> {
    let (_, out) = exec(session, &format!("cat {AGENT_STATUS} 2>/dev/null"), None, 15, &|_| false).await?;
    Ok(String::from_utf8_lossy(&out).trim().to_string())
}

/// Leaves one command for the agent and waits up to `seconds` for its first answer.
async fn agent_say(session: &Session, command: &str, seconds: u64) -> Result<String, LinkError> {
    exec(session, &format!("rm -f {AGENT_STATUS}; echo '{command}' > {AGENT_CMD}"), None, 15, &|_| false).await?;
    let begin = std::time::Instant::now();
    while begin.elapsed() < Duration::from_secs(seconds) {
        tokio::time::sleep(Duration::from_millis(700)).await;
        let line = agent_status(session).await?;
        if !line.is_empty() {
            return Ok(line);
        }
    }
    let _ = exec(session, &format!("rm -f {AGENT_CMD}"), None, 15, &|_| false).await;
    Ok(String::new())
}

/// The percent in an agent line such as "installing UPDATE_DOWNLOAD 45".
fn percent(line: &str) -> Option<f32> {
    line.split_whitespace().nth(2).and_then(|p| p.trim_end_matches('%').parse().ok())
}

/// Puts the agent on the radio when it is missing or another build (then one restart, since the radio's interface
/// reads its applets when it starts) and waits for its answer. Writes nothing to the flash's firmware volumes.
async fn ready_agent(address: Ipv4Addr, password: &str, now: &Identity, step: &dyn Fn(&str, f32)) -> Result<(), String> {
    let plain = |e: LinkError| format!("That did not work: {}.", e);
    let mut session = login(address, password).await.map_err(plain)?;
    let (_, out) = exec(&session, &format!("md5sum {AGENT_DIR}/{} 2>/dev/null | cut -c1-32", AGENT_FILES[0].0), None, 20, &|_| false).await.map_err(plain)?;
    if String::from_utf8_lossy(&out).trim() != format!("{:x}", md5::compute(AGENT_FILES[0].1)) {
        step("Putting the Toolkit's helper on the radio", 0.2);
        exec(&session, &format!("mkdir -p {AGENT_DIR}"), None, 15, &|_| false).await.map_err(plain)?;
        for (file, bytes) in AGENT_FILES {
            let (code, _) = exec(&session, &format!("cat > {AGENT_DIR}/{file}.part && mv {AGENT_DIR}/{file}.part {AGENT_DIR}/{file}"), Some(bytes), 30, &|_| false).await.map_err(plain)?;
            if code != Some(0) {
                return Err("The Toolkit's helper could not be put on the radio.".to_string());
            }
        }
        exec(&session, "sync", None, 30, &|_| false).await.map_err(plain)?;
        close(session).await;
        crate::wifi::reboot_async(address, password, now, &|s: &str| step(s, 0.5)).await.map_err(plain)?;
        session = login(address, password).await.map_err(plain)?;
    }
    step("Checking the Toolkit's helper on the radio", 0.9);
    let answer = agent_say(&session, "ping", 20).await.map_err(plain)?;
    close(session).await;
    if !answer.starts_with("pong") {
        return Err("The Toolkit's helper on the radio did not answer. Restart the radio and try again.".to_string());
    }
    Ok(())
}

/// Puts the Toolkit's helper on the radio if needed and checks that it answers. Installs no firmware.
pub fn agent_check(address: Ipv4Addr, password: &str, expected: &Identity, step: &dyn Fn(&str, f32)) -> Result<(), String> {
    block(ready_agent(address, password, expected, step))
}

async fn install_async(address: Ipv4Addr, password: &str, expected: &Identity, image: &Image, step: &dyn Fn(&str, f32)) -> Result<Identity, String> {
    let plain = |e: LinkError| format!("That did not work: {}.", e);
    image.fits(expected)?;
    let name = image.radio_name().ok_or("This firmware file does not say which build it is, so the radio's updater would not take it.")?;
    step("Checking the radio", 0.02);
    let session = login(address, password).await.map_err(plain)?;
    let now = read_identity(&session).await.map_err(plain)?;
    if now.hardware_address.is_empty() || now.hardware_address != expected.hardware_address {
        return Err("Another radio answers at this address now. Search again.".to_string());
    }
    let look = "cat /proc/cmdline; echo '#ubi'; /usr/sbin/ubinfo /dev/ubi0 -a";
    let (_, out) = exec(&session, look, None, 30, &|_| false).await.map_err(plain)?;
    close(session).await;
    let out = String::from_utf8_lossy(&out).to_string();
    let (cmdline, ubinfo) = out.split_once("#ubi").unwrap_or((&out, ""));
    if cmdline.contains("cramfs_bak") {
        return Err(agent_refusal("refused running-from-backup-slot"));
    }
    let ubi = ubi_layout(ubinfo).ok_or("This radio's flash is laid out in a way the Toolkit does not know, so it installs nothing on it.")?;
    if !ubi.has_room(image.kernel_size, image.root_size) {
        return Err("The radio's flash does not have room for this firmware.".to_string());
    }
    ready_agent(address, password, &now, &|s: &str, p: f32| step(s, 0.02 + 0.08 * p)).await?;
    send_async(address, password, expected, image, &|p| step("Sending the firmware to the radio", 0.1 + 0.25 * p)).await?;
    let session = login(address, password).await.map_err(plain)?;
    let before = read_identity(&session).await.map_err(plain)?;
    let answer = agent_say(&session, &format!("install {LINK}/{name}"), 30).await.map_err(plain)?;
    if !answer.starts_with("started") {
        let _ = exec(&session, &format!("rm -f {DIR}/* {LINK}"), None, 30, &|_| false).await;
        close(session).await;
        return Err(if answer.is_empty() { "The radio did not start the install. Nothing was changed.".to_string() } else { agent_refusal(&answer) });
    }
    // follow the radio's own updater until it restarts the radio; a lost connection is the restart beginning
    let begin = std::time::Instant::now();
    loop {
        if begin.elapsed() > Duration::from_secs(15 * 60) {
            return Err("The install has not finished in 15 minutes. Leave the radio switched on and look at its screen.".to_string());
        }
        tokio::time::sleep(Duration::from_secs(2)).await;
        let Ok(line) = agent_status(&session).await else { break };
        if line.starts_with("failed") || line.starts_with("error") {
            close(session).await;
            return Err("The radio could not install this firmware and kept the one it had. Its screen says what went wrong.".to_string());
        }
        if line.starts_with("restarting") {
            break;
        }
        if line.contains("UPDATE_VERIFY") {
            step("The radio is checking what it wrote", 0.8);
        } else if let Some(p) = percent(&line) {
            step(&format!("The radio is installing the firmware ({:.0}%). Leave it switched on.", p), 0.35 + 0.43 * p.min(100.0) / 100.0);
        } else {
            step("The radio is installing the firmware. Leave it switched on.", 0.36);
        }
    }
    close(session).await;
    let begin = std::time::Instant::now();
    while begin.elapsed() < Duration::from_secs(6 * 60) {
        step(&format!("The radio is restarting with its new firmware ({} seconds so far)", begin.elapsed().as_secs()), 0.85);
        tokio::time::sleep(Duration::from_secs(4)).await;
        let attempt = async {
            let s = login(address, password).await?;
            let id = read_identity(&s).await;
            if let Ok(ref id) = id {
                if id.boot_id != before.boot_id {
                    // the file has done its work: its room on the apps volume is given back
                    let _ = exec(&s, &format!("rm -f {DIR}/* {LINK}; rmdir {DIR} 2>/dev/null; sync"), None, 60, &|_| false).await;
                }
            }
            close(s).await;
            id
        };
        if let Ok(Ok(id)) = tokio::time::timeout(Duration::from_secs(60), attempt).await {
            if id.hardware_address == expected.hardware_address && id.boot_id != before.boot_id {
                if id.firmware.trim() == image.version {
                    return Ok(id);
                }
                return Err(format!("The radio restarted but still has {}.", id.firmware.trim()));
            }
        }
    }
    Err("The radio has not come back in 6 minutes. It may have a new address, so search again.".to_string())
}

/// Installs a checked firmware file on the radio with nobody at it: puts the Toolkit's helper on the radio when it is
/// missing (one restart), sends the file, has the radio's own updater install it, and waits for the radio to come back
/// with the new version. `step` is told what is going on and how far along it is (0 to 1). The error is a whole plain
/// sentence. Blocks for several minutes; call it from a background thread.
pub fn install(address: Ipv4Addr, password: &str, expected: &Identity, image: &Image, step: &dyn Fn(&str, f32)) -> Result<Identity, String> {
    block(install_async(address, password, expected, image, step))
}

#[cfg(test)]
mod tests {
    use super::*;

    /// The output of a radio's own UBI state command.
    const RADIO1: &str = "ubi0:\nVolumes count:                           6\nLogical eraseblock size:                 129024\nAmount of available logical eraseblocks: 129 (16644096 bytes, 15.9 MiB)\n\nVolume ID:   0 (on ubi0)\nSize:        23 LEBs (2967552 bytes, 2.8 MiB)\nName:        kernel_bak\nVolume ID:   1 (on ubi0)\nSize:        106 LEBs (13676544 bytes, 13.0 MiB)\nName:        cramfs_bak\nVolume ID:   3 (on ubi0)\nSize:        25 LEBs (3225600 bytes, 3.1 MiB)\nName:        kernel\nVolume ID:   4 (on ubi0)\nSize:        114 LEBs (14708736 bytes, 14.0 MiB)\nName:        cramfs\nVolume ID:   5 (on ubi0)\nSize:        521 LEBs (67221504 bytes, 64.1 MiB)\nName:        sbdata\n";

    #[test]
    fn reads_the_radio_layout() {
        let ubi = ubi_layout(RADIO1).unwrap();
        assert_eq!((ubi.block, ubi.free), (129024, 129));
        assert_eq!(ubi.volumes["cramfs_bak"], 106);
        assert_eq!(ubi.volumes["sbdata"], 521);
    }

    #[test]
    fn room_counts_the_backup_slot() {
        let ubi = ubi_layout(RADIO1).unwrap();
        // 129 free + 129 in the backup slot = 258 blocks: a 3 MB kernel and a 14 MB root fit (139 blocks)
        assert!(ubi.has_room(3_225_600, 14_708_736));
        // 258 blocks hold at most 33,288,192 bytes
        assert!(!ubi.has_room(3_000_000, 31_000_000));
    }

    #[test]
    fn refuses_what_is_not_ubinfo() {
        assert_eq!(ubi_layout("ubinfo: error!"), None);
        assert_eq!(ubi_layout("Logical eraseblock size: 129024\nSize: 3 LEBs\nName: sbdata\n"), None);
    }

    #[test]
    fn reads_the_agent_lines() {
        assert_eq!(percent("installing UPDATE_DOWNLOAD 45"), Some(45.0));
        assert_eq!(percent("installing UPDATE_VERIFY "), None);
        assert!(agent_refusal("refused battery-low").contains("battery"));
    }
}
