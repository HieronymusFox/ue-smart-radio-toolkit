# wow.S - functions of module WOW; one section per function (.text.o<stock address>), placed by athwlan.ld

# ---- wow_init  (code 0x923750, data view 0x523750, 232 bytes)  found by: call
#      module WOW; name confidence high; string "wow_init"; allocates 0x231 bytes at *0x5103f4; CORRECTS asleep
    .section .text.o523750, "ax", @progbits
    .balign 4
    .global wow_init
    .type wow_init, @function
wow_init:
    entry   a1, 32
    movi.n  a4, 1
    L32R    a5, lit_5031e8
    movi.n  a10, 0
    l32i.n  a8, a5, 16
    movi    a11, 0x231
    callx8  a8
    L32R    a3, lit_503b3c
    L32R    a12, lit_5032e0
    s32i.n  a10, a3, 0
    bnez.n  a10, .Lb_523777
    L32R    a11, lit_503b44
    memw
    l32i.n  a11, a11, 0
    memw
.Lb_523777:
    movi.n  a11, 0
    l32i    a8, a5, 188
    movi    a12, 0x231
    callx8  a8
    movi.n  a12, 0
    movi.n  a9, 0
    movi.n  a13, 0
    movi.n  a11, 0
    l32i.n  a10, a3, 0
    srli    a14, a2, 8
    srli    a15, a14, 8
    s8i     a15, a10, 2
    s8i     a14, a10, 1
    s8i     a11, a10, 13
    s8i     a2, a10, 0
    srli    a8, a15, 8
    s8i     a13, a10, 15
    s8i     a9, a10, 7
    s8i     a12, a10, 14
    movi.n  a9, 0
    movi    a12, 132
    movi.n  a13, 4
    s8i     a8, a10, 3
    movi.n  a2, 0
    movi.n  a11, 0
    s8i     a11, a10, 11
    s8i     a11, a10, 10
    s8i     a11, a10, 9
    s8i     a11, a10, 8
    s8i     a2, a10, 5
    movi.n  a8, 0
    s8i     a8, a10, 6
    addmi   a14, a10, 0x200
    movi.n  a2, 1
    s8i     a2, a10, 12
    s8i     a2, a10, 4
    s8i     a2, a14, 48
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a13, .Lb_5237ea
    .end transform
    mul16u  a13, a9, a12
    addi.n  a9, a9, 1
    extui   a9, a9, 0, 8
    add.n   a13, a10, a13
    s8i     a11, a13, 32
.Lb_5237ea:
    s8i     a11, a10, 30
    call8   wow_read_dset_config
    bnez.n  a10, .Lb_5237fe
    l32i.n  a4, a3, 0
    l8ui    a4, a4, 16
    movi.n  a12, 1
    addi.n  a4, a4, -1
    movnez  a4, a12, a4
.Lb_5237fe:
    beqz.n  a4, .Lb_523812
    movi.n  a8, 0
    l32i.n  a9, a3, 0
    movi.n  a10, 14
    s8i     a2, a9, 16
    s8i     a2, a9, 17
    s8i     a10, a9, 18
    s8i     a8, a9, 19
.Lb_523812:
    call8   wow_host_wake_pin_init
    call8   wow_host_wake_pin_release
    l32i.n  a11, a3, 0
    l32i.n  a11, a11, 12
    L32R    a12, lit_503b4c
    bnei    a11, 1, .Lb_523828
    L32R    a12, lit_503b48
    j       .Lb_523828
.Lb_523828:
    L32R    a10, lit_503b50
    l32i    a8, a5, 0x104
    L32R    a11, lit_503b54
    callx8  a8
    movi.n  a2, 0
    retw.n
    .size wow_init, . - wow_init

# ---- wow_host_wake_pin_release  (code 0x9238c0, data view 0x5238c0, 74 bytes)  found by: call
#      module WOW; name confidence low; drives the wake-up GPIO (ctx+0x12) and calls slot 0x0fc
    .section .text.o5238c0, "ax", @progbits
    .balign 4
    .global wow_host_wake_pin_release
    .type wow_host_wake_pin_release, @function
wow_host_wake_pin_release:
    entry   a1, 32
    L32R    a11, lit_503b3c
    l32i.n  a11, a11, 0
    l8ui    a8, a11, 16
    l8ui    a12, a11, 17
    beqz.n  a8, .Lb_523908
    beqz.n  a12, .Lb_523908
    movi.n  a10, 0
    L32R    a13, lit_5032a4
    movi.n  a9, 1
    l16ui   a15, a11, 18
    memw
    ssl     a15
    sll     a14, a9
    s32i    a14, a13, 0x208
    movi.n  a12, 8
    L32R    a8, lit_5031e8
    L32R    a11, lit_503b5c
    memw
    l32i    a13, a13, 0x200
    memw
    l32i    a11, a11, 0x2c0
    l32i    a8, a8, 252
    and     a11, a11, a12
    moveqz  a10, a9, a11
    callx8  a8
.Lb_523908:
    retw.n
    .size wow_host_wake_pin_release, . - wow_host_wake_pin_release

# ---- wow_set_mode  (code 0x92390c, data view 0x52390c, 33 bytes)  found by: call
#      module WOW; name confidence medium; WMI 0x43; stores the mode word at ctx+8
    .section .text.o52390c, "ax", @progbits
    .balign 4
    .global wow_set_mode
    .type wow_set_mode, @function
wow_set_mode:
    entry   a1, 32
    L32R    a4, lit_503b3c
    l32i.n  a4, a4, 0
    l32i.n  a3, a2, 0
    s8i     a3, a4, 8
    srli    a3, a3, 8
    s8i     a3, a4, 9
    srli    a3, a3, 8
    s8i     a3, a4, 10
    srli    a5, a3, 8
    s8i     a5, a4, 11
    retw.n
    .size wow_set_mode, . - wow_set_mode

# ---- wow_set_host_sleep_mode  (code 0x923930, data view 0x523930, 72 bytes)  found by: call
#      module WOW; name confidence medium; WMI 0x42; ctx+0xc = 1 awake or 2 asleep
    .section .text.o523930, "ax", @progbits
    .balign 4
    .global wow_set_host_sleep_mode
    .type wow_set_host_sleep_mode, @function
wow_set_host_sleep_mode:
    entry   a1, 32
    l32i.n  a8, a2, 4
    L32R    a3, lit_503b3c
    beqz.n  a8, .Lb_523955
    movi.n  a11, 0
    movi.n  a12, 0
    movi.n  a13, 0
    l32i.n  a10, a3, 0
    movi.n  a14, 2
    s8i     a14, a10, 12
    s8i     a13, a10, 13
    s8i     a12, a10, 14
    s8i     a11, a10, 15
    l32i.n  a10, a10, 0
    call8   txrx_tspec_inactivity_reset
.Lb_523955:
    l32i.n  a15, a2, 0
    movi.n  a9, 0
    beqz.n  a15, .Lb_523976
    movi.n  a11, 0
    movi.n  a12, 0
    l32i.n  a10, a3, 0
    movi.n  a13, 1
    s8i     a9, a10, 15
    s8i     a13, a10, 12
    s8i     a12, a10, 13
    l32i.n  a8, a10, 8
    s8i     a11, a10, 14
    beqz.n  a8, .Lb_523976
    call8   wow_host_wake_pin_release
.Lb_523976:
    retw.n
    .size wow_set_host_sleep_mode, . - wow_set_host_sleep_mode

# ---- wow_add_pattern  (code 0x923978, data view 0x523978, 106 bytes)  found by: call
#      module WOW; name confidence medium; WMI 0x45; up to four 0x84-byte entries
    .section .text.o523978, "ax", @progbits
    .balign 4
    .global wow_add_pattern
    .type wow_add_pattern, @function
wow_add_pattern:
    entry   a1, 32
    L32R    a14, lit_503b3c
    movi.n  a13, 0
    l32i.n  a14, a14, 0
    movi.n  a4, 1
    l8ui    a15, a14, 30
    s8i     a4, a14, 28
    addi    a8, a15, -4
    beqz    a8, .Lb_5239e0
    movi.n  a8, 4
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a8, .Lb_5239aa
    .end transform
    movi    a3, 132
    mul16u  a3, a13, a3
    add.n   a3, a14, a3
    l8ui    a9, a3, 32
    addi    a3, a3, 32
    beqz.n  a9, .Lb_5239aa
    addi.n  a13, a13, 1
    extui   a13, a13, 0, 8
.Lb_5239aa:
    addi.n  a11, a2, 3
    addi.n  a10, a15, 1
    s8i     a10, a14, 30
    s8i     a13, a3, 1
    l8ui    a12, a2, 1
    s8i     a12, a3, 2
    l8ui    a9, a2, 2
    s8i     a4, a3, 0
    L32R    a4, lit_5031e8
    s8i     a9, a3, 3
    l32i    a8, a4, 192
    addi    a10, a3, 68
    callx8  a8
    addi.n  a10, a3, 4
    l8ui    a11, a2, 1
    l32i    a8, a4, 192
    mov.n   a12, a11
    add.n   a11, a11, a2
    addi.n  a11, a11, 3
    callx8  a8
.Lb_5239e0:
    retw.n
    .size wow_add_pattern, . - wow_add_pattern

# ---- wow_del_pattern  (code 0x9239e4, data view 0x5239e4, 72 bytes)  found by: call
#      module WOW; name confidence medium; WMI 0x46
    .section .text.o5239e4, "ax", @progbits
    .balign 4
    .global wow_del_pattern
    .type wow_del_pattern, @function
wow_del_pattern:
    entry   a1, 32
    movi    a7, 0x214
    L32R    a5, lit_503b3c
    l16ui   a6, a2, 0
    l32i.n  a5, a5, 0
    mul16u  a7, a6, a7
    addmi   a3, a5, 0x200
    add.n   a5, a5, a7
    l8ui    a3, a3, 48
    addi    a7, a5, 28
    bgeu    a6, a3, .Lb_523a2a
    bnez.n  a6, .Lb_523a2a
    l8ui    a8, a5, 28
    beqz.n  a8, .Lb_523a2a
    l16ui   a2, a2, 2
    movi    a3, 132
    bgeui   a2, 4, .Lb_523a2a
    mul16u  a2, a2, a3
    add.n   a2, a7, a2
    l8ui    a9, a2, 4
    beqz.n  a9, .Lb_523a2a
    movi.n  a9, 0
    s8i     a9, a2, 4
    l8ui    a8, a5, 30
    addi.n  a8, a8, -1
    s8i     a8, a5, 30
.Lb_523a2a:
    retw.n
    .size wow_del_pattern, . - wow_del_pattern
