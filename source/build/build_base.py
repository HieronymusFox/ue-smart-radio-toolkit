# build_base.py: builds the Standalone Base native programs of Standalone Radio Apps (sbbase, sbproxy, sbwebserver, svgpngrenderer) for the radio and compares them with the released files.
"""
    python build_base.py --work <folder> [--local <folder>]... [--git standalone-base=<clone>] [--git <name>=<clone>]...
                         [--zig <zig>] [--cmake <cmake>] [--ninja <ninja>] [--tree <name>=<folder>]...

Runs on Windows. The released sbwebserver carries one source path in its Windows form
(.\\native\\sbwebserver\\third_party\\mongoose.c), so the same bytes come only from a build on Windows.

Steps:
  1. The sources of deps_base.json are fetched, checked and placed in the work folder: the author's Standalone Base
     repository at tags 0.7.0 and 0.7.2, wolfSSL, curl, zlib 1.3.1 and 1.3.2, libpng and libjpeg-turbo.
  2. The changed files of this repository (source/apps/standalone-base-native) are laid over the author's trees and
     over libjpeg-turbo.
  3. wolfSSL and libcurl (for sbproxy) and zlib, libpng and libjpeg-turbo (for svgpngrenderer) are built as static
     libraries with CMake, Ninja and Zig.
  4. The four programs are compiled with `zig cc` into <work>/out and compared with expected.sha256. sbwebserver reports the date and time it
     was compiled; the build gives the compiler the released file's moment through SOURCE_DATE_EPOCH.

--git standalone-base=<clone> gives one local clone of the author's repository for both tags.
--tree <name>=<folder> takes an already unpacked source folder for the dependency <name> instead of fetching it.
That folder is copied as it is and is NOT checked against the commit or SHA-256 in deps_base.json.
"""
import os
import shutil
import subprocess
import sys

import common

DEPS = "deps_base.json"
NATIVE = "apps/standalone-base-native"
ATOMICS = "apps/helpers/sxmrelay/armv5_atomics.c"
# the versions the released files were built with
TOOL_VERSIONS = {"zig": "0.17.1", "cmake": "4.4.3", "ninja": "1.13.2"}

TARGET = ["-target", "arm-linux-musleabi", "-mcpu=arm926ej_s"]
# -Wno-date-time: system_info.c prints its build date and time, which Zig treats as an error by default
PROGRAM_FLAGS = ["-Os", "-ffunction-sections", "-fdata-sections", "-Wl,--gc-sections", "-s", "-static",
                 "-Wno-date-time"]
LIB_FLAGS = "-Os -ffunction-sections -fdata-sections"
# wolfSSL 5.9.4 builds with -Werror and its version text names the build date
WOLF_FLAGS = "-Wno-date-time -DWOLFSSL_NO_ASN_STRICT -DSP_INT_BITS=4096 -DWOLFSSL_STATIC_RSA"
WOLF_OPTIONS = ["-DWOLFSSL_ALT_CERT_CHAINS=ON", "-DWOLFSSL_CURL=ON", "-DWOLFSSL_TLS13=ON", "-DWOLFSSL_DTLS=OFF",
                "-DWOLFSSL_EXAMPLES=OFF", "-DWOLFSSL_CRYPT_TESTS=OFF",
                "-DWOLFSSL_MLKEM=no", "-DWOLFSSL_PQC_HYBRIDS=no", "-DWOLFSSL_TLS_NO_MLKEM_STANDALONE=no"]
# appended to the installed wolfssl/options.h, so that a program built against the headers uses the same fixed
# integer and RSA capacity as libwolfssl.a
OPTIONS_TAIL = """
/* Standalone Base: must match libwolfssl.a's fixed integer/RSA capacity. */
#if defined(SP_INT_BITS) && SP_INT_BITS != 4096
#error Incompatible wolfSSL integer capacity
#endif
#ifndef SP_INT_BITS
#define SP_INT_BITS 4096
#endif
#ifndef WOLFSSL_STATIC_RSA
#define WOLFSSL_STATIC_RSA
#endif
"""
CURL_OFF = ["CURL_USE_OPENSSL", "CURL_USE_LIBPSL", "USE_LIBIDN2", "CURL_ZLIB", "CURL_BROTLI", "CURL_ZSTD",
            "USE_NGHTTP2", "USE_NGTCP2", "USE_NGHTTP3", "CURL_USE_LIBSSH2", "CURL_USE_LIBSSH",
            "ENABLE_THREADED_RESOLVER", "ENABLE_ARES", "BUILD_CURL_EXE", "BUILD_LIBCURL_DOCS", "BUILD_MISC_DOCS",
            "ENABLE_CURL_MANUAL", "BUILD_TESTING", "BUILD_EXAMPLES", "CURL_USE_PKGCONFIG", "CURL_USE_LIBUV",
            "USE_LIBRTMP", "CURL_USE_GSSAPI", "ENABLE_UNIX_SOCKETS", "CURL_ENABLE_EXPORT_TARGET",
            # the radio's kernel (2.6.26) has no eventfd2 with flags; sbproxy never wakes a transfer from
            # another thread, so libcurl's wake-up handle is left out
            "HAVE_EVENTFD"]
CURL_ON = (["CURL_USE_WOLFSSL", "BUILD_STATIC_LIBS", "CURL_DISABLE_WEBSOCKETS", "CURL_DISABLE_IPFS",
            "CURL_DISABLE_ALTSVC", "CURL_DISABLE_HSTS", "CURL_DISABLE_LDAP", "CURL_DISABLE_LDAPS",
            "CURL_DISABLE_SOCKETPAIR"]
           # curl 8.23's CMake has no HTTP_ONLY: each other protocol is switched off by name
           + ["CURL_DISABLE_" + p for p in ("DICT", "FILE", "FTP", "GOPHER", "IMAP", "MQTT", "POP3", "RTSP",
                                            "SMB", "SMTP", "TELNET", "TFTP")])
# curl's CMake defines SIZEOF_LONG but not SIZEOF_LONG_LONG, and wolfSSL's types.h then refuses its math settings
CURL_FLAGS = "-DSIZEOF_LONG_LONG=8"

# the programs: sources and include folders under the staged tree, as the author's build scripts list them
PROGRAMS = {
    "sbbase": {   # from the 0.7.2 tree: the source list of its scripts/build-arm.sh, the define of its CMakeLists.txt
        "tree": "standalone-base-0.7.2",
        "sources": ["native/sbbase/src/main.c", "native/sblifecycle/tinysc.c", "native/sbbase/src/ownership_bridge.c",
                    "native/common/music_resource_ipc.c", "native/sbbase/src/protocol.c",
                    "native/sbbase/src/nowplaying.c", "native/sbbase/src/alarms.c", "native/sbbase/src/sleep.c",
                    "native/sbbase/src/output_queue.c", "native/sbbase/src/slim_controller.c",
                    "native/sbbase/src/lms_command.c", "native/common/music_contracts.c"],
        "includes": ["native/sbbase/include"],
        "defines": ["_POSIX_C_SOURCE=200809L"], "cflags": [], "link": ["-lpthread"],
    },
    "sbwebserver": {
        "tree": "standalone-base-0.7.0",
        "sources": ["native/sbwebserver/src/" + n + ".c" for n in (
            "main", "http_server", "auth", "system_info", "settings", "applets", "repository", "catalog_sync",
            "radio_stations", "remote", "remote_framebuffer", "logs", "monitor", "image_render", "firmware",
            "firmware_image", "backup")] + ["native/sbbase/src/alarms.c", "native/sbbase/src/nowplaying.c",
                                            "native/sbwebserver/third_party/mongoose.c"],
        "includes": ["native/sbwebserver/src", "native/sbwebserver/third_party", "native/sbbase/include"],
        "defines": ["_GNU_SOURCE", "_POSIX_C_SOURCE=200809L", "MG_ENABLE_EPOLL=0", "MG_ENABLE_POLL=1",
                    "MG_ENABLE_DIRLIST=0", "MG_ENABLE_SSI=0"],
        "cflags": [], "link": ["-lpthread"],
        # system_info.c reports the compile date and time (__DATE__, __TIME__), so they are part of the released
        # bytes: the compiler is given that moment as SOURCE_DATE_EPOCH, which it formats in UTC
        "epoch": 1796226954,
    },
    "sbproxy": {
        "tree": "standalone-base-0.7.0",
        "sources": ["native/sbproxy/" + n + ".c" for n in (
            "sbproxy", "hls_playlist", "hls_audio", "hls_relay", "hls_id3", "hls_metadata")],
        "includes": [],
        "defines": ["_GNU_SOURCE", "CURL_STATICLIB"], "cflags": [], "link": ["-lpthread"],
    },
    "svgpngrenderer": {   # the source list and warnings of the author's scripts/build-image-arm.sh
        "tree": "standalone-base-0.7.0",
        "sources": ["native/svgpngrenderer/main.c", "native/svgpngrenderer/raster.c"],
        "includes": ["native/svgpngrenderer/third_party"],
        "defines": [], "cflags": ["-std=c99", "-Wall", "-Wextra"], "link": ["-lm"],
    },
}
# the changed files of this repository and the folder of the placed source they are laid over
OVERLAYS = [(NATIVE + "/native", "standalone-base-0.7.0", "native"),
            (NATIVE + "/src072/native", "standalone-base-0.7.2", "native"),
            (NATIVE + "/src_libjpeg/src", "libjpeg-turbo", "src")]


def tool(path):
    found = shutil.which(path) or path
    if not os.path.isfile(found):
        raise common.Failed("tool not found: %s" % path)
    return os.path.abspath(found)


def version_line(cmd):
    p = subprocess.run(cmd, capture_output=True, text=True)
    return (p.stdout or p.stderr).strip().splitlines()[0] if (p.stdout or p.stderr).strip() else "?"


def check_tools(zig, cmake, ninja):
    got = {"zig": version_line([zig, "version"]),
           "cmake": version_line([cmake, "--version"]).replace("cmake version ", ""),
           "ninja": version_line([ninja, "--version"])}
    for name, want in TOOL_VERSIONS.items():
        note = "" if got[name] == want else "   (the released files were built with %s)" % want
        common.say("TOOL %-6s %s%s" % (name, got[name], note))


def extra_options(words):
    """--tree <name>=<folder> pairs from the words common.options did not know."""
    trees, i = {}, 0
    while i < len(words):
        if words[i] == "--tree" and i + 1 < len(words):
            name, _, folder = words[i + 1].partition("=")
            trees[name] = os.path.abspath(folder)
            i += 2
        else:
            raise common.Failed("unknown option: %s" % words[i])
    return trees


def seed_archives(deps, opts):
    """An archive whose download name differs from the last part of its address ("file") is looked for under that
    name in the --local folders and put in the cache under the address's name, after the SHA-256 check."""
    os.makedirs(opts["cache"], exist_ok=True)
    for dep in deps:
        if dep["kind"] != "archive" or "file" not in dep:
            continue
        target = os.path.join(opts["cache"], dep["url"].rsplit("/", 1)[1])
        if os.path.isfile(target) and common.sha256(target) == dep["sha256"]:
            continue
        for folder in opts["local"]:
            for base, _dirs, files in os.walk(folder):
                if dep["file"] in files and common.sha256(os.path.join(base, dep["file"])) == dep["sha256"]:
                    shutil.copyfile(os.path.join(base, dep["file"]), target)
                    common.say("FETCH %s: taken from %s" % (dep["name"], os.path.join(base, dep["file"])))
                    break
            if os.path.isfile(target):
                break


def prepare(opts, trees):
    deps = common.load_deps(DEPS)
    # one clone of the author's repository serves both tags
    shared = opts["git"].get("standalone-base") or os.path.join(opts["cache"], "standalone-base.git")
    for dep in deps:
        if dep["name"].startswith("standalone-base-"):
            opts["git"].setdefault(dep["name"], shared)
    seed_archives(deps, opts)
    fetched = [d["name"] for d in deps if d["name"] not in trees]
    placed = common.prepare(DEPS, opts, only=fetched) if fetched else {}
    for dep in deps:
        if dep["name"] in trees:
            dest = os.path.join(opts["work"], *dep["place"].split("/"))
            if os.path.isdir(dest):
                shutil.rmtree(dest)
            shutil.copytree(trees[dep["name"]], dest, ignore=shutil.ignore_patterns(".git"))
            placed[dep["name"]] = dest
            common.say("PLACED %s -> %s (from %s, NOT CHECKED)" % (dep["name"], dep["place"], trees[dep["name"]]))
    return placed


def lay_over(placed, work):
    """The changed files of this repository copied over the placed sources, at the same relative paths."""
    for src_rel, dep, sub in OVERLAYS:
        src = os.path.join(common.SOURCE, *src_rel.split("/"))
        dest_rel = os.path.relpath(placed[dep], work).replace(os.sep, "/") + "/" + sub
        names = []
        for folder, _dirs, files in os.walk(src):
            for n in sorted(files):
                rel = os.path.relpath(os.path.join(folder, n), src).replace(os.sep, "/")
                common.copy_in(src_rel + "/" + rel, dest_rel + "/" + rel, work)
                names.append(rel)
        common.say("CHANGED %s: %s" % (dep, ", ".join(sorted(names))))


def write_toolchain(work, zig):
    """The CMake toolchain file for the radio and the two wrappers it names (Zig's ar and ranlib)."""
    folder = os.path.join(work, "toolchain")
    os.makedirs(folder, exist_ok=True)
    for name in ("ar", "ranlib"):
        with open(os.path.join(folder, "zig-%s.cmd" % name), "w", newline="\r\n") as f:
            f.write('@"%s" %s %%*\n' % (zig, name))
    path = os.path.join(folder, "zig_arm_toolchain.cmake")
    with open(path, "w", newline="\n") as f:
        f.write('set(CMAKE_SYSTEM_NAME Linux)\n'
                'set(CMAKE_SYSTEM_PROCESSOR arm)\n'
                'set(CMAKE_C_COMPILER "%s" cc -target arm-linux-musleabi -mcpu=arm926ej_s)\n'
                'set(CMAKE_AR "${CMAKE_CURRENT_LIST_DIR}/zig-ar.cmd")\n'
                'set(CMAKE_RANLIB "${CMAKE_CURRENT_LIST_DIR}/zig-ranlib.cmd")\n'
                'set(CMAKE_EXE_LINKER_FLAGS_INIT "-static")\n'
                'set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)\n'
                'set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)\n'
                'set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)\n'
                'set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)\n' % zig.replace("\\", "/"))
    return path


class CMake:
    def __init__(self, work, zig, cmake, ninja, toolchain, env):
        self.work, self.cmake, self.ninja, self.toolchain, self.env = work, cmake, ninja, toolchain, env
        # CMake hands the compiler forward-slash paths; a backslash in the flags breaks libpng's genout.cmake
        self.maps = " ".join(m for m in common.prefix_maps(work, common.zig_dir(zig)) if "\\" not in m)
        os.makedirs(os.path.join(work, "logs"), exist_ok=True)

    def build(self, name, src, flags, options, target=None, install=True):
        build = os.path.join(self.work, "build", name)
        if os.path.isdir(build):
            shutil.rmtree(build)
        log = os.path.join(self.work, "logs", name + ".log")
        steps = [[self.cmake, "-S", src, "-B", build, "-G", "Ninja", "-DCMAKE_MAKE_PROGRAM=" + self.ninja,
                  "-DCMAKE_TOOLCHAIN_FILE=" + self.toolchain,
                  "-DCMAKE_C_FLAGS=%s %s %s" % (LIB_FLAGS, self.maps, flags)] + options,
                 [self.cmake, "--build", build, "-j", "8"] + (["--target", target] if target else [])]
        if install:
            steps.append([self.cmake, "--install", build])
        with open(log, "w", encoding="utf-8", errors="replace") as f:
            for cmd in steps:
                f.write("\n$ %s\n" % " ".join(cmd))
                f.flush()
                p = subprocess.run(cmd, stdout=f, stderr=subprocess.STDOUT, env=self.env)
                if p.returncode:
                    break
        if p.returncode:
            with open(log, encoding="utf-8", errors="replace") as f:
                tail = "\n".join(f.read().splitlines()[-30:])
            raise common.Failed("%s: CMake step failed (rc %d), log %s\n%s" % (name, p.returncode, log, tail))
        common.say("BUILT %s" % name)
        return build


def fwd(path):
    return path.replace("\\", "/")


def build_tls(cm, placed, work):
    """wolfSSL, then libcurl against it, into <work>/tls."""
    prefix = fwd(os.path.join(work, "tls"))
    if os.path.isdir(prefix):
        shutil.rmtree(prefix)
    common_opts = ["-DCMAKE_INSTALL_PREFIX=" + prefix, "-DCMAKE_BUILD_TYPE=MinSizeRel", "-DBUILD_SHARED_LIBS=OFF"]
    cm.build("wolfssl", placed["wolfssl"], WOLF_FLAGS, common_opts + WOLF_OPTIONS)
    with open(os.path.join(prefix, "include", "wolfssl", "options.h"), "a", encoding="utf-8", newline="\n") as f:
        f.write(OPTIONS_TAIL)
    build = cm.build("curl", placed["curl"], CURL_FLAGS + " -I" + prefix + "/include",
                     common_opts + ["-D%s=OFF" % n for n in CURL_OFF] + ["-D%s=ON" % n for n in CURL_ON] +
                     ["-DWOLFSSL_INCLUDE_DIR=" + prefix + "/include",
                      "-DWOLFSSL_LIBRARY=" + prefix + "/lib/libwolfssl.a",
                      "-DWolfSSL_INCLUDE_DIR=" + prefix + "/include",
                      "-DWolfSSL_LIBRARY=" + prefix + "/lib/libwolfssl.a",
                      "-DCMAKE_PREFIX_PATH=" + prefix, "-DCMAKE_FIND_ROOT_PATH=" + prefix])
    # the install step installs the headers but not the static library
    shutil.copyfile(os.path.join(build, "lib", "libcurl.a"), os.path.join(prefix, "lib", "libcurl.a"))
    return prefix


def build_image(cm, placed, work):
    """zlib 1.3.2 and libpng into <work>/image; libjpeg-turbo (with the changed jdcoefct.c) into <work>/jpeg, the
    library and the four headers the author's build-image-libs.sh collects."""
    prefix = fwd(os.path.join(work, "image"))
    jpeg = os.path.join(work, "jpeg")
    for folder in (prefix, jpeg):
        if os.path.isdir(folder):
            shutil.rmtree(folder)
    cm.build("zlib-1.3.2", placed["zlib-1.3.2"], "",
             ["-DCMAKE_INSTALL_PREFIX=" + prefix, "-DZLIB_BUILD_SHARED=OFF", "-DZLIB_BUILD_TESTING=OFF"])
    png = placed["libpng"]
    # libpng's awk step runs the compiler as `zig -E` without `cc` and fails; its prebuilt header is what that step
    # makes from the default settings
    cm.build("libpng", png, "",
             ["-DCMAKE_INSTALL_PREFIX=" + prefix, "-DCMAKE_PREFIX_PATH=" + prefix, "-DCMAKE_FIND_ROOT_PATH=" + prefix,
              "-DPNG_SHARED=OFF", "-DPNG_TESTS=OFF", "-DPNG_TOOLS=OFF", "-DPNG_ARM_NEON=off",
              "-DPNG_LIBCONF_HEADER=" + fwd(os.path.join(png, "scripts", "pnglibconf.h.prebuilt"))])
    src = placed["libjpeg-turbo"]
    build = cm.build("libjpeg-turbo", src, "",
                     ["-DENABLE_SHARED=OFF", "-DWITH_TURBOJPEG=OFF", "-DWITH_SIMD=OFF",
                      "-DCMAKE_BUILD_TYPE=MinSizeRel"], target="jpeg-static", install=False)
    os.makedirs(os.path.join(jpeg, "lib"))
    os.makedirs(os.path.join(jpeg, "include"))
    shutil.copyfile(os.path.join(build, "libjpeg.a"), os.path.join(jpeg, "lib", "libjpeg.a"))
    shutil.copyfile(os.path.join(build, "jconfig.h"), os.path.join(jpeg, "include", "jconfig.h"))
    for h in ("jpeglib.h", "jmorecfg.h", "jerror.h"):
        shutil.copyfile(os.path.join(src, "src", h), os.path.join(jpeg, "include", h))
    return prefix, jpeg


def compile_program(name, placed, work, zig, env, extra, includes):
    spec = PROGRAMS[name]
    tree = placed[spec["tree"]]
    exe = os.path.join(work, "out", name)
    os.makedirs(os.path.dirname(exe), exist_ok=True)
    incs = []
    for inc in spec["includes"]:
        incs += ["-I", os.path.join(tree, *inc.split("/"))]
    for inc in includes:
        incs += ["-I", inc]
    cmd = ([zig, "cc"] + TARGET + PROGRAM_FLAGS + spec["cflags"]
           + common.prefix_maps(tree, work, common.zig_dir(zig))
           + ["-D" + d for d in spec["defines"]] + incs + ["-o", exe]
           + [os.path.join(tree, *s.split("/")) for s in spec["sources"]] + extra
           + [os.path.join(work, "src", "helpers", "armv5_atomics.c")] + spec["link"])
    if "epoch" in spec:
        env = dict(env, SOURCE_DATE_EPOCH=str(spec["epoch"]))
    common.run(cmd, env=env)
    common.say("BUILT %s (%d bytes)" % (name, os.path.getsize(exe)))
    return exe


def main(opts):
    if os.name != "nt":
        raise common.Failed("this build runs on Windows (see the note at the top of this file)")
    trees = extra_options(opts["words"])
    work = opts["work"]
    os.makedirs(work, exist_ok=True)
    zig, cmake, ninja = tool(opts["zig"]), tool(opts["cmake"]), tool(opts["ninja"])
    check_tools(zig, cmake, ninja)
    env = common.zig_env(work)

    placed = prepare(opts, trees)
    lay_over(placed, work)
    common.copy_in(ATOMICS, "src/helpers/armv5_atomics.c", work)
    common.copy_in(NATIVE + "/armv5_sync.c", "src/helpers/armv5_sync.c", work)

    cm = CMake(work, zig, cmake, ninja, write_toolchain(work, zig), env)
    tls = build_tls(cm, placed, work)
    image, jpeg = build_image(cm, placed, work)

    zlib = placed["zlib-1.3.1"]
    zlib_sources = sorted(os.path.join(zlib, n) for n in os.listdir(zlib) if n.endswith(".c") and not n.startswith("gz"))
    out = {
        "sbbase": compile_program("sbbase", placed, work, zig, env, [], []),
        "sbwebserver": compile_program("sbwebserver", placed, work, zig, env, zlib_sources, [zlib]),
        "sbproxy": compile_program("sbproxy", placed, work, zig, env,
                                   [os.path.join(tls, "lib", "libcurl.a"), os.path.join(tls, "lib", "libwolfssl.a"),
                                    os.path.join(work, "src", "helpers", "armv5_sync.c")],
                                   [os.path.join(tls, "include")]),
        "svgpngrenderer": compile_program("svgpngrenderer", placed, work, zig, env,
                                          [os.path.join(image, "lib", "libpng16.a"),
                                           os.path.join(jpeg, "lib", "libjpeg.a"),
                                           os.path.join(image, "lib", "libz.a")],
                                          [os.path.join(jpeg, "include"), os.path.join(image, "include")]),
    }
    return common.compare({"apps/StandaloneBase/" + name: path for name, path in out.items()})


if __name__ == "__main__":
    sys.exit(common.main_wrapper(main))
