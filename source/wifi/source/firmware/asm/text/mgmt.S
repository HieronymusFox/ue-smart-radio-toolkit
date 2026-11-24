# mgmt.S - functions of module MGMT; one section per function (.text.o<stock address>), placed by athwlan.ld

# ---- mgmt_send_probe_req  (code 0x91a944, data view 0x51a944, 226 bytes)  found by: call
#      module MGMT; name confidence high; subtype 0x40 through 0x51aa28
    .section .text.o51a944, "ax", @progbits
    .balign 4
    .global mgmt_send_probe_req
    .type mgmt_send_probe_req, @function
mgmt_send_probe_req:
    entry   a1, 64
    extui   a12, a7, 0, 8
    mov.n   a10, a2
    movi.n  a13, 0
    s32i.n  a3, a1, 16
    s32i.n  a4, a1, 20
    movi.n  a11, 1
    l32i    a4, a2, 0x1e0
    or      a11, a6, a11
    extui   a11, a11, 0, 16
    call8   txrx_get_tx_buf
    mov.n   a7, a10
    bnez.n  a10, .Lb_51a975
    L32R    a13, lit_5035f0
    add.n   a13, a2, a13
    l32i    a12, a13, 0x1fc
    movi.n  a2, 2
    addi.n  a12, a12, 1
    s32i    a12, a13, 0x1fc
    retw.n
.Lb_51a975:
    L32R    a14, lit_5031e8
    l32i.n  a3, a10, 16
    movi    a15, 0x296
    add.n   a15, a4, a15
    s32i.n  a15, a1, 28
    l32i    a6, a3, 76
    l8ui    a15, a15, 128
    l32i    a14, a14, 0x2e4
    addi    a15, a15, 53
    s8i     a15, a3, 74
    srli    a15, a15, 8
    s8i     a15, a3, 75
    bnez.n  a5, .Lb_51a9a6
    mov.n   a10, a6
    movi.n  a11, 0
    movi.n  a12, 0
    callx8  a14
    mov.n   a5, a10
    j       .Lb_51a9b2
.Lb_51a9a6:
    addi.n  a11, a5, 1
    l8ui    a12, a5, 0
    mov.n   a10, a6
    callx8  a14
    mov.n   a5, a10
.Lb_51a9b2:
    mov.n   a10, a2
    mov.n   a11, a1
    movi.n  a12, 1
    call8   wlan_build_own_rateset
    L32R    a8, lit_5031e8
    mov.n   a10, a5
    l32i    a8, a8, 0x2dc
    mov.n   a11, a1
    callx8  a8
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x2e0
    mov.n   a11, a1
    callx8  a8
    l32i.n  a12, a1, 28
    mov.n   a5, a10
    l8ui    a12, a12, 128
    s32i.n  a10, a1, 24
    beqz.n  a12, .Lb_51a9f5
    L32R    a8, lit_5031e8
    movi    a11, 0x317
    l32i    a8, a8, 192
    add.n   a11, a4, a11
    callx8  a8
    l32i.n  a5, a1, 28
    l32i.n  a8, a1, 24
    l8ui    a5, a5, 128
    add.n   a5, a5, a8
.Lb_51a9f5:
    l16ui   a8, a3, 74
    sub     a15, a5, a6
    bge     a8, a15, .Lb_51aa0c
    L32R    a10, lit_50327c
    L32R    a9, lit_5035f4
    memw
    l32i.n  a9, a9, 0
    memw
.Lb_51aa0c:
    s8i     a15, a3, 74
    mov.n   a10, a2
    l32i.n  a12, a1, 16
    l32i.n  a13, a1, 20
    srli    a11, a15, 8
    movi.n  a14, 64
    s8i     a11, a3, 75
    mov.n   a11, a7
    call8   mgmt_probe_add_header_and_send
    movi.n  a2, 0
    retw.n
    .size mgmt_send_probe_req, . - mgmt_send_probe_req

# ---- mgmt_probe_add_header_and_send  (code 0x91aa28, data view 0x51aa28, 349 bytes)  found by: call
#      module MGMT; name confidence medium; 24-byte header, node lookup, 0x51b1f4
    .section .text.o51aa28, "ax", @progbits
    .balign 4
    .global mgmt_probe_add_header_and_send
    .type mgmt_probe_add_header_and_send, @function
mgmt_probe_add_header_and_send:
    entry   a1, 64
    mov.n   a13, a6
    s32i.n  a5, a1, 12
    s32i.n  a4, a1, 0
    s32i.n  a3, a1, 4
    l32i.n  a7, a3, 16
    movi.n  a10, 0
    s32i    a10, a7, 68
    l32i    a14, a7, 76
    addi    a8, a7, 80
    addi    a14, a14, -24
    bgeu    a14, a8, .Lb_51aa57
    L32R    a9, lit_5033e4
    L32R    a11, lit_50327c
    L32R    a8, lit_5035f8
    memw
    l32i.n  a8, a8, 20
    memw
.Lb_51aa57:
    movi.n  a12, 6
    L32R    a5, lit_5031e8
    movi.n  a15, 0
    s8i     a14, a7, 76
    L32R    a10, lit_5035fc
    l16ui   a8, a7, 74
    l32i.n  a6, a1, 0
    srli    a9, a14, 8
    s8i     a9, a7, 77
    mov.n   a11, a6
    addi    a8, a8, 24
    srli    a9, a9, 8
    s8i     a9, a7, 78
    s8i     a8, a7, 74
    add.n   a14, a2, a10
    srli    a8, a8, 8
    srli    a9, a9, 8
    s8i     a9, a7, 79
    l32i    a4, a7, 76
    s8i     a8, a7, 75
    s8i     a13, a4, 0
    s8i     a15, a4, 1
    s16i    a15, a4, 2
    l16ui   a13, a14, 0x11e
    addi.n  a10, a4, 4
    slli    a13, a13, 4
    s16i    a13, a4, 22
    l16ui   a9, a14, 0x11e
    l32i    a8, a5, 192
    addi.n  a9, a9, 1
    s16i    a9, a14, 0x11e
    callx8  a8
    addi.n  a10, a4, 10
    movi.n  a12, 6
    movi    a11, 0x1d4
    l32i    a8, a5, 192
    add.n   a11, a2, a11
    callx8  a8
    addi    a10, a4, 16
    l32i.n  a11, a1, 12
    l32i    a8, a5, 192
    movi.n  a12, 6
    callx8  a8
    l32i.n  a4, a1, 4
    mov.n   a11, a6
    mov.n   a10, a2
    movi.n  a12, 0
    call8   wlan_node_find
    mov.n   a11, a10
    addmi   a6, a2, 0x1000
    l32i    a6, a6, 92
    s32i.n  a10, a1, 24
    beqz    a6, .Lb_51ab79
    mov.n   a4, a6
    l32i    a8, a5, 196
    movi.n  a11, 0
    l16ui   a10, a7, 74
    l32i.n  a12, a6, 16
    s32i.n  a12, a1, 20
    s32i.n  a10, a1, 16
    s32i    a11, a12, 68
    add.n   a10, a10, a12
    l32i    a11, a12, 76
    addi    a10, a10, 80
    l16ui   a12, a12, 74
    s32i.n  a12, a1, 8
    callx8  a8
    l32i.n  a9, a1, 20
    addi    a10, a9, 80
    s8i     a10, a9, 76
    srli    a11, a10, 8
    s8i     a11, a9, 77
    srli    a12, a11, 8
    s8i     a12, a9, 78
    srli    a13, a12, 8
    s8i     a13, a9, 79
    l32i.n  a12, a1, 16
    l32i    a8, a5, 192
    l32i    a11, a7, 76
    callx8  a8
    movi.n  a13, 16
    l32i.n  a11, a1, 8
    l32i.n  a9, a3, 16
    l32i.n  a10, a1, 16
    l16ui   a9, a9, 64
    add.n   a10, a10, a11
    l32i.n  a11, a1, 20
    srli    a12, a10, 8
    s8i     a10, a11, 74
    s8i     a12, a11, 75
    l32i.n  a12, a6, 16
    bbci    a9, 6, .Lb_51ab52
    s32i    a9, a12, 64
    s8i     a13, a12, 63
    j       .Lb_51ab6e
.Lb_51ab52:
    movi.n  a10, 2
    movi.n  a11, 10
    movi    a15, 0x100
    l8ui    a8, a12, 63
    l32i    a14, a12, 64
    or      a8, a8, a13
    s8i     a8, a12, 63
    or      a13, a14, a15
    s32i    a13, a12, 64
    call8   pm_set_powermode
.Lb_51ab6e:
    mov.n   a11, a3
    mov.n   a10, a2
    movi.n  a12, 0
    call8   txrx_tx_buf_release
    l32i.n  a11, a1, 24
.Lb_51ab79:
    or      a10, a2, a2
    or      a12, a4, a4
    call8   mgmt_tx_finish
    retw
    .size mgmt_probe_add_header_and_send, . - mgmt_probe_add_header_and_send

# ---- ieee80211_send_mgmt  (code 0x91ab88, data view 0x51ab88, 1440 bytes)  found by: call
#      module MGMT; name confidence high; existing name; subtypes 0xb0, 0x00, 0x20, 0xa0, 0xc0, 0xd0
    .section .text.o51ab88, "ax", @progbits
    .balign 4
    .global ieee80211_send_mgmt
    .type ieee80211_send_mgmt, @function
ieee80211_send_mgmt:
    entry   a1, 176
    addmi   a6, a2, 0x100
    s32i    a3, a1, 116
    movi.n  a10, 0
    movi.n  a8, 0
    movi.n  a11, 0
    s32i    a5, a1, 112
    l32i    a12, a2, 0x1e0
    mov.n   a13, a3
    addmi   a7, a2, 0x1000
    l32i.n  a7, a7, 4
    s32i    a13, a1, 88
    s32i    a12, a1, 84
    movi.n  a5, 0
    s32i    a11, a1, 100
    s32i    a8, a1, 80
    l32i    a9, a1, 112
    s32i    a10, a1, 120
    movi.n  a3, 0
    mov.n   a10, a2
    l32i.n  a9, a9, 0
    s32i    a9, a1, 104
    call8   rc_get_table
    mov.n   a10, a2
    s32i    a3, a1, 76
    call8   rc_get_table
    l16ui   a9, a10, 56
    L32R    a3, lit_5031e8
    movi    a8, 176
    sub     a8, a4, a8
    beqz    a8, .Lb_51ac50
    s32i.n  a9, a1, 56
    movi.n  a13, 3
    beqz    a4, .Lb_51ad41
    addi    a9, a4, -32
    beqz    a9, .Lb_51ad41
    movi    a10, 160
    sub     a10, a4, a10
    beqz    a10, .Lb_51b04b
    movi    a11, 192
    sub     a11, a4, a11
    beqz    a11, .Lb_51b04b
    s32i    a13, a1, 124
    movi    a12, 208
    bne     a4, a12, .Lb_51ac48
    mov.n   a10, a2
    movi.n  a11, 1
    movi.n  a12, 0
    movi.n  a13, 0
    call8   txrx_get_tx_buf
    mov.n   a5, a10
    bnez.n  a10, .Lb_51ac1a
.Lb_51ac12:
    movi.n  a13, 2
    s32i    a13, a1, 76
    j       .Lb_51ad3a
.Lb_51ac1a:
    l32i    a13, a1, 104
    movi    a7, 100
    movi.n  a15, 0
    l32i.n  a6, a10, 16
    s32i    a6, a1, 108
    s8i     a15, a6, 75
    s8i     a7, a6, 74
    extui   a11, a13, 0, 8
    L32R    a7, lit_503374
    addi    a14, a11, -17
    l32i    a6, a6, 76
    beqz    a14, .Lb_51b0cb
    beqz    a11, .Lb_51b080
    l32i    a8, a3, 0x104
    L32R    a10, lit_503600
    callx8  a8
.Lb_51ac48:
    movi.n  a9, 14
    s32i    a9, a1, 76
    j       .Lb_51acf1
.Lb_51ac50:
    l32i    a10, a1, 112
    movi    a11, 0x5dc
    s32i    a11, a1, 120
    l32i.n  a10, a10, 0
    movi.n  a11, 6
    s32i.n  a11, a1, 60
    srai    a7, a10, 16
    extui   a10, a10, 0, 16
    s32i    a10, a1, 104
    bnei    a10, 3, .Lb_51ac90
    l32i    a12, a1, 112
    l32i.n  a12, a12, 4
    bnez.n  a12, .Lb_51ac80
    L32R    a14, lit_503604
    L32R    a13, lit_503608
    memw
    l32i.n  a13, a13, 0
    memw
.Lb_51ac80:
    L32R    a15, lit_50360c
    movi.n  a8, 16
    movi    a9, 136
    s32i.n  a9, a1, 60
    s32i    a8, a1, 80
    s32i    a15, a1, 120
.Lb_51ac90:
    mov.n   a10, a2
    movi.n  a13, 0
    l32i    a11, a1, 80
    movi.n  a12, 1
    or      a11, a11, a12
    extui   a11, a11, 0, 8
    movi.n  a12, 0
    call8   txrx_get_tx_buf
    mov.n   a5, a10
    s32i    a6, a1, 72
    beqz    a10, .Lb_51ac12
    l32i    a13, a1, 104
    l32i.n  a6, a10, 16
    l32i    a14, a1, 72
    l32i.n  a15, a1, 60
    l32i    a14, a14, 224
    srli    a8, a15, 8
    s8i     a15, a6, 74
    s8i     a8, a6, 75
    l32i    a6, a6, 76
    l8ui    a14, a14, 56
    s16i    a14, a6, 0
    s16i    a13, a6, 2
    s16i    a7, a6, 4
    bnez.n  a7, .Lb_51aceb
    l32i    a11, a1, 112
    l32i.n  a11, a11, 4
    beqz.n  a11, .Lb_51aceb
    addi.n  a10, a6, 8
    movi    a12, 128
    L32R    a9, lit_503610
    l32i    a8, a3, 192
    s16i    a9, a6, 6
    callx8  a8
.Lb_51aceb:
    L32R    a10, lit_503614
    s32i    a10, a1, 100
.Lb_51acf1:
    bnez.n  a5, .Lb_51ad04
    mov.n   a12, a4
    L32R    a10, lit_503618
    l32i    a8, a3, 0x104
    L32R    a11, lit_50361c
    callx8  a8
    j       .Lb_51ad3a
.Lb_51ad04:
    l32i    a9, a1, 120
    beqz.n  a9, .Lb_51ad2b
    l32i    a11, a1, 100
    mov.n   a12, a2
    l32i    a6, a1, 116
    movi    a8, 164
    add.n   a6, a6, a8
    l32i    a8, a3, 0x140
    mov.n   a10, a6
    callx8  a8
    mov.n   a10, a6
    l32i    a11, a1, 120
    l32i    a8, a3, 0x134
    movi.n  a12, 0
    callx8  a8
.Lb_51ad2b:
    mov.n   a10, a2
    l32i    a11, a1, 88
    mov.n   a12, a5
    mov.n   a13, a4
    call8   mgmt_add_header_and_send
    s32i    a10, a1, 76
.Lb_51ad3a:
    l32i    a9, a1, 76
    mov.n   a2, a9
    retw.n
.Lb_51ad41:
    movi    a10, 0x134
    l32i    a9, a6, 224
    l32i    a5, a1, 84
    movi    a8, 0x2e5
    add.n   a5, a5, a8
    s32i    a5, a1, 64
    l16ui   a8, a9, 82
    l8ui    a5, a5, 128
    add.n   a9, a9, a10
    s32i.n  a9, a1, 52
    add.n   a5, a5, a8
    l8ui    a9, a7, 37
    movi    a8, 0x144
    add.n   a5, a5, a8
    beqz.n  a9, .Lb_51ad79
    addi    a10, a4, -32
    movi.n  a9, 1
    movi.n  a11, 0
    moveqz  a11, a9, a10
    mov.n   a10, a2
    call8   ccx_assoc_ie_len
    add.n   a5, a10, a5
.Lb_51ad79:
    movi.n  a9, 0
    movi    a13, 241
    movi    a11, 2
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a11, .Lb_51ad95
    .end transform
    l32i.n  a12, a1, 52
    mul16u  a14, a9, a13
    addi.n  a9, a9, 1
    add.n   a12, a12, a14
    l8ui    a12, a12, 0
    extui   a9, a9, 0, 8
    add.n   a5, a12, a5
.Lb_51ad95:
    mov.n   a10, a2
    movi.n  a12, 0
    movi.n  a13, 0
    addi    a15, a5, 46
    movi.n  a8, 0
    l32i.n  a14, a7, 8
    movi.n  a9, 1
    l16ui   a14, a14, 4
    mov.n   a11, a9
    extui   a14, a14, 0, 2
    moveqz  a8, a9, a14
    s32i    a8, a1, 68
    movnez  a5, a15, a8
    s32i.n  a5, a1, 60
    call8   txrx_get_tx_buf
    mov.n   a5, a10
    beqz    a10, .Lb_51ac12
    l32i    a15, a6, 0x120
    l32i    a10, a6, 140
    movi.n  a8, 1
    movi.n  a9, 2
    l32i.n  a13, a1, 60
    l32i.n  a11, a5, 16
    s32i    a11, a1, 108
    srli    a12, a13, 8
    movnez  a9, a8, a10
    s8i     a13, a11, 74
    s8i     a12, a11, 75
    l32i    a13, a6, 144
    l32i    a11, a11, 76
    s32i    a11, a1, 92
    beqi    a15, 1, .Lb_51aded
    movi.n  a14, 16
    or      a9, a9, a14
.Lb_51aded:
    addi.n  a8, a13, -1
    beqi    a13, 1, .Lb_51adf5
    bnei    a13, 3, .Lb_51ae01
.Lb_51adf5:
    l16ui   a15, a7, 26
    movi    a14, 0x400
    bbci    a15, 10, .Lb_51ae01
    or      a9, a9, a14
.Lb_51ae01:
    L32R    a14, lit_503620
    beqz    a8, .Lb_51b026
    addi    a10, a13, -3
    beqz    a10, .Lb_51b026
    addi    a11, a13, -2
    beqz    a11, .Lb_51b026
    add.n   a12, a2, a14
    s32i    a12, a1, 96
.Lb_51ae18:
    l32i    a13, a6, 224
    l32i    a14, a1, 92
    l32i    a8, a1, 68
    movi    a15, 0x100
    or      a15, a9, a15
    movnez  a9, a15, a8
    s16i    a9, a14, 0
    l16ui   a9, a13, 42
    beqz.n  a9, .Lb_51ae38
    s32i    a6, a1, 72
    j       .Lb_51ae48
.Lb_51ae38:
    l16ui   a10, a13, 40
    l16ui   a11, a7, 32
    addi.n  a10, a10, -1
    call8   lib_divsi3
    addi.n  a9, a10, 1
    s32i    a6, a1, 72
.Lb_51ae48:
    l32i    a8, a1, 96
    l32i    a6, a1, 92
    s16i    a9, a8, 136
    s16i    a9, a6, 2
    addi.n  a6, a6, 4
    bnei    a4, 32, .Lb_51ae6e
    mov.n   a10, a6
    l32i    a11, a1, 72
    movi.n  a12, 6
    l32i    a11, a11, 224
    l32i    a8, a3, 192
    addi    a11, a11, 76
    callx8  a8
    addi.n  a6, a6, 6
.Lb_51ae6e:
    mov.n   a10, a6
    l32i    a8, a3, 0x2e4
    l32i    a12, a1, 72
    movi    a11, 0x1f1
    add.n   a11, a2, a11
    l8ui    a12, a12, 240
    callx8  a8
    l32i    a6, a1, 116
    l32i    a8, a3, 0x2dc
    addi.n  a6, a6, 12
    mov.n   a11, a6
    callx8  a8
    l32i    a8, a3, 0x2e0
    mov.n   a11, a6
    callx8  a8
    l32i    a9, a1, 68
    mov.n   a6, a10
    beqz.n  a9, .Lb_51aec3
    l16ui   a10, a7, 34
    call8   dc_get_tx_power_limit
    mov.n   a11, a10
    l32i    a8, a3, 0x2d4
    mov.n   a10, a6
    extui   a11, a11, 0, 8
    callx8  a8
    mov.n   a6, a10
    mov.n   a10, a1
    call8   dc_copy_supported_channels_ie
    mov.n   a10, a6
    l32i    a8, a3, 0x2d8
    mov.n   a11, a1
    callx8  a8
    mov.n   a6, a10
.Lb_51aec3:
    l32i    a13, a1, 72
    l32i    a13, a13, 224
    l16ui   a12, a13, 82
    beqz.n  a12, .Lb_51aee4
    addi    a11, a13, 84
    l32i    a8, a3, 192
    mov.n   a10, a6
    callx8  a8
    l32i    a9, a1, 72
    l32i    a9, a9, 224
    l16ui   a9, a9, 82
    add.n   a6, a9, a6
.Lb_51aee4:
    call8   txrx_uapsd_ac_flags_get
    mov.n   a9, a10
    movi.n  a11, 0
    s8i     a11, a10, 0
    l32i    a10, a1, 96
    l8ui    a10, a10, 127
    beqz    a10, .Lb_51af5d
    l32i    a12, a7, 132
    beqz    a12, .Lb_51af5d
    l32i    a13, a7, 136
    s32i.n  a9, a1, 48
    beqz.n  a13, .Lb_51af0e
    mov.n   a10, a2
    call8   txrx_uapsd_state_get
    mov.n   a11, a10
    j       .Lb_51af10
.Lb_51af0e:
    movi.n  a11, 0
.Lb_51af10:
    mov.n   a10, a6
    l32i.n  a12, a1, 48
    call8   ieee80211_add_wmm_info_ie
    mov.n   a6, a10
    call8   btcoex_scan_gate
    beqi    a10, 2, .Lb_51af5d
    movi.n  a9, 0
.Lb_51af21:
    addx2   a14, a9, a9
    addx2   a14, a14, a7
    l8ui    a14, a14, 58
    s32i.n  a9, a1, 44
    beqz.n  a14, .Lb_51af55
    mov.n   a10, a2
    mov.n   a11, a9
    call8   txrx_tspec_get
    l32i.n  a12, a1, 56
    mov.n   a11, a10
    s32i    a10, a1, 132
    l32i    a8, a3, 0x2e8
    mov.n   a10, a6
    callx8  a8
    l32i    a13, a1, 132
    l32i.n  a9, a1, 44
    l32i.n  a11, a13, 0
    mov.n   a6, a10
    beqz.n  a11, .Lb_51af55
    movi    a12, 153
    s8i     a12, a13, 4
.Lb_51af55:
    addi.n  a9, a9, 1
    extui   a9, a9, 0, 8
    bnei    a9, 4, .Lb_51af21
.Lb_51af5d:
    l8ui    a10, a7, 37
    beqz.n  a10, .Lb_51af88
    mov.n   a13, a6
    mov.n   a10, a2
    addi    a8, a4, -32
    movi.n  a12, 1
    movi.n  a15, 0
    l32i    a14, a1, 72
    movi    a11, 0x1d4
    add.n   a11, a2, a11
    l32i    a14, a14, 224
    moveqz  a15, a12, a8
    addi    a14, a14, 84
    movi    a12, 148
    add.n   a12, a7, a12
    call8   ccx_write_assoc_ies
    mov.n   a6, a10
.Lb_51af88:
    l32i    a12, a1, 64
    l8ui    a12, a12, 128
    beqz.n  a12, .Lb_51afa8
    mov.n   a10, a6
    movi    a13, 0x366
    l32i    a11, a1, 84
    l32i    a8, a3, 192
    add.n   a11, a11, a13
    callx8  a8
    l32i    a14, a1, 64
    l8ui    a14, a14, 128
    add.n   a6, a14, a6
.Lb_51afa8:
    l32i.n  a9, a1, 52
    movi.n  a13, 0
    movi    a14, 241
.Lb_51afaf:
    s32i.n  a9, a1, 52
    l8ui    a12, a9, 0
    s32i    a13, a1, 136
    beqz.n  a12, .Lb_51afd7
    mov.n   a10, a6
    l32i.n  a11, a1, 52
    l32i    a8, a3, 192
    addi.n  a11, a11, 1
    callx8  a8
    l32i    a13, a1, 136
    movi    a14, 241
    l32i.n  a9, a1, 52
    movi.n  a15, 0
    l8ui    a12, a9, 0
    s8i     a15, a9, 0
    add.n   a6, a12, a6
.Lb_51afd7:
    add.n   a9, a9, a14
    addi.n  a13, a13, 1
    extui   a13, a13, 0, 8
    bnei    a13, 2, .Lb_51afaf
    l32i    a14, a1, 108
    l32i    a12, a1, 92
    l16ui   a14, a14, 74
    sub     a12, a6, a12
    bge     a14, a12, .Lb_51b001
    L32R    a9, lit_503360
    L32R    a8, lit_503364
    L32R    a15, lit_503624
    memw
    l32i.n  a15, a15, 0
    memw
.Lb_51b001:
    mov.n   a13, a4
    l32i    a10, a1, 108
    srli    a11, a12, 8
    s8i     a11, a10, 75
    s8i     a12, a10, 74
    l32i    a11, a1, 92
    mov.n   a10, a7
    call8   cm_save_assoc_req_info
    movi    a12, 0x5dc
    L32R    a13, lit_503614
    s32i    a13, a1, 100
    s32i    a12, a1, 120
    j       .Lb_51acf1
.Lb_51b026:
    l32i    a15, a1, 116
    beqz    a15, .Lb_51b078
    beqz    a7, .Lb_51b078
    l16ui   a8, a7, 26
    add.n   a10, a2, a14
    s32i    a10, a1, 96
    movi.n  a14, 32
    extui   a8, a8, 5, 1
    beqz    a8, .Lb_51ae18
    l8ui    a12, a10, 126
    or      a11, a9, a14
    moveqz  a9, a11, a12
    j       .Lb_51ae18
.Lb_51b04b:
    mov.n   a10, a2
    movi.n  a11, 1
    movi.n  a12, 0
    movi.n  a13, 0
    call8   txrx_get_tx_buf
    mov.n   a5, a10
    beqz    a10, .Lb_51ac12
    l32i    a14, a1, 104
    movi.n  a8, 2
    l32i.n  a9, a10, 16
    movi.n  a13, 0
    s32i    a13, a1, 88
    movi.n  a10, 0
    s8i     a8, a9, 74
    l32i    a15, a9, 76
    s8i     a10, a9, 75
    s16i    a14, a15, 0
    j       .Lb_51acf1
.Lb_51b078:
    add.n   a11, a2, a14
    s32i    a11, a1, 96
    j       .Lb_51ae18
.Lb_51b080:
    addi.n  a10, a6, 3
    l32i    a11, a1, 112
    s8i     a13, a6, 0
    srai    a12, a13, 8
    srai    a14, a13, 16
    s8i     a14, a6, 2
    s8i     a12, a6, 1
    movi.n  a12, 4
    l32i    a8, a3, 192
    l32i.n  a11, a11, 4
    callx8  a8
    l32i    a15, a1, 108
    l16ui   a15, a15, 74
    l32i    a9, a1, 124
    bgei    a15, 3, .Lb_51b0b9
    memw
    addmi   a8, a7, 0x300
    addi    a8, a8, 125
    l32i    a8, a8, 68
    memw
.Lb_51b0b9:
    l32i    a10, a1, 108
    s8i     a9, a10, 74
.Lb_51b0bf:
    l32i    a12, a1, 108
    srli    a11, a9, 8
    s8i     a11, a12, 75
    j       .Lb_51ac48
.Lb_51b0cb:
    s8i     a13, a6, 0
    extui   a11, a13, 24, 8
    mov.n   a10, a2
    movi.n  a8, 0
    srai    a14, a13, 16
    srai    a15, a13, 8
    s8i     a15, a6, 1
    s8i     a14, a6, 2
    s8i     a8, a6, 3
    call8   txrx_tspec_get
    l32i.n  a12, a1, 56
    mov.n   a11, a10
    s32i    a10, a1, 128
    l32i    a8, a3, 0x2e8
    addi.n  a10, a6, 4
    callx8  a8
    l32i    a9, a1, 128
    l32i.n  a11, a9, 0
    beqz.n  a11, .Lb_51b103
    movi    a12, 153
    s8i     a12, a9, 4
.Lb_51b103:
    l32i    a13, a1, 108
    l16ui   a13, a13, 74
    sub     a10, a10, a6
    bge     a13, a10, .Lb_51b11d
    memw
    addmi   a14, a7, 0x300
    addi    a14, a14, 17
    l32i.n  a14, a14, 0
    memw
.Lb_51b11d:
    l32i    a15, a1, 108
    mov.n   a9, a10
    s8i     a10, a15, 74
    j       .Lb_51b0bf
    .size ieee80211_send_mgmt, . - ieee80211_send_mgmt

# ---- mgmt_add_header_and_send  (code 0x91b128, data view 0x51b128, 201 bytes)  found by: call
#      module MGMT; name confidence high; 24-byte header, sequence counter wlan+0x104a
    .section .text.o51b128, "ax", @progbits
    .balign 4
    .global mgmt_add_header_and_send
    .type mgmt_add_header_and_send, @function
mgmt_add_header_and_send:
    entry   a1, 32
    addmi   a12, a2, 0x1000
    l32i.n  a10, a4, 16
    l32i.n  a12, a12, 4
    l32i    a11, a10, 76
    addi    a8, a10, 80
    addi    a11, a11, -24
    bgeu    a11, a8, .Lb_51b14f
    L32R    a14, lit_50362c
    L32R    a15, lit_503628
    L32R    a13, lit_503630
    memw
    l32i.n  a13, a13, 0
    memw
.Lb_51b14f:
    L32R    a7, lit_5031e8
    movi    a8, 176
    s8i     a11, a10, 76
    l16ui   a9, a10, 74
    srli    a13, a11, 8
    s8i     a13, a10, 77
    srli    a14, a13, 8
    s8i     a14, a10, 78
    srli    a15, a14, 8
    addi    a9, a9, 24
    s8i     a9, a10, 74
    srli    a11, a9, 8
    s8i     a15, a10, 79
    l32i    a6, a10, 76
    s8i     a11, a10, 75
    L32R    a15, lit_5035fc
    movi.n  a11, 0
    add.n   a15, a2, a15
    s8i     a5, a6, 0
    s8i     a11, a6, 1
    bne     a5, a8, .Lb_51b197
    l32i    a8, a10, 64
    movi.n  a9, 64
    bbci    a8, 4, .Lb_51b197
    s8i     a9, a6, 1
.Lb_51b197:
    addi.n  a10, a6, 4
    l32i    a13, a7, 192
    s16i    a11, a6, 2
    l16ui   a8, a15, 0x11e
    movi    a5, 148
    slli    a8, a8, 4
    s16i    a8, a6, 22
    l16ui   a14, a15, 0x11e
    add.n   a5, a12, a5
    addi.n  a14, a14, 1
    s16i    a14, a15, 0x11e
    beqz.n  a3, .Lb_51b1c1
    mov.n   a11, a3
    movi.n  a12, 6
    callx8  a13
    j       .Lb_51b1c8
.Lb_51b1c1:
    mov.n   a11, a5
    movi.n  a12, 6
    callx8  a13
.Lb_51b1c8:
    addi.n  a10, a6, 10
    movi.n  a12, 6
    movi    a11, 0x1d4
    l32i    a8, a7, 192
    add.n   a11, a2, a11
    callx8  a8
    addi    a10, a6, 16
    mov.n   a11, a5
    l32i    a8, a7, 192
    movi.n  a12, 6
    callx8  a8
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a12, a4
    call8   mgmt_tx_finish
    mov.n   a2, a10
    retw.n
    .size mgmt_add_header_and_send, . - mgmt_add_header_and_send

# ---- mgmt_tx_finish  (code 0x91b1f4, data view 0x51b1f4, 159 bytes)  found by: call
#      module MGMT; name confidence high; access category 3, frame type by subtype, 0x520744
    .section .text.o51b1f4, "ax", @progbits
    .balign 4
    .global mgmt_tx_finish
    .type mgmt_tx_finish, @function
mgmt_tx_finish:
    entry   a1, 32
    movi    a12, 240
    movi    a14, 239
    l32i.n  a7, a4, 16
    movi.n  a5, 3
    s8i     a5, a7, 60
    l32i    a6, a7, 76
    s32i    a3, a7, 68
    l8ui    a13, a6, 1
    l8ui    a9, a6, 0
    and     a13, a13, a14
    s8i     a13, a6, 1
    l32i    a8, a2, 0x18c
    and     a3, a9, a12
    bnei    a8, 1, .Lb_51b238
    beqi    a3, 64, .Lb_51b228
    movi    a15, 208
    bne     a3, a15, .Lb_51b238
.Lb_51b228:
    call8   pm_is_ps_announced
    beqz.n  a10, .Lb_51b238
    l8ui    a9, a6, 1
    movi.n  a12, 16
    or      a9, a9, a12
    s8i     a9, a6, 1
.Lb_51b238:
    movi.n  a10, 80
    bne     a3, a10, .Lb_51b255
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i.n  a8, a8, 44
    callx8  a8
    addi    a12, a10, 100
    s32i.n  a12, a6, 24
    bgeu    a12, a10, .Lb_51b251
    addi.n  a11, a11, 1
.Lb_51b251:
    movi.n  a10, 80
    s32i.n  a11, a6, 28
.Lb_51b255:
    beqi    a3, 128, .Lb_51b262
    bne     a3, a10, .Lb_51b260
    movi.n  a5, 4
    j       .Lb_51b262
.Lb_51b260:
    movi.n  a5, 0
.Lb_51b262:
    s8i     a5, a7, 57
    l8ui    a10, a6, 4
    L32R    a12, lit_50333c
    bbci    a10, 0, .Lb_51b277
    l32i    a11, a7, 64
    or      a11, a11, a12
    s32i    a11, a7, 64
.Lb_51b277:
    mov.n   a10, a2
    mov.n   a11, a4
    call8   txrx_send_frame
    bnez.n  a10, .Lb_51b284
    movi.n  a2, 0
    retw.n
.Lb_51b284:
    beqz.n  a4, .Lb_51b28f
    mov.n   a10, a2
    mov.n   a11, a4
    movi.n  a12, 0
    call8   txrx_tx_buf_release
.Lb_51b28f:
    movi.n  a2, -1
    retw.n
    .size mgmt_tx_finish, . - mgmt_tx_finish

# ---- mgmt_build_beacon_body  (code 0x91ef74, data view 0x51ef74, 396 bytes)  found by: call
#      module MGMT; name confidence medium; time stamp, interval, capability, SSID, rates, channel, ATIM, ERP
    .section .text.o51ef74, "ax", @progbits
    .balign 4
    .global mgmt_build_beacon_body
    .type mgmt_build_beacon_body, @function
mgmt_build_beacon_body:
    entry   a1, 80
    mov.n   a10, a2
    movi.n  a11, 1
    movi.n  a13, 0
    mov.n   a5, a4
    movi    a8, 0x35c
    l32i    a6, a2, 0x1e0
    movi    a7, 0x140
    movi.n  a9, 0
    mov.n   a12, a9
    add.n   a7, a2, a7
    s32i.n  a6, a1, 24
    s16i    a9, a1, 0
    add.n   a6, a6, a8
    l8ui    a8, a6, 88
    l8ui    a6, a6, 167
    l8ui    a4, a7, 176
    movnez  a6, a8, a5
    extui   a6, a6, 0, 8
    call8   txrx_get_tx_buf
    s32i.n  a10, a1, 28
    s32i.n  a7, a1, 20
    s32i.n  a5, a1, 32
    bnez.n  a10, .Lb_51efed
    movi.n  a2, 0
    retw.n
.Lb_51efb3:
    l32i.n  a11, a1, 24
    movi    a12, 0x404
    add.n   a11, a11, a12
    mov.n   a12, a6
    callx8  a13
.Lb_51efbf:
    add.n   a11, a3, a6
    l32i.n  a13, a1, 16
    sub     a11, a11, a7
    l16ui   a13, a13, 74
    srli    a9, a11, 8
    bge     a13, a11, .Lb_51efe1
    L32R    a8, lit_50327c
    L32R    a15, lit_5033e4
    L32R    a14, lit_5035f8
    memw
    l32i    a14, a14, 68
    memw
.Lb_51efe1:
    l32i.n  a10, a1, 16
    l32i.n  a2, a1, 28
    s8i     a11, a10, 74
    s8i     a9, a10, 75
    retw.n
.Lb_51efed:
    movi.n  a11, 0
    movi.n  a12, 8
    L32R    a5, lit_5031e8
    l32i.n  a7, a1, 28
    add.n   a8, a6, a4
    addi    a8, a8, 65
    srli    a9, a8, 8
    l32i.n  a7, a7, 16
    s32i.n  a7, a1, 16
    s8i     a9, a7, 75
    s8i     a8, a7, 74
    l32i    a7, a7, 76
    l32i    a8, a5, 188
    mov.n   a10, a7
    callx8  a8
    movi.n  a14, 0
    movi.n  a13, 2
    l32i.n  a9, a1, 20
    l16ui   a10, a3, 32
    l32i    a9, a9, 224
    s16i    a10, a7, 8
    beqi    a9, 1, .Lb_51f027
    movi.n  a13, 18
.Lb_51f027:
    s16i    a13, a7, 10
    addi.n  a10, a7, 14
    mov.n   a12, a4
    movi    a11, 0x1f1
    s8i     a14, a7, 12
    s8i     a4, a7, 13
    l32i    a8, a5, 192
    add.n   a11, a2, a11
    callx8  a8
    l32i    a8, a5, 0x2dc
    addi    a11, a3, 40
    add.n   a10, a7, a4
    addi.n  a10, a10, 14
    s32i.n  a11, a1, 12
    callx8  a8
    mov.n   a4, a10
    movi.n  a11, 3
    movi.n  a12, 1
    s8i     a12, a10, 1
    s8i     a11, a10, 0
    l32i.n  a10, a3, 8
    call8   wlan_freq_to_chan
    s8i     a10, a4, 2
    movi.n  a13, 2
    movi.n  a14, 6
    s8i     a14, a4, 3
    s8i     a13, a4, 4
    mov.n   a10, a2
    call8   pm_adhoc_ps_enabled
    addi.n  a13, a4, 5
    s32i.n  a13, a1, 8
    beqz.n  a10, .Lb_51f08e
    mov.n   a10, a2
    call8   pm_adhoc_get_atim_window
    addi.n  a11, a1, 2
    movi.n  a12, 2
    s16i    a10, a1, 2
    l32i    a8, a5, 192
    l32i.n  a10, a1, 8
    callx8  a8
    j       .Lb_51f09a
.Lb_51f08e:
    mov.n   a10, a13
    movi.n  a11, 0
    l32i    a8, a5, 188
    movi.n  a12, 2
    callx8  a8
.Lb_51f09a:
    l32i.n  a9, a1, 20
    l32i    a9, a9, 80
    addi.n  a12, a4, 7
    beqi    a9, 1, .Lb_51f0a7
    bnei    a9, 3, .Lb_51f0b5
.Lb_51f0a7:
    l8ui    a10, a3, 36
    beqz.n  a10, .Lb_51f0b5
    mov.n   a10, a2
    mov.n   a11, a12
    call8   mgmt_add_erp_ie
    mov.n   a12, a10
.Lb_51f0b5:
    mov.n   a10, a12
    l32i    a8, a5, 0x2e0
    l32i.n  a11, a1, 12
    callx8  a8
    movi.n  a11, 0
    addi.n  a12, a1, 4
    call8   ieee80211_add_wmm_info_ie
    movi.n  a11, 2
    mov.n   a3, a10
    movi.n  a12, 3
    mov.n   a10, a1
    call8   pm_adhoc_get_param
    mov.n   a10, a1
    movi.n  a11, 2
    movi.n  a12, 2
    call8   pm_adhoc_get_param
    l32i.n  a4, a1, 32
    mov.n   a10, a3
    l16ui   a11, a1, 0
    l32i    a8, a5, 0x2d0
    movi.n  a12, 0
    callx8  a8
    mov.n   a3, a10
    l32i    a13, a5, 192
    beqz    a4, .Lb_51efb3
    l32i.n  a11, a1, 24
    movi    a12, 0x3b5
    add.n   a11, a11, a12
    mov.n   a12, a6
    callx8  a13
    j       .Lb_51efbf
    .size mgmt_build_beacon_body, . - mgmt_build_beacon_body
