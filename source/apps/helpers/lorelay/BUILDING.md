# Building lorelay

lorelay is a single-file C helper that signs in to LiveOne as a visitor or with an account and serves the next track over a loopback port to an applet. It runs on the radio (ARMv5) and, for tests, on Windows.

## Compiler and target

- Compiler: Zig's C compiler (`zig cc`). The build script states no Zig version. Zig is obtained from https://ziglang.org/download/.
- Radio target: `-target arm-linux-musleabi -mcpu=arm926ej_s`, linked with `-static -lpthread`. The output is `lorelay`.
- Windows target: `-target x86_64-windows-gnu`, linked with `-lws2_32 -lbcrypt -lpthread`. The output is `lorelay.exe`.
- Flags used for both targets: `-Os -ffunction-sections -fdata-sections -Wall -Wextra -Wl,--gc-sections`.
- To keep local paths out of the binary, map the source folder and the Zig folder to `.` with `-ffile-prefix-map=<folder>=.` and `-fmacro-prefix-map=<folder>=.` (once with backslashes and once with forward slashes for each folder).

## Libraries

| Item | Version | Where it comes from |
|------|---------|---------------------|
| Mbed TLS | 3.6.7 | Mbed TLS source release, https://github.com/Mbed-TLS/mbedtls/releases |
| `armv5_atomics.c` | - | Radio build only: a C file for the ARMv5 target, compiled together with `lorelay.c` (it is not part of this folder). |

## Commands

Build Mbed TLS as a static library once per target. Compile every `.c` file in `<mbedtls>/library` to an object, then archive:

    zig cc -c <target flags> -Os -ffunction-sections -fdata-sections -I <mbedtls>/include -I <mbedtls>/library <prefix maps> -o <obj>/<name>.o <mbedtls>/library/<name>.c
    zig ar rcs <lib>/libmbed.a <obj>/*.o

`<target flags>` is `-target arm-linux-musleabi -mcpu=arm926ej_s` for the radio and `-target x86_64-windows-gnu` for Windows.

Radio build:

    zig cc -target arm-linux-musleabi -mcpu=arm926ej_s -Os -ffunction-sections -fdata-sections -I <mbedtls>/include -I <mbedtls>/library <prefix maps> -Wall -Wextra -Wl,--gc-sections -o <out>/lorelay lorelay.c <atomics>/armv5_atomics.c <arm-lib>/libmbed.a -static -lpthread

Windows build:

    zig cc -target x86_64-windows-gnu -Os -ffunction-sections -fdata-sections -I <mbedtls>/include -I <mbedtls>/library <prefix maps> -Wall -Wextra -Wl,--gc-sections -o <out>/lorelay.exe lorelay.c <win-lib>/libmbed.a -lws2_32 -lbcrypt -lpthread

Self-test (Windows build): `<out>/lorelay.exe --selftest`.
