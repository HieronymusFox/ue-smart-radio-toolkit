# Kernel Package for UE Smart Radio and Squeezebox Radio

| | |
|---|---|
| Version | 1.0.7 |
| Supported devices | UE Smart Radio, Squeezebox Radio |
| Required firmware | Community Firmware 9.0.2 r17160, SSH enabled |

## Overview

This package installs one of two Linux 2.6.26.8-rt16 kernels:

| Kernel | Description |
|---|---|
| Modified kernel 1.0.7 (2.6.26.8-rt16 hf) | The Community Firmware 9.0.2 kernel with three corrections to SDIO interrupt handling, the interface used by the Wi-Fi chip. Tested with the Custom Wi-Fi Package; not tested with the firmware's own Wi-Fi driver. |
| Community 9.0.2 kernel (Original) | The unmodified kernel supplied with Community Firmware 9.0.2. |

The Modified kernel is optional. The Custom Wi-Fi Package works with either kernel: its driver contains workarounds for
the same defects, and the Modified kernel corrects them in the kernel itself.

**Warning:** Replacing the kernel carries risk. A radio whose kernel fails to start must be recovered from its backup
firmware. See "Recovery".

## Installation

### UE Smart Radio Toolkit

1. Copy `kernel-1.0.7.zip` to the Toolkit's Packages folder.
2. Select the radio. On the Kernel card, click Select package and choose a kernel.
3. Click the Install button. The radio restarts when the installation is complete.

### Manual

Unpack `kernel-1.0.7.zip`, copy the folder `kernel-1.0.7` to the radio and run the installer:

    scp -O -r kernel-1.0.7 root@<radio address>:/tmp/
    ssh root@<radio address>
    cd /tmp/kernel-1.0.7
    sh install.sh --check
    sh install.sh
    reboot

| Command | Action |
|---|---|
| `sh install.sh --check` | Checks the radio. Makes no changes. |
| `sh install.sh` | Installs the Modified kernel. |
| `sh install.sh --original` | Installs the Original kernel. |
| `sh install.sh --state` | Reports the installed kernel: `original`, `modified` or `unknown`, with `restart needed` if the radio has not yet restarted on it. |
| `--accept-unknown` | Allows installation over a kernel that is neither of the two. |

The new kernel is used after the next restart. `/tmp` is cleared by a restart; copy the folder again to run
`sh install.sh --state` afterwards.

## Installation Process

The installer writes the kernel to a new flash volume, reads it back, compares it with the checksum in `VERSION`, and
then makes it the active kernel in a single step. The previous kernel is kept on the radio as `kernel_prev`; one
previous kernel is kept.

The installer does not write the backup firmware (`kernel_bak`, `cramfs_bak`), the root file systems, the apps volume
or the boot loader.

The installer stops without making changes if:

- the firmware is not Community Firmware 9.0.2 r17160;
- the installed kernel is neither of the two and `--accept-unknown` is not given;
- the radio is running its backup firmware, or a firmware update is in progress;
- the flash has fewer than 25 free blocks;
- `Image` or `Image.original` does not match its checksum in `VERSION`.

## Identifying the Installed Kernel

Both kernels report version 2.6.26.8-rt16, which the firmware requires to load its drivers. The build line identifies
the Modified kernel: `uname -v` prints `#2 PREEMPT RT hf` followed by the build date.

## Firmware Updates

A firmware update installs the kernel supplied with that firmware. Install the Modified kernel again after the update.

## Recovery

The radio has a backup firmware with its own kernel, which this package does not modify. According to the firmware
documentation, holding the rewind button while switching the radio on starts the backup firmware. Reinstall the
firmware from there.

## Package Contents

- `install.sh`: installer.
- `VERSION`: version, sizes and checksums verified by the installer.
- `Image`: Modified kernel 1.0.7 (2.6.26.8-rt16 hf).
- `Image.original`: Community 9.0.2 kernel (Original), as in the Community Firmware 9.0.2 r17160 image.
- `source/kernel/`: the three corrections as patches (`series` gives the order) and the kernel configuration.
- `package.ini`, `state.sh`, `MD5SUMS`: used by the UE Smart Radio Toolkit.
- `RELEASE_NOTES.md`: the corrections in the Modified kernel, other changes and known issues.
- `SHA256SUMS`: SHA-256 checksums of every file in this package.
- `COPYING`: GNU General Public License, version 2.

## Kernel Corrections

| Patch | Correction |
|---|---|
| `0001-sdio-release-irq-clear-ienx-first` | When a driver releases its SDIO interrupt, the card's interrupt enable is cleared before the interrupt thread is stopped. The card can no longer raise an interrupt while the thread stops. |
| `0002-mx-sdhci-idempotent-sdio-irq-and-diag` | The controller tracks the SDIO interrupt as enabled or disabled instead of as a count. The count can no longer become negative and disable card interrupts until the next restart. Adds read-only counters under `/sys/module/mx_sdhci/parameters/`. |
| `0003-sdio-irq-thread-waits-for-kthread-stop` | Unloading the driver no longer hangs while waiting for an SDIO interrupt thread that has already exited. |

The Modified kernel is built from Linux 2.6.26 with the SqueezeOS patch series for this radio, followed by these three
patches, using the configuration in `source/kernel/`.

## License

Both kernels and the corrections are distributed under the GNU General Public License, version 2 (`COPYING`).
