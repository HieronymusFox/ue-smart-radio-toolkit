#!/usr/bin/env python3
# Builds the AR6002 chip firmware image from this kit: the stock 2.1.2.62 image from the assembly source, or the corrected image with the C functions linked in place of their stock functions.
"""Usage:
  python build_firmware.py stock     --out DIR [--toolchain DIR]
  python build_firmware.py corrected --out DIR [--toolchain DIR] [C_FILE ...]

  stock        assembles and links asm/ and says whether the image equals the stock firmware 2.1.2.62
  corrected    builds the stock image first (the reference for addresses and stack frames), compiles
               the C files (default: every *.c in the folder above tools/), removes the assembly of
               the functions they replace from a copy of asm/, links the C code in their place and
               re-encodes its literal loads for the chip
  --out DIR        the only folder this script writes to (created if missing); the image is
                   DIR/athwlan.bin
  --toolchain DIR  the xtensa-esp-elf folder (it holds bin/ and lib/); without the option the
                   environment variable XTENSA_TOOLCHAIN is used
  --asm DIR        the assembly source (default: asm/ beside tools/)
  --c DIR          the folder of fw.h and fw_protos.h (default: the folder above tools/)

Prints the size, md5 and sha256 of the image and whether they equal the values recorded in
expected_checksums.txt. Exit status: 0 the image equals the record; 2 it was built but differs
(what a changed source gives); 1 the build failed. BUILDING.md explains every step.
"""
import argparse
import glob
import hashlib
import os
import re
import shutil
import struct
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
KIT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True                     # the kit folder is only read: no __pycache__ beside the scripts
import make_dynconfig as D  # noqa: E402
import xtensa_decode as E  # noqa: E402

BASE, TEXT, ALIAS = 0x502400, 0x515000, 0x400000   # load address, start of the code, code view = data view + ALIAS
LITPAGE, LITBASE = 0x4EF000, 0x52F000              # L32R reads LITPAGE + imm16*4
C_AREA = (0x5041F4, 0x505000)                      # zeros in the stock image nothing points at: the C constants
POOL = (0x5031E8, 0x5041F4)                        # the stock literal pool (asm/data/literals_5031e8.S)
POOL_FILE = "literals_5031e8.S"
CLIT_LINK = 0x908000          # code view where the C literal pools are linked (link only: no part of the image has
#                               its address in 0x900000..0x915000, and every C function lies within the 256 KB
#                               backward reach of a PC-relative L32R from there)
LITREF = re.compile(r"\blit_[0-9a-f]+\b")
STOCK_END = 0x52D7B1          # end of the stock image
STOCK_SIZE = 177073           # its size: the limit for a corrected image (BUILDING.md, "The size limit")
PATCH_BLOCK = 0x52D8BC        # where the loader writes its patch block
HOLE_FILE = "data_5041f4.S"
HOLE_LINE = "    .space 3596"
MASK = 0xFFFFFFFF
GCC_VERSION, BINUTILS_VERSION = "16.2.0", "2.47"   # the versions the recorded checksums were made with

AS_FLAGS = ["--no-transform", "--no-target-align", "--no-longcalls", "--no-pad-sections", "--fatal-warnings"]
CFLAGS = ["-mabi=windowed", "-Os", "-std=gnu17", "-ffreestanding", "-fno-builtin",
          "-nostdlib", "-fno-common", "-ffunction-sections", "-fdata-sections", "-fno-strict-aliasing",
          "-fno-tree-loop-distribute-patterns", "-fno-delete-null-pointer-checks", "-Wall", "-Wno-unused-function",
          "-Werror=implicit-function-declaration", "-Werror=int-conversion", "-Werror=incompatible-pointer-types"]
# gcc calls these for a division (the AR6002 has no divide instruction): the ROM's routines, which the stock code calls
DIV_HELPERS = {"__divsi3": "lib_divsi3", "__modsi3": "lib_modsi3", "__udivsi3": "lib_udivsi3",
               "__umodsi3": "lib_umodsi3"}

# The instructions of the AR6002 core: the Xtensa core instruction set and the options this core has, grouped as the
# Xtensa Instruction Set Architecture Reference Manual groups them. Mnemonics as the decoder and objdump print them.
_SRS = ["sar", "lbeg", "lend", "lcount", "litbase", "windowbase", "windowstart", "ps", "epc1", "epc2", "epc3", "epc4",
        "excsave2", "excsave3", "intenable", "interrupt", "intset", "ccount", "dbreakc0", "dbreakc1",
        "210", "211", "160", "161"]
ISA = {
    "core: load": "l8ui l16si l16ui l32i l32r",
    "core: store": "s8i s16i s32i",
    "core: memory ordering": "memw extw",
    "core: jump and call": "call0 callx0 j jx",
    "core: conditional branch": "ball bany bbc bbci bbs bbsi beq beqi beqz bge bgei bgeu bgeui bgez blt blti bltu "
                                "bltui bltz bnall bne bnei bnez bnone",
    "core: move": "movi moveqz movgez movltz movnez",
    "core: arithmetic": "add addi addmi addx2 addx4 addx8 sub subx2 subx4 subx8 neg abs",
    "core: bitwise logical": "and or xor",
    "core: shift": "extui srli srai slli src sll srl sra ssl ssr ssai ssa8b ssa8l",
    "core: processor control": "rsync esync isync dsync ill " + " ".join("%s.%s" % (k, s) for s in _SRS
                                                                       for k in ("rsr", "wsr", "xsr")),
    "code density option": "add.n addi.n beqz.n bnez.n ill.n l32i.n mov.n movi.n nop.n s32i.n retw.n",
    "loop option": "loop loopgtz loopnez",
    "16-bit integer multiply option": "mul16s mul16u",
    "32-bit integer multiply option (MULL; not the Mul32High sub-option)": "mull",
    "miscellaneous operations option: MINMAX": "min max minu maxu",
    "miscellaneous operations option: NSA": "nsa nsau",
    "windowed register option": "entry retw call4 call8 call12 callx4 callx8 callx12 movsp rotw l32e s32e l32e/s32e "
                                "rfwo rfwu",
    "exception and interrupt options": "rfe rfi excw rsil waiti",
}
ISA_ALL = {mn for mns in ISA.values() for mn in mns.split()}
# The 100 mnemonics the stock image or the chip's ROM is seen to use (counted over the image's 37,601 instructions
# and the 19,019 ROM instructions reached from the 450 ROM functions the image calls). A C function may use only
# these: ISA above says what the core should have, USED what the vendor's own code runs on it.
USED = frozenset((
    "abs add add.n addi addi.n addmi addx2 addx4 addx8 and bany bbc bbci bbs bbsi beq beqi beqz beqz.n bge bgei bgeu "
    "bgeui bgez blt blti bltu bltui bltz bnall bne bnei bnez bnez.n bnone call0 call8 callx8 entry extui j jx l16si "
    "l16ui l32i l32i.n l32r l8ui loop loopgtz loopnez max maxu memw min minu mov.n moveqz movgez movi movi.n movltz "
    "movnez mul16s mul16u mull neg nop.n nsau or retw retw.n rsil rsr.epc1 rsr.epc2 rsr.epc3 rsr.epc4 rsr.intenable "
    "rsr.interrupt s16i s32i s32i.n s8i sll slli sra srai src srl srli ssa8l ssai ssl ssr sub subx2 subx8 waiti "
    "wsr.intenable xor").split())
ALLOWED = ISA_ALL & USED
# refused, with the reason
REFUSED = {"quou quos remu rems": "32-bit integer divide option (DIV32) not present",
           "mulsh muluh": "Mul32High sub-option not present",
           "sext": "SEXT (miscellaneous operations) not present", "clamps": "CLAMPS not present",
           "s32c1i": "conditional store option not present", "l32ai s32ri": "release-sync not established",
           "break break.n": "debug option instructions not established (no use)",
           "nop": "the 3-byte NOP is not established for this core (only NOP.N is used)",
           "ret ret.n": "CALL0-ABI return: a windowed C function must return with RETW"}
# the stack check: a replaced function's ENTRY frame against its stock function's ENTRY frame (both decoded from the
# images); any growth is a WARNING line, growth above STACK_GROWTH_LIMIT bytes refuses the build unless the function is
# named in STACK_WAIVERS with the reason it may grow; STACK_ABS_LIMIT holds for every C function whose stock frame is
# within it
STACK_ABS_LIMIT = 256
STACK_GROWTH_LIMIT = 32
STACK_WAIVERS = {}            # {"function": "the reason its frame may grow more than STACK_GROWTH_LIMIT"}

TC = {"root": None, "esp32": None, "ar6002": None}


class BuildError(Exception):
    pass


# ---------------------------------------------------------------- the toolchain
def tool(name):
    return os.path.join(TC["root"], "bin", "xtensa-esp-elf-" + name + (".exe" if os.name == "nt" else ""))


def run(cmd, config=None, what=None):
    """runs a tool with the processor configuration library `config` (default: the toolchain's esp32 library)"""
    env = dict(os.environ, XTENSA_GNU_CONFIG=config or TC["esp32"])
    r = subprocess.run(cmd, capture_output=True, text=True, env=env)
    if r.returncode != 0:
        raise BuildError("%s failed (exit %d):\n%s%s" % (what or os.path.basename(cmd[0]), r.returncode, r.stdout,
                                                          r.stderr))
    return r.stdout


def set_toolchain(root):
    if not root:
        raise BuildError("name the toolchain folder with --toolchain or the environment variable XTENSA_TOOLCHAIN")
    TC["root"] = os.path.abspath(root)
    TC["esp32"] = os.path.join(TC["root"], "lib", "xtensa_esp32.so").replace("\\", "/")
    need = [tool(n) for n in ("gcc", "as", "ld", "objcopy", "objdump", "nm", "readelf")] + [TC["esp32"]]
    missing = [p for p in need if not os.path.isfile(p)]
    if missing:
        raise BuildError("%s is not an xtensa-esp-elf toolchain folder; missing: %s" % (TC["root"], ", ".join(missing)))
    gv = run([tool("gcc"), "--version"]).splitlines()[0].strip()
    av = run([tool("as"), "--version"]).splitlines()[0].strip()
    print("toolchain: %s" % gv)
    print("toolchain: %s" % av)
    if gv.split()[-1] != GCC_VERSION or not av.split()[-1].startswith(BINUTILS_VERSION):
        print("WARNING: the recorded checksums were made with gcc %s and binutils %s; another version is expected to "
              "build a different image" % (GCC_VERSION, BINUTILS_VERSION))


# ---------------------------------------------------------------- assembling and linking the image
def link_image(src, out, objs=()):
    """assembles src/athwlan.S, links it (with objs) by src/athwlan.ld, extracts out/athwlan.bin"""
    os.makedirs(out, exist_ok=True)
    o = os.path.join(out, "athwlan.o")
    elf = os.path.join(out, "athwlan.elf")
    binf = os.path.join(out, "athwlan.bin")
    for p in (o, elf, binf):
        if os.path.exists(p):
            os.remove(p)
    # --no-transform keeps every instruction as written (no narrowing, no relaxation, no literal pools)
    run([tool("as")] + AS_FLAGS + ["-I", src, "-o", o, os.path.join(src, "athwlan.S")])
    run([tool("ld"), "--no-relax", "-L", src, "-T", os.path.join(src, "athwlan.ld"),
         "-Map", os.path.join(out, "athwlan.map"), "-o", elf, o] + list(objs))
    run([tool("objcopy"), "-O", "binary", "-j", ".fwdata", "-j", ".fwtext", elf, binf])
    # every literal label must be a word inside the window an L32R can reach
    bad = []
    for ln in run([tool("nm"), elf]).splitlines():
        f = ln.split()
        if len(f) == 3 and f[2].startswith("lit_"):
            a = int(f[0], 16)
            if a % 4 or not LITPAGE <= a < LITBASE:
                bad.append(ln)
    if bad:
        raise BuildError("literal labels outside the L32R window or unaligned:\n" + "\n".join(bad[:20]))
    return binf


# ---------------------------------------------------------------- checksums
def expected():
    out = {}
    with open(os.path.join(KIT, "expected_checksums.txt"), encoding="utf-8") as f:
        for ln in f:
            w = ln.split()
            if len(w) == 4 and not ln.startswith("#"):
                out[w[0]] = (int(w[1]), w[2], w[3])
    return out


def digest(path):
    d = open(path, "rb").read()
    return len(d), hashlib.md5(d).hexdigest(), hashlib.sha256(d).hexdigest()


def verdict(name, path):
    got = digest(path)
    print("IMAGE: %s" % path)
    print("  size   %d bytes" % got[0])
    print("  md5    %s" % got[1])
    print("  sha256 %s" % got[2])
    exp = expected().get(name)
    if got == exp:
        print("IDENTICAL: the image equals the %s image recorded in expected_checksums.txt" % name)
        return 0
    print("DIFFERENT: expected_checksums.txt records %d bytes, md5 %s, sha256 %s for the %s image" % (exp + (name,)))
    return 2


# ---------------------------------------------------------------- the C files
def parse_c(path):
    """the functions a C file replaces: one comment line each, '@replaces <name> 0x<stock address>'"""
    txt = open(path, encoding="utf-8").read()
    reps = []
    for m in re.finditer(r"@replaces\s+([A-Za-z_]\w*)\s+0x([0-9a-fA-F]+)", txt):
        reps.append((m.group(1), int(m.group(2), 16)))
    if not reps:
        raise BuildError("%s names no function it replaces (a line '@replaces <name> 0x<stock address>')" % path)
    out = []
    for name, addr in reps:
        if not re.search(r"^([A-Za-z_][\w \t\*]*?)\b%s\s*\([^;{]*\)\s*\{" % re.escape(name), txt, re.M):
            raise BuildError("%s: no definition of %s found" % (path, name))
        out.append({"name": name, "addr": addr, "file": path})
    return out


def replaced_names(cdir):
    names = set()
    for f in glob.glob(os.path.join(cdir, "*.c")):
        for m in re.finditer(r"@replaces\s+([A-Za-z_]\w*)\s+0x", open(f, encoding="utf-8").read()):
            names.add(m.group(1))
    return names


# ---------------------------------------------------------------- the copy of the assembly source
def copy_tree(src, dst):
    if os.path.exists(dst):
        shutil.rmtree(dst)
    for sub in ("", "data", "text"):
        os.makedirs(os.path.join(dst, sub), exist_ok=True)
        for fn in os.listdir(os.path.join(src, sub)):
            p = os.path.join(src, sub, fn)
            if os.path.isfile(p) and fn.endswith((".S", ".inc", ".ld")):
                shutil.copy2(p, os.path.join(dst, sub, fn))


def read(p):
    return open(p, encoding="utf-8").read().split("\n")


def write(p, lines):
    t = "\n".join(lines)
    open(p, "w", encoding="utf-8", newline="\n").write(t if t.endswith("\n") else t + "\n")


def remove_functions(dst, funcs):
    """removes each replaced function's block from the copy; returns {name: text file}"""
    where = {}
    tdir = os.path.join(dst, "text")
    want = {f["addr"]: f for f in funcs}
    for fn in sorted(os.listdir(tdir)):
        p = os.path.join(tdir, fn)
        lines = read(p)
        changed = False
        i = 0
        while i < len(lines):
            m = re.match(r'^    \.section \.text\.o([0-9a-f]+), "ax", @progbits$', lines[i])
            if m and int(m.group(1), 16) in want:
                f = want[int(m.group(1), 16)]
                j = i
                name = None
                while j < len(lines):
                    mm = re.match(r"^    \.type (\w+), @function$", lines[j])
                    if mm:
                        name = mm.group(1)
                    if name and lines[j].startswith("    .size %s, . - %s" % (name, name)):
                        break
                    j += 1
                if name is None or j >= len(lines):
                    raise BuildError("%s: the block of .text.o%06x is not in the expected form" % (fn, f["addr"]))
                if name != f["name"]:
                    raise BuildError("%s defines %s for the stock function at 0x%06x, but the assembly names it %s "
                                     "(text/%s): rename the C function (and its @replaces line) to %s"
                                     % (os.path.basename(f["file"]), f["name"], f["addr"], name, fn, name))
                k = i
                while k > 0 and not lines[k - 1].startswith("# ---- "):
                    k -= 1
                start = k - 1 if k > 0 and lines[k - 1].startswith("# ---- ") else i
                lines[start:j + 1] = ["# ---- %s (0x%06x) is replaced by C: %s (the build removed the assembly in this copy)"
                                      % (name, f["addr"], os.path.basename(f["file"]))]
                where[name] = fn
                changed = True
                i = start + 1
                continue
            i += 1
        if changed:
            write(p, lines)
    missing = [f for f in funcs if f["name"] not in where]
    if missing:
        raise BuildError("no assembly block for: " + ", ".join("%s at 0x%06x" % (f["name"], f["addr"]) for f in missing))
    return where


def fix_jump_tables(dst, funcs):
    """the jump table of a removed function refers to its labels; keep its words as the stock numbers"""
    addr = {f["name"]: f["addr"] for f in funcs}
    n = 0
    ddir = os.path.join(dst, "data")
    for fn in sorted(os.listdir(ddir)):
        p = os.path.join(ddir, fn)
        lines = read(p)
        changed = False
        for i, ln in enumerate(lines):
            m = re.match(r"^(\s+)\.word \.Lb_([0-9a-f]+) - (\w+)(.*)$", ln)
            if m and m.group(3) in addr:
                v = (int(m.group(2), 16) - addr[m.group(3)]) & MASK
                lines[i] = "%s.word 0x%08x    # dead: %s is replaced by C (was .Lb_%s - %s)%s" % (
                    m.group(1), v, m.group(3), m.group(2), m.group(3), m.group(4))
                changed = True
                n += 1
        if changed:
            write(p, lines)
    return n


def strip_comment(ln):
    """an assembly line without its '#' comment (a '#' inside a string literal is kept)"""
    q = False
    for i, ch in enumerate(ln):
        if ch == '"' and (i == 0 or ln[i - 1] != "\\"):
            q = not q
        elif ch == "#" and not q:
            return ln[:i]
    return ln


def free_literals(dst, cfiles, addr_of):
    """the stock literals nothing left reads. Run after remove_functions: counts every reference to a lit_ label in
    the copy (text, data, top file, include, linker scripts; in the .S files '#' comments are not counted) and every
    lit_ name anywhere in the C files being built (comments counted: conservative). A literal with no reference is
    dead: its label line becomes a comment and its word 0, at the same address (a reference the count missed then
    fails to assemble or link). Returns ({data-view address: (label, stock expression)}, number of stock literals)."""
    p = os.path.join(dst, "data", POOL_FILE)
    lines = read(p)
    pool = []
    for i, ln in enumerate(lines):
        m = re.match(r"^(lit_[0-9a-f]+):\s*$", ln)
        if m:
            mw = re.match(r"^    \.word (.*)$", lines[i + 1] if i + 1 < len(lines) else "")
            if not mw:
                raise BuildError("data/%s: %s is not followed by one .word line" % (POOL_FILE, m.group(1)))
            pool.append((m.group(1), i, i + 1, strip_comment(mw.group(1)).strip()))
        elif ln.strip() and not ln.startswith("#") and not ln.startswith("    .word "):
            raise BuildError("data/%s holds a line that is neither a literal nor a comment: %r" % (POOL_FILE, ln[:80]))
    refs = {}
    for sub in ("", "data", "text"):
        d = os.path.join(dst, sub)
        for fn in sorted(os.listdir(d)):
            q = os.path.join(d, fn)
            if not (os.path.isfile(q) and fn.endswith((".S", ".inc", ".ld"))):
                continue
            for ln in read(q):
                code = ln if fn.endswith(".ld") else strip_comment(ln)
                for m in LITREF.finditer(code):
                    if re.match(r"^\s*%s:\s*$" % m.group(0), code):
                        continue                      # the definition
                    refs[m.group(0)] = refs.get(m.group(0), 0) + 1
    for f in cfiles:
        for lab in LITREF.findall(open(f, encoding="utf-8").read()):
            refs[lab] = refs.get(lab, 0) + 1
    free = {}
    for lab, li, wi, expr in pool:
        if lab not in addr_of:
            raise BuildError("the stock build has no address for %s" % lab)
        a = addr_of[lab]
        if not (POOL[0] <= a < POOL[1]) or a % 4:
            raise BuildError("%s lies at 0x%06x, outside the stock literal pool or unaligned" % (lab, a))
        if not refs.get(lab):
            lines[li] = "# free: %s (stock %s) is read by nothing left; its word is C literal space" % (lab, expr)
            lines[wi] = "    .word 0"
            free[a] = (lab, expr)
    write(p, lines)
    return free, len(pool)


def data_labels(dst):
    labs = []
    ddir = os.path.join(dst, "data")
    for fn in sorted(os.listdir(ddir)):
        for ln in read(os.path.join(ddir, fn)):
            m = re.match(r"^([A-Za-z_]\w*):", ln)
            if m:
                labs.append(m.group(1))
    return labs


def split_data(dst):
    """athwlan.S of the copy: the hole leaves .fwdata, the data after it goes to .fwdata_hi; data labels global"""
    hole = read(os.path.join(dst, "data", HOLE_FILE))
    body = [x for x in hole if x.strip() and not x.startswith("#")]
    if body != [HOLE_LINE]:
        raise BuildError("data/%s is no longer only '%s' (it holds %r): the C area 0x5041f4..0x505000 must be "
                         "re-decided before C is linked" % (HOLE_FILE, HOLE_LINE.strip(), body[:3]))
    p = os.path.join(dst, "athwlan.S")
    lines = read(p)
    inc = '    .include "data/%s"' % HOLE_FILE
    if lines.count(inc) != 1:
        raise BuildError("athwlan.S: the line %r is not there exactly once" % inc)
    i = lines.index(inc)
    lines[i:i + 1] = ["    .section .fwdata_hole, \"aw\", @progbits    # C build: zeros 0x5041f4..0x505000, discarded",
                      inc,
                      "    .section .fwdata_hi, \"aw\", @progbits      # C build: the data from 0x505000 on"]
    lines.append("# C build: every data label global, so C code can name it")
    for lab in data_labels(dst):
        lines.append("    .global %s" % lab)
    write(p, lines)


def patch_ld(dst):
    p = os.path.join(dst, "athwlan.ld")
    t = open(p, encoding="utf-8").read()
    m = re.search(r"\n  \.fwdata FWDATA_BASE : \{.*?\n  \}\n  ASSERT\(ADDR\(\.fwdata\) == FWDATA_BASE[^\n]*\n"
                  r"  ASSERT\(ADDR\(\.fwdata\) \+ SIZEOF\(\.fwdata\) <= FWTEXT_BASE - CODE_ALIAS[^\n]*\n", t, re.S)
    if not m:
        raise BuildError("athwlan.ld: the .fwdata block is not in the form patch_ld() replaces")
    new = """
  /* C build: .fwdata ends where the unused zeros began (the stock literals no assembly reads any more
     are zero words in it, at their stock addresses); the C constants start the C area
     0x5041f4..0x505000; the rest of the data keeps its address in .fwdata_hi */
  .fwdata FWDATA_BASE : {
    KEEP(*(.fwdata))         /* must stay first: the L32R macro counts from its start */
  }
  ASSERT(ADDR(.fwdata) == FWDATA_BASE, ".fwdata moved")
  ASSERT(ADDR(.fwdata) + SIZEOF(.fwdata) == C_AREA_BASE, "C build: the data before 0x5041f4 changed size")
  /* the C constants from the start of the C area; the section spans the whole area (the last word is a
     LONG(0), so that the section has contents), so that the literal words the build places after the
     constants lie inside it */
  .crodata C_AREA_BASE : {
    __c_rodata_start = .;
    *(.rodata .rodata.*)
    __c_rodata_end = .;
    . = C_AREA_END - C_AREA_BASE - 4;
    LONG(0)
  } =0
  ASSERT(ADDR(.crodata) == C_AREA_BASE, ".crodata moved")
  ASSERT(ADDR(.crodata) + SIZEOF(.crodata) == C_AREA_END, "C constants exceed the C area 0x5041f4..0x505000")
  /* the literal pools of the C objects, linked at a code-view address where nothing of the image lies, only
     so that the linker resolves their PC-relative L32R and the values; not part of the image: the build
     places each literal word in a freed stock literal word or the C area and re-encodes every L32R */
  .clit CLIT_LINK : {
    __c_lit_start = .;
    *(EXCLUDE_FILE(*athwlan.o) .literal EXCLUDE_FILE(*athwlan.o) .literal.*)
    __c_lit_end = .;
  }
  ASSERT(__c_lit_end <= FWTEXT_BASE, "the link-time C literal pools reach the code start")
  .fwdata_hi C_AREA_END : {
    KEEP(*(.fwdata_hi))
  }
  ASSERT(ADDR(.fwdata_hi) == C_AREA_END, ".fwdata_hi moved")
  ASSERT(ADDR(.fwdata_hi) + SIZEOF(.fwdata_hi) <= FWTEXT_BASE - CODE_ALIAS, "data runs into the code start 0x515000")
"""
    t = t[:m.start()] + new + t[m.end():]
    k = "PATCH_BLOCK = 0x52d8bc;"
    if t.count(k) != 1 or t.count("*athwlan.o(.text .data .bss)") != 1:
        raise BuildError("athwlan.ld: PATCH_BLOCK or the /DISCARD/ line changed; update patch_ld()")
    t = t.replace(k, k + "\nC_AREA_BASE = 0x5041f4;   /* C build: zeros nothing points at */"
                         "\nC_AREA_END  = 0x505000;"
                         "\nCLIT_LINK   = 0x%x;   /* C build: where .clit is linked (link only, not in the image) */"
                  % CLIT_LINK, 1)
    t = t.replace("*athwlan.o(.text .data .bss)", "*athwlan.o(.text .data .bss .fwdata_hole)", 1)
    t += "\n/* C build: gcc's division helpers are the ROM's (the AR6002 has no divide instruction) */\n"
    t += "".join("PROVIDE(%s = %s);\n" % kv for kv in sorted(DIV_HELPERS.items()))
    open(p, "w", encoding="utf-8", newline="\n").write(t)


# ---------------------------------------------------------------- the generated header
def align_of(a):
    """the alignment an address guarantees (C code may load a word from a label only if it is word aligned)"""
    return 8 if a % 8 == 0 else 4 if a % 4 == 0 else 2 if a % 2 == 0 else 1


def write_header(dst, inc_dir, cdir, exclude, addr_of):
    """inc_dir/fw_syms.h: every function and data label of the copy that fw_protos.h does not type"""
    os.makedirs(inc_dir, exist_ok=True)
    protos = set()
    pp = os.path.join(cdir, "fw_protos.h")
    if os.path.exists(pp):
        txt = re.sub(r"/\*.*?\*/|//[^\n]*", "", open(pp, encoding="utf-8").read(), flags=re.S)
        protos = set(re.findall(r"\b([A-Za-z_]\w*)\s*\(", txt)) | set(re.findall(r"\b([A-Za-z_]\w*)\s*\[", txt))
    fns, labels = [], data_labels(dst)
    for fn in sorted(os.listdir(os.path.join(dst, "text"))):
        for ln in read(os.path.join(dst, "text", fn)):
            m = re.match(r"^    \.type (\w+), @function$", ln)
            if m:
                fns.append(m.group(1))
    romf, romd = [], []
    for ln in read(os.path.join(dst, "rom_symbols.ld")):
        m = re.match(r"^([A-Za-z_]\w*) = 0x([0-9a-f]+);", ln)
        if m:
            v = int(m.group(2), 16)
            (romf if 0x8E0000 <= v < 0x8F4000 else romd).append((m.group(1), v))
    skip = set(exclude) | protos
    out = ["/* fw_syms.h - every function, ROM function and data label of the firmware by name, for C code (written by "
           "tools/build_firmware.py from the assembly source at every build; do not edit) */",
           "#ifndef FW_SYMS_H", "#define FW_SYMS_H", "",
           "/* Functions are declared without a prototype (int name(); compiled with -std=gnu17), so any",
           "   arguments can be passed; a function typed in fw_protos.h is not repeated here. */", "",
           "/* image functions kept as assembly (%d) */" % len(fns)]
    out += ["int %s();" % n for n in fns if n not in skip]
    out += ["", "/* ROM functions (%d; absolute, code view 0x8e....) */" % len(romf)]
    out += ["int %s();    /* 0x%06x */" % (n, v) for n, v in romf if n not in skip]
    out += ["", "/* data labels of the image (%d; made global in the C build): the address, untyped, with the" % len(labels),
            "   alignment of its address in the stock layout (so gcc loads words from word-aligned labels) */"]
    out += ["extern unsigned char %s[] __attribute__((aligned(%d)));    /* 0x%06x */"
            % (n, align_of(addr_of[n]), addr_of[n]) if n in addr_of else "extern unsigned char %s[];" % n
            for n in labels if n not in skip]
    out += ["", "/* low RAM and other absolute data (%d; rom_symbols.ld) */" % len(romd)]
    out += ["extern unsigned char %s[] __attribute__((aligned(%d)));    /* 0x%06x */" % (n, align_of(v), v)
            for n, v in romd if n not in skip]
    out += ["", "#endif", ""]
    write(os.path.join(inc_dir, "fw_syms.h"), out)


# ---------------------------------------------------------------- compiling
def compile_c(cfile, objdir, inc_dir, cdir, funcs):
    base = os.path.splitext(os.path.basename(cfile))[0]
    s = os.path.join(objdir, base + ".s")
    o = os.path.join(objdir, base + ".o")
    # C to assembly with the AR6002 configuration, so that gcc itself stays inside the AR6002's instructions
    run([tool("gcc"), "-mdynconfig=" + TC["ar6002"]] + CFLAGS + ["-I", cdir, "-I", inc_dir, "-S", cfile, "-o", s],
        TC["ar6002"], "gcc " + os.path.basename(cfile))
    # assembly to object with the esp32 library (the instruction tables are the same). --no-target-align: the
    # assembler would otherwise pad branch targets after unconditional jumps with fill bytes (data inside the
    # function, which the linear decode after the link cannot step over)
    run([tool("gcc"), "-mdynconfig=" + TC["esp32"], "-Wa,--no-target-align", "-c", s, "-o", o], TC["esp32"],
        "as " + os.path.basename(cfile))
    sec = run([tool("readelf"), "-S", "-W", o])
    bad = []
    for ln in sec.splitlines():
        m = re.match(r"^\s*\[\s*\d+\]\s+(\S+)\s+\S+\s+[0-9a-f]+\s+[0-9a-f]+\s+([0-9a-f]+)\s+\S+\s+(\S*)", ln)
        if not m:
            continue
        name, size, flags = m.group(1), int(m.group(2), 16), m.group(3)
        if "A" not in flags or size == 0:
            continue
        if name.startswith((".text.", ".literal.", ".rodata")) or name in (".literal",):
            continue
        bad.append("%s (%d bytes)" % (name, size))
    syms = run([tool("nm"), o])
    for ln in syms.splitlines():
        f = ln.split()
        if len(f) == 3 and f[1] in "CBbDd":
            bad.append("data symbol %s (%s)" % (f[2], f[1]))
    if bad:
        raise BuildError("%s: a C function of the image keeps no writable data of its own (use the stock data by "
                         "name); the object has: %s" % (os.path.basename(cfile), ", ".join(bad)))
    defined = {f[2]: f[1] for f in (x.split() for x in syms.splitlines()) if len(f) == 3}
    renames = []
    for f in funcs:
        if defined.get(f["name"]) != "T":
            raise BuildError("%s: %s is not defined as a global function" % (cfile, f["name"]))
        # the section takes the name of the stock function's section, so athwlan.ld places it there
        renames += ["--rename-section", ".text.%s=.text.o%06x" % (f["name"], f["addr"])]
    run([tool("objcopy")] + renames + [o])
    helpers = sorted(n for n, t in defined.items() if t in "Tt" and n not in {f["name"] for f in funcs})
    relo = run([tool("readelf"), "-r", "-W", o])
    return o, helpers, relo


def l32r_relocs(relo_text):
    """the number of L32R relocations (R_XTENSA_SLOT0_OP into a .literal section) of an object's code"""
    n = 0
    sec = None
    for ln in relo_text.splitlines():
        m = re.match(r"^Relocation section '\.rela(\.text\.\S+)'", ln)
        if m:
            sec = m.group(1)
            continue
        if ln.startswith("Relocation section"):
            sec = None
            continue
        if sec and "R_XTENSA_SLOT0_OP" in ln and ".literal" in ln:
            n += 1
    return n


# ---------------------------------------------------------------- after the link
class ElfPatch:
    """file offsets of the .fwtext, .fwdata and .crodata contents in the ELF, to patch them as the image"""

    def __init__(self, path):
        self.path = path
        d = open(path, "rb").read()
        shoff, = struct.unpack_from("<I", d, 0x20)
        shentsize, shnum, shstrndx = struct.unpack_from("<HHH", d, 0x2E)
        secs = []
        for i in range(shnum):
            secs.append(struct.unpack_from("<IIIIIIIIII", d, shoff + i * shentsize))
        stro = secs[shstrndx][4]
        self.secs = {}
        for s in secs:
            nm = d[stro + s[0]:d.index(b"\0", stro + s[0])].decode()
            self.secs[nm] = (s[3], s[4], s[5], s[1])     # addr, offset, size, type

    def read(self, name):
        """the contents of a section (b'' if it is absent or has none)"""
        if name not in self.secs or self.secs[name][3] != 1:          # SHT_PROGBITS
            return b""
        addr, off, size, _ = self.secs[name]
        with open(self.path, "rb") as f:
            f.seek(off)
            return f.read(size)

    def patch(self, vma, data):
        for nm, (addr, off, size, typ) in self.secs.items():
            if addr <= vma and vma + len(data) <= addr + size and nm in (".fwtext", ".fwdata", ".crodata") \
                    and typ == 1:
                with open(self.path, "r+b") as f:
                    f.seek(off + vma - addr)
                    f.write(data)
                return True
        return False


def place_literals(sites, clit, lit_lo, img, syms, free, ro_hi):
    """one word for every distinct C literal value: a live stock literal word that holds it, else the next free
    word, the freed stock words first (ascending), then the C area after the constants. sites: (name, pc,
    link-time target) of every C L32R, in function order. Returns ({value: (address, kind, label)}, {target: value},
    counts, error)"""
    def u32(a):
        o = a - BASE
        return img[o] | img[o + 1] << 8 | img[o + 2] << 16 | img[o + 3] << 24
    word = {}
    order = []
    for _, _, t in sites:
        if t not in word:
            o = t - lit_lo
            word[t] = int.from_bytes(clit[o:o + 4], "little")
            order.append(t)
    live = {}                                 # value -> (address, label) of the lowest live stock literal holding it
    for lab, a in sorted(syms.items(), key=lambda kv: kv[1]):
        if lab.startswith("lit_") and POOL[0] <= a < POOL[1] and a not in free:
            live.setdefault(u32(a), (a, lab))
    c_lo = (ro_hi + 3) & ~3
    slots = sorted(free) + list(range(c_lo, C_AREA[1], 4))
    place = {}
    k = 0
    err = None
    for t in order:
        v = word[t]
        if v in place:
            continue
        if v in live:
            place[v] = (live[v][0], "stock", live[v][1])
            continue
        if k >= len(slots):
            err = ("the C literals need more words than the free literal space holds (%d freed stock words, %d words "
                   "of the C area after the constants): %d distinct values so far, more to place"
                   % (len(free), (C_AREA[1] - c_lo) // 4, len(place) + 1))
            break
        a = slots[k]
        k += 1
        place[v] = (a, "freed" if a in free else "C area", free[a][0] if a in free else "")
    st = {"words": len(order), "values": len(set(word.values())), "clit_bytes": len(clit),
          "stock": sum(1 for p in place.values() if p[1] == "stock"),
          "freed": sum(1 for p in place.values() if p[1] == "freed"),
          "carea": sum(1 for p in place.values() if p[1] == "C area"),
          "c_lo": c_lo, "free_words": len(free), "slots": len(slots)}
    return place, word, st, err


def postlink(out, cfuncs, objs_relocs, free):
    """extracts the image, checks every C function (instructions, ENTRY, frame), gives every C literal its word and
    re-encodes every C L32R from PC-relative (as the linker wrote it) to literal-base-relative (as the chip reads it)"""
    elf = os.path.join(out, "athwlan.elf")
    binf = os.path.join(out, "athwlan.bin")
    run([tool("objcopy"), "-O", "binary", "-j", ".fwdata", "-j", ".crodata", "-j", ".fwdata_hi",
         "-j", ".fwtext", elf, binf])
    img = bytearray(open(binf, "rb").read())
    syms, sizes = {}, {}
    for ln in run([tool("nm"), "-S", elf]).splitlines():
        f = ln.split()
        if len(f) == 4:
            syms[f[3]], sizes[f[3]] = int(f[0], 16), int(f[1], 16)
        elif len(f) == 3:
            syms[f[2]] = int(f[0], 16)
    lit_lo, lit_hi = syms.get("__c_lit_start", CLIT_LINK), syms.get("__c_lit_end", CLIT_LINK)
    ro_lo, ro_hi = syms.get("__c_rodata_start", C_AREA[0]), syms.get("__c_rodata_end", C_AREA[0])
    elfp = ElfPatch(elf)
    clit = elfp.read(".clit")
    if len(clit) != lit_hi - lit_lo:
        raise BuildError(".clit holds %d bytes in the ELF, its symbols say %d" % (len(clit), lit_hi - lit_lo))

    def fetch(pc, n):
        o = pc - ALIAS - BASE
        return bytes(img[o:o + n]) + b"\0" * max(0, n - len(img[o:o + n]))
    n_l32r = 0
    n_insn = 0
    max_frame = 0
    frames = {}
    bad = []
    used = {}
    sites = []
    # pass 1: decode every C function, check it, collect its L32R (as the linker encoded them: PC-relative)
    for name in cfuncs:
        a, sz = syms[name], sizes[name]
        pc = a
        first = True
        starts = set()
        while pc < a + sz:
            i = E.decode(fetch, pc)
            starts.add(pc)
            n_insn += 1
            used[i.mn] = used.get(i.mn, 0) + 1
            if first:
                if i.mn != "entry":
                    bad.append("%s does not start with ENTRY (%s)" % (name, i.text()))
                else:
                    w = i.raw[0] | i.raw[1] << 8 | i.raw[2] << 16
                    fr = ((w >> 12) & 0xfff) << 3
                    frames[name] = fr
                    if fr > max_frame:
                        max_frame = fr
            elif i.defs & 2:
                # the frame is measured from ENTRY: a C function that moves a1 afterwards has a frame ENTRY does not show
                bad.append("%s+0x%x: %s writes a1 after ENTRY (the frame is not the ENTRY frame)" % (name, pc - a,
                                                                                                  i.text()))
            first = False
            if i.mn not in ALLOWED:
                why = [r for k, r in REFUSED.items() if i.mn in k.split()]
                if not why and i.mn in ISA_ALL:
                    why = ["in the core's instruction set, but neither the stock image nor the ROM uses it"]
                bad.append("%s+0x%x: %s is not in the AR6002 instruction set (%s)"
                           % (name, pc - a, i.text(), why[0] if why else "neither the core instruction set nor an "
                              "option this core has"))
            if i.mn == "l32r":
                w = i.raw[0] | i.raw[1] << 8 | i.raw[2] << 16
                imm = w >> 8
                tgt = ((pc + 3) & ~3) + ((imm - 0x10000) << 2)        # as the linker encoded it (PC-relative)
                if not (lit_lo <= tgt < lit_hi) or (tgt - lit_lo) % 4:
                    bad.append("%s+0x%x: L32R reads 0x%x, which is not a C literal word (0x%x..0x%x)"
                               % (name, pc - a, tgt, lit_lo, lit_hi))
                else:
                    sites.append((name, pc, tgt))
            pc += i.n
        if pc != a + sz:
            bad.append("%s: the instructions run past the end of the function (0x%x, size %d)" % (name, pc, sz))
        # every instruction the control flow reaches must start where the linear decode found one
        reach, _ = E.cfg(fetch, a)
        off = sorted(p for p in reach if a <= p < a + sz and p not in starts)
        if off:
            bad.append("%s: control flow reaches 0x%x, which the linear decode does not (bytes inside the function "
                       "that are not instructions)" % (name, off[0]))
    # the literal words: deduplicated, placed, written into the image and the ELF
    place, word, lst, err = place_literals(sites, clit, lit_lo, img, syms, free, ro_hi)
    if err:
        bad.append(err)
    users = {}
    for v, (a, kind, lab) in place.items():
        if kind != "stock":
            img[a - BASE:a - BASE + 4] = struct.pack("<I", v)
            if not elfp.patch(a, struct.pack("<I", v)):
                bad.append("literal word 0x%06x lies in no patchable ELF section" % a)
    # pass 2: re-encode every C L32R to its literal's word: field = (word address - LITPAGE) / 4
    if not err:
        for name, pc, t in sites:
            a, kind, lab = place[word[t]]
            new = (a - LITPAGE) >> 2
            if (a - LITPAGE) % 4 or not 0 <= new < 0x10000:
                bad.append("%s+0x%x: literal 0x%x outside the L32R window" % (name, pc - syms[name], a))
                continue
            o = pc - ALIAS - BASE
            img[o + 1] = new & 0xFF
            img[o + 2] = new >> 8
            elfp.patch(pc, bytes(img[o:o + 3]))
            n_l32r += 1
            users.setdefault(a, []).append("%s+0x%x" % (name, pc - syms[name]))
        # read back: every re-encoded L32R reads the value the linker resolved for it
        for name, pc, t in sites:
            o = pc - ALIAS - BASE
            la = LITPAGE + ((img[o + 1] | img[o + 2] << 8) << 2)
            got = int.from_bytes(img[la - BASE:la - BASE + 4], "little")
            if got != word[t]:
                bad.append("%s+0x%x: the re-encoded L32R reads 0x%08x at 0x%06x, the linker resolved 0x%08x"
                           % (name, pc - syms[name], got, la, word[t]))
    listing = []
    for name in cfuncs:
        a, sz = syms[name], sizes[name]
        pc = a
        while pc < a + sz:
            i = E.decode(fetch, pc)
            listing.append("%06x %-8s %s" % (pc, fetch(pc, i.n).hex(), i.text()))
            pc += i.n
        listing.append("")
    n_rel = sum(objs_relocs)
    if n_rel != n_l32r and not bad:
        bad.append("%d L32R re-encoded but the objects carry %d L32R relocations" % (n_l32r, n_rel))
    open(binf, "wb").write(bytes(img))
    rows = ["# literal_map.tsv - every C literal word of this build: where it lies, how it was placed (stock: a live "
            "stock literal word that holds the same value; freed: a stock literal word no remaining assembly reads; "
            "C area: after the C constants), its value, the stock label of the word, the L32R that read it "
            "(function+offset)",
            "address\tkind\tvalue\tstock_label\tl32r"]
    for v, (a, kind, lab) in sorted(place.items(), key=lambda kv: kv[1][0]):
        rows.append("0x%06x\t%s\t0x%08x\t%s\t%s" % (a, kind, v, lab, " ".join(users.get(a, []))))
    write(os.path.join(out, "literal_map.tsv"), rows)
    lst["users"] = users
    open(os.path.join(out, "c_functions.lst"), "w", encoding="utf-8", newline="\n").write(
        "# c_functions.lst - the C functions as linked (L32R re-encoded; the operand shown is the literal's "
        "data-view address)\n" + "\n".join(listing) + "\n")
    # objdump cross-check of the mnemonics
    for name in cfuncs:
        a, sz = syms[name], sizes[name]
        txt = run([tool("objdump"), "-D", "-b", "binary", "-m", "xtensa", "--adjust-vma=0x%x" % (BASE + ALIAS),
                   "--start-address=0x%x" % a, "--stop-address=0x%x" % (a + sz), binf])
        for ln in txt.splitlines():
            m = re.match(r"^\s*([0-9a-f]+):\s+[0-9a-f]+\s+(\S+)", ln)
            if m and m.group(2) not in ALLOWED:
                bad.append("%s 0x%s: objdump reads %s" % (name, m.group(1), m.group(2)))
    return {"img": img, "syms": syms, "sizes": sizes, "l32r": n_l32r, "insn": n_insn, "max_frame": max_frame,
            "frames": frames, "bad": bad, "used": used, "lit": (lst["c_lo"], lst["c_lo"] + 4 * lst["carea"]),
            "ro": (ro_lo, ro_hi), "lits": lst, "place": place}


def stack_check(stock_bin, funcs, helpers, frames):
    """each replaced function's ENTRY frame (frames, from postlink) against the ENTRY frame of the stock function at
    its @replaces address, decoded from the stock image. Returns (WARNING lines, refusals, the STACK: summary line)"""
    img = open(stock_bin, "rb").read()

    def fetch(pc, n):
        o = pc - ALIAS - BASE
        return (img[o:o + n] + b"\0\0\0")[:n]
    warn, bad = [], []
    grow, shrink, same, waived, top = 0, 0, 0, 0, 0
    for f in funcs:
        name = f["name"]
        c = frames.get(name)
        if c is None:
            continue                # no ENTRY in the C function: postlink refused it already
        i = E.decode(fetch, f["addr"] + ALIAS)
        if i.mn != "entry":
            warn.append("WARNING STACK: %s: the stock function at 0x%06x does not start with ENTRY (%s): growth not "
                        "checked; C frame %d bytes" % (name, f["addr"] + ALIAS, i.text(), c))
            if c > STACK_ABS_LIMIT:
                bad.append("%s ENTRY frame %d bytes exceeds %d-byte limit" % (name, c, STACK_ABS_LIMIT))
            continue
        w = i.raw[0] | i.raw[1] << 8 | i.raw[2] << 16
        s = ((w >> 12) & 0xfff) << 3
        g = c - s
        # the absolute limit refuses a frame above it only when the stock function's own frame is within it; a
        # function whose stock frame is already larger (three in 2.1.2.62: 560, 576 and 304 bytes) is held to the
        # growth rule alone, and listed
        if c > STACK_ABS_LIMIT:
            if s > STACK_ABS_LIMIT:
                warn.append("WARNING STACK: %s frame %d bytes is above the %d-byte limit, as its stock frame is (%d)"
                            % (name, c, STACK_ABS_LIMIT, s))
            else:
                bad.append("%s ENTRY frame %d bytes exceeds %d-byte limit (stock frame %d)" % (name, c,
                                                                                              STACK_ABS_LIMIT, s))
        if g > 0:
            grow += 1
            top = max(top, g)
            over = g > STACK_GROWTH_LIMIT
            if over and name in STACK_WAIVERS:
                waived += 1
            warn.append("WARNING STACK: %s frame grows %+d bytes: stock %d, C %d%s" % (
                name, g, s, c, (" (above the %d-byte limit, waived: %s)" % (STACK_GROWTH_LIMIT, STACK_WAIVERS[name]))
                if over and name in STACK_WAIVERS else ""))
            if over and name not in STACK_WAIVERS:
                bad.append("%s ENTRY frame %d bytes is %d bytes above its stock frame %d (more than STACK_GROWTH_LIMIT "
                           "%d; the function is not in STACK_WAIVERS)" % (name, c, g, s, STACK_GROWTH_LIMIT))
        elif g < 0:
            shrink += 1
        else:
            same += 1
    for h in helpers:
        if h in frames and frames[h] > STACK_ABS_LIMIT:
            bad.append("%s ENTRY frame %d bytes exceeds %d-byte limit (a helper: no stock function)" % (
                h, frames[h], STACK_ABS_LIMIT))
        if h in frames:
            warn.append("WARNING STACK: %s is a helper with a %d-byte frame (no stock function: it adds to its caller's "
                        "depth)" % (h, frames[h]))
    summary = ("STACK: %d replaced functions against their stock ENTRY frames: %d grow (largest %+d bytes), %d shrink, "
               "%d the same; growth above %d bytes refuses the build (STACK_GROWTH_LIMIT) unless waived (%d waived); "
               "absolute limit %d bytes" % (len(funcs), grow, top, shrink, same, STACK_GROWTH_LIMIT, waived,
                                            STACK_ABS_LIMIT))
    return warn, bad, summary


# ---------------------------------------------------------------- the two builds
def build_stock(asm, out):
    return verdict("stock", link_image(asm, out))


def build_corrected(cfiles, asm, cdir, out):
    funcs = []
    for f in cfiles:
        funcs += parse_c(f)
    seen_n, seen_a = {}, {}
    for f in funcs:
        for key, seen in ((f["name"], seen_n), (f["addr"], seen_a)):
            if key in seen and seen[key] != f["file"]:
                raise BuildError("a function is replaced twice: %s (%s and %s)" % (
                    f["name"], os.path.basename(seen[key]), os.path.basename(f["file"])))
            seen.setdefault(key, f["file"])
    names = [f["name"] for f in funcs]
    os.makedirs(out, exist_ok=True)
    # 1. the stock build of the assembly source: the reference for the label addresses and the stack frames
    stock_dir = os.path.join(out, "stock")
    sb = link_image(asm, stock_dir)
    if digest(sb) != expected().get("stock"):
        raise BuildError("the assembly source does not build the stock image (run the 'stock' build to see the "
                         "checksums): the corrected build needs asm/ unchanged and the toolchain version of BUILDING.md")
    print("stock reference: %d bytes, equals the stock image recorded in expected_checksums.txt" % os.path.getsize(sb))
    addr_of = {}
    for ln in run([tool("nm"), os.path.join(stock_dir, "athwlan.elf")]).splitlines():
        f = ln.split()
        if len(f) == 3:
            addr_of[f[2]] = int(f[0], 16)
    # 2. the processor configuration gcc compiles for
    TC["ar6002"] = os.path.join(out, "xtensa_ar6002.so").replace("\\", "/")
    try:
        print(D.derive(TC["esp32"], TC["ar6002"]))
    except D.ConfigError as e:
        raise BuildError(str(e))
    # 3. a copy of the assembly source without the replaced functions, laid out for the C code
    dst = os.path.join(out, "src")
    copy_tree(asm, dst)
    remove_functions(dst, funcs)
    njt = fix_jump_tables(dst, funcs)
    free, n_pool = free_literals(dst, cfiles, addr_of)
    split_data(dst)
    patch_ld(dst)
    inc = os.path.join(out, "include")
    write_header(dst, inc, cdir, replaced_names(cdir) | set(names), addr_of)
    # 4. compile
    objdir = os.path.join(out, "obj")
    if os.path.exists(objdir):
        shutil.rmtree(objdir)
    os.makedirs(objdir)
    objs, relocs, helpers = [], [], []
    for cf in cfiles:
        o, hl, relo = compile_c(cf, objdir, inc, cdir, [f for f in funcs if f["file"] == cf])
        objs.append(o)
        relocs.append(l32r_relocs(relo))
        helpers += hl
    # 5. link (the object list goes to the linker in a response file: a command line has a length limit)
    rsp = os.path.join(objdir, "objects.rsp")
    open(rsp, "w", encoding="utf-8", newline="\n").write("\n".join('"%s"' % o.replace("\\", "/") for o in objs) + "\n")
    link_image(dst, out, ["@" + rsp] if objs else [])
    # 6. the checks and the literal loads
    cnames = names + helpers
    pl = postlink(out, cnames, relocs, free)
    st_warn, st_bad, st_sum = stack_check(sb, funcs, helpers, pl["frames"])
    pl["bad"] += st_bad
    if pl["bad"]:
        raise BuildError("REFUSED:\n  " + "\n  ".join(pl["bad"]))
    binf = os.path.join(out, "athwlan.bin")
    img = pl["img"]
    end = BASE + len(img)
    syms, sizes = pl["syms"], pl["sizes"]
    lst, place = pl["lits"], pl["place"]
    at = {a: v for v, (a, kind, lab) in place.items() if kind != "stock"}
    rows = ["# free_literals.tsv - the stock literal words of this build that no remaining assembly reads: address, "
            "stock label, stock value (as written in the source), what the word holds now (a C literal or 0), the "
            "L32R that read it",
            "address\tstock_label\tstock_value\tnow\tl32r"]
    for a in sorted(free):
        lab, expr = free[a]
        rows.append("0x%06x\t%s\t%s\t%s\t%s" % (a, lab, expr, "0x%08x" % at[a] if a in at else "0",
                                              " ".join(lst["users"].get(a, []))))
    write(os.path.join(out, "free_literals.tsv"), rows)
    stock_size = {}
    for ln in run([tool("nm"), "-S", os.path.join(stock_dir, "athwlan.elf")]).splitlines():
        f = ln.split()
        if len(f) == 4:
            stock_size[f[3]] = int(f[1], 16)
    lit_lo, lit_hi = pl["lit"]
    ro_lo, ro_hi = pl["ro"]
    space = 4 * len(free) + (C_AREA[1] - lst["c_lo"])
    lused = 4 * (lst["freed"] + lst["carea"])
    print("C files %d, functions replaced %d, helper functions %d, jump-table words kept as stock numbers %d"
          % (len(cfiles), len(funcs), len(helpers), njt))
    print("  total: stock %d bytes, C %d bytes" % (sum(stock_size.get(n, 0) for n in names),
                                                  sum(sizes[n] for n in names)))
    print("L32R: %d in the C functions re-encoded for the literal base (the objects carry %d L32R relocations); C "
          "constants 0x%06x..0x%06x, C literals in the C area 0x%06x..0x%06x: %d of %d bytes of the C area used"
          % (pl["l32r"], sum(relocs), ro_lo, ro_hi, lit_lo, lit_hi, lit_hi - C_AREA[0], C_AREA[1] - C_AREA[0]))
    print("LITERALS: stock pool %d literals, %d read by nothing left: freed, %d bytes; C literal pools %d bytes as "
          "linked, %d words read by the C L32R, %d distinct values; %d read from a live stock literal of the same "
          "value, %d placed in freed words, %d in the C area after the constants; literal space %d bytes: %d used, "
          "%d free" % (n_pool, len(free), 4 * len(free), lst["clit_bytes"], lst["words"], lst["values"],
                       lst["stock"], lst["freed"], lst["carea"], space, lused, space - lused))
    print("INSTRUCTIONS: %d instructions in %d C functions, every one among the %d mnemonics the stock image or the "
          "ROM uses (checked with the kit's decoder and with objdump); largest frame %d bytes"
          % (pl["insn"], len(cnames), len(ALLOWED), pl["max_frame"]))
    print(st_sum)
    for ln in st_warn:
        print(ln)
    print("LAYOUT: 0x%06x..0x%06x, highest address 0x%06x (the stock image ends 0x%06x; the loader's patch block "
          "starts 0x%06x)" % (BASE, end, end - 1, STOCK_END, PATCH_BLOCK))
    if len(img) > STOCK_SIZE:
        raise BuildError("TOO LARGE: the image is %d bytes, %d over the stock image's %d (BUILDING.md, \"The size "
                         "limit\"); it was written to %s but must not be loaded"
                         % (len(img), len(img) - STOCK_SIZE, STOCK_SIZE, binf))
    return verdict("corrected", binf)


def main():
    ap = argparse.ArgumentParser(description="build the AR6002 chip firmware image (see BUILDING.md)")
    ap.add_argument("target", choices=("stock", "corrected"))
    ap.add_argument("cfiles", nargs="*", metavar="C_FILE")
    ap.add_argument("--out", required=True)
    ap.add_argument("--toolchain", default=os.environ.get("XTENSA_TOOLCHAIN"))
    ap.add_argument("--asm", default=os.path.join(KIT, "asm"))
    ap.add_argument("--c", dest="cdir", default=KIT)
    a = ap.parse_args()
    out, asm, cdir = os.path.abspath(a.out), os.path.abspath(a.asm), os.path.abspath(a.cdir)
    try:
        set_toolchain(a.toolchain)
        if a.target == "stock":
            return build_stock(asm, out)
        files = [os.path.abspath(f) for f in a.cfiles] or sorted(glob.glob(os.path.join(cdir, "*.c")))
        if not files:
            raise BuildError("no C file in %s" % cdir)
        return build_corrected(files, asm, cdir, out)
    except BuildError as e:
        print("BUILD FAILED: %s" % e)
        return 1


if __name__ == "__main__":
    sys.exit(main())
