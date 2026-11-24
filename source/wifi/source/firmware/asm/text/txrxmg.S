# txrxmg.S - functions of module TXRXMG; one section per function (.text.o<stock address>), placed by athwlan.ld

# ---- txrx_send_null  (code 0x91b484, data view 0x51b484, 463 bytes)  found by: call
#      module TXRXmg; name confidence high; builds null (48 01 / 48 11) or QoS null; flag 0x2000 = PM bit; CORRECTS txrx_mgmtbuf_get_sm_buf
    .section .text.o51b484, "ax", @progbits
    .balign 4
    .global txrx_send_null
    .type txrx_send_null, @function
txrx_send_null:
    entry   a1, 48
    mov.n   a10, a2
    movi.n  a11, 4
    movi.n  a13, 1
    L32R    a7, lit_50363c
    s32i.n  a4, a1, 8
    s32i.n  a3, a1, 4
    movi.n  a4, 0
    extui   a3, a5, 0, 8
    mov.n   a12, a3
    add.n   a7, a2, a7
    l32i    a6, a7, 220
    call8   txrx_get_tx_buf
    mov.n   a5, a10
    bnez    a10, .Lb_51b51c
    movi.n  a2, 2
    retw.n
.Lb_51b4ac:
    s8i     a11, a3, 25
    L32R    a10, lit_5035fc
    addx2   a9, a4, a2
    movi    a14, 128
    l8ui    a13, a3, 0
    extui   a12, a4, 0, 4
    s8i     a12, a3, 24
    or      a13, a13, a14
    s8i     a13, a3, 0
    add.n   a9, a9, a10
    l16ui   a10, a9, 254
    slli    a10, a10, 4
    s16i    a10, a3, 22
    l16ui   a8, a9, 254
    addi.n  a8, a8, 1
    s16i    a8, a9, 254
.Lb_51b4da:
    addi.n  a10, a3, 4
    movi.n  a12, 6
    movi    a8, 148
    l32i.n  a7, a1, 0
    L32R    a4, lit_5031e8
    add.n   a7, a7, a8
    l32i    a8, a4, 192
    mov.n   a11, a7
    callx8  a8
    addi.n  a10, a3, 10
    movi.n  a12, 6
    movi    a11, 0x1d4
    l32i    a8, a4, 192
    add.n   a11, a2, a11
    callx8  a8
    addi    a10, a3, 16
    mov.n   a11, a7
    l32i    a8, a4, 192
    movi.n  a12, 6
    callx8  a8
    mov.n   a10, a2
    mov.n   a11, a5
    movi.n  a9, 0
    s8i     a9, a6, 57
    call8   txrx_send_frame
    mov.n   a2, a10
    retw.n
.Lb_51b51c:
    L32R    a10, lit_503638
    l32i.n  a11, a5, 16
    L32R    a8, lit_5031e8
    movi    a12, 0x36c
    l32i    a8, a8, 0x1b0
    s32i.n  a6, a1, 0
    callx8  a8
    movi.n  a10, 4
    l32i.n  a13, a1, 8
    movi.n  a11, 0
    l32i.n  a6, a5, 16
    l32i.n  a15, a1, 4
    movi    a14, 0x244
    add.n   a14, a2, a14
    s8i     a15, a6, 60
    s8i     a11, a6, 74
    s8i     a11, a6, 75
    s32i    a14, a6, 68
    l32i    a9, a6, 64
    l8ui    a12, a6, 63
    or      a9, a9, a13
    or      a12, a12, a3
    s8i     a12, a6, 63
    or      a9, a9, a10
    s32i    a9, a6, 64
    bbci    a9, 10, .Lb_51b588
    mov.n   a10, a2
    call8   txrx_uapsd_state_get
    movi.n  a11, 0
    l8ui    a12, a10, 5
    movi.n  a13, 3
    srli    a15, a12, 6
    bany    a13, a15, .Lb_51b577
    j       .Lb_51b622
.Lb_51b577:
    mov.n   a9, a13
    j       .Lb_51b635
.Lb_51b57c:
    movi.n  a8, 1
    addi.n  a10, a9, -1
    movi.n  a9, 0
    moveqz  a9, a8, a10
.Lb_51b585:
    extui   a4, a9, 0, 8
.Lb_51b588:
    movi.n  a12, 0
    movi.n  a8, 26
    movi.n  a10, 24
    l32i    a15, a7, 0x128
    movi    a13, 0xfffffdbc
    beq     a2, a13, .Lb_51b5a2
    addmi   a14, a2, 0x200
    l16ui   a14, a14, 104
    bbci    a14, 1, .Lb_51b5a2
    movi.n  a12, 1
.Lb_51b5a2:
    movnez  a10, a8, a12
    l32i    a13, a6, 76
    addi    a14, a6, 80
    bbci    a15, 19, .Lb_51b5b6
    addi.n  a10, a10, 3
    srli    a10, a10, 2
    slli    a10, a10, 2
.Lb_51b5b6:
    sub     a13, a13, a10
    srli    a9, a13, 8
    bgeu    a13, a14, .Lb_51b5d0
    L32R    a15, lit_503640
    L32R    a8, lit_503390
    L32R    a14, lit_503644
    memw
    l32i.n  a14, a14, 4
    memw
.Lb_51b5d0:
    movi.n  a14, 1
    movi.n  a15, 72
    s8i     a13, a6, 76
    s8i     a9, a6, 77
    l16ui   a8, a6, 74
    srli    a9, a9, 8
    s8i     a9, a6, 78
    add.n   a8, a8, a10
    s8i     a8, a6, 74
    srli    a9, a9, 8
    srli    a8, a8, 8
    s8i     a9, a6, 79
    l32i    a3, a6, 76
    s8i     a8, a6, 75
    s8i     a15, a3, 0
    s8i     a14, a3, 1
    l32i    a9, a6, 64
    movi.n  a10, 17
    bbci    a9, 13, .Lb_51b608
    s8i     a10, a3, 1
.Lb_51b608:
    s16i    a11, a3, 2
    bnez    a12, .Lb_51b4ac
    l16ui   a13, a7, 0x122
    slli    a13, a13, 4
    s16i    a13, a3, 22
    l16ui   a12, a7, 0x122
    addi.n  a12, a12, 1
    s16i    a12, a7, 0x122
    j       .Lb_51b4da
.Lb_51b622:
    srli    a14, a12, 4
    bnone   a13, a14, .Lb_51b62d
    movi.n  a9, 2
    j       .Lb_51b635
.Lb_51b62d:
    movi.n  a15, 1
    extui   a9, a12, 2, 2
    movnez  a9, a15, a9
.Lb_51b635:
    extui   a9, a9, 0, 8
    bnei    a9, 3, .Lb_51b640
    movi.n  a9, 6
    j       .Lb_51b585
.Lb_51b640:
    bnei    a9, 4, .Lb_51b648
    movi.n  a9, 6
    j       .Lb_51b585
.Lb_51b648:
    addi    a8, a9, -2
    bnez    a8, .Lb_51b57c
    movi.n  a9, 5
    j       .Lb_51b585
    .size txrx_send_null, . - txrx_send_null

# ---- txrx_register_drain_cb  (code 0x9200e8, data view 0x5200e8, 44 bytes)  found by: call
#      module TXRXmg; name confidence high; stores callback at txrx+0x97c by client bit
    .section .text.o5200e8, "ax", @progbits
    .balign 4
    .global txrx_register_drain_cb
    .type txrx_register_drain_cb, @function
txrx_register_drain_cb:
    entry   a1, 32
    movi.n  a6, 0
    movi    a9, 0x780
    movi.n  a4, 3
    mov.n   a8, a2
    L32R    a7, lit_503900
    movi    a2, -1
    l32i    a7, a7, 0
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a4, .Lb_520112
    .end transform
    bbc     a3, a6, .Lb_52010d
    movi.n  a2, 0
    addx4   a10, a6, a7
    add.n   a10, a10, a9
    s32i    a8, a10, 0x1fc
.Lb_52010d:
    addi.n  a6, a6, 1
    extui   a6, a6, 0, 8
.Lb_520112:
    retw.n
    .size txrx_register_drain_cb, . - txrx_register_drain_cb

# ---- txrx_register_txcomplete_cb  (code 0x920114, data view 0x520114, 64 bytes)  found by: call
#      module TXRXmg; name confidence high; stores callback at txrx+0x990 by client bit
    .section .text.o520114, "ax", @progbits
    .balign 4
    .global txrx_register_txcomplete_cb
    .type txrx_register_txcomplete_cb, @function
txrx_register_txcomplete_cb:
    entry   a1, 32
    movi.n  a6, 0
    movi    a12, 0x794
    movi.n  a8, 1
    movi.n  a4, 5
    movi    a9, 0x790
    L32R    a10, lit_503900
    mov.n   a11, a2
    l32i.n  a10, a10, 0
    movi.n  a2, -1
    add.n   a9, a10, a9
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a4, .Lb_520152
    .end transform
    ssl     a6
    sll     a7, a8
    bnone   a3, a7, .Lb_52014d
    addx4   a14, a6, a10
    add.n   a14, a14, a12
    s32i    a11, a14, 0x1fc
    l32i    a13, a9, 0x1fc
    movi.n  a2, 0
    or      a13, a7, a13
    s32i    a13, a9, 0x1fc
.Lb_52014d:
    addi.n  a6, a6, 1
    extui   a6, a6, 0, 8
.Lb_520152:
    retw.n
    .size txrx_register_txcomplete_cb, . - txrx_register_txcomplete_cb

# ---- txrx_flush_txqs  (code 0x921348, data view 0x521348, 92 bytes)  found by: call
#      module TXRXmg; name confidence high; stops transmit and discards the queued frames of the masked queues
    .section .text.o521348, "ax", @progbits
    .balign 4
    .global txrx_flush_txqs
    .type txrx_flush_txqs, @function
txrx_flush_txqs:
    entry   a1, 32
    L32R    a4, lit_50328c
    l32i.n  a8, a4, 0
    l32i    a8, a8, 0x150
    movi    a10, 0x3e8
    callx8  a8
    bnez.n  a10, .Lb_521366
    l32i.n  a8, a4, 0
    l32i    a8, a8, 0x150
    movi    a10, 0x3e8
    callx8  a8
.Lb_521366:
    movi.n  a5, 0
    movi.n  a4, 0
    L32R    a7, lit_503900
    movi.n  a6, 1
.Lb_52136f:
    ssl     a4
    sll     a10, a6
    bnone   a3, a10, .Lb_52138c
    l32i.n  a12, a7, 0
    l32i    a11, a12, 244
    bnone   a10, a11, .Lb_52138c
    add.n   a11, a5, a12
    mov.n   a10, a2
    movi    a12, 248
    add.n   a11, a11, a12
    call8   txrx_drainq
.Lb_52138c:
    addi    a5, a5, 24
    addi.n  a4, a4, 1
    bnei    a4, 5, .Lb_52136f
    movi.n  a10, 15
    call8   txrx_hw_txq_all_empty
    beqz.n  a10, .Lb_5213a2
    mov.n   a10, a2
    movi.n  a11, 2
    call8   btcoex_ibss_txq_event
.Lb_5213a2:
    retw.n
    .size txrx_flush_txqs, . - txrx_flush_txqs
