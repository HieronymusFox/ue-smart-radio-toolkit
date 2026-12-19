// engine.rs - radiolink's one way of running a package's installer on a radio, for any package that describes itself (package.rs): the files the package names are copied to the radio's RAM disk and read back by md5, the package's command is started apart from the connection with its output in a file, and the installer's own lines and exit codes are followed (STEP, NEED, KEEP, STOPPED:; 0 done, 1 stopped, 3 part way, 4 restart and run again, 5 send more files). Copies of what an installer removed or replaced are kept on this PC. Nothing about any one package is written here.
use crate::apps::{block, md5s, must, over_ssh, q, save_pulled, still_running, stopped, tar_of, text, wait_settled, Failure, PackageFile, Radio, Report, SshRadio, TMP};
use crate::package::{File, Opened};
use crate::Identity;
use std::net::Ipv4Addr;
use std::path::Path;
use std::time::{Duration, Instant};

/// One run asked of the engine.
pub struct Job<'a> {
    /// The package from the folder; none when only the installer kept on the radio can serve (a Remove with no
    /// package of that kind in the folder).
    pub opened: Option<&'a Opened>,
    /// The command as the package gives it, with its arguments ("sh install.sh --uninstall --keep-volume").
    pub command: String,
    /// The installer the package keeps on the radio; when it is there it is run and nothing is copied.
    pub kept: Option<String>,
    /// Whether the Toolkit restarts the radio once the installer has ended well.
    pub restart_after: bool,
}

/// The command with the kept installer in place of the script's name: "sh install.sh --uninstall" and
/// "/etc/ar6000/install.sh" give "sh /etc/ar6000/install.sh --uninstall".
fn with_kept(command: &str, kept: &str) -> String {
    let base = kept.rsplit('/').next().unwrap_or(kept);
    let mut done = false;
    command
        .split_whitespace()
        .map(|w| {
            if !done && w == base {
                done = true;
                q(kept)
            } else {
                w.to_string()
            }
        })
        .collect::<Vec<_>>()
        .join(" ")
}

/// The folder and group an installer asked for: "NEED payload /mnt/sbdata/.standaloneradioapps".
fn need(lines: &[String]) -> Option<(String, String)> {
    lines.iter().rev().find_map(|l| {
        let mut w = l.strip_prefix("NEED ")?.split_whitespace();
        let (group, folder) = (w.next()?, w.next()?);
        (folder.starts_with('/') && !folder.split('/').any(|p| p == "..")).then(|| (group.to_string(), folder.to_string()))
    })
}

/// Where the installer is, from its own "STEP 7 of 12 ..." lines: the step and how many there are (12 when not said).
fn progress(lines: &[String]) -> Option<(f32, f32)> {
    let rest = lines.iter().rev().find_map(|l| l.strip_prefix("STEP "))?;
    let mut w = rest.split_whitespace();
    let n: f32 = w.next()?.parse().ok()?;
    let of = match (w.next(), w.next().and_then(|m| m.parse::<f32>().ok())) {
        (Some("of"), Some(m)) if m >= 1.0 => m,
        _ => 12.0,
    };
    Some((n, of))
}

struct Run {
    code: Option<i32>,
    lines: Vec<String>,
}

/// Starts `command` in `folder` apart from the connection, with its output in a file, and reads that file until the
/// exit code is there. A lost connection is made again for as long as the radio answers within 90 seconds.
async fn run_command<R: Radio>(radio: &mut R, folder: &str, command: &str, step: &dyn Fn(&str, f32), from: f32, to: f32) -> Result<Run, Failure> {
    let t = format!("{}{TMP}", radio.root());
    must(radio, &format!("mkdir -p {t} && rm -f {t}/out {t}/rc {t}/rc.new {t}/pid"), None, 30, "Getting ready").await?;
    // rc is renamed into place, so it is never read half written
    let start = format!("( trap '' HUP PIPE; cd {folder} && {command} > {t}/out 2>&1; echo $? > {t}/rc.new; mv {t}/rc.new {t}/rc ) > /dev/null 2>&1 < /dev/null & echo $! > {t}/pid");
    // when this fails, the start may or may not have reached the radio: the files there tell
    let _ = radio.exec(&start, None, 20, &|_| false).await;
    let begin = Instant::now();
    let mut heard = Instant::now();
    let mut lines: Vec<String> = Vec::new();
    let mut connected = true;
    while begin.elapsed() < Duration::from_secs(45 * 60) && heard.elapsed() < Duration::from_secs(90) {
        if !connected {
            connected = radio.reconnect().await.is_ok();
        }
        if connected {
            // the exit code first, then the output: an output read after the code is complete
            match radio.exec(&format!("echo \"rc=`cat {t}/rc 2>/dev/null`\"; cat {t}/out 2>/dev/null; exit 0"), None, 15, &|_| false).await {
                Ok((Some(0), out)) => {
                    heard = Instant::now();
                    let all = String::from_utf8_lossy(&out).to_string();
                    let mut it = all.lines();
                    let code = it.next().unwrap_or("").trim_start_matches("rc=").trim().to_string();
                    lines = it.map(|l| l.to_string()).collect();
                    if !code.is_empty() {
                        return Ok(Run { code: code.parse().ok(), lines });
                    }
                    if let Some((n, of)) = progress(&lines) {
                        step(&format!("Working (step {} of {}).", n, of), from + (to - from) * (n / of).min(1.0));
                    }
                }
                _ => connected = false,
            }
        }
        tokio::time::sleep(Duration::from_secs(1)).await;
    }
    Ok(Run { code: None, lines })
}

/// Copies `files` to `folder` on the radio, each at its path, and reads each back by md5.
async fn copy_small<R: Radio>(radio: &mut R, folder: &str, files: &[File]) -> Result<(), Failure> {
    for f in files {
        let to = format!("{folder}/{}", f.path);
        let parent = to.rsplit_once('/').map(|(p, _)| p.to_string()).unwrap_or_default();
        must(radio, &format!("mkdir -p {} && cat > {}", q(&parent), q(&to)), Some(&f.bytes), 300, "Copying the package").await?;
        let back = must(radio, &format!("md5sum {} | cut -c1-32", q(&to)), None, 60, "Reading the copy").await?;
        if text(&back) != f.md5 {
            return Err(Failure::Other("The copy on the radio differs from the package. Nothing was changed; try again.".to_string()));
        }
    }
    Ok(())
}

/// Puts a group of the package's files where the installer asked for them, as one archive, reads them back by md5
/// and sends again one by one whatever did not arrive whole.
async fn copy_group<R: Radio>(radio: &mut R, folder: &str, files: &[File], step: &dyn Fn(&str, f32)) -> Result<(), Failure> {
    let as_radio: Vec<PackageFile> = files.iter().map(|f| PackageFile { path: format!("/{}", f.path), md5: f.md5.clone(), bytes: f.bytes.clone() }).collect();
    let paths: Vec<&str> = as_radio.iter().map(|f| f.path.as_str()).collect();
    let have = md5s(radio, folder, &paths).await?;
    let todo: Vec<&PackageFile> = as_radio.iter().filter(|f| have.get(&f.path) != Some(&f.md5)).collect();
    if !todo.is_empty() {
        step("Copying the package to the radio.", 0.30);
        let archive = tar_of(&todo).map_err(Failure::Other)?;
        must(radio, &format!("mkdir -p {d} && cd {d} && tar -x -f -", d = q(folder)), Some(&archive), 900, "Copying the package").await?;
    }
    step("Checking the copy on the radio.", 0.40);
    for round in 0..2 {
        let have = md5s(radio, folder, &paths).await?;
        let wrong: Vec<&PackageFile> = as_radio.iter().filter(|f| have.get(&f.path) != Some(&f.md5)).collect();
        if wrong.is_empty() {
            return Ok(());
        }
        if round == 1 {
            break;
        }
        for f in wrong {
            let to = format!("{folder}{}", f.path);
            let parent = to.rsplit_once('/').map(|(p, _)| p.to_string()).unwrap_or_default();
            must(radio, &format!("mkdir -p {} && cat > {}.part && mv {}.part {}", q(&parent), q(&to), q(&to), q(&to)), Some(&f.bytes), 300, "Copying the package").await?;
        }
    }
    Err(Failure::Other("The copy on the radio does not match the package. Nothing more was changed; try again.".to_string()))
}

/// Gets the installer ready on the radio: the kept one when it is there, else the package's first files in the RAM
/// disk. Gives the folder to run in and the command.
async fn prepare<R: Radio>(radio: &mut R, job: &Job<'_>, step: &dyn Fn(&str, f32)) -> Result<(String, String), Failure> {
    let t = format!("{}{TMP}", radio.root());
    if let Some(kept) = &job.kept {
        let on_radio = format!("{}{kept}", radio.root());
        let (_, out) = radio.exec(&format!("[ -f {} ] && echo yes", q(&on_radio)), None, 20, &|_| false).await?;
        if text(&out) == "yes" {
            must(radio, &format!("rm -rf {t} && mkdir -m 700 {t}"), None, 30, "Making a folder in the radio's memory").await?;
            return Ok((t, with_kept(&job.command, &on_radio)));
        }
    }
    let Some(opened) = job.opened else {
        return Err(Failure::Other("This needs the package. Put it in the packages folder and select it.".to_string()));
    };
    let first = opened.groups.get("first").map(|f| f.as_slice()).unwrap_or(&[]);
    step("Copying the package to the radio's memory.", 0.04);
    // the copy, and the same again to spare for the installer's own work; /tmp is a RAM disk, df says nothing useful
    // for it, so the memory itself is read ("Cached" holds the RAM disk)
    let need_kb = (first.iter().map(|f| f.bytes.len()).sum::<usize>() * 2 / 1024) as u64;
    let out = must(radio, "awk '/^(MemFree|Buffers):/ { k += $2 } END { print k }' /proc/meminfo", None, 20, "Reading the free memory").await?;
    match text(&out).parse::<u64>() {
        Ok(free) if free >= need_kb => {}
        Ok(free) => return Err(Failure::Other(format!("Not enough free memory on the radio ({} KB of {} KB). Restart it and try again.", free, need_kb))),
        Err(_) => return Err(Failure::Other("The radio's free memory could not be read. Nothing was changed.".to_string())),
    }
    must(radio, &format!("rm -rf {t} && mkdir -m 700 {t} && mkdir {t}/p"), None, 30, "Making a folder in the radio's memory").await?;
    copy_small(radio, &format!("{t}/p"), first).await?;
    Ok((format!("{t}/p"), job.command.clone()))
}

/// Runs the job on `radio` to its end; `pc` is the folder on this PC for the copies of what the installer removed or
/// replaced (one folder per round when the installer asks for a restart in between).
pub async fn run_on<R: Radio>(radio: &mut R, job: &Job<'_>, pc: &Path, step: &dyn Fn(&str, f32)) -> Result<Report, Failure> {
    let t = format!("{}{TMP}", radio.root());
    if still_running(radio).await? {
        return Err(Failure::Other("An installer from before is still running on this radio. Wait a minute and try again.".to_string()));
    }
    wait_settled(radio, 0.03, step).await?;
    let (mut folder, mut command) = prepare(radio, job, step).await?;
    let mut sent: Vec<String> = Vec::new();
    let mut restarts = 0;
    let mut report = Report::default();
    loop {
        let from = if sent.is_empty() { 0.10 } else { 0.45 };
        step("Working. Leave the radio switched on.", from);
        let run = run_command(radio, &folder, &command, step, from, 0.80).await?;
        match run.code {
            Some(0) => {
                step("Keeping copies of what was replaced on this PC.", 0.82);
                let to = if restarts == 0 { pc.to_path_buf() } else { pc.join((restarts + 1).to_string()) };
                let (saved, links) = save_pulled(radio, &run.lines, &to).await?;
                report.saved += saved;
                report.links += links;
                report.lines = run.lines;
                let _ = radio.exec(&format!("rm -rf {t}"), None, 30, &|_| false).await;
                if job.restart_after {
                    radio.restart(step).await?;
                }
                return Ok(report);
            }
            // the installer is ready for the rest of the package: that group goes where it says, once
            Some(5) => {
                let (group, to) = need(&run.lines).ok_or_else(|| Failure::Other("The installer asked for files without saying which. Nothing more was changed.".to_string()))?;
                let files = job.opened.and_then(|o| o.groups.get(&group)).filter(|_| !sent.contains(&group));
                let Some(files) = files else {
                    return Err(Failure::Other("The installer asked for files the package does not name. Nothing more was changed.".to_string()));
                };
                copy_group(radio, &format!("{}{to}", radio.root()), files, step).await?;
                sent.push(group);
            }
            // a restart, then the same command again; the RAM disk is empty after it
            Some(4) if restarts < 2 => {
                let (saved, links) = save_pulled(radio, &run.lines, &pc.join((restarts + 1).to_string())).await?;
                report.saved += saved;
                report.links += links;
                restarts += 1;
                radio.restart(step).await?;
                wait_settled(radio, 0.45, step).await?;
                (folder, command) = prepare(radio, job, step).await?;
            }
            Some(1) => return Err(stopped(&run.lines)),
            Some(3) => return Err(Failure::PartWay),
            Some(c) => return Err(Failure::Other(format!("The installer ended unexpectedly (code {c}). Search again."))),
            None => return Err(Failure::Other("The connection to the radio was lost. Search again to see what the radio has now.".to_string())),
        }
    }
}

/// Runs the job on the radio at `address` (the radio read before: `expected`). Also returns the radio read afterward.
/// Blocks for up to several minutes; call it from a background thread.
pub fn run(address: Ipv4Addr, password: &str, expected: &Identity, job: &Job<'_>, pc: &Path, step: &dyn Fn(&str, f32)) -> Result<(Report, Option<Identity>), Failure> {
    block(over_ssh(address, password, expected, async |r: &mut SshRadio| run_on(r, job, pc, step).await))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_kept_installer_takes_the_scripts_place() {
        assert_eq!(with_kept("sh install.sh --uninstall --keep-volume", "/etc/standaloneradioapps/install.sh"), "sh '/etc/standaloneradioapps/install.sh' --uninstall --keep-volume");
        // a command that does not name the script is left as it is
        assert_eq!(with_kept("sh other.sh", "/etc/ar6000/install.sh"), "sh other.sh");
    }

    #[test]
    fn the_installers_lines_are_read() {
        let l = |s: &[&str]| s.iter().map(|x| x.to_string()).collect::<Vec<_>>();
        assert_eq!(need(&l(&["STEP 3 volume", "NEED payload /mnt/sbdata/.standaloneradioapps"])), Some(("payload".to_string(), "/mnt/sbdata/.standaloneradioapps".to_string())));
        assert_eq!(need(&l(&["NEED payload ../etc"])), None);
        assert_eq!(need(&l(&["nothing"])), None);
        assert_eq!(progress(&l(&["STEP 7 applet tree"])), Some((7.0, 12.0)));
        assert_eq!(progress(&l(&["STEP 2 of 5 copying"])), Some((2.0, 5.0)));
        assert_eq!(progress(&l(&["no step"])), None);
    }
}
