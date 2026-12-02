// offer.rs - radiolink's part that offers one firmware image to the radios on the local network, so the update appears in the radio's own menu (Settings > Advanced > Software Update) and a person picks it there. It answers the radio's library search (UDP 3483), takes the radio's player connection (TCP 3483), answers the radio's JSON/Comet requests (TCP 9000) with the image's address as an optional update (firmwareUpgrade 0, never forced), and serves the image over HTTP (9001, or any free port). Nothing is written to a radio. A port of the parts of a Squeezebox server (discovery, slimproto, http, cometd, jive) that an update offer needs.
use crate::firmware::Image;
use serde_json::{json, Map, Value};
use std::collections::{HashMap, HashSet};
use std::io::ErrorKind;
use std::net::{IpAddr, Ipv4Addr, SocketAddr};
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};
use tokio::io::{AsyncReadExt, AsyncWriteExt};
use tokio::net::tcp::{OwnedReadHalf, OwnedWriteHalf};
use tokio::net::{TcpListener, TcpStream, UdpSocket};
use tokio::sync::mpsc;

/// The library's identity, the same as fwpush's: the radio keeps one server object per id.
const SERVER_UUID: &str = "6f1d2a54-8c3b-4e0f-9a71-2b5c7d9e4f10";
/// The version the library reports; high, so the radio never asks it to update itself.
const SERVER_VERSION: &str = "7.999.999";

const MAX_DATAGRAM: usize = 512;
const MAX_HEADER: usize = 16 * 1024;
const MAX_BODY: usize = 128 * 1024;
const READ_TIMEOUT: Duration = Duration::from_secs(15);
const HEARTBEAT: Duration = Duration::from_secs(20);
const LONG_POLL_TIMEOUT_MS: u64 = 60_000;
const SLIM_READ_TIMEOUT: Duration = Duration::from_secs(30);
const STRM_INTERVAL: Duration = Duration::from_secs(4);
const MAX_FRAME: usize = 64 * 1024;
const MAX_SESSIONS: usize = 128;
const MAX_SUBSCRIPTIONS: usize = 8;
const MAX_PENDING: usize = 32;
const SESSION_IDLE: Duration = Duration::from_secs(300);
const MAX_STREAMS: usize = 32;
const MAX_STREAMS_PER_IP: usize = 8;
const MAX_PLAYERS: usize = 64;
const MAX_CONNECTIONS: usize = 64;
const MAX_CONNECTIONS_PER_IP: usize = 8;
const FILE_BLOCK: usize = 64 * 1024;
const FILE_WRITE_TIMEOUT: Duration = Duration::from_secs(60);

/// The ports the offer listens on. The radio looks for libraries on 3483 and talks to the port the library names (the
/// JSON port, 9000 by custom); the image may be on any port, since its address goes to the radio whole.
#[derive(Clone, Copy, Debug)]
pub struct Ports {
    pub discovery: u16,
    pub slimproto: u16,
    pub comet: u16,
    pub file: u16,
}

impl Default for Ports {
    fn default() -> Self {
        Ports { discovery: 3483, slimproto: 3483, comet: 9000, file: 9001 }
    }
}

/// What happened, in order. Each one reads as a plain sentence through Display.
#[derive(Clone, Debug, PartialEq)]
pub enum Event {
    /// A radio searched for music libraries and was told about this one (once per address).
    Found(Ipv4Addr),
    /// A radio connected to the library.
    Connected(Ipv4Addr),
    /// A radio's player chose this library.
    PlayerJoined(Ipv4Addr),
    /// A radio's player left this library.
    PlayerLeft(Ipv4Addr),
    /// A radio asked whether there is a firmware update and was told about the image.
    Offered(Ipv4Addr),
    /// A radio started downloading the image (its size in bytes).
    DownloadStarted(Ipv4Addr, u64),
    /// Bytes sent so far, of the whole size; one at every tenth.
    DownloadProgress(Ipv4Addr, u64, u64),
    /// The whole image went to the radio.
    DownloadFinished(Ipv4Addr, u64),
    /// The download stopped part way (bytes sent, of the whole size).
    DownloadStopped(Ipv4Addr, u64, u64),
    /// Another address asked for the image while the offer is for one radio only.
    Refused(Ipv4Addr),
    /// The offer ended.
    Ended(String),
}

impl std::fmt::Display for Event {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        let pct = |a: u64, b: u64| if b == 0 { 0 } else { a * 100 / b };
        match self {
            Event::Found(a) => write!(f, "The radio at {} found this computer.", a),
            Event::Connected(a) => write!(f, "The radio at {} connected.", a),
            Event::PlayerJoined(a) => write!(f, "The radio at {} chose this computer as its library.", a),
            Event::PlayerLeft(a) => write!(f, "The radio at {} left this computer.", a),
            Event::Offered(a) => write!(f, "The radio at {} has seen the update.", a),
            Event::DownloadStarted(a, size) => write!(f, "The radio at {} is downloading the update ({} MB).", a, (size + 524_288) / 1_048_576),
            Event::DownloadProgress(a, sent, size) => write!(f, "The radio at {} has {}% of the update.", a, pct(*sent, *size)),
            Event::DownloadFinished(a, _) => write!(f, "The radio at {} has the whole update. It now checks it, writes it and restarts by itself.", a),
            Event::DownloadStopped(a, sent, size) => write!(f, "The radio at {} stopped downloading at {}%.", a, pct(*sent, *size)),
            Event::Refused(a) => write!(f, "The device at {} asked for the update and was turned away, because the update is offered to one radio only.", a),
            Event::Ended(why) => write!(f, "{}", why),
        }
    }
}

/// A summary for a window: which radios have seen the update, which are downloading it, which have it whole.
#[derive(Clone, Debug, Default)]
pub struct Status {
    pub seen: Vec<Ipv4Addr>,
    pub downloading: Vec<Ipv4Addr>,
    pub downloaded: Vec<Ipv4Addr>,
    pub bytes_sent: u64,
    pub running: bool,
}

/// A running offer. It stops on `stop()` or when dropped.
pub struct Offer {
    shared: Arc<Shared>,
    thread: Option<std::thread::JoinHandle<()>>,
}

#[derive(Clone)]
struct Player {
    id: String,
    address: String,
    model: String,
    model_name: String,
    uuid: String,
    firmware_version: String,
    revision: u32,
    connected: bool,
    power: bool,
    name: String,
}

struct Sub {
    channel: String,
    command: String,
    player: Option<String>,
    args: Vec<String>,
    refresh: Option<u64>,
    next: Instant,
}

struct Session {
    player_id: String,
    subs: Vec<Sub>,
    pending: Vec<Value>,
    streaming: bool,
    last: Instant,
    peer: Option<Ipv4Addr>,
}

struct Stream {
    conn: u64,
    tx: mpsc::UnboundedSender<Vec<u8>>,
    peer: Ipv4Addr,
}

#[derive(Default)]
struct State {
    players: Vec<Player>,
    sessions: HashMap<String, Session>,
    streams: HashMap<String, Stream>,
    found: HashSet<Ipv4Addr>,
}

#[derive(Default)]
struct Connections {
    total: usize,
    per_ip: HashMap<Ipv4Addr, usize>,
}

struct Shared {
    name: String,
    advertise: Ipv4Addr,
    comet_port: u16,
    url: String,
    url_path: String,
    data: Arc<Vec<u8>>,
    only_from: Option<Ipv4Addr>,
    state: Mutex<State>,
    events: Mutex<Vec<Event>>,
    connections: Mutex<Connections>,
    bytes_sent: AtomicU64,
    stop: AtomicBool,
    running: AtomicBool,
    counter: AtomicU64,
}

static NULL: Value = Value::Null;

fn field<'a>(v: &'a Value, key: &str) -> &'a Value {
    v.get(key).unwrap_or(&NULL)
}

/// Python's truth test, as the reference server applies it to JSON values.
fn truthy(v: &Value) -> bool {
    match v {
        Value::Null => false,
        Value::Bool(b) => *b,
        Value::Number(n) => n.as_f64().map(|f| f != 0.0).unwrap_or(true),
        Value::String(s) => !s.is_empty(),
        Value::Array(a) => !a.is_empty(),
        Value::Object(o) => !o.is_empty(),
    }
}

/// Python's str() of a JSON value, for the cases the radio sends.
fn py_str(v: &Value) -> String {
    match v {
        Value::String(s) => s.clone(),
        Value::Null => "None".to_string(),
        Value::Bool(b) => if *b { "True" } else { "False" }.to_string(),
        other => other.to_string(),
    }
}

/// `value or ""`, as a string.
fn str_or_empty(v: &Value) -> String {
    if truthy(v) { py_str(v) } else { String::new() }
}

/// `message.get("id") or ""`
fn id_or_empty(v: &Value) -> Value {
    if truthy(v) { v.clone() } else { Value::String(String::new()) }
}

fn is_mac(s: &str) -> bool {
    let b = s.as_bytes();
    b.len() == 17 && b.iter().enumerate().all(|(i, c)| if i % 3 == 2 { *c == b':' } else { c.is_ascii_digit() || (b'a'..=b'f').contains(c) })
}

/// The first "/xxxxxxxx/" (eight lowercase hex digits) in a channel name.
fn client_in_channel(s: &str) -> Option<String> {
    let b = s.as_bytes();
    (0..b.len().saturating_sub(9)).find_map(|i| {
        let hex = &b[i + 1..i + 9];
        (b[i] == b'/' && b[i + 9] == b'/' && hex.iter().all(|c| c.is_ascii_digit() || (b'a'..=b'f').contains(c))).then(|| s[i + 1..i + 9].to_string())
    })
}

fn http_date() -> String {
    const DAYS: [&str; 7] = ["Thu", "Fri", "Sat", "Sun", "Mon", "Tue", "Wed"];
    const MONTHS: [&str; 12] = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
    let secs = SystemTime::now().duration_since(UNIX_EPOCH).map(|d| d.as_secs()).unwrap_or(0);
    let days = (secs / 86400) as i64;
    let rem = secs % 86400;
    let z = days + 719_468;
    let era = z.div_euclid(146_097);
    let doe = z - era * 146_097;
    let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let day = doy - (153 * mp + 2) / 5 + 1;
    let month = if mp < 10 { mp + 3 } else { mp - 9 };
    let year = yoe + era * 400 + if month <= 2 { 1 } else { 0 };
    format!("{}, {:02} {} {} {:02}:{:02}:{:02} GMT", DAYS[(days % 7) as usize], day, MONTHS[(month - 1) as usize], year, rem / 3600, rem % 3600 / 60, rem % 60)
}

fn chunk(payload: &[u8]) -> Vec<u8> {
    let mut out = format!("{:X}\r\n", payload.len()).into_bytes();
    out.extend_from_slice(payload);
    out.extend_from_slice(b"\r\n");
    out
}

fn v4(addr: SocketAddr) -> Ipv4Addr {
    match addr.ip() {
        IpAddr::V4(a) => a,
        IpAddr::V6(a) => a.to_ipv4_mapped().unwrap_or(Ipv4Addr::UNSPECIFIED),
    }
}

/// The answer to a discovery packet: "E", then each requested field this library knows, as tag, length, value.
fn discovery_answer(request: &[u8], name: &str, advertise: Ipv4Addr, json_port: u16) -> Option<Vec<u8>> {
    if request.is_empty() || !matches!(request[0], b'e' | b'E') {
        return None;
    }
    let mut tags = Vec::new();
    let mut at = 1;
    while at + 5 <= request.len() {
        let tag: String = request[at..at + 4].iter().filter(|c| c.is_ascii()).map(|c| *c as char).collect();
        let len = request[at + 4] as usize;
        at += 5;
        if at + len > request.len() {
            break;
        }
        at += len;
        if !tag.is_empty() {
            tags.push(tag);
        }
    }
    if tags.is_empty() || request.len() > MAX_DATAGRAM {
        return None;
    }
    let mut out = vec![b'E'];
    for tag in tags {
        let value = match tag.as_str() {
            "IPAD" => advertise.to_string(),
            "NAME" => name.to_string(),
            "JSON" => json_port.to_string(),
            "VERS" => SERVER_VERSION.to_string(),
            "UUID" => SERVER_UUID.to_string(),
            _ => continue,
        };
        if value.len() > 255 {
            continue;
        }
        out.extend_from_slice(tag.as_bytes());
        out.push(value.len() as u8);
        out.extend_from_slice(value.as_bytes());
    }
    Some(out)
}

/// The radio ignores a library's offer of a baby image older than 7.7.3 r16667 (SlimServer.lua,
/// _isBabyUpgradeOlderThanSRtoSBMigrationFirmware).
fn radio_would_ignore(image: &Image) -> bool {
    if image.machine != "baby" {
        return false;
    }
    let Some((number, rev)) = image.version.split_once(" r") else { return false };
    let parts: Vec<u64> = number.split('.').filter_map(|p| p.parse().ok()).collect();
    let rev: u64 = rev.chars().take_while(|c| c.is_ascii_digit()).collect::<String>().parse().unwrap_or(0);
    parts.len() == 3 && (parts[0], parts[1], parts[2], rev) < (7, 7, 3, 16667)
}

fn port_error(e: std::io::Error, ip: Ipv4Addr, port: u16) -> String {
    match e.kind() {
        ErrorKind::AddrInUse => format!("Another program on this PC is using port {}, such as a music server. Close it and try again.", port),
        ErrorKind::AddrNotAvailable => format!("This PC does not have the address {}. Pick this PC's address on the radio's network and try again.", ip),
        ErrorKind::PermissionDenied => format!("Windows did not let the Toolkit use port {}. Another program may be holding it. Close it and try again.", port),
        _ => format!("The Toolkit could not open port {} ({}).", port, e),
    }
}

impl Offer {
    /// The image's address as the radio is told it.
    pub fn url(&self) -> &str {
        &self.shared.url
    }

    /// The events from number `from` on (0 for all of them); the caller keeps the count it has read.
    pub fn events(&self, from: usize) -> Vec<Event> {
        let events = self.shared.events.lock().unwrap();
        events.get(from..).map(|e| e.to_vec()).unwrap_or_default()
    }

    pub fn running(&self) -> bool {
        self.shared.running.load(Ordering::SeqCst)
    }

    pub fn status(&self) -> Status {
        let mut status = Status { bytes_sent: self.shared.bytes_sent.load(Ordering::SeqCst), running: self.running(), ..Default::default() };
        let add = |list: &mut Vec<Ipv4Addr>, a: Ipv4Addr| {
            if !list.contains(&a) {
                list.push(a)
            }
        };
        for event in self.shared.events.lock().unwrap().iter() {
            match event {
                Event::Offered(a) => add(&mut status.seen, *a),
                Event::DownloadStarted(a, _) => {
                    add(&mut status.downloading, *a);
                    status.downloaded.retain(|x| x != a);
                }
                Event::DownloadFinished(a, _) => {
                    status.downloading.retain(|x| x != a);
                    add(&mut status.downloaded, *a);
                }
                Event::DownloadStopped(a, _, _) => status.downloading.retain(|x| x != a),
                _ => {}
            }
        }
        status
    }

    /// Closes every port and waits for the offer's thread to end.
    pub fn stop(&mut self) {
        self.shared.stop.store(true, Ordering::SeqCst);
        if let Some(thread) = self.thread.take() {
            let _ = thread.join();
        }
    }
}

impl Drop for Offer {
    fn drop(&mut self) {
        self.stop();
    }
}

/// Offers `image` on the standard ports. `bind_ip` is this PC's address on the radio's network; `name` is the library
/// name the radio shows; with `only_from`, the image itself goes to that address only. The error is a whole sentence.
pub fn start(image: &Image, bind_ip: Ipv4Addr, name: &str, only_from: Option<Ipv4Addr>) -> Result<Offer, String> {
    start_with_ports(image, bind_ip, name, only_from, Ports::default())
}

/// As `start`, on the ports given. When the image's port is taken, any free port is used instead.
pub fn start_with_ports(image: &Image, bind_ip: Ipv4Addr, name: &str, only_from: Option<Ipv4Addr>, ports: Ports) -> Result<Offer, String> {
    let file_name = image.radio_name().ok_or("This firmware file does not say which build it is, so the radio would not list it.")?;
    if radio_would_ignore(image) {
        return Err("The radio does not list firmware older than 7.7.3 r16667 offered from a computer, so it would not show this one.".to_string());
    }
    if bind_ip.is_unspecified() || bind_ip.is_broadcast() || bind_ip.is_multicast() {
        return Err("Pick this PC's address on the radio's network and try again.".to_string());
    }
    let name = name.trim();
    if name.is_empty() || name.len() > 255 {
        return Err("The name the radio shows for this computer must be 1 to 255 characters long.".to_string());
    }
    let udp = std::net::UdpSocket::bind((bind_ip, ports.discovery)).map_err(|e| port_error(e, bind_ip, ports.discovery))?;
    let slim = std::net::TcpListener::bind((bind_ip, ports.slimproto)).map_err(|e| port_error(e, bind_ip, ports.slimproto))?;
    let comet = std::net::TcpListener::bind((bind_ip, ports.comet)).map_err(|e| port_error(e, bind_ip, ports.comet))?;
    let file = match std::net::TcpListener::bind((bind_ip, ports.file)) {
        Ok(l) => l,
        Err(e) if matches!(e.kind(), ErrorKind::AddrInUse | ErrorKind::PermissionDenied) => std::net::TcpListener::bind((bind_ip, 0)).map_err(|e| port_error(e, bind_ip, 0))?,
        Err(e) => return Err(port_error(e, bind_ip, ports.file)),
    };
    let setup = |e: std::io::Error| format!("The Toolkit could not set up the network ports ({}).", e);
    udp.set_broadcast(true).map_err(setup)?;
    for nonblocking in [udp.set_nonblocking(true), slim.set_nonblocking(true), comet.set_nonblocking(true), file.set_nonblocking(true)] {
        nonblocking.map_err(setup)?;
    }
    let file_port = file.local_addr().map_err(setup)?.port();
    let url_path = format!("/firmware/{}", file_name);
    let shared = Arc::new(Shared {
        name: name.to_string(),
        advertise: bind_ip,
        comet_port: ports.comet,
        url: format!("http://{}:{}{}", bind_ip, file_port, url_path),
        url_path,
        data: image.data.clone(),
        only_from,
        state: Mutex::new(State::default()),
        events: Mutex::new(Vec::new()),
        connections: Mutex::new(Connections::default()),
        bytes_sent: AtomicU64::new(0),
        stop: AtomicBool::new(false),
        running: AtomicBool::new(true),
        counter: AtomicU64::new(0),
    });
    let runtime = tokio::runtime::Builder::new_current_thread().enable_all().build().map_err(setup)?;
    let (udp, slim, comet, file) = {
        let _inside = runtime.enter();
        (UdpSocket::from_std(udp).map_err(setup)?, TcpListener::from_std(slim).map_err(setup)?, TcpListener::from_std(comet).map_err(setup)?, TcpListener::from_std(file).map_err(setup)?)
    };
    let worker = shared.clone();
    let thread = std::thread::Builder::new()
        .name("firmware-offer".to_string())
        .spawn(move || {
            runtime.block_on(async {
                tokio::spawn(discovery(worker.clone(), udp));
                tokio::spawn(accept(worker.clone(), slim, Kind::Slim));
                tokio::spawn(accept(worker.clone(), comet, Kind::Comet));
                tokio::spawn(accept(worker.clone(), file, Kind::File));
                tokio::spawn(refresher(worker.clone()));
                while !worker.stop.load(Ordering::SeqCst) {
                    tokio::time::sleep(Duration::from_millis(200)).await;
                }
            });
            drop(runtime);
            worker.running.store(false, Ordering::SeqCst);
            worker.note(Event::Ended("The update is no longer offered.".to_string()));
        })
        .map_err(|e| format!("The Toolkit could not start the offer ({}).", e))?;
    Ok(Offer { shared, thread: Some(thread) })
}

#[derive(Clone, Copy)]
enum Kind {
    Slim,
    Comet,
    File,
}

/// One TCP connection counted against the limits; released when dropped.
struct Slot {
    shared: Arc<Shared>,
    ip: Ipv4Addr,
}

impl Drop for Slot {
    fn drop(&mut self) {
        let mut c = self.shared.connections.lock().unwrap();
        c.total = c.total.saturating_sub(1);
        if let Some(n) = c.per_ip.get_mut(&self.ip) {
            *n = n.saturating_sub(1);
            if *n == 0 {
                c.per_ip.remove(&self.ip);
            }
        }
    }
}

fn acquire(shared: &Arc<Shared>, ip: Ipv4Addr) -> Option<Slot> {
    let mut c = shared.connections.lock().unwrap();
    let mine = c.per_ip.get(&ip).copied().unwrap_or(0);
    if c.total >= MAX_CONNECTIONS || mine >= MAX_CONNECTIONS_PER_IP {
        return None;
    }
    c.total += 1;
    c.per_ip.insert(ip, mine + 1);
    Some(Slot { shared: shared.clone(), ip })
}

async fn accept(shared: Arc<Shared>, listener: TcpListener, kind: Kind) {
    loop {
        let (sock, addr) = match listener.accept().await {
            Ok(x) => x,
            Err(_) => {
                tokio::time::sleep(Duration::from_millis(100)).await;
                continue;
            }
        };
        let peer = v4(addr);
        let shared = shared.clone();
        match kind {
            Kind::File => {
                tokio::spawn(file_conn(shared, sock, peer));
            }
            Kind::Slim | Kind::Comet => {
                let Some(slot) = acquire(&shared, peer) else { continue };
                tokio::spawn(async move {
                    match kind {
                        Kind::Slim => slim_conn(shared, sock, peer).await,
                        _ => comet_conn(shared, sock, peer).await,
                    }
                    drop(slot);
                });
            }
        }
    }
}

async fn discovery(shared: Arc<Shared>, udp: UdpSocket) {
    let mut buf = vec![0u8; 65_536];
    loop {
        let Ok((n, from)) = udp.recv_from(&mut buf).await else {
            tokio::time::sleep(Duration::from_millis(50)).await;
            continue;
        };
        let Some(answer) = discovery_answer(&buf[..n], &shared.name, shared.advertise, shared.comet_port) else { continue };
        let _ = udp.send_to(&answer, from).await;
        let peer = v4(from);
        if shared.state.lock().unwrap().found.insert(peer) {
            shared.note(Event::Found(peer));
        }
    }
}

async fn refresher(shared: Arc<Shared>) {
    loop {
        tokio::time::sleep(Duration::from_secs(1)).await;
        let mut st = shared.state.lock().unwrap();
        shared.refresh(&mut st);
    }
}

impl Shared {
    fn note(&self, event: Event) {
        self.events.lock().unwrap().push(event);
    }

    fn firmware_answer(&self, peer: Option<Ipv4Addr>) -> Value {
        if let Some(p) = peer {
            self.note(Event::Offered(p));
        }
        // firmwareUpgrade 0 = optional: the radio lists it, it does not start it
        json!({"firmwareUpgrade": 0, "firmwareUrl": self.url, "player_needs_upgrade": 0, "player_is_upgrading": 0})
    }

    fn serverstatus(&self, st: &State) -> Value {
        let players: Vec<Value> = st
            .players
            .iter()
            .enumerate()
            .map(|(i, p)| {
                json!({
                    "playerindex": i.to_string(),
                    "playerid": p.id,
                    "uuid": p.uuid,
                    "name": if p.name.is_empty() { &p.id } else { &p.name },
                    "model": p.model,
                    "modelname": if p.model_name.is_empty() { &p.model } else { &p.model_name },
                    "isplayer": 1,
                    "connected": if p.connected { 1 } else { 0 },
                    "power": if p.power { 1 } else { 0 },
                    "firmware": if p.firmware_version.is_empty() { p.revision.to_string() } else { p.firmware_version.clone() },
                    "ip": p.address,
                    "seq_no": 0,
                    "displaytype": "none",
                    "isplaying": 0,
                    "canpoweroff": 1,
                })
            })
            .collect();
        json!({
            "httpport": self.comet_port.to_string(),
            "ip": self.advertise.to_string(),
            "version": SERVER_VERSION,
            "uuid": SERVER_UUID,
            "player count": players.len(),
            "players_loop": players,
        })
    }

    fn dispatch(&self, st: &State, player: Option<&str>, args: &[Value], peer: Option<Ipv4Addr>) -> Value {
        let Some(first) = args.first() else { return json!({"error": "empty request"}) };
        let command = py_str(first);
        // the reference reads "key:value" parameters only for jiveapplets, and this library lists no applets
        match command.as_str() {
            "serverstatus" => self.serverstatus(st),
            "status" => match player {
                Some(p) if !p.is_empty() => playerstatus(st, p),
                _ => json!({"error": "invalid player"}),
            },
            "date" => datestatus(),
            "firmwareupgrade" => self.firmware_answer(peer),
            "menu" | "menustatus" | "displaystatus" => json!({"count": 0, "offset": 0, "item_loop": []}),
            "jiveapplets" => json!({"count": 0, "item_loop": []}),
            _ => json!({"count": 0, "item_loop": [], "error": format!("unsupported command: {}", command)}),
        }
    }

    fn sub_event(&self, st: &State, sub: &Sub, peer: Option<Ipv4Addr>) -> Value {
        let data = match sub.command.as_str() {
            "serverstatus" => self.serverstatus(st),
            "status" => match sub.player.as_deref() {
                Some(p) if !p.is_empty() => playerstatus(st, p),
                _ => json!({"error": "invalid player"}),
            },
            "date" => datestatus(),
            "firmwareupgrade" => self.firmware_answer(peer),
            _ => {
                let mut args = vec![Value::String(sub.command.clone())];
                args.extend(sub.args.iter().map(|a| Value::String(a.clone())));
                self.dispatch(st, sub.player.as_deref(), &args, peer)
            }
        };
        json!({"channel": sub.channel, "data": data})
    }

    fn enqueue(&self, st: &mut State, client: &str, events: Vec<Value>) {
        let s = session(st, client);
        s.pending.extend(events);
        if s.pending.len() > MAX_PENDING {
            let overflow = s.pending.len() - MAX_PENDING;
            s.pending.drain(..overflow);
        }
        s.last = Instant::now();
    }

    fn flush(&self, st: &mut State, client: &str) {
        let s = session(st, client);
        s.last = Instant::now();
        if s.pending.is_empty() {
            return;
        }
        let Some(tx) = st.streams.get(client).map(|s| s.tx.clone()) else { return };
        let events = std::mem::take(&mut session(st, client).pending);
        if tx.send(chunk(Value::Array(events).to_string().as_bytes())).is_err() {
            self.detach(st, client, None);
        }
    }

    /// Ends a client's stream; with `conn`, only when that connection still holds it.
    fn detach(&self, st: &mut State, client: &str, conn: Option<u64>) {
        if let (Some(c), Some(s)) = (conn, st.streams.get(client)) {
            if s.conn != c {
                return;
            }
        }
        if let Some(s) = st.streams.remove(client) {
            let _ = s.tx.send(b"0\r\n\r\n".to_vec());
        }
        if let Some(s) = st.sessions.get_mut(client) {
            s.streaming = false;
            s.last = Instant::now();
        }
    }

    /// Every subscription of every client gets its current answer again (a player came or went).
    fn publish(&self, st: &mut State) {
        let batches: Vec<(String, Vec<Value>)> = st
            .sessions
            .iter()
            .map(|(id, s)| (id.clone(), s.subs.iter().map(|sub| self.sub_event(st, sub, s.peer)).collect::<Vec<_>>()))
            .filter(|(_, e)| !e.is_empty())
            .collect();
        for (id, events) in batches {
            self.enqueue(st, &id, events);
            if st.streams.contains_key(&id) {
                self.flush(st, &id);
            }
        }
    }

    /// The subscriptions that asked for a periodic answer ("date ... subscribe:N").
    fn refresh(&self, st: &mut State) {
        let now = Instant::now();
        let mut batches = Vec::new();
        let ids: Vec<String> = st.sessions.keys().cloned().collect();
        for id in ids {
            let mut events = Vec::new();
            let peer = st.sessions[&id].peer;
            for i in 0..st.sessions[&id].subs.len() {
                let sub = &st.sessions[&id].subs[i];
                let Some(interval) = sub.refresh else { continue };
                if sub.next > now {
                    continue;
                }
                events.push(self.sub_event(st, sub, peer));
                st.sessions.get_mut(&id).unwrap().subs[i].next = now + Duration::from_secs(interval);
            }
            if !events.is_empty() {
                batches.push((id, events));
            }
        }
        for (id, events) in batches {
            self.enqueue(st, &id, events);
            self.flush(st, &id);
        }
    }

    fn upsert_player(&self, st: &mut State, player: Player) -> bool {
        match st.players.iter().position(|p| p.id == player.id) {
            Some(i) => st.players[i] = player,
            None if st.players.len() >= MAX_PLAYERS => return false,
            None => st.players.push(player),
        }
        self.publish(st);
        true
    }

    fn remove_player(&self, st: &mut State, id: &str) {
        let before = st.players.len();
        st.players.retain(|p| p.id != id);
        if st.players.len() != before {
            self.publish(st);
        }
    }

    fn new_client_id(&self, st: &State) -> String {
        loop {
            let n = self.counter.fetch_add(1, Ordering::SeqCst);
            let t = SystemTime::now().duration_since(UNIX_EPOCH).map(|d| d.as_nanos()).unwrap_or(0);
            let id = format!("{:x}", md5::compute(format!("{}:{}:{}", n, t, std::process::id())))[..8].to_string();
            if !st.sessions.contains_key(&id) {
                return id;
            }
        }
    }

    fn handshake_player(&self, st: &mut State, message: &Value, peer: Ipv4Addr) -> String {
        let ext = field(message, "ext");
        if !ext.is_object() {
            return "unknown".to_string();
        }
        let id = str_or_empty(field(ext, "mac")).to_lowercase();
        if !is_mac(&id) {
            return "unknown".to_string();
        }
        let model = str_or_empty(field(ext, "model"));
        let player = Player {
            id: id.clone(),
            address: peer.to_string(),
            model: if model.is_empty() { "unknown".to_string() } else { model },
            model_name: String::new(),
            uuid: str_or_empty(field(ext, "uuid")),
            firmware_version: String::new(),
            revision: 0,
            connected: false,
            power: true,
            name: id.clone(),
        };
        self.upsert_player(st, player);
        id
    }

    /// The reference server's CometManager.handle_messages: the answers to one batch of Bayeux messages, and whether
    /// the connection became the client's stream.
    fn handle(&self, st: &mut State, messages: &[Value], peer: Ipv4Addr, conn: u64, tx: &mpsc::UnboundedSender<Vec<u8>>) -> (Vec<Value>, bool) {
        let mut responses: Vec<Value> = Vec::new();
        let mut streaming = false;
        let now = Instant::now();
        st.sessions.retain(|_, s| s.streaming || now.duration_since(s.last) < SESSION_IDLE);

        for message in messages {
            let channel = field(message, "channel").clone();
            let channel_str = channel.as_str().unwrap_or("");
            let client = client_of(message);
            let id = field(message, "id");

            if channel_str == "/meta/handshake" {
                if st.sessions.len() >= MAX_SESSIONS {
                    responses.push(json!({"id": id_or_empty(id), "channel": channel, "successful": false, "error": "session limit reached", "advice": {"reconnect": "retry", "interval": 5000}}));
                    continue;
                }
                let player_id = self.handshake_player(st, message, peer);
                let new_id = self.new_client_id(st);
                let s = session(st, &new_id);
                s.player_id = player_id;
                s.peer = Some(peer);
                self.note(Event::Connected(peer));
                responses.push(json!({
                    "id": id_or_empty(id), "channel": channel, "version": "1.0",
                    "supportedConnectionTypes": ["long-polling", "streaming"], "clientId": new_id, "successful": true,
                    "advice": {"reconnect": "retry", "interval": 0, "timeout": LONG_POLL_TIMEOUT_MS},
                }));
                continue;
            }

            let Some(client) = client.filter(|c| st.sessions.contains_key(c)) else {
                responses.push(json!({"id": id_or_empty(id), "channel": channel, "successful": false, "error": "invalid clientId", "advice": {"reconnect": "handshake", "interval": 0}}));
                continue;
            };
            {
                let s = session(st, &client);
                s.last = Instant::now();
                s.peer = Some(peer);
            }

            match channel_str {
                "/meta/connect" | "/meta/reconnect" => {
                    let kind = field(message, "connectionType");
                    let streamed = truthy(kind) && py_str(kind) == "streaming";
                    let mut response = json!({"id": id_or_empty(id), "channel": channel, "clientId": client, "successful": true, "timestamp": http_date(), "advice": {"interval": if streamed { 5000 } else { 0 }}});
                    if streamed {
                        let mine = st.streams.values().filter(|s| s.peer == peer).count();
                        if st.streams.len() >= MAX_STREAMS || mine >= MAX_STREAMS_PER_IP {
                            response["successful"] = json!(false);
                            response["error"] = json!("stream limit reached");
                        } else {
                            st.streams.insert(client.clone(), Stream { conn, tx: tx.clone(), peer });
                            let s = session(st, &client);
                            s.streaming = true;
                            s.last = Instant::now();
                            streaming = true;
                        }
                    }
                    responses.push(response);
                }
                "/meta/disconnect" => {
                    responses.push(json!({"id": id_or_empty(id), "channel": channel, "clientId": client, "successful": true, "timestamp": http_date()}));
                    self.detach(st, &client, None);
                    st.sessions.remove(&client);
                }
                "/meta/subscribe" | "/meta/unsubscribe" => {
                    let name = str_or_empty(field(message, "subscription"));
                    if channel_str == "/meta/unsubscribe" {
                        session(st, &client).subs.retain(|s| s.channel != name);
                    }
                    responses.push(json!({"id": id_or_empty(id), "channel": channel, "clientId": client, "subscription": name, "successful": true}));
                }
                "/slim/request" | "/slim/subscribe" => {
                    let raw = field(message, "data");
                    let empty = Value::Object(Map::new());
                    let data = if truthy(raw) { raw } else { &empty };
                    let invalid = json!({"id": id_or_empty(id), "channel": channel, "clientId": client, "successful": false, "error": "invalid slim request"});
                    if !data.is_object() {
                        responses.push(invalid);
                        continue;
                    }
                    let default_parts = json!(["", []]);
                    let parts = if truthy(field(data, "request")) { field(data, "request") } else { &default_parts };
                    let Some(parts) = parts.as_array().filter(|p| p.len() == 2 && p[1].is_array()) else {
                        responses.push(invalid);
                        continue;
                    };
                    let player = truthy(&parts[0]).then(|| py_str(&parts[0]));
                    let args = parts[1].as_array().cloned().unwrap_or_default();
                    let command = args.first().map(py_str).unwrap_or_default();
                    let response_channel = if truthy(field(data, "response")) { py_str(field(data, "response")) } else { format!("/{}/slim/request", client) };
                    let result = self.dispatch(st, player.as_deref(), &args, Some(peer));
                    responses.push(json!({"id": id_or_empty(id), "channel": channel, "clientId": client, "successful": true}));
                    if channel_str == "/slim/subscribe" {
                        let s = session(st, &client);
                        let exists = s.subs.iter().any(|x| x.channel == response_channel);
                        if !exists && s.subs.len() >= MAX_SUBSCRIPTIONS {
                            let last = responses.last_mut().unwrap();
                            last["successful"] = json!(false);
                            last["error"] = json!("subscription limit reached");
                            continue;
                        }
                        let sub_args: Vec<String> = args.iter().skip(1).map(py_str).collect();
                        let refresh = if command == "date" {
                            sub_args.iter().find_map(|a| a.strip_prefix("subscribe:").filter(|d| !d.is_empty() && d.bytes().all(|c| c.is_ascii_digit())).and_then(|d| d.parse().ok()))
                        } else {
                            None
                        };
                        let sub = Sub {
                            channel: response_channel.clone(),
                            command: command.clone(),
                            player: player.clone(),
                            args: sub_args,
                            refresh,
                            next: Instant::now() + Duration::from_secs(refresh.unwrap_or(0)),
                        };
                        match s.subs.iter_mut().find(|x| x.channel == response_channel) {
                            Some(old) => *old = sub,
                            None => s.subs.push(sub),
                        }
                    }
                    let mut event = json!({"channel": response_channel, "data": result});
                    if !id.is_null() {
                        event["id"] = id.clone();
                    }
                    self.enqueue(st, &client, vec![event]);
                    self.flush(st, &client);
                }
                "/slim/unsubscribe" => {
                    let name = str_or_empty(field(field(message, "data"), "unsubscribe"));
                    session(st, &client).subs.retain(|s| s.channel != name);
                    responses.push(json!({"id": id_or_empty(id), "channel": channel, "clientId": client, "successful": true}));
                }
                _ => responses.push(json!({"id": id_or_empty(id), "channel": channel, "successful": false, "error": "unsupported channel"})),
            }
        }
        (responses, streaming)
    }
}

fn session<'a>(st: &'a mut State, client: &str) -> &'a mut Session {
    st.sessions.entry(client.to_string()).or_insert_with(|| Session { player_id: "unknown".to_string(), subs: Vec::new(), pending: Vec::new(), streaming: false, last: Instant::now(), peer: None })
}

/// The client a message is from: its clientId, or the id inside its response (or unsubscribe) channel.
fn client_of(message: &Value) -> Option<String> {
    let id = field(message, "clientId");
    if truthy(id) {
        return Some(py_str(id));
    }
    let data = field(message, "data");
    if !data.is_object() {
        return None;
    }
    let key = if field(message, "channel").as_str() == Some("/slim/unsubscribe") { "unsubscribe" } else { "response" };
    field(data, key).as_str().and_then(client_in_channel)
}

fn playerstatus(st: &State, id: &str) -> Value {
    let Some(p) = st.players.iter().find(|p| p.id == id) else { return json!({"error": "invalid player"}) };
    json!({
        "player_name": if p.name.is_empty() { &p.id } else { &p.name },
        "player_connected": if p.connected { 1 } else { 0 },
        "player_ip": p.address,
        "power": if p.power { 1 } else { 0 },
        "mode": "stop", "remote": 0, "rate": 1, "player_needs_upgrade": 0, "player_is_upgrading": 0,
    })
}

fn datestatus() -> Value {
    let now = SystemTime::now().duration_since(UNIX_EPOCH).map(|d| d.as_secs()).unwrap_or(0);
    json!({"date_epoch": now, "date": "0000-00-00T00:00:00+00:00"})
}

// ---- HTTP (the JSON/Comet port) ----

enum ReadFail {
    Closed,
    TooBig,
}

async fn read_head(rd: &mut OwnedReadHalf, buf: &mut Vec<u8>) -> Result<Vec<u8>, ReadFail> {
    let mut tmp = [0u8; 4096];
    loop {
        if let Some(pos) = buf.windows(4).position(|w| w == b"\r\n\r\n") {
            return Ok(buf.drain(..pos + 4).collect());
        }
        if buf.len() > 64 * 1024 {
            return Err(ReadFail::TooBig);
        }
        match rd.read(&mut tmp).await {
            Ok(0) | Err(_) => return Err(ReadFail::Closed),
            Ok(n) => buf.extend_from_slice(&tmp[..n]),
        }
    }
}

async fn read_body(rd: &mut OwnedReadHalf, buf: &mut Vec<u8>, len: usize) -> Result<Vec<u8>, ReadFail> {
    let mut tmp = [0u8; 4096];
    while buf.len() < len {
        match rd.read(&mut tmp).await {
            Ok(0) | Err(_) => return Err(ReadFail::Closed),
            Ok(n) => buf.extend_from_slice(&tmp[..n]),
        }
    }
    Ok(buf.drain(..len).collect())
}

struct Request {
    method: String,
    target: String,
    headers: HashMap<String, String>,
}

fn parse_request(head: &[u8]) -> Result<Request, &'static str> {
    if head.len() > MAX_HEADER {
        return Err("headers too large");
    }
    let text: String = head.iter().map(|b| *b as char).collect();
    let mut lines = text.split("\r\n");
    let first: Vec<&str> = lines.next().unwrap_or("").splitn(3, ' ').collect();
    if first.len() != 3 {
        return Err("invalid request line");
    }
    if first[2] != "HTTP/1.0" && first[2] != "HTTP/1.1" {
        return Err("unsupported HTTP version");
    }
    let mut headers = HashMap::new();
    for line in lines {
        if line.is_empty() {
            continue;
        }
        let Some((name, value)) = line.split_once(':') else { return Err("invalid header") };
        if name.is_empty() || name.len() > 128 {
            return Err("invalid header");
        }
        headers.insert(name.trim().to_lowercase(), value.trim().to_string());
    }
    Ok(Request { method: first[0].to_string(), target: first[1].to_string(), headers })
}

fn path_of(target: &str) -> &str {
    let rest = target.strip_prefix("http://").or_else(|| target.strip_prefix("https://")).map(|r| r.find('/').map(|i| &r[i..]).unwrap_or("")).unwrap_or(target);
    rest.split(['?', '#']).next().unwrap_or("")
}

fn unquote_plus(s: &str) -> String {
    let b = s.as_bytes();
    let mut out = Vec::with_capacity(b.len());
    let mut i = 0;
    while i < b.len() {
        match b[i] {
            b'+' => out.push(b' '),
            b'%' if i + 2 < b.len() && b[i + 1].is_ascii_hexdigit() && b[i + 2].is_ascii_hexdigit() => {
                out.push(u8::from_str_radix(&s[i + 1..i + 3], 16).unwrap_or(0));
                i += 2;
            }
            c => out.push(c),
        }
        i += 1;
    }
    String::from_utf8_lossy(&out).into_owned()
}

/// parse_qs(query).get(key, [""])[0]: the first non-empty value.
fn query_value(query: &str, key: &str) -> String {
    query
        .split('&')
        .filter_map(|part| part.split_once('='))
        .map(|(k, v)| (unquote_plus(k), unquote_plus(v)))
        .find(|(k, v)| k == key && !v.is_empty())
        .map(|(_, v)| v)
        .unwrap_or_default()
}

fn extract_messages(req: &Request, body: &[u8]) -> Result<Vec<Value>, &'static str> {
    let content_type = req.headers.get("content-type").map(String::as_str).unwrap_or("");
    let payload = if req.method == "GET" {
        let query = req.target.split_once('?').map(|(_, q)| q.split('#').next().unwrap_or("")).unwrap_or("");
        unquote_plus(&query_value(query, "message"))
    } else if content_type.contains("json") {
        String::from_utf8(body.to_vec()).map_err(|_| "invalid JSON payload")?
    } else if content_type.contains("application/x-www-form-urlencoded") {
        query_value(&String::from_utf8_lossy(body), "message")
    } else {
        return Err("unsupported content type");
    };
    match serde_json::from_str::<Value>(&payload) {
        Err(_) => Err("invalid JSON payload"),
        Ok(Value::Array(list)) => Ok(list),
        Ok(_) => Err("Bayeux payload must be a JSON array"),
    }
}

/// The model in a SqueezePlay User-Agent ("SqueezePlay-baby/7.7.3-r16676 (armv5tejl)" gives "baby").
fn user_agent_model(agent: &str) -> Option<String> {
    let lower = agent.to_lowercase();
    let mut from = 0;
    while let Some(at) = lower[from..].find("squeezeplay-") {
        let start = from + at + "squeezeplay-".len();
        let model: String = lower[start..].chars().take_while(|c| *c != '/' && !c.is_whitespace()).collect();
        if !model.is_empty() {
            return Some(model);
        }
        from = start;
    }
    None
}

async fn write_json(wr: &mut OwnedWriteHalf, status: &str, payload: &Value, close: bool) -> bool {
    let body = payload.to_string();
    let mut head = format!("HTTP/1.1 {}\r\nContent-Type: application/json\r\nExpires: -1\r\nPragma: no-cache\r\nCache-Control: no-cache\r\nContent-Length: {}\r\n", status, body.len());
    if close {
        head.push_str("Connection: close\r\n");
    }
    head.push_str("\r\n");
    let mut out = head.into_bytes();
    out.extend_from_slice(body.as_bytes());
    wr.write_all(&out).await.is_ok()
}

async fn comet_conn(shared: Arc<Shared>, sock: TcpStream, peer: Ipv4Addr) {
    let conn = shared.counter.fetch_add(1, Ordering::SeqCst);
    let (mut rd, mut wr) = sock.into_split();
    let mut buf = Vec::new();
    let mut served = false;
    let bad = |e: &str| json!([{"successful": false, "error": e}]);
    loop {
        let head = match tokio::time::timeout(READ_TIMEOUT, read_head(&mut rd, &mut buf)).await {
            Err(_) => {
                if !served {
                    write_json(&mut wr, "408 Request Timeout", &bad("timeout"), true).await;
                }
                break;
            }
            Ok(Err(_)) => break,
            Ok(Ok(h)) => h,
        };
        let req = match parse_request(&head) {
            Ok(r) => r,
            Err(e) => {
                write_json(&mut wr, "400 Bad Request", &bad(e), true).await;
                break;
            }
        };
        if path_of(&req.target) != "/cometd" {
            write_json(&mut wr, "404 Not Found", &bad("not found"), true).await;
            break;
        }
        let len: i64 = match req.headers.get("content-length").map(|s| s.trim()).filter(|s| !s.is_empty()).map(|s| s.parse::<i64>()) {
            None => 0,
            Some(Ok(n)) => n,
            Some(Err(_)) => {
                write_json(&mut wr, "400 Bad Request", &bad("invalid content length"), true).await;
                break;
            }
        };
        if !(0..=MAX_BODY as i64).contains(&len) {
            write_json(&mut wr, "400 Bad Request", &bad("body too large"), true).await;
            break;
        }
        let body = match tokio::time::timeout(READ_TIMEOUT, read_body(&mut rd, &mut buf, len as usize)).await {
            Err(_) => {
                if !served {
                    write_json(&mut wr, "408 Request Timeout", &bad("timeout"), true).await;
                }
                break;
            }
            Ok(Err(_)) => break,
            Ok(Ok(b)) => b,
        };
        let mut messages = match extract_messages(&req, &body) {
            Ok(m) => m,
            Err(e) => {
                write_json(&mut wr, "400 Bad Request", &bad(e), true).await;
                break;
            }
        };
        if let Some(model) = req.headers.get("user-agent").and_then(|a| user_agent_model(a)) {
            for m in messages.iter_mut() {
                if field(m, "channel").as_str() == Some("/meta/handshake") {
                    if let Some(ext) = m.get_mut("ext").and_then(Value::as_object_mut) {
                        ext.entry("model").or_insert(Value::String(model.clone()));
                    }
                }
            }
        }
        let connect = |m: &Value| matches!(field(m, "channel").as_str(), Some("/meta/connect" | "/meta/reconnect"));
        let stream_client = messages.iter().filter(|m| connect(m) && truthy(field(m, "clientId"))).last().map(|m| py_str(field(m, "clientId")));
        let (tx, rx) = mpsc::unbounded_channel::<Vec<u8>>();
        let (mut responses, streaming) = {
            let mut st = shared.state.lock().unwrap();
            shared.handle(&mut st, &messages, peer, conn, &tx)
        };
        drop(tx);
        if streaming {
            let client = stream_client.unwrap_or_default();
            stream(&shared, &client, conn, rd, wr, rx, responses).await;
            return;
        }
        if let Some(poll) = messages.iter().find(|m| connect(m) && truthy(field(m, "clientId"))).map(|m| py_str(field(m, "clientId"))) {
            let mut st = shared.state.lock().unwrap();
            let s = session(&mut st, &poll);
            s.last = Instant::now();
            responses.append(&mut s.pending);
        }
        if !write_json(&mut wr, "200 OK", &Value::Array(responses), false).await {
            break;
        }
        served = true;
    }
    let _ = wr.shutdown().await;
}

/// The client's long-lived chunked answer: the connect answers, then every event for the client as it comes, and an
/// empty batch when the client has sent nothing for 20 seconds (the radio drops a silent stream after about a minute).
async fn stream(shared: &Arc<Shared>, client: &str, conn: u64, mut rd: OwnedReadHalf, mut wr: OwnedWriteHalf, mut rx: mpsc::UnboundedReceiver<Vec<u8>>, responses: Vec<Value>) {
    let head = "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nExpires: -1\r\nPragma: no-cache\r\nCache-Control: no-cache\r\nTransfer-Encoding: chunked\r\nConnection: keep-alive\r\n\r\n";
    let mut first = head.as_bytes().to_vec();
    first.extend_from_slice(&chunk(Value::Array(responses).to_string().as_bytes()));
    let mut detached = false;
    if wr.write_all(&first).await.is_ok() {
        {
            let mut st = shared.state.lock().unwrap();
            shared.flush(&mut st, client);
        }
        let mut deadline = tokio::time::Instant::now() + HEARTBEAT;
        let mut tmp = [0u8; 512];
        loop {
            tokio::select! {
                msg = rx.recv() => match msg {
                    Some(bytes) => {
                        if wr.write_all(&bytes).await.is_err() {
                            break;
                        }
                    }
                    None => {
                        detached = true;
                        break;
                    }
                },
                r = rd.read(&mut tmp) => match r {
                    Ok(0) | Err(_) => break,
                    Ok(_) => deadline = tokio::time::Instant::now() + HEARTBEAT,
                },
                _ = tokio::time::sleep_until(deadline) => {
                    let mine = {
                        let mut st = shared.state.lock().unwrap();
                        let mine = st.streams.get(client).map(|s| s.conn == conn).unwrap_or(false);
                        if mine {
                            session(&mut st, client).last = Instant::now();
                        }
                        mine
                    };
                    if !mine || wr.write_all(&chunk(b"[]")).await.is_err() {
                        break;
                    }
                    deadline = tokio::time::Instant::now() + HEARTBEAT;
                }
            }
        }
    }
    {
        let mut st = shared.state.lock().unwrap();
        shared.detach(&mut st, client, Some(conn));
    }
    if !detached {
        let _ = wr.write_all(b"0\r\n\r\n").await;
    }
    let _ = wr.shutdown().await;
}

// ---- SlimProto (the player's connection) ----

fn strm_t() -> Vec<u8> {
    let mut payload = b"t0m????".to_vec();
    payload.extend_from_slice(&[0, 0, 0, b'0', 0, 0, 0]);
    payload.extend_from_slice(&[0; 4 + 2 + 4]);
    let mut frame = ((payload.len() + 4) as u16).to_be_bytes().to_vec();
    frame.extend_from_slice(b"strm");
    frame.extend_from_slice(&payload);
    frame
}

fn parse_helo(p: &[u8], address: Ipv4Addr) -> Option<Player> {
    if p.len() < 20 {
        return None;
    }
    let id = p[2..8].iter().map(|b| format!("{:02x}", b)).collect::<Vec<_>>().join(":");
    let (uuid, caps) = if p.len() >= 36 { (p[8..24].iter().map(|b| format!("{:02x}", b)).collect::<String>(), &p[36..]) } else { (String::new(), &p[20..]) };
    let caps = String::from_utf8_lossy(caps);
    let mut values: HashMap<String, String> = HashMap::new();
    for cap in caps.split(',') {
        if let Some((k, v)) = cap.split_once('=') {
            values.insert(k.to_lowercase(), v.to_string());
        }
    }
    let model = values.get("model").cloned().unwrap_or_else(|| format!("device-{}", p[0]));
    Some(Player {
        id: id.clone(),
        address: address.to_string(),
        model_name: values.get("modelname").cloned().unwrap_or_else(|| model.clone()),
        model,
        uuid,
        firmware_version: values.get("firmware").cloned().unwrap_or_default(),
        revision: p[1] as u32,
        connected: true,
        power: true,
        name: id,
    })
}

async fn slim_conn(shared: Arc<Shared>, sock: TcpStream, peer: Ipv4Addr) {
    let (mut rd, mut wr) = sock.into_split();
    let mut buf: Vec<u8> = Vec::new();
    let mut player: Option<String> = None;
    let mut keepalive: Option<tokio::time::Instant> = None;
    let mut read_deadline = tokio::time::Instant::now() + SLIM_READ_TIMEOUT;
    let mut tmp = [0u8; 4096];
    'conn: loop {
        let next_keepalive = keepalive.unwrap_or_else(|| tokio::time::Instant::now() + Duration::from_secs(3600));
        tokio::select! {
            r = rd.read(&mut tmp) => {
                let n = match r { Ok(0) | Err(_) => break 'conn, Ok(n) => n };
                read_deadline = tokio::time::Instant::now() + SLIM_READ_TIMEOUT;
                buf.extend_from_slice(&tmp[..n]);
                let mut at = 0;
                while buf.len() - at >= 8 {
                    let len = u32::from_be_bytes([buf[at + 4], buf[at + 5], buf[at + 6], buf[at + 7]]) as usize;
                    if len > MAX_FRAME {
                        break 'conn;
                    }
                    if buf.len() - at < 8 + len {
                        break;
                    }
                    let opcode = buf[at..at + 4].to_vec();
                    let payload = buf[at + 8..at + 8 + len].to_vec();
                    at += 8 + len;
                    if opcode == b"HELO" {
                        let Some(p) = parse_helo(&payload, peer) else { break 'conn };
                        let id = p.id.clone();
                        let accepted = {
                            let mut st = shared.state.lock().unwrap();
                            shared.upsert_player(&mut st, p)
                        };
                        if !accepted {
                            break 'conn;
                        }
                        if player.is_none() {
                            shared.note(Event::PlayerJoined(peer));
                        }
                        player = Some(id);
                        if keepalive.is_none() {
                            keepalive = Some(tokio::time::Instant::now() + STRM_INTERVAL);
                        }
                    }
                    // STAT, META and the rest only show the player is there
                }
                buf.drain(..at);
            }
            _ = tokio::time::sleep_until(read_deadline) => break 'conn,
            _ = tokio::time::sleep_until(next_keepalive), if keepalive.is_some() => {
                keepalive = if wr.write_all(&strm_t()).await.is_ok() { Some(tokio::time::Instant::now() + STRM_INTERVAL) } else { None };
            }
        }
    }
    if let Some(id) = player {
        let mut st = shared.state.lock().unwrap();
        shared.remove_player(&mut st, &id);
        drop(st);
        shared.note(Event::PlayerLeft(peer));
    }
    let _ = wr.shutdown().await;
}

// ---- the image ----

async fn file_conn(shared: Arc<Shared>, sock: TcpStream, peer: Ipv4Addr) {
    let (mut rd, mut wr) = sock.into_split();
    let mut buf = Vec::new();
    let head = match tokio::time::timeout(Duration::from_secs(30), read_head(&mut rd, &mut buf)).await {
        Ok(Ok(h)) if h.len() <= MAX_HEADER => h,
        _ => return,
    };
    let text = String::from_utf8_lossy(&head);
    let words: Vec<&str> = text.lines().next().unwrap_or("").split_whitespace().collect();
    let plain = |code: &str| {
        let body = format!("{}\n", code);
        format!("HTTP/1.0 {}\r\nDate: {}\r\nConnection: close\r\nContent-Type: text/plain\r\nContent-Length: {}\r\n\r\n{}", code, http_date(), body.len(), body).into_bytes()
    };
    if words.len() < 2 || (words.len() >= 3 && !words[words.len() - 1].starts_with("HTTP/")) {
        let _ = wr.write_all(&plain("400 Bad Request")).await;
        return;
    }
    let (method, path) = (words[0], words[1].split('?').next().unwrap_or(""));
    if method != "GET" && method != "HEAD" {
        let _ = wr.write_all(&plain("501 Not Implemented")).await;
        return;
    }
    if let Some(only) = shared.only_from {
        if peer != only {
            shared.note(Event::Refused(peer));
            let _ = wr.write_all(&plain("403 Forbidden")).await;
            return;
        }
    }
    if path != shared.url_path {
        let _ = wr.write_all(&plain("404 Not Found")).await;
        return;
    }
    let size = shared.data.len() as u64;
    let headers = format!("HTTP/1.0 200 OK\r\nDate: {}\r\nContent-Type: application/octet-stream\r\nContent-Length: {}\r\nConnection: close\r\n\r\n", http_date(), size);
    if method == "HEAD" {
        let _ = wr.write_all(headers.as_bytes()).await;
        let _ = wr.shutdown().await;
        return;
    }
    shared.note(Event::DownloadStarted(peer, size));
    let mut sent = 0u64;
    let mut next_mark = 10;
    let mut ok = matches!(tokio::time::timeout(FILE_WRITE_TIMEOUT, wr.write_all(headers.as_bytes())).await, Ok(Ok(())));
    if ok {
        for block in shared.data.chunks(FILE_BLOCK) {
            if !matches!(tokio::time::timeout(FILE_WRITE_TIMEOUT, wr.write_all(block)).await, Ok(Ok(()))) {
                ok = false;
                break;
            }
            sent += block.len() as u64;
            shared.bytes_sent.fetch_add(block.len() as u64, Ordering::SeqCst);
            let percent = sent * 100 / size.max(1);
            if percent >= next_mark {
                shared.note(Event::DownloadProgress(peer, sent, size));
                next_mark = percent - percent % 10 + 10;
            }
        }
    }
    if ok && wr.shutdown().await.is_ok() {
        shared.note(Event::DownloadFinished(peer, size));
    } else {
        shared.note(Event::DownloadStopped(peer, sent, size));
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn answers_a_discovery_packet_as_the_radio_asks_it() {
        // SlimDiscoveryApplet.lua's packet
        let mut ask = b"eIPAD\0NAME\0JSON\0VERS\0UUID\0JVID\x06".to_vec();
        ask.extend_from_slice(&[0x12, 0x34, 0x56, 0x78, 0x12, 0x34]);
        let answer = discovery_answer(&ask, "Firmware Push", Ipv4Addr::new(192, 168, 1, 10), 9000).unwrap();
        let mut want = b"EIPAD\x0c192.168.1.10NAME\x0dFirmware PushJSON\x049000VERS\x097.999.999UUID\x24".to_vec();
        want.extend_from_slice(SERVER_UUID.as_bytes());
        assert_eq!(answer, want);
        assert!(discovery_answer(b"x", "n", Ipv4Addr::LOCALHOST, 9000).is_none());
    }

    #[test]
    fn finds_the_client_in_a_channel_and_the_model_in_an_agent() {
        assert_eq!(client_in_channel("/0a1b2c3d/slim/firmwarestatus").as_deref(), Some("0a1b2c3d"));
        assert_eq!(client_in_channel("/0A1B2C3D/slim/x"), None);
        assert_eq!(user_agent_model("SqueezePlay-baby/7.7.3-r16676 (armv5tejl)").as_deref(), Some("baby"));
        assert_eq!(strm_t().len(), 2 + 4 + 24);
        assert!(http_date().ends_with(" GMT"));
    }
}
