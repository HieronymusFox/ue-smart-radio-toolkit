# Standalone Radio Apps 1.0.14

| | |
|---|---|
| Version | 1.0.14 |
| Supported devices | UE Smart Radio, Squeezebox Radio |
| Required firmware | Community Firmware 9.0.2 r17160 |

## Overview

Standalone Radio Apps adds streaming apps that run on the radio without a music server: Standalone Base, Standalone
Radio, SiriusXM, iHeartRadio, Pandora, LiveOne, SoundCloud, Bandcamp and AirPlay. It also updates the home menu and
icons and replaces several firmware programs with corrected versions.

Component versions: Base 0.1.37, Radio 0.1.32, SiriusXM 0.1.71, iHeartRadio 0.1.18, Pandora 0.1.22, LiveOne 0.1.29, AirPlay 0.1.46, SoundCloud 0.1.2, Bandcamp 0.1.2.

AirPlay uses a 5-second start buffer. Sound starts about 5 seconds after playback starts on the sending device, and
again after a pause or a skip.

## Storage

The apps are installed on a dedicated 64 MB flash volume (the apps volume). The installer creates the volume if it does
not exist.

At startup the apps are loaded only if the radio's firmware is the version this package was built for. After a firmware
update the radio starts with the stock menus and the apps stay inactive until a package for the new firmware is
installed. Stations, sign-ins and settings remain on the apps volume.

## Installation

### UE Smart Radio Toolkit

1. Copy `standaloneradioapps-1.0.14.zip` to the Toolkit's Packages folder.
2. Select the radio. On the Apps card, click Select package and choose this package.
3. Click the Install or Update button. The radio restarts when the installation is complete.

### Manual

Run as root on the radio, from the package folder:

    sh install.sh --check       Checks compatibility. Makes no changes.
    sh install.sh               Checks, then installs.

Restart the radio after the installation.

Files that the installer replaces or removes are first copied to `/mnt/sbdata/.standaloneradioapps-pull` with a
checksum list (`SUMS`). Copy that folder to a computer, then delete it from the radio. The original `rcS.local`, the
three music-server settings and the catalog are also kept on the radio in `/etc/standaloneradioapps/own`.

## Removal

| Option | Command | Result |
|---|---|---|
| Keep apps and stations | `sh /etc/standaloneradioapps/install.sh --uninstall --keep-volume` | Disables the apps. The radio starts with the stock menus. The apps volume, stations, sign-ins and settings are kept for a later installation. |
| Remove everything | `sh /etc/standaloneradioapps/install.sh --uninstall` | Also deletes the apps volume, app settings, sign-ins, caches and Standalone Base data, and restores the original music-server settings. |

Restart the radio after either command. If the apps are running when "Remove everything" is used, restart the radio and
run the same command again to delete the apps volume.

The original files in `/etc/standaloneradioapps/own` are kept until "Remove everything" restores them.

In the Toolkit, click Remove on the Apps card. The option "Keep my apps and stations on the radio" corresponds to
`--keep-volume`.

## Exit Codes

| Code | Meaning |
|---|---|
| 0 | Completed. |
| 1 | Stopped by a check. Nothing was changed. |
| 2 | Incorrect usage. |
| 3 | Stopped before completion. Run the same command again. |
| 4 | Restart the radio, then run the same command again. |
| 5 | The apps volume is ready. Copy the package files to `/mnt/sbdata/.standaloneradioapps` and run the command again. |

## Package Contents

- `install.sh`: installer and uninstaller.
- `payload/`: the files installed on the radio.
- `VERSION`: every installed file with its location and MD5 checksum, and the MD5 checksum of the firmware file it
  replaces.
- `package.ini`, `state.sh`, `MD5SUMS`: used by the UE Smart Radio Toolkit. Not used by `sh install.sh`. Copies of
  `package.ini` and `state.sh` are kept in `/etc/standaloneradioapps` with the installer.
- `RELEASE_NOTES.md`: the apps in this package, the Home menu and the component versions.
- `SHA256SUMS`: SHA-256 checksums of every file in this package.
- `COPYING`, `NOTICES`: licenses.
