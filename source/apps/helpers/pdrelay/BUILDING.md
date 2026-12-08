# Building pdrelay

pdrelay is a single-file C helper that signs in to Pandora's device interface and serves the listener's stations and track lists to an applet over a loopback port. It runs on the radio (ARMv5) and, for tests, on Windows.

## Compiler and target

- Compiler: Zig's C compiler (`zig cc`). The build script states no Zig version. Zig is obtained from https://ziglang.org/download/.
- Radio target: `-target arm-linux-musleabi -mcpu=arm926ej_s`, linked with `-static -lpthread`. The output is `pdrelay`.
- Windows target: `-target x86_64-windows-gnu`, linked with `-lws2_32 -lbcrypt -lpthread`. The output is `pdrelay.exe`.
- Flags used for both targets: `-Os -ffunction-sections -fdata-sections -Wall -Wextra -Wl,--gc-sections`.
- To keep local paths out of the binary, map the source folder and the Zig folder to `.` with `-ffile-prefix-map=<folder>=.` and `-fmacro-prefix-map=<folder>=.` (once with backslashes and once with forward slashes for each folder).

## Libraries and inputs

| Item | Version | Where it comes from |
|------|---------|---------------------|
| Mbed TLS | 3.6.7 | Mbed TLS source release, https://github.com/Mbed-TLS/mbedtls/releases |
| `armv5_atomics.c` | - | Radio build only: a C file for the ARMv5 target, compiled together with `pdrelay.c` (it is not part of this folder). |
| pithos | not stated | pithos source, https://github.com/pithos/pithos. Only its file `pithos/pandora/data.py` is read. |

Mbed TLS is built as a static library `libmbed.a` for each target: compile every `.c` file in `<mbedtls>/library` with the target's flags, `-Os -ffunction-sections -fdata-sections`, `-I <mbedtls>/include`, `-I <mbedtls>/library` and the prefix maps, then archive the objects with `zig ar rcs libmbed.a <objects>`.

## Generated headers

`pdrelay.c` includes two headers that are generated into `<gen>` and added to the include path with `-I <gen>`.

- `pd_tables.h` defines `static const uint32_t BF_P[18]` and `static const uint32_t BF_S[4][256]`: Blowfish's starting tables, which are the first 1042 32-bit words of the hexadecimal fraction of pi (18 words for P, then 256 for each of the four S-boxes). Check the first words against the cipher's published values: P begins `243F6A88 85A308D3`, the first S-box begins `D1310BA6 98DFB5AC`.
- `pd_partner.h` defines six string macros taken from `client_keys["android-generic"]` in pithos's `data.py`: `PD_USER` (`username`), `PD_PASS` (`password`), `PD_MODEL` (`deviceModel`), `PD_VERSION` (`version`), `PD_ENC_KEY` (`encryptKey`) and `PD_DEC_KEY` (`decryptKey`).

## Commands

Radio build:

    zig cc -target arm-linux-musleabi -mcpu=arm926ej_s -Os -ffunction-sections -fdata-sections -I <mbedtls>/include -I <mbedtls>/library -I <gen> <prefix maps> -Wall -Wextra -Wl,--gc-sections -o <out>/pdrelay pdrelay.c <atomics>/armv5_atomics.c <arm-libmbed>/libmbed.a -static -lpthread

Windows build:

    zig cc -target x86_64-windows-gnu -Os -ffunction-sections -fdata-sections -I <mbedtls>/include -I <mbedtls>/library -I <gen> <prefix maps> -Wall -Wextra -Wl,--gc-sections -o <out>/pdrelay.exe pdrelay.c <win-libmbed>/libmbed.a -lws2_32 -lbcrypt -lpthread

Self-test (Windows build): `<out>/pdrelay.exe --selftest` checks the Blowfish cipher against its published test vector.
