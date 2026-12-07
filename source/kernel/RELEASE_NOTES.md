# Release Notes — Kernel Package 1.0.7

| | |
|---|---|
| Version | 1.0.7 |
| Supported devices | UE Smart Radio, Squeezebox Radio |
| Required firmware | Community Firmware 9.0.2 r17160 |
| Modified kernel | Tested with the Custom Wi-Fi Package; not tested with the firmware's own Wi-Fi driver |

## Summary

The Kernel Package contains two Linux 2.6.26.8-rt16 kernels for Community Firmware 9.0.2 r17160: Modified kernel 1.0.7
(2.6.26.8-rt16 hf) and Community 9.0.2 kernel (Original). The Original kernel is the unmodified kernel supplied with
Community Firmware 9.0.2. The Modified kernel is that kernel with three corrections to SDIO interrupt handling, the
interface used by the Wi-Fi chip. The corrections resolve a hang when the Wi-Fi driver is unloaded and a loss of Wi-Fi
card interrupts that lasted until the radio was restarted. One kernel is installed at a time.

## Corrections in the Modified Kernel

- Resolves an issue where releasing the Wi-Fi chip's SDIO interrupt stopped the interrupt thread while the card's
  interrupt enable (CCCR IENx) was still set. A card interrupt in that window could make the thread exit early, and
  unloading the Wi-Fi driver hung. The card's interrupt enable is cleared first, then the thread is stopped
  (`0001-sdio-release-irq-clear-ienx-first`).
- Resolves an issue where the SDIO host controller driver counted card-interrupt enable and disable requests. After the
  interrupt thread exited on its abort path, the count could become negative and disable Wi-Fi card interrupts across
  driver reloads until the radio was restarted. The controller tracks the card interrupt as enabled or disabled, and a
  controller reset keeps the card interrupt signal enabled while it is in use
  (`0002-mx-sdhci-idempotent-sdio-irq-and-diag`).
- Resolves an issue where the SDIO interrupt thread, ending on its abort flag, could exit before `kthread_stop()` was
  called for it. `kthread_stop()` then did not return: unloading the Wi-Fi driver hung with the SDIO host held, and
  Wi-Fi could not be restarted until the radio was restarted. The thread exits only when `kthread_stop()` requests it
  (`0003-sdio-irq-thread-waits-for-kthread-stop`).

## Other Changes

- Read-only diagnostic counters under `/sys/module/mx_sdhci/parameters/`: `cint_isr_count` (card interrupts received
  with the signal enabled), `cint_without_en` (card interrupts received with the signal disabled), `cint_w1c_total`,
  `cint_w1c_dat1_low` and `cint_w1c_busy` (clears of a latched card interrupt when the interrupt is enabled, total,
  with DAT1 low, and with a request in progress), `cint_reset_while_en` (controller resets while the card interrupt
  was enabled).
- The setting `cint_dat1_only` (default `1`) clears a latched card interrupt, when the interrupt is enabled, only while
  no request is in progress and DAT1 is high. `0` selects the stock check. `cint_w1c_dat1_low` and `cint_w1c_busy`
  count only with `0`.
- Both kernels report version 2.6.26.8-rt16, which the firmware requires to load its drivers. The build line identifies
  the Modified kernel: `uname -v` prints `#2 PREEMPT RT hf` followed by the build date.
- The Custom Wi-Fi Package's driver detects the Modified kernel at load (`hif_kernel_fixed` reads 1) and disables its
  workarounds for the stock kernel's SDIO interrupt handling. With the Original kernel the workarounds stay enabled.

## Known Issues

- A firmware update installs the kernel supplied with that firmware. Reinstall the Modified kernel after the update.
- The installer stops without making changes on any firmware other than Community Firmware 9.0.2 r17160.
- Replacing the kernel carries risk. A radio whose kernel fails to start must be recovered from its backup firmware.
  See "Recovery" in `README.md`.

## Installation

Install with the UE Smart Radio Toolkit, on the Kernel card. For the manual installation and the installer's options,
see `README.md` in the package.

## Source and License

The three patches, their order (`series`) and the kernel configuration (`config-2.6.26.8-rt16`) are in
`source/kernel/`. Both kernels and the corrections are distributed under the GNU General Public License, version 2
(`COPYING`).
