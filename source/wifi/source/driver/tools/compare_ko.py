# compare_ko.py: compare a rebuilt ar6000.ko with the released one, and check a module's symbol versions
# against the kernel's Module.symvers. Python 3, standard library only; reads files, changes nothing.
#
#   python3 compare_ko.py compare RELEASED.ko BUILT.ko
#       Byte comparison. The driver records the absolute path of one of its source files (host/os/linux/
#       ar6000_drv.c, through the C __FILE__ macro), so a module built in another folder differs inside that
#       string. When both recorded paths have the same length, the released module's path is replaced by the
#       built module's and the files are compared again. Results:
#         RESULT: IDENTICAL                      the files are equal byte for byte
#         RESULT: IDENTICAL EXCEPT BUILD PATH    every differing byte lies inside the recorded source path
#         RESULT: DIFFERENT                      anything else (the sections that differ are listed)
#   python3 compare_ko.py symvers Module.symvers MODULE.ko
#       Every symbol the module imports is in Module.symvers with the same CRC.
#   python3 compare_ko.py info MODULE.ko
#       vermagic, the other modinfo fields, section sizes and the imported symbol versions.
# Exit status: 0 when the result is IDENTICAL, IDENTICAL EXCEPT BUILD PATH or PASS; 1 otherwise; 2 wrong usage.
import hashlib
import struct
import sys

PATH_MARK = b'/host/os/linux/ar6000_drv.c'
SIZE_SECTIONS = ['.text', '.init.text', '.exit.text', '.rodata', '.data', '.bss', '__param',
                 '.gnu.linkonce.this_module', '__versions', '.modinfo']


class Ko:
    def __init__(self, path):
        self.path = path
        with open(path, 'rb') as f:
            self.data = f.read()
        d = self.data
        if d[:4] != b'\x7fELF' or d[4] != 1 or d[5] != 1:
            raise SystemExit('%s: not an ELF32 little-endian file' % path)
        e_shoff = struct.unpack_from('<I', d, 32)[0]
        e_shentsize, e_shnum, e_shstrndx = struct.unpack_from('<HHH', d, 46)
        raw = [struct.unpack_from('<IIIIIIIIII', d, e_shoff + i * e_shentsize) for i in range(e_shnum)]
        names = raw[e_shstrndx][4]
        self.sections = []
        for r in raw:
            self.sections.append({'name': self._cstr(names + r[0]), 'type': r[1], 'offset': r[4], 'size': r[5]})

    def _cstr(self, off):
        return self.data[off:self.data.index(b'\0', off)].decode('latin-1')

    def section(self, name):
        for s in self.sections:
            if s['name'] == name:
                return s
        return None

    def body(self, name, data=None):
        s = self.section(name)
        if s is None or s['type'] == 8:  # SHT_NOBITS holds no bytes in the file
            return b''
        return (self.data if data is None else data)[s['offset']:s['offset'] + s['size']]

    def size(self, name):
        s = self.section(name)
        return None if s is None else s['size']

    def modinfo(self):
        out = []
        for item in self.body('.modinfo').split(b'\0'):
            if item:
                k, _, v = item.decode('latin-1').partition('=')
                out.append((k, v))
        return out

    def vermagic(self):
        return dict(self.modinfo()).get('vermagic')

    def versions(self):
        b = self.body('__versions')
        out = []
        for i in range(0, len(b) - len(b) % 64, 64):
            crc = struct.unpack_from('<I', b, i)[0]
            out.append((b[i + 4:i + 64].split(b'\0')[0].decode('latin-1'), crc))
        return out

    def build_roots(self):
        """The distinct folder paths recorded in front of host/os/linux/ar6000_drv.c."""
        roots = []
        start = 0
        while True:
            i = self.data.find(PATH_MARK, start)
            if i < 0:
                return roots
            j = i
            while j > 0 and 0x20 <= self.data[j - 1] < 0x7f:
                j -= 1
            root = self.data[j:i]
            if root not in roots:
                roots.append(root)
            start = i + 1


def sha256(data):
    return hashlib.sha256(data).hexdigest()


def cmd_compare(a_path, b_path):
    a, b = Ko(a_path), Ko(b_path)
    print('released: %s (%d bytes, sha256 %s)' % (a.path, len(a.data), sha256(a.data)))
    print('built:    %s (%d bytes, sha256 %s)' % (b.path, len(b.data), sha256(b.data)))
    print('vermagic: %s (released %r, built %r)' % ('same' if a.vermagic() == b.vermagic() else 'DIFFERENT',
                                                    a.vermagic(), b.vermagic()))
    va, vb = dict(a.versions()), dict(b.versions())
    print('imported symbol versions: released %d, built %d, equal name and CRC %d' % (
        len(va), len(vb), sum(1 for n in va if vb.get(n) == va[n])))
    if a.data == b.data:
        print('bytes that differ: 0')
        print('RESULT: IDENTICAL')
        return True

    ra, rb = a.build_roots(), b.build_roots()
    adjusted = a.data
    note = 'no recorded source path found'
    if len(ra) == 1 and len(rb) == 1:
        print('recorded source folder: released %d characters, built %d characters' % (len(ra[0]), len(rb[0])))
        if len(ra[0]) == len(rb[0]):
            adjusted = a.data.replace(ra[0], rb[0])
            note = 'released path replaced by the built path'
        else:
            note = 'the recorded paths differ in length (%r and %r), so every later byte shifts; build.sh ' \
                   'compiles at /srv, as the released build did, for a byte comparison' % (
                       ra[0].decode('latin-1'), rb[0].decode('latin-1'))
    elif ra or rb:
        note = 'recorded source paths: released %d, built %d (expected 1 each)' % (len(ra), len(rb))
    print('path handling: %s' % note)

    if len(a.data) == len(b.data):
        raw_diff = sum(1 for x, y in zip(a.data, b.data) if x != y)
        print('bytes that differ: %d' % raw_diff)
    else:
        print('bytes that differ: the sizes differ (%d and %d bytes)' % (len(a.data), len(b.data)))
    if adjusted == b.data:
        print('bytes that differ after the path replacement: 0')
        print('RESULT: IDENTICAL EXCEPT BUILD PATH')
        return True

    if len(adjusted) == len(b.data):
        print('bytes that differ after the path replacement: %d' % sum(
            1 for x, y in zip(adjusted, b.data) if x != y))
    differ = []
    for s in a.sections:
        n = s['name']
        if b.section(n) is None:
            differ.append('%s (only in the released module)' % n)
        elif a.body(n, adjusted) != b.body(n) or a.size(n) != b.size(n):
            differ.append('%s (released %d bytes, built %d)' % (n, a.size(n), b.size(n)))
    for s in b.sections:
        if a.section(s['name']) is None:
            differ.append('%s (only in the built module)' % s['name'])
    print('sections that differ: %s' % (', '.join(differ) if differ else 'none (the section layout differs)'))
    for n in SIZE_SECTIONS:
        if a.size(n) != b.size(n):
            print('  size of %s: released %s, built %s' % (n, a.size(n), b.size(n)))
    print('RESULT: DIFFERENT')
    return False


def read_symvers(path):
    table = {}
    with open(path, encoding='latin-1') as f:
        for line in f:
            p = line.split()
            if len(p) >= 2:
                table[p[1]] = int(p[0], 16)
    return table


def cmd_symvers(symvers, path):
    table = read_symvers(symvers)
    v = Ko(path).versions()
    bad = 0
    for name, crc in v:
        if name not in table:
            print('NOT IN Module.symvers: %s (the module records %08x)' % (name, crc))
            bad += 1
        elif table[name] != crc:
            print('CRC DIFFERS: %s module %08x Module.symvers %08x' % (name, crc, table[name]))
            bad += 1
    print('%s: %d imports, %d equal to Module.symvers (%d entries), %d wrong' % (
        path, len(v), len(v) - bad, len(table), bad))
    ok = bool(v) and bad == 0
    print('RESULT: %s' % ('PASS' if ok else 'FAIL'))
    return ok


def cmd_info(path):
    k = Ko(path)
    print('%s (%d bytes, sha256 %s)' % (k.path, len(k.data), sha256(k.data)))
    for key, v in k.modinfo():
        print('  %s=%s' % (key, v))
    print('section sizes:')
    for n in SIZE_SECTIONS:
        print('  %-28s %s' % (n, k.size(n)))
    print('recorded source folders: %s' % ', '.join(r.decode('latin-1') for r in k.build_roots()))
    v = k.versions()
    print('imported symbol versions: %d' % len(v))
    for name, crc in v:
        print('  0x%08x %s' % (crc, name))
    return True


def main(argv):
    if len(argv) == 4 and argv[1] == 'compare':
        return cmd_compare(argv[2], argv[3])
    if len(argv) == 4 and argv[1] == 'symvers':
        return cmd_symvers(argv[2], argv[3])
    if len(argv) == 3 and argv[1] == 'info':
        return cmd_info(argv[2])
    print('usage: compare_ko.py compare RELEASED.ko BUILT.ko | symvers Module.symvers MODULE.ko | info MODULE.ko')
    sys.exit(2)


if __name__ == '__main__':
    sys.exit(0 if main(sys.argv) else 1)
