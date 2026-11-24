# dc.S - functions of module DC; one section per function (.text.o<stock address>), placed by athwlan.ld

# ---- dc_init  (code 0x9250b0, data view 0x5250b0, 281 bytes)  found by: call
#      module DC; name confidence high; dbglog DC_INIT; three timers; defaults
    .section .text.o5250b0, "ax", @progbits
    .balign 4
    .global dc_init
    .type dc_init, @function
dc_init:
    entry   a1, 48
    L32R    a11, lit_503ce8
    movi.n  a12, 0
    L32R    a5, lit_503ce0
    L32R    a7, lit_5031e8
    s32i.n  a2, a5, 0
    l32i    a8, a7, 0x140
    addi.n  a10, a5, 12
    callx8  a8
    L32R    a10, lit_503cec
    L32R    a11, lit_503cf0
    l32i    a8, a7, 0x140
    movi.n  a12, 0
    callx8  a8
    L32R    a10, lit_503cf4
    L32R    a11, lit_503cf8
    l32i    a8, a7, 0x140
    movi.n  a12, 0
    callx8  a8
    mov.n   a11, a1
    movi.n  a10, 20
    movi.n  a3, 0
    movi.n  a9, 50
    s32i    a9, a5, 204
    s32i    a3, a5, 192
    s32i    a3, a5, 200
    s32i    a10, a5, 196
    s32i.n  a3, a1, 0
    movi.n  a10, 1
    call8   dc_set_param
    L32R    a10, lit_503cfc
    movi.n  a11, 0
    l32i    a8, a7, 188
    movi    a12, 0x250
    callx8  a8
    movi.n  a3, 0
    movi.n  a4, 17
    movi.n  a6, 1
    movi.n  a10, 0
    L32R    a9, lit_503d00
    s32i.n  a9, a1, 4
    s32i    a10, a9, 68
    s8i     a6, a9, 59
.Lb_525120:
    extui   a10, a3, 0, 8
    movi.n  a11, 0
    movi.n  a12, 0
    movi.n  a13, 0
    call8   dc_set_probed_ssid
    addi.n  a3, a3, 1
    bne     a3, a4, .Lb_525120
    movi.n  a10, 1
    movi.n  a11, 0
    movi.n  a12, 0
    movi.n  a13, 2
    call8   dc_set_probed_ssid
    addmi   a9, a2, 0x1100
    movi    a10, 255
    movi.n  a4, 0
    l32i.n  a11, a1, 4
    s32i    a4, a5, 212
    s8i     a10, a11, 196
    l32i    a9, a9, 196
    bnei    a9, 3, .Lb_52515a
    movi.n  a9, 3
.Lb_525154:
    s32i    a9, a5, 0x398
    j       .Lb_525173
.Lb_52515a:
    bnei    a9, 2, .Lb_525162
    movi.n  a9, 2
    j       .Lb_525154
.Lb_525162:
    L32R    a13, lit_503c4c
    L32R    a14, lit_5032e0
    L32R    a12, lit_503d04
    memw
    l32i.n  a12, a12, 52
    memw
.Lb_525173:
    call8   dc_chan_list_clear
    movi.n  a10, 0
    l32i    a11, a5, 0x398
    call8   dc_set_reg_domain
    call8   dc_chan_list_build_default
    L32R    a11, lit_5038dc
    l32i.n  a11, a11, 16
    movi.n  a3, 0
    l32i    a11, a11, 0x188
    mov.n   a10, a5
    beqz.n  a11, .Lb_525199
.Lb_52518f:
    s8i     a6, a10, 60
    addi.n  a3, a3, 1
    addi.n  a10, a10, 1
    bltu    a3, a11, .Lb_52518f
.Lb_525199:
    s32i    a4, a5, 0x3cc
    L32R    a10, lit_503d08
    movi.n  a11, 4
    call8   txrx_register_txcomplete_cb
    L32R    a10, lit_503d0c
    L32R    a11, lit_503d10
    movi.n  a12, 0
    movi    a9, 100
    l32i    a8, a7, 0x140
    s32i    a9, a5, 208
    callx8  a8
    L32R    a10, lit_503d14
    movi    a9, 0x7d0
    l32i    a8, a7, 0x1a8
    s32i    a9, a5, 0x3f0
    callx8  a8
    retw.n
    .size dc_init, . - dc_init

# ---- dc_dfs_hold_timeout  (code 0x9251cc, data view 0x5251cc, 65 bytes)  found by: pointer in data
#      module DC; name confidence low; callback of timer 0x510890
    .section .text.o5251cc, "ax", @progbits
    .balign 4
    .global dc_dfs_hold_timeout
    .type dc_dfs_hold_timeout, @function
dc_dfs_hold_timeout:
    entry   a1, 32
    L32R    a6, lit_5038dc
    movi    a4, 0
    l32i    a6, a6, 16
    movi    a8, 0x110
    l32i    a2, a6, 0x188
    L32R    a9, lit_503d18
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopnez a2, .Lb_52520b
    .end transform
    addx2   a7, a4, a4
    addi.n  a4, a4, 1
    addx2   a7, a7, a6
    l16ui   a5, a7, 12
    extui   a4, a4, 0, 8
    extui   a10, a5, 0, 2
    bnez.n  a10, .Lb_525209
    bbci    a5, 6, .Lb_525209
    and     a10, a5, a8
    bne     a10, a8, .Lb_525209
    bbsi    a5, 11, .Lb_525209
    and     a11, a5, a9
    s16i    a11, a7, 12
.Lb_525209:
    nop.n
.Lb_52520b:
    retw.n
    .size dc_dfs_hold_timeout, . - dc_dfs_hold_timeout

# ---- dc_dfs_hold_start  (code 0x925210, data view 0x525210, 124 bytes)  found by: call
#      module DC; name confidence low; arms 0x510890 with dc[0x3f0]
    .section .text.o525210, "ax", @progbits
    .balign 4
    .global dc_dfs_hold_start
    .type dc_dfs_hold_start, @function
dc_dfs_hold_start:
    entry   a1, 32
    L32R    a13, lit_5038dc
    movi.n  a10, 0
    l32i.n  a13, a13, 16
    movi.n  a4, 0
    l32i    a9, a13, 0x188
    movi    a14, 0x110
    beqz.n  a9, .Lb_525265
    L32R    a15, lit_503d1c
    L32R    a2, lit_503d18
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopnez a9, .Lb_525262
    .end transform
    addx2   a12, a10, a10
    addi.n  a10, a10, 1
    addx2   a12, a12, a13
    l16ui   a11, a12, 12
    extui   a10, a10, 0, 8
    extui   a8, a11, 0, 2
    bnez.n  a8, .Lb_525260
    bbci    a11, 6, .Lb_525260
    and     a8, a11, a14
    bne     a8, a14, .Lb_525260
    bbsi    a11, 11, .Lb_525260
    bbci    a11, 12, .Lb_52525a
    movi.n  a4, 1
    and     a9, a11, a15
    s16i    a9, a12, 12
    j       .Lb_525260
.Lb_52525a:
    and     a8, a11, a2
    s16i    a8, a12, 12
.Lb_525260:
    nop.n
.Lb_525262:
    j       .Lb_525267
.Lb_525265:
    movi.n  a4, 0
.Lb_525267:
    L32R    a3, lit_5031e8
    L32R    a2, lit_503d0c
    l32i    a8, a3, 0x138
    mov.n   a10, a2
    callx8  a8
    beqz.n  a4, .Lb_52528a
    L32R    a11, lit_503ce0
    l32i    a11, a11, 0x3f0
    beqi    a11, -1, .Lb_52528a
    mov.n   a10, a2
    l32i    a8, a3, 0x134
    movi.n  a12, 0
    callx8  a8
.Lb_52528a:
    retw.n
    .size dc_dfs_hold_start, . - dc_dfs_hold_start

# ---- dc_step_timeout  (code 0x92528c, data view 0x52528c, 71 bytes)  found by: pointer in data
#      module DC; name confidence high; callback of timer 0x5104d4; next channel
    .section .text.o52528c, "ax", @progbits
    .balign 4
    .global dc_step_timeout
    .type dc_step_timeout, @function
dc_step_timeout:
    entry   a1, 32
    call8   btcoex_is_busy
    bnez.n  a10, .Lb_5252d1
    L32R    a2, lit_503ce0
    L32R    a13, lit_5031e8
    l32i    a11, a2, 216
    addi    a10, a2, 32
    bbci    a11, 0, .Lb_5252d1
    movi.n  a8, 10
    bnone   a8, a11, .Lb_5252b4
    movi.n  a11, 0
    l32i    a8, a13, 0x134
    movi.n  a12, 0
    callx8  a8
    retw.n
.Lb_5252b4:
    l32i.n  a9, a2, 52
    bbci    a9, 9, .Lb_5252c4
    l32i    a11, a2, 208
    l32i    a8, a13, 0x134
    movi.n  a12, 0
    callx8  a8
.Lb_5252c4:
    movi.n  a10, 0
    s32i    a10, a2, 212
    call8   pm_chan_op_req
    movi.n  a10, 1
    call8   dc_next_channel
.Lb_5252d1:
    retw.n
    .size dc_step_timeout, . - dc_step_timeout

# ---- dc_search_opportunity  (code 0x9252d4, data view 0x5252d4, 61 bytes)  found by: call
#      module DC; name confidence high; dbglog
    .section .text.o5252d4, "ax", @progbits
    .balign 4
    .global dc_search_opportunity
    .type dc_search_opportunity, @function
dc_search_opportunity:
    entry   a1, 32
    L32R    a10, lit_503d20
    L32R    a2, lit_503ce0
    L32R    a3, lit_5031e8
    l32i    a11, a2, 216
    l32i    a8, a3, 0x1ac
    extui   a11, a11, 0, 1
    callx8  a8
    l32i    a12, a2, 216
    movi.n  a2, 0
    bbci    a12, 0, .Lb_52530f
    L32R    a2, lit_503cec
    l32i    a8, a3, 0x138
    mov.n   a10, a2
    callx8  a8
    mov.n   a10, a2
    movi.n  a11, 0
    l32i    a8, a3, 0x134
    movi.n  a12, 0
    callx8  a8
    movi.n  a2, 1
    retw.n
.Lb_52530f:
    retw.n
    .size dc_search_opportunity, . - dc_search_opportunity

# ---- dc_start_search  (code 0x925314, data view 0x525314, 156 bytes)  found by: call
#      module DC; name confidence high; dbglog; (flags, lock priority, callback, arg)
    .section .text.o525314, "ax", @progbits
    .balign 4
    .global dc_start_search
    .type dc_start_search, @function
dc_start_search:
    entry   a1, 48
    L32R    a10, lit_503d24
    L32R    a6, lit_5031e8
    mov.n   a11, a2
    l32i    a8, a6, 0x1b0
    mov.n   a12, a4
    callx8  a8
    mov.n   a10, a3
    L32R    a11, lit_503d28
    movi.n  a12, 0
    call8   co_acquire_lock
    beqz.n  a10, .Lb_525342
    mov.n   a11, a4
    l32i    a8, a6, 0x1ac
    L32R    a10, lit_503d2c
    callx8  a8
    movi.n  a2, 13
    retw.n
.Lb_525342:
    movi.n  a10, 0
    mov.n   a11, a1
    call8   dc_get_param
    L32R    a9, lit_5037d0
    L32R    a3, lit_503ce0
    l32i.n  a11, a1, 0
    s32i.n  a4, a3, 4
    s32i.n  a5, a3, 8
    bbci    a11, 14, .Lb_52535b
    or      a2, a2, a9
.Lb_52535b:
    s32i.n  a2, a3, 52
    movi.n  a7, 1
    s32i    a7, a3, 216
    bbsi    a2, 12, .Lb_52536a
    movi.n  a12, 0
    s8i     a12, a3, 189
.Lb_52536a:
    call8   cm_get_state_flags
    bbci    a10, 0, .Lb_52537e
    l32i    a13, a3, 0x3ac
    beqz.n  a13, .Lb_52537e
    movi.n  a10, 0
    movi.n  a11, 0
    movi.n  a12, 0
    call8   dc_set_beacon_update
.Lb_52537e:
    l32i.n  a14, a3, 52
    bbci    a14, 9, .Lb_525391
    L32R    a10, lit_503cec
    l32i    a11, a3, 208
    l32i    a8, a6, 0x134
    movi.n  a12, 0
    callx8  a8
.Lb_525391:
    l32i    a9, a3, 212
    L32R    a11, lit_5033fc
    beqz.n  a9, .Lb_5253a4
    L32R    a10, lit_503d30
    memw
    l32i.n  a10, a10, 0
    memw
.Lb_5253a4:
    s32i    a7, a3, 212
    movi.n  a10, 1
    call8   pm_chan_op_req
    movi.n  a2, 0
    retw.n
    .size dc_start_search, . - dc_start_search

# ---- dc_cancel_search_cb  (code 0x9253b0, data view 0x5253b0, 22 bytes)  found by: pointer in data
#      module DC; name confidence high; dbglog; CO lock cancel callback
    .section .text.o5253b0, "ax", @progbits
    .balign 4
    .global dc_cancel_search_cb
    .type dc_cancel_search_cb, @function
dc_cancel_search_cb:
    entry   a1, 32
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x1a8
    L32R    a10, lit_503d34
    callx8  a8
    mov.n   a10, a3
    call8   dc_end_search
    retw.n
    .size dc_cancel_search_cb, . - dc_cancel_search_cb

# ---- dc_stop_search  (code 0x9253c8, data view 0x5253c8, 20 bytes)  found by: call
#      module DC; name confidence high; dbglog; returns to the home channel
    .section .text.o5253c8, "ax", @progbits
    .balign 4
    .global dc_stop_search
    .type dc_stop_search, @function
dc_stop_search:
    entry   a1, 32
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x1a8
    L32R    a10, lit_503d38
    callx8  a8
    call8   co_return_to_home
    retw.n
    .size dc_stop_search, . - dc_stop_search

# ---- dc_end_search  (code 0x9253dc, data view 0x5253dc, 151 bytes)  found by: call
#      module DC; name confidence high; dbglog DC_END_SEARCH(status)
    .section .text.o5253dc, "ax", @progbits
    .balign 4
    .global dc_end_search
    .type dc_end_search, @function
dc_end_search:
    entry   a1, 32
    L32R    a10, lit_503d3c
    mov.n   a11, a2
    L32R    a4, lit_503ce0
    L32R    a7, lit_5031e8
    l32i.n  a3, a4, 4
    l32i    a8, a7, 0x1ac
    l32i.n  a5, a4, 8
    callx8  a8
    call8   cm_get_state_flags
    mov.n   a6, a10
    movi.n  a10, 5
    call8   btcoex_wlan_state
    bbci    a6, 0, .Lb_525407
    bbsi    a6, 1, .Lb_525407
    call8   co_return_to_home
.Lb_525407:
    call8   co_release_lock
    call8   dc_country_apply_after_search
    call8   dc_dfs_hold_start
    call8   cm_get_state_flags
    bbci    a10, 0, .Lb_525425
    bnez.n  a2, .Lb_525425
    call8   dc_send_neighbor_report
    movi.n  a10, 1
    movi.n  a11, 5
    L32R    a12, lit_503d40
    call8   dc_set_beacon_update
.Lb_525425:
    movi.n  a10, -6
    l32i    a9, a4, 216
    movi.n  a6, 0
    s32i.n  a6, a4, 52
    and     a11, a9, a10
    s32i    a11, a4, 216
    bnone   a9, a10, .Lb_525449
    L32R    a13, lit_503944
    L32R    a14, lit_5036c8
    L32R    a12, lit_503940
    memw
    l32i    a12, a12, 84
    memw
.Lb_525449:
    l32i    a8, a7, 0x138
    L32R    a10, lit_503cec
    callx8  a8
    l32i    a9, a4, 212
    beqz.n  a9, .Lb_52545f
    s32i    a6, a4, 212
    movi.n  a10, 0
    call8   pm_chan_op_req
.Lb_52545f:
    beqz.n  a3, .Lb_525468
    mov.n   a10, a5
    mov.n   a11, a2
    callx8  a3
.Lb_525468:
    l32i    a8, a7, 0x104
    L32R    a10, lit_503d44
    callx8  a8
    retw.n
    .size dc_end_search, . - dc_end_search

# ---- dc_min_chdwell_timeout  (code 0x925474, data view 0x525474, 20 bytes)  found by: pointer in data
#      module DC; name confidence high; dbglog; callback of timer 0x5104c0
    .section .text.o525474, "ax", @progbits
    .balign 4
    .global dc_min_chdwell_timeout
    .type dc_min_chdwell_timeout, @function
dc_min_chdwell_timeout:
    entry   a1, 32
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x1a8
    L32R    a10, lit_503d48
    callx8  a8
    call8   co_end_op_if_active
    retw.n
    .size dc_min_chdwell_timeout, . - dc_min_chdwell_timeout

# ---- dc_next_channel  (code 0x925594, data view 0x525594, 115 bytes)  found by: call
#      module DC; name confidence high; repeat the channel, pick the next, or end the search
    .section .text.o525594, "ax", @progbits
    .balign 4
    .global dc_next_channel
    .type dc_next_channel, @function
dc_next_channel:
    entry   a1, 32
    L32R    a10, lit_503ce0
    L32R    a4, lit_503d50
    l32i.n  a3, a10, 52
    bnez.n  a2, .Lb_5255e2
    l8ui    a11, a10, 189
    L32R    a12, lit_5038dc
    add.n   a10, a11, a10
    l8ui    a10, a10, 123
    l32i.n  a12, a12, 16
    addx2   a11, a10, a10
    addx2   a11, a11, a12
    l16ui   a11, a11, 12
    movi    a9, 0x110
    and     a8, a11, a9
    bne     a8, a9, .Lb_5255e2
    bbsi    a11, 11, .Lb_5255e2
    bbsi    a3, 14, .Lb_5255e2
    l32i    a13, a4, 136
    l32i    a12, a4, 132
    l8ui    a14, a4, 127
    beq     a12, a13, .Lb_5255e2
    l8ui    a11, a4, 126
    bgeu    a11, a14, .Lb_5255e2
    addi.n  a15, a11, 1
    s8i     a15, a4, 126
    call8   dc_start_dwell
    retw.n
.Lb_5255e2:
    call8   dc_pick_channel
    movi    a8, 255
    beq     a10, a8, .Lb_5255fa
    movi.n  a9, 0
    movi.n  a11, 1
    s8i     a11, a4, 126
    s32i    a9, a4, 132
    call8   dc_start_dwell
    retw.n
.Lb_5255fa:
    bbci    a3, 8, .Lb_525600
    call8   dc_stop_search
.Lb_525600:
    movi.n  a10, 0
    call8   dc_end_search
    retw.n
    .size dc_next_channel, . - dc_next_channel

# ---- dc_pick_channel  (code 0x925608, data view 0x525608, 181 bytes)  found by: call
#      module DC; name confidence high; walks the channel order list with the search flags
    .section .text.o525608, "ax", @progbits
    .balign 4
    .global dc_pick_channel
    .type dc_pick_channel, @function
dc_pick_channel:
    entry   a1, 48
    L32R    a11, lit_5038dc
    movi    a12, 255
    L32R    a3, lit_503ce0
    L32R    a10, lit_503d4c
    l8ui    a13, a3, 188
    l32i.n  a8, a3, 52
    l8ui    a10, a10, 128
    s32i.n  a8, a1, 0
    bne     a10, a12, .Lb_525629
    movi.n  a7, 0
    j       .Lb_525633
.Lb_525629:
    l32i.n  a8, a11, 16
    addx2   a7, a10, a10
    addx2   a7, a7, a8
    addi.n  a7, a7, 8
.Lb_525633:
    l8ui    a10, a3, 189
    L32R    a14, lit_503690
    bgeu    a10, a13, .Lb_5256b8
    L32R    a6, lit_50333c
    l32i.n  a9, a1, 0
    L32R    a5, lit_50329c
    and     a6, a9, a6
    and     a5, a9, a5
    and     a9, a9, a14
    s32i.n  a9, a1, 4
.Lb_52564f:
    add.n   a2, a10, a3
    l8ui    a2, a2, 124
    l32i.n  a8, a11, 16
    beq     a2, a12, .Lb_525683
    addx2   a4, a2, a2
    addx2   a4, a4, a8
    addi.n  a4, a4, 8
    beqz.n  a5, .Lb_52567b
    call8   cm_get_home_channel
    L32R    a11, lit_5038dc
    movi    a12, 255
    bne     a10, a4, .Lb_525678
    l8ui    a13, a3, 188
    l8ui    a10, a3, 189
    j       .Lb_525683
.Lb_525678:
    l8ui    a10, a3, 189
.Lb_52567b:
    beqz.n  a6, .Lb_525691
    beq     a4, a7, .Lb_525691
.Lb_525680:
    l8ui    a13, a3, 188
.Lb_525683:
    addi.n  a10, a10, 1
    extui   a10, a10, 0, 8
    s8i     a10, a3, 189
    bltu    a10, a13, .Lb_52564f
    j       .Lb_5256b8
.Lb_525691:
    l32i.n  a14, a1, 4
    l16ui   a13, a4, 4
    beqz.n  a14, .Lb_5256a4
    movi    a8, 0x110
    and     a15, a13, a8
    bne     a15, a8, .Lb_525680
    bbsi    a13, 11, .Lb_525680
.Lb_5256a4:
    bbci    a13, 8, .Lb_525680
    l32i.n  a9, a1, 0
    add.n   a13, a2, a3
    l8ui    a13, a13, 60
    bnone   a9, a13, .Lb_525680
    addi.n  a14, a10, 1
    s8i     a14, a3, 189
    retw.n
.Lb_5256b8:
    movi    a2, 255
    retw.n
    .size dc_pick_channel, . - dc_pick_channel

# ---- dc_start_dwell  (code 0x9256c0, data view 0x5256c0, 144 bytes)  found by: call
#      module DC; name confidence high; chooses the dwell and calls co_start_op
    .section .text.o5256c0, "ax", @progbits
    .balign 4
    .global dc_start_dwell
    .type dc_start_dwell, @function
dc_start_dwell:
    entry   a1, 32
    extui   a10, a2, 0, 8
    L32R    a15, lit_503ce0
    movi    a2, 255
    l32i.n  a11, a15, 0
    bne     a10, a2, .Lb_5256e2
    L32R    a12, lit_503628
    L32R    a9, lit_503d54
    L32R    a8, lit_503d58
    memw
    l32i.n  a8, a8, 0
    memw
.Lb_5256e2:
    L32R    a8, lit_5038dc
    l32i.n  a8, a8, 16
    addx2   a2, a10, a10
    addx2   a2, a2, a8
    l16ui   a10, a2, 12
    movi    a14, 0x110
    and     a13, a10, a14
    bne     a13, a14, .Lb_525720
    bbsi    a10, 11, .Lb_525720
    l32i.n  a9, a15, 52
    bbsi    a9, 14, .Lb_525720
    movi    a9, 0x170
    add.n   a9, a11, a9
    l8ui    a10, a9, 128
    l32i    a11, a15, 196
    beqz.n  a10, .Lb_525723
    l32i    a10, a9, 164
    bbci    a10, 1, .Lb_525723
    l32i    a13, a15, 200
    movi    a12, 105
    moveqz  a11, a12, a13
    j       .Lb_525723
.Lb_525720:
    l32i    a11, a15, 204
.Lb_525723:
    L32R    a12, lit_503d5c
    movi.n  a8, 8
    l32i    a14, a15, 216
    L32R    a13, lit_503d60
    or      a14, a14, a8
    s32i    a14, a15, 216
    addi.n  a14, a2, 8
    mov.n   a10, a14
    call8   co_start_op
    beqz.n  a10, .Lb_52574e
    L32R    a11, lit_503d64
    L32R    a12, lit_50331c
    L32R    a10, lit_503d68
    memw
    l32i.n  a10, a10, 0
    memw
.Lb_52574e:
    retw.n
    .size dc_start_dwell, . - dc_start_dwell

# ---- dc_scan_chan_start  (code 0x925750, data view 0x525750, 260 bytes)  found by: pointer in data
#      module DC; name confidence high; CO start callback; emits DC_SET_POWER_MODE(2), DC_SCAN_CHAN_START
    .section .text.o525750, "ax", @progbits
    .balign 4
    .global dc_scan_chan_start
    .type dc_scan_chan_start, @function
dc_scan_chan_start:
    entry   a1, 32
    L32R    a3, lit_503ce0
    L32R    a9, lit_50331c
    l32i.n  a4, a3, 52
    bnez.n  a2, .Lb_52576b
    L32R    a10, lit_503d64
    L32R    a8, lit_503d6c
    memw
    l32i.n  a8, a8, 36
    memw
.Lb_52576b:
    l16ui   a11, a2, 4
    bbsi    a11, 8, .Lb_52577f
    memw
    addmi   a12, a9, 0x100
    addi    a12, a12, 125
    l32i.n  a12, a12, 52
    memw
.Lb_52577f:
    movi.n  a10, 3
    call8   btcoex_wlan_state
    L32R    a5, lit_5031e8
    movi.n  a11, 2
    l32i    a12, a3, 216
    movi.n  a13, -9
    and     a12, a12, a13
    or      a12, a12, a11
    s32i    a12, a3, 216
    mov.n   a9, a0
    call0   dc_set_power_mode
    .balign 4, 0                 # CALL0 target alignment (0 zero bytes here)
dc_set_power_mode:
    mov.n   a10, a0
    mov.n   a0, a9
    extui   a10, a10, 30, 2
    slli    a12, a0, 2
    ssai    2
    src     a12, a10, a12
    l32i    a8, a5, 0x1b0
    L32R    a10, lit_503d70
    callx8  a8
    movi.n  a10, 2
    movi.n  a11, 7
    call8   pm_set_powermode
    movi.n  a10, 2
    call8   pm_set_all_beacon_policy
    l32i.n  a14, a3, 0
    l32i    a14, a14, 0x18c
    bnei    a14, 1, .Lb_5257d1
    movi    a10, 0x140
    movi.n  a11, 0
    call8   cm_set_handoff_triggers
.Lb_5257d1:
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 240
    callx8  a8
    l32i    a8, a5, 0x1b0
    l16ui   a11, a2, 0
    L32R    a14, lit_503d74
    mov.n   a12, a10
    l16ui   a13, a2, 4
    L32R    a10, lit_503d78
    slli    a13, a13, 16
    and     a13, a13, a14
    or      a11, a11, a13
    callx8  a8
    movi    a6, 0x110
    l16ui   a11, a2, 4
    l32i    a14, a3, 192
    and     a10, a11, a6
    beqz.n  a14, .Lb_52582e
    bne     a10, a6, .Lb_52582e
    bbsi    a11, 11, .Lb_52582e
    bbsi    a4, 14, .Lb_52582e
    L32R    a7, lit_503d7c
    l32i    a8, a5, 0x138
    mov.n   a10, a7
    callx8  a8
    mov.n   a10, a7
    l32i    a11, a3, 192
    l32i    a8, a5, 0x134
    movi.n  a12, 0
    callx8  a8
    l16ui   a11, a2, 4
    and     a10, a11, a6
.Lb_52582e:
    movi.n  a9, 0
    s32i    a9, a3, 0x320
    bbci    a4, 13, .Lb_525844
    movi.n  a13, 1
    l32i    a12, a3, 0x324
    s32i    a13, a3, 0x320
    or      a12, a12, a13
    s32i    a12, a3, 0x324
.Lb_525844:
    bne     a10, a6, .Lb_525852
    bbsi    a11, 11, .Lb_525852
    bbsi    a4, 14, .Lb_525852
    call8   dc_send_next_ssid_probe
    retw.n
.Lb_525852:
    retw.n
    .size dc_scan_chan_start, . - dc_scan_chan_start

# ---- dc_scan_chan_finish  (code 0x925854, data view 0x525854, 331 bytes)  found by: pointer in data
#      module DC; name confidence high; CO end callback; emits DC_SCAN_CHAN_FINISH, DC_SET_POWER_MODE(1)
    .section .text.o525854, "ax", @progbits
    .balign 4
    .global dc_scan_chan_finish
    .type dc_scan_chan_finish, @function
dc_scan_chan_finish:
    entry   a1, 32
    L32R    a8, lit_50328c
    movi.n  a7, 0
    l32i.n  a8, a8, 0
    L32R    a4, lit_503ce0
    l32i    a8, a8, 240
    l32i.n  a5, a4, 52
    callx8  a8
    l16ui   a11, a2, 0
    L32R    a14, lit_503d74
    slli    a13, a3, 16
    mov.n   a12, a10
    L32R    a6, lit_5031e8
    L32R    a10, lit_503d80
    l32i    a8, a6, 0x1b0
    and     a13, a13, a14
    or      a11, a11, a13
    callx8  a8
    movi.n  a10, 5
    call8   btcoex_wlan_state
    l32i    a8, a6, 0x138
    L32R    a10, lit_503d7c
    callx8  a8
    l32i    a9, a4, 216
    extui   a10, a9, 3, 1
    beqz    a10, .Lb_52592c
    movi.n  a10, -9
.Lb_52589f:
    and     a9, a9, a10
    s32i    a9, a4, 216
.Lb_5258a5:
    L32R    a10, lit_503cec
    addi    a11, a3, -16
    beqz    a11, .Lb_525980
    bbci    a5, 10, .Lb_5258b7
    extui   a12, a9, 2, 1
    bnez    a12, .Lb_525980
.Lb_5258b7:
    movi    a13, 0x100
    and     a11, a5, a13
    bany    a5, a13, .Lb_5258f0
    l16ui   a9, a2, 4
    movi    a15, 0x110
    and     a14, a9, a15
    sub     a14, a14, a15
    bnez    a14, .Lb_525953
    extui   a8, a9, 11, 1
    bnez    a8, .Lb_525953
    extui   a9, a5, 14, 1
    bnez    a9, .Lb_525953
    L32R    a12, lit_503d50
    l32i    a14, a12, 136
    l32i    a13, a12, 132
    beq     a13, a14, .Lb_525953
    l8ui    a8, a12, 127
    l8ui    a15, a12, 126
    bgeu    a15, a8, .Lb_525953
.Lb_5258f0:
    beqz.n  a11, .Lb_5258f8
    l32i    a8, a6, 0x138
    callx8  a8
.Lb_5258f8:
    movi.n  a10, 0
    call8   dc_next_channel
.Lb_5258fd:
    beqz.n  a7, .Lb_52592a
    mov.n   a9, a0
    or      a1, a1, a1
    call0   .Lb_525908
    .balign 4, 0                 # CALL0 target alignment (1 zero bytes)
.Lb_525908:
    mov.n   a10, a0
    mov.n   a0, a9
    extui   a10, a10, 30, 2
    slli    a12, a0, 2
    ssai    2
    src     a12, a10, a12
    L32R    a10, lit_503d70
    l32i    a8, a6, 0x1b0
    movi.n  a11, 1
    callx8  a8
    movi.n  a10, 1
    movi.n  a11, 7
    call8   pm_set_powermode
.Lb_52592a:
    retw.n
.Lb_52592c:
    bbsi    a9, 1, .Lb_525932
    j       .Lb_5258a5
.Lb_525932:
    l32i.n  a10, a4, 0
    beqz.n  a10, .Lb_52594c
    l32i    a11, a10, 0x18c
    bnei    a11, 1, .Lb_525944
    movi    a10, 0x140
    movi.n  a11, 1
    call8   cm_set_handoff_triggers
.Lb_525944:
    movi.n  a10, 1
    call8   pm_set_all_beacon_policy
    l32i    a9, a4, 216
.Lb_52594c:
    movi.n  a7, 1
    movi.n  a10, -3
    j       .Lb_52589f
.Lb_525953:
    call8   dc_stop_search
    bbsi    a5, 9, .Lb_525962
    l32i    a8, a6, 0x138
    L32R    a10, lit_503cec
    callx8  a8
.Lb_525962:
    l32i    a9, a4, 212
    beqz.n  a9, .Lb_525975
    L32R    a11, lit_503390
    L32R    a10, lit_503d84
    memw
    l32i.n  a10, a10, 36
    memw
.Lb_525975:
    movi.n  a10, 1
    s32i    a10, a4, 212
    call8   pm_chan_op_req
    j       .Lb_5258fd
.Lb_525980:
    l32i    a8, a6, 0x138
    callx8  a8
    l32i    a9, a4, 216
    movi.n  a10, -5
    and     a9, a9, a10
    s32i    a9, a4, 216
    call8   dc_stop_search
    bnez    a3, .Lb_5258fd
    mov.n   a10, a3
    call8   dc_end_search
    j       .Lb_5258fd
    .size dc_scan_chan_finish, . - dc_scan_chan_finish

# ---- dc_send_next_ssid_probe  (code 0x925a38, data view 0x525a38, 185 bytes)  found by: call
#      module DC; name confidence high; dbglog
    .section .text.o525a38, "ax", @progbits
    .balign 4
    .global dc_send_next_ssid_probe
    .type dc_send_next_ssid_probe, @function
dc_send_next_ssid_probe:
    entry   a1, 48
    movi.n  a2, 0
    movi.n  a14, 0
    L32R    a3, lit_503d8c
    L32R    a4, lit_503ce0
    movi.n  a8, 16
    l32i    a9, a4, 0x320
    l32i.n  a5, a4, 0
    bltu    a8, a9, .Lb_525a8f
    l32i    a13, a3, 144
    L32R    a12, lit_503cfc
    add.n   a11, a13, a3
    slli    a10, a13, 5
    add.n   a10, a13, a10
    add.n   a10, a10, a12
.Lb_525a5e:
    l8ui    a12, a11, 125
    mov.n   a15, a10
    beqz.n  a12, .Lb_525a78
    bnei    a12, 1, .Lb_525a6e
    l32i    a8, a3, 148
    bbs     a8, a13, .Lb_525a78
.Lb_525a6e:
    s32i.n  a15, a1, 0
    s8i     a12, a1, 4
    movi.n  a14, 1
    j       .Lb_525a8f
.Lb_525a78:
    addi    a10, a10, 33
    addi.n  a11, a11, 1
    addi.n  a13, a13, 1
    s32i    a13, a3, 144
    l32i    a8, a4, 0x320
    movi.n  a9, 16
    bgeu    a9, a8, .Lb_525a5e
    s32i.n  a15, a1, 0
    s8i     a12, a1, 4
.Lb_525a8f:
    movi.n  a4, 0
    beqz    a14, .Lb_525aec
    l8ui    a12, a1, 4
    bnei    a12, 2, .Lb_525a9f
    mov.n   a2, a4
    j       .Lb_525aba
.Lb_525a9f:
    bnei    a12, 1, .Lb_525aba
    l32i.n  a2, a1, 0
    l8ui    a9, a2, 0
    bnez.n  a9, .Lb_525aba
    L32R    a13, lit_503420
    L32R    a11, lit_503b18
    L32R    a10, lit_503d90
    memw
    l32i.n  a10, a10, 0
    memw
.Lb_525aba:
    L32R    a8, lit_5031e8
    L32R    a10, lit_503d94
    l32i    a8, a8, 0x1b0
    l32i    a11, a3, 144
    callx8  a8
    mov.n   a10, a5
    mov.n   a13, a2
    movi.n  a14, 0
    L32R    a12, lit_503d98
    movi.n  a15, 4
    mov.n   a11, a12
    call8   mgmt_send_probe_req
    beqz.n  a10, .Lb_525ae2
    movi.n  a2, 2
.Lb_525add:
    s32i    a4, a3, 144
    retw.n
.Lb_525ae2:
    l32i    a4, a3, 144
    movi.n  a2, 24
    addi.n  a4, a4, 1
    j       .Lb_525add
.Lb_525aec:
    mov.n   a2, a4
    j       .Lb_525add
    .size dc_send_next_ssid_probe, . - dc_send_next_ssid_probe

# ---- dc_set_scan_params  (code 0x925b44, data view 0x525b44, 52 bytes)  found by: call
#      module DC; name confidence high; (min active, max active, passive, probes per ssid)
    .section .text.o525b44, "ax", @progbits
    .balign 4
    .global dc_set_scan_params
    .type dc_set_scan_params, @function
dc_set_scan_params:
    entry   a1, 32
    L32R    a7, lit_503ce0
    movi.n  a8, 1
    s32i    a2, a7, 192
    bnez.n  a3, .Lb_525b59
    movi.n  a6, 20
    s32i    a6, a7, 196
    j       .Lb_525b5f
.Lb_525b59:
    s32i    a3, a7, 196
    s32i    a8, a7, 200
.Lb_525b5f:
    L32R    a2, lit_503da0
    beqz.n  a4, .Lb_525b6e
.Lb_525b64:
    s32i    a4, a7, 204
    beqz.n  a5, .Lb_525b73
.Lb_525b69:
    s8i     a5, a2, 128
    retw.n
.Lb_525b6e:
    movi.n  a4, 50
    j       .Lb_525b64
.Lb_525b73:
    mov.n   a5, a8
    j       .Lb_525b69
    .size dc_set_scan_params, . - dc_set_scan_params

# ---- dc_bss_match_profile  (code 0x925bcc, data view 0x525bcc, 323 bytes)  found by: call
#      module DC; name confidence medium; profile and capability checks on a received BSS; CORRECTS dc_bss_adhoc_channel_not_allowed
    .section .text.o525bcc, "ax", @progbits
    .balign 4
    .global dc_bss_match_profile
    .type dc_bss_match_profile, @function
dc_bss_match_profile:
    entry   a1, 32
    L32R    a6, lit_503da8
    L32R    a5, lit_503ce0
    l8ui    a8, a6, 128
    l32i.n  a5, a5, 0
    extui   a8, a8, 1, 1
    bnez    a8, .Lb_525c96
    movi    a4, 0x170
    add.n   a4, a5, a4
    l8ui    a8, a4, 128
    L32R    a7, lit_5031e8
    beqz    a8, .Lb_525c9d
    l32i    a8, a5, 0x214
    extui   a8, a8, 0, 1
    beqz    a8, .Lb_525c9d
    l16ui   a9, a3, 44
    extui   a9, a9, 1, 1
    bnez    a9, .Lb_525cac
.Lb_525c00:
    l32i    a10, a3, 72
    movi    a7, 0x1f0
    bnez.n  a10, .Lb_525c1f
    l16ui   a10, a3, 44
    l32i    a12, a4, 176
    movi.n  a11, 16
    bnei    a12, 1, .Lb_525c19
    bnone   a10, a11, .Lb_525c1f
    j       .Lb_525cac
.Lb_525c19:
    bany    a10, a11, .Lb_525c1f
    j       .Lb_525cac
.Lb_525c1f:
    l32i    a9, a4, 172
    beqi    a9, 2, .Lb_525c2b
    beqi    a9, 6, .Lb_525c2b
    bnei    a9, 3, .Lb_525c42
.Lb_525c2b:
    mov.n   a10, a5
    add.n   a11, a5, a7
    mov.n   a12, a2
    l8ui    a14, a6, 128
    mov.n   a13, a3
    extui   a14, a14, 0, 1
    call8   ieee80211_wpa_ie_match_profile
    beqz    a10, .Lb_525cac
    l32i    a9, a4, 172
.Lb_525c42:
    beqi    a9, 4, .Lb_525c4b
    beqi    a9, 7, .Lb_525c4b
    bnei    a9, 5, .Lb_525c5f
.Lb_525c4b:
    add.n   a11, a5, a7
    mov.n   a10, a5
    mov.n   a12, a2
    l8ui    a14, a6, 128
    mov.n   a13, a3
    extui   a14, a14, 0, 1
    call8   ieee80211_rsn_ie_match_profile
    beqz    a10, .Lb_525cac
.Lb_525c5f:
    l8ui    a15, a4, 128
    beqz.n  a15, .Lb_525c6a
    l32i    a8, a4, 164
    bbsi    a8, 0, .Lb_525c71
.Lb_525c6a:
    mov.n   a10, a3
    call8   dc_bss_basic_rates_supported
    beqz.n  a10, .Lb_525cac
.Lb_525c71:
    l8ui    a9, a6, 128
    bbsi    a9, 2, .Lb_525c96
    l32i.n  a14, a3, 60
    beqz.n  a14, .Lb_525c96
    mov.n   a10, a5
    mov.n   a11, a2
    l8ui    a13, a14, 6
    l8ui    a12, a14, 5
    slli    a13, a13, 8
    or      a12, a12, a13
    extui   a12, a12, 0, 16
    movi.n  a13, 0
    call8   txrx_admission_capacity_ok
    bnei    a10, 1, .Lb_525cac
.Lb_525c96:
    movi.n  a2, 1
    retw.n
    .byte 0, 0, 0    # 3 zero bytes, never executed
.Lb_525c9d:
    l16ui   a14, a3, 44
    bbci    a14, 0, .Lb_525cb0
    l32i    a8, a7, 0x1a8
    L32R    a10, lit_503dac
    callx8  a8
.Lb_525cac:
    movi.n  a2, 0
    retw.n
.Lb_525cb0:
    mov.n   a10, a5
    call8   pm_adhoc_ps_enabled
    beqz.n  a10, .Lb_525cc0
    l32i.n  a14, a3, 40
    l16ui   a13, a3, 68
    beqz.n  a14, .Lb_525cf7
    beqz.n  a13, .Lb_525cf7
.Lb_525cc0:
    l16ui   a10, a3, 0
    call8   wlan_chan_to_freq
    call8   dc_freq_to_chan_index
    L32R    a14, lit_5038dc
    movi.n  a9, -8
    l32i.n  a14, a14, 16
    addx2   a13, a10, a10
    addx2   a13, a13, a14
    l16ui   a12, a13, 12
    beq     a13, a9, .Lb_525ce8
    movi    a8, 0x120
    and     a15, a12, a8
    sub     a15, a15, a8
    beqz    a15, .Lb_525c00
.Lb_525ce8:
    l16ui   a11, a13, 8
    l32i    a8, a7, 0x1b0
    L32R    a10, lit_503db0
    callx8  a8
    j       .Lb_525cac
.Lb_525cf7:
    L32R    a10, lit_503db4
    l32i    a8, a7, 0x1b0
    movi.n  a11, 0
    movi.n  a9, 1
    movi.n  a12, 0
    moveqz  a12, a9, a13
    moveqz  a11, a9, a14
    callx8  a8
    j       .Lb_525cac
    .size dc_bss_match_profile, . - dc_bss_match_profile

# ---- dc_beacon_rx  (code 0x925df0, data view 0x525df0, 1276 bytes)  found by: call
#      module DC; name confidence high; beacon sink; builds the WMI_BSSINFO (0x1004) event, drives the connection/search state
    .section .text.o525df0, "ax", @progbits
    .balign 4
    .global dc_beacon_rx
    .type dc_beacon_rx, @function
dc_beacon_rx:
    entry   a1, 128
    s32i.n  a2, a1, 28
    L32R    a7, lit_503ce0
    s32i    a4, a1, 72
    movi.n  a8, 0
    s32i    a3, a1, 80
    movi.n  a9, 0
    movi.n  a3, 0
    s32i.n  a9, a1, 60
    s32i    a8, a1, 76
    l32i.n  a4, a2, 16
    l32i.n  a5, a7, 0
    l32i.n  a10, a7, 52
    l32i.n  a4, a4, 40
    s32i.n  a10, a1, 44
    call8   co_get_cur_channel
    mov.n   a2, a10
    movi.n  a9, 0
    l16ui   a8, a6, 0
    s32i.n  a9, a1, 56
    beqz    a8, .Lb_525f29
    call8   wlan_freq_to_chan
    l16ui   a11, a6, 0
    sub     a10, a11, a10
    beqz    a10, .Lb_525f29
.Lb_525e2e:
    movi.n  a2, -1
    retw.n
.Lb_525e32:
    addi    a13, a4, 16
    l32i    a12, a7, 192
    s32i    a13, a1, 88
    beqz.n  a12, .Lb_525e4f
    mov.n   a10, a13
    movi.n  a12, 6
    movi    a11, 0x234
    l32i    a8, a3, 200
    add.n   a11, a5, a11
    callx8  a8
    beqz    a10, .Lb_525ffc
.Lb_525e4f:
    l32i    a10, a1, 88
    call8   ro_find_bss
    s32i.n  a10, a1, 52
    bnez    a10, .Lb_525ffc
.Lb_525e5a:
    L32R    a13, lit_503ce0
    l32i    a13, a13, 216
    bbci    a13, 1, .Lb_525e6c
    l32i    a8, a3, 0x138
    L32R    a10, lit_503d7c
    callx8  a8
.Lb_525e6c:
    movi.n  a7, 0
    l32i.n  a9, a6, 52
    L32R    a3, lit_503db8
    beqz    a9, .Lb_526032
    l16ui   a5, a2, 4
    extui   a10, a5, 0, 2
    bnez.n  a10, .Lb_525e8a
    bbci    a5, 6, .Lb_525e8a
    L32R    a11, lit_5038d4
    and     a11, a5, a11
    s16i    a11, a2, 4
.Lb_525e8a:
    L32R    a4, lit_503ce0
    L32R    a5, lit_503dbc
.Lb_525e90:
    l8ui    a12, a4, 220
    beqz    a12, .Lb_525f18
    l32i.n  a15, a6, 8
    beqz    a15, .Lb_525f18
    l8ui    a13, a15, 1
    sub     a13, a13, a12
    bnez    a13, .Lb_525f18
    L32R    a8, lit_5031e8
    addi.n  a11, a15, 2
    l32i    a8, a8, 200
    mov.n   a10, a5
    callx8  a8
    bnez    a10, .Lb_525f18
    movi.n  a10, 1
    l32i    a9, a1, 80
    s32i    a10, a1, 76
    beqz.n  a9, .Lb_525ed2
    ssl     a7
    L32R    a12, lit_503ce0
    movi.n  a13, 1
    l32i    a11, a12, 0x324
    sll     a13, a13
    or      a11, a11, a13
    s32i    a11, a12, 0x324
.Lb_525ed2:
    l32i    a14, a1, 76
    l32i.n  a4, a1, 28
    beqz.n  a14, .Lb_525eef
    l16ui   a10, a2, 0
    call8   dc_freq_to_chan_index
    L32R    a8, lit_503ce0
    add.n   a8, a10, a8
    l8ui    a15, a8, 60
    movi.n  a9, 4
    or      a15, a15, a9
    s8i     a15, a8, 60
.Lb_525eef:
    l32i    a13, a1, 40
    l32i    a14, a1, 52
    l32i    a15, a1, 76
    l32i    a11, a1, 80
    movi    a10, 2
    movi.n  a12, 1
    l32i.n  a9, a1, 60
    s32i.n  a9, a1, 0
    movnez  a12, a10, a11
    mov.n   a10, a4
    mov.n   a11, a6
    call8   dc_report_bssinfo
    addi    a12, a10, -28
    bnez    a12, .Lb_525e2e
    movi.n  a2, 10
    retw.n
.Lb_525f18:
    addi.n  a7, a7, 1
    addi    a5, a5, 33
    addi    a4, a4, 33
    sub     a13, a4, a3
    bnez    a13, .Lb_525e90
    j       .Lb_525ed2
.Lb_525f29:
    or      a10, a5, a5
    s32i    a3, a1, 52
    call8   ccx_rm_beacon_meas_active
    bnei    a10, 1, .Lb_525f42
    or      a10, a5, a5
    l32i.n  a11, a1, 28
    mov.n   a12, a6
    l32i    a13, a1, 72
    call8   ccx_rm_record_beacon
.Lb_525f42:
    L32R    a10, lit_503dc0
    l8ui    a11, a4, 18
    L32R    a3, lit_5031e8
    l8ui    a13, a4, 21
    l8ui    a12, a4, 20
    slli    a13, a13, 24
    slli    a12, a12, 16
    or      a12, a12, a13
    l8ui    a13, a4, 19
    l32i    a8, a3, 0x1ac
    slli    a13, a13, 8
    or      a11, a11, a13
    or      a11, a11, a12
    callx8  a8
    L32R    a10, lit_503dc4
    l32i.n  a12, a6, 4
    l32i    a8, a3, 0x1b0
    l8ui    a14, a12, 7
    l8ui    a13, a12, 6
    slli    a14, a14, 24
    slli    a13, a13, 16
    or      a13, a13, a14
    l8ui    a14, a12, 5
    l8ui    a11, a12, 4
    slli    a14, a14, 8
    or      a11, a11, a14
    or      a11, a11, a13
    l8ui    a14, a12, 3
    l8ui    a13, a12, 2
    slli    a14, a14, 24
    slli    a13, a13, 16
    or      a13, a13, a14
    l8ui    a14, a12, 1
    l8ui    a12, a12, 0
    slli    a14, a14, 8
    or      a12, a12, a14
    or      a12, a12, a13
    callx8  a8
    l16ui   a15, a6, 0
    bnez.n  a15, .Lb_525fc0
    mov.n   a10, a2
    call8   wlan_freq_to_chan
    s16i    a10, a6, 0
.Lb_525fc0:
    l32i    a11, a1, 72
    l32i.n  a10, a6, 20
    extui   a11, a11, 0, 8
    s32i.n  a11, a1, 40
    call8   dc_country_ie_note
    movi    a7, 0x170
    add.n   a7, a5, a7
    l8ui    a9, a7, 128
    beqz    a9, .Lb_525e5a
    l32i.n  a15, a6, 8
    beqz    a15, .Lb_525e5a
    l8ui    a12, a15, 1
    sub     a8, a9, a12
    bnez    a8, .Lb_525e32
    addi.n  a11, a15, 2
    movi    a10, 0x1f1
    l32i    a8, a3, 200
    add.n   a10, a5, a10
    callx8  a8
    bnez    a10, .Lb_525e32
    addi    a11, a4, 16
    s32i    a11, a1, 88
.Lb_525ffc:
    l32i    a12, a7, 192
    beqz.n  a12, .Lb_526014
    l32i    a10, a1, 88
    movi.n  a12, 6
    movi    a11, 0x234
    l32i    a8, a3, 200
    add.n   a11, a5, a11
    callx8  a8
    bnez    a10, .Lb_525e5a
.Lb_526014:
    mov.n   a10, a4
    mov.n   a11, a6
    l32i    a12, a1, 80
    call8   dc_bss_match_profile
    beqz    a10, .Lb_52606f
    l32i    a10, a1, 88
    call8   ro_is_bss_excluded
    bnez    a10, .Lb_52606f
    movi.n  a12, 1
    s32i    a12, a1, 64
    j       .Lb_526074
.Lb_526032:
    L32R    a13, lit_503ce0
    l32i    a13, a13, 216
    extui   a13, a13, 0, 1
    beqz    a13, .Lb_525e8a
    l16ui   a5, a2, 4
    movi    a15, 0x110
    mov.n   a4, a5
    and     a14, a5, a15
    bne     a14, a15, .Lb_52604f
    bbci    a5, 11, .Lb_526057
.Lb_52604f:
    movi.n  a4, 16
    or      a4, a5, a4
    s16i    a4, a2, 4
.Lb_526057:
    extui   a8, a4, 0, 2
    bnez    a8, .Lb_525e8a
    extui   a9, a4, 6, 1
    beqz    a9, .Lb_525e8a
    L32R    a10, lit_503438
    or      a10, a4, a10
    s16i    a10, a2, 4
    j       .Lb_525e8a
.Lb_52606f:
    movi.n  a12, 0
    s32i    a12, a1, 64
.Lb_526074:
    l32i    a10, a1, 88
    l32i    a13, a1, 64
    s32i.n  a13, a1, 60
    call8   ro_find_bss
    s32i    a10, a1, 84
    s32i.n  a10, a1, 52
    beqz.n  a10, .Lb_5260a0
    l32i.n  a15, a6, 8
    l8ui    a8, a7, 128
    l8ui    a12, a15, 1
    bne     a8, a12, .Lb_5260a5
    addi.n  a11, a15, 2
    movi    a10, 0x1f1
    l32i    a8, a3, 200
    add.n   a10, a5, a10
    callx8  a8
    bnez.n  a10, .Lb_5260a5
.Lb_5260a0:
    movi.n  a9, 0
    j       .Lb_5260a7
.Lb_5260a5:
    movi.n  a9, 1
.Lb_5260a7:
    l32i    a12, a1, 64
    beqi    a12, 1, .Lb_5260b0
    beqz    a9, .Lb_52629c
.Lb_5260b0:
    l32i    a13, a1, 84
    bnez.n  a13, .Lb_5260d7
    movi.n  a14, 0
    l8ui    a9, a7, 128
    s32i.n  a14, a1, 48
    beqz.n  a9, .Lb_5260c4
    l32i    a15, a7, 164
    bbsi    a15, 0, .Lb_5260d0
.Lb_5260c4:
    call8   cm_get_state_flags
    extui   a8, a10, 0, 1
    bnez    a8, .Lb_5261ac
    l8ui    a9, a7, 128
.Lb_5260d0:
    movi.n  a12, 1
    s32i.n  a12, a1, 48
    j       .Lb_5261af
.Lb_5260d7:
    l32i    a11, a1, 72
    or      a10, a13, a13
    movi.n  a12, 2
    call8   ro_update_rssi
    l32i    a10, a1, 84
    movi.n  a11, 6
    movi.n  a12, 1
    call8   ro_update_connection_state_metric
    l32i    a10, a1, 84
    movi.n  a11, 5
    movi.n  a12, 0
    call8   ro_update_probe_count
    l32i    a10, a1, 84
    mov.n   a11, a6
    l32i.n  a13, a10, 8
    l16ui   a14, a2, 0
    l16ui   a13, a13, 0
    mov.n   a12, a4
    sub     a13, a13, a14
    movi.n  a14, 1
    movnez  a13, a14, a13
    s32i.n  a13, a1, 56
    l32i    a13, a1, 64
    call8   dc_bss_record_update
.Lb_526115:
    l8ui    a14, a7, 128
    beqz    a14, .Lb_526193
    l32i    a15, a7, 164
    extui   a15, a15, 0, 1
    beqz    a15, .Lb_526193
    call8   cm_get_cur_bss
    l32i.n  a8, a1, 52
    bne     a10, a8, .Lb_526193
    L32R    a9, lit_503ce0
    l32i    a9, a9, 0x3ac
    beqz.n  a9, .Lb_526165
    l32i    a8, a3, 0x104
    L32R    a10, lit_503dc8
    callx8  a8
    L32R    a10, lit_503ce0
    l32i    a9, a10, 0x3ac
    addi.n  a9, a9, -1
    s32i    a9, a10, 0x3ac
    bnez.n  a9, .Lb_526165
    movi.n  a10, 0
    call8   dc_beacon_update_complete
    l32i    a8, a3, 0x104
    L32R    a10, lit_503d44
    callx8  a8
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i.n  a8, a8, 36
    callx8  a8
    call8   ro_sq_check
.Lb_526165:
    call8   ro_sq_beacon_tick
    call8   ro_bmiss_clear
    movi.n  a10, 5
    addi    a11, a1, 24
    movi.n  a9, 0
    s32i.n  a9, a1, 24
    call8   dc_set_param
    l32i    a10, a1, 80
    call8   pm_my_beacon_notify
    l32i    a8, a3, 0x1a8
    L32R    a10, lit_503dcc
    callx8  a8
    l32i.n  a9, a1, 56
    beqz.n  a9, .Lb_526193
    mov.n   a10, a5
    movi.n  a11, 4
    movi.n  a12, 1
    call8   wlan_disconnect
.Lb_526193:
    l32i.n  a10, a1, 44
    extui   a10, a10, 10, 1
    beqz    a10, .Lb_525e5a
    L32R    a12, lit_503ce0
    l32i    a11, a12, 216
    movi.n  a13, 4
    or      a11, a11, a13
    s32i    a11, a12, 216
    j       .Lb_525e5a
.Lb_5261ac:
    l8ui    a9, a7, 128
.Lb_5261af:
    beqz    a9, .Lb_526221
    l32i    a14, a7, 164
    extui   a14, a14, 1, 1
    beqz    a14, .Lb_526221
    call8   cm_get_state_flags
    bbci    a10, 0, .Lb_526221
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i.n  a8, a8, 44
    callx8  a8
    movi.n  a12, 8
    l32i    a8, a3, 192
    s32i.n  a10, a1, 36
    s32i.n  a11, a1, 32
    addi    a10, a1, 16
    l32i.n  a11, a6, 4
    callx8  a8
    l32i.n  a11, a1, 36
    l32i.n  a14, a1, 16
    l32i.n  a9, a1, 32
    l32i.n  a15, a1, 20
    movi.n  a12, 0
    bltu    a15, a9, .Lb_5261f1
    bne     a9, a15, .Lb_5261ef
    bltu    a14, a11, .Lb_5261f1
.Lb_5261ef:
    movi.n  a12, 1
.Lb_5261f1:
    beqz    a12, .Lb_526221
    or      a10, a5, a5
    call8   pm_adhoc_ps_enabled
    beqz    a10, .Lb_526206
    l32i.n  a11, a6, 40
    beqz.n  a11, .Lb_526221
    l16ui   a12, a6, 68
    beqz.n  a12, .Lb_526221
.Lb_526206:
    L32R    a13, lit_503ce0
    movi.n  a14, 1
    l32i    a13, a13, 0x3ac
    s32i.n  a14, a1, 48
    beqz.n  a13, .Lb_52621b
    movi.n  a10, 0
    movi.n  a11, 0
    movi.n  a12, 0
    call8   dc_set_beacon_update
.Lb_52621b:
    call8   cm_get_cur_bss
    call8   ro_remove_bss
.Lb_526221:
    l32i.n  a14, a1, 48
    beqz    a14, .Lb_526115
    l32i    a10, a1, 88
    call8   ro_alloc_bss
    s32i    a10, a1, 68
    s32i.n  a10, a1, 52
    bnez.n  a10, .Lb_526245
    L32R    a11, lit_503778
    L32R    a10, lit_50377c
    L32R    a9, lit_503dd0
    memw
    l32i    a9, a9, 68
    memw
.Lb_526245:
    l16ui   a10, a2, 0
    call8   dc_freq_to_chan_index
    l32i    a11, a1, 72
    L32R    a13, lit_503ce0
    movi    a14, 8
    add     a13, a10, a13
    l8ui    a12, a13, 60
    l32i    a10, a1, 68
    or      a12, a12, a14
    s8i     a12, a13, 60
    movi.n  a12, 2
    call8   ro_update_rssi
    l32i    a10, a1, 68
    movi.n  a11, 10
    movi.n  a12, 0
    call8   ro_update_connection_state_metric
    l32i    a10, a1, 68
    movi.n  a11, 5
    movi.n  a12, 0
    call8   ro_update_probe_count
    l32i    a10, a1, 68
    mov.n   a11, a6
    mov.n   a12, a4
    call8   dc_bss_record_init
    l32i    a10, a1, 68
    mov.n   a11, a6
    mov.n   a12, a4
    l32i    a13, a1, 64
    call8   dc_bss_record_update
    l32i    a10, a1, 68
    call8   ro_add_bss_to_roam_table
    j       .Lb_526115
.Lb_52629c:
    l32i    a14, a1, 84
    beqz    a14, .Lb_525e5a
    l8ui    a9, a7, 128
    beqz    a9, .Lb_525e5a
    l32i    a15, a7, 164
    bbci    a15, 1, .Lb_5262b8
    mov.n   a10, a5
    call8   pm_adhoc_ps_enabled
    beqz.n  a10, .Lb_5262c4
    l8ui    a9, a7, 128
.Lb_5262b8:
    beqz    a9, .Lb_525e5a
    l32i    a8, a7, 164
    extui   a8, a8, 0, 1
    beqz    a8, .Lb_525e5a
.Lb_5262c4:
    call8   cm_get_state_flags
    movi.n  a9, 9
    bnone   a9, a10, .Lb_5262e3
    l32i    a11, a1, 84
    addmi   a10, a5, 0x1000
    l32i.n  a10, a10, 4
    bne     a10, a11, .Lb_5262e3
    mov.n   a10, a5
    movi.n  a11, 12
    movi.n  a12, 1
    call8   wlan_disconnect
    j       .Lb_525e5a
.Lb_5262e3:
    l32i    a10, a1, 84
    call8   ro_remove_bss
    j       .Lb_525e5a
    .size dc_beacon_rx, . - dc_beacon_rx

# ---- dc_set_beacon_update  (code 0x9262ec, data view 0x5262ec, 133 bytes)  found by: call
#      module DC; name confidence high; dbglog
    .section .text.o5262ec, "ax", @progbits
    .balign 4
    .global dc_set_beacon_update
    .type dc_set_beacon_update, @function
dc_set_beacon_update:
    entry   a1, 32
    L32R    a10, lit_503dd4
    mov.n   a11, a2
    mov.n   a12, a4
    L32R    a7, lit_5031e8
    L32R    a5, lit_503ce0
    l32i    a8, a7, 0x1b0
    l32i.n  a6, a5, 0
    callx8  a8
    beqz    a2, .Lb_52636a
    l32i    a9, a5, 0x3ac
    beqz.n  a9, .Lb_526315
    movi.n  a10, 0
    movi.n  a11, 0
    movi.n  a12, 0
    call8   dc_set_beacon_update
.Lb_526315:
    s32i    a3, a5, 0x3ac
    s32i    a4, a5, 0x3b0
    movi    a9, 0x170
    add.n   a9, a6, a9
    l8ui    a11, a9, 128
    movi.n  a12, 1
    beqz.n  a11, .Lb_52634c
    l32i    a11, a6, 0x214
    l32i    a13, a5, 0x3cc
    bbci    a11, 0, .Lb_52634c
    beqz.n  a13, .Lb_526340
    L32R    a15, lit_5039f8
    L32R    a14, lit_5039fc
    memw
    l32i.n  a14, a14, 20
    memw
.Lb_526340:
    s32i    a12, a5, 0x3cc
    movi.n  a10, 2
    movi.n  a11, 1
    call8   pm_set_my_beacon_policy
    retw.n
.Lb_52634c:
    call8   cm_get_cur_bss
    movi.n  a12, 0
    l32i    a8, a7, 0x134
    l32i    a13, a5, 0x3ac
    l16ui   a11, a10, 32
    L32R    a10, lit_503cf4
    mull    a11, a11, a13
    callx8  a8
    movi.n  a10, 2
    call8   pm_set_all_beacon_policy
    retw.n
.Lb_52636a:
    movi.n  a10, 16
    call8   dc_beacon_update_complete
    retw.n
    .size dc_set_beacon_update, . - dc_set_beacon_update

# ---- dc_beacon_update_timeout  (code 0x926374, data view 0x526374, 10 bytes)  found by: pointer in data
#      module DC; name confidence high; callback of timer 0x510868
    .section .text.o526374, "ax", @progbits
    .balign 4
    .global dc_beacon_update_timeout
    .type dc_beacon_update_timeout, @function
dc_beacon_update_timeout:
    entry   a1, 32
    movi.n  a10, 0
    call8   dc_beacon_update_complete
    retw.n
    .size dc_beacon_update_timeout, . - dc_beacon_update_timeout

# ---- dc_beacon_update_complete  (code 0x92638c, data view 0x52638c, 140 bytes)  found by: call
#      module DC; name confidence high; emits DC_BEACON_UPDATE_COMPLETE
    .section .text.o52638c, "ax", @progbits
    .balign 4
    .global dc_beacon_update_complete
    .type dc_beacon_update_complete, @function
dc_beacon_update_complete:
    entry   a1, 32
    L32R    a10, lit_503dd8
    mov.n   a11, a2
    L32R    a3, lit_503ce0
    L32R    a5, lit_5031e8
    l32i.n  a4, a3, 0
    l32i    a8, a5, 0x1b0
    l32i    a12, a3, 0x3b0
    callx8  a8
    movi    a9, 0x170
    add.n   a9, a4, a9
    l8ui    a10, a9, 128
    movi.n  a4, 0
    beqz.n  a10, .Lb_5263dc
    l32i    a10, a9, 164
    l32i    a11, a3, 0x3cc
    bbci    a10, 0, .Lb_5263dc
    beqi    a11, 1, .Lb_5263cf
    L32R    a13, lit_503ddc
    L32R    a14, lit_5039f8
    L32R    a12, lit_503de0
    memw
    l32i    a12, a12, 68
    memw
.Lb_5263cf:
    s32i    a4, a3, 0x3cc
    movi.n  a10, 1
    movi.n  a11, 1
    call8   pm_set_my_beacon_policy
    j       .Lb_5263ea
.Lb_5263dc:
    l32i    a8, a5, 0x138
    L32R    a10, lit_503cf4
    callx8  a8
    movi.n  a10, 1
    call8   pm_set_all_beacon_policy
.Lb_5263ea:
    bnez.n  a2, .Lb_526404
    call8   cm_get_cur_bss
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i.n  a8, a8, 36
    mov.n   a5, a10
    callx8  a8
    mov.n   a11, a10
    movi.n  a12, 0
    mov.n   a10, a5
    call8   ro_update_rssi
.Lb_526404:
    l32i    a12, a3, 0x3b0
    beqz.n  a12, .Lb_526410
    movi.n  a10, 0
    mov.n   a11, a2
    callx8  a12
.Lb_526410:
    s32i    a4, a3, 0x3ac
    s32i    a4, a3, 0x3b0
    retw.n
    .size dc_beacon_update_complete, . - dc_beacon_update_complete

# ---- dc_end_search_beacon_update_comp_cb  (code 0x926418, data view 0x526418, 19 bytes)  found by: pointer in data
#      module DC; name confidence high; dbglog:DC_END_SEARCH_BEACON_UPDATE_COMP_CB; callers=2
    .section .text.o526418, "ax", @progbits
    .balign 4
    .global dc_end_search_beacon_update_comp_cb
    .type dc_end_search_beacon_update_comp_cb, @function
dc_end_search_beacon_update_comp_cb:
    entry   a1, 32
    L32R    a8, lit_5031e8
    mov.n   a11, a3
    l32i    a8, a8, 0x1ac
    L32R    a10, lit_503de4
    callx8  a8
    retw.n
    .size dc_end_search_beacon_update_comp_cb, . - dc_end_search_beacon_update_comp_cb

# ---- dc_report_bssinfo  (code 0x92642c, data view 0x52642c, 456 bytes)  found by: call, jump-table base, pointer in data
#      module DC; name confidence high; post-parse beacon dispatch on the 0x39c state; second host-event sink
    .section .text.o52642c, "ax", @progbits
    .balign 4
    .global dc_report_bssinfo
    .type dc_report_bssinfo, @function
dc_report_bssinfo:
    entry   a1, 96
    L32R    a11, lit_503ce0
    mov.n   a10, a6
    mov.n   a9, a2
    s32i.n  a2, a1, 28
    mov.n   a12, a4
    s32i.n  a7, a1, 36
    extui   a15, a5, 0, 8
    s32i.n  a15, a1, 44
    movi.n  a7, 0
    movi.n  a4, 0
    s32i.n  a12, a1, 32
    L32R    a2, lit_5031e8
    l32i.n  a6, a9, 16
    l32i.n  a14, a11, 52
    s32i.n  a14, a1, 52
    s32i.n  a6, a1, 48
    l32i    a11, a11, 0x39c
    l32i.n  a6, a6, 40
    bgeui   a11, 7, .Lb_52646d
    L32R    a8, lit_503de8
    L32R    a9, lit_503dec
    addx4   a8, a11, a8
    l32i.n  a8, a8, 0
    L32R    a5, lit_503ce0
    add.n   a8, a8, a9
    jx      a8
.Lb_52646d:
    L32R    a5, lit_503ce0
    l32i    a8, a2, 0x1ac
    L32R    a10, lit_503df0
    callx8  a8
    j       .Lb_526487
.Lb_52647c:
    l32i.n  a9, a1, 36
    addi.n  a9, a9, -1
.Lb_526480:
    movi.n  a11, 1
    movi.n  a4, 0
    moveqz  a4, a11, a9
.Lb_526487:
    l32i    a12, a5, 0x3d4
    l32i    a13, a5, 216
    bbci    a12, 0, .Lb_5264c1
    extui   a13, a13, 0, 1
    beqz    a13, .Lb_5265a5
    l32i.n  a14, a1, 52
    extui   a14, a14, 15, 1
    bnez    a14, .Lb_5265a5
    call8   cm_get_cur_bss
    l32i.n  a15, a1, 52
    extui   a15, a15, 13, 1
    beqz    a15, .Lb_5265ee
    addi    a13, a6, 16
    s32i.n  a13, a1, 24
    beqz.n  a10, .Lb_5264c4
    mov.n   a11, a13
    l32i    a8, a2, 200
    movi.n  a12, 6
    callx8  a8
    l32i.n  a13, a1, 24
    bnez.n  a10, .Lb_5264c4
    j       .Lb_5265a5
.Lb_5264c1:
    addi    a13, a6, 16
.Lb_5264c4:
    movi.n  a6, 1
    mov.n   a11, a13
    mov.n   a10, a1
    l32i    a8, a2, 192
    movi.n  a12, 6
    callx8  a8
    l32i.n  a11, a1, 48
    l32i    a12, a5, 0x3a0
    l32i.n  a9, a11, 40
    l16ui   a13, a11, 44
    addi    a9, a9, 24
    addi    a13, a13, -24
    s8i     a13, a11, 44
    s8i     a9, a11, 40
    srli    a13, a13, 8
    srli    a9, a9, 8
    s8i     a9, a11, 41
    s8i     a13, a11, 45
    srli    a9, a9, 8
    s8i     a9, a11, 42
    srli    a9, a9, 8
    s8i     a9, a11, 43
    beqz.n  a12, .Lb_52652d
    movi.n  a13, 2
    movi.n  a9, 1
    movi    a11, 32
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a11, .Lb_52652d
    .end transform
    and     a10, a9, a12
    slli    a9, a9, 1
    beqi    a10, 1, .Lb_526523
    bnei    a10, 2, .Lb_52652b
    l32i.n  a15, a3, 40
    or      a14, a7, a13
    movnez  a7, a14, a15
    j       .Lb_52652b
.Lb_526523:
    l32i.n  a11, a3, 52
    or      a8, a7, a6
    movnez  a7, a8, a11
.Lb_52652b:
    nop.n
.Lb_52652d:
    beqi    a4, 1, .Lb_526533
    beqz    a7, .Lb_5265a5
.Lb_526533:
    call8   co_get_cur_channel
    l16ui   a12, a10, 4
    l32i    a13, a5, 0x3a0
    extui   a12, a12, 9, 1
    bnez    a12, .Lb_5265a5
    bbsi    a13, 0, .Lb_52654d
    l32i.n  a15, a3, 52
    or      a14, a7, a6
    movnez  a7, a14, a15
.Lb_52654d:
    call8   co_get_cur_channel
    l32i    a8, a2, 192
    l32i.n  a9, a1, 44
    l16ui   a11, a10, 0
    addi.n  a12, a1, 8
    l32i.n  a10, a1, 32
    s8i     a11, a12, 0
    s8i     a9, a1, 11
    s8i     a10, a1, 10
    srli    a13, a11, 8
    addi.n  a10, a1, 14
    s8i     a13, a12, 1
    addi    a9, a9, -95
    s16i    a9, a1, 12
    mov.n   a11, a1
    movi.n  a12, 6
    callx8  a8
    l32i.n  a15, a1, 28
    addi.n  a10, a1, 8
    mov.n   a11, a15
    l32i.n  a15, a15, 16
    l32i    a8, a2, 0x2b0
    l32i.n  a14, a15, 40
    l16ui   a13, a15, 44
    mov.n   a12, a14
    s32i.n  a7, a1, 20
    sub     a14, a14, a15
    addi    a14, a14, -48
    extui   a14, a14, 0, 16
    callx8  a8
    beqz.n  a10, .Lb_5265a9
    l32i    a8, a2, 0x1a8
    L32R    a10, lit_503df4
    callx8  a8
.Lb_5265a5:
    movi.n  a2, 16
    retw.n
.Lb_5265a9:
    movi.n  a2, 28
    retw.n
.Lb_5265ad:
    movi.n  a4, 0
    j       .Lb_526487
.Lb_5265b2:
    s32i.n  a10, a1, 40
    beqz.n  a10, .Lb_5265c1
    call8   cm_get_cur_bss
    l32i.n  a11, a1, 40
    sub     a9, a10, a11
    beqz    a9, .Lb_526487
.Lb_5265c1:
    movi.n  a4, 1
    j       .Lb_526487
.Lb_5265c6:
    s32i.n  a10, a1, 40
    beqz    a10, .Lb_526487
    call8   cm_get_cur_bss
    l32i.n  a13, a1, 40
    sub     a12, a10, a13
    bnez    a12, .Lb_526487
    movi.n  a4, 1
    j       .Lb_526487
.Lb_5265db:
    l32i    a9, a1, 96
    j       .Lb_526480
.Lb_5265e1:
    l32i    a9, a1, 96
    addi.n  a9, a9, -1
    j       .Lb_526480
.Lb_5265e9:
    movi.n  a4, 1
    j       .Lb_526487
.Lb_5265ee:
    addi    a13, a6, 16
    j       .Lb_5264c4
    .size dc_report_bssinfo, . - dc_report_bssinfo

# ---- dc_param_ptr  (code 0x927000, data view 0x527000, 110 bytes)  found by: call, jump-table base, pointer in data
#      module DC; name confidence high; jump table 0x502960: id 0..10 -> address and length
    .section .text.o527000, "ax", @progbits
    .balign 4
    .global dc_param_ptr
    .type dc_param_ptr, @function
dc_param_ptr:
    entry   a1, 32
    movi.n  a6, 4
    movi.n  a7, 1
    movi.n  a4, 11
    bgeu    a2, a4, .Lb_52701f
    L32R    a5, lit_503e6c
    L32R    a8, lit_503e70
    addx4   a5, a2, a5
    l32i.n  a5, a5, 0
    L32R    a2, lit_503e7c
    add.n   a5, a5, a8
    jx      a5
.Lb_52701f:
    movi.n  a6, 0
    mov.n   a2, a6
    j       .Lb_527029
.Lb_527026:
    L32R    a2, lit_503e74
.Lb_527029:
    mov.n   a7, a6
    j       .Lb_527031
.Lb_52702e:
    L32R    a2, lit_503e78
.Lb_527031:
    mov.n   a6, a7
.Lb_527033:
    s32i.n  a6, a3, 0
    retw.n
.Lb_527037:
    j       .Lb_527033
.Lb_52703a:
    L32R    a2, lit_503e80
    j       .Lb_527033
.Lb_527040:
    L32R    a2, lit_503e84
    j       .Lb_527033
.Lb_527046:
    L32R    a2, lit_503da8
    j       .Lb_527033
.Lb_52704c:
    L32R    a2, lit_503e88
    j       .Lb_527033
.Lb_527052:
    L32R    a2, lit_503e8c
    j       .Lb_527033
.Lb_527058:
    L32R    a2, lit_503e90
    j       .Lb_527033
.Lb_52705e:
    mov.n   a6, a7
    L32R    a2, lit_503e94
    j       .Lb_527033
.Lb_527066:
    mov.n   a7, a6
    L32R    a2, lit_503e98
    j       .Lb_527031
    .size dc_param_ptr, . - dc_param_ptr

# ---- dc_set_param  (code 0x927070, data view 0x527070, 25 bytes)  found by: call
#      module DC; name confidence high; memcpy into dc_param_ptr(id)
    .section .text.o527070, "ax", @progbits
    .balign 4
    .global dc_set_param
    .type dc_set_param, @function
dc_set_param:
    entry   a1, 48
    mov.n   a10, a2
    mov.n   a11, a1
    call8   dc_param_ptr
    L32R    a8, lit_5031e8
    mov.n   a11, a3
    l32i    a8, a8, 192
    l32i.n  a12, a1, 0
    callx8  a8
    retw.n
    .size dc_set_param, . - dc_set_param

# ---- dc_get_param  (code 0x92708c, data view 0x52708c, 29 bytes)  found by: call
#      module DC; name confidence high; memcpy from dc_param_ptr(id)
    .section .text.o52708c, "ax", @progbits
    .balign 4
    .global dc_get_param
    .type dc_get_param, @function
dc_get_param:
    entry   a1, 48
    mov.n   a10, a2
    mov.n   a11, a1
    call8   dc_param_ptr
    l32i.n  a12, a1, 0
    L32R    a8, lit_5031e8
    mov.n   a11, a10
    l32i    a8, a8, 192
    mov.n   a10, a3
    callx8  a8
    l32i.n  a2, a1, 0
    retw.n
    .size dc_get_param, . - dc_get_param
