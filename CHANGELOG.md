# Changelog

Each release of UE Smart Radio Toolkit and its packages, newest first. The downloads of each release are on its
Release page; the full list of changes in each component is in its release notes in `release/`.

## 1.1.1 (2026-12-21)

Backup row: the text and the progress bar stay clear of the Stop button. No Stop button during a restore. The packages are unchanged.

| Component | Version | Release notes |
|---|---|---|
| UE Smart Radio Toolkit | 1.1.56 | [`release/RELEASE_NOTES_Toolkit.md`](release/RELEASE_NOTES_Toolkit.md) |
| Standalone Radio Apps | 1.0.14 | [`release/RELEASE_NOTES_Apps.md`](release/RELEASE_NOTES_Apps.md) |
| Custom Wi-Fi Package | 2.2.1.383_hf | [`release/RELEASE_NOTES_Wifi.md`](release/RELEASE_NOTES_Wifi.md) |
| Kernel Package | 1.0.7 | [`release/RELEASE_NOTES_Kernel.md`](release/RELEASE_NOTES_Kernel.md) |

## 1.1 (2026-12-20)

Linux support, a Stop button for backups, and backup progress. The packages are unchanged.

| Component | Version | Release notes |
|---|---|---|
| UE Smart Radio Toolkit | 1.1.55 | [`release/RELEASE_NOTES_Toolkit.md`](release/RELEASE_NOTES_Toolkit.md) |
| Standalone Radio Apps | 1.0.14 | [`release/RELEASE_NOTES_Apps.md`](release/RELEASE_NOTES_Apps.md) |
| Custom Wi-Fi Package | 2.2.1.383_hf | [`release/RELEASE_NOTES_Wifi.md`](release/RELEASE_NOTES_Wifi.md) |
| Kernel Package | 1.0.7 | [`release/RELEASE_NOTES_Kernel.md`](release/RELEASE_NOTES_Kernel.md) |

## 1.0.1 (2026-12-11)

The Custom Wi-Fi Package sends the radio's own name to the router: the rejoin helper used the fixed name
`SqueezeboxRadio`, and a name ending in "r" lost that letter. The other components are unchanged.

| Component | Version | Release notes |
|---|---|---|
| UE Smart Radio Toolkit | 1.0.50 | [`release/RELEASE_NOTES_Toolkit.md`](release/RELEASE_NOTES_Toolkit.md) |
| Standalone Radio Apps | 1.0.14 | [`release/RELEASE_NOTES_Apps.md`](release/RELEASE_NOTES_Apps.md) |
| Custom Wi-Fi Package | 2.2.1.383_hf | [`release/RELEASE_NOTES_Wifi.md`](release/RELEASE_NOTES_Wifi.md) |
| Kernel Package | 1.0.7 | [`release/RELEASE_NOTES_Kernel.md`](release/RELEASE_NOTES_Kernel.md) |

## 1.0 (2026-12-08)

First public release.

| Component | Version | Release notes |
|---|---|---|
| UE Smart Radio Toolkit | 1.0.50 | [`release/RELEASE_NOTES_Toolkit.md`](release/RELEASE_NOTES_Toolkit.md) |
| Standalone Radio Apps | 1.0.14 | [`release/RELEASE_NOTES_Apps.md`](release/RELEASE_NOTES_Apps.md) |
| Custom Wi-Fi Package | 2.2.1.382_hf | [`release/RELEASE_NOTES_Wifi.md`](release/RELEASE_NOTES_Wifi.md) |
| Kernel Package | 1.0.7 | [`release/RELEASE_NOTES_Kernel.md`](release/RELEASE_NOTES_Kernel.md) |

The packages are installed on Community Firmware 9.0.2 r17160. Every released program can be rebuilt from this
repository (`source/build/`); every file's origin and every change to third-party code are recorded in `changes/`.
