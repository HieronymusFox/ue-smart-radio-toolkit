<!-- IMAGES.md: how to build the radio's zlib, SDL_image and the two empty libraries beside it, and check them against the released files. -->
# Building zlib and SDL_image for the radio

## What is built

| Output (name in `expected.sha256`) | What it is |
|---|---|
| `apps/firmware/usr/lib/libz.so.1.2.3` | zlib 1.4 as a shared library with the name `libz.so.1`, exporting the functions of the firmware's zlib 1.2.3 that `zlib.h` declares. |
| `apps/sdl_image/libSDL_image-1.2.so.0` | SDL_image: the dispatcher and the GD, JPEG, PNG and other loaders of SDL_image 1.2.5 as the SqueezePlay source carries it, the BMP, GIF, LBM, PCX, PNM, TGA, XCF and XV loaders of SDL_image 1.2.12, with zlib 1.4, libpng 1.6.59 and libjpeg-turbo 3.2.1 linked inside it. |
| `apps/sdl_image/libjpeg.so.8`, `apps/sdl_image/libpng12.so.0` | Empty libraries with these two names. The player lists them as needed libraries and imports nothing from them. |

Two source files are changed from their upstream form and are in this repository:

- `source/apps/sdl_image/IMG_png.c`: SDL_image 1.2.5's PNG loader ported to libpng 1.6.
- `source/apps/sdl_image/IMG_gif.c`: SDL_image 1.2.12's GIF loader with bounds checks for damaged files.

All targets are ARMv5 (`arm926ej-s`), Linux, glibc 2.11, the radio's system.

## Tools

| Tool | Version | Where |
|---|---|---|
| Zig (its `cc`, `ar` and `ranlib`) | 0.17.1 | <https://ziglang.org/download/> |
| CMake | 4.4.3 | <https://cmake.org/download/> |
| Ninja | 1.13.2 | <https://github.com/ninja-build/ninja/releases> |
| Python | 3.8 or later, standard library only | <https://www.python.org/downloads/> |
| Git | any recent version | <https://git-scm.com/downloads> |

The released files were built with Zig 0.17.1; another Zig version may give different bytes.

## Sources

`deps_images.json` lists every outside source with its address and SHA-256 (archives) or commit (git):

- zlib 1.4, libjpeg-turbo 3.2.1 and SDL_image 1.2.12: official release archives.
- libpng 1.6.59: the official release archive. Its file SHA-256 is not recorded; the unpacked files are checked
  instead against `tree_sha256` (the SHA-256 of the sorted list of every file's relative path and SHA-256).
- SqueezePlay, <https://github.com/ralph-irving/squeezeplay>, commit `758bc110e16de4a61905e19d012a0ad25d97859b`:
  only `src/SDL_image-1.2.5` and `src/SDL-1.2.15/include` are used. A partial clone that holds these two folders is
  enough.

The build does not use the radio's own libraries. It links against small stand-ins for `libc.so.6`, `libm.so.6`,
`libgcc_s.so.1` and `libSDL-1.2.so.0` that it makes itself, with the same names, symbol versions and symbols
(`RADIO_LIBS` in `build_images.py`).

## Command

From the repository's `source/build` folder:

```
python build_images.py --work <empty folder> --zig <zig> --cmake <cmake> --ninja <ninja>
```

Optional:

- `--local <folder>`: a folder holding the archives already downloaded; each is found by its file name and used only
  when its SHA-256 matches.
- `--git squeezeplay=<clone>`: a local clone of the SqueezePlay repository instead of cloning it.
- `tree:libpng=<folder>`: an already unpacked `libpng-1.6.59` folder instead of downloading the archive; it is checked
  by `tree_sha256`.

The work folder gets `deps/` (the sources), `build/` (CMake builds of zlib, libpng and libjpeg-turbo, the zlib
objects, the link stand-ins), `src/sdl_image/` (SDL_image's files as compiled) and `out/` (the four libraries).

## Check

The script ends by comparing each file in `out/` with its SHA-256 in `expected.sha256` and prints one line per file,
`MATCH` or `DIFFERENT`. It exits with 0 only when all four match.
