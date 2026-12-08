# Building sxmrelay

sxmrelay is the SiriusXM helper that runs on the radio: a single C program that signs in to the listener's SiriusXM
account, reduces the channel list, and turns one channel's AES-128 HLS stream into continuous ADTS AAC.

## Compiler and target

- Compiler: Zig, used as a C compiler (`zig cc`) and archiver (`zig ar`). The build script names no Zig version.
- Radio target: `-target arm-linux-musleabi -mcpu=arm926ej_s`, linked with `-static -lpthread`. Output name: `sxmrelay`.
- PC target (for the self-checks only): `-target x86_64-windows-gnu`, linked with `-lws2_32 -lbcrypt -lpthread`.
  Output name: `sxmrelay.exe`.
- Flags for the library and the relay: `-Os -ffunction-sections -fdata-sections`, include paths `<mbedtls>/include`
  and `<mbedtls>/library`, and `-ffile-prefix-map` / `-fmacro-prefix-map` options that map the build folders to `.` so
  that no local path is compiled in (Mbed TLS names its source files with `__FILE__`).
- The relay adds `-Wall -Wl,--gc-sections -s`.

## Library

| Library | Version | Source |
|---|---|---|
| Mbed TLS | 3.6.7 | The `mbedtls-3.6.7` source tree, placed at `<mbedtls>`. Every `.c` file in `<mbedtls>/library` is compiled. |

## Source files

- `sxmrelay.c` - the relay, for both targets.
- `armv5_atomics.c` - the atomic compare-and-swap helpers an ARMv5 build needs; compiled and linked only for the radio
  target.

## Definitions given to the relay

| Definition | Meaning |
|---|---|
| `SXM_VERSION="<x.y.z>"` | The program's version, three numbers. Without it the program reports "unnumbered". |
| `SXM_DATE="<YYYY-MM-DD>"` | The date shown beside the version. Optional; empty when not given. |
| `SXM_KEY_B64="<base64>"` | The fixed stream constant, base64 of the HLS AES-128 key. Optional; without it the relay is built without the constant and it is supplied at run time with `--key-b64` or `--key-file`. The build script reads the constant from a reference client script containing a line of the form `HLS_AES_KEY = base64.b64decode('<base64>')`. |

## Commands, in order

Set `<zig>` to the Zig executable, `<mbedtls>` to the Mbed TLS source folder, `<out>` to a build folder and
`<src>` to the folder holding the two source files. The commands are given for the radio target; for the PC target
replace the `-target` and `-mcpu` options and the link options with those listed above, drop `armv5_atomics.c`, and
use `<out>/win` and `sxmrelay.exe`.

1. Create the folders:

       mkdir <out>/arm/obj

2. Compile each `.c` file of `<mbedtls>/library` to an object (repeat for every file; the script runs these in
   parallel):

       <zig> cc -c -target arm-linux-musleabi -mcpu=arm926ej_s -Os -ffunction-sections -fdata-sections \
           -I <mbedtls>/include -I <mbedtls>/library \
           -ffile-prefix-map=<project>=. -fmacro-prefix-map=<project>=. \
           -o <out>/arm/obj/<file>.o <mbedtls>/library/<file>.c

   `<project>` is the folder that contains your build folders and the Mbed TLS tree; add the same two options for
   the folder holding the Zig executable. The script also maps each folder written with forward slashes.

3. Archive the objects:

       <zig> ar rcs <out>/arm/libmbed.a <out>/arm/obj/*.o

4. Compile and link the relay:

       <zig> cc -target arm-linux-musleabi -mcpu=arm926ej_s -Os -ffunction-sections -fdata-sections \
           -I <mbedtls>/include -I <mbedtls>/library \
           -ffile-prefix-map=<project>=. -fmacro-prefix-map=<project>=. \
           -Wall -Wl,--gc-sections -s \
           -DSXM_VERSION="<x.y.z>" -DSXM_DATE="<YYYY-MM-DD>" -DSXM_KEY_B64="<base64>" \
           -o <out>/arm/sxmrelay <src>/sxmrelay.c <src>/armv5_atomics.c <out>/arm/libmbed.a \
           -static -lpthread

5. Optional, on the PC target: build `sxmrelay.exe` as in step 4 (without `armv5_atomics.c`) and run its checks, which
   need no account:

       <out>/win/sxmrelay.exe --check --ca <cacert.pem>
## Build environment

The script sets `ZIG_LOCAL_CACHE_DIR` and `ZIG_GLOBAL_CACHE_DIR` to folders inside the build folder so that Zig keeps
its caches there. This is optional.
