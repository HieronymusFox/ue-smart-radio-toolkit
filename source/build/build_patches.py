# build_patches.py: rebuilds the two patched firmware programs the apps package ships, busybox and jive_alsa, by taking the stock files out of the published firmware image and patching them in place
"""
    python build_patches.py --work <folder> [--zig <zig executable>] [--local <folder>]...
                            [--firmware <baby_9.0.2_r17160.bin or baby_9.0.2_r17160.zip>]

Both programs are the Community Firmware 9.0.2 r17160 builds, patched as binaries (they are not rebuilt from source):

  busybox    udhcp_get_option is replaced, inside its own space, by the code assembled from
             source/apps/firmware-patches/busybox_udhcp_get_option.S (the option length checks of CVE-2018-20679 and
             CVE-2019-5747). No byte outside that function changes.
  jive_alsa  a failed audio open no longer ends the program: the jump to its exit path goes to a few added
             instructions that log, check that the parent process is alive, wait 2 seconds and open again. The added
             code is appended to the file and loaded through the program header that was the PT_NOTE entry.

The firmware image baby_9.0.2_r17160.bin is the one --firmware names (the .bin, or the published zip that holds it),
else release/baby_9.0.2_r17160.bin when present, else it is taken out of the published zip, which is found by name
in a --local folder or downloaded from its address in deps_patches.json. The .bin is checked by SHA-256 either way.
The image is a zip holding root.cramfs; the stock files are read out of that cramfs by the reader below (standard library only) and checked by
SHA-256 before anything is patched. The outputs go to <work>/out/apps/firmware/ and are compared with expected.sha256.
"""
import hashlib
import os
import struct
import zipfile
import zlib

import common

FIRMWARE_NAME = "baby_9.0.2_r17160.bin"
FIRMWARE_SHA256 = "c091f0e4e9f76d060f5ec488903cec69a19439c55cae5e77c3274800a50b98b4"
STOCK = {
    "bin/busybox": "3d1cef7c888c04551c6191c53eeb0db24fcbca03f4acb56c732729e1c2daeada",
    "usr/bin/jive_alsa": "f454c7fd489dcf4503c4caad247649c4a6e0c47b7f786b5697b181ef45b1c0b5",
}
ASM_SOURCE = "apps/firmware-patches/busybox_udhcp_get_option.S"


# ---------------------------------------------------------------- cramfs reader
CRAMFS_MAGIC = 0x28CD3D45
CRAMFS_FLAG_EXT_BLOCK_POINTERS = 0x800
S_IFMT, S_IFDIR, S_IFREG, S_IFLNK = 0o170000, 0o040000, 0o100000, 0o120000
PAGE = 4096


class Cramfs:
    def __init__(self, data):
        start = 0
        if struct.unpack_from("<I", data, 0)[0] != CRAMFS_MAGIC:
            start = 512                                     # an image may carry 512 bytes of padding first
            if struct.unpack_from("<I", data, start)[0] != CRAMFS_MAGIC:
                raise common.Failed("root.cramfs: no cramfs signature")
        self.data = data
        self.base = start
        flags = struct.unpack_from("<I", data, start + 8)[0]
        if flags & CRAMFS_FLAG_EXT_BLOCK_POINTERS:
            raise common.Failed("root.cramfs: extended block pointers are not supported")
        self.root = self.inode(start + 64)

    def inode(self, at):
        a, b, c = struct.unpack_from("<3I", self.data, at)
        namelen = (c & 0x3F) * 4
        name = self.data[at + 12:at + 12 + namelen].rstrip(b"\0").decode("utf-8")
        return {"mode": a & 0xFFFF, "size": b & 0xFFFFFF, "offset": (c >> 6) * 4, "name": name,
                "next": at + 12 + namelen}

    def entries(self, d):
        if d["mode"] & S_IFMT != S_IFDIR:
            raise common.Failed("root.cramfs: %s is not a folder" % d["name"])
        at, end = self.base + d["offset"], self.base + d["offset"] + d["size"]
        while at < end:
            e = self.inode(at)
            yield e
            at = e["next"]

    def content(self, f):
        size = f["size"]
        blocks = (size + PAGE - 1) // PAGE
        table = self.base + f["offset"]
        start = table + 4 * blocks
        out = bytearray()
        for i in range(blocks):
            end = self.base + struct.unpack_from("<I", self.data, table + 4 * i)[0]
            if end == start:
                out += b"\0" * min(PAGE, size - len(out))        # a hole
            else:
                out += zlib.decompress(self.data[start:end])
            start = end
        if len(out) != size:
            raise common.Failed("root.cramfs: %s gave %d bytes, expected %d" % (f["name"], len(out), size))
        return bytes(out)

    def read(self, path, depth=0):
        """The bytes of the file at path (relative to /), following symbolic links."""
        if depth > 16:
            raise common.Failed("root.cramfs: too many links at " + path)
        node = self.root
        parts = [p for p in path.split("/") if p]
        for i, part in enumerate(parts):
            found = next((e for e in self.entries(node) if e["name"] == part), None)
            if found is None:
                raise common.Failed("root.cramfs: no /" + "/".join(parts[:i + 1]))
            if found["mode"] & S_IFMT == S_IFLNK:
                link = self.content(found).decode("utf-8")
                base = "" if link.startswith("/") else "/".join(parts[:i])
                return self.read("/".join([base, link] + parts[i + 1:]), depth + 1)
            node = found
        if node["mode"] & S_IFMT != S_IFREG:
            raise common.Failed("root.cramfs: /%s is not a file" % path)
        return self.content(node)


def _member_of(zip_path, member, cache):
    """The file member taken out of a zip into the cache folder."""
    os.makedirs(cache, exist_ok=True)
    out = os.path.join(cache, member)
    with zipfile.ZipFile(zip_path) as z:
        if member not in z.namelist():
            raise common.Failed("%s holds no %s" % (zip_path, member))
        with open(out + ".part", "wb") as f:
            f.write(z.read(member))
    os.replace(out + ".part", out)
    return out


def firmware_image(dep, opts, given=None, download=True):
    """The path of the firmware image dep describes ({"file", "sha256", "url", "archive_file", "archive_sha256"}):
    the file given, else release/<file>, else taken out of the published zip (a --local folder, the cache, or its
    address). Raises common.Failed when it is not at hand or not the published file."""
    name, want = dep["file"], dep["sha256"]
    cache = opts["cache"]
    path = None
    if given:
        path = given
        if zipfile.is_zipfile(given) and name in zipfile.ZipFile(given).namelist():
            path = _member_of(given, name, cache)
    elif os.path.isfile(os.path.join(common.REPO, "release", name)):
        path = os.path.join(common.REPO, "release", name)
    else:
        archive = None
        cached = os.path.join(cache, dep["archive_file"])
        for cand in [cached] + list(common._find_local(dep["archive_file"], opts["local"])):
            if os.path.isfile(cand) and common.sha256(cand) == dep["archive_sha256"]:
                archive = cand
                break
        if archive is None:
            if not download:
                raise common.Failed("%s not found: put %s (%s) in a --local folder" % (name, dep["archive_file"],
                                                                                      dep["url"]))
            archive = common.fetch({"name": dep["name"], "kind": "archive", "url": dep["url"],
                                    "sha256": dep["archive_sha256"]}, opts)
        else:
            common.say("FETCH %s: taken from %s" % (dep["name"], archive))
        path = _member_of(archive, name, cache)
    got = common.sha256(path)
    if got != want:
        raise common.Failed("%s: SHA-256 %s, expected %s (the published %s)" % (path, got, want, name))
    common.say("FIRMWARE %s %s" % (path, got))
    return path


def stock_files(firmware):
    if common.sha256(firmware) != FIRMWARE_SHA256:
        raise common.Failed("%s is not the published %s" % (firmware, FIRMWARE_NAME))
    with zipfile.ZipFile(firmware) as z:
        fs = Cramfs(z.read("root.cramfs"))
    files = {}
    for path, want in STOCK.items():
        data = fs.read(path)
        got = hashlib.sha256(data).hexdigest()
        if got != want:
            raise common.Failed("stock /%s: SHA-256 %s, expected %s" % (path, got, want))
        common.say("STOCK /%s %s" % (path, got))
        files[path] = data
    return files


# ---------------------------------------------------------------- busybox
BB_BASE = 0x8000                  # file offset + BB_BASE = address
BB_START, BB_END = 0x2851C, 0x285AC   # udhcp_get_option and its literal pool in the stock busybox
BB_ERROR_MSG = 0xFEC4             # bb_error_msg in the stock busybox


def text_of(obj):
    d = open(obj, "rb").read()
    shoff = struct.unpack_from("<I", d, 32)[0]
    shes, shn, shstr = struct.unpack_from("<HHH", d, 46)
    stroff = struct.unpack_from("<I", d, shoff + shstr * shes + 16)[0]
    for i in range(shn):
        name, _, _, _, off, size = struct.unpack_from("<6I", d, shoff + i * shes)
        if d[stroff + name:d.index(b"\0", stroff + name)] == b".text":
            return d[off:off + size]
    raise common.Failed("no .text in " + obj)


def thumb_bl(at, target):
    v = target - (at + 4)
    if not -(1 << 22) <= v < (1 << 22) or v & 1:
        raise common.Failed("call out of reach")
    return struct.pack("<HH", 0xF000 | ((v >> 12) & 0x7FF), 0xF800 | ((v >> 1) & 0x7FF))


def patch_busybox(stock, opts):
    work = opts["work"]
    src = common.copy_in(ASM_SOURCE, "src/busybox_udhcp_get_option.S", work)
    obj = os.path.join(work, "obj", "busybox_udhcp_get_option.o")
    os.makedirs(os.path.dirname(obj), exist_ok=True)
    common.run([opts["zig"], "cc", "-c", "-target", "arm-linux-gnueabi", "-mcpu=arm926ej_s", "-mthumb", "-o", obj, src],
               env=common.zig_env(work))
    code = bytearray(text_of(obj))
    call = struct.unpack_from("<I", code, len(code) - 4)[0]     # call_err_offset, the last word, is dropped
    del code[-4:]
    code[call:call + 4] = thumb_bl(BB_START + call, BB_ERROR_MSG)
    room = BB_END - BB_START
    if len(code) > room:
        raise common.Failed("new code is %d bytes, room is %d" % (len(code), room))
    while len(code) < room:
        code += b"\xc0\x46"                                       # nop (mov r8, r8)
    data = bytearray(stock)
    data[BB_START - BB_BASE:BB_END - BB_BASE] = code
    outside = [i for i in range(len(stock)) if stock[i] != data[i] and not BB_START - BB_BASE <= i < BB_END - BB_BASE]
    if len(data) != len(stock) or outside:
        raise common.Failed("busybox: %d bytes differ outside udhcp_get_option" % len(outside))
    common.say("busybox: udhcp_get_option %#x to %#x replaced, %d bytes of code" % (BB_START, BB_END, room))
    return bytes(data)


# ---------------------------------------------------------------- jive_alsa
JA_BASE = 0x8000          # file offset + JA_BASE = address, in the text segment
JA_LOG_CALL = 0xCD78      # bl log, the "Playback open failed" line
JA_LOG_FUNC = 0xAA3C
JA_THREAD_ERROR = 0xCD7C  # the shared exit path, left as it is
JA_OPEN_BLOCK = 0xB7A0    # start of the open block of audio_thread_execute
JA_KILL_CALL = 0xB844     # an existing bl kill, read for the address of kill
JA_CAVE_BASE = 0x20000    # the new segment's page, above the program's data and bss (0x1bfc4)
PT_LOAD, PT_NOTE = 1, 4


def arm_branch(op, src, dst):
    delta = (dst - (src + 8)) >> 2
    if not -(1 << 23) <= delta < (1 << 23):
        raise common.Failed("branch out of range")
    return (op << 24) | (delta & 0xFFFFFF)


def arm_target(ins, src):
    off = ins & 0xFFFFFF
    if off & 0x800000:
        off -= 0x1000000
    return src + 8 + (off << 2)


def patch_jive_alsa(stock):
    data = bytearray(stock)

    def word(addr):
        return struct.unpack_from("<I", data, addr - JA_BASE)[0]

    checks = {0xCD6C: 0xE3A03FE6, 0xCD7C: 0xE5D5C048, 0xB7A0: 0xE5973000, 0xB7D0: 0xBA000562, 0xB83C: 0xE5950044}
    for addr, want in checks.items():
        if word(addr) != want:
            raise common.Failed("jive_alsa: instruction at 0x%x is 0x%08x, expected 0x%08x" % (addr, word(addr), want))
    log = word(JA_LOG_CALL)
    if log >> 24 != 0xEB or arm_target(log, JA_LOG_CALL) != JA_LOG_FUNC:
        raise common.Failed("jive_alsa: the log call is not where expected")
    kill_ins = word(JA_KILL_CALL)
    if kill_ins >> 24 != 0xEB:
        raise common.Failed("jive_alsa: no bl at the kill call")
    kill = arm_target(kill_ins, JA_KILL_CALL)

    phoff = struct.unpack_from("<I", data, 0x1C)[0]
    phent, phnum = struct.unpack_from("<HH", data, 0x2A)
    note, loads = None, []
    for i in range(phnum):
        kind = struct.unpack_from("<I", data, phoff + i * phent)[0]
        if kind == PT_NOTE:
            note = i
        if kind == PT_LOAD:
            loads.append(i)
    if note is None or note < max(loads):
        raise common.Failed("jive_alsa: no PT_NOTE after the last PT_LOAD")

    while len(data) % 4:
        data.append(0)
    offset = len(data)
    cave = JA_CAVE_BASE + (offset & 0xFFF)
    code = []

    def here():
        return cave + 4 * len(code)

    code.append(arm_branch(0xEB, here(), JA_LOG_FUNC))     # bl log (arguments already set by the stock code)
    code.append(0xE5950044)                               # ldr r0, [r5, #0x44]   parent pid
    code.append(0xE3A01000)                               # mov r1, #0
    code.append(arm_branch(0xEB, here(), kill))           # bl kill
    code.append(0xE3500000)                               # cmp r0, #0
    code.append(arm_branch(0xBA, here(), JA_THREAD_ERROR))  # blt thread_error    parent gone: exit as before
    # with no audio running, ask for 44,100 Hz so that the retry can open; while a station is running its rate is kept
    code.append(0xE5973000)                               # ldr r3, [r7]          decode_audio
    code.append(0xE5930064)                               # ldr r0, [r3, #0x64]   state
    code.append(0xE3100001)                               # tst r0, #1            DECODE_STATE_RUNNING
    code.append(0x03A00CAC)                               # moveq r0, #0xAC00
    code.append(0x03800044)                               # orreq r0, r0, #0x44   44,100
    code.append(0x05830078)                               # streq r0, [r3, #0x78] set_sample_rate
    code.append(0xE24DD008)                               # sub sp, sp, #8
    code.append(0xE3A00002)                               # mov r0, #2            tv_sec
    code.append(0xE58D0000)                               # str r0, [sp]
    code.append(0xE3A00000)                               # mov r0, #0            tv_nsec
    code.append(0xE58D0004)                               # str r0, [sp, #4]
    code.append(0xE1A0000D)                               # mov r0, sp
    code.append(0xE3A01000)                               # mov r1, #0
    code.append(0xE1A0C007)                               # mov ip, r7
    code.append(0xE3A070A2)                               # mov r7, #162          nanosleep
    code.append(0xEF000000)                               # svc #0
    code.append(0xE1A0700C)                               # mov r7, ip
    code.append(0xE28DD008)                               # add sp, sp, #8
    code.append(arm_branch(0xEA, here(), JA_OPEN_BLOCK))  # b open block          open again
    blob = b"".join(struct.pack("<I", c) for c in code)
    data += blob

    struct.pack_into("<8I", data, phoff + note * phent, PT_LOAD, offset, cave, cave, len(blob), len(blob), 5, 0x1000)
    struct.pack_into("<I", data, JA_LOG_CALL - JA_BASE, arm_branch(0xEA, JA_LOG_CALL, cave))
    common.say("jive_alsa: %d bytes of code added at 0x%x (file offset 0x%x)" % (len(blob), cave, offset))
    return bytes(data)


# ---------------------------------------------------------------- main
def build(opts):
    words = opts["words"]
    given = None
    if "--firmware" in words:
        given = os.path.abspath(words[words.index("--firmware") + 1])
    dep = next(d for d in common.load_deps("deps_patches.json") if d["name"] == "community-firmware-9.0.2")
    stock = stock_files(firmware_image(dep, opts, given))
    outputs = {}
    for name, data in (("apps/firmware/bin/busybox", patch_busybox(stock["bin/busybox"], opts)),
                       ("apps/firmware/usr/bin/jive_alsa", patch_jive_alsa(stock["usr/bin/jive_alsa"]))):
        path = os.path.join(opts["work"], "out", *name.split("/"))
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "wb") as f:
            f.write(data)
        outputs[name] = path
    return common.compare(outputs)


if __name__ == "__main__":
    raise SystemExit(common.main_wrapper(build))
