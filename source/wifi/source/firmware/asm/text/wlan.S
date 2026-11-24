# wlan.S - functions of module WLAN; one section per function (.text.o<stock address>), placed by athwlan.ld

# ---- wlan_node_find  (code 0x91a7b4, data view 0x51a7b4, 49 bytes)  found by: call
#      module WLAN; name confidence high; loop of 16 comparing 6 bytes at wlan+0x244+0xdc*i
    .section .text.o51a7b4, "ax", @progbits
    .balign 4
    .global wlan_node_find
    .type wlan_node_find, @function
wlan_node_find:
    entry   a1, 32
    movi.n  a4, 0
    movi    a7, 0x244
    L32R    a6, lit_5031e8
.Lb_51a7bf:
    mov.n   a10, a3
    movi.n  a12, 6
    movi    a5, 220
    mul16u  a5, a4, a5
    l32i    a8, a6, 200
    add.n   a5, a2, a5
    add.n   a5, a5, a7
    mov.n   a11, a5
    callx8  a8
    beqz.n  a10, .Lb_51a7e1
    addi.n  a4, a4, 1
    extui   a4, a4, 0, 8
    bnei    a4, 16, .Lb_51a7bf
    movi.n  a5, 0
.Lb_51a7e1:
    mov.n   a2, a5
    retw.n
    .size wlan_node_find, . - wlan_node_find

# ---- wlan_intr_register  (code 0x91a7e8, data view 0x51a7e8, 23 bytes)  found by: call
#      module WLAN; name confidence high; stores a handler per cause bit in the table at 0x507400
    .section .text.o51a7e8, "ax", @progbits
    .balign 4
    .global wlan_intr_register
    .type wlan_intr_register, @function
wlan_intr_register:
    entry   a1, 32
    beqz.n  a3, .Lb_51a7fd
    L32R    a5, lit_5035e4
.Lb_51a7f0:
    bbci    a3, 0, .Lb_51a7f5
    s32i.n  a4, a5, 0
.Lb_51a7f5:
    addi.n  a5, a5, 4
    srli    a3, a3, 1
    bnez    a3, .Lb_51a7f0
.Lb_51a7fd:
    retw.n
    .size wlan_intr_register, . - wlan_intr_register

# ---- wlan_intr_dispatch  (code 0x91a800, data view 0x51a800, 126 bytes)  found by: pointer in data
#      module WLAN; name confidence high; hal+0x88 then one handler per cause bit; 0x18 keeps the bit pending
    .section .text.o51a800, "ax", @progbits
    .balign 4
    .global wlan_intr_dispatch
    .type wlan_intr_dispatch, @function
wlan_intr_dispatch:
    entry   a1, 32
    mov.n   a7, a2
    L32R    a5, lit_5035e8
    L32R    a8, lit_50328c
    movi.n  a9, 0
    l32i.n  a8, a8, 0
    s32i.n  a9, a5, 0
    l32i    a8, a8, 136
    mov.n   a10, a5
    callx8  a8
    l32i.n  a11, a5, 4
    l32i.n  a10, a5, 0
    L32R    a4, lit_5035e4
    or      a10, a10, a11
    s32i.n  a10, a5, 0
    beqz    a10, .Lb_51a87a
    movi.n  a6, -1
    movi.n  a3, 1
    movi.n  a2, 1
.Lb_51a82e:
    bnone   a3, a10, .Lb_51a867
    l32i.n  a11, a4, 0
    beqz.n  a11, .Lb_51a85f
    mov.n   a10, a7
    callx8  a11
    xor     a11, a3, a6
    movi.n  a14, 24
    bne     a10, a14, .Lb_51a84b
    l32i.n  a15, a5, 4
    movi.n  a2, 2
    or      a15, a15, a3
    s32i.n  a15, a5, 4
.Lb_51a84b:
    movi.n  a8, 13
    bne     a10, a8, .Lb_51a855
    movi.n  a2, 0
    j       .Lb_51a862
.Lb_51a855:
    l32i.n  a9, a5, 4
    and     a9, a9, a11
    s32i.n  a9, a5, 4
    j       .Lb_51a862
.Lb_51a85f:
    xor     a11, a3, a6
.Lb_51a862:
    l32i.n  a10, a5, 0
    j       .Lb_51a86a
.Lb_51a867:
    xor     a11, a3, a6
.Lb_51a86a:
    slli    a3, a3, 1
    addi.n  a4, a4, 4
    and     a10, a11, a10
    s32i.n  a10, a5, 0
    bnez    a10, .Lb_51a82e
    j       .Lb_51a87c
.Lb_51a87a:
    movi.n  a2, 1
.Lb_51a87c:
    retw.n
    .size wlan_intr_dispatch, . - wlan_intr_dispatch
