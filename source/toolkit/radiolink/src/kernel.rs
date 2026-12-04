// kernel.rs - the few facts by which the Toolkit names a radio's kernel in the list of radios and, with no kernel package in the packages folder, in the Kernel card: the build lines of the Modified kernel's builds and of the Community Firmware 9.0.2 kernel. No kernel and no package is in the program; putting a kernel on a radio is the kernel package's own installer, run by engine.rs.
use crate::Identity;

/// The firmware the two kernels are made for.
const FIRMWARE: &str = "9.0.2 r17160";
/// The build line (`uname -v`) of Community Firmware 9.0.2's own kernel.
const ORIGINAL_BUILD: &str = "#1 PREEMPT RT Tue Nov 3 12:29:36 EST 2026";
/// The build lines of the Modified kernel's builds before "hf" was in the line. In every later build
/// the line carries the word "hf", which is how those builds are known.
const MODIFIED_BUILDS: [&str; 2] = ["#2 PREEMPT RT Mon Nov 30 16:39:29 EST 2026", "#2 PREEMPT RT Wed Dec 02 22:40:03 EST 2026"];

/// The names of the two kernels.
pub const ORIGINAL: &str = "Community 9.0.2 kernel (Original)";
pub const MODIFIED: &str = "Modified kernel (2.6.26.8-rt16 hf)";

/// Whether the radio runs a build of the Modified kernel.
pub fn is_ours(id: &Identity) -> bool {
    MODIFIED_BUILDS.contains(&id.kernel_build.as_str()) || id.kernel_build.split_whitespace().any(|w| w == "hf")
}

/// Which kernel the radio runs, in one word for the list of radios: "Stock" (the
/// kernel of Logitech's own firmware, 7.x and older, or the UE Smart Radio firmware, 10 and later), "Custom" (the
/// Modified kernel, or any other kernel on Community Firmware 9.0.2 than its own, such as a hand-made one), and
/// otherwise "Community" (the Community Firmware's own). Empty when the radio gave no firmware version.
pub fn kind(id: &Identity) -> &'static str {
    let major = id.firmware.split('.').next().and_then(|m| m.trim().parse::<u32>().ok());
    if is_ours(id) {
        return "Custom";
    }
    match major {
        None => "",
        Some(m) if m <= 7 || m >= 10 => "Stock",
        Some(_) if id.firmware == FIRMWARE && id.kernel_build != ORIGINAL_BUILD => "Custom",
        Some(_) => "Community",
    }
}


/// The kernel's number as the list of radios shows it: the Modified kernel reports the same number as the firmware's
/// own, 2.6.26.8-rt16, so "hf" is put after it. The number inside the kernel stays: the radio finds its drivers by it.
pub fn number(id: &Identity) -> String {
    if is_ours(id) && !id.kernel.is_empty() {
        format!("{} hf", id.kernel)
    } else {
        id.kernel.clone()
    }
}

/// The name of the kernel the radio runs, where these facts can tell: for the Kernel card when no kernel package is
/// in the folder to ask. None for any other kernel.
pub fn name(id: &Identity) -> Option<&'static str> {
    if is_ours(id) {
        Some(MODIFIED)
    } else if id.firmware == FIRMWARE && id.kernel_build == ORIGINAL_BUILD {
        Some(ORIGINAL)
    } else {
        None
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn radio(firmware: &str, build: &str) -> Identity {
        Identity { model: "Logitech MX25 Baby Board".to_string(), firmware: firmware.to_string(), kernel: "2.6.26.8-rt16".to_string(), kernel_build: build.to_string(), ..Default::default() }
    }

    #[test]
    fn the_kernels_are_named_by_their_build_lines() {
        let original = radio(FIRMWARE, ORIGINAL_BUILD);
        assert_eq!((kind(&original), number(&original), name(&original)), ("Community", "2.6.26.8-rt16".to_string(), Some(ORIGINAL)));
        // the three builds of the Modified kernel: two by their lines, the later ones by "hf"
        for build in [MODIFIED_BUILDS[0], MODIFIED_BUILDS[1], "#2 PREEMPT RT hf Sun Dec 06 22:17 EST 2026", "#3 PREEMPT RT hf Mon Jan 04 10:00 EST 2027"] {
            let ours = radio(FIRMWARE, build);
            assert_eq!((kind(&ours), number(&ours), name(&ours)), ("Custom", "2.6.26.8-rt16 hf".to_string(), Some(MODIFIED)), "{build}");
        }
        // a hand-made kernel on 9.0.2 is Custom and has no name; the same build line on another firmware is not ours
        let by_hand = radio(FIRMWARE, "#2 PREEMPT RT by hand");
        assert_eq!((kind(&by_hand), number(&by_hand), name(&by_hand)), ("Custom", "2.6.26.8-rt16".to_string(), None));
        assert_eq!((kind(&radio("7.7.3 r16676", "#1 PREEMPT")), name(&radio("7.7.3 r16676", "#1 PREEMPT"))), ("Stock", None));
        assert_eq!(kind(&radio("10.0.0 r16857", "#1 PREEMPT")), "Stock");
        assert_eq!(kind(&radio("9.0.1 r17084", "#1 PREEMPT RT other")), "Community");
        assert_eq!(kind(&radio("", "#1")), "");
        // without a kernel number read, no "hf" stands alone
        assert_eq!(number(&Identity { kernel_build: "#2 PREEMPT RT hf x".to_string(), ..Default::default() }), "");
    }
}
