# xtensa_decode.py - decoder and disassembler of the Xtensa instructions of the AR6002 core (windowed calls, loops, code density, MUL16/MUL32, MINMAX, NSA, L32R through the literal base), with the control flow of a function
"""The instruction decoder the firmware build uses to walk the compiled C functions.

decode(fetch, pc) -> Insn
    fetch(pc, n) returns n bytes of code at the code-view address pc. The Insn carries the
    mnemonic and operands as the toolchain's objdump prints them (mn, ops), the length (n), the
    bytes (raw), the registers it reads and writes (uses/defs bit masks over a0..a15), its
    control-flow kind and target, and ex(m): its semantics on a Machine.

cfg(fetch, entry) -> the instructions reachable from entry, each with its successors.

The build uses decode() and cfg() only. Machine is the small one-frame interpreter the
semantics were written for: the emulated function's ENTRY, its own instructions, and RETW;
CALL8/CALLX8 are not executed but handed to the machine's call hook. L32R reads
LITPAGE + imm16*4 (Extended L32R with the literal base 0x52f001, as the chip's ROM sets it).

Instructions outside the AR6002's set decode with ex raising Unsupported, so the disassembler
and the allowed-instruction check of the build still name them.
"""

MASK = 0xFFFFFFFF
LITPAGE = 0x4EF000
ALIAS = 0x400000
STOP = -1
B4CONST = [-1, 1, 2, 3, 4, 5, 6, 7, 8, 10, 12, 16, 32, 64, 128, 256]
B4CONSTU = [32768, 65536, 2, 3, 4, 5, 6, 7, 8, 10, 12, 16, 32, 64, 128, 256]


class Unsupported(Exception):
    pass


def sx(v, bits):
    v &= (1 << bits) - 1
    return v - (1 << bits) if v & (1 << (bits - 1)) else v


def bit(*regs):
    m = 0
    for r in regs:
        m |= 1 << r
    return m


class Insn:
    __slots__ = ("pc", "n", "mn", "ops", "uses", "defs", "flow", "target", "ex", "raw")

    def text(self):
        def f(o):
            if isinstance(o, tuple):
                return "a%d" % o[1] if o[0] == "a" else "0x%x" % o[1]
            return str(o)
        return self.mn + (" " + ", ".join(f(o) for o in self.ops) if self.ops else "")


def A(n):
    return ("a", n)


def T(addr):
    return ("t", addr)


# ---------------------------------------------------------------- semantics helpers
def _unsup(why):
    def ex(m):
        raise Unsupported(why)
    return ex


def _rrr(fn, r, s, t):
    def ex(m):
        R = m.r
        R[r] = fn(R[s], R[t]) & MASK
    return ex


def _signed(v):
    return v - 0x100000000 if v & 0x80000000 else v


def _nsau(v):
    return 32 if v == 0 else 32 - v.bit_length()


def _nsa(v):
    v = _signed(v)
    if v < 0:
        v = ~v
    return 31 if v == 0 else 31 - v.bit_length()


def _br(cond, target):
    def ex(m):
        return target if cond(m.r) else None
    return ex


def _load(t, s, off, size, signed=False):
    def ex(m):
        R = m.r
        v = m.ld((R[s] + off) & MASK, size)
        if signed and v & 0x8000:
            v |= 0xFFFF0000
        R[t] = v
    return ex


def _store(t, s, off, size):
    msk = (1 << (8 * size)) - 1

    def ex(m):
        R = m.r
        m.st((R[s] + off) & MASK, size, R[t] & msk)
    return ex


def _set(t, val):
    val &= MASK

    def ex(m):
        m.r[t] = val
    return ex


def _nop(m):
    return None


# ---------------------------------------------------------------- decoder
def decode(fetch, pc):
    b = fetch(pc, 3)
    b0 = b[0]
    op0 = b0 & 0xF
    ins = Insn()
    ins.pc = pc
    ins.raw = b
    ins.flow = None
    ins.target = None
    ins.uses = 0
    ins.defs = 0
    if op0 >= 8:
        ins.n = 2
        if op0 >= 14:
            ins.n = 3
            ins.mn, ins.ops, ins.ex = ".byte", (), _unsup("op0 %d (FLIX/reserved)" % op0)
            ins.flow = "bad"
            return ins
        w = b0 | b[1] << 8
        t, s, r = (w >> 4) & 15, (w >> 8) & 15, (w >> 12) & 15
        if op0 == 8:
            ins.mn, ins.ops = "l32i.n", (A(t), A(s), r * 4)
            ins.uses, ins.defs, ins.ex = bit(s), bit(t), _load(t, s, r * 4, 4)
        elif op0 == 9:
            ins.mn, ins.ops = "s32i.n", (A(t), A(s), r * 4)
            ins.uses, ins.ex = bit(s, t), _store(t, s, r * 4, 4)
        elif op0 == 10:
            ins.mn, ins.ops = "add.n", (A(r), A(s), A(t))
            ins.uses, ins.defs, ins.ex = bit(s, t), bit(r), _rrr(lambda x, y: x + y, r, s, t)
        elif op0 == 11:
            imm = -1 if t == 0 else t
            ins.mn, ins.ops = "addi.n", (A(r), A(s), imm)
            ins.uses, ins.defs = bit(s), bit(r)

            def ex(m, r=r, s=s, imm=imm):
                m.r[r] = (m.r[s] + imm) & MASK
            ins.ex = ex
        elif op0 == 12:
            if t & 8:
                imm6 = ((t & 3) << 4) | r
                tgt = pc + 4 + imm6
                ins.flow, ins.target, ins.uses = "br", tgt, bit(s)
                if t & 4:
                    ins.mn, ins.ex = "bnez.n", _br(lambda R, s=s: R[s] != 0, tgt)
                else:
                    ins.mn, ins.ex = "beqz.n", _br(lambda R, s=s: R[s] == 0, tgt)
                ins.ops = (A(s), T(tgt))
            else:
                v = ((t & 7) << 4) | r
                if v >= 96:
                    v -= 128
                ins.mn, ins.ops, ins.defs, ins.ex = "movi.n", (A(s), v), bit(s), _set(s, v)
        else:  # 13
            if r == 0:
                ins.mn, ins.ops = "mov.n", (A(t), A(s))
                ins.uses, ins.defs = bit(s), bit(t)

                def ex(m, t=t, s=s):
                    m.r[t] = m.r[s]
                ins.ex = ex
            elif r == 15 and t == 0:
                ins.mn, ins.ops, ins.flow, ins.uses, ins.ex = "ret.n", (), "ret", bit(0), _unsup("RET.N (call0 return)")
            elif r == 15 and t == 1:
                ins.mn, ins.ops, ins.flow, ins.uses = "retw.n", (), "ret", bit(0)
                ins.ex = lambda m: STOP
            elif r == 15 and t == 2:
                ins.mn, ins.ops, ins.ex = "break.n", (s,), _unsup("BREAK.N")
            elif r == 15 and t == 3:
                ins.mn, ins.ops, ins.ex = "nop.n", (), _nop
            elif r == 15 and t == 6:
                ins.mn, ins.ops, ins.flow = "ill.n", (), "ill"
                ins.ex = lambda m: m.illegal()
            else:
                ins.mn, ins.ops, ins.ex = ".byte", (), _unsup("reserved narrow op")
                ins.flow = "bad"
        return ins
    ins.n = 3
    w = b0 | b[1] << 8 | b[2] << 16
    t, s, r = (w >> 4) & 15, (w >> 8) & 15, (w >> 12) & 15
    op1, op2 = (w >> 16) & 15, (w >> 20) & 15
    imm8 = w >> 16
    if op0 == 0:
        return _dec_qrst(ins, w, t, s, r, op1, op2, pc)
    if op0 == 1:
        lit = LITPAGE + (w >> 8) * 4
        ins.mn, ins.ops, ins.defs, ins.flow, ins.target = "l32r", (A(t), T(lit)), bit(t), "l32r", lit

        def ex(m, t=t, lit=lit):
            m.r[t] = m.lit(lit)
        ins.ex = ex
        return ins
    if op0 == 2:
        if r == 0:
            ins.mn, ins.ops, ins.uses, ins.defs, ins.ex = "l8ui", (A(t), A(s), imm8), bit(s), bit(t), _load(t, s, imm8, 1)
        elif r == 1:
            ins.mn, ins.ops, ins.uses, ins.defs, ins.ex = "l16ui", (A(t), A(s), imm8 * 2), bit(s), bit(t), _load(t, s, imm8 * 2, 2)
        elif r == 2:
            ins.mn, ins.ops, ins.uses, ins.defs, ins.ex = "l32i", (A(t), A(s), imm8 * 4), bit(s), bit(t), _load(t, s, imm8 * 4, 4)
        elif r == 4:
            ins.mn, ins.ops, ins.uses, ins.ex = "s8i", (A(t), A(s), imm8), bit(s, t), _store(t, s, imm8, 1)
        elif r == 5:
            ins.mn, ins.ops, ins.uses, ins.ex = "s16i", (A(t), A(s), imm8 * 2), bit(s, t), _store(t, s, imm8 * 2, 2)
        elif r == 6:
            ins.mn, ins.ops, ins.uses, ins.ex = "s32i", (A(t), A(s), imm8 * 4), bit(s, t), _store(t, s, imm8 * 4, 4)
        elif r == 9:
            ins.mn, ins.ops, ins.uses, ins.defs, ins.ex = "l16si", (A(t), A(s), imm8 * 2), bit(s), bit(t), _load(t, s, imm8 * 2, 2, True)
        elif r == 10:
            v = sx((s << 8) | imm8, 12)
            ins.mn, ins.ops, ins.defs, ins.ex = "movi", (A(t), v), bit(t), _set(t, v)
        elif r == 12:
            v = sx(imm8, 8)
            ins.mn, ins.ops, ins.uses, ins.defs = "addi", (A(t), A(s), v), bit(s), bit(t)

            def ex(m, t=t, s=s, v=v):
                m.r[t] = (m.r[s] + v) & MASK
            ins.ex = ex
        elif r == 13:
            v = sx(imm8, 8) * 256
            ins.mn, ins.ops, ins.uses, ins.defs = "addmi", (A(t), A(s), v), bit(s), bit(t)

            def ex(m, t=t, s=s, v=v):
                m.r[t] = (m.r[s] + v) & MASK
            ins.ex = ex
        else:
            names = {3: "l8si?", 7: "cache", 8: "l16?", 11: "l32ai", 14: "s32c1i", 15: "s32ri"}
            ins.mn, ins.ops, ins.ex = names.get(r, "lsai%d" % r), (), _unsup("LSAI r=%d" % r)
        return ins
    if op0 == 5:
        n = t & 3
        off = sx(w >> 6, 18)
        tgt = (pc & ~3) + 4 + (off << 2)
        ins.mn, ins.ops, ins.flow, ins.target = "call%d" % (4 * n), (T(tgt),), "call", tgt
        if n == 2:
            ins.defs = bit(8, 9, 10, 11, 12, 13, 14, 15)

            def ex(m, tgt=tgt, pc=pc):
                m.call(tgt, pc, 3)
            ins.ex = ex
        elif n == 0:
            ins.defs = bit(0)

            def ex(m, tgt=tgt, pc=pc):
                m.r[0] = pc + 3
                return tgt
            ins.ex = ex
        else:
            ins.ex = _unsup("CALL%d" % (4 * n))
        return ins
    if op0 == 6:
        n, mm = t & 3, (t >> 2) & 3
        if n == 0:
            tgt = pc + 4 + sx(w >> 6, 18)
            ins.mn, ins.ops, ins.flow, ins.target = "j", (T(tgt),), "j", tgt
            ins.ex = lambda m, tgt=tgt: tgt
            return ins
        if n == 1:
            tgt = pc + 4 + sx(w >> 12, 12)
            ins.ops, ins.flow, ins.target, ins.uses = (A(s), T(tgt)), "br", tgt, bit(s)
            ins.mn = ("beqz", "bnez", "bltz", "bgez")[mm]
            cond = (lambda R, s=s: R[s] == 0, lambda R, s=s: R[s] != 0,
                    lambda R, s=s: R[s] & 0x80000000 != 0, lambda R, s=s: R[s] & 0x80000000 == 0)[mm]
            ins.ex = _br(cond, tgt)
            return ins
        if n == 2:
            tgt = pc + 4 + sx(imm8, 8)
            c = B4CONST[r]
            cu = c & MASK
            ins.ops, ins.flow, ins.target, ins.uses = (A(s), c, T(tgt)), "br", tgt, bit(s)
            ins.mn = ("beqi", "bnei", "blti", "bgei")[mm]
            cond = (lambda R, s=s: R[s] == cu, lambda R, s=s: R[s] != cu,
                    lambda R, s=s: _signed(R[s]) < c, lambda R, s=s: _signed(R[s]) >= c)[mm]
            ins.ex = _br(cond, tgt)
            return ins
        # n == 3
        if mm == 0:
            fr = (w >> 12) * 8
            ins.mn, ins.ops, ins.flow, ins.uses, ins.defs = "entry", (A(s), fr), "entry", bit(s), bit(s)

            def ex(m, s=s, fr=fr):
                m.entry(s, fr)
            ins.ex = ex
            return ins
        if mm == 1:
            if r in (8, 9, 10):
                tgt = pc + 4 + imm8
                ins.mn = ("loop", "loopnez", "loopgtz")[r - 8]
                ins.ops, ins.flow, ins.target, ins.uses = (A(s), T(tgt)), "loop", tgt, bit(s)
                kind = r - 8

                def ex(m, s=s, tgt=tgt, beg=pc + 3, kind=kind):
                    v = m.r[s]
                    m.lbeg, m.lend, m.lcount = beg, tgt, (v - 1) & MASK
                    if kind == 1 and v == 0:
                        return tgt
                    if kind == 2 and (v == 0 or v & 0x80000000):
                        return tgt
                    return None
                ins.ex = ex
                return ins
            if r in (0, 1):
                tgt = pc + 4 + sx(imm8, 8)
                ins.mn, ins.ops, ins.flow, ins.target = ("bf", "bt")[r], ("b%d" % s, T(tgt)), "br", tgt
                ins.ex = _unsup("boolean branch")
                return ins
            ins.mn, ins.ops, ins.ex = "b1_%d" % r, (), _unsup("B1 r=%d" % r)
            return ins
        tgt = pc + 4 + sx(imm8, 8)
        cu = B4CONSTU[r]
        ins.ops, ins.flow, ins.target, ins.uses = (A(s), cu, T(tgt)), "br", tgt, bit(s)
        if mm == 2:
            ins.mn, ins.ex = "bltui", _br(lambda R, s=s: R[s] < cu, tgt)
        else:
            ins.mn, ins.ex = "bgeui", _br(lambda R, s=s: R[s] >= cu, tgt)
        return ins
    if op0 == 7:
        tgt = pc + 4 + sx(imm8, 8)
        ins.flow, ins.target = "br", tgt
        if r in (6, 7, 14, 15):
            bb = ((r & 1) << 4) | t
            ins.ops, ins.uses = (A(s), bb, T(tgt)), bit(s)
            msk = 1 << bb
            if r < 8:
                ins.mn, ins.ex = "bbci", _br(lambda R, s=s: not R[s] & msk, tgt)
            else:
                ins.mn, ins.ex = "bbsi", _br(lambda R, s=s: R[s] & msk != 0, tgt)
            return ins
        ins.ops, ins.uses = (A(s), A(t), T(tgt)), bit(s, t)
        conds = {
            0: ("bnone", lambda R, s=s, t=t: R[s] & R[t] == 0),
            1: ("beq", lambda R, s=s, t=t: R[s] == R[t]),
            2: ("blt", lambda R, s=s, t=t: _signed(R[s]) < _signed(R[t])),
            3: ("bltu", lambda R, s=s, t=t: R[s] < R[t]),
            4: ("ball", lambda R, s=s, t=t: (~R[s]) & R[t] == 0),
            5: ("bbc", lambda R, s=s, t=t: not (R[s] >> (R[t] & 31)) & 1),
            8: ("bany", lambda R, s=s, t=t: R[s] & R[t] != 0),
            9: ("bne", lambda R, s=s, t=t: R[s] != R[t]),
            10: ("bge", lambda R, s=s, t=t: _signed(R[s]) >= _signed(R[t])),
            11: ("bgeu", lambda R, s=s, t=t: R[s] >= R[t]),
            12: ("bnall", lambda R, s=s, t=t: (~R[s]) & R[t] != 0),
            13: ("bbs", lambda R, s=s, t=t: (R[s] >> (R[t] & 31)) & 1 != 0),
        }
        ins.mn, cond = conds[r]
        ins.ex = _br(cond, tgt)
        return ins
    ins.mn, ins.ops, ins.ex = {3: "lsci", 4: "mac16"}.get(op0, "op%d" % op0), (), _unsup("op0 %d (FP/MAC16)" % op0)
    return ins


def _dec_qrst(ins, w, t, s, r, op1, op2, pc):
    if op1 == 0:
        if op2 == 0:
            if r == 0:
                mm, n = t >> 2, t & 3
                if mm == 0 and n == 0 and s == 0:
                    ins.mn, ins.ops, ins.flow = "ill", (), "ill"
                    ins.ex = lambda m: m.illegal()
                    return ins
                if mm == 2:
                    if n == 0:
                        ins.mn, ins.ops, ins.flow, ins.uses, ins.ex = "ret", (), "ret", bit(0), _unsup("RET (call0 return)")
                    elif n == 1:
                        ins.mn, ins.ops, ins.flow, ins.uses = "retw", (), "ret", bit(0)
                        ins.ex = lambda m: STOP
                    elif n == 2:
                        ins.mn, ins.ops, ins.flow, ins.uses = "jx", (A(s),), "jx", bit(s)
                        ins.ex = lambda m, s=s: m.jx(m.r[s])
                    else:
                        ins.mn, ins.ops, ins.ex = "jr3", (), _unsup("JR n=3")
                    return ins
                if mm == 3:
                    ins.mn, ins.ops, ins.flow, ins.uses = "callx%d" % (4 * n), (A(s),), "callx", bit(s)
                    if n == 2:
                        ins.defs = bit(8, 9, 10, 11, 12, 13, 14, 15)

                        def ex(m, s=s, pc=ins.pc):
                            m.call(m.r[s], pc, 3)
                        ins.ex = ex
                    else:
                        ins.ex = _unsup("CALLX%d" % (4 * n))
                    return ins
                ins.mn, ins.ops, ins.ex = "snm0", (), _unsup("SNM0 m=%d" % mm)
                return ins
            if r == 1:
                ins.mn, ins.ops, ins.ex = "movsp", (A(t), A(s)), _unsup("MOVSP")
                return ins
            if r == 2:
                names = {0: "isync", 1: "rsync", 2: "esync", 3: "dsync", 8: "excw", 12: "memw", 13: "extw", 15: "nop"}
                ins.mn, ins.ops = names.get(t, "sync%d" % t), ()
                if t == 12:
                    ins.ex = lambda m: m.memw()
                elif t in (0, 1, 2, 3, 13, 15):
                    ins.ex = _nop
                else:
                    ins.ex = _unsup("SYNC t=%d" % t)
                return ins
            if r == 3:
                if t == 0:
                    ins.mn = {0: "rfe", 1: "rfue", 2: "rfde", 4: "rfwo", 5: "rfwu"}.get(s, "rfet%d" % s)
                else:
                    ins.mn = "rfi"
                ins.ops, ins.flow, ins.ex = (), "ret", _unsup("return from exception")
                return ins
            if r == 4:
                ins.mn, ins.ops, ins.ex = "break", (s, t), _unsup("BREAK")
                return ins
            if r == 6:
                ins.mn, ins.ops, ins.defs, ins.ex = "rsil", (A(t), s), bit(t), _unsup("RSIL (interrupt level)")
                return ins
            if r == 7:
                ins.mn, ins.ops, ins.ex = "waiti", (s,), _unsup("WAITI")
                return ins
            ins.mn, ins.ops, ins.ex = "st0_%d" % r, (), _unsup("ST0 r=%d" % r)
            return ins
        if op2 in (1, 2, 3):
            if op2 == 2 and s == t:
                pass
            ins.mn = ("and", "or", "xor")[op2 - 1]
            ins.ops, ins.uses, ins.defs = (A(r), A(s), A(t)), bit(s, t), bit(r)
            fn = (lambda x, y: x & y, lambda x, y: x | y, lambda x, y: x ^ y)[op2 - 1]
            ins.ex = _rrr(fn, r, s, t)
            return ins
        if op2 == 4:
            if r == 0:
                ins.mn, ins.ops, ins.uses = "ssr", (A(s),), bit(s)

                def ex(m, s=s):
                    m.sar = m.r[s] & 31
                ins.ex = ex
            elif r == 1:
                ins.mn, ins.ops, ins.uses = "ssl", (A(s),), bit(s)

                def ex(m, s=s):
                    m.sar = 32 - (m.r[s] & 31)
                ins.ex = ex
            elif r == 2:
                ins.mn, ins.ops, ins.uses = "ssa8l", (A(s),), bit(s)

                def ex(m, s=s):
                    m.sar = (m.r[s] & 3) * 8
                ins.ex = ex
            elif r == 3:
                ins.mn, ins.ops, ins.uses = "ssa8b", (A(s),), bit(s)

                def ex(m, s=s):
                    m.sar = 32 - (m.r[s] & 3) * 8
                ins.ex = ex
            elif r == 4:
                sa = s | ((t & 1) << 4)
                ins.mn, ins.ops = "ssai", (sa,)

                def ex(m, sa=sa):
                    m.sar = sa
                ins.ex = ex
            elif r == 14:
                ins.mn, ins.ops, ins.uses, ins.defs = "nsa", (A(t), A(s)), bit(s), bit(t)

                def ex(m, s=s, t=t):
                    m.r[t] = _nsa(m.r[s])
                ins.ex = ex
            elif r == 15:
                ins.mn, ins.ops, ins.uses, ins.defs = "nsau", (A(t), A(s)), bit(s), bit(t)

                def ex(m, s=s, t=t):
                    m.r[t] = _nsau(m.r[s])
                ins.ex = ex
            else:
                ins.mn, ins.ops, ins.ex = {6: "rer", 7: "wer", 8: "rotw"}.get(r, "st1_%d" % r), (), _unsup("ST1 r=%d" % r)
            return ins
        if op2 == 6:
            if s in (0, 1):
                ins.mn = ("neg", "abs")[s]
                ins.ops, ins.uses, ins.defs = (A(r), A(t)), bit(t), bit(r)
                if s == 0:
                    def ex(m, r=r, t=t):
                        m.r[r] = (-m.r[t]) & MASK
                else:
                    def ex(m, r=r, t=t):
                        m.r[r] = abs(_signed(m.r[t])) & MASK
                ins.ex = ex
                return ins
            ins.mn, ins.ops, ins.ex = "rt0_%d" % s, (), _unsup("RT0")
            return ins
        if op2 >= 8:
            names = ("add", "addx2", "addx4", "addx8", "sub", "subx2", "subx4", "subx8")
            k = op2 - 8
            ins.mn, ins.ops, ins.uses, ins.defs = names[k], (A(r), A(s), A(t)), bit(s, t), bit(r)
            sh = (0, 1, 2, 3)[k & 3]
            if k < 4:
                ins.ex = _rrr(lambda x, y, sh=sh: (x << sh) + y, r, s, t)
            else:
                ins.ex = _rrr(lambda x, y, sh=sh: (x << sh) - y, r, s, t)
            return ins
        ins.mn, ins.ops, ins.ex = "rst0_%d" % op2, (), _unsup("RST0 op2=%d" % op2)
        return ins
    if op1 == 1:
        if op2 in (0, 1):
            sa = 32 - (((op2 & 1) << 4) | t)
            ins.mn, ins.ops, ins.uses, ins.defs = "slli", (A(r), A(s), sa), bit(s), bit(r)

            def ex(m, r=r, s=s, sa=sa):
                m.r[r] = (m.r[s] << sa) & MASK
            ins.ex = ex
            return ins
        if op2 in (2, 3):
            sa = ((op2 & 1) << 4) | s
            ins.mn, ins.ops, ins.uses, ins.defs = "srai", (A(r), A(t), sa), bit(t), bit(r)

            def ex(m, r=r, t=t, sa=sa):
                m.r[r] = (_signed(m.r[t]) >> sa) & MASK
            ins.ex = ex
            return ins
        if op2 == 4:
            ins.mn, ins.ops, ins.uses, ins.defs = "srli", (A(r), A(t), s), bit(t), bit(r)

            def ex(m, r=r, t=t, sa=s):
                m.r[r] = m.r[t] >> sa
            ins.ex = ex
            return ins
        if op2 == 8:
            ins.mn, ins.ops, ins.uses, ins.defs = "src", (A(r), A(s), A(t)), bit(s, t), bit(r)

            def ex(m, r=r, s=s, t=t):
                m.r[r] = (((m.r[s] << 32) | m.r[t]) >> m.sar) & MASK
            ins.ex = ex
            return ins
        if op2 == 9 and s == 0:
            ins.mn, ins.ops, ins.uses, ins.defs = "srl", (A(r), A(t)), bit(t), bit(r)

            def ex(m, r=r, t=t):
                m.r[r] = (m.r[t] >> m.sar) & MASK
            ins.ex = ex
            return ins
        if op2 == 10 and t == 0:
            ins.mn, ins.ops, ins.uses, ins.defs = "sll", (A(r), A(s)), bit(s), bit(r)

            def ex(m, r=r, s=s):
                m.r[r] = ((m.r[s] << 32) >> m.sar) & MASK
            ins.ex = ex
            return ins
        if op2 == 11 and s == 0:
            ins.mn, ins.ops, ins.uses, ins.defs = "sra", (A(r), A(t)), bit(t), bit(r)

            def ex(m, r=r, t=t):
                m.r[r] = (_signed(m.r[t]) >> m.sar) & MASK
            ins.ex = ex
            return ins
        if op2 in (12, 13):
            ins.mn = ("mul16u", "mul16s")[op2 - 12]
            ins.ops, ins.uses, ins.defs = (A(r), A(s), A(t)), bit(s, t), bit(r)
            if op2 == 12:
                ins.ex = _rrr(lambda x, y: (x & 0xFFFF) * (y & 0xFFFF), r, s, t)
            else:
                ins.ex = _rrr(lambda x, y: sx(x, 16) * sx(y, 16), r, s, t)
            return ins
        ins.mn, ins.ops, ins.ex = {6: "xsr", 15: "imp"}.get(op2, "rst1_%d" % op2), (), _unsup("RST1 op2=%d" % op2)
        return ins
    if op1 == 2:
        names = {8: "mull", 10: "muluh", 11: "mulsh", 12: "quou", 13: "quos", 14: "remu", 15: "rems"}
        mn = names.get(op2, "rst2_%d" % op2)
        ins.mn, ins.ops, ins.uses, ins.defs = mn, (A(r), A(s), A(t)), bit(s, t), bit(r)
        if op2 == 8:
            ins.ex = _rrr(lambda x, y: x * y, r, s, t)
        else:
            ins.ex = _unsup("%s (not an AR6002 instruction)" % mn)
        return ins
    if op1 == 3:
        if op2 in (0, 1):
            sr = (r << 4) | s
            srn = {3: "sar", 5: "litbase", 72: "windowbase", 73: "windowstart", 177: "epc1", 178: "epc2",
                   179: "epc3", 180: "epc4", 228: "intenable", 226: "interrupt", 230: "ps", 234: "ccount",
                   0: "lbeg", 1: "lend", 2: "lcount"}.get(sr, str(sr))
            ins.mn, ins.ops = ("rsr." if op2 == 0 else "wsr.") + srn, (A(t),)
            if op2 == 0:
                ins.defs = bit(t)
            else:
                ins.uses = bit(t)
            ins.ex = _unsup("special register %s" % srn)
            return ins
        if op2 in (2, 3):
            ins.mn = ("sext", "clamps")[op2 - 2]
            ins.ops, ins.uses, ins.defs = (A(r), A(s), t + 7), bit(s), bit(r)
            ins.ex = _unsup("%s (not an AR6002 instruction)" % ins.mn)
            return ins
        if 4 <= op2 <= 7:
            ins.mn = ("min", "max", "minu", "maxu")[op2 - 4]
            ins.ops, ins.uses, ins.defs = (A(r), A(s), A(t)), bit(s, t), bit(r)
            fn = (lambda x, y: x if _signed(x) < _signed(y) else y,
                  lambda x, y: x if _signed(x) > _signed(y) else y,
                  lambda x, y: x if x < y else y,
                  lambda x, y: x if x > y else y)[op2 - 4]
            ins.ex = _rrr(fn, r, s, t)
            return ins
        if 8 <= op2 <= 11:
            ins.mn = ("moveqz", "movnez", "movltz", "movgez")[op2 - 8]
            ins.ops, ins.uses, ins.defs = (A(r), A(s), A(t)), bit(r, s, t), bit(r)
            cond = (lambda v: v == 0, lambda v: v != 0, lambda v: v & 0x80000000 != 0,
                    lambda v: v & 0x80000000 == 0)[op2 - 8]

            def ex(m, r=r, s=s, t=t, cond=cond):
                R = m.r
                if cond(R[t]):
                    R[r] = R[s]
            ins.ex = ex
            return ins
        ins.mn, ins.ops, ins.ex = {12: "movf", 13: "movt", 14: "rur", 15: "wur"}[op2], (), _unsup("RST3 op2=%d" % op2)
        return ins
    if op1 in (4, 5):
        sh = ((op1 & 1) << 4) | s
        nb = op2 + 1
        msk = (1 << nb) - 1
        ins.mn, ins.ops, ins.uses, ins.defs = "extui", (A(r), A(t), sh, nb), bit(t), bit(r)

        def ex(m, r=r, t=t, sh=sh, msk=msk):
            m.r[r] = (m.r[t] >> sh) & msk
        ins.ex = ex
        return ins
    ins.mn, ins.ops, ins.ex = {9: "l32e/s32e", 10: "fp0", 11: "fp1", 8: "lscx"}.get(op1, "qrst_%d" % op1), (), \
        _unsup("QRST op1=%d" % op1)
    return ins


# ---------------------------------------------------------------- the machine (one frame)
class Limit(Exception):
    pass


class Machine:
    """One windowed frame. A subclass supplies ld/st/lit/call/memw/jx/illegal hooks by subclassing."""

    def __init__(self, fetch, cache):
        self.fetch = fetch
        self.cache = cache          # pc -> Insn, shared between runs of the same image
        self.r = [0] * 16
        self.sar = 0
        self.lbeg = self.lend = None
        self.lcount = 0
        self.steps = 0

    def insn(self, pc):
        i = self.cache.get(pc)
        if i is None:
            i = decode(self.fetch, pc)
            self.cache[pc] = i
        return i

    def run(self, pc, limit, pcs=None):
        cache = self.cache
        steps = 0
        while True:
            i = cache.get(pc)
            if i is None:
                i = decode(self.fetch, pc)
                cache[pc] = i
            self.pc = pc
            if pcs is not None:
                pcs.add(pc)
            res = i.ex(self)
            steps += 1
            if res is None:
                npc = pc + i.n
                if npc == self.lend and self.lcount:
                    self.lcount -= 1
                    npc = self.lbeg
            elif res == STOP:
                self.steps = steps
                return
            else:
                npc = res
            pc = npc
            if steps > limit:
                self.steps = steps
                raise Limit()

    # hooks (overridden)
    def entry(self, s, fr):
        raise Unsupported("ENTRY")

    def jx(self, target):
        return target

    def illegal(self):
        raise Unsupported("ILL executed")

    def memw(self):
        return None


# ---------------------------------------------------------------- control flow and liveness
def cfg(fetch, entry, jump_tables=None, limit=20000):
    """Recursive descent from entry. Returns {pc: (Insn, [successors])} and a flag 'unknown_jx'."""
    insns = {}
    work = [entry]
    unknown = False
    loops = []
    while work:
        pc = work.pop()
        while pc not in insns and len(insns) < limit:
            try:
                i = decode(fetch, pc)
            except Exception:
                break
            succ = []
            f = i.flow
            if f in ("ret", "ill", "bad"):
                pass
            elif f == "j":
                succ = [i.target]
            elif f == "jx":
                tg = (jump_tables or {}).get(pc)
                if tg is None:
                    unknown = True
                else:
                    succ = list(tg)
            elif f == "br":
                succ = [pc + i.n, i.target]
            elif f == "loop":
                succ = [pc + i.n, i.target]
                loops.append((pc + i.n, i.target))
            elif f == "call" and i.mn == "call0":
                succ = [i.target]
            else:
                succ = [pc + i.n]
            insns[pc] = (i, succ)
            work.extend(succ[1:] if f not in ("j", "jx") else succ)
            if f in ("ret", "ill", "bad", "j", "jx"):
                break
            if f == "call" and i.mn == "call0":
                work.append(i.target)
                break
            pc = pc + i.n
    # loop back edges: the instruction ending at LEND also continues at LBEG
    for beg, end in loops:
        for pc, (i, succ) in insns.items():
            if pc + i.n == end and i.flow not in ("ret", "j", "jx", "ill", "bad") and beg not in succ:
                succ.append(beg)
    return insns, unknown


def live_in(insns, entry):
    """Registers (bit mask over a0..a15) read before written on some path from entry."""
    live = {pc: 0 for pc in insns}
    order = sorted(insns, reverse=True)
    changed = True
    while changed:
        changed = False
        for pc in order:
            i, succ = insns[pc]
            out = 0
            for s in succ:
                out |= live.get(s, 0)
            v = i.uses | (out & ~i.defs)
            if v != live[pc]:
                live[pc] = v
                changed = True
    return live.get(entry, 0)
