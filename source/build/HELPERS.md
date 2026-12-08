<!-- HELPERS.md: how to build the five streaming helpers for the radio and check them against the released files. -->
# Building the streaming helpers

`build_helpers.py` builds the five helper programs that run on the radio and compares each one with the released
file, byte for byte:

| Program | Source in this repository | Released file |
|---|---|---|
| `sxmrelay` | `source/apps/helpers/sxmrelay/sxmrelay.c` | `apps/SiriusXM/sxmrelay` |
| `pdrelay` | `source/apps/helpers/pdrelay/pdrelay.c` | `apps/Pandora/pdrelay` |
| `lorelay` | `source/apps/helpers/lorelay/lorelay.c` | `apps/LiveOne/lorelay` |
| `screlay` | `source/apps/helpers/screlay/screlay.c` | `apps/SoundCloud/screlay` |
| `bcrelay` | `source/apps/helpers/bcrelay/bcrelay.c` | `apps/Bandcamp/bcrelay` |

All five are static ARMv5 Linux programs (`arm-linux-musleabi`, `-mcpu=arm926ej_s`), linked with the Mbed TLS 3.6.7
library and with `source/apps/helpers/sxmrelay/armv5_atomics.c`, which supplies the atomic operations the ARM926
lacks.

## Tools

- Windows. The Mbed TLS library names ten of its own source files in its messages, and those names are compiled in
  with the path separators of the computer that builds. The released files carry Windows separators, so the same
  bytes come only from a build on Windows.
- Zig 0.17.1 (`zig.exe`), from https://ziglang.org/download/. Zig supplies the C compiler, the linker, the archiver
  and the musl C library. Another Zig version gives different bytes.
- Python 3 (standard library only).
- Git, to fetch the pithos repository.

## Inputs

`deps_helpers.json` lists the public sources, each checked before use:

- Mbed TLS 3.6.7, the release archive `mbedtls-3.6.7.tar.bz2` (SHA-256 in the file). It is unpacked unchanged to
  `third_party/mbedtls/mbedtls-3.6.7` in the work folder. That path is part of the result: the library's file names
  are compiled in relative to the work folder.
- pithos, at the commit in the file. `pithos/pandora/data.py` holds the partner identity of the Pandora client
  `android-generic`. The build reads it as data and writes it to `gen/pd_partner.h` for `pdrelay`. The build also
  computes Blowfish's starting tables (the hexadecimal digits of pi), checks their published first words, and writes
  them to `gen/pd_tables.h`.

One input is not fetched by the build: `sxm.py` of the andrew0/SiriusXM project on GitHub
(https://github.com/andrew0/SiriusXM). `sxmrelay` is compiled with that client's fixed stream constant
(`HLS_AES_KEY`). The build reads the constant from the file and checks it against the SHA-256 in `build_helpers.py`,
so any copy of the file that carries the same constant will do. Give the file with `sxm-reference=<file>`, or put it
as `sxm.py` in a folder named with `--local`, or in the `--cache` folder (`fetch_all.py` copies it there).

`sxmrelay` also carries its version and build date as text (`SXM_VERSION`, `SXM_DATE` in `build_helpers.py`); they
are part of the released bytes.

## Command

```
python source/build/build_helpers.py --work <empty folder> --zig <path to zig.exe> sxm-reference=<path to sxm.py>
```

Options:

- `--local <folder>`: take archives from this folder (found by file name, checked by SHA-256) instead of downloading
  them.
- `--git pithos=<clone>`: use a local clone of pithos that contains the pinned commit.

The build unpacks the inputs into the work folder, copies the five sources and `armv5_atomics.c` to `src/`, compiles
the 109 `.c` files of Mbed TLS's `library` folder into `out/libmbed.a`, then builds each helper into `out/`. Every
compile uses `-Os -ffunction-sections -fdata-sections`, the two Mbed TLS include folders, and path maps that turn the
work folder and the Zig folder into `.`. The helpers are linked with `-Wl,--gc-sections -static -lpthread`;
`sxmrelay`, `screlay` and `bcrelay` are also stripped (`-s`).

## Result

The build ends with one line per program: `MATCH` when its SHA-256 equals the released file's in
`expected.sha256`, `DIFFERENT` otherwise. The exit code is 0 only when all five match.
