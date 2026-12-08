<!-- BASE.md: how to build the Standalone Base native programs of Standalone Radio Apps and check them against the released files. -->
# Building the Standalone Base native programs

`build_base.py` builds the four Standalone Base programs that Standalone Radio Apps installs on the radio and compares
each one with the released file, byte for byte:

| Program | Built from | Released file |
|---|---|---|
| `sbbase` | the author's tree at tag 0.7.2, with `source/apps/standalone-base-native/src072/native/` laid over it | `apps/StandaloneBase/sbbase` |
| `sbproxy` | the author's tree at tag 0.7.0, with `source/apps/standalone-base-native/native/` laid over it, linked with libcurl and wolfSSL | `apps/StandaloneBase/sbproxy` |
| `sbwebserver` | the same 0.7.0 tree, with the `.c` files of zlib 1.3.1 (except `gz*`) compiled in | `apps/StandaloneBase/sbwebserver` |
| `svgpngrenderer` | the same 0.7.0 tree, linked with libpng, zlib 1.3.2 and libjpeg-turbo (with `source/apps/standalone-base-native/src_libjpeg/src/jdcoefct.c` in place of the original) | `apps/StandaloneBase/svgpngrenderer` |

All four are static ARMv5 Linux programs (`-target arm-linux-musleabi -mcpu=arm926ej_s`), each linked with
`source/apps/helpers/sxmrelay/armv5_atomics.c` (the atomic operations the ARM926 lacks); `sbproxy` is also linked with
`source/apps/standalone-base-native/armv5_sync.c` (the memory barrier libcurl and wolfSSL call).

## Tools

- Windows. `sbwebserver` names one of its source files in its messages (`.\native\sbwebserver\third_party\mongoose.c`),
  with the path separators of the computer that builds. The released file carries Windows separators, so the same
  bytes come only from a build on Windows. The script stops on any other system.
- Zig 0.17.1 (`zig.exe`), from https://ziglang.org/download/. Zig supplies the C compiler, the linker, the archiver
  and the musl C library. Another Zig version gives different bytes.
- CMake 4.4.3 (https://cmake.org/download/) and Ninja 1.13.2 (https://github.com/ninja-build/ninja/releases), for
  the five libraries. The script prints the versions it finds and names the released ones when they differ.
- Python 3 (standard library only).
- Git, to fetch the repositories below.

## Inputs

`deps_base.json` lists the public sources, each checked before use (an archive by its SHA-256, a repository by its
commit):

| Name | Version | Source | Placed at (in the work folder) |
|---|---|---|---|
| `standalone-base-0.7.0` | tag 0.7.0 | https://github.com/ssbrandsma/SBStandalone-Base.git, commit `0a4b50e8` | `src/standalone-base-0.7.0` |
| `standalone-base-0.7.2` | tag 0.7.2 | the same repository, commit `da486b85` | `src/standalone-base-0.7.2` |
| `wolfssl` | 5.9.4-stable | the tag's archive on GitHub (saved as `wolfssl-5.9.4-stable.tar.gz`) | `third_party/wolfssl_5.9.4/wolfssl-5.9.4-stable` |
| `curl` | 8.23.0 | `curl-8.23.0.tar.gz` from https://curl.se/download/ | `deps/curl-8.23.0` |
| `zlib-1.3.1` | 1.3.1 | `zlib-1.3.1.tar.gz`, the release archive | `deps/zlib-1.3.1` |
| `zlib-1.3.2` | 1.3.2 | https://github.com/madler/zlib.git, commit `da607da7` | `deps/zlib-1.3.2` |
| `libpng` | 1.6.59 | https://github.com/pnggroup/libpng.git, commit `cd952f49` | `deps/libpng-1.6.59` |
| `libjpeg-turbo` | 3.2.0 | https://github.com/libjpeg-turbo/libjpeg-turbo.git, commit `c85e6b90` | `deps/libjpeg-turbo-3.2.0` |

The full commits and hashes are in `deps_base.json`. The three image-library commits are the ones the author's
`scripts/build-image-libs.sh` (tag 0.7.2) pins.

The wolfSSL location is part of the result: `sbproxy` carries the names of six wolfSSL source files relative to the
work folder (for example `third_party/wolfssl_5.9.4/wolfssl-5.9.4-stable/src/internal.c`). The other sources leave no
path in the programs.

## Command

```
python source/build/build_base.py --work <empty folder> --zig <path to zig.exe> --cmake <path to cmake.exe> --ninja <path to ninja.exe>
```

Options:

- `--local <folder>`: take archives from this folder (found by file name, checked by SHA-256) instead of downloading
  them.
- `--git standalone-base=<clone>`: use a local clone of SBStandaloneBase that holds both commits.
- `--git <name>=<clone>`: use a local clone of `zlib-1.3.2`, `libpng` or `libjpeg-turbo` that holds the pinned commit.
- `--tree <name>=<folder>`: use an already unpacked source folder for the input `<name>`. The folder is copied as it
  is and is not checked; use it only for a copy known to be the pinned commit.

## What the build does

1. Places the inputs in the work folder and copies this repository's changed files over them: `native/` over the
   0.7.0 tree's `native/`, `src072/native/` over the 0.7.2 tree's `native/`, `src_libjpeg/src/` over libjpeg-turbo's
   `src/`.
2. Writes a CMake toolchain file for the radio (`toolchain/zig_arm_toolchain.cmake`: `zig cc -target
   arm-linux-musleabi -mcpu=arm926ej_s`, Zig's `ar` and `ranlib`, `-static`).
3. Builds, with CMake and Ninja, each with `-Os -ffunction-sections -fdata-sections` and path maps that turn the work
   folder and the Zig folder into `.`:
   - wolfSSL into `tls/`, with `-Wno-date-time -DWOLFSSL_NO_ASN_STRICT -DSP_INT_BITS=4096 -DWOLFSSL_STATIC_RSA`,
     `MinSizeRel`, TLS 1.3, alternative certificate chains and the curl compatibility layer on; DTLS, examples, tests
     and ML-KEM off. Five lines are appended to the installed `wolfssl/options.h` so that programs built against it
     use the same integer and RSA capacity.
   - libcurl into `tls/`, with wolfSSL as its only TLS library, HTTP and HTTPS only, no compression, HTTP/2, IDN,
     PSL, threaded resolver, Unix sockets, socket pair or eventfd (the radio's kernel lacks eventfd with flags).
     The full option list is in `build_base.py`.
   - zlib 1.3.2 and libpng into `image/` (libpng with its prebuilt `pnglibconf.h`), libjpeg-turbo's `jpeg-static`
     target without SIMD (`MinSizeRel`) into `jpeg/`.
4. Compiles each program with `zig cc`, `-Os -ffunction-sections -fdata-sections -Wl,--gc-sections -s -static
   -Wno-date-time`, path maps that turn the staged tree, the work folder and the Zig folder into `.`, and the sources,
   defines and libraries listed in `build_base.py` (taken from the author's build scripts), into `out/`.

The programs must be compiled from the staged trees at their full Windows paths, as the script does: the path map
turns `<tree>\native\sbwebserver\third_party\mongoose.c` into the `.\native\...` name the released `sbwebserver`
carries.

`sbwebserver` also reports the date and time it was compiled (`__DATE__` and `__TIME__` in `system_info.c`), so they
are part of the released bytes. The script compiles it with `SOURCE_DATE_EPOCH` set to the released file's moment
(the `epoch` value in `build_base.py`); the compiler formats that value in UTC.

## Result

The build ends with one line per program: `MATCH` when its SHA-256 equals the released file's in `expected.sha256`,
`DIFFERENT` otherwise. The exit code is 0 only when all four match.
