# cm.S - functions of module CM; one section per function (.text.o<stock address>), placed by athwlan.ld

# ---- cm_init  (code 0x928274, data view 0x528274, 118 bytes)  found by: call
#      module CM; name confidence high; dbglog CM_INIT; two timers; triggers 0x1de2
    .section .text.o528274, "ax", @progbits
    .balign 4
    .global cm_init
    .type cm_init, @function
cm_init:
    entry   a1, 32
    L32R    a10, lit_503fa4
    L32R    a11, lit_503fa8
    L32R    a3, lit_5031e8
    L32R    a9, lit_503fac
    L32R    a4, lit_503f9c
    movi.n  a5, 0
    mov.n   a12, a5
    s32i.n  a2, a4, 0
    s32i    a9, a4, 0x108
    s8i     a5, a4, 4
    l32i    a8, a3, 0x140
    s32i    a5, a4, 0x120
    callx8  a8
    L32R    a10, lit_503fb0
    L32R    a11, lit_503fb4
    l32i    a8, a3, 0x140
    movi.n  a12, 0
    callx8  a8
    s8i     a5, a4, 6
    L32R    a10, lit_503fb8
    movi.n  a11, 0
    l32i    a8, a3, 188
    movi    a12, 255
    callx8  a8
    movi.n  a11, 0
    movi.n  a12, 80
    movi    a10, 0x1f0
    l32i    a8, a3, 188
    add.n   a10, a2, a10
    callx8  a8
    L32R    a10, lit_503fbc
    movi.n  a11, 0
    l32i    a8, a3, 188
    movi.n  a12, 6
    callx8  a8
    L32R    a10, lit_503fc4
    l32i    a8, a3, 0x1a8
    L32R    a9, lit_503fc0
    s32i    a9, a4, 0x124
    s32i    a9, a4, 0x128
    callx8  a8
    retw.n
    .size cm_init, . - cm_init

# ---- cm_start_connect  (code 0x9282ec, data view 0x5282ec, 108 bytes)  found by: call
#      module CM; name confidence medium; called by wmi_connect; starts search and the disconnect timer
    .section .text.o5282ec, "ax", @progbits
    .balign 4
    .global cm_start_connect
    .type cm_start_connect, @function
cm_start_connect:
    entry   a1, 48
    L32R    a4, lit_503f9c
    l32i.n  a5, a4, 0
    beqz.n  a3, .Lb_528308
    mov.n   a10, a3
    call8   dc_freq_to_chan_index
    s8i     a10, a1, 0
    mov.n   a11, a1
    movi.n  a10, 4
    call8   dc_set_param
    call8   dc_chan_list_build_default
.Lb_528308:
    l32i.n  a8, a2, 48
    bnei    a8, 1, .Lb_528312
    mov.n   a10, a5
    call8   wlan_wep_static_key_clear
.Lb_528312:
    movi.n  a10, 0
    movi.n  a11, 0
    call8   ro_set_periodic_search_mode
    movi.n  a10, 0
    movi.n  a11, 1
    call8   ro_set_periodic_search_mode
    movi.n  a10, 1
    movi.n  a11, 1
    call8   ro_set_periodic_search_mode
    l32i    a9, a4, 0x120
    L32R    a10, lit_503fc8
    bbci    a9, 0, .Lb_528333
    j       .Lb_528336
.Lb_528333:
    movi    a10, 0x40f
.Lb_528336:
    call8   cm_initiate_handoff
    L32R    a3, lit_5031e8
    L32R    a2, lit_503fa4
    l32i    a8, a3, 0x138
    mov.n   a10, a2
    callx8  a8
    l32i    a11, a4, 0x108
    beqz.n  a11, .Lb_528356
    mov.n   a10, a2
    l32i    a8, a3, 0x134
    movi.n  a12, 0
    callx8  a8
.Lb_528356:
    retw.n
    .size cm_start_connect, . - cm_start_connect

# ---- cm_initiate_handoff  (code 0x928358, data view 0x528358, 89 bytes)  found by: call
#      module CM; name confidence high; dbglog
    .section .text.o528358, "ax", @progbits
    .balign 4
    .global cm_initiate_handoff
    .type cm_initiate_handoff, @function
cm_initiate_handoff:
    entry   a1, 32
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x1a8
    L32R    a10, lit_503fcc
    callx8  a8
    L32R    a10, lit_503fd0
    L32R    a14, lit_503fd4
    l8ui    a9, a10, 128
    movi.n  a11, 4
    or      a9, a9, a11
    s8i     a9, a10, 128
    beqz.n  a2, .Lb_528387
    mov.n   a10, a2
    mov.n   a12, a14
    movi.n  a11, 2
    movi.n  a13, 0
    call8   dc_start_search
    retw.n
.Lb_528387:
    mov.n   a11, a14
    movi.n  a10, 3
    movi.n  a12, 0
    call8   ro_refresh_roam_table
    movi.n  a11, 1
    beqz.n  a10, .Lb_52839b
    movi.n  a12, 24
    beq     a10, a12, .Lb_52839b
    movi.n  a11, 0
.Lb_52839b:
    bnez.n  a11, .Lb_5283af
    L32R    a15, lit_5032e0
    L32R    a14, lit_503888
    L32R    a13, lit_50388c
    memw
    l32i    a13, a13, 116
    memw
.Lb_5283af:
    retw.n
    .size cm_initiate_handoff, . - cm_initiate_handoff

# ---- cm_initiate_handoff_cb  (code 0x9283b4, data view 0x5283b4, 24 bytes)  found by: pointer in data
#      module CM; name confidence high; dbglog
    .section .text.o5283b4, "ax", @progbits
    .balign 4
    .global cm_initiate_handoff_cb
    .type cm_initiate_handoff_cb, @function
cm_initiate_handoff_cb:
    entry   a1, 32
    L32R    a8, lit_5031e8
    L32R    a10, lit_503fd8
    l32i    a8, a8, 0x1ac
    mov.n   a11, a3
    callx8  a8
    bnez.n  a3, .Lb_5283ca
    call8   cm_select_and_connect
.Lb_5283ca:
    retw.n
    .size cm_initiate_handoff_cb, . - cm_initiate_handoff_cb

# ---- cm_continue_scan_cb  (code 0x9283cc, data view 0x5283cc, 33 bytes)  found by: pointer in data
#      module CM; name confidence high; dbglog
    .section .text.o5283cc, "ax", @progbits
    .balign 4
    .global cm_continue_scan_cb
    .type cm_continue_scan_cb, @function
cm_continue_scan_cb:
    entry   a1, 32
    L32R    a8, lit_5031e8
    L32R    a10, lit_503fdc
    l32i    a8, a8, 0x1ac
    mov.n   a11, a3
    callx8  a8
    bnez.n  a3, .Lb_5283eb
    L32R    a10, lit_503f9c
    L32R    a11, lit_50329c
    l32i    a10, a10, 0x164
    call8   cm_handoff_source
.Lb_5283eb:
    retw.n
    .size cm_continue_scan_cb, . - cm_continue_scan_cb

# ---- cm_select_and_connect  (code 0x9283f0, data view 0x5283f0, 189 bytes)  found by: call
#      module CM; name confidence medium; picks the best candidate and calls cm_connect_request
    .section .text.o5283f0, "ax", @progbits
    .balign 4
    .global cm_select_and_connect
    .type cm_select_and_connect, @function
cm_select_and_connect:
    entry   a1, 32
    movi.n  a10, 0
    L32R    a4, lit_503f9c
    movi.n  a11, 0
    l32i.n  a4, a4, 0
    call8   ro_set_periodic_search_mode
    L32R    a3, lit_503fe0
    l8ui    a8, a3, 168
    movi.n  a5, 4
    or      a8, a8, a5
    s8i     a8, a3, 168
    call8   ro_select_best
    call8   cm_connect_request
    mov.n   a2, a10
    bnez.n  a10, .Lb_528432
    call8   btcoex_scan_gate
    beqi    a10, 2, .Lb_528424
    movi.n  a10, 1
    movi.n  a11, 2
    call8   ro_set_periodic_search_mode
.Lb_528424:
    l8ui    a9, a3, 168
    movi    a10, 251
    and     a9, a9, a10
    s8i     a9, a3, 168
    retw.n
.Lb_528432:
    bnei    a10, 1, .Lb_528483
    movi    a11, 0x170
    add.n   a11, a4, a11
    l8ui    a12, a11, 128
    L32R    a4, lit_5031e8
    beqz    a12, .Lb_528485
    l32i    a12, a11, 164
    bbci    a12, 1, .Lb_528485
    movi.n  a10, 2
    or      a12, a12, a5
    s32i    a12, a11, 164
    call8   dc_pick_start_channel
    bnez    a10, .Lb_52849d
    movi.n  a11, 0
    movi.n  a12, 0
    movi.n  a13, 0
    movi.n  a14, 0
    movi.n  a10, 1
    l32i    a8, a4, 0x2a4
    s32i    a10, a3, 180
    callx8  a8
    movi.n  a10, 1
    call8   btcoex_wlan_state
    retw.n
.Lb_528471:
    movi    a10, 0x140
    movi    a11, 1
    call8   cm_set_handoff_triggers
    movi    a10, 0
    movi    a11, 6
    call8   ro_set_periodic_search_mode
.Lb_528483:
    retw.n
.Lb_528485:
    l32i    a9, a3, 80
    bnez    a9, .Lb_528471
    movi.n  a10, 1
    movi.n  a11, 0
    movi.n  a12, 0
    movi.n  a13, 0
    l32i    a8, a4, 0x2a4
    movi.n  a14, 0
    callx8  a8
    retw.n
.Lb_52849d:
    movi.n  a11, 0
    L32R    a13, lit_503fe4
    mov.n   a14, a10
    mov.n   a12, a13
    call8   co_start_op
    mov.n   a2, a10
    retw.n
    .size cm_select_and_connect, . - cm_select_and_connect

# ---- cm_connect_request  (code 0x928524, data view 0x528524, 145 bytes)  found by: call
#      module CM; name confidence high; dbglog on the lock-busy path
    .section .text.o528524, "ax", @progbits
    .balign 4
    .global cm_connect_request
    .type cm_connect_request, @function
cm_connect_request:
    entry   a1, 32
    L32R    a4, lit_503f9c
    l32i    a10, a4, 0x164
    l32i.n  a3, a4, 0
    beqz.n  a10, .Lb_52855b
    bne     a2, a10, .Lb_528551
    call8   co_get_cur_channel
    l32i.n  a8, a2, 8
    bne     a8, a10, .Lb_528551
    movi.n  a10, 64
    movi.n  a11, 1
    call8   cm_set_handoff_triggers
    movi.n  a10, 1
    movi.n  a11, 5
    L32R    a12, lit_503fec
    call8   dc_set_beacon_update
    movi.n  a2, 0
    retw.n
.Lb_528551:
    mov.n   a10, a3
    movi    a11, 0x208
    movi.n  a12, 1
    call8   wlan_disconnect
.Lb_52855b:
    beqz.n  a2, .Lb_528596
    l32i    a9, a4, 0x14c
    L32R    a3, lit_5031e8
    addi.n  a9, a9, 1
    l32i    a8, a3, 88
    s32i    a9, a4, 0x14c
    callx8  a8
    s32i    a10, a4, 0x158
    call8   co_get_cur_channel
    l32i.n  a11, a2, 8
    beq     a11, a10, .Lb_52859a
    movi.n  a10, 3
    L32R    a4, lit_503ff0
    mov.n   a12, a2
    mov.n   a11, a4
    call8   co_acquire_lock
    mov.n   a11, a10
    beqz.n  a10, .Lb_5285a5
    l32i    a8, a3, 0x1ac
    L32R    a10, lit_503ff4
    callx8  a8
    movi.n  a2, 1
    retw.n
.Lb_528596:
    movi.n  a2, 1
    retw.n
.Lb_52859a:
    mov.n   a10, a2
    movi.n  a11, 0
    call8   cm_connect_request_cb
.Lb_5285a1:
    movi.n  a2, 24
    retw.n
.Lb_5285a5:
    l32i.n  a10, a2, 8
    movi.n  a11, 0
    mov.n   a12, a4
    mov.n   a13, a4
    mov.n   a14, a2
    call8   co_start_op
    j       .Lb_5285a1
    .size cm_connect_request, . - cm_connect_request

# ---- cm_connect_request_cb  (code 0x9285b8, data view 0x5285b8, 303 bytes)  found by: call, pointer in data
#      module CM; name confidence high; emits CM_CONNECT_REQUEST_CB
    .section .text.o5285b8, "ax", @progbits
    .balign 4
    .global cm_connect_request_cb
    .type cm_connect_request_cb, @function
cm_connect_request_cb:
    entry   a1, 48
    L32R    a7, lit_503f9c
    movi.n  a5, 0
    l32i.n  a4, a7, 0
    bnez.n  a2, .Lb_5285d5
    L32R    a10, lit_503604
    L32R    a9, lit_503ff8
    L32R    a8, lit_503ffc
    memw
    l32i.n  a8, a8, 0
    memw
.Lb_5285d5:
    L32R    a10, lit_504000
    mov.n   a11, a3
    l8ui    a12, a2, 150
    L32R    a8, lit_5031e8
    l8ui    a14, a2, 153
    l8ui    a13, a2, 152
    slli    a14, a14, 24
    slli    a13, a13, 16
    or      a13, a13, a14
    l8ui    a14, a2, 151
    l32i    a8, a8, 0x1b0
    slli    a14, a14, 8
    or      a12, a12, a14
    or      a12, a12, a13
    callx8  a8
    call8   co_release_lock
    bnez    a3, .Lb_528666
    movi.n  a10, 0
    mov.n   a11, a1
    call8   dc_get_param
    l32i    a9, a7, 0x120
    l32i    a15, a4, 0x18c
    movi    a10, 0x1f0
    bnei    a15, 1, .Lb_528668
    bbsi    a9, 0, .Lb_528668
    l32i.n  a11, a1, 0
    add.n   a6, a4, a10
    bbsi    a11, 14, .Lb_52866a
    mov.n   a10, a4
    mov.n   a11, a2
    mov.n   a13, a6
    movi.n  a14, 0
    movi.n  a15, 0
    movi    a12, 148
    add.n   a12, a2, a12
    call8   mgmt_send_probe_req
    l32i    a9, a7, 0x120
    j       .Lb_52866a
.Lb_52863c:
    mov.n   a5, a10
.Lb_52863e:
    movi.n  a10, 4
    l8ui    a13, a11, 160
    movi.n  a14, 8
    or      a13, a13, a14
    s8i     a13, a11, 160
    call8   btcoex_wlan_state
    beqz    a3, .Lb_5286d6
    l8ui    a15, a7, 4
    beqz    a15, .Lb_5286d6
    mov.n   a10, a4
    mov.n   a11, a2
    mov.n   a12, a6
    mov.n   a13, a3
    mov.n   a14, a5
    movi.n  a15, 0
    call8   wlan_join_bss
.Lb_528666:
    retw.n
.Lb_528668:
    add.n   a6, a4, a10
.Lb_52866a:
    L32R    a10, lit_503fbc
    L32R    a11, lit_504004
    bbci    a9, 1, .Lb_5286a6
    l32i    a8, a11, 96
    movi.n  a3, 0
    bbci    a8, 2, .Lb_52863e
    l8ui    a9, a11, 132
    movi.n  a3, 1
    bnez    a9, .Lb_5286d1
    l8ui    a12, a11, 133
    bnez    a12, .Lb_5286d1
    l8ui    a13, a11, 134
    bnez    a13, .Lb_5286d1
    l8ui    a14, a11, 135
    bnez.n  a14, .Lb_5286d1
    l8ui    a15, a11, 136
    bnez.n  a15, .Lb_5286d1
    l8ui    a8, a11, 137
    bnez.n  a8, .Lb_5286d1
    movi    a5, 148
    add.n   a5, a2, a5
    j       .Lb_52863e
.Lb_5286a6:
    l8ui    a8, a11, 132
    movi.n  a3, 1
    bnez    a8, .Lb_52863c
    l8ui    a9, a11, 133
    bnez    a9, .Lb_52863c
    l8ui    a12, a11, 134
    bnez    a12, .Lb_52863c
    l8ui    a13, a11, 135
    bnez    a13, .Lb_52863c
    l8ui    a14, a11, 136
    bnez    a14, .Lb_52863c
    l8ui    a15, a11, 137
    bnez    a15, .Lb_52863c
    movi.n  a3, 0
    j       .Lb_52863e
.Lb_5286d1:
    mov.n   a5, a10
    j       .Lb_52863e
.Lb_5286d6:
    mov.n   a10, a4
    mov.n   a11, a2
    mov.n   a12, a6
    mov.n   a13, a3
    mov.n   a14, a5
    movi.n  a15, 1
    call8   wlan_join_bss
    retw.n
    .size cm_connect_request_cb, . - cm_connect_request_cb

# ---- cm_connect_event  (code 0x9286e8, data view 0x5286e8, 365 bytes)  found by: call
#      module CM; name confidence high; dbglog
    .section .text.o5286e8, "ax", @progbits
    .balign 4
    .global cm_connect_event
    .type cm_connect_event, @function
cm_connect_event:
    entry   a1, 80
    L32R    a10, lit_504008
    s32i    a4, a1, 36
    s32i    a3, a1, 32
    L32R    a7, lit_5031e8
    s32i    a5, a1, 20
    s32i.n  a6, a1, 24
    L32R    a5, lit_503f9c
    l32i.n  a6, a2, 8
    l32i    a8, a7, 0x1b0
    l32i.n  a3, a1, 36
    s32i.n  a6, a1, 28
    l32i.n  a5, a5, 0
    l32i.n  a6, a1, 32
    mov.n   a12, a3
    mov.n   a11, a6
    callx8  a8
    L32R    a10, lit_503f9c
    l32i    a9, a10, 0x150
    l32i    a8, a7, 88
    addi.n  a9, a9, 1
    s32i    a9, a10, 0x150
    callx8  a8
    l32i    a8, a7, 0x138
    movi    a12, 243
    movi.n  a13, 1
    L32R    a15, lit_503f9c
    L32R    a11, lit_503fd0
    s32i    a2, a15, 0x164
    l8ui    a9, a11, 128
    l32i    a14, a15, 0x158
    or      a9, a9, a13
    sub     a14, a10, a14
    s32i    a14, a15, 0x15c
    s8i     a9, a11, 128
    addi    a10, a11, 44
    and     a9, a9, a12
    s8i     a9, a11, 128
    callx8  a8
    movi.n  a10, 0
    movi.n  a11, 1
    call8   ro_set_periodic_search_mode
    movi.n  a10, 1
    movi.n  a11, 1
    call8   ro_set_periodic_search_mode
    L32R    a10, lit_503fbc
    movi.n  a12, 6
    l32i    a8, a7, 192
    movi    a4, 148
    add.n   a4, a2, a4
    mov.n   a11, a4
    callx8  a8
    movi.n  a12, 6
    l32i    a8, a7, 192
    l32i.n  a9, a1, 28
    mov.n   a10, a1
    l16ui   a9, a9, 0
    s8i     a9, a10, 0
    srli    a11, a9, 8
    s8i     a11, a10, 1
    addi.n  a10, a1, 2
    mov.n   a11, a4
    callx8  a8
    l32i.n  a13, a1, 20
    l32i    a8, a7, 0x2a0
    l32i.n  a9, a1, 24
    s16i    a6, a1, 8
    L32R    a10, lit_503f9c
    s16i    a3, a1, 10
    l32i    a12, a5, 0x214
    s32i.n  a12, a1, 12
    movi    a3, 0x170
    add.n   a3, a5, a3
    L32R    a12, lit_503fb8
    l8ui    a10, a10, 6
    l8ui    a11, a2, 97
    s8i     a9, a1, 18
    s8i     a10, a1, 17
    s8i     a11, a1, 16
    mov.n   a10, a1
    addi    a11, a2, 98
    callx8  a8
    l32i.n  a10, a2, 8
    call8   wlan_freq_to_chan
    mov.n   a11, a4
    mov.n   a12, a10
    movi.n  a13, 1
    mov.n   a10, a5
    extui   a12, a12, 0, 16
    call8   ccx_note_prev_ap
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i.n  a8, a8, 56
    callx8  a8
    l8ui    a9, a3, 128
    beqz    a9, .Lb_528839
    l32i    a10, a3, 164
    bbci    a10, 0, .Lb_528839
    l16ui   a11, a2, 26
    bbci    a11, 8, .Lb_52880e
    l32i.n  a12, a2, 8
    l16ui   a12, a12, 4
    extui   a12, a12, 0, 2
    bnez.n  a12, .Lb_52880e
    movi.n  a10, 2
    movi.n  a11, 1
    l8ui    a13, a2, 24
    movi.n  a14, 32
    or      a13, a13, a14
    s8i     a13, a2, 24
    call8   pm_set_my_beacon_policy
.Lb_52880e:
    l32i    a15, a3, 172
    addi    a15, a15, -2
    bltui   a15, 4, .Lb_528853
    movi.n  a10, 2
    call8   btcoex_wlan_state
    mov.n   a10, a2
    movi.n  a11, 15
    movi.n  a12, 0
    call8   ro_update_connection_state_metric
    movi    a10, 0x140
    movi.n  a11, 1
    call8   cm_set_handoff_triggers
    movi.n  a10, 1
    movi.n  a11, 5
    L32R    a12, lit_50400c
    call8   dc_set_beacon_update
    retw.n
.Lb_528839:
    movi.n  a10, 2
    call8   btcoex_wlan_state
    movi    a10, 0x140
    movi.n  a11, 0
    call8   cm_set_handoff_triggers
    call8   btcoex_scan_gate
    beqi    a10, 2, .Lb_528853
    movi.n  a10, 1
    movi.n  a11, 2
    call8   ro_set_periodic_search_mode
.Lb_528853:
    retw.n
    .size cm_connect_event, . - cm_connect_event

# ---- cm_reconnect  (code 0x928904, data view 0x528904, 131 bytes)  found by: call
#      module CM; name confidence medium; re-search or disconnect with 0x408
    .section .text.o528904, "ax", @progbits
    .balign 4
    .global cm_reconnect
    .type cm_reconnect, @function
cm_reconnect:
    entry   a1, 32
    L32R    a8, lit_503fd0
    L32R    a4, lit_503f9c
    l8ui    a8, a8, 128
    l32i.n  a10, a4, 0
    bbci    a8, 0, .Lb_528937
    l32i    a11, a10, 0x18c
    l8ui    a9, a4, 4
    bnei    a11, 1, .Lb_528967
    bnez    a9, .Lb_52897d
    addmi   a12, a10, 0x200
    l16ui   a12, a12, 104
    extui   a12, a12, 10, 1
    bnez    a12, .Lb_52897d
    movi    a11, 0x408
    movi.n  a12, 1
    call8   wlan_disconnect
    retw.n
.Lb_528937:
    l32i    a13, a4, 0x120
    L32R    a10, lit_503fc8
    bbci    a13, 0, .Lb_528943
    j       .Lb_528945
.Lb_528943:
    movi.n  a10, 0
.Lb_528945:
    call8   cm_initiate_handoff
    L32R    a3, lit_5031e8
    L32R    a2, lit_503fa4
    l32i    a8, a3, 0x138
    mov.n   a10, a2
    callx8  a8
    l32i    a11, a4, 0x108
    beqz.n  a11, .Lb_528965
    mov.n   a10, a2
    l32i    a8, a3, 0x134
    movi.n  a12, 0
    callx8  a8
.Lb_528965:
    retw.n
.Lb_528967:
    bnez.n  a9, .Lb_528973
    movi    a11, 0x408
    movi.n  a12, 1
    call8   wlan_disconnect
    retw.n
.Lb_528973:
    movi    a11, 0x408
    movi.n  a12, 0
    call8   wlan_disconnect
    retw.n
.Lb_52897d:
    movi    a11, 0x408
    movi.n  a12, 0
    call8   wlan_disconnect
    retw.n
    .size cm_reconnect, . - cm_reconnect

# ---- cm_disconnect  (code 0x928988, data view 0x528988, 172 bytes)  found by: call
#      module CM; name confidence medium; host disconnect path
    .section .text.o528988, "ax", @progbits
    .balign 4
    .global cm_disconnect
    .type cm_disconnect, @function
cm_disconnect:
    entry   a1, 48
    L32R    a5, lit_503f9c
    movi.n  a10, 1
    l32i.n  a4, a5, 0
    call8   btcoex_wlan_state
    L32R    a3, lit_5031e8
    l32i    a8, a3, 0x138
    L32R    a10, lit_503fa4
    callx8  a8
    call8   co_cancel_op
    call8   dc_beacon_update_pending
    beqz.n  a10, .Lb_5289ae
    movi.n  a10, 16
    call8   dc_beacon_update_complete
.Lb_5289ae:
    L32R    a11, lit_503fd0
    l8ui    a11, a11, 128
    movi.n  a10, 9
    bnone   a10, a11, .Lb_5289c5
    mov.n   a10, a4
    movi.n  a11, 3
    movi.n  a12, 1
    call8   wlan_disconnect
    j       .Lb_528a00
.Lb_5289c5:
    mov.n   a10, a4
    movi.n  a11, 0
    mov.n   a12, a2
    call8   wlan_profile_clear_wep
    L32R    a10, lit_503fbc
    movi.n  a11, 0
    l32i    a8, a3, 188
    movi.n  a12, 6
    callx8  a8
    movi.n  a11, 0
    movi.n  a12, 0
    movi.n  a13, 0
    movi.n  a14, 0
    movi.n  a10, 3
    l32i    a8, a3, 0x2a4
    s32i    a10, a5, 0x16c
    callx8  a8
    movi.n  a10, 0
    call8   dc_clear_probed_ssid
    call8   ro_clear_roam_table
    movi.n  a10, -1
    call8   ro_delete_bad_ap
    movi.n  a10, 1
    call8   btcoex_wlan_state
.Lb_528a00:
    L32R    a10, lit_503fb8
    movi    a12, 255
    movi.n  a11, 0
    l32i    a8, a3, 188
    s8i     a11, a5, 6
    callx8  a8
    movi.n  a10, 8
    call8   dc_chan_class_clear
    movi.n  a10, 8
    mov.n   a11, a1
    call8   dc_get_param
    l32i    a8, a3, 0x238
    l32i.n  a10, a1, 0
    callx8  a8
    beqz.n  a10, .Lb_528a32
    movi.n  a10, 1
    addi.n  a11, a1, 4
    s32i.n  a10, a1, 4
    movi.n  a10, 9
    call8   dc_set_param
.Lb_528a32:
    retw.n
    .size cm_disconnect, . - cm_disconnect

# ---- cm_disconnect_event  (code 0x928a34, data view 0x528a34, 611 bytes)  found by: call
#      module CM; name confidence high; dbglog and string
    .section .text.o528a34, "ax", @progbits
    .balign 4
    .global cm_disconnect_event
    .type cm_disconnect_event, @function
cm_disconnect_event:
    entry   a1, 64
    extui   a7, a6, 0, 16
    mov.n   a9, a5
    mov.n   a11, a4
    s32i.n  a11, a1, 16
    s32i.n  a9, a1, 12
    L32R    a4, lit_503f9c
    movi.n  a5, 0
    s8i     a5, a1, 0
    l32i.n  a10, a2, 8
    l32i.n  a4, a4, 0
    bnez.n  a10, .Lb_528a61
    L32R    a11, lit_50331c
    L32R    a9, lit_50337c
    L32R    a8, lit_504018
    memw
    l32i.n  a8, a8, 0
    memw
.Lb_528a61:
    call8   wlan_freq_to_chan
    movi.n  a13, 0
    extui   a12, a10, 0, 16
    movi    a6, 148
    mov.n   a10, a4
    add.n   a6, a2, a6
    mov.n   a11, a6
    call8   ccx_note_prev_ap
    L32R    a5, lit_5031e8
    L32R    a8, lit_503fbc
    s32i.n  a6, a1, 8
    bnei    a3, 3, .Lb_528a8c
    movi.n  a11, 0
    mov.n   a10, a8
    l32i    a8, a5, 188
    movi.n  a12, 6
    callx8  a8
.Lb_528a8c:
    L32R    a6, lit_50401c
    l32i    a10, a6, 116
    l32i    a9, a6, 112
    bany    a9, a10, .Lb_528a9f
    movi.n  a10, 0
    movi.n  a11, 1
    call8   cm_set_handoff_triggers
.Lb_528a9f:
    L32R    a10, lit_504020
    mov.n   a11, a3
    l32i    a8, a5, 0x1b0
    mov.n   a12, a7
    callx8  a8
    L32R    a12, lit_503f9c
    l32i    a11, a12, 0x154
    addi.n  a11, a11, 1
    s32i    a11, a12, 0x154
    l8ui    a10, a2, 148
    movi.n  a9, 0
    bnez.n  a10, .Lb_528ae5
    l8ui    a12, a2, 149
    bnez.n  a12, .Lb_528ae5
    l8ui    a13, a2, 150
    bnez.n  a13, .Lb_528ae5
    l8ui    a14, a2, 151
    bnez.n  a14, .Lb_528ae5
    l8ui    a15, a2, 152
    bnez.n  a15, .Lb_528ae5
    l8ui    a8, a2, 153
    bnez.n  a8, .Lb_528ae5
    L32R    a10, lit_504024
    l32i    a8, a5, 0x104
    L32R    a11, lit_504028
    callx8  a8
    retw.n
.Lb_528ae5:
    l8ui    a10, a6, 172
    s32i.n  a9, a1, 4
    bbci    a10, 0, .Lb_528b1f
    L32R    a10, lit_503fa4
    l32i    a8, a5, 0x138
    s32i.n  a10, a1, 20
    callx8  a8
    l32i    a11, a6, 84
    beqz.n  a11, .Lb_528b07
    l32i.n  a10, a1, 20
    l32i    a8, a5, 0x134
    movi.n  a12, 0
    callx8  a8
.Lb_528b07:
    l32i    a9, a6, 176
    beq     a9, a2, .Lb_528b1f
    mov.n   a12, a3
    mov.n   a13, a7
    L32R    a10, lit_50402c
    l32i    a8, a5, 0x104
    L32R    a11, lit_504028
    callx8  a8
    retw.n
.Lb_528b1f:
    movi.n  a10, 1
    call8   btcoex_wlan_state
    call8   ro_sq_disable_threshold
    call8   ro_bmiss_clear
    l32i    a10, a6, 84
    movi.n  a12, 11
    beqz.n  a10, .Lb_528b3a
    beqi    a3, 1, .Lb_528b3a
    beqi    a3, 3, .Lb_528b3a
    bne     a3, a12, .Lb_528b77
.Lb_528b3a:
    mov.n   a10, a4
    call8   ccx_prev_ap_forget
    bnei    a3, 4, .Lb_528b51
    l32i    a11, a6, 184
    movi    a12, 0x408
    bne     a11, a12, .Lb_528b51
    l32i    a13, a6, 180
    beqi    a13, 1, .Lb_528b77
.Lb_528b51:
    beqi    a3, 2, .Lb_528b57
    bnei    a3, 4, .Lb_528b64
.Lb_528b57:
    L32R    a10, lit_503fbc
    movi.n  a11, 0
    l32i    a8, a5, 188
    movi.n  a12, 6
    callx8  a8
.Lb_528b64:
    l32i.n  a13, a1, 12
    mov.n   a10, a3
    l32i.n  a11, a1, 8
    mov.n   a14, a7
    l32i.n  a12, a1, 16
    l32i    a8, a5, 0x2a4
    extui   a12, a12, 0, 8
    callx8  a8
.Lb_528b77:
    l8ui    a13, a6, 172
    s32i    a3, a6, 184
    bbci    a13, 0, .Lb_528b96
    l8ui    a12, a2, 24
    bbci    a12, 5, .Lb_528b96
    movi.n  a10, 1
    movi.n  a11, 1
    movi    a14, 223
    and     a14, a12, a14
    s8i     a14, a2, 24
    call8   pm_set_my_beacon_policy
.Lb_528b96:
    L32R    a15, lit_504030
    add.n   a15, a7, a15
    extui   a15, a15, 0, 16
    bltui   a15, 2, .Lb_528bae
    movi.n  a8, 13
    beq     a7, a8, .Lb_528bae
    beqi    a7, 12, .Lb_528bae
    movi.n  a9, 23
    bne     a7, a9, .Lb_528bb5
.Lb_528bae:
    movi.n  a10, -1
    l32i.n  a11, a1, 8
    call8   ro_add_bad_ap
.Lb_528bb5:
    movi    a7, 0x408
    beqi    a3, 1, .Lb_528bda
    addi    a10, a3, -3
    beqz    a10, .Lb_528c85
    beqi    a3, 12, .Lb_528bda
    beqi    a3, 5, .Lb_528bda
    beqi    a3, 6, .Lb_528bda
    movi    a9, 0x170
    add.n   a9, a4, a9
    l8ui    a11, a9, 128
    beqz.n  a11, .Lb_528be4
    l32i    a10, a4, 0x214
    bbci    a10, 1, .Lb_528be4
.Lb_528bda:
    addi    a11, a3, -3
    beqz    a11, .Lb_528c85
    movi.n  a12, 1
    s32i.n  a12, a1, 4
.Lb_528be4:
    l32i    a13, a4, 0x230
    beqz.n  a13, .Lb_528c01
    L32R    a11, lit_503fbc
    movi.n  a12, 6
    movi    a10, 0x234
    l32i    a8, a5, 200
    add.n   a10, a4, a10
    callx8  a8
    beqz.n  a10, .Lb_528c01
    bne     a3, a7, .Lb_528c01
    call8   ro_clear_roam_table
.Lb_528c01:
    addi    a11, a3, -4
    bltui   a11, 2, .Lb_528c10
    beq     a3, a7, .Lb_528c10
    beqi    a3, 12, .Lb_528c10
    bnei    a3, 6, .Lb_528c3f
.Lb_528c10:
    l32i.n  a12, a1, 4
    bnez.n  a12, .Lb_528c1d
    mov.n   a10, a2
    movi.n  a11, -7
    movi.n  a12, 1
    call8   ro_update_connection_state_metric
.Lb_528c1d:
    call8   co_cancel_op
    bne     a3, a7, .Lb_528c31
    mov.n   a10, a2
    L32R    a11, lit_503438
    call8   cm_handoff_source
    j       .Lb_528c4d
    .byte 0, 0, 0    # 3 zero bytes, never executed
.Lb_528c31:
    mov.n   a10, a2
    movi    a11, 128
    call8   cm_handoff_source
    j       .Lb_528c4d
    .byte 0, 0, 0    # 3 zero bytes, never executed
.Lb_528c3f:
    movi.n  a10, 0
    movi.n  a11, 1
    call8   ro_set_periodic_search_mode
    movi.n  a10, 1
    movi.n  a11, 1
    call8   ro_set_periodic_search_mode
.Lb_528c4d:
    movi.n  a10, 3
    mov.n   a11, a1
    l8ui    a13, a6, 172
    movi    a14, 242
    and     a13, a13, a14
    s8i     a13, a6, 172
    call8   dc_get_param
    movi.n  a15, 11
    bne     a3, a15, .Lb_528c73
    l8ui    a8, a1, 0
    movi.n  a9, 8
    bnone   a8, a9, .Lb_528c73
    l32i    a10, a6, 108
    bbsi    a10, 0, .Lb_528c83
.Lb_528c73:
    l32i.n  a11, a1, 4
    beqz.n  a11, .Lb_528c7c
    mov.n   a10, a2
    call8   ro_remove_bss
.Lb_528c7c:
    movi.n  a12, 0
    s32i    a12, a6, 176
    retw.n
.Lb_528c83:
    retw.n
.Lb_528c85:
    call8   ro_clear_roam_table
    movi.n  a10, -1
    call8   ro_delete_bad_ap
    movi.n  a10, 0
    movi.n  a11, 0
    call8   ro_set_periodic_search_mode
    j       .Lb_528be4
    .size cm_disconnect_event, . - cm_disconnect_event

# ---- cm_set_handoff_triggers  (code 0x928d48, data view 0x528d48, 110 bytes)  found by: call
#      module CM; name confidence high; dbglog
    .section .text.o528d48, "ax", @progbits
    .balign 4
    .global cm_set_handoff_triggers
    .type cm_set_handoff_triggers, @function
cm_set_handoff_triggers:
    entry   a1, 32
    L32R    a10, lit_504038
    L32R    a8, lit_5031e8
    mov.n   a11, a2
    l32i    a8, a8, 0x1b0
    mov.n   a12, a3
    callx8  a8
    L32R    a7, lit_50328c
    movi    a10, 0x100
    movi    a8, 0xfffffebf
    L32R    a6, lit_503f9c
    movi.n  a4, 64
    l32i    a5, a6, 0x124
    and     a4, a2, a4
    and     a5, a5, a8
    or      a5, a2, a5
    beqz.n  a3, .Lb_528d94
    bnone   a2, a10, .Lb_528d7d
    call8   ro_sq_enable_threshold
.Lb_528d7d:
    beqz.n  a4, .Lb_528d89
    l32i.n  a8, a7, 0
    l32i    a8, a8, 132
    movi.n  a10, 64
    callx8  a8
.Lb_528d89:
    l32i    a9, a6, 0x128
    or      a9, a9, a5
    s32i    a9, a6, 0x128
    retw.n
.Lb_528d94:
    l32i    a11, a6, 0x128
    movi.n  a12, -1
    xor     a12, a5, a12
    and     a11, a11, a12
    s32i    a11, a6, 0x128
    bnone   a2, a10, .Lb_528da8
    call8   ro_sq_disable_threshold
.Lb_528da8:
    beqz.n  a4, .Lb_528db4
    l32i.n  a8, a7, 0
    l32i    a8, a8, 128
    movi.n  a10, 64
    callx8  a8
.Lb_528db4:
    retw.n
    .size cm_set_handoff_triggers, . - cm_set_handoff_triggers

# ---- cm_handoff_source  (code 0x928db8, data view 0x528db8, 83 bytes)  found by: call
#      module CM; name confidence high; dbglog
    .section .text.o528db8, "ax", @progbits
    .balign 4
    .global cm_handoff_source
    .type cm_handoff_source, @function
cm_handoff_source:
    entry   a1, 32
    L32R    a2, lit_503f9c
    l32i    a8, a2, 0x124
    l32i.n  a4, a2, 0
    and     a12, a8, a3
    bany    a8, a3, .Lb_528dda
    bnei    a3, 64, .Lb_528e09
    call8   co_cancel_op
    mov.n   a10, a4
    movi.n  a11, 2
    movi.n  a12, 1
    call8   wlan_disconnect
    retw.n
.Lb_528dda:
    l32i    a9, a2, 0x128
    bnone   a9, a12, .Lb_528e09
    L32R    a4, lit_5031e8
    L32R    a10, lit_50403c
    l32i    a8, a4, 0x1b0
    mov.n   a11, a3
    callx8  a8
    beqi    a3, 2, .Lb_528e09
    l32i    a10, a2, 0x124
    movi.n  a11, 0
    call8   cm_set_handoff_triggers
    s32i    a3, a2, 0x12c
    L32R    a10, lit_503fb0
    movi.n  a11, 0
    l32i    a8, a4, 0x134
    movi.n  a12, 0
    callx8  a8
.Lb_528e09:
    retw.n
    .size cm_handoff_source, . - cm_handoff_source

# ---- cm_handoff_timeout  (code 0x928e0c, data view 0x528e0c, 100 bytes)  found by: pointer in data
#      module CM; name confidence high; callback of timer 0x510fe0; acts on the source
    .section .text.o528e0c, "ax", @progbits
    .balign 4
    .global cm_handoff_timeout
    .type cm_handoff_timeout, @function
cm_handoff_timeout:
    entry   a1, 32
    L32R    a4, lit_503f9c
    l32i    a2, a4, 0x12c
    l32i.n  a3, a4, 0
    beqi    a2, 64, .Lb_528e26
    beqi    a2, 0x100, .Lb_528e26
    movi    a8, 0x400
    beq     a2, a8, .Lb_528e26
    bnei    a2, 128, .Lb_528e2b
.Lb_528e26:
    movi.n  a10, 0
    call8   cm_initiate_handoff
.Lb_528e2b:
    L32R    a9, lit_50329c
    beq     a2, a9, .Lb_528e34
    bnei    a2, 32, .Lb_528e37
.Lb_528e34:
    call8   cm_select_and_connect
.Lb_528e37:
    L32R    a10, lit_503438
    bne     a2, a10, .Lb_528e66
    l32i    a11, a3, 0x230
    beqz.n  a11, .Lb_528e63
    L32R    a11, lit_503fbc
    movi.n  a12, 6
    L32R    a8, lit_5031e8
    movi    a10, 0x234
    l32i    a8, a8, 200
    add.n   a10, a3, a10
    callx8  a8
    beqz.n  a10, .Lb_528e63
    l32i    a11, a4, 0x120
    L32R    a10, lit_503fc8
    bbci    a11, 0, .Lb_528e68
    j       .Lb_528e6b
.Lb_528e63:
    call8   cm_select_and_connect
.Lb_528e66:
    retw.n
.Lb_528e68:
    movi    a10, 0x40f
.Lb_528e6b:
    call8   cm_initiate_handoff
    retw.n
    .size cm_handoff_timeout, . - cm_handoff_timeout

# ---- cm_param_ptr  (code 0x928e90, data view 0x528e90, 58 bytes)  found by: call
#      module CM; name confidence high; id 0..4 -> address and length
    .section .text.o528e90, "ax", @progbits
    .balign 4
    .global cm_param_ptr
    .type cm_param_ptr, @function
cm_param_ptr:
    entry   a1, 32
    movi.n  a5, 1
    beqz.n  a2, .Lb_528eb2
    beqi    a2, 1, .Lb_528eb8
    movi.n  a5, 4
    beqi    a2, 2, .Lb_528ebe
    beqi    a2, 3, .Lb_528ec4
    beqi    a2, 4, .Lb_528eab
    movi.n  a2, 0
    s32i.n  a2, a3, 0
    retw.n
.Lb_528eab:
    L32R    a2, lit_504044
.Lb_528eae:
    s32i.n  a5, a3, 0
    retw.n
.Lb_528eb2:
    L32R    a2, lit_504048
    j       .Lb_528eae
.Lb_528eb8:
    L32R    a2, lit_50404c
    j       .Lb_528eae
.Lb_528ebe:
    L32R    a2, lit_504050
    j       .Lb_528eae
.Lb_528ec4:
    L32R    a2, lit_504054
    j       .Lb_528eae
    .size cm_param_ptr, . - cm_param_ptr

# ---- cm_get_state_flags  (code 0x928ecc, data view 0x528ecc, 35 bytes)  found by: call
#      module CM; name confidence high; cm[0x160] flags; bit 1 added when on the BSS channel
    .section .text.o528ecc, "ax", @progbits
    .balign 4
    .global cm_get_state_flags
    .type cm_get_state_flags, @function
cm_get_state_flags:
    entry   a1, 32
    L32R    a3, lit_503fd0
    l32i    a8, a3, 132
    l8ui    a2, a3, 128
    beqz.n  a8, .Lb_528eed
    call8   co_get_cur_channel
    l32i    a9, a3, 132
    l32i.n  a9, a9, 8
    movi.n  a8, 2
    bne     a9, a10, .Lb_528eed
    or      a2, a2, a8
    extui   a2, a2, 0, 8
.Lb_528eed:
    retw.n
    .size cm_get_state_flags, . - cm_get_state_flags

# ---- cm_get_cur_bss  (code 0x928ef0, data view 0x528ef0, 11 bytes)  found by: call
#      module CM; name confidence high; returns cm[0x164]
    .section .text.o528ef0, "ax", @progbits
    .balign 4
    .global cm_get_cur_bss
    .type cm_get_cur_bss, @function
cm_get_cur_bss:
    entry   a1, 32
    L32R    a2, lit_503f9c
    l32i    a2, a2, 0x164
    retw.n
    .size cm_get_cur_bss, . - cm_get_cur_bss

# ---- cm_get_home_channel  (code 0x928efc, data view 0x528efc, 19 bytes)  found by: call
#      module CM; name confidence high; cur bss -> +8
    .section .text.o528efc, "ax", @progbits
    .balign 4
    .global cm_get_home_channel
    .type cm_get_home_channel, @function
cm_get_home_channel:
    entry   a1, 32
    L32R    a2, lit_503f9c
    l32i    a2, a2, 0x164
    beqz.n  a2, .Lb_528f0b
    l32i.n  a2, a2, 8
    retw.n
.Lb_528f0b:
    movi.n  a2, 0
    retw.n
    .size cm_get_home_channel, . - cm_get_home_channel
