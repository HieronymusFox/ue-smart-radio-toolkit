// radiolink.rs - a command-line check of the connection code: logs in to the radio at the address given and prints what it is; with a second word (check, install, remove, reboot) it runs that action; "agent" puts the Toolkit's helper on the radio and checks it answers; "firmware-install <file>" installs a firmware file with nobody at the radio; "offer <file> <this PC's IPv4>" offers a firmware file to the radios on the network for their own Software Update menu and prints what happens. The password comes from the program named in the environment variable UESR_ASKPASS (it prints the password, as an SSH askpass helper does), or is the firmware's default; it is never printed here.
use std::process::Command;

fn main() {
    // "radiolink firmware <file>": opens and checks a firmware file; no radio is contacted
    if std::env::args().nth(1).as_deref() == Some("firmware") {
        match std::env::args().nth(2).map(|p| radiolink::firmware::open(std::path::Path::new(&p))) {
            Some(Ok(image)) => println!("GOOD {}: {} for {} revisions {:?}, {} bytes", image.file_name, image.name(), image.machine, image.revisions, image.size),
            Some(Err(why)) => println!("REFUSED: {}", why),
            None => println!("usage: radiolink firmware <file>"),
        }
        return;
    }
    // "radiolink offer <file> <this PC's IPv4> [--minutes N] [--name TEXT] [--radio ADDRESS]": offers the firmware to
    // the radios on the network (their Software Update menu lists it) and prints what happens; nothing is sent to a
    // radio unless a person picks the update on it
    if std::env::args().nth(1).as_deref() == Some("offer") {
        return offer();
    }
    let Some(address) = std::env::args().nth(1).and_then(|a| a.parse().ok()) else {
        println!("usage: radiolink <radio address> [check|install|remove|reboot]");
        return;
    };
    let password = match std::env::var("UESR_ASKPASS") {
        Ok(helper) => {
            let out = Command::new("cmd").args(["/c", &helper]).output().expect("the askpass helper could not be run");
            String::from_utf8_lossy(&out.stdout).trim().to_string()
        }
        Err(_) => radiolink::DEFAULT_PASSWORD.to_string(),
    };
    match radiolink::identify(address, &password) {
        Ok(id) => {
            println!("{:#?}", id);
            let step = |s: &str| println!("-- {}", s);
            let fw_step = |s: &str, p: f32| println!("-- {:3.0}% {}", p * 100.0, s);
            match std::env::args().nth(2).as_deref() {
                // the Toolkit's helper on the radio (one restart when it is missing); no firmware is installed
                Some("agent") => {
                    match radiolink::firmware::agent_check(address, &password, &id, &fw_step) {
                        Ok(()) => println!("AGENT ANSWERS"),
                        Err(why) => println!("AGENT FAILED: {}", why),
                    }
                    return;
                }
                // "radiolink <address> backup <data folder>": one full backup below <data folder>\Full Backup (reads only)
                Some("backup") => {
                    let Some(data) = std::env::args().nth(3) else { return println!("usage: radiolink <address> backup <data folder>") };
                    let when = std::env::args().nth(4).unwrap_or_else(|| "backup".to_string());
                    // for tests of Stop: UESR_STOP_WHEN is the start of a status line ("Reading mtd1_ubi.bin",
                    // "Verifying mtd1_ubi.bin"); the backup is stopped UESR_STOP_AFTER seconds (0 when not given)
                    // after the first status line that starts so
                    let stop_when = std::env::var("UESR_STOP_WHEN").ok().filter(|w| !w.is_empty());
                    let stop_after: u64 = std::env::var("UESR_STOP_AFTER").ok().and_then(|s| s.parse().ok()).unwrap_or(0);
                    let seen: std::cell::Cell<Option<std::time::Instant>> = std::cell::Cell::new(None);
                    let last = std::cell::RefCell::new(String::new());
                    let told = |s: &str, p: f32| {
                        // one line for each change of what is being done, not one for every packet
                        let first = s.lines().next().unwrap_or("").to_string();
                        if *last.borrow() != first {
                            println!("-- {:3.0}% {}", p * 100.0, s.replace('\n', " | "));
                            *last.borrow_mut() = first.clone();
                        }
                        if seen.get().is_none() && stop_when.as_deref().is_some_and(|w| first.starts_with(w)) {
                            seen.set(Some(std::time::Instant::now()));
                        }
                    };
                    let stopped = || seen.get().is_some_and(|t| t.elapsed().as_secs() >= stop_after);
                    let began = std::time::Instant::now();
                    match radiolink::backup::backup(address, &password, &id, std::path::Path::new(&data), &when, &told, &stopped) {
                        Ok(folder) => println!("BACKUP DONE: {} ({:?})", folder.display(), radiolink::backup::verify(&folder)),
                        Err(why) if why == radiolink::backup::STOPPED => println!("BACKUP STOPPED after {} s", began.elapsed().as_secs()),
                        Err(why) => println!("BACKUP FAILED: {}", why),
                    }
                    return;
                }
                // "radiolink <address> left": what a stopped or cut-short backup may have left on the radio (reads only)
                Some("left") => {
                    match radiolink::backup::left_on_radio(address, &password, &id) {
                        Ok(text) if text.trim().is_empty() => println!("NOTHING LEFT ON THE RADIO"),
                        Ok(text) => println!("LEFT ON THE RADIO:\n{}", text.trim_end()),
                        Err(why) => println!("LEFT FAILED: {}", why),
                    }
                    return;
                }
                // "radiolink <address> firmware-install <file>": the whole install with nobody at the radio
                Some("firmware-install") => {
                    let image = match std::env::args().nth(3).map(|p| radiolink::firmware::open(std::path::Path::new(&p))) {
                        Some(Ok(image)) => image,
                        Some(Err(why)) => return println!("REFUSED: {}", why),
                        None => return println!("usage: radiolink <address> firmware-install <file>"),
                    };
                    match radiolink::firmware::install(address, &password, &id, &image, &fw_step) {
                        Ok(after) => println!("INSTALLED {}\n{:#?}", image.version, after),
                        Err(why) => println!("INSTALL FAILED: {}", why),
                    }
                    return;
                }
                // "radiolink <address> state <package zip>": what the package's state script says about the radio
                // (read only: the script is sent on standard input, nothing is written)
                Some("state") => {
                    let Some(list) = std::env::args().nth(3).map(|p| radiolink::package::list_folder(std::path::Path::new(&p), "9999")) else {
                        return println!("usage: radiolink <address> state <folder of package zips>");
                    };
                    radiolink::set_state_scripts(list.iter().map(|l| (l.description.kind, l.state_script.clone(), l.description.slow)).collect());
                    let began = std::time::Instant::now();
                    match radiolink::identify(address, &password) {
                        Ok(id) => println!("READ IN {:.1} s\n{:#?}\n{:#?}", began.elapsed().as_secs_f32(), id.states, id.kept.keys().collect::<Vec<_>>()),
                        Err(e) => println!("could not read the radio: {}", e),
                    }
                    return;
                }
                // "radiolink <address> package <zip> install [n] | remove [option] <folder for copies>": the package's
                // own install (its item n, the first when not given) or Remove, through the engine
                Some("package") => {
                    let usage = "usage: radiolink <address> package <zip> install|remove <folder for copies> [item number | option]";
                    let (Some(zip), Some(what), Some(pc)) = (std::env::args().nth(3), std::env::args().nth(4), std::env::args().nth(5)) else { return println!("{usage}") };
                    let opened = match radiolink::package::open(std::path::Path::new(&zip)) {
                        Ok(o) => o,
                        Err(why) => return println!("REFUSED: {}", why),
                    };
                    let d = &opened.description;
                    let extra = std::env::args().nth(6);
                    let job = match (what.as_str(), &d.remove) {
                        ("install", _) => {
                            let n = extra.and_then(|e| e.parse::<usize>().ok()).unwrap_or(1);
                            let Some(item) = d.install.items.get(n.saturating_sub(1)) else { return println!("{usage}") };
                            radiolink::engine::Job { opened: Some(&opened), command: item.command.clone(), kept: None, restart_after: d.install.after == radiolink::package::After::Restart }
                        }
                        ("remove", Some(r)) => {
                            let command = r.run.replace("{option}", extra.as_deref().unwrap_or("")).trim().to_string();
                            radiolink::engine::Job { opened: Some(&opened), command, kept: Some(r.kept.clone()), restart_after: r.after == radiolink::package::After::Restart }
                        }
                        _ => return println!("{usage}"),
                    };
                    println!("RUNNING: {}", job.command);
                    match radiolink::engine::run(address, &password, &id, &job, std::path::Path::new(&pc), &fw_step) {
                        Ok((report, after)) => println!("DONE: {} copies kept, {} links\n{}\n{:#?}", report.saved, report.links, report.lines.join("\n"), after.map(|a| a.states)),
                        Err(why) => println!("FAILED: {}", why),
                    }
                    return;
                }
                Some("reboot") => {
                    match radiolink::wifi::reboot(address, &password, &id, &step) {
                        Ok(after) => println!("{:#?}", after),
                        Err(e) => println!("reboot: {}", e),
                    }
                    return;
                }
                _ => {}
            }
        }
        Err(e) => println!("could not read the radio: {}", e),
    }
}

/// The ports can be moved for a local test with UESR_OFFER_DISCOVERY_PORT, UESR_OFFER_SLIMPROTO_PORT,
/// UESR_OFFER_COMET_PORT and UESR_OFFER_FILE_PORT (not shown in the usage line).
fn offer() {
    let usage = "usage: radiolink offer <firmware file> <this PC's IPv4> [--minutes N] [--name TEXT] [--radio ADDRESS]";
    let args: Vec<String> = std::env::args().skip(2).collect();
    let (mut plain, mut minutes, mut name, mut radio) = (Vec::new(), 60u64, "UE Smart Radio Toolkit".to_string(), None);
    let mut i = 0;
    while i < args.len() {
        match args[i].as_str() {
            "--minutes" | "--name" | "--radio" if i + 1 < args.len() => {
                match args[i].as_str() {
                    "--minutes" => minutes = args[i + 1].parse().unwrap_or(minutes),
                    "--name" => name = args[i + 1].clone(),
                    _ => radio = args[i + 1].parse().ok(),
                }
                i += 2;
            }
            other => {
                plain.push(other.to_string());
                i += 1;
            }
        }
    }
    let (Some(file), Some(Ok(ip))) = (plain.first(), plain.get(1).map(|a| a.parse::<std::net::Ipv4Addr>())) else {
        return println!("{}", usage);
    };
    let image = match radiolink::firmware::open(std::path::Path::new(file)) {
        Ok(image) => image,
        Err(why) => return println!("REFUSED: {}", why),
    };
    let mut ports = radiolink::offer::Ports::default();
    let env_port = |key: &str, default: u16| std::env::var(key).ok().and_then(|v| v.parse().ok()).unwrap_or(default);
    ports.discovery = env_port("UESR_OFFER_DISCOVERY_PORT", ports.discovery);
    ports.slimproto = env_port("UESR_OFFER_SLIMPROTO_PORT", ports.slimproto);
    ports.comet = env_port("UESR_OFFER_COMET_PORT", ports.comet);
    ports.file = env_port("UESR_OFFER_FILE_PORT", ports.file);
    let mut offer = match radiolink::offer::start_with_ports(&image, ip, &name, radio, ports) {
        Ok(offer) => offer,
        Err(why) => return println!("FAILED: {}", why),
    };
    println!("OFFERING {} ({}) as \"{}\" at {} for {} minutes", image.name(), image.version, name, offer.url(), minutes);
    let started = std::time::Instant::now();
    let mut read = 0;
    while started.elapsed() < std::time::Duration::from_secs(minutes * 60) && offer.running() {
        std::thread::sleep(std::time::Duration::from_millis(200));
        for event in offer.events(read) {
            read += 1;
            println!("{:6.1}s {}", started.elapsed().as_secs_f32(), event);
        }
    }
    offer.stop();
    let status = offer.status();
    println!("STOPPED seen by {:?}, downloaded by {:?}, {} bytes sent", status.seen, status.downloaded, status.bytes_sent);
}
