// lib.rs - radiofind: finds UE Smart Radio and Squeezebox Radio units on the local network without needing SSH: a sweep that makes the system (Windows or Linux) learn every neighbor's hardware address, the neighbors whose address has Logitech's prefix (00:04:20), a "get_ip" discovery query to each to confirm it is a radio, and a test of whether its Remote Login (SSH, port 22) answers. Nothing here changes a radio.
use std::io::Read;
use std::net::{IpAddr, Ipv4Addr, SocketAddr, TcpStream, UdpSocket};
use std::time::{Duration, Instant};

/// The Squeezebox discovery port (UDAP).
pub const UDAP_PORT: u16 = 17784;
/// Hardware addresses of Logitech's radios begin with these three bytes.
pub const LOGITECH_PREFIX: [u8; 3] = [0x00, 0x04, 0x20];

#[derive(Clone, Debug)]
pub struct Radio {
    pub address: Ipv4Addr,
    pub hardware: [u8; 6],
    /// The radio answered a discovery query sent to its hardware address.
    pub answered_discovery: bool,
    /// Its Remote Login (SSH) port accepted a connection.
    pub remote_login: bool,
    /// The first line its SSH server sent, when Remote Login is on.
    pub ssh_banner: String,
}

impl Radio {
    pub fn hardware_text(&self) -> String {
        self.hardware.iter().map(|b| format!("{:02X}", b)).collect::<Vec<_>>().join(":")
    }
}

/// This PC's address on the network it reaches the internet through; no packet is sent.
pub fn local_address() -> Option<Ipv4Addr> {
    let s = UdpSocket::bind("0.0.0.0:0").ok()?;
    s.connect("192.0.2.1:9").ok()?;
    match s.local_addr().ok()?.ip() {
        IpAddr::V4(a) if !a.is_loopback() && !a.is_unspecified() => Some(a),
        _ => None,
    }
}

/// This PC's addresses, one for each network it is on, wired or wireless, the one of `local_address` first.
/// Asking only on the network that reaches the internet is not enough: a radio on a cable to the PC (its shared
/// connection, 192.168.137.x) never answers the radios' discovery question and is found by Windows' list alone, at
/// the end of the search. The addresses are the "Interface" lines of "arp -a", which Windows
/// prints for every network that has neighbors; nothing is sent. On other systems only the address of
/// `local_address` is given: the radios are asked on the network that reaches the internet.
pub fn local_addresses() -> Vec<Ipv4Addr> {
    #[cfg_attr(not(windows), allow(unused_mut))]
    let mut all: Vec<Ipv4Addr> = local_address().into_iter().collect();
    #[cfg(windows)]
    for a in interfaces_in(&arp_text()) {
        if !all.contains(&a) {
            all.push(a);
        }
    }
    all
}

/// The addresses of the lines of "arp -a" that name one of this PC's networks ("Interface: 192.0.2.10 --- 0x12";
/// the first word is in Windows' language, the rest is not).
#[cfg(any(windows, test))]
fn interfaces_in(arp: &str) -> Vec<Ipv4Addr> {
    let mut found = Vec::new();
    for line in arp.lines().filter(|l| l.contains(" --- 0x")) {
        if let Some(a) = line.split_whitespace().filter_map(|w| w.parse::<Ipv4Addr>().ok()).next() {
            if !a.is_loopback() && !a.is_unspecified() && !found.contains(&a) {
                found.push(a);
            }
        }
    }
    found
}

/// Which of this PC's addresses is on the network of `target` (the same first three numbers, as the sweep takes a
/// network to be); the first address when none is.
fn address_toward(locals: &[Ipv4Addr], target: Ipv4Addr) -> usize {
    locals.iter().position(|l| l.octets()[..3] == target.octets()[..3]).unwrap_or(0)
}

/// One socket for each of this PC's addresses. An unnamed port: the radio answers to the address and port the query
/// came from, and a program that opens the discovery port itself makes Windows Firewall ask the user for permission.
/// Each is bound to its address, so that a query to everyone leaves by that network and no other.
fn sockets(locals: &[Ipv4Addr], read_ms: u64) -> Vec<(Ipv4Addr, UdpSocket)> {
    let mut all = Vec::new();
    for a in locals {
        if let Ok(s) = UdpSocket::bind(SocketAddr::from((*a, 0))) {
            let _ = s.set_broadcast(true);
            let _ = s.set_read_timeout(Some(Duration::from_millis(read_ms)));
            all.push((*a, s));
        }
    }
    all
}

/// One empty datagram to every address of the local /24, so that Windows resolves each neighbor's hardware address.
fn sweep(local: Ipv4Addr) {
    if let Ok(s) = UdpSocket::bind("0.0.0.0:0") {
        let o = local.octets();
        for host in 1..=254u8 {
            if host != o[3] {
                let _ = s.send_to(&[0u8], SocketAddr::from((Ipv4Addr::new(o[0], o[1], o[2], host), 9)));
            }
        }
    }
}

/// The neighbors the system knows: (address, hardware address). On Windows they are read from "arp -a"; on Linux
/// from the kernel's own table, the file /proc/net/arp, which needs no program to be installed. A system with
/// neither knows none, and there a radio is found by its own answers only.
fn neighbors() -> Vec<(Ipv4Addr, [u8; 6])> {
    #[cfg(windows)]
    {
        neighbors_in_arp(&arp_text())
    }
    #[cfg(not(windows))]
    {
        neighbors_in_table(&std::fs::read_to_string("/proc/net/arp").unwrap_or_default())
    }
}

/// The neighbors in what Windows' "arp -a" prints: the lines that begin with an address and a hardware address.
#[cfg(any(windows, test))]
fn neighbors_in_arp(arp: &str) -> Vec<(Ipv4Addr, [u8; 6])> {
    let mut found = Vec::new();
    for line in arp.lines() {
        let mut parts = line.split_whitespace();
        let (Some(a), Some(m)) = (parts.next(), parts.next()) else { continue };
        let Ok(address) = a.parse::<Ipv4Addr>() else { continue };
        let bytes: Vec<u8> = m.split(|c| c == '-' || c == ':').filter_map(|h| u8::from_str_radix(h, 16).ok()).collect();
        if bytes.len() == 6 {
            found.push((address, [bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5]]));
        }
    }
    found
}

/// The neighbors in Linux's /proc/net/arp: a heading, then a line for each neighbor with its address first and its
/// hardware address fourth. A neighbor the kernel has asked for and not heard from has a hardware address of zeros
/// and is left out.
#[cfg(any(not(windows), test))]
fn neighbors_in_table(table: &str) -> Vec<(Ipv4Addr, [u8; 6])> {
    let mut found = Vec::new();
    for line in table.lines() {
        let mut parts = line.split_whitespace();
        let (Some(a), Some(m)) = (parts.next(), parts.nth(2)) else { continue };
        let (Ok(address), Some(hardware)) = (a.parse::<Ipv4Addr>(), parse_hardware(m)) else { continue };
        if hardware != [0u8; 6] {
            found.push((address, hardware));
        }
    }
    found
}

/// What "arp -a" prints; empty when it could not be run.
#[cfg(windows)]
fn arp_text() -> String {
    use std::os::windows::process::CommandExt;
    let mut cmd = std::process::Command::new("arp");
    cmd.arg("-a");
    cmd.creation_flags(0x0800_0000); // no console window
    cmd.output().map(|out| String::from_utf8_lossy(&out.stdout).to_string()).unwrap_or_default()
}

/// The discovery query "get_ip" for one hardware address (the layout is the radio's own jive/net/Udap.lua).
fn get_ip_query(dest: &[u8; 6], seq: u16) -> Vec<u8> {
    let mut q = vec![0x00, 0x01];
    q.extend_from_slice(dest);
    q.extend_from_slice(&[0x00, 0x01]);
    q.extend_from_slice(&[0x02, 0x00, 0x00, 0x00, 0x00, 0x01]); // a locally administered source address
    q.extend_from_slice(&seq.to_be_bytes());
    q.extend_from_slice(&[0xC0, 0x01, 0x01, 0x00, 0x01, 0x00, 0x01, 0x00, 0x02]);
    q
}

/// The discovery query "discover" to every radio at once (27 bytes, the only length the radio answers). A radio
/// answers it only while it is not connected to a music source, so it finds a radio fresh out of the box; a radio in
/// use is found by "get_ip" to its own hardware address instead.
fn discover_query(seq: u16) -> Vec<u8> {
    let mut q = vec![0x01, 0x01];
    q.extend_from_slice(&[0u8; 6]);
    q.extend_from_slice(&[0x00, 0x01]);
    q.extend_from_slice(&[0x02, 0x00, 0x00, 0x00, 0x00, 0x01]);
    q.extend_from_slice(&seq.to_be_bytes());
    q.extend_from_slice(&[0xC0, 0x01, 0x01, 0x00, 0x01, 0x00, 0x01, 0x00, 0x01]);
    q
}

/// The hardware address of the radio that sent this discovery answer (flag 0 at byte 20, the sender at bytes 10 to
/// 15), when it is one of Logitech's; None for anything else, a query included.
fn answer_hardware(buf: &[u8]) -> Option<[u8; 6]> {
    if buf.len() < 27 || buf[20] != 0 || buf[10..13] != LOGITECH_PREFIX {
        return None;
    }
    Some([buf[10], buf[11], buf[12], buf[13], buf[14], buf[15]])
}

/// A hardware address written as six hex pairs ("00:04:20:AA:BB:CC", any of ":" or "-" between them).
pub fn parse_hardware(text: &str) -> Option<[u8; 6]> {
    let bytes: Vec<u8> = text.trim().split(|c| c == '-' || c == ':').map(|h| u8::from_str_radix(h, 16)).collect::<Result<_, _>>().ok()?;
    if bytes.len() != 6 {
        return None;
    }
    Some([bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5]])
}

/// Whether the SSH port accepts a connection, and the server's first line.
fn remote_login(address: Ipv4Addr) -> (bool, String) {
    // Two tries of three seconds: the radio's processor is slow, and one short try said "off" for a radio whose
    // Remote Login was on. A wrong "off" sends the user to the radio's menu for nothing.
    let attempt = || TcpStream::connect_timeout(&SocketAddr::from((address, 22)), Duration::from_millis(3000));
    match attempt().or_else(|_| attempt()) {
        Ok(mut s) => {
            let _ = s.set_read_timeout(Some(Duration::from_millis(1500)));
            let mut buf = [0u8; 128];
            let n = s.read(&mut buf).unwrap_or(0);
            let line = String::from_utf8_lossy(&buf[..n]).lines().next().unwrap_or("").trim().to_string();
            (true, line)
        }
        Err(_) => (false, String::new()),
    }
}

/// Looks at one address the user typed: its hardware address if Windows knows it, and whether Remote Login answers.
/// The address is taken as a radio's as typed; `answered_discovery` stays false.
pub fn probe(address: Ipv4Addr) -> Radio {
    let (on, banner) = remote_login(address);
    let hardware = neighbors().into_iter().find(|(a, _)| *a == address).map(|(_, m)| m).unwrap_or([0; 6]);
    Radio { address, hardware, answered_discovery: false, remote_login: on, ssh_banner: banner }
}


/// Finds the radios on the local network. Takes about five seconds. The sweep makes Windows learn every neighbor's
/// hardware address; without it only radios this PC had already talked to were found. The sweep followed by the
/// queries below hung the Wi-Fi of a radio that was sending a lot of data: a credit deadlock in
/// the radio's Wi-Fi driver, corrected in the Wi-Fi package 2.2.1.376_hf and tested with this sweep running.
pub fn find() -> Result<Vec<Radio>, String> {
    find_known(&[])
}

/// As `find`, and the radios are also asked themselves. `known` is the radios seen before, by hardware
/// address, each with the address it last had when that is known: each is sent "get_ip" at that address and to the
/// whole network, which the radio answers from its own address whatever Windows knows of it. At its own address a
/// radio answered 30 askings of 30; an asking to the whole network, 28 and 22 of 30 (two radios: the access
/// point sends such a query once, and a radio's Wi-Fi misses it while it looks at other
/// channels), so the last address is what makes the search sure, and the query to everyone finds a radio whose
/// address has changed. Windows' list of neighbors alone is not enough: a radio that had been
/// off stays out of it after it comes back, because Windows has marked its address unreachable, and the sweep's one
/// datagram among 253 does not make it ask again (the address stays "Unreachable" with the radio on, and
/// the radio is found again at once by a single datagram sent on its own).
pub fn find_known(known: &[([u8; 6], Option<Ipv4Addr>)]) -> Result<Vec<Radio>, String> {
    search(known, true, &[])
}

/// As `find_known`, for the caller that has already taken up the radios of `checked` (by hardware address, from
/// `ask_known`): their Remote Login is not tried again here.
pub fn find_rest(known: &[([u8; 6], Option<Ipv4Addr>)], checked: &[[u8; 6]]) -> Result<Vec<Radio>, String> {
    search(known, true, checked)
}

/// The radios found before that answer now, in well under a second: one asking, and a second only when a
/// radio with a last address has not answered. Nothing is taken from Windows and Remote Login is not tried
/// (`remote_login` stays false: see `login_at`), so the caller can list these at once and go on to `find_rest` for
/// the radios it has not met.
pub fn ask_known(known: &[([u8; 6], Option<Ipv4Addr>)]) -> Result<Vec<Radio>, String> {
    let s = sockets(&local_addresses(), 20);
    if s.is_empty() {
        return Err("this PC has no network address".to_string());
    }
    let mut radios: Vec<Radio> = Vec::new();
    let mut seq = 0u16;
    for _ in 0..2 {
        ask(&s, known, &radios, &mut seq);
        listen(&s, 350, &mut radios);
        if known.iter().filter(|(_, a)| a.is_some()).all(|(m, _)| radios.iter().any(|r| r.hardware == *m)) {
            break;
        }
    }
    radios.sort_by_key(|r| r.address);
    Ok(radios)
}

/// Whether Remote Login answers at an address, and the server's first line.
pub fn login_at(address: Ipv4Addr) -> (bool, String) {
    remote_login(address)
}

/// Only the asking of `find_known`, without Windows' list of neighbors: for checking that a known radio is found
/// by its own answer alone.
pub fn find_asked(known: &[([u8; 6], Option<Ipv4Addr>)]) -> Result<Vec<Radio>, String> {
    search(known, false, &[])
}

fn listed(radios: &mut Vec<Radio>, from: Vec<(Ipv4Addr, [u8; 6])>) {
    for (a, m) in from {
        if m[..3] == LOGITECH_PREFIX && !radios.iter().any(|r| r.hardware == m) {
            radios.push(Radio { address: a, hardware: m, answered_discovery: false, remote_login: false, ssh_banner: String::new() });
        }
    }
}

/// One asking: "discover" to everyone, "get_ip" to everyone for each hardware address, and "get_ip" straight to
/// each address a radio is known at (the one it last had, and the one Windows lists it at).
fn ask(s: &[(Ipv4Addr, UdpSocket)], known: &[([u8; 6], Option<Ipv4Addr>)], radios: &[Radio], seq: &mut u16) {
    let everyone = SocketAddr::from((Ipv4Addr::BROADCAST, UDAP_PORT));
    let locals: Vec<Ipv4Addr> = s.iter().map(|(a, _)| *a).collect();
    // a query to everyone goes out on every network this PC is on, one after the other without a wait, so
    // that a second network adds no time; a query to one radio leaves from the PC's address on that radio's network
    let to_everyone = |q: &[u8]| {
        for (_, socket) in s {
            let _ = socket.send_to(q, everyone);
        }
    };
    *seq = seq.wrapping_add(1);
    to_everyone(&discover_query(*seq));
    let mut asked: Vec<[u8; 6]> = Vec::new();
    let mut at: Vec<([u8; 6], Ipv4Addr)> = Vec::new();
    for (m, a) in known.iter().map(|(m, a)| (m, *a)).chain(radios.iter().map(|r| (&r.hardware, Some(r.address)))) {
        if m[..3] != LOGITECH_PREFIX {
            continue;
        }
        if !asked.contains(m) {
            asked.push(*m);
        }
        if let Some(a) = a {
            if !at.contains(&(*m, a)) {
                at.push((*m, a));
            }
        }
    }
    for m in &asked {
        *seq = seq.wrapping_add(1);
        to_everyone(&get_ip_query(m, *seq));
        std::thread::sleep(Duration::from_millis(20));
    }
    for (m, a) in &at {
        *seq = seq.wrapping_add(1);
        let _ = s[address_toward(&locals, *a)].1.send_to(&get_ip_query(m, *seq), SocketAddr::from((*a, UDAP_PORT)));
        std::thread::sleep(Duration::from_millis(20));
    }
}

/// The answers that come within `ms`, put into the list: a radio already there is marked and takes the address it
/// answered from (Windows may still hold an older one); a radio not there is added.
fn listen(s: &[(Ipv4Addr, UdpSocket)], ms: u64, radios: &mut Vec<Radio>) {
    let end = Instant::now() + Duration::from_millis(ms);
    let mut buf = [0u8; 512];
    while Instant::now() < end {
        // each socket in turn; a socket waits its own short read time, so none is left unheard for long
        for (_, socket) in s {
            let Ok((n, from)) = socket.recv_from(&mut buf) else { continue };
            {
            let (Some(m), IpAddr::V4(a)) = (answer_hardware(&buf[..n]), from.ip()) else { continue };
            match radios.iter_mut().find(|r| r.hardware == m) {
                Some(r) => {
                    r.answered_discovery = true;
                    r.address = a;
                }
                None => radios.push(Radio { address: a, hardware: m, answered_discovery: true, remote_login: false, ssh_banner: String::new() }),
            }
            }
        }
    }
}

fn search(known: &[([u8; 6], Option<Ipv4Addr>)], with_neighbors: bool, checked: &[[u8; 6]]) -> Result<Vec<Radio>, String> {
    let locals = local_addresses();
    if locals.is_empty() {
        return Err("this PC has no network address".to_string());
    }
    let mut radios: Vec<Radio> = Vec::new();
    // on every network this PC is on (see `sockets`), not only the one that reaches the internet
    let all = sockets(&locals, 30);
    let socket = if all.is_empty() { None } else { Some(all) };
    // Three askings about 1.4 s apart, the answers taken in between. A query to everyone is sent once by the access
    // point, with no second try, and a radio's Wi-Fi does not listen for a second or so now and then: one asking
    // was missed 2 times in 15 by each radio, and four askings within a second no less (measured).
    let mut seq = 0u16;
    if let Some(s) = &socket {
        ask(s, known, &radios, &mut seq);
    }
    if with_neighbors {
        for local in &locals {
            sweep(*local);
        }
    }
    match &socket {
        Some(s) => listen(s, 1500, &mut radios),
        None => std::thread::sleep(Duration::from_millis(1500)),
    }
    if with_neighbors {
        listed(&mut radios, neighbors());
    }
    if let Some(s) = &socket {
        for _ in 0..2 {
            ask(s, known, &radios, &mut seq);
            listen(s, 1300, &mut radios);
        }
    }
    if with_neighbors {
        listed(&mut radios, neighbors()); // a neighbor Windows learned only after the first reading
    }
    // Remote Login is tried on all the radios at the same time (one after another, half a second
    // apart, every radio would add its own wait)
    std::thread::scope(|scope| {
        for r in radios.iter_mut().filter(|r| !checked.contains(&r.hardware)) {
            scope.spawn(move || {
                let (on, banner) = remote_login(r.address);
                r.remote_login = on;
                r.ssh_banner = banner;
            });
        }
    });
    radios.sort_by_key(|r| r.address);
    Ok(radios)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_queries_have_the_radios_layout() {
        let d = discover_query(7);
        assert_eq!(d.len(), 27); // the radio answers a "discover" of this length only
        assert_eq!(&d[..8], &[0x01, 0x01, 0, 0, 0, 0, 0, 0]); // to everyone
        assert_eq!(&d[16..], &[0x00, 0x07, 0xC0, 0x01, 0x01, 0x00, 0x01, 0x00, 0x01, 0x00, 0x01]);
        let g = get_ip_query(&[0x00, 0x04, 0x20, 1, 2, 3], 2);
        assert_eq!(g.len(), 27);
        assert_eq!(&g[..8], &[0x00, 0x01, 0x00, 0x04, 0x20, 1, 2, 3]);
        assert_eq!(&g[25..], &[0x00, 0x02]);
    }

    #[test]
    fn an_answer_names_its_radio_and_a_query_does_not() {
        // a "get_ip" answer as the radio builds it (Udap.lua, createGetIpResponse)
        let mut a = vec![0x00, 0x02, 0x02, 0, 0, 0, 0, 0x01, 0x00, 0x01, 0x00, 0x04, 0x20, 0xAA, 0xBB, 0xCC];
        a.extend_from_slice(&[0x00, 0x02, 0xC0, 0x01, 0x00, 0x00, 0x01, 0x00, 0x01, 0x00, 0x02, 0x05, 0x04, b'1', b'.', b'8', b'5']);
        assert_eq!(answer_hardware(&a), Some([0x00, 0x04, 0x20, 0xAA, 0xBB, 0xCC]));
        assert_eq!(answer_hardware(&get_ip_query(&[0x00, 0x04, 0x20, 1, 2, 3], 1)), None); // a query (flag 1)
        a[10] = 0x02;
        assert_eq!(answer_hardware(&a), None); // not one of Logitech's
        assert_eq!(answer_hardware(&a[..20]), None); // cut short
    }

    #[test]
    fn every_network_of_this_pc_is_read_from_the_arp_list() {
        // "arp -a" as Windows prints it with two networks, and in another language
        let arp = "\nInterface: 192.168.1.20 --- 0x12\n  Internet Address      Physical Address      Type\n  192.168.1.85          00-04-20-aa-bb-cc     dynamic\n\nSchnittstelle: 192.168.137.1 --- 0x9\n  192.168.137.4         00-04-20-2c-a5-36     dynamisch\n\nInterface: 127.0.0.1 --- 0x1\n";
        assert_eq!(interfaces_in(arp), [Ipv4Addr::new(192, 168, 1, 20), Ipv4Addr::new(192, 168, 137, 1)]);
        assert!(interfaces_in("no such list").is_empty());
        // a radio is asked from this PC's address on the radio's own network; from the first when none fits
        let locals = [Ipv4Addr::new(192, 168, 1, 20), Ipv4Addr::new(192, 168, 137, 1)];
        assert_eq!(address_toward(&locals, Ipv4Addr::new(192, 168, 137, 4)), 1);
        assert_eq!(address_toward(&locals, Ipv4Addr::new(192, 168, 1, 85)), 0);
        assert_eq!(address_toward(&locals, Ipv4Addr::new(10, 0, 0, 9)), 0);
    }

    /// The neighbors, as Windows prints them and as Linux keeps them.
    #[test]
    fn the_neighbors_are_read_on_windows_and_on_linux() {
        let radio = (Ipv4Addr::new(192, 168, 1, 85), [0x00, 0x04, 0x20, 0xAA, 0xBB, 0xCC]);
        let router = (Ipv4Addr::new(192, 168, 1, 1), [0x10, 0x7B, 0x44, 0x01, 0x02, 0x03]);
        let arp = "\nInterface: 192.168.1.20 --- 0x12\n  Internet Address      Physical Address      Type\n  192.168.1.1           10-7b-44-01-02-03     dynamic\n  192.168.1.85          00-04-20-aa-bb-cc     dynamic\n  192.168.1.255         ff-ff-ff-ff-ff-ff     static\n";
        assert_eq!(neighbors_in_arp(arp)[..2], [router, radio]);
        // /proc/net/arp: the third line is an address that was asked for and never answered
        let table = "IP address       HW type     Flags       HW address            Mask     Device\n192.168.1.1      0x1         0x2         10:7b:44:01:02:03     *        wlan0\n192.168.1.40     0x1         0x0         00:00:00:00:00:00     *        wlan0\n192.168.1.85     0x1         0x2         00:04:20:aa:bb:cc     *        wlan0\n";
        assert_eq!(neighbors_in_table(table), [router, radio]);
        assert!(neighbors_in_table("").is_empty() && neighbors_in_table("no such table\n").is_empty());
    }

    #[test]
    fn hardware_addresses_are_read_in_both_writings() {
        assert_eq!(parse_hardware("00:04:20:AA:BB:CC"), Some([0x00, 0x04, 0x20, 0xAA, 0xBB, 0xCC]));
        assert_eq!(parse_hardware("00-04-20-2c-b4-b9\n"), Some([0x00, 0x04, 0x20, 0x2C, 0xB4, 0xB9]));
        assert_eq!(parse_hardware("00:04:20:26:7D"), None);
        assert_eq!(parse_hardware("Radio-1"), None);
    }
}
