// apps/tests.rs - tests of what radiolink's engine is made of: the archive, the installer's output read, the flash line, the apps lines of a reading; and (ignored unless asked for, it needs WSL, the firmware files and the built apps package) the whole install and Remove of that package through engine.rs, driven against fake radios served by the apps package's test script with APPS_TEST_SERVE=1, the real installer running on them
use super::*;
use std::io::{BufRead, BufReader, Write};
use std::process::{Child, ChildStdin, ChildStdout, Command, Stdio};

#[test]
fn short_version_reads_only_the_package_line() {
    assert_eq!(short_version("Standalone Radio Apps 0.1.2 for 9.0.2 r17160: Base 0.1.37"), "0.1.2");
    assert_eq!(short_version("package 2.2.1.380_hf (the custom firmware/driver package)"), "");
    assert_eq!(short_version(""), "");
}

#[test]
fn the_archive_is_plain_ustar() {
    let f = PackageFile { path: "/mnt/sbdata/a/b.txt".to_string(), md5: String::new(), bytes: b"hello".to_vec() };
    let t = tar_of(&[&f]).unwrap();
    assert_eq!(t.len() % 512, 0);
    // the folders above the file first, then the file, then two empty blocks
    let names: Vec<String> = [0usize, 512, 1024, 1536].iter().map(|&o| String::from_utf8_lossy(&t[o..o + 100]).trim_end_matches('\0').to_string()).collect();
    assert_eq!(names, ["mnt/", "mnt/sbdata/", "mnt/sbdata/a/", "mnt/sbdata/a/b.txt"]);
    assert_eq!(&t[1536 + 257..1536 + 262], b"ustar");
    assert_eq!(&t[2048..2053], b"hello");
    // each header's checksum as tar computes it
    for o in [0usize, 512, 1024, 1536] {
        let h = &t[o..o + 512];
        let sum: u32 = h.iter().enumerate().map(|(i, &b)| if (148..156).contains(&i) { b' ' as u32 } else { b as u32 }).sum();
        let stored = u32::from_str_radix(String::from_utf8_lossy(&h[148..154]).trim(), 8).unwrap();
        assert_eq!(sum, stored);
    }
    let long = PackageFile { path: format!("/{}", "x".repeat(120)), md5: String::new(), bytes: vec![] };
    assert!(tar_of(&[&long]).is_err());
}

#[test]
fn the_pull_folder_is_read_from_both_messages() {
    let l = |s: &str| vec![s.to_string()];
    assert_eq!(pull_folder(&l("the files removed or replaced are in /mnt/sbdata/.standaloneradioapps-pull (12 entries, list SUMS): copy them to the computer, then delete the folder")).as_deref(), Some("/mnt/sbdata/.standaloneradioapps-pull"));
    assert_eq!(pull_folder(&l("the files removed are in /tmp/standaloneradioapps-pull (list SUMS): copy them to the computer before the restart")).as_deref(), Some("/tmp/standaloneradioapps-pull"));
    assert_eq!(pull_folder(&l("installed and checked: Standalone Radio Apps 0.1.2")), None);
}

#[test]
fn the_flash_line_and_the_no_spares_rule() {
    let id = |bad: Option<u32>, spare: Option<u32>| Identity {
        model: "Logitech MX25 Baby Board".to_string(),
        firmware: "9.0.2 r17160".to_string(),
        kernel: "2.6.26.8-rt16".to_string(),
        flash_bad: bad,
        flash_spare: spare,
        ..Default::default()
    };
    assert_eq!(id(Some(0), Some(10)).flash_words(), ("No bad blocks".to_string(), false));
    assert_eq!(id(Some(2), Some(10)).flash_words(), ("2 bad blocks, 10 spares remaining".to_string(), false));
    assert_eq!(id(Some(1), Some(1)).flash_words(), ("1 bad block, 1 spare remaining".to_string(), false));
    assert_eq!(id(Some(3), Some(0)).flash_words(), ("3 bad blocks, no spares remaining".to_string(), true));
    assert_eq!(id(None, None).flash_words().0, "");
    let read = Identity::from_lines("model=Logitech MX25 Baby Board\nflash_bad=2\nflash_spare=10\n");
    assert_eq!((read.flash_bad, read.flash_spare), (Some(2), Some(10)));
}

#[test]
fn identity_reads_the_apps_lines() {
    let id = Identity::from_lines("model=Logitech MX25 Baby Board\napps_package=Standalone Radio Apps 0.1.2 for 9.0.2 r17160: Base 0.1.37\napps_on=yes\napps_kept=yes\napps_remove_pending=no\napps_laid=yes\n");
    assert_eq!(short_version(&id.apps_package), "0.1.2");
    assert!(id.apps_on && id.apps_kept && id.apps_laid && !id.apps_remove_pending);
}

#[test]
fn apps_installed_but_not_restarted_are_not_started() {
    let lines = |running: &str, laid: &str| {
        Identity::from_lines(&format!(
            "apps_package=Standalone Radio Apps 0.1.10 for 9.0.2 r17160: Base 0.1.37\napps_on=yes\napps_laid={}\napps_running={}\n",
            laid, running
        ))
    };
    // the radio still uses the tree of the package before: installed, not started
    assert!(!lines("Standalone Radio Apps 0.1.5 for 9.0.2 r17160: Base 0.1.37", "yes").apps_started());
    // after the restart the tree in use is the installed package's
    assert!(lines("Standalone Radio Apps 0.1.10 for 9.0.2 r17160: Base 0.1.37", "yes").apps_started());
    // a tree with no package line (made before the installer wrote one) counts as started when it is laid
    assert!(lines("", "yes").apps_started());
    // nothing laid over the firmware at this start
    assert!(!lines("Standalone Radio Apps 0.1.10 for 9.0.2 r17160: Base 0.1.37", "no").apps_started());
}

/// The apps package's install as the window asks the engine for it.
async fn install_on<R: Radio>(radio: &mut R, pkg: &crate::package::Opened, pc: &Path, accept_bad_blocks: bool, step: &dyn Fn(&str, f32)) -> Result<Report, Failure> {
    let command = format!("{}{}", pkg.description.install.items[0].command, if accept_bad_blocks { " --accept-bad-blocks" } else { "" });
    crate::engine::run_on(radio, &crate::engine::Job { opened: Some(pkg), command, kept: None, restart_after: true }, pc, step).await
}

/// The apps package's Remove as the window asks the engine for it: the package's own command, its option, its kept
/// installer.
async fn remove_from<R: Radio>(radio: &mut R, pkg: &crate::package::Opened, keep: bool, pc: &Path, step: &dyn Fn(&str, f32)) -> Result<Report, Failure> {
    let remove = pkg.description.remove.as_ref().expect("the apps package has a Remove");
    let option = remove.option.as_ref().map(|o| o.argument.as_str()).filter(|_| keep).unwrap_or("");
    let command = remove.run.replace("{option}", option).trim().to_string();
    crate::engine::run_on(radio, &crate::engine::Job { opened: Some(pkg), command, kept: Some(remove.kept.clone()), restart_after: true }, pc, step).await
}

// ---- the fake radios ------------------------------------------------------------------------------------------

fn project() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join("..").join("..").join("..").canonicalize().unwrap()
}

/// A Windows path as WSL sees it (the drive letter becomes a folder under /mnt).
fn wsl(p: &Path) -> String {
    let s = p.to_string_lossy().trim_start_matches(r"\\?\").replace('\\', "/");
    let (drive, rest) = s.split_once(":/").unwrap();
    format!("/mnt/{}/{}", drive.to_lowercase(), rest)
}

struct Server {
    child: Child,
    stdin: ChildStdin,
    stdout: BufReader<ChildStdout>,
    xfer: PathBuf,
    n: usize,
}

impl Server {
    fn start() -> Server {
        let proj = project();
        let xfer = proj.join("_build").join(format!("tk_apps_xfer_{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&xfer);
        std::fs::create_dir_all(&xfer).unwrap();
        let script = wsl(&proj.join("tools").join("standaloneradioapps").join("tests").join("run_tests.sh"));
        // the work folder on WSL's own disk (named pipes and modes work there)
        let work = format!("/var/tmp/tk_apps_{}", std::process::id());
        // APPS_TEST_BB set here (a command that runs the radio's BusyBox in WSL): the commands this module sends run
        // under the radio's own BusyBox ash and programs (the harness's BusyBox mode)
        let mut args = vec!["-e".to_string(), "env".to_string(), "APPS_TEST_SERVE=1".to_string()];
        if let Ok(bb) = std::env::var("APPS_TEST_BB") {
            args.push(format!("APPS_TEST_BB={bb}"));
        }
        args.extend(["sh".to_string(), script, work, "-".to_string(), "dash".to_string()]);
        let mut child = Command::new("wsl")
            .args(&args)
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::null())
            .spawn()
            .expect("wsl");
        let stdin = child.stdin.take().unwrap();
        let mut stdout = BufReader::new(child.stdout.take().unwrap());
        let mut line = String::new();
        loop {
            line.clear();
            assert!(stdout.read_line(&mut line).unwrap() > 0, "the fake radio server ended before it was ready");
            if line.trim() == "ready" {
                break;
            }
        }
        Server { child, stdin, stdout, xfer, n: 0 }
    }

    fn ask(&mut self, request: &str) -> String {
        writeln!(self.stdin, "{request}").unwrap();
        self.stdin.flush().unwrap();
        let mut line = String::new();
        self.stdout.read_line(&mut line).unwrap();
        line.trim().to_string()
    }

    fn make(&mut self, kind: &str, name: &str) -> String {
        let a = self.ask(&format!("make {kind} {name}"));
        a.strip_prefix("root ").expect("a fake radio").to_string()
    }

    fn run(&mut self, name: &str, command: &str, input: Option<&[u8]>) -> (u32, Vec<u8>) {
        self.n += 1;
        let (c, i, o) = (self.xfer.join(format!("{}.cmd", self.n)), self.xfer.join(format!("{}.in", self.n)), self.xfer.join(format!("{}.out", self.n)));
        std::fs::write(&c, command).unwrap();
        std::fs::write(&i, input.unwrap_or(b"")).unwrap();
        let a = self.ask(&format!("exec {name} {} {} {}", wsl(&c), wsl(&i), wsl(&o)));
        let out = std::fs::read(&o).unwrap_or_default();
        for p in [c, i, o] {
            let _ = std::fs::remove_file(p);
        }
        (a.strip_prefix("rc ").and_then(|n| n.parse().ok()).expect("an exit code"), out)
    }

    /// True when the shell test holds on the fake radio.
    fn holds(&mut self, name: &str, test: &str) -> bool {
        self.run(name, test, None).0 == 0
    }
}

impl Drop for Server {
    fn drop(&mut self) {
        let _ = writeln!(self.stdin, "quit");
        let _ = self.child.wait();
        let _ = std::fs::remove_dir_all(&self.xfer);
    }
}

struct Fake<'a> {
    server: &'a mut Server,
    name: String,
    root: String,
    /// Polls of the installer's output that fail as a lost connection would.
    lose: usize,
    /// One byte of the first file read from a pull folder is changed on the way.
    corrupt_pull: bool,
    restarts: usize,
    /// The interface does not hold the apps volume after a restart (a start without the apps: after a firmware
    /// update, or when the guard stopped them).
    idle: bool,
    /// The radio has just started: its first uptime read by the Toolkit is what the file says, then the wait
    /// is taken as passed.
    settling: bool,
}

impl Radio for Fake<'_> {
    fn root(&self) -> String {
        self.root.clone()
    }

    async fn exec(&mut self, command: &str, input: Option<&[u8]>, _seconds: u64, _progress: &dyn Fn(usize) -> bool) -> Result<(Option<u32>, Vec<u8>), LinkError> {
        // a radio that has just started: its uptime reads as it is, and the time the Toolkit then waits passes (the
        // fake's clock does not run by itself)
        if self.settling && command.starts_with("cut -d. -f1 ") && command.ends_with("/proc/uptime") {
            self.settling = false;
            let r = self.root.clone();
            let (code, out) = self.server.run(&self.name.clone(), command, input);
            self.server.run(&self.name.clone(), &format!("echo '500.00 20.00' > {r}/proc/uptime"), None);
            return Ok((Some(code), out));
        }
        if self.lose > 0 && command.starts_with("echo \"rc=") {
            self.lose -= 1;
            return Err(LinkError::Other("lost (test)".to_string()));
        }
        let (code, mut out) = self.server.run(&self.name.clone(), command, input);
        if self.corrupt_pull && command.starts_with("cat '") && command.contains("-pull/") && !out.is_empty() {
            self.corrupt_pull = false;
            out[0] ^= 0x01;
        }
        Ok((Some(code), out))
    }

    async fn reconnect(&mut self) -> Result<(), LinkError> {
        Ok(())
    }

    async fn restart(&mut self, _step: &dyn Fn(&str, f32)) -> Result<(), LinkError> {
        self.restarts += 1;
        let a = self.server.ask(&format!("boot {}", self.name));
        assert_eq!(a, "ok");
        // as on a radio: when the start laid the apps over the firmware, the interface runs from them and holds the
        // apps volume and the binds open (the harness's own Remove case a19 does the same)
        let r = self.root.clone();
        if self.idle {
            return Ok(());
        }
        self.server.run(&self.name.clone(), &format!("grep -q ' {r}/usr/share/jive/applets ' {r}/proc/mounts && printf '%s\\n' {r}/usr/share/jive/applets {r}/mnt/sbdata {r}/bin/busybox > {r}/test/busy; exit 0"), None);
        Ok(())
    }
}

fn on<T>(work: impl std::future::Future<Output = T>) -> T {
    tokio::runtime::Builder::new_current_thread().enable_all().build().unwrap().block_on(work)
}

/// The files kept on the PC match the installer's list, file for file.
fn pc_matches(dir: &Path) -> (usize, usize) {
    let mut n = (0, 0);
    let Ok(sums) = std::fs::read_to_string(dir.join("SUMS")) else { return n };
    for l in sums.lines() {
        if l.starts_with("link ") {
            n.1 += 1;
            continue;
        }
        let (m, p) = l.split_once(' ').unwrap();
        let f = dir.join("files").join(p.trim_start_matches('/').replace('/', "\\"));
        assert_eq!(md5_of(&std::fs::read(&f).unwrap()), m, "{p}");
        n.0 += 1;
    }
    n
}

/// The whole install and Remove on fake radios: run with
/// `cargo test -p radiolink -- --ignored --nocapture`.
#[test]
#[ignore]
fn install_and_remove_on_fake_radios() {
    let opened = crate::package::open(&project().join("_build").join("standaloneradioapps").join("0.1.12").join("release").join("standaloneradioapps-0.1.12.zip")).expect("the apps package (build it first)");
    let pkg = &opened;
    let mut s = Server::start();
    let pc = s.xfer.join("pc");
    let quiet = |_: &str, _: f32| {};
    let laid = |r: &str| format!("grep -q ' {r}/usr/share/jive/applets ' {r}/proc/mounts");
    let vol5 = |r: &str| format!("[ -f {r}/test/ubi/vol.5 ]");
    let home = |r: &str| format!("[ -e {r}/etc/standaloneradioapps ]");
    let switched = |r: &str| format!("[ -f {r}/etc/standaloneradioapps/on ]");

    // (0) a radio started 85 seconds ago: the Toolkit waits out the rest of its start-up instead of passing on
    // the installer's refusal ("up less than 90 seconds"); with the wait skipped (APPS_TEST_NO_WAIT) this case fails
    let r = s.make("stock", "w");
    assert!(s.holds("w", &format!("echo '85.00 20.00' > {r}/proc/uptime")));
    let mut f = Fake { server: &mut s, name: "w".into(), root: r.clone(), lose: 0, corrupt_pull: false, restarts: 0, idle: false, settling: true };
    let began = Instant::now();
    on(install_on(&mut f, pkg, &pc.join("w1"), false, &quiet)).unwrap_or_else(|e| panic!("just started: {e}"));
    let waited = began.elapsed().as_secs();
    println!("just started: installed after a wait, {} s in all", waited);
    assert!(waited >= 10, "the Toolkit did not wait for the radio to settle");
    assert!(s.holds("w", &laid(&r)), "just started: the apps are not running");

    // (0b) a flash with 2 bad blocks set aside and 10 spares: refused unless accepted;
    // accepted, installed
    let r = s.make("stock", "k");
    assert!(s.holds("k", &format!("sed -i 's/^bad .*/bad 2/; s/^free .*/free 648/' {r}/test/ubi/meta")));
    let mut f = Fake { server: &mut s, name: "k".into(), root: r.clone(), lose: 0, corrupt_pull: false, restarts: 0, idle: false, settling: false };
    match on(install_on(&mut f, pkg, &pc.join("k1"), false, &quiet)) {
        Err(Failure::Stopped(why)) => assert!(why.contains("2 bad blocks"), "{why}"),
        other => panic!("bad blocks not accepted: {:?}", other.map(|r| r.lines)),
    }
    let mut f = Fake { server: &mut s, name: "k".into(), root: r.clone(), lose: 0, corrupt_pull: false, restarts: 0, idle: false, settling: false };
    on(install_on(&mut f, pkg, &pc.join("k2"), true, &quiet)).unwrap_or_else(|e| panic!("bad blocks accepted: {e}"));
    assert!(s.holds("k", &laid(&r)) && s.holds("k", &vol5(&r)), "bad blocks accepted: the apps are not running");

    // (1) a stock 9.0.2 radio: install, Remove keeping the apps, install again, Remove everything
    let r = s.make("stock", "s");
    // the checks are proven able to fail: before the install none of them holds
    assert!(!s.holds("s", &laid(&r)) && !s.holds("s", &vol5(&r)) && !s.holds("s", &home(&r)), "a check holds on a radio without the apps");
    let mut f = Fake { server: &mut s, name: "s".into(), root: r.clone(), lose: 0, corrupt_pull: false, restarts: 0, idle: false, settling: false };
    let rep = on(install_on(&mut f, pkg, &pc.join("s1"), false, &quiet)).unwrap_or_else(|e| panic!("stock install: {e}"));
    assert_eq!(f.restarts, 1);
    assert_eq!(pc_matches(&pc.join("s1")), (rep.saved, rep.links));
    println!("stock install: {} files and {} links kept on the PC", rep.saved, rep.links);
    assert!(s.holds("s", &laid(&r)) && s.holds("s", &vol5(&r)) && s.holds("s", &switched(&r)), "stock: the apps are not running after the install");
    assert!(!s.holds("s", &format!("[ -e {r}/tmp/uesr_toolkit ] || [ -e {r}/mnt/sbdata/.standaloneradioapps ] || [ -e {r}/mnt/sbdata/.standaloneradioapps-pull ]")), "stock: something was left behind");

    let mut f = Fake { server: &mut s, name: "s".into(), root: r.clone(), lose: 0, corrupt_pull: false, restarts: 0, idle: false, settling: false };
    let rep = on(remove_from(&mut f, pkg, true, &pc.join("s2"), &quiet)).unwrap_or_else(|e| panic!("stock remove, keep: {e}"));
    assert_eq!(f.restarts, 1);
    // a run that needed no restart in between keeps its copies in the folder itself (a numbered folder per
    // round only when the installer asked for a restart)
    assert_eq!(pc_matches(&pc.join("s2")), (rep.saved, rep.links));
    assert!(!s.holds("s", &laid(&r)) && s.holds("s", &vol5(&r)) && !s.holds("s", &switched(&r)), "stock: Remove (keep) did not keep the volume and switch the apps off");
    assert!(s.holds("s", &format!("[ \"`ls -A {r}/etc/standaloneradioapps`\" = own ]")), "stock: Remove (keep) left more than the originals");

    let mut f = Fake { server: &mut s, name: "s".into(), root: r.clone(), lose: 0, corrupt_pull: false, restarts: 0, idle: false, settling: false };
    on(install_on(&mut f, pkg, &pc.join("s3"), false, &quiet)).unwrap_or_else(|e| panic!("stock install again: {e}"));
    assert!(s.holds("s", &laid(&r)), "stock: the second install does not run");

    let mut f = Fake { server: &mut s, name: "s".into(), root: r.clone(), lose: 0, corrupt_pull: false, restarts: 0, idle: false, settling: false };
    let rep = on(remove_from(&mut f, pkg, false, &pc.join("s4"), &quiet)).unwrap_or_else(|e| panic!("stock remove everything: {e}"));
    println!("stock remove everything: {} restarts, {} files kept", f.restarts, rep.saved);
    assert_eq!(f.restarts, 2, "Remove everything takes two restarts while the volume is in use");
    assert!(!s.holds("s", &vol5(&r)) && !s.holds("s", &home(&r)) && !s.holds("s", &laid(&r)), "stock: Remove everything left the apps");
    assert!(rep.saved > 0, "the originals and the apps' data were not kept on the PC");
    assert!(s.holds("s", &format!("! grep -q REFUSED {r}/test/calls")), "a flash call on volumes 0 to 4");

    // (2) a radio with a hand-made install of the apps: adopted
    let r = s.make("rad1", "r");
    let mut f = Fake { server: &mut s, name: "r".into(), root: r.clone(), lose: 0, corrupt_pull: false, restarts: 0, idle: false, settling: false };
    let rep = on(install_on(&mut f, pkg, &pc.join("r1"), false, &quiet)).unwrap_or_else(|e| panic!("Radio #1 upgrade: {e}"));
    assert_eq!(pc_matches(&pc.join("r1")), (rep.saved, rep.links));
    println!("Radio #1: {} files and {} links kept", rep.saved, rep.links);
    assert!(rep.saved > 0);
    assert!(s.holds("r", &laid(&r)) && s.holds("r", &switched(&r)), "Radio #1: the apps are not running");

    // (3) the author's Base and Radio: replaced, the author's files kept on the PC
    let r = s.make("author", "a");
    let mut f = Fake { server: &mut s, name: "a".into(), root: r.clone(), lose: 0, corrupt_pull: false, restarts: 0, idle: false, settling: false };
    let rep = on(install_on(&mut f, pkg, &pc.join("a1"), false, &quiet)).unwrap_or_else(|e| panic!("over the author's Base: {e}"));
    assert_eq!(pc_matches(&pc.join("a1")), (rep.saved, rep.links));
    assert!(pc.join("a1").join("files").join("mnt").join("storage").join("usr").join("share").join("jive").join("applets").join("StandaloneBase").exists()
        || std::fs::read_to_string(pc.join("a1").join("SUMS")).unwrap().contains("/StandaloneBase/"), "the author's Base is not among the copies");
    assert!(s.holds("a", &laid(&r)), "author: the apps are not running");

    // (4) a stock 7.7.3 radio: the installer refuses, nothing changes
    let r = s.make("773", "o");
    let mut f = Fake { server: &mut s, name: "o".into(), root: r.clone(), lose: 0, corrupt_pull: false, restarts: 0, idle: false, settling: false };
    match on(install_on(&mut f, pkg, &pc.join("o1"), false, &quiet)) {
        Err(Failure::Stopped(why)) => assert!(why.contains("9.0.2"), "{why}"),
        other => panic!("7.7.3: {:?}", other.map(|r| r.lines)),
    }
    assert_eq!(f.restarts, 0);
    assert!(!s.holds("o", &home(&r)) && !s.holds("o", &format!("grep -q ubimkvol {r}/test/calls")), "7.7.3: something was changed");

    // (5) the connection lost three times while the installer runs
    let r = s.make("stock", "l");
    let mut f = Fake { server: &mut s, name: "l".into(), root: r.clone(), lose: 3, corrupt_pull: false, restarts: 0, idle: false, settling: false };
    on(install_on(&mut f, pkg, &pc.join("l1"), false, &quiet)).unwrap_or_else(|e| panic!("lost connection: {e}"));
    assert_eq!(f.lose, 0);
    assert!(s.holds("l", &laid(&r)), "lost connection: the apps are not running");

    // (6) a copy that arrives damaged: refused, the pull folder stays on the radio, no restart
    let r = s.make("author", "c");
    let mut f = Fake { server: &mut s, name: "c".into(), root: r.clone(), lose: 0, corrupt_pull: true, restarts: 0, idle: false, settling: false };
    match on(install_on(&mut f, pkg, &pc.join("c1"), false, &quiet)) {
        Err(Failure::Other(why)) => assert!(why.contains("could not be kept"), "{why}"),
        other => panic!("damaged copy: {:?}", other.map(|r| r.lines)),
    }
    assert_eq!(f.restarts, 0);
    assert!(s.holds("c", &format!("[ -f {r}/mnt/sbdata/.standaloneradioapps-pull/SUMS ]")), "damaged copy: the pull folder was deleted");

    // (7) Remove everything with the apps volume not in use: the copies reach the PC before the volume
    // goes (a single run must not remove the volume with the copies still on it)
    let r = s.make("stock", "n");
    let mut f = Fake { server: &mut s, name: "n".into(), root: r.clone(), lose: 0, corrupt_pull: false, restarts: 0, idle: true, settling: false };
    on(install_on(&mut f, pkg, &pc.join("n1"), false, &quiet)).unwrap_or_else(|e| panic!("idle volume, install: {e}"));
    let mut f = Fake { server: &mut s, name: "n".into(), root: r.clone(), lose: 0, corrupt_pull: false, restarts: 0, idle: true, settling: false };
    let rep = on(remove_from(&mut f, pkg, false, &pc.join("n2"), &quiet)).unwrap_or_else(|e| panic!("idle volume, remove everything: {e}"));
    println!("idle volume, remove everything: {} restarts, {} files kept", f.restarts, rep.saved);
    assert_eq!(f.restarts, 2);
    assert!(pc.join("n2").join("1").join("files").join("etc").join("standalonebase").join("config.json").is_file(), "idle volume: Base's catalog was not kept on the PC");
    assert_eq!(pc_matches(&pc.join("n2").join("1")).0 + pc_matches(&pc.join("n2").join("2")).0, rep.saved);
    assert!(!s.holds("n", &vol5(&r)) && !s.holds("n", &home(&r)), "idle volume: Remove everything left the apps");
}
