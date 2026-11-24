# rc.S - functions of module RC; one section per function (.text.o<stock address>), placed by athwlan.ld

# ---- rc_init  (code 0x91ddb0, data view 0x51ddb0, 115 bytes)  found by: call
#      module RC; name confidence high; allocates the 0x1c globals, registers 0x51e824 through hal+0x15c
    .section .text.o51ddb0, "ax", @progbits
    .balign 4
    .global rc_init
    .type rc_init, @function
rc_init:
    entry   a1, 32
    L32R    a3, lit_50387c
    l32i.n  a8, a3, 0
    L32R    a4, lit_5031e8
    bnez.n  a8, .Lb_51ddc8
    movi.n  a10, 0
    l32i.n  a8, a4, 16
    movi.n  a11, 28
    callx8  a8
    s32i.n  a10, a3, 0
.Lb_51ddc8:
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 0x15c
    L32R    a10, lit_503880
    callx8  a8
    l32i    a8, a4, 0x248
    L32R    a10, lit_503884
    callx8  a8
    mov.n   a10, a2
    movi.n  a11, 0
    call8   rc_cache_mode_rates
    mov.n   a10, a2
    movi.n  a11, 1
    call8   rc_cache_mode_rates
    mov.n   a10, a2
    movi.n  a11, 2
    call8   rc_cache_mode_rates
    mov.n   a10, a2
    movi.n  a11, 3
    call8   rc_cache_mode_rates
    movi.n  a9, 0
    addmi   a12, a2, 0x1300
    L32R    a11, lit_503560
    l32i.n  a10, a3, 0
    movi.n  a13, -1
    s16i    a13, a10, 8
    s16i    a13, a10, 20
    s16i    a11, a12, 40
    s16i    a11, a10, 22
    s8i     a9, a10, 10
    movi.n  a11, 1
    mov.n   a10, a2
    call8   rc_set_mode
    l32i.n  a14, a3, 0
    s32i.n  a2, a14, 24
    retw.n
    .size rc_init, . - rc_init

# ---- rc_cache_mode_rates  (code 0x91de24, data view 0x51de24, 81 bytes)  found by: call
#      module RC; name confidence low; per-mode byte pair at wlan+0x194+0x10*mode
    .section .text.o51de24, "ax", @progbits
    .balign 4
    .global rc_cache_mode_rates
    .type rc_cache_mode_rates, @function
rc_cache_mode_rates:
    entry   a1, 32
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 180
    mov.n   a10, a3
    callx8  a8
    l32i.n  a9, a10, 0
    movi.n  a14, 15
    blti    a9, 16, .Lb_51de3e
    j       .Lb_51de41
.Lb_51de3e:
    extui   a14, a9, 0, 16
.Lb_51de41:
    beqz.n  a14, .Lb_51de68
    movi    a13, 0x115
    movi.n  a9, 0
    slli    a12, a3, 4
    add.n   a12, a2, a12
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopnez a14, .Lb_51de65
    .end transform
    subx8   a11, a9, a9
    add.n   a15, a12, a9
    add.n   a15, a15, a13
    addx8   a11, a11, a10
    addi.n  a9, a9, 1
    l8ui    a11, a11, 64
    s8i     a11, a15, 128
    extui   a9, a9, 0, 16
.Lb_51de65:
    j       .Lb_51de6d
.Lb_51de68:
    slli    a12, a3, 4
    add.n   a12, a2, a12
.Lb_51de6d:
    addmi   a13, a12, 0x100
    s8i     a14, a13, 148
    retw.n
    .size rc_cache_mode_rates, . - rc_cache_mode_rates

# ---- rc_set_mode  (code 0x91de78, data view 0x51de78, 76 bytes)  found by: call
#      module RC; name confidence high; selects the rate table by mode (hal+0xb4)
    .section .text.o51de78, "ax", @progbits
    .balign 4
    .global rc_set_mode
    .type rc_set_mode, @function
rc_set_mode:
    entry   a1, 32
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 180
    mov.n   a10, a3
    callx8  a8
    L32R    a9, lit_50387c
    bnez.n  a10, .Lb_51de9f
    L32R    a12, lit_503888
    L32R    a13, lit_5032e0
    L32R    a11, lit_50388c
    memw
    l32i    a11, a11, 84
    memw
.Lb_51de9f:
    l32i.n  a9, a9, 0
    s32i.n  a10, a9, 4
    s32i    a3, a2, 0x190
    beqz.n  a3, .Lb_51deb1
    beqi    a3, 3, .Lb_51deb1
    l16si   a10, a9, 20
    j       .Lb_51deba
.Lb_51deb1:
    l16si   a10, a9, 20
    blti    a10, 4, .Lb_51debf
    addi    a10, a10, -4
.Lb_51deba:
    s16i    a10, a9, 8
    retw.n
.Lb_51debf:
    movi.n  a10, -1
    j       .Lb_51deba
    .size rc_set_mode, . - rc_set_mode

# ---- rc_get_fixed_rate  (code 0x91dec4, data view 0x51dec4, 13 bytes)  found by: call
#      module RC; name confidence medium; returns rc+0x08
    .section .text.o51dec4, "ax", @progbits
    .balign 4
    .global rc_get_fixed_rate
    .type rc_get_fixed_rate, @function
rc_get_fixed_rate:
    entry   a1, 32
    L32R    a2, lit_50387c
    l32i.n  a2, a2, 0
    l16si   a2, a2, 8
    retw.n
    .size rc_get_fixed_rate, . - rc_get_fixed_rate

# ---- rc_get_table  (code 0x91ded4, data view 0x51ded4, 12 bytes)  found by: call
#      module RC; name confidence high; returns rc+0x04
    .section .text.o51ded4, "ax", @progbits
    .balign 4
    .global rc_get_table
    .type rc_get_table, @function
rc_get_table:
    entry   a1, 32
    L32R    a2, lit_50387c
    l32i.n  a2, a2, 0
    l32i.n  a2, a2, 4
    retw.n
    .size rc_get_table, . - rc_get_table

# ---- rc_get_last_rate_index  (code 0x91dee0, data view 0x51dee0, 37 bytes)  found by: call
#      module RC; name confidence high; rc+0x00, +4 in the 5 GHz modes
    .section .text.o51dee0, "ax", @progbits
    .balign 4
    .global rc_get_last_rate_index
    .type rc_get_last_rate_index, @function
rc_get_last_rate_index:
    entry   a1, 32
    L32R    a3, lit_50387c
    l32i.n  a3, a3, 0
    l32i.n  a4, a3, 24
    l32i    a4, a4, 0x190
    beqz.n  a4, .Lb_51defd
    beqi    a4, 3, .Lb_51defd
    l8ui    a4, a3, 0
.Lb_51def5:
    slli    a2, a4, 24
    srai    a2, a2, 24
    retw.n
.Lb_51defd:
    l8ui    a4, a3, 0
    addi.n  a4, a4, 4
    j       .Lb_51def5
    .size rc_get_last_rate_index, . - rc_get_last_rate_index

# ---- rc_get_fixrates_mask  (code 0x91df08, data view 0x51df08, 18 bytes)  found by: call
#      module RC; name confidence high; returns wlan+0x1328
    .section .text.o51df08, "ax", @progbits
    .balign 4
    .global rc_get_fixrates_mask
    .type rc_get_fixrates_mask, @function
rc_get_fixrates_mask:
    entry   a1, 32
    L32R    a2, lit_50387c
    l32i.n  a2, a2, 0
    l32i.n  a2, a2, 24
    addmi   a2, a2, 0x1300
    l16ui   a2, a2, 40
    retw.n
    .size rc_get_fixrates_mask, . - rc_get_fixrates_mask

# ---- rc_set_fixed_rate  (code 0x91df1c, data view 0x51df1c, 51 bytes)  found by: call
#      module RC; name confidence high; command 0xf000
    .section .text.o51df1c, "ax", @progbits
    .balign 4
    .global rc_set_fixed_rate
    .type rc_set_fixed_rate, @function
rc_set_fixed_rate:
    entry   a1, 32
    L32R    a5, lit_50387c
    l32i.n  a5, a5, 0
    l8ui    a3, a2, 0
    l32i.n  a4, a5, 24
    slli    a3, a3, 24
    l32i    a4, a4, 0x190
    srai    a2, a3, 24
    beqz.n  a4, .Lb_51df3c
    beqi    a4, 3, .Lb_51df3c
    mov.n   a4, a2
    j       .Lb_51df42
.Lb_51df3c:
    blti    a2, 4, .Lb_51df4a
    addi    a4, a2, -4
.Lb_51df42:
    s16i    a4, a5, 8
    s16i    a2, a5, 20
    retw.n
.Lb_51df4a:
    movi.n  a4, -1
    j       .Lb_51df42
    .size rc_set_fixed_rate, . - rc_set_fixed_rate

# ---- rc_set_fixrates_mask  (code 0x91df50, data view 0x51df50, 21 bytes)  found by: call
#      module RC; name confidence high; command 0x34
    .section .text.o51df50, "ax", @progbits
    .balign 4
    .global rc_set_fixrates_mask
    .type rc_set_fixrates_mask, @function
rc_set_fixrates_mask:
    entry   a1, 32
    L32R    a4, lit_50387c
    l16ui   a3, a2, 0
    l32i.n  a4, a4, 0
    l32i.n  a4, a4, 24
    addmi   a4, a4, 0x1300
    s16i    a3, a4, 40
    retw.n
    .size rc_set_fixrates_mask, . - rc_set_fixrates_mask

# ---- rc_set_protection_rate  (code 0x91df68, data view 0x51df68, 13 bytes)  found by: call
#      module RC; name confidence medium; stores rc+0x0b
    .section .text.o51df68, "ax", @progbits
    .balign 4
    .global rc_set_protection_rate
    .type rc_set_protection_rate, @function
rc_set_protection_rate:
    entry   a1, 32
    L32R    a2, lit_50387c
    l32i.n  a2, a2, 0
    s8i     a3, a2, 11
    retw.n
    .size rc_set_protection_rate, . - rc_set_protection_rate

# ---- rc_retry_err_notify  (code 0x91df78, data view 0x51df78, 27 bytes)  found by: call
#      module RC; name confidence high; cmnos+0x28c when rc+0x12 is set
    .section .text.o51df78, "ax", @progbits
    .balign 4
    .global rc_retry_err_notify
    .type rc_retry_err_notify, @function
rc_retry_err_notify:
    entry   a1, 32
    L32R    a8, lit_50387c
    l32i.n  a8, a8, 0
    l8ui    a8, a8, 18
    beqz.n  a8, .Lb_51df91
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x28c
    extui   a10, a3, 0, 8
    callx8  a8
.Lb_51df91:
    retw.n
    .size rc_retry_err_notify, . - rc_retry_err_notify

# ---- rc_note_last_rate  (code 0x91df94, data view 0x51df94, 20 bytes)  found by: call
#      module RC; name confidence high; rc+0x00 = table index of a rate code
    .section .text.o51df94, "ax", @progbits
    .balign 4
    .global rc_note_last_rate
    .type rc_note_last_rate, @function
rc_note_last_rate:
    entry   a1, 32
    L32R    a4, lit_50387c
    l32i.n  a4, a4, 0
    l32i.n  a3, a4, 4
    add.n   a3, a3, a2
    l8ui    a3, a3, 4
    s8i     a3, a4, 0
    retw.n
    .size rc_note_last_rate, . - rc_note_last_rate

# ---- rc_set_retry_limits  (code 0x91dfa8, data view 0x51dfa8, 72 bytes)  found by: call
#      module RC; name confidence high; command 0x24
    .section .text.o51dfa8, "ax", @progbits
    .balign 4
    .global rc_set_retry_limits
    .type rc_set_retry_limits, @function
rc_set_retry_limits:
    entry   a1, 32
    l8ui    a5, a2, 2
    l8ui    a4, a2, 0
    bnez.n  a5, .Lb_51dfbf
    addi.n  a6, a4, -1
    movi.n  a3, 1
    movi.n  a5, 15
    moveqz  a5, a3, a6
    j       .Lb_51dfc1
.Lb_51dfbf:
    addi.n  a5, a5, 1
.Lb_51dfc1:
    L32R    a6, lit_50387c
    bnez.n  a4, .Lb_51dfce
    l32i.n  a8, a6, 0
    s8i     a5, a8, 12
    j       .Lb_51dfe6
.Lb_51dfce:
    bnei    a4, 1, .Lb_51dfd9
    l32i.n  a9, a6, 0
    s8i     a5, a9, 13
    j       .Lb_51dfe6
.Lb_51dfd9:
    bnei    a4, 2, .Lb_51dfe6
    l32i.n  a11, a6, 0
    l8ui    a10, a2, 1
    add.n   a10, a10, a11
    s8i     a5, a10, 14
.Lb_51dfe6:
    l32i.n  a13, a6, 0
    l8ui    a12, a2, 3
    s8i     a12, a13, 18
    retw.n
    .size rc_set_retry_limits, . - rc_set_retry_limits

# ---- rc_default_retry_limits  (code 0x91dff0, data view 0x51dff0, 42 bytes)  found by: call
#      module RC; name confidence high; 15, 1, 15 x4
    .section .text.o51dff0, "ax", @progbits
    .balign 4
    .global rc_default_retry_limits
    .type rc_default_retry_limits, @function
rc_default_retry_limits:
    entry   a1, 32
    movi.n  a3, 0
    L32R    a4, lit_50387c
    movi.n  a2, 4
    l32i.n  a8, a4, 0
    movi.n  a6, 15
    s8i     a6, a8, 12
    l32i.n  a7, a4, 0
    movi    a5, 1
    s8i     a5, a7, 13
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a2, .Lb_51e018
    .end transform
    l32i.n  a10, a4, 0
    addi.n  a9, a3, 1
    add.n   a10, a10, a3
    s8i     a6, a10, 14
    extui   a3, a9, 0, 8
.Lb_51e018:
    retw.n
    .size rc_default_retry_limits, . - rc_default_retry_limits

# ---- rc_protection_rate_code  (code 0x91e01c, data view 0x51e01c, 43 bytes)  found by: call
#      module RC; name confidence high; code of table entry rc+0x0b
    .section .text.o51e01c, "ax", @progbits
    .balign 4
    .global rc_protection_rate_code
    .type rc_protection_rate_code, @function
rc_protection_rate_code:
    entry   a1, 32
    mov.n   a4, a2
    bnez.n  a2, .Lb_51e034
    L32R    a9, lit_503604
    L32R    a8, lit_503890
    L32R    a3, lit_503894
    memw
    l32i.n  a3, a3, 0
    memw
.Lb_51e034:
    L32R    a2, lit_50387c
    l32i.n  a2, a2, 0
    l8ui    a2, a2, 11
    subx8   a2, a2, a2
    addx8   a2, a2, a4
    l8ui    a2, a2, 62
    retw.n
    .size rc_protection_rate_code, . - rc_protection_rate_code

# ---- rc_clear_valid_mask  (code 0x91e048, data view 0x51e048, 9 bytes)  found by: call
#      module RC; name confidence high; R+0x24 = 0
    .section .text.o51e048, "ax", @progbits
    .balign 4
    .global rc_clear_valid_mask
    .type rc_clear_valid_mask, @function
rc_clear_valid_mask:
    entry   a1, 32
    movi.n  a3, 0
    s32i.n  a3, a2, 36
    retw.n
    .size rc_clear_valid_mask, . - rc_clear_valid_mask

# ---- rc_set_valid_rate_bit  (code 0x91e054, data view 0x51e054, 58 bytes)  found by: call
#      module RC; name confidence high; sets or clears one bit of R+0x24
    .section .text.o51e054, "ax", @progbits
    .balign 4
    .global rc_set_valid_rate_bit
    .type rc_set_valid_rate_bit, @function
rc_set_valid_rate_bit:
    entry   a1, 32
    movi.n  a13, -1
    l8ui    a5, a2, 40
    movi.n  a11, 1
    extui   a7, a3, 0, 8
    ssl     a7
    sll     a11, a11
    bltu    a7, a5, .Lb_51e07c
    L32R    a9, lit_503890
    L32R    a10, lit_503604
    L32R    a8, lit_503898
    memw
    l32i    a8, a8, 100
    memw
.Lb_51e07c:
    l32i.n  a12, a2, 36
    xor     a13, a11, a13
    or      a11, a11, a12
    and     a12, a12, a13
    moveqz  a11, a12, a4
    s32i.n  a11, a2, 36
    retw.n
    .size rc_set_valid_rate_bit, . - rc_set_valid_rate_bit

# ---- rc_next_rate_up  (code 0x91e090, data view 0x51e090, 118 bytes)  found by: call
#      module RC; name confidence high; loop over the table: slowest supported rate faster than the given one
    .section .text.o51e090, "ax", @progbits
    .balign 4
    .global rc_next_rate_up
    .type rc_next_rate_up, @function
rc_next_rate_up:
    entry   a1, 32
    l8ui    a9, a3, 0
    L32R    a10, lit_50387c
    addi.n  a12, a9, -1
    extui   a12, a12, 0, 8
    subx8   a11, a12, a12
    addx8   a11, a11, a3
    l16ui   a11, a11, 56
    bnez.n  a7, .Lb_51e0af
    L32R    a10, lit_503560
    j       .Lb_51e0b4
.Lb_51e0af:
    l32i.n  a10, a10, 0
    l16ui   a10, a10, 22
.Lb_51e0b4:
    beqz.n  a9, .Lb_51e0f4
    movi.n  a7, 1
    movi.n  a14, 0
    movi.n  a2, 0
    subx8   a13, a5, a5
    addx8   a13, a13, a3
    l32i    a5, a4, 36
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopnez a9, .Lb_51e0f1
    .end transform
    ssl     a2
    sll     a4, a7
    bnone   a5, a4, .Lb_51e0ec
    bnone   a10, a4, .Lb_51e0ec
    l16ui   a15, a13, 56
    subx8   a4, a2, a2
    addx8   a4, a4, a3
    l16ui   a4, a4, 56
    bgeu    a15, a4, .Lb_51e0ec
    blt     a11, a4, .Lb_51e0ec
    mov.n   a11, a4
    mov.n   a12, a2
    movi.n  a14, 1
.Lb_51e0ec:
    addi.n  a2, a2, 1
    extui   a2, a2, 0, 8
.Lb_51e0f1:
    j       .Lb_51e0f6
.Lb_51e0f4:
    movi.n  a14, 0
.Lb_51e0f6:
    beqz.n  a14, .Lb_51e0ff
    movi.n  a2, 1
    s8i     a12, a6, 0
    retw.n
.Lb_51e0ff:
    movi.n  a2, 0
    s8i     a2, a6, 0
    retw.n
    .size rc_next_rate_up, . - rc_next_rate_up

# ---- rc_set_mgmt_rate  (code 0x91e108, data view 0x51e108, 82 bytes)  found by: call
#      module RC; name confidence high; R+0x58 / R+0x59
    .section .text.o51e108, "ax", @progbits
    .balign 4
    .global rc_set_mgmt_rate
    .type rc_set_mgmt_rate, @function
rc_set_mgmt_rate:
    entry   a1, 48
    L32R    a2, lit_50387c
    l32i.n  a2, a2, 0
    l32i.n  a2, a2, 4
    l8ui    a9, a2, 62
    s8i     a9, a3, 88
    l8ui    a8, a2, 63
    or      a8, a8, a9
    s8i     a8, a3, 89
    beqz.n  a4, .Lb_51e158
    l32i.n  a8, a3, 36
    bbsi    a8, 0, .Lb_51e158
    movi.n  a10, 0
    mov.n   a11, a2
    mov.n   a12, a3
    movi.n  a13, 0
    mov.n   a14, a1
    movi.n  a15, 0
    call8   rc_next_rate_up
    l8ui    a10, a1, 0
    subx8   a10, a10, a10
    addx8   a10, a10, a2
    l8ui    a10, a10, 62
    s8i     a10, a3, 88
    l8ui    a9, a1, 0
    subx8   a9, a9, a9
    addx8   a9, a9, a2
    l8ui    a9, a9, 63
    or      a9, a9, a10
    s8i     a9, a3, 89
.Lb_51e158:
    retw.n
    .size rc_set_mgmt_rate, . - rc_set_mgmt_rate

# ---- rc_tries_and_options  (code 0x91e15c, data view 0x51e15c, 129 bytes)  found by: call
#      module RC; name confidence high; try count and option bits by frame flags
    .section .text.o51e15c, "ax", @progbits
    .balign 4
    .global rc_tries_and_options
    .type rc_tries_and_options, @function
rc_tries_and_options:
    entry   a1, 32
    l32i.n  a9, a3, 16
    movi.n  a10, 15
    movi.n  a3, 2
    bnez    a7, .Lb_51e1bf
    movi    a11, 128
    l32i    a3, a9, 64
    L32R    a7, lit_50387c
    bbci    a3, 0, .Lb_51e186
    l32i.n  a8, a7, 0
    l8ui    a8, a8, 12
    s8i     a8, a4, 0
    l32i.n  a3, a6, 0
    or      a3, a3, a11
    s32i.n  a3, a6, 0
    l32i    a3, a9, 64
.Lb_51e186:
    bbsi    a3, 1, .Lb_51e18c
    bbci    a3, 11, .Lb_51e197
.Lb_51e18c:
    l32i.n  a12, a7, 0
    l8ui    a12, a12, 13
    s8i     a12, a4, 0
    l32i    a3, a9, 64
.Lb_51e197:
    bbci    a3, 3, .Lb_51e1b7
    l32i    a13, a2, 0x18c
    l32i.n  a2, a7, 0
    bnei    a13, 1, .Lb_51e1cb
    l8ui    a8, a9, 60
    add.n   a2, a8, a2
    l8ui    a2, a2, 14
.Lb_51e1aa:
    s8i     a2, a4, 0
    l32i.n  a12, a6, 0
    or      a12, a12, a11
    s32i.n  a12, a6, 0
    l32i    a3, a9, 64
.Lb_51e1b7:
    bbci    a3, 2, .Lb_51e1c9
    s8i     a10, a4, 0
    retw.n
.Lb_51e1bf:
    s8i     a10, a4, 0
    l32i.n  a13, a6, 0
    or      a13, a13, a3
    s32i.n  a13, a6, 0
.Lb_51e1c9:
    retw.n
.Lb_51e1cb:
    l16si   a14, a2, 8
    mov.n   a2, a10
    bnei    a14, -1, .Lb_51e1da
    beqz.n  a5, .Lb_51e1da
    movi.n  a2, 14
    j       .Lb_51e1aa
.Lb_51e1da:
    j       .Lb_51e1aa
    .size rc_tries_and_options, . - rc_tries_and_options

# ---- rc_select_rate  (code 0x91e1e0, data view 0x51e1e0, 226 bytes)  found by: call
#      module RC; name confidence high; rate code, index and mask for a frame
    .section .text.o51e1e0, "ax", @progbits
    .balign 4
    .global rc_select_rate
    .type rc_select_rate, @function
rc_select_rate:
    entry   a1, 32
    L32R    a8, lit_50389c
    L32R    a10, lit_50387c
    l32i.n  a14, a3, 16
    l32i.n  a11, a10, 0
    l32i    a9, a14, 64
    l32i.n  a3, a11, 4
    bnone   a8, a9, .Lb_51e23e
    bnez.n  a5, .Lb_51e208
    L32R    a15, lit_503360
    L32R    a13, lit_5038a0
    L32R    a12, lit_5038a4
    memw
    l32i.n  a12, a12, 0
    memw
.Lb_51e208:
    l16si   a11, a11, 8
    movi.n  a13, 1
    addi.n  a8, a11, 1
    beqz    a8, .Lb_51e265
    l32i.n  a9, a5, 36
    extui   a8, a11, 0, 8
    bbc     a9, a11, .Lb_51e265
    l32i.n  a9, a1, 32
    subx8   a15, a8, a8
    addx8   a15, a15, a3
    s8i     a8, a9, 0
    l8ui    a15, a15, 62
    s8i     a15, a6, 0
    l32i.n  a15, a10, 0
    l16si   a15, a15, 8
    l32i.n  a14, a1, 40
    ssl     a15
    sll     a12, a13
    s16i    a12, a14, 0
    j       .Lb_51e261
.Lb_51e23e:
    l32i.n  a10, a1, 40
    l32i.n  a9, a1, 32
    beqz    a5, .Lb_51e2aa
    l8ui    a13, a5, 89
    l8ui    a12, a5, 88
    movnez  a12, a13, a4
    s8i     a12, a6, 0
    l8ui    a11, a5, 88
    add.n   a11, a11, a3
    l8ui    a11, a11, 4
    s8i     a11, a9, 0
    l32i.n  a9, a5, 36
.Lb_51e25e:
    s16i    a9, a10, 0
.Lb_51e261:
    s32i.n  a3, a7, 0
    retw.n
.Lb_51e265:
    or      a10, a2, a2
    l16ui   a12, a14, 74
    l32i    a13, a1, 36
    or      a11, a5, a5
    call8   rc_find_rate
    L32R    a9, lit_50387c
    l32i.n  a12, a1, 32
    extui   a11, a10, 0, 8
    subx8   a11, a11, a11
    s8i     a10, a12, 0
    addx8   a11, a11, a3
    l8ui    a15, a11, 62
    bnez.n  a4, .Lb_51e28f
    movi.n  a10, 0
    j       .Lb_51e292
.Lb_51e28f:
    l8ui    a10, a11, 63
.Lb_51e292:
    or      a15, a15, a10
    s8i     a15, a6, 0
    l32i.n  a13, a9, 0
    l32i.n  a15, a5, 36
    l16ui   a13, a13, 22
    l32i.n  a14, a1, 40
    and     a13, a13, a15
    s16i    a13, a14, 0
    j       .Lb_51e261
.Lb_51e2aa:
    l8ui    a15, a11, 10
    s8i     a15, a9, 0
    L32R    a9, lit_503560
    subx8   a15, a15, a15
    addx8   a15, a15, a3
    l8ui    a15, a15, 62
    s8i     a15, a6, 0
    j       .Lb_51e25e
    .size rc_select_rate, . - rc_select_rate

# ---- rc_node_init_fixed_mgmt_rate  (code 0x91e2c4, data view 0x51e2c4, 27 bytes)  found by: call
#      module RC; name confidence medium; 0x51e2fc then 0x51e108 with 0
    .section .text.o51e2c4, "ax", @progbits
    .balign 4
    .global rc_node_init_fixed_mgmt_rate
    .type rc_node_init_fixed_mgmt_rate, @function
rc_node_init_fixed_mgmt_rate:
    entry   a1, 32
    mov.n   a10, a2
    mov.n   a11, a3
    call8   rc_node_init
    mov.n   a10, a2
    movi.n  a12, 0
    movi.n  a8, 0
    addi    a11, a3, 40
    moveqz  a11, a8, a3
    call8   rc_set_mgmt_rate
    retw.n
    .size rc_node_init_fixed_mgmt_rate, . - rc_node_init_fixed_mgmt_rate

# ---- rc_node_init_lowest_mgmt_rate  (code 0x91e2e0, data view 0x51e2e0, 27 bytes)  found by: call
#      module RC; name confidence medium; 0x51e2fc then 0x51e108 with 1
    .section .text.o51e2e0, "ax", @progbits
    .balign 4
    .global rc_node_init_lowest_mgmt_rate
    .type rc_node_init_lowest_mgmt_rate, @function
rc_node_init_lowest_mgmt_rate:
    entry   a1, 32
    mov.n   a10, a2
    mov.n   a11, a3
    call8   rc_node_init
    mov.n   a10, a2
    movi.n  a12, 1
    movi.n  a8, 0
    addi    a11, a3, 40
    moveqz  a11, a8, a3
    call8   rc_set_mgmt_rate
    retw.n
    .size rc_node_init_lowest_mgmt_rate, . - rc_node_init_lowest_mgmt_rate

# ---- rc_node_init  (code 0x91e2fc, data view 0x51e2fc, 452 bytes)  found by: call
#      module RC; name confidence high; thresholds from the table floors, supported-rate mask and list, ceiling
    .section .text.o51e2fc, "ax", @progbits
    .balign 4
    .global rc_node_init
    .type rc_node_init, @function
rc_node_init:
    entry   a1, 64
    movi.n  a5, 0
    movi.n  a8, 0
    mov.n   a9, a2
    s32i.n  a3, a1, 12
    movi.n  a2, 0
    s32i.n  a9, a1, 4
    L32R    a3, lit_50387c
    l32i.n  a11, a1, 12
    l32i.n  a6, a3, 0
    addi    a4, a11, 40
    moveqz  a4, a8, a11
    l32i.n  a6, a6, 4
    movi.n  a8, 12
    movi    a11, 0
    s32i    a11, a1, 16
    s8i     a8, a4, 40
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a8, .Lb_51e33f
    .end transform
    addx2   a8, a2, a4
    subx8   a9, a2, a2
    addx8   a9, a9, a6
    addi.n  a2, a2, 1
    l8ui    a9, a9, 66
    s8i     a9, a8, 0
    s8i     a5, a8, 1
    extui   a2, a2, 0, 8
.Lb_51e33f:
    L32R    a8, lit_5031e8
    l32i    a8, a8, 88
    callx8  a8
    s32i.n  a10, a4, 48
    mov.n   a10, a4
    call8   rc_clear_valid_mask
    movi.n  a9, 0
    l32i.n  a7, a6, 0
    l32i.n  a11, a1, 12
    movi.n  a12, 1
    s32i    a12, a11, 216
    l8ui    a11, a11, 12
    s32i.n  a9, a1, 8
    bnez    a11, .Lb_51e3b2
    movi.n  a2, 0
    bgei    a7, 1, .Lb_51e36a
    j       .Lb_51e4b6
.Lb_51e36a:
    subx8   a3, a2, a2
    addx8   a3, a3, a6
    l32i.n  a13, a3, 48
    bnei    a13, 1, .Lb_51e3a4
    mov.n   a11, a2
    l32i.n  a8, a1, 8
    movi.n  a12, 1
    add.n   a10, a4, a8
    addi.n  a9, a8, 1
    s8i     a2, a10, 60
    mov.n   a10, a4
    extui   a8, a9, 0, 8
    s32i.n  a8, a1, 8
    call8   rc_set_valid_rate_bit
    l32i.n  a12, a1, 16
    add.n   a14, a4, a2
    s8i     a5, a14, 76
    l32i.n  a11, a3, 52
    maxu    a13, a2, a12
    extui   a12, a13, 0, 8
    s32i.n  a12, a1, 16
    beqz.n  a11, .Lb_51e3a4
    l32i.n  a15, a1, 12
    s32i    a5, a15, 216
.Lb_51e3a4:
    addi.n  a2, a2, 1
    extui   a2, a2, 0, 8
    bne     a7, a2, .Lb_51e36a
    L32R    a3, lit_50387c
    j       .Lb_51e4b6
.Lb_51e3b2:
    movi.n  a2, 0
    s32i.n  a4, a1, 0
    beqz    a11, .Lb_51e41a
    s32i.n  a4, a1, 0
    movi.n  a4, 0
.Lb_51e3bd:
    blti    a7, 1, .Lb_51e410
    l32i.n  a3, a1, 12
    add.n   a3, a2, a3
.Lb_51e3c4:
    l8ui    a8, a3, 13
    subx8   a5, a4, a4
    addx8   a5, a5, a6
    l8ui    a9, a5, 64
    extui   a8, a8, 0, 7
    extui   a9, a9, 0, 7
    bne     a8, a9, .Lb_51e403
    l32i.n  a8, a5, 48
    bnei    a8, 1, .Lb_51e403
    l32i.n  a10, a1, 0
    mov.n   a11, a4
    movi.n  a12, 1
    call8   rc_set_valid_rate_bit
    l32i.n  a12, a1, 0
    l32i.n  a10, a1, 16
    add.n   a12, a12, a4
    maxu    a11, a4, a10
    extui   a10, a11, 0, 8
    s8i     a2, a12, 76
    l32i.n  a9, a5, 52
    s32i.n  a10, a1, 16
    beqz.n  a9, .Lb_51e403
    l32i.n  a14, a1, 12
    movi.n  a13, 0
    s32i    a13, a14, 216
.Lb_51e403:
    addi.n  a4, a4, 1
    extui   a4, a4, 0, 8
    bne     a7, a4, .Lb_51e3c4
    l32i.n  a11, a1, 12
    l8ui    a11, a11, 12
.Lb_51e410:
    movi.n  a4, 0
    addi.n  a2, a2, 1
    extui   a2, a2, 0, 8
    bltu    a2, a11, .Lb_51e3bd
.Lb_51e41a:
    L32R    a3, lit_50387c
    l32i.n  a4, a1, 0
    movi.n  a2, 0
    l8ui    a10, a4, 40
    l32i.n  a11, a4, 36
    beqz.n  a10, .Lb_51e446
.Lb_51e428:
    bbc     a11, a2, .Lb_51e43c
    l32i.n  a8, a1, 8
    addi.n  a9, a8, 1
    add.n   a10, a4, a8
    s8i     a2, a10, 60
    l8ui    a10, a4, 40
    extui   a8, a9, 0, 8
    s32i.n  a8, a1, 8
.Lb_51e43c:
    addi.n  a2, a2, 1
    extui   a2, a2, 0, 8
    bltu    a2, a10, .Lb_51e428
    l32i.n  a11, a4, 36
.Lb_51e446:
    l32i.n  a8, a1, 8
    s8i     a8, a4, 58
.Lb_51e44b:
    movi.n  a9, 12
    l32i.n  a13, a1, 16
    addmi   a12, a6, 0x200
    addi.n  a10, a13, 1
    s8i     a10, a4, 40
    l8ui    a12, a12, 216
    extui   a10, a10, 0, 8
    minu    a12, a12, a13
    s8i     a12, a4, 41
    bgeu    a9, a10, .Lb_51e477
    L32R    a15, lit_503628
    L32R    a14, lit_50362c
    L32R    a13, lit_5038a8
    memw
    l32i.n  a13, a13, 52
    memw
.Lb_51e477:
    l32i.n  a10, a1, 4
    L32R    a9, lit_503334
    l32i    a10, a10, 0x190
    L32R    a13, lit_503560
    beqz.n  a10, .Lb_51e49b
    beqi    a10, 3, .Lb_51e49b
    l32i.n  a10, a1, 4
    l32i.n  a12, a3, 0
    add.n   a10, a10, a9
    l16ui   a10, a10, 254
    s16i    a10, a12, 22
.Lb_51e493:
    bany    a11, a10, .Lb_51e499
    s16i    a13, a12, 22
.Lb_51e499:
    retw.n
.Lb_51e49b:
    l32i.n  a10, a1, 4
    add.n   a10, a10, a9
    l16ui   a10, a10, 254
    l32i.n  a12, a3, 0
    extui   a10, a10, 4, 16
    s16i    a10, a12, 22
    bnez    a10, .Lb_51e493
    s16i    a13, a12, 22
    L32R    a10, lit_503560
    j       .Lb_51e493
.Lb_51e4b6:
    l32i.n  a11, a1, 8
    s8i     a11, a4, 58
    l32i.n  a11, a4, 36
    j       .Lb_51e44b
    .size rc_node_init, . - rc_node_init

# ---- rc_find_rate  (code 0x91e4c0, data view 0x51e4c0, 538 bytes)  found by: call
#      module RC; name confidence high; median signal, aging, best throughput under thresholds, ceiling, probe
    .section .text.o51e4c0, "ax", @progbits
    .balign 4
    .global rc_find_rate
    .type rc_find_rate, @function
rc_find_rate:
    entry   a1, 48
    mov.n   a10, a2
    L32R    a13, lit_503560
    movi.n  a7, 1
    L32R    a9, lit_50387c
    mov.n   a11, a4
    l32i.n  a12, a9, 0
    L32R    a4, lit_503560
    l32i.n  a6, a12, 4
    bnez.n  a3, .Lb_51e4e9
    L32R    a15, lit_50331c
    L32R    a14, lit_50337c
    L32R    a8, lit_503380
    memw
    l32i.n  a8, a8, 52
    memw
.Lb_51e4e9:
    beqz    a5, .Lb_51e605
    l16ui   a12, a12, 22
    movi.n  a14, 0
    bne     a12, a4, .Lb_51e52a
    l8ui    a8, a3, 58
    addi.n  a8, a8, -1
    slli    a11, a8, 16
    srai    a11, a11, 16
    bbsi    a8, 15, .Lb_51e55a
    addi    a9, a11, 1
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a9, .Lb_51e527
    .end transform
    add.n   a10, a11, a3
    addi.n  a11, a11, -1
    l8ui    a10, a10, 60
    slli    a11, a11, 16
    subx8   a12, a10, a10
    addx8   a12, a12, a6
    l16ui   a12, a12, 56
    srai    a11, a11, 16
    bgeu    a12, a13, .Lb_51e525
    mov.n   a13, a12
    mov.n   a14, a10
.Lb_51e525:
    nop.n
.Lb_51e527:
    j       .Lb_51e55a
.Lb_51e52a:
    l32i.n  a15, a6, 0
    movi.n  a11, 0
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a15, .Lb_51e55a
    .end transform
    ssl     a11
    sll     a4, a7
    bnone   a4, a12, .Lb_51e552
    l32i.n  a8, a3, 36
    extui   a15, a11, 0, 8
    bnone   a4, a8, .Lb_51e552
    subx8   a10, a15, a15
    addx8   a10, a10, a6
    l16ui   a10, a10, 56
    bgeu    a10, a13, .Lb_51e552
    mov.n   a13, a10
    mov.n   a14, a15
.Lb_51e552:
    addi.n  a11, a11, 1
    slli    a11, a11, 16
    srai    a11, a11, 16
.Lb_51e55a:
    mov.n   a2, a14
    retw.n
.Lb_51e55e:
    l32i.n  a8, a6, 0
    movi.n  a11, 0
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a8, .Lb_51e5a6
    .end transform
    ssl     a11
    sll     a4, a7
    bnone   a4, a12, .Lb_51e59e
    l32i.n  a9, a3, 36
    extui   a2, a11, 0, 8
    bnone   a4, a9, .Lb_51e59e
    minu    a13, a2, a13
    addx2   a4, a2, a3
    l8ui    a8, a4, 0
    extui   a13, a13, 0, 8
    bltu    a15, a8, .Lb_51e59e
    l8ui    a8, a4, 1
    subx8   a4, a2, a2
    addx8   a4, a4, a6
    l16ui   a4, a4, 60
    sub     a8, a10, a8
    mull    a4, a4, a8
    bltu    a4, a5, .Lb_51e59e
    mov.n   a5, a4
    mov.n   a14, a2
.Lb_51e59e:
    addi.n  a11, a11, 1
    slli    a11, a11, 16
    srai    a11, a11, 16
.Lb_51e5a6:
    movi    a12, 255
    beq     a13, a12, .Lb_51e5b1
    bgeu    a14, a13, .Lb_51e5b1
    mov.n   a14, a13
.Lb_51e5b1:
    l8ui    a13, a3, 41
    s8i     a15, a3, 25
    subx8   a9, a14, a14
    addx8   a9, a9, a6
    l16ui   a9, a9, 56
    subx8   a8, a13, a13
    addx8   a8, a8, a6
    l16ui   a8, a8, 56
    mov.n   a2, a14
    bgeu    a8, a9, .Lb_51e603
    l32i.n  a10, a1, 4
    mov.n   a2, a13
    mov.n   a11, a6
    mov.n   a12, a3
    mov.n   a14, a1
    movi.n  a15, 1
    call8   rc_next_rate_up
    beqz.n  a10, .Lb_51e603
    l32i.n  a12, a3, 52
    l32i.n  a11, a1, 12
    l32i    a10, a6, 0x2d0
    sub     a11, a11, a12
    bgeu    a10, a11, .Lb_51e603
    l8ui    a13, a3, 57
    bltui   a13, 4, .Lb_51e603
    movi.n  a14, 0
    l32i.n  a15, a1, 12
    l8ui    a2, a1, 0
    s8i     a2, a3, 42
    s32i.n  a15, a3, 52
    s8i     a14, a3, 57
    retw.n
.Lb_51e603:
    retw.n
.Lb_51e605:
    s32i.n  a10, a1, 4
    s32i.n  a11, a1, 8
    l8ui    a13, a3, 26
    l8ui    a12, a3, 24
    l8ui    a2, a3, 27
    bltu    a12, a13, .Lb_51e621
    bgeu    a13, a2, .Lb_51e62c
    bltu    a2, a12, .Lb_51e61e
    j       .Lb_51e6d5
.Lb_51e61e:
    j       .Lb_51e62e
.Lb_51e621:
    bltu    a12, a2, .Lb_51e629
    mov.n   a2, a12
    j       .Lb_51e62e
.Lb_51e629:
    bgeu    a13, a2, .Lb_51e62e
.Lb_51e62c:
    mov.n   a2, a13
.Lb_51e62e:
    L32R    a8, lit_5031e8
    l32i    a8, a8, 88
    movi.n  a5, 0
    callx8  a8
    mov.n   a11, a10
    l32i.n  a12, a3, 44
    movi    a9, 184
    sub     a12, a10, a12
    bgeu    a9, a12, .Lb_51e64b
    movi.n  a5, 10
    j       .Lb_51e656
.Lb_51e64b:
    movi.n  a13, 24
    bgeu    a13, a12, .Lb_51e656
    addi    a5, a12, -25
    extui   a5, a5, 4, 8
.Lb_51e656:
    l32i.n  a9, a1, 8
    movi    a8, 0x320
    bgeu    a8, a9, .Lb_51e663
    addi.n  a5, a5, 1
    extui   a5, a5, 0, 8
.Lb_51e663:
    bgeu    a2, a5, .Lb_51e66b
    movi.n  a15, 0
    j       .Lb_51e671
.Lb_51e66b:
    sub     a15, a2, a5
    extui   a15, a15, 0, 8
.Lb_51e671:
    movi    a13, 255
    movi.n  a14, 0
    L32R    a12, lit_50387c
    movi    a10, 100
    l32i.n  a12, a12, 0
    movi.n  a5, 0
    l16ui   a12, a12, 22
    s32i.n  a11, a1, 12
    sub     a8, a12, a4
    bnez    a8, .Lb_51e55e
    l8ui    a8, a3, 58
    addi.n  a8, a8, -1
    slli    a11, a8, 16
    srai    a11, a11, 16
    extui   a8, a8, 15, 1
    bnez    a8, .Lb_51e5a6
    addi.n  a9, a11, 1
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a9, .Lb_51e6d2
    .end transform
    add.n   a2, a11, a3
    addi.n  a11, a11, -1
    l8ui    a2, a2, 60
    slli    a11, a11, 16
    addx2   a12, a2, a3
    l8ui    a8, a12, 0
    srai    a11, a11, 16
    bltu    a15, a8, .Lb_51e6d0
    l8ui    a8, a12, 1
    subx8   a4, a2, a2
    addx8   a4, a4, a6
    l16ui   a4, a4, 60
    sub     a8, a10, a8
    mull    a4, a4, a8
    bltu    a4, a5, .Lb_51e6d0
    mov.n   a14, a2
    mov.n   a5, a4
.Lb_51e6d0:
    nop.n
.Lb_51e6d2:
    j       .Lb_51e5a6
.Lb_51e6d5:
    mov.n   a2, a12
    j       .Lb_51e62e
    .size rc_find_rate, . - rc_find_rate

# ---- rc_set_lq_thresholds  (code 0x91ec1c, data view 0x51ec1c, 38 bytes)  found by: call
#      module RC; name confidence medium; command 0x30
    .section .text.o51ec1c, "ax", @progbits
    .balign 4
    .global rc_set_lq_thresholds
    .type rc_set_lq_thresholds, @function
rc_set_lq_thresholds:
    entry   a1, 32
    mov.n   a11, a2
    movi.n  a12, 12
    L32R    a2, lit_50387c
    L32R    a10, lit_5038bc
    l32i.n  a2, a2, 0
    L32R    a8, lit_5031e8
    l32i.n  a2, a2, 24
    l32i    a8, a8, 192
    add.n   a10, a2, a10
    callx8  a8
    addmi   a9, a2, 0x1300
    movi    a8, 100
    s32i.n  a8, a9, 56
    retw.n
    .size rc_set_lq_thresholds, . - rc_set_lq_thresholds

# ---- rc_get_host_rate_mask  (code 0x91ec50, data view 0x51ec50, 24 bytes)  found by: call
#      module RC; name confidence medium; rc+0x16, shifted in mode 0
    .section .text.o51ec50, "ax", @progbits
    .balign 4
    .global rc_get_host_rate_mask
    .type rc_get_host_rate_mask, @function
rc_get_host_rate_mask:
    entry   a1, 32
    L32R    a2, lit_50387c
    l32i.n  a2, a2, 0
    l32i.n  a4, a2, 24
    l16ui   a2, a2, 22
    l32i    a4, a4, 0x190
    slli    a3, a2, 4
    moveqz  a2, a3, a4
    retw.n
    .size rc_get_host_rate_mask, . - rc_get_host_rate_mask

# ---- rc_set_host_rate_mask  (code 0x91ec68, data view 0x51ec68, 24 bytes)  found by: call
#      module RC; name confidence medium; rc+0x16
    .section .text.o51ec68, "ax", @progbits
    .balign 4
    .global rc_set_host_rate_mask
    .type rc_set_host_rate_mask, @function
rc_set_host_rate_mask:
    entry   a1, 32
    L32R    a4, lit_50387c
    l32i.n  a4, a4, 0
    l32i.n  a5, a4, 24
    l32i    a5, a5, 0x190
    srli    a3, a2, 4
    moveqz  a2, a3, a5
    s16i    a2, a4, 22
    retw.n
    .size rc_set_host_rate_mask, . - rc_set_host_rate_mask

# ---- rc_code_to_index  (code 0x91ec80, data view 0x51ec80, 19 bytes)  found by: call
#      module RC; name confidence high; table byte at +4+code
    .section .text.o51ec80, "ax", @progbits
    .balign 4
    .global rc_code_to_index
    .type rc_code_to_index, @function
rc_code_to_index:
    entry   a1, 32
    mov.n   a4, a2
    L32R    a2, lit_50387c
    l32i.n  a2, a2, 0
    l32i.n  a2, a2, 4
    add.n   a2, a2, a4
    l8ui    a2, a2, 4
    retw.n
    .size rc_code_to_index, . - rc_code_to_index
