// radiofind.rs - a command-line check of the finding code: prints the radios found on the local network, one line each
//   radiofind [--asked-only] [<hardware address>[@<address>] ...]    radios seen before, asked directly (at the
//   address when one is given); --asked-only leaves Windows' list of neighbors out, to show that a known radio is
//   found by its own answer
fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let known: Vec<([u8; 6], Option<std::net::Ipv4Addr>)> = args
        .iter()
        .filter_map(|a| {
            let (m, ip) = match a.split_once('@') {
                Some((m, ip)) => (m, ip.parse().ok()),
                None => (a.as_str(), None),
            };
            radiofind::parse_hardware(m).map(|m| (m, ip))
        })
        .collect();
    // --quick: only the first, quick asking of the radios found before (Remote Login is not tried, so it prints "off")
    let began = std::time::Instant::now();
    let found = if args.iter().any(|a| a == "--quick") {
        radiofind::ask_known(&known)
    } else if args.iter().any(|a| a == "--asked-only") {
        radiofind::find_asked(&known)
    } else {
        radiofind::find_known(&known)
    };
    println!("took {} ms", began.elapsed().as_millis());
    match found {
        Ok(radios) => {
            println!("radios found: {}", radios.len());
            for r in radios {
                println!(
                    "{}  {}  discovery answer: {}  Remote Login: {}  {}",
                    r.address,
                    r.hardware_text(),
                    if r.answered_discovery { "yes" } else { "no" },
                    if r.remote_login { "on" } else { "off" },
                    r.ssh_banner
                );
            }
        }
        Err(e) => println!("could not search: {}", e),
    }
}
