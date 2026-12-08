# build_images.py: builds the radio's zlib (libz.so.1.2.3), SDL_image with zlib, libpng and libjpeg-turbo linked inside it, and the two empty libraries the player's start list names, and compares them with the released files.
"""
    python build_images.py --work <folder> [--local <folder>]... [--git squeezeplay=<clone>]
                           [--zig <zig>] [--cmake <cmake>] [--ninja <ninja>] [tree:libpng=<folder>]

Outputs in <work>/out, compared with expected.sha256:
  apps/firmware/usr/lib/libz.so.1.2.3      zlib 1.4 as a shared library named libz.so.1, exporting what the
                                           firmware's zlib 1.2.3 exports
  apps/sdl_image/libSDL_image-1.2.so.0     SDL_image: the dispatcher, GD, JPEG and PNG loaders of SDL_image 1.2.5 from
                                           the SqueezePlay source, the other loaders of SDL_image 1.2.12, with zlib 1.4,
                                           libpng 1.6.59 and libjpeg-turbo 3.2.1 linked in privately
  apps/sdl_image/libjpeg.so.8              empty libraries; they only satisfy the player's list of needed libraries
  apps/sdl_image/libpng12.so.0

The radio's own shared libraries (libc.so.6, libm.so.6, libgcc_s.so.1, libSDL-1.2.so.0) are not needed: the build
links against small stand-ins made here that carry the same names, versions and symbols (RADIO_LIBS below). The
linker takes only those from them, so the result is the same as linking against the radio's files.

libpng's archive has no recorded SHA-256 (see deps_images.json); its unpacked tree is checked instead, by the hash
"tree_sha256": tree:libpng=<folder> takes an already unpacked libpng-1.6.59 folder.
"""
import hashlib
import io
import os
import shutil
import subprocess
import sys
import tarfile
import urllib.request

import common

DEPS = "deps_images.json"
TARGET = ["-target", "arm-linux-gnueabi.2.11", "-mcpu=arm926ej_s"]
SQUEEZEPLAY_COMMIT = "758bc110e16de4a61905e19d012a0ad25d97859b"

# zlib: no unwind tables, because glibc 2.11's loader, when it binds at load, needs .rel.plt directly after .rel.dyn
ZLIB_FILES = ["adler32", "compress", "crc32", "deflate", "gzclose", "gzlib", "gzread", "gzwrite", "infback", "inffast",
              "inflate", "inftrees", "trees", "uncompr", "zutil"]
ZLIB_CFLAGS = ["-O2", "-fPIC", "-ffunction-sections", "-fdata-sections", "-fno-sanitize=all", "-fno-unwind-tables",
               "-fno-asynchronous-unwind-tables", "-Wno-everything", "-DHAVE_UNISTD_H", "-DHAVE_STDARG_H", "-D_GNU_SOURCE"]
# the functions of the firmware's zlib 1.2.3 that zlib.h declares: the new library exports exactly these
ZLIB_EXPORTS = [
    "adler32", "adler32_combine", "adler32_combine64", "compress", "compress2", "compressBound", "crc32",
    "crc32_combine", "crc32_combine64", "deflate", "deflateBound", "deflateCopy", "deflateEnd", "deflateInit2_",
    "deflateInit_", "deflateParams", "deflatePrime", "deflateReset", "deflateSetDictionary", "deflateSetHeader",
    "deflateTune", "get_crc_table", "gzclearerr", "gzclose", "gzdirect", "gzdopen", "gzeof", "gzerror", "gzflush",
    "gzgetc", "gzgets", "gzopen", "gzopen64", "gzprintf", "gzputc", "gzputs", "gzread", "gzrewind", "gzseek",
    "gzseek64", "gzsetparams", "gztell", "gztell64", "gzungetc", "gzwrite", "inflate", "inflateBack",
    "inflateBackEnd", "inflateBackInit_", "inflateCopy", "inflateEnd", "inflateGetHeader", "inflateInit2_",
    "inflateInit_", "inflatePrime", "inflateReset", "inflateSetDictionary", "inflateSync", "inflateSyncPoint",
    "inflateUndermine", "uncompress", "zError", "zlibCompileFlags", "zlibVersion"]

# SDL_image
SDL_CFLAGS = ("-Os -fPIC -fvisibility=hidden -ffunction-sections -fdata-sections -fno-sanitize=all "
              "-fno-unwind-tables -fno-asynchronous-unwind-tables")
SDL_FILES = ["IMG", "IMG_bmp", "IMG_gd", "IMG_gif", "IMG_jpg", "IMG_lbm", "IMG_pcx", "IMG_png", "IMG_pnm", "IMG_tga",
             "IMG_tif", "IMG_xcf", "IMG_xpm", "IMG_xv", "IMG_xxx"]
LOADERS_1_2_12 = ("IMG_bmp", "IMG_gif", "IMG_lbm", "IMG_pcx", "IMG_pnm", "IMG_tga", "IMG_xcf", "IMG_xv")
OWN_FILES = ("IMG_gif", "IMG_png")        # changed copies, in this repository's source/apps/sdl_image
FORMATS = ["BMP", "GD", "GIF", "JPG", "LBM", "PCX", "PNG", "PNM", "TGA", "XCF", "XV"]
SDL_CONFIG_HAVE = (
    "ALLOCA_H", "SYS_TYPES_H", "STDIO_H", "STDLIB_H", "STDARG_H", "MALLOC_H", "MEMORY_H", "STRING_H", "STRINGS_H",
    "INTTYPES_H", "STDINT_H", "CTYPE_H", "MATH_H", "SIGNAL_H", "ALLOCA", "MALLOC", "CALLOC", "REALLOC", "FREE",
    "GETENV", "PUTENV", "UNSETENV", "QSORT", "ABS", "BCOPY", "MEMSET", "MEMCPY", "MEMMOVE", "MEMCMP", "STRLEN",
    "STRDUP", "STRCHR", "STRRCHR", "STRSTR", "STRTOL", "STRTOUL", "STRTOLL", "STRTOULL", "STRTOD", "ATOI", "ATOF",
    "STRCMP", "STRNCMP", "STRCASECMP", "STRNCASECMP", "SSCANF", "SNPRINTF", "VSNPRINTF")
NO_UNWIND_LD = "SECTIONS { /DISCARD/ : { *(.ARM.exidx*) *(.ARM.extab*) } } INSERT AFTER .text;\n"

# the radio's shared libraries, as far as these builds use them: name -> {version (None: unversioned): [symbols]}
RADIO_LIBS = {
    "libSDL-1.2.so.0": {None: [
        "SDL_ClearError", "SDL_CreateRGBSurface", "SDL_Error", "SDL_FillRect", "SDL_FreeSurface", "SDL_GetError",
        "SDL_GetVideoInfo", "SDL_MapRGB", "SDL_RWFromFile", "SDL_ReadBE16", "SDL_ReadBE32", "SDL_ReadLE16",
        "SDL_ReadLE32", "SDL_SetColorKey", "SDL_SetError", "SDL_UpperBlit"]},
    "libm.so.6": {"GLIBC_2.4": ["floor", "pow"]},
    "libc.so.6": {"GLIBC_2.4": [
        "__ctype_b_loc", "__errno_location", "_setjmp", "abort", "bcmp", "close", "exit", "fcntl", "fprintf", "fputc",
        "fread", "free", "fwrite", "getenv", "longjmp", "lseek64", "malloc", "memchr", "memcmp", "memcpy", "memmove",
        "memset", "open", "puts", "read", "realloc", "snprintf", "sprintf", "stderr", "strerror", "strlen",
        "strncpy", "vsnprintf", "write"],
        "GLIBC_2.7": ["__isoc99_sscanf"]},
    "libgcc_s.so.1": {"GCC_3.5": [
        "__aeabi_d2f", "__aeabi_d2iz", "__aeabi_dadd", "__aeabi_dcmpge", "__aeabi_dcmple", "__aeabi_ddiv",
        "__aeabi_dmul", "__aeabi_f2iz", "__aeabi_fadd", "__aeabi_fmul", "__aeabi_fsub", "__aeabi_i2d", "__aeabi_i2f",
        "__aeabi_idiv", "__aeabi_idivmod", "__aeabi_ui2d", "__aeabi_uidiv", "__aeabi_uidivmod", "__aeabi_uldivmod"]},
}
RADIO_DATA = {"stderr"}     # data, not functions


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="ascii", newline="\n") as f:
        f.write(text)
    return path


def slash(path):
    return path.replace("\\", "/")


# ---- dependencies ----

def tree_hash(folder):
    """SHA-256 over every file of a folder: its relative path and the SHA-256 of its bytes, in sorted order."""
    entries = []
    for base, dirs, files in os.walk(folder):
        for name in files:
            full = os.path.join(base, name)
            entries.append((slash(os.path.relpath(full, folder)), common.sha256(full)))
    h = hashlib.sha256()
    for rel, digest in sorted(entries):
        h.update(("%s\0%s\n" % (rel, digest)).encode("utf-8"))
    return h.hexdigest()


def place_tree(dep, opts, trees):
    """A dependency whose archive has no recorded SHA-256: an unpacked folder (tree:<name>=<folder>) or the archive
    downloaded and unpacked, checked by the hash of its unpacked files."""
    dest = os.path.join(opts["work"], *dep["place"].split("/"))
    if os.path.isdir(dest):
        shutil.rmtree(dest)
    if dep["name"] in trees:
        shutil.copytree(trees[dep["name"]], dest)
        common.say("FETCH %s: taken from %s" % (dep["name"], trees[dep["name"]]))
    else:
        os.makedirs(opts["cache"], exist_ok=True)
        archive = os.path.join(opts["cache"], dep["url"].rsplit("/", 1)[1])
        if not os.path.isfile(archive):
            common.say("FETCH %s: downloading %s" % (dep["name"], dep["url"]))
            with urllib.request.urlopen(dep["url"]) as r, open(archive + ".part", "wb") as f:
                shutil.copyfileobj(r, f)
            os.replace(archive + ".part", archive)
        common.place(dict(dep, kind="archive"), archive, opts["work"])
    got = tree_hash(dest)
    if got != dep["tree_sha256"]:
        raise common.Failed("%s: tree SHA-256 %s, expected %s" % (dep["name"], got, dep["tree_sha256"]))
    common.say("PLACED %s -> %s (tree checked)" % (dep["name"], dep["place"]))
    return dest


def place_git_paths(dep, opts):
    """Only the listed folders of a git dependency, each to its own place (a partial clone is enough: nothing
    outside these folders is read)."""
    repo = common.fetch(dep, opts)
    env = dict(os.environ, GIT_NO_LAZY_FETCH="1")
    for path, where in dep["paths"].items():
        dest = os.path.join(opts["work"], *where.split("/"))
        if os.path.isdir(dest):
            shutil.rmtree(dest)
        os.makedirs(dest)
        p = subprocess.run(["git", "-C", repo, "-c", "core.autocrlf=false", "archive", "--format=tar",
                            "%s:%s" % (dep["commit"], path)], capture_output=True, env=env)
        if p.returncode:
            raise common.Failed("git archive %s:%s: %s" % (dep["commit"], path, p.stderr.decode("utf-8", "replace")))
        with tarfile.open(fileobj=io.BytesIO(p.stdout)) as t:
            common._extract_tar(t, dest, None)
        common.say("PLACED %s/%s -> %s" % (dep["name"], path, where))


def prepare(opts):
    trees = {}
    for word in opts["words"]:
        if word.startswith("tree:"):
            name, _, folder = word[5:].partition("=")
            trees[name] = os.path.abspath(folder)
    placed = {}
    for dep in common.load_deps(DEPS):
        if dep["kind"] == "git" and "paths" in dep:
            place_git_paths(dep, opts)
        elif dep["kind"] == "archive" and not dep.get("sha256"):
            placed[dep["name"]] = place_tree(dep, opts, trees)
        else:
            placed[dep["name"]] = common.place(dep, common.fetch(dep, opts), opts["work"])
            common.say("PLACED %s -> %s" % (dep["name"], dep["place"]))
    return placed


# ---- the radio's libraries, as link stand-ins ----

def radio_libs(zig, work, env):
    """One small shared library per radio library, with its name, symbol versions and symbols."""
    folder = os.path.join(work, "radio_libs")
    paths = {}
    for soname, versions in RADIO_LIBS.items():
        asm = [".syntax unified", ".arm"]
        script = []
        for version, names in versions.items():
            for name in names:
                if name in RADIO_DATA:
                    asm += [".data", ".globl %s" % name, ".type %s, %%object" % name, ".size %s, 4" % name,
                            "%s:" % name, ".long 0"]
                else:
                    asm += [".text", ".globl %s" % name, ".type %s, %%function" % name, "%s:" % name, "bx lr"]
            if version:
                script.append("%s { global: %s; };" % (version, " ".join(n + ";" for n in names)[:-1]))
        src = write(os.path.join(folder, soname + ".s"), "\n".join(asm) + "\n")
        cmd = [zig, "cc"] + TARGET + ["-shared", "-nostdlib", "-Wl,-soname," + soname, "-o",
                                      os.path.join(folder, soname), src]
        if script:
            cmd.insert(-1, "-Wl,--version-script=" + write(os.path.join(folder, soname + ".vers"), "\n".join(script) + "\n"))
        common.run(cmd, env=env)
        paths[soname] = os.path.join(folder, soname)
    return paths


# ---- zlib ----

def build_zlib(zig, work, env, libs):
    src = os.path.join(work, "deps", "zlib")
    build = os.path.join(work, "build", "zlib")
    os.makedirs(build, exist_ok=True)
    vers = write(os.path.join(build, "exports.vers"),
                 "{\n  global:\n" + "".join("    %s;\n" % s for s in ZLIB_EXPORTS) + "  local: *;\n};\n")
    script = write(os.path.join(build, "no_unwind.ld"), NO_UNWIND_LD)
    objs = []
    for n in ZLIB_FILES:
        o = os.path.join(build, n + ".o")
        common.run([zig, "cc", "-c"] + TARGET + ZLIB_CFLAGS + ["-I", src, "-o", o, os.path.join(src, n + ".c")], env=env)
        objs.append(o)
    out = os.path.join(work, "out", "libz.so.1.2.3")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    common.run([zig, "cc"] + TARGET + ["-s", "-shared", "-nostdlib", "-Wl,--allow-shlib-undefined", "-Wl,--gc-sections",
               "-Wl,-Bsymbolic", "-Wl,-soname,libz.so.1", "-Wl,--version-script=" + vers, "-Wl,-T," + slash(script),
               "-o", out] + objs + [libs["libc.so.6"], libs["libgcc_s.so.1"]], env=env)
    return out


# ---- SDL_image ----

def cmake(opts, env, name, src, prefix, toolchain, extra, target=None):
    b = os.path.join(opts["work"], "build", name)
    common.run([opts["cmake"], "-S", src, "-B", b, "-G", "Ninja", "-DCMAKE_MAKE_PROGRAM=" + opts["ninja"],
                "-DCMAKE_TOOLCHAIN_FILE=" + slash(toolchain), "-DCMAKE_BUILD_TYPE=MinSizeRel",
                "-DCMAKE_INSTALL_PREFIX=" + prefix, "-DCMAKE_C_FLAGS=" + SDL_CFLAGS] + extra, env=env)
    common.run([opts["cmake"], "--build", b, "-j", "8"] + (["--target", target] if target else []), env=env)
    if not target:
        common.run([opts["cmake"], "--install", b], env=env)
    common.say("BUILT %s" % name)
    return b


def toolchain_file(zig, work):
    """CMake's toolchain for the radio; Zig's ar and ranlib through two small wrappers."""
    tools = os.path.join(work, "build", "tools")
    if os.name == "nt":
        ar = write(os.path.join(tools, "zig-ar.cmd"), '@"%s" ar %%*\n' % zig)
        ranlib = write(os.path.join(tools, "zig-ranlib.cmd"), '@"%s" ranlib %%*\n' % zig)
    else:
        ar = write(os.path.join(tools, "zig-ar"), '#!/bin/sh\nexec "%s" ar "$@"\n' % zig)
        ranlib = write(os.path.join(tools, "zig-ranlib"), '#!/bin/sh\nexec "%s" ranlib "$@"\n' % zig)
        os.chmod(ar, 0o755)
        os.chmod(ranlib, 0o755)
    return write(os.path.join(work, "build", "toolchain.cmake"),
                 'set(CMAKE_SYSTEM_NAME Linux)\nset(CMAKE_SYSTEM_PROCESSOR arm)\n'
                 'set(CMAKE_C_COMPILER "%s" cc -target arm-linux-gnueabi.2.11 -mcpu=arm926ej_s)\n'
                 'set(CMAKE_AR "%s")\nset(CMAKE_RANLIB "%s")\n'
                 'set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)\nset(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)\n'
                 'set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)\nset(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)\n'
                 % (slash(zig), slash(ar), slash(ranlib)))


def build_sdl_image(opts, zig, env, libs):
    work = opts["work"]
    deps = os.path.join(work, "deps")
    prefix = slash(os.path.join(work, "build", "prefix"))
    tc = toolchain_file(zig, work)
    cmake(opts, env, "zlib", os.path.join(deps, "zlib"), prefix, tc,
          ["-DZLIB_BUILD_SHARED=OFF", "-DZLIB_BUILD_STATIC=ON", "-DZLIB_BUILD_TESTING=OFF"])
    png = os.path.join(deps, "libpng")
    cmake(opts, env, "png", png, prefix, tc,
          ["-DCMAKE_PREFIX_PATH=" + prefix, "-DCMAKE_FIND_ROOT_PATH=" + prefix, "-DPNG_SHARED=OFF", "-DPNG_STATIC=ON",
           "-DPNG_TESTS=OFF", "-DPNG_TOOLS=OFF", "-DPNG_ARM_NEON=off",
           "-DPNG_LIBCONF_HEADER=" + slash(os.path.join(png, "scripts", "pnglibconf.h.prebuilt"))])
    jpeg_src = os.path.join(deps, "libjpeg-turbo")
    jpeg = cmake(opts, env, "jpeg", jpeg_src, prefix, tc,
                 ["-DWITH_JPEG8=1", "-DENABLE_SHARED=OFF", "-DWITH_TURBOJPEG=OFF", "-DWITH_SIMD=OFF"], "jpeg-static")

    src = os.path.join(work, "src", "sdl_image")
    if os.path.isdir(src):
        shutil.rmtree(src)
    os.makedirs(src)
    for f in SDL_FILES:
        if f in OWN_FILES:
            common.copy_in("apps/sdl_image/%s.c" % f, "src/sdl_image/%s.c" % f, work)
        else:
            base = "SDL_image-1.2.12" if f in LOADERS_1_2_12 else "SDL_image-1.2.5"
            shutil.copyfile(os.path.join(deps, base, f + ".c"), os.path.join(src, f + ".c"))
    shutil.copyfile(os.path.join(deps, "SDL_image-1.2.5", "SDL_image.h"), os.path.join(src, "SDL_image.h"))
    # the headers ask for the configuration SDL was built with; this says the radio's C library has the usual calls
    write(os.path.join(src, "SDL_config.h"),
          "#ifndef _SDL_config_h\n#define _SDL_config_h\n#define SIZEOF_VOIDP 4\n#define STDC_HEADERS 1\n"
          + "".join("#define HAVE_%s 1\n" % h for h in SDL_CONFIG_HAVE) + "#endif\n")
    vers = write(os.path.join(src, "exports.vers"), "{\n  global: IMG_*;\n  local: *;\n};\n")
    script = write(os.path.join(src, "no_unwind.ld"), NO_UNWIND_LD)
    # SDL_image's own files keep default visibility; the version script keeps the private libraries' names in
    own = [x for x in SDL_CFLAGS.split() if x != "-fvisibility=hidden"]
    compile_line = [zig, "cc", "-c"] + TARGET + own + [
        "-Wno-everything", "-Wno-incompatible-function-pointer-types", "-Wno-int-conversion", "-D_GNU_SOURCE",
        "-DFAST_IS_JPEG"] + ["-DLOAD_" + x for x in FORMATS] + \
        ["-I", src, "-I", os.path.join(deps, "SDL-1.2.15", "include"), "-I", os.path.join(prefix, "include"),
         "-I", jpeg, "-I", os.path.join(jpeg_src, "src")]
    objs = []
    for f in SDL_FILES:
        obj = os.path.join(src, f + ".o")
        common.run(compile_line + ["-o", obj, os.path.join(src, f + ".c")], env=env)
        objs.append(obj)
    out = os.path.join(work, "out", "libSDL_image-1.2.so.0")
    common.run([zig, "cc"] + TARGET + ["-s", "-shared", "-nostdlib", "-Wl,--allow-shlib-undefined", "-Wl,--gc-sections",
               "-Wl,-Bsymbolic", "-Wl,-soname,libSDL_image-1.2.so.0", "-Wl,--version-script=" + vers,
               "-Wl,-T," + slash(script), "-o", out] + objs +
               [os.path.join(prefix, "lib", "libpng16.a"), os.path.join(jpeg, "libjpeg.a"),
                os.path.join(prefix, "lib", "libz.a"), libs["libSDL-1.2.so.0"], libs["libm.so.6"],
                libs["libc.so.6"], libs["libgcc_s.so.1"]], env=env)
    return out


def build_stubs(zig, work, env):
    """Empty libraries with the two names on the player's list of needed libraries; it imports nothing from them."""
    empty = write(os.path.join(work, "build", "stubs", "empty.c"),
                  "/* intentionally empty: satisfies a DT_NEEDED entry only */\n")
    outs = {}
    for soname in ("libpng12.so.0", "libjpeg.so.8"):
        path = os.path.join(work, "out", soname)
        common.run([zig, "cc"] + TARGET + ["-s", "-shared", "-nostdlib", "-Wl,-soname," + soname, "-o", path, empty],
                   env=env)
        outs[soname] = path
    return outs


def main(opts):
    work = opts["work"]
    zig = shutil.which(opts["zig"]) or opts["zig"]
    opts["cmake"] = shutil.which(opts["cmake"]) or opts["cmake"]
    opts["ninja"] = shutil.which(opts["ninja"]) or opts["ninja"]
    prepare(opts)
    env = common.zig_env(work)
    libs = radio_libs(zig, work, env)
    zlib = build_zlib(zig, work, env, libs)
    sdl = build_sdl_image(opts, zig, env, libs)
    stubs = build_stubs(zig, work, env)
    return common.compare({
        "apps/firmware/usr/lib/libz.so.1.2.3": zlib,
        "apps/sdl_image/libSDL_image-1.2.so.0": sdl,
        "apps/sdl_image/libjpeg.so.8": stubs["libjpeg.so.8"],
        "apps/sdl_image/libpng12.so.0": stubs["libpng12.so.0"],
    })


if __name__ == "__main__":
    sys.exit(common.main_wrapper(main))
