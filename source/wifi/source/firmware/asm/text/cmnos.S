# cmnos.S - functions of module CMNOS; one section per function (.text.o<stock address>), placed by athwlan.ld

# ---- timer_arm  (code 0x923e4c, data view 0x523e4c, 108 bytes)  found by: pointer in data
#      module cmnos; name confidence high; slot 0x134 RAM override; (obj, ms, periodic); reads LF_TIMER_COUNT1; CORRECTS cmnos_timer_set
    .section .text.o523e4c, "ax", @progbits
    .balign 4
    .global timer_arm
    .type timer_arm, @function
timer_arm:
    entry   a1, 32
    l32i.n  a8, a2, 0
    L32R    a12, lit_503604
    beqi    a8, -1, .Lb_523e65
    L32R    a11, lit_503b84
    L32R    a9, lit_503b88
    memw
    l32i.n  a9, a9, 20
    memw
.Lb_523e65:
    beqz.n  a3, .Lb_523e8b
    L32R    a13, lit_503b8c
    bgeu    a13, a3, .Lb_523e7d
    mov.n   a10, a3
    movi    a11, 0x3e8
    call8   lib_udivsi3
    addi.n  a3, a10, 1
    slli    a3, a3, 15
    j       .Lb_523e8d
.Lb_523e7d:
    slli    a10, a3, 15
    movi    a11, 0x3e8
    call8   lib_udivsi3
    addi.n  a3, a10, 1
    j       .Lb_523e8d
.Lb_523e8b:
    movi.n  a3, 0
.Lb_523e8d:
    beqz.n  a4, .Lb_523e91
    s32i.n  a3, a2, 8
.Lb_523e91:
    L32R    a4, lit_5031e8
    l32i    a8, a4, 124
    callx8  a8
    L32R    a9, lit_503288
    memw
    l32i    a9, a9, 0x25c
    mov.n   a11, a2
    add.n   a9, a9, a3
    mov.n   a3, a10
    mov.n   a10, a9
    call8   cmnos_timer_insert
    l32i    a8, a4, 128
    mov.n   a10, a3
    callx8  a8
    retw.n
    .size timer_arm, . - timer_arm

# ---- delay_us  (code 0x923ee4, data view 0x523ee4, 48 bytes)  found by: pointer in data
#      module cmnos; name confidence high; slot 0x04c RAM override; busy-wait on LF_TIMER_COUNT1
    .section .text.o523ee4, "ax", @progbits
    .balign 4
    .global delay_us
    .type delay_us, @function
delay_us:
    entry   a1, 32
    memw
    addi    a10, a2, 29
    L32R    a2, lit_503288
    movi.n  a11, 30
    l32i    a3, a2, 0x25c
    call8   lib_divsi3
    memw
    l32i    a8, a2, 0x25c
    addi.n  a11, a10, 1
    sub     a8, a8, a3
    bgeu    a8, a11, .Lb_523f12
.Lb_523f06:
    memw
    l32i    a9, a2, 0x25c
    sub     a9, a9, a3
    bltu    a9, a11, .Lb_523f06
.Lb_523f12:
    retw.n
    .size delay_us, . - delay_us
