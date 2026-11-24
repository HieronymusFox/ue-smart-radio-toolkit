# fwsrc.inc - constants and macros of the AR6002 firmware source (LITBASE-relative L32R)

    .set FWDATA_BASE, 0x502400      # where .fwdata is linked (athwlan.ld asserts it)
    .set LITBASE, 0x52f000          # the ROM sets LITBASE to 0x52f001 at 0x4e0199 (bit 0 = enable)
    .set LITPAGE, LITBASE - 0x40000 # extended L32R reads LITPAGE + imm16*4 (0x4ef000..0x52effc)
    .set CODE_ALIAS, 0x400000       # instruction fetch view = data view + 0x400000

# L32R reg, literal_label
#   The core runs with Extended L32R enabled, so the instruction reads the word at
#   LITPAGE + imm16*4 and not PC-relative as the assembler assumes. The macro writes the
#   instruction (op0 = 1, t = reg, imm16) with imm16 computed from the label's offset inside
#   .fwdata, so the field follows the literal when anything moves. Every literal must be a
#   word-aligned label inside .fwdata (the build script checks the lit_* symbols after linking).
    .macro L32R reg, lit
    .irp n, 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
    .ifc \reg, a\n
    .byte 0x01 | (\n << 4)
    .endif
    .endr
    .2byte ((\lit) - __fwdata_start + FWDATA_BASE - LITPAGE) >> 2
    .endm
