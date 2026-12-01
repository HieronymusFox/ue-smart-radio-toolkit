# Building the chip firmware from source

This folder holds everything needed to rebuild the AR6002 chip firmware from source and to check, byte for byte, that the result is the file this package ships. It builds two images:

- the **stock** image: Atheros firmware 2.1.2.62 as it is on the radio (`/lib/atheros/athwlan.bin`, 177,073 bytes), from the assembly source in `asm/`;
- the **corrected** image: the file this package installs (`install/lib/atheros/custom/athwlan.bin`, 176,613 bytes), which is the stock image with 102 functions replaced by the C files in this folder.

Neither binary is an input of the build. Their sizes and checksums are recorded in `expected_checksums.txt`, and the build ends by saying whether its result equals the record.

## What is in this folder

| Path | Contents |
|---|---|
| `*.c` (102 files) | The corrected functions, one per file. A comment line `@replaces <name> 0x<address>` in each names the stock function it takes the place of. |
| `fw.h` | The header every C file includes: integer types, the ROM dispatch macros, the helper macros. |
| `fw_protos.h` | The typed prototype of every function of the firmware, with its address. |
| `asm/athwlan.S` | The top of the assembly source: it includes the data files and then the code files. |
| `asm/fwsrc.inc` | The constants and the `L32R` macro (see "How the corrected functions replace the stock ones"). |
| `asm/data/*.S` (6 files) | The data region of the image: tables, strings, the literal pool, the zero-filled areas. |
| `asm/text/*.S` (23 files) | The 796 functions of the stock image as assembly, grouped by module. Each function is headed by a comment with its address and size. |
| `asm/athwlan.ld`, `asm/rom_symbols.ld` | The linker script (one line per function, in the stock order) and the addresses of the ROM functions and low-memory words the image uses. |
| `tools/build_firmware.py` | The build script. |
| `tools/make_dynconfig.py` | Derives the compiler's processor configuration for the AR6002 (used by the build script). |
| `tools/xtensa_decode.py` | The instruction decoder the build script uses after linking. |
| `expected_checksums.txt` | Size, md5 and sha256 of the two images. |

## Prerequisites

1. **Python 3.8 or later**; only the standard library is used. The scripts were run with Python 3.13 (Windows) and 3.14 (Linux); earlier versions were not tried.
2. **Espressif's `xtensa-esp-elf` toolchain, release `esp-16.2.0_20261109`** (GCC 16.2.0, GNU binutils 2.47.20260726). It is published on the releases page of Espressif's crosstool-NG repository, <https://github.com/espressif/crosstool-NG/releases>. Take the `xtensa-esp-elf` archive of that release for your system and unpack it; the archives used for the verifications below are `xtensa-esp-elf-16.2.0_20261109-x86_64-w64-mingw32.zip` (Windows x86-64, 247,066,147 bytes) and `xtensa-esp-elf-16.2.0_20261109-x86_64-linux-gnu.tar.xz` (Linux x86-64, 92,824,324 bytes). The folder the build needs is the one named `xtensa-esp-elf`, which contains `bin/` and `lib/`.

The toolchain is not part of this package and the build changes nothing in it: it only reads the toolchain's files and writes into the output folder you name.

**The exact release matters.** The recorded checksums were made with that release. Another GCC version will, in all likelihood, compile the 102 C functions to different instructions (other register choices, another code size); the build then either stops at one of its checks or ends with `DIFFERENT`, and the image it wrote is not the shipped one and has not been run by anyone. The stock image is assembled from instructions written out one by one, with the assembler's transformations switched off, so it depends less on the version of binutils; other versions were not tested. The build prints the versions it found and a warning when they are not the ones above.

For reference, in the Windows x86-64 archive of that release `lib/xtensa_esp32.so` has the sha256 `32e2d406d4f9201656de7f7d2b1604e59146658362b1adc93682be9b593ac825`.

## Building on Windows (verified)

In PowerShell, with `<toolchain>` the folder that holds `xtensa-esp-elf`, `<package>` the unpacked package and `<out>` any folder for the results:

```
$env:XTENSA_TOOLCHAIN = "<toolchain>\xtensa-esp-elf"
python <package>\source\firmware\tools\build_firmware.py stock --out <out>\stock
python <package>\source\firmware\tools\build_firmware.py corrected --out <out>\corrected
```

In `cmd.exe` the first line is `set XTENSA_TOOLCHAIN=<toolchain>\xtensa-esp-elf`. Instead of the environment variable, the option `--toolchain <toolchain>\xtensa-esp-elf` can be given on each command line.

The script finds the kit from its own location, so it can be started from any folder. It writes only into the folder given with `--out`. On the test machine the stock build took under a second and the corrected build about twelve seconds.

Verified: on Windows 11 (x86-64), with Python 3.13 and the Windows archive of the release above, from a copy of this folder alone (no other file of the package or of anything else), the two commands gave the two recorded images. The commands were run from PowerShell with the environment variable, and from a POSIX shell (Git Bash) with the environment variable and with `--toolchain`; the `cmd.exe` form of the first line was not run.

## What the build prints

The stock build ends with:

```
IMAGE: <out>\stock\athwlan.bin
  size   177073 bytes
  md5    aa9283c9164b10ff18f8a3bd7ad647e8
  sha256 450ebdffeab01f78c830c18f6e46663bde687dd3b4372eacc29ee577d8d27f62
IDENTICAL: the image equals the stock image recorded in expected_checksums.txt
```

The corrected build prints what it did (the lines are shortened here) and ends with the same kind of block:

```
stock reference: 177073 bytes, equals the stock image recorded in expected_checksums.txt
processor configuration: xtensa_ar6002.so (PE, 393288 bytes, sha256 9673949e...): 19 fields of xtensa_config_v1 and 3 of xtensa_config_v3 written as 0
C files 102, functions replaced 102, helper functions 0, jump-table words kept as stock numbers 60
  total: stock 26452 bytes, C 25978 bytes
L32R: 458 in the C functions re-encoded for the literal base (the objects carry 458 L32R relocations); ...
LITERALS: stock pool 1027 literals, 173 read by nothing left: freed, 692 bytes; ...
INSTRUCTIONS: 9918 instructions in 102 C functions, every one among the 100 mnemonics the stock image or the ROM uses ...
STACK: 102 replaced functions against their stock ENTRY frames: 20 grow (largest +16 bytes), 7 shrink, 75 the same; ...
WARNING STACK: ... (23 lines: every function whose stack frame is larger than its stock function's, and the three whose stock frame is already above 256 bytes)
LAYOUT: 0x502400..0x52d5e5, highest address 0x52d5e4 (the stock image ends 0x52d7b1; the loader's patch block starts 0x52d8bc)
IMAGE: <out>\corrected\athwlan.bin
  size   176613 bytes
  md5    b8468840cc760615b2978189d353fc28
  sha256 a506c2ed6a947d6c5f6a6560c1038c6fc5631eaa602bf300a49c7ce6ca0b9022
IDENTICAL: the image equals the corrected image recorded in expected_checksums.txt
```

The md5 `b8468840cc760615b2978189d353fc28` is the one the package's `VERSION` and `install/lib/atheros/custom/VERSION` give for `athwlan.bin`.

The exit status is 0 for `IDENTICAL`, 2 when an image was built but differs from the record (the last line then starts with `DIFFERENT`), and 1 when the build failed (`BUILD FAILED: ...`).

The output folder of the corrected build holds, besides `athwlan.bin`: the linked `athwlan.elf` and `athwlan.map`; `stock/`, the stock build used as the reference; `src/`, the copy of `asm/` as it was changed for this build; `include/fw_syms.h`, the generated header; `obj/`, the compiler's assembly output and the object file of every C file; `xtensa_ar6002.so`, the derived processor configuration; `c_functions.lst`, a disassembly of the C functions as linked; `literal_map.tsv` and `free_literals.tsv`, the placement of the literals.

## Building on Linux (verified)

The commands are the same:

```
export XTENSA_TOOLCHAIN=<toolchain>/xtensa-esp-elf
python3 <package>/source/firmware/tools/build_firmware.py stock --out <out>/stock
python3 <package>/source/firmware/tools/build_firmware.py corrected --out <out>/corrected
```

Verified: on Ubuntu 26.04.1 LTS (x86-64, running under WSL 2 on Windows 11), with Python 3.14 and the Linux x86-64 archive of the release above, `xtensa-esp-elf-16.2.0_20261109-x86_64-linux-gnu.tar.xz` (92,824,324 bytes), from a copy of this folder alone, the two commands gave the two recorded images: both builds ended with `IDENTICAL`. Other distributions and other processor architectures were not tried.

- The corrected build derives its processor configuration library from the toolchain's `lib/xtensa_esp32.so`, which in the Linux toolchain is an ELF shared object (on Windows a PE DLL). `tools/make_dynconfig.py` handles both; it writes nothing unless the two records it finds hold exactly the values of the esp32 configuration, so a mismatch stops the build with a message instead of producing a wrong compiler configuration.
- The last line of each build tells the result: `IDENTICAL` or `DIFFERENT`.
- macOS toolchains are not supported by `make_dynconfig.py`.

## How the corrected functions replace the stock ones

In the assembly source every function of the stock image is a section of its own, named after its stock address (`.text.o524f2c`), and `asm/athwlan.ld` lists those sections in the stock order. Each C file names the function it replaces in a comment line such as `@replaces co_cancel_op 0x524f2c`. The corrected build first builds the stock image as a reference, then copies `asm/` into the output folder, removes the assembly of the replaced functions from the copy, writes `fw_syms.h` (every remaining function and data label by name, so the C code can refer to them), compiles each C file with gcc (`-Os`, windowed ABI, with the processor configuration reduced to what the AR6002 has) and renames the compiled function's section to the stock section name. The linker therefore puts the C code exactly where the stock function was; the functions behind it move by the difference in size, and because every call, jump and pointer in the assembly source is a symbol, they all follow. One step the toolchain cannot do itself: on this chip the instruction that loads a 32-bit constant (`L32R`) finds its constant relative to a fixed literal base, not relative to the program counter as gcc and the linker assume (the assembly source uses the `L32R` macro of `asm/fwsrc.inc` for the same reason). After linking, the build decodes every C function, gives each constant a word (a stock literal that already holds the value, else a stock literal word that no remaining code reads, else free space in the data region) and rewrites the `L32R` instructions to read it. Finally it checks that the C code uses only instructions the stock firmware or the chip's ROM uses, that every C function starts with `ENTRY`, and that no stack frame grew by more than 32 bytes over its stock function's.

## Changing a function and rebuilding

1. Edit the C file. Keep its `@replaces` line, the function's name and its parameters (`fw_protos.h` declares them).
2. Run the corrected build again with a new `--out` folder.
3. The build ends with `DIFFERENT` and exit status 2: the recorded checksum belongs to the sources as shipped. The new image is `<out>/athwlan.bin`. (Checked: with one constant changed in `co_cancel_op.c` the build reported md5 `132a46d110abdcf74f80e4ae36a6d05f` and `DIFFERENT`; with the change undone it reported `IDENTICAL` again.)

The build refuses (`BUILD FAILED: REFUSED: ...`) a C function that contains an instruction the stock code never uses (for example a hardware divide), that keeps writable data of its own, whose stack frame is more than 32 bytes larger than its stock function's, or that makes the image larger than the stock image (next section).

C files named at the end of the command line are built instead of all 102; every function not named stays the stock assembly. (Checked with `co_start_op.c` alone: the build completed and reported `DIFFERENT`, as it must.) The same mechanism serves for replacing a further stock function: a new C file with `@replaces <name> 0x<address>`, the name and the data-view address being those in the function's header comment in `asm/text/`, and a function of that name as `fw_protos.h` declares it. Adding a 103rd function this way was not tried with this kit.

This kit rebuilds the image. It does not contain the tests with which each corrected function was compared with its stock function during development, so a function you change is untested until you test it.

## The size limit: 177,073 bytes

The image is loaded at address 0x502400, and the stock image ends at 0x52d7b1. The radio's loader script writes its patch block at 0x52d8bc, 267 bytes further on, and on a running radio 264 of those 267 bytes in between were found to be non-zero: the running firmware uses that memory, and what it uses it for was not established. An image longer than the stock one would therefore occupy memory that is written while the firmware runs. The build refuses any image above 177,073 bytes, the size of the stock image. The corrected image is 176,613 bytes, 460 bytes shorter.

## Loading a modified image is at your own risk

Only the two images recorded in `expected_checksums.txt` can be checked against this package. An image built from changed sources has not been run or tested by anyone; a fault in chip firmware can stop Wi-Fi or make it unreliable.

- `install.sh` verifies the MD5 checksums listed in `install/lib/atheros/custom/VERSION` (see the README), so it does not install a different image as it is. This kit offers no tested procedure for putting a modified image on a radio.
- The package's protection is described in the README under "Which Driver and Firmware Start, and the Automatic Fallback": when the chip does not come up with the package's driver and firmware, the radio's own driver and firmware are loaded in the same start. That catches an image with which the chip does not start. It does not judge how a firmware behaves once it is running.
- According to the same section, the package's set is used only while `/etc/ar6000.stock` does not exist; creating that file keeps the radio on its own driver and firmware.
