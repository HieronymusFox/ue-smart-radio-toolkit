# AIRPLAY.md: how to build the AirPlay receiver uesr-airplay from this repository and check it against the released file

## What is built

`uesr-airplay`, the AirPlay 1 (RAOP) receiver of the AirPlay app, a static ARMv5 Linux executable (musl libc,
soft-float). The released copy is `apps/AirPlay/uesr-airplay` in the Standalone Radio Apps package; its SHA-256 is in
`expected.sha256`.

## Tools

- Python 3 (standard library only).
- Zig 0.17.1, from https://ziglang.org/download/ (used as `zig cc` and `zig ar`). Another Zig version gives a different
  file.
- git, to fetch the dependencies and to apply `apps/helpers/airplay/src/libraop_uesr.patch`.

## Dependencies

Listed with their addresses and checksums in `deps_airplay.json` and fetched by the build script:

| Name | Source | Version |
| --- | --- | --- |
| Mbed TLS | https://github.com/Mbed-TLS/mbedtls/releases/download/mbedtls-3.6.7/mbedtls-3.6.7.tar.bz2 | 3.6.7, SHA-256 `a7e8bcbec0e6f761b4af24f25677626b35f762f68eef79c08677a363212d11f6` |
| libraop | https://github.com/philippe44/libraop.git | commit `c14088da44df37f58ef7a45b8ce8a3cbc051c5e4` |
| crosstools | https://github.com/philippe44/crosstools.git | commit `306aa411eba6996a8cc865319fe00706dee6d93d` |
| libmdns | https://github.com/philippe44/libmdns.git | commit `d7f58bf2791c3c25fd729d739a9267ce9db5b696` |
| mdnssd | https://github.com/philippe44/mdnssd.git | commit `f65c30abb04384451e1b6696bc5e8aff9b63edc7` |
| mdnssvc | https://github.com/philippe44/mdnssvc.git | commit `314b5d80e36d7becc797f3000a713c8a56444145` |
| dmap-parser | https://github.com/philippe44/dmap-parser.git | commit `2f8ee61e2427a177beea919d72dde8931084fe51` |

mdnssd and mdnssvc are submodules of libmdns and are placed in its `mdnssd` and `mdnssvc` folders. The mdnssd commit
is not the one libmdns's submodule entry names; it is the one the released file was built from. libraop's other
submodules are not used; its libcodecs encoder is replaced by `apps/helpers/airplay/src/encoder.c`.

## Command

From the repository's `source/build` folder:

    python build_airplay.py --work <empty folder> --zig <path to zig 0.17.1>

Options: `--local <folder>` takes the Mbed TLS archive from a folder instead of downloading it (it is found by file
name and checked by SHA-256); `--git <name>=<folder>` takes a dependency from a local clone that holds its commit.

## What the script does

1. Places the dependencies under `<work>/deps`.
2. Compiles every `.c` file of Mbed TLS's `library` folder with its default configuration
   (`-target arm-linux-musleabi -mcpu=arm926ej_s -Os -ffunction-sections -fdata-sections`) and archives them as
   `<work>/lib/libmbed.a`.
3. Copies libraop's `src` folder to `<work>/gen/libraop_patched`, applies `libraop_uesr.patch` with
   `git apply --ignore-whitespace`, and makes the text replacements held in the script in `raop_streamer.c`,
   `raop_server.c`, a copy of crosstools' `cross_net.c` and a copy of libmdns's `mdnssvc` folder (`mdnsd.c`). They are
   described in `apps/helpers/airplay/BUILDING.md`. A replacement that does not match stops the build.
4. Compiles the sixteen sources with `-target arm-linux-musleabi -mcpu=arm926ej_s -Os -ffunction-sections
   -fdata-sections -D_GNU_SOURCE -std=gnu11 -Wno-deprecated-non-prototype -Wno-int-conversion` and links them, in the
   order the script lists, with `libmbed.a` and `-static -lpthread -lm -Wl,--gc-sections -s` into
   `<work>/out/uesr-airplay`.
5. Prints `MATCH` when the SHA-256 of the result equals the released file's, `DIFFERENT` otherwise.

The receiver's log lines carry the line numbers of `main.c`, `raop_server.c` and `raop_streamer.c`, so a change to
those files that adds or removes a line changes the result even when the code is the same. The file holds no paths
of the build folder, so the work folder may be anywhere.
