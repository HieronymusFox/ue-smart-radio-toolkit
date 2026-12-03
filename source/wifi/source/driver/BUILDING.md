# Building the Wi-Fi Driver Module (ar6000.ko)

This folder holds the complete source of the package's Wi-Fi driver module, `install/etc/ar6000/ar6000.ko`:
the Atheros AR6kSDK 2.2.1.83 host driver as used by Community Firmware 9.0.2, with this package's changes. It
builds for the radio's kernel, Linux 2.6.26.8-rt16 (ARM, Freescale i.MX25), with the compiler the firmware itself
was built with. Following the steps below gives a module equal to the released one byte for byte (see "Comparing
with the released module").

## What is in this folder

| Path | Contents |
|---|---|
| `host/`, `include/` | The driver source, complete and already patched. The build uses only these two folders. |
| `ar6000-changes.patch` | Every change of this package against the Community Firmware 9.0.2 driver source (the AR6kSDK build_sw.83 tree with the firmware's 17 recipe patches), for review. Not needed for the build. |
| `build.sh` | Builds the module from `host/` and `include/` (POSIX shell). |
| `tools/compare_ko.py` | Compares a built module with the released one and checks its symbol versions (Python 3, standard library only). |
| `kernel/config-2.6.26.8-rt16` | The kernel configuration (`.config`) of the radio's kernel. |
| `kernel/Module.symvers` | The kernel's exported symbols and their version CRCs (3,195 symbols), as written by a full build of that kernel. |
| `kernel/downloads.sha256` | SHA-256 checksums of the three downloads below. |

## Prerequisites

An x86-64 Linux computer. The commands below use Debian or Ubuntu package names; they were run on Ubuntu 26.04.1
LTS (host GCC 15.2.0, GNU patch 2.8, Perl 5.40.1, Python 3.14.4, git 2.53.0).

Host packages:

    sudo apt-get install build-essential libc6-i386 bzip2 xz-utils patch perl git curl python3

`libc6-i386` is needed because the cross compiler is a 32-bit (i686) program. `python3` is needed only for the
comparison.

Public sources (about 125 MB of downloads plus the git repository; the unpacked tools and the prepared kernel tree
take about 0.7 GB more, and the optional kernel build about 0.4 GB):

| What | Where | Size | SHA-256 or commit |
|---|---|---|---|
| Linux 2.6.26 | https://cdn.kernel.org/pub/linux/kernel/v2.6/linux-2.6.26.tar.xz | 40,704,768 bytes | `c6f94b0c35c5e6e6a4fe031f9279661816e84e77f072c356867926e3dd354a81` |
| SqueezeOS kernel patch series for the i.MX25 radio (1,313 patches; it also writes the radio's kernel configuration) | https://github.com/ralph-irving/squeezeos.git, folder `src/imx25/patches` | about 23 MB (the folder) | commit `dc63ce3d446885c4835529b4dfca0662c695a9d4` |
| ARM cross compiler: Sourcery G++ Lite 2010q1-202 for ARM GNU/Linux (GCC 4.4.1), i686 Linux host | https://sources.buildroot.net/arm-2010q1-202-arm-none-linux-gnueabi-i686-pc-linux-gnu.tar.bz2 | 82,460,512 bytes | `60791a1fea52f6cf229fd71147abf44fe9f8d776edabb1095883a6577842a1d8` |
| GNU make 3.81 (source) | https://ftp.gnu.org/gnu/make/make-3.81.tar.gz | 1,564,560 bytes | `16b77de9f013bcd536b7bc1efbe314223aedfe250f9063e33cbb4dfd347215a2` |

Why these versions: the module must be compiled with the same compiler as the radio's kernel to match it, and the
Linux 2.6.26 makefiles are rejected by GNU make 3.82 and later. The driver's makefile calls `make` by name, so
make 3.81 must be the first `make` on `PATH` while the driver builds.

## Steps

The commands use four names; set them first:

    PKG=<the package folder, the one holding install.sh>
    KIT="$PKG/source/driver"
    WORK=<an empty folder for the downloads, tools and kernel tree>
    TOOLS="$WORK/tools"

### 1. Download and check

    mkdir -p "$WORK" && cd "$WORK"
    curl -LO https://cdn.kernel.org/pub/linux/kernel/v2.6/linux-2.6.26.tar.xz
    curl -LO https://sources.buildroot.net/arm-2010q1-202-arm-none-linux-gnueabi-i686-pc-linux-gnu.tar.bz2
    curl -LO https://ftp.gnu.org/gnu/make/make-3.81.tar.gz
    sha256sum -c "$KIT/kernel/downloads.sha256"
    git clone https://github.com/ralph-irving/squeezeos.git
    git -C squeezeos checkout dc63ce3d446885c4835529b4dfca0662c695a9d4

Each of the three files must report `OK`. Clone on Linux: a clone made with automatic line-end conversion (the
default of git on Windows) changes the patch files and they no longer apply.

### 2. The cross compiler

    mkdir -p "$TOOLS"
    tar -xjf arm-2010q1-202-arm-none-linux-gnueabi-i686-pc-linux-gnu.tar.bz2 -C "$TOOLS"
    export CROSS_COMPILE="$TOOLS/arm-2010q1/bin/arm-none-linux-gnueabi-"
    "${CROSS_COMPILE}gcc" --version | head -n 1

Expected: `arm-none-linux-gnueabi-gcc (Sourcery G++ Lite 2010q1-202) 4.4.1`

### 3. GNU make 3.81

    mkdir make-3.81-src
    tar -xzf make-3.81.tar.gz -C make-3.81-src --strip-components=1
    cd make-3.81-src
    ./configure --prefix="$TOOLS/make-3.81" CFLAGS="-O2 -std=gnu89"
    sed -i 's/__alloca/alloca/g; s/__stat/stat/g' glob/glob.c
    make
    make install
    cd "$WORK"
    export PATH="$TOOLS/make-3.81/bin:$PATH"
    make --version | head -n 1

Expected: `GNU Make 3.81`. The `-std=gnu89` and the `sed` line let the 2006 source compile with a current host
compiler and C library.

### 4. The kernel tree

    cd "$WORK"
    tar -xJf linux-2.6.26.tar.xz
    export KERNEL_DIR="$WORK/linux-2.6.26"
    cp -R squeezeos/src/imx25/patches "$KERNEL_DIR/patches"
    cd "$KERNEL_DIR"
    n=0
    for p in $(grep -vE '^[[:space:]]*(#|$)' patches/series); do
        patch -p1 --batch --forward -s < "patches/$p" || { echo "FAILED: $p"; break; }
        n=$((n + 1))
    done
    echo "applied $n"
    cp "$KIT/kernel/config-2.6.26.8-rt16" .config
    yes '' | make ARCH=arm CROSS_COMPILE="$CROSS_COMPILE" HOSTCC="gcc -std=gnu89 -fcommon" oldconfig
    make ARCH=arm CROSS_COMPILE="$CROSS_COMPILE" HOSTCC="gcc -std=gnu89 -fcommon" modules_prepare
    cp "$KIT/kernel/Module.symvers" Module.symvers
    cat include/config/kernel.release

Expected: `applied 1313`, no `FAILED` line, and `2.6.26.8-rt16`. The series writes the same configuration as
`kernel/config-2.6.26.8-rt16` (apart from the date comment line); copying it makes sure, and `oldconfig` then asks
no question and leaves it unchanged.
`HOSTCC="gcc -std=gnu89 -fcommon"` lets the kernel's 2008 host programs (kconfig, modpost, genksyms) compile with
a current host compiler.

About `Module.symvers`: the driver's imported symbols are versioned (`CONFIG_MODVERSIONS`), and the version CRCs
come from `Module.symvers`. In this kernel version, `modules_prepare` does not write that file; only a full build
of the kernel does. `kernel/Module.symvers` is the file such a full build of this tree wrote. To make it yourself
instead of copying it (this takes much longer):

    cd "$KERNEL_DIR"
    sed -i 's/if (!defined(@val))/if (!@val)/' kernel/timeconst.pl
    make ARCH=arm CROSS_COMPILE="$CROSS_COMPILE" HOSTCC="gcc -std=gnu89 -fcommon" -j"$(nproc)" vmlinux modules
    cmp Module.symvers "$KIT/kernel/Module.symvers" && echo same

(The `sed` line is needed for a full build with Perl 5.22 or later.)

### 5. Build the module

    cd "$WORK"
    KERNEL_DIR="$KERNEL_DIR" CROSS_COMPILE="$CROSS_COMPILE" MAKE381_DIR="$TOOLS/make-3.81/bin" \
        sh "$KIT/build.sh" "$WORK/out" "$PKG/install/etc/ar6000/ar6000.ko"

`build.sh` checks the kernel tree, the compiler and make, copies `host/` and `include/` to a working folder
`$WORK/out/src`, builds it mounted at `/srv` (see the next section), and leaves:

- `$WORK/out/ar6000.ko`: the module (already stripped by the driver's makefile with `--strip-unneeded`)
- `$WORK/out/build.log`: the build log (7 compiler warnings are expected)

It prints the module's size and SHA-256, checks the symbol versions against `$KERNEL_DIR/Module.symvers`, and,
given the released module as its second argument, compares the two. Expected lines:

    size: 204388 bytes
    ...: 114 imports, 114 equal to Module.symvers (3195 entries), 0 wrong
    RESULT: PASS
    ...
    bytes that differ: 0
    RESULT: IDENTICAL

`build.sh` exits with status 0 when every check passed.

Without `build.sh`, the same build by hand (with make 3.81 first on `PATH`; `unshare -rm` gives a private mount
namespace without root, in which `/srv` shows the folder holding `host/` and `include/`):

    export KERNEL_SOURCE="$KERNEL_DIR" CROSS_COMPILE
    unshare -rm sh -c 'mount --bind "$1" /srv && cd /srv/host && make LDFLAGS=""' sh <folder holding host/ and include/>

The module is then `host/os/linux/ar6000.ko`, with a copy in `host/.output/NATIVEMMC-SDIO/image/`. `LDFLAGS=""`
is what the firmware's own build recipe passes.

## Comparing with the released module

    python3 "$KIT/tools/compare_ko.py" compare "$PKG/install/etc/ar6000/ar6000.ko" "$WORK/out/ar6000.ko"
    python3 "$KIT/tools/compare_ko.py" symvers "$KERNEL_DIR/Module.symvers" "$WORK/out/ar6000.ko"

The driver's assertion messages contain the absolute path of `host/os/linux/ar6000_drv.c` at build time (the C
`__FILE__` macro), so every module records the folder it was built in. The released module was built with its
source mounted at `/srv` and records `/srv/host/os/linux/ar6000_drv.c` (`python3 "$KIT/tools/compare_ko.py" info
<module>` prints a module's recorded folder). `build.sh` builds the same way, so a correct build is byte-identical
to the released module. `compare_ko.py compare` reports:

- `RESULT: IDENTICAL`: the files are equal. This is the expected result.
- `RESULT: IDENTICAL EXCEPT BUILD PATH`: the recorded folders differ but have the same length, and every
  differing byte lies inside the recorded path.
- `RESULT: DIFFERENT`: anything else; the sections that differ are listed. A change of one line of source shows
  here (for example, a changed default value shows as one byte of `.data`).

Where unprivileged mount namespaces are not allowed (`unshare -rm` fails), `build.sh` warns and builds in
`$WORK/out/src` instead; the module is then built correctly, but it records that folder, every byte after the path
shifts, and only the symbol-version check is meaningful.

`compare_ko.py symvers` checks that each of the 114 symbols the module imports is in `Module.symvers` with the same
CRC; the radio's kernel refuses a module whose CRCs differ from its own.

## Trying a rebuilt module on the radio

The safe way to try a module is in place of the package's module, with the package installed, so that the
package's load script and its automatic fallback to the radio's own driver and firmware are in place (see the
package's `README.md`, "Which Driver and Firmware Start, and the Automatic Fallback").

1. Install the package with `install.sh` as the package's `README.md` describes, and check that it runs.
2. Copy your module to the radio and put it in place of the package's module, then reboot:

       scp -O "$WORK/out/ar6000.ko" root@<radio-ip>:/tmp/ar6000.ko
       ssh root@<radio-ip>
       cp /tmp/ar6000.ko /lib/atheros/custom/ar6000.ko && sync && reboot

3. After the reboot, check as in the package's `README.md`, "Verification": `cat /tmp/fw_in_use` names
   `/lib/atheros/custom/athwlan.bin` when your module started, and `grep 'wlan:' /var/log/messages` shows the
   load script's decisions. If your module does not load or the chip does not come up with it, the load script
   loads the radio's own driver and firmware in the same start, so Wi-Fi still comes up.
4. To use the radio's own driver and firmware without changing anything else, create `/etc/ar6000.stock` and
   reboot. To put the package's own module back, run `sh /tmp/firmware-driver/install.sh` again from the package
   folder copied to the radio (it writes the package's files again), or remove the package with
   `install.sh --uninstall`.

Do not copy a rebuilt module into the package's `install/` folder: `install.sh` checks the package's files against
the checksums in `install/lib/atheros/custom/VERSION` and stops when one differs.
