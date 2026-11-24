# txrx.S - functions of module TXRX; one section per function (.text.o<stock address>), placed by athwlan.ld

# ---- txrx_park_eapol_msg4  (code 0x915ce4, data view 0x515ce4, 110 bytes)  found by: call
#      module TXRX; name confidence medium; parks an EAPOL-Key frame at *(wlan+0x1ec)+0x694
    .section .text.o515ce4, "ax", @progbits
    .balign 4
    .global txrx_park_eapol_msg4
    .type txrx_park_eapol_msg4, @function
txrx_park_eapol_msg4:
    entry   a1, 32
    l32i    a8, a2, 0x21c
    L32R    a11, lit_50332c
    addi    a8, a8, -2
    bgeui   a8, 2, .Lb_515d4e
    l32i.n  a12, a3, 16
    l32i    a10, a12, 76
    l16ui   a9, a10, 20
    l8ui    a13, a10, 23
    bne     a9, a11, .Lb_515d4e
    bnei    a13, 3, .Lb_515d4e
    l8ui    a14, a10, 26
    movi    a15, 254
    bne     a14, a15, .Lb_515d4e
    l8ui    a11, a10, 27
    l8ui    a9, a10, 28
    slli    a11, a11, 8
    or      a9, a9, a11
    bbci    a9, 3, .Lb_515d4e
    l8ui    a14, a10, 119
    l8ui    a13, a10, 120
    slli    a14, a14, 8
    or      a13, a13, a14
    extui   a13, a13, 0, 16
    bnez.n  a13, .Lb_515d4e
    bbsi    a9, 10, .Lb_515d4e
    l32i    a9, a2, 0x1ec
    addmi   a9, a9, 0x600
    l32i    a10, a9, 148
    beqz.n  a10, .Lb_515d47
    l8ui    a11, a12, 56
    call8   txrx_host_buf_return
    l32i    a9, a2, 0x1ec
    addmi   a9, a9, 0x600
.Lb_515d47:
    s32i    a3, a9, 148
    movi.n  a2, 28
    retw.n
.Lb_515d4e:
    movi.n  a2, 0
    retw.n
    .size txrx_park_eapol_msg4, . - txrx_park_eapol_msg4

# ---- txrx_send_pspoll  (code 0x91b394, data view 0x51b394, 238 bytes)  found by: call
#      module TXRX; name confidence high; correction of txrx_mgmtbuf_get_sm_buf: frame control 0xa4 0x10, association id, site 0x341
    .section .text.o51b394, "ax", @progbits
    .balign 4
    .global txrx_send_pspoll
    .type txrx_send_pspoll, @function
txrx_send_pspoll:
    entry   a1, 48
    movi    a8, 0xfffffdbc
    addmi   a6, a2, 0x1000
    l32i.n  a6, a6, 4
    sub     a8, a2, a8
    beqz    a8, .Lb_51b47e
    l32i    a8, a2, 0x24c
    addi    a8, a8, -4
    bnez    a8, .Lb_51b47e
    mov.n   a10, a2
    movi.n  a11, 2
    movi.n  a13, 1
    extui   a12, a5, 0, 8
    s32i.n  a12, a1, 0
    call8   txrx_get_tx_buf
    movi    a12, 0x341
    mov.n   a7, a10
    L32R    a8, lit_5031e8
    L32R    a10, lit_503638
    l32i    a8, a8, 0x1b0
    l32i.n  a11, a7, 16
    callx8  a8
    l32i.n  a12, a1, 0
    l32i.n  a5, a7, 16
    movi    a14, 0x244
    add.n   a14, a2, a14
    s8i     a3, a5, 60
    s32i    a14, a5, 68
    addi    a9, a5, 80
    l32i    a11, a5, 64
    l32i    a13, a5, 76
    l8ui    a10, a5, 63
    addi    a13, a13, -16
    or      a10, a10, a12
    or      a11, a11, a4
    s32i    a11, a5, 64
    s8i     a10, a5, 63
    bgeu    a13, a9, .Lb_51b40d
    L32R    a8, lit_50338c
    L32R    a9, lit_503388
    L32R    a15, lit_503384
    memw
    l32i.n  a15, a15, 36
    memw
.Lb_51b40d:
    movi.n  a12, 6
    movi.n  a9, 0
    movi.n  a14, 16
    movi    a15, 164
    s8i     a13, a5, 76
    l16ui   a4, a5, 74
    srli    a8, a13, 8
    movi    a11, 0x1d4
    add.n   a11, a2, a11
    s8i     a8, a5, 77
    addi    a4, a4, 16
    srli    a8, a8, 8
    s8i     a8, a5, 78
    s8i     a4, a5, 74
    srli    a8, a8, 8
    srli    a4, a4, 8
    s8i     a4, a5, 75
    s8i     a8, a5, 79
    l32i    a3, a5, 76
    L32R    a4, lit_5031e8
    addi.n  a10, a3, 10
    s8i     a15, a3, 0
    s8i     a14, a3, 1
    l32i    a8, a4, 192
    s16i    a9, a3, 2
    callx8  a8
    addi.n  a10, a3, 4
    l32i    a8, a4, 192
    movi    a11, 148
    addmi   a12, a2, 0x200
    l16ui   a12, a12, 228
    add.n   a11, a6, a11
    s16i    a12, a3, 2
    movi.n  a12, 6
    callx8  a8
    mov.n   a10, a2
    mov.n   a11, a7
    movi.n  a13, 2
    s8i     a13, a5, 57
    call8   txrx_send_frame
    mov.n   a2, a10
    retw.n
.Lb_51b47e:
    movi.n  a2, 0
    retw.n
    .size txrx_send_pspoll, . - txrx_send_pspoll

# ---- txrx_encap_and_send  (code 0x91da7c, data view 0x51da7c, 648 bytes)  found by: call
#      module TXRX; name confidence high; removes the 14-byte header, builds the 802.11 header, port check, calls 0x520744
    .section .text.o51da7c, "ax", @progbits
    .balign 4
    .global txrx_encap_and_send
    .type txrx_encap_and_send, @function
txrx_encap_and_send:
    entry   a1, 64
    movi.n  a12, 6
    movi.n  a10, 8
    L32R    a6, lit_50363c
    l32i.n  a4, a3, 16
    L32R    a7, lit_5031e8
    l32i    a5, a4, 68
    l32i    a8, a7, 192
    add.n   a6, a2, a6
    l32i    a9, a4, 64
    l32i    a11, a4, 76
    s32i.n  a11, a1, 16
    or      a9, a9, a10
    l32i    a10, a6, 220
    s32i.n  a10, a1, 28
    s32i    a9, a4, 64
    mov.n   a10, a1
    callx8  a8
    addi.n  a10, a1, 8
    movi.n  a12, 6
    s32i.n  a6, a1, 20
    l32i.n  a11, a1, 16
    l32i    a8, a7, 192
    addi.n  a11, a11, 6
    callx8  a8
    movi.n  a7, 0
    movi.n  a6, 0
    l16ui   a9, a4, 74
    L32R    a14, lit_50332c
    addi    a9, a9, -14
    srli    a15, a9, 8
    bgez    a9, .Lb_51dadf
    L32R    a12, lit_503860
    L32R    a11, lit_503864
    L32R    a10, lit_503868
    memw
    l32i.n  a10, a10, 0
    memw
.Lb_51dadf:
    movi.n  a11, 1
    s8i     a9, a4, 74
    l32i    a13, a4, 76
    s8i     a15, a4, 75
    addi.n  a8, a13, 14
    srli    a15, a8, 8
    s8i     a15, a4, 77
    l16ui   a13, a13, 20
    s8i     a8, a4, 76
    srli    a15, a15, 8
    s8i     a15, a4, 78
    sub     a13, a13, a14
    moveqz  a6, a11, a13
    srli    a15, a15, 8
    s8i     a15, a4, 79
    beqz.n  a5, .Lb_51db14
    l16ui   a8, a5, 36
    bbci    a8, 1, .Lb_51db14
    mov.n   a7, a11
.Lb_51db14:
    mov.n   a10, a5
    mov.n   a11, a6
    call8   txrx_port_open
    bnez.n  a10, .Lb_51db21
    movi.n  a2, -1
    retw.n
.Lb_51db21:
    l32i.n  a9, a1, 20
    movi.n  a10, 24
    l32i    a9, a9, 0x128
    beqz.n  a7, .Lb_51db31
    bnez.n  a6, .Lb_51db31
    movi.n  a10, 26
    j       .Lb_51db31
.Lb_51db31:
    L32R    a11, lit_5032e0
    l32i    a12, a4, 76
    addi    a13, a4, 80
    bbci    a9, 19, .Lb_51db45
    addi.n  a10, a10, 3
    srli    a10, a10, 2
    slli    a10, a10, 2
.Lb_51db45:
    movi.n  a14, 8
    sub     a12, a12, a10
    bgeu    a12, a13, .Lb_51db58
    L32R    a13, lit_5032e4
    memw
    l32i.n  a13, a13, 4
    memw
.Lb_51db58:
    s8i     a12, a4, 76
    l16ui   a15, a4, 74
    srli    a8, a12, 8
    s8i     a8, a4, 77
    srli    a9, a8, 8
    s8i     a9, a4, 78
    add.n   a15, a10, a15
    srli    a13, a9, 8
    movi.n  a10, 0
    s8i     a13, a4, 79
    s8i     a15, a4, 74
    srli    a8, a15, 8
    movi.n  a15, 1
    s8i     a8, a4, 75
    l32i    a9, a4, 76
    s32i.n  a9, a1, 24
    s8i     a14, a9, 0
    l32i    a12, a2, 0x18c
    s16i    a10, a9, 2
    beqi    a12, 1, .Lb_51dba6
    s32i.n  a9, a1, 24
    beqz    a12, .Lb_51dc93
    memw
    addmi   a14, a11, 0x300
    addi    a14, a14, 17
    l32i.n  a14, a14, 0
    memw
    j       .Lb_51dc01
.Lb_51dba6:
    l32i.n  a8, a1, 24
    mov.n   a10, a3
    s8i     a15, a8, 1
    call8   pm_tx_data_ind
    l32i    a9, a4, 64
    movi    a13, 148
    bbci    a9, 13, .Lb_51dbc7
    l32i    a11, a4, 76
    l8ui    a10, a11, 1
    movi.n  a12, 16
    or      a10, a10, a12
    s8i     a10, a11, 1
.Lb_51dbc7:
    movi.n  a12, 6
    l32i.n  a10, a1, 24
    l32i.n  a11, a1, 28
    L32R    a8, lit_5031e8
    add.n   a11, a11, a13
    l32i    a8, a8, 192
    addi.n  a10, a10, 4
    callx8  a8
    addi.n  a11, a1, 8
    movi.n  a12, 6
    L32R    a8, lit_5031e8
    l32i.n  a10, a1, 24
    l32i    a8, a8, 192
    addi.n  a10, a10, 10
    callx8  a8
    mov.n   a11, a1
    movi.n  a12, 6
    L32R    a8, lit_5031e8
    l32i.n  a10, a1, 24
    l32i    a8, a8, 192
    addi    a10, a10, 16
    callx8  a8
    l32i.n  a9, a1, 24
    movi.n  a10, 0
.Lb_51dc01:
    beqz.n  a7, .Lb_51dc39
    bnez.n  a6, .Lb_51dc39
    movi    a15, 128
    l8ui    a14, a9, 0
    l8ui    a12, a4, 62
    s8i     a10, a9, 25
    or      a14, a14, a15
    extui   a13, a12, 0, 4
    s8i     a13, a9, 24
    s8i     a14, a9, 0
    L32R    a13, lit_5035fc
    addx2   a12, a12, a2
    add.n   a12, a12, a13
    l16ui   a13, a12, 254
    slli    a13, a13, 4
    s16i    a13, a9, 22
    l16ui   a11, a12, 254
    addi.n  a11, a11, 1
    s16i    a11, a12, 254
    j       .Lb_51dc4c
.Lb_51dc39:
    l32i.n  a11, a1, 20
    l16ui   a12, a11, 0x122
    slli    a12, a12, 4
    s16i    a12, a9, 22
    l16ui   a8, a11, 0x122
    addi.n  a8, a8, 1
    s16i    a8, a11, 0x122
.Lb_51dc4c:
    beqz.n  a5, .Lb_51dc73
    l16ui   a13, a5, 36
    movi.n  a11, 64
    bbci    a13, 6, .Lb_51dc73
    beqz.n  a6, .Lb_51dc5f
    l32i.n  a14, a1, 28
    l8ui    a14, a14, 97
    beqz.n  a14, .Lb_51dc73
.Lb_51dc5f:
    l32i    a8, a4, 64
    movi.n  a12, 16
    or      a8, a8, a12
    s32i    a8, a4, 64
    l8ui    a15, a9, 1
    or      a15, a15, a11
    s8i     a15, a9, 1
.Lb_51dc73:
    s8i     a10, a4, 57
    l8ui    a13, a9, 4
    L32R    a15, lit_50333c
    bbci    a13, 0, .Lb_51dc88
    l32i    a14, a4, 64
    or      a14, a14, a15
    s32i    a14, a4, 64
.Lb_51dc88:
    mov.n   a10, a2
    mov.n   a11, a3
    call8   txrx_send_frame
    mov.n   a2, a10
    retw.n
.Lb_51dc93:
    mov.n   a10, a2
    mov.n   a11, a3
    addi    a12, a4, 56
    movi.n  a15, 0
    s8i     a15, a9, 1
    l8ui    a14, a1, 0
    mov.n   a13, a5
    extui   a14, a14, 0, 1
    call8   pm_adhoc_tx_data_ind
    mov.n   a10, a2
    call8   pm_adhoc_ps_enabled
    beqz.n  a10, .Lb_51dcc4
    l32i    a9, a4, 64
    bbci    a9, 2, .Lb_51dcc4
    l32i.n  a11, a1, 24
    l8ui    a10, a11, 1
    movi.n  a12, 32
    or      a10, a10, a12
    s8i     a10, a11, 1
.Lb_51dcc4:
    mov.n   a11, a1
    movi.n  a12, 6
    L32R    a8, lit_5031e8
    l32i.n  a10, a1, 24
    l32i    a8, a8, 192
    addi.n  a10, a10, 4
    callx8  a8
    addi.n  a11, a1, 8
    movi.n  a12, 6
    L32R    a8, lit_5031e8
    l32i.n  a10, a1, 24
    l32i    a8, a8, 192
    addi.n  a10, a10, 10
    callx8  a8
    L32R    a8, lit_5031e8
    movi    a12, 148
    l32i.n  a10, a1, 24
    l32i.n  a11, a1, 28
    addi    a10, a10, 16
    add.n   a11, a11, a12
    l32i    a8, a8, 192
    movi.n  a12, 6
    callx8  a8
    l32i.n  a9, a1, 24
    movi.n  a10, 0
    j       .Lb_51dc01
    .size txrx_encap_and_send, . - txrx_encap_and_send

# ---- txrx_port_open  (code 0x91dd18, data view 0x51dd18, 29 bytes)  found by: call
#      module TXRX; name confidence medium; node+0x8c: 2 open, 1 EAPOL only
    .section .text.o51dd18, "ax", @progbits
    .balign 4
    .global txrx_port_open
    .type txrx_port_open, @function
txrx_port_open:
    entry   a1, 32
    l8ui    a2, a2, 140
    bnei    a2, 2, .Lb_51dd25
    movi.n  a2, 1
    retw.n
.Lb_51dd25:
    beqi    a2, 1, .Lb_51dd2c
    movi.n  a2, 0
    retw.n
.Lb_51dd2c:
    movi.n  a4, 1
    movnez  a3, a4, a3
    mov.n   a2, a3
    retw.n
    .size txrx_port_open, . - txrx_port_open

# ---- txrx_init  (code 0x91f2b8, data view 0x51f2b8, 209 bytes)  found by: call
#      module TXRX; name confidence high; allocates the 0x9b8 context, builds pools, creates four queues, registers interrupt handlers and the drain timer
    .section .text.o51f2b8, "ax", @progbits
    .balign 4
    .global txrx_init
    .type txrx_init, @function
txrx_init:
    entry   a1, 32
    L32R    a4, lit_503900
    l32i.n  a8, a4, 0
    L32R    a3, lit_5031e8
    bnez.n  a8, .Lb_51f2d1
    movi.n  a10, 0
    l32i.n  a8, a3, 16
    L32R    a11, lit_503910
    callx8  a8
    s32i.n  a10, a4, 0
.Lb_51f2d1:
    l32i    a8, a3, 0x248
    L32R    a10, lit_503914
    callx8  a8
    mov.n   a10, a2
    call8   txrx_build_pool
    mov.n   a10, a2
    movi.n  a11, 0
    movi.n  a12, 1
    call8   txrx_ac_txq_create
    mov.n   a10, a2
    movi.n  a11, 1
    movi.n  a12, 0
    call8   txrx_ac_txq_create
    mov.n   a10, a2
    movi.n  a11, 2
    movi.n  a12, 2
    call8   txrx_ac_txq_create
    mov.n   a10, a2
    movi.n  a11, 3
    movi.n  a12, 3
    call8   txrx_ac_txq_create
    mov.n   a10, a2
    call8   txrx_holdq_init
    mov.n   a10, a2
    movi.n  a9, 1
    s32i    a9, a2, 0x18c
    call8   txrx_wmm_init
    mov.n   a10, a2
    call8   txrx_opt_frame_init
    call8   txrx_mcast_filter_clear
    movi.n  a10, 9
    L32R    a11, lit_503918
    mov.n   a12, a2
    L32R    a14, lit_50391c
    L32R    a15, lit_503920
    l32i    a8, a3, 100
    L32R    a13, lit_503924
    movi.n  a5, 0
    add.n   a13, a2, a13
    s32i    a5, a13, 0x204
    s32i    a5, a13, 0x368
    l32i    a9, a13, 148
    s32i    a15, a13, 152
    or      a9, a9, a14
    s32i    a9, a13, 148
    callx8  a8
    mov.n   a10, a2
    movi.n  a11, 4
    L32R    a12, lit_503928
    call8   wlan_intr_register
    mov.n   a10, a2
    movi.n  a11, 2
    L32R    a12, lit_50392c
    call8   wlan_intr_register
    mov.n   a10, a2
    L32R    a11, lit_503438
    L32R    a12, lit_503930
    call8   wlan_intr_register
    mov.n   a12, a2
    L32R    a11, lit_503934
    l32i.n  a10, a4, 0
    l32i    a8, a3, 0x140
    add.n   a10, a10, a11
    L32R    a11, lit_503938
    callx8  a8
    l32i.n  a13, a4, 0
    addmi   a13, a13, 0x900
    s32i    a2, a13, 180
    l32i.n  a12, a4, 0
    addmi   a12, a12, 0x900
    s8i     a5, a12, 172
    retw.n
    .size txrx_init, . - txrx_init

# ---- txrx_data_from_host  (code 0x91f420, data view 0x51f420, 271 bytes)  found by: call
#      module TXRX; name confidence high; only caller is the data endpoint callback 0x51bc04; priority to access category; hold-queue test; calls 0x51da7c
    .section .text.o51f420, "ax", @progbits
    .balign 4
    .global txrx_data_from_host
    .type txrx_data_from_host, @function
txrx_data_from_host:
    entry   a1, 32
    movi    a13, 0x328
    L32R    a10, lit_503900
    l32i.n  a6, a4, 16
    movi.n  a14, 0
    s32i    a14, a6, 68
    s8i     a3, a6, 56
    l32i.n  a12, a10, 0
    s32i    a14, a6, 64
    add.n   a12, a12, a13
    l8ui    a11, a12, 128
    bnez.n  a11, .Lb_51f450
    L32R    a9, lit_503604
    L32R    a8, lit_503890
    L32R    a15, lit_503898
    memw
    l32i.n  a15, a15, 20
    memw
.Lb_51f450:
    addi.n  a15, a11, -1
    s8i     a15, a12, 128
    l16ui   a15, a4, 8
    l32i.n  a11, a4, 4
    s8i     a11, a6, 76
    s8i     a15, a6, 74
    srli    a8, a15, 8
    srli    a9, a11, 8
    s8i     a9, a6, 77
    s8i     a8, a6, 75
    srli    a13, a9, 8
    s8i     a13, a6, 78
    srli    a14, a13, 8
    s8i     a14, a6, 79
    l16ui   a14, a6, 74
    movi.n  a13, 13
    bgeu    a13, a14, .Lb_51f4a1
    addmi   a8, a2, 0x1100
    l32i    a8, a8, 192
    movi.n  a7, 1
    beqz.n  a8, .Lb_51f4a1
    l32i    a9, a2, 0x18c
    bnei    a9, 1, .Lb_51f4ae
    movi    a10, 0x244
    add.n   a10, a2, a10
    j       .Lb_51f4c0
.Lb_51f498:
    mov.n   a10, a2
    mov.n   a11, a4
    call8   txrx_encap_and_send
    beqz.n  a10, .Lb_51f4aa
.Lb_51f4a1:
    beqz.n  a4, .Lb_51f4aa
    mov.n   a10, a4
    mov.n   a11, a3
    call8   txrx_host_buf_return
.Lb_51f4aa:
    movi.n  a2, 0
    retw.n
.Lb_51f4ae:
    l8ui    a12, a11, 0
    bbci    a12, 0, .Lb_51f4b9
    movi    a11, 0x1d4
    add.n   a11, a2, a11
.Lb_51f4b9:
    mov.n   a10, a2
    movi.n  a12, 0
    call8   wlan_node_find
.Lb_51f4c0:
    beqz    a10, .Lb_51f4a1
    s32i    a10, a6, 68
    extui   a10, a5, 0, 3
    s8i     a10, a6, 62
    beqz.n  a10, .Lb_51f4e2
    bgeui   a10, 3, .Lb_51f4d6
    movi.n  a9, 1
    j       .Lb_51f4dd
.Lb_51f4d6:
    movi.n  a9, 2
    bltui   a10, 6, .Lb_51f4dd
    movi.n  a9, 3
.Lb_51f4dd:
    mov.n   a11, a9
    j       .Lb_51f4e5
.Lb_51f4e2:
    movi    a11, 0
.Lb_51f4e5:
    s8i     a11, a6, 60
    addi    a10, a6, 56
    call8   txrx_ac_admission_downgrade
    or      a10, a2, a2
    or      a11, a4, a4
    call8   txrx_park_eapol_msg4
    movi.n  a12, 28
    beq     a10, a12, .Lb_51f4aa
    l32i    a13, a2, 0x18c
    L32R    a14, lit_503900
    addi.n  a13, a13, -1
    bnez    a13, .Lb_51f498
    l8ui    a10, a6, 60
    l32i.n  a14, a14, 0
    ssl     a10
    addmi   a14, a14, 0x900
    l32i    a14, a14, 96
    sll     a11, a7
    bany    a11, a14, .Lb_51f527
    extui   a10, a11, 0, 8
    call8   txrx_data_holdq_all_empty
    bnez    a10, .Lb_51f498
    l8ui    a10, a6, 60
.Lb_51f527:
    mov.n   a11, a4
    call8   txrx_data_holdq_enqueue
    j       .Lb_51f4aa
    .size txrx_data_from_host, . - txrx_data_from_host

# ---- txrx_hw_txq_all_empty  (code 0x91f544, data view 0x51f544, 72 bytes)  found by: call
#      module TXRX; name confidence high; loop of 5 over txrx+0x380[ac] head pointers; returns 1 when all masked queues are empty
    .section .text.o51f544, "ax", @progbits
    .balign 4
    .global txrx_hw_txq_all_empty
    .type txrx_hw_txq_all_empty, @function
txrx_hw_txq_all_empty:
    entry   a1, 32
    movi.n  a8, 1
    movi.n  a5, 0
    extui   a6, a2, 0, 8
    L32R    a7, lit_503900
    movi.n  a2, 5
    l32i.n  a7, a7, 0
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a2, .Lb_51f589
    .end transform
    bbc     a6, a5, .Lb_51f584
    addx4   a2, a5, a7
    l32i    a2, a2, 0x380
    l32i.n  a9, a2, 8
    beqz.n  a9, .Lb_51f584
    l32i.n  a3, a2, 16
    movi.n  a8, 0
    beqz.n  a3, .Lb_51f56f
.Lb_51f56b:
    mov.n   a2, a8
    retw.n
.Lb_51f56f:
    L32R    a10, lit_5036c8
    L32R    a9, lit_503944
    L32R    a11, lit_503940
    memw
    l32i    a11, a11, 116
    memw
    j       .Lb_51f56b
.Lb_51f584:
    addi.n  a5, a5, 1
    extui   a5, a5, 0, 8
.Lb_51f589:
    j       .Lb_51f56b
    .size txrx_hw_txq_all_empty, . - txrx_hw_txq_all_empty

# ---- txrx_data_holdq_all_empty  (code 0x91f58c, data view 0x51f58c, 73 bytes)  found by: call
#      module TXRX; name confidence high; loop of 5 over txrx+0x178+0x18*ac
    .section .text.o51f58c, "ax", @progbits
    .balign 4
    .global txrx_data_holdq_all_empty
    .type txrx_data_holdq_all_empty, @function
txrx_data_holdq_all_empty:
    entry   a1, 32
    movi.n  a8, 1
    movi.n  a5, 0
    extui   a6, a2, 0, 8
    L32R    a7, lit_503900
    movi.n  a2, 5
    l32i.n  a7, a7, 0
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a2, .Lb_51f5d2
    .end transform
    bbc     a6, a5, .Lb_51f5cd
    addx2   a2, a5, a5
    addx8   a2, a2, a7
    l32i    a9, a2, 0x178
    beqz.n  a9, .Lb_51f5cd
    l32i    a3, a2, 0x180
    movi.n  a8, 0
    beqz.n  a3, .Lb_51f5b9
.Lb_51f5b5:
    mov.n   a2, a8
    retw.n
.Lb_51f5b9:
    L32R    a10, lit_5036c8
    L32R    a9, lit_5036cc
    L32R    a11, lit_5036d0
    memw
    l32i.n  a11, a11, 20
    memw
    j       .Lb_51f5b5
.Lb_51f5cd:
    addi.n  a5, a5, 1
    extui   a5, a5, 0, 8
.Lb_51f5d2:
    j       .Lb_51f5b5
    .size txrx_data_holdq_all_empty, . - txrx_data_holdq_all_empty

# ---- txrx_get_rm_buffer  (code 0x91f5d8, data view 0x51f5d8, 95 bytes)  found by: call
#      module TXRX; name confidence high; string "TXRX_GetRmBuffer"
    .section .text.o51f5d8, "ax", @progbits
    .balign 4
    .global txrx_get_rm_buffer
    .type txrx_get_rm_buffer, @function
txrx_get_rm_buffer:
    entry   a1, 32
    L32R    a9, lit_503900
    l32i.n  a9, a9, 0
    movi    a10, 0x7b0
    add.n   a9, a9, a10
    l32i    a8, a9, 0x1f8
    l32i    a2, a9, 0x200
    bnez.n  a8, .Lb_51f624
    beqz.n  a2, .Lb_51f624
    movi    a13, 0x200
    movi.n  a14, 0
    l32i.n  a11, a2, 16
    movi.n  a15, 1
    addi    a12, a11, 116
    s32i    a15, a9, 0x1f8
    s8i     a14, a11, 74
    s8i     a14, a11, 75
    s32i    a14, a11, 68
    s8i     a14, a11, 63
    s32i    a13, a11, 64
    srli    a10, a12, 8
    s8i     a10, a11, 77
    s8i     a12, a11, 76
    srli    a10, a10, 8
    s8i     a10, a11, 78
    srli    a10, a10, 8
    s8i     a10, a11, 79
    retw.n
.Lb_51f624:
    L32R    a8, lit_5031e8
    L32R    a10, lit_503948
    l32i    a8, a8, 0x104
    L32R    a11, lit_50394c
    callx8  a8
    movi.n  a2, 0
    retw.n
    .size txrx_get_rm_buffer, . - txrx_get_rm_buffer

# ---- txrx_get_tx_buf  (code 0x91f638, data view 0x51f638, 231 bytes)  found by: call
#      module TXRX; name confidence high; draws from txrx+0xb4 (management) or txrx+0xc0 (small); string "Out of Sm Buffers"
    .section .text.o51f638, "ax", @progbits
    .balign 4
    .global txrx_get_tx_buf
    .type txrx_get_tx_buf, @function
txrx_get_tx_buf:
    entry   a1, 32
    movi.n  a7, 1
    L32R    a9, lit_503900
    L32R    a6, lit_503374
    l32i.n  a10, a9, 0
    beqz    a5, .Lb_51f6c5
    l8ui    a8, a10, 200
    movi.n  a5, 0
    bgeui   a8, 2, .Lb_51f66b
.Lb_51f650:
    or      a10, a2, a2
    ssl     a5
    sll     a11, a7
    call8   txrx_tx_reap_queue
    addi    a5, a5, 1
    extui   a5, a5, 0, 8
    bnei    a5, 5, .Lb_51f650
    L32R    a9, lit_503900
    l32i    a10, a9, 0
.Lb_51f66b:
    l32i    a8, a10, 192
    mov.n   a11, a8
    mov.n   a2, a8
    bnez.n  a8, .Lb_51f69a
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x104
    L32R    a10, lit_503950
    callx8  a8
    L32R    a10, lit_503900
    L32R    a11, lit_503954
    memw
    l32i    a11, a11, 84
    memw
    l32i.n  a10, a10, 0
    L32R    a12, lit_503360
    l32i    a11, a10, 192
    L32R    a9, lit_503958
.Lb_51f69a:
    l32i.n  a13, a11, 20
    s32i    a13, a10, 192
    bnez.n  a13, .Lb_51f6a9
    movi    a14, 192
    add.n   a14, a10, a14
    s32i    a14, a10, 196
.Lb_51f6a9:
    l8ui    a8, a10, 200
    L32R    a15, lit_50395c
    addi.n  a8, a8, -1
    s8i     a8, a10, 200
    bany    a3, a15, .Lb_51f6f0
    memw
    addi    a9, a6, 49
    l32i.n  a9, a9, 0
    memw
    j       .Lb_51f6f0
.Lb_51f6c5:
    l32i    a2, a10, 180
    beqz    a2, .Lb_51f71d
    l32i.n  a11, a2, 20
    s32i    a11, a10, 180
    bnez.n  a11, .Lb_51f6da
    movi    a12, 180
    add.n   a12, a10, a12
    s32i    a12, a10, 184
.Lb_51f6da:
    l8ui    a13, a10, 188
    addi.n  a13, a13, -1
    s8i     a13, a10, 188
    bbsi    a3, 0, .Lb_51f6f0
    memw
    addi    a14, a6, 125
    l32i.n  a14, a14, 20
    memw
.Lb_51f6f0:
    beqz.n  a2, .Lb_51f71d
    l32i.n  a8, a2, 16
    movi.n  a9, 0
    s8i     a9, a8, 74
    s8i     a9, a8, 75
    s32i    a9, a8, 68
    s32i    a3, a8, 64
    addi    a15, a8, 116
    s8i     a15, a8, 76
    s8i     a4, a8, 63
    srli    a15, a15, 8
    s8i     a15, a8, 77
    srli    a15, a15, 8
    s8i     a15, a8, 78
    srli    a15, a15, 8
    s8i     a15, a8, 79
.Lb_51f71d:
    retw.n
    .size txrx_get_tx_buf, . - txrx_get_tx_buf

# ---- txrx_holdq_init  (code 0x91fec0, data view 0x51fec0, 100 bytes)  found by: call
#      module TXRX; name confidence medium; loop of 17 initializing the 0x18-byte lists at txrx+0x170 and the list at txrx+0x308
    .section .text.o51fec0, "ax", @progbits
    .balign 4
    .global txrx_holdq_init
    .type txrx_holdq_init, @function
txrx_holdq_init:
    entry   a1, 32
    movi.n  a2, 0
    movi.n  a5, 0
    L32R    a7, lit_503900
    movi.n  a6, 17
    l32i.n  a7, a7, 0
    movi    a4, 0x178
    add.n   a4, a7, a4
    mov.n   a3, a7
.Lb_51fed5:
    mov.n   a10, a2
    movi.n  a11, 5
    call8   lib_umodsi3
    s32i    a10, a3, 0x170
    s32i    a5, a3, 0x174
    s32i    a5, a3, 0x178
    s32i    a5, a3, 0x180
    s32i    a5, a3, 0x184
    addi.n  a2, a2, 1
    s32i    a4, a3, 0x17c
    addi    a3, a3, 24
    addi    a4, a4, 24
    bne     a2, a6, .Lb_51fed5
    mov.n   a3, a7
    movi.n  a2, 0
    movi.n  a8, 5
    movi    a9, 0x310
    add     a9, a7, a9
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a8, .Lb_51ff22
    .end transform
    s32i    a5, a3, 0x30c
    s32i    a5, a3, 0x310
    s32i    a5, a3, 0x318
    s32i    a5, a3, 0x31c
    s32i    a9, a3, 0x314
    s32i    a2, a3, 0x308
    addi    a3, a3, 24
    addi.n  a2, a2, 1
    addi    a9, a9, 24
.Lb_51ff22:
    retw.n
    .size txrx_holdq_init, . - txrx_holdq_init

# ---- txrx_hw_txq_setup  (code 0x91ff24, data view 0x51ff24, 223 bytes)  found by: call
#      module TXRX; name confidence high; hal+0x160 then hal+0x158 with a 0x38-byte property block; fills txrx+0xf8+0x18*q
    .section .text.o51ff24, "ax", @progbits
    .balign 4
    .global txrx_hw_txq_setup
    .type txrx_hw_txq_setup, @function
txrx_hw_txq_setup:
    entry   a1, 96
    mov.n   a10, a1
    L32R    a8, lit_5031e8
    movi.n  a11, 0
    l32i    a8, a8, 188
    movi.n  a12, 56
    callx8  a8
    s32i.n  a4, a1, 4
    bnei    a5, 3, .Lb_51ff40
    movi.n  a9, 6
    j       .Lb_51ff59
.Lb_51ff40:
    bnei    a5, 4, .Lb_51ff48
    movi.n  a9, 6
    j       .Lb_51ff59
.Lb_51ff48:
    bnei    a5, 2, .Lb_51ff50
    movi.n  a9, 5
    j       .Lb_51ff59
.Lb_51ff50:
    addi.n  a11, a5, -1
    movi.n  a10, 1
    movi.n  a9, 0
    moveqz  a9, a10, a11
.Lb_51ff59:
    s32i.n  a9, a1, 12
    bnei    a5, 3, .Lb_51ff63
    movi.n  a11, 7
    j       .Lb_51ff7c
.Lb_51ff63:
    bnei    a5, 4, .Lb_51ff6b
    movi.n  a11, 7
    j       .Lb_51ff7c
.Lb_51ff6b:
    bnei    a5, 2, .Lb_51ff73
    movi.n  a11, 4
    j       .Lb_51ff7c
.Lb_51ff73:
    addi.n  a13, a5, -1
    movi.n  a12, 2
    movi.n  a11, 3
    moveqz  a11, a12, a13
.Lb_51ff7c:
    s32i.n  a11, a1, 16
    L32R    a2, lit_50328c
    movi.n  a10, -1
    movi.n  a9, 71
    s32i.n  a9, a1, 8
    s32i.n  a10, a1, 20
    s32i.n  a10, a1, 24
    l32i.n  a8, a2, 0
    s32i.n  a10, a1, 28
    l32i    a8, a8, 0x160
    mov.n   a10, a3
    callx8  a8
    mov.n   a3, a10
    bnei    a10, -1, .Lb_51ffa0
    movi.n  a2, 0
    retw.n
.Lb_51ffa0:
    blti    a10, 5, .Lb_51ffb5
    L32R    a12, lit_5039ac
    L32R    a13, lit_5033a4
    L32R    a11, lit_5039b0
    memw
    l32i    a11, a11, 100
    memw
.Lb_51ffb5:
    mov.n   a10, a3
    l32i.n  a8, a2, 0
    mov.n   a11, a1
    l32i    a8, a8, 0x158
    movi.n  a12, 0
    callx8  a8
    movi    a2, 248
    addx2   a10, a3, a3
    ssl     a3
    L32R    a11, lit_503900
    movi.n  a12, 1
    l32i.n  a11, a11, 0
    sll     a12, a12
    addx8   a10, a10, a11
    l32i    a9, a11, 244
    add.n   a2, a10, a2
    bany    a9, a12, .Lb_520001
    s32i    a3, a10, 248
    addmi   a14, a10, 0x100
    movi.n  a15, 0
    s32i    a15, a10, 0x10c
    s32i    a15, a10, 0x108
    s32i    a15, a10, 0x100
    s32i    a15, a10, 252
    s32i    a14, a10, 0x104
    l32i    a13, a11, 244
    or      a13, a13, a12
    s32i    a13, a11, 244
.Lb_520001:
    retw.n
    .size txrx_hw_txq_setup, . - txrx_hw_txq_setup

# ---- txrx_hw_txq_release  (code 0x920004, data view 0x520004, 66 bytes)  found by: call
#      module TXRX; name confidence high; hal+0x164, clears the queue bit in txrx+0xf4
    .section .text.o520004, "ax", @progbits
    .balign 4
    .global txrx_hw_txq_release
    .type txrx_hw_txq_release, @function
txrx_hw_txq_release:
    entry   a1, 32
    bnez.n  a3, .Lb_52001a
    L32R    a10, lit_50374c
    L32R    a9, lit_5039b4
    L32R    a8, lit_5039b8
    memw
    l32i.n  a8, a8, 0
    memw
.Lb_52001a:
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 0x164
    l32i.n  a10, a3, 0
    callx8  a8
    movi.n  a11, 1
    l32i.n  a12, a3, 0
    L32R    a10, lit_503900
    ssl     a12
    l32i.n  a10, a10, 0
    movi.n  a12, -1
    sll     a11, a11
    l32i    a9, a10, 244
    xor     a11, a11, a12
    and     a9, a9, a11
    s32i    a9, a10, 244
    retw.n
    .size txrx_hw_txq_release, . - txrx_hw_txq_release

# ---- txrx_fifth_queue_setup  (code 0x920048, data view 0x520048, 97 bytes)  found by: call
#      module TXRX; name confidence medium; creates or releases the type-3 queue at txrx+0x390 in station mode
    .section .text.o520048, "ax", @progbits
    .balign 4
    .global txrx_fifth_queue_setup
    .type txrx_fifth_queue_setup, @function
txrx_fifth_queue_setup:
    entry   a1, 32
    l32i    a8, a2, 0x18c
    L32R    a4, lit_503900
    bnei    a8, 1, .Lb_520082
    beqz.n  a3, .Lb_520089
    mov.n   a10, a2
    movi.n  a11, 3
    movi.n  a12, 4
    movi.n  a13, 4
    call8   txrx_hw_txq_setup
    l32i.n  a12, a4, 0
    L32R    a15, lit_50374c
    s32i    a10, a12, 0x390
    bnez.n  a10, .Lb_520079
    L32R    a14, lit_503750
    L32R    a13, lit_503748
    memw
    l32i.n  a13, a13, 4
    memw
.Lb_520079:
    mov.n   a10, a2
    movi.n  a11, 4
    call8   txrx_ac_set_contention
    retw.n
.Lb_520082:
    mov.n   a10, a2
    call8   txrx_wmm_apply_default_params
.Lb_520087:
    retw.n
.Lb_520089:
    mov.n   a10, a2
    call8   txrx_wmm_apply_default_params
    l32i.n  a12, a4, 0
    l32i    a8, a12, 244
    bbci    a8, 4, .Lb_520087
    mov.n   a10, a2
    movi    a11, 0x158
    add.n   a11, a12, a11
    call8   txrx_hw_txq_release
    l32i.n  a13, a4, 0
    movi.n  a12, 0
    s32i    a12, a13, 0x390
    retw.n
    .size txrx_fifth_queue_setup, . - txrx_fifth_queue_setup

# ---- txrx_ac_txq_create  (code 0x9200ac, data view 0x5200ac, 60 bytes)  found by: call
#      module TXRX; name confidence high; maps access category to queue record (txrx+0x380, +0x394)
    .section .text.o5200ac, "ax", @progbits
    .balign 4
    .global txrx_ac_txq_create
    .type txrx_ac_txq_create, @function
txrx_ac_txq_create:
    entry   a1, 32
    mov.n   a12, a4
    mov.n   a10, a2
    blti    a3, 5, .Lb_5200c4
    L32R    a9, lit_50344c
    L32R    a8, lit_5039bc
    memw
    l32i.n  a8, a8, 0
    memw
.Lb_5200c4:
    movi.n  a11, 1
    mov.n   a13, a3
    call8   txrx_hw_txq_setup
    beqz.n  a10, .Lb_5200e4
    L32R    a13, lit_503900
    l32i.n  a12, a10, 0
    l32i.n  a13, a13, 0
    movi.n  a2, 1
    addx4   a12, a12, a13
    addx4   a13, a3, a13
    s32i    a10, a13, 0x380
    s32i    a3, a12, 0x394
    retw.n
.Lb_5200e4:
    movi.n  a2, 0
    retw.n
    .size txrx_ac_txq_create, . - txrx_ac_txq_create

# ---- txrx_pause_data_txq  (code 0x920154, data view 0x520154, 131 bytes)  found by: call
#      module TXRX; name confidence high; log 0x900d0000 PAUSE_DATA_TXQ; nesting counters txrx+0x968
    .section .text.o520154, "ax", @progbits
    .balign 4
    .global txrx_pause_data_txq
    .type txrx_pause_data_txq, @function
txrx_pause_data_txq:
    entry   a1, 32
    extui   a4, a2, 0, 8
    movi.n  a3, 0
    L32R    a5, lit_5039c0
    L32R    a7, lit_503900
    movi.n  a6, 1
.Lb_520164:
    ssl     a3
    sll     a13, a6
    bnone   a4, a13, .Lb_5201cd
    L32R    a10, lit_5039c4
    l32i.n  a9, a7, 0
    mov.n   a11, a3
    add.n   a9, a9, a3
    add.n   a9, a9, a5
    l8ui    a8, a9, 128
    movi    a15, 0x764
    slli    a8, a8, 24
    srai    a8, a8, 24
    addi.n  a8, a8, 1
    s8i     a8, a9, 128
    l32i.n  a14, a7, 0
    L32R    a8, lit_5031e8
    add.n   a12, a14, a3
    add.n   a14, a14, a15
    l32i    a15, a14, 0x1fc
    add.n   a12, a12, a5
    or      a13, a13, a15
    s32i    a13, a14, 0x1fc
    l8ui    a12, a12, 128
    l32i    a8, a8, 0x1b0
    slli    a12, a12, 24
    srai    a12, a12, 24
    callx8  a8
    l32i.n  a10, a7, 0
    add.n   a10, a10, a3
    add.n   a10, a10, a5
    l8ui    a10, a10, 128
    slli    a10, a10, 24
    srai    a10, a10, 24
    bgei    a10, 1, .Lb_5201cd
    memw
    L32R    a11, lit_503778
    L32R    a11, lit_5039c8
    l32i    a11, a11, 68
    memw
.Lb_5201cd:
    addi.n  a3, a3, 1
    extui   a3, a3, 0, 8
    bnei    a3, 5, .Lb_520164
    retw.n
    .size txrx_pause_data_txq, . - txrx_pause_data_txq

# ---- txrx_wait_for_txq_drain  (code 0x9201d8, data view 0x5201d8, 183 bytes)  found by: call
#      module TXRX; name confidence high; keeps symbol name without the mgmtbuf prefix; arguments (wlan, timeout_ms, client)
    .section .text.o5201d8, "ax", @progbits
    .balign 4
    .global txrx_wait_for_txq_drain
    .type txrx_wait_for_txq_drain, @function
txrx_wait_for_txq_drain:
    entry   a1, 32
    L32R    a10, lit_5039cc
    L32R    a5, lit_5031e8
    mov.n   a11, a3
    l32i    a8, a5, 0x1b0
    mov.n   a12, a4
    callx8  a8
    movi.n  a10, 15
    call8   txrx_hw_txq_all_empty
    movi.n  a12, -1
    L32R    a7, lit_503900
    movi    a9, 0x778
    beqz.n  a10, .Lb_520233
    movi.n  a2, 2
    bnez.n  a3, .Lb_52020e
    l32i.n  a11, a7, 0
    add.n   a11, a11, a9
    l32i    a10, a11, 0x200
    xor     a13, a4, a12
    and     a10, a10, a13
    s32i    a10, a11, 0x200
.Lb_52020e:
    retw.n
.Lb_520210:
    l32i    a9, a12, 0x1fc
.Lb_520213:
    beqi    a9, 1, .Lb_52022f
    s32i    a13, a12, 0x1fc
    l32i    a8, a5, 0x138
    add.n   a10, a11, a6
    callx8  a8
    mov.n   a11, a3
    movi.n  a12, 0
    l32i.n  a10, a7, 0
    l32i    a8, a5, 0x134
    add.n   a10, a10, a6
    callx8  a8
.Lb_52022f:
    movi.n  a2, 5
    retw.n
.Lb_520233:
    l32i.n  a11, a7, 0
    L32R    a6, lit_503934
    bnez.n  a3, .Lb_520271
    movi    a3, 0x778
    l32i    a8, a5, 0x138
    add.n   a10, a11, a6
    callx8  a8
    movi.n  a9, 31
    l32i    a10, a2, 0x18c
    movi.n  a11, 15
    addi.n  a10, a10, -1
    moveqz  a11, a9, a10
    mov.n   a10, a2
    call8   txrx_flush_txqs
    movi.n  a2, 4
    movi.n  a14, 0
    l32i.n  a12, a7, 0
    movi.n  a13, -1
    xor     a13, a4, a13
    add.n   a12, a12, a3
    l32i    a11, a12, 0x200
    s32i    a14, a12, 0x1fc
    and     a11, a11, a13
    s32i    a11, a12, 0x200
    retw.n
.Lb_520271:
    movi.n  a13, 1
    L32R    a14, lit_503408
    add.n   a12, a11, a9
    l32i    a15, a12, 0x200
    sub     a14, a3, a14
    or      a15, a4, a15
    s32i    a15, a12, 0x200
    bnez    a14, .Lb_520210
    mov.n   a9, a13
    s32i    a13, a12, 0x1fc
    j       .Lb_520213
    .size txrx_wait_for_txq_drain, . - txrx_wait_for_txq_drain

# ---- txrx_data_holdq_enqueue  (code 0x9202cc, data view 0x5202cc, 83 bytes)  found by: call
#      module TXRX; name confidence high; log 0x900b0000 ENQUEUE_INTO_DATA_SFQ
    .section .text.o5202cc, "ax", @progbits
    .balign 4
    .global txrx_data_holdq_enqueue
    .type txrx_data_holdq_enqueue, @function
txrx_data_holdq_enqueue:
    entry   a1, 32
    extui   a11, a2, 0, 8
    bltui   a11, 5, .Lb_5202e7
    L32R    a9, lit_5037a4
    L32R    a10, lit_50345c
    L32R    a8, lit_5037a0
    memw
    l32i    a8, a8, 100
    memw
.Lb_5202e7:
    addi    a13, a3, 20
    addx2   a9, a11, a11
    L32R    a8, lit_5031e8
    L32R    a10, lit_503900
    movi.n  a12, 0
    s32i.n  a12, a3, 20
    l32i.n  a10, a10, 0
    l32i    a8, a8, 0x1b0
    addx8   a9, a9, a10
    L32R    a10, lit_5039d4
    l32i    a15, a9, 0x17c
    l32i    a12, a9, 0x180
    l32i    a14, a9, 0x184
    addi.n  a12, a12, 1
    addi.n  a14, a14, 1
    s32i.n  a3, a15, 0
    s32i    a13, a9, 0x17c
    s32i    a14, a9, 0x184
    s32i    a12, a9, 0x180
    callx8  a8
    retw.n
    .size txrx_data_holdq_enqueue, . - txrx_data_holdq_enqueue

# ---- txrx_data_holdq_flush  (code 0x920320, data view 0x520320, 145 bytes)  found by: call
#      module TXRX; name confidence high; log 0x900c0000 DEQUEUE_FROM_DATA_SFQ; sends with 0x51da7c
    .section .text.o520320, "ax", @progbits
    .balign 4
    .global txrx_data_holdq_flush
    .type txrx_data_holdq_flush, @function
txrx_data_holdq_flush:
    entry   a1, 48
    movi    a8, 0x170
    movi    a5, 0x78c
    L32R    a9, lit_503900
    extui   a4, a2, 0, 8
    l32i.n  a9, a9, 0
    addx2   a2, a4, a4
    addx8   a2, a2, a9
    add.n   a5, a9, a5
    l32i    a5, a5, 0x228
    bltui   a4, 5, .Lb_52034d
    L32R    a11, lit_5039d8
    L32R    a10, lit_5039dc
    memw
    l32i.n  a10, a10, 0
    memw
.Lb_52034d:
    l32i    a12, a2, 0x178
    add.n   a2, a2, a8
    bnez.n  a12, .Lb_520358
    movi.n  a2, 2
    retw.n
.Lb_520358:
    ssl     a4
    movi.n  a6, 1
    addi.n  a7, a2, 8
    s32i.n  a7, a1, 0
    sll     a6, a6
    L32R    a7, lit_5031e8
.Lb_520367:
    l32i.n  a3, a2, 8
    bnez.n  a3, .Lb_52036f
    movi.n  a2, 4
    retw.n
.Lb_52036f:
    l32i.n  a8, a3, 20
    s32i.n  a8, a2, 8
    bnez.n  a8, .Lb_520379
    l32i.n  a9, a1, 0
    s32i.n  a9, a2, 12
.Lb_520379:
    L32R    a10, lit_5039e0
    mov.n   a11, a4
    l32i.n  a12, a2, 16
    l32i    a8, a7, 0x1b0
    addi.n  a12, a12, -1
    s32i.n  a12, a2, 16
    callx8  a8
    mov.n   a10, a5
    mov.n   a11, a3
    call8   txrx_encap_and_send
    beqz.n  a10, .Lb_52039d
    l32i.n  a11, a3, 16
    mov.n   a10, a3
    l8ui    a11, a11, 56
    call8   txrx_host_buf_return
.Lb_52039d:
    L32R    a12, lit_503900
    l32i.n  a12, a12, 0
    movi    a13, 0x78c
    add.n   a12, a12, a13
    l32i    a12, a12, 0x1d4
    bnone   a12, a6, .Lb_520367
    movi.n  a2, 3
    retw.n
    .size txrx_data_holdq_flush, . - txrx_data_holdq_flush

# ---- txrx_resume_data_txq  (code 0x9203b4, data view 0x5203b4, 199 bytes)  found by: call
#      module TXRX; name confidence high; log 0x900e0000 RESUME_DATA_TXQ
    .section .text.o5203b4, "ax", @progbits
    .balign 4
    .global txrx_resume_data_txq
    .type txrx_resume_data_txq, @function
txrx_resume_data_txq:
    entry   a1, 48
    extui   a4, a2, 0, 8
    L32R    a7, lit_5039c0
    movi.n  a6, 1
    movi.n  a3, 0
    movi.n  a11, 9
    s32i.n  a11, a1, 0
    ssl     a3
    movi    a11, 0x764
    sll     a5, a6
.Lb_5203ce:
    L32R    a2, lit_503900
    bnone   a4, a5, .Lb_52043d
    L32R    a10, lit_5039e4
    mov.n   a11, a3
    l32i.n  a12, a2, 0
    L32R    a8, lit_5031e8
    add.n   a12, a12, a3
    add.n   a12, a12, a7
    l8ui    a12, a12, 128
    l32i    a8, a8, 0x1b0
    slli    a12, a12, 24
    srai    a12, a12, 24
    callx8  a8
    l32i.n  a12, a2, 0
    add.n   a12, a12, a3
    add.n   a12, a12, a7
    l8ui    a9, a12, 128
    movi    a11, 0x764
    slli    a9, a9, 24
    srai    a9, a9, 24
    addi.n  a15, a9, -1
    bgei    a9, 1, .Lb_520419
    memw
    L32R    a13, lit_5039d8
    L32R    a13, lit_5039e8
    L32R    a13, lit_5039ec
    l32i.n  a13, a13, 4
    memw
.Lb_520419:
    s8i     a15, a12, 128
    l32i.n  a9, a2, 0
    add.n   a14, a9, a3
    add.n   a14, a14, a7
    l8ui    a14, a14, 128
    slli    a14, a14, 24
    srai    a14, a14, 24
    bnez.n  a14, .Lb_52043d
    movi.n  a12, -1
    add.n   a10, a9, a11
    l32i    a8, a10, 0x1fc
    xor     a12, a5, a12
    and     a8, a8, a12
    s32i    a8, a10, 0x1fc
.Lb_52043d:
    addi.n  a3, a3, 1
    extui   a3, a3, 0, 8
    addi    a13, a3, -5
    ssl     a3
    sll     a5, a6
    bnez    a13, .Lb_5203ce
    movi.n  a3, 0
.Lb_520450:
    ssl     a3
    sll     a5, a6
    bnone   a4, a5, .Lb_52046d
    l32i.n  a8, a2, 0
    add.n   a8, a8, a11
    l32i    a8, a8, 0x1fc
    bany    a5, a8, .Lb_52046d
    mov.n   a10, a3
    call8   txrx_data_holdq_flush
    movi    a11, 0x764
    s32i.n  a10, a1, 0
.Lb_52046d:
    addi.n  a3, a3, 1
    extui   a3, a3, 0, 8
    bnei    a3, 5, .Lb_520450
    l32i.n  a9, a1, 0
    mov.n   a2, a9
    retw.n
    .size txrx_resume_data_txq, . - txrx_resume_data_txq

# ---- txrx_drain_timeout  (code 0x92047c, data view 0x52047c, 62 bytes)  found by: pointer in data
#      module TXRX; name confidence high; symbol name kept in substance; log 0x100f0000; timer callback
    .section .text.o52047c, "ax", @progbits
    .balign 4
    .global txrx_drain_timeout
    .type txrx_drain_timeout, @function
txrx_drain_timeout:
    entry   a1, 32
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x1a8
    L32R    a10, lit_5039f0
    callx8  a8
    movi.n  a2, 0
    L32R    a4, lit_503900
    movi.n  a5, 1
.Lb_520492:
    l32i.n  a10, a4, 0
    addx2   a9, a2, a2
    addx8   a9, a9, a10
    l32i    a9, a9, 252
    beqz.n  a9, .Lb_5204ad
    mov.n   a10, a3
    ssr     a2
    sra     a11, a5
    extui   a11, a11, 0, 8
    call8   txrx_flush_txqs
.Lb_5204ad:
    addi.n  a2, a2, 1
    extui   a2, a2, 0, 8
    bnei    a2, 5, .Lb_520492
    call8   txrx_indicate_q_drained
    retw.n
    .size txrx_drain_timeout, . - txrx_drain_timeout

# ---- txrx_indicate_q_drained  (code 0x9204bc, data view 0x5204bc, 109 bytes)  found by: call
#      module TXRX; name confidence high; log 0x50110000; calls the drain clients
    .section .text.o5204bc, "ax", @progbits
    .balign 4
    .global txrx_indicate_q_drained
    .type txrx_indicate_q_drained, @function
txrx_indicate_q_drained:
    entry   a1, 32
    L32R    a2, lit_5031e8
    movi.n  a8, 0
    L32R    a3, lit_503900
    movi    a5, 0x798
    l32i.n  a10, a3, 0
    L32R    a11, lit_503934
    add.n   a6, a10, a5
    add.n   a10, a10, a11
    s32i    a8, a6, 0x1dc
    l32i    a8, a2, 0x138
    l32i    a6, a6, 0x21c
    callx8  a8
    L32R    a10, lit_5039f4
    l32i.n  a11, a3, 0
    l32i    a8, a2, 0x1ac
    addmi   a11, a11, 0x900
    l32i    a11, a11, 120
    callx8  a8
    movi.n  a2, 0
    movi.n  a7, -1
    movi.n  a4, 1
.Lb_5204f6:
    l32i.n  a14, a3, 0
    ssl     a2
    add.n   a13, a14, a5
    l32i    a11, a13, 0x1e0
    sll     a12, a4
    bnone   a11, a12, .Lb_52051f
    movi    a9, 0x780
    addx4   a8, a2, a14
    xor     a10, a12, a7
    and     a10, a11, a10
    s32i    a10, a13, 0x1e0
    add.n   a8, a8, a9
    l32i    a8, a8, 0x1fc
    mov.n   a10, a6
    callx8  a8
.Lb_52051f:
    addi.n  a2, a2, 1
    extui   a2, a2, 0, 8
    bnei    a2, 3, .Lb_5204f6
    retw.n
    .size txrx_indicate_q_drained, . - txrx_indicate_q_drained

# ---- txrx_hw_holdq_enqueue  (code 0x92052c, data view 0x52052c, 79 bytes)  found by: call
#      module TXRX; name confidence high; log 0x90120000 ENQUEUE_INTO_HW_SFQ
    .section .text.o52052c, "ax", @progbits
    .balign 4
    .global txrx_hw_holdq_enqueue
    .type txrx_hw_holdq_enqueue, @function
txrx_hw_holdq_enqueue:
    entry   a1, 32
    extui   a11, a2, 0, 8
    bltui   a11, 5, .Lb_520543
    L32R    a9, lit_5039f8
    L32R    a8, lit_5039fc
    memw
    l32i.n  a8, a8, 4
    memw
.Lb_520543:
    addi    a13, a3, 20
    addx2   a9, a11, a11
    L32R    a8, lit_5031e8
    L32R    a10, lit_503900
    movi.n  a12, 0
    s32i.n  a12, a3, 20
    l32i.n  a10, a10, 0
    l32i    a8, a8, 0x1b0
    addx8   a9, a9, a10
    L32R    a10, lit_503a00
    l32i    a15, a9, 0x314
    l32i    a12, a9, 0x318
    l32i    a14, a9, 0x31c
    addi.n  a12, a12, 1
    addi.n  a14, a14, 1
    s32i.n  a3, a15, 0
    s32i    a13, a9, 0x314
    s32i    a14, a9, 0x31c
    s32i    a12, a9, 0x318
    callx8  a8
    retw.n
    .size txrx_hw_holdq_enqueue, . - txrx_hw_holdq_enqueue

# ---- txrx_hw_holdq_flush  (code 0x92057c, data view 0x52057c, 122 bytes)  found by: call
#      module TXRX; name confidence high; log 0x90130000 DEQUEUE_FROM_HW_SFQ; sends with 0x52077c
    .section .text.o52057c, "ax", @progbits
    .balign 4
    .global txrx_hw_holdq_flush
    .type txrx_hw_holdq_flush, @function
txrx_hw_holdq_flush:
    entry   a1, 32
    movi    a8, 0x308
    L32R    a9, lit_503900
    extui   a4, a2, 0, 8
    l32i.n  a9, a9, 0
    addx2   a2, a4, a4
    addx8   a2, a2, a9
    addmi   a5, a9, 0x900
    l32i    a5, a5, 180
    bltui   a4, 5, .Lb_5205ab
    L32R    a11, lit_503a04
    L32R    a12, lit_5039f8
    L32R    a10, lit_503a08
    memw
    l32i    a10, a10, 84
    memw
.Lb_5205ab:
    l32i    a13, a2, 0x310
    add.n   a2, a2, a8
    bnez.n  a13, .Lb_5205b6
    movi.n  a2, 2
    retw.n
.Lb_5205b6:
    L32R    a6, lit_5031e8
    addi.n  a7, a2, 8
.Lb_5205bb:
    l32i.n  a3, a2, 8
    bnez.n  a3, .Lb_5205c3
    movi.n  a2, 4
    retw.n
.Lb_5205c3:
    l32i    a8, a3, 20
    s32i    a8, a2, 8
    bnez    a8, .Lb_5205ce
    s32i.n  a7, a2, 12
.Lb_5205ce:
    L32R    a10, lit_503a0c
    mov.n   a11, a4
    l32i.n  a12, a2, 16
    l32i    a8, a6, 0x1b0
    addi.n  a12, a12, -1
    s32i.n  a12, a2, 16
    callx8  a8
    mov.n   a10, a5
    mov.n   a11, a3
    call8   txrx_tx_setup_and_queue
    beqz    a10, .Lb_5205bb
    l32i.n  a11, a3, 16
    mov.n   a10, a3
    l8ui    a11, a11, 56
    call8   txrx_host_buf_return
    j       .Lb_5205bb
    .size txrx_hw_holdq_flush, . - txrx_hw_holdq_flush

# ---- txrx_pause_hw_txq  (code 0x9205f8, data view 0x5205f8, 130 bytes)  found by: call
#      module TXRX; name confidence high; log 0x90140000 PAUSE_HW_TXQ
    .section .text.o5205f8, "ax", @progbits
    .balign 4
    .global txrx_pause_hw_txq
    .type txrx_pause_hw_txq, @function
txrx_pause_hw_txq:
    entry   a1, 32
    extui   a4, a2, 0, 8
    movi.n  a3, 0
    L32R    a5, lit_503a10
    L32R    a7, lit_503900
    movi.n  a6, 1
.Lb_520608:
    ssl     a3
    sll     a13, a6
    bnone   a4, a13, .Lb_520670
    L32R    a10, lit_503a14
    l32i.n  a9, a7, 0
    mov.n   a11, a3
    add.n   a9, a9, a3
    add.n   a9, a9, a5
    l8ui    a8, a9, 128
    movi    a15, 0x768
    slli    a8, a8, 24
    srai    a8, a8, 24
    addi.n  a8, a8, 1
    s8i     a8, a9, 128
    l32i.n  a14, a7, 0
    L32R    a8, lit_5031e8
    add.n   a12, a14, a3
    add.n   a14, a14, a15
    l32i    a15, a14, 0x1fc
    add.n   a12, a12, a5
    or      a13, a13, a15
    s32i    a13, a14, 0x1fc
    l8ui    a12, a12, 128
    l32i    a8, a8, 0x1b0
    slli    a12, a12, 24
    srai    a12, a12, 24
    callx8  a8
    l32i.n  a10, a7, 0
    add.n   a10, a10, a3
    add.n   a10, a10, a5
    l8ui    a10, a10, 128
    slli    a10, a10, 24
    srai    a10, a10, 24
    bgei    a10, 1, .Lb_520670
    memw
    L32R    a11, lit_503a18
    L32R    a11, lit_503a1c
    l32i.n  a11, a11, 0
    memw
.Lb_520670:
    addi.n  a3, a3, 1
    extui   a3, a3, 0, 8
    bnei    a3, 5, .Lb_520608
    retw.n
    .size txrx_pause_hw_txq, . - txrx_pause_hw_txq

# ---- txrx_resume_hw_txq  (code 0x92067c, data view 0x52067c, 200 bytes)  found by: call
#      module TXRX; name confidence high; log 0x90150000 RESUME_HW_TXQ
    .section .text.o52067c, "ax", @progbits
    .balign 4
    .global txrx_resume_hw_txq
    .type txrx_resume_hw_txq, @function
txrx_resume_hw_txq:
    entry   a1, 48
    extui   a4, a2, 0, 8
    L32R    a7, lit_503a10
    movi.n  a6, 1
    movi.n  a3, 0
    movi.n  a11, 9
    s32i.n  a11, a1, 0
    ssl     a3
    movi    a11, 0x768
    sll     a5, a6
.Lb_520696:
    L32R    a2, lit_503900
    bnone   a4, a5, .Lb_520706
    L32R    a10, lit_503a20
    mov.n   a11, a3
    l32i.n  a12, a2, 0
    L32R    a8, lit_5031e8
    add.n   a12, a12, a3
    add.n   a12, a12, a7
    l8ui    a12, a12, 128
    l32i    a8, a8, 0x1b0
    slli    a12, a12, 24
    srai    a12, a12, 24
    callx8  a8
    l32i.n  a12, a2, 0
    add.n   a12, a12, a3
    add.n   a12, a12, a7
    l8ui    a9, a12, 128
    movi    a11, 0x768
    slli    a9, a9, 24
    srai    a9, a9, 24
    addi.n  a15, a9, -1
    bgei    a9, 1, .Lb_5206e2
    memw
    L32R    a13, lit_503a18
    L32R    a13, lit_503a24
    L32R    a13, lit_503a28
    l32i    a13, a13, 84
    memw
.Lb_5206e2:
    s8i     a15, a12, 128
    l32i.n  a9, a2, 0
    add.n   a14, a9, a3
    add.n   a14, a14, a7
    l8ui    a14, a14, 128
    slli    a14, a14, 24
    srai    a14, a14, 24
    bnez.n  a14, .Lb_520706
    movi.n  a12, -1
    add.n   a10, a9, a11
    l32i    a8, a10, 0x1fc
    xor     a12, a5, a12
    and     a8, a8, a12
    s32i    a8, a10, 0x1fc
.Lb_520706:
    addi.n  a3, a3, 1
    extui   a3, a3, 0, 8
    addi    a13, a3, -5
    ssl     a3
    sll     a5, a6
    bnez    a13, .Lb_520696
    movi.n  a3, 0
.Lb_520719:
    ssl     a3
    sll     a5, a6
    bnone   a4, a5, .Lb_520736
    l32i.n  a8, a2, 0
    add.n   a8, a8, a11
    l32i    a8, a8, 0x1fc
    bany    a5, a8, .Lb_520736
    mov.n   a10, a3
    call8   txrx_hw_holdq_flush
    movi    a11, 0x768
    s32i.n  a10, a1, 0
.Lb_520736:
    addi.n  a3, a3, 1
    extui   a3, a3, 0, 8
    bnei    a3, 5, .Lb_520719
    l32i.n  a9, a1, 0
    mov.n   a2, a9
    retw.n
    .size txrx_resume_hw_txq, . - txrx_resume_hw_txq

# ---- txrx_send_frame  (code 0x920744, data view 0x520744, 53 bytes)  found by: call
#      module TXRX; name confidence high; common entry of every sender; hardware hold-queue test, then 0x52077c
    .section .text.o520744, "ax", @progbits
    .balign 4
    .global txrx_send_frame
    .type txrx_send_frame, @function
txrx_send_frame:
    entry   a1, 32
    l32i.n  a4, a3, 16
    mov.n   a10, a3
    call8   btcoex_tx_frame_hook
    l32i    a8, a2, 0x18c
    L32R    a9, lit_503900
    bnei    a8, 1, .Lb_52076e
    l32i.n  a9, a9, 0
    l8ui    a10, a4, 60
    addmi   a9, a9, 0x900
    l32i    a9, a9, 100
    bbc     a9, a10, .Lb_52076e
    mov.n   a11, a3
    call8   txrx_hw_holdq_enqueue
    movi.n  a2, 0
    retw.n
.Lb_52076e:
    mov.n   a10, a2
    mov.n   a11, a3
    call8   txrx_tx_setup_and_queue
    mov.n   a2, a10
    retw.n
    .size txrx_send_frame, . - txrx_send_frame

# ---- txrx_tx_setup_and_queue  (code 0x92077c, data view 0x52077c, 1067 bytes)  found by: call
#      module TXRX; name confidence high; wakes MAC, chooses tries and rate, calls hal+0x174, links to queue, counts
    .section .text.o52077c, "ax", @progbits
    .balign 4
    .global txrx_tx_setup_and_queue
    .type txrx_tx_setup_and_queue, @function
txrx_tx_setup_and_queue:
    entry   a1, 160
    movi.n  a6, 0
    l32i.n  a4, a3, 16
    movi.n  a8, 0
    movi.n  a11, 0
    s32i    a11, a1, 100
    s32i    a8, a1, 112
    s32i.n  a11, a1, 52
    s8i     a11, a1, 48
    l32i    a5, a4, 68
    s32i.n  a11, a1, 56
    beqz.n  a5, .Lb_5207a4
    l16ui   a12, a5, 36
    bbci    a12, 1, .Lb_5207a4
    movi.n  a13, 1
    s32i    a13, a1, 112
.Lb_5207a4:
    movi    a10, 152
    L32R    a9, lit_50333c
    l32i    a7, a4, 64
    L32R    a8, lit_50328c
    and     a7, a7, a9
    L32R    a9, lit_503900
    l32i.n  a8, a8, 0
    l32i.n  a9, a9, 0
    l32i    a8, a8, 196
    add.n   a9, a9, a10
    s32i    a9, a1, 68
    callx8  a8
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    s32i    a10, a1, 80
    l32i    a8, a8, 200
    movi.n  a10, 1
    callx8  a8
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i.n  a8, a8, 40
    callx8  a8
    L32R    a9, lit_503338
    l16ui   a11, a4, 74
    l32i    a13, a4, 64
    L32R    a12, lit_5032b8
    movi.n  a14, 0
    addi    a8, a5, 40
    l32i    a15, a4, 76
    srli    a10, a10, 10
    s16i    a10, a4, 58
    l8ui    a15, a15, 0
    moveqz  a8, a14, a5
    s32i    a8, a1, 116
    extui   a14, a15, 4, 4
    extui   a15, a15, 2, 2
    slli    a15, a15, 4
    add.n   a12, a12, a15
    add.n   a12, a12, a14
    l8ui    a12, a12, 0
    extui   a10, a13, 4, 1
    extui   a12, a12, 0, 2
    sub     a11, a11, a12
    s32i    a11, a1, 104
    beqz    a10, .Lb_520883
    movi.n  a11, 0
    beqz.n  a5, .Lb_52082f
    add.n   a13, a2, a9
    l32i    a13, a13, 0x1fc
    movi.n  a12, 1
    movnez  a11, a12, a13
.Lb_52082f:
    bnez.n  a11, .Lb_520842
    L32R    a8, lit_503478
    L32R    a15, lit_503a2c
    L32R    a14, lit_503a30
    memw
    l32i.n  a14, a14, 4
    memw
.Lb_520842:
    beqz    a7, .Lb_520b7d
    add.n   a10, a2, a9
    l32i    a10, a10, 0x1fc
    movi.n  a15, 16
    l8ui    a10, a10, 96
    s32i    a10, a1, 72
.Lb_520852:
    mov.n   a10, a2
    l32i    a13, a5, 136
    l32i    a14, a2, 0x220
    l32i    a12, a1, 72
    l32i    a11, a1, 68
    slli    a12, a12, 24
    s32i.n  a11, a1, 0
    srai    a12, a12, 24
    s32i    a12, a1, 88
    mov.n   a11, a5
    mov.n   a12, a4
    call8   wlan_crypto_encap
    L32R    a9, lit_503338
    beqz    a10, .Lb_520b89
    l32i    a13, a1, 104
    add.n   a13, a10, a13
    s32i    a13, a1, 104
    j       .Lb_520888
.Lb_520883:
    movi.n  a14, -1
    s32i    a14, a1, 88
.Lb_520888:
    addmi   a8, a2, 0x1300
    l8ui    a8, a8, 64
    movi.n  a14, 0
    bnez.n  a8, .Lb_5208b4
    movi.n  a12, 0
    add.n   a10, a2, a9
    s32i    a10, a1, 96
    beqz.n  a5, .Lb_5208ae
    l32i    a9, a10, 0x1fc
    beqz.n  a9, .Lb_5208ae
    l16ui   a10, a9, 26
    bbci    a10, 5, .Lb_5208ae
    l8ui    a11, a9, 36
    bbsi    a11, 2, .Lb_5208ae
    movi.n  a12, 1
.Lb_5208ae:
    s32i    a12, a1, 108
    j       .Lb_5208bc
.Lb_5208b4:
    s32i    a14, a1, 108
    add.n   a8, a2, a9
    s32i    a8, a1, 96
.Lb_5208bc:
    mov.n   a10, a2
    mov.n   a11, a3
    addi    a12, a1, 48
    l32i    a13, a1, 116
    addi    a14, a1, 52
    mov.n   a15, a7
    movi.n  a9, 1
    s32i.n  a9, a1, 52
    call8   rc_tries_and_options
    s32i.n  a7, a1, 4
    l32i    a12, a1, 108
    l32i    a13, a1, 116
    addi    a14, a1, 60
    addi    a15, a1, 56
    addi    a11, a1, 61
    addi    a10, a1, 62
    s32i.n  a10, a1, 8
    s32i.n  a11, a1, 0
    mov.n   a10, a2
    mov.n   a11, a3
    call8   rc_select_rate
    L32R    a11, lit_503900
    l32i.n  a14, a1, 56
    movi.n  a9, 1
    bnez.n  a14, .Lb_520902
    l8ui    a13, a1, 48
    movi.n  a12, 0
    moveqz  a9, a12, a13
.Lb_520902:
    bnez.n  a9, .Lb_520915
    L32R    a9, lit_503480
    L32R    a8, lit_503484
    L32R    a15, lit_503a34
    memw
    l32i.n  a15, a15, 20
    memw
.Lb_520915:
    l32i    a10, a2, 0x18c
    l32i    a13, a4, 64
    bnez    a10, .Lb_520966
    extui   a12, a13, 0, 1
    beqz    a12, .Lb_520b33
    l8ui    a14, a4, 57
    addi    a14, a14, -4
    bnez    a14, .Lb_520b2b
    movi    a8, 128
    movi    a11, -129
    l32i.n  a10, a1, 52
    movi.n  a9, 1
    s8i     a9, a1, 48
    and     a10, a10, a11
    s32i.n  a10, a1, 52
    l32i    a15, a4, 64
    mov.n   a10, a2
    or      a15, a15, a8
    s32i    a15, a4, 64
    call8   pm_adhoc_ps_enabled
    beqz    a10, .Lb_520b28
    mov.n   a10, a2
    call8   pm_adhoc_in_atim_window
    l32i    a13, a4, 64
    beqz    a10, .Lb_520b2b
    movi.n  a14, 32
    or      a13, a13, a14
    s32i    a13, a4, 64
    j       .Lb_520b2b
.Lb_520966:
    l8ui    a12, a4, 60
    l32i    a15, a1, 112
    L32R    a5, lit_503a38
    bnez.n  a15, .Lb_520977
    addi    a8, a12, -4
    bnez    a8, .Lb_520b59
.Lb_520977:
    l32i.n  a15, a11, 0
    movi.n  a11, 0
    bgeui   a12, 5, .Lb_520986
    l32i    a9, a15, 244
    bbc     a9, a12, .Lb_520986
    movi.n  a11, 1
.Lb_520986:
    bnez.n  a11, .Lb_520996
    memw
    addmi   a10, a5, 0x200
    addi    a10, a10, 97
    l32i.n  a10, a10, 0
    memw
.Lb_520996:
    addx4   a6, a12, a15
    l32i    a6, a6, 0x380
.Lb_52099c:
    l32i.n  a11, a1, 52
    L32R    a10, lit_503a40
    l32i    a5, a1, 104
    add.n   a10, a15, a10
    bbci    a13, 6, .Lb_5209be
    movi.n  a12, 0
    movi.n  a8, 5
    l32i    a6, a15, 0x38c
    movi    a9, -129
    or      a11, a11, a9
    s32i.n  a11, a1, 52
    s8i     a8, a1, 48
    l32i    a13, a4, 64
.Lb_5209be:
    L32R    a8, lit_503a3c
    s32i    a10, a1, 76
    addi.n  a5, a5, 4
    extui   a5, a5, 0, 16
    l16ui   a10, a10, 220
    and     a8, a13, a8
    s32i    a8, a1, 64
    beqz.n  a10, .Lb_5209e4
    bgeu    a10, a5, .Lb_5209e4
    movi.n  a9, 4
    or      a11, a11, a9
    s32i.n  a11, a1, 52
    l8ui    a8, a14, 62
    s32i    a8, a1, 100
.Lb_5209e4:
    l32i    a9, a1, 96
    addx2   a10, a12, a12
    addx2   a10, a10, a15
    movi.n  a15, 0
    addmi   a10, a10, 0x600
    l16ui   a10, a10, 156
    l32i    a9, a9, 0x1fc
    beqz.n  a10, .Lb_520a05
    l32i    a12, a1, 76
    l8ui    a12, a12, 128
    bnei    a12, 1, .Lb_520a05
    movi.n  a15, 1
.Lb_520a05:
    s32i    a15, a1, 92
    beqz    a9, .Lb_520a5e
    l8ui    a10, a9, 36
    bbci    a10, 1, .Lb_520a1c
    l32i    a12, a2, 0x190
    beqi    a12, 3, .Lb_520a1c
    movi.n  a13, 0
    s32i    a13, a1, 92
.Lb_520a1c:
    beqz.n  a9, .Lb_520a5e
    l8ui    a15, a9, 36
    bbci    a15, 1, .Lb_520a5e
    l32i    a8, a2, 0x190
    beqi    a8, 3, .Lb_520a5e
    l8ui    a9, a1, 61
    movi.n  a15, 2
    subx8   a9, a9, a9
    addx8   a9, a9, a14
    l32i.n  a9, a9, 52
    and     a15, a11, a15
    bnei    a9, 1, .Lb_520a63
    movi.n  a10, 2
    bany    a11, a10, .Lb_520a63
    bbsi    a11, 2, .Lb_520a56
    mov.n   a10, a14
    movi.n  a12, 8
    or      a11, a11, a12
    s32i.n  a11, a1, 52
    call8   rc_protection_rate_code
    s32i    a10, a1, 100
    l32i.n  a11, a1, 52
.Lb_520a56:
    movi.n  a15, 2
    and     a15, a11, a15
    j       .Lb_520a63
.Lb_520a5e:
    movi.n  a15, 2
    and     a15, a11, a15
.Lb_520a63:
    l32i    a10, a1, 116
    bnez.n  a15, .Lb_520a75
    l32i    a8, a1, 64
    bnez.n  a8, .Lb_520a75
    movi    a9, 0x200
    or      a11, a11, a9
    s32i.n  a11, a1, 52
.Lb_520a75:
    bnez.n  a10, .Lb_520a7f
    movi.n  a12, 0
    s32i    a12, a1, 84
    j       .Lb_520a85
.Lb_520a7f:
    l8ui    a13, a10, 42
    s32i    a13, a1, 84
.Lb_520a85:
    or      a10, a4, a4
    movi    a8, 0
    l32i    a9, a1, 88
    l16ui   a12, a4, 74
    l8ui    a13, a4, 57
    l8ui    a15, a1, 60
    l32i    a14, a1, 100
    l8ui    a11, a1, 48
    extui   a14, a14, 0, 16
    s32i.n  a11, a1, 0
    s32i.n  a9, a1, 4
    l32i    a9, a1, 108
    l32i.n  a11, a1, 52
    s32i.n  a11, a1, 12
    s32i.n  a9, a1, 16
    l32i    a11, a1, 84
    s32i.n  a11, a1, 20
    l32i.n  a9, a1, 56
    s32i.n  a14, a1, 28
    s32i.n  a8, a1, 8
    s32i.n  a9, a1, 24
    L32R    a8, lit_50328c
    l32i    a9, a1, 92
    l16ui   a11, a1, 62
    s32i.n  a11, a1, 32
    s32i.n  a9, a1, 36
    l32i.n  a8, a8, 0
    movi.n  a14, 50
    l32i    a8, a8, 0x174
    mov.n   a11, a5
    callx8  a8
    movi.n  a11, 0
    movi.n  a10, 0
    l32i    a8, a4, 76
    movi.n  a15, 0
    movi.n  a9, 0
    s8i     a9, a4, 1
    s8i     a15, a4, 0
    s8i     a8, a4, 4
    s8i     a10, a4, 2
    s8i     a11, a4, 3
    mov.n   a10, a2
    mov.n   a11, a3
    srli    a12, a8, 8
    s8i     a12, a4, 5
    srli    a13, a12, 8
    s8i     a13, a4, 6
    srli    a14, a13, 8
    s8i     a14, a4, 7
    mov.n   a12, a6
    call8   txrx_txq_link_and_start
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 200
    l32i    a10, a1, 80
    callx8  a8
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a12, a7
    mov.n   a13, a5
    l32i    a14, a1, 112
    call8   txrx_tx_count_queued
    movi.n  a2, 0
    retw.n
.Lb_520b28:
    l32i    a13, a4, 64
.Lb_520b2b:
    L32R    a11, lit_503900
    l32i.n  a6, a11, 0
    l32i    a6, a6, 0x380
.Lb_520b33:
    movi.n  a12, 0
    movi.n  a8, 12
    bnone   a8, a13, .Lb_520b52
    mov.n   a10, a2
    call8   pm_adhoc_ps_enabled
    L32R    a15, lit_503900
    l32i.n  a15, a15, 0
    beqz    a10, .Lb_520b8d
    beqz    a7, .Lb_520b98
    movi.n  a12, 0
    l32i    a6, a15, 0x380
    j       .Lb_520b92
.Lb_520b52:
    l32i.n  a15, a11, 0
.Lb_520b54:
    l32i.n  a14, a1, 56
    j       .Lb_52099c
.Lb_520b59:
    l32i.n  a15, a11, 0
    movi.n  a12, 0
    l32i    a8, a15, 244
    movi.n  a9, 0
    bbci    a8, 0, .Lb_520b67
    movi.n  a9, 1
.Lb_520b67:
    bnez.n  a9, .Lb_520b77
    memw
    addmi   a9, a5, 0x200
    addi    a9, a9, 125
    l32i.n  a9, a9, 52
    memw
.Lb_520b77:
    l32i    a6, a15, 0x380
    j       .Lb_52099c
.Lb_520b7d:
    l8ui    a15, a4, 60
    l8ui    a10, a5, 133
    s32i    a10, a1, 72
    j       .Lb_520852
.Lb_520b89:
    movi.n  a2, -1
    retw.n
.Lb_520b8d:
    movi.n  a12, 1
    l32i    a6, a15, 0x384
.Lb_520b92:
    l32i    a13, a4, 64
    j       .Lb_520b54
.Lb_520b98:
    l16ui   a12, a5, 210
    extui   a12, a12, 2, 3
    addx4   a6, a12, a15
    l32i    a6, a6, 0x380
    j       .Lb_520b92
    .size txrx_tx_setup_and_queue, . - txrx_tx_setup_and_queue

# ---- txrx_txq_link_and_start  (code 0x920ba8, data view 0x520ba8, 259 bytes)  found by: call
#      module TXRX; name confidence high; hal+0x16c / link word, hal+0x170
    .section .text.o520ba8, "ax", @progbits
    .balign 4
    .global txrx_txq_link_and_start
    .type txrx_txq_link_and_start, @function
txrx_txq_link_and_start:
    entry   a1, 32
    movi.n  a11, 56
    l32i.n  a5, a3, 16
    L32R    a7, lit_5031e8
    l32i    a6, a5, 68
    l32i.n  a8, a7, 48
    mov.n   a10, a5
    callx8  a8
    l32i    a9, a5, 64
    l16ui   a11, a5, 74
    bnei    a9, 8, .Lb_520bca
    movi.n  a10, 43
    bltu    a10, a11, .Lb_520bd5
.Lb_520bca:
    l32i.n  a8, a7, 48
    l32i    a10, a5, 76
    callx8  a8
    j       .Lb_520bdf
.Lb_520bd5:
    l32i    a10, a5, 76
    l32i.n  a8, a7, 48
    movi.n  a11, 44
    callx8  a8
.Lb_520bdf:
    movi.n  a12, 0
    l32i    a9, a5, 64
    addi    a10, a3, 20
    bbci    a9, 5, .Lb_520c2e
    extui   a14, a9, 7, 1
    l32i    a11, a2, 0x18c
    L32R    a9, lit_503900
    beqz.n  a11, .Lb_520c00
    L32R    a13, lit_503a44
    memw
    l32i.n  a13, a13, 36
    memw
.Lb_520c00:
    bnez    a14, .Lb_520ca1
    beqz    a6, .Lb_520ca1
    l8ui    a13, a6, 132
    l32i.n  a11, a9, 0
    addx2   a9, a13, a13
    addx8   a9, a9, a11
    movi    a11, 0x170
    add.n   a9, a9, a11
.Lb_520c16:
    s32i.n  a12, a3, 20
    l32i.n  a8, a9, 12
    l32i.n  a14, a9, 20
    l32i.n  a15, a9, 16
    addi.n  a14, a14, 1
    addi.n  a15, a15, 1
    s32i.n  a3, a8, 0
    s32i.n  a15, a9, 16
    s32i.n  a14, a9, 20
    s32i.n  a10, a9, 12
    s32i.n  a5, a9, 4
    retw.n
.Lb_520c2e:
    L32R    a6, lit_50328c
    bnez.n  a4, .Lb_520c42
    L32R    a11, lit_503a48
    L32R    a9, lit_503a4c
    memw
    l32i    a9, a9, 116
    memw
.Lb_520c42:
    s32i.n  a12, a3, 20
    l32i.n  a15, a4, 12
    l32i.n  a13, a4, 20
    l32i.n  a14, a4, 16
    addi.n  a13, a13, 1
    addi.n  a14, a14, 1
    s32i.n  a3, a15, 0
    s32i.n  a14, a4, 16
    s32i.n  a10, a4, 12
    l32i.n  a10, a4, 4
    s32i.n  a13, a4, 20
    bnez.n  a10, .Lb_520c69
    l32i.n  a8, a6, 0
    l32i.n  a10, a4, 0
    l32i    a8, a8, 0x16c
    mov.n   a11, a5
    callx8  a8
    j       .Lb_520c72
.Lb_520c69:
    s32i.n  a5, a10, 0
    l32i.n  a8, a7, 48
    movi.n  a11, 4
    callx8  a8
.Lb_520c72:
    l32i    a9, a5, 64
    s32i.n  a5, a4, 4
    bbsi    a9, 6, .Lb_520c9f
    l32i    a10, a2, 0x18c
    beqi    a10, 1, .Lb_520c83
    bbsi    a9, 11, .Lb_520c9f
.Lb_520c83:
    l32i.n  a8, a6, 0
    l32i    a8, a8, 0x170
    l32i.n  a10, a4, 0
    callx8  a8
    mov.n   a10, a2
    movi.n  a11, 1
    call8   btcoex_ibss_txq_event
    l32i    a9, a5, 64
    bbci    a9, 12, .Lb_520c9f
    mov.n   a10, a3
    call8   pm_tx_trigger_queued
.Lb_520c9f:
    retw.n
.Lb_520ca1:
    l32i.n  a9, a9, 0
    movi    a11, 0x2f0
    add.n   a9, a9, a11
    j       .Lb_520c16
    .size txrx_txq_link_and_start, . - txrx_txq_link_and_start

# ---- txrx_tx_count_queued  (code 0x920cac, data view 0x520cac, 383 bytes)  found by: call
#      module TXRX; name confidence high; tx_packets, bytes, per access category, unicast / multicast / broadcast
    .section .text.o520cac, "ax", @progbits
    .balign 4
    .global txrx_tx_count_queued
    .type txrx_tx_count_queued, @function
txrx_tx_count_queued:
    entry   a1, 32
    l32i.n  a10, a3, 16
    L32R    a2, lit_503900
    l8ui    a9, a10, 60
    l32i.n  a2, a2, 0
    addi    a8, a9, -4
    l32i.n  a11, a2, 4
    l32i.n  a12, a2, 0
    addx2   a15, a9, a9
    addx8   a15, a15, a2
    addi.n  a12, a12, 1
    add.n   a11, a5, a11
    s8i     a11, a2, 4
    s8i     a12, a2, 0
    srli    a11, a11, 8
    srli    a12, a12, 8
    s8i     a12, a2, 1
    s8i     a11, a2, 5
    srli    a12, a12, 8
    srli    a11, a11, 8
    s8i     a11, a2, 6
    s8i     a12, a2, 2
    srli    a11, a11, 8
    srli    a12, a12, 8
    s8i     a12, a2, 3
    s8i     a11, a2, 7
    beqz    a8, .Lb_520d6c
    addx4   a12, a9, a2
    l32i.n  a11, a12, 36
    addi.n  a11, a11, 1
    s8i     a11, a12, 36
    srli    a11, a11, 8
    s8i     a11, a12, 37
    srli    a11, a11, 8
    s8i     a11, a12, 38
.Lb_520d0d:
    srli    a13, a11, 8
    s8i     a13, a12, 39
.Lb_520d13:
    movi    a8, 0x7d2
    add.n   a15, a15, a8
    l16ui   a14, a15, 254
    movi    a9, 255
    addi.n  a14, a14, 1
    s8i     a14, a15, 254
    srli    a8, a14, 8
    s8i     a8, a15, 255
    beqz    a4, .Lb_520dbf
    l32i    a8, a10, 76
    l8ui    a8, a8, 4
    sub     a8, a8, a9
    beqz    a8, .Lb_520d8b
    l32i.n  a9, a2, 20
    l32i.n  a10, a2, 16
    add.n   a9, a5, a9
    addi.n  a10, a10, 1
    s8i     a10, a2, 16
    s8i     a9, a2, 20
    srli    a12, a10, 8
    s8i     a12, a2, 17
    srli    a11, a12, 8
    s8i     a11, a2, 18
    srli    a13, a11, 8
    s8i     a13, a2, 19
    srli    a11, a9, 8
    s8i     a11, a2, 21
    srli    a13, a11, 8
    s8i     a13, a2, 22
    srli    a14, a13, 8
    s8i     a14, a2, 23
    retw.n
.Lb_520d6c:
    beqz    a6, .Lb_520e13
    l32i.n  a11, a2, 44
    addi.n  a11, a11, 1
    s8i     a11, a2, 44
    srli    a12, a11, 8
    s8i     a12, a2, 45
    srli    a13, a12, 8
    s8i     a13, a2, 46
    srli    a14, a13, 8
    s8i     a14, a2, 47
    j       .Lb_520d13
.Lb_520d8b:
    l32i.n  a12, a2, 28
    l32i.n  a13, a2, 24
    add.n   a12, a5, a12
    addi.n  a13, a13, 1
    s8i     a13, a2, 24
    s8i     a12, a2, 28
    srli    a15, a13, 8
    s8i     a15, a2, 25
    srli    a14, a15, 8
    s8i     a14, a2, 26
    srli    a8, a14, 8
    s8i     a8, a2, 27
    srli    a14, a12, 8
    s8i     a14, a2, 29
    srli    a8, a14, 8
    s8i     a8, a2, 30
    srli    a9, a8, 8
    s8i     a9, a2, 31
    retw.n
.Lb_520dbf:
    l32i.n  a9, a2, 8
    l32i.n  a8, a2, 12
    addi.n  a9, a9, 1
    add.n   a8, a5, a8
    s8i     a8, a2, 12
    s8i     a9, a2, 8
    srli    a8, a8, 8
    srli    a9, a9, 8
    s8i     a9, a2, 9
    s8i     a8, a2, 13
    srli    a9, a9, 8
    srli    a8, a8, 8
    s8i     a8, a2, 14
    s8i     a9, a2, 10
    srli    a8, a8, 8
    srli    a9, a9, 8
    s8i     a9, a2, 11
    s8i     a8, a2, 15
    l32i    a15, a10, 64
    movi.n  a14, 12
    bnone   a14, a15, .Lb_520e11
    call8   rc_get_last_rate_index
    srli    a9, a10, 8
    s8i     a10, a2, 88
    s8i     a9, a2, 89
    srli    a9, a9, 8
    s8i     a9, a2, 90
    srli    a9, a9, 8
    s8i     a9, a2, 91
.Lb_520e11:
    retw.n
.Lb_520e13:
    l32i.n  a11, a2, 36
    mov.n   a12, a2
    addi.n  a11, a11, 1
    s8i     a11, a2, 36
    srli    a11, a11, 8
    s8i     a11, a2, 37
    srli    a11, a11, 8
    s8i     a11, a2, 38
    j       .Lb_520d0d
    .size txrx_tx_count_queued, . - txrx_tx_count_queued

# ---- txrx_ac_stats_ptr  (code 0x920e2c, data view 0x520e2c, 21 bytes)  found by: call
#      module TXRX; name confidence medium; returns txrx+0x8c0+0x18*ac
    .section .text.o520e2c, "ax", @progbits
    .balign 4
    .global txrx_ac_stats_ptr
    .type txrx_ac_stats_ptr, @function
txrx_ac_stats_ptr:
    entry   a1, 32
    L32R    a3, lit_503a50
    L32R    a5, lit_503900
    addx2   a2, a2, a2
    l32i.n  a5, a5, 0
    addx8   a2, a2, a5
    add.n   a2, a2, a3
    retw.n
    .size txrx_ac_stats_ptr, . - txrx_ac_stats_ptr

# ---- txrx_tx_buf_release  (code 0x920e44, data view 0x520e44, 277 bytes)  found by: call
#      module TXRX; name confidence high; symbol txrx_mgmtbuf_reaped_buf; calls completion clients, returns the buffer to its pool or to HTC
    .section .text.o520e44, "ax", @progbits
    .balign 4
    .global txrx_tx_buf_release
    .type txrx_tx_buf_release, @function
txrx_tx_buf_release:
    entry   a1, 48
    movi.n  a14, 0
    mov.n   a10, a2
    l32i.n  a6, a3, 16
    L32R    a2, lit_503900
    l32i    a8, a6, 64
    l32i    a9, a6, 68
    bbci    a8, 9, .Lb_520e66
    l32i.n  a10, a2, 0
    movi    a11, 0x79c
    add.n   a10, a10, a11
    s32i    a14, a10, 0x20c
    j       .Lb_520f48
.Lb_520e66:
    movi.n  a11, 1
    l32i    a12, a6, 76
    s32i.n  a10, a1, 4
    l8ui    a12, a12, 4
    s32i.n  a9, a1, 0
    bbsi    a12, 0, .Lb_520e8a
    bnez.n  a4, .Lb_520e8a
    beqz.n  a9, .Lb_520e8a
    L32R    a8, lit_5031e8
    l32i    a8, a8, 88
    callx8  a8
    movi.n  a11, 1
    l32i.n  a9, a1, 0
    movi.n  a14, 0
    s32i.n  a10, a9, 32
.Lb_520e8a:
    movi.n  a5, 0
    movi.n  a7, 0
.Lb_520e8e:
    l8ui    a12, a6, 63
    ssl     a5
    sll     a15, a11
    bnone   a12, a15, .Lb_520ebe
    l32i.n  a13, a2, 0
    movi    a8, 0x79c
    add.n   a8, a13, a8
    l32i    a8, a8, 0x1f0
    bnone   a8, a15, .Lb_520ebe
    l32i.n  a10, a1, 4
    mov.n   a11, a3
    movi    a9, 0x794
    add.n   a8, a7, a13
    add.n   a8, a8, a9
    l32i    a8, a8, 0x1fc
    mov.n   a12, a4
    callx8  a8
    movi.n  a11, 1
    movi.n  a14, 0
.Lb_520ebe:
    addi.n  a7, a7, 4
    addi.n  a5, a5, 1
    bnei    a5, 5, .Lb_520e8e
    l32i    a12, a6, 64
    L32R    a10, lit_50395c
    bbci    a12, 3, .Lb_520edb
    mov.n   a10, a3
    l8ui    a11, a6, 56
    call8   txrx_host_buf_return
    movi.n  a14, 0
    j       .Lb_520f48
.Lb_520edb:
    bnone   a10, a12, .Lb_520f19
    L32R    a8, lit_5031e8
    L32R    a10, lit_503a54
    l32i    a8, a8, 0x1b0
    l32i.n  a11, a3, 16
    callx8  a8
    l32i    a9, a6, 64
    movi.n  a14, 0
    bbci    a9, 11, .Lb_520eff
    l32i.n  a10, a1, 4
    mov.n   a11, a4
    l32i.n  a12, a1, 0
    call8   pm_adhoc_atim_tx_done
    movi.n  a14, 0
.Lb_520eff:
    l32i.n  a11, a2, 0
    addi    a12, a3, 20
    l32i    a13, a11, 196
    s32i.n  a14, a3, 20
    s32i.n  a3, a13, 0
    l8ui    a10, a11, 200
    s32i    a12, a11, 196
    addi.n  a10, a10, 1
    s8i     a10, a11, 200
    j       .Lb_520f48
.Lb_520f19:
    bbci    a12, 0, .Lb_520f36
    l32i.n  a8, a2, 0
    addi    a9, a3, 20
    l32i    a10, a8, 184
    s32i.n  a14, a3, 20
    s32i.n  a3, a10, 0
    l8ui    a15, a8, 188
    s32i    a9, a8, 184
    addi.n  a15, a15, 1
    s8i     a15, a8, 188
    j       .Lb_520f48
.Lb_520f36:
    L32R    a13, lit_503a58
    L32R    a12, lit_503a5c
    L32R    a11, lit_503a60
    memw
    l32i    a11, a11, 84
    memw
.Lb_520f48:
    s32i    a14, a6, 68
    s8i     a14, a6, 61
    s16i    a14, a6, 58
    s32i    a14, a6, 64
    s8i     a14, a6, 63
    retw.n
    .size txrx_tx_buf_release, . - txrx_tx_buf_release

# ---- txrx_tx_reap_queue  (code 0x920f5c, data view 0x520f5c, 546 bytes)  found by: call
#      module TXRX; name confidence high; hal+0x17c on the head descriptor; software re-queue; calls 0x521180 and 0x520e44
    .section .text.o520f5c, "ax", @progbits
    .balign 4
    .global txrx_tx_reap_queue
    .type txrx_tx_reap_queue, @function
txrx_tx_reap_queue:
    entry   a1, 64
    movi.n  a4, 0
    movi.n  a11, 0
    L32R    a5, lit_503a64
    movi.n  a15, 1
    movi.n  a8, 5
    movi    a12, 248
    L32R    a10, lit_503900
    movi.n  a13, 0
    l32i.n  a14, a10, 0
    s32i.n  a13, a1, 8
    add     a12, a14, a12
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a8, .Lb_520fa1
    .end transform
    ssl     a11
    addi.n  a11, a11, 1
    sll     a13, a15
    bnone   a3, a13, .Lb_520f9e
    l32i    a8, a14, 244
    mov.n   a4, a12
    bany    a8, a13, .Lb_520f9e
    memw
    addmi   a9, a5, 0x100
    addi    a9, a9, 125
    l32i    a9, a9, 84
    memw
.Lb_520f9e:
    addi    a12, a12, 24
.Lb_520fa1:
    bnez.n  a4, .Lb_520fc1
    memw
    addmi   a10, a5, 0x200
    addi    a10, a10, 17
    l32i.n  a10, a10, 0
    memw
    bnez.n  a4, .Lb_520fc1
    memw
    addmi   a11, a5, 0x200
    addi    a11, a11, 81
    l32i.n  a11, a11, 0
    memw
.Lb_520fc1:
    l32i    a12, a2, 0x18c
    movi    a10, 0x650
    bnez.n  a12, .Lb_520fe4
    add.n   a11, a14, a10
    l32i    a13, a11, 128
    beqz.n  a13, .Lb_520fe4
    l32i    a8, a11, 124
    l32i.n  a14, a4, 0
    bne     a14, a8, .Lb_520fe4
    s8i     a15, a11, 132
    mov.n   a10, a2
    call8   pm_adhoc_beacon_notify
    movi.n  a2, 0
    retw.n
.Lb_520fe4:
    L32R    a7, lit_50328c
    addi.n  a8, a4, 8
    s32i.n  a8, a1, 4
.Lb_520feb:
    l32i.n  a6, a4, 8
    bnez.n  a6, .Lb_520ff7
    movi.n  a9, 0
    s32i.n  a9, a4, 4
.Lb_520ff3:
    l32i.n  a2, a1, 8
    retw.n
.Lb_520ff7:
    movi.n  a11, 56
    L32R    a8, lit_5031e8
    l32i.n  a3, a6, 16
    l32i.n  a8, a8, 56
    mov.n   a10, a3
    callx8  a8
    l32i    a5, a3, 68
    movi.n  a9, 0
    beqz    a5, .Lb_52115a
    l32i.n  a10, a5, 8
    moveqz  a5, a9, a10
    beqz    a5, .Lb_52115a
    addi    a12, a5, 40
.Lb_521018:
    mov.n   a10, a3
    mov.n   a11, a2
    movi.n  a13, 0
    movi.n  a15, 0
    l32i    a14, a3, 64
    l32i.n  a8, a7, 0
    extui   a14, a14, 3, 1
    l32i    a8, a8, 0x17c
    s32i.n  a15, a1, 0
    s32i.n  a14, a1, 16
    mov.n   a15, a1
    callx8  a8
    l32i.n  a8, a1, 16
    s32i.n  a10, a1, 20
    beqz.n  a8, .Lb_52105a
    L32R    a12, lit_503900
    l8ui    a10, a3, 60
    l32i.n  a12, a12, 0
    l32i.n  a11, a1, 0
    addx4   a10, a10, a12
    movi    a12, 0x650
    add.n   a10, a10, a12
    l32i    a9, a10, 0x260
    add.n   a9, a9, a11
    s32i    a9, a10, 0x260
    l8ui    a10, a3, 49
    call8   rc_note_last_rate
.Lb_52105a:
    l32i.n  a13, a1, 20
    movi.n  a14, 15
    beq     a13, a14, .Lb_520ff3
    l32i.n  a15, a3, 0
    beqz.n  a15, .Lb_521082
    l32i.n  a8, a7, 0
    l32i    a8, a8, 0x168
    l32i.n  a10, a4, 0
    callx8  a8
    bne     a10, a3, .Lb_521082
    movi.n  a9, 0
    s32i.n  a9, a1, 12
    j       .Lb_52116e
.Lb_521079:
    movi.n  a10, 24
    s32i.n  a10, a1, 8
.Lb_52107d:
    l32i.n  a11, a1, 8
    bnez    a11, .Lb_520ff3
.Lb_521082:
    l32i    a12, a2, 0x18c
    bnez.n  a12, .Lb_5210ad
    beqz.n  a5, .Lb_5210ad
    l8ui    a13, a5, 132
    beqz.n  a13, .Lb_5210a4
    mov.n   a10, a2
    mov.n   a11, a5
    mov.n   a12, a6
    l8ui    a15, a3, 48
    movi.n  a14, 1
    movi.n  a13, 0
    moveqz  a13, a14, a15
    call8   pm_adhoc_peer_tx_done
    j       .Lb_5210ad
.Lb_5210a4:
    mov.n   a10, a2
    mov.n   a11, a5
    mov.n   a12, a6
    call8   pm_adhoc_group_tx_done
.Lb_5210ad:
    movi.n  a11, -1
    l32i.n  a13, a4, 16
    l32i.n  a8, a4, 8
    addi.n  a13, a13, -1
    l32i.n  a8, a8, 20
    s32i.n  a8, a4, 8
    bnez.n  a8, .Lb_5210bf
    l32i.n  a9, a1, 4
    s32i.n  a9, a4, 12
.Lb_5210bf:
    s32i.n  a13, a4, 16
    l8ui    a12, a3, 48
    movi.n  a5, 0
    movnez  a5, a11, a12
    addi.n  a10, a5, 1
    bnez    a10, .Lb_521141
    l8ui    a15, a3, 61
    l32i    a8, a3, 64
    beqz    a15, .Lb_521141
    L32R    a14, lit_503a3c
    bnone   a14, a8, .Lb_521141
    l32i.n  a9, a3, 0
    bnez.n  a9, .Lb_5210e5
    movi.n  a10, 0
    s32i.n  a10, a4, 4
.Lb_5210e5:
    mov.n   a10, a3
    l16ui   a11, a3, 74
    movi.n  a12, 1
    addi.n  a9, a15, -1
    s8i     a9, a3, 61
    l32i.n  a8, a7, 0
    movi.n  a13, 1
    l32i    a8, a8, 0x178
    mov.n   a14, a3
    callx8  a8
    l32i    a15, a3, 64
    movi.n  a12, 0
    movi.n  a10, 0
    l32i    a11, a3, 76
    movi.n  a13, 0
    movi.n  a14, 0
    s8i     a14, a3, 3
    s8i     a13, a3, 2
    s8i     a11, a3, 4
    s8i     a10, a3, 0
    s8i     a12, a3, 1
    mov.n   a10, a2
    srli    a5, a11, 8
    mov.n   a12, a4
    mov.n   a11, a6
    s8i     a5, a3, 5
    srli    a8, a5, 8
    s8i     a8, a3, 6
    srli    a9, a8, 8
    L32R    a5, lit_503a68
    s8i     a9, a3, 7
    and     a15, a15, a5
    s32i    a15, a3, 64
    call8   txrx_txq_link_and_start
    j       .Lb_520feb
.Lb_521141:
    or      a11, a3, a3
    addi    a12, a3, 56
    or      a10, a2, a2
    call8   txrx_tx_complete_stats
    or      a10, a2, a2
    mov.n   a11, a6
    mov.n   a12, a5
    call8   txrx_tx_buf_release
    j       .Lb_520feb
.Lb_52115a:
    movi.n  a12, 0
    j       .Lb_521018
.Lb_52115f:
    l32i.n  a11, a1, 12
    movi    a10, 0x3e8
    addi.n  a11, a11, 1
    s32i.n  a11, a1, 12
    bgeu    a10, a11, .Lb_52116e
    j       .Lb_521079
.Lb_52116e:
    l32i.n  a8, a7, 0
    l32i    a8, a8, 0x168
    l32i.n  a10, a4, 0
    callx8  a8
    beq     a10, a3, .Lb_52115f
    j       .Lb_52107d
    .size txrx_tx_reap_queue, . - txrx_tx_reap_queue

# ---- txrx_tx_complete_stats  (code 0x921180, data view 0x521180, 295 bytes)  found by: call
#      module TXRX; name confidence high; correction of wmi_stats_event_build: per-frame completion counters
    .section .text.o521180, "ax", @progbits
    .balign 4
    .global txrx_tx_complete_stats
    .type txrx_tx_complete_stats, @function
txrx_tx_complete_stats:
    entry   a1, 32
    movi    a7, 0x7c6
    L32R    a5, lit_503a50
    l8ui    a9, a3, 48
    mov.n   a12, a3
    l8ui    a10, a4, 4
    L32R    a3, lit_503900
    addx2   a10, a10, a10
    l32i.n  a13, a3, 0
    slli    a6, a10, 3
    addx8   a10, a10, a13
    add.n   a5, a10, a5
    beqz    a9, .Lb_521215
    extui   a11, a9, 0, 1
    l32i    a8, a13, 68
    add.n   a15, a10, a7
    addi.n  a8, a8, 1
    s8i     a8, a13, 68
    srli    a8, a8, 8
    s8i     a8, a13, 69
    srli    a8, a8, 8
    s8i     a8, a13, 70
    srli    a8, a8, 8
    s8i     a8, a13, 71
    l16ui   a14, a15, 0x104
    addmi   a15, a15, 0x100
    addi.n  a14, a14, 1
    s8i     a14, a15, 4
    srli    a14, a14, 8
    s8i     a14, a15, 5
    beqz    a11, .Lb_5212a5
    l32i    a10, a13, 76
    l32i    a9, a13, 72
    addi.n  a10, a10, 1
    s8i     a10, a13, 76
    srli    a11, a10, 8
    s8i     a11, a13, 77
    srli    a14, a11, 8
    s8i     a14, a13, 78
    srli    a15, a14, 8
    s8i     a15, a13, 79
    l8ui    a11, a12, 52
    add.n   a9, a9, a11
    s8i     a9, a13, 72
    srli    a10, a9, 8
    s8i     a10, a13, 73
    srli    a12, a10, 8
    s8i     a12, a13, 74
    srli    a14, a12, 8
    s8i     a14, a13, 75
    mov.n   a10, a2
    call8   rc_retry_err_notify
    retw.n
.Lb_521215:
    l8ui    a11, a12, 52
    l32i    a8, a13, 72
    l32i    a15, a13, 84
    add.n   a8, a8, a11
    s8i     a8, a13, 72
    srli    a8, a8, 8
    s8i     a8, a13, 73
    srli    a8, a8, 8
    s8i     a8, a13, 74
    srli    a8, a8, 8
    s8i     a8, a13, 75
    l8ui    a14, a12, 51
    l32i    a9, a13, 80
    add.n   a14, a14, a15
    s8i     a14, a13, 84
    srli    a14, a14, 8
    s8i     a14, a13, 85
    srli    a14, a14, 8
    s8i     a14, a13, 86
    srli    a14, a14, 8
    s8i     a14, a13, 87
    beqz.n  a11, .Lb_52126b
    addi.n  a9, a9, 1
    s8i     a9, a13, 80
    srli    a9, a9, 8
    s8i     a9, a13, 81
    srli    a9, a9, 8
    s8i     a9, a13, 82
    srli    a9, a9, 8
    s8i     a9, a13, 83
.Lb_52126b:
    l16ui   a11, a12, 46
    beqz.n  a11, .Lb_5212a5
    l16ui   a12, a4, 2
    beqz.n  a12, .Lb_5212a5
    sub     a2, a11, a12
    extui   a2, a2, 0, 16
    mov.n   a10, a2
    call8   txrx_delay_bin
    l32i.n  a9, a3, 0
    addx2   a11, a10, a5
    l16ui   a10, a11, 2
    add.n   a9, a9, a6
    addi.n  a10, a10, 1
    add.n   a9, a9, a7
    s8i     a10, a11, 2
    srli    a10, a10, 8
    s8i     a10, a11, 3
    l16ui   a8, a9, 250
    add.n   a8, a8, a2
    s8i     a8, a9, 250
    srli    a8, a8, 8
    s8i     a8, a9, 251
.Lb_5212a5:
    retw.n
    .size txrx_tx_complete_stats, . - txrx_tx_complete_stats

# ---- txrx_tx_done_handler  (code 0x9212a8, data view 0x5212a8, 157 bytes)  found by: call, pointer in data
#      module TXRX; name confidence high; registered for interrupt cause 2 by 0x51a7e8
    .section .text.o5212a8, "ax", @progbits
    .balign 4
    .global txrx_tx_done_handler
    .type txrx_tx_done_handler, @function
txrx_tx_done_handler:
    entry   a1, 48
    movi.n  a4, 0
    movi.n  a3, 0
    movi.n  a5, 1
    L32R    a7, lit_503900
    movi.n  a11, 1
    mov.n   a9, a2
    movi.n  a2, 0
    s32i.n  a9, a1, 0
.Lb_5212bc:
    l32i.n  a12, a7, 0
    ssl     a3
    l32i    a13, a12, 244
    sll     a6, a11
    bnone   a6, a13, .Lb_521300
    movi    a10, 248
    add.n   a9, a4, a12
    L32R    a8, lit_50328c
    add.n   a9, a9, a10
    l32i.n  a8, a8, 0
    s32i.n  a9, a1, 4
    l32i    a8, a8, 120
    mov.n   a10, a3
    callx8  a8
    movi.n  a11, 1
    beqz.n  a10, .Lb_5212f5
    l32i.n  a10, a1, 0
    mov.n   a11, a6
    call8   txrx_tx_reap_queue
    movi.n  a11, 1
    addi    a10, a10, -24
    movi.n  a9, 24
    moveqz  a2, a9, a10
.Lb_5212f5:
    beqz.n  a5, .Lb_521300
    l32i.n  a13, a1, 4
    l32i.n  a13, a13, 4
    movi.n  a12, 0
    movnez  a5, a12, a13
.Lb_521300:
    addi    a4, a4, 24
    addi.n  a3, a3, 1
    bnei    a3, 5, .Lb_5212bc
    beqz.n  a5, .Lb_521343
    l32i.n  a10, a1, 0
    movi.n  a11, 2
    call8   btcoex_ibss_txq_event
    l32i.n  a9, a7, 0
    movi    a3, 0x780
    add.n   a9, a9, a3
    l32i    a9, a9, 0x1f4
    bnei    a9, 1, .Lb_521328
    call8   txrx_indicate_q_drained
    l32i.n  a9, a7, 0
    add.n   a9, a9, a3
    l32i    a9, a9, 0x1f4
.Lb_521328:
    bnei    a9, 2, .Lb_521343
    movi.n  a10, 15
    call8   txrx_data_holdq_all_empty
    beqz.n  a10, .Lb_521343
    l32i.n  a10, a1, 0
    l32i.n  a11, a7, 0
    movi.n  a9, 0
    add.n   a11, a11, a3
    l32i    a8, a11, 0x208
    s32i    a9, a11, 0x1f4
    callx8  a8
.Lb_521343:
    retw.n
    .size txrx_tx_done_handler, . - txrx_tx_done_handler

# ---- txrx_drainq  (code 0x9213a4, data view 0x5213a4, 55 bytes)  found by: call
#      module TXRX; name confidence high; log 0x90100000 DRAINQ; releases with status 0xb
    .section .text.o5213a4, "ax", @progbits
    .balign 4
    .global txrx_drainq
    .type txrx_drainq, @function
txrx_drainq:
    entry   a1, 32
    L32R    a10, lit_503a6c
    L32R    a8, lit_5031e8
    l32i.n  a11, a3, 0
    l32i    a8, a8, 0x1b0
    l32i.n  a12, a3, 16
    callx8  a8
    addi.n  a4, a3, 8
.Lb_5213b9:
    l32i.n  a11, a3, 8
    bnez.n  a11, .Lb_5213c3
    movi.n  a9, 0
    s32i.n  a9, a3, 4
    retw.n
.Lb_5213c3:
    l32i.n  a10, a11, 20
    s32i.n  a10, a3, 8
    bnez.n  a10, .Lb_5213cb
    s32i.n  a4, a3, 12
.Lb_5213cb:
    mov.n   a10, a2
    l32i.n  a13, a3, 16
    movi.n  a12, 11
    addi.n  a13, a13, -1
    s32i.n  a13, a3, 16
    call8   txrx_tx_buf_release
    j       .Lb_5213b9
    .size txrx_drainq, . - txrx_drainq

# ---- txrx_fill_target_stats  (code 0x9214e4, data view 0x5214e4, 270 bytes)  found by: call
#      module TXRX; name confidence high; fills the 217-byte statistics event
    .section .text.o5214e4, "ax", @progbits
    .balign 4
    .global txrx_fill_target_stats
    .type txrx_fill_target_stats, @function
txrx_fill_target_stats:
    entry   a1, 32
    L32R    a4, lit_50328c
    l32i.n  a8, a4, 0
    l32i    a8, a8, 196
    callx8  a8
    l32i.n  a8, a4, 0
    mov.n   a7, a10
    l32i    a8, a8, 200
    movi.n  a10, 1
    callx8  a8
    call8   ro_get_stats
    l32i.n  a8, a4, 0
    l32i    a8, a8, 0x130
    mov.n   a6, a10
    callx8  a8
    l32i.n  a14, a6, 0
    mov.n   a5, a10
    s8i     a14, a3, 196
    srli    a14, a14, 8
    s8i     a14, a3, 197
    srli    a14, a14, 8
    s8i     a14, a3, 198
    srli    a14, a14, 8
    s8i     a14, a3, 199
    l32i.n  a13, a6, 4
    s8i     a13, a3, 200
    srli    a13, a13, 8
    s8i     a13, a3, 201
    srli    a13, a13, 8
    s8i     a13, a3, 202
    srli    a13, a13, 8
    s8i     a13, a3, 203
    l8ui    a12, a6, 13
    s8i     a12, a3, 214
    add.n   a12, a10, a12
    s8i     a12, a3, 212
    srli    a12, a12, 8
    s8i     a12, a3, 213
    l8ui    a11, a6, 12
    s8i     a11, a3, 215
    l32i    a9, a2, 0x18c
    add.n   a11, a10, a11
    s8i     a11, a3, 208
    srli    a11, a11, 8
    s8i     a11, a3, 209
    bnez.n  a9, .Lb_521572
    mov.n   a10, a2
    call8   wlan_ibss_no_peers
    beqz.n  a10, .Lb_521572
    s8i     a5, a3, 208
    srli    a8, a5, 8
    s8i     a8, a3, 209
.Lb_521572:
    call8   ro_clear_stats
    call8   cm_get_stats
    l32i.n  a9, a10, 4
    l32i.n  a11, a10, 8
    l32i.n  a13, a10, 0
    srli    a12, a11, 8
    srli    a14, a13, 8
    s8i     a13, a3, 210
    s8i     a11, a3, 206
    s8i     a9, a3, 204
    srli    a10, a9, 8
    s8i     a14, a3, 211
    s8i     a12, a3, 207
    s8i     a10, a3, 205
    call8   cm_clear_stats
    mov.n   a10, a2
    addi.n  a11, a3, 12
    movi    a12, 176
    call8   txrx_copy_and_clear_stats
    addi.n  a10, a3, 8
    movi.n  a11, 4
    call8   pm_get_null_fail_stat
    movi.n  a11, 8
    movi    a10, 188
    add.n   a10, a3, a10
    call8   wow_stats_get
    s8i     a5, a3, 4
    mov.n   a10, a2
    srli    a11, a5, 8
    s8i     a11, a3, 5
    srli    a12, a11, 8
    s8i     a12, a3, 6
    srli    a13, a12, 8
    s8i     a13, a3, 7
    call8   rc_get_lq_value
    srli    a9, a10, 8
    l32i.n  a8, a4, 0
    s8i     a10, a3, 0
    srli    a11, a9, 8
    s8i     a9, a3, 1
    s8i     a11, a3, 2
    mov.n   a10, a7
    srli    a12, a11, 8
    l32i    a8, a8, 200
    s8i     a12, a3, 3
    callx8  a8
    retw.n
    .size txrx_fill_target_stats, . - txrx_fill_target_stats

# ---- txrx_copy_and_clear_stats  (code 0x9215f4, data view 0x5215f4, 185 bytes)  found by: call
#      module TXRX; name confidence high; copies 0xb0 bytes of the context and clears them
    .section .text.o5215f4, "ax", @progbits
    .balign 4
    .global txrx_copy_and_clear_stats
    .type txrx_copy_and_clear_stats, @function
txrx_copy_and_clear_stats:
    entry   a1, 64
    L32R    a5, lit_503900
    movi    a8, 175
    l32i.n  a5, a5, 0
    bltu    a8, a4, .Lb_521606
    movi.n  a2, 0
    retw.n
.Lb_521606:
    call8   cm_get_state_flags
    bbsi    a10, 0, .Lb_521638
    L32R    a10, lit_503a70
    movi    a8, 255
    L32R    a9, lit_503560
    movi    a11, 255
    L32R    a12, lit_503560
    L32R    a13, lit_503a70
    movi.n  a14, -1
    s8i     a14, a5, 88
    s8i     a14, a5, 148
    s8i     a13, a5, 89
    s8i     a12, a5, 90
    s8i     a11, a5, 91
    s8i     a9, a5, 150
    s8i     a8, a5, 151
    s8i     a10, a5, 149
.Lb_521638:
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i.n  a8, a8, 24
    mov.n   a10, a1
    callx8  a8
    mov.n   a10, a3
    mov.n   a11, a5
    movi    a12, 176
    L32R    a2, lit_5031e8
    l32i.n  a9, a1, 8
    s8i     a9, a5, 32
    l32i    a8, a2, 192
    srli    a9, a9, 8
    s8i     a9, a5, 33
    srli    a9, a9, 8
    s8i     a9, a5, 34
    srli    a9, a9, 8
    s8i     a9, a5, 35
    callx8  a8
    l8ui    a4, a5, 88
    l8ui    a3, a5, 148
    mov.n   a10, a5
    movi.n  a11, 0
    l32i    a8, a2, 188
    movi    a12, 176
    callx8  a8
    s8i     a4, a5, 88
    s8i     a3, a5, 148
    movi    a2, 176
    srli    a9, a3, 8
    srli    a10, a4, 8
    s8i     a10, a5, 89
    s8i     a9, a5, 149
    srli    a10, a10, 8
    srli    a9, a9, 8
    s8i     a9, a5, 150
    s8i     a10, a5, 90
    srli    a9, a9, 8
    srli    a10, a10, 8
    s8i     a10, a5, 91
    s8i     a9, a5, 151
    retw.n
    .size txrx_copy_and_clear_stats, . - txrx_copy_and_clear_stats

# ---- txrx_host_buf_return  (code 0x9216b0, data view 0x5216b0, 126 bytes)  found by: call
#      module TXRX; name confidence high; cmnos+0x1f8; increments txrx+0x3a8
    .section .text.o5216b0, "ax", @progbits
    .balign 4
    .global txrx_host_buf_return
    .type txrx_host_buf_return, @function
txrx_host_buf_return:
    entry   a1, 32
    L32R    a6, lit_503a74
    bnez.n  a2, .Lb_5216c6
    L32R    a9, lit_503a78
    L32R    a8, lit_503a7c
    memw
    l32i.n  a8, a8, 0
    memw
.Lb_5216c6:
    movi.n  a11, 0
    movi.n  a12, 16
    L32R    a4, lit_5031e8
    l32i.n  a5, a2, 16
    l32i    a8, a4, 188
    addi    a10, a5, 56
    callx8  a8
    L32R    a11, lit_503960
    movi.n  a10, 0
    srli    a11, a11, 4
    slli    a11, a11, 4
    bltu    a5, a11, .Lb_5216f0
    L32R    a12, lit_503a80
    add.n   a12, a11, a12
    bgeu    a5, a12, .Lb_5216f0
    movi.n  a10, 1
.Lb_5216f0:
    bnez.n  a10, .Lb_521700
    memw
    addmi   a13, a6, 0x200
    addi    a13, a13, 125
    l32i.n  a13, a13, 52
    memw
.Lb_521700:
    movi    a13, 0x328
    movi.n  a14, 0
    L32R    a12, lit_503900
    addi    a10, a5, 94
    s32i.n  a10, a2, 4
    l32i.n  a12, a12, 0
    s32i.n  a14, a2, 0
    add.n   a12, a12, a13
    l8ui    a9, a12, 128
    addi.n  a9, a9, 1
    s8i     a9, a12, 128
    l32i.n  a8, a4, 56
    movi.n  a11, 30
    callx8  a8
    mov.n   a10, a3
    l32i    a8, a4, 0x1f8
    mov.n   a11, a2
    callx8  a8
    retw.n
    .size txrx_host_buf_return, . - txrx_host_buf_return

# ---- txrx_set_rts_threshold  (code 0x921774, data view 0x521774, 16 bytes)  found by: call
#      module TXRX; name confidence medium; stores u16 at txrx+0x9a4, read by 0x52077c
    .section .text.o521774, "ax", @progbits
    .balign 4
    .global txrx_set_rts_threshold
    .type txrx_set_rts_threshold, @function
txrx_set_rts_threshold:
    entry   a1, 32
    L32R    a3, lit_503900
    l32i.n  a3, a3, 0
    addmi   a3, a3, 0x900
    s16i    a2, a3, 164
    retw.n
    .size txrx_set_rts_threshold, . - txrx_set_rts_threshold

# ---- txrx_send_atim  (code 0x9218d4, data view 0x5218d4, 241 bytes)  found by: call
#      module TXRX; name confidence high; frame control 0x90; site constant 0x35
    .section .text.o5218d4, "ax", @progbits
    .balign 4
    .global txrx_send_atim
    .type txrx_send_atim, @function
txrx_send_atim:
    entry   a1, 48
    movi.n  a9, 0
    L32R    a7, lit_503860
    addmi   a5, a2, 0x1000
    l32i.n  a5, a5, 4
    beqz.n  a3, .Lb_5218ed
    l8ui    a10, a3, 132
    beqz.n  a10, .Lb_5218ed
    bgeui   a10, 16, .Lb_5218ed
    movi.n  a9, 1
.Lb_5218ed:
    bnez.n  a9, .Lb_5218fb
    L32R    a8, lit_503a8c
    memw
    l32i    a8, a8, 116
    memw
.Lb_5218fb:
    mov.n   a10, a2
    L32R    a11, lit_50329c
    movi.n  a12, 0
    movi.n  a13, 1
    call8   txrx_get_tx_buf
    mov.n   a4, a10
    bnez.n  a10, .Lb_521919
    memw
    addmi   a10, a7, 0x100
    addi    a10, a10, 33
    l32i.n  a10, a10, 0
    memw
.Lb_521919:
    L32R    a10, lit_503638
    l32i.n  a11, a4, 16
    L32R    a6, lit_5031e8
    movi.n  a12, 53
    l32i    a8, a6, 0x1b0
    s32i.n  a5, a1, 0
    callx8  a8
    l32i.n  a5, a4, 16
    L32R    a11, lit_503a90
    s32i    a3, a5, 68
    addi    a9, a5, 80
    l32i    a13, a5, 76
    l32i    a10, a5, 64
    addi    a13, a13, -24
    or      a10, a10, a11
    s32i    a10, a5, 64
    bgeu    a13, a9, .Lb_521956
    memw
    addmi   a14, a7, 0x100
    addi    a14, a14, 125
    l32i.n  a14, a14, 52
    memw
.Lb_521956:
    movi.n  a12, 6
    movi    a9, 144
    movi.n  a10, 0
    mov.n   a11, a3
    s8i     a13, a5, 76
    srli    a14, a13, 8
    l16ui   a15, a5, 74
    s8i     a14, a5, 77
    srli    a14, a14, 8
    s8i     a14, a5, 78
    srli    a14, a14, 8
    addi    a13, a15, 24
    s8i     a13, a5, 74
    s8i     a14, a5, 79
    l32i    a3, a5, 76
    srli    a13, a13, 8
    s8i     a13, a5, 75
    s8i     a10, a3, 1
    s8i     a9, a3, 0
    l32i    a8, a6, 192
    addi.n  a10, a3, 4
    callx8  a8
    l32i.n  a7, a1, 0
    addi.n  a10, a3, 10
    movi.n  a12, 6
    movi    a11, 0x1d4
    l32i    a8, a6, 192
    add.n   a11, a2, a11
    callx8  a8
    addi    a10, a3, 16
    movi.n  a12, 6
    movi    a11, 148
    l32i    a8, a6, 192
    add.n   a11, a7, a11
    callx8  a8
    mov.n   a10, a2
    mov.n   a11, a4
    movi.n  a12, 0
    s8i     a12, a5, 57
    call8   txrx_send_frame
    mov.n   a2, a10
    retw.n
    .size txrx_send_atim, . - txrx_send_atim

# ---- txrx_send_atim_group  (code 0x9219c8, data view 0x5219c8, 224 bytes)  found by: call
#      module TXRX; name confidence high; frame control 0x90 to the group address; site constant 0x5a
    .section .text.o5219c8, "ax", @progbits
    .balign 4
    .global txrx_send_atim_group
    .type txrx_send_atim_group, @function
txrx_send_atim_group:
    entry   a1, 32
    L32R    a10, lit_503a94
    L32R    a4, lit_5031e8
    addmi   a7, a2, 0x1000
    l32i    a8, a4, 0x104
    l32i.n  a7, a7, 4
    callx8  a8
    mov.n   a10, a2
    L32R    a11, lit_50329c
    movi.n  a12, 0
    movi.n  a13, 1
    call8   txrx_get_tx_buf
    mov.n   a3, a10
    bnez.n  a10, .Lb_5219fd
    L32R    a11, lit_503860
    L32R    a10, lit_503878
    L32R    a9, lit_503a98
    memw
    l32i.n  a9, a9, 0
    memw
.Lb_5219fd:
    L32R    a10, lit_503638
    l32i.n  a11, a3, 16
    l32i    a8, a4, 0x1b0
    movi.n  a12, 90
    callx8  a8
    L32R    a11, lit_503a90
    l32i.n  a5, a3, 16
    movi    a14, 0x244
    add.n   a14, a2, a14
    s32i    a14, a5, 68
    addi    a9, a5, 80
    l32i    a13, a5, 76
    l32i    a10, a5, 64
    addi    a13, a13, -24
    or      a10, a10, a11
    s32i    a10, a5, 64
    bgeu    a13, a9, .Lb_521a3a
    L32R    a8, lit_5032e0
    L32R    a15, lit_503a9c
    memw
    l32i.n  a15, a15, 0
    memw
.Lb_521a3a:
    L32R    a11, lit_503aa0
    movi.n  a12, 6
    movi    a9, 144
    movi.n  a10, 0
    s8i     a13, a5, 76
    srli    a14, a13, 8
    l16ui   a15, a5, 74
    s8i     a14, a5, 77
    srli    a14, a14, 8
    s8i     a14, a5, 78
    srli    a14, a14, 8
    addi    a13, a15, 24
    s8i     a13, a5, 74
    s8i     a14, a5, 79
    l32i    a6, a5, 76
    srli    a13, a13, 8
    s8i     a13, a5, 75
    s8i     a10, a6, 1
    s8i     a9, a6, 0
    l32i    a8, a4, 192
    addi.n  a10, a6, 4
    callx8  a8
    addi.n  a10, a6, 10
    movi.n  a12, 6
    movi    a11, 0x1d4
    l32i    a8, a4, 192
    add.n   a11, a2, a11
    callx8  a8
    addi    a10, a6, 16
    movi.n  a12, 6
    movi    a11, 148
    l32i    a8, a4, 192
    add.n   a11, a7, a11
    callx8  a8
    mov.n   a10, a2
    mov.n   a11, a3
    movi.n  a12, 0
    s8i     a12, a5, 57
    call8   txrx_send_frame
    mov.n   a2, a10
    retw.n
    .size txrx_send_atim_group, . - txrx_send_atim_group

# ---- txrx_start_be_queue  (code 0x921aa8, data view 0x521aa8, 28 bytes)  found by: call
#      module TXRX; name confidence medium; hal+0x170 on the queue of access category 0
    .section .text.o521aa8, "ax", @progbits
    .balign 4
    .global txrx_start_be_queue
    .type txrx_start_be_queue, @function
txrx_start_be_queue:
    entry   a1, 32
    L32R    a10, lit_503900
    L32R    a8, lit_50328c
    l32i.n  a10, a10, 0
    l32i.n  a8, a8, 0
    l32i    a10, a10, 0x380
    l32i    a8, a8, 0x170
    l32i.n  a10, a10, 0
    callx8  a8
    movi.n  a2, 0
    retw.n
    .size txrx_start_be_queue, . - txrx_start_be_queue

# ---- txrx_pslist_to_txq  (code 0x921b14, data view 0x521b14, 193 bytes)  found by: call
#      module TXRX; name confidence medium; moves an IBSS power-save list onto a hardware queue
    .section .text.o521b14, "ax", @progbits
    .balign 4
    .global txrx_pslist_to_txq
    .type txrx_pslist_to_txq, @function
txrx_pslist_to_txq:
    entry   a1, 48
    l32i.n  a11, a3, 8
    movi.n  a2, 0
    mov.n   a10, a5
    mov.n   a9, a6
    movi.n  a5, 0
    s32i.n  a10, a1, 4
    s32i.n  a9, a1, 0
    addi.n  a6, a3, 8
    s32i.n  a6, a1, 8
    L32R    a6, lit_5031e8
.Lb_521b2c:
    mov.n   a7, a11
    beqz    a11, .Lb_521bd3
    l32i.n  a2, a11, 16
    l32i.n  a8, a11, 20
    s32i.n  a8, a3, 8
    bnez.n  a8, .Lb_521b3d
    l32i.n  a9, a1, 8
    s32i.n  a9, a3, 12
.Lb_521b3d:
    srli    a9, a5, 8
    addi    a10, a7, 20
    l32i.n  a13, a4, 12
    l32i.n  a8, a6, 48
    l32i.n  a11, a4, 20
    l32i.n  a14, a3, 16
    addi.n  a11, a11, 1
    addi.n  a14, a14, -1
    s32i.n  a14, a3, 16
    l32i.n  a12, a4, 16
    s32i.n  a5, a7, 20
    addi.n  a12, a12, 1
    s32i.n  a7, a13, 0
    s32i.n  a10, a4, 12
    s32i.n  a11, a4, 20
    mov.n   a10, a2
    movi.n  a11, 56
    s32i.n  a12, a4, 16
    s8i     a9, a2, 1
    s8i     a5, a2, 0
    srli    a9, a9, 8
    s8i     a9, a2, 2
    srli    a9, a9, 8
    s8i     a9, a2, 3
    callx8  a8
    l32i.n  a10, a4, 4
    bnez.n  a10, .Lb_521b8e
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i.n  a10, a4, 0
    l32i    a8, a8, 0x16c
    mov.n   a11, a2
    callx8  a8
    j       .Lb_521b97
.Lb_521b8e:
    s32i.n  a2, a10, 0
    l32i.n  a8, a6, 48
    movi.n  a11, 4
    callx8  a8
.Lb_521b97:
    l32i.n  a11, a3, 8
    s32i.n  a2, a4, 4
    beqz.n  a11, .Lb_521ba2
    movi.n  a2, 1
    j       .Lb_521b2c
.Lb_521ba2:
    l32i.n  a9, a1, 0
    bnez.n  a9, .Lb_521bc0
    l32i    a10, a2, 76
    l8ui    a9, a10, 1
    movi    a11, 223
    and     a9, a9, a11
    s8i     a9, a10, 1
    l32i    a10, a2, 76
    l32i.n  a8, a6, 48
    l16ui   a11, a2, 74
    callx8  a8
.Lb_521bc0:
    movi.n  a2, 1
    l32i.n  a13, a1, 4
    L32R    a14, lit_503aa8
    l16ui   a12, a13, 210
    s32i    a7, a13, 164
    and     a12, a12, a14
    s16i    a12, a13, 210
.Lb_521bd3:
    retw.n
    .size txrx_pslist_to_txq, . - txrx_pslist_to_txq

# ---- txrx_ibss_beacon_stop  (code 0x921eb0, data view 0x521eb0, 90 bytes)  found by: call
#      module TXRX; name confidence medium; hal+0x180, stop transmit, full reset on failure
    .section .text.o521eb0, "ax", @progbits
    .balign 4
    .global txrx_ibss_beacon_stop
    .type txrx_ibss_beacon_stop, @function
txrx_ibss_beacon_stop:
    entry   a1, 32
    L32R    a10, lit_503900
    L32R    a3, lit_50328c
    l32i.n  a10, a10, 0
    l32i.n  a8, a3, 0
    addmi   a10, a10, 0x600
    l32i    a8, a8, 0x180
    l32i    a10, a10, 204
    callx8  a8
    l32i.n  a8, a3, 0
    l32i    a8, a8, 0x150
    movi    a10, 0x3e8
    callx8  a8
    bnez.n  a10, .Lb_521eea
    movi.n  a10, 0
    l32i.n  a8, a3, 0
    movi.n  a11, 0
    l32i    a8, a8, 0x10c
    movi.n  a12, 2
    callx8  a8
    extui   a9, a10, 0, 8
    j       .Lb_521eec
.Lb_521eea:
    movi.n  a9, 0
.Lb_521eec:
    beqz.n  a9, .Lb_521f06
    mov.n   a10, a2
    call8   txrx_recv_stop
    mov.n   a10, a2
    call8   txrx_recv_handler
    mov.n   a10, a2
    call8   txrx_recv_restart
    mov.n   a10, a2
    call8   txrx_drain_all_but_beacon
    movi.n  a2, 1
    retw.n
.Lb_521f06:
    movi.n  a2, 0
    retw.n
    .size txrx_ibss_beacon_stop, . - txrx_ibss_beacon_stop

# ---- txrx_ibss_requeue_at_atim  (code 0x921f6c, data view 0x521f6c, 481 bytes)  found by: call
#      module TXRX; name confidence medium; only writer of the software re-queue count W+0x3d
    .section .text.o521f6c, "ax", @progbits
    .balign 4
    .global txrx_ibss_requeue_at_atim
    .type txrx_ibss_requeue_at_atim, @function
txrx_ibss_requeue_at_atim:
    entry   a1, 64
    L32R    a7, lit_503ab4
    movi.n  a14, 0
    L32R    a15, lit_503900
    movi.n  a8, 4
    movi.n  a9, 0
    s32i.n  a9, a1, 12
    s32i.n  a8, a1, 8
    movi    a9, 0x330
    movi.n  a8, 1
    j       .Lb_521fa4
.Lb_521f87:
    movi    a9, 0x330
    movi.n  a14, 0
    L32R    a15, lit_503900
    movi.n  a8, 1
    l32i.n  a11, a1, 12
    l32i.n  a10, a1, 8
    movi.n  a12, 0
    s32i.n  a12, a5, 4
    addi.n  a10, a10, -1
    addi.n  a11, a11, 4
    s32i.n  a11, a1, 12
    s32i.n  a10, a1, 8
    beqz    a10, .Lb_52214b
.Lb_521fa4:
    l32i.n  a5, a1, 12
    l32i.n  a15, a15, 0
    s32i.n  a8, a1, 24
    add.n   a15, a15, a5
    add.n   a15, a15, a9
    l32i    a5, a15, 80
    s32i    a14, a15, 0x3a8
    addi.n  a13, a5, 8
    s32i.n  a13, a1, 16
.Lb_521fb8:
    l32i.n  a4, a5, 8
    beqz    a4, .Lb_521f87
    l32i.n  a3, a4, 16
    movi.n  a10, 0
    l32i    a6, a3, 68
    l32i    a11, a3, 64
    bnez.n  a6, .Lb_521fcc
    j       .Lb_521fcf
.Lb_521fcc:
    l8ui    a10, a6, 8
.Lb_521fcf:
    bnone   a11, a7, .Lb_521fd5
    j       .Lb_52212f
.Lb_521fd5:
    beqz    a10, .Lb_52212f
    L32R    a9, lit_503900
    l32i.n  a13, a1, 24
    l32i.n  a9, a9, 0
    beqz.n  a6, .Lb_521ffd
    bbci    a11, 7, .Lb_521fec
    movi    a10, 0x2f0
    add.n   a9, a9, a10
    j       .Lb_522002
.Lb_521fec:
    l8ui    a11, a6, 132
    movi    a10, 0x170
    addx2   a11, a11, a11
    addx8   a9, a11, a9
    add.n   a9, a9, a10
    j       .Lb_522002
.Lb_521ffd:
    movi    a12, 0x2f0
    add.n   a9, a9, a12
.Lb_522002:
    s32i.n  a9, a1, 28
    beqz    a13, .Lb_5220b3
    mov.n   a10, a1
    movi.n  a11, 1
    movi.n  a12, 1
    call8   pm_adhoc_get_param
    l8ui    a14, a1, 0
    l8ui    a15, a3, 61
    addi.n  a14, a14, -1
    bge     a14, a15, .Lb_52201e
    j       .Lb_522111
.Lb_52201e:
    movi.n  a11, 56
    movi.n  a10, 0
    L32R    a8, lit_5031e8
    addi    a9, a6, 40
    l32i.n  a8, a8, 56
    moveqz  a9, a10, a6
    s32i.n  a9, a1, 20
    mov.n   a10, a3
    callx8  a8
    l32i.n  a12, a1, 20
    mov.n   a10, a3
    mov.n   a11, a2
    L32R    a8, lit_50328c
    movi.n  a13, 1
    l32i.n  a8, a8, 0
    movi.n  a14, 1
    l32i    a8, a8, 0x17c
    addi.n  a15, a1, 4
    callx8  a8
    l8ui    a11, a3, 52
    beqz    a11, .Lb_5220af
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 0x188
    mov.n   a10, a3
    callx8  a8
    bnez.n  a10, .Lb_522082
    l32i.n  a9, a5, 8
    l32i.n  a9, a9, 20
    s32i.n  a9, a5, 8
    bnez.n  a9, .Lb_52206c
    l32i.n  a10, a1, 16
    s32i.n  a10, a5, 12
.Lb_52206c:
    mov.n   a11, a4
    mov.n   a10, a2
    l32i.n  a13, a5, 16
    movi.n  a12, -1
    addi.n  a13, a13, -1
    s32i.n  a13, a5, 16
    call8   txrx_tx_buf_release
.Lb_52207b:
    movi.n  a14, 0
    s32i.n  a14, a1, 24
    j       .Lb_521fb8
.Lb_522082:
    L32R    a8, lit_5031e8
    l8ui    a12, a3, 61
    l32i    a11, a3, 76
    addi.n  a12, a12, 1
    s8i     a12, a3, 61
    l8ui    a9, a11, 1
    movi.n  a10, 8
    or      a9, a9, a10
    s8i     a9, a11, 1
    l32i    a10, a3, 76
    l16ui   a9, a3, 44
    l32i.n  a8, a8, 48
    slli    a9, a9, 4
    s16i    a9, a11, 22
    l16ui   a11, a3, 74
    callx8  a8
.Lb_5220af:
    movi.n  a13, 0
    s32i.n  a13, a1, 24
.Lb_5220b3:
    mov.n   a10, a3
    l16ui   a11, a3, 74
    L32R    a8, lit_50328c
    movi.n  a12, 1
    l32i.n  a8, a8, 0
    movi.n  a13, 1
    l32i    a8, a8, 0x178
    mov.n   a14, a3
    callx8  a8
    L32R    a8, lit_5031e8
    mov.n   a10, a3
    l32i.n  a8, a8, 48
    movi.n  a11, 56
    callx8  a8
    L32R    a10, lit_50329c
    movi.n  a11, 0
    l32i.n  a9, a1, 28
    l32i.n  a12, a5, 8
    l32i.n  a8, a9, 20
    l32i.n  a12, a12, 20
    s32i.n  a12, a5, 8
    addi.n  a8, a8, 1
    bnez.n  a12, .Lb_5220ec
    l32i.n  a13, a1, 16
    s32i.n  a13, a5, 12
.Lb_5220ec:
    addi    a12, a4, 20
    l32i.n  a14, a5, 16
    l32i.n  a13, a9, 12
    addi.n  a14, a14, -1
    s32i.n  a14, a5, 16
    l32i.n  a15, a9, 16
    s32i.n  a11, a4, 20
    addi.n  a15, a15, 1
    s32i.n  a4, a13, 0
    s32i.n  a12, a9, 12
    s32i.n  a8, a9, 20
    s32i.n  a15, a9, 16
    l16ui   a14, a6, 210
    or      a14, a14, a10
    s16i    a14, a6, 210
    j       .Lb_521fb8
.Lb_522111:
    l32i.n  a9, a5, 8
    l32i.n  a9, a9, 20
    s32i.n  a9, a5, 8
    bnez.n  a9, .Lb_52211d
    l32i.n  a10, a1, 16
    s32i.n  a10, a5, 12
.Lb_52211d:
    mov.n   a11, a4
    mov.n   a10, a2
    l32i.n  a13, a5, 16
    movi.n  a12, -1
    addi.n  a13, a13, -1
    s32i.n  a13, a5, 16
    call8   txrx_tx_buf_release
    j       .Lb_52207b
.Lb_52212f:
    l32i.n  a14, a4, 20
    s32i.n  a14, a5, 8
    bnez.n  a14, .Lb_522139
    l32i.n  a15, a1, 16
    s32i.n  a15, a5, 12
.Lb_522139:
    mov.n   a11, a4
    mov.n   a10, a2
    l32i.n  a8, a5, 16
    movi.n  a12, -1
    addi.n  a8, a8, -1
    s32i.n  a8, a5, 16
    call8   txrx_tx_buf_release
    j       .Lb_521fb8
.Lb_52214b:
    retw.n
    .size txrx_ibss_requeue_at_atim, . - txrx_ibss_requeue_at_atim

# ---- txrx_send_null_ibss  (code 0x922150, data view 0x522150, 219 bytes)  found by: call
#      module TXRX; name confidence high; frame control 0x48 0x00; site constant 0x250
    .section .text.o522150, "ax", @progbits
    .balign 4
    .global txrx_send_null_ibss
    .type txrx_send_null_ibss, @function
txrx_send_null_ibss:
    entry   a1, 48
    mov.n   a10, a2
    movi.n  a11, 4
    movi.n  a12, 0
    movi.n  a13, 1
    addmi   a8, a2, 0x1000
    l32i.n  a8, a8, 4
    s32i.n  a8, a1, 0
    call8   txrx_get_tx_buf
    mov.n   a5, a10
    bnez.n  a10, .Lb_522178
    L32R    a11, lit_503ab8
    L32R    a10, lit_503abc
    memw
    l32i    a10, a10, 84
    memw
.Lb_522178:
    L32R    a10, lit_503638
    L32R    a7, lit_5031e8
    l32i.n  a11, a5, 16
    l32i    a8, a7, 0x1b0
    movi    a12, 0x250
    callx8  a8
    l32i.n  a6, a5, 16
    movi.n  a11, 4
    s32i    a3, a6, 68
    addi    a9, a6, 80
    l32i    a13, a6, 76
    l32i    a10, a6, 64
    addi    a13, a13, -24
    or      a10, a10, a11
    s32i    a10, a6, 64
    bgeu    a13, a9, .Lb_5221b6
    memw
    L32R    a14, lit_503374
    L32R    a14, lit_503ac0
    L32R    a14, lit_503ac4
    l32i.n  a14, a14, 0
    memw
.Lb_5221b6:
    movi.n  a12, 6
    movi.n  a9, 0
    movi.n  a14, 72
    s8i     a13, a6, 76
    mov.n   a11, a3
    l16ui   a15, a6, 74
    srli    a3, a13, 8
    s8i     a3, a6, 77
    addi    a15, a15, 24
    s8i     a15, a6, 74
    srli    a3, a3, 8
    s8i     a3, a6, 78
    srli    a15, a15, 8
    srli    a3, a3, 8
    s8i     a3, a6, 79
    l32i    a3, a6, 76
    s8i     a15, a6, 75
    addi.n  a10, a3, 4
    s8i     a14, a3, 0
    s8i     a9, a3, 1
    l32i    a8, a7, 192
    s16i    a9, a3, 2
    callx8  a8
    addi.n  a10, a3, 10
    movi.n  a12, 6
    movi    a11, 0x1d4
    l32i    a8, a7, 192
    add.n   a11, a2, a11
    callx8  a8
    addi    a10, a3, 16
    movi    a12, 148
    l32i.n  a11, a1, 0
    l32i    a8, a7, 192
    add.n   a11, a11, a12
    movi.n  a12, 6
    callx8  a8
    mov.n   a10, a2
    mov.n   a11, a5
    movi.n  a13, 0
    s8i     a13, a6, 57
    call8   txrx_send_frame
    movi.n  a2, 0
    beqz.n  a4, .Lb_522229
    s32i.n  a5, a4, 0
.Lb_522229:
    retw.n
    .size txrx_send_null_ibss, . - txrx_send_null_ibss

# ---- txrx_beacon_queue_create  (code 0x92222c, data view 0x52222c, 113 bytes)  found by: call
#      module TXRX; name confidence medium; queue of type 2, AIFS 2, CWmin 31, CWmax 1023
    .section .text.o52222c, "ax", @progbits
    .balign 4
    .global txrx_beacon_queue_create
    .type txrx_beacon_queue_create, @function
txrx_beacon_queue_create:
    entry   a1, 96
    mov.n   a10, a1
    L32R    a8, lit_5031e8
    movi.n  a11, 0
    l32i    a8, a8, 188
    movi.n  a12, 56
    callx8  a8
    movi.n  a3, 1
    L32R    a4, lit_50328c
    movi.n  a9, 31
    movi    a10, 0x3ff
    s32i.n  a10, a1, 28
    s32i.n  a9, a1, 24
    movi.n  a10, 2
    l32i.n  a8, a4, 0
    s32i.n  a10, a1, 20
    l32i    a8, a8, 0x160
    s32i.n  a3, a1, 8
    callx8  a8
    mov.n   a2, a10
    bnei    a10, -1, .Lb_522270
    L32R    a13, lit_503628
    L32R    a12, lit_50362c
    L32R    a11, lit_503ac8
    memw
    l32i.n  a11, a11, 0
    memw
.Lb_522270:
    mov.n   a10, a2
    l32i.n  a8, a4, 0
    mov.n   a11, a1
    l32i    a8, a8, 0x158
    movi.n  a12, 1
    callx8  a8
    L32R    a10, lit_503900
    ssl     a2
    l32i.n  a10, a10, 0
    addx2   a12, a2, a2
    addx8   a12, a12, a10
    s32i    a2, a12, 248
    l32i    a9, a10, 244
    sll     a11, a3
    or      a9, a9, a11
    s32i    a9, a10, 244
    retw.n
    .size txrx_beacon_queue_create, . - txrx_beacon_queue_create

# ---- txrx_ibss_beacon_setup  (code 0x9222a0, data view 0x5222a0, 479 bytes)  found by: call
#      module TXRX; name confidence medium; frame type 3, one try, options 0x23, hal+0x30
    .section .text.o5222a0, "ax", @progbits
    .balign 4
    .global txrx_ibss_beacon_setup
    .type txrx_ibss_beacon_setup, @function
txrx_ibss_beacon_setup:
    entry   a1, 112
    l32i.n  a7, a4, 16
    s32i    a5, a1, 68
    s32i.n  a6, a1, 56
    s32i.n  a3, a1, 60
    L32R    a3, lit_503900
    movi.n  a6, 0
    l32i.n  a12, a3, 0
    movi    a5, 0x650
    add.n   a12, a12, a5
    l32i    a8, a12, 124
    s32i.n  a6, a1, 48
    bnez.n  a8, .Lb_5222d2
    mov.n   a10, a2
    movi.n  a11, 15
    call8   txrx_flush_txqs
    mov.n   a10, a2
    call8   txrx_beacon_queue_create
    l32i.n  a12, a3, 0
    add.n   a12, a12, a5
    s32i    a10, a12, 124
.Lb_5222d2:
    s8i     a6, a12, 132
    l32i.n  a13, a3, 0
    add.n   a12, a13, a5
    l32i    a14, a12, 124
    movi.n  a10, 1
    bnei    a14, -1, .Lb_5222ed
    L32R    a15, lit_503320
    memw
    l32i    a15, a15, 100
    memw
.Lb_5222ed:
    l32i    a8, a7, 64
    or      a8, a8, a10
    s32i    a8, a7, 64
    l32i    a10, a12, 128
    s32i    a6, a7, 68
    beqz.n  a10, .Lb_52231a
    l32i    a8, a13, 184
    s32i.n  a6, a10, 20
    s32i.n  a10, a8, 0
    l32i    a14, a12, 128
    l8ui    a15, a13, 188
    addi    a14, a14, 20
    addi.n  a15, a15, 1
    s8i     a15, a13, 188
    l32i.n  a12, a3, 0
    s32i    a14, a13, 184
    add.n   a12, a12, a5
.Lb_52231a:
    s32i    a4, a12, 128
    mov.n   a10, a2
    call8   pm_adhoc_ps_enabled
    beqz    a10, .Lb_52246a
    srli    a10, a6, 8
    s8i     a6, a7, 0
    s8i     a10, a7, 1
    srli    a10, a10, 8
    s32i    a10, a1, 64
    s8i     a10, a7, 2
.Lb_522337:
    addi    a10, a1, 54
    movi.n  a11, 0
    addi    a12, a1, 53
    l32i    a13, a1, 64
    l32i    a14, a7, 76
    s8i     a14, a7, 4
    srli    a15, a14, 8
    srli    a13, a13, 8
    addi    a14, a1, 52
    s8i     a15, a7, 5
    s8i     a13, a7, 3
    srli    a6, a15, 8
    movi.n  a13, 0
    s8i     a6, a7, 6
    srli    a8, a6, 8
    addi    a15, a1, 48
    s8i     a8, a7, 7
    l32i.n  a6, a1, 60
    s32i.n  a12, a1, 0
    s32i.n  a11, a1, 4
    s32i.n  a10, a1, 8
    mov.n   a11, a4
    mov.n   a10, a2
    movi.n  a12, 0
    call8   rc_select_rate
    l32i.n  a4, a1, 48
    bnez.n  a4, .Lb_52238f
    memw
    L32R    a9, lit_50331c
    L32R    a9, lit_50337c
    L32R    a9, lit_503380
    l32i    a9, a9, 68
    memw
.Lb_52238f:
    beqz.n  a6, .Lb_5223cf
    l32i    a12, a2, 0x190
    movi    a13, 0x194
    slli    a12, a12, 4
    add.n   a12, a2, a12
    add     a12, a12, a13
    l8ui    a9, a12, 0
    movi    a10, 0
    beqz.n  a9, .Lb_5223cf
    l8ui    a13, a6, 41
    extui   a13, a13, 0, 7
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopnez a9, .Lb_5223cf
    .end transform
    add.n   a14, a10, a12
    l8ui    a14, a14, 1
    extui   a14, a14, 0, 7
    bne     a13, a14, .Lb_5223ca
    subx8   a15, a10, a10
    addx8   a15, a15, a4
    l8ui    a15, a15, 62
    s8i     a15, a1, 52
    j       .Lb_5223cf
.Lb_5223ca:
    addi.n  a10, a10, 1
    extui   a10, a10, 0, 8
.Lb_5223cf:
    l32i.n  a6, a1, 56
    addmi   a8, a2, 0x1300
    movi.n  a11, 35
    movi.n  a10, -1
    movi.n  a14, 0
    l8ui    a15, a1, 52
    l16ui   a12, a7, 74
    movi.n  a9, 1
    s32i.n  a9, a1, 0
    s32i.n  a14, a1, 8
    s32i.n  a10, a1, 4
    s32i.n  a11, a1, 12
    mov.n   a10, a7
    addi.n  a11, a12, 4
    extui   a11, a11, 0, 16
    l8ui    a8, a8, 64
    s32i.n  a8, a1, 16
    s32i.n  a14, a1, 28
    s32i.n  a4, a1, 24
    s32i.n  a14, a1, 20
    L32R    a4, lit_50328c
    l16ui   a13, a1, 54
    s32i.n  a14, a1, 36
    s32i.n  a13, a1, 32
    l32i.n  a8, a4, 0
    movi.n  a13, 3
    l32i    a8, a8, 0x174
    movi.n  a14, 50
    callx8  a8
    L32R    a8, lit_5031e8
    l32i    a10, a7, 76
    l32i.n  a8, a8, 48
    l16ui   a11, a7, 74
    callx8  a8
    L32R    a8, lit_5031e8
    mov.n   a10, a7
    l32i.n  a8, a8, 48
    movi.n  a11, 56
    callx8  a8
    mov.n   a10, a2
    call8   pm_adhoc_get_atim_window
    mov.n   a11, a6
    L32R    a13, lit_503acc
    movi    a14, 0x200
    mov.n   a12, a10
    l32i.n  a8, a4, 0
    l32i    a10, a1, 68
    l32i.n  a8, a8, 48
    slli    a12, a12, 10
    callx8  a8
    mov.n   a11, a7
    l32i.n  a10, a3, 0
    l32i.n  a8, a4, 0
    add.n   a10, a10, a5
    l32i    a8, a8, 0x16c
    l32i    a10, a10, 124
    callx8  a8
    l32i.n  a10, a3, 0
    l32i.n  a8, a4, 0
    add.n   a10, a10, a5
    l32i    a8, a8, 0x170
    l32i    a10, a10, 124
    callx8  a8
    retw.n
.Lb_52246a:
    srli    a11, a7, 8
    s8i     a7, a7, 0
    s8i     a11, a7, 1
    srli    a11, a11, 8
    s32i    a11, a1, 64
    s8i     a11, a7, 2
    j       .Lb_522337
    .size txrx_ibss_beacon_setup, . - txrx_ibss_beacon_setup

# ---- txrx_ibss_beacon_teardown  (code 0x922480, data view 0x522480, 105 bytes)  found by: call
#      module TXRX; name confidence medium; releases the beacon queue and buffer
    .section .text.o522480, "ax", @progbits
    .balign 4
    .global txrx_ibss_beacon_teardown
    .type txrx_ibss_beacon_teardown, @function
txrx_ibss_beacon_teardown:
    entry   a1, 32
    L32R    a4, lit_503900
    l32i.n  a3, a4, 0
    movi    a5, 0x650
    add.n   a3, a3, a5
    l32i    a8, a3, 124
    l32i    a3, a3, 128
    beqz    a8, .Lb_5224e7
    beqz    a3, .Lb_5224e7
    mov.n   a10, a2
    movi.n  a11, 15
    call8   txrx_flush_txqs
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i.n  a8, a8, 52
    callx8  a8
    l32i.n  a13, a4, 0
    mov.n   a10, a2
    add.n   a11, a13, a5
    l32i    a11, a11, 124
    movi    a12, 248
    addx2   a11, a11, a11
    addx8   a11, a11, a13
    add.n   a11, a11, a12
    call8   txrx_hw_txq_release
    l32i.n  a15, a4, 0
    movi.n  a12, 0
    l32i    a9, a15, 184
    s32i.n  a12, a3, 20
    s32i.n  a3, a9, 0
    l8ui    a8, a15, 188
    addi    a14, a3, 20
    addi.n  a8, a8, 1
    s8i     a8, a15, 188
    l32i.n  a13, a4, 0
    s32i    a14, a15, 184
    add.n   a13, a13, a5
    s32i    a12, a13, 128
    s32i    a12, a13, 124
    s8i     a12, a13, 132
.Lb_5224e7:
    retw.n
    .size txrx_ibss_beacon_teardown, . - txrx_ibss_beacon_teardown

# ---- txrx_pslist_discard  (code 0x9224ec, data view 0x5224ec, 55 bytes)  found by: call
#      module TXRX; name confidence medium; releases every frame of one IBSS power-save list with status -1
    .section .text.o5224ec, "ax", @progbits
    .balign 4
    .global txrx_pslist_discard
    .type txrx_pslist_discard, @function
txrx_pslist_discard:
    entry   a1, 32
    L32R    a9, lit_503900
    movi    a8, 0x170
    l32i.n  a9, a9, 0
    addx2   a4, a3, a3
    addx8   a4, a4, a9
    add.n   a3, a4, a8
    addi.n  a4, a3, 8
.Lb_522501:
    l32i.n  a11, a3, 8
    bnez.n  a11, .Lb_52250b
    movi.n  a10, 0
    s32i.n  a10, a3, 4
    retw.n
.Lb_52250b:
    l32i.n  a12, a11, 20
    s32i.n  a12, a3, 8
    bnez.n  a12, .Lb_522513
    s32i.n  a4, a3, 12
.Lb_522513:
    mov.n   a10, a2
    l32i.n  a13, a3, 16
    movi.n  a12, -1
    addi.n  a13, a13, -1
    s32i.n  a13, a3, 16
    call8   txrx_tx_buf_release
    j       .Lb_522501
    .size txrx_pslist_discard, . - txrx_pslist_discard

# ---- txrx_drain_all_but_beacon  (code 0x92259c, data view 0x52259c, 48 bytes)  found by: call
#      module TXRX; name confidence medium; symbol w_txrx_mgmtbuf_drainq
    .section .text.o52259c, "ax", @progbits
    .balign 4
    .global txrx_drain_all_but_beacon
    .type txrx_drain_all_but_beacon, @function
txrx_drain_all_but_beacon:
    entry   a1, 32
    movi.n  a3, 0
    L32R    a4, lit_503900
    movi    a5, 0x4d0
.Lb_5225a7:
    l32i.n  a12, a4, 0
    l32i    a8, a12, 244
    add.n   a9, a12, a5
    bbc     a8, a3, .Lb_5225c2
    l32i    a9, a9, 0x1fc
    beq     a9, a3, .Lb_5225c2
    mov.n   a10, a2
    addx4   a11, a3, a12
    l32i    a11, a11, 0x380
    call8   txrx_drainq
.Lb_5225c2:
    addi.n  a3, a3, 1
    extui   a3, a3, 0, 8
    bnei    a3, 5, .Lb_5225a7
    retw.n
    .size txrx_drain_all_but_beacon, . - txrx_drain_all_but_beacon

# ---- txrx_opt_frame_init  (code 0x9225cc, data view 0x5225cc, 37 bytes)  found by: call
#      module TXRX; name confidence low; registers completion client 4 (0x522724) and timer txrx+0x6f4
    .section .text.o5225cc, "ax", @progbits
    .balign 4
    .global txrx_opt_frame_init
    .type txrx_opt_frame_init, @function
txrx_opt_frame_init:
    entry   a1, 32
    L32R    a10, lit_503ad0
    movi.n  a11, 16
    call8   txrx_register_txcomplete_cb
    mov.n   a12, a2
    movi    a11, 0x6f4
    L32R    a10, lit_503900
    L32R    a8, lit_5031e8
    l32i.n  a10, a10, 0
    l32i    a8, a8, 0x140
    add.n   a10, a10, a11
    L32R    a11, lit_503ad4
    callx8  a8
    retw.n
    .size txrx_opt_frame_init, . - txrx_opt_frame_init

# ---- txrx_opt_frame_stop  (code 0x92266c, data view 0x52266c, 127 bytes)  found by: call
#      module TXRX; name confidence low; ends the optional-frame machine
    .section .text.o52266c, "ax", @progbits
    .balign 4
    .global txrx_opt_frame_stop
    .type txrx_opt_frame_stop, @function
txrx_opt_frame_stop:
    entry   a1, 32
    L32R    a7, lit_503900
    L32R    a6, lit_503648
    l32i.n  a5, a7, 0
    movi    a8, 0x6ec
    add.n   a5, a5, a8
    beqz.n  a3, .Lb_522685
    mov.n   a10, a3
    l32i.n  a11, a6, 0
    call8   txrx_host_buf_return
.Lb_522685:
    l8ui    a9, a5, 4
    beqz    a9, .Lb_5226e9
    movi.n  a10, 31
    l32i    a12, a2, 0x18c
    movi.n  a11, 15
    addi.n  a12, a12, -1
    moveqz  a11, a10, a12
    mov.n   a10, a2
    call8   txrx_flush_txqs
    l32i.n  a12, a5, 0
    movi.n  a13, 0
    s8i     a13, a5, 4
    s32i.n  a13, a5, 0
    bnez.n  a12, .Lb_5226b8
    L32R    a8, lit_503860
    L32R    a15, lit_503878
    L32R    a14, lit_503874
    memw
    l32i.n  a14, a14, 52
    memw
.Lb_5226b8:
    l32i.n  a9, a12, 16
    mov.n   a10, a3
    s32i    a13, a9, 68
    s32i    a13, a9, 64
    l32i.n  a11, a6, 0
    call8   txrx_host_buf_return
    movi    a12, 0x6b0
    l32i.n  a11, a7, 0
    mov.n   a10, a2
    add.n   a11, a11, a12
    movi.n  a12, 1
    call8   txrx_wmm_apply_params
    call8   cm_get_state_flags
    bbci    a10, 1, .Lb_5226e0
    movi.n  a10, 1
    call8   pm_set_all_beacon_policy
.Lb_5226e0:
    beqz.n  a4, .Lb_5226e9
    movi.n  a10, 1
    movi.n  a11, 10
    call8   pm_set_powermode
.Lb_5226e9:
    retw.n
    .size txrx_opt_frame_stop, . - txrx_opt_frame_stop

# ---- txrx_opt_frame_timer  (code 0x9226ec, data view 0x5226ec, 53 bytes)  found by: pointer in data
#      module TXRX; name confidence low; re-sends the frame at txrx+0x6ec
    .section .text.o5226ec, "ax", @progbits
    .balign 4
    .global txrx_opt_frame_timer
    .type txrx_opt_frame_timer, @function
txrx_opt_frame_timer:
    entry   a1, 32
    movi    a15, 0x180
    L32R    a12, lit_503900
    movi    a14, 0x6ec
    l32i.n  a12, a12, 0
    movi    a13, 0x4f0
    add.n   a14, a12, a14
    add.n   a12, a12, a13
    l32i    a13, a12, 0x1fc
    add.n   a12, a12, a15
    l8ui    a8, a12, 128
    l32i.n  a13, a13, 16
    bnei    a8, 2, .Lb_52271f
    mov.n   a10, a3
    movi.n  a15, 0
    movi.n  a8, 1
    s8i     a8, a12, 128
    s8i     a15, a13, 57
    l32i.n  a11, a14, 0
    call8   txrx_send_frame
.Lb_52271f:
    retw.n
    .size txrx_opt_frame_timer, . - txrx_opt_frame_timer

# ---- txrx_opt_frame_done  (code 0x922724, data view 0x522724, 61 bytes)  found by: pointer in data
#      module TXRX; name confidence low; completion client 4
    .section .text.o522724, "ax", @progbits
    .balign 4
    .global txrx_opt_frame_done
    .type txrx_opt_frame_done, @function
txrx_opt_frame_done:
    entry   a1, 32
    l32i.n  a2, a3, 16
    bnez.n  a4, .Lb_52275f
    l32i    a9, a2, 64
    bbci    a9, 8, .Lb_52273b
    movi.n  a10, 1
    movi.n  a11, 10
    call8   pm_set_powermode
    l32i    a9, a2, 64
.Lb_52273b:
    bbci    a9, 6, .Lb_52275f
    movi    a3, 0x6f4
    L32R    a2, lit_503900
    L32R    a4, lit_5031e8
    l32i.n  a10, a2, 0
    l32i    a8, a4, 0x138
    add.n   a10, a10, a3
    callx8  a8
    movi.n  a11, 0
    movi.n  a12, 0
    l32i.n  a10, a2, 0
    l32i    a8, a4, 0x134
    add.n   a10, a10, a3
    callx8  a8
.Lb_52275f:
    retw.n
    .size txrx_opt_frame_done, . - txrx_opt_frame_done

# ---- txrx_ac_admission_downgrade  (code 0x92324c, data view 0x52324c, 151 bytes)  found by: call
#      module TXRX; name confidence medium; lowers W+0x3c while the category needs admission and has no medium time
    .section .text.o52324c, "ax", @progbits
    .balign 4
    .global txrx_ac_admission_downgrade
    .type txrx_ac_admission_downgrade, @function
txrx_ac_admission_downgrade:
    entry   a1, 32
    movi    a9, 172
    L32R    a4, lit_503900
    l8ui    a11, a2, 4
    l32i.n  a8, a4, 0
    mul16u  a9, a11, a9
    add.n   a8, a8, a9
    l32i    a8, a8, 0x3ac
    movi    a3, 0x618
    beqz.n  a8, .Lb_523280
    L32R    a8, lit_5031e8
    l32i    a8, a8, 88
    callx8  a8
    l32i.n  a11, a4, 0
    l8ui    a9, a2, 4
    addx4   a9, a9, a11
    add.n   a9, a9, a3
    s32i    a10, a9, 0x320
    l8ui    a11, a2, 4
.Lb_523280:
    movi    a13, 0x720
    movi.n  a5, 0
    movi.n  a14, 1
    movi.n  a15, 2
    j       .Lb_523299
.Lb_52328c:
    beqz.n  a11, .Lb_523294
    beqi    a11, 2, .Lb_5232db
    beqi    a11, 3, .Lb_5232d3
.Lb_523294:
    s8i     a14, a2, 4
    movi.n  a11, 1
.Lb_523299:
    beqi    a11, 1, .Lb_5232d1
    l32i.n  a10, a4, 0
    addx2   a12, a11, a11
    addx2   a12, a12, a10
    add.n   a12, a12, a3
    l8ui    a12, a12, 128
    beqz.n  a12, .Lb_5232d1
    slli    a12, a11, 6
    add.n   a12, a10, a12
    add.n   a9, a12, a13
    l32i    a8, a9, 124
    beqz    a8, .Lb_52328c
    l8ui    a8, a9, 128
    bnez    a8, .Lb_52328c
    add.n   a8, a12, a3
    addx4   a9, a11, a10
    add.n   a9, a9, a3
    l32i    a9, a9, 0x298
    l32i    a8, a8, 0x1c0
    srli    a9, a9, 5
    bgeu    a9, a8, .Lb_52328c
.Lb_5232d1:
    retw.n
.Lb_5232d3:
    s8i     a15, a2, 4
    movi.n  a11, 2
    j       .Lb_523299
.Lb_5232db:
    s8i     a5, a2, 4
    movi.n  a11, 0
    j       .Lb_523299
    .size txrx_ac_admission_downgrade, . - txrx_ac_admission_downgrade

# ---- txrx_ac_set_contention  (code 0x9232e4, data view 0x5232e4, 194 bytes)  found by: call
#      module TXRX; name confidence medium; hal+0x154 / hal+0x158 with AIFS, CWmin, CWmax, TXOP from txrx+0x698+6*ac
    .section .text.o5232e4, "ax", @progbits
    .balign 4
    .global txrx_ac_set_contention
    .type txrx_ac_set_contention, @function
txrx_ac_set_contention:
    entry   a1, 96
    L32R    a6, lit_503900
    movi    a8, 0x698
    l32i.n  a9, a6, 0
    extui   a4, a3, 0, 8
    addx4   a5, a4, a9
    l32i    a5, a5, 0x380
    bnei    a4, 4, .Lb_523303
    movi    a3, 0x6aa
    add.n   a3, a9, a3
    j       .Lb_52330b
.Lb_523303:
    addx2   a3, a4, a4
    addx2   a3, a3, a9
    add.n   a3, a3, a8
.Lb_52330b:
    L32R    a7, lit_50328c
    l32i.n  a8, a7, 0
    l32i.n  a10, a5, 0
    l32i    a8, a8, 0x154
    mov.n   a11, a1
    callx8  a8
    l32i.n  a11, a6, 0
    l8ui    a9, a3, 1
    s32i.n  a9, a1, 20
    bnei    a4, 2, .Lb_52332b
    movi.n  a10, 3
    maxu    a10, a9, a10
    s32i.n  a10, a1, 20
.Lb_52332b:
    l8ui    a14, a3, 2
    movi.n  a12, 1
    ssl     a14
    sll     a13, a12
    addi.n  a13, a13, -1
    s32i.n  a13, a1, 24
    l8ui    a13, a3, 3
    addmi   a11, a11, 0x900
    ssl     a13
    sll     a12, a12
    addi.n  a12, a12, -1
    s32i.n  a12, a1, 28
    l8ui    a11, a11, 72
    movi.n  a13, 0
    addi.n  a11, a11, -1
    bnez    a11, .Lb_5233a3
    l16ui   a13, a3, 4
    slli    a13, a13, 5
.Lb_52335a:
    mov.n   a11, a1
    movi.n  a12, 1
    l32i.n  a8, a7, 0
    s32i.n  a13, a1, 44
    l32i    a8, a8, 0x158
    l32i.n  a10, a5, 0
    callx8  a8
    bnei    a4, 3, .Lb_5233a1
    l32i    a9, a2, 0x18c
    bnei    a9, 1, .Lb_5233a1
    l32i.n  a9, a6, 0
    l32i    a10, a9, 244
    bbci    a10, 4, .Lb_5233a1
    l32i    a5, a9, 0x390
    bnez.n  a5, .Lb_523391
    L32R    a13, lit_503390
    L32R    a12, lit_503394
    L32R    a11, lit_503398
    memw
    l32i.n  a11, a11, 52
    memw
.Lb_523391:
    l32i.n  a10, a5, 0
    l32i.n  a8, a7, 0
    mov.n   a11, a1
    l32i    a8, a8, 0x158
    movi.n  a12, 1
    callx8  a8
    retw.n
.Lb_5233a1:
    retw.n
.Lb_5233a3:
    j       .Lb_52335a
    .size txrx_ac_set_contention, . - txrx_ac_set_contention
