#!/usr/bin/env python3
# Derives the processor configuration library for the AR6002 core from the toolchain's own esp32 library by switching off the options the AR6002 does not have.
"""Usage:
  python make_dynconfig.py --toolchain DIR --out FILE    write the derived library to FILE
  python make_dynconfig.py --toolchain DIR --check       print the records of the toolchain's esp32 library

--toolchain DIR is the xtensa-esp-elf folder (it holds bin/ and lib/); without the option the
environment variable XTENSA_TOOLCHAIN is used. build_firmware.py calls derive() itself at every
corrected build, so this script only needs to be run by hand to look at the records.

The xtensa-esp-elf toolchain picks its processor configuration at run time from a library,
lib/xtensa_esp32.so in the toolchain folder (a PE DLL on Windows, an ELF shared object on Linux).
gcc reads the exported data records xtensa_config_v1 and xtensa_config_v3 from it; their layout is
gcc's own header xtensa-dynconfig.h (in the toolchain under
lib/gcc/xtensa-esp-elf/<version>/plugin/include/). derive() copies the library and sets these
fields of the copy to 0, so that gcc never emits an instruction of an option the AR6002 lacks:

  MAC16, MUL32_HIGH, DIV32, SEXT, CLAMPS, THREADPTR, release sync (L32AI/S32RI), S32C1I,
  booleans, single precision floating point (the esp32 records have the double precision fields,
  DEPBITS and exclusive access at 0 already; they are written as 0 all the same).

Kept: density, ABS, ADDX, L32R, MUL16, MUL32 (MULL), NSA, MINMAX, loops, windowed registers,
debug, the ABI. With DIV32 and MUL32_HIGH off, gcc calls __divsi3, __modsi3, __udivsi3 and
__umodsi3 for a division; the corrected build binds those names to the division routines in the
chip's ROM, which the stock code calls too.

The toolchain's own file is only read. Only gcc's code generation uses the derived copy; the
assembler, linker and objdump keep the unchanged esp32 library.

Verified on Windows x86-64 (the PE branch). The ELF branch follows the same steps for a Linux
toolchain but has not been run by the authors of this kit. Both branches refuse to write
unless the two records they find hold exactly the esp32 values listed in V1 and V3 below, so a
wrong offset or a library of another toolchain release stops the build and patches nothing.
"""
import argparse
import hashlib
import os
import struct
import sys

# the records of the esp32 library of toolchain release esp-16.2.0_20261109: field name, value
V1 = [("be", 0), ("density", 1), ("const16", 0), ("abs", 1), ("addx", 1), ("l32r", 1),
      ("use_absolute_literals", 0), ("have_text_section_literals", 1), ("mac16", 1), ("mul16", 1), ("mul32", 1),
      ("mul32_high", 1), ("div32", 1), ("nsa", 1), ("minmax", 1), ("sext", 1), ("loops", 1), ("threadptr", 1),
      ("release_sync", 1), ("s32c1i", 1), ("booleans", 1), ("fp", 1), ("fp_div", 1), ("fp_recip", 1),
      ("fp_sqrt", 1), ("fp_rsqrt", 1), ("fp_postinc", 1), ("dfp", 0), ("dfp_div", 0), ("dfp_recip", 0),
      ("dfp_sqrt", 0), ("dfp_rsqrt", 0), ("windowed", 1), ("num_aregs", 64), ("wide_branches", 0),
      ("predicted_branches", 0), ("icache_size", 0), ("dcache_size", 0), ("icache_linesize", 16),
      ("dcache_linesize", 16), ("icache_linewidth", 4), ("dcache_linewidth", 4), ("dcache_is_writeback", 0),
      ("have_mmu", 0), ("mmu_min_pte_page_size", 1), ("have_debug", 1), ("num_ibreak", 2), ("num_dbreak", 2),
      ("debuglevel", 6), ("max_instruction_size", 3), ("inst_fetch_width", 4), ("abi", 0), ("abi_windowed", 0),
      ("abi_call0", 1)]
V3 = [("clamps", 1), ("depbits", 0), ("exclusive", 0), ("xea3", 0)]
OFF_V1 = ["mac16", "mul32_high", "div32", "sext", "threadptr", "release_sync", "s32c1i", "booleans", "fp", "fp_div",
          "fp_recip", "fp_sqrt", "fp_rsqrt", "fp_postinc", "dfp", "dfp_div", "dfp_recip", "dfp_sqrt", "dfp_rsqrt"]
OFF_V3 = ["clamps", "depbits", "exclusive"]


class ConfigError(Exception):
    pass


def pe_exports(d):
    """{name: file offset} of the exported symbols of a PE DLL"""
    pe = struct.unpack_from("<I", d, 0x3C)[0]
    if d[pe:pe + 4] != b"PE\0\0":
        raise ConfigError("not a PE DLL")
    nsec = struct.unpack_from("<H", d, pe + 6)[0]
    optsz = struct.unpack_from("<H", d, pe + 20)[0]
    opt = pe + 24
    magic = struct.unpack_from("<H", d, opt)[0]
    erva = struct.unpack_from("<I", d, opt + (112 if magic == 0x20B else 96))[0]
    secs = []
    so = opt + optsz
    for i in range(nsec):
        vs, va, rs, ra = struct.unpack_from("<IIII", d, so + 40 * i + 8)
        secs.append((va, max(vs, rs), ra))

    def off(rva):
        for va, sz, ra in secs:
            if va <= rva < va + sz:
                return rva - va + ra
        raise ConfigError("RVA 0x%x lies in no section" % rva)
    e = off(erva)
    n_names = struct.unpack_from("<I", d, e + 24)[0]
    af, np_, no = struct.unpack_from("<III", d, e + 28)
    out = {}
    for i in range(n_names):
        nr = struct.unpack_from("<I", d, off(np_) + 4 * i)[0]
        ordi = struct.unpack_from("<H", d, off(no) + 2 * i)[0]
        frva = struct.unpack_from("<I", d, off(af) + 4 * ordi)[0]
        name = d[off(nr):d.index(b"\0", off(nr))].decode()
        out[name] = off(frva)
    return out


def elf_symbols(d):
    """{name: file offset} of the data symbols of an ELF shared object (not run by the authors: see above)"""
    if d[4] not in (1, 2) or d[5] not in (1, 2):
        raise ConfigError("not a 32-bit or 64-bit ELF file")
    is64, en = d[4] == 2, "<" if d[5] == 1 else ">"
    if is64:
        phoff, shoff = struct.unpack_from(en + "QQ", d, 0x20)
        phentsize, phnum, shentsize, shnum = struct.unpack_from(en + "HHHH", d, 0x36)
    else:
        phoff, shoff = struct.unpack_from(en + "II", d, 0x1C)
        phentsize, phnum, shentsize, shnum = struct.unpack_from(en + "HHHH", d, 0x2A)
    loads = []
    for i in range(phnum):
        p = phoff + i * phentsize
        if is64:
            ptype, _, poff, vaddr, _, filesz = struct.unpack_from(en + "IIQQQQ", d, p)
        else:
            ptype, poff, vaddr, _, filesz = struct.unpack_from(en + "IIIII", d, p)
        if ptype == 1:                                   # PT_LOAD
            loads.append((vaddr, filesz, poff))
    secs = []
    for i in range(shnum):
        p = shoff + i * shentsize
        if is64:
            _, stype, _, _, soff, size, link = struct.unpack_from(en + "IIQQQQI", d, p)
        else:
            _, stype, _, _, soff, size, link = struct.unpack_from(en + "IIIIIII", d, p)
        secs.append((stype, soff, size, link))
    out = {}
    for stype, soff, size, link in secs:
        if stype not in (2, 11):                         # SHT_SYMTAB, SHT_DYNSYM
            continue
        stro = secs[link][1]
        ent = 24 if is64 else 16
        for k in range(size // ent):
            if is64:
                nm, _, _, shndx, value = struct.unpack_from(en + "IBBHQ", d, soff + k * ent)
            else:
                nm, value, _, _, _, shndx = struct.unpack_from(en + "IIIBBH", d, soff + k * ent)
            if not shndx:
                continue
            name = d[stro + nm:d.index(b"\0", stro + nm)].decode("ascii", "replace")
            for vaddr, filesz, poff in loads:
                if vaddr <= value < vaddr + filesz:
                    out[name] = value - vaddr + poff
    return out


def symbols(d):
    if d[:2] == b"MZ":
        return pe_exports(d), "PE"
    if d[:4] == b"\x7fELF":
        return elf_symbols(d), "ELF"
    raise ConfigError("the library is neither a PE DLL nor an ELF shared object (a macOS toolchain is not supported)")


def records(d):
    """(format, offset of xtensa_config_v1, its values, offset of xtensa_config_v3, its values)"""
    sym, fmt = symbols(d)
    for name in ("xtensa_config_v1", "xtensa_config_v3"):
        if name not in sym:
            raise ConfigError("the library exports no %s" % name)
    o1, o3 = sym["xtensa_config_v1"], sym["xtensa_config_v3"]
    return (fmt, o1, list(struct.unpack_from("<%di" % len(V1), d, o1)),
            o3, list(struct.unpack_from("<%di" % len(V3), d, o3)))


def derive(src, dst):
    """writes the AR6002 copy of the esp32 library src to dst; returns a one-line description"""
    d = bytearray(open(src, "rb").read())
    fmt, o1, v1, o3, v3 = records(bytes(d))
    if v1 != [v for _, v in V1] or v3 != [v for _, v in V3]:
        diff = ["%s=%d (expected %d)" % (n, g, v) for (n, v), g in zip(V1 + V3, v1 + v3) if g != v]
        raise ConfigError("the configuration records of %s are not those of the esp32 library this kit was "
                          "verified with (toolchain release esp-16.2.0_20261109): %s" % (src, ", ".join(diff[:8])))
    for base, fields, off in ((o1, V1, OFF_V1), (o3, V3, OFF_V3)):
        names = [n for n, _ in fields]
        for n in off:
            struct.pack_into("<i", d, base + 4 * names.index(n), 0)
    with open(dst, "wb") as f:
        f.write(bytes(d))
    return ("processor configuration: %s (%s, %d bytes, sha256 %s): %d fields of xtensa_config_v1 and %d of "
            "xtensa_config_v3 written as 0" % (os.path.basename(dst), fmt, len(d),
                                                hashlib.sha256(bytes(d)).hexdigest(), len(OFF_V1), len(OFF_V3)))


def main():
    ap = argparse.ArgumentParser(description="derive the AR6002 processor configuration library")
    ap.add_argument("--toolchain", default=os.environ.get("XTENSA_TOOLCHAIN"))
    ap.add_argument("--out")
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()
    if not a.toolchain:
        raise SystemExit("name the toolchain folder with --toolchain or the environment variable XTENSA_TOOLCHAIN")
    src = os.path.join(a.toolchain, "lib", "xtensa_esp32.so")
    try:
        if a.check or not a.out:
            fmt, o1, v1, o3, v3 = records(open(src, "rb").read())
            print("%s (%s)" % (src, fmt))
            print("xtensa_config_v1: " + " ".join("%s=%d" % (n, g) for (n, _), g in zip(V1, v1)))
            print("xtensa_config_v3: " + " ".join("%s=%d" % (n, g) for (n, _), g in zip(V3, v3)))
            return 0
        print(derive(src, a.out))
    except (ConfigError, OSError) as e:
        print("FAILED: %s" % e)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
