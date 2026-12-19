// wifi.rs - what radiolink keeps for every action on a radio, from the time the Wi-Fi package was the only one: the check that the radio at an address is still the radio that was read, the check for an installer still running, the restart and the wait for the radio, and the reading of the Wi-Fi package's version line. No package is in the program; the Wi-Fi package installs by its own description (package.rs, engine.rs).
use crate::{close, exec, login, read_first, read_identity, read_kernel_volume, Identity, LinkError, Session};
use std::net::Ipv4Addr;
use std::time::{Duration, Instant};

/// Where a package goes on the radio: the RAM disk, gone at the next reboot and removed by the Toolkit before that.
pub(crate) const DIR: &str = "/tmp/uesr_toolkit";

/// The first line of a version file ("package 2.2.1.376_hf (the custom ...)") as the bare number.
pub fn short_version(line: &str) -> String {
    line.trim_start_matches("package ").split_whitespace().next().unwrap_or("").to_string()
}

pub(crate) fn text(out: &[u8]) -> String {
    String::from_utf8_lossy(out).trim().to_string()
}

/// Checks that this is the radio that was read before: an address can go to another radio.
pub(crate) async fn same_radio(session: &Session, expected: &Identity) -> Result<Identity, LinkError> {
    let now = read_identity(session).await?;
    if now.hardware_address.is_empty() || now.hardware_address != expected.hardware_address {
        return Err(LinkError::Other("another radio answers at this address now. Nothing was changed".to_string()));
    }
    Ok(now)
}

/// True while an installer started by the Toolkit still runs on the radio.
pub(crate) async fn still_running(session: &Session) -> Result<bool, LinkError> {
    let (_, out) = exec(session, &format!("[ -s {DIR}/pid ] && [ ! -s {DIR}/rc ] && kill -0 `cat {DIR}/pid` 2>/dev/null && echo yes"), None, 20, &|_| false).await?;
    Ok(text(&out) == "yes")
}

pub(crate) async fn reboot_async(address: Ipv4Addr, password: &str, expected: &Identity, step: &dyn Fn(&str)) -> Result<Identity, LinkError> {
    step("Connecting");
    let session = login(address, password).await?;
    let before = same_radio(&session, expected).await?;
    if still_running(&session).await? {
        return Err(LinkError::Other("an installer is still running on this radio. Wait a minute and try again".to_string()));
    }
    step("Restarting the radio");
    // the connection may end before the answer comes
    let _ = exec(&session, "sync; reboot", None, 10, &|_| false).await;
    close(session).await;
    let begin = Instant::now();
    while begin.elapsed() < Duration::from_secs(300) {
        step(&format!("Waiting for the radio to come back (about 2 minutes; {} seconds so far)", begin.elapsed().as_secs()));
        tokio::time::sleep(Duration::from_secs(3)).await;
        // the first reading tells that the radio is back; what takes long to read (a kernel volume) then has
        // its own time. With both sharing 20 seconds, a radio that had just started was asked
        // again and again while its first answers were thrown away.
        let attempt = async {
            let s = login(address, password).await?;
            match read_first(&s).await {
                Ok(id) => Ok((s, id)),
                Err(e) => {
                    close(s).await;
                    Err(e)
                }
            }
        };
        if let Ok(Ok((s, mut id))) = tokio::time::timeout(Duration::from_secs(60), attempt).await {
            if id.hardware_address == expected.hardware_address && id.boot_id != before.boot_id {
                let _ = read_kernel_volume(&s, &mut id).await;
                id.states_unread = false;
                id.kernel_unread = false;
                close(s).await;
                return Ok(id);
            }
            close(s).await;
        }
    }
    Err(LinkError::NoAnswer("it has not come back in 5 minutes; it may have a new address, so search again".to_string()))
}

pub(crate) fn block<T>(work: impl std::future::Future<Output = Result<T, LinkError>>) -> Result<T, LinkError> {
    let runtime = tokio::runtime::Builder::new_current_thread().enable_all().build().map_err(|e| LinkError::Other(e.to_string()))?;
    runtime.block_on(work)
}

/// Reboots the radio and waits until it answers again after a new boot.
pub fn reboot(address: Ipv4Addr, password: &str, expected: &Identity, step: &dyn Fn(&str)) -> Result<Identity, LinkError> {
    block(reboot_async(address, password, expected, step))
}
