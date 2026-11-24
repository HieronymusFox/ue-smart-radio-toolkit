# whal.S - functions of module WHAL; one section per function (.text.o<stock address>), placed by athwlan.ld

# ---- whal_bmiss_setup_ram  (code 0x923f74, data view 0x523f74, 32 bytes)  found by: pointer in data
#      module WHAL; name confidence medium; replacement of slot 0x054
    .section .text.o523f74, "ax", @progbits
    .balign 4
    .global whal_bmiss_setup_ram
    .type whal_bmiss_setup_ram, @function
whal_bmiss_setup_ram:
    entry   a1, 32
    mov.n   a12, a4
    mov.n   a11, a3
    mov.n   a10, a2
    bnez.n  a4, .Lb_523f8a
    memw
    L32R    a9, lit_503288
    movi.n  a8, 0
    s32i    a8, a9, 0x30c
.Lb_523f8a:
    L32R    a8, lit_503bb0
    l32i.n  a8, a8, 48
    callx8  a8
    retw.n
    .size whal_bmiss_setup_ram, . - whal_bmiss_setup_ram

# ---- whal_int_enable_wrap  (code 0x923f94, data view 0x523f94, 72 bytes)  found by: pointer in data
#      module WHAL; name confidence high; RAM wrapper slot 0x84; adds bit 0x8000 (IMR_S2 bit 30)
    .section .text.o523f94, "ax", @progbits
    .balign 4
    .global whal_int_enable_wrap
    .type whal_int_enable_wrap, @function
whal_int_enable_wrap:
    entry   a1, 32
    L32R    a8, lit_503bb0
    mov.n   a10, a2
    l32i.n  a3, a8, 0
    l32i.n  a8, a8, 16
    l32i    a3, a3, 0x1a0
    callx8  a8
    mov.n   a9, a10
    L32R    a12, lit_50333c
    bbci    a2, 15, .Lb_523fd8
    L32R    a14, lit_503bb4
    L32R    a8, lit_503bb8
    L32R    a13, lit_503bbc
    memw
    l32i    a15, a13, 0x2ac
    memw
    or      a15, a15, a8
    s32i    a15, a13, 0x2ac
    l32i.n  a11, a3, 0
    or      a9, a10, a12
    or      a11, a11, a14
    memw
    s32i    a11, a13, 0x2a0
    s32i.n  a11, a3, 0
    s32i.n  a9, a3, 16
.Lb_523fd8:
    mov.n   a2, a9
    retw.n
    .size whal_int_enable_wrap, . - whal_int_enable_wrap

# ---- whal_int_disable_wrap  (code 0x923fdc, data view 0x523fdc, 89 bytes)  found by: pointer in data
#      module WHAL; name confidence high; RAM wrapper slot 0x80
    .section .text.o523fdc, "ax", @progbits
    .balign 4
    .global whal_int_disable_wrap
    .type whal_int_disable_wrap, @function
whal_int_disable_wrap:
    entry   a1, 32
    L32R    a8, lit_503bb0
    mov.n   a10, a2
    l32i.n  a3, a8, 0
    l32i.n  a8, a8, 20
    l32i    a3, a3, 0x1a0
    callx8  a8
    mov.n   a9, a10
    bbci    a2, 15, .Lb_524031
    movi.n  a15, 0
    L32R    a13, lit_503bb4
    L32R    a11, lit_503bc4
    memw
    L32R    a9, lit_503bc8
    L32R    a12, lit_503bbc
    and     a9, a10, a9
    l32i    a8, a12, 0x2ac
    memw
    and     a8, a8, a11
    s32i    a8, a12, 0x2ac
    l32i.n  a11, a3, 0
    s32i.n  a9, a3, 16
    L32R    a14, lit_503bc0
    or      a13, a11, a13
    and     a11, a11, a14
    memw
    l32i    a14, a12, 0x2ac
    memw
    movnez  a11, a13, a14
    s32i    a11, a12, 0x2a0
    s32i.n  a11, a3, 0
.Lb_524031:
    mov.n   a2, a9
    retw.n
    .size whal_int_disable_wrap, . - whal_int_disable_wrap

# ---- whal_intr_get_pending_ram  (code 0x924038, data view 0x524038, 468 bytes)  found by: pointer in data
#      module WHAL; name confidence high; replacement of slot 0x088
    .section .text.o524038, "ax", @progbits
    .balign 4
    .global whal_intr_get_pending_ram
    .type whal_intr_get_pending_ram, @function
whal_intr_get_pending_ram:
    entry   a1, 48
    L32R    a4, lit_503bbc
    L32R    a12, lit_503bb0
    L32R    a9, lit_503bcc
    l32i.n  a12, a12, 0
    L32R    a8, lit_503bd0
    l32i    a12, a12, 0x1a0
    memw
    l32i    a8, a8, 0x320
    movi.n  a10, 0
    and     a10, a8, a9
    bnone   a8, a9, .Lb_524063
    memw
    l32i    a3, a4, 0x2c0
    j       .Lb_524069
.Lb_524063:
    memw
    l32i    a3, a4, 0x280
.Lb_524069:
    movi.n  a9, 0
    bnei    a3, -1, .Lb_52407a
    memw
    s32i    a3, a4, 0x280
    s32i.n  a9, a2, 0
    mov.n   a2, a9
    retw.n
.Lb_52407a:
    bnez.n  a10, .Lb_52409d
    memw
    l32i    a10, a4, 0x284
    memw
    l32i    a7, a4, 0x288
    memw
    l32i    a5, a4, 0x28c
    memw
    l32i    a6, a4, 0x298
    memw
    s32i    a3, a4, 0x280
    j       .Lb_5240b5
.Lb_52409d:
    memw
    l32i    a10, a4, 0x2c4
    memw
    l32i    a7, a4, 0x2c8
    memw
    l32i    a5, a4, 0x2cc
    memw
    l32i    a6, a4, 0x2d8
.Lb_5240b5:
    s32i.n  a12, a1, 4
    l32i.n  a13, a12, 0
    L32R    a14, lit_5031e8
    movi.n  a14, 0
    memw
    l32i    a11, a4, 0x2a4
    memw
    and     a10, a11, a10
    s32i.n  a10, a1, 12
    l32i    a8, a4, 0x2a8
    and     a3, a13, a3
    and     a7, a8, a7
    memw
    l32i    a15, a4, 0x2ac
    memw
    and     a5, a15, a5
    l32i    a13, a4, 0x2b8
    s32i.n  a9, a2, 0
    and     a6, a13, a6
    bbci    a3, 19, .Lb_52410a
    L32R    a10, lit_503bd4
    L32R    a8, lit_5031e8
    mov.n   a11, a3
    l32i    a8, a8, 0x1b0
    mov.n   a12, a5
    callx8  a8
    l32i.n  a10, a1, 12
    l32i.n  a12, a1, 4
    l32i.n  a14, a2, 0
    movi    a15, 0x200
    or      a14, a14, a15
    s32i.n  a14, a2, 0
.Lb_52410a:
    movi.n  a11, 4
    movi.n  a13, 16
    movi.n  a8, 7
    bnone   a8, a3, .Lb_524118
    or      a14, a14, a11
    s32i.n  a14, a2, 0
.Lb_524118:
    movi.n  a11, 32
    bbci    a3, 4, .Lb_524124
    movi.n  a9, 8
    or      a14, a14, a9
    s32i.n  a14, a2, 0
.Lb_524124:
    L32R    a9, lit_503438
    L32R    a15, lit_5034cc
    bbci    a3, 5, .Lb_524132
    or      a14, a14, a9
    s32i.n  a14, a2, 0
.Lb_524132:
    bnone   a15, a3, .Lb_524160
    extui   a9, a10, 16, 5
    l16ui   a8, a12, 4
    extui   a15, a10, 0, 5
    or      a8, a8, a15
    or      a8, a8, a9
    movi.n  a15, 2
    or      a15, a14, a15
    extui   a9, a7, 0, 5
    or      a8, a8, a9
    s32i.n  a15, a2, 0
    extui   a9, a7, 16, 5
    or      a8, a8, a9
    extui   a9, a5, 0, 5
    or      a8, a8, a9
    s16i    a8, a12, 4
.Lb_524160:
    L32R    a8, lit_503bb4
    movi    a12, 128
    and     a10, a3, a8
    bnone   a3, a8, .Lb_524176
    bbci    a5, 24, .Lb_524176
    l32i.n  a9, a2, 0
    or      a9, a9, a12
    s32i.n  a9, a2, 0
.Lb_524176:
    beqz.n  a10, .Lb_5241a4
    s32i.n  a13, a1, 0
    s32i.n  a11, a1, 8
    bbci    a5, 30, .Lb_5241a4
    memw
    L32R    a10, lit_503bd8
    L32R    a11, lit_503bdc
    L32R    a8, lit_5031e8
    L32R    a12, lit_503bac
    l32i    a8, a8, 0x1b0
    l32i.n  a12, a12, 0
    callx8  a8
    l32i.n  a11, a1, 8
    L32R    a10, lit_50333c
    l32i.n  a9, a2, 0
    l32i.n  a13, a1, 0
    or      a9, a9, a10
    s32i.n  a9, a2, 0
.Lb_5241a4:
    bbci    a3, 28, .Lb_5241be
    l32i.n  a14, a2, 0
    bbsi    a6, 7, .Lb_5241b9
    movi.n  a9, 1
    bbci    a6, 0, .Lb_5241fe
    mov.n   a11, a9
    j       .Lb_5241b9
.Lb_5241b6:
    movi    a11, 0x100
.Lb_5241b9:
    or      a12, a14, a11
    s32i.n  a12, a2, 0
.Lb_5241be:
    bbci    a3, 18, .Lb_5241d3
    memw
    l32i    a13, a4, 0x208
    bbci    a13, 2, .Lb_5241d3
    l32i.n  a14, a2, 0
    movi.n  a15, 64
    or      a14, a14, a15
    s32i.n  a14, a2, 0
.Lb_5241d3:
    bbci    a3, 17, .Lb_5241e0
    l32i.n  a8, a2, 0
    movi    a9, 0x400
    or      a8, a8, a9
    s32i.n  a8, a2, 0
.Lb_5241e0:
    bbci    a3, 30, .Lb_5241ed
    L32R    a11, lit_503340
    l32i.n  a10, a2, 0
    or      a10, a10, a11
    s32i.n  a10, a2, 0
.Lb_5241ed:
    bbci    a3, 12, .Lb_5241fa
    L32R    a13, lit_50329c
    l32i.n  a12, a2, 0
    or      a12, a12, a13
    s32i.n  a12, a2, 0
.Lb_5241fa:
    movi.n  a2, 1
    retw.n
.Lb_5241fe:
    bbsi    a6, 2, .Lb_524207
    bbci    a6, 16, .Lb_5241b6
    L32R    a13, lit_5037d0
.Lb_524207:
    mov.n   a11, a13
    j       .Lb_5241b9
    .size whal_intr_get_pending_ram, . - whal_intr_get_pending_ram

# ---- whal_tx_power_adjust  (code 0x924238, data view 0x524238, 71 bytes)  found by: call
#      module WHAL; name confidence medium; helper of 0x524424; writes 0x2a26c
    .section .text.o524238, "ax", @progbits
    .balign 4
    .global whal_tx_power_adjust
    .type whal_tx_power_adjust, @function
whal_tx_power_adjust:
    entry   a1, 32
    memw
    L32R    a8, lit_503be0
    L32R    a5, lit_503bb0
    l32i    a8, a8, 0x334
    l16ui   a4, a5, 60
    extui   a8, a8, 0, 8
    sub     a4, a4, a8
    s32i    a4, a5, 64
    L32R    a3, lit_503be4
    slli    a4, a4, 4
    movi    a5, 0x3f0
    memw
    l32i    a2, a3, 108
    memw
    and     a2, a2, a5
    sub     a2, a2, a4
    movi    a5, 0xfffffc0f
    l32i    a4, a3, 108
    memw
    and     a4, a4, a5
    or      a2, a2, a4
    s32i    a2, a3, 108
    retw.n
    .size whal_tx_power_adjust, . - whal_tx_power_adjust

# ---- whal_mode_regs_ram  (code 0x924280, data view 0x524280, 284 bytes)  found by: pointer in data
#      module WHAL; name confidence medium; replacement of slot 0x06c
    .section .text.o524280, "ax", @progbits
    .balign 4
    .global whal_mode_regs_ram
    .type whal_mode_regs_ram, @function
whal_mode_regs_ram:
    entry   a1, 32
    mov.n   a11, a3
    mov.n   a10, a2
    movi.n  a13, 1
    l8ui    a12, a3, 3
    movi.n  a9, 1
    beqi    a12, 1, .Lb_524296
    beqi    a12, 3, .Lb_524296
    movi.n  a9, 0
.Lb_524296:
    bnez.n  a9, .Lb_52429d
    beqi    a12, 2, .Lb_52429d
    movi.n  a13, 0
.Lb_52429d:
    L32R    a5, lit_503bb0
    l32i.n  a2, a5, 0
    l32i    a2, a2, 0x19c
    extui   a3, a13, 0, 8
    l32i.n  a2, a2, 0
    slli    a8, a3, 6
    add.n   a2, a2, a8
    movi    a8, 172
    add.n   a2, a2, a8
    l32i.n  a8, a5, 4
    mov.n   a12, a4
    callx8  a8
    l8ui    a9, a2, 41
    L32R    a6, lit_503be4
    beqz.n  a9, .Lb_5242e1
    L32R    a12, lit_503bec
    slli    a8, a9, 19
    L32R    a11, lit_503be8
    memw
    l32i    a10, a6, 116
    memw
    and     a10, a10, a11
    and     a8, a8, a12
    or      a8, a8, a10
    s32i    a8, a6, 116
.Lb_5242e1:
    beqz    a4, .Lb_52437f
    memw
    movi.n  a10, -4
    l8ui    a15, a2, 40
    L32R    a8, lit_503bf0
    extui   a15, a15, 0, 2
    l32i    a9, a8, 0x24c
    memw
    and     a9, a9, a10
    or      a15, a15, a9
    s32i    a15, a8, 0x24c
    l32i.n  a9, a5, 56
    l8ui    a11, a2, 42
    extui   a14, a9, 3, 1
    beqz    a14, .Lb_52436c
    L32R    a12, lit_503c00
    L32R    a13, lit_503bfc
    L32R    a7, lit_503bf8
    movi.n  a10, 0
    L32R    a9, lit_503bf4
    movi    a14, 11
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a14, .Lb_52436a
    .end transform
    add.n   a14, a2, a10
    addi.n  a4, a9, 4
    addi.n  a10, a10, 1
    addi.n  a9, a9, 8
    or      a4, a4, a12
    l8ui    a8, a14, 43
    memw
    extui   a8, a8, 0, 4
    l32i.n  a15, a4, 0
    memw
    add.n   a11, a11, a8
    and     a15, a15, a13
    slli    a8, a11, 12
    and     a8, a8, a7
    or      a15, a15, a8
    s32i.n  a15, a4, 0
    l8ui    a14, a14, 43
    or      a4, a9, a12
    extui   a14, a14, 4, 4
    memw
    add.n   a11, a11, a14
    slli    a8, a11, 12
    l32i.n  a15, a4, 0
    memw
    and     a8, a8, a7
    and     a15, a15, a13
    or      a15, a15, a8
    s32i.n  a15, a4, 0
.Lb_52436a:
    l32i.n  a9, a5, 56
.Lb_52436c:
    bbsi    a9, 4, .Lb_52437f
    memw
    L32R    a9, lit_503440
    l32i.n  a8, a6, 8
    memw
    and     a8, a8, a9
    s32i.n  a8, a6, 8
.Lb_52437f:
    beqz.n  a3, .Lb_52439a
    l8ui    a10, a2, 38
    bnez.n  a10, .Lb_52439a
    movi.n  a13, 16
    L32R    a12, lit_503be0
    memw
    l32i    a11, a12, 0x3dc
    memw
    or      a11, a11, a13
    s32i    a11, a12, 0x3dc
.Lb_52439a:
    retw.n
    .size whal_mode_regs_ram, . - whal_mode_regs_ram

# ---- whal_txq_reinit_ram  (code 0x92439c, data view 0x52439c, 28 bytes)  found by: pointer in data
#      module WHAL; name confidence high; replacement of slot 0x18c
    .section .text.o52439c, "ax", @progbits
    .balign 4
    .global whal_txq_reinit_ram
    .type whal_txq_reinit_ram, @function
whal_txq_reinit_ram:
    entry   a1, 32
    L32R    a8, lit_503bb0
    l32i.n  a8, a8, 8
    mov.n   a10, a2
    callx8  a8
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 0x190
    movi.n  a10, 0
    callx8  a8
    retw.n
    .size whal_txq_reinit_ram, . - whal_txq_reinit_ram

# ---- whal_beacon_reset_ram  (code 0x9243b8, data view 0x5243b8, 46 bytes)  found by: pointer in data
#      module WHAL; name confidence medium; replacement of slot 0x050
    .section .text.o5243b8, "ax", @progbits
    .balign 4
    .global whal_beacon_reset_ram
    .type whal_beacon_reset_ram, @function
whal_beacon_reset_ram:
    entry   a1, 32
    L32R    a8, lit_503bb0
    mov.n   a10, a2
    l32i.n  a2, a8, 0
    l32i.n  a8, a8, 40
    l32i    a2, a2, 0x198
    callx8  a8
    l32i    a9, a2, 76
    beqz.n  a9, .Lb_5243e4
    memw
    L32R    a11, lit_503288
    L32R    a10, lit_503a70
    L32R    a12, lit_503c04
    and     a10, a9, a10
    or      a10, a10, a12
    s32i    a10, a11, 0x30c
.Lb_5243e4:
    retw.n
    .size whal_beacon_reset_ram, . - whal_beacon_reset_ram

# ---- whal_mib_intr_ram  (code 0x9243e8, data view 0x5243e8, 57 bytes)  found by: pointer in data
#      module WHAL; name confidence high; replacement of slot 0x004
    .section .text.o5243e8, "ax", @progbits
    .balign 4
    .global whal_mib_intr_ram
    .type whal_mib_intr_ram, @function
whal_mib_intr_ram:
    entry   a1, 32
    L32R    a8, lit_503bb0
    l32i.n  a8, a8, 12
    callx8  a8
    L32R    a10, lit_503288
    memw
    l32i    a9, a10, 0x308
    memw
    l32i    a11, a10, 0x304
    extui   a12, a11, 31, 1
    bbci    a11, 31, .Lb_524413
    bbsi    a9, 1, .Lb_524413
    memw
    movi.n  a13, 1
    s32i    a13, a10, 0x308
.Lb_524413:
    memw
    L32R    a15, lit_503bbc
    L32R    a14, lit_503438
    s32i    a14, a15, 0x280
    retw.n
    .size whal_mib_intr_ram, . - whal_mib_intr_ram

# ---- whal_set_tx_power_ram  (code 0x924424, data view 0x524424, 111 bytes)  found by: pointer in data
#      module WHAL; name confidence high; replacement of slot 0x058
    .section .text.o524424, "ax", @progbits
    .balign 4
    .global whal_set_tx_power_ram
    .type whal_set_tx_power_ram, @function
whal_set_tx_power_ram:
    entry   a1, 32
    mov.n   a11, a3
    L32R    a3, lit_503bb0
    mov.n   a10, a2
    l32i.n  a8, a3, 32
    mov.n   a12, a4
    callx8  a8
    l8ui    a9, a2, 3
    l8ui    a10, a3, 52
    beqi    a9, 1, .Lb_524444
    beqi    a9, 3, .Lb_524444
    bnei    a9, 2, .Lb_524453
.Lb_524444:
    l16ui   a9, a4, 0
    slli    a10, a10, 24
    srai    a10, a10, 24
    sub     a9, a9, a10
    s16i    a9, a4, 0
.Lb_524453:
    memw
    L32R    a10, lit_503be0
    L32R    a12, lit_503c08
    l32i    a11, a10, 0x334
    movi.n  a13, 0
    bne     a11, a12, .Lb_524483
    s32i    a13, a3, 64
    memw
    s32i    a13, a10, 0x334
    memw
    s32i    a13, a10, 0x338
    L32R    a14, lit_503be4
    memw
    s32i.n  a13, a14, 52
    memw
    s32i.n  a13, a14, 56
    j       .Lb_524486
.Lb_524483:
    call8   whal_tx_power_adjust
.Lb_524486:
    l32i    a8, a3, 64
    l16ui   a15, a4, 0
    add.n   a15, a15, a8
    s16i    a15, a4, 0
    retw.n
    .size whal_set_tx_power_ram, . - whal_set_tx_power_ram

# ---- whal_get_noise_floor_const  (code 0x924494, data view 0x524494, 8 bytes)  found by: pointer in data
#      module WHAL; name confidence high; replacement of slot 0x130; returns -96
    .section .text.o524494, "ax", @progbits
    .balign 4
    .global whal_get_noise_floor_const
    .type whal_get_noise_floor_const, @function
whal_get_noise_floor_const:
    entry   a1, 32
    movi    a2, -96
    retw.n
    .size whal_get_noise_floor_const, . - whal_get_noise_floor_const

# ---- whal_set_power_mode_wrap  (code 0x92449c, data view 0x52449c, 50 bytes)  found by: pointer in data
#      module WHAL; name confidence high; RAM wrapper of hal slot 0xc8; clears MAC_SLEEP_CONTROL and spins on 0x40c4 bit 2 for modes 1,2
    .section .text.o52449c, "ax", @progbits
    .balign 4
    .global whal_set_power_mode_wrap
    .type whal_set_power_mode_wrap, @function
whal_set_power_mode_wrap:
    entry   a1, 32
    mov.n   a10, a2
    addi.n  a8, a2, -1
    bgeui   a8, 2, .Lb_5244c2
    memw
    L32R    a9, lit_503288
    movi.n  a13, 0
    s32i    a13, a9, 0x2cc
    movi.n  a12, 4
    memw
    l32i    a11, a9, 0x2cc
.Lb_5244b9:
    memw
    l32i    a14, a9, 0x2c4
    bbsi    a14, 2, .Lb_5244b9
.Lb_5244c2:
    L32R    a8, lit_503bb0
    l32i.n  a8, a8, 44
    callx8  a8
    mov.n   a2, a10
    retw.n
    .size whal_set_power_mode_wrap, . - whal_set_power_mode_wrap

# ---- whal_install_ram_slots  (code 0x9244d0, data view 0x5244d0, 205 bytes)  found by: call
#      module WHAL; name confidence high; stores the 12 replacements and saves the ROM pointers at 0x510418
    .section .text.o5244d0, "ax", @progbits
    .balign 4
    .global whal_install_ram_slots
    .type whal_install_ram_slots, @function
whal_install_ram_slots:
    entry   a1, 32
    L32R    a4, lit_503bb0
    L32R    a10, lit_503c0c
    s32i.n  a2, a4, 0
    l32i    a11, a2, 0x19c
    extui   a9, a3, 8, 8
    l32i.n  a11, a11, 0
    L32R    a2, lit_50328c
    l8ui    a11, a11, 29
    l32i.n  a8, a2, 0
    slli    a11, a11, 24
    srai    a11, a11, 24
    s8i     a11, a4, 52
    l32i    a8, a8, 104
    s32i.n  a9, a4, 56
    callx8  a8
    L32R    a14, lit_503c18
    L32R    a8, lit_503c14
    l32i.n  a13, a2, 0
    L32R    a10, lit_503c10
    l32i    a11, a13, 108
    s32i.n  a11, a4, 4
    s32i    a10, a13, 108
    l32i    a9, a13, 88
    L32R    a11, lit_503c1c
    s32i.n  a9, a4, 32
    L32R    a9, lit_503c20
    s32i    a8, a13, 88
    l32i    a15, a13, 0x18c
    s32i.n  a15, a4, 8
    s32i    a14, a13, 0x18c
    l32i.n  a12, a13, 4
    L32R    a15, lit_503c24
    s32i.n  a12, a4, 12
    L32R    a12, lit_503c28
    s32i.n  a11, a13, 4
    l32i    a10, a13, 84
    s32i.n  a10, a4, 48
    s32i    a9, a13, 84
    l32i    a8, a13, 132
    L32R    a10, lit_503c2c
    s32i.n  a8, a4, 16
    L32R    a8, lit_503c30
    s32i    a15, a13, 132
    l32i    a14, a13, 128
    s32i.n  a14, a4, 20
    s32i    a12, a13, 128
    l32i    a11, a13, 136
    L32R    a14, lit_503c34
    s32i.n  a11, a4, 24
    L32R    a11, lit_503c38
    s32i    a10, a13, 136
    l32i    a9, a13, 140
    L32R    a10, lit_503c3c
    s32i.n  a9, a4, 28
    s32i    a8, a13, 140
    l32i    a15, a13, 0x130
    s32i.n  a15, a4, 36
    s32i    a14, a13, 0x130
    l32i    a12, a13, 80
    s32i.n  a12, a4, 40
    s32i    a11, a13, 80
    L32R    a9, lit_503c40
    L32R    a8, lit_503288
    L32R    a12, lit_503c44
    memw
    l32i    a15, a8, 0x310
    memw
    l32i    a14, a13, 200
    and     a15, a15, a10
    or      a15, a15, a9
    s32i    a15, a8, 0x310
    s32i.n  a14, a4, 44
    s32i    a12, a13, 200
    retw.n
    .size whal_install_ram_slots, . - whal_install_ram_slots

# ---- whal_board_data_fixup  (code 0x9245a0, data view 0x5245a0, 65 bytes)  found by: pointer in data
#      module WHAL; name confidence low; registered through slot 0x068
    .section .text.o5245a0, "ax", @progbits
    .balign 4
    .global whal_board_data_fixup
    .type whal_board_data_fixup, @function
whal_board_data_fixup:
    entry   a1, 32
    L32R    a5, lit_503bb0
    l16ui   a6, a3, 0
    l8ui    a4, a5, 52
    s16i    a6, a5, 60
    slli    a4, a4, 24
    srai    a4, a4, 24
    beqz.n  a4, .Lb_5245df
    l8ui    a2, a2, 3
    movi    a8, 7
    beqi    a2, 1, .Lb_5245c6
    beqi    a2, 3, .Lb_5245c6
    bnei    a2, 2, .Lb_5245df
.Lb_5245c6:
    addi    a2, a3, 16
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a8, .Lb_5245df
    .end transform
    l8ui    a9, a5, 52
    l16ui   a10, a2, 0
    slli    a9, a9, 24
    srai    a9, a9, 24
    add.n   a9, a9, a10
    s16i    a9, a2, 0
    addi.n  a2, a2, 2
.Lb_5245df:
    retw.n
    .size whal_board_data_fixup, . - whal_board_data_fixup
