<!-- KERNEL.md: how to rebuild the kernel package's Modified kernel (kernel/Image) from public sources and compare it with the released file -->
# The Modified kernel: kernel/Image

The kernel package ships `Image`, the radio's kernel (Linux 2.6.26.8-rt16, ARM, Freescale i.MX25) with the three
patches in `source/kernel/source/kernel/` (listed in order in its `series` file). `build_kernel.sh` in this folder
builds it from public sources and gives a file equal to the released one byte for byte.

## What the build uses

| What | Where | SHA-256 or commit |
|---|---|---|
| Linux 2.6.26 | https://cdn.kernel.org/pub/linux/kernel/v2.6/linux-2.6.26.tar.xz | `c6f94b0c35c5e6e6a4fe031f9279661816e84e77f072c356867926e3dd354a81` |
| SqueezeOS kernel patch series for the i.MX25 radio (1,313 patches), folder `src/imx25/patches` | https://github.com/ralph-irving/squeezeos.git | commit `dc63ce3d446885c4835529b4dfca0662c695a9d4` |
| ARM cross compiler: Sourcery G++ Lite 2010q1-202 for ARM GNU/Linux (GCC 4.4.1), i686 Linux host | https://sources.buildroot.net/arm-2010q1-202-arm-none-linux-gnueabi-i686-pc-linux-gnu.tar.bz2 | `60791a1fea52f6cf229fd71147abf44fe9f8d776edabb1095883a6577842a1d8` |
| GNU make 3.81 (source) | https://ftp.gnu.org/gnu/make/make-3.81.tar.gz | `16b77de9f013bcd536b7bc1efbe314223aedfe250f9063e33cbb4dfd347215a2` |
| The kernel package's patches and configuration | `source/kernel/source/kernel/` in this repository | |

The same list, read by the script, is `deps_kernel.json`. The kernel must be compiled with the compiler the radio's
firmware was built with, and the Linux 2.6.26 makefiles are rejected by GNU make 3.82 and later; the script builds
make 3.81 from its source.

## Prerequisites

An x86-64 Linux computer with about 1 GB of free space. On Debian or Ubuntu:

    sudo apt-get install build-essential libc6-i386 bzip2 xz-utils gzip patch perl git curl

`libc6-i386` is needed because the cross compiler is a 32-bit (i686) program. The build was checked on Ubuntu
26.04.1 LTS with host GCC 15.2.0, GNU patch 2.8, Perl 5.40.1, GNU tar 1.35, gzip 1.14 and git 2.53.0.

## Command

    sh source/build/build_kernel.sh --work <an empty folder>

Options:

- `--local <folder>`: a folder holding the three archives above under their published file names; each is checked
  by SHA-256 and used instead of a download. Repeatable.
- `--git squeezeos=<folder>`: an existing clone of the SqueezeOS repository that holds the commit above, used
  instead of cloning it.
- `--jobs <N>`: parallel compile jobs (default: the number of processors).

The work folder must be on a case-sensitive Linux file system (the kernel source has file names that differ only in
case). The script:

1. gets and checks the downloads (into `<work>/cache`) and unpacks them;
2. takes `src/imx25/patches/series` and the patch folders it names from the SqueezeOS commit, without line-end
   conversion;
3. builds GNU make 3.81, with `-std=gnu89` and two renames in `glob/glob.c` so that its 2006 source compiles with a
   current host compiler and C library;
4. applies the 1,313 SqueezeOS patches in series order with `patch -p1` to Linux 2.6.26 (which gives
   2.6.26.8-rt16), changes `defined(@val)` to `@val` in `kernel/timeconst.pl` (Perl 5.22 and later reject the
   former), then applies the kernel package's three patches;
5. copies `config-2.6.26.8-rt16` to `.config` and builds `vmlinux` and `Image` with
   `ARCH=arm HOSTCC="gcc -std=gnu89 -fcommon"` (the `HOSTCC` setting lets the kernel's 2008 host programs compile
   with a current host compiler);
6. copies the result to `<work>/out/kernel/Image` and compares its SHA-256 with the `kernel/Image` line of
   `expected.sha256`.

## What makes the result identical

The kernel records these build details, and the script sets each to the released kernel's value:

- The version banner, `Linux version 2.6.26.8-rt16 (build@build-server) (gcc version 4.4.1 (Sourcery G++ Lite
  2010q1-202) ) #2 PREEMPT RT hf Sun Dec 06 22:17 EST 2026`. The user and host come from `whoami` and `hostname`
  (Linux 2.6.26 has no setting for them), so the build runs with two one-line stand-ins for those commands first on
  `PATH`; the number and the last part come from `KBUILD_BUILD_VERSION` and `KBUILD_BUILD_TIMESTAMP`.
- The configuration (`CONFIG_IKCONFIG`, readable on the radio as `/proc/config.gz`): `.config` is copied as it is,
  date line included, and `make oldconfig` is not run, since it writes a new date line. The kernel holds the file
  compressed by gzip, whose header records the file's modification time, so the script sets that time to the one
  the file's own date line (line 4) states, read as US Eastern standard time (UTC-5).

No path of the computer that builds is recorded: the kernel's build compiles every file by its path relative to the
source folder.

## Result

    MATCH     396d90d2fa42572f51ea38c58d523cd34f75d5567039a1c619a715a8b49d0bd7  kernel/Image

The output is `<work>/out/kernel/Image`, 3,183,648 bytes. The released file is `Image` in
`kernel-1.0.7.zip`, a file of the GitHub Release v1.0
(https://github.com/HieronymusFox/ue-smart-radio-toolkit/releases/download/v1.0/kernel-1.0.7.zip). On a difference the script prints `DIFFERENT` with both SHA-256 values and exits with
status 1; the logs are in `<work>/logs`.
