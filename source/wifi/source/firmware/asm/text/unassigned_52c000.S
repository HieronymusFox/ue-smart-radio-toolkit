# unassigned_52c000.S - functions with no module yet, stock addresses 0x52c000..+0x4000; one section per function (.text.o<stock address>), placed by athwlan.ld

# ---- ccx_rm_beacon_meas_active  (code 0x92c2b8, data view 0x52c2b8, 13 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52c2b8, "ax", @progbits
    .balign 4
    .global ccx_rm_beacon_meas_active
    .type ccx_rm_beacon_meas_active, @function
ccx_rm_beacon_meas_active:
    entry   a1, 32
    addmi   a2, a2, 0x1300
    l32i.n  a2, a2, 28
    l32i    a2, a2, 0x12c
    retw.n
    .size ccx_rm_beacon_meas_active, . - ccx_rm_beacon_meas_active

# ---- ccx_rm_record_beacon  (code 0x92c2c8, data view 0x52c2c8, 281 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52c2c8, "ax", @progbits
    .balign 4
    .global ccx_rm_record_beacon
    .type ccx_rm_record_beacon, @function
ccx_rm_record_beacon:
    entry   a1, 48
    l32i.n  a6, a3, 16
    L32R    a9, lit_50336c
    l32i.n  a6, a6, 40
    add.n   a9, a2, a9
    l32i    a7, a9, 112
    l32i    a9, a9, 0x388
    l8ui    a8, a7, 24
    addi    a2, a9, 28
    extui   a8, a8, 0, 1
    beqz    a8, .Lb_52c3b0
    L32R    a8, lit_50328c
    l8ui    a9, a6, 21
    l32i.n  a8, a8, 0
    extui   a9, a9, 0, 2
    l32i.n  a8, a8, 44
    s32i.n  a9, a1, 0
    callx8  a8
    srli    a12, a10, 8
    l32i.n  a11, a4, 4
    L32R    a3, lit_5031e8
    l32i.n  a13, a1, 0
    movi.n  a14, 86
    mull    a13, a13, a14
    l32i    a8, a3, 192
    add.n   a2, a2, a13
    addmi   a13, a2, 0x100
    s8i     a10, a13, 45
    s8i     a12, a13, 46
    movi    a10, 0x131
    srli    a12, a12, 8
    s8i     a12, a13, 47
    add.n   a10, a2, a10
    srli    a12, a12, 8
    s8i     a12, a13, 48
    movi.n  a12, 8
    callx8  a8
    movi.n  a12, 34
    l32i.n  a11, a4, 8
    l32i    a8, a3, 192
    addmi   a13, a2, 0x100
    l16ui   a14, a4, 46
    movi    a10, 0x13d
    add.n   a10, a2, a10
    s8i     a14, a13, 57
    srli    a14, a14, 8
    s8i     a14, a13, 58
    l16ui   a9, a4, 44
    s8i     a9, a13, 59
    srli    a9, a9, 8
    s8i     a9, a13, 60
    callx8  a8
    addi    a11, a6, 16
    movi.n  a12, 6
    movi    a10, 0x127
    l32i    a8, a3, 192
    add.n   a10, a2, a10
    callx8  a8
    movi.n  a12, 10
    L32R    a13, lit_5041b4
    movi    a11, 166
    add.n   a11, a2, a11
    s8i     a5, a11, 128
    l32i.n  a9, a7, 8
    movi    a10, 0x165
    l16ui   a9, a9, 4
    add.n   a10, a2, a10
    extui   a9, a9, 0, 2
    add.n   a9, a9, a13
    l8ui    a9, a9, 0
    s8i     a9, a11, 127
    l32i    a8, a3, 192
    l32i.n  a11, a4, 12
    callx8  a8
    l32i.n  a11, a4, 48
    movi.n  a12, 6
    movi    a10, 0x15f
    l32i    a8, a3, 192
    add.n   a10, a2, a10
    callx8  a8
    movi.n  a12, 0
    movi    a9, 247
    l16ui   a10, a4, 0
    add.n   a9, a2, a9
    bnez.n  a10, .Lb_52c3b2
    s8i     a12, a9, 128
    j       .Lb_52c3c5
.Lb_52c3b0:
    retw.n
.Lb_52c3b2:
    s8i     a10, a9, 130
    movi.n  a11, 2
    srli    a13, a10, 8
    movi.n  a14, 3
    s8i     a14, a9, 128
    s8i     a13, a9, 131
    s8i     a11, a9, 129
.Lb_52c3c5:
    l32i    a11, a4, 76
    beqz.n  a11, .Lb_52c3d9
    movi.n  a12, 8
    movi    a10, 0x16f
    l32i    a8, a3, 192
    add.n   a10, a2, a10
    callx8  a8
    retw.n
.Lb_52c3d9:
    addmi   a11, a2, 0x100
    s8i     a12, a11, 111
    retw.n
    .size ccx_rm_record_beacon, . - ccx_rm_record_beacon

# ---- ccx_rm_beacon_meas_start  (code 0x92c3e4, data view 0x52c3e4, 59 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52c3e4, "ax", @progbits
    .balign 4
    .global ccx_rm_beacon_meas_start
    .type ccx_rm_beacon_meas_start, @function
ccx_rm_beacon_meas_start:
    entry   a1, 32
    movi    a12, 0x158
    L32R    a8, lit_5031e8
    movi.n  a11, 1
    movi    a10, 0x125
    add.n   a10, a3, a10
    s32i    a11, a3, 0x110
    l32i    a8, a8, 188
    movi.n  a11, 0
    callx8  a8
    movi.n  a10, 2
    call8   pm_set_all_beacon_policy
    l8ui    a12, a4, 9
    bnei    a12, 1, .Lb_52c41d
    mov.n   a10, a2
    movi.n  a14, 0
    movi.n  a15, 0
    L32R    a12, lit_5041b8
    movi    a13, 0x1f0
    add.n   a13, a2, a13
    mov.n   a11, a12
    call8   mgmt_send_probe_req
.Lb_52c41d:
    retw.n
    .size ccx_rm_beacon_meas_start, . - ccx_rm_beacon_meas_start

# ---- ccx_rm_beacon_meas_stop  (code 0x92c420, data view 0x52c420, 20 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52c420, "ax", @progbits
    .balign 4
    .global ccx_rm_beacon_meas_stop
    .type ccx_rm_beacon_meas_stop, @function
ccx_rm_beacon_meas_stop:
    entry   a1, 32
    l32i    a8, a3, 0x110
    beqz.n  a8, .Lb_52c432
    movi.n  a10, 1
    movi.n  a9, 0
    s32i    a9, a3, 0x110
    call8   pm_set_all_beacon_policy
.Lb_52c432:
    retw.n
    .size ccx_rm_beacon_meas_stop, . - ccx_rm_beacon_meas_stop

# ---- ccx_rm_build_beacon_report  (code 0x92c434, data view 0x52c434, 662 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52c434, "ax", @progbits
    .balign 4
    .global ccx_rm_build_beacon_report
    .type ccx_rm_build_beacon_report, @function
ccx_rm_build_beacon_report:
    entry   a1, 192
    addi.n  a10, a1, 8
    movi.n  a12, 8
    s32i    a3, a1, 100
    s32i    a2, a1, 152
    L32R    a7, lit_5031e8
    mov.n   a6, a4
    s32i    a5, a1, 112
    l32i    a9, a1, 112
    mov.n   a4, a2
    l32i    a8, a7, 188
    movi.n  a2, 0
    mov.n   a11, a2
    l32i.n  a9, a9, 0
    s32i.n  a9, a1, 0
    s32i.n  a2, a1, 4
    callx8  a8
    l8ui    a11, a6, 9
    s32i    a6, a1, 108
    addi    a11, a11, -2
    bnez    a11, .Lb_52c55e
    addi    a10, a1, 18
    l32i    a8, a7, 192
    s8i     a2, a1, 16
    addmi   a12, a4, 0x100
    movi    a11, 0x1f1
    add.n   a11, a4, a11
    l8ui    a12, a12, 240
    s8i     a12, a1, 17
    addi.n  a6, a12, 2
    extui   a6, a6, 0, 8
    callx8  a8
    addi    a10, a1, 64
    movi.n  a11, 8
    call8   ro_get_roam_table
    beqz    a10, .Lb_52c6c5
    movi.n  a2, 0
    addi    a13, a6, 28
    addi    a3, a1, 64
    addx4   a5, a10, a3
    extui   a13, a13, 0, 16
    s32i    a13, a1, 104
.Lb_52c4a5:
    l32i.n  a7, a3, 0
    l8ui    a8, a7, 24
    extui   a8, a8, 0, 1
    beqz    a8, .Lb_52c553
    mov.n   a10, a4
    l32i    a11, a1, 108
    mov.n   a12, a1
    l32i    a13, a1, 104
    call8   ccx_rm_write_report_elem_hdr
    movi.n  a12, 6
    movi    a11, 148
    s32i    a10, a1, 148
    L32R    a8, lit_5031e8
    addi.n  a10, a10, 2
    l32i    a8, a8, 192
    add.n   a11, a7, a11
    callx8  a8
    addi    a11, a7, 88
    movi.n  a12, 8
    L32R    a8, lit_5031e8
    l32i    a13, a1, 148
    l8ui    a9, a7, 12
    addi.n  a10, a13, 12
    s8i     a9, a13, 1
    l32i    a8, a8, 192
    l32i.n  a9, a7, 28
    s8i     a9, a13, 8
    srli    a9, a9, 8
    s8i     a9, a13, 9
    srli    a9, a9, 8
    s8i     a9, a13, 10
    srli    a9, a9, 8
    s8i     a9, a13, 11
    callx8  a8
    addi    a11, a1, 16
    mov.n   a12, a6
    L32R    a13, lit_5041b4
    l32i.n  a15, a7, 8
    l32i    a14, a1, 148
    l16ui   a10, a7, 32
    addi    a9, a14, 24
    s8i     a10, a14, 20
    srli    a10, a10, 8
    s8i     a10, a14, 21
    mov.n   a10, a9
    l16ui   a8, a7, 26
    s8i     a8, a14, 22
    srli    a8, a8, 8
    s8i     a8, a14, 23
    l16ui   a15, a15, 4
    L32R    a8, lit_5031e8
    extui   a15, a15, 0, 2
    add.n   a13, a13, a15
    l8ui    a13, a13, 0
    s8i     a13, a14, 0
    l32i    a8, a8, 192
    s32i.n  a9, a1, 4
    callx8  a8
    add.n   a2, a2, a6
    l32i.n  a11, a1, 0
    addi    a2, a2, 36
    addi    a11, a11, 24
    add.n   a11, a6, a11
    s32i.n  a11, a1, 0
.Lb_52c553:
    addi.n  a3, a3, 4
    sub     a8, a3, a5
    bnez    a8, .Lb_52c4a5
    j       .Lb_52c6ba
.Lb_52c55e:
    movi.n  a2, 0
    movi    a10, 0x177
    movi    a8, 247
    movi    a12, 0x165
    movi    a13, 0x15f
    movi    a14, 0x13d
    movi    a15, 0x125
    movi    a11, 0x16f
    movi    a3, 0x131
    movi.n  a5, 4
    l32i    a9, a1, 100
    s32i    a5, a1, 116
    movi    a5, 239
    add.n   a5, a9, a5
    add.n   a3, a9, a3
    add.n   a11, a9, a11
    add.n   a15, a9, a15
    add.n   a14, a9, a14
    add.n   a13, a9, a13
    add.n   a12, a9, a12
    add.n   a8, a9, a8
    s32i    a8, a1, 144
    s32i    a12, a1, 140
    s32i    a13, a1, 136
    s32i    a14, a1, 132
    s32i    a15, a1, 128
    s32i    a11, a1, 120
    add.n   a9, a9, a10
    s32i    a9, a1, 124
.Lb_52c5aa:
    mov.n   a10, a3
    addi.n  a11, a1, 8
    l32i    a8, a7, 200
    movi.n  a12, 8
    callx8  a8
    beqz    a10, .Lb_52c66a
    l32i    a11, a1, 128
    movi.n  a12, 24
    l32i.n  a10, a1, 0
    l32i    a8, a7, 192
    addi.n  a10, a10, 12
    callx8  a8
    mov.n   a10, a4
    addi.n  a11, a1, 4
    l32i    a12, a1, 132
    l32i.n  a14, a1, 0
    addi    a13, a1, 96
    addi    a14, a14, 36
    s32i.n  a14, a1, 4
    call8   ccx_copy_ie
    addi.n  a11, a1, 4
    l32i    a12, a1, 136
    addi    a13, a1, 96
    s32i.n  a10, a1, 4
    l8ui    a6, a1, 96
    mov.n   a10, a4
    addi    a6, a6, 24
    call8   ccx_copy_ie
    addi.n  a11, a1, 4
    l32i    a12, a1, 140
    addi    a13, a1, 96
    s32i.n  a10, a1, 4
    l8ui    a8, a1, 96
    mov.n   a10, a4
    add.n   a6, a8, a6
    call8   ccx_copy_ie
    mov.n   a11, a10
    l32i    a9, a1, 144
    l8ui    a10, a1, 96
    s32i.n  a11, a1, 4
    l8ui    a9, a9, 128
    add.n   a6, a10, a6
    extui   a6, a6, 0, 8
    bnei    a9, 3, .Lb_52c631
    mov.n   a10, a4
    addi.n  a11, a1, 4
    l32i    a12, a1, 124
    addi    a13, a1, 96
    call8   ccx_copy_ie
    l8ui    a8, a1, 96
    s32i.n  a10, a1, 4
    add.n   a6, a8, a6
    extui   a6, a6, 0, 8
.Lb_52c631:
    l8ui    a9, a5, 128
    movi    a10, 221
    bne     a9, a10, .Lb_52c651
    mov.n   a10, a4
    addi.n  a11, a1, 4
    l32i    a12, a1, 120
    addi    a13, a1, 96
    call8   ccx_copy_ie
    l8ui    a8, a1, 96
    s32i.n  a10, a1, 4
    add.n   a6, a8, a6
    extui   a6, a6, 0, 8
.Lb_52c651:
    mov.n   a10, a4
    l32i    a11, a1, 108
    mov.n   a12, a1
    addi.n  a13, a6, 4
    extui   a13, a13, 0, 16
    call8   ccx_rm_write_report_elem_hdr
    add.n   a2, a2, a6
    l32i.n  a14, a1, 0
    addi.n  a2, a2, 12
    add.n   a14, a14, a6
    s32i.n  a14, a1, 0
.Lb_52c66a:
    addi    a5, a5, 86
    addi    a3, a3, 86
    l32i    a15, a1, 124
    l32i    a14, a1, 120
    l32i    a13, a1, 144
    l32i    a12, a1, 140
    l32i    a11, a1, 136
    l32i    a10, a1, 132
    l32i    a8, a1, 116
    l32i    a9, a1, 128
    addi.n  a8, a8, -1
    addi    a9, a9, 86
    addi    a10, a10, 86
    addi    a11, a11, 86
    addi    a12, a12, 86
    addi    a13, a13, 86
    addi    a14, a14, 86
    addi    a15, a15, 86
    s32i    a15, a1, 124
    s32i    a14, a1, 120
    s32i    a13, a1, 144
    s32i    a12, a1, 140
    s32i    a11, a1, 136
    s32i    a10, a1, 132
    s32i    a9, a1, 128
    s32i    a8, a1, 116
    bnez    a8, .Lb_52c5aa
.Lb_52c6ba:
    l32i    a9, a1, 112
    l32i.n  a8, a9, 0
    add.n   a8, a2, a8
    s32i.n  a8, a9, 0
    retw.n
.Lb_52c6c5:
    movi.n  a2, 0
    j       .Lb_52c6ba
    .size ccx_rm_build_beacon_report, . - ccx_rm_build_beacon_report

# ---- ccx_init  (code 0x92c6cc, data view 0x52c6cc, 54 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52c6cc, "ax", @progbits
    .balign 4
    .global ccx_init
    .type ccx_init, @function
ccx_init:
    entry   a1, 32
    mov.n   a10, a2
    movi.n  a8, 4
    L32R    a3, lit_5041bc
    addmi   a9, a2, 0x1300
    mov.n   a11, a3
    s32i.n  a3, a9, 28
    s8i     a8, a3, 0
    call8   ccx_krk_init
    mov.n   a10, a2
    mov.n   a11, a3
    call8   ccx_rm_init
    mov.n   a10, a2
    mov.n   a11, a3
    call8   ccx_tsm_init
    mov.n   a10, a2
    mov.n   a11, a3
    call8   ccx_prev_ap_init
    mov.n   a10, a2
    L32R    a11, lit_5041c0
    call8   txrx_register_rx_snap_hook
    retw.n
    .size ccx_init, . - ccx_init

# ---- ccx_version_ie_len  (code 0x92c704, data view 0x52c704, 7 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52c704, "ax", @progbits
    .balign 4
    .global ccx_version_ie_len
    .type ccx_version_ie_len, @function
ccx_version_ie_len:
    entry   a1, 32
    movi.n  a2, 7
    retw.n
    .size ccx_version_ie_len, . - ccx_version_ie_len

# ---- ccx_assoc_ie_len  (code 0x92c70c, data view 0x52c70c, 34 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52c70c, "ax", @progbits
    .balign 4
    .global ccx_assoc_ie_len
    .type ccx_assoc_ie_len, @function
ccx_assoc_ie_len:
    entry   a1, 32
    mov.n   a10, a2
    addmi   a4, a2, 0x1300
    l32i.n  a4, a4, 28
    call8   ccx_version_ie_len
    mov.n   a11, a4
    mov.n   a5, a10
    mov.n   a12, a3
    mov.n   a10, a2
    call8   ccx_cckm_ie_len
    add.n   a2, a5, a10
    addi    a2, a2, 38
    extui   a2, a2, 0, 16
    retw.n
    .size ccx_assoc_ie_len, . - ccx_assoc_ie_len

# ---- ccx_write_cisco_vendor_ie_hdr  (code 0x92c730, data view 0x52c730, 38 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o52c730, "ax", @progbits
    .balign 4
    .global ccx_write_cisco_vendor_ie_hdr
    .type ccx_write_cisco_vendor_ie_hdr, @function
ccx_write_cisco_vendor_ie_hdr:
    entry   a1, 32
    L32R    a11, lit_5041c4
    movi.n  a12, 3
    L32R    a8, lit_5031e8
    movi    a10, 254
    movi    a9, 221
    s8i     a9, a2, 0
    add.n   a10, a3, a10
    s8i     a10, a2, 1
    l32i    a8, a8, 192
    addi.n  a10, a2, 2
    callx8  a8
    s8i     a4, a2, 5
    retw.n
    .size ccx_write_cisco_vendor_ie_hdr, . - ccx_write_cisco_vendor_ie_hdr

# ---- ccx_match_cisco_vendor_ie  (code 0x92c758, data view 0x52c758, 57 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52c758, "ax", @progbits
    .balign 4
    .global ccx_match_cisco_vendor_ie
    .type ccx_match_cisco_vendor_ie, @function
ccx_match_cisco_vendor_ie:
    entry   a1, 32
    l8ui    a8, a2, 0
    movi    a9, 221
    bne     a8, a9, .Lb_52c789
    addi.n  a10, a2, 2
    L32R    a8, lit_5031e8
    L32R    a11, lit_5041c4
    l32i    a8, a8, 200
    movi.n  a12, 3
    callx8  a8
    bnez.n  a10, .Lb_52c78d
    l8ui    a9, a2, 1
    addi    a10, a3, -2
    bne     a9, a10, .Lb_52c78d
    l8ui    a11, a2, 5
    bne     a11, a4, .Lb_52c78d
    movi.n  a2, 1
    retw.n
.Lb_52c789:
    movi.n  a2, 0
    retw.n
.Lb_52c78d:
    movi.n  a2, 0
    retw.n
    .size ccx_match_cisco_vendor_ie, . - ccx_match_cisco_vendor_ie

# ---- ccx_write_version_ie  (code 0x92c794, data view 0x52c794, 27 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52c794, "ax", @progbits
    .balign 4
    .global ccx_write_version_ie
    .type ccx_write_version_ie, @function
ccx_write_version_ie:
    entry   a1, 32
    mov.n   a10, a3
    movi.n  a11, 7
    movi.n  a12, 3
    addmi   a4, a2, 0x1300
    l32i.n  a4, a4, 28
    call8   ccx_write_cisco_vendor_ie_hdr
    addi.n  a2, a3, 7
    l8ui    a8, a4, 0
    s8i     a8, a3, 6
    retw.n
    .size ccx_write_version_ie, . - ccx_write_version_ie

# ---- ccx_write_rm_cap_ie  (code 0x92c7b0, data view 0x52c7b0, 26 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52c7b0, "ax", @progbits
    .balign 4
    .global ccx_write_rm_cap_ie
    .type ccx_write_rm_cap_ie, @function
ccx_write_rm_cap_ie:
    entry   a1, 32
    mov.n   a10, a3
    movi.n  a11, 8
    movi.n  a12, 1
    call8   ccx_write_cisco_vendor_ie_hdr
    movi.n  a8, 1
    movi.n  a2, 0
    s8i     a2, a3, 7
    s8i     a8, a3, 6
    addi.n  a2, a3, 8
    retw.n
    .size ccx_write_rm_cap_ie, . - ccx_write_rm_cap_ie

# ---- ccx_write_assoc_ies  (code 0x92c7cc, data view 0x52c7cc, 48 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52c7cc, "ax", @progbits
    .balign 4
    .global ccx_write_assoc_ies
    .type ccx_write_assoc_ies, @function
ccx_write_assoc_ies:
    entry   a1, 48
    mov.n   a14, a6
    mov.n   a13, a5
    mov.n   a12, a4
    mov.n   a11, a3
    mov.n   a10, a2
    addmi   a15, a2, 0x1300
    l32i.n  a15, a15, 28
    s32i.n  a7, a1, 0
    call8   ccx_write_cckm_ie
    mov.n   a11, a10
    mov.n   a10, a2
    call8   ccx_write_version_ie
    mov.n   a11, a10
    mov.n   a10, a2
    call8   ccx_write_aironet_ie
    mov.n   a11, a10
    mov.n   a10, a2
    call8   ccx_write_rm_cap_ie
    mov.n   a2, a10
    retw.n
    .size ccx_write_assoc_ies, . - ccx_write_assoc_ies

# ---- ccx_note_prev_ap  (code 0x92c7fc, data view 0x52c7fc, 21 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o52c7fc, "ax", @progbits
    .balign 4
    .global ccx_note_prev_ap
    .type ccx_note_prev_ap, @function
ccx_note_prev_ap:
    entry   a1, 32
    mov.n   a14, a5
    mov.n   a13, a4
    mov.n   a12, a3
    mov.n   a10, a2
    addmi   a11, a2, 0x1300
    l32i.n  a11, a11, 28
    call8   ccx_prev_ap_record
    retw.n
    .size ccx_note_prev_ap, . - ccx_note_prev_ap

# ---- ccx_on_connected  (code 0x92c814, data view 0x52c814, 17 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o52c814, "ax", @progbits
    .balign 4
    .global ccx_on_connected
    .type ccx_on_connected, @function
ccx_on_connected:
    entry   a1, 32
    mov.n   a12, a3
    mov.n   a10, a2
    addmi   a11, a2, 0x1300
    l32i.n  a11, a11, 28
    call8   ccx_prev_ap_report_on_connect
    retw.n
    .size ccx_on_connected, . - ccx_on_connected

# ---- ccx_prev_ap_clear_entry  (code 0x92c828, data view 0x52c828, 17 bytes)
#      module -; name confidence low; callers=1
    .section .text.o52c828, "ax", @progbits
    .balign 4
    .global ccx_prev_ap_clear_entry
    .type ccx_prev_ap_clear_entry, @function
ccx_prev_ap_clear_entry:
    entry   a1, 32
    mov.n   a12, a3
    mov.n   a10, a2
    addmi   a11, a2, 0x1300
    l32i.n  a11, a11, 28
    call8   ccx_prev_ap_clear
    retw.n
    .size ccx_prev_ap_clear_entry, . - ccx_prev_ap_clear_entry

# ---- ccx_iapp_rx  (code 0x92c83c, data view 0x52c83c, 91 bytes)  found by: pointer in data
#      module -; name confidence low; callers=1
    .section .text.o52c83c, "ax", @progbits
    .balign 4
    .global ccx_iapp_rx
    .type ccx_iapp_rx, @function
ccx_iapp_rx:
    entry   a1, 32
    l32i.n  a10, a4, 0
    addmi   a11, a2, 0x1000
    l32i.n  a10, a10, 16
    beqz.n  a3, .Lb_52c84c
    l32i.n  a11, a11, 4
    bnez.n  a11, .Lb_52c863
.Lb_52c84c:
    movi.n  a2, -1
    retw.n
.Lb_52c850:
    l8ui    a12, a14, 25
    bnei    a12, 1, .Lb_52c84c
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a12, a4
    call8   ccx_rm_rx_request
    mov.n   a2, a10
    retw.n
.Lb_52c863:
    l16ui   a13, a10, 44
    bnez    a5, .Lb_52c84c
    movi.n  a14, 37
    bgeu    a14, a13, .Lb_52c84c
    l32i.n  a14, a10, 40
    movi.n  a8, 48
    l8ui    a10, a14, 24
    movi.n  a15, 50
    beq     a10, a15, .Lb_52c850
    bne     a10, a8, .Lb_52c893
    l8ui    a9, a14, 25
    bnez    a9, .Lb_52c84c
    mov.n   a10, a2
    L32R    a12, lit_5041c8
    addi    a11, a14, 38
    add.n   a12, a13, a12
    extui   a12, a12, 0, 16
    call8   ccx_iapp_parse_ap_list
.Lb_52c893:
    movi.n  a2, 0
    retw.n
    .size ccx_iapp_rx, . - ccx_iapp_rx

# ---- ccx_parse_version_ie  (code 0x92c898, data view 0x52c898, 33 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52c898, "ax", @progbits
    .balign 4
    .global ccx_parse_version_ie
    .type ccx_parse_version_ie, @function
ccx_parse_version_ie:
    entry   a1, 32
    mov.n   a10, a3
    movi.n  a11, 7
    movi.n  a12, 3
    addmi   a4, a2, 0x1300
    l32i.n  a4, a4, 28
    call8   ccx_match_cisco_vendor_ie
    beqz.n  a10, .Lb_52c8b5
    movi.n  a2, 0
    l8ui    a9, a3, 6
    s8i     a9, a4, 0
    retw.n
.Lb_52c8b5:
    movi.n  a2, -1
    retw.n
    .size ccx_parse_version_ie, . - ccx_parse_version_ie

# ---- ccx_write_aironet_ie  (code 0x92c8bc, data view 0x52c8bc, 54 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52c8bc, "ax", @progbits
    .balign 4
    .global ccx_write_aironet_ie
    .type ccx_write_aironet_ie, @function
ccx_write_aironet_ie:
    entry   a1, 32
    mov.n   a10, a2
    call8   wlan_keepalive_get
    L32R    a8, lit_5031e8
    s8i     a10, a3, 5
    movi    a12, 102
    movi    a9, 133
    movi.n  a11, 0
    s8i     a11, a3, 3
    s8i     a11, a3, 2
    s8i     a9, a3, 0
    s8i     a12, a3, 4
    movi.n  a10, 28
    movi.n  a12, 24
    s8i     a10, a3, 1
    l32i    a8, a8, 188
    addi.n  a10, a3, 6
    callx8  a8
    addi    a2, a3, 30
    retw.n
    .size ccx_write_aironet_ie, . - ccx_write_aironet_ie

# ---- ccx_krk_init  (code 0x92c8f4, data view 0x52c8f4, 9 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52c8f4, "ax", @progbits
    .balign 4
    .global ccx_krk_init
    .type ccx_krk_init, @function
ccx_krk_init:
    entry   a1, 32
    movi.n  a2, 0
    s32i.n  a2, a3, 8
    retw.n
    .size ccx_krk_init, . - ccx_krk_init

# ---- ccx_cckm_ie_len  (code 0x92c900, data view 0x52c900, 17 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52c900, "ax", @progbits
    .balign 4
    .global ccx_cckm_ie_len
    .type ccx_cckm_ie_len, @function
ccx_cckm_ie_len:
    entry   a1, 32
    beqz.n  a4, .Lb_52c90d
    l32i.n  a5, a3, 8
    movi.n  a2, 26
    beqz.n  a5, .Lb_52c90d
    retw.n
.Lb_52c90d:
    movi.n  a2, 0
    retw.n
    .size ccx_cckm_ie_len, . - ccx_cckm_ie_len

# ---- ccx_write_cckm_ie  (code 0x92c914, data view 0x52c914, 115 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52c914, "ax", @progbits
    .balign 4
    .global ccx_write_cckm_ie
    .type ccx_write_cckm_ie, @function
ccx_write_cckm_ie:
    entry   a1, 48
    l32i    a8, a1, 48
    beqz    a8, .Lb_52c983
    l32i    a9, a7, 8
    beqz    a9, .Lb_52c983
    or      a10, a2, a2
    call8   wlan_bss_tstamp_ptr
    movi.n  a12, 3
    L32R    a8, lit_5031e8
    movi    a9, 156
    s32i.n  a10, a1, 0
    movi.n  a11, 24
    addi.n  a10, a5, 2
    s8i     a11, a5, 1
    s8i     a9, a5, 0
    l32i    a8, a8, 192
    L32R    a11, lit_5041c4
    callx8  a8
    l32i.n  a11, a1, 0
    addi.n  a10, a5, 6
    L32R    a8, lit_5031e8
    movi.n  a9, 0
    s8i     a9, a5, 5
    l32i    a8, a8, 192
    movi.n  a12, 8
    callx8  a8
    addi.n  a10, a5, 14
    movi.n  a12, 4
    L32R    a8, lit_5031e8
    l32i.n  a9, a7, 4
    addi.n  a11, a7, 4
    s32i.n  a11, a1, 4
    addi.n  a9, a9, 1
    l32i    a8, a8, 192
    s32i.n  a9, a7, 4
    callx8  a8
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a12, a4
    mov.n   a13, a6
    l32i.n  a14, a1, 4
    mov.n   a15, a5
    call8   ccx_cckm_compute_mic
    addi    a5, a5, 26
.Lb_52c983:
    mov.n   a2, a5
    retw.n
    .size ccx_write_cckm_ie, . - ccx_write_cckm_ie

# ---- ccx_wpa_akm_is_cckm  (code 0x92c988, data view 0x52c988, 47 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52c988, "ax", @progbits
    .balign 4
    .global ccx_wpa_akm_is_cckm
    .type ccx_wpa_akm_is_cckm, @function
ccx_wpa_akm_is_cckm:
    entry   a1, 32
    l8ui    a2, a3, 0
    l8ui    a5, a3, 2
    l8ui    a8, a3, 3
    l8ui    a4, a3, 1
    slli    a8, a8, 24
    slli    a4, a4, 8
    slli    a5, a5, 16
    or      a2, a2, a4
    L32R    a4, lit_5041cc
    or      a5, a5, a8
    or      a2, a2, a5
    beq     a2, a4, .Lb_52c9b3
    movi.n  a2, 1
    retw.n
.Lb_52c9b3:
    movi.n  a2, 6
    retw.n
    .size ccx_wpa_akm_is_cckm, . - ccx_wpa_akm_is_cckm

# ---- ccx_rsn_akm_is_cckm  (code 0x92c9b8, data view 0x52c9b8, 47 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52c9b8, "ax", @progbits
    .balign 4
    .global ccx_rsn_akm_is_cckm
    .type ccx_rsn_akm_is_cckm, @function
ccx_rsn_akm_is_cckm:
    entry   a1, 32
    l8ui    a2, a3, 0
    l8ui    a5, a3, 2
    l8ui    a8, a3, 3
    l8ui    a4, a3, 1
    slli    a8, a8, 24
    slli    a4, a4, 8
    slli    a5, a5, 16
    or      a2, a2, a4
    L32R    a4, lit_5041cc
    or      a5, a5, a8
    or      a2, a2, a5
    beq     a2, a4, .Lb_52c9e3
    movi.n  a2, 1
    retw.n
.Lb_52c9e3:
    movi.n  a2, 7
    retw.n
    .size ccx_rsn_akm_is_cckm, . - ccx_rsn_akm_is_cckm

# ---- ccx_write_cckm_akm_suite  (code 0x92c9e8, data view 0x52c9e8, 12 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o52c9e8, "ax", @progbits
    .balign 4
    .global ccx_write_cckm_akm_suite
    .type ccx_write_cckm_akm_suite, @function
ccx_write_cckm_akm_suite:
    entry   a1, 32
    L32R    a2, lit_5041cc
    s32i.n  a2, a3, 0
    movi.n  a2, 4
    retw.n
    .size ccx_write_cckm_akm_suite, . - ccx_write_cckm_akm_suite

# ---- ccx_add_krk  (code 0x92c9f4, data view 0x52c9f4, 33 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52c9f4, "ax", @progbits
    .balign 4
    .global ccx_add_krk
    .type ccx_add_krk, @function
ccx_add_krk:
    entry   a1, 32
    mov.n   a11, a3
    movi.n  a12, 16
    addmi   a10, a2, 0x1300
    l32i.n  a10, a10, 28
    L32R    a8, lit_5031e8
    addi.n  a2, a10, 4
    l32i    a8, a8, 192
    addi.n  a10, a10, 12
    callx8  a8
    movi.n  a11, 1
    s32i.n  a11, a2, 4
    s32i.n  a11, a2, 0
    retw.n
    .size ccx_add_krk, . - ccx_add_krk

# ---- ccx_delete_krk  (code 0x92ca18, data view 0x52ca18, 27 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52ca18, "ax", @progbits
    .balign 4
    .global ccx_delete_krk
    .type ccx_delete_krk, @function
ccx_delete_krk:
    entry   a1, 32
    movi.n  a12, 16
    movi.n  a11, 0
    addmi   a10, a2, 0x1300
    l32i.n  a10, a10, 28
    L32R    a8, lit_5031e8
    s32i.n  a11, a10, 8
    l32i    a8, a8, 188
    addi.n  a10, a10, 12
    callx8  a8
    retw.n
    .size ccx_delete_krk, . - ccx_delete_krk

# ---- ccx_cckm_compute_mic  (code 0x92ca34, data view 0x52ca34, 128 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52ca34, "ax", @progbits
    .balign 4
    .global ccx_cckm_compute_mic
    .type ccx_cckm_compute_mic, @function
ccx_cckm_compute_mic:
    entry   a1, 0x230
    mov.n   a10, a1
    movi.n  a12, 6
    l8ui    a2, a5, 1
    mov.n   a11, a3
    L32R    a3, lit_5031e8
    addi.n  a2, a2, 2
    l32i    a8, a3, 192
    extui   a2, a2, 0, 8
    callx8  a8
    mov.n   a11, a4
    addi.n  a10, a1, 6
    l32i    a8, a3, 192
    movi.n  a12, 6
    callx8  a8
    mov.n   a11, a5
    addi.n  a10, a1, 12
    l32i    a8, a3, 192
    mov.n   a12, a2
    callx8  a8
    addi.n  a11, a7, 6
    movi.n  a12, 8
    l32i    a8, a3, 192
    mov.n   a4, a1
    addi.n  a10, a2, 12
    extui   a10, a10, 0, 8
    add.n   a10, a4, a10
    callx8  a8
    addi.n  a11, a7, 14
    movi.n  a12, 4
    l32i    a8, a3, 192
    addi    a10, a2, 20
    extui   a10, a10, 0, 8
    add.n   a10, a4, a10
    callx8  a8
    addi.n  a12, a6, 8
    mov.n   a10, a1
    movi.n  a13, 16
    l32i    a8, a3, 0x340
    addmi   a14, a1, 0x200
    addi    a11, a2, 24
    extui   a11, a11, 0, 8
    mov.n   a14, a14
    callx8  a8
    addi    a10, a7, 18
    movi.n  a12, 8
    addmi   a11, a1, 0x200
    l32i    a8, a3, 192
    mov.n   a11, a11
    callx8  a8
    retw.n
    .size ccx_cckm_compute_mic, . - ccx_cckm_compute_mic

# ---- ccx_prev_ap_init  (code 0x92cab4, data view 0x52cab4, 10 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52cab4, "ax", @progbits
    .balign 4
    .global ccx_prev_ap_init
    .type ccx_prev_ap_init, @function
ccx_prev_ap_init:
    entry   a1, 32
    movi.n  a2, 0
    s32i    a2, a3, 0x29c
    retw.n
    .size ccx_prev_ap_init, . - ccx_prev_ap_init

# ---- ccx_iapp_parse_ap_list  (code 0x92cac0, data view 0x52cac0, 147 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52cac0, "ax", @progbits
    .balign 4
    .global ccx_iapp_parse_ap_list
    .type ccx_iapp_parse_ap_list, @function
ccx_iapp_parse_ap_list:
    entry   a1, 192
    slli    a2, a4, 16
    srai    a2, a2, 16
    blti    a2, 1, .Lb_52cb44
    L32R    a7, lit_5031e8
    movi    a6, 155
    movi.n  a4, 0
.Lb_52cad4:
    l16ui   a5, a3, 2
    l16ui   a9, a3, 0
    extui   a8, a5, 0, 8
    slli    a8, a8, 8
    extui   a5, a5, 8, 8
    or      a5, a5, a8
    extui   a5, a5, 0, 16
    addi.n  a8, a5, 4
    bltu    a2, a8, .Lb_52cb46
    extui   a10, a9, 0, 8
    slli    a10, a10, 8
    extui   a9, a9, 8, 8
    or      a9, a9, a10
    extui   a9, a9, 0, 16
    bne     a9, a6, .Lb_52cb2e
    addi.n  a11, a3, 8
    movi.n  a12, 6
    l32i    a8, a7, 192
    l16ui   a14, a3, 14
    mov.n   a13, a1
    addx8   a13, a4, a13
    extui   a9, a14, 8, 8
    mov.n   a10, a13
    extui   a14, a14, 0, 8
    slli    a14, a14, 8
    or      a9, a9, a14
    s8i     a9, a13, 6
    srli    a9, a9, 8
    s8i     a9, a13, 7
    callx8  a8
    addi.n  a4, a4, 1
    extui   a4, a4, 0, 8
.Lb_52cb2e:
    sub     a2, a2, a5
    add.n   a3, a5, a3
    addi.n  a3, a3, 4
    addi    a2, a2, -4
    slli    a2, a2, 16
    srai    a2, a2, 16
    bgei    a2, 1, .Lb_52cad4
    j       .Lb_52cb46
.Lb_52cb44:
    movi.n  a4, 0
.Lb_52cb46:
    beqz.n  a4, .Lb_52cb51
    mov.n   a11, a4
    movi.n  a10, 1
    mov.n   a12, a1
    call8   ro_send_aplist_event
.Lb_52cb51:
    retw.n
    .size ccx_iapp_parse_ap_list, . - ccx_iapp_parse_ap_list

# ---- ccx_prev_ap_record  (code 0x92cb54, data view 0x52cb54, 42 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52cb54, "ax", @progbits
    .balign 4
    .global ccx_prev_ap_record
    .type ccx_prev_ap_record, @function
ccx_prev_ap_record:
    entry   a1, 32
    mov.n   a2, a3
    bnez.n  a6, .Lb_52cb7c
    L32R    a3, lit_5031e8
    l32i    a8, a3, 88
    callx8  a8
    mov.n   a11, a4
    movi.n  a12, 6
    s32i    a10, a2, 0x2a8
    l32i    a8, a3, 192
    movi    a10, 0x2a2
    add.n   a10, a2, a10
    callx8  a8
    addmi   a11, a2, 0x200
    s16i    a5, a11, 160
.Lb_52cb7c:
    retw.n
    .size ccx_prev_ap_record, . - ccx_prev_ap_record

# ---- ccx_prev_ap_clear  (code 0x92cb80, data view 0x52cb80, 10 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52cb80, "ax", @progbits
    .balign 4
    .global ccx_prev_ap_clear
    .type ccx_prev_ap_clear, @function
ccx_prev_ap_clear:
    entry   a1, 32
    movi.n  a2, 0
    s32i    a2, a3, 0x29c
    retw.n
    .size ccx_prev_ap_clear, . - ccx_prev_ap_clear

# ---- ccx_prev_ap_report_on_connect  (code 0x92cb8c, data view 0x52cb8c, 25 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52cb8c, "ax", @progbits
    .balign 4
    .global ccx_prev_ap_report_on_connect
    .type ccx_prev_ap_report_on_connect, @function
ccx_prev_ap_report_on_connect:
    entry   a1, 32
    l32i    a8, a3, 0x29c
    beqz.n  a8, .Lb_52cb9e
    mov.n   a10, a2
    movi    a11, 0x29c
    add.n   a11, a3, a11
    call8   ccx_send_adjacent_ap_report
.Lb_52cb9e:
    movi.n  a12, 1
    s32i    a12, a3, 0x29c
    retw.n
    .size ccx_prev_ap_report_on_connect, . - ccx_prev_ap_report_on_connect

# ---- ccx_send_adjacent_ap_report  (code 0x92cba8, data view 0x52cba8, 248 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52cba8, "ax", @progbits
    .balign 4
    .global ccx_send_adjacent_ap_report
    .type ccx_send_adjacent_ap_report, @function
ccx_send_adjacent_ap_report:
    entry   a1, 48
    mov.n   a10, a2
    movi.n  a12, 48
    movi.n  a13, 0
    mov.n   a14, a1
    movi    a11, 0x244
    add.n   a11, a2, a11
    call8   ccx_iapp_alloc_frame
    mov.n   a4, a10
    bnez.n  a10, .Lb_52cbc7
    movi.n  a2, 2
    retw.n
.Lb_52cbc3:
    movi.n  a2, 0
    retw.n
.Lb_52cbc7:
    L32R    a9, lit_5041cc
    movi    a11, 155
    l32i.n  a7, a10, 16
    L32R    a12, lit_5041d0
    l32i    a6, a7, 76
    l16ui   a5, a7, 74
    movi.n  a13, 48
    add.n   a5, a5, a6
    L32R    a6, lit_5031e8
    L32R    a10, lit_5041d4
    l32i    a8, a6, 192
    s8i     a13, a5, 3
    s8i     a12, a5, 2
    s8i     a10, a5, 0
    s8i     a11, a5, 1
    addi.n  a10, a5, 4
    addi.n  a11, a1, 4
    movi.n  a12, 4
    s32i.n  a9, a1, 4
    callx8  a8
    addi.n  a10, a5, 8
    addi.n  a11, a3, 6
    l32i    a8, a6, 192
    movi.n  a12, 6
    callx8  a8
    addi    a10, a5, 18
    movi    a11, 0x1f1
    addmi   a9, a2, 0x100
    l16ui   a13, a3, 4
    l32i    a8, a6, 192
    extui   a12, a13, 8, 8
    extui   a13, a13, 0, 8
    slli    a13, a13, 8
    or      a12, a12, a13
    s8i     a12, a5, 14
    srli    a12, a12, 8
    s8i     a12, a5, 15
    l8ui    a9, a9, 240
    add.n   a11, a2, a11
    mov.n   a12, a9
    slli    a9, a9, 8
    s8i     a9, a5, 16
    srli    a9, a9, 8
    s8i     a9, a5, 17
    callx8  a8
    l32i    a8, a6, 88
    callx8  a8
    l32i    a8, a6, 88
    mov.n   a6, a10
    callx8  a8
    movi.n  a9, 68
    l32i.n  a14, a3, 12
    L32R    a11, lit_5041d8
    sub     a13, a6, a14
    extui   a13, a13, 8, 8
    sub     a14, a10, a14
    extui   a14, a14, 0, 8
    slli    a14, a14, 8
    or      a13, a13, a14
    s8i     a13, a5, 50
    srli    a14, a13, 8
    s8i     a14, a5, 51
    l16ui   a12, a7, 74
    l32i.n  a10, a1, 0
    addi    a12, a12, 52
    s8i     a12, a7, 74
    srli    a13, a12, 8
    s8i     a13, a7, 75
    s8i     a11, a10, 0
    s8i     a9, a10, 1
    mov.n   a11, a4
    mov.n   a10, a2
    call8   txrx_encap_and_send
    beqz    a10, .Lb_52cbc3
    mov.n   a10, a2
    mov.n   a11, a4
    movi.n  a12, 0
    call8   txrx_tx_buf_release
    movi.n  a2, -1
    retw.n
    .size ccx_send_adjacent_ap_report, . - ccx_send_adjacent_ap_report

# ---- ccx_prev_ap_forget  (code 0x92cca0, data view 0x52cca0, 15 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o52cca0, "ax", @progbits
    .balign 4
    .global ccx_prev_ap_forget
    .type ccx_prev_ap_forget, @function
ccx_prev_ap_forget:
    entry   a1, 32
    movi.n  a3, 0
    addmi   a4, a2, 0x1300
    l32i.n  a4, a4, 28
    s32i    a3, a4, 0x29c
    retw.n
    .size ccx_prev_ap_forget, . - ccx_prev_ap_forget

# ---- ccx_rm_init  (code 0x92ccb0, data view 0x52ccb0, 51 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52ccb0, "ax", @progbits
    .balign 4
    .global ccx_rm_init
    .type ccx_rm_init, @function
ccx_rm_init:
    entry   a1, 32
    addi    a10, a3, 32
    L32R    a4, lit_5031e8
    L32R    a11, lit_5041dc
    l32i    a8, a4, 0x140
    mov.n   a12, a2
    callx8  a8
    movi.n  a12, 6
    l32i    a8, a4, 192
    movi    a10, 0x11c
    movi    a11, 0x1d4
    add.n   a11, a2, a11
    add.n   a10, a3, a10
    callx8  a8
    addi    a10, a3, 28
    movi.n  a12, 0
    s32i    a12, a3, 0x12c
    call8   ccx_rm_set_idle
    retw.n
    .size ccx_rm_init, . - ccx_rm_init

# ---- ccx_rm_set_idle  (code 0x92cce4, data view 0x52cce4, 9 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o52cce4, "ax", @progbits
    .balign 4
    .global ccx_rm_set_idle
    .type ccx_rm_set_idle, @function
ccx_rm_set_idle:
    entry   a1, 32
    movi.n  a3, 0
    s32i.n  a3, a2, 0
    retw.n
    .size ccx_rm_set_idle, . - ccx_rm_set_idle

# ---- ccx_rm_in_progress  (code 0x92ccf0, data view 0x52ccf0, 17 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52ccf0, "ax", @progbits
    .balign 4
    .global ccx_rm_in_progress
    .type ccx_rm_in_progress, @function
ccx_rm_in_progress:
    entry   a1, 32
    movi.n  a3, 1
    addmi   a2, a2, 0x1300
    l32i.n  a2, a2, 28
    l32i.n  a2, a2, 60
    movnez  a2, a3, a2
    retw.n
    .size ccx_rm_in_progress, . - ccx_rm_in_progress

# ---- ccx_rm_rx_request  (code 0x92cd04, data view 0x52cd04, 238 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52cd04, "ax", @progbits
    .balign 4
    .global ccx_rm_rx_request
    .type ccx_rm_rx_request, @function
ccx_rm_rx_request:
    entry   a1, 48
    l32i.n  a13, a4, 0
    addmi   a14, a2, 0x1300
    l32i.n  a13, a13, 16
    l32i.n  a14, a14, 28
    l32i.n  a11, a13, 40
    addi    a3, a14, 28
    l16ui   a15, a11, 22
    addi    a11, a11, 22
    extui   a10, a15, 8, 8
    extui   a15, a15, 0, 8
    slli    a15, a15, 8
    or      a10, a10, a15
    extui   a8, a10, 12, 4
    bnez    a8, .Lb_52cdb3
    extui   a6, a10, 0, 12
    movi.n  a15, 19
    bgeu    a15, a6, .Lb_52cdb3
    l16ui   a8, a13, 44
    addi    a9, a6, 22
    bltu    a8, a9, .Lb_52cdb3
    addi    a10, a14, 68
    L32R    a7, lit_5031e8
    movi.n  a12, 16
    l32i    a8, a7, 192
    s32i.n  a13, a1, 0
    callx8  a8
    l32i.n  a10, a1, 0
    movi    a9, 255
    l32i.n  a5, a10, 40
    l16ui   a8, a10, 44
    addi    a15, a5, 38
    addi    a8, a8, -38
    l8ui    a11, a5, 0
    s8i     a8, a10, 44
    bne     a11, a9, .Lb_52cd6c
    movi.n  a7, 0
    j       .Lb_52cd78
.Lb_52cd6c:
    extui   a13, a11, 0, 1
    movi    a12, 1
    movi    a7, 2
    movnez  a7, a12, a13
.Lb_52cd78:
    srli    a9, a15, 8
    s8i     a9, a10, 41
    srli    a11, a9, 8
    s8i     a11, a10, 42
    srli    a12, a11, 8
    s8i     a12, a10, 43
    srli    a9, a8, 8
    s8i     a9, a10, 45
    l16ui   a14, a4, 12
    s8i     a15, a10, 40
    addi    a14, a14, -38
    l32i    a10, a3, 0
    s16i    a14, a4, 12
    beqz.n  a10, .Lb_52cdb7
    l32i.n  a13, a3, 28
    bltu    a7, a13, .Lb_52cdb1
    mov.n   a10, a2
    mov.n   a11, a3
    movi.n  a12, 1
    call8   ccx_rm_measure_done
    l32i.n  a10, a3, 0
.Lb_52cdb1:
    beqz.n  a10, .Lb_52cdb7
.Lb_52cdb3:
    movi.n  a2, -1
    retw.n
.Lb_52cdb7:
    mov.n   a10, a2
    mov.n   a12, a7
    mov.n   a13, a4
    mov.n   a11, a3
    addi    a14, a6, -16
    extui   a14, a14, 0, 16
    call8   ccx_rm_accept_request
    movi.n  a12, 6
    addi.n  a2, a5, 6
    movi    a10, 244
    L32R    a8, lit_5031e8
    add.n   a10, a3, a10
    l32i    a8, a8, 192
    mov.n   a11, a2
    callx8  a8
    mov.n   a11, a2
    movi.n  a12, 6
    L32R    a8, lit_5031e8
    movi    a10, 250
    l32i    a8, a8, 192
    add.n   a10, a3, a10
    callx8  a8
    movi.n  a2, 28
    retw.n
    .size ccx_rm_rx_request, . - ccx_rm_rx_request

# ---- ccx_rm_accept_request  (code 0x92cdf4, data view 0x52cdf4, 156 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52cdf4, "ax", @progbits
    .balign 4
    .global ccx_rm_accept_request
    .type ccx_rm_accept_request, @function
ccx_rm_accept_request:
    entry   a1, 32
    addi    a9, a6, -5
    movi    a8, 175
    l32i.n  a10, a5, 0
    addmi   a11, a2, 0x1000
    l32i.n  a10, a10, 16
    l32i.n  a5, a11, 4
    l32i.n  a2, a10, 40
    bgeu    a8, a9, .Lb_52ce3e
    movi.n  a2, -1
    retw.n
.Lb_52ce0f:
    movi.n  a5, 0
.Lb_52ce11:
    l8ui    a11, a2, 3
    add.n   a5, a11, a5
    bgeui   a4, 2, .Lb_52ce22
    mov.n   a10, a6
    movi.n  a11, 40
    call8   lib_umodsi3
    add.n   a5, a5, a10
.Lb_52ce22:
    L32R    a2, lit_5031e8
    slli    a10, a5, 10
    movi    a11, 0x3e8
    call8   lib_udivsi3
    movi.n  a12, 0
    mov.n   a11, a10
    l32i    a8, a2, 0x134
    addi.n  a10, a3, 4
    callx8  a8
    movi.n  a2, 0
    retw.n
.Lb_52ce3e:
    addi    a10, a3, 36
    L32R    a7, lit_5031e8
    mov.n   a11, a2
    l32i    a8, a7, 192
    movi.n  a12, 4
    callx8  a8
    addi    a10, a3, 68
    addi.n  a11, a2, 4
    addi    a6, a6, -4
    l32i    a8, a7, 192
    mov.n   a12, a6
    callx8  a8
    s32i    a6, a3, 64
    L32R    a8, lit_50328c
    movi.n  a9, 0
    s32i.n  a9, a3, 56
    s32i.n  a9, a3, 60
    l32i.n  a8, a8, 0
    movi.n  a9, 1
    s32i.n  a9, a3, 0
    l32i.n  a8, a8, 40
    s32i.n  a4, a3, 28
    callx8  a8
    l8ui    a7, a2, 2
    mov.n   a6, a10
    beqz    a7, .Lb_52ce0f
    l16ui   a5, a5, 32
    mov.n   a11, a5
    call8   lib_umodsi3
    mull    a5, a7, a5
    sub     a5, a5, a10
    j       .Lb_52ce11
    .size ccx_rm_accept_request, . - ccx_rm_accept_request

# ---- ccx_rm_timer_cb  (code 0x92ce90, data view 0x52ce90, 54 bytes)  found by: pointer in data
    .section .text.o52ce90, "ax", @progbits
    .balign 4
    .global ccx_rm_timer_cb
    .type ccx_rm_timer_cb, @function
ccx_rm_timer_cb:
    entry   a1, 32
    addmi   a12, a3, 0x1300
    l32i.n  a12, a12, 28
    l32i.n  a9, a12, 28
    addi    a11, a12, 28
    beqi    a9, 1, .Lb_52ceac
    bnei    a9, 2, .Lb_52cec4
    mov.n   a10, a3
    movi.n  a12, 0
    call8   ccx_rm_measure_done
    retw.n
.Lb_52ceac:
    mov.n   a10, a3
    movi.n  a13, 2
    movi.n  a14, 0
    addi    a15, a12, 96
    s32i    a15, a12, 84
    s32i    a15, a12, 88
    s32i.n  a14, a12, 52
    s32i.n  a14, a12, 60
    s32i.n  a13, a12, 28
    call8   ccx_rm_start_batch
.Lb_52cec4:
    retw.n
    .size ccx_rm_timer_cb, . - ccx_rm_timer_cb

# ---- ccx_rm_start_batch  (code 0x92cec8, data view 0x52cec8, 300 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o52cec8, "ax", @progbits
    .balign 4
    .global ccx_rm_start_batch
    .type ccx_rm_start_batch, @function
ccx_rm_start_batch:
    entry   a1, 48
    l32i.n  a4, a3, 56
    movi.n  a5, 0
    movi.n  a7, 0
    movi.n  a6, 0
    l32i    a15, a3, 64
    mov.n   a9, a2
    movi.n  a14, 0
    s32i.n  a14, a1, 4
    movi.n  a2, 0
    s32i.n  a9, a1, 0
    add.n   a15, a15, a3
    addi    a15, a15, 68
.Lb_52cee5:
    l16ui   a12, a4, 2
    add.n   a12, a12, a4
    addi.n  a12, a12, 4
    bltu    a15, a12, .Lb_52cf00
    bnez.n  a5, .Lb_52cf00
    l32i.n  a13, a3, 56
    s32i.n  a15, a1, 8
    beq     a13, a4, .Lb_52cf1d
    l8ui    a14, a4, 6
    bbsi    a14, 0, .Lb_52cf1d
    movi.n  a5, 1
.Lb_52cf00:
    addi.n  a15, a2, -1
    beqz    a15, .Lb_52cff2
    l32i.n  a8, a3, 32
    s32i.n  a6, a3, 24
    beqz    a8, .Lb_52cfeb
    addi.n  a10, a3, 4
    L32R    a8, lit_5031e8
    mov.n   a11, a6
    l32i    a8, a8, 0x134
    movi.n  a12, 0
    callx8  a8
    retw.n
.Lb_52cf1d:
    l8ui    a9, a4, 7
    l16ui   a13, a4, 10
    beqi    a9, 1, .Lb_52cf3a
    beqi    a9, 2, .Lb_52cf3a
    beqi    a9, 3, .Lb_52cf3a
    beqi    a9, 4, .Lb_52cf3a
    addi    a11, a9, -6
    beqz    a11, .Lb_52cfac
.Lb_52cf35:
    movi.n  a7, 1
    j       .Lb_52cfac
.Lb_52cf3a:
    beqz    a13, .Lb_52cf35
    l8ui    a14, a4, 9
    bnei    a14, 2, .Lb_52cf54
    l32i.n  a10, a1, 0
    mov.n   a11, a4
    call8   ccx_rm_send_refusal
.Lb_52cf4a:
    l16ui   a12, a4, 2
    add.n   a12, a12, a4
    addi.n  a12, a12, 4
    j       .Lb_52cf35
.Lb_52cf54:
    call8   co_get_cur_channel
    call8   wlan_freq_to_chan
    l8ui    a11, a4, 8
    beq     a10, a11, .Lb_52cf92
    l32i.n  a14, a3, 56
    movi    a15, 250
    bne     a14, a4, .Lb_52cf84
    l16ui   a8, a4, 10
    bltu    a15, a8, .Lb_52cf4a
    mov.n   a10, a11
    call8   wlan_chan_to_freq
    call8   dc_freq_to_chan_record
    l16ui   a11, a4, 10
    L32R    a12, lit_5041e0
    L32R    a13, lit_5041e4
    l32i.n  a14, a1, 0
    call8   co_start_op
.Lb_52cf84:
    movi.n  a2, 1
    l16ui   a12, a4, 2
    movi.n  a5, 1
    add.n   a12, a12, a4
    addi.n  a12, a12, 4
    j       .Lb_52cfac
.Lb_52cf92:
    l16ui   a11, a4, 10
    beqz.n  a6, .Lb_52cf9a
    bge     a11, a6, .Lb_52cf9c
.Lb_52cf9a:
    mov.n   a6, a11
.Lb_52cf9c:
    l32i.n  a10, a1, 0
    mov.n   a11, a3
    mov.n   a12, a4
    call8   ccx_rm_element_start
    l16ui   a12, a4, 2
    add.n   a12, a12, a4
    addi.n  a12, a12, 4
.Lb_52cfac:
    bnei    a7, 1, .Lb_52cfc6
    l32i.n  a13, a3, 56
    bne     a13, a4, .Lb_52cfbf
    s32i.n  a12, a3, 56
    s32i.n  a12, a3, 60
    mov.n   a4, a12
    movi.n  a7, 0
    j       .Lb_52cfe6
.Lb_52cfbf:
    l32i.n  a4, a3, 60
    movi.n  a5, 1
    j       .Lb_52cfe6
.Lb_52cfc6:
    bnez.n  a5, .Lb_52cfe4
    s32i.n  a12, a3, 60
    l32i.n  a15, a3, 32
    l32i.n  a14, a1, 4
    movi.n  a4, 1
    ssl     a14
    sll     a4, a4
    addi.n  a14, a14, 1
    s32i.n  a14, a1, 4
    or      a15, a15, a4
    s32i.n  a15, a3, 32
    mov.n   a4, a12
    j       .Lb_52cfe6
.Lb_52cfe4:
    l32i.n  a4, a3, 60
.Lb_52cfe6:
    l32i.n  a15, a1, 8
    j       .Lb_52cee5
.Lb_52cfeb:
    bnez.n  a5, .Lb_52cff2
    mov.n   a10, a3
    call8   ccx_rm_set_idle
.Lb_52cff2:
    retw.n
    .size ccx_rm_start_batch, . - ccx_rm_start_batch

# ---- ccx_rm_offchan_start_cb  (code 0x92cff4, data view 0x52cff4, 18 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o52cff4, "ax", @progbits
    .balign 4
    .global ccx_rm_offchan_start_cb
    .type ccx_rm_offchan_start_cb, @function
ccx_rm_offchan_start_cb:
    entry   a1, 32
    addmi   a11, a2, 0x1300
    l32i.n  a11, a11, 28
    mov.n   a10, a2
    addi    a11, a11, 28
    call8   ccx_rm_start_batch
    retw.n
    .size ccx_rm_offchan_start_cb, . - ccx_rm_offchan_start_cb

# ---- ccx_rm_offchan_done_cb  (code 0x92d008, data view 0x52d008, 30 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o52d008, "ax", @progbits
    .balign 4
    .global ccx_rm_offchan_done_cb
    .type ccx_rm_offchan_done_cb, @function
ccx_rm_offchan_done_cb:
    entry   a1, 32
    addmi   a4, a2, 0x1300
    l32i.n  a4, a4, 28
    addi    a4, a4, 28
    call8   co_return_to_home
    mov.n   a10, a2
    mov.n   a11, a4
    movi.n  a8, 1
    mov.n   a12, a3
    movnez  a12, a8, a12
    call8   ccx_rm_measure_done
    retw.n
    .size ccx_rm_offchan_done_cb, . - ccx_rm_offchan_done_cb

# ---- ccx_rm_measure_done  (code 0x92d028, data view 0x52d028, 181 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o52d028, "ax", @progbits
    .balign 4
    .global ccx_rm_measure_done
    .type ccx_rm_measure_done, @function
ccx_rm_measure_done:
    entry   a1, 48
    s32i.n  a2, a1, 0
    L32R    a8, lit_5031e8
    addi.n  a10, a3, 4
    l32i    a8, a8, 0x138
    s32i.n  a10, a1, 4
    callx8  a8
    l32i.n  a5, a3, 56
    movi.n  a7, 0
    movi.n  a6, 0
    l32i.n  a11, a3, 60
    movi.n  a2, 1
.Lb_52d044:
    bgeu    a5, a11, .Lb_52d0ac
    l32i.n  a15, a3, 32
    ssl     a6
    sll     a14, a2
    bnone   a14, a15, .Lb_52d0ac
    l8ui    a9, a5, 7
    l16ui   a12, a5, 10
    beqi    a9, 1, .Lb_52d074
    beqi    a9, 2, .Lb_52d074
    beqi    a9, 3, .Lb_52d074
    beqi    a9, 4, .Lb_52d074
    bnei    a9, 6, .Lb_52d086
    movi.n  a10, -1
    xor     a10, a14, a10
    and     a10, a15, a10
    s32i.n  a10, a3, 32
    j       .Lb_52d086
.Lb_52d074:
    l32i.n  a13, a3, 24
    bge     a13, a12, .Lb_52d092
    beqi    a4, 1, .Lb_52d092
    sub     a12, a12, a13
    beqz.n  a7, .Lb_52d084
    bge     a12, a7, .Lb_52d086
.Lb_52d084:
    mov.n   a7, a12
.Lb_52d086:
    l16ui   a8, a5, 2
    addi.n  a6, a6, 1
    add.n   a5, a8, a5
    addi.n  a5, a5, 4
    j       .Lb_52d044
.Lb_52d092:
    l32i.n  a10, a1, 0
    mov.n   a11, a3
    mov.n   a12, a5
    mov.n   a13, a4
    movi.n  a9, -1
    xor     a9, a14, a9
    and     a9, a15, a9
    s32i.n  a9, a3, 32
    call8   ccx_rm_element_done
    l32i.n  a11, a3, 60
    j       .Lb_52d086
.Lb_52d0ac:
    beqz.n  a7, .Lb_52d0c5
    l32i.n  a10, a1, 4
    L32R    a8, lit_5031e8
    mov.n   a11, a7
    l32i    a8, a8, 0x134
    movi.n  a12, 0
    callx8  a8
    l32i.n  a9, a3, 24
    add.n   a9, a9, a7
    s32i.n  a9, a3, 24
    retw.n
.Lb_52d0c5:
    s32i.n  a11, a3, 56
    movi.n  a10, 0
    s32i.n  a10, a3, 24
    bnez.n  a4, .Lb_52d0d6
    l32i.n  a10, a1, 0
    mov.n   a11, a3
    call8   ccx_rm_start_batch
    retw.n
.Lb_52d0d6:
    mov.n   a10, a3
    call8   ccx_rm_set_idle
    retw.n
    .size ccx_rm_measure_done, . - ccx_rm_measure_done

# ---- ccx_rm_send_refusal  (code 0x92d0e0, data view 0x52d0e0, 217 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52d0e0, "ax", @progbits
    .balign 4
    .global ccx_rm_send_refusal
    .type ccx_rm_send_refusal, @function
ccx_rm_send_refusal:
    entry   a1, 48
    mov.n   a10, a2
    movi.n  a12, 0
    addmi   a4, a2, 0x1300
    l32i.n  a4, a4, 28
    movi    a11, 244
    addi    a4, a4, 28
    add.n   a11, a4, a11
    call8   wlan_node_find
    movi.n  a12, 50
    movi    a13, 129
    mov.n   a14, a1
    mov.n   a7, a10
    s32i.n  a4, a1, 8
    mov.n   a10, a2
    mov.n   a11, a7
    call8   ccx_iapp_alloc_frame
    l32i.n  a5, a10, 16
    l16ui   a13, a5, 74
    l32i    a4, a5, 76
    mov.n   a6, a10
    add.n   a4, a4, a13
    bnez.n  a4, .Lb_52d11b
    movi.n  a2, -1
    retw.n
.Lb_52d11b:
    movi.n  a14, 0
    movi.n  a15, 4
    addi.n  a9, a13, 2
    l32i.n  a11, a1, 8
    movi.n  a13, 0
    srli    a10, a9, 8
    l16ui   a11, a11, 36
    s8i     a11, a4, 0
    srli    a12, a11, 8
    s8i     a12, a4, 1
    movi.n  a12, 39
    s8i     a10, a5, 75
    s8i     a9, a5, 74
    l8ui    a8, a1, 4
    movi.n  a9, -2
    or      a8, a8, a15
    and     a8, a8, a9
    movi.n  a9, -3
    and     a8, a8, a9
    movi    a9, -249
    and     a8, a8, a9
    s8i     a8, a1, 4
    L32R    a8, lit_5031e8
    s8i     a15, a4, 4
    s8i     a14, a4, 5
    s8i     a12, a4, 2
    s8i     a13, a4, 3
    movi.n  a12, 1
    l16ui   a10, a3, 4
    s8i     a10, a4, 6
    srli    a11, a10, 8
    addi.n  a10, a4, 8
    s8i     a11, a4, 7
    l8ui    a9, a3, 7
    s8i     a9, a4, 9
    l32i    a8, a8, 192
    addi.n  a11, a1, 4
    callx8  a8
    mov.n   a10, a2
    mov.n   a12, a6
    mov.n   a13, a7
    movi.n  a11, 8
    l8ui    a14, a3, 8
    s8i     a14, a4, 10
    l8ui    a9, a3, 9
    s8i     a9, a4, 11
    l16ui   a8, a3, 10
    s8i     a8, a4, 12
    srli    a8, a8, 8
    s8i     a8, a4, 13
    l16ui   a15, a5, 74
    l32i.n  a14, a1, 0
    addi.n  a15, a15, 12
    s8i     a15, a5, 74
    srli    a15, a15, 8
    s8i     a15, a5, 75
    call8   ccx_iapp_finish_and_send
    mov.n   a2, a10
    retw.n
    .size ccx_rm_send_refusal, . - ccx_rm_send_refusal

# ---- ccx_rm_element_done  (code 0x92d1bc, data view 0x52d1bc, 38 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52d1bc, "ax", @progbits
    .balign 4
    .global ccx_rm_element_done
    .type ccx_rm_element_done, @function
ccx_rm_element_done:
    entry   a1, 32
    l8ui    a9, a4, 7
    beqi    a9, 1, .Lb_52d1d6
    beqi    a9, 2, .Lb_52d1d6
    bnei    a9, 3, .Lb_52d1d6
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a12, a4
    mov.n   a13, a5
    call8   ccx_rm_beacon_meas_stop
.Lb_52d1d6:
    mov.n   a10, a2
    mov.n   a11, a4
    movi    a12, 0x100
    call8   ccx_rm_send_report
    retw.n
    .size ccx_rm_element_done, . - ccx_rm_element_done

# ---- ccx_rm_element_start  (code 0x92d1e4, data view 0x52d1e4, 26 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52d1e4, "ax", @progbits
    .balign 4
    .global ccx_rm_element_start
    .type ccx_rm_element_start, @function
ccx_rm_element_start:
    entry   a1, 32
    l8ui    a9, a4, 7
    beqi    a9, 1, .Lb_52d1fc
    beqi    a9, 2, .Lb_52d1fc
    bnei    a9, 3, .Lb_52d1fc
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a12, a4
    call8   ccx_rm_beacon_meas_start
.Lb_52d1fc:
    retw.n
    .size ccx_rm_element_start, . - ccx_rm_element_start

# ---- ccx_rm_send_report  (code 0x92d200, data view 0x52d200, 137 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52d200, "ax", @progbits
    .balign 4
    .global ccx_rm_send_report
    .type ccx_rm_send_report, @function
ccx_rm_send_report:
    entry   a1, 48
    mov.n   a10, a2
    movi.n  a12, 0
    addmi   a4, a2, 0x1300
    l32i.n  a4, a4, 28
    movi    a11, 244
    addi    a4, a4, 28
    add.n   a11, a4, a11
    call8   wlan_node_find
    movi.n  a12, 50
    movi    a13, 129
    mov.n   a7, a10
    mov.n   a14, a1
    mov.n   a10, a2
    mov.n   a11, a7
    call8   ccx_iapp_alloc_frame
    l32i.n  a5, a10, 16
    l16ui   a15, a5, 74
    l32i    a9, a5, 76
    mov.n   a6, a10
    add.n   a9, a9, a15
    bnez.n  a9, .Lb_52d239
    movi.n  a2, -1
    retw.n
.Lb_52d239:
    addi.n  a12, a9, 2
    addi.n  a15, a15, 2
    l16ui   a13, a4, 36
    s8i     a13, a9, 0
    srli    a11, a15, 8
    srli    a13, a13, 8
    s8i     a13, a9, 1
    s32i.n  a12, a1, 4
    s8i     a15, a5, 74
    s8i     a11, a5, 75
    l8ui    a10, a3, 7
    movi.n  a11, 0
    beqi    a10, 3, .Lb_52d25f
    j       .Lb_52d26f
.Lb_52d25f:
    mov.n   a11, a4
    mov.n   a12, a3
    mov.n   a10, a2
    addi.n  a13, a1, 4
    call8   ccx_rm_build_beacon_report
    mov.n   a11, a10
    l16ui   a15, a5, 74
.Lb_52d26f:
    mov.n   a10, a2
    mov.n   a12, a6
    mov.n   a13, a7
    add.n   a14, a11, a15
    s8i     a14, a5, 74
    srli    a15, a14, 8
    s8i     a15, a5, 75
    l32i.n  a14, a1, 0
    call8   ccx_iapp_finish_and_send
    mov.n   a2, a10
    retw.n
    .size ccx_rm_send_report, . - ccx_rm_send_report

# ---- ccx_rm_write_report_elem_hdr  (code 0x92d28c, data view 0x52d28c, 85 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52d28c, "ax", @progbits
    .balign 4
    .global ccx_rm_write_report_elem_hdr
    .type ccx_rm_write_report_elem_hdr, @function
ccx_rm_write_report_elem_hdr:
    entry   a1, 32
    addi.n  a11, a3, 6
    movi.n  a12, 1
    movi.n  a15, 0
    movi.n  a13, 39
    l32i.n  a2, a4, 0
    addi.n  a9, a5, 4
    srli    a8, a9, 8
    addi.n  a10, a2, 6
    s8i     a13, a2, 0
    s8i     a15, a2, 1
    l16ui   a14, a3, 4
    s8i     a14, a2, 4
    srli    a14, a14, 8
    s8i     a14, a2, 5
    l8ui    a13, a3, 7
    s8i     a13, a2, 7
    s8i     a9, a2, 2
    s8i     a8, a2, 3
    call8   cmnos_memcpy
    l8ui    a10, a3, 8
    s8i     a10, a2, 8
    l8ui    a9, a3, 9
    s8i     a9, a2, 9
    l16ui   a15, a3, 10
    l32i.n  a14, a4, 0
    srli    a8, a15, 8
    s8i     a15, a2, 10
    s8i     a8, a2, 11
    addi.n  a2, a14, 12
    s32i.n  a2, a4, 0
    retw.n
    .size ccx_rm_write_report_elem_hdr, . - ccx_rm_write_report_elem_hdr

# ---- ccx_copy_ie  (code 0x92d2e4, data view 0x52d2e4, 35 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52d2e4, "ax", @progbits
    .balign 4
    .global ccx_copy_ie
    .type ccx_copy_ie, @function
ccx_copy_ie:
    entry   a1, 32
    l32i.n  a10, a3, 0
    mov.n   a11, a4
    L32R    a8, lit_5031e8
    l8ui    a4, a4, 1
    l32i    a8, a8, 192
    addi.n  a4, a4, 2
    extui   a4, a4, 0, 8
    mov.n   a12, a4
    callx8  a8
    s8i     a4, a5, 0
    l32i.n  a2, a3, 0
    add.n   a2, a4, a2
    retw.n
    .size ccx_copy_ie, . - ccx_copy_ie

# ---- ccx_parse_dtpc_ie  (code 0x92d308, data view 0x52d308, 67 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o52d308, "ax", @progbits
    .balign 4
    .global ccx_parse_dtpc_ie
    .type ccx_parse_dtpc_ie, @function
ccx_parse_dtpc_ie:
    entry   a1, 32
    l8ui    a2, a3, 1
    l8ui    a4, a3, 2
    bltui   a2, 5, .Lb_52d341
    l8ui    a6, a3, 4
    l8ui    a8, a3, 5
    l8ui    a5, a3, 3
    slli    a8, a8, 24
    slli    a5, a5, 8
    slli    a6, a6, 16
    or      a4, a4, a5
    L32R    a5, lit_5041cc
    or      a6, a6, a8
    or      a4, a4, a6
    bne     a4, a5, .Lb_52d341
    l8ui    a9, a3, 0
    movi    a10, 150
    bne     a9, a10, .Lb_52d341
    beqi    a2, 6, .Lb_52d346
.Lb_52d341:
    L32R    a2, lit_503560
    retw.n
.Lb_52d346:
    l8ui    a2, a3, 6
    retw.n
    .size ccx_parse_dtpc_ie, . - ccx_parse_dtpc_ie

# ---- ccx_apply_dtpc_power  (code 0x92d34c, data view 0x52d34c, 12 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o52d34c, "ax", @progbits
    .balign 4
    .global ccx_apply_dtpc_power
    .type ccx_apply_dtpc_power, @function
ccx_apply_dtpc_power:
    entry   a1, 32
    mov.n   a10, a3
    movi.n  a11, 1
    call8   pm_set_txpower_limit
    retw.n
    .size ccx_apply_dtpc_power, . - ccx_apply_dtpc_power

# ---- ccx_tsid_to_ac  (code 0x92d358, data view 0x52d358, 50 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o52d358, "ax", @progbits
    .balign 4
    .global ccx_tsid_to_ac
    .type ccx_tsid_to_ac, @function
ccx_tsid_to_ac:
    entry   a1, 32
    extui   a4, a3, 0, 16
    movi.n  a3, 0
.Lb_52d360:
    mov.n   a10, a2
    mov.n   a11, a3
    call8   txrx_tspec_get
    l32i.n  a8, a10, 0
    l16ui   a9, a10, 6
    beqz.n  a8, .Lb_52d374
    extui   a9, a9, 9, 4
    beq     a4, a9, .Lb_52d37c
.Lb_52d374:
    addi.n  a3, a3, 1
    extui   a3, a3, 0, 8
    bnei    a3, 4, .Lb_52d360
.Lb_52d37c:
    addi    a9, a3, -4
    movi    a8, 255
    extui   a2, a3, 0, 8
    moveqz  a2, a8, a9
    retw.n
    .size ccx_tsid_to_ac, . - ccx_tsid_to_ac

# ---- ccx_ac_tsid  (code 0x92d38c, data view 0x52d38c, 27 bytes)
#      module -; name confidence low; callers=1
    .section .text.o52d38c, "ax", @progbits
    .balign 4
    .global ccx_ac_tsid
    .type ccx_ac_tsid, @function
ccx_ac_tsid:
    entry   a1, 32
    mov.n   a11, a3
    mov.n   a10, a2
    call8   txrx_tspec_get
    l32i.n  a8, a10, 0
    l16ui   a2, a10, 6
    beqz.n  a8, .Lb_52d3a2
    extui   a2, a2, 9, 4
    retw.n
.Lb_52d3a2:
    movi    a2, 255
    retw.n
    .size ccx_ac_tsid, . - ccx_ac_tsid

# ---- ccx_tsm_init  (code 0x92d3a8, data view 0x52d3a8, 50 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52d3a8, "ax", @progbits
    .balign 4
    .global ccx_tsm_init
    .type ccx_tsm_init, @function
ccx_tsm_init:
    entry   a1, 32
    L32R    a11, lit_5041e8
    mov.n   a12, a2
    L32R    a4, lit_5031e8
    movi    a10, 0x2b0
    l32i    a8, a4, 0x140
    add.n   a10, a3, a10
    callx8  a8
    movi.n  a12, 6
    l32i    a8, a4, 192
    movi    a10, 0x2e8
    movi    a11, 0x1d4
    add.n   a11, a2, a11
    add.n   a10, a3, a10
    callx8  a8
    movi    a10, 0x2ac
    add.n   a10, a3, a10
    call8   ccx_tsm_set_idle
    retw.n
    .size ccx_tsm_init, . - ccx_tsm_init

# ---- ccx_tsm_set_idle  (code 0x92d3dc, data view 0x52d3dc, 9 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52d3dc, "ax", @progbits
    .balign 4
    .global ccx_tsm_set_idle
    .type ccx_tsm_set_idle, @function
ccx_tsm_set_idle:
    entry   a1, 32
    movi.n  a3, 0
    s32i.n  a3, a2, 0
    retw.n
    .size ccx_tsm_set_idle, . - ccx_tsm_set_idle

# ---- ccx_tsm_ie_update  (code 0x92d3e8, data view 0x52d3e8, 75 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o52d3e8, "ax", @progbits
    .balign 4
    .global ccx_tsm_ie_update
    .type ccx_tsm_ie_update, @function
ccx_tsm_ie_update:
    entry   a1, 32
    mov.n   a11, a4
    addmi   a3, a2, 0x1300
    l32i.n  a3, a3, 28
    movi    a6, 0x2ac
    add.n   a3, a3, a6
    L32R    a6, lit_5031e8
    movi.n  a12, 10
    l32i    a8, a6, 192
    addi    a10, a3, 72
    callx8  a8
    addi    a10, a3, 82
    movi.n  a11, 0
    l32i    a8, a6, 188
    movi.n  a12, 24
    callx8  a8
    bnez.n  a5, .Lb_52d428
    l8ui    a9, a4, 7
    bnei    a9, 1, .Lb_52d42f
    l32i.n  a10, a3, 0
    bnez.n  a10, .Lb_52d42f
    mov.n   a10, a2
    mov.n   a11, a3
    call8   ccx_tsm_start
    j       .Lb_52d42f
.Lb_52d428:
    mov.n   a10, a2
    mov.n   a11, a3
    call8   ccx_tsm_stop
.Lb_52d42f:
    movi.n  a2, 28
    retw.n
    .size ccx_tsm_ie_update, . - ccx_tsm_ie_update

# ---- ccx_tsm_timer_cb  (code 0x92d434, data view 0x52d434, 62 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o52d434, "ax", @progbits
    .balign 4
    .global ccx_tsm_timer_cb
    .type ccx_tsm_timer_cb, @function
ccx_tsm_timer_cb:
    entry   a1, 32
    movi    a4, 0x2ac
    L32R    a5, lit_5031e8
    addmi   a2, a3, 0x1300
    l32i.n  a2, a2, 28
    l32i    a8, a5, 0x138
    add.n   a2, a2, a4
    addi.n  a4, a2, 4
    mov.n   a10, a4
    callx8  a8
    l16ui   a10, a2, 80
    movi    a11, 0x3e8
    slli    a10, a10, 10
    call8   lib_udivsi3
    movi.n  a12, 0
    mov.n   a11, a10
    l32i    a8, a5, 0x134
    mov.n   a10, a4
    callx8  a8
    mov.n   a10, a3
    mov.n   a11, a2
    movi    a12, 0x200
    call8   ccx_tsm_send_report
    retw.n
    .size ccx_tsm_timer_cb, . - ccx_tsm_timer_cb

# ---- ccx_tsm_stop  (code 0x92d474, data view 0x52d474, 34 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52d474, "ax", @progbits
    .balign 4
    .global ccx_tsm_stop
    .type ccx_tsm_stop, @function
ccx_tsm_stop:
    entry   a1, 32
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x138
    addi.n  a10, a3, 4
    callx8  a8
    l32i.n  a9, a3, 0
    beqz.n  a9, .Lb_52d494
    mov.n   a10, a2
    mov.n   a11, a3
    movi    a12, 0x200
    call8   ccx_tsm_send_report
    movi.n  a10, 0
    s32i.n  a10, a3, 0
.Lb_52d494:
    retw.n
    .size ccx_tsm_stop, . - ccx_tsm_stop

# ---- ccx_tsm_start  (code 0x92d498, data view 0x52d498, 63 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52d498, "ax", @progbits
    .balign 4
    .global ccx_tsm_start
    .type ccx_tsm_start, @function
ccx_tsm_start:
    entry   a1, 32
    mov.n   a10, a2
    l16ui   a4, a3, 80
    l8ui    a11, a3, 78
    slli    a4, a4, 10
    call8   ccx_tsid_to_ac
    movi    a11, 0x3e8
    mov.n   a2, a10
    movi.n  a8, 2
    mov.n   a10, a4
    s32i.n  a8, a3, 0
    L32R    a4, lit_5031e8
    call8   lib_udivsi3
    movi.n  a12, 0
    mov.n   a11, a10
    l32i    a8, a4, 0x134
    addi.n  a10, a3, 4
    callx8  a8
    mov.n   a10, a2
    call8   txrx_ac_stats_ptr
    movi.n  a11, 0
    l32i    a8, a4, 188
    movi.n  a12, 24
    callx8  a8
    retw.n
    .size ccx_tsm_start, . - ccx_tsm_start

# ---- ccx_tsm_send_report  (code 0x92d4d8, data view 0x52d4d8, 338 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o52d4d8, "ax", @progbits
    .balign 4
    .global ccx_tsm_send_report
    .type ccx_tsm_send_report, @function
ccx_tsm_send_report:
    entry   a1, 48
    call8   cm_get_stats
    mov.n   a5, a10
    l8ui    a11, a3, 78
    mov.n   a10, a2
    call8   ccx_tsid_to_ac
    call8   txrx_ac_stats_ptr
    movi.n  a12, 50
    movi    a13, 129
    mov.n   a14, a1
    mov.n   a4, a10
    movi    a7, 0x244
    mov.n   a10, a2
    add.n   a7, a2, a7
    mov.n   a11, a7
    call8   ccx_iapp_alloc_frame
    movi.n  a11, 0
    movi.n  a12, 6
    mov.n   a6, a10
    L32R    a8, lit_5031e8
    l32i.n  a9, a1, 0
    l32i    a8, a8, 188
    addi.n  a10, a9, 4
    callx8  a8
    addi.n  a14, a1, 4
    l32i.n  a12, a6, 16
    movi.n  a15, 32
    l16ui   a10, a12, 74
    l32i    a13, a12, 76
    movi.n  a11, 0
    add.n   a13, a13, a10
    s8i     a11, a13, 1
    s8i     a11, a13, 0
    addi    a10, a10, 34
    addi.n  a13, a13, 2
    s32i.n  a13, a1, 4
    s8i     a10, a12, 74
    movi.n  a13, 6
    srli    a10, a10, 8
    s8i     a10, a12, 75
    mov.n   a10, a2
    movi.n  a12, 0
    call8   ccx_tsm_write_report_elem_hdr
    movi.n  a11, 0
    movi.n  a12, 24
    s32i.n  a10, a1, 4
    L32R    a8, lit_5031e8
    addi    a3, a10, -24
    l32i    a8, a8, 188
    mov.n   a10, a3
    callx8  a8
    l16ui   a8, a4, 0
    s8i     a8, a3, 0
    srli    a8, a8, 8
    s8i     a8, a3, 1
    l16ui   a15, a4, 2
    s8i     a15, a3, 2
    srli    a15, a15, 8
    s8i     a15, a3, 3
    l16ui   a14, a4, 4
    s8i     a14, a3, 4
    srli    a14, a14, 8
    s8i     a14, a3, 5
    l16ui   a13, a4, 6
    s8i     a13, a3, 6
    srli    a13, a13, 8
    s8i     a13, a3, 7
    l16ui   a12, a4, 8
    s8i     a12, a3, 8
    srli    a12, a12, 8
    s8i     a12, a3, 9
    l16ui   a12, a4, 10
    l16ui   a11, a4, 16
    l32i.n  a10, a4, 12
    sub     a11, a11, a12
    beqz.n  a10, .Lb_52d5bc
    beqz.n  a11, .Lb_52d5bc
    call8   lib_udivsi3
    srli    a9, a10, 8
    l16ui   a12, a4, 10
    s8i     a10, a3, 12
    s8i     a9, a3, 13
    srli    a9, a9, 8
    s8i     a9, a3, 14
    srli    a9, a9, 8
    s8i     a9, a3, 15
.Lb_52d5bc:
    srli    a14, a12, 8
    l16ui   a13, a4, 16
    l32i.n  a10, a5, 0
    l8ui    a11, a4, 20
    s8i     a12, a3, 10
    s8i     a13, a3, 16
    s8i     a14, a3, 11
    srli    a13, a13, 8
    s8i     a13, a3, 17
    bgeu    a11, a10, .Lb_52d61d
    l8ui    a13, a3, 20
    l32i.n  a15, a5, 16
    s8i     a15, a3, 18
    sub     a13, a10, a13
    srli    a15, a15, 8
    s8i     a15, a3, 19
.Lb_52d5ea:
    mov.n   a10, a4
    movi.n  a11, 0
    L32R    a8, lit_5031e8
    s8i     a13, a3, 20
    l32i    a8, a8, 188
    movi.n  a12, 24
    callx8  a8
    mov.n   a10, a2
    mov.n   a12, a6
    mov.n   a13, a7
    movi.n  a11, 32
    l32i.n  a14, a5, 0
    l32i.n  a9, a5, 16
    s8i     a9, a4, 18
    s8i     a14, a4, 20
    l32i.n  a14, a1, 0
    srli    a9, a9, 8
    s8i     a9, a4, 19
    call8   ccx_iapp_finish_and_send
    mov.n   a2, a10
    retw.n
.Lb_52d61d:
    movi.n  a13, 0
    movi.n  a15, 0
    s8i     a15, a3, 19
    s8i     a13, a3, 18
    j       .Lb_52d5ea
    .size ccx_tsm_send_report, . - ccx_tsm_send_report

# ---- ccx_tsm_write_report_elem_hdr  (code 0x92d62c, data view 0x52d62c, 51 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52d62c, "ax", @progbits
    .balign 4
    .global ccx_tsm_write_report_elem_hdr
    .type ccx_tsm_write_report_elem_hdr, @function
ccx_tsm_write_report_elem_hdr:
    entry   a1, 32
    movi.n  a8, 39
    movi.n  a10, 0
    srli    a11, a3, 8
    addi    a12, a7, -4
    l32i.n  a9, a6, 0
    srli    a13, a12, 8
    s8i     a12, a9, 2
    s8i     a10, a9, 1
    s8i     a3, a9, 4
    s8i     a11, a9, 5
    s8i     a13, a9, 3
    s8i     a5, a9, 7
    s8i     a4, a9, 6
    l32i.n  a2, a6, 0
    s8i     a8, a9, 0
    addi    a2, a2, 32
    s32i.n  a2, a6, 0
    retw.n
    .size ccx_tsm_write_report_elem_hdr, . - ccx_tsm_write_report_elem_hdr

# ---- ccx_iapp_finish_and_send  (code 0x92d660, data view 0x52d660, 58 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o52d660, "ax", @progbits
    .balign 4
    .global ccx_iapp_finish_and_send
    .type ccx_iapp_finish_and_send, @function
ccx_iapp_finish_and_send:
    entry   a1, 32
    mov.n   a11, a4
    l32i.n  a10, a4, 16
    addi    a8, a3, 18
    extui   a9, a8, 0, 8
    slli    a9, a9, 8
    s32i    a5, a10, 68
    extui   a8, a8, 8, 8
    mov.n   a10, a2
    or      a8, a8, a9
    s8i     a8, a6, 0
    srli    a9, a8, 8
    s8i     a9, a6, 1
    call8   txrx_encap_and_send
    beqz.n  a10, .Lb_52d696
    mov.n   a10, a2
    mov.n   a11, a4
    movi.n  a12, 0
    call8   txrx_tx_buf_release
    movi.n  a2, -1
    retw.n
.Lb_52d696:
    movi.n  a2, 0
    retw.n
    .size ccx_iapp_finish_and_send, . - ccx_iapp_finish_and_send

# ---- ccx_iapp_alloc_frame  (code 0x92d69c, data view 0x52d69c, 267 bytes)  found by: call
#      module -; name confidence low; callers=5
    .section .text.o52d69c, "ax", @progbits
    .balign 4
    .global ccx_iapp_alloc_frame
    .type ccx_iapp_alloc_frame, @function
ccx_iapp_alloc_frame:
    entry   a1, 64
    s32i.n  a4, a1, 12
    mov.n   a9, a5
    movi.n  a7, 64
    movi.n  a8, 3
    movi    a11, 170
    s8i     a11, a1, 0
    s8i     a11, a1, 1
    s8i     a8, a1, 2
    s8i     a7, a1, 4
    movi    a5, 150
    s32i.n  a9, a1, 8
    s8i     a5, a1, 5
    movi.n  a5, 0
    s8i     a5, a1, 3
    s8i     a5, a1, 6
    s8i     a5, a1, 7
    bnez.n  a3, .Lb_52d6d6
    L32R    a12, lit_5041ec
    memw
    l32i.n  a12, a12, 0
    memw
.Lb_52d6d6:
    call8   txrx_get_rm_buffer
    mov.n   a4, a10
    bnez.n  a10, .Lb_52d6e2
    movi.n  a4, 0
    j       .Lb_52d7a3
.Lb_52d6e2:
    mov.n   a11, a3
    movi.n  a12, 6
    l32i.n  a7, a10, 16
    L32R    a5, lit_5031e8
    s32i    a3, a7, 68
    l32i    a8, a5, 192
    addi    a10, a7, 102
    callx8  a8
    addi    a10, a7, 108
    movi.n  a12, 6
    l32i    a8, a5, 192
    movi    a11, 0x1d4
    add.n   a11, a2, a11
    s32i.n  a11, a1, 16
    callx8  a8
    addi    a12, a7, 80
    l32i    a2, a7, 76
    movi.n  a13, 0
    movi.n  a14, 0
    s8i     a14, a7, 115
    s8i     a13, a7, 114
    addi    a13, a2, -14
    bgeu    a13, a12, .Lb_52d730
    memw
    L32R    a15, lit_5032e0
    L32R    a15, lit_5032e8
    L32R    a15, lit_5041f0
    l32i.n  a15, a15, 0
    memw
.Lb_52d730:
    mov.n   a10, a2
    mov.n   a11, a1
    movi.n  a12, 8
    s8i     a13, a7, 76
    l16ui   a9, a7, 74
    srli    a13, a13, 8
    s8i     a13, a7, 77
    addi.n  a9, a9, 14
    s8i     a9, a7, 74
    srli    a13, a13, 8
    srli    a9, a9, 8
    s8i     a13, a7, 78
    srli    a13, a13, 8
    s8i     a13, a7, 79
    l32i    a8, a5, 192
    s8i     a9, a7, 75
    callx8  a8
    mov.n   a11, a3
    addi.n  a10, a2, 12
    l32i.n  a9, a1, 8
    l32i.n  a12, a1, 12
    l16ui   a14, a7, 74
    addi.n  a13, a2, 8
    addi.n  a14, a14, 8
    s8i     a14, a7, 74
    srli    a14, a14, 8
    s8i     a14, a7, 75
    s32i.n  a13, a6, 0
    s8i     a12, a2, 10
    s8i     a9, a2, 11
    l32i    a8, a5, 192
    movi.n  a12, 6
    callx8  a8
    addi    a10, a2, 18
    l32i.n  a11, a1, 16
    l32i    a8, a5, 192
    movi.n  a12, 6
    callx8  a8
    l16ui   a9, a7, 74
    addi    a9, a9, 16
    s8i     a9, a7, 74
    srli    a9, a9, 8
    s8i     a9, a7, 75
.Lb_52d7a3:
    mov.n   a2, a4
    retw.n
    .size ccx_iapp_alloc_frame, . - ccx_iapp_alloc_frame

# ---- word_clear  (code 0x92d7a8, data view 0x52d7a8, 9 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52d7a8, "ax", @progbits
    .balign 4
    .global word_clear
    .type word_clear, @function
word_clear:
    entry   a1, 32
    movi.n  a3, 0
    s32i.n  a3, a2, 0
    retw.n
    .size word_clear, . - word_clear
