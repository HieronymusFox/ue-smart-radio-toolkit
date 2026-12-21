<!-- README.md: how to rebuild every released program of this repository and check it against the released file -->
# Rebuilding the released programs

## Fetch, then build

    python source/build/fetch_all.py --cache <cache folder>
    python source/build/build_<part>.py --work <empty folder> --cache <cache folder> [--zig <zig>] ...

`fetch_all.py` downloads every public source the scripts below and `check_changes.py` need into one folder and checks
each by SHA-256 or git commit (`--list` shows them first; `--local <folder>` and `--git <name>=<clone>` take copies you
already have). With `--cache <that folder>` each script then builds without the network; `build_kernel.sh` and
`build_toolkit.cmd` take the same `--cache`. `sxm.py` has no download address: give it to `fetch_all.py` in a
`--local` folder (`HELPERS.md`).

Every program in the released files can be rebuilt from this repository and public sources. The released files (the
Toolkit and the three package zips) are attached to the GitHub Release v1.1.1,
https://github.com/HieronymusFox/ue-smart-radio-toolkit/releases/tag/v1.1.1; to check or compare, download them into
`release\`. Each script below
downloads the public sources it needs (or takes them from a folder you give), checks each against its pinned SHA-256
or git commit, builds, and compares the result with the released file. `expected.sha256` lists the released files'
hashes; a script prints `MATCH` or `DIFFERENT` for each program it builds.

| Released file | Programs | Script | Instructions | Builds on |
|---|---|---|---|---|
| Standalone Radio Apps | `sxmrelay`, `pdrelay`, `lorelay`, `screlay`, `bcrelay` | `build_helpers.py` | `HELPERS.md` | Windows |
| Standalone Radio Apps | `uesr-airplay` | `build_airplay.py` | `AIRPLAY.md` | Windows |
| Standalone Radio Apps | `sbbase`, `sbproxy`, `sbwebserver`, `svgpngrenderer` | `build_base.py` | `BASE.md` | Windows |
| Standalone Radio Apps | `libz.so.1.2.3`, `libSDL_image-1.2.so.0`, `libjpeg.so.8`, `libpng12.so.0` | `build_images.py` | `IMAGES.md` | Windows |
| Standalone Radio Apps | `busybox`, `jive_alsa` (patched firmware programs) | `build_patches.py` | `PATCHES.md` | Windows |
| Kernel Package | `Image` | `build_kernel.sh` | `KERNEL.md` | x86-64 Linux |
| UE Smart Radio Toolkit | `UESmartRadioToolkit.exe` | `build_toolkit.cmd` | `TOOLKIT.md` | Windows |
| Custom Wi-Fi Package | `ar6000.ko`, `athwlan.bin` | in `source\wifi\source\` | `source\wifi\source\driver\BUILDING.md`, `source\wifi\source\firmware\BUILDING.md` | Linux; Windows or Linux |

The scripts written in Python need Python 3.8 or later and use only its standard library. Run them as
`python build_<part>.py --work <empty folder> ...`; each `.md` file gives the tools, their exact versions and the full
command.

Three programs in Standalone Radio Apps are Standalone Base's own, shipped unchanged: `sb-storage-helper`,
`sb-storage-updater` and `sbubifs-authorized.ko`. They are byte for byte the files in the author's
`StandaloneBase-0.7.0-baby.zip`, published at http://49.12.198.91/sbstandalonebase/StandaloneBase-0.7.0-baby.zip. The
firmware image `baby_9.0.2_r17160.bin` is Community Firmware 9.0.2 as its project published it, inside
https://sourceforge.net/projects/lmsclients/files/squeezeos/baby_9.0.2_r17160.zip/download.

Some programs carry the relative paths of the library files they were compiled from, so the scripts place those
libraries in fixed folders inside the work folder; a different layout gives a working program with different bytes.
For the same reason, the build moment or version that a program prints about itself is set to the released value.
