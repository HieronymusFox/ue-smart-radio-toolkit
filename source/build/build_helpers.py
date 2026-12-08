# build_helpers.py: builds the five streaming helpers for the radio (sxmrelay, pdrelay, lorelay, screlay, bcrelay) with Zig and the Mbed TLS 3.6.7 static library, and compares them with the released files.
"""
    python build_helpers.py --work <folder> [--local <folder>]... [--git pithos=<clone>] [--zig <zig executable>]
                            [sxm-reference=<file>]

Work folder layout:
  third_party/mbedtls/mbedtls-3.6.7   Mbed TLS 3.6.7 (this path is compiled into the programs: the library names
                                      ten of its own source files in its messages)
  deps/pithos                         the Pandora reference client (its partner identity is read at build time)
  src/<helper>/                       the helpers' sources, copied from this repository
  gen/                                the two generated headers of pdrelay
  out/                                the library, its objects and the five programs

sxmrelay carries the fixed stream constant of the SiriusXM reference client (sxm.py of the andrew0/SiriusXM
project). The file is taken from sxm-reference=<file>, or found as sxm.py or andrew0_sxm.py in a --local folder;
the constant read from it is checked by its SHA-256 before use.

The library's file names are compiled in with the separators of the computer that builds, so the released bytes
are reproduced on Windows only.
"""
import ast
import concurrent.futures
import hashlib
import os
import re
import sys

import common

TARGET = ["-target", "arm-linux-musleabi", "-mcpu=arm926ej_s"]
LINK = ["-static", "-lpthread"]
MBED_PLACE = "third_party/mbedtls/mbedtls-3.6.7"

# The version and date text the released sxmrelay shows (its status page and log); they are part of its bytes.
SXM_VERSION = "0.1.71"
SXM_DATE = "2026-12-02"
# SHA-256 of the stream constant (the base64 text) in the reference client.
SXM_KEY_SHA256 = "a742336b4f77db28f9419279db7cd7bcaca7e9250d793c6e17a051b902edb70e"

HELPERS = {
    # name: (released name, warning flags, stripped of its symbol table)
    "sxmrelay": ("apps/SiriusXM/sxmrelay", ["-Wall"], True),
    "pdrelay": ("apps/Pandora/pdrelay", ["-Wall", "-Wextra"], False),
    "lorelay": ("apps/LiveOne/lorelay", ["-Wall", "-Wextra"], False),
    "screlay": ("apps/SoundCloud/screlay", ["-Wall", "-Wextra"], True),
    "bcrelay": ("apps/Bandcamp/bcrelay", ["-Wall", "-Wextra"], True),
}


def common_flags(work, mbed, zig):
    return (["-Os", "-ffunction-sections", "-fdata-sections", "-I", os.path.join(mbed, "include"),
             "-I", os.path.join(mbed, "library")] + common.prefix_maps(work, common.zig_dir(zig)))


def build_library(work, mbed, zig, env):
    """Every .c file of Mbed TLS's library folder, in name order, compiled and archived as libmbed.a."""
    objdir = os.path.join(work, "out", "obj")
    os.makedirs(objdir, exist_ok=True)
    flags = TARGET + common_flags(work, mbed, zig)
    sources = sorted(f for f in os.listdir(os.path.join(mbed, "library")) if f.endswith(".c"))
    jobs = [[zig, "cc", "-c"] + flags + ["-o", os.path.join(objdir, s[:-2] + ".o"), os.path.join(mbed, "library", s)]
            for s in sources]
    common.say("LIB: compiling %d Mbed TLS sources" % len(jobs))
    with concurrent.futures.ThreadPoolExecutor(max_workers=os.cpu_count() or 4) as pool:
        list(pool.map(lambda cmd: common.run(cmd, env=env), jobs))
    lib = os.path.join(work, "out", "libmbed.a")
    if os.path.exists(lib):
        os.remove(lib)
    common.run([zig, "ar", "rcs", lib] + [os.path.join(objdir, s[:-2] + ".o") for s in sources], env=env)
    common.say("LIB: %s (%d bytes)" % (lib, os.path.getsize(lib)))
    return lib


def pi_hex_words(count):
    """The first `count` 32-bit words of pi's fraction, by Machin's formula in whole numbers."""
    one = 1 << (count * 32 + 64)

    def arctan_inverse(x):
        total = term = one // x
        square, n, sign = x * x, 3, -1
        while term:
            term //= square
            total += sign * (term // n)
            n, sign = n + 2, -sign
        return total

    pi = 16 * arctan_inverse(5) - 4 * arctan_inverse(239)
    fraction = (pi - 3 * one) >> 64
    return [(fraction >> (32 * (count - 1 - i))) & 0xFFFFFFFF for i in range(count)]


def c_string(value):
    return '"' + "".join(c if c.isalnum() else "\\x%02x\"\"" % ord(c) for c in value) + '"'


def write_text(path, text):
    with open(path, "w", encoding="ascii", newline="\n") as f:
        f.write(text)


def generate_pandora_headers(gen, pithos):
    """pd_tables.h: Blowfish's starting tables (the hexadecimal digits of pi), checked against the cipher's
    published first words. pd_partner.h: the partner identity of the reference client's android-generic entry, read
    from pithos/pandora/data.py as data (the file is parsed, not run); nothing of it is printed."""
    os.makedirs(gen, exist_ok=True)
    words = pi_hex_words(18 + 4 * 256)
    if words[0] != 0x243F6A88 or words[1] != 0x85A308D3 or words[18] != 0xD1310BA6 or words[19] != 0x98DFB5AC:
        raise common.Failed("the computed digits of pi do not match the cipher's published tables")

    def rows(part):
        return ",\n".join("\t" + ", ".join("0x%08XUL" % w for w in part[i:i + 6]) for i in range(0, len(part), 6))

    text = "/* generated by build_helpers.py: Blowfish's starting tables (the hexadecimal digits of pi) */\n"
    text += "static const uint32_t BF_P[18] = {\n%s\n};\n" % rows(words[:18])
    text += "static const uint32_t BF_S[4][256] = {\n%s\n};\n" % ",\n".join(
        "{\n%s\n}" % rows(words[18 + 256 * s:18 + 256 * (s + 1)]) for s in range(4))
    write_text(os.path.join(gen, "pd_tables.h"), text)

    with open(os.path.join(pithos, "pithos", "pandora", "data.py"), encoding="utf-8") as f:
        tree = ast.parse(f.read())
    client_keys = None
    for node in tree.body:
        if isinstance(node, ast.Assign) and any(getattr(t, "id", None) == "client_keys" for t in node.targets):
            client_keys = ast.literal_eval(node.value)
    if not client_keys or "android-generic" not in client_keys:
        raise common.Failed("pithos/pandora/data.py has no client_keys['android-generic']")
    client = client_keys["android-generic"]
    names = (("PD_USER", "username"), ("PD_PASS", "password"), ("PD_MODEL", "deviceModel"), ("PD_VERSION", "version"),
             ("PD_ENC_KEY", "encryptKey"), ("PD_DEC_KEY", "decryptKey"))
    text = "/* generated by build_helpers.py from the reference client's published partner identity */\n"
    text += "".join("#define %s %s\n" % (macro, c_string(client[key])) for macro, key in names)
    write_text(os.path.join(gen, "pd_partner.h"), text)
    common.say("GEN: pd_tables.h and pd_partner.h written")


def sxm_constant(opts):
    """The stream constant from the reference client, checked by its SHA-256."""
    candidates = [w.split("=", 1)[1] for w in opts["words"] if w.startswith("sxm-reference=")]
    candidates.append(os.path.join(opts["cache"], "sxm.py"))          # where fetch_all.py puts it
    for name in ("sxm.py", "andrew0_sxm.py"):
        candidates += list(common._find_local(name, opts["local"]))
    for path in candidates:
        try:
            with open(path, encoding="utf-8") as f:
                m = re.search(r"HLS_AES_KEY\s*=\s*base64\.b64decode\('([A-Za-z0-9+/=]+)'\)", f.read())
        except OSError:
            continue
        if m and hashlib.sha256(m.group(1).encode("ascii")).hexdigest() == SXM_KEY_SHA256:
            common.say("SXM: stream constant taken from %s" % path)
            return m.group(1)
    raise common.Failed("the SiriusXM reference client (sxm.py) with the expected stream constant was not found; "
                        "give it with sxm-reference=<file> or a --local folder")


def build(opts):
    work, zig = opts["work"], opts["zig"]
    os.makedirs(work, exist_ok=True)
    env = common.zig_env(work)
    placed = common.prepare("deps_helpers.json", opts)
    mbed = os.path.join(work, *MBED_PLACE.split("/"))
    key = sxm_constant(opts)

    for name in HELPERS:
        common.copy_in("apps/helpers/%s/%s.c" % (name, name), "src/%s/%s.c" % (name, name), work)
    atomics = common.copy_in("apps/helpers/sxmrelay/armv5_atomics.c", "src/sxmrelay/armv5_atomics.c", work)
    gen = os.path.join(work, "gen")
    generate_pandora_headers(gen, placed["pithos"])

    lib = build_library(work, mbed, zig, env)
    flags = TARGET + common_flags(work, mbed, zig)
    defines = {
        "sxmrelay": ['-DSXM_VERSION="%s"' % SXM_VERSION, '-DSXM_DATE="%s"' % SXM_DATE, '-DSXM_KEY_B64="%s"' % key],
        "pdrelay": [],
    }
    outputs = {}
    for name, (released, warnings, strip) in HELPERS.items():
        exe = os.path.join(work, "out", name)
        cmd = [zig, "cc"] + flags + (["-I", gen] if name == "pdrelay" else []) + warnings + ["-Wl,--gc-sections"]
        cmd += (["-s"] if strip else []) + defines.get(name, [])
        cmd += ["-o", exe, os.path.join(work, "src", name, name + ".c"), atomics, lib] + LINK
        common.run(cmd, env=env)
        common.say("BUILT %s (%d bytes)" % (name, os.path.getsize(exe)))
        outputs[released] = exe
    return common.compare(outputs)


if __name__ == "__main__":
    sys.exit(common.main_wrapper(build))
