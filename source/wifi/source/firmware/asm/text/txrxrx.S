# txrxrx.S - functions of module TXRXRX; one section per function (.text.o<stock address>), placed by athwlan.ld

# ---- ieee80211_report_vendor_080046_probe_resp  (code 0x91947c, data view 0x51947c, 176 bytes)  found by: call
#      module TXRXrx; name confidence medium; builds a short frame via wmi_send_bssinfo_event on a probe response with the 08 00 46 vendor element
    .section .text.o51947c, "ax", @progbits
    .balign 4
    .global ieee80211_report_vendor_080046_probe_resp
    .type ieee80211_report_vendor_080046_probe_resp, @function
ieee80211_report_vendor_080046_probe_resp:
    entry   a1, 64
    mov.n   a10, a1
    movi.n  a12, 6
    movi    a9, 240
    l32i.n  a5, a3, 16
    L32R    a2, lit_5031e8
    l32i.n  a7, a5, 40
    l32i    a8, a2, 192
    l8ui    a6, a7, 0
    addi.n  a11, a7, 10
    and     a6, a6, a9
    callx8  a8
    addi    a11, a7, 16
    addi.n  a10, a1, 8
    l32i    a8, a2, 192
    movi.n  a12, 6
    callx8  a8
    l32i.n  a9, a5, 40
    l16ui   a10, a5, 44
    addi    a9, a9, 24
    addi    a10, a10, -24
    s8i     a10, a5, 44
    s8i     a9, a5, 40
    srli    a10, a10, 8
    srli    a9, a9, 8
    s8i     a9, a5, 41
    s8i     a10, a5, 45
    srli    a9, a9, 8
    s8i     a9, a5, 42
    srli    a9, a9, 8
    s8i     a9, a5, 43
    call8   co_get_cur_channel
    l32i    a8, a2, 192
    movi.n  a9, 1
    addi    a13, a1, 16
    movi.n  a11, 64
    l16ui   a12, a10, 0
    s8i     a4, a1, 19
    and     a11, a6, a11
    movi.n  a10, 2
    s8i     a12, a13, 0
    srli    a14, a12, 8
    s8i     a14, a13, 1
    movnez  a9, a10, a11
    s8i     a9, a1, 18
    addi    a10, a1, 20
    mov.n   a11, a1
    movi.n  a12, 6
    callx8  a8
    addi    a10, a1, 26
    addi.n  a11, a1, 8
    l32i    a8, a2, 192
    movi.n  a12, 6
    callx8  a8
    mov.n   a11, a3
    l16ui   a13, a5, 44
    addi    a10, a1, 16
    l32i.n  a14, a5, 40
    l32i    a8, a2, 0x2b8
    mov.n   a12, a14
    sub     a14, a14, a5
    addi    a14, a14, -48
    extui   a14, a14, 0, 16
    callx8  a8
    retw.n
    .size ieee80211_report_vendor_080046_probe_resp, . - ieee80211_report_vendor_080046_probe_resp

# ---- ieee80211_recv_beacon  (code 0x91952c, data view 0x51952c, 1003 bytes)  found by: call
#      module TXRXrx; name confidence high; parses beacon/probe-response elements; calls dc_beacon_rx
    .section .text.o51952c, "ax", @progbits
    .balign 4
    .global ieee80211_recv_beacon
    .type ieee80211_recv_beacon, @function
ieee80211_recv_beacon:
    entry   a1, 176
    L32R    a7, lit_5032fc
    mov.n   a9, a4
    mov.n   a13, a5
    s32i    a13, a1, 132
    s32i    a9, a1, 128
    l32i.n  a4, a3, 16
    add.n   a7, a2, a7
    l16ui   a5, a4, 44
    l32i.n  a4, a4, 40
    addi    a8, a5, -24
    add.n   a5, a5, a4
    bgei    a8, 12, .Lb_5195b0
    l32i    a8, a7, 0x1c8
    addi.n  a8, a8, 1
    s32i    a8, a7, 0x1c8
.Lb_519555:
    movi.n  a2, 0
    retw.n
.Lb_519559:
    l16ui   a9, a1, 44
    l32i.n  a10, a1, 40
    bbci    a9, 1, .Lb_519573
    beqz.n  a10, .Lb_519573
    l16ui   a11, a1, 68
    beqz.n  a11, .Lb_519573
    mov.n   a10, a2
    l16ui   a11, a1, 0
    addi    a12, a4, 16
    call8   txrx_opt_frame_on_beacon
.Lb_519573:
    l32i    a12, a7, 0x2dc
    beqz.n  a12, .Lb_51959d
    l32i    a14, a7, 0x120
    beqz.n  a14, .Lb_51959d
    addi    a10, a4, 16
    movi.n  a12, 6
    L32R    a8, lit_5031e8
    movi    a11, 148
    l32i    a8, a8, 200
    add.n   a11, a14, a11
    callx8  a8
    bnez.n  a10, .Lb_51959d
    mov.n   a10, a2
    addi.n  a13, a4, 10
    mov.n   a11, a1
    mov.n   a12, a6
    call8   ieee80211_update_bss_from_beacon
.Lb_51959d:
    mov.n   a10, a3
    mov.n   a11, a6
    l32i    a12, a1, 128
    l32i    a13, a1, 132
    mov.n   a14, a1
    call8   dc_beacon_rx
    mov.n   a2, a10
    retw.n
.Lb_5195b0:
    mov.n   a10, a1
    movi.n  a11, 0
    L32R    a8, lit_5031e8
    movi    a12, 108
    l32i    a8, a8, 188
    s32i    a6, a1, 120
    callx8  a8
    addi    a6, a4, 36
    addi    a10, a4, 24
    addi    a13, a1, 80
    movi.n  a12, 0
    movi.n  a11, 0
    movi.n  a9, 0
    addi    a14, a1, 68
    s32i    a14, a1, 116
    s32i    a9, a1, 124
    s32i    a11, a1, 140
    s32i    a12, a1, 136
    s32i    a13, a1, 108
    L32R    a12, lit_503564
    l16ui   a13, a4, 32
    s16i    a13, a1, 46
    l16ui   a11, a4, 34
    add.n   a12, a2, a12
    s32i    a12, a1, 112
    s16i    a11, a1, 44
    s32i.n  a10, a1, 4
    s16i    a9, a1, 0
.Lb_5195fd:
    addi.n  a11, a6, 2
    bltu    a11, a5, .Lb_519605
    j       .Lb_5198ca
.Lb_519605:
    l8ui    a15, a6, 1
    l8ui    a14, a6, 0
    add.n   a12, a15, a6
    addi.n  a12, a12, 2
    bgeu    a5, a12, .Lb_519615
    j       .Lb_5198ca
.Lb_519615:
    movi.n  a13, 11
    bge     a14, a13, .Lb_51961d
    j       .Lb_519858
.Lb_51961d:
    bgei    a14, 12, .Lb_519628
    s32i.n  a6, a1, 60
.Lb_519622:
    l8ui    a15, a6, 1
    j       .Lb_5198aa
.Lb_519628:
    movi.n  a8, 48
    bge     a14, a8, .Lb_519630
    j       .Lb_519813
.Lb_519630:
    movi.n  a9, 48
    blt     a9, a14, .Lb_51963a
    s32i.n  a6, a1, 28
    j       .Lb_519622
.Lb_51963a:
    movi    a10, 150
    bge     a14, a10, .Lb_519643
    j       .Lb_519805
.Lb_519643:
    movi    a11, 150
    blt     a11, a14, .Lb_519659
    l32i    a13, a1, 124
    l32i.n  a12, a1, 56
    moveqz  a12, a6, a13
    s32i.n  a12, a1, 56
    l8ui    a15, a6, 1
    j       .Lb_5198aa
.Lb_519659:
    movi    a8, 221
    sub     a8, a14, a8
    bnez    a8, .Lb_51989f
    movi.n  a14, 0
    bltui   a15, 4, .Lb_51968d
    l8ui    a11, a6, 5
    l8ui    a10, a6, 4
    slli    a11, a11, 24
    slli    a10, a10, 16
    or      a10, a10, a11
    l8ui    a11, a6, 3
    l8ui    a9, a6, 2
    slli    a11, a11, 8
    or      a9, a9, a11
    or      a9, a9, a10
    L32R    a10, lit_503568
    bne     a9, a10, .Lb_51968d
    movi.n  a14, 1
.Lb_51968d:
    beqz.n  a14, .Lb_519697
    s32i.n  a6, a1, 24
.Lb_519691:
    l8ui    a15, a6, 1
    j       .Lb_5198aa
.Lb_519697:
    movi.n  a14, 0
    bltui   a15, 4, .Lb_5196c2
    l8ui    a8, a6, 5
    l8ui    a15, a6, 4
    slli    a8, a8, 24
    slli    a15, a15, 16
    or      a15, a15, a8
    l8ui    a8, a6, 3
    l8ui    a13, a6, 2
    slli    a8, a8, 8
    or      a13, a13, a8
    or      a13, a13, a15
    L32R    a15, lit_50356c
    bne     a13, a15, .Lb_5196c2
    movi.n  a14, 1
.Lb_5196c2:
    beqz    a14, .Lb_519714
    l32i    a9, a1, 112
    l8ui    a9, a9, 128
    beqz    a9, .Lb_5198ae
    s32i.n  a6, a1, 32
    l8ui    a15, a6, 1
    movi.n  a9, 0
    bltui   a15, 6, .Lb_5196e0
    l8ui    a10, a6, 6
    bnei    a10, 1, .Lb_5196e0
    movi.n  a9, 1
.Lb_5196e0:
    beqz.n  a9, .Lb_5196f3
    mov.n   a10, a2
    mov.n   a11, a6
    movi.n  a12, 0
    l32i    a13, a1, 108
    call8   ieee80211_parse_wmm_param
    bnez.n  a10, .Lb_51970c
    l8ui    a15, a6, 1
.Lb_5196f3:
    movi.n  a9, 0
    bltui   a15, 6, .Lb_519700
    l8ui    a12, a6, 6
    movi.n  a11, 1
    moveqz  a9, a11, a12
.Lb_519700:
    beqz    a9, .Lb_5198aa
    mov.n   a10, a2
    mov.n   a11, a6
    call8   ieee80211_parse_wmm_info
    beqz.n  a10, .Lb_51970e
.Lb_51970c:
    s32i.n  a6, a1, 36
.Lb_51970e:
    l8ui    a15, a6, 1
    j       .Lb_5198aa
.Lb_519714:
    mov.n   a10, a6
    call8   ieee80211_is_atheros_ie
    beqz.n  a10, .Lb_519720
    s32i.n  a6, a1, 40
    j       .Lb_519691
.Lb_519720:
    l8ui    a15, a6, 1
    movi.n  a14, 0
    bltui   a15, 4, .Lb_51974e
    l8ui    a9, a6, 5
    l8ui    a8, a6, 4
    slli    a9, a9, 24
    slli    a8, a8, 16
    or      a8, a8, a9
    l8ui    a9, a6, 3
    l8ui    a13, a6, 2
    slli    a9, a9, 8
    or      a13, a13, a9
    or      a13, a13, a8
    L32R    a8, lit_503570
    bne     a13, a8, .Lb_51974e
    movi.n  a14, 1
.Lb_51974e:
    beqz.n  a14, .Lb_519765
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x104
    L32R    a10, lit_503574
    callx8  a8
    l32i    a9, a1, 120
    beqz    a9, .Lb_519691
    j       .Lb_51990a
.Lb_519765:
    movi.n  a14, 0
    bltui   a15, 5, .Lb_519790
    l8ui    a12, a6, 5
    l8ui    a11, a6, 4
    slli    a12, a12, 24
    slli    a11, a11, 16
    or      a11, a11, a12
    l8ui    a12, a6, 3
    l8ui    a10, a6, 2
    slli    a12, a12, 8
    or      a10, a10, a12
    or      a10, a10, a11
    L32R    a11, lit_503578
    bne     a10, a11, .Lb_519790
    movi.n  a14, 1
.Lb_519790:
    beqz.n  a14, .Lb_51979b
    l8ui    a13, a6, 6
    s8i     a13, a1, 70
    j       .Lb_519691
.Lb_51979b:
    movi.n  a14, 0
    bltui   a15, 4, .Lb_5197c6
    l8ui    a10, a6, 5
    l8ui    a9, a6, 4
    slli    a10, a10, 24
    slli    a9, a9, 16
    or      a9, a9, a10
    l8ui    a10, a6, 3
    l8ui    a8, a6, 2
    slli    a10, a10, 8
    or      a8, a8, a10
    or      a8, a8, a9
    L32R    a9, lit_50357c
    bne     a8, a9, .Lb_5197c6
    movi.n  a14, 1
.Lb_5197c6:
    beqz.n  a14, .Lb_5197ce
    s32i    a6, a1, 72
    j       .Lb_519691
.Lb_5197ce:
    movi.n  a14, 0
    bltui   a15, 5, .Lb_5197f9
    l8ui    a13, a6, 5
    l8ui    a12, a6, 4
    slli    a13, a13, 24
    slli    a12, a12, 16
    or      a12, a12, a13
    l8ui    a13, a6, 3
    l8ui    a11, a6, 2
    slli    a13, a13, 8
    or      a11, a11, a13
    or      a11, a11, a12
    L32R    a12, lit_503580
    bne     a11, a12, .Lb_5197f9
    movi.n  a14, 1
.Lb_5197f9:
    l32i    a15, a1, 76
    movnez  a15, a6, a14
    s32i    a15, a1, 76
    j       .Lb_519691
.Lb_519805:
    addi    a8, a14, -50
    bnez    a8, .Lb_51989f
    s32i.n  a6, a1, 16
.Lb_51980d:
    l8ui    a15, a6, 1
    j       .Lb_5198aa
.Lb_519813:
    movi.n  a9, 37
    blt     a14, a9, .Lb_519848
    movi.n  a10, 37
    blt     a10, a14, .Lb_519822
    s32i.n  a6, a1, 52
    j       .Lb_51980d
.Lb_519822:
    addi    a12, a14, -42
    bnez    a12, .Lb_51989f
    beqi    a15, 1, .Lb_519842
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x104
    L32R    a10, lit_503584
    callx8  a8
    l32i    a9, a7, 0x1c4
    addi.n  a9, a9, 1
    s32i    a9, a7, 0x1c4
    j       .Lb_51980d
.Lb_519842:
    s32i    a11, a1, 64
    j       .Lb_51980d
.Lb_519848:
    bnei    a14, 32, .Lb_51989f
    movi.n  a10, 1
    s32i.n  a6, a1, 56
    l8ui    a15, a6, 1
    s32i    a10, a1, 124
    j       .Lb_5198aa
.Lb_519858:
    blti    a14, 3, .Lb_51988e
    bgei    a14, 4, .Lb_519867
    l8ui    a11, a6, 2
    s16i    a11, a1, 0
    j       .Lb_5198a7
.Lb_519867:
    blti    a14, 6, .Lb_519886
    bgei    a14, 7, .Lb_51987e
    L32R    a8, lit_5031e8
    l32i    a10, a1, 116
    l32i    a8, a8, 192
    movi.n  a12, 2
    callx8  a8
    j       .Lb_5198a7
.Lb_51987e:
    bnei    a14, 7, .Lb_51989f
    s32i.n  a6, a1, 20
    j       .Lb_5198a7
.Lb_519886:
    bnei    a14, 5, .Lb_51989f
    s32i.n  a6, a1, 48
    j       .Lb_5198a7
.Lb_51988e:
    blti    a14, 1, .Lb_5198b3
    bgei    a14, 2, .Lb_51989c
    s32i.n  a6, a1, 12
    s32i    a6, a1, 140
    j       .Lb_5198a7
.Lb_51989c:
    beqi    a14, 2, .Lb_5198ae
.Lb_51989f:
    l32i    a10, a7, 0x1cc
    addi.n  a10, a10, 1
    s32i    a10, a7, 0x1cc
.Lb_5198a7:
    l8ui    a15, a6, 1
.Lb_5198aa:
    add.n   a12, a15, a6
    addi.n  a12, a12, 2
.Lb_5198ae:
    mov.n   a6, a12
    j       .Lb_5195fd
.Lb_5198b3:
    bnez    a14, .Lb_51989f
    l32i.n  a13, a1, 8
    bnez    a13, .Lb_5198ae
    s32i.n  a6, a1, 8
    l8ui    a12, a6, 1
    s32i    a6, a1, 136
    add.n   a12, a12, a6
    addi.n  a12, a12, 2
    j       .Lb_5198ae
.Lb_5198ca:
    l32i    a14, a1, 140
    l32i    a6, a1, 120
    bnez.n  a14, .Lb_5198dd
    l32i    a15, a7, 0x1c0
    addi.n  a15, a15, 1
    s32i    a15, a7, 0x1c0
    j       .Lb_519555
.Lb_5198dd:
    l8ui    a8, a14, 1
    l32i    a10, a1, 136
    bltui   a8, 16, .Lb_5198f1
    l32i    a9, a7, 0x1c4
    addi.n  a9, a9, 1
    s32i    a9, a7, 0x1c4
    j       .Lb_519555
.Lb_5198f1:
    beqz    a10, .Lb_519559
    l8ui    a12, a10, 1
    movi.n  a11, 32
    bltu    a11, a12, .Lb_5198ff
    j       .Lb_519559
.Lb_5198ff:
    l32i    a13, a7, 0x1c4
    addi.n  a13, a13, 1
    s32i    a13, a7, 0x1c4
    j       .Lb_519555
.Lb_51990a:
    mov.n   a10, a2
    mov.n   a11, a3
    l32i    a12, a1, 128
    call8   ieee80211_report_vendor_080046_probe_resp
    j       .Lb_519555
    .size ieee80211_recv_beacon, . - ieee80211_recv_beacon

# ---- ieee80211_input  (code 0x91d14c, data view 0x51d14c, 1729 bytes)  found by: call
#      module TXRXrx; name confidence high; the 802.11 receive input: classify, duplicate, decrypt hand-off, to-802.3, deliver
    .section .text.o51d14c, "ax", @progbits
    .balign 4
    .global ieee80211_input
    .type ieee80211_input, @function
ieee80211_input:
    entry   a1, 128
    movi.n  a7, 0
    mov.n   a12, a6
    mov.n   a9, a4
    mov.n   a15, a5
    movi.n  a8, 0
    mov.n   a13, a8
    s32i.n  a15, a1, 28
    s32i.n  a9, a1, 24
    l32i.n  a6, a3, 0
    s32i    a7, a1, 64
    addmi   a5, a2, 0xd00
    l32i    a4, a5, 0x304
    L32R    a7, lit_503834
    l32i.n  a6, a6, 16
    l16ui   a10, a7, 12
    l32i.n  a11, a7, 8
    l32i.n  a14, a7, 4
    s32i.n  a14, a1, 8
    s32i.n  a11, a1, 12
    s16i    a10, a1, 16
    l32i.n  a7, a7, 0
    s32i.n  a7, a1, 4
    l16ui   a7, a6, 44
    s32i.n  a8, a1, 0
    bltui   a7, 16, .Lb_51d201
    l32i.n  a10, a6, 4
    movi.n  a11, 44
    s32i    a4, a1, 84
    L32R    a7, lit_5031e8
    s32i    a13, a1, 72
    l32i.n  a8, a7, 56
    s32i    a12, a1, 80
    callx8  a8
    l32i.n  a4, a6, 40
    l8ui    a10, a4, 0
    movi.n  a12, 12
    and     a9, a10, a12
    beqi    a9, 8, .Lb_51d1bd
    l32i.n  a10, a6, 4
    l32i.n  a8, a7, 56
    l16ui   a11, a6, 28
    callx8  a8
    l8ui    a10, a4, 0
    movi.n  a12, 12
    and     a9, a10, a12
.Lb_51d1bd:
    movi    a13, 240
    bnei    a9, 4, .Lb_51d1cc
    movi    a11, 160
    and     a9, a10, a13
    bne     a9, a11, .Lb_51d22b
.Lb_51d1cc:
    addi.n  a4, a4, 10
    j       .Lb_51d22d
.Lb_51d1d1:
    beqz    a4, .Lb_51d4c8
    l32i    a12, a5, 0x350
    l8ui    a9, a7, 0
    L32R    a15, lit_5032b8
    extui   a8, a9, 4, 4
    extui   a9, a9, 2, 2
    slli    a9, a9, 4
    add.n   a15, a15, a9
    add.n   a15, a15, a8
    l8ui    a15, a15, 0
    bbci    a12, 19, .Lb_51d1f8
    addi.n  a15, a15, 3
    srli    a15, a15, 2
    slli    a15, a15, 2
.Lb_51d1f8:
    l16ui   a8, a6, 44
    bltu    a8, a15, .Lb_51d201
    j       .Lb_51d3d3
.Lb_51d201:
    l32i    a9, a5, 0x36c
    addi.n  a9, a9, 1
    s32i    a9, a5, 0x36c
.Lb_51d209:
    movi.n  a2, -1
    retw.n
.Lb_51d20d:
    mov.n   a6, a7
.Lb_51d20f:
    mov.n   a10, a4
    mov.n   a11, a6
    call8   txrx_port_open
    beqz    a10, .Lb_51d209
    mov.n   a10, a2
    mov.n   a11, a4
    mov.n   a12, a3
    l32i    a13, a1, 72
    l32i.n  a14, a1, 24
    call8   txrx_deliver_to_host
    mov.n   a2, a10
    retw.n
.Lb_51d22b:
    addi.n  a4, a4, 4
.Lb_51d22d:
    mov.n   a10, a2
    mov.n   a11, a4
    movi.n  a12, 0
    call8   wlan_node_find
    L32R    a11, lit_503838
    movi.n  a12, 6
    s32i.n  a10, a1, 44
    l32i    a8, a7, 200
    mov.n   a10, a4
    callx8  a8
    movi.n  a13, 3
    movi.n  a9, 0
    l32i.n  a7, a6, 40
    l32i.n  a4, a1, 44
    l8ui    a12, a7, 0
    moveqz  a4, a9, a10
    bnone   a13, a12, .Lb_51d261
    l32i    a12, a5, 0x368
    addi.n  a12, a12, 1
    s32i    a12, a5, 0x368
    j       .Lb_51d209
.Lb_51d261:
    l8ui    a14, a7, 1
    movi    a10, 240
    movi.n  a15, 12
    movi.n  a9, 0
    s32i.n  a9, a1, 56
    and     a11, a12, a15
    and     a10, a12, a10
    s32i.n  a10, a1, 48
    s32i    a11, a1, 76
    extui   a8, a14, 0, 2
    s32i    a8, a1, 68
    bany    a12, a15, .Lb_51d291
    movi.n  a11, 80
    beq     a10, a11, .Lb_51d28b
    s32i.n  a10, a1, 48
    bnei    a10, 64, .Lb_51d291
.Lb_51d28b:
    s32i.n  a10, a1, 48
    movi.n  a12, 1
    s32i.n  a12, a1, 56
.Lb_51d291:
    extui   a13, a14, 5, 1
    s32i.n  a13, a1, 52
    call8   dc_is_dwelling
    bnez.n  a10, .Lb_51d2dc
    l32i.n  a15, a1, 56
    bnez.n  a15, .Lb_51d2dc
    mov.n   a10, a2
    call8   ccx_rm_in_progress
    l32i    a14, a1, 84
    bnez.n  a10, .Lb_51d2dc
    l32i    a9, a2, 0x18c
    movi    a13, 148
    beqi    a9, 1, .Lb_51d2c8
    bnez    a9, .Lb_51d209
    l32i    a8, a1, 68
    bnez.n  a8, .Lb_51d2c3
    l32i    a9, a1, 76
    addi    a9, a9, -4
    bnez    a9, .Lb_51d487
.Lb_51d2c3:
    addi.n  a9, a7, 4
    j       .Lb_51d495
.Lb_51d2c8:
    beqz.n  a14, .Lb_51d2dc
    add.n   a11, a14, a13
    L32R    a8, lit_5031e8
    addi.n  a10, a7, 10
    l32i    a8, a8, 200
    movi.n  a12, 6
    callx8  a8
    bnez    a10, .Lb_51d4c8
.Lb_51d2dc:
    l8ui    a14, a7, 4
    movi    a10, 255
    bbci    a14, 0, .Lb_51d2f0
    beq     a14, a10, .Lb_51d2f0
    addi.n  a10, a7, 4
    call8   txrx_mcast_match
    beqz    a10, .Lb_51d209
.Lb_51d2f0:
    l32i    a11, a1, 76
    movi.n  a13, 16
    extui   a11, a11, 2, 1
    bnez    a11, .Lb_51d375
    l8ui    a12, a7, 4
    l16ui   a14, a7, 22
    extui   a15, a12, 0, 1
    bbci    a12, 0, .Lb_51d30c
    movi.n  a13, 16
    j       .Lb_51d324
.Lb_51d30c:
    l8ui    a8, a7, 0
    movi    a9, 140
    and     a8, a8, a9
    movi    a9, 136
    bne     a8, a9, .Lb_51d324
    l8ui    a13, a7, 24
    extui   a13, a13, 0, 4
    s32i    a13, a1, 72
.Lb_51d324:
    l32i    a8, a2, 0x18c
    bnez    a8, .Lb_51d394
    beqz    a4, .Lb_51d394
    movi.n  a10, 1
    movnez  a15, a10, a15
    l8ui    a10, a7, 1
    addx2   a9, a15, a4
    extui   a10, a10, 3, 1
    beqz    a10, .Lb_51d455
    l16ui   a11, a9, 212
    sub     a11, a11, a14
    bnez    a11, .Lb_51d455
    l32i    a12, a1, 80
    l32i    a9, a12, 144
    addi.n  a9, a9, 1
    s8i     a9, a12, 144
    srli    a9, a9, 8
    s8i     a9, a12, 145
    srli    a9, a9, 8
    s8i     a9, a12, 146
.Lb_51d35e:
    l32i    a12, a1, 80
    srli    a11, a9, 8
    s8i     a11, a12, 147
    l32i    a10, a5, 0x374
    addi.n  a10, a10, 1
    s32i    a10, a5, 0x374
    j       .Lb_51d209
.Lb_51d372:
    s16i    a14, a13, 254
.Lb_51d375:
    l32i    a13, a1, 76
    l32i    a14, a1, 76
    addi    a13, a13, -8
    beqz    a13, .Lb_51d1d1
    beqz.n  a14, .Lb_51d3c2
    addi    a15, a14, -4
    bnez    a15, .Lb_51d209
    l32i    a8, a5, 0x398
    addi.n  a8, a8, 1
    s32i    a8, a5, 0x398
    j       .Lb_51d209
.Lb_51d394:
    L32R    a15, lit_50383c
    addx2   a13, a13, a2
    l8ui    a9, a7, 1
    add.n   a13, a13, a15
    bbci    a9, 3, .Lb_51d372
    l16ui   a8, a13, 254
    bne     a8, a14, .Lb_51d372
    l32i    a10, a1, 80
    l32i    a9, a10, 144
    addi.n  a9, a9, 1
    s8i     a9, a10, 144
    srli    a9, a9, 8
    s8i     a9, a10, 145
    srli    a9, a9, 8
    s8i     a9, a10, 146
    j       .Lb_51d35e
.Lb_51d3c2:
    l32i    a10, a1, 68
    beqz    a10, .Lb_51d45b
    l32i    a11, a5, 0x378
    addi.n  a11, a11, 1
    s32i    a11, a5, 0x378
    j       .Lb_51d209
.Lb_51d3d3:
    l32i.n  a12, a1, 48
    s32i.n  a15, a1, 20
    bbci    a12, 7, .Lb_51d439
    l32i.n  a10, a1, 20
    l32i.n  a11, a6, 40
    L32R    a8, lit_5031e8
    l8ui    a12, a7, 24
    l32i    a8, a8, 196
    extui   a12, a12, 4, 1
    s32i    a12, a1, 64
    add.n   a10, a11, a10
    addi    a10, a10, -24
    movi.n  a12, 24
    callx8  a8
    l16ui   a9, a6, 44
    l32i.n  a8, a1, 20
    l32i.n  a7, a6, 40
    addi    a15, a8, -24
    add.n   a7, a7, a8
    sub     a9, a9, a15
    s8i     a9, a6, 44
    addi    a7, a7, -24
    srli    a9, a9, 8
    srli    a8, a7, 8
    s8i     a8, a6, 41
    s8i     a9, a6, 45
    srli    a8, a8, 8
    l16ui   a14, a3, 12
    s8i     a7, a6, 40
    s8i     a8, a6, 42
    sub     a14, a14, a15
    srli    a8, a8, 8
    s8i     a8, a6, 43
    s16i    a14, a3, 12
    l8ui    a13, a7, 0
    extui   a13, a13, 0, 7
    s8i     a13, a7, 0
.Lb_51d439:
    l32i    a9, a2, 0x18c
    addi.n  a10, a9, -1
    beqz    a10, .Lb_51d4d3
    bnez    a9, .Lb_51d209
    l32i    a11, a1, 68
    beqz    a11, .Lb_51d502
.Lb_51d44a:
    l32i    a12, a5, 0x378
    addi.n  a12, a12, 1
    s32i    a12, a5, 0x378
    j       .Lb_51d209
.Lb_51d455:
    s16i    a14, a9, 212
    j       .Lb_51d375
.Lb_51d45b:
    l16ui   a14, a6, 44
    movi.n  a13, 23
    bltu    a13, a14, .Lb_51d466
    j       .Lb_51d201
.Lb_51d466:
    l16ui   a8, a3, 12
    movi    a15, 0x1f4
    bgeu    a15, a8, .Lb_51d474
    l32i.n  a9, a1, 56
    beqz    a9, .Lb_51d209
.Lb_51d474:
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a12, a4
    l32i.n  a13, a1, 48
    l32i.n  a14, a1, 24
    l32i.n  a15, a1, 28
    call8   ieee80211_input_mgmt
    mov.n   a2, a10
    retw.n
.Lb_51d487:
    l16ui   a12, a6, 44
    movi.n  a11, 23
    bltu    a11, a12, .Lb_51d492
    j       .Lb_51d201
.Lb_51d492:
    addi    a9, a7, 16
.Lb_51d495:
    l32i    a15, a1, 76
    addi    a15, a15, -8
    bnez    a15, .Lb_51d2dc
    s32i.n  a9, a1, 32
    beqz    a14, .Lb_51d7de
    add.n   a11, a14, a13
    L32R    a8, lit_5031e8
    mov.n   a10, a9
    l32i    a8, a8, 200
    movi.n  a12, 6
    callx8  a8
    beqz    a10, .Lb_51d7de
    l32i.n  a10, a1, 32
    L32R    a8, lit_5031e8
    L32R    a11, lit_503840
    l32i    a8, a8, 200
    movi.n  a12, 6
    callx8  a8
    beqz    a10, .Lb_51d7de
.Lb_51d4c8:
    l32i    a9, a5, 0x370
    addi.n  a9, a9, 1
    s32i    a9, a5, 0x370
    j       .Lb_51d209
.Lb_51d4d3:
    l32i    a10, a1, 68
    addi    a10, a10, -2
    bnez    a10, .Lb_51d44a
    l8ui    a11, a7, 4
    bbci    a11, 0, .Lb_51d502
    addi    a10, a7, 16
    movi.n  a12, 6
    L32R    a8, lit_5031e8
    movi    a11, 0x1d4
    l32i    a8, a8, 200
    add.n   a11, a2, a11
    callx8  a8
    bnez.n  a10, .Lb_51d502
    l32i    a12, a5, 0x37c
    addi.n  a12, a12, 1
    s32i    a12, a5, 0x37c
    j       .Lb_51d209
.Lb_51d502:
    movi.n  a14, -1
    l8ui    a13, a7, 1
    s32i.n  a14, a1, 60
    bbci    a13, 6, .Lb_51d566
    l16ui   a9, a4, 36
    extui   a9, a9, 6, 1
    bnez    a9, .Lb_51d5c9
    l32i    a10, a5, 0x384
    addi.n  a10, a10, 1
    s32i    a10, a5, 0x384
    j       .Lb_51d209
.Lb_51d520:
    or      a10, a2, a2
    or      a11, a4, a4
    or      a12, a3, a3
    l8ui    a7, a4, 133
    l32i    a14, a1, 72
    slli    a8, a7, 24
    srai    a8, a8, 24
    extui   a7, a7, 0, 8
    mov.n   a13, a7
    s32i.n  a8, a1, 60
    call8   wlan_crypto_decap
    mov.n   a5, a10
.Lb_51d541:
    bnei    a5, 10, .Lb_51d555
    mov.n   a12, a7
    mov.n   a10, a2
    l32i.n  a11, a6, 40
    l32i    a14, a1, 80
    movi.n  a13, 32
    addi    a14, a14, 92
    call8   wlan_rx_decrypt_error
.Lb_51d555:
    bnez    a5, .Lb_51d209
    l32i.n  a7, a6, 40
    l8ui    a15, a7, 1
    movi    a8, 191
    and     a15, a15, a8
    s8i     a15, a7, 1
.Lb_51d566:
    l8ui    a9, a7, 4
    bbsi    a9, 0, .Lb_51d5ae
    mov.n   a12, a3
    mov.n   a10, a2
    mov.n   a11, a4
    addi.n  a13, a1, 4
    mov.n   a14, a1
    call8   ieee80211_defrag
    mov.n   a3, a10
    l32i.n  a10, a1, 4
    beqz.n  a10, .Lb_51d586
    mov.n   a10, a2
    addi.n  a11, a1, 4
    call8   txrx_free_rxchain
.Lb_51d586:
    bnez.n  a3, .Lb_51d58c
    movi.n  a2, 8
    retw.n
.Lb_51d58c:
    l32i.n  a11, a1, 0
    bnez    a11, .Lb_51d209
    l32i    a13, a1, 80
    l32i    a12, a13, 124
    addi.n  a12, a12, 1
    s8i     a12, a13, 124
    srli    a12, a12, 8
    s8i     a12, a13, 125
    srli    a12, a12, 8
    s8i     a12, a13, 126
    srli    a12, a12, 8
    s8i     a12, a13, 127
.Lb_51d5ae:
    l32i    a9, a2, 0x18c
    beqi    a9, 1, .Lb_51d601
    bnez    a9, .Lb_51d209
    l32i.n  a12, a1, 52
    mov.n   a10, a2
    l8ui    a13, a7, 4
    mov.n   a11, a4
    extui   a13, a13, 0, 1
    call8   pm_adhoc_rx_data_ind
    j       .Lb_51d659
.Lb_51d5c9:
    movi    a8, 152
    l32i    a15, a1, 80
    l8ui    a14, a7, 4
    add.n   a15, a15, a8
    extui   a14, a14, 0, 1
    beqz    a14, .Lb_51d520
    mov.n   a10, a2
    mov.n   a11, a4
    l32i.n  a8, a1, 20
    mov.n   a12, a3
    add.n   a7, a8, a7
    l8ui    a7, a7, 3
    movi.n  a14, 16
    srli    a8, a7, 6
    slli    a8, a8, 24
    extui   a7, a7, 6, 8
    mov.n   a13, a7
    srai    a8, a8, 24
    s32i.n  a8, a1, 60
    call8   wlan_crypto_decap
    mov.n   a5, a10
    j       .Lb_51d541
.Lb_51d601:
    l32i.n  a15, a3, 0
    l8ui    a9, a7, 4
    l32i.n  a15, a15, 16
    extui   a10, a9, 0, 1
    l16ui   a15, a15, 44
    bnez    a10, .Lb_51d6f6
    l32i    a8, a1, 72
    beqz    a8, .Lb_51d743
    bltui   a8, 3, .Lb_51d61d
    j       .Lb_51d739
.Lb_51d61d:
    movi.n  a10, 1
    j       .Lb_51d745
.Lb_51d622:
    l32i    a11, a1, 80
    l32i    a12, a11, 108
    l32i    a10, a11, 112
    addi.n  a12, a12, 1
    add.n   a10, a10, a15
    s8i     a10, a11, 112
    s8i     a12, a11, 108
    srli    a10, a10, 8
    srli    a12, a12, 8
    s8i     a12, a11, 109
    s8i     a10, a11, 113
    srli    a12, a12, 8
    srli    a10, a10, 8
    s8i     a10, a11, 114
    s8i     a12, a11, 110
    srli    a10, a10, 8
    srli    a12, a12, 8
    s8i     a12, a11, 111
    s8i     a10, a11, 115
.Lb_51d659:
    l32i.n  a11, a1, 60
    beqi    a11, -1, .Lb_51d678
    mov.n   a10, a2
    mov.n   a12, a3
    l32i    a14, a1, 72
    movi    a8, 152
    extui   a13, a11, 0, 8
    l32i    a15, a1, 80
    mov.n   a11, a4
    add.n   a15, a15, a8
    call8   wlan_crypto_tkip_mic_check
    beqz    a10, .Lb_51d209
.Lb_51d678:
    or      a10, a2, a2
    or      a11, a3, a3
    call8   ieee80211_decap
    l32i    a9, a1, 48
    mov.n   a7, a10
    extui   a9, a9, 6, 1
    bnez    a9, .Lb_51d209
    mov.n   a10, a2
    call8   txrx_get_rx_snap_hook
    mov.n   a5, a10
    beqz    a10, .Lb_51d20d
    l16ui   a11, a10, 12
    l16ui   a10, a4, 36
    bany    a10, a11, .Lb_51d6a2
    j       .Lb_51d20d
.Lb_51d6a2:
    l16ui   a13, a6, 44
    movi.n  a12, 21
    bltu    a12, a13, .Lb_51d6ad
    j       .Lb_51d20d
.Lb_51d6ad:
    l32i.n  a14, a5, 0
    bnez.n  a14, .Lb_51d6c2
    L32R    a9, lit_503374
    L32R    a8, lit_503844
    L32R    a15, lit_503848
    memw
    l32i.n  a15, a15, 0
    memw
.Lb_51d6c2:
    addi.n  a11, a5, 4
    movi.n  a12, 8
    L32R    a8, lit_5031e8
    l32i.n  a10, a6, 40
    l32i    a8, a8, 200
    addi.n  a10, a10, 14
    callx8  a8
    mov.n   a6, a7
    bnez    a10, .Lb_51d20f
    mov.n   a13, a7
    mov.n   a10, a2
    mov.n   a11, a4
    mov.n   a12, a3
    l32i.n  a8, a5, 0
    l32i    a14, a1, 72
    callx8  a8
    addi.n  a9, a10, 1
    beqz    a9, .Lb_51d209
    addi    a11, a10, -28
    bnez    a11, .Lb_51d20f
    j       .Lb_51d209
.Lb_51d6f6:
    movi    a12, 255
    sub     a12, a9, a12
    bnez    a12, .Lb_51d622
    l32i    a14, a1, 80
    l32i    a8, a14, 116
    l32i    a13, a14, 120
    addi.n  a8, a8, 1
    add.n   a13, a13, a15
    s8i     a13, a14, 120
    s8i     a8, a14, 116
    srli    a13, a13, 8
    srli    a8, a8, 8
    s8i     a8, a14, 117
    s8i     a13, a14, 121
    srli    a8, a8, 8
    srli    a13, a13, 8
    s8i     a13, a14, 122
    s8i     a8, a14, 118
    srli    a13, a13, 8
    srli    a8, a8, 8
    s8i     a8, a14, 119
    s8i     a13, a14, 123
    j       .Lb_51d659
.Lb_51d739:
    movi.n  a10, 2
    bltui   a8, 6, .Lb_51d745
    movi.n  a10, 3
    j       .Lb_51d745
.Lb_51d743:
    movi.n  a10, 0
.Lb_51d745:
    s32i.n  a15, a1, 36
    l32i    a11, a1, 64
    l32i.n  a12, a1, 52
    mov.n   a14, a15
    l32i.n  a7, a1, 48
    movi.n  a8, 64
    and     a7, a7, a8
    s32i.n  a7, a1, 40
    movi.n  a8, 1
    movnez  a7, a8, a7
    mov.n   a13, a7
    call8   pm_rx_data_ind
    l32i.n  a12, a1, 36
    L32R    a5, lit_5031e8
    l32i    a10, a1, 80
    l32i    a8, a5, 88
    l32i    a11, a10, 100
    l32i    a9, a10, 104
    addi.n  a11, a11, 1
    add.n   a9, a9, a12
    s8i     a9, a10, 104
    s8i     a11, a10, 100
    srli    a9, a9, 8
    srli    a11, a11, 8
    s8i     a11, a10, 101
    s8i     a9, a10, 105
    srli    a11, a11, 8
    srli    a9, a9, 8
    s8i     a9, a10, 106
    s8i     a11, a10, 102
    srli    a9, a9, 8
    srli    a11, a11, 8
    s8i     a11, a10, 103
    s8i     a9, a10, 107
    callx8  a8
    l32i.n  a13, a1, 40
    s32i.n  a10, a4, 32
    bnez.n  a13, .Lb_51d7cc
    l8ui    a10, a6, 36
    call8   rc_code_to_index
    mov.n   a12, a10
    l32i    a14, a1, 80
    srli    a15, a10, 8
    srli    a8, a15, 8
    s8i     a8, a14, 150
    s8i     a15, a14, 149
    s8i     a10, a14, 148
    srli    a9, a8, 8
    s8i     a9, a14, 151
    j       .Lb_51d7d2
.Lb_51d7cc:
    l32i    a12, a1, 80
    l32i    a12, a12, 148
.Lb_51d7d2:
    l32i.n  a10, a1, 52
    mov.n   a11, a7
    l32i.n  a13, a1, 36
    call8   btcoex_rx_data_ind
    j       .Lb_51d659
.Lb_51d7de:
    bnez.n  a4, .Lb_51d7ff
    mov.n   a10, a2
    call8   txrx_bss_port_open
    beqz    a10, .Lb_51d209
    l32i    a13, a1, 76
    bnei    a13, 4, .Lb_51d7f3
    addi.n  a11, a7, 4
    j       .Lb_51d7f5
.Lb_51d7f3:
    addi.n  a11, a7, 10
.Lb_51d7f5:
    mov.n   a10, a2
    call8   wlan_ibss_node_setup
    mov.n   a4, a10
    beqz    a10, .Lb_51d209
.Lb_51d7ff:
    L32R    a8, lit_5031e8
    l32i    a8, a8, 88
    callx8  a8
    s32i.n  a10, a4, 32
    j       .Lb_51d2dc
    .size ieee80211_input, . - ieee80211_input

# ---- ieee80211_defrag  (code 0x91d810, data view 0x51d810, 303 bytes)  found by: call
#      module TXRXrx; name confidence high; unicast fragment reassembly (one slot per node at node+0x90)
    .section .text.o51d810, "ax", @progbits
    .balign 4
    .global ieee80211_defrag
    .type ieee80211_defrag, @function
ieee80211_defrag:
    entry   a1, 48
    mov.n   a10, a5
    movi.n  a9, 4
    l32i.n  a8, a4, 0
    movi.n  a11, 0
    l32i.n  a8, a8, 16
    mov.n   a2, a4
    l32i.n  a8, a8, 40
    s32i.n  a8, a1, 4
    l16ui   a4, a8, 22
    l8ui    a8, a8, 1
    extui   a7, a4, 4, 16
    s32i.n  a11, a6, 0
    extui   a4, a4, 0, 4
    and     a5, a8, a9
    bany    a8, a9, .Lb_51d843
    l32i    a12, a3, 144
    bnez.n  a4, .Lb_51d846
    bnez.n  a12, .Lb_51d846
    j       .Lb_51d93d
.Lb_51d841:
    retw.n
.Lb_51d843:
    l32i    a12, a3, 144
.Lb_51d846:
    movi    a14, 144
    movi.n  a15, 1
    beqz    a12, .Lb_51d899
    l32i.n  a13, a12, 16
    l32i.n  a13, a13, 40
    l16ui   a13, a13, 22
    extui   a9, a13, 4, 16
    s32i.n  a9, a1, 0
    bne     a9, a7, .Lb_51d865
    extui   a8, a13, 0, 4
    addi.n  a8, a8, 1
    beq     a4, a8, .Lb_51d899
.Lb_51d865:
    movi.n  a12, 16
    movi    a11, 144
    L32R    a8, lit_5031e8
    add.n   a11, a3, a11
    l32i    a8, a8, 192
    s32i.n  a11, a1, 8
    callx8  a8
    l32i.n  a10, a1, 8
    L32R    a8, lit_5031e8
    movi.n  a11, 0
    l32i    a8, a8, 188
    movi.n  a12, 16
    callx8  a8
    movi    a14, 144
    l32i.n  a9, a1, 0
    movi.n  a15, 1
    beq     a9, a7, .Lb_51d892
    beqz.n  a4, .Lb_51d896
.Lb_51d892:
    s32i.n  a15, a6, 0
    retw.n
.Lb_51d896:
    l32i    a12, a3, 144
.Lb_51d899:
    bnez.n  a12, .Lb_51d8a2
    beqz    a4, .Lb_51d929
    s32i.n  a15, a6, 0
    retw.n
.Lb_51d8a2:
    l32i.n  a13, a2, 0
    l32i.n  a10, a12, 16
    l32i.n  a9, a13, 16
    l32i.n  a10, a10, 40
    l32i.n  a11, a9, 40
    l16ui   a15, a9, 44
    addi    a11, a11, 24
    addi    a15, a15, -24
    s8i     a15, a9, 44
    srli    a8, a11, 8
    s8i     a8, a9, 41
    srli    a15, a15, 8
    s8i     a15, a9, 45
    srli    a8, a8, 8
    s8i     a8, a9, 42
    l16ui   a15, a2, 12
    s8i     a11, a9, 40
    srli    a8, a8, 8
    addi    a15, a15, -24
    s8i     a8, a9, 43
    l32i    a9, a3, 152
    s16i    a15, a2, 12
    s32i.n  a13, a9, 20
    l32i.n  a11, a2, 8
    l16ui   a12, a2, 12
    sub     a11, a11, a13
    l16ui   a13, a3, 156
    beqz.n  a11, .Lb_51d8f0
    l32i.n  a9, a2, 4
.Lb_51d8f0:
    l32i.n  a11, a1, 4
    add.n   a12, a12, a13
    s32i    a9, a3, 148
    l32i.n  a15, a2, 8
    s32i    a15, a3, 152
    s16i    a12, a3, 156
    l16ui   a11, a11, 22
    s16i    a11, a10, 22
    bnez.n  a5, .Lb_51d93b
    mov.n   a10, a2
    movi.n  a12, 16
    L32R    a8, lit_5031e8
    add.n   a11, a3, a14
    l32i    a8, a8, 192
    s32i.n  a11, a1, 8
    callx8  a8
    l32i.n  a10, a1, 8
    L32R    a8, lit_5031e8
    movi.n  a11, 0
    l32i    a8, a8, 188
    movi.n  a12, 16
    callx8  a8
    retw.n
.Lb_51d929:
    beqz    a5, .Lb_51d841
    add.n   a10, a3, a14
    L32R    a8, lit_5031e8
    mov.n   a11, a2
    l32i    a8, a8, 192
    movi.n  a12, 16
    callx8  a8
.Lb_51d93b:
    movi.n  a2, 0
.Lb_51d93d:
    retw.n
    .size ieee80211_defrag, . - ieee80211_defrag

# ---- ieee80211_decap  (code 0x91d940, data view 0x51d940, 315 bytes)  found by: call
#      module TXRXrx; name confidence high; strips the 802.11 header, builds the 802.3 header
    .section .text.o51d940, "ax", @progbits
    .balign 4
    .global ieee80211_decap
    .type ieee80211_decap, @function
ieee80211_decap:
    entry   a1, 64
    movi.n  a2, 0
    mov.n   a10, a1
    movi.n  a12, 24
    l32i.n  a4, a3, 0
    L32R    a5, lit_5031e8
    l32i.n  a4, a4, 16
    l32i    a8, a5, 192
    l32i.n  a11, a4, 40
    callx8  a8
    l16ui   a10, a4, 44
    l32i.n  a6, a4, 40
    addi    a10, a10, -24
    addi    a6, a6, 24
    srli    a12, a6, 8
    extui   a10, a10, 0, 16
    s8i     a10, a4, 44
    s8i     a12, a4, 41
    srli    a13, a10, 8
    s8i     a13, a4, 45
    srli    a12, a12, 8
    s8i     a12, a4, 42
    l16ui   a11, a3, 12
    s8i     a6, a4, 40
    srli    a12, a12, 8
    s8i     a12, a4, 43
    addi    a11, a11, -24
    s16i    a11, a3, 12
    bltui   a10, 8, .Lb_51d9b9
    mov.n   a10, a6
    L32R    a11, lit_50384c
    l32i    a8, a5, 200
    movi.n  a12, 6
    callx8  a8
    beqz.n  a10, .Lb_51d9ae
    mov.n   a10, a6
    L32R    a11, lit_503850
    l32i    a8, a5, 200
    movi.n  a12, 6
    callx8  a8
    bnez.n  a10, .Lb_51d9b1
.Lb_51d9ae:
    l16ui   a2, a6, 6
.Lb_51d9b1:
    l32i.n  a6, a4, 40
    l16ui   a10, a4, 44
    l16ui   a11, a3, 12
.Lb_51d9b9:
    addi    a9, a4, 48
    addi    a6, a6, -14
    bgeu    a6, a9, .Lb_51d9d3
    L32R    a13, lit_503858
    L32R    a14, lit_503854
    L32R    a12, lit_50385c
    memw
    l32i.n  a12, a12, 0
    memw
.Lb_51d9d3:
    s8i     a6, a4, 40
    addi.n  a11, a11, 14
    srli    a12, a6, 8
    addi.n  a15, a10, 14
    s8i     a15, a4, 44
    s8i     a12, a4, 41
    srli    a13, a12, 8
    srli    a8, a15, 8
    s8i     a8, a4, 45
    s8i     a13, a4, 42
    srli    a14, a13, 8
    s8i     a14, a4, 43
    s16i    a11, a3, 12
    l8ui    a9, a1, 1
    extui   a9, a9, 0, 2
    beqz    a9, .Lb_51da44
    addi.n  a10, a9, -1
    beqz    a10, .Lb_51da5f
    beqi    a9, 2, .Lb_51da0e
    bnei    a9, 3, .Lb_51da2a
    retw.n
.Lb_51da0e:
    mov.n   a10, a6
    addi.n  a11, a1, 4
    l32i    a8, a5, 192
    movi.n  a12, 6
    callx8  a8
    addi.n  a10, a6, 6
    addi    a11, a1, 16
    l32i    a8, a5, 192
    movi.n  a12, 6
    callx8  a8
.Lb_51da27:
    l16ui   a11, a3, 12
.Lb_51da2a:
    addi    a9, a11, -14
    extui   a10, a9, 0, 8
    slli    a10, a10, 8
    extui   a9, a9, 8, 8
    or      a9, a9, a10
    s8i     a9, a6, 12
    srli    a10, a9, 8
    s8i     a10, a6, 13
    retw.n
.Lb_51da44:
    mov.n   a10, a6
    addi.n  a11, a1, 4
    l32i    a8, a5, 192
    movi.n  a12, 6
    callx8  a8
    addi.n  a10, a6, 6
    addi.n  a11, a1, 10
    l32i    a8, a5, 192
    movi.n  a12, 6
    callx8  a8
    j       .Lb_51da27
.Lb_51da5f:
    mov.n   a10, a6
    addi    a11, a1, 16
    l32i    a8, a5, 192
    movi.n  a12, 6
    callx8  a8
    addi.n  a10, a6, 6
    addi.n  a11, a1, 10
    l32i    a8, a5, 192
    movi.n  a12, 6
    callx8  a8
    j       .Lb_51da27
    .size ieee80211_decap, . - ieee80211_decap

# ---- cserv_init_contexts  (code 0x91f100, data view 0x51f100, 40 bytes)  found by: call
#      module TXRXrx; name confidence medium; fills the TXRX handler table (tx/rx/beacon/stats)
    .section .text.o51f100, "ax", @progbits
    .balign 4
    .global cserv_init_contexts
    .type cserv_init_contexts, @function
cserv_init_contexts:
    entry   a1, 32
    mov.n   a3, a2
    L32R    a2, lit_5038dc
    mov.n   a10, a2
    call8   co_attach
    s32i.n  a10, a2, 0
    mov.n   a10, a2
    call8   dc_attach
    s32i.n  a10, a2, 4
    mov.n   a10, a2
    call8   ro_ctx_alloc
    s32i.n  a10, a2, 8
    mov.n   a10, a2
    call8   cm_ctx_alloc
    s32i.n  a10, a2, 12
    s32i.n  a3, a2, 16
    retw.n
    .size cserv_init_contexts, . - cserv_init_contexts

# ---- txrx_recv_start  (code 0x91f38c, data view 0x51f38c, 145 bytes)  found by: call
#      module TXRXrx; name confidence high; enables MAC receive, posts the ring, sets filter 7, unmasks interrupt 9
    .section .text.o51f38c, "ax", @progbits
    .balign 4
    .global txrx_recv_start
    .type txrx_recv_start, @function
txrx_recv_start:
    entry   a1, 32
    L32R    a3, lit_50328c
    l32i.n  a8, a3, 0
    l32i    a8, a8, 132
    L32R    a10, lit_50393c
    callx8  a8
    l32i.n  a8, a3, 0
    l32i.n  a8, a8, 16
    movi.n  a10, 1
    callx8  a8
    movi.n  a12, 16
    movi    a13, 212
    L32R    a6, lit_5031e8
    L32R    a5, lit_503900
    movi.n  a7, 0
    mov.n   a11, a7
    l32i.n  a10, a5, 0
    l32i    a8, a6, 188
    s32i    a7, a10, 228
    add.n   a10, a10, a13
    callx8  a8
    l32i.n  a14, a5, 0
    l32i    a14, a14, 204
    mov.n   a11, a14
    mov.n   a4, a14
    beqz.n  a14, .Lb_51f3de
.Lb_51f3cd:
    mov.n   a10, a2
    mov.n   a11, a4
    call8   txrx_rxbuf_init
    l32i.n  a4, a4, 20
    bnez    a4, .Lb_51f3cd
    l32i.n  a11, a5, 0
    l32i    a11, a11, 204
.Lb_51f3de:
    l32i.n  a8, a3, 0
    l32i    a8, a8, 232
    l32i.n  a10, a11, 16
    callx8  a8
    l32i.n  a8, a3, 0
    l32i    a8, a8, 252
    callx8  a8
    l32i.n  a9, a5, 0
    s8i     a7, a9, 232
    l32i.n  a8, a3, 0
    l32i    a8, a8, 236
    movi.n  a10, 7
    callx8  a8
    movi.n  a11, -1
    addmi   a10, a2, 0x1300
    movi.n  a9, 7
    l32i.n  a8, a3, 0
    s32i    a9, a10, 76
    l32i    a8, a8, 0x104
    movi.n  a10, -1
    callx8  a8
    l32i    a8, a6, 120
    movi.n  a10, 9
    callx8  a8
    retw.n
    .size txrx_recv_start, . - txrx_recv_start

# ---- txrx_free_htc_rxchain  (code 0x91f530, data view 0x51f530, 19 bytes)  found by: call
#      module TXRXrx; name confidence high; walks an HTC chain, returns each buffer to the ring
    .section .text.o51f530, "ax", @progbits
    .balign 4
    .global txrx_free_htc_rxchain
    .type txrx_free_htc_rxchain, @function
txrx_free_htc_rxchain:
    entry   a1, 32
    mov.n   a11, a3
.Lb_51f535:
    mov.n   a10, a2
    l32i.n  a3, a11, 0
    call8   txrx_rxbuf_return
    mov.n   a11, a3
    bnez    a3, .Lb_51f535
    retw.n
    .size txrx_free_htc_rxchain, . - txrx_free_htc_rxchain

# ---- txrx_build_pool  (code 0x91f720, data view 0x51f720, 339 bytes)  found by: call
#      module TXRXrx; name confidence high; builds the 21-buffer receive ring, the 10 host-to-chip buffers, the 5 and 11 small-buffer pools, the RM buffer
    .section .text.o51f720, "ax", @progbits
    .balign 4
    .global txrx_build_pool
    .type txrx_build_pool, @function
txrx_build_pool:
    entry   a1, 48
    movi.n  a11, 0
    movi    a12, 0x480
    L32R    a7, lit_503960
    L32R    a3, lit_503964
    L32R    a4, lit_50396c
    L32R    a9, lit_503968
    L32R    a2, lit_503970
    L32R    a8, lit_5031e8
    mov.n   a10, a2
    l32i    a8, a8, 188
    srli    a9, a9, 4
    srli    a4, a4, 4
    srli    a3, a3, 4
    srli    a7, a7, 4
    slli    a7, a7, 4
    slli    a3, a3, 4
    slli    a4, a4, 4
    slli    a9, a9, 4
    s32i.n  a9, a1, 0
    callx8  a8
    movi    a13, 0x238
    movi    a12, 0x329
    movi.n  a10, 21
    L32R    a5, lit_503900
    movi    a11, 204
    l32i.n  a9, a5, 0
    movi.n  a6, 0
    s32i    a6, a9, 204
    add.n   a11, a9, a11
    s32i    a11, a9, 208
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a10, .Lb_51f799
    .end transform
    s32i.n  a3, a2, 16
    add.n   a9, a9, a12
    l8ui    a8, a9, 128
    addi    a14, a2, 20
    addi.n  a8, a8, 1
    s8i     a8, a9, 128
    l32i.n  a9, a5, 0
    add.n   a3, a3, a13
    l32i    a15, a9, 208
    s32i.n  a6, a2, 20
    s32i.n  a2, a15, 0
    s32i    a14, a9, 208
    addi    a2, a2, 24
.Lb_51f799:
    movi.n  a3, 0
.Lb_51f79b:
    s32i.n  a7, a2, 16
    mov.n   a10, a2
    L32R    a11, lit_503648
    movi    a12, 0x62c
    s16i    a12, a2, 8
    l32i.n  a11, a11, 0
    call8   txrx_host_buf_return
    addi    a2, a2, 24
    addi.n  a3, a3, 1
    movi    a13, 0x67c
    add.n   a7, a7, a13
    bnei    a3, 10, .Lb_51f79b
    movi.n  a3, 0
    l32i.n  a15, a5, 0
    movi    a14, 180
    s32i    a6, a15, 180
    add.n   a14, a15, a14
    s32i    a14, a15, 184
.Lb_51f7c9:
    L32R    a10, lit_503974
    l32i.n  a7, a1, 0
    L32R    a8, lit_5031e8
    s32i.n  a7, a2, 16
    l32i    a8, a8, 0x1ac
    mov.n   a11, a7
    callx8  a8
    addi.n  a3, a3, 1
    addi    a11, a2, 20
    l32i.n  a10, a5, 0
    movi    a13, 0x148
    add.n   a7, a7, a13
    s32i.n  a7, a1, 0
    l32i    a12, a10, 184
    s32i.n  a6, a2, 20
    s32i.n  a2, a12, 0
    s32i    a11, a10, 184
    l8ui    a9, a10, 188
    addi    a2, a2, 24
    addi.n  a9, a9, 1
    s8i     a9, a10, 188
    bnei    a3, 5, .Lb_51f7c9
    movi.n  a3, 0
    l32i.n  a15, a5, 0
    movi    a14, 192
    s32i    a6, a15, 192
    add.n   a14, a15, a14
    s32i    a14, a15, 196
.Lb_51f810:
    s32i.n  a4, a2, 16
    L32R    a7, lit_5031e8
    L32R    a10, lit_503978
    l32i    a8, a7, 0x1ac
    mov.n   a11, a4
    callx8  a8
    addi    a4, a4, 120
    movi.n  a9, 11
    addi.n  a3, a3, 1
    l32i.n  a11, a5, 0
    addi    a12, a2, 20
    l32i    a13, a11, 196
    s32i.n  a6, a2, 20
    s32i.n  a2, a13, 0
    s32i    a12, a11, 196
    l8ui    a10, a11, 200
    addi    a2, a2, 24
    addi.n  a10, a10, 1
    s8i     a10, a11, 200
    bne     a3, a9, .Lb_51f810
    movi    a9, 0x224
    l32i    a8, a7, 0x208
    L32R    a10, lit_50397c
    l32i.n  a11, a5, 0
    movi    a12, 0x7b0
    add.n   a11, a11, a12
    srli    a10, a10, 4
    slli    a10, a10, 4
    s32i    a2, a11, 0x200
    s32i    a6, a11, 0x1f8
    s32i.n  a6, a2, 0
    s16i    a9, a2, 8
    s32i.n  a10, a2, 16
    addi    a11, a10, 94
    s32i.n  a11, a2, 4
    movi.n  a10, 31
    callx8  a8
    retw.n
    .size txrx_build_pool, . - txrx_build_pool

# ---- txrx_rxbuf_init  (code 0x91f874, data view 0x51f874, 145 bytes)  found by: call
#      module TXRXrx; name confidence high; inits one receive descriptor and links it onto the MAC ring
    .section .text.o51f874, "ax", @progbits
    .balign 4
    .global txrx_rxbuf_init
    .type txrx_rxbuf_init, @function
txrx_rxbuf_init:
    entry   a1, 32
    mov.n   a10, a3
    L32R    a2, lit_5031e8
    movi.n  a11, 0
    l32i    a8, a2, 188
    movi.n  a12, 16
    callx8  a8
    movi.n  a11, 0
    movi.n  a9, 0
    l32i.n  a3, a3, 16
    movi.n  a15, 0
    s8i     a15, a3, 0
    s8i     a15, a3, 1
    s8i     a15, a3, 2
    s8i     a15, a3, 44
    s8i     a9, a3, 45
    s8i     a11, a3, 3
    addi    a10, a3, 48
    s8i     a10, a3, 4
    movi.n  a11, 44
    s8i     a10, a3, 40
    srli    a12, a10, 8
    s8i     a12, a3, 5
    s8i     a12, a3, 41
    srli    a13, a12, 8
    s8i     a13, a3, 6
    s8i     a13, a3, 42
    srli    a14, a13, 8
    s8i     a14, a3, 43
    l32i.n  a8, a2, 56
    s8i     a14, a3, 7
    callx8  a8
    L32R    a8, lit_50328c
    mov.n   a10, a3
    l32i.n  a8, a8, 0
    movi    a11, 0x208
    l32i    a8, a8, 224
    movi.n  a12, 0
    callx8  a8
    mov.n   a10, a3
    l32i.n  a8, a2, 48
    movi.n  a11, 40
    callx8  a8
    L32R    a4, lit_503900
    l32i.n  a10, a4, 0
    l32i    a10, a10, 228
    beqz.n  a10, .Lb_51f8f5
    beq     a10, a3, .Lb_51f8f5
    s32i.n  a3, a10, 0
.Lb_51f8f5:
    l32i.n  a8, a2, 48
    movi.n  a11, 4
    callx8  a8
    l32i.n  a9, a4, 0
    movi.n  a2, 0
    s32i    a3, a9, 228
    retw.n
    .size txrx_rxbuf_init, . - txrx_rxbuf_init

# ---- txrx_rx_overrun  (code 0x91f908, data view 0x51f908, 46 bytes)  found by: pointer in data
#      module TXRXrx; name confidence high; receive-overrun cause handler; sets the overrun flag, disables the cause, coexistence bit
    .section .text.o51f908, "ax", @progbits
    .balign 4
    .global txrx_rx_overrun
    .type txrx_rx_overrun, @function
txrx_rx_overrun:
    entry   a1, 32
    L32R    a11, lit_503900
    L32R    a12, lit_503980
    l32i.n  a11, a11, 0
    add.n   a11, a11, a12
    l8ui    a8, a11, 128
    bnez.n  a8, .Lb_51f932
    L32R    a8, lit_50328c
    movi.n  a9, 1
    s8i     a9, a11, 128
    l32i.n  a8, a8, 0
    l32i    a8, a8, 128
    L32R    a10, lit_503438
    callx8  a8
    movi.n  a10, 1
    call8   btcoex_set_rx_overrun
.Lb_51f932:
    movi.n  a2, 0
    retw.n
    .size txrx_rx_overrun, . - txrx_rx_overrun

# ---- txrx_recv_handler  (code 0x91f938, data view 0x51f938, 535 bytes)  found by: call, pointer in data
#      module TXRXrx; name confidence high; cause-4 handler; assembles finished frames off the ring, accounts errors, calls ieee80211_input
    .section .text.o51f938, "ax", @progbits
    .balign 4
    .global txrx_recv_handler
    .type txrx_recv_handler, @function
txrx_recv_handler:
    entry   a1, 48
    L32R    a5, lit_503854
    movi    a4, 0x329
    s32i.n  a2, a1, 4
    L32R    a3, lit_503900
    movi    a2, 204
.Lb_51f949:
    l32i.n  a14, a3, 0
    l32i    a12, a14, 204
    beqz    a12, .Lb_51faff
.Lb_51f951:
    mov.n   a7, a12
    movi.n  a11, 40
    L32R    a8, lit_5031e8
    l32i.n  a6, a12, 16
    l32i.n  a8, a8, 56
    mov.n   a10, a6
    callx8  a8
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 220
    mov.n   a10, a6
    callx8  a8
    addi    a11, a10, -15
    beqz    a11, .Lb_51fafd
    l32i.n  a14, a3, 0
    addi    a15, a6, 48
    srli    a8, a15, 8
    l32i    a13, a14, 220
    srli    a9, a8, 8
    l32i    a12, a14, 212
    srli    a11, a9, 8
    bnez.n  a12, .Lb_51f98f
    s32i    a7, a14, 212
    mov.n   a12, a7
.Lb_51f98f:
    movnez  a12, a13, a13
    s32i    a7, a14, 220
    l16ui   a13, a6, 28
    s32i    a12, a14, 216
    s8i     a15, a6, 40
    s8i     a8, a6, 41
    s8i     a9, a6, 42
    s8i     a11, a6, 43
    l32i.n  a12, a7, 20
    s8i     a13, a6, 44
    srli    a13, a13, 8
    s8i     a13, a6, 45
    beqz    a12, .Lb_51faf7
    beqi    a10, 16, .Lb_51f951
.Lb_51f9b8:
    l32i.n  a14, a3, 0
    movi.n  a15, 0
    l32i    a13, a14, 220
    l32i    a12, a14, 212
    l32i.n  a11, a13, 16
    s16i    a15, a14, 224
    beq     a13, a12, .Lb_51fa09
.Lb_51f9ca:
    bnez.n  a12, .Lb_51f9da
    memw
    addmi   a8, a5, 0x100
    addi    a8, a8, 125
    l32i.n  a8, a8, 36
    memw
.Lb_51f9da:
    l32i.n  a10, a12, 16
    l32i.n  a14, a3, 0
    l32i.n  a12, a12, 20
    l16ui   a15, a14, 224
    l32i    a9, a14, 204
    l16ui   a10, a10, 28
    l32i.n  a9, a9, 20
    add.n   a10, a10, a15
    s32i    a9, a14, 204
    s16i    a10, a14, 224
    bnez.n  a9, .Lb_51f9fa
    add.n   a15, a14, a2
    s32i    a15, a14, 208
.Lb_51f9fa:
    add.n   a9, a14, a4
    l8ui    a8, a9, 128
    addi.n  a8, a8, -1
    s8i     a8, a9, 128
    bne     a13, a12, .Lb_51f9ca
    l32i.n  a14, a3, 0
.Lb_51fa09:
    l32i    a9, a14, 204
    add     a15, a14, a4
    l32i    a9, a9, 20
    s32i    a9, a14, 204
    bnez    a9, .Lb_51fa1d
    add.n   a10, a14, a2
    s32i    a10, a14, 208
.Lb_51fa1d:
    l8ui    a13, a15, 128
    addi.n  a13, a13, -1
    s8i     a13, a15, 128
    bnez.n  a12, .Lb_51fa35
    memw
    addmi   a14, a5, 0x200
    addi    a14, a14, 125
    l32i.n  a14, a14, 36
    memw
.Lb_51fa35:
    l32i.n  a8, a3, 0
    l32i.n  a15, a12, 16
    l16ui   a9, a8, 224
    l16ui   a15, a15, 28
    l32i.n  a10, a1, 4
    add.n   a15, a15, a9
    s16i    a15, a8, 224
    call8   txrx_rx_account
    l32i.n  a14, a3, 0
    bnez    a10, .Lb_51faea
    l16ui   a7, a14, 224
    movi.n  a8, 19
    bltu    a8, a7, .Lb_51fa59
    j       .Lb_51faea
.Lb_51fa59:
    movi.n  a9, 1
    l32i    a12, a14, 216
    l32i    a10, a14, 212
    l32i    a13, a14, 220
    bnez.n  a10, .Lb_51fa6d
    bnez.n  a13, .Lb_51fa6d
    movi.n  a11, 0
    moveqz  a9, a11, a12
.Lb_51fa6d:
    bnez.n  a9, .Lb_51fa80
    memw
    L32R    a15, lit_503388
    L32R    a15, lit_50338c
    L32R    a15, lit_503984
    l32i.n  a15, a15, 0
    memw
.Lb_51fa80:
    l32i.n  a15, a13, 16
    l16ui   a11, a15, 44
    bltui   a11, 4, .Lb_51fa8b
    j       .Lb_51fb15
.Lb_51fa8b:
    l32i.n  a12, a12, 16
    l16ui   a8, a12, 44
    movi.n  a13, 0
    add.n   a11, a11, a8
    addi    a9, a11, -4
    bge     a8, a9, .Lb_51faab
    memw
    L32R    a10, lit_503388
    L32R    a10, lit_50338c
    L32R    a10, lit_503988
    l32i.n  a10, a10, 0
    memw
.Lb_51faab:
    addi    a8, a11, -4
    movi    a9, 0
    s32i    a9, a1, 0
    s8i     a8, a12, 44
    srli    a8, a8, 8
    s8i     a8, a12, 45
    s8i     a13, a15, 44
.Lb_51fac0:
    l32i    a10, a1, 4
    addi    a13, a7, -4
    l32i.n  a8, a1, 0
    movi    a11, 212
    add.n   a11, a14, a11
    s8i     a8, a15, 45
    s16i    a13, a14, 224
    l8ui    a12, a6, 34
    l16ui   a13, a6, 30
    slli    a12, a12, 24
    srai    a12, a12, 24
    call8   ieee80211_input
    beqi    a10, 10, .Lb_51fb38
    beqi    a10, 8, .Lb_51fb38
    l32i.n  a14, a3, 0
.Lb_51faea:
    l32i.n  a10, a1, 4
    movi    a11, 212
    add.n   a11, a14, a11
    call8   txrx_free_rxchain
    j       .Lb_51f949
.Lb_51faf7:
    addi    a12, a10, -16
    bnez    a12, .Lb_51f9b8
.Lb_51fafd:
    l32i.n  a14, a3, 0
.Lb_51faff:
    movi.n  a11, 0
    movi.n  a12, 16
    L32R    a8, lit_5031e8
    movi    a10, 212
    l32i    a8, a8, 188
    add.n   a10, a14, a10
    callx8  a8
    movi.n  a2, 0
    retw.n
.Lb_51fb15:
    addi    a12, a11, -4
    srli    a13, a12, 8
    bge     a11, a12, .Lb_51fb30
    memw
    L32R    a11, lit_503388
    L32R    a11, lit_50338c
    L32R    a11, lit_503384
    l32i    a11, a11, 84
    memw
.Lb_51fb30:
    s8i     a12, a15, 44
    s32i.n  a13, a1, 0
    j       .Lb_51fac0
.Lb_51fb38:
    movi.n  a11, 0
    movi.n  a12, 16
    movi    a13, 212
    L32R    a8, lit_5031e8
    l32i.n  a10, a3, 0
    l32i    a8, a8, 188
    add.n   a10, a10, a13
    callx8  a8
    j       .Lb_51f949
    .size txrx_recv_handler, . - txrx_recv_handler

# ---- txrx_rx_account  (code 0x91fb50, data view 0x51fb50, 228 bytes)  found by: call
#      module TXRXrx; name confidence high; receive error/good accounting into the statistics block
    .section .text.o51fb50, "ax", @progbits
    .balign 4
    .global txrx_rx_account
    .type txrx_rx_account, @function
txrx_rx_account:
    entry   a1, 32
    l8ui    a10, a3, 32
    L32R    a7, lit_503900
    movi    a5, 212
    l32i.n  a15, a7, 0
    movi    a4, 152
    add.n   a4, a15, a4
    add.n   a5, a15, a5
    bnez.n  a10, .Lb_51fba2
    movi.n  a2, 0
    l32i    a10, a15, 96
    l32i    a9, a15, 92
    l16ui   a8, a15, 224
    addi.n  a9, a9, 1
    s8i     a9, a15, 92
    add.n   a8, a8, a10
    s8i     a8, a15, 96
    srli    a9, a9, 8
    s8i     a9, a15, 93
    srli    a8, a8, 8
    s8i     a8, a15, 97
    srli    a9, a9, 8
    s8i     a9, a15, 94
    srli    a8, a8, 8
    s8i     a8, a15, 98
    srli    a9, a9, 8
    s8i     a9, a15, 95
    srli    a8, a8, 8
    s8i     a8, a15, 99
    retw.n
.Lb_51fba2:
    l32i    a11, a15, 128
    movi.n  a6, 23
    addi.n  a11, a11, 1
    s8i     a11, a15, 128
    srli    a12, a11, 8
    s8i     a12, a15, 129
    srli    a13, a12, 8
    srli    a14, a13, 8
    s8i     a13, a15, 130
    s8i     a14, a15, 131
    movi.n  a14, 40
    and     a13, a10, a14
    bbci    a10, 0, .Lb_51fbe0
    l32i    a12, a15, 132
    addi.n  a12, a12, 1
    s8i     a12, a15, 132
    srli    a12, a12, 8
    s8i     a12, a15, 133
    srli    a12, a12, 8
    s8i     a12, a15, 134
    srli    a12, a12, 8
    s8i     a12, a15, 135
.Lb_51fbe0:
    bnone   a10, a14, .Lb_51fbfe
    l16ui   a8, a15, 224
    bgeu    a6, a8, .Lb_51fbfe
    addi    a14, a15, 92
    l32i    a11, a15, 212
    mov.n   a10, a2
    l32i.n  a11, a11, 16
    l8ui    a12, a3, 35
    l32i.n  a11, a11, 40
    call8   wlan_rx_decrypt_error
    l8ui    a10, a3, 32
.Lb_51fbfe:
    bbci    a10, 4, .Lb_51fc30
    l32i.n  a12, a7, 0
    l32i.n  a14, a4, 0
    l16ui   a12, a12, 224
    addi.n  a14, a14, 1
    srli    a13, a14, 8
    s8i     a13, a4, 1
    s8i     a14, a4, 0
    srli    a13, a13, 8
    s8i     a13, a4, 2
    srli    a13, a13, 8
    s8i     a13, a4, 3
    bgeu    a6, a12, .Lb_51fc30
    l32i.n  a11, a5, 0
    mov.n   a10, a2
    l32i.n  a11, a11, 16
    l8ui    a12, a3, 35
    l32i.n  a11, a11, 40
    call8   wlan_tkip_mic_failure
.Lb_51fc30:
    movi.n  a2, -1
    retw.n
    .size txrx_rx_account, . - txrx_rx_account

# ---- txrx_free_rxchain  (code 0x91fc34, data view 0x51fc34, 65 bytes)  found by: call
#      module TXRXrx; name confidence high; returns every buffer of a frame chain to the ring
    .section .text.o51fc34, "ax", @progbits
    .balign 4
    .global txrx_free_rxchain
    .type txrx_free_rxchain, @function
txrx_free_rxchain:
    entry   a1, 32
    l32i.n  a11, a3, 0
    bnez.n  a11, .Lb_51fc4c
    L32R    a10, lit_503420
    L32R    a9, lit_503424
    L32R    a8, lit_50398c
    memw
    l32i.n  a8, a8, 0
    memw
.Lb_51fc4c:
    l32i.n  a12, a3, 8
    beq     a12, a11, .Lb_51fc5f
.Lb_51fc51:
    l32i.n  a4, a11, 20
    mov.n   a10, a2
    call8   txrx_rxbuf_return
    l32i.n  a13, a3, 8
    mov.n   a11, a4
    bne     a13, a4, .Lb_51fc51
.Lb_51fc5f:
    mov.n   a10, a2
    call8   txrx_rxbuf_return
    mov.n   a10, a3
    L32R    a8, lit_5031e8
    movi.n  a11, 0
    l32i    a8, a8, 188
    movi.n  a12, 16
    callx8  a8
    retw.n
    .size txrx_free_rxchain, . - txrx_free_rxchain

# ---- txrx_rxbuf_return  (code 0x91fc78, data view 0x51fc78, 246 bytes)  found by: call
#      module TXRXrx; name confidence high; returns one buffer to the ring, re-arms the MAC receiver, handles the recycle wait and overrun re-enable
    .section .text.o51fc78, "ax", @progbits
    .balign 4
    .global txrx_rxbuf_return
    .type txrx_rxbuf_return, @function
txrx_rxbuf_return:
    entry   a1, 48
    L32R    a4, lit_503900
    movi.n  a7, 0
    l32i.n  a12, a4, 0
    addi    a5, a3, 20
    l32i    a8, a12, 204
    movi.n  a6, 0
    beqz    a8, .Lb_51fcff
    s32i.n  a7, a1, 0
.Lb_51fc8f:
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 228
    callx8  a8
    l32i.n  a9, a3, 16
    l32i.n  a12, a4, 0
    bne     a9, a10, .Lb_51fcd1
    l8ui    a12, a12, 232
    bnez.n  a12, .Lb_51fcd1
    bnez.n  a6, .Lb_51fcb1
    movi.n  a6, 1
    movi.n  a10, 2
    movi.n  a11, 3
    call8   pm_set_powermode
.Lb_51fcb1:
    l32i.n  a14, a1, 0
    movi    a13, 0x3e8
    addi.n  a14, a14, 1
    s32i.n  a14, a1, 0
    bgeu    a13, a14, .Lb_51fc8f
    memw
    L32R    a15, lit_50339c
    L32R    a15, lit_5035b4
    L32R    a15, lit_503990
    l32i.n  a15, a15, 0
    memw
    j       .Lb_51fc8f
.Lb_51fcd1:
    beqz.n  a6, .Lb_51fcda
    movi.n  a10, 1
    movi.n  a11, 3
    call8   pm_set_powermode
.Lb_51fcda:
    l32i.n  a11, a4, 0
    movi    a6, 0x329
    add.n   a11, a11, a6
    l8ui    a10, a11, 128
    addi.n  a10, a10, 1
    s8i     a10, a11, 128
    mov.n   a10, a2
    l32i.n  a8, a4, 0
    mov.n   a11, a3
    l32i    a9, a8, 208
    s32i.n  a7, a3, 20
    s32i.n  a3, a9, 0
    s32i    a5, a8, 208
    call8   txrx_rxbuf_init
    j       .Lb_51fd2c
.Lb_51fcff:
    movi    a6, 0x329
    add.n   a15, a12, a6
    l8ui    a14, a15, 128
    mov.n   a10, a2
    addi.n  a14, a14, 1
    s8i     a14, a15, 128
    l32i.n  a12, a4, 0
    mov.n   a11, a3
    l32i    a13, a12, 208
    s32i.n  a7, a3, 20
    s32i.n  a3, a13, 0
    s32i    a5, a12, 208
    call8   txrx_rxbuf_init
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 232
    l32i.n  a10, a3, 16
    callx8  a8
.Lb_51fd2c:
    L32R    a3, lit_503980
    l32i.n  a12, a4, 0
    add.n   a9, a12, a3
    l8ui    a9, a9, 128
    add.n   a10, a12, a6
    beqz.n  a9, .Lb_51fd5c
    l8ui    a10, a10, 128
    bltui   a10, 6, .Lb_51fd5c
    movi.n  a10, 0
    call8   btcoex_set_rx_overrun
    l32i.n  a9, a4, 0
    L32R    a2, lit_50328c
    add.n   a9, a9, a3
    s8i     a7, a9, 128
    l32i.n  a8, a2, 0
    l32i    a8, a8, 132
    L32R    a10, lit_503438
    callx8  a8
    l32i.n  a12, a4, 0
.Lb_51fd5c:
    l8ui    a10, a12, 232
    bnez.n  a10, .Lb_51fd6c
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 248
    callx8  a8
.Lb_51fd6c:
    retw.n
    .size txrx_rxbuf_return, . - txrx_rxbuf_return

# ---- txrx_deliver_to_host  (code 0x91fd70, data view 0x51fd70, 334 bytes)  found by: call
#      module TXRXrx; name confidence high; prepends the 2-byte data header, builds the HTC chain, WOW gate, htc_send_msg
    .section .text.o51fd70, "ax", @progbits
    .balign 4
    .global txrx_deliver_to_host
    .type txrx_deliver_to_host, @function
txrx_deliver_to_host:
    entry   a1, 48
    l32i.n  a7, a4, 0
    s32i.n  a3, a1, 4
    mov.n   a12, a6
    mov.n   a11, a2
    movi.n  a6, 0
    movi.n  a2, 0
    s32i.n  a11, a1, 0
    extui   a3, a5, 0, 3
    l32i.n  a13, a7, 16
    slli    a11, a3, 2
    l32i.n  a14, a13, 40
    addi    a8, a13, 48
    addi    a14, a14, -2
    bgeu    a14, a8, .Lb_51fd9f
    L32R    a8, lit_503994
    memw
    l32i.n  a8, a8, 20
    memw
.Lb_51fd9f:
    s8i     a14, a13, 40
    srli    a8, a14, 8
    l16ui   a15, a13, 44
    s8i     a8, a13, 41
    srli    a8, a8, 8
    addi.n  a15, a15, 2
    s8i     a15, a13, 44
    s8i     a8, a13, 42
    srli    a15, a15, 8
    srli    a8, a8, 8
    s8i     a8, a13, 43
    s8i     a15, a13, 45
    s8i     a11, a14, 1
    l32i.n  a10, a13, 40
    s8i     a12, a10, 0
    l32i.n  a14, a4, 8
    movi.n  a12, 0
    sub     a9, a14, a7
    beqz    a9, .Lb_51fe25
    mov.n   a11, a7
.Lb_51fdd6:
    l16ui   a9, a13, 44
    l32i.n  a5, a7, 20
    beqz.n  a9, .Lb_51fdf8
    mov.n   a2, a7
    mov.n   a6, a7
    addi    a15, a13, 48
    l32i.n  a10, a13, 40
    s16i    a9, a7, 8
    s32i.n  a10, a7, 4
    s32i.n  a5, a7, 0
    sub     a15, a10, a15
    s16i    a15, a7, 12
    mov.n   a7, a5
    j       .Lb_51fe1e
.Lb_51fdf8:
    bnez.n  a6, .Lb_51fe0b
    memw
    L32R    a8, lit_503720
    L32R    a8, lit_503998
    L32R    a8, lit_50399c
    l32i.n  a8, a8, 0
    memw
.Lb_51fe0b:
    mov.n   a7, a5
    l32i.n  a10, a1, 0
    s32i.n  a5, a6, 20
    s32i.n  a5, a6, 0
    movi.n  a9, 0
    s32i.n  a9, a11, 20
    call8   txrx_rxbuf_return
    movi.n  a12, 0
    l32i.n  a14, a4, 8
.Lb_51fe1e:
    l32i.n  a13, a5, 16
    mov.n   a11, a7
    bne     a14, a5, .Lb_51fdd6
.Lb_51fe25:
    l16ui   a9, a13, 44
    l32i.n  a5, a1, 4
    beqz.n  a9, .Lb_51fe41
    addi    a11, a13, 48
    l32i.n  a10, a13, 40
    s32i.n  a10, a7, 4
    s16i    a9, a7, 8
    s32i.n  a12, a7, 0
    sub     a11, a10, a11
    s16i    a11, a7, 12
    j       .Lb_51fe4e
.Lb_51fe41:
    s32i.n  a12, a2, 0
    s32i.n  a12, a2, 20
    l32i.n  a10, a1, 0
    mov.n   a11, a7
    call8   txrx_rxbuf_return
    s32i.n  a2, a4, 8
.Lb_51fe4e:
    movi.n  a11, 22
    l32i.n  a7, a4, 0
    L32R    a6, lit_5031e8
    l32i.n  a10, a7, 4
    l32i.n  a8, a6, 48
    addi    a10, a10, -6
    callx8  a8
    l16ui   a12, a4, 12
    movi    a11, 0x600
    beqz.n  a3, .Lb_51fe79
    bgeui   a3, 3, .Lb_51fe6f
    movi.n  a2, 1
    j       .Lb_51fe7b
.Lb_51fe6f:
    movi.n  a2, 2
    bltui   a3, 6, .Lb_51fe7b
    movi.n  a2, 3
    j       .Lb_51fe7b
.Lb_51fe79:
    movi.n  a2, 0
.Lb_51fe7b:
    addi.n  a12, a12, 8
    bgeu    a11, a12, .Lb_51fe91
    L32R    a14, lit_5039a4
    L32R    a15, lit_5039a0
    L32R    a13, lit_5039a8
    memw
    l32i.n  a13, a13, 0
    memw
.Lb_51fe91:
    mov.n   a10, a5
    mov.n   a11, a4
    call8   wow_rx_gate
    beqz.n  a10, .Lb_51feba
    l32i.n  a11, a4, 0
    l32i    a8, a6, 0x1fc
    L32R    a13, lit_503648
    l16ui   a12, a7, 12
    extui   a10, a2, 0, 8
    addi    a12, a12, -6
    addx4   a10, a10, a13
    s16i    a12, a7, 12
    l32i.n  a10, a10, 0
    callx8  a8
    movi.n  a2, 10
    retw.n
.Lb_51feba:
    movi.n  a2, -1
    retw.n
    .size txrx_deliver_to_host, . - txrx_deliver_to_host

# ---- txrx_recv_stop  (code 0x9213dc, data view 0x5213dc, 58 bytes)  found by: call
#      module TXRXrx; name confidence high; saves the filter, stops receive DMA and the receive block, sets the stop flag
    .section .text.o5213dc, "ax", @progbits
    .balign 4
    .global txrx_recv_stop
    .type txrx_recv_stop, @function
txrx_recv_stop:
    entry   a1, 32
    L32R    a3, lit_50328c
    l32i.n  a8, a3, 0
    l32i    a8, a8, 240
    callx8  a8
    addmi   a9, a2, 0x1300
    l32i.n  a8, a3, 0
    s32i    a10, a9, 76
    l32i    a8, a8, 236
    movi.n  a10, 0
    callx8  a8
    l32i.n  a8, a3, 0
    l32i    a8, a8, 0x100
    callx8  a8
    l32i.n  a8, a3, 0
    l32i    a8, a8, 244
    callx8  a8
    L32R    a10, lit_503900
    l32i.n  a10, a10, 0
    movi.n  a9, 1
    s8i     a9, a10, 232
    retw.n
    .size txrx_recv_stop, . - txrx_recv_stop

# ---- txrx_recv_restart  (code 0x921418, data view 0x521418, 65 bytes)  found by: call
#      module TXRXrx; name confidence high; clears the stop flag, re-posts the ring, restores the filter
    .section .text.o521418, "ax", @progbits
    .balign 4
    .global txrx_recv_restart
    .type txrx_recv_restart, @function
txrx_recv_restart:
    entry   a1, 32
    L32R    a11, lit_503900
    l32i.n  a13, a11, 0
    movi.n  a12, 0
    s8i     a12, a13, 232
    l32i.n  a11, a11, 0
    l32i    a11, a11, 204
    L32R    a3, lit_50328c
    beqz.n  a11, .Lb_521441
    l32i.n  a8, a3, 0
    l32i    a8, a8, 232
    l32i.n  a10, a11, 16
    callx8  a8
    l32i.n  a8, a3, 0
    l32i    a8, a8, 248
    callx8  a8
.Lb_521441:
    l32i.n  a8, a3, 0
    l32i    a8, a8, 252
    callx8  a8
    l32i.n  a8, a3, 0
    addmi   a10, a2, 0x1300
    l32i    a8, a8, 236
    l32i    a10, a10, 76
    callx8  a8
    retw.n
    .size txrx_recv_restart, . - txrx_recv_restart

# ---- txrx_change_channel  (code 0x92145c, data view 0x52145c, 136 bytes)  found by: call
#      module TXRXrx; name confidence high; stop receive, drain, change channel, restart receive
    .section .text.o52145c, "ax", @progbits
    .balign 4
    .global txrx_change_channel
    .type txrx_change_channel, @function
txrx_change_channel:
    entry   a1, 48
    L32R    a6, lit_503900
    mov.n   a10, a2
    l32i.n  a5, a6, 0
    movi    a8, 0x6ec
    add.n   a5, a5, a8
    call8   txrx_recv_stop
    mov.n   a10, a2
    call8   txrx_recv_handler
    movi.n  a9, 31
    l32i    a10, a2, 0x18c
    movi.n  a11, 15
    addi.n  a10, a10, -1
    moveqz  a11, a9, a10
    mov.n   a10, a2
    call8   txrx_flush_txqs
    movi.n  a10, 1
    l16ui   a11, a3, 0
    call8   btcoex_channel_change_hook
    mov.n   a12, a4
    L32R    a8, lit_50328c
    mov.n   a10, a3
    l32i.n  a8, a8, 0
    movi.n  a11, 1
    l32i    a8, a8, 0x12c
    mov.n   a13, a1
    callx8  a8
    movi.n  a10, 0
    l16ui   a11, a3, 0
    call8   btcoex_channel_change_hook
    mov.n   a10, a2
    call8   txrx_recv_restart
    mov.n   a10, a2
    l8ui    a11, a3, 3
    call8   rc_set_mode
    l16ui   a10, a3, 0
    l8ui    a9, a5, 4
    s16i    a10, a5, 28
    beqz.n  a9, .Lb_5214e2
    movi    a2, 0x6f4
    L32R    a3, lit_5031e8
    l32i.n  a10, a6, 0
    l32i    a8, a3, 0x138
    add.n   a10, a10, a2
    callx8  a8
    movi.n  a11, 0
    movi.n  a12, 0
    movi.n  a13, 2
    s8i     a13, a5, 4
    l32i.n  a10, a6, 0
    l32i    a8, a3, 0x134
    add.n   a10, a10, a2
    callx8  a8
.Lb_5214e2:
    retw.n
    .size txrx_change_channel, . - txrx_change_channel

# ---- txrx_is_busy  (code 0x9217d8, data view 0x5217d8, 32 bytes)  found by: call
#      module TXRXrx; name confidence high; idle test for power save: tx queues empty and >20 receive buffers on the ring
    .section .text.o5217d8, "ax", @progbits
    .balign 4
    .global txrx_is_busy
    .type txrx_is_busy, @function
txrx_is_busy:
    entry   a1, 32
    movi.n  a10, 15
    call8   txrx_hw_txq_all_empty
    movi.n  a2, 1
    beqz.n  a10, .Lb_5217f6
    L32R    a9, lit_503900
    l32i.n  a9, a9, 0
    addmi   a9, a9, 0x300
    l8ui    a9, a9, 169
    movi.n  a8, 20
    bgeu    a8, a9, .Lb_5217f6
    movi.n  a2, 0
.Lb_5217f6:
    retw.n
    .size txrx_is_busy, . - txrx_is_busy

# ---- txrx_mcast_match  (code 0x921814, data view 0x521814, 56 bytes)  found by: call
#      module TXRXrx; name confidence medium; matches a group address against the up-to-4-entry multicast list
    .section .text.o521814, "ax", @progbits
    .balign 4
    .global txrx_mcast_match
    .type txrx_mcast_match, @function
txrx_mcast_match:
    entry   a1, 32
    L32R    a9, lit_503900
    L32R    a6, lit_5031e8
    l8ui    a8, a9, 4
    addi.n  a3, a9, 4
    beqz.n  a8, .Lb_521848
    addi.n  a4, a9, 6
    addi    a5, a9, 32
.Lb_521829:
    l8ui    a9, a3, 1
    bnei    a9, 1, .Lb_52183d
    mov.n   a10, a4
    mov.n   a11, a2
    l32i    a8, a6, 200
    movi.n  a12, 6
    callx8  a8
    beqz.n  a10, .Lb_521848
.Lb_52183d:
    addi.n  a4, a4, 7
    addi.n  a3, a3, 7
    bne     a3, a5, .Lb_521829
    movi.n  a2, 0
    retw.n
.Lb_521848:
    movi.n  a2, 1
    retw.n
    .size txrx_mcast_match, . - txrx_mcast_match
