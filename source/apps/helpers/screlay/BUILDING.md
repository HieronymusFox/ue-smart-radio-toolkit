# Building screlay

screlay is the native SoundCloud helper that runs on the radio: a single static C program (ARMv5, Linux) that links Mbed TLS.

## Compiler and target

- Compiler: Zig, used as a C cross compiler (`zig cc`) with `zig ar` for the library archive. The build script states no Zig version.
- Radio target: `-target arm-linux-musleabi -mcpu=arm926ej_s`, linked with `-static -lpthread`.
- Test target (Linux PC or WSL): `-target x86_64-linux-musl`, linked with `-static -lpthread`.
- Flags for the library and the helper: `-Os -ffunction-sections -fdata-sections`, with `-I <mbedtls>/include -I <mbedtls>/library`.
- Flags for the helper only: `-Wall -Wextra -Wl,--gc-sections -s`.
- To keep build-machine paths out of the binary (Mbed TLS names its source files with `__FILE__`), add `-ffile-prefix-map=<project>=.` and `-fmacro-prefix-map=<project>=.` for each folder the build reads, in every compile command. Add them again with the folder written with forward slashes when the folder is a Windows path.

## Libraries

- Mbed TLS 3.6.7, from the Mbed TLS source release; every `.c` file of its `library` folder is compiled and archived. Headers come from `include` and `library`.
- `armv5_atomics.c`, the ARMv5 atomics source file that ships with the sxmrelay helper in the same source tree. It is compiled into the helper for the radio target only.

## Commands

Zig keeps its caches in `ZIG_LOCAL_CACHE_DIR` and `ZIG_GLOBAL_CACHE_DIR`; set both to folders you can write to.

1. Compile each Mbed TLS source file (repeat for every `<mbedtls>/library/*.c`):

       zig cc -c -target arm-linux-musleabi -mcpu=arm926ej_s -Os -ffunction-sections -fdata-sections -I <mbedtls>/include -I <mbedtls>/library -o <obj>/<name>.o <mbedtls>/library/<name>.c

2. Archive the objects:

       zig ar rcs <out>/libmbed.a <obj>/*.o

3. Compile and link the helper for the radio:

       zig cc -target arm-linux-musleabi -mcpu=arm926ej_s -Os -ffunction-sections -fdata-sections -I <mbedtls>/include -I <mbedtls>/library -Wall -Wextra -Wl,--gc-sections -s -o <out>/screlay screlay.c <armv5_atomics.c> <out>/libmbed.a -static -lpthread

For the Linux test build, use `-target x86_64-linux-musl` in all three commands and leave out `<armv5_atomics.c>`.

## Self-test

The Linux build runs the program's built-in checks:

    <out>/screlay --selftest

The program defines its version as `VERSION` in `screlay.c`.
