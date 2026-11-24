# unassigned_518000.S - functions with no module yet, stock addresses 0x518000..+0x4000; one section per function (.text.o<stock address>), placed by athwlan.ld

# ---- pm_adhoc_sleep_if_idle  (code 0x918158, data view 0x518158, 45 bytes)  found by: call
#      module -; name confidence low; callers=6
    .section .text.o518158, "ax", @progbits
    .balign 4
    .global pm_adhoc_sleep_if_idle
    .type pm_adhoc_sleep_if_idle, @function
pm_adhoc_sleep_if_idle:
    entry   a1, 32
    L32R    a2, lit_5033d4
    l16ui   a8, a2, 32
    l16ui   a9, a2, 34
    bnez.n  a8, .Lb_518183
    bnez.n  a9, .Lb_518183
    l16ui   a10, a2, 62
    bbci    a10, 8, .Lb_518183
    movi.n  a10, 1
    movi.n  a11, 4
    call8   pm_set_powermode
    l16ui   a11, a2, 62
    movi    a12, 0xfffffeff
    and     a11, a11, a12
    s16i    a11, a2, 62
    retw.n
.Lb_518183:
    retw.n
    .size pm_adhoc_sleep_if_idle, . - pm_adhoc_sleep_if_idle

# ---- pm_adhoc_peer_set_active  (code 0x918188, data view 0x518188, 43 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o518188, "ax", @progbits
    .balign 4
    .global pm_adhoc_peer_set_active
    .type pm_adhoc_peer_set_active, @function
pm_adhoc_peer_set_active:
    entry   a1, 32
    L32R    a4, lit_5033d4
    movi.n  a5, 1
    movi    a10, 0x100
    l8ui    a8, a3, 132
    l16ui   a9, a3, 210
    ssl     a8
    or      a9, a9, a10
    or      a9, a9, a5
    s16i    a9, a3, 210
    l16ui   a2, a4, 32
    sll     a5, a5
    or      a2, a2, a5
    s16i    a2, a4, 32
    retw.n
    .size pm_adhoc_peer_set_active, . - pm_adhoc_peer_set_active

# ---- pm_adhoc_peer_clear_active  (code 0x9181b4, data view 0x5181b4, 58 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o5181b4, "ax", @progbits
    .balign 4
    .global pm_adhoc_peer_clear_active
    .type pm_adhoc_peer_clear_active, @function
pm_adhoc_peer_clear_active:
    entry   a1, 32
    movi    a10, 188
    L32R    a8, lit_5031e8
    movi.n  a15, -1
    movi.n  a14, 1
    L32R    a13, lit_5033d4
    l8ui    a9, a3, 132
    l16ui   a12, a13, 32
    ssl     a9
    sll     a14, a14
    xor     a14, a14, a15
    and     a12, a12, a14
    s16i    a12, a13, 32
    l16ui   a9, a3, 210
    movi.n  a11, -2
    and     a9, a9, a11
    s16i    a9, a3, 210
    l32i    a8, a8, 0x138
    add.n   a10, a3, a10
    callx8  a8
    retw.n
    .size pm_adhoc_peer_clear_active, . - pm_adhoc_peer_clear_active

# ---- pm_adhoc_release_peer_queues  (code 0x9181f0, data view 0x5181f0, 55 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o5181f0, "ax", @progbits
    .balign 4
    .global pm_adhoc_release_peer_queues
    .type pm_adhoc_release_peer_queues, @function
pm_adhoc_release_peer_queues:
    entry   a1, 32
    L32R    a3, lit_5033d4
    L32R    a10, lit_503474
    l16ui   a8, a3, 32
    l16ui   a9, a3, 62
    and     a8, a8, a10
    s16i    a8, a3, 32
    bbci    a9, 2, .Lb_51821d
    bbsi    a9, 5, .Lb_51821d
    mov.n   a10, a2
    call8   txrx_ibss_send_to_awake_peers
    l16ui   a9, a3, 62
    beqz.n  a10, .Lb_51821d
    movi.n  a12, 32
    or      a9, a9, a12
    s16i    a9, a3, 62
.Lb_51821d:
    movi.n  a13, -17
    and     a13, a9, a13
    s16i    a13, a3, 62
    retw.n
    .size pm_adhoc_release_peer_queues, . - pm_adhoc_release_peer_queues

# ---- pm_adhoc_group_tx_done  (code 0x918228, data view 0x518228, 50 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o518228, "ax", @progbits
    .balign 4
    .global pm_adhoc_group_tx_done
    .type pm_adhoc_group_tx_done, @function
pm_adhoc_group_tx_done:
    entry   a1, 32
    L32R    a9, lit_5033d4
    l8ui    a8, a9, 60
    l16ui   a10, a9, 62
    beqz.n  a8, .Lb_518258
    bbsi    a10, 0, .Lb_518258
    l8ui    a11, a9, 78
    l16ui   a12, a9, 36
    beqz.n  a11, .Lb_518258
    beqz.n  a12, .Lb_518258
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a12, a4
    call8   txrx_ibss_peer_frame_done
    beqz.n  a10, .Lb_518258
    mov.n   a10, a2
    call8   pm_adhoc_release_peer_queues
    mov.n   a10, a2
    call8   pm_adhoc_sleep_if_idle
.Lb_518258:
    retw.n
    .size pm_adhoc_group_tx_done, . - pm_adhoc_group_tx_done

# ---- pm_adhoc_peer_tx_done  (code 0x91825c, data view 0x51825c, 164 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51825c, "ax", @progbits
    .balign 4
    .global pm_adhoc_peer_tx_done
    .type pm_adhoc_peer_tx_done, @function
pm_adhoc_peer_tx_done:
    entry   a1, 32
    L32R    a6, lit_5033d4
    l8ui    a8, a6, 60
    l16ui   a9, a6, 62
    beqz    a8, .Lb_5182fe
    extui   a10, a9, 0, 1
    bnez    a10, .Lb_5182fe
    extui   a11, a9, 1, 1
    bnez    a11, .Lb_5182fe
    beqz    a3, .Lb_5182fe
    l8ui    a12, a6, 78
    l16ui   a13, a6, 36
    beqz    a12, .Lb_5182fe
    beqz    a13, .Lb_5182fe
    l8ui    a10, a3, 132
    movi.n  a9, 0
    beqz.n  a10, .Lb_518292
    bgeui   a10, 16, .Lb_518292
    movi.n  a9, 1
.Lb_518292:
    L32R    a7, lit_5031e8
    movi    a13, 188
    bnez.n  a9, .Lb_5182a9
    L32R    a15, lit_503478
    L32R    a14, lit_50347c
    memw
    l32i    a14, a14, 116
    memw
.Lb_5182a9:
    bnez.n  a5, .Lb_5182d5
    movi    a5, 188
    movi    a10, 168
    l32i    a8, a7, 0x138
    add.n   a10, a3, a10
    callx8  a8
    l16ui   a9, a3, 210
    movi    a10, 0xfffffeff
    and     a9, a9, a10
    movi.n  a10, -3
    and     a9, a9, a10
    s16i    a9, a3, 210
    l32i    a8, a7, 0x138
    add.n   a10, a3, a5
    callx8  a8
    movi    a13, 188
.Lb_5182d5:
    l32i    a11, a3, 164
    movi.n  a12, 0
    bne     a11, a4, .Lb_5182fe
    l16ui   a14, a3, 210
    s32i    a12, a3, 164
    bbci    a14, 8, .Lb_5182f2
    add.n   a10, a3, a13
    l32i    a8, a7, 0x134
    l32i.n  a11, a6, 28
    callx8  a8
    retw.n
.Lb_5182f2:
    mov.n   a10, a2
    mov.n   a11, a3
    call8   pm_adhoc_peer_clear_active
    mov.n   a10, a2
    call8   pm_adhoc_sleep_if_idle
.Lb_5182fe:
    retw.n
    .size pm_adhoc_peer_tx_done, . - pm_adhoc_peer_tx_done

# ---- pm_adhoc_beacon_notify  (code 0x918300, data view 0x518300, 88 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o518300, "ax", @progbits
    .balign 4
    .global pm_adhoc_beacon_notify
    .type pm_adhoc_beacon_notify, @function
pm_adhoc_beacon_notify:
    entry   a1, 32
    movi.n  a10, 0
    call8   pm_my_beacon_notify
    L32R    a3, lit_5033d4
    l8ui    a8, a3, 60
    l16ui   a9, a3, 62
    beqz.n  a8, .Lb_51832c
    bbci    a9, 0, .Lb_51832c
    bbci    a9, 1, .Lb_51832c
    l16ui   a10, a3, 36
    movi.n  a11, -3
    beqz.n  a10, .Lb_51832c
    and     a9, a9, a11
    s16i    a9, a3, 62
    bbsi    a9, 6, .Lb_51832e
    bbsi    a9, 7, .Lb_51832e
.Lb_51832c:
    retw.n
.Lb_51832e:
    bbsi    a9, 2, .Lb_51832c
    mov.n   a10, a2
    call8   txrx_start_be_queue
    movi.n  a13, 4
    l16ui   a12, a3, 62
    movi    a14, -65
    or      a12, a12, a13
    movi    a13, -129
    and     a12, a12, a13
    extui   a13, a12, 7, 1
    slli    a13, a13, 6
    and     a12, a12, a14
    or      a12, a12, a13
    s16i    a12, a3, 62
    retw.n
    .size pm_adhoc_beacon_notify, . - pm_adhoc_beacon_notify

# ---- pm_adhoc_tx_data_ind  (code 0x918358, data view 0x518358, 113 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o518358, "ax", @progbits
    .balign 4
    .global pm_adhoc_tx_data_ind
    .type pm_adhoc_tx_data_ind, @function
pm_adhoc_tx_data_ind:
    entry   a1, 32
    L32R    a8, lit_5031e8
    l32i    a8, a8, 88
    callx8  a8
    L32R    a9, lit_5033d4
    mov.n   a11, a10
    l8ui    a10, a9, 60
    s32i    a11, a9, 0x114
    beqz.n  a10, .Lb_5183a5
    l8ui    a12, a9, 78
    l16ui   a13, a9, 36
    beqz.n  a12, .Lb_5183a5
    beqz.n  a13, .Lb_5183a5
    bnez.n  a3, .Lb_51838e
    L32R    a8, lit_503480
    L32R    a15, lit_503484
    L32R    a14, lit_503488
    memw
    l32i.n  a14, a14, 0
    memw
.Lb_51838e:
    l16ui   a9, a9, 62
    movi.n  a7, 32
    bbsi    a9, 1, .Lb_51839b
    bbsi    a9, 0, .Lb_51839b
    beqz.n  a6, .Lb_5183b5
.Lb_51839b:
    l32i.n  a9, a4, 8
.Lb_51839d:
    or      a9, a9, a7
    s32i.n  a9, a4, 8
.Lb_5183a2:
    bbsi    a9, 5, .Lb_5183a7
.Lb_5183a5:
    retw.n
.Lb_5183a7:
    L32R    a10, lit_50329c
    l16ui   a9, a5, 210
    or      a9, a9, a10
    s16i    a9, a5, 210
    retw.n
.Lb_5183b5:
    bbsi    a9, 4, .Lb_51839b
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a12, a5
    call8   txrx_ibss_peer_tx_admit
    l32i.n  a9, a4, 8
    bnez    a10, .Lb_5183a2
    j       .Lb_51839d
    .size pm_adhoc_tx_data_ind, . - pm_adhoc_tx_data_ind

# ---- pm_adhoc_peer_rx_done  (code 0x9183cc, data view 0x5183cc, 63 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5183cc, "ax", @progbits
    .balign 4
    .global pm_adhoc_peer_rx_done
    .type pm_adhoc_peer_rx_done, @function
pm_adhoc_peer_rx_done:
    entry   a1, 32
    L32R    a10, lit_5033d4
    L32R    a8, lit_5031e8
    movi.n  a11, 1
    movi.n  a14, -3
    l8ui    a12, a3, 132
    l16ui   a13, a3, 210
    ssl     a12
    and     a13, a13, a14
    movi.n  a12, -1
    sll     a11, a11
    s16i    a13, a3, 210
    l32i    a8, a8, 0x138
    l16ui   a9, a10, 34
    xor     a11, a11, a12
    and     a9, a9, a11
    s16i    a9, a10, 34
    movi    a10, 168
    add.n   a10, a3, a10
    callx8  a8
    mov.n   a10, a2
    call8   pm_adhoc_sleep_if_idle
    retw.n
    .size pm_adhoc_peer_rx_done, . - pm_adhoc_peer_rx_done

# ---- pm_adhoc_rx_data_ind  (code 0x91840c, data view 0x51840c, 164 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51840c, "ax", @progbits
    .balign 4
    .global pm_adhoc_rx_data_ind
    .type pm_adhoc_rx_data_ind, @function
pm_adhoc_rx_data_ind:
    entry   a1, 32
    L32R    a7, lit_5031e8
    l32i    a8, a7, 88
    callx8  a8
    L32R    a6, lit_5033d4
    l8ui    a9, a6, 60
    s32i    a10, a6, 0x114
    beqz    a9, .Lb_518485
    l8ui    a10, a6, 78
    l16ui   a9, a6, 62
    beqz    a10, .Lb_518485
    movi.n  a13, 1
    bbsi    a9, 1, .Lb_518485
    bbsi    a9, 0, .Lb_518485
    l16ui   a11, a6, 36
    beqz    a11, .Lb_518485
    movi    a11, 168
    bnez.n  a3, .Lb_518445
    movi    a3, 0x244
    add.n   a3, a2, a3
.Lb_518445:
    beqz.n  a4, .Lb_518487
    bnez.n  a5, .Lb_518454
    l16ui   a8, a3, 210
    movi.n  a9, 2
    or      a8, a8, a9
    s16i    a8, a3, 210
.Lb_518454:
    l32i    a8, a7, 0x138
    l16ui   a9, a6, 34
    l8ui    a12, a3, 132
    add.n   a2, a3, a11
    mov.n   a10, a2
    ssl     a12
    sll     a11, a13
    or      a9, a9, a11
    s16i    a9, a6, 34
    callx8  a8
    mov.n   a10, a2
    l32i.n  a11, a6, 24
    l32i    a8, a7, 0x134
    movi.n  a12, 0
    callx8  a8
    retw.n
.Lb_51847e:
    mov.n   a10, a2
    mov.n   a11, a3
    call8   pm_adhoc_peer_rx_done
.Lb_518485:
    retw.n
.Lb_518487:
    bnez.n  a5, .Lb_518492
    mov.n   a10, a2
    mov.n   a11, a3
    call8   pm_adhoc_peer_rx_done
    retw.n
.Lb_518492:
    l16ui   a9, a3, 210
    bbci    a9, 7, .Lb_51847e
    add.n   a2, a3, a11
    l32i    a8, a7, 0x138
    mov.n   a10, a2
    callx8  a8
    mov.n   a10, a2
    l32i.n  a11, a6, 24
    l32i    a8, a7, 0x134
    movi.n  a12, 0
    callx8  a8
    retw.n
    .size pm_adhoc_rx_data_ind, . - pm_adhoc_rx_data_ind

# ---- pm_adhoc_atim_tx_done  (code 0x9184b0, data view 0x5184b0, 94 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5184b0, "ax", @progbits
    .balign 4
    .global pm_adhoc_atim_tx_done
    .type pm_adhoc_atim_tx_done, @function
pm_adhoc_atim_tx_done:
    entry   a1, 32
    l32i.n  a8, a4, 8
    movi.n  a9, 0
    beqz    a8, .Lb_51850c
    beqz.n  a4, .Lb_5184c4
    l8ui    a10, a4, 132
    bgeui   a10, 16, .Lb_5184c4
    movi.n  a9, 1
.Lb_5184c4:
    movi.n  a5, 0
    bnez.n  a9, .Lb_5184da
    L32R    a13, lit_50348c
    L32R    a12, lit_503490
    L32R    a11, lit_503494
    memw
    l32i    a11, a11, 68
    memw
.Lb_5184da:
    bnez.n  a3, .Lb_5184f3
    mov.n   a10, a2
    mov.n   a11, a4
    l16ui   a14, a4, 210
    movi.n  a15, 32
    or      a14, a14, a15
    s16i    a14, a4, 210
    call8   pm_adhoc_peer_set_active
.Lb_5184ee:
    s8i     a5, a4, 209
    retw.n
.Lb_5184f3:
    l8ui    a8, a4, 209
    addi.n  a8, a8, 1
    extui   a8, a8, 0, 8
    s8i     a8, a4, 209
    bltui   a8, 5, .Lb_51850c
    mov.n   a10, a2
    l8ui    a11, a4, 132
    call8   txrx_pslist_discard
    j       .Lb_5184ee
.Lb_51850c:
    retw.n
    .size pm_adhoc_atim_tx_done, . - pm_adhoc_atim_tx_done

# ---- pm_adhoc_recv_atim  (code 0x918510, data view 0x518510, 99 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o518510, "ax", @progbits
    .balign 4
    .global pm_adhoc_recv_atim
    .type pm_adhoc_recv_atim, @function
pm_adhoc_recv_atim:
    entry   a1, 32
    L32R    a6, lit_5033d4
    l8ui    a5, a6, 60
    l16ui   a8, a6, 36
    beqz    a5, .Lb_51856f
    beqz    a8, .Lb_51856f
    l16ui   a7, a6, 62
    movi.n  a9, 1
    bbci    a7, 0, .Lb_51856f
    bbci    a7, 1, .Lb_518538
    l16ui   a9, a6, 20
    addi.n  a9, a9, 1
    s16i    a9, a6, 20
    j       .Lb_51856f
.Lb_518538:
    bnez.n  a3, .Lb_51853f
    movi    a3, 0x244
    add.n   a3, a2, a3
.Lb_51853f:
    movi    a12, 128
    movi.n  a11, 64
    bnez.n  a4, .Lb_518551
    l16ui   a5, a3, 210
    movi.n  a8, 2
    or      a5, a5, a8
    s16i    a5, a3, 210
.Lb_518551:
    l8ui    a15, a3, 132
    l16ui   a13, a6, 34
    ssl     a15
    sll     a14, a9
    or      a13, a13, a14
    s16i    a13, a6, 34
    l16ui   a10, a3, 210
    moveqz  a11, a12, a4
    or      a10, a10, a11
    s16i    a10, a3, 210
.Lb_51856f:
    movi.n  a2, 0
    retw.n
    .size pm_adhoc_recv_atim, . - pm_adhoc_recv_atim

# ---- pm_adhoc_get_param  (code 0x9185b8, data view 0x5185b8, 60 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o5185b8, "ax", @progbits
    .balign 4
    .global pm_adhoc_get_param
    .type pm_adhoc_get_param, @function
pm_adhoc_get_param:
    entry   a1, 32
    L32R    a13, lit_5031e8
    beqi    a4, 1, .Lb_5185d6
    beqi    a4, 2, .Lb_5185e5
    bnei    a4, 3, .Lb_5185e3
    mov.n   a10, a2
    L32R    a11, lit_50349c
    l32i    a8, a13, 192
    movi.n  a12, 4
    callx8  a8
    retw.n
.Lb_5185d6:
    mov.n   a10, a2
    L32R    a11, lit_5034a0
    l32i    a8, a13, 192
    movi.n  a12, 1
    callx8  a8
.Lb_5185e3:
    retw.n
.Lb_5185e5:
    mov.n   a10, a2
    L32R    a11, lit_5034a4
    l32i    a8, a13, 192
    movi.n  a12, 4
    callx8  a8
    retw.n
    .size pm_adhoc_get_param, . - pm_adhoc_get_param

# ---- pm_adhoc_in_atim_window  (code 0x9186ac, data view 0x5186ac, 42 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5186ac, "ax", @progbits
    .balign 4
    .global pm_adhoc_in_atim_window
    .type pm_adhoc_in_atim_window, @function
pm_adhoc_in_atim_window:
    entry   a1, 32
    L32R    a2, lit_5033d4
    l8ui    a3, a2, 60
    l8ui    a8, a2, 78
    beqz.n  a3, .Lb_5186d2
    beqz.n  a8, .Lb_5186d2
    l16ui   a9, a2, 36
    l16ui   a4, a2, 62
    beqz.n  a9, .Lb_5186d2
    movi.n  a2, 1
    bbsi    a4, 0, .Lb_5186d0
    bbsi    a4, 1, .Lb_5186d0
    movi.n  a2, 0
    retw.n
.Lb_5186d0:
    retw.n
.Lb_5186d2:
    movi.n  a2, 0
    retw.n
    .size pm_adhoc_in_atim_window, . - pm_adhoc_in_atim_window

# ---- pm_adhoc_ps_enabled  (code 0x9186d8, data view 0x5186d8, 23 bytes)  found by: call
#      module -; name confidence low; callers=11
    .section .text.o5186d8, "ax", @progbits
    .balign 4
    .global pm_adhoc_ps_enabled
    .type pm_adhoc_ps_enabled, @function
pm_adhoc_ps_enabled:
    entry   a1, 32
    L32R    a5, lit_5033d4
    movi.n  a2, 0
    l8ui    a3, a5, 60
    l16ui   a8, a5, 36
    beqz.n  a3, .Lb_5186ed
    movi.n  a4, 1
    movnez  a2, a4, a8
.Lb_5186ed:
    retw.n
    .size pm_adhoc_ps_enabled, . - pm_adhoc_ps_enabled

# ---- pm_adhoc_get_atim_window  (code 0x9186f0, data view 0x5186f0, 11 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o5186f0, "ax", @progbits
    .balign 4
    .global pm_adhoc_get_atim_window
    .type pm_adhoc_get_atim_window, @function
pm_adhoc_get_atim_window:
    entry   a1, 32
    L32R    a2, lit_5033d4
    l16ui   a2, a2, 36
    retw.n
    .size pm_adhoc_get_atim_window, . - pm_adhoc_get_atim_window

# ---- pm_adhoc_set_atim_window  (code 0x9186fc, data view 0x5186fc, 33 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5186fc, "ax", @progbits
    .balign 4
    .global pm_adhoc_set_atim_window
    .type pm_adhoc_set_atim_window, @function
pm_adhoc_set_atim_window:
    entry   a1, 32
    L32R    a6, lit_5033d4
    l8ui    a4, a6, 60
    beqz.n  a4, .Lb_51871b
    beqz.n  a3, .Lb_51871b
    l32i    a2, a2, 0x1e0
    s16i    a3, a6, 36
    l16ui   a2, a2, 48
    srli    a2, a2, 1
    bgeu    a2, a3, .Lb_51871b
    s16i    a2, a6, 36
.Lb_51871b:
    retw.n
    .size pm_adhoc_set_atim_window, . - pm_adhoc_set_atim_window

# ---- pm_adhoc_peer_init  (code 0x918720, data view 0x518720, 43 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o518720, "ax", @progbits
    .balign 4
    .global pm_adhoc_peer_init
    .type pm_adhoc_peer_init, @function
pm_adhoc_peer_init:
    entry   a1, 32
    L32R    a11, lit_5034bc
    mov.n   a12, a3
    s32i    a2, a3, 160
    L32R    a2, lit_5031e8
    movi    a10, 168
    l32i    a8, a2, 0x140
    add.n   a10, a3, a10
    callx8  a8
    mov.n   a12, a3
    L32R    a11, lit_5034c0
    movi    a10, 188
    l32i    a8, a2, 0x140
    add.n   a10, a3, a10
    callx8  a8
    retw.n
    .size pm_adhoc_peer_init, . - pm_adhoc_peer_init

# ---- pm_adhoc_peer_cleanup  (code 0x91874c, data view 0x51874c, 50 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51874c, "ax", @progbits
    .balign 4
    .global pm_adhoc_peer_cleanup
    .type pm_adhoc_peer_cleanup, @function
pm_adhoc_peer_cleanup:
    entry   a1, 32
    movi    a4, 168
    L32R    a2, lit_5031e8
    add.n   a4, a3, a4
    l32i    a8, a2, 0x138
    mov.n   a10, a4
    callx8  a8
    l32i    a8, a2, 0x138
    movi    a9, 188
    add.n   a3, a3, a9
    mov.n   a10, a3
    callx8  a8
    l32i    a8, a2, 0x13c
    mov.n   a10, a4
    callx8  a8
    l32i    a8, a2, 0x13c
    mov.n   a10, a3
    callx8  a8
    retw.n
    .size pm_adhoc_peer_cleanup, . - pm_adhoc_peer_cleanup

# ---- pm_adhoc_atim_window_start_intr  (code 0x918834, data view 0x518834, 79 bytes)  found by: pointer in data
    .section .text.o518834, "ax", @progbits
    .balign 4
    .global pm_adhoc_atim_window_start_intr
    .type pm_adhoc_atim_window_start_intr, @function
pm_adhoc_atim_window_start_intr:
    entry   a1, 32
    L32R    a2, lit_5033d4
    l8ui    a8, a2, 60
    l32i.n  a9, a2, 16
    beqz.n  a8, .Lb_51887f
    bnez.n  a9, .Lb_51887f
    l16ui   a10, a2, 36
    l16ui   a11, a2, 62
    movi    a12, 0x200
    or      a11, a11, a12
    s16i    a11, a2, 62
    beqz.n  a10, .Lb_51887f
    addi    a3, a2, 40
    movi.n  a10, 8
    L32R    a4, lit_5031e8
    movi.n  a9, 1
    or      a9, a11, a9
    s16i    a9, a2, 62
    l32i    a8, a4, 0x138
    or      a9, a9, a10
    s16i    a9, a2, 62
    mov.n   a10, a3
    callx8  a8
    mov.n   a10, a3
    l16ui   a11, a2, 36
    l32i    a8, a4, 0x134
    movi.n  a12, 0
    callx8  a8
.Lb_51887f:
    movi.n  a2, 0
    retw.n
    .size pm_adhoc_atim_window_start_intr, . - pm_adhoc_atim_window_start_intr

# ---- pm_beacon_count_changed  (code 0x918ac4, data view 0x518ac4, 37 bytes)
#      module -; name confidence low; callers=1
    .section .text.o518ac4, "ax", @progbits
    .balign 4
    .global pm_beacon_count_changed
    .type pm_beacon_count_changed, @function
pm_beacon_count_changed:
    entry   a1, 64
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i.n  a8, a8, 24
    mov.n   a10, a1
    callx8  a8
    L32R    a11, lit_5033d4
    l32i.n  a10, a1, 16
    l32i    a9, a11, 204
    movi.n  a2, 0
    bne     a9, a10, .Lb_518ae2
    retw.n
.Lb_518ae2:
    s32i    a10, a11, 204
    movi.n  a2, 1
    retw.n
    .size pm_beacon_count_changed, . - pm_beacon_count_changed

# ---- pm_get_null_fail_stat  (code 0x918ca8, data view 0x518ca8, 44 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o518ca8, "ax", @progbits
    .balign 4
    .global pm_get_null_fail_stat
    .type pm_get_null_fail_stat, @function
pm_get_null_fail_stat:
    entry   a1, 32
    bgeui   a3, 4, .Lb_518cb2
    movi.n  a2, 0
    retw.n
.Lb_518cb2:
    movi.n  a12, 4
    mov.n   a10, a2
    L32R    a3, lit_5031e8
    L32R    a2, lit_5034f4
    l32i    a8, a3, 192
    mov.n   a11, a2
    callx8  a8
    mov.n   a10, a2
    movi.n  a11, 0
    l32i    a8, a3, 188
    movi.n  a12, 4
    callx8  a8
    movi.n  a2, 4
    retw.n
    .size pm_get_null_fail_stat, . - pm_get_null_fail_stat

# ---- pm_set_txpower_limit  (code 0x9191f0, data view 0x5191f0, 54 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o5191f0, "ax", @progbits
    .balign 4
    .global pm_set_txpower_limit
    .type pm_set_txpower_limit, @function
pm_set_txpower_limit:
    entry   a1, 32
    movi.n  a13, 63
    L32R    a11, lit_5034f4
    minu    a13, a2, a13
    l8ui    a10, a11, 128
    extui   a12, a13, 0, 8
    bltu    a12, a10, .Lb_51920d
    l32i    a14, a11, 124
    bne     a14, a3, .Lb_519224
    beq     a10, a12, .Lb_519224
.Lb_51920d:
    s32i    a3, a11, 124
    L32R    a8, lit_50328c
    slli    a10, a12, 1
    l32i.n  a8, a8, 0
    s8i     a13, a11, 128
    l32i    a8, a8, 0x124
    extui   a10, a10, 0, 16
    callx8  a8
.Lb_519224:
    retw.n
    .size pm_set_txpower_limit, . - pm_set_txpower_limit

# ---- ieee80211_is_atheros_ie  (code 0x919228, data view 0x519228, 70 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o519228, "ax", @progbits
    .balign 4
    .global ieee80211_is_atheros_ie
    .type ieee80211_is_atheros_ie, @function
ieee80211_is_atheros_ie:
    entry   a1, 32
    l8ui    a3, a2, 1
    movi.n  a5, 0
    bltui   a3, 4, .Lb_51926a
    l8ui    a4, a2, 2
    l8ui    a8, a2, 4
    l8ui    a9, a2, 5
    l8ui    a6, a2, 3
    slli    a9, a9, 24
    slli    a6, a6, 8
    slli    a8, a8, 16
    or      a4, a4, a6
    L32R    a6, lit_503550
    or      a8, a8, a9
    or      a4, a4, a8
    bne     a4, a6, .Lb_51926a
    l8ui    a10, a2, 6
    bnei    a10, 1, .Lb_51926a
    l8ui    a11, a2, 7
    addi.n  a11, a11, -1
    extui   a11, a11, 0, 8
    bgeui   a11, 2, .Lb_51926a
    movi.n  a5, 1
.Lb_51926a:
    mov.n   a2, a5
    retw.n
    .size ieee80211_is_atheros_ie, . - ieee80211_is_atheros_ie

# ---- wlan_bss_tstamp_ptr  (code 0x919270, data view 0x519270, 13 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o519270, "ax", @progbits
    .balign 4
    .global wlan_bss_tstamp_ptr
    .type wlan_bss_tstamp_ptr, @function
wlan_bss_tstamp_ptr:
    entry   a1, 32
    addmi   a2, a2, 0x1000
    l32i.n  a2, a2, 4
    addi    a2, a2, 88
    retw.n
    .size wlan_bss_tstamp_ptr, . - wlan_bss_tstamp_ptr

# ---- ieee80211_update_bss_from_beacon  (code 0x919280, data view 0x519280, 508 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o519280, "ax", @progbits
    .balign 4
    .global ieee80211_update_bss_from_beacon
    .type ieee80211_update_bss_from_beacon, @function
ieee80211_update_bss_from_beacon:
    entry   a1, 48
    movi.n  a6, 0
    L32R    a7, lit_503554
    mov.n   a9, a4
    add.n   a7, a2, a7
    l32i    a8, a7, 108
    s32i.n  a8, a1, 0
    bnez.n  a8, .Lb_5192a1
    L32R    a10, lit_50327c
    L32R    a8, lit_503558
    memw
    l32i.n  a8, a8, 0
    memw
.Lb_5192a1:
    l32i    a11, a2, 0x1e0
    l32i.n  a11, a11, 60
    L32R    a4, lit_5031e8
    beqz    a11, .Lb_5192ff
    bnez    a9, .Lb_5192ff
    mov.n   a10, a2
    call8   pm_adhoc_ps_enabled
    beqz.n  a10, .Lb_5192c0
    l32i.n  a12, a3, 40
    beqz    a12, .Lb_5192ff
    l16ui   a13, a3, 68
    beqz.n  a13, .Lb_5192ff
.Lb_5192c0:
    l32i.n  a11, a3, 4
    movi.n  a12, 8
    l32i.n  a10, a1, 0
    l32i    a8, a4, 192
    addi    a10, a10, 88
    callx8  a8
    l32i.n  a9, a3, 48
    beqz.n  a9, .Lb_5192db
    l32i.n  a12, a1, 0
    l8ui    a11, a9, 3
    s16i    a11, a12, 38
.Lb_5192db:
    mov.n   a10, a2
    l32i.n  a11, a1, 0
    mov.n   a12, a3
    call8   wlan_beacon_timers_config
    l32i    a13, a2, 0x18c
    movi.n  a6, 1
    bnez.n  a13, .Lb_5192ff
    mov.n   a10, a2
    call8   pm_adhoc_ps_enabled
    beqz.n  a10, .Lb_5192ff
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 132
    movi.n  a10, 17
    callx8  a8
.Lb_5192ff:
    l32i    a10, a2, 0x190
    beqi    a10, 1, .Lb_519338
    beqi    a10, 3, .Lb_519338
    l16ui   a9, a3, 44
    bnez    a10, .Lb_519363
    l32i.n  a10, a1, 0
    l16ui   a10, a10, 26
    xor     a10, a10, a9
    bbci    a10, 8, .Lb_519363
    l32i.n  a12, a1, 0
    l8ui    a12, a12, 24
    movi.n  a13, 32
    bbsi    a12, 5, .Lb_519363
    movi.n  a10, 2
    movi.n  a11, 1
    l32i.n  a14, a1, 0
    or      a13, a12, a13
    s8i     a13, a14, 24
    call8   pm_set_my_beacon_policy
    l16ui   a9, a3, 44
    j       .Lb_519363
.Lb_519338:
    movi    a13, 0x400
    l32i.n  a15, a1, 0
    l16ui   a12, a3, 44
    l16ui   a15, a15, 26
    mov.n   a9, a12
    xor     a15, a15, a12
    bbci    a15, 10, .Lb_519356
    and     a11, a12, a13
    mov.n   a10, a2
    call8   wlan_set_short_slot
    l16ui   a9, a3, 44
.Lb_519356:
    l32i    a10, a3, 64
    l32i.n  a11, a1, 0
    beqz.n  a10, .Lb_519363
    l8ui    a8, a10, 0
    s8i     a8, a11, 36
.Lb_519363:
    l32i.n  a12, a1, 0
    l32i.n  a11, a3, 32
    s16i    a9, a12, 26
    beqz.n  a11, .Lb_519387
    l8ui    a13, a11, 1
    movi.n  a9, 0
    bltui   a13, 6, .Lb_51937c
    l8ui    a14, a11, 6
    bnei    a14, 1, .Lb_51937c
    movi.n  a9, 1
.Lb_51937c:
    beqz.n  a9, .Lb_519387
    mov.n   a10, a2
    movi.n  a12, 1
    movi.n  a13, 0
    call8   ieee80211_parse_wmm_param
.Lb_519387:
    l32i    a15, a2, 0x18c
    bnez    a15, .Lb_51944c
    mov.n   a10, a2
    call8   pm_adhoc_beacon_notify
    mov.n   a10, a2
    mov.n   a11, a5
    movi.n  a12, 0
    call8   wlan_node_find
    mov.n   a4, a10
    bnez.n  a10, .Lb_5193dd
    mov.n   a10, a2
    call8   txrx_bss_port_open
    beqz.n  a10, .Lb_5193dd
    mov.n   a10, a2
    call8   pm_adhoc_ps_enabled
    beqz.n  a10, .Lb_5193c1
    l32i.n  a8, a3, 40
    beqz.n  a8, .Lb_5193b6
    l16ui   a9, a3, 68
    bnez.n  a9, .Lb_5193c1
.Lb_5193b6:
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x26c
    movi.n  a10, 16
    callx8  a8
.Lb_5193c1:
    mov.n   a10, a2
    mov.n   a11, a5
    call8   wlan_ibss_node_setup
    l8ui    a9, a10, 132
    mov.n   a4, a10
    bnez.n  a9, .Lb_5193dd
    L32R    a12, lit_5032b0
    L32R    a11, lit_50355c
    memw
    l32i.n  a11, a11, 0
    memw
.Lb_5193dd:
    beqz    a4, .Lb_51944c
    l8ui    a13, a4, 208
    bnez    a13, .Lb_51943f
    mov.n   a10, a2
    l32i.n  a12, a3, 12
    l32i.n  a13, a3, 16
    movi.n  a14, 15
    addi.n  a5, a4, 12
    mov.n   a11, a5
    call8   ieee80211_setup_rates
    bnez.n  a6, .Lb_51941c
    l32i    a13, a7, 108
    l8ui    a15, a4, 12
    l8ui    a14, a13, 40
    bgeu    a14, a15, .Lb_51941c
    addi    a11, a13, 40
    L32R    a8, lit_5031e8
    mov.n   a10, a5
    l32i    a8, a8, 192
    movi.n  a12, 16
    callx8  a8
    mov.n   a11, a5
    mov.n   a10, a2
    movi.n  a12, 15
    call8   ieee80211_fix_rate
.Lb_51941c:
    mov.n   a10, a2
    mov.n   a11, a4
    call8   rc_node_init_lowest_mgmt_rate
    l32i    a9, a2, 0x190
    beqi    a9, 2, .Lb_51943a
    l32i    a11, a4, 216
    beqz.n  a11, .Lb_51943a
    l32i    a12, a7, 0x38c
    bnez.n  a12, .Lb_51943a
    mov.n   a10, a2
    movi.n  a11, 1
    call8   txrx_ibss_beacon_set_cw
.Lb_51943a:
    movi.n  a13, 1
    s8i     a13, a4, 208
.Lb_51943f:
    beqz.n  a4, .Lb_51944c
    L32R    a8, lit_5031e8
    l32i    a8, a8, 88
    callx8  a8
    s32i.n  a10, a4, 32
.Lb_51944c:
    l32i.n  a11, a3, 56
    beqz.n  a11, .Lb_519471
    l8ui    a9, a11, 0
    bnei    a9, 32, .Lb_51945e
    mov.n   a10, a2
    call8   wlan_power_constraint_from_ie
    j       .Lb_519471
.Lb_51945e:
    mov.n   a10, a2
    call8   ccx_parse_dtpc_ie
    L32R    a11, lit_503560
    beq     a10, a11, .Lb_519471
    extui   a11, a10, 0, 8
    mov.n   a10, a2
    call8   ccx_apply_dtpc_power
.Lb_519471:
    l32i.n  a11, a3, 52
    beqz.n  a11, .Lb_51947a
    mov.n   a10, a2
    call8   cm_csa_process_ie
.Lb_51947a:
    retw.n
    .size ieee80211_update_bss_from_beacon, . - ieee80211_update_bss_from_beacon

# ---- ieee80211_wpa_cipher_type  (code 0x919918, data view 0x519918, 100 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o519918, "ax", @progbits
    .balign 4
    .global ieee80211_wpa_cipher_type
    .type ieee80211_wpa_cipher_type, @function
ieee80211_wpa_cipher_type:
    entry   a1, 32
    L32R    a4, lit_503588
    l8ui    a9, a2, 3
    l8ui    a8, a2, 2
    slli    a9, a9, 24
    slli    a8, a8, 16
    or      a8, a8, a9
    l8ui    a9, a2, 1
    l8ui    a5, a2, 0
    slli    a9, a9, 8
    or      a5, a5, a9
    or      a2, a5, a8
    beq     a2, a4, .Lb_519974
    L32R    a10, lit_503568
    L32R    a11, lit_50358c
    beq     a2, a10, .Lb_51995b
    beq     a2, a11, .Lb_519965
    L32R    a12, lit_50356c
    L32R    a13, lit_50357c
    beq     a2, a12, .Lb_519978
    beq     a2, a13, .Lb_519970
    movi.n  a2, 0
    retw.n
.Lb_51995b:
    beqz.n  a3, .Lb_51996c
    movi.n  a14, 5
    s8i     a14, a3, 0
    j       .Lb_51996c
.Lb_519965:
    beqz.n  a3, .Lb_51996c
    movi.n  a15, 13
    s8i     a15, a3, 0
.Lb_51996c:
    movi.n  a2, 2
    retw.n
.Lb_519970:
    movi.n  a2, 4
    retw.n
.Lb_519974:
    movi.n  a2, 1
    retw.n
.Lb_519978:
    movi.n  a2, 3
    retw.n
    .size ieee80211_wpa_cipher_type, . - ieee80211_wpa_cipher_type

# ---- ieee80211_wpa_akm_type  (code 0x91997c, data view 0x51997c, 74 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51997c, "ax", @progbits
    .balign 4
    .global ieee80211_wpa_akm_type
    .type ieee80211_wpa_akm_type, @function
ieee80211_wpa_akm_type:
    entry   a1, 32
    L32R    a8, lit_503568
    l8ui    a14, a3, 3
    l8ui    a13, a3, 2
    slli    a14, a14, 24
    slli    a13, a13, 16
    or      a13, a13, a14
    l8ui    a14, a3, 1
    l8ui    a12, a3, 0
    slli    a14, a14, 8
    or      a12, a12, a14
    or      a12, a12, a13
    beq     a12, a8, .Lb_5199ba
    L32R    a15, lit_50356c
    L32R    a8, lit_503588
    beq     a12, a15, .Lb_5199c2
    beq     a12, a8, .Lb_5199be
    mov.n   a10, a2
    mov.n   a11, a3
    call8   ccx_wpa_akm_is_cckm
    mov.n   a2, a10
    retw.n
.Lb_5199ba:
    movi.n  a2, 2
    retw.n
.Lb_5199be:
    movi.n  a2, 1
    retw.n
.Lb_5199c2:
    movi.n  a2, 3
    retw.n
    .size ieee80211_wpa_akm_type, . - ieee80211_wpa_akm_type

# ---- ieee80211_cipher_match  (code 0x9199c8, data view 0x5199c8, 29 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o5199c8, "ax", @progbits
    .balign 4
    .global ieee80211_cipher_match
    .type ieee80211_cipher_match, @function
ieee80211_cipher_match:
    entry   a1, 32
    bne     a2, a4, .Lb_5199e1
    beqi    a2, 2, .Lb_5199d5
    movi.n  a2, 1
    retw.n
.Lb_5199d5:
    sub     a6, a3, a5
    movi.n  a4, 1
    movi.n  a2, 0
    moveqz  a2, a4, a6
    retw.n
.Lb_5199e1:
    movi.n  a2, 0
    retw.n
    .size ieee80211_cipher_match, . - ieee80211_cipher_match

# ---- ieee80211_wpa_ie_match_profile  (code 0x9199e8, data view 0x5199e8, 280 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5199e8, "ax", @progbits
    .balign 4
    .global ieee80211_wpa_ie_match_profile
    .type ieee80211_wpa_ie_match_profile, @function
ieee80211_wpa_ie_match_profile:
    entry   a1, 48
    l32i.n  a7, a5, 24
    mov.n   a9, a3
    beqz.n  a7, .Lb_5199fa
    l8ui    a10, a7, 1
    l8ui    a12, a7, 7
    bgeui   a10, 6, .Lb_519a21
.Lb_5199fa:
    movi.n  a2, 0
    retw.n
.Lb_5199fe:
    addx4   a3, a2, a7
    addi.n  a3, a3, 14
.Lb_519a03:
    l32i.n  a7, a1, 4
    beqz    a5, .Lb_5199fa
    blti    a4, 1, .Lb_519a0e
    j       .Lb_519ac1
.Lb_519a0e:
    movi.n  a8, 1
    l32i.n  a9, a7, 44
    movi.n  a5, 0
    addi    a9, a9, -2
    moveqz  a5, a8, a9
.Lb_519a1a:
    beqz    a5, .Lb_5199fa
    movi.n  a2, 1
    retw.n
.Lb_519a21:
    l8ui    a11, a7, 6
    slli    a12, a12, 8
    or      a11, a11, a12
    bnei    a11, 1, .Lb_5199fa
    addi.n  a3, a7, 8
    s32i.n  a9, a1, 4
    addi    a4, a10, -6
    bgei    a4, 1, .Lb_519a3c
    movi.n  a12, 3
    j       .Lb_519a48
.Lb_519a3c:
    mov.n   a10, a3
    mov.n   a11, a1
    call8   ieee80211_wpa_cipher_type
    mov.n   a12, a10
    addi    a4, a4, -4
.Lb_519a48:
    bnez.n  a6, .Lb_519a5a
    l32i.n  a11, a1, 4
    l8ui    a13, a1, 0
    l32i.n  a10, a11, 56
    l8ui    a11, a11, 60
    call8   ieee80211_cipher_match
    beqz    a10, .Lb_5199fa
.Lb_519a5a:
    s32i.n  a2, a1, 8
    bgei    a4, 1, .Lb_519a78
    movi.n  a12, 3
    l32i.n  a11, a1, 4
    l8ui    a13, a1, 0
    l32i.n  a10, a11, 48
    l8ui    a11, a11, 52
    call8   ieee80211_cipher_match
    movi.n  a12, 1
    movnez  a10, a12, a10
    mov.n   a5, a10
    j       .Lb_519a03
.Lb_519a78:
    movi.n  a5, 0
    movi.n  a6, 0
    addi    a4, a4, -2
    addi.n  a3, a7, 14
    l8ui    a8, a7, 13
    l8ui    a2, a7, 12
    slli    a8, a8, 8
    or      a2, a2, a8
    extui   a2, a2, 0, 16
.Lb_519a90:
    blt     a6, a2, .Lb_519a96
    j       .Lb_5199fe
.Lb_519a96:
    bgei    a4, 1, .Lb_519a9c
    j       .Lb_5199fe
.Lb_519a9c:
    mov.n   a10, a3
    mov.n   a11, a1
    call8   ieee80211_wpa_cipher_type
    mov.n   a12, a10
    l32i.n  a11, a1, 4
    l8ui    a13, a1, 0
    l32i.n  a10, a11, 48
    l8ui    a11, a11, 52
    call8   ieee80211_cipher_match
    addi    a4, a4, -4
    addi.n  a6, a6, 1
    addi.n  a3, a3, 4
    movi.n  a12, 1
    movnez  a5, a12, a10
    j       .Lb_519a90
.Lb_519ac1:
    movi.n  a5, 0
    movi.n  a6, 0
    addi    a4, a4, -2
    l8ui    a2, a3, 0
    l8ui    a8, a3, 1
    addi.n  a3, a3, 2
    slli    a8, a8, 8
    or      a2, a2, a8
    extui   a2, a2, 0, 16
.Lb_519ad9:
    blt     a6, a2, .Lb_519adf
    j       .Lb_519a1a
.Lb_519adf:
    bgei    a4, 1, .Lb_519ae5
    j       .Lb_519a1a
.Lb_519ae5:
    l32i.n  a10, a1, 8
    mov.n   a11, a3
    call8   ieee80211_wpa_akm_type
    addi.n  a3, a3, 4
    addi    a4, a4, -4
    addi.n  a6, a6, 1
    l32i.n  a11, a7, 44
    movi.n  a9, 1
    sub     a10, a11, a10
    moveqz  a5, a9, a10
    j       .Lb_519ad9
    .size ieee80211_wpa_ie_match_profile, . - ieee80211_wpa_ie_match_profile

# ---- ieee80211_rsn_cipher_type  (code 0x919b00, data view 0x519b00, 100 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o519b00, "ax", @progbits
    .balign 4
    .global ieee80211_rsn_cipher_type
    .type ieee80211_rsn_cipher_type, @function
ieee80211_rsn_cipher_type:
    entry   a1, 32
    L32R    a4, lit_503590
    l8ui    a9, a2, 3
    l8ui    a8, a2, 2
    slli    a9, a9, 24
    slli    a8, a8, 16
    or      a8, a8, a9
    l8ui    a9, a2, 1
    l8ui    a5, a2, 0
    slli    a9, a9, 8
    or      a5, a5, a9
    or      a2, a5, a8
    beq     a2, a4, .Lb_519b5c
    L32R    a10, lit_503594
    L32R    a11, lit_503598
    beq     a2, a10, .Lb_519b43
    beq     a2, a11, .Lb_519b4d
    L32R    a12, lit_50359c
    L32R    a13, lit_5035a0
    beq     a2, a12, .Lb_519b60
    beq     a2, a13, .Lb_519b58
    movi.n  a2, 0
    retw.n
.Lb_519b43:
    beqz.n  a3, .Lb_519b54
    movi.n  a14, 5
    s8i     a14, a3, 0
    j       .Lb_519b54
.Lb_519b4d:
    beqz.n  a3, .Lb_519b54
    movi.n  a15, 13
    s8i     a15, a3, 0
.Lb_519b54:
    movi.n  a2, 2
    retw.n
.Lb_519b58:
    movi.n  a2, 4
    retw.n
.Lb_519b5c:
    movi.n  a2, 1
    retw.n
.Lb_519b60:
    movi.n  a2, 3
    retw.n
    .size ieee80211_rsn_cipher_type, . - ieee80211_rsn_cipher_type

# ---- ieee80211_rsn_akm_type  (code 0x919b64, data view 0x519b64, 74 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o519b64, "ax", @progbits
    .balign 4
    .global ieee80211_rsn_akm_type
    .type ieee80211_rsn_akm_type, @function
ieee80211_rsn_akm_type:
    entry   a1, 32
    L32R    a8, lit_503594
    l8ui    a14, a3, 3
    l8ui    a13, a3, 2
    slli    a14, a14, 24
    slli    a13, a13, 16
    or      a13, a13, a14
    l8ui    a14, a3, 1
    l8ui    a12, a3, 0
    slli    a14, a14, 8
    or      a12, a12, a14
    or      a12, a12, a13
    beq     a12, a8, .Lb_519ba2
    L32R    a15, lit_50359c
    L32R    a8, lit_503590
    beq     a12, a15, .Lb_519baa
    beq     a12, a8, .Lb_519ba6
    mov.n   a10, a2
    mov.n   a11, a3
    call8   ccx_rsn_akm_is_cckm
    mov.n   a2, a10
    retw.n
.Lb_519ba2:
    movi.n  a2, 4
    retw.n
.Lb_519ba6:
    movi.n  a2, 1
    retw.n
.Lb_519baa:
    movi.n  a2, 5
    retw.n
    .size ieee80211_rsn_akm_type, . - ieee80211_rsn_akm_type

# ---- ieee80211_rsn_ie_match_profile  (code 0x919bb0, data view 0x519bb0, 252 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o519bb0, "ax", @progbits
    .balign 4
    .global ieee80211_rsn_ie_match_profile
    .type ieee80211_rsn_ie_match_profile, @function
ieee80211_rsn_ie_match_profile:
    entry   a1, 48
    l32i.n  a4, a5, 28
    beqz.n  a4, .Lb_519bc0
    l8ui    a9, a4, 1
    l8ui    a13, a4, 3
    bgeui   a9, 2, .Lb_519c14
.Lb_519bc0:
    movi.n  a2, 0
    retw.n
.Lb_519bc4:
    mov.n   a10, a4
    mov.n   a11, a1
    call8   ieee80211_rsn_cipher_type
    mov.n   a12, a10
    addi    a5, a5, -4
    addi.n  a4, a4, 4
.Lb_519bd2:
    bnez.n  a6, .Lb_519be2
    l32i.n  a10, a3, 56
    l8ui    a11, a3, 60
    l8ui    a13, a1, 0
    call8   ieee80211_cipher_match
    beqz    a10, .Lb_519bc0
.Lb_519be2:
    s32i.n  a2, a1, 4
    bgei    a5, 1, .Lb_519c2f
    l32i.n  a10, a3, 48
    l8ui    a11, a3, 52
    movi.n  a12, 4
    l8ui    a13, a1, 0
    call8   ieee80211_cipher_match
    movi.n  a9, 1
    movnez  a10, a9, a10
    mov.n   a6, a10
.Lb_519bfb:
    beqz    a6, .Lb_519bc0
    bgei    a5, 1, .Lb_519c70
    movi.n  a10, 1
    l32i.n  a11, a3, 44
    movi.n  a6, 0
    addi    a11, a11, -4
    moveqz  a6, a10, a11
.Lb_519c0d:
    beqz    a6, .Lb_519bc0
    movi.n  a2, 1
    retw.n
.Lb_519c14:
    l8ui    a12, a4, 2
    slli    a13, a13, 8
    or      a12, a12, a13
    addi.n  a12, a12, -1
    bnez    a12, .Lb_519bc0
    addi.n  a4, a4, 4
    addi    a5, a9, -2
    bgei    a5, 1, .Lb_519bc4
    movi.n  a12, 4
    j       .Lb_519bd2
.Lb_519c2f:
    movi.n  a6, 0
    movi.n  a7, 0
    addi    a5, a5, -2
    l8ui    a2, a4, 0
    l8ui    a8, a4, 1
    addi.n  a4, a4, 2
    slli    a8, a8, 8
    or      a2, a2, a8
    extui   a2, a2, 0, 16
.Lb_519c47:
    bge     a7, a2, .Lb_519bfb
    blti    a5, 1, .Lb_519bfb
    mov.n   a10, a4
    mov.n   a11, a1
    call8   ieee80211_rsn_cipher_type
    l8ui    a11, a3, 52
    mov.n   a12, a10
    l8ui    a13, a1, 0
    l32i.n  a10, a3, 48
    call8   ieee80211_cipher_match
    addi    a5, a5, -4
    addi.n  a4, a4, 4
    addi.n  a7, a7, 1
    movi.n  a9, 1
    movnez  a6, a9, a10
    j       .Lb_519c47
.Lb_519c70:
    movi.n  a6, 0
    movi.n  a7, 0
    addi    a5, a5, -2
    l8ui    a2, a4, 0
    l8ui    a8, a4, 1
    addi.n  a4, a4, 2
    slli    a8, a8, 8
    or      a2, a2, a8
    extui   a2, a2, 0, 16
.Lb_519c88:
    bge     a7, a2, .Lb_519c0d
    bgei    a5, 1, .Lb_519c91
    j       .Lb_519c0d
.Lb_519c91:
    l32i.n  a10, a1, 4
    mov.n   a11, a4
    call8   ieee80211_rsn_akm_type
    addi.n  a4, a4, 4
    addi    a5, a5, -4
    addi.n  a7, a7, 1
    l32i.n  a11, a3, 44
    movi.n  a9, 1
    sub     a10, a11, a10
    moveqz  a6, a9, a10
    j       .Lb_519c88
    .size ieee80211_rsn_ie_match_profile, . - ieee80211_rsn_ie_match_profile

# ---- ieee80211_rsn_ie_preauth  (code 0x919cac, data view 0x519cac, 96 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o519cac, "ax", @progbits
    .balign 4
    .global ieee80211_rsn_ie_preauth
    .type ieee80211_rsn_ie_preauth, @function
ieee80211_rsn_ie_preauth:
    entry   a1, 32
    l32i.n  a2, a4, 28
    beqz    a2, .Lb_519d08
    l8ui    a4, a2, 1
    l8ui    a9, a2, 9
    bltui   a4, 2, .Lb_519d08
    addi    a4, a4, -6
    blti    a4, 1, .Lb_519d08
    l8ui    a8, a2, 8
    slli    a9, a9, 8
    or      a8, a8, a9
    extui   a8, a8, 0, 16
    addx4   a5, a8, a2
    addi.n  a2, a5, 10
    slli    a8, a8, 2
    sub     a4, a4, a8
    addi    a4, a4, -2
    blti    a4, 1, .Lb_519d08
    l8ui    a11, a5, 11
    l8ui    a10, a5, 10
    slli    a11, a11, 8
    or      a10, a10, a11
    extui   a10, a10, 0, 16
    addx4   a2, a10, a2
    slli    a10, a10, 2
    sub     a10, a4, a10
    addi    a10, a10, -2
    blti    a10, 2, .Lb_519d08
    l8ui    a12, a2, 2
    movi.n  a2, 1
    bbci    a12, 0, .Lb_519d08
    retw.n
.Lb_519d08:
    movi.n  a2, 0
    retw.n
    .size ieee80211_rsn_ie_preauth, . - ieee80211_rsn_ie_preauth

# ---- ieee80211_ie_group_cipher  (code 0x919d0c, data view 0x519d0c, 117 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o519d0c, "ax", @progbits
    .balign 4
    .global ieee80211_ie_group_cipher
    .type ieee80211_ie_group_cipher, @function
ieee80211_ie_group_cipher:
    entry   a1, 32
    mov.n   a2, a6
    l8ui    a10, a3, 0
    movi.n  a8, 48
    beq     a10, a8, .Lb_519d5e
    movi    a9, 221
    beq     a10, a9, .Lb_519d23
    movi.n  a2, 0
    retw.n
.Lb_519d23:
    l8ui    a11, a3, 1
    movi.n  a10, 0
    bltui   a11, 4, .Lb_519d51
    l8ui    a12, a3, 2
    l8ui    a14, a3, 4
    l8ui    a15, a3, 5
    l8ui    a13, a3, 3
    slli    a15, a15, 24
    slli    a13, a13, 8
    slli    a14, a14, 16
    or      a12, a12, a13
    L32R    a13, lit_503568
    or      a14, a14, a15
    or      a12, a12, a14
    bne     a12, a13, .Lb_519d51
    movi.n  a10, 1
.Lb_519d51:
    beqz.n  a10, .Lb_519d7d
    bgeui   a4, 12, .Lb_519d69
    movi.n  a10, 3
.Lb_519d58:
    s32i.n  a10, a2, 0
    movi.n  a2, 1
    retw.n
.Lb_519d5e:
    bgeui   a4, 8, .Lb_519d73
    movi.n  a10, 4
.Lb_519d63:
    s32i.n  a10, a2, 0
    movi.n  a2, 1
    retw.n
.Lb_519d69:
    addi.n  a10, a3, 8
    mov.n   a11, a5
    call8   ieee80211_wpa_cipher_type
    j       .Lb_519d58
.Lb_519d73:
    addi.n  a10, a3, 4
    mov.n   a11, a5
    call8   ieee80211_rsn_cipher_type
    j       .Lb_519d63
.Lb_519d7d:
    movi.n  a2, 0
    retw.n
    .size ieee80211_ie_group_cipher, . - ieee80211_ie_group_cipher

# ---- ieee80211_input_mgmt  (code 0x919d84, data view 0x519d84, 49 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o519d84, "ax", @progbits
    .balign 4
    .global ieee80211_input_mgmt
    .type ieee80211_input_mgmt, @function
ieee80211_input_mgmt:
    entry   a1, 32
    l32i.n  a11, a3, 0
    l32i.n  a8, a11, 16
    l32i.n  a8, a8, 40
    L32R    a10, lit_5035a4
    l8ui    a8, a8, 1
    add.n   a10, a2, a10
    bbci    a8, 6, .Lb_519da4
    l32i    a9, a10, 0x1fc
    movi.n  a2, -1
    addi.n  a9, a9, 1
    s32i    a9, a10, 0x1fc
    retw.n
.Lb_519da4:
    mov.n   a10, a2
    mov.n   a12, a4
    mov.n   a13, a5
    mov.n   a14, a6
    mov.n   a15, a7
    call8   ieee80211_recv_mgmt_stub
    mov.n   a2, a10
    retw.n
    .size ieee80211_input_mgmt, . - ieee80211_input_mgmt

# ---- ieee80211_recv_auth_open  (code 0x919db8, data view 0x519db8, 86 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o519db8, "ax", @progbits
    .balign 4
    .global ieee80211_recv_auth_open
    .type ieee80211_recv_auth_open, @function
ieee80211_recv_auth_open:
    entry   a1, 32
    l32i    a9, a2, 0x18c
    beqz.n  a9, .Lb_519dcb
    bnei    a9, 1, .Lb_519dcb
    l32i.n  a8, a3, 8
    L32R    a9, lit_5032fc
    beqi    a8, 2, .Lb_519dcf
.Lb_519dcb:
    movi.n  a2, 0
    retw.n
.Lb_519dcf:
    beqi    a7, 2, .Lb_519de0
    add.n   a11, a2, a9
    l32i    a10, a11, 0x218
    addi.n  a10, a10, 1
    s32i    a10, a11, 0x218
.Lb_519ddc:
    movi.n  a2, -1
    retw.n
.Lb_519de0:
    l16ui   a11, a1, 32
    beqz.n  a11, .Lb_519df2
    add.n   a13, a2, a9
    l32i    a12, a13, 0x1e4
    addi.n  a12, a12, 1
    s32i    a12, a13, 0x1e4
    j       .Lb_519ddc
.Lb_519df2:
    L32R    a8, lit_5031e8
    movi    a10, 164
    l32i    a8, a8, 0x138
    add.n   a10, a3, a10
    callx8  a8
    mov.n   a10, a2
    mov.n   a11, a3
    movi.n  a12, 3
    movi.n  a13, 0
    call8   ieee80211_new_state
    j       .Lb_519dcb
    .size ieee80211_recv_auth_open, . - ieee80211_recv_auth_open

# ---- ieee80211_recv_auth_shared  (code 0x919e10, data view 0x519e10, 163 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o519e10, "ax", @progbits
    .balign 4
    .global ieee80211_recv_auth_shared
    .type ieee80211_recv_auth_shared, @function
ieee80211_recv_auth_shared:
    entry   a1, 48
    mov.n   a10, a1
    L32R    a4, lit_5031e8
    movi.n  a11, 0
    l32i    a8, a4, 188
    movi.n  a12, 8
    callx8  a8
    l32i    a9, a2, 0x18c
    beqz    a9, .Lb_519e7b
    bnei    a9, 1, .Lb_519e7b
    l16ui   a9, a1, 56
    L32R    a10, lit_5032fc
    beqz.n  a9, .Lb_519e41
    add.n   a12, a2, a10
    l32i    a11, a12, 0x1e4
    addi.n  a11, a11, 1
    s32i    a11, a12, 0x1e4
.Lb_519e3d:
    movi.n  a2, -1
    retw.n
.Lb_519e41:
    addi.n  a12, a5, 1
    bgeu    a12, a6, .Lb_519e51
    l8ui    a14, a5, 1
    sub     a13, a6, a5
    addi.n  a14, a14, 2
    blt     a13, a14, .Lb_519e87
.Lb_519e51:
    movi    a13, 164
    l16ui   a12, a1, 52
    l8ui    a15, a5, 0
    movi.n  a11, 0
    addi    a15, a15, -16
    moveqz  a11, a5, a15
    beqi    a12, 2, .Lb_519e7f
    bnei    a12, 4, .Lb_519e87
    l32i    a8, a4, 0x138
    add.n   a10, a3, a13
    callx8  a8
    mov.n   a10, a2
    mov.n   a11, a3
    movi.n  a12, 3
    movi.n  a13, 0
    call8   ieee80211_new_state
.Lb_519e7b:
    movi.n  a2, 0
    retw.n
.Lb_519e7f:
    beqz.n  a11, .Lb_519e87
    l8ui    a9, a11, 1
    beqi    a9, 128, .Lb_519e94
.Lb_519e87:
    add.n   a12, a2, a10
    l32i    a11, a12, 0x218
    addi.n  a11, a11, 1
    s32i    a11, a12, 0x218
    j       .Lb_519e3d
.Lb_519e94:
    l32i    a8, a4, 0x138
    addi.n  a9, a11, 2
    addi.n  a10, a12, 1
    s32i.n  a10, a1, 0
    s32i.n  a9, a1, 4
    add.n   a10, a3, a13
    callx8  a8
    mov.n   a10, a2
    mov.n   a11, a3
    movi    a12, 176
    mov.n   a13, a1
    call8   ieee80211_send_mgmt
    j       .Lb_519e7b
    .size ieee80211_recv_auth_shared, . - ieee80211_recv_auth_shared

# ---- ieee80211_parse_wmm_param  (code 0x919eb4, data view 0x519eb4, 131 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o519eb4, "ax", @progbits
    .balign 4
    .global ieee80211_parse_wmm_param
    .type ieee80211_parse_wmm_param, @function
ieee80211_parse_wmm_param:
    entry   a1, 64
    l8ui    a8, a3, 1
    mov.n   a6, a2
    addi    a8, a8, -24
    bnez    a8, .Lb_519f33
    mov.n   a9, a1
    l8ui    a8, a3, 8
    movi    a10, 4
    extui   a8, a8, 0, 4
    s8i     a8, a1, 0
    l8ui    a2, a3, 8
    addi    a3, a3, 10
    extui   a2, a2, 7, 1
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a10, .Lb_519f15
    .end transform
    l8ui    a15, a3, 0
    extui   a15, a15, 4, 1
    s8i     a15, a9, 2
    l8ui    a14, a3, 0
    extui   a14, a14, 0, 4
    s8i     a14, a9, 3
    l8ui    a13, a3, 1
    extui   a13, a13, 0, 4
    s8i     a13, a9, 4
    l8ui    a12, a3, 1
    extui   a12, a12, 4, 4
    s8i     a12, a9, 5
    l8ui    a10, a3, 2
    s16i    a10, a9, 6
    l8ui    a11, a3, 3
    addi.n  a3, a3, 4
    slli    a11, a11, 8
    add.n   a10, a10, a11
    s16i    a10, a9, 6
    addi.n  a9, a9, 6
.Lb_519f15:
    beqz.n  a5, .Lb_519f26
    mov.n   a10, a5
    L32R    a8, lit_5031e8
    mov.n   a11, a1
    l32i    a8, a8, 192
    movi.n  a12, 26
    callx8  a8
.Lb_519f26:
    beqz.n  a4, .Lb_519f35
    mov.n   a10, a6
    mov.n   a11, a1
    movi.n  a12, 0
    call8   txrx_wmm_apply_params
    retw.n
.Lb_519f33:
    movi.n  a2, 0
.Lb_519f35:
    retw.n
    .size ieee80211_parse_wmm_param, . - ieee80211_parse_wmm_param

# ---- ieee80211_parse_wmm_info  (code 0x919f38, data view 0x519f38, 24 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o519f38, "ax", @progbits
    .balign 4
    .global ieee80211_parse_wmm_info
    .type ieee80211_parse_wmm_info, @function
ieee80211_parse_wmm_info:
    entry   a1, 32
    l8ui    a4, a3, 1
    movi.n  a2, 0
    beqi    a4, 7, .Lb_519f45
    retw.n
.Lb_519f45:
    l8ui    a2, a3, 8
    movi    a4, 128
    and     a2, a2, a4
    retw.n
    .size ieee80211_parse_wmm_info, . - ieee80211_parse_wmm_info

# ---- ieee80211_recv_probe_req  (code 0x919f50, data view 0x519f50, 277 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o519f50, "ax", @progbits
    .balign 4
    .global ieee80211_recv_probe_req
    .type ieee80211_recv_probe_req, @function
ieee80211_recv_probe_req:
    entry   a1, 48
    l32i.n  a8, a4, 16
    L32R    a5, lit_5032fc
    l16ui   a14, a8, 44
    l32i.n  a4, a8, 40
    add.n   a5, a2, a5
    l32i    a3, a5, 0x120
    addi    a12, a4, 24
    l8ui    a8, a4, 10
    add.n   a14, a14, a4
    extui   a8, a8, 0, 1
    bnez    a8, .Lb_51a00a
    bgeu    a12, a14, .Lb_519fd7
    movi    a7, 221
    movi.n  a6, 50
    movi.n  a10, 0
    movi.n  a15, 0
.Lb_519f7c:
    l8ui    a11, a12, 0
    l8ui    a13, a12, 1
    beqz    a11, .Lb_519fc8
    beqi    a11, 1, .Lb_519fc3
    beq     a11, a6, .Lb_519fca
    bne     a11, a7, .Lb_519fcd
    movi.n  a11, 0
    bltui   a13, 4, .Lb_519fbd
    s32i.n  a2, a1, 0
    l8ui    a9, a12, 4
    l8ui    a2, a12, 5
    slli    a9, a9, 16
    slli    a2, a2, 24
    or      a9, a9, a2
    l8ui    a2, a12, 3
    l8ui    a8, a12, 2
    slli    a2, a2, 8
    or      a8, a8, a2
    or      a8, a8, a9
    L32R    a9, lit_503570
    l32i.n  a2, a1, 0
    bne     a8, a9, .Lb_519fbd
    movi.n  a11, 1
.Lb_519fbd:
    beqz.n  a11, .Lb_519fcd
    movi.n  a2, 10
    retw.n
.Lb_519fc3:
    mov.n   a10, a12
    j       .Lb_519fca
.Lb_519fc8:
    mov.n   a15, a12
.Lb_519fca:
    l8ui    a13, a12, 1
.Lb_519fcd:
    add.n   a12, a13, a12
    addi.n  a12, a12, 2
    bltu    a12, a14, .Lb_519f7c
    j       .Lb_519fdb
.Lb_519fd7:
    movi.n  a15, 0
    movi.n  a10, 0
.Lb_519fdb:
    movi    a11, 0x140
    l32i    a13, a2, 0x18c
    add.n   a11, a2, a11
    beqi    a13, 1, .Lb_51a00a
    l32i    a12, a5, 0x2dc
    beqz.n  a12, .Lb_51a00a
    beqz    a10, .Lb_51a03b
    l8ui    a13, a10, 1
    bgeui   a13, 16, .Lb_519fff
    beqz    a15, .Lb_51a03b
    l8ui    a12, a15, 1
    movi.n  a14, 32
    bgeu    a14, a12, .Lb_51a016
.Lb_519fff:
    l32i    a15, a5, 0x1c4
    addi.n  a15, a15, 1
    s32i    a15, a5, 0x1c4
    j       .Lb_51a012
.Lb_51a00a:
    l32i    a8, a5, 0x1b0
    addi.n  a8, a8, 1
    s32i    a8, a5, 0x1b0
.Lb_51a012:
    movi.n  a2, 0
    retw.n
.Lb_51a016:
    beqz.n  a12, .Lb_51a046
    l8ui    a9, a11, 176
    bne     a9, a12, .Lb_51a030
    addi.n  a10, a15, 2
    L32R    a8, lit_5031e8
    movi    a11, 0x1f1
    l32i    a8, a8, 200
    add.n   a11, a2, a11
    callx8  a8
    beqz.n  a10, .Lb_51a046
.Lb_51a030:
    l32i    a9, a5, 0x1dc
    addi.n  a9, a9, 1
    s32i    a9, a5, 0x1dc
    j       .Lb_51a012
.Lb_51a03b:
    l32i    a10, a5, 0x1c0
    addi.n  a10, a10, 1
    s32i    a10, a5, 0x1c0
    j       .Lb_51a012
.Lb_51a046:
    mov.n   a10, a2
    mov.n   a11, a3
    movi.n  a12, 1
    call8   mgmt_build_beacon_body
    mov.n   a11, a10
    beqz    a10, .Lb_51a012
    mov.n   a10, a2
    addi.n  a12, a4, 10
    movi.n  a14, 80
    movi    a13, 148
    add.n   a13, a3, a13
    call8   mgmt_probe_add_header_and_send
    j       .Lb_51a012
    .size ieee80211_recv_probe_req, . - ieee80211_recv_probe_req

# ---- ieee80211_recv_auth  (code 0x91a068, data view 0x51a068, 149 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51a068, "ax", @progbits
    .balign 4
    .global ieee80211_recv_auth
    .type ieee80211_recv_auth, @function
ieee80211_recv_auth:
    entry   a1, 64
    l32i.n  a12, a4, 16
    L32R    a10, lit_5035a8
    l16ui   a14, a12, 44
    l32i.n  a12, a12, 40
    addi    a8, a14, -24
    add.n   a14, a14, a12
    bgei    a8, 6, .Lb_51a08b
    add.n   a14, a2, a10
    l32i    a13, a14, 0x1ec
    addi.n  a13, a13, 1
    s32i    a13, a14, 0x1ec
.Lb_51a087:
    movi.n  a2, -1
    retw.n
.Lb_51a08b:
    l16ui   a15, a12, 26
    l16ui   a11, a12, 24
    l16ui   a4, a12, 28
    s16i    a4, a7, 0
    beqz.n  a4, .Lb_51a0a6
    add.n   a15, a2, a10
    l32i    a14, a15, 0x208
    addi.n  a14, a14, 1
    s32i    a14, a15, 0x208
    j       .Lb_51a087
.Lb_51a0a6:
    l16ui   a8, a3, 36
    bbci    a8, 7, .Lb_51a0b9
    add.n   a11, a2, a10
    l32i    a9, a11, 0x20c
    addi.n  a9, a9, 1
    s32i    a9, a11, 0x20c
    j       .Lb_51a087
.Lb_51a0b9:
    l32i    a13, a2, 0x1e0
    l8ui    a13, a13, 56
    add.n   a9, a2, a10
    bne     a13, a11, .Lb_51a0f2
    s32i.n  a15, a1, 16
    bnei    a11, 1, .Lb_51a0e1
    s32i.n  a6, a1, 0
    s32i.n  a4, a1, 8
    mov.n   a10, a2
    mov.n   a11, a3
    l32i.n  a15, a1, 16
    addi    a13, a12, 30
    s32i.n  a15, a1, 4
    mov.n   a15, a5
    call8   ieee80211_recv_auth_shared
    mov.n   a2, a10
    retw.n
.Lb_51a0e1:
    s32i.n  a4, a1, 0
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a13, a5
    mov.n   a14, a6
    call8   ieee80211_recv_auth_open
    mov.n   a2, a10
    retw.n
.Lb_51a0f2:
    l32i    a8, a9, 0x204
    addi.n  a8, a8, 1
    s32i    a8, a9, 0x204
    j       .Lb_51a087
    .size ieee80211_recv_auth, . - ieee80211_recv_auth

# ---- wlan_set_short_slot  (code 0x91a100, data view 0x51a100, 27 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o51a100, "ax", @progbits
    .balign 4
    .global wlan_set_short_slot
    .type wlan_set_short_slot, @function
wlan_set_short_slot:
    entry   a1, 32
    L32R    a11, lit_50328c
    l32i.n  a11, a11, 0
    l32i    a11, a11, 0x138
    beqz.n  a3, .Lb_51a114
    movi.n  a10, 1
    callx8  a11
    retw.n
.Lb_51a114:
    movi.n  a10, 0
    callx8  a11
    retw.n
    .size wlan_set_short_slot, . - wlan_set_short_slot

# ---- ieee80211_recv_assoc_resp  (code 0x91a11c, data view 0x51a11c, 684 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51a11c, "ax", @progbits
    .balign 4
    .global ieee80211_recv_assoc_resp
    .type ieee80211_recv_assoc_resp, @function
ieee80211_recv_assoc_resp:
    entry   a1, 96
    movi.n  a7, 0
    mov.n   a10, a1
    L32R    a11, lit_5035b0
    movi.n  a12, 16
    s32i.n  a6, a1, 44
    L32R    a5, lit_5035ac
    l32i.n  a6, a4, 16
    add.n   a5, a2, a5
    l32i    a8, a5, 0x190
    s32i.n  a8, a1, 40
    call8   cmnos_memcpy
    movi.n  a10, 0
    movi.n  a4, 0
    l32i.n  a11, a6, 40
    l16ui   a9, a6, 44
    l32i    a8, a2, 0x18c
    add.n   a15, a9, a11
    bnei    a8, 1, .Lb_51a152
    l32i.n  a12, a3, 8
    addi    a12, a12, -3
    beqz    a12, .Lb_51a1c9
.Lb_51a152:
    L32R    a8, lit_5031e8
    movi    a10, 164
    l32i    a8, a8, 0x138
    add.n   a10, a3, a10
    callx8  a8
    l32i    a9, a5, 0x220
    addi.n  a9, a9, 1
    s32i    a9, a5, 0x220
    j       .Lb_51a1b5
.Lb_51a16b:
    mov.n   a12, a7
    mov.n   a10, a2
    mov.n   a11, a3
    movi.n  a13, 0
    call8   ccx_tsm_ie_update
.Lb_51a176:
    l32i    a9, a2, 0x190
    beqi    a9, 1, .Lb_51a17f
    bnei    a9, 3, .Lb_51a18c
.Lb_51a17f:
    mov.n   a10, a2
    l32i.n  a11, a1, 20
    movi    a12, 0x400
    and     a11, a11, a12
    call8   wlan_set_short_slot
.Lb_51a18c:
    l32i.n  a13, a1, 20
    bbci    a13, 4, .Lb_51a19c
    l16ui   a14, a3, 36
    movi.n  a15, 32
    or      a14, a14, a15
    s16i    a14, a3, 36
.Lb_51a19c:
    L32R    a8, lit_5031e8
    movi    a10, 164
    l32i    a8, a8, 0x138
    add.n   a10, a3, a10
    callx8  a8
    mov.n   a10, a2
    mov.n   a11, a3
    movi.n  a12, 4
    movi.n  a13, 0
    call8   ieee80211_new_state
.Lb_51a1b5:
    beqz.n  a4, .Lb_51a1c5
    L32R    a8, lit_5031e8
    movi    a10, 164
    l32i    a8, a8, 0x138
    add.n   a10, a3, a10
    callx8  a8
.Lb_51a1c5:
    mov.n   a2, a4
    retw.n
.Lb_51a1c9:
    addi    a12, a9, -24
    bgei    a12, 6, .Lb_51a1dc
    l32i    a13, a5, 0x238
    movi.n  a4, -1
    addi.n  a13, a13, 1
    s32i    a13, a5, 0x238
    j       .Lb_51a1b5
.Lb_51a1dc:
    l16ui   a13, a11, 24
    l32i.n  a14, a1, 44
    l16ui   a9, a11, 26
    s16i    a9, a14, 0
    bnez.n  a9, .Lb_51a215
    l32i.n  a8, a1, 40
    s32i.n  a9, a1, 28
    bnez.n  a8, .Lb_51a200
    L32R    a14, lit_50339c
    L32R    a12, lit_5035b4
    L32R    a9, lit_5035b8
    memw
    l32i.n  a9, a9, 0
    memw
.Lb_51a200:
    movi.n  a6, 0
    movi    a8, 0x7d7
    l16ui   a9, a11, 28
    s32i.n  a9, a1, 24
    extui   a9, a9, 0, 14
    bgeu    a8, a9, .Lb_51a222
    l32i.n  a10, a1, 44
    s16i    a6, a10, 0
.Lb_51a215:
    l32i    a11, a5, 0x254
    movi.n  a4, -1
    addi.n  a11, a11, 1
    s32i    a11, a5, 0x254
    j       .Lb_51a1b5
.Lb_51a222:
    s32i.n  a6, a1, 36
    movi.n  a12, 0
    addi    a14, a11, 30
    s32i.n  a12, a1, 32
    movi.n  a12, 0
    bltu    a14, a15, .Lb_51a233
    j       .Lb_51a2fb
.Lb_51a233:
    l8ui    a9, a14, 0
    l8ui    a6, a14, 1
    addi.n  a8, a9, -1
    beqz    a8, .Lb_51a2f6
    addi    a8, a9, -50
    beqz    a8, .Lb_51a2e2
    movi    a8, 221
    sub     a8, a9, a8
    bnez    a8, .Lb_51a2e7
    movi.n  a11, 0
    bltui   a6, 4, .Lb_51a27c
    s32i.n  a2, a1, 48
    l8ui    a8, a14, 5
    l8ui    a2, a14, 4
    slli    a8, a8, 24
    slli    a2, a2, 16
    or      a2, a2, a8
    l8ui    a8, a14, 3
    l8ui    a9, a14, 2
    slli    a8, a8, 8
    or      a9, a9, a8
    or      a9, a9, a2
    L32R    a8, lit_50356c
    l32i.n  a2, a1, 48
    bne     a9, a8, .Lb_51a27c
    movi.n  a11, 1
.Lb_51a27c:
    beqz.n  a11, .Lb_51a2ad
    movi.n  a9, 0
    bltui   a6, 6, .Lb_51a28b
    l8ui    a11, a14, 6
    bnei    a11, 1, .Lb_51a28b
    movi.n  a9, 1
.Lb_51a28b:
    beqz.n  a9, .Lb_51a292
    s32i.n  a14, a1, 36
    j       .Lb_51a2ad
.Lb_51a292:
    movi.n  a9, 0
    bltui   a6, 6, .Lb_51a29f
    l8ui    a11, a14, 6
    bnei    a11, 2, .Lb_51a29f
    movi.n  a9, 1
.Lb_51a29f:
    beqz.n  a9, .Lb_51a2ad
    mov.n   a11, a1
    addx4   a11, a10, a11
    s32i.n  a14, a11, 0
    addi.n  a10, a10, 1
    extui   a10, a10, 0, 8
.Lb_51a2ad:
    movi.n  a11, 0
    bltui   a6, 5, .Lb_51a2dc
    s32i.n  a2, a1, 48
    l8ui    a9, a14, 4
    l8ui    a2, a14, 5
    slli    a9, a9, 16
    slli    a2, a2, 24
    or      a9, a9, a2
    l8ui    a2, a14, 3
    l8ui    a8, a14, 2
    slli    a2, a2, 8
    or      a8, a8, a2
    or      a8, a8, a9
    L32R    a9, lit_5035bc
    l32i.n  a2, a1, 48
    bne     a8, a9, .Lb_51a2dc
    movi.n  a11, 1
.Lb_51a2dc:
    movnez  a7, a14, a11
    j       .Lb_51a2e7
.Lb_51a2e2:
    s32i.n  a14, a1, 32
.Lb_51a2e4:
    l8ui    a6, a14, 1
.Lb_51a2e7:
    add.n   a14, a6, a14
    addi.n  a14, a14, 2
    bgeu    a14, a15, .Lb_51a2f1
    j       .Lb_51a233
.Lb_51a2f1:
    movi.n  a6, 0
    j       .Lb_51a2fb
.Lb_51a2f6:
    mov.n   a12, a14
    j       .Lb_51a2e4
.Lb_51a2fb:
    bnez.n  a12, .Lb_51a30a
    l32i    a15, a5, 0x230
    movi.n  a4, -1
    addi.n  a15, a15, 1
    s32i    a15, a5, 0x230
    j       .Lb_51a1b5
.Lb_51a30a:
    l8ui    a8, a12, 1
    s32i.n  a13, a1, 20
    bltui   a8, 16, .Lb_51a31f
    l32i    a9, a5, 0x234
    movi.n  a4, -1
    addi.n  a9, a9, 1
    s32i    a9, a5, 0x234
    j       .Lb_51a1b5
.Lb_51a31f:
    l32i.n  a13, a1, 32
    mov.n   a10, a2
    addi.n  a11, a3, 12
    movi.n  a14, 15
    call8   ieee80211_setup_rates
    l8ui    a10, a3, 12
    bnez.n  a10, .Lb_51a33c
    l32i    a11, a5, 0x268
    movi.n  a4, -1
    addi.n  a11, a11, 1
    s32i    a11, a5, 0x268
    j       .Lb_51a1b5
.Lb_51a33c:
    l32i.n  a12, a1, 36
    l32i.n  a13, a1, 24
    l32i.n  a15, a1, 40
    l32i.n  a14, a1, 20
    s16i    a14, a15, 26
    s16i    a13, a3, 160
    l16ui   a14, a3, 36
    beqz.n  a12, .Lb_51a37e
    l32i.n  a11, a1, 36
    mov.n   a10, a2
    movi.n  a12, 1
    movi.n  a13, 0
    movi.n  a8, 2
    or      a8, a14, a8
    s16i    a8, a3, 36
    call8   ieee80211_parse_wmm_param
    beqz.n  a10, .Lb_51a387
    mov.n   a10, a2
    call8   txrx_uapsd_state_get
    l16ui   a9, a3, 36
    mov.n   a12, a10
    movi.n  a11, 1
    L32R    a10, lit_50329c
    s32i.n  a11, a12, 0
    or      a9, a9, a10
    s16i    a9, a3, 36
    j       .Lb_51a387
.Lb_51a37e:
    L32R    a13, lit_5035c0
    and     a13, a14, a13
    s16i    a13, a3, 36
.Lb_51a387:
    l32i.n  a15, a1, 28
    movi.n  a5, 0
    extui   a15, a15, 0, 8
    s32i.n  a15, a1, 16
.Lb_51a390:
    mov.n   a11, a1
    addx4   a11, a5, a11
    l32i.n  a11, a11, 0
    beqz.n  a11, .Lb_51a3a3
    mov.n   a10, a2
    l32i.n  a12, a1, 16
    call8   txrx_wmm_addts_resp
    j       .Lb_51a3ba
.Lb_51a3a3:
    mov.n   a10, a2
    mov.n   a11, a5
    call8   txrx_tspec_get
    l32i.n  a12, a10, 0
    beqz.n  a12, .Lb_51a3ba
    l8ui    a13, a10, 4
    movi    a14, 153
    bne     a13, a14, .Lb_51a3ba
    s8i     a6, a10, 4
.Lb_51a3ba:
    addi.n  a5, a5, 1
    extui   a5, a5, 0, 8
    bnei    a5, 4, .Lb_51a390
    beqz    a7, .Lb_51a176
    j       .Lb_51a16b
    .size ieee80211_recv_assoc_resp, . - ieee80211_recv_assoc_resp

# ---- ieee80211_recv_deauth  (code 0x91a3c8, data view 0x51a3c8, 87 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51a3c8, "ax", @progbits
    .balign 4
    .global ieee80211_recv_deauth
    .type ieee80211_recv_deauth, @function
ieee80211_recv_deauth:
    entry   a1, 32
    l32i.n  a10, a4, 16
    L32R    a9, lit_5035a8
    l32i.n  a8, a3, 8
    add.n   a9, a2, a9
    beqz.n  a8, .Lb_51a413
    l16ui   a11, a10, 44
    l32i.n  a10, a10, 40
    addi    a11, a11, -24
    bgei    a11, 2, .Lb_51a3ed
    l32i    a12, a9, 0x1ec
    movi.n  a2, -1
    addi.n  a12, a12, 1
    s32i    a12, a9, 0x1ec
    retw.n
.Lb_51a3ed:
    l32i    a13, a2, 0x18c
    l32i    a14, a9, 0x224
    l16ui   a15, a10, 24
    addi.n  a14, a14, 1
    s16i    a15, a5, 0
    s32i    a14, a9, 0x224
    bnei    a13, 1, .Lb_51a413
    movi.n  a10, 2
    movi.n  a11, 2
    call8   pm_set_powermode
    mov.n   a10, a2
    mov.n   a11, a3
    call8   wlan_leave_cleanup
    movi.n  a2, 2
    retw.n
.Lb_51a413:
    l32i    a8, a9, 0x1d4
    movi.n  a2, 0
    addi.n  a8, a8, 1
    s32i    a8, a9, 0x1d4
    retw.n
    .size ieee80211_recv_deauth, . - ieee80211_recv_deauth

# ---- ieee80211_recv_disassoc  (code 0x91a420, data view 0x51a420, 93 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51a420, "ax", @progbits
    .balign 4
    .global ieee80211_recv_disassoc
    .type ieee80211_recv_disassoc, @function
ieee80211_recv_disassoc:
    entry   a1, 32
    L32R    a9, lit_5035a8
    l32i.n  a11, a4, 16
    l32i.n  a10, a3, 8
    l32i.n  a12, a11, 40
    beqi    a10, 4, .Lb_51a466
    beqi    a10, 2, .Lb_51a466
    add.n   a9, a2, a9
.Lb_51a434:
    l32i    a8, a9, 0x1d4
    movi.n  a2, 0
    addi.n  a8, a8, 1
    s32i    a8, a9, 0x1d4
    retw.n
.Lb_51a440:
    l32i    a10, a2, 0x18c
    l32i    a11, a9, 0x228
    l16ui   a13, a12, 24
    addi.n  a11, a11, 1
    s16i    a13, a5, 0
    s32i    a11, a9, 0x228
    bnei    a10, 1, .Lb_51a434
    movi.n  a10, 2
    movi.n  a11, 2
    call8   pm_set_powermode
    mov.n   a10, a2
    mov.n   a11, a3
    call8   wlan_leave_cleanup
    movi.n  a2, 2
    retw.n
.Lb_51a466:
    l16ui   a14, a11, 44
    add.n   a9, a2, a9
    addi    a14, a14, -24
    bgei    a14, 2, .Lb_51a440
    l32i    a15, a9, 0x1ec
    movi.n  a2, -1
    addi.n  a15, a15, 1
    s32i    a15, a9, 0x1ec
    retw.n
    .size ieee80211_recv_disassoc, . - ieee80211_recv_disassoc

# ---- ieee80211_recv_action_wmm  (code 0x91a480, data view 0x51a480, 112 bytes)  found by: call
#      module -; name confidence medium; str:Received UNKNOWN actio; callers=2
    .section .text.o51a480, "ax", @progbits
    .balign 4
    .global ieee80211_recv_action_wmm
    .type ieee80211_recv_action_wmm, @function
ieee80211_recv_action_wmm:
    entry   a1, 32
    l8ui    a5, a4, 0
    addi.n  a6, a4, 11
    l16ui   a6, a6, 0
    L32R    a7, lit_5035c4
    extui   a6, a6, 11, 3
    add.n   a6, a6, a7
    l8ui    a6, a6, 0
    l8ui    a7, a4, 2
    beqz.n  a5, .Lb_51a4ad
    beqi    a5, 1, .Lb_51a4b2
    beqi    a5, 2, .Lb_51a4d2
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x104
    L32R    a10, lit_5035c8
    callx8  a8
.Lb_51a4ad:
    addi.n  a3, a4, 3
    j       .Lb_51a4bd
.Lb_51a4b2:
    mov.n   a10, a2
    mov.n   a12, a7
    addi.n  a3, a4, 3
    mov.n   a11, a3
    call8   txrx_wmm_addts_resp
.Lb_51a4bd:
    mov.n   a10, a6
    mov.n   a11, a5
    L32R    a8, lit_5031e8
    mov.n   a12, a7
    l32i    a8, a8, 0x270
    mov.n   a13, a3
    callx8  a8
    movi.n  a2, 0
    retw.n
.Lb_51a4d2:
    mov.n   a10, a2
    mov.n   a11, a6
    call8   txrx_tspec_get
    movi.n  a9, 0
    s32i.n  a9, a10, 0
    mov.n   a10, a2
    call8   txrx_tspec_medium_time_update
    mov.n   a10, a2
    mov.n   a11, a3
    movi.n  a12, 0
    movi.n  a13, 1
    call8   ccx_tsm_ie_update
    j       .Lb_51a4ad
    .size ieee80211_recv_action_wmm, . - ieee80211_recv_action_wmm

# ---- ieee80211_recv_action_spectrum  (code 0x91a4f0, data view 0x51a4f0, 154 bytes)  found by: call
#      module -; name confidence medium; str:Malformed TPC request |Received TPC report fr; callers=2
    .section .text.o51a4f0, "ax", @progbits
    .balign 4
    .global ieee80211_recv_action_spectrum
    .type ieee80211_recv_action_spectrum, @function
ieee80211_recv_action_spectrum:
    entry   a1, 176
    l32i.n  a7, a4, 16
    addi    a10, a1, 16
    movi.n  a11, 0
    movi    a12, 108
    L32R    a6, lit_5031e8
    addmi   a3, a2, 0x1000
    l32i    a8, a6, 188
    l32i.n  a3, a3, 4
    callx8  a8
    l32i.n  a13, a7, 40
    l8ui    a9, a13, 24
    movi.n  a10, 34
    beqi    a9, 2, .Lb_51a537
    addi    a8, a9, -3
    beqz    a8, .Lb_51a57e
    beqi    a9, 4, .Lb_51a548
    l32i    a8, a6, 0x104
    L32R    a10, lit_5035cc
    callx8  a8
    j       .Lb_51a533
.Lb_51a52a:
    l32i    a8, a6, 0x104
    L32R    a10, lit_5035d0
    callx8  a8
.Lb_51a533:
    movi.n  a2, 0
    retw.n
.Lb_51a537:
    l8ui    a9, a13, 26
    bne     a9, a10, .Lb_51a52a
    mov.n   a10, a2
    l8ui    a11, a13, 25
    call8   mgmt_send_tpc_report
    j       .Lb_51a533
.Lb_51a548:
    movi.n  a12, 6
    l32i    a8, a6, 192
    addi    a10, a1, 127
    addi    a11, a13, 27
    s32i    a11, a1, 68
    addi.n  a10, a10, 1
    addi    a11, a13, 16
    callx8  a8
    mov.n   a10, a4
    extui   a13, a5, 0, 8
    mov.n   a14, a3
    addi    a11, a1, 16
    movi.n  a12, 1
    movi.n  a15, 1
    s32i.n  a12, a1, 0
    movi.n  a12, 3
    call8   dc_report_bssinfo
    mov.n   a10, a2
    l32i    a11, a1, 68
    call8   cm_csa_process_ie
    j       .Lb_51a533
.Lb_51a57e:
    l32i    a8, a6, 0x104
    L32R    a10, lit_5035d4
    callx8  a8
    j       .Lb_51a533
    .size ieee80211_recv_action_spectrum, . - ieee80211_recv_action_spectrum

# ---- ath_mlme_recv_action_frame  (code 0x91a58c, data view 0x51a58c, 66 bytes)  found by: call
#      module -; name confidence high; strid:"ath_mlme_recv_action_frame"; callers=2
    .section .text.o51a58c, "ax", @progbits
    .balign 4
    .global ath_mlme_recv_action_frame
    .type ath_mlme_recv_action_frame, @function
ath_mlme_recv_action_frame:
    entry   a1, 32
    l32i.n  a14, a4, 16
    l32i.n  a14, a14, 40
    l8ui    a12, a14, 24
    movi.n  a8, 17
    beq     a12, a8, .Lb_51a5b0
    beqz.n  a12, .Lb_51a5be
    L32R    a8, lit_5031e8
    L32R    a10, lit_5035d8
    l32i    a8, a8, 0x104
    L32R    a11, lit_5035dc
    callx8  a8
    movi.n  a2, 0
    retw.n
.Lb_51a5b0:
    mov.n   a10, a2
    mov.n   a11, a3
    addi    a12, a14, 25
    call8   ieee80211_recv_action_wmm
    mov.n   a2, a10
    retw.n
.Lb_51a5be:
    mov.n   a10, a2
    addi    a11, a14, 25
    mov.n   a12, a4
    mov.n   a13, a5
    call8   ieee80211_recv_action_spectrum
    mov.n   a2, a10
    retw.n
    .size ath_mlme_recv_action_frame, . - ath_mlme_recv_action_frame

# ---- ieee80211_recv_mgmt  (code 0x91a5d0, data view 0x51a5d0, 457 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51a5d0, "ax", @progbits
    .balign 4
    .global ieee80211_recv_mgmt
    .type ieee80211_recv_mgmt, @function
ieee80211_recv_mgmt:
    entry   a1, 48
    L32R    a15, lit_5035e0
    l32i.n  a13, a3, 16
    movi.n  a10, 80
    beq     a5, a10, .Lb_51a615
    beqi    a5, 128, .Lb_51a615
    beqi    a5, 64, .Lb_51a615
    l32i    a8, a2, 0x18c
    bnei    a8, 1, .Lb_51a615
    beqz.n  a4, .Lb_51a606
    l32i.n  a9, a4, 8
    beqz.n  a9, .Lb_51a606
    s32i.n  a13, a1, 8
    bnei    a9, 4, .Lb_51a615
    call8   co_get_cur_channel
    s32i.n  a10, a1, 4
    call8   cm_get_home_channel
    l32i.n  a13, a1, 8
    l32i.n  a9, a1, 4
    L32R    a15, lit_5035e0
    beq     a9, a10, .Lb_51a615
.Lb_51a606:
    add.n   a11, a2, a15
    l32i    a10, a11, 0x1d0
    movi.n  a6, 0
    addi.n  a10, a10, 1
    s32i    a10, a11, 0x1d0
    j       .Lb_51a685
.Lb_51a615:
    movi    a10, 192
    movi    a12, 176
    movi.n  a11, 48
    movi    a8, 144
    blt     a5, a8, .Lb_51a689
    movi    a8, 144
    blt     a8, a5, .Lb_51a6a6
    l32i.n  a12, a13, 40
    mov.n   a10, a2
    l8ui    a12, a12, 4
    mov.n   a11, a4
    extui   a12, a12, 0, 1
    call8   pm_adhoc_recv_atim
    movi.n  a6, 0
.Lb_51a63a:
    movi.n  a9, 0
.Lb_51a63c:
    bnei    a9, 2, .Lb_51a685
    movi    a13, 176
    bne     a5, a13, .Lb_51a658
    mov.n   a10, a2
    mov.n   a11, a4
    movi.n  a12, 5
    movi.n  a13, 0
    movi.n  a14, 1
    l16ui   a15, a1, 0
    call8   ieee80211_sta_leave
    j       .Lb_51a685
.Lb_51a658:
    addi    a14, a5, -16
    beqz    a14, .Lb_51a786
    addi    a15, a5, -48
    beqz    a15, .Lb_51a786
    movi    a8, 192
    sub     a8, a5, a8
    beqz    a8, .Lb_51a773
    movi    a9, 160
    sub     a9, a5, a9
    beqz    a9, .Lb_51a773
    mov.n   a10, a2
    mov.n   a11, a4
    mov.n   a13, a3
    movi.n  a12, 4
    movi.n  a14, 1
    movi.n  a15, 0
    call8   ieee80211_sta_leave
.Lb_51a685:
    mov.n   a2, a6
    retw.n
.Lb_51a689:
    blti    a5, 64, .Lb_51a6bf
    movi.n  a11, 64
    bge     a11, a5, .Lb_51a694
    j       .Lb_51a722
.Lb_51a694:
    mov.n   a10, a2
    mov.n   a11, a4
    mov.n   a12, a3
    mov.n   a13, a6
    mov.n   a14, a7
    call8   ieee80211_recv_probe_req
    mov.n   a6, a10
    j       .Lb_51a63a
.Lb_51a6a6:
    blt     a5, a10, .Lb_51a6ee
    bge     a10, a5, .Lb_51a6af
    j       .Lb_51a730
.Lb_51a6af:
    mov.n   a10, a2
    mov.n   a11, a4
    mov.n   a12, a3
    mov.n   a13, a1
    call8   ieee80211_recv_deauth
    mov.n   a9, a10
    j       .Lb_51a6e9
.Lb_51a6bf:
    blt     a5, a11, .Lb_51a710
    movi.n  a12, 48
    blt     a12, a5, .Lb_51a713
.Lb_51a6c7:
    movi.n  a6, 2
    mov.n   a10, a2
    mov.n   a11, a4
    mov.n   a12, a3
    mov.n   a14, a1
    addi    a8, a5, -48
    movi.n  a15, 1
    l32i    a9, a2, 0x1e0
    movi.n  a13, 0
    s32i    a3, a9, 72
    moveqz  a13, a15, a8
    call8   ieee80211_recv_assoc_resp
    movi.n  a9, 0
    movnez  a9, a6, a10
.Lb_51a6e9:
    movi.n  a6, 0
    j       .Lb_51a63c
.Lb_51a6ee:
    blt     a5, a12, .Lb_51a75d
    movi    a10, 176
    blt     a10, a5, .Lb_51a713
    mov.n   a13, a6
    mov.n   a14, a7
    mov.n   a10, a2
    mov.n   a11, a4
    mov.n   a12, a3
    mov.n   a15, a1
    call8   ieee80211_recv_auth
    movi.n  a11, 2
    movi.n  a9, 0
    movnez  a9, a11, a10
    j       .Lb_51a6e9
.Lb_51a710:
    beqi    a5, 16, .Lb_51a6c7
.Lb_51a713:
    add.n   a13, a2, a15
    l32i    a12, a13, 0x228
    movi.n  a6, 0
    addi.n  a12, a12, 1
    s32i    a12, a13, 0x228
    j       .Lb_51a63a
.Lb_51a722:
    blti    a5, 128, .Lb_51a746
    movi    a13, 128
    blt     a13, a5, .Lb_51a713
    movi.n  a14, 0
    j       .Lb_51a74d
.Lb_51a730:
    movi    a14, 208
    bne     a5, a14, .Lb_51a713
    mov.n   a10, a2
    mov.n   a11, a4
    mov.n   a12, a3
    mov.n   a13, a6
    call8   ath_mlme_recv_action_frame
    mov.n   a9, a10
    j       .Lb_51a6e9
.Lb_51a746:
    movi.n  a8, 80
    bne     a5, a8, .Lb_51a713
    movi.n  a14, 1
.Lb_51a74d:
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a12, a6
    mov.n   a13, a7
    call8   ieee80211_recv_beacon
    mov.n   a6, a10
    j       .Lb_51a63a
.Lb_51a75d:
    movi    a9, 160
    bne     a5, a9, .Lb_51a713
    mov.n   a10, a2
    mov.n   a11, a4
    mov.n   a12, a3
    mov.n   a13, a1
    call8   ieee80211_recv_disassoc
    mov.n   a9, a10
    j       .Lb_51a6e9
.Lb_51a773:
    mov.n   a10, a2
    mov.n   a11, a4
    movi.n  a12, 4
    movi.n  a13, 0
    movi.n  a14, 1
    l16ui   a15, a1, 0
    call8   ieee80211_sta_leave
    j       .Lb_51a685
.Lb_51a786:
    mov.n   a10, a2
    mov.n   a11, a4
    mov.n   a13, a3
    movi.n  a12, 6
    movi.n  a14, 1
    l16ui   a15, a1, 0
    call8   ieee80211_sta_leave
    j       .Lb_51a685
    .size ieee80211_recv_mgmt, . - ieee80211_recv_mgmt

# ---- ieee80211_recv_mgmt_stub  (code 0x91a79c, data view 0x51a79c, 22 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51a79c, "ax", @progbits
    .balign 4
    .global ieee80211_recv_mgmt_stub
    .type ieee80211_recv_mgmt_stub, @function
ieee80211_recv_mgmt_stub:
    entry   a1, 32
    mov.n   a15, a7
    mov.n   a14, a6
    mov.n   a13, a5
    mov.n   a12, a4
    mov.n   a11, a3
    mov.n   a10, a2
    call8   ieee80211_recv_mgmt
    mov.n   a2, a10
    retw.n
    .size ieee80211_recv_mgmt_stub, . - ieee80211_recv_mgmt_stub

# ---- wlan_intr_is_pending  (code 0x91a880, data view 0x51a880, 18 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51a880, "ax", @progbits
    .balign 4
    .global wlan_intr_is_pending
    .type wlan_intr_is_pending, @function
wlan_intr_is_pending:
    entry   a1, 32
    L32R    a8, lit_5035e8
    l32i.n  a8, a8, 0
    movi.n  a3, 1
    and     a2, a8, a2
    movnez  a2, a3, a2
    retw.n
    .size wlan_intr_is_pending, . - wlan_intr_is_pending

# ---- ieee80211_add_wmm_info_ie  (code 0x91a894, data view 0x51a894, 174 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o51a894, "ax", @progbits
    .balign 4
    .global ieee80211_add_wmm_info_ie
    .type ieee80211_add_wmm_info_ie, @function
ieee80211_add_wmm_info_ie:
    entry   a1, 32
    addi.n  a10, a2, 2
    L32R    a11, lit_5035ec
    L32R    a8, lit_5031e8
    movi.n  a5, 0
    movi    a9, 221
    s8i     a9, a2, 0
    s8i     a5, a2, 1
    l32i    a8, a8, 192
    movi.n  a12, 4
    callx8  a8
    s8i     a5, a2, 6
    movi.n  a11, 1
    s8i     a11, a2, 7
    beqz    a3, .Lb_51a93d
    call8   btcoex_scan_gate
    addi    a12, a10, -2
    beqz    a12, .Lb_51a93d
    l8ui    a9, a3, 5
    movi.n  a12, 1
    extui   a13, a9, 6, 2
    bnez.n  a13, .Lb_51a8db
    l8ui    a15, a3, 4
    movi.n  a14, 0
    extui   a15, a15, 6, 2
    moveqz  a12, a14, a15
.Lb_51a8db:
    movi.n  a11, 1
    extui   a14, a9, 2, 2
    extui   a8, a9, 4, 2
    bnez.n  a8, .Lb_51a8f0
    l8ui    a13, a3, 4
    movi.n  a10, 0
    extui   a13, a13, 4, 2
    moveqz  a11, a10, a13
.Lb_51a8f0:
    extui   a13, a9, 0, 2
    movi.n  a10, 1
    movi.n  a9, 1
    bnez.n  a14, .Lb_51a904
    l8ui    a8, a3, 4
    movi.n  a15, 0
    extui   a8, a8, 2, 2
    moveqz  a10, a15, a8
.Lb_51a904:
    bnez.n  a13, .Lb_51a911
    l8ui    a15, a3, 4
    movi.n  a14, 0
    extui   a15, a15, 0, 2
    moveqz  a9, a14, a15
.Lb_51a911:
    l32i.n  a13, a3, 8
    slli    a15, a9, 3
    slli    a14, a10, 2
    slli    a9, a11, 1
    or      a14, a14, a15
    or      a9, a12, a9
    extui   a13, a13, 0, 2
    slli    a13, a13, 5
    or      a9, a9, a14
    or      a9, a9, a13
    s8i     a9, a4, 0
.Lb_51a931:
    movi.n  a8, 7
    s8i     a9, a2, 8
    s8i     a8, a2, 1
    addi.n  a2, a2, 9
    retw.n
.Lb_51a93d:
    mov.n   a9, a5
    j       .Lb_51a931
    .size ieee80211_add_wmm_info_ie, . - ieee80211_add_wmm_info_ie

# ---- wmi_data_service_connect  (code 0x91b654, data view 0x51b654, 105 bytes)  found by: pointer in data
    .section .text.o51b654, "ax", @progbits
    .balign 4
    .global wmi_data_service_connect
    .type wmi_data_service_connect, @function
wmi_data_service_connect:
    entry   a1, 32
    L32R    a7, lit_503648
    L32R    a6, lit_50364c
    l16ui   a2, a2, 16
    movi    a4, 0x101
    beq     a2, a4, .Lb_51b68c
    movi    a5, 0x102
    beq     a2, a5, .Lb_51b6a5
    movi    a8, 0x103
    beq     a2, a8, .Lb_51b6b1
    movi    a9, 0x104
    beq     a2, a9, .Lb_51b699
    L32R    a10, lit_503654
    L32R    a11, lit_5032b0
    L32R    a12, lit_503650
    memw
    l32i.n  a12, a12, 0
    memw
    j       .Lb_51b695
.Lb_51b68c:
    s32i.n  a3, a7, 0
    addx4   a14, a3, a6
    movi.n  a13, 0
    s32i.n  a13, a14, 0
.Lb_51b695:
    movi.n  a2, 0
    retw.n
.Lb_51b699:
    s32i.n  a3, a7, 12
    addx4   a2, a3, a6
    movi.n  a15, 3
    s32i.n  a15, a2, 0
    j       .Lb_51b695
.Lb_51b6a5:
    s32i.n  a3, a7, 4
    addx4   a8, a3, a6
    movi.n  a4, 1
    s32i.n  a4, a8, 0
    j       .Lb_51b695
.Lb_51b6b1:
    s32i.n  a3, a7, 8
    addx4   a10, a3, a6
    movi.n  a9, 2
    s32i.n  a9, a10, 0
    j       .Lb_51b695
    .size wmi_data_service_connect, . - wmi_data_service_connect

# ---- wmi_data_services_register  (code 0x91b6c0, data view 0x51b6c0, 108 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51b6c0, "ax", @progbits
    .balign 4
    .global wmi_data_services_register
    .type wmi_data_services_register, @function
wmi_data_services_register:
    entry   a1, 32
    L32R    a15, lit_503658
    L32R    a14, lit_50365c
    L32R    a13, lit_503660
    movi    a12, 0x600
    movi    a11, 0x208
    L32R    a10, lit_503664
    movi.n  a8, 4
    mov.n   a9, a10
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a8, .Lb_51b6eb
    .end transform
    s32i.n  a14, a9, 4
    s32i.n  a15, a9, 8
    s32i.n  a13, a9, 12
    s16i    a12, a9, 20
    s16i    a11, a9, 22
    addi    a9, a9, 24
.Lb_51b6eb:
    L32R    a2, lit_503668
    L32R    a3, lit_5031e8
    movi    a9, 0x101
    l32i    a8, a3, 0x1f0
    s16i    a9, a2, 72
    callx8  a8
    L32R    a10, lit_50366c
    movi    a9, 0x102
    l32i    a8, a3, 0x1f0
    s16i    a9, a2, 96
    callx8  a8
    L32R    a10, lit_503670
    movi    a9, 0x103
    l32i    a8, a3, 0x1f0
    s16i    a9, a2, 120
    callx8  a8
    L32R    a10, lit_503674
    movi    a9, 0x104
    l32i    a8, a3, 0x1f0
    s16i    a9, a2, 144
    callx8  a8
    retw.n
    .size wmi_data_services_register, . - wmi_data_services_register

# ---- wmi_attach  (code 0x91b72c, data view 0x51b72c, 173 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51b72c, "ax", @progbits
    .balign 4
    .global wmi_attach
    .type wmi_attach, @function
wmi_attach:
    entry   a1, 80
    mov.n   a10, a1
    movi.n  a12, 32
    L32R    a4, lit_5031e8
    mov.n   a13, a2
    movi.n  a9, 0
    mov.n   a11, a9
    L32R    a2, lit_503678
    l32i    a8, a4, 188
    s32i.n  a13, a2, 0
    s8i     a9, a2, 4
    s8i     a9, a2, 5
    s32i.n  a9, a2, 8
    callx8  a8
    s32i.n  a2, a1, 20
    l32i    a8, a4, 0x244
    L32R    a9, lit_50367c
    movi.n  a10, 10
    movi.n  a11, 6
    movi.n  a12, 2
    s32i.n  a12, a1, 4
    s32i.n  a12, a1, 8
    s32i.n  a11, a1, 0
    s32i.n  a10, a1, 12
    s32i.n  a9, a1, 16
    mov.n   a10, a1
    callx8  a8
    call8   wmi_data_services_register
    call8   wmi_cmd_register_handlers
    l32i    a10, a4, 0x278
    l32i    a8, a4, 0x1a0
    mov.n   a11, a2
    callx8  a8
    L32R    a3, lit_503680
    L32R    a5, lit_503684
    L32R    a6, lit_503604
    movi    a7, 0x60c
.Lb_51b789:
    movi    a11, 0x5dc
    srli    a10, a3, 4
    l32i    a8, a4, 0x1a4
    slli    a10, a10, 4
    callx8  a8
    add.n   a3, a3, a7
    beqz.n  a10, .Lb_51b7aa
    memw
    addmi   a12, a6, 0x300
    addi    a12, a12, 113
    l32i.n  a12, a12, 0
    memw
.Lb_51b7aa:
    bne     a3, a5, .Lb_51b789
    addi    a10, a1, 32
    l32i    a8, a4, 0x1b8
    L32R    a11, lit_503688
    L32R    a12, lit_50368c
    L32R    a13, lit_503690
    L32R    a14, lit_503268
    L32R    a15, lit_503694
    s16i    a15, a1, 36
    l32i.n  a9, a1, 36
    s32i.n  a14, a1, 32
    or      a9, a9, a13
    and     a9, a9, a12
    or      a9, a9, a11
    s32i.n  a9, a1, 36
    callx8  a8
    retw.n
    .size wmi_attach, . - wmi_attach

# ---- wmi_gpio_attach  (code 0x91b7dc, data view 0x51b7dc, 27 bytes)
#      module -; name confidence low; callers=1
    .section .text.o51b7dc, "ax", @progbits
    .balign 4
    .global wmi_gpio_attach
    .type wmi_gpio_attach, @function
wmi_gpio_attach:
    entry   a1, 32
    bnez.n  a2, .Lb_51b7f2
    L32R    a10, lit_5033fc
    L32R    a9, lit_503698
    L32R    a8, lit_50369c
    memw
    l32i.n  a8, a8, 0
    memw
.Lb_51b7f2:
    call8   wmi_gpio_init
    retw.n
    .size wmi_gpio_attach, . - wmi_gpio_attach

# ---- wmi_cmd_params_get_word  (code 0x91b7f8, data view 0x51b7f8, 101 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51b7f8, "ax", @progbits
    .balign 4
    .global wmi_cmd_params_get_word
    .type wmi_cmd_params_get_word, @function
wmi_cmd_params_get_word:
    entry   a1, 32
    l32i.n  a8, a4, 0
    sub     a7, a3, a8
    bltui   a7, 4, .Lb_51b82d
    add.n   a3, a8, a2
    l8ui    a9, a3, 3
    l8ui    a6, a3, 2
    slli    a9, a9, 24
    slli    a6, a6, 16
    or      a6, a6, a9
    l8ui    a9, a3, 1
    l8ui    a3, a3, 0
    slli    a9, a9, 8
    or      a3, a3, a9
    or      a3, a3, a6
    s32i.n  a3, a5, 0
    l32i.n  a2, a4, 0
    addi.n  a2, a2, 4
.Lb_51b829:
    s32i.n  a2, a4, 0
    retw.n
.Lb_51b82d:
    beqz.n  a7, .Lb_51b856
    movi.n  a9, 0
    movi.n  a10, 0
    l32i.n  a11, a5, 0
.Lb_51b835:
    ssl     a10
    add.n   a13, a9, a8
    add.n   a13, a2, a13
    l8ui    a13, a13, 0
    addi.n  a10, a10, 8
    sll     a13, a13
    or      a11, a11, a13
    s32i.n  a11, a5, 0
    l32i.n  a8, a4, 0
    addi.n  a9, a9, 1
    sub     a12, a3, a8
    bltu    a9, a12, .Lb_51b835
    j       .Lb_51b858
.Lb_51b856:
    movi.n  a9, 0
.Lb_51b858:
    add.n   a2, a9, a8
    j       .Lb_51b829
    .size wmi_cmd_params_get_word, . - wmi_cmd_params_get_word

# ---- wmi_get_wmi_protocol_version  (code 0x91b9c8, data view 0x51b9c8, 16 bytes)  found by: pointer in data
#      module -; name confidence high; callers=2; cmnos slot 0x31c (live dump)
    .section .text.o51b9c8, "ax", @progbits
    .balign 4
    .global wmi_get_wmi_protocol_version
    .type wmi_get_wmi_protocol_version, @function
wmi_get_wmi_protocol_version:
    entry   a1, 32
    L32R    a2, lit_5036d4
    srli    a2, a2, 4
    slli    a2, a2, 4
    l32i.n  a2, a2, 0
    retw.n
    .size wmi_get_wmi_protocol_version, . - wmi_get_wmi_protocol_version

# ---- wmi_get_htc_protocol_version  (code 0x91b9d8, data view 0x51b9d8, 10 bytes)
#      module -; name confidence low; callers=1
    .section .text.o51b9d8, "ax", @progbits
    .balign 4
    .global wmi_get_htc_protocol_version
    .type wmi_get_htc_protocol_version, @function
wmi_get_htc_protocol_version:
    entry   a1, 32
    L32R    a2, lit_50322c
    l32i.n  a2, a2, 0
    retw.n
    .size wmi_get_htc_protocol_version, . - wmi_get_htc_protocol_version

# ---- wmi_publish_host_app_area  (code 0x91b9e4, data view 0x51b9e4, 24 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51b9e4, "ax", @progbits
    .balign 4
    .global wmi_publish_host_app_area
    .type wmi_publish_host_app_area, @function
wmi_publish_host_app_area:
    entry   a1, 32
    L32R    a3, lit_5036d4
    movi.n  a4, 1
    s32i.n  a4, a2, 12
    L32R    a4, lit_503228
    srli    a3, a3, 4
    slli    a3, a3, 4
    s32i    a3, a4, 0x200
    retw.n
    .size wmi_publish_host_app_area, . - wmi_publish_host_app_area

# ---- wmi_get_wow_list  (code 0x91b9fc, data view 0x51b9fc, 145 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51b9fc, "ax", @progbits
    .balign 4
    .global wmi_get_wow_list
    .type wmi_get_wow_list, @function
wmi_get_wow_list:
    entry   a1, 0x240
    mov.n   a10, a1
    L32R    a11, lit_5036d8
    movi    a12, 0x214
    call8   cmnos_memcpy
    mov.n   a10, a1
    movi.n  a11, 4
    s8i     a11, a10, 0
    call8   wow_get_list_fill
    movi.n  a2, 0
    L32R    a5, lit_503374
    mov.n   a6, a1
    L32R    a3, lit_5031e8
.Lb_51ba1e:
    movi.n  a10, 3
    l32i    a8, a3, 0x24c
    movi    a11, 136
    callx8  a8
    mov.n   a4, a10
    bnez.n  a10, .Lb_51ba3c
    memw
    addmi   a10, a5, 0x300
    addi    a10, a10, 125
    l32i    a10, a10, 116
    memw
.Lb_51ba3c:
    l32i.n  a13, a4, 16
    mov.n   a11, a1
    l8ui    a15, a11, 0
    l8ui    a12, a11, 2
    l8ui    a14, a11, 3
    s8i     a14, a13, 3
    s8i     a15, a13, 0
    l8ui    a11, a11, 0
    s8i     a12, a13, 2
    beqz.n  a11, .Lb_51ba70
    addi.n  a10, a13, 4
    addi.n  a14, a2, 1
    movi    a11, 132
    mov.n   a12, a11
    s8i     a14, a13, 1
    mul16u  a11, a2, a11
    l32i    a8, a3, 192
    add.n   a11, a6, a11
    addi.n  a11, a11, 4
    callx8  a8
.Lb_51ba70:
    mov.n   a10, a4
    L32R    a11, lit_5036dc
    l32i    a8, a3, 0x250
    movi    a12, 136
    callx8  a8
    addi.n  a2, a2, 1
    mov.n   a9, a1
    l8ui    a9, a9, 0
    extui   a2, a2, 0, 8
    bltu    a2, a9, .Lb_51ba1e
    retw.n
    .size wmi_get_wow_list, . - wmi_get_wow_list

# ---- wmi_cmd_connect  (code 0x91ba90, data view 0x51ba90, 20 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51ba90, "ax", @progbits
    .balign 4
    .global wmi_cmd_connect
    .type wmi_cmd_connect, @function
wmi_cmd_connect:
    entry   a1, 32
    l8ui    a9, a3, 7
    movi.n  a8, 32
    bltu    a8, a9, .Lb_51baa2
    l32i.n  a10, a2, 0
    mov.n   a11, a3
    call8   wmi_connect
.Lb_51baa2:
    retw.n
    .size wmi_cmd_connect, . - wmi_cmd_connect

# ---- wmi_cmd_snr_threshold  (code 0x91bb50, data view 0x51bb50, 12 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51bb50, "ax", @progbits
    .balign 4
    .global wmi_cmd_snr_threshold
    .type wmi_cmd_snr_threshold, @function
wmi_cmd_snr_threshold:
    entry   a1, 32
    mov.n   a11, a3
    l32i.n  a10, a2, 0
    call8   wmi_set_snr_threshold_params
    retw.n
    .size wmi_cmd_snr_threshold, . - wmi_cmd_snr_threshold

# ---- wmi_cmd_rssi_threshold  (code 0x91bb5c, data view 0x51bb5c, 12 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51bb5c, "ax", @progbits
    .balign 4
    .global wmi_cmd_rssi_threshold
    .type wmi_cmd_rssi_threshold, @function
wmi_cmd_rssi_threshold:
    entry   a1, 32
    mov.n   a11, a3
    l32i.n  a10, a2, 0
    call8   wmi_set_rssi_threshold_params
    retw.n
    .size wmi_cmd_rssi_threshold, . - wmi_cmd_rssi_threshold

# ---- wmi_get_channel_list  (code 0x91bb68, data view 0x51bb68, 74 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51bb68, "ax", @progbits
    .balign 4
    .global wmi_get_channel_list
    .type wmi_get_channel_list, @function
wmi_get_channel_list:
    entry   a1, 32
    l32i.n  a10, a2, 0
    call8   wmi_max_channels
    slli    a11, a10, 1
    L32R    a4, lit_5031e8
    addi.n  a11, a11, 2
    l32i    a8, a4, 0x24c
    movi.n  a10, 3
    callx8  a8
    mov.n   a3, a10
    bnez.n  a10, .Lb_51bb95
    L32R    a14, lit_50338c
    L32R    a15, lit_503388
    L32R    a13, lit_5036ec
    memw
    l32i.n  a13, a13, 0
    memw
.Lb_51bb95:
    l32i.n  a10, a2, 0
    l32i.n  a2, a3, 16
    mov.n   a11, a2
    call8   wmi_fill_channel_list
    mov.n   a10, a3
    movi.n  a11, 14
    l8ui    a12, a2, 1
    l32i    a8, a4, 0x250
    slli    a12, a12, 1
    addi.n  a12, a12, 4
    callx8  a8
    retw.n
    .size wmi_get_channel_list, . - wmi_get_channel_list

# ---- wmi_event_backlog_low  (code 0x91bbb4, data view 0x51bbb4, 23 bytes)
#      module -; name confidence low; callers=1
    .section .text.o51bbb4, "ax", @progbits
    .balign 4
    .global wmi_event_backlog_low
    .type wmi_event_backlog_low, @function
wmi_event_backlog_low:
    entry   a1, 32
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x254
    callx8  a8
    bgei    a10, 2, .Lb_51bbc7
    movi.n  a2, 1
    retw.n
.Lb_51bbc7:
    movi.n  a2, 0
    retw.n
    .size wmi_event_backlog_low, . - wmi_event_backlog_low

# ---- wmi_data_return_buffers  (code 0x91bbcc, data view 0x51bbcc, 54 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51bbcc, "ax", @progbits
    .balign 4
    .global wmi_data_return_buffers
    .type wmi_data_return_buffers, @function
wmi_data_return_buffers:
    entry   a1, 32
    l16ui   a11, a2, 8
    l32i.n  a10, a2, 4
    L32R    a4, lit_5031e8
    addi    a10, a10, -6
    s32i.n  a10, a2, 4
    l32i.n  a8, a4, 56
    addi.n  a11, a11, 6
    callx8  a8
    l32i.n  a5, a2, 0
    beqz.n  a5, .Lb_51bbf6
.Lb_51bbe7:
    l32i.n  a10, a5, 4
    l32i.n  a8, a4, 56
    l16ui   a11, a5, 8
    callx8  a8
    l32i.n  a5, a5, 0
    bnez    a5, .Lb_51bbe7
.Lb_51bbf6:
    mov.n   a10, a3
    l32i    a8, a4, 0x1f8
    mov.n   a11, a2
    callx8  a8
    retw.n
    .size wmi_data_return_buffers, . - wmi_data_return_buffers

# ---- wmi_data_send_done  (code 0x91bcb4, data view 0x51bcb4, 15 bytes)  found by: pointer in data
    .section .text.o51bcb4, "ax", @progbits
    .balign 4
    .global wmi_data_send_done
    .type wmi_data_send_done, @function
wmi_data_send_done:
    entry   a1, 32
    L32R    a10, lit_5036e8
    mov.n   a11, a3
    l32i.n  a10, a10, 4
    call8   txrx_free_htc_rxchain
    retw.n
    .size wmi_data_send_done, . - wmi_data_send_done

# ---- wmi_free_data_rx_chain  (code 0x91bd84, data view 0x51bd84, 35 bytes)  found by: pointer in data
#      module -; name confidence medium; callers=2; cmnos dispatch slot 0x320 (live dump)
    .section .text.o51bd84, "ax", @progbits
    .balign 4
    .global wmi_free_data_rx_chain
    .type wmi_free_data_rx_chain, @function
wmi_free_data_rx_chain:
    entry   a1, 32
    mov.n   a11, a2
    bnez.n  a2, .Lb_51bd9d
    L32R    a10, lit_50339c
    L32R    a9, lit_50370c
    L32R    a8, lit_503710
    memw
    l32i    a8, a8, 84
    memw
.Lb_51bd9d:
    L32R    a10, lit_5036e8
    l32i.n  a10, a10, 4
    call8   txrx_free_htc_rxchain
    retw.n
    .size wmi_free_data_rx_chain, . - wmi_free_data_rx_chain

# ---- wmi_get_roam_table  (code 0x91bde8, data view 0x51bde8, 82 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51bde8, "ax", @progbits
    .balign 4
    .global wmi_get_roam_table
    .type wmi_get_roam_table, @function
wmi_get_roam_table:
    entry   a1, 32
    L32R    a5, lit_5031e8
    movi.n  a10, 3
    l32i    a8, a5, 0x24c
    movi.n  a11, 84
    callx8  a8
    mov.n   a3, a10
    bnez.n  a10, .Lb_51be0d
    L32R    a11, lit_503724
    L32R    a12, lit_503720
    L32R    a10, lit_503728
    memw
    l32i.n  a10, a10, 0
    memw
.Lb_51be0d:
    movi.n  a13, 0
    l32i.n  a10, a2, 0
    l32i.n  a4, a3, 16
    movi.n  a14, 5
    mov.n   a11, a4
    s8i     a14, a4, 2
    s8i     a13, a4, 3
    call8   wmi_fill_roam_table
    mov.n   a10, a3
    L32R    a11, lit_50372c
    l32i    a8, a5, 0x250
    l16ui   a13, a4, 2
    movi.n  a12, 20
    slli    a9, a13, 4
    addi.n  a9, a9, 4
    movnez  a12, a9, a13
    callx8  a8
    retw.n
    .size wmi_get_roam_table, . - wmi_get_roam_table

# ---- wmi_data_ep2_send_done  (code 0x91be3c, data view 0x51be3c, 18 bytes)
#      module -; name confidence low; callers=1
    .section .text.o51be3c, "ax", @progbits
    .balign 4
    .global wmi_data_ep2_send_done
    .type wmi_data_ep2_send_done, @function
wmi_data_ep2_send_done:
    entry   a1, 32
    L32R    a8, lit_5031e8
    mov.n   a11, a2
    l32i    a8, a8, 0x258
    movi.n  a10, 2
    callx8  a8
    retw.n
    .size wmi_data_ep2_send_done, . - wmi_data_ep2_send_done

# ---- wmi_is_dbglog_buffer  (code 0x91be50, data view 0x51be50, 23 bytes)
#      module -; name confidence low; callers=1
    .section .text.o51be50, "ax", @progbits
    .balign 4
    .global wmi_is_dbglog_buffer
    .type wmi_is_dbglog_buffer, @function
wmi_is_dbglog_buffer:
    entry   a1, 32
    L32R    a3, lit_503730
    L32R    a4, lit_503734
    bltu    a2, a3, .Lb_51be63
    bgeu    a2, a4, .Lb_51be63
    movi.n  a2, 1
    retw.n
.Lb_51be63:
    movi.n  a2, 0
    retw.n
    .size wmi_is_dbglog_buffer, . - wmi_is_dbglog_buffer

# ---- wmi_gpio_intr_cb  (code 0x91be68, data view 0x51be68, 24 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o51be68, "ax", @progbits
    .balign 4
    .global wmi_gpio_intr_cb
    .type wmi_gpio_intr_cb, @function
wmi_gpio_intr_cb:
    entry   a1, 32
    L32R    a3, lit_5031e8
    l32i    a8, a3, 0x188
    callx8  a8
    mov.n   a11, a10
    l32i    a8, a3, 0x27c
    mov.n   a10, a2
    callx8  a8
    retw.n
    .size wmi_gpio_intr_cb, . - wmi_gpio_intr_cb

# ---- wmi_gpio_init  (code 0x91be80, data view 0x51be80, 25 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51be80, "ax", @progbits
    .balign 4
    .global wmi_gpio_init
    .type wmi_gpio_init, @function
wmi_gpio_init:
    entry   a1, 32
    L32R    a2, lit_5031e8
    L32R    a10, lit_503738
    l32i    a8, a2, 0x194
    movi.n  a11, 0
    callx8  a8
    l32i    a8, a2, 0x180
    callx8  a8
    retw.n
    .size wmi_gpio_init, . - wmi_gpio_init
