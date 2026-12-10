# Credits and Third-Party Components

The code written for this software is released under the MIT License (`LICENSE`). The components listed below belong
to their authors and remain under their licenses.

## Related Projects

### Lyrion Music Server and the Community Firmware

- Lyrion Music Server (formerly Logitech Media Server): <https://lyrion.org>,
  <https://github.com/LMS-Community/slimserver>.
- Community Firmware for Squeezebox Radio (SqueezeOS and SqueezePlay): <https://github.com/ralph-irving/squeezeos>,
  <https://github.com/ralph-irving/squeezeplay>. Firmware images:
  <https://sourceforge.net/projects/lmsclients/files/squeezeos/>.
- Use: the packages are installed on Community Firmware 9.0.2 r17160, not modified, published at
  <https://sourceforge.net/projects/lmsclients/files/squeezeos/baby_9.0.2_r17160.zip/download>. Standalone Radio Apps
  replaces several firmware files on the radio (ten core Lua files, menu and applet files, `watchdog.conf`,
  `jive_alsa`, `busybox`, zlib); the Custom Wi-Fi Package replaces `loadAR6000l.sh`, `wlan` and `wpa_action`. Every
  replaced file, its original and the diff are listed in `changes/`.
- The firmware contains software by Logitech and other authors under their terms. The Custom Wi-Fi Package also
  carries `wlan.7x`, the `/etc/init.d/wlan` of Logitech's firmware 7.7.3, unchanged.

### Standalone Base and Standalone Radio

- Author: ssbrandsma. <https://github.com/ssbrandsma/SBStandalone-Base>,
  <https://github.com/ssbrandsma/SBStandalone-Radio>.
- License: Standalone Base is under the MIT License (its repository's `LICENSE`). The Standalone Radio
  repository contains no license file.
- Use: Standalone Radio Apps contains Standalone Base 0.7.0 and Standalone Radio 0.9.18, **modified**. The
  unmodified sources are linked in `upstream/`. The modified applet files are in `source/apps/package/payload/`. The
  modified native programs are in `source/apps/standalone-base-native/`: `sbproxy`, `sbwebserver` and
  `svgpngrenderer` from tag 0.7.0, `sbbase` from commit `da486b8` (Standalone Base 0.7.2). The diffs against the
  author's files are in `changes/`.
- The update functions of both are disabled in Standalone Radio Apps. Do not install a release from their author on a
  radio with this package.

### Atheros AR6002 Wi-Fi Driver and Chip Firmware

- Origin: Atheros AR6kSDK 2.2.1, build 83, as included in the Community Firmware with its 17 recipe patches
  (<https://github.com/ralph-irving/squeezeos>).
- License: the host driver is under the GNU General Public License, version 2. The chip firmware is Atheros
  software distributed with the driver.
- Use: the Custom Wi-Fi Package contains a modified driver and modified chip firmware. The complete modified
  source, a patch with every change, and build instructions are in `source/wifi/source/`. The unmodified driver source is
  the archive named in `upstream/README.md`.

## Other Components

| Component | Version | License | Use and modifications |
|---|---|---|---|
| Linux kernel | 2.6.26.8-rt16 | GPL-2.0 | Kernel Package. Three patches and the configuration are in `source/kernel/source/kernel/`. |
| BusyBox | 1.18.5, as built in Community Firmware 9.0.2 | GPL-2.0 | Standalone Radio Apps. `udhcp_get_option` rewritten in the firmware's own program with the length checks of CVE-2018-20679 and CVE-2019-5747 (`source/apps/firmware-patches/`). |
| jive_alsa, of the Community Firmware | as in Community Firmware 9.0.2 | as in the firmware | Standalone Radio Apps. A failed audio open is retried instead of ending the program (a binary patch, `source/build/build_patches.py`). |
| libraop, by philippe44 | commit `c14088d` | MIT | AirPlay receiver. `raop_server.c`, `raop_server.h` and `raop_streamer.c` modified by `source/apps/helpers/airplay/src/libraop_uesr.patch` and by the replacements in `source/build/build_airplay.py`. The unmodified source is linked as `upstream/libraop`. <https://github.com/philippe44/libraop> |
| crosstools, libmdns, mdnssd, mdnssvc, dmap-parser, by philippe44 | pinned commits in `source/build/deps_airplay.json` | MIT | AirPlay receiver. `cross_net.c` (crosstools) and `mdnsd.c` (mdnssvc) modified; diffs in `changes/`. <https://github.com/philippe44> |
| pithos | commit `fd21688` | GPL-3.0 | Read when `pdrelay` is built: the published partner identity in `pithos/pandora/data.py`. Not shipped. <https://github.com/pithos/pithos> |
| Mbed TLS | 3.6.7 | Apache-2.0 | TLS and cryptography in the helper programs. Not modified. <https://github.com/Mbed-TLS/mbedtls> |
| wolfSSL | 5.9.4 | GPL-3.0 | TLS in the Standalone Base proxy. Not modified. <https://github.com/wolfSSL/wolfssl> |
| curl | 8.23.0 | curl license | HTTP in the Standalone Base proxy. Not modified. <https://curl.se> |
| Mongoose | 7.24 | GPL-2.0 | Web server of Standalone Base, in place of the author's 7.17. `mongoose.c` modified (diff in `changes/`). <https://github.com/cesanta/mongoose> |
| zlib | 1.3.1, 1.3.2, 1.4 | zlib license | Compression. Replaces the firmware's zlib 1.2.3. Not modified. <https://zlib.net> |
| SDL_image | 1.2.5 (from SqueezePlay) with the 1.2.12 loaders | zlib license | Picture loading on the radio. `IMG_png.c` (1.2.5, ported to libpng 1.6) and `IMG_gif.c` (1.2.12, bounds checks) modified (`source/apps/sdl_image/`). <https://github.com/libsdl-org/SDL_image>, <https://github.com/ralph-irving/squeezeplay> |
| libpng | 1.6.59 | libpng license | Picture rendering. Not modified. |
| libjpeg-turbo | 3.2.0 and 3.2.1 | IJG and BSD-3-Clause | Picture rendering. In Standalone Base's programs (3.2.0) `jdcoefct.c` is modified to reduce memory use (`source/apps/standalone-base-native/src_libjpeg/`); in SDL_image (3.2.1) not modified. |
| SiriusXM reference client `sxm.py`, by andrew0 | as published | Not stated | SiriusXM helper. Its sign-in steps are followed, and its stream constant is read when `sxmrelay` is built. Not shipped. <https://github.com/andrew0/SiriusXM> |
| iHeartRadio plugin for Lyrion Music Server, by bpa | 1.2.0 | GPL-2.0 | iHeartRadio app. A station's stream kinds are tried in the plugin's order. No code is shipped. <https://github.com/bpa-code/bpaplugins> |
| pianobar | as published | MIT | Pandora helper. Station Mode uses the calls as pianobar makes them. No code is shipped. <https://github.com/PromyLOPh/pianobar> |
| libcodecs, by philippe44 | as published | MIT | AirPlay receiver. The PCM and WAV paths of `encoder.c` are copied from libcodecs. <https://github.com/Philippe44/libcodecs> |
| ALAC decoder, by David Hammerton | as in libraop | MIT-style permission | AirPlay receiver. `alac.c`, part of libraop. Not modified. |
| Atheros AR6kSDK 2.2.1.151 | 2.2.1.151 | GPL-2.0 | Custom Wi-Fi Package. Corrections in this later SDK release were carried back to the driver. <https://github.com/tjstyle/AR6kSDK-CAF> |
| squeezebox-bootstrap, by ssbrandsma | as published | MIT | UE Smart Radio Toolkit. The firmware offer (discovery, slimproto, Comet, HTTP) is a port of its server parts. <https://github.com/ssbrandsma/squeezebox-bootstrap> |
| Notes on Wi-Fi stability problems, by mw9 | SqueezeOS issue 25 | - | Custom Wi-Fi Package. Its finding that the chip cuts long beacons led to passive scanning. <https://github.com/ralph-irving/squeezeos/issues/25> |
| egui and eframe, and the Rust crates in `source/toolkit/Cargo.lock` | as locked | MIT or Apache-2.0, per crate | UE Smart Radio Toolkit. Not modified. |

License texts of the components shipped in Standalone Radio Apps are in the package's `NOTICES` and `COPYING` files.
The GPL-2.0 text for the Wi-Fi and kernel packages is in each package's `COPYING` file.

## Trademarks and Pictures

Logitech, UE Smart Radio and Squeezebox are trademarks of Logitech. The Lyrion name and logo belong to the Lyrion
Music Server project. AirPlay is a trademark of Apple Inc. SiriusXM, iHeartRadio, Pandora, LiveOne, SoundCloud,
Bandcamp and TuneIn are trademarks of their owners. This software is not affiliated with or endorsed by them.
