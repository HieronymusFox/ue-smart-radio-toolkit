# Upstream Originals

The third-party code this software is based on, at the exact versions used. The folders here are git submodules:
links to the authors' own repositories at one commit each. They are filled by `git clone --recurse-submodules` or
`git submodule update --init`.

| Folder | Contents | Repository and commit | License |
|---|---|---|---|
| `standalone-base` | Standalone Base source at tag 0.7.0. The package's `sbbase` is built from the author's commit `da486b8` (his 0.7.2 release; the repository has no 0.7.2 tag). | <https://github.com/ssbrandsma/SBStandalone-Base>, `0a4b50e` | MIT |
| `standalone-radio` | Standalone Radio source at tag 0.9.18. | <https://github.com/ssbrandsma/SBStandalone-Radio>, `edf1b35` | No license file in the repository |
| `libraop` | The AirPlay receiver library. | <https://github.com/philippe44/libraop>, `c14088d` | MIT |

The changes made to Standalone Base and Standalone Radio are commits on the authors' code in this repository's
branches `standalone-base/ue-smart-radio`, `standalone-base/ue-smart-radio-sbbase` and
`standalone-radio/ue-smart-radio`. Every change to third-party code is also a diff in `changes/`.

## Other Originals

| Original | Version | Published at |
|---|---|---|
| Standalone Base release package | `StandaloneBase-0.7.0-baby.zip` | <http://49.12.198.91/sbstandalonebase/StandaloneBase-0.7.0-baby.zip> (the address in the author's release record) |
| Standalone Radio release package | `StandaloneRadio-0.9.18.zip` | <http://49.12.198.91/sbstandalone/StandaloneRadio-0.9.18.zip> (the address in the author's release record) |
| Community Firmware | 9.0.2 r17160 | <https://sourceforge.net/projects/lmsclients/files/squeezeos/baby_9.0.2_r17160.zip/download> |
| Atheros AR6kSDK 2.2.1 build 83, the Wi-Fi host driver source (GPL-2.0) | as fetched by the Community Firmware's recipe | <http://ralph.irving.sdf.org/squeezeos/atheros-ar6ksdk.build_sw.83.tar.gz> |
| The Community Firmware's recipes and patches for the Atheros driver and the kernel | commit `dc63ce3` | <https://github.com/ralph-irving/squeezeos> |
| Linux kernel | 2.6.26.8-rt16, as built for Community Firmware 9.0.2 | <https://github.com/ralph-irving/squeezeos> |
| Mbed TLS | 3.6.7 | <https://github.com/Mbed-TLS/mbedtls> |
| wolfSSL | 5.9.4 | <https://github.com/wolfSSL/wolfssl> |
| curl | 8.23.0 | <https://curl.se> |
| zlib | 1.3.1, 1.3.2, 1.4 | <https://zlib.net> |
| libpng | 1.6.59 | <https://github.com/pnggroup/libpng> |
| libjpeg-turbo | 3.2.0, 3.2.1 | <https://github.com/libjpeg-turbo/libjpeg-turbo> |
| SDL_image | 1.2.5 (SqueezePlay commit `758bc11`) and 1.2.12 | <https://github.com/ralph-irving/squeezeplay>, <https://github.com/libsdl-org/SDL_image> |
| Mongoose | 7.24 | <https://github.com/cesanta/mongoose> |

The exact archive checksums and commits are in `source/build/deps_*.json` and `changes/README.md`; the build and check
scripts fetch each original from these addresses and verify it.

## Updates From the Authors

Standalone Radio Apps contains modified versions of Standalone Base and Standalone Radio. Their update functions are
disabled. A release from their author is not compatible with the package. Do not install it on a radio with the
package.
