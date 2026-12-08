# compare_pe.py: compares two Windows PE files byte for byte, ignoring only what the linker stamps on each run: the file header's time stamp, the debug directory entries' time stamps and the CodeView PDB GUID and age
"""
    python compare_pe.py <built.exe> <released.exe>

The fields ignored are found by reading each file's PE headers (the COFF file header, the optional header's debug
data directory, the section table and the CodeView record), not at fixed offsets, and both files must place them at
the same offsets. Every other byte must be equal.

Prints MATCH-EXCEPT-LINKER-STAMP and exits 0, or DIFFERENT with the differing offsets and exits 1. Exits 2 when a
file is not a PE file this script can read.
"""
import struct
import sys

DEBUG_DIR = 6
CODEVIEW = 2


class NotPE(Exception):
    pass


def u16(d, o):
    return struct.unpack_from("<H", d, o)[0]


def u32(d, o):
    return struct.unpack_from("<I", d, o)[0]


def layout(d):
    """Returns (ignored ranges as (offset, length, name), section table as (name, file offset, size))."""
    if d[:2] != b"MZ":
        raise NotPE("no MZ header")
    pe = u32(d, 0x3C)
    if d[pe:pe + 4] != b"PE\0\0":
        raise NotPE("no PE signature")
    coff = pe + 4
    nsect = u16(d, coff + 2)
    opt_size = u16(d, coff + 16)
    opt = coff + 20
    magic = u16(d, opt)
    if magic == 0x20B:
        dirs, ndirs = opt + 112, u32(d, opt + 108)
    elif magic == 0x10B:
        dirs, ndirs = opt + 96, u32(d, opt + 92)
    else:
        raise NotPE("unknown optional header magic %#x" % magic)
    ignored = [(coff + 4, 4, "file header TimeDateStamp")]
    sects = []
    st = opt + opt_size
    for i in range(nsect):
        s = st + 40 * i
        name = d[s:s + 8].rstrip(b"\0").decode("ascii", "replace")
        vsize, va, rsize, rptr = u32(d, s + 8), u32(d, s + 12), u32(d, s + 16), u32(d, s + 20)
        sects.append((name, va, max(vsize, rsize), rptr, rsize))

    def rva_to_off(rva):
        for _name, va, vs, rptr, rsize in sects:
            if va <= rva < va + vs and rva - va < rsize:
                return rptr + rva - va
        raise NotPE("RVA %#x is in no section" % rva)

    if ndirs > DEBUG_DIR:
        rva, size = u32(d, dirs + 8 * DEBUG_DIR), u32(d, dirs + 8 * DEBUG_DIR + 4)
        if rva and size:
            off = rva_to_off(rva)
            for k in range(size // 28):
                e = off + 28 * k
                ignored.append((e + 4, 4, "debug entry %d TimeDateStamp" % k))
                typ, dsize, dptr = u32(d, e + 12), u32(d, e + 16), u32(d, e + 24)
                if typ == CODEVIEW and dsize >= 24 and d[dptr:dptr + 4] == b"RSDS":
                    ignored.append((dptr + 4, 16, "CodeView PDB GUID"))
                    ignored.append((dptr + 20, 4, "CodeView PDB age"))
    return ignored, [(n, rptr, rsize) for n, _va, _vs, rptr, rsize in sects]


def where(off, sects):
    for name, rptr, rsize in sects:
        if rptr <= off < rptr + rsize:
            return "%s+%#x" % (name, off - rptr)
    return "headers" if off < min((r for _n, r, _s in sects), default=0) else "outside sections"


def main():
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    a = open(sys.argv[1], "rb").read()
    b = open(sys.argv[2], "rb").read()
    try:
        ign_a, sects = layout(a)
        ign_b, _ = layout(b)
    except (NotPE, struct.error) as e:
        print("DIFFERENT: cannot read the PE headers: %s" % e)
        return 2
    if [(o, n) for o, n, _ in ign_a] != [(o, n) for o, n, _ in ign_b]:
        print("DIFFERENT: the linker stamp fields are at different offsets")
        for x, y in zip(ign_a, ign_b):
            print("  %s at %#x, %#x" % (x[2], x[0], y[0]))
        return 1
    skip = bytearray(len(a))
    for o, n, _name in ign_a:
        skip[o:o + n] = b"\1" * n
    ranges, i, n = [], 0, min(len(a), len(b))
    while i < n:
        if a[i] != b[i] and not skip[i]:
            j = i
            while j < n and a[j] != b[j] and not skip[j]:
                j += 1
            ranges.append((i, j))
            i = j
        else:
            i += 1
    for o, ln, name in ign_a:
        print("  ignored %-30s at %#x: %s" % (name, o, "differs" if a[o:o + ln] != b[o:o + ln] else "equal"))
    if len(a) != len(b) or ranges:
        print("DIFFERENT: sizes %d and %d, %d differing ranges, %d bytes"
              % (len(a), len(b), len(ranges), sum(j - i for i, j in ranges)))
        for i, j in ranges[:20]:
            print("  %#x (%s) %d bytes: %s / %s" % (i, where(i, sects), j - i, a[i:min(j, i + 16)].hex(), b[i:min(j, i + 16)].hex()))
        return 1
    print("MATCH-EXCEPT-LINKER-STAMP: %d bytes, every byte equal outside the %d ignored fields" % (len(a), len(ign_a)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
