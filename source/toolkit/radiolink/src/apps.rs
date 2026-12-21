// apps.rs - what radiolink's engine (engine.rs) is made of, from the time Standalone Radio Apps was the only package installed this way: a radio as a set of shell commands (the trait Radio), the archive a group of files is sent as, the copies of what an installer removed or replaced saved on this PC and checked against the installer's list, the wait for a radio that just started, and the reading of the apps package's version line. No package is in the program.
//
// The work goes through the trait Radio, so that the same steps run against a radio over SSH and, in the tests,
// against a fake radio made by the apps package's test script (every path below `root`).
use crate::{close, exec, login, read_identity, Identity, LinkError, Session};
use std::net::Ipv4Addr;
use std::path::{Path, PathBuf};
use std::time::{Duration, Instant};

/// Where a package's first files and the installer's output go: the radio's RAM disk.
pub(crate) const TMP: &str = "/tmp/uesr_toolkit";

/// One file of the package: its path on the radio, its md5 as VERSION gives it, its bytes.
pub struct PackageFile {
    pub path: String,
    pub md5: String,
    pub bytes: Vec<u8>,
}

pub(crate) fn md5_of(bytes: &[u8]) -> String {
    format!("{:x}", md5::compute(bytes))
}

/// The number in a first line of VERSION ("Standalone Radio Apps 1.2.3 for ..." gives "1.2.3"); empty for anything else.
pub fn short_version(line: &str) -> String {
    let words: Vec<&str> = line.split_whitespace().collect();
    if words.len() >= 4 && words[..3] == ["Standalone", "Radio", "Apps"] {
        words[3].to_string()
    } else {
        String::new()
    }
}

/// A radio as the steps below see it: shell commands, a way back after a lost connection, and a restart.
#[allow(async_fn_in_trait)]
pub trait Radio {
    /// What every radio path is put under: "" on a radio, the fake radio's folder in the tests.
    fn root(&self) -> String;
    /// Runs one shell command with `input` on its standard input: its exit code (none when the connection ended
    /// first) and what it printed. `progress` hears the bytes received so far, as they arrive.
    async fn exec(&mut self, command: &str, input: Option<&[u8]>, seconds: u64, progress: &dyn Fn(usize) -> bool) -> Result<(Option<u32>, Vec<u8>), LinkError>;
    /// Connects again after a lost connection.
    async fn reconnect(&mut self) -> Result<(), LinkError>;
    /// Restarts the radio and waits until it answers again.
    async fn restart(&mut self, step: &dyn Fn(&str, f32)) -> Result<(), LinkError>;
}

/// What a finished install or Remove did.
#[derive(Clone, Debug, Default)]
pub struct Report {
    /// What the installer printed in its last run, line by line.
    pub lines: Vec<String>,
    /// Files the installer removed or replaced, now kept on this PC (checked against the installer's list).
    pub saved: usize,
    /// Links among them (kept as a list).
    pub links: usize,
}

#[derive(Debug)]
pub enum Failure {
    /// The installer's checks stopped it; nothing was changed. The installer's own reason.
    Stopped(String),
    /// It stopped part way through a change; running it again is the way on.
    PartWay,
    /// The radio could not be reached, or did not answer as it should, or a copy could not be kept.
    Other(String),
}

impl std::fmt::Display for Failure {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            Failure::Stopped(why) => write!(f, "Nothing was changed. {}", why),
            Failure::PartWay => write!(f, "It stopped part way. Press the button again to finish it."),
            Failure::Other(why) => write!(f, "{}", why),
        }
    }
}

impl From<LinkError> for Failure {
    fn from(e: LinkError) -> Failure {
        Failure::Other(format!("Lost the connection to the radio ({}). Search again.", e))
    }
}

pub(crate) fn text(out: &[u8]) -> String {
    String::from_utf8_lossy(out).trim().to_string()
}

/// A path for the radio's shell, in single quotes.
pub(crate) fn q(path: &str) -> String {
    format!("'{}'", path.replace('\'', "'\\''"))
}

pub(crate) async fn must<R: Radio>(radio: &mut R, command: &str, input: Option<&[u8]>, seconds: u64, what: &str) -> Result<Vec<u8>, Failure> {
    let (code, out) = radio.exec(command, input, seconds, &|_| false).await?;
    if code != Some(0) {
        return Err(Failure::Other(format!("{} did not work on the radio.", what)));
    }
    Ok(out)
}

/// True while an installer the Toolkit started still runs.
pub(crate) async fn still_running<R: Radio>(radio: &mut R) -> Result<bool, Failure> {
    let t = format!("{}{TMP}", radio.root());
    let (_, out) = radio.exec(&format!("[ -s {t}/pid ] && [ ! -s {t}/rc ] && kill -0 `cat {t}/pid` 2>/dev/null && echo yes"), None, 20, &|_| false).await?;
    Ok(text(&out) == "yes")
}

/// The md5 of each of `paths` below `dir` on the radio (one command, the list on standard input).
pub(crate) async fn md5s<R: Radio>(radio: &mut R, dir: &str, paths: &[&str]) -> Result<std::collections::HashMap<String, String>, Failure> {
    let mut script = format!("cd {} 2>/dev/null || exit 0\n", q(dir));
    for p in paths {
        script.push_str(&format!("md5sum {} 2>/dev/null\n", q(&format!(".{p}"))));
    }
    let (_, out) = radio.exec("sh", Some(script.as_bytes()), 300, &|_| false).await?;
    Ok(String::from_utf8_lossy(&out)
        .lines()
        .filter_map(|l| l.split_once("  ").map(|(m, p)| (p.trim_start_matches('.').to_string(), m.to_string())))
        .collect())
}

/// A plain tar archive (ustar) of the files, each with the folders above it, for the radio's own `tar -x`.
pub(crate) fn tar_of(files: &[&PackageFile]) -> Result<Vec<u8>, String> {
    fn header(name: &str, size: usize, dir: bool) -> Result<[u8; 512], String> {
        let mut h = [0u8; 512];
        if name.len() >= 100 {
            return Err(format!("{name}: the name is too long for the archive"));
        }
        h[..name.len()].copy_from_slice(name.as_bytes());
        let field = |h: &mut [u8; 512], at: usize, len: usize, v: &str| h[at..at + v.len().min(len)].copy_from_slice(&v.as_bytes()[..v.len().min(len)]);
        field(&mut h, 100, 8, if dir { "0000755\0" } else { "0000644\0" });
        field(&mut h, 108, 8, "0000000\0");
        field(&mut h, 116, 8, "0000000\0");
        field(&mut h, 124, 12, &format!("{:011o}\0", size));
        field(&mut h, 136, 12, &format!("{:011o}\0", 1_764_633_600u64));
        h[156] = if dir { b'5' } else { b'0' };
        field(&mut h, 257, 6, "ustar\0");
        field(&mut h, 263, 2, "00");
        field(&mut h, 265, 32, "root");
        field(&mut h, 297, 32, "root");
        for b in &mut h[148..156] {
            *b = b' ';
        }
        let sum: u32 = h.iter().map(|&b| b as u32).sum();
        field(&mut h, 148, 8, &format!("{:06o}\0 ", sum));
        Ok(h)
    }
    let mut out = Vec::new();
    let mut made = std::collections::HashSet::new();
    for f in files {
        let rel = f.path.trim_start_matches('/');
        let parts: Vec<&str> = rel.split('/').collect();
        for i in 1..parts.len() {
            let d = format!("{}/", parts[..i].join("/"));
            if made.insert(d.clone()) {
                out.extend_from_slice(&header(&d, 0, true)?);
            }
        }
        out.extend_from_slice(&header(rel, f.bytes.len(), false)?);
        out.extend_from_slice(&f.bytes);
        out.resize(out.len().div_ceil(512) * 512, 0);
    }
    out.resize(out.len() + 1024, 0);
    Ok(out)
}

/// The pull folder the installer named in its output ("... are in /mnt/sbdata/.standaloneradioapps-pull (...").
fn pull_folder(lines: &[String]) -> Option<String> {
    // the fixed form (packages that describe themselves): "KEEP <folder>"
    if let Some(folder) = lines.iter().rev().find_map(|l| l.strip_prefix("KEEP ")).map(|f| f.trim()).filter(|f| f.starts_with('/')) {
        return Some(folder.to_string());
    }
    lines.iter().rev().find_map(|l| {
        let (_, rest) = l.split_once(" are in ")?;
        let path = rest.split(" (").next()?.trim();
        path.starts_with('/').then(|| path.to_string())
    })
}

/// Copies every file the installer listed in its pull folder to `pc` (files\<radio path>, its list SUMS, the links in
/// LINKS), each checked against the installer's md5; then deletes the pull folder on the radio. Nothing is deleted
/// when a copy does not match.
pub(crate) async fn save_pulled<R: Radio>(radio: &mut R, lines: &[String], pc: &Path) -> Result<(usize, usize), Failure> {
    let Some(folder) = pull_folder(lines) else { return Ok((0, 0)) };
    let pull = format!("{}{}", radio.root(), folder);
    let (code, sums) = radio.exec(&format!("cat {}/SUMS", q(&pull)), None, 30, &|_| false).await?;
    if code != Some(0) {
        return Ok((0, 0));
    }
    let cannot = |what: &str| Failure::Other(format!("The copies of what was replaced could not be kept on this PC ({what}). They are still on the radio; nothing more was done."));
    std::fs::create_dir_all(pc.join("files")).map_err(|e| cannot(&e.to_string()))?;
    std::fs::write(pc.join("SUMS"), &sums).map_err(|e| cannot(&e.to_string()))?;
    let (mut files, mut links) = (0, Vec::new());
    for l in String::from_utf8_lossy(&sums).lines() {
        if let Some(rest) = l.strip_prefix("link ") {
            links.push(rest.to_string());
            continue;
        }
        let Some((md5, path)) = l.split_once(' ') else { continue };
        if !path.starts_with('/') || path.split('/').any(|p| p == "..") {
            return Err(cannot("a name in the list cannot be used"));
        }
        let (code, bytes) = radio.exec(&format!("cat {}", q(&format!("{pull}{path}"))), None, 120, &|_| false).await?;
        if code != Some(0) || md5_of(&bytes) != md5 {
            return Err(cannot(&format!("{path} did not arrive whole")));
        }
        let to = pc.join("files").join(path.trim_start_matches('/').replace('/', std::path::MAIN_SEPARATOR_STR));
        if let Some(p) = to.parent() {
            std::fs::create_dir_all(p).map_err(|e| cannot(&e.to_string()))?;
        }
        std::fs::write(&to, &bytes).map_err(|e| cannot(&e.to_string()))?;
        // read back from the PC's disk
        if std::fs::read(&to).map(|b| md5_of(&b)).ok().as_deref() != Some(md5) {
            return Err(cannot(&format!("{path} could not be written")));
        }
        files += 1;
    }
    if !links.is_empty() {
        std::fs::write(pc.join("LINKS"), links.join("\n") + "\n").map_err(|e| cannot(&e.to_string()))?;
    }
    must(radio, &format!("rm -rf {}", q(&pull)), None, 60, "Tidying up").await?;
    Ok((files, links.len()))
}

pub(crate) fn stopped(lines: &[String]) -> Failure {
    let why = lines.iter().rev().find_map(|l| l.strip_prefix("STOPPED: ")).unwrap_or("The radio is not ready for this.");
    let mut s = why.to_string();
    if let Some(c) = s.get_mut(0..1) {
        c.make_ascii_uppercase();
    }
    if !s.ends_with('.') {
        s.push('.');
    }
    Failure::Stopped(s)
}

/// How long a radio must have been up before an installer works on it. In a start's first 75 seconds or so, a login
/// and heavy work can make the radio restart itself (measured on a radio; the restore script refuses its first
/// 90 s for the same reason), and the installers refuse before 90 s; 95 leaves a margin.
const SETTLED: u64 = 95;

/// Waits until the radio's start-up is over (otherwise the installer's refusal would be shown and the user would have to
/// press again). Reads the radio's uptime and counts down the rest, again after each wait in case the radio restarted.
pub(crate) async fn wait_settled<R: Radio>(radio: &mut R, part: f32, step: &dyn Fn(&str, f32)) -> Result<(), Failure> {
    // the tests' known-bad run: the Toolkit without the wait
    if cfg!(test) && std::env::var_os("APPS_TEST_NO_WAIT").is_some() {
        return Ok(());
    }
    for _ in 0..4 {
        let (_, out) = radio.exec(&format!("cut -d. -f1 {}/proc/uptime", radio.root()), None, 20, &|_| false).await?;
        let up = text(&out).parse::<u64>().unwrap_or(SETTLED);
        if up >= SETTLED {
            return Ok(());
        }
        for left in (1..=SETTLED - up).rev() {
            step(&format!("The radio just started. Waiting {} seconds.", left), part);
            tokio::time::sleep(Duration::from_secs(1)).await;
        }
    }
    Ok(())
}

// ---- over SSH ---------------------------------------------------------------------------------------------------

pub(crate) struct SshRadio {
    pub(crate) address: Ipv4Addr,
    pub(crate) password: String,
    pub(crate) expected: Identity,
    pub(crate) session: Option<Session>,
}

impl Radio for SshRadio {
    fn root(&self) -> String {
        String::new()
    }

    async fn exec(&mut self, command: &str, input: Option<&[u8]>, seconds: u64, progress: &dyn Fn(usize) -> bool) -> Result<(Option<u32>, Vec<u8>), LinkError> {
        let Some(s) = &self.session else { return Err(LinkError::Other("not connected".to_string())) };
        let r = exec(s, command, input, seconds, progress).await;
        // a command the caller stopped leaves the connection as it was; any other failure means it is gone
        if matches!(&r, Err(e) if !matches!(e, LinkError::Stopped)) {
            self.session = None;
        }
        r
    }

    async fn reconnect(&mut self) -> Result<(), LinkError> {
        let s = login(self.address, &self.password).await?;
        let now = crate::wifi::same_radio(&s, &self.expected).await?;
        self.expected = now;
        self.session = Some(s);
        Ok(())
    }

    async fn restart(&mut self, step: &dyn Fn(&str, f32)) -> Result<(), LinkError> {
        if let Some(s) = self.session.take() {
            close(s).await;
        }
        let began = Instant::now();
        let tell = |s: &str| {
            if s.starts_with("Restarting") || s.starts_with("Waiting") {
                step("The radio is restarting. Waiting for it to come back.", 0.85 + (began.elapsed().as_secs_f32() / 120.0).min(1.0) * 0.12);
            }
        };
        let now = crate::wifi::reboot_async(self.address, &self.password, &self.expected, &tell).await?;
        self.expected = now;
        self.reconnect().await
    }
}

pub(crate) fn block<T>(work: impl std::future::Future<Output = Result<T, Failure>>) -> Result<T, Failure> {
    let runtime = tokio::runtime::Builder::new_current_thread().enable_all().build().map_err(|e| Failure::Other(e.to_string()))?;
    runtime.block_on(work)
}

pub(crate) async fn over_ssh(address: Ipv4Addr, password: &str, expected: &Identity, work: impl AsyncFnOnce(&mut SshRadio) -> Result<Report, Failure>) -> Result<(Report, Option<Identity>), Failure> {
    let mut radio = SshRadio { address, password: password.to_string(), expected: expected.clone(), session: None };
    radio.reconnect().await?;
    let report = work(&mut radio).await?;
    let mut after = None;
    if let Some(s) = radio.session.take() {
        after = read_identity(&s).await.ok();
        close(s).await;
    }
    Ok((report, after))
}


/// The folder for one install or Remove's copies: `<data>\Changes\Apps\<radio>\<when> <what>`.
pub fn restore_folder(data: &Path, hardware: &str, what: &str) -> PathBuf {
    let when = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs()).unwrap_or(0);
    data.join("Changes").join("Apps").join(hardware.replace(':', "")).join(format!("{when} {what}"))
}

#[cfg(test)]
mod tests;
