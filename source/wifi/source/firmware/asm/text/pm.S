# pm.S - functions of module PM; one section per function (.text.o<stock address>), placed by athwlan.ld

# ---- wlan_keepalive_timeout  (code 0x917288, data view 0x517288, 94 bytes)  found by: pointer in data
#      module PM; name confidence high; callback of 0x507278; null frame after interval x 1000 ticks without transmit
    .section .text.o517288, "ax", @progbits
    .balign 4
    .global wlan_keepalive_timeout
    .type wlan_keepalive_timeout, @function
wlan_keepalive_timeout:
    entry   a1, 32
    L32R    a4, lit_5031e8
    l32i    a8, a4, 88
    l32i    a2, a3, 0x1e0
    callx8  a8
    addmi   a9, a2, 0x400
    l8ui    a9, a9, 108
    addmi   a11, a3, 0x1100
    beqz.n  a9, .Lb_5172d9
    l32i    a11, a11, 192
    beqz.n  a11, .Lb_5172d9
    l32i    a12, a3, 0x24c
    movi    a15, 0x3e8
    beqz.n  a12, .Lb_5172e4
    l32i    a14, a3, 0x1e0
    addmi   a14, a14, 0x400
    l8ui    a14, a14, 108
    l32i    a13, a3, 0x264
    mul16s  a14, a14, a15
    add.n   a13, a13, a14
    bgeu    a13, a10, .Lb_5172e4
    call8   pm_is_ps_announced
    movi.n  a11, 3
    L32R    a15, lit_503340
    movi.n  a12, 0
    movi.n  a13, 0
    movnez  a12, a15, a10
    mov.n   a10, a3
    call8   txrx_send_null
    retw.n
.Lb_5172d9:
    movi    a10, 0x458
    l32i    a8, a4, 0x138
    add.n   a10, a2, a10
    callx8  a8
.Lb_5172e4:
    retw.n
    .size wlan_keepalive_timeout, . - wlan_keepalive_timeout

# ---- wlan_keepalive_set  (code 0x9172e8, data view 0x5172e8, 42 bytes)  found by: call
#      module PM; name confidence medium; stores interval byte state+0x46c; WMI 0x3d
    .section .text.o5172e8, "ax", @progbits
    .balign 4
    .global wlan_keepalive_set
    .type wlan_keepalive_set, @function
wlan_keepalive_set:
    entry   a1, 32
    l32i    a9, a2, 0x1e0
    addmi   a9, a9, 0x400
    s8i     a3, a9, 108
    l32i    a8, a2, 0x24c
    bnei    a8, 4, .Lb_517310
    beqz.n  a3, .Lb_517310
    movi    a11, 0x16a
    add.n   a11, a2, a11
    l16ui   a10, a11, 254
    movi    a12, 0x400
    or      a10, a10, a12
    s16i    a10, a11, 254
    call8   cm_reconnect
.Lb_517310:
    retw.n
    .size wlan_keepalive_set, . - wlan_keepalive_set

# ---- wlan_keepalive_get  (code 0x917314, data view 0x517314, 29 bytes)  found by: call
#      module PM; name confidence medium; returns the interval byte when configured
    .section .text.o517314, "ax", @progbits
    .balign 4
    .global wlan_keepalive_get
    .type wlan_keepalive_get, @function
wlan_keepalive_get:
    entry   a1, 32
    movi    a8, 0x128
    add.n   a2, a2, a8
    l16ui   a3, a2, 0x140
    bbsi    a3, 9, .Lb_517326
    movi.n  a2, 0
    retw.n
.Lb_517326:
    l32i    a2, a2, 184
    addmi   a2, a2, 0x400
    l8ui    a2, a2, 108
    retw.n
    .size wlan_keepalive_get, . - wlan_keepalive_get

# ---- pm_set_state  (code 0x917350, data view 0x517350, 211 bytes)  found by: call
#      module PM; name confidence high; dbglog PM_SET_STATE; 1 SLEEP 2 AWAKE 3 AWAKE for PS-poll/service period
    .section .text.o517350, "ax", @progbits
    .balign 4
    .global pm_set_state
    .type pm_set_state, @function
pm_set_state:
    entry   a1, 32
    L32R    a3, lit_5033d4
    L32R    a5, lit_50328c
    l8ui    a13, a3, 75
    l32i    a4, a3, 4
    slli    a13, a13, 24
    srai    a13, a13, 24
    beqi    a2, 1, .Lb_517398
    addi    a14, a2, -2
    beqz    a14, .Lb_5173f3
    addi    a15, a2, -3
    bnez    a15, .Lb_5173dd
    bnez    a13, .Lb_51738a
    s32i    a2, a3, 4
    movi.n  a10, 2
    movi.n  a11, 4
    call8   pm_set_powermode
    l8ui    a13, a3, 75
    slli    a13, a13, 24
    srai    a13, a13, 24
.Lb_51738a:
    addi.n  a13, a13, 1
    slli    a13, a13, 24
    srai    a13, a13, 24
    s8i     a13, a3, 75
    j       .Lb_5173dd
.Lb_517398:
    addi    a13, a13, -1
    slli    a13, a13, 24
    srai    a13, a13, 24
    s8i     a13, a3, 75
    bnez    a13, .Lb_5173dd
    movi    a10, 1
    movi.n  a11, 4
    call8   pm_set_powermode
    l8ui    a14, a3, 78
    s32i.n  a2, a3, 4
    beqz.n  a14, .Lb_5173cc
    l32i.n  a15, a3, 16
    bnei    a15, 1, .Lb_5173cc
    bnei    a4, 2, .Lb_5173d4
    l32i.n  a8, a5, 0
    l32i    a8, a8, 132
    L32R    a10, lit_5033d8
    callx8  a8
    call8   pm_apsd_restart
.Lb_5173cc:
    bnei    a4, 2, .Lb_5173d4
    movi.n  a9, 0
    s32i    a9, a3, 0x110
.Lb_5173d4:
    l8ui    a13, a3, 75
    slli    a13, a13, 24
    srai    a13, a13, 24
.Lb_5173dd:
    mov.n   a12, a4
    L32R    a10, lit_5033dc
    L32R    a8, lit_5031e8
    slli    a11, a13, 16
    l32i    a8, a8, 0x1b0
    or      a11, a2, a11
    callx8  a8
    retw.n
.Lb_5173f3:
    bnez    a13, .Lb_51738a
    l8ui    a12, a3, 78
    s32i    a2, a3, 4
    beqz    a12, .Lb_517410
    l32i    a13, a3, 16
    bnei    a13, 1, .Lb_517410
    l32i.n  a8, a5, 0
    l32i    a8, a8, 128
    L32R    a10, lit_5033d8
    callx8  a8
.Lb_517410:
    movi.n  a10, 2
    movi.n  a11, 4
    call8   pm_set_powermode
    l8ui    a13, a3, 75
    slli    a13, a13, 24
    srai    a13, a13, 24
    j       .Lb_51738a
    .size pm_set_state, . - pm_set_state

# ---- pm_apsd_sp_end  (code 0x917424, data view 0x517424, 64 bytes)  found by: call
#      module PM; name confidence medium; ends a U-APSD service period; pm_set_state(1); CORRECTS pm_exit_sleep
    .section .text.o517424, "ax", @progbits
    .balign 4
    .global pm_apsd_sp_end
    .type pm_apsd_sp_end, @function
pm_apsd_sp_end:
    entry   a1, 32
    L32R    a2, lit_5033d4
    l8ui    a8, a2, 226
    beqz.n  a8, .Lb_517462
    movi.n  a10, 1
    call8   pm_set_state
    movi.n  a3, 0
    l8ui    a9, a2, 156
    s8i     a3, a2, 226
    beqz.n  a9, .Lb_51744d
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x138
    L32R    a10, lit_5033e0
    callx8  a8
    s8i     a3, a2, 156
.Lb_51744d:
    l8ui    a9, a2, 223
    l32i.n  a10, a2, 12
    beqz.n  a9, .Lb_51745f
    bnez.n  a10, .Lb_51745f
    l8ui    a10, a2, 184
    s8i     a3, a2, 184
    call8   txrx_resume_data_txq
.Lb_51745f:
    call8   pm_apsd_arm_trigger_timer
.Lb_517462:
    retw.n
    .size pm_apsd_sp_end, . - pm_apsd_sp_end

# ---- pm_apsd_sp_start  (code 0x917464, data view 0x517464, 93 bytes)  found by: call
#      module PM; name confidence medium; opens a service period; pm_set_state(3); CORRECTS pm_enter_sleep
    .section .text.o517464, "ax", @progbits
    .balign 4
    .global pm_apsd_sp_start
    .type pm_apsd_sp_start, @function
pm_apsd_sp_start:
    entry   a1, 32
    L32R    a2, lit_5033d4
    L32R    a12, lit_50327c
    l8ui    a8, a2, 226
    L32R    a11, lit_5033e4
    beqz.n  a8, .Lb_517480
    L32R    a9, lit_5033e8
    memw
    l32i.n  a9, a9, 0
    memw
.Lb_517480:
    l8ui    a13, a2, 223
    beqz.n  a13, .Lb_517496
    l8ui    a3, a2, 221
    mov.n   a10, a3
    call8   txrx_pause_data_txq
    l8ui    a14, a2, 184
    or      a14, a14, a3
    s8i     a14, a2, 184
.Lb_517496:
    l8ui    a15, a2, 180
    L32R    a3, lit_5031e8
    beqz.n  a15, .Lb_5174ac
    l32i    a8, a3, 0x138
    L32R    a10, lit_5033ec
    callx8  a8
    movi.n  a9, 0
    s8i     a9, a2, 180
.Lb_5174ac:
    l32i    a8, a3, 88
    callx8  a8
    s32i    a10, a2, 0x104
    movi.n  a9, 1
    s8i     a9, a2, 226
    movi.n  a10, 3
    call8   pm_set_state
    retw.n
    .size pm_apsd_sp_start, . - pm_apsd_sp_start

# ---- pm_apsd_send_trigger  (code 0x9174c4, data view 0x5174c4, 87 bytes)  found by: call
#      module PM; name confidence medium; service period start plus null trigger frame flags 0x6400
    .section .text.o5174c4, "ax", @progbits
    .balign 4
    .global pm_apsd_send_trigger
    .type pm_apsd_send_trigger, @function
pm_apsd_send_trigger:
    entry   a1, 32
    L32R    a3, lit_5033d4
    l8ui    a8, a3, 220
    bnez.n  a8, .Lb_5174e0
    L32R    a11, lit_50327c
    L32R    a10, lit_5033f0
    L32R    a9, lit_5033f4
    memw
    l32i.n  a9, a9, 20
    memw
.Lb_5174e0:
    call8   pm_apsd_sp_start
    l8ui    a12, a3, 221
    bbs     a12, a2, .Lb_5174ec
    l32i    a2, a3, 0x108
.Lb_5174ec:
    addx4   a10, a2, a3
    l32i    a9, a10, 228
    extui   a11, a2, 0, 8
    beqi    a9, -1, .Lb_517500
    l32i    a13, a3, 0x104
    add.n   a13, a13, a9
    s32i    a13, a10, 244
.Lb_517500:
    l8ui    a14, a3, 225
    l32i.n  a10, a3, 0
    beqz.n  a14, .Lb_517511
    L32R    a12, lit_5033f8
    movi.n  a13, 2
    call8   txrx_send_pspoll
    retw.n
.Lb_517511:
    L32R    a12, lit_5033f8
    movi.n  a13, 2
    call8   txrx_send_null
    retw.n
    .size pm_apsd_send_trigger, . - pm_apsd_send_trigger

# ---- pm_pspoll_done  (code 0x91751c, data view 0x51751c, 43 bytes)  found by: call
#      module PM; name confidence high; clears pm[0x4f], cancels PS-poll timer, pm_set_state(1)
    .section .text.o51751c, "ax", @progbits
    .balign 4
    .global pm_pspoll_done
    .type pm_pspoll_done, @function
pm_pspoll_done:
    entry   a1, 32
    L32R    a2, lit_5033d4
    movi.n  a3, 0
    l8ui    a8, a2, 79
    l8ui    a9, a2, 108
    beqz.n  a8, .Lb_517545
    s8i     a3, a2, 79
    beqz.n  a9, .Lb_517540
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x138
    addi    a10, a2, 88
    callx8  a8
    s8i     a3, a2, 108
.Lb_517540:
    movi.n  a10, 1
    call8   pm_set_state
.Lb_517545:
    retw.n
    .size pm_pspoll_done, . - pm_pspoll_done

# ---- pm_stop_idle_timer  (code 0x917548, data view 0x517548, 38 bytes)  found by: call
#      module PM; name confidence high; cancels 0x507300 and pm_set_state(1)
    .section .text.o517548, "ax", @progbits
    .balign 4
    .global pm_stop_idle_timer
    .type pm_stop_idle_timer, @function
pm_stop_idle_timer:
    entry   a1, 32
    L32R    a2, lit_5033d4
    l8ui    a9, a2, 132
    bnei    a9, 1, .Lb_51756c
    beqz.n  a9, .Lb_517567
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x138
    addi    a10, a2, 112
    callx8  a8
    movi.n  a9, 0
    s8i     a9, a2, 132
.Lb_517567:
    movi.n  a10, 1
    call8   pm_set_state
.Lb_51756c:
    retw.n
    .size pm_stop_idle_timer, . - pm_stop_idle_timer

# ---- pm_cancel_ps_states  (code 0x917570, data view 0x517570, 49 bytes)  found by: call
#      module PM; name confidence high; pm_pspoll_done plus service period end
    .section .text.o517570, "ax", @progbits
    .balign 4
    .global pm_cancel_ps_states
    .type pm_cancel_ps_states, @function
pm_cancel_ps_states:
    entry   a1, 32
    L32R    a2, lit_5033e0
    movi.n  a8, 1
    s8i     a8, a2, 212
    call8   pm_pspoll_done
    l8ui    a9, a2, 84
    movi.n  a3, 0
    beqz.n  a9, .Lb_51759c
    call8   pm_apsd_sp_end
    l8ui    a10, a2, 44
    beqz.n  a10, .Lb_51759c
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x138
    L32R    a10, lit_5033ec
    callx8  a8
    s8i     a3, a2, 44
.Lb_51759c:
    s8i     a3, a2, 212
    retw.n
    .size pm_cancel_ps_states, . - pm_cancel_ps_states

# ---- pm_apsd_restart  (code 0x9175a4, data view 0x5175a4, 51 bytes)  found by: call
#      module PM; name confidence medium; recomputes next trigger time and arms the trigger timer
    .section .text.o5175a4, "ax", @progbits
    .balign 4
    .global pm_apsd_restart
    .type pm_apsd_restart, @function
pm_apsd_restart:
    entry   a1, 32
    L32R    a2, lit_5033d4
    l8ui    a8, a2, 220
    beqz.n  a8, .Lb_5175d5
    L32R    a8, lit_5031e8
    l32i    a8, a8, 88
    callx8  a8
    mov.n   a9, a2
    movi    a11, 4
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a11, .Lb_5175d2
    .end transform
    l32i    a11, a9, 228
    beqi    a11, -1, .Lb_5175cf
    add     a12, a10, a11
    addi    a12, a12, 2
    s32i    a12, a9, 244
.Lb_5175cf:
    addi    a9, a9, 4
.Lb_5175d2:
    call8   pm_apsd_arm_trigger_timer
.Lb_5175d5:
    retw.n
    .size pm_apsd_restart, . - pm_apsd_restart

# ---- pm_finish_transition  (code 0x9175d8, data view 0x5175d8, 40 bytes)  found by: call
#      module PM; name confidence high; ends pm[0xc] transition; pm_set_state(1) for 3,4; resumes queues
    .section .text.o5175d8, "ax", @progbits
    .balign 4
    .global pm_finish_transition
    .type pm_finish_transition, @function
pm_finish_transition:
    entry   a1, 32
    L32R    a3, lit_5033d4
    l32i.n  a9, a3, 12
    beqz.n  a9, .Lb_5175fe
    addi    a8, a9, -3
    bgeui   a8, 2, .Lb_5175ed
    movi.n  a10, 1
    call8   pm_set_state
.Lb_5175ed:
    movi.n  a11, 0
    l8ui    a10, a3, 184
    s32i.n  a11, a3, 12
    beqz.n  a10, .Lb_5175fe
    beqz.n  a2, .Lb_5175fe
    s8i     a11, a3, 184
    call8   txrx_resume_data_txq
.Lb_5175fe:
    retw.n
    .size pm_finish_transition, . - pm_finish_transition

# ---- pm_start_sleep  (code 0x917600, data view 0x517600, 99 bytes)  found by: call
#      module PM; name confidence high; pause queues, pm[0xc]=3, drain wait 0x1869f client 2
    .section .text.o517600, "ax", @progbits
    .balign 4
    .global pm_start_sleep
    .type pm_start_sleep, @function
pm_start_sleep:
    entry   a1, 32
    L32R    a2, lit_5033d4
    L32R    a11, lit_5033fc
    l32i.n  a8, a2, 4
    L32R    a10, lit_503400
    beqi    a8, 2, .Lb_51761c
    L32R    a9, lit_503404
    memw
    l32i.n  a9, a9, 0
    memw
.Lb_51761c:
    l32i.n  a12, a2, 12
    bnez.n  a12, .Lb_51763c
    l8ui    a3, a2, 184
    movi.n  a8, 15
    xor     a3, a3, a8
    extui   a3, a3, 0, 8
    mov.n   a10, a3
    call8   txrx_pause_data_txq
    l8ui    a9, a2, 184
    or      a9, a9, a3
    s8i     a9, a2, 184
    j       .Lb_517641
.Lb_51763c:
    movi.n  a10, 0
    call8   pm_finish_transition
.Lb_517641:
    movi.n  a11, 3
    l8ui    a10, a2, 80
    s32i.n  a11, a2, 12
    bnez.n  a10, .Lb_517661
    l32i.n  a10, a2, 0
    movi.n  a12, 1
    L32R    a11, lit_503408
    s8i     a12, a2, 80
    movi.n  a12, 2
    call8   txrx_wait_for_txq_drain
    bnei    a10, 2, .Lb_517661
    l32i.n  a10, a2, 0
    call8   pm_txq_drained_cb
.Lb_517661:
    retw.n
    .size pm_start_sleep, . - pm_start_sleep

# ---- pm_wakeup  (code 0x917664, data view 0x517664, 137 bytes)  found by: call
#      module PM; name confidence high; (send_null, start_idle_timer); pause, pm_set_state(2), drain wait; trace PM_SET_STATE 0x10002 0x1
    .section .text.o517664, "ax", @progbits
    .balign 4
    .global pm_wakeup
    .type pm_wakeup, @function
pm_wakeup:
    entry   a1, 32
    L32R    a4, lit_5033d4
    l32i.n  a8, a4, 4
    l32i.n  a9, a4, 12
    addi    a8, a8, -2
    bnez    a8, .Lb_5176ce
    beqz    a9, .Lb_5176cc
.Lb_517677:
    movi.n  a10, 0
    call8   pm_finish_transition
.Lb_51767c:
    movi.n  a5, 1
    movi.n  a9, 2
    moveqz  a9, a5, a2
    s32i.n  a9, a4, 12
    beqz.n  a3, .Lb_5176a7
    L32R    a2, lit_5031e8
    l32i    a8, a2, 88
    callx8  a8
    s8i     a5, a4, 132
    s8i     a5, a4, 133
    l32i    a11, a4, 188
    movi.n  a12, 1
    s32i    a10, a4, 0x118
    l32i    a8, a2, 0x134
    L32R    a10, lit_50340c
    callx8  a8
.Lb_5176a7:
    call8   pm_cancel_ps_states
    movi    a10, 2
    call8   pm_set_state
    l8ui    a9, a4, 80
    bnez    a9, .Lb_5176cc
    s8i     a5, a4, 80
    l32i    a10, a4, 0
    L32R    a11, lit_503408
    movi.n  a12, 2
    call8   txrx_wait_for_txq_drain
    bnei    a10, 2, .Lb_5176cc
    l32i.n  a10, a4, 0
    call8   pm_txq_drained_cb
.Lb_5176cc:
    retw.n
.Lb_5176ce:
    bnez    a9, .Lb_517677
    l8ui    a5, a4, 184
    movi.n  a8, 15
    xor     a5, a5, a8
    extui   a5, a5, 0, 8
    mov.n   a10, a5
    call8   txrx_pause_data_txq
    l8ui    a9, a4, 184
    or      a9, a9, a5
    s8i     a9, a4, 184
    j       .Lb_51767c
    .size pm_wakeup, . - pm_wakeup

# ---- pm_send_pspoll  (code 0x9176f0, data view 0x5176f0, 63 bytes)  found by: call
#      module PM; name confidence high; PS-poll via 51b394 while budget pm[0xc4], else pm_wakeup(1,1)
    .section .text.o5176f0, "ax", @progbits
    .balign 4
    .global pm_send_pspoll
    .type pm_send_pspoll, @function
pm_send_pspoll:
    entry   a1, 32
    L32R    a3, lit_5033d4
    l32i    a8, a3, 196
    l8ui    a9, a3, 79
    beqz.n  a8, .Lb_517726
    bnez.n  a9, .Lb_51770a
    movi.n  a10, 3
    call8   pm_set_state
    movi.n  a10, 1
    s8i     a10, a3, 79
.Lb_51770a:
    l32i.n  a10, a3, 0
    movi.n  a11, 4
    L32R    a12, lit_503340
    movi.n  a14, 2
    extui   a13, a2, 0, 16
    or      a13, a13, a14
    call8   txrx_send_pspoll
    l32i    a15, a3, 196
    addi.n  a15, a15, -1
    s32i    a15, a3, 196
    retw.n
.Lb_517726:
    movi.n  a10, 1
    movi.n  a11, 1
    call8   pm_wakeup
    retw.n
    .size pm_send_pspoll, . - pm_send_pspoll

# ---- pm_infra_conn_notify  (code 0x917730, data view 0x517730, 212 bytes)  found by: call
#      module PM; name confidence high; connect/disconnect handling in infrastructure mode
    .section .text.o517730, "ax", @progbits
    .balign 4
    .global pm_infra_conn_notify
    .type pm_infra_conn_notify, @function
pm_infra_conn_notify:
    entry   a1, 64
    movi.n  a5, 0
    L32R    a3, lit_503410
    L32R    a4, lit_50328c
    beqz    a2, .Lb_5177c1
    l32i.n  a8, a4, 0
    l32i.n  a8, a8, 24
    mov.n   a10, a1
    callx8  a8
    l32i    a11, a3, 0x100
    l32i    a12, a3, 140
    l32i    a9, a3, 244
    l32i.n  a13, a1, 16
    L32R    a14, lit_5033d4
    l32i    a15, a3, 0x114
    l32i    a8, a3, 248
    s32i    a8, a3, 132
    s32i    a15, a3, 228
    s32i    a5, a14, 216
    s8i     a5, a14, 79
    s8i     a5, a14, 226
    s8i     a5, a14, 184
    s32i.n  a5, a14, 12
    s32i    a13, a14, 204
    srli    a9, a9, 1
    srli    a12, a12, 1
    minu    a11, a11, a12
    s32i    a9, a3, 128
    s32i    a11, a3, 148
    l8ui    a11, a3, 232
    bnez.n  a9, .Lb_51778b
    movi.n  a9, 1
    s32i    a9, a3, 128
.Lb_51778b:
    s8i     a5, a3, 234
    slli    a11, a11, 24
    srai    a11, a11, 24
    beqz.n  a11, .Lb_5177ac
    l32i.n  a8, a4, 0
    l32i    a8, a8, 240
    callx8  a8
    l32i.n  a8, a4, 0
    movi    a9, 0x200
    l32i    a8, a8, 236
    or      a10, a10, a9
    callx8  a8
.Lb_5177ac:
    movi.n  a10, 0
    movi.n  a11, 1
    call8   pm_wakeup
    l32i.n  a8, a4, 0
    l32i    a8, a8, 132
    L32R    a10, lit_50333c
    callx8  a8
    j       .Lb_5177ff
.Lb_5177c1:
    movi    a10, 1
    call8   pm_finish_transition
    call8   pm_stop_idle_timer
    call8   pm_cancel_ps_states
    l8ui    a10, a3, 124
    beqz    a10, .Lb_5177d9
    s8i     a5, a3, 124
    call8   txrx_resume_data_txq
.Lb_5177d9:
    s8i     a5, a3, 16
    s32i    a5, a3, 24
    s32i    a5, a3, 240
    l8ui    a9, a3, 234
    s8i     a5, a3, 20
    beqz.n  a9, .Lb_5177f4
    s8i     a5, a3, 234
    movi.n  a10, 1
    movi.n  a11, 1
    call8   pm_set_my_beacon_policy
.Lb_5177f4:
    l32i.n  a8, a4, 0
    l32i    a8, a8, 128
    L32R    a10, lit_503414
    callx8  a8
.Lb_5177ff:
    call8   pm_update_apsd_state
    retw.n
    .size pm_infra_conn_notify, . - pm_infra_conn_notify

# ---- pm_infra_enable  (code 0x917804, data view 0x517804, 72 bytes)  found by: call
#      module PM; name confidence high; applies pm_enable while associated
    .section .text.o517804, "ax", @progbits
    .balign 4
    .global pm_infra_enable
    .type pm_infra_enable, @function
pm_infra_enable:
    entry   a1, 32
    L32R    a10, lit_5033d4
    l8ui    a9, a10, 76
    slli    a9, a9, 24
    srai    a9, a9, 24
    beqz.n  a2, .Lb_51781e
    beqz.n  a9, .Lb_51782a
    movi.n  a10, 1
    call8   pm_set_state
    retw.n
.Lb_51781e:
    beqz.n  a9, .Lb_51782f
    call8   pm_stop_idle_timer
    movi.n  a10, 2
    call8   pm_set_state
    retw.n
.Lb_51782a:
    call8   pm_start_sleep
    retw.n
.Lb_51782f:
    l32i.n  a11, a10, 4
    movi.n  a2, 1
    bnei    a11, 2, .Lb_51783b
    l32i.n  a12, a10, 12
    bnei    a12, 4, .Lb_51783e
.Lb_51783b:
    j       .Lb_517840
.Lb_51783e:
    movi.n  a2, 0
.Lb_517840:
    call8   pm_stop_idle_timer
    mov.n   a10, a2
    movi.n  a11, 0
    call8   pm_wakeup
    retw.n
    .size pm_infra_enable, . - pm_infra_enable

# ---- pm_apsd_sp_timeout  (code 0x91784c, data view 0x51784c, 17 bytes)  found by: pointer in data
#      module PM; name confidence high; callback of timer 0x507318
    .section .text.o51784c, "ax", @progbits
    .balign 4
    .global pm_apsd_sp_timeout
    .type pm_apsd_sp_timeout, @function
pm_apsd_sp_timeout:
    entry   a1, 32
    L32R    a9, lit_5033d4
    l8ui    a8, a9, 157
    s8i     a8, a9, 156
    call8   pm_apsd_sp_end
    retw.n
    .size pm_apsd_sp_timeout, . - pm_apsd_sp_timeout

# ---- pm_pspoll_timeout  (code 0x917860, data view 0x517860, 17 bytes)  found by: pointer in data
#      module PM; name confidence high; callback of timer 0x5072e8
    .section .text.o517860, "ax", @progbits
    .balign 4
    .global pm_pspoll_timeout
    .type pm_pspoll_timeout, @function
pm_pspoll_timeout:
    entry   a1, 32
    L32R    a9, lit_5033d4
    l8ui    a8, a9, 109
    s8i     a8, a9, 108
    call8   pm_pspoll_done
    retw.n
    .size pm_pspoll_timeout, . - pm_pspoll_timeout

# ---- pm_idle_timeout  (code 0x917874, data view 0x517874, 109 bytes)  found by: pointer in data
#      module PM; name confidence high; callback of timer 0x507300; the idle test
    .section .text.o517874, "ax", @progbits
    .balign 4
    .global pm_idle_timeout
    .type pm_idle_timeout, @function
pm_idle_timeout:
    entry   a1, 32
    L32R    a3, lit_5033d4
    addi    a2, a3, 112
    l8ui    a9, a3, 133
    l8ui    a8, a3, 76
    s8i     a9, a3, 132
    slli    a8, a8, 24
    srai    a8, a8, 24
    bnez    a8, .Lb_5178df
    l8ui    a11, a2, 182
    bnez    a11, .Lb_5178df
    l8ui    a12, a2, 236
    slli    a12, a12, 24
    srai    a12, a12, 24
    bnez.n  a12, .Lb_5178df
    l8ui    a13, a3, 64
    slli    a13, a13, 24
    srai    a13, a13, 24
    bgei    a13, 2, .Lb_5178df
    call8   txrx_is_busy
    bnez.n  a10, .Lb_5178df
    l32i.n  a14, a3, 12
    bnez.n  a14, .Lb_5178df
    L32R    a4, lit_5031e8
    l32i    a8, a4, 88
    callx8  a8
    l32i    a11, a3, 0x118
    l32i    a9, a3, 0x130
    sub     a10, a10, a11
    bgeu    a9, a10, .Lb_5178df
    l8ui    a12, a3, 132
    beqz.n  a12, .Lb_5178dc
    l32i    a8, a4, 0x138
    mov.n   a10, a2
    callx8  a8
    movi.n  a9, 0
    s8i     a9, a3, 132
.Lb_5178dc:
    call8   pm_start_sleep
.Lb_5178df:
    retw.n
    .size pm_idle_timeout, . - pm_idle_timeout

# ---- pm_apsd_trigger_timeout  (code 0x9178e4, data view 0x5178e4, 20 bytes)  found by: pointer in data
#      module PM; name confidence high; callback of timer 0x507330
    .section .text.o5178e4, "ax", @progbits
    .balign 4
    .global pm_apsd_trigger_timeout
    .type pm_apsd_trigger_timeout, @function
pm_apsd_trigger_timeout:
    entry   a1, 32
    L32R    a10, lit_5033d4
    l8ui    a11, a10, 181
    s8i     a11, a10, 180
    l32i    a10, a10, 0x10c
    call8   pm_apsd_send_trigger
    retw.n
    .size pm_apsd_trigger_timeout, . - pm_apsd_trigger_timeout

# ---- pm_apsd_arm_trigger_timer  (code 0x9178f8, data view 0x5178f8, 138 bytes)  found by: call
#      module PM; name confidence medium; arms 0x507330 for the next due trigger
    .section .text.o5178f8, "ax", @progbits
    .balign 4
    .global pm_apsd_arm_trigger_timer
    .type pm_apsd_arm_trigger_timer, @function
pm_apsd_arm_trigger_timer:
    entry   a1, 32
    L32R    a10, lit_5033d4
    l32i.n  a8, a10, 4
    l8ui    a9, a10, 76
    addi    a8, a8, -2
    beqz    a8, .Lb_517980
    slli    a9, a9, 24
    srai    a9, a9, 24
    bnez    a9, .Lb_517980
    L32R    a2, lit_5033e0
    l8ui    a11, a2, 158
    bnez    a11, .Lb_517980
    l8ui    a12, a2, 212
    l8ui    a13, a2, 90
    slli    a12, a12, 24
    srai    a12, a12, 24
    bnez    a12, .Lb_517980
    bnez    a13, .Lb_517980
    movi.n  a11, 0
    movi    a3, -1
    movi    a14, 4
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a14, .Lb_517947
    .end transform
    l32i    a12, a10, 244
    addi.n  a10, a10, 4
    bgeu    a12, a3, .Lb_517945
    mov.n   a3, a12
    s32i    a11, a2, 132
.Lb_517945:
    addi.n  a11, a11, 1
.Lb_517947:
    movi.n  a6, 0
    L32R    a4, lit_5031e8
    l8ui    a15, a2, 44
    L32R    a5, lit_5033ec
    beqz.n  a15, .Lb_51795f
    l32i    a8, a4, 0x138
    mov.n   a10, a5
    callx8  a8
    s8i     a6, a2, 44
.Lb_51795f:
    beqi    a3, -1, .Lb_517980
    l32i    a8, a4, 88
    callx8  a8
    s8i     a6, a2, 45
    movi.n  a12, 0
    l32i    a8, a4, 0x134
    movi.n  a9, 1
    sub     a11, a3, a10
    max     a11, a11, a6
    s8i     a9, a2, 44
    mov.n   a10, a5
    callx8  a8
.Lb_517980:
    retw.n
    .size pm_apsd_arm_trigger_timer, . - pm_apsd_arm_trigger_timer

# ---- pm_tim_handler  (code 0x917984, data view 0x517984, 106 bytes)  found by: pointer in data
#      module PM; name confidence high; interrupt 0x80 handler registered in pm_init
    .section .text.o517984, "ax", @progbits
    .balign 4
    .global pm_tim_handler
    .type pm_tim_handler, @function
pm_tim_handler:
    entry   a1, 32
    call8   btcoex_tim_gate
    bnei    a10, 4, .Lb_517991
.Lb_51798d:
    movi.n  a2, 0
    retw.n
.Lb_517991:
    L32R    a9, lit_5033d4
    l32i.n  a8, a9, 4
    l8ui    a10, a9, 76
    beqi    a8, 2, .Lb_51798d
    slli    a10, a10, 24
    srai    a10, a10, 24
    bnez    a10, .Lb_51798d
    L32R    a11, lit_503418
    l8ui    a12, a11, 150
    bnez    a12, .Lb_51798d
    l8ui    a13, a11, 204
    l8ui    a14, a11, 80
    slli    a13, a13, 24
    srai    a13, a13, 24
    bnez    a13, .Lb_51798d
    beqz.n  a14, .Lb_5179d4
    l32i    a15, a11, 180
    bnei    a15, 2, .Lb_51798d
    l8ui    a8, a11, 82
    bnez    a8, .Lb_51798d
    l32i    a10, a11, 120
    call8   pm_apsd_send_trigger
    j       .Lb_51798d
.Lb_5179d4:
    l8ui    a9, a11, 81
    beqz.n  a9, .Lb_5179df
    l32i    a10, a11, 184
    bnei    a10, 4, .Lb_51798d
.Lb_5179df:
    movi.n  a10, 0
    l32i.n  a12, a11, 48
    s32i.n  a12, a11, 52
    s32i    a10, a11, 140
    call8   pm_send_pspoll
    j       .Lb_51798d
    .size pm_tim_handler, . - pm_tim_handler

# ---- pm_update_apsd_state  (code 0x9179f0, data view 0x5179f0, 285 bytes)  found by: call
#      module PM; name confidence high; dbglog PM_UPDATE_APSD_STATE
    .section .text.o5179f0, "ax", @progbits
    .balign 4
    .global pm_update_apsd_state
    .type pm_update_apsd_state, @function
pm_update_apsd_state:
    entry   a1, 32
    L32R    a2, lit_5033d4
    movi.n  a3, 0
    l8ui    a8, a2, 78
    L32R    a4, lit_5031e8
    beqz    a8, .Lb_517ab8
    l8ui    a15, a2, 220
    movi.n  a5, 1
    beqz    a15, .Lb_517ab8
    l8ui    a9, a2, 222
    movi.n  a10, 15
    extui   a9, a9, 0, 4
    bne     a9, a10, .Lb_517a19
    l8ui    a10, a2, 223
    bnez.n  a10, .Lb_517a1f
.Lb_517a19:
    s8i     a3, a2, 224
    j       .Lb_517a22
.Lb_517a1f:
    s8i     a5, a2, 224
.Lb_517a22:
    l32i    a12, a2, 192
    beqz.n  a15, .Lb_517a34
    l8ui    a11, a2, 223
    movi.n  a7, 1
    bnez.n  a11, .Lb_517a34
    s8i     a5, a2, 225
    j       .Lb_517a39
.Lb_517a34:
    movi.n  a7, 0
    s8i     a3, a2, 225
.Lb_517a39:
    s32i    a3, a2, 0x108
    mov.n   a10, a2
    l8ui    a6, a2, 221
    movi.n  a11, 0
    movi.n  a14, 2
    movi.n  a13, 4
    s32i    a14, a2, 0x128
    movi    a14, 0
    bnez.n  a12, .Lb_517a52
    s32i    a5, a2, 192
.Lb_517a52:
    movi    a12, -1
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a13, .Lb_517a6c
    .end transform
    mov.n   a13, a11
    l32i    a8, a10, 228
    addi.n  a10, a10, 4
    minu    a12, a8, a12
    bbc     a6, a11, .Lb_517a6a
    s32i    a11, a2, 0x108
    mov.n   a14, a11
.Lb_517a6a:
    addi.n  a11, a13, 1
.Lb_517a6c:
    l32i    a9, a2, 212
    l32i    a11, a2, 0x140
    srli    a13, a12, 1
    minu    a11, a11, a13
    mov.n   a6, a11
    bgeu    a11, a9, .Lb_517ab2
    l8ui    a9, a2, 156
    s32i    a11, a2, 212
    bnei    a9, 1, .Lb_517aaf
    L32R    a7, lit_5033e0
    beqz.n  a9, .Lb_517a99
    l32i    a8, a4, 0x138
    mov.n   a10, a7
    callx8  a8
    s8i     a3, a2, 156
    l32i    a11, a2, 212
.Lb_517a99:
    s8i     a5, a2, 156
    s8i     a3, a2, 157
    mov.n   a10, a7
    l32i    a8, a4, 0x134
    movi.n  a12, 0
    callx8  a8
    l8ui    a15, a2, 220
    l32i    a14, a2, 0x108
.Lb_517aaf:
    l8ui    a7, a2, 225
.Lb_517ab2:
    l8ui    a13, a2, 224
    j       .Lb_517af0
.Lb_517ab8:
    call8   pm_apsd_sp_end
    l8ui    a9, a2, 180
    beqz.n  a9, .Lb_517acc
    l32i    a8, a4, 0x138
    L32R    a10, lit_5033ec
    callx8  a8
    s8i     a3, a2, 180
.Lb_517acc:
    s8i     a3, a2, 224
    s8i     a3, a2, 225
    l8ui    a15, a2, 220
    l32i    a14, a2, 0x108
    movi.n  a13, 0
    movi.n  a7, 0
    movi.n  a6, 0
    l32i    a9, a2, 0x140
    l32i    a10, a2, 0x14c
    l32i    a11, a2, 0x134
    s32i    a11, a2, 192
    s32i    a10, a2, 0x128
    s32i    a9, a2, 212
.Lb_517af0:
    L32R    a10, lit_50341c
    l32i    a8, a4, 0x1b0
    slli    a14, a14, 8
    slli    a12, a15, 16
    slli    a11, a13, 16
    or      a11, a7, a11
    or      a12, a12, a14
    or      a12, a6, a12
    callx8  a8
    retw.n
    .size pm_update_apsd_state, . - pm_update_apsd_state

# ---- pm_apsd_enable  (code 0x917b10, data view 0x517b10, 166 bytes)  found by: call
#      module PM; name confidence high; dbglog:PM_APSD_ENABLE; callers=3
    .section .text.o517b10, "ax", @progbits
    .balign 4
    .global pm_apsd_enable
    .type pm_apsd_enable, @function
pm_apsd_enable:
    entry   a1, 32
    bltui   a3, 4, .Lb_517b27
    L32R    a9, lit_503424
    L32R    a10, lit_503420
    L32R    a8, lit_503428
    memw
    l32i.n  a8, a8, 0
    memw
.Lb_517b27:
    L32R    a10, lit_50342c
    mov.n   a12, a4
    L32R    a6, lit_5031e8
    slli    a11, a3, 16
    l32i    a8, a6, 0x1b0
    or      a11, a2, a11
    callx8  a8
    movi.n  a14, -1
    L32R    a5, lit_5033d4
    ssl     a3
    movi.n  a10, 1
    sll     a10, a10
    addx4   a3, a3, a5
    s32i    a14, a3, 228
    s32i    a14, a3, 244
    l8ui    a11, a5, 220
    beqz.n  a2, .Lb_517b8e
    addi.n  a13, a4, -1
    L32R    a12, lit_503430
    l8ui    a15, a5, 221
    l8ui    a14, a5, 222
    or      a8, a11, a10
    s8i     a8, a5, 220
    or      a14, a14, a10
    or      a15, a15, a10
    s8i     a15, a5, 221
    extui   a10, a14, 0, 8
    s8i     a10, a5, 222
    bltu    a12, a13, .Lb_517ba9
    beqz.n  a10, .Lb_517ba9
    l32i    a8, a6, 88
    s32i    a4, a3, 228
    callx8  a8
    add.n   a9, a4, a10
    addi.n  a9, a9, 2
    s32i    a9, a3, 244
    j       .Lb_517ba9
.Lb_517b8e:
    l8ui    a13, a5, 221
    l8ui    a12, a5, 222
    xor     a15, a10, a14
    and     a8, a11, a15
    s8i     a8, a5, 220
    and     a12, a12, a15
    and     a13, a13, a15
    s8i     a13, a5, 221
    s8i     a12, a5, 222
.Lb_517ba9:
    l8ui    a9, a5, 78
    beqz.n  a9, .Lb_517bb4
    call8   pm_update_apsd_state
    call8   pm_apsd_arm_trigger_timer
.Lb_517bb4:
    retw.n
    .size pm_apsd_enable, . - pm_apsd_enable

# ---- pm_apsd_any_enabled  (code 0x917bb8, data view 0x517bb8, 18 bytes)
#      module PM; name confidence medium; pm[0xdc] != 0
    .section .text.o517bb8, "ax", @progbits
    .balign 4
    .global pm_apsd_any_enabled
    .type pm_apsd_any_enabled, @function
pm_apsd_any_enabled:
    entry   a1, 32
    L32R    a4, lit_5033d4
    movi.n  a3, 0
    l8ui    a4, a4, 220
    movi.n  a2, 1
    moveqz  a2, a3, a4
    retw.n
    .size pm_apsd_any_enabled, . - pm_apsd_any_enabled

# ---- pm_tx_data_ind  (code 0x917bcc, data view 0x517bcc, 287 bytes)  found by: call
#      module PM; name confidence high; called from 51da7c per data frame; PM bit, wake-on-transmit
    .section .text.o517bcc, "ax", @progbits
    .balign 4
    .global pm_tx_data_ind
    .type pm_tx_data_ind, @function
pm_tx_data_ind:
    entry   a1, 32
    L32R    a3, lit_5033d4
    l8ui    a8, a3, 78
    l32i.n  a9, a3, 4
    beqz.n  a8, .Lb_517c03
    l32i.n  a2, a2, 16
    L32R    a14, lit_503340
    l8ui    a4, a2, 60
    bnei    a9, 2, .Lb_517bef
    l8ui    a11, a3, 76
    slli    a11, a11, 24
    srai    a11, a11, 24
    beqz.n  a11, .Lb_517c05
.Lb_517bef:
    l32i    a13, a2, 64
    or      a13, a13, a14
    s32i    a13, a2, 64
    l8ui    a12, a3, 76
    slli    a12, a12, 24
    srai    a12, a12, 24
    beqz.n  a12, .Lb_517c05
.Lb_517c03:
    retw.n
.Lb_517c05:
    L32R    a9, lit_503434
    l8ui    a15, a9, 101
    bnez    a15, .Lb_517c03
    l8ui    a8, a9, 155
    slli    a8, a8, 24
    srai    a8, a8, 24
    bnez    a8, .Lb_517c03
    l8ui    a6, a3, 220
    ssl     a4
    L32R    a8, lit_5031e8
    movi.n  a9, 1
    l32i    a8, a8, 88
    sll     a7, a9
    and     a6, a7, a6
    movnez  a6, a9, a6
    callx8  a8
    mov.n   a5, a10
    l32i    a11, a3, 0x114
    s32i    a10, a3, 0x114
    sub     a11, a10, a11
    bnez.n  a6, .Lb_517c44
    s32i    a10, a3, 0x118
.Lb_517c44:
    l32i.n  a12, a3, 4
    beqi    a12, 2, .Lb_517c03
    beqz.n  a6, .Lb_517c8a
    l8ui    a13, a3, 221
    bnone   a13, a7, .Lb_517c03
    l8ui    a14, a3, 226
    bnez    a14, .Lb_517c03
    call8   pm_apsd_sp_start
    addx4   a10, a4, a3
    l32i    a9, a10, 228
    beqi    a9, -1, .Lb_517c6d
    l32i    a15, a3, 0x104
    add.n   a15, a15, a9
    addi.n  a15, a15, 2
    s32i    a15, a10, 244
.Lb_517c6d:
    l32i    a9, a2, 64
    movi    a10, 0x400
    or      a9, a9, a10
    s32i    a9, a2, 64
    l8ui    a8, a3, 225
    beqz    a8, .Lb_517cde
    L32R    a11, lit_503438
    or      a11, a9, a11
    s32i    a11, a2, 64
    retw.n
.Lb_517c8a:
    l32i    a12, a3, 0x110
    l32i    a13, a3, 200
    sub     a12, a5, a12
    bgeu    a12, a13, .Lb_517ca1
    l32i    a10, a3, 0x11c
    addi.n  a10, a10, 1
    s32i    a10, a3, 0x11c
    j       .Lb_517ca8
.Lb_517ca1:
    movi.n  a10, 1
    movi.n  a12, 1
    s32i    a12, a3, 0x11c
.Lb_517ca8:
    l32i    a13, a3, 0x128
    bnei    a13, 1, .Lb_517cb4
    l32i    a14, a3, 0x120
    bgeu    a10, a14, .Lb_517cba
.Lb_517cb4:
    L32R    a15, lit_50343c
    bgeu    a15, a11, .Lb_517cd9
.Lb_517cba:
    movi.n  a10, 15
    call8   txrx_hw_txq_all_empty
    bnez.n  a10, .Lb_517cc6
    movi.n  a10, 1
    j       .Lb_517cd4
.Lb_517cc6:
    L32R    a11, lit_503440
    l32i    a9, a2, 64
    movi.n  a10, 0
    and     a9, a9, a11
    s32i    a9, a2, 64
.Lb_517cd4:
    movi.n  a11, 1
    call8   pm_wakeup
.Lb_517cd9:
    s32i    a5, a3, 0x110
    retw.n
.Lb_517cde:
    l8ui    a12, a2, 63
    movi.n  a13, 2
    or      a12, a12, a13
    s8i     a12, a2, 63
    retw.n
    .size pm_tx_data_ind, . - pm_tx_data_ind

# ---- pm_tx_trigger_queued  (code 0x917cec, data view 0x517cec, 48 bytes)  found by: call
#      module PM; name confidence low; sends null trigger flags 0x2400 in simulated U-APSD
    .section .text.o517cec, "ax", @progbits
    .balign 4
    .global pm_tx_trigger_queued
    .type pm_tx_trigger_queued, @function
pm_tx_trigger_queued:
    entry   a1, 32
    L32R    a3, lit_5033d4
    l32i.n  a9, a2, 16
    l8ui    a8, a3, 225
    l8ui    a2, a9, 60
    beqz.n  a8, .Lb_517d1a
    l32i    a11, a9, 64
    bbci    a11, 10, .Lb_517d1a
    L32R    a8, lit_5031e8
    l32i    a8, a8, 88
    callx8  a8
    mov.n   a11, a2
    L32R    a12, lit_503444
    s32i    a10, a3, 0x104
    movi.n  a13, 2
    l32i.n  a10, a3, 0
    call8   txrx_send_pspoll
.Lb_517d1a:
    retw.n
    .size pm_tx_trigger_queued, . - pm_tx_trigger_queued

# ---- pm_tx_complete_cb  (code 0x917d1c, data view 0x517d1c, 233 bytes)  found by: pointer in data
#      module PM; name confidence high; registered by pm_init via 520114 mask 2
    .section .text.o517d1c, "ax", @progbits
    .balign 4
    .global pm_tx_complete_cb
    .type pm_tx_complete_cb, @function
pm_tx_complete_cb:
    entry   a1, 48
    L32R    a2, lit_5033d4
    movi.n  a13, 1
    l8ui    a8, a2, 78
    movi.n  a5, 0
    beqz    a8, .Lb_517e03
    l32i.n  a7, a3, 16
    l32i    a9, a7, 64
    L32R    a6, lit_5031e8
    bbci    a9, 10, .Lb_517d67
    l8ui    a9, a2, 226
    l8ui    a10, a2, 156
    beqz    a9, .Lb_517e03
    L32R    a3, lit_5033e0
    beqz.n  a10, .Lb_517d52
    l32i    a8, a6, 0x138
    mov.n   a10, a3
    callx8  a8
    movi.n  a13, 1
    s8i     a5, a2, 156
.Lb_517d52:
    s8i     a13, a2, 156
    s8i     a5, a2, 157
    mov.n   a10, a3
    l32i    a11, a2, 212
    l32i    a8, a6, 0x134
    movi.n  a12, 0
    callx8  a8
    retw.n
.Lb_517d67:
    bbci    a9, 1, .Lb_517d9a
    l8ui    a10, a2, 79
    l8ui    a11, a2, 108
    beqz.n  a10, .Lb_517d9a
    addi    a10, a2, 88
    s32i.n  a10, a1, 0
    beqz.n  a11, .Lb_517d86
    l32i    a8, a6, 0x138
    callx8  a8
    l32i.n  a10, a1, 0
    movi.n  a13, 1
    s8i     a5, a2, 108
.Lb_517d86:
    s8i     a13, a2, 108
    s8i     a5, a2, 109
    l32i    a11, a2, 208
    l32i    a8, a6, 0x134
    movi.n  a12, 0
    callx8  a8
    l32i    a9, a7, 64
.Lb_517d9a:
    extui   a10, a9, 2, 1
    beqz    a10, .Lb_517e03
    beqz.n  a4, .Lb_517db2
    movi.n  a10, 1
    l32i    a9, a2, 216
    l32i    a8, a6, 0x26c
    addi.n  a9, a9, 1
    s32i    a9, a2, 216
    callx8  a8
.Lb_517db2:
    l8ui    a10, a2, 76
    l32i.n  a14, a2, 12
    slli    a10, a10, 24
    srai    a10, a10, 24
    beqz.n  a10, .Lb_517df0
    l32i    a11, a2, 84
    movi.n  a12, 24
    bne     a11, a12, .Lb_517df0
    l32i    a9, a2, 0x12c
    movi.n  a13, -1
    movnez  a5, a13, a4
    s32i    a5, a2, 84
    bbci    a9, 6, .Lb_517ddd
    mov.n   a10, a4
    call8   co_change_channel_cb
    l32i    a9, a2, 0x12c
.Lb_517ddd:
    bbci    a9, 5, .Lb_517e03
    bnez.n  a4, .Lb_517de5
    call8   pm_stop_idle_timer
.Lb_517de5:
    l32i.n  a10, a2, 0
    mov.n   a11, a3
    mov.n   a12, a4
    call8   btcoex_ps_null_done
    retw.n
.Lb_517df0:
    bnei    a14, 4, .Lb_517e03
    bnez.n  a4, .Lb_517dfc
    movi.n  a10, 1
    call8   pm_finish_transition
    retw.n
.Lb_517dfc:
    movi.n  a10, 0
    movi.n  a11, 1
    call8   pm_wakeup
.Lb_517e03:
    retw.n
    .size pm_tx_complete_cb, . - pm_tx_complete_cb

# ---- pm_txq_drained_cb  (code 0x917e08, data view 0x517e08, 98 bytes)  found by: call, pointer in data
#      module PM; name confidence high; registered by pm_init via 5200e8 mask 2; txrx+0x980 = 0x917e08 in dump
    .section .text.o517e08, "ax", @progbits
    .balign 4
    .global pm_txq_drained_cb
    .type pm_txq_drained_cb, @function
pm_txq_drained_cb:
    entry   a1, 32
    L32R    a2, lit_5033d4
    l8ui    a8, a2, 80
    l32i.n  a11, a2, 12
    beqz.n  a8, .Lb_517e2c
    beqz.n  a11, .Lb_517e27
    l8ui    a9, a2, 76
    slli    a9, a9, 24
    srai    a9, a9, 24
    beqz.n  a9, .Lb_517e2e
    movi.n  a10, 1
    call8   pm_finish_transition
.Lb_517e27:
    movi.n  a10, 0
    s8i     a10, a2, 80
.Lb_517e2c:
    retw.n
.Lb_517e2e:
    bnei    a11, 3, .Lb_517e44
    l32i.n  a10, a2, 0
    movi.n  a11, 3
    L32R    a12, lit_503340
    movi.n  a13, 2
    call8   txrx_send_null
    movi.n  a11, 4
    s32i.n  a11, a2, 12
    j       .Lb_517e27
.Lb_517e44:
    addi    a12, a11, -2
    movi.n  a10, 1
    movi.n  a3, 0
    moveqz  a3, a10, a12
    call8   pm_finish_transition
    beqz    a3, .Lb_517e27
    movi.n  a10, 15
    call8   txrx_hw_txq_all_empty
    beqz    a10, .Lb_517e27
    l32i.n  a10, a2, 0
    movi.n  a11, 3
    movi.n  a12, 0
    movi.n  a13, 0
    call8   txrx_send_null
    j       .Lb_517e27
    .size pm_txq_drained_cb, . - pm_txq_drained_cb

# ---- pm_bmiss_notify  (code 0x917e6c, data view 0x517e6c, 48 bytes)  found by: call
#      module PM; name confidence high; called from ro_bmiss_handler; sets pm[0x126]
    .section .text.o517e6c, "ax", @progbits
    .balign 4
    .global pm_bmiss_notify
    .type pm_bmiss_notify, @function
pm_bmiss_notify:
    entry   a1, 32
    L32R    a12, lit_503448
    l8ui    a8, a12, 20
    bnez.n  a8, .Lb_517e88
    L32R    a11, lit_50344c
    L32R    a10, lit_503450
    L32R    a9, lit_503454
    memw
    l32i.n  a9, a9, 0
    memw
.Lb_517e88:
    l8ui    a13, a12, 236
    bnez.n  a13, .Lb_517e9a
    movi.n  a10, 2
    movi.n  a11, 1
    s8i     a11, a12, 236
    call8   pm_set_my_beacon_policy
    call8   pm_cancel_ps_states
.Lb_517e9a:
    retw.n
    .size pm_bmiss_notify, . - pm_bmiss_notify

# ---- pm_my_beacon_notify  (code 0x917e9c, data view 0x517e9c, 41 bytes)  found by: call
#      module PM; name confidence high; called from dc_beacon_rx per own beacon; search opportunity check
    .section .text.o517e9c, "ax", @progbits
    .balign 4
    .global pm_my_beacon_notify
    .type pm_my_beacon_notify, @function
pm_my_beacon_notify:
    entry   a1, 32
    L32R    a3, lit_503410
    l8ui    a8, a3, 18
    movi.n  a4, 0
    beqz.n  a8, .Lb_517ec3
    bnez.n  a2, .Lb_517eb1
    call8   pm_check_search_opportunity
    s32i    a4, a3, 224
.Lb_517eb1:
    l8ui    a9, a3, 234
    beqz.n  a9, .Lb_517ec3
    s8i     a4, a3, 234
    movi.n  a10, 1
    movi.n  a11, 1
    call8   pm_set_my_beacon_policy
    call8   pm_apsd_restart
.Lb_517ec3:
    retw.n
    .size pm_my_beacon_notify, . - pm_my_beacon_notify

# ---- pm_set_my_beacon_policy  (code 0x917ec8, data view 0x517ec8, 215 bytes)  found by: call
#      module PM; name confidence high; dbglog; counted rx filter bit 0x200
    .section .text.o517ec8, "ax", @progbits
    .balign 4
    .global pm_set_my_beacon_policy
    .type pm_set_my_beacon_policy, @function
pm_set_my_beacon_policy:
    entry   a1, 32
    L32R    a9, lit_503458
    L32R    a5, lit_50328c
    addi    a10, a9, -51
    bnei    a2, 2, .Lb_517f0e
    l8ui    a8, a9, 27
    mov.n   a4, a9
    beqz    a8, .Lb_517f86
    l32i.n  a11, a10, 16
    addi.n  a11, a11, -1
    bnez    a11, .Lb_517f88
    l8ui    a12, a9, 241
    slli    a12, a12, 24
    srai    a12, a12, 24
    bnez    a12, .Lb_517f88
    beqz    a3, .Lb_517f88
    l32i.n  a8, a5, 0
    l32i    a8, a8, 240
    callx8  a8
    l32i.n  a8, a5, 0
    movi    a9, 0x200
    l32i    a8, a8, 236
    or      a10, a10, a9
    callx8  a8
    j       .Lb_517f88
.Lb_517f0e:
    l8ui    a11, a9, 241
    mov.n   a4, a9
    slli    a9, a11, 24
    srai    a9, a9, 24
    bnez.n  a9, .Lb_517f2c
    L32R    a14, lit_50345c
    L32R    a13, lit_503460
    L32R    a12, lit_503464
    memw
    l32i.n  a12, a12, 36
    memw
.Lb_517f2c:
    l8ui    a15, a10, 78
    addi.n  a12, a9, -1
    slli    a12, a12, 24
    srai    a12, a12, 24
    s8i     a12, a4, 241
    beqz.n  a15, .Lb_517f66
    l32i.n  a13, a10, 16
    bnei    a13, 1, .Lb_517f66
    bnez.n  a12, .Lb_517f66
    beqz.n  a3, .Lb_517f66
    l8ui    a14, a4, 13
    slli    a14, a14, 24
    srai    a14, a14, 24
    bnez.n  a14, .Lb_517f66
    l32i.n  a8, a5, 0
    l32i    a8, a8, 240
    callx8  a8
    l32i.n  a8, a5, 0
    movi    a9, 0xfffffdff
    l32i    a8, a8, 236
    and     a10, a10, a9
    callx8  a8
.Lb_517f66:
    l8ui    a12, a4, 241
    slli    a12, a12, 24
    srai    a12, a12, 24
.Lb_517f6f:
    L32R    a10, lit_503468
    l8ui    a11, a4, 243
    L32R    a8, lit_5031e8
    slli    a11, a11, 8
    l32i    a8, a8, 0x1b0
    or      a11, a2, a11
    callx8  a8
    retw.n
.Lb_517f86:
    mov.n   a4, a9
.Lb_517f88:
    l8ui    a12, a4, 241
    slli    a12, a12, 24
    srai    a12, a12, 24
    addi.n  a12, a12, 1
    slli    a12, a12, 24
    srai    a12, a12, 24
    s8i     a12, a4, 241
    j       .Lb_517f6f
    .size pm_set_my_beacon_policy, . - pm_set_my_beacon_policy

# ---- pm_set_all_beacon_policy  (code 0x917fa0, data view 0x517fa0, 126 bytes)  found by: call
#      module PM; name confidence high; dbglog; counted rx filter bit 0x10
    .section .text.o517fa0, "ax", @progbits
    .balign 4
    .global pm_set_all_beacon_policy
    .type pm_set_all_beacon_policy, @function
pm_set_all_beacon_policy:
    entry   a1, 32
    L32R    a3, lit_50346c
    l8ui    a12, a3, 128
    L32R    a4, lit_50328c
    slli    a12, a12, 24
    srai    a12, a12, 24
    bnei    a2, 2, .Lb_517fe3
    bnez.n  a12, .Lb_517fd5
    l32i.n  a8, a4, 0
    l32i    a8, a8, 240
    callx8  a8
    l32i.n  a8, a4, 0
    movi.n  a9, 16
    l32i    a8, a8, 236
    or      a10, a10, a9
    callx8  a8
    l8ui    a12, a3, 128
    slli    a12, a12, 24
    srai    a12, a12, 24
.Lb_517fd5:
    addi.n  a12, a12, 1
    slli    a12, a12, 24
    srai    a12, a12, 24
    s8i     a12, a3, 128
    j       .Lb_51800e
.Lb_517fe3:
    addi.n  a13, a12, -1
    slli    a13, a13, 24
    srai    a13, a13, 24
    s8i     a13, a3, 128
    bnez.n  a13, .Lb_518005
    l32i.n  a8, a4, 0
    l32i    a8, a8, 240
    callx8  a8
    l32i.n  a8, a4, 0
    movi.n  a9, -17
    l32i    a8, a8, 236
    and     a10, a10, a9
    callx8  a8
.Lb_518005:
    l8ui    a12, a3, 128
    slli    a12, a12, 24
    srai    a12, a12, 24
.Lb_51800e:
    L32R    a8, lit_5031e8
    mov.n   a11, a2
    l32i    a8, a8, 0x1b0
    L32R    a10, lit_503470
    callx8  a8
    retw.n
    .size pm_set_all_beacon_policy, . - pm_set_all_beacon_policy

# ---- pm_rx_data_ind  (code 0x918020, data view 0x518020, 312 bytes)  found by: call
#      module PM; name confidence high; called from 51d14c per unicast data frame
    .section .text.o518020, "ax", @progbits
    .balign 4
    .global pm_rx_data_ind
    .type pm_rx_data_ind, @function
pm_rx_data_ind:
    entry   a1, 48
    L32R    a7, lit_5033d4
    l8ui    a8, a7, 78
    l32i.n  a10, a7, 4
    beqz    a8, .Lb_5180a4
    addi.n  a9, a10, -1
    beqz    a9, .Lb_5180a4
    l8ui    a11, a7, 76
    L32R    a9, lit_503434
    slli    a11, a11, 24
    srai    a11, a11, 24
    bnez    a11, .Lb_5180a4
    l8ui    a12, a9, 101
    bnez    a12, .Lb_5180a4
    l8ui    a13, a9, 155
    slli    a13, a13, 24
    srai    a13, a13, 24
    bnez    a13, .Lb_5180a4
    beqz    a5, .Lb_518121
    l8ui    a14, a7, 223
    movi.n  a4, 0
    beqz    a14, .Lb_518139
    mov.n   a6, a3
.Lb_518061:
    movi.n  a9, 0
.Lb_518063:
    j       .Lb_5180bb
.Lb_518066:
    beqz.n  a15, .Lb_518074
    l32i.n  a10, a7, 0
    movi.n  a11, 4
    L32R    a12, lit_503340
    movi.n  a13, 0
    call8   txrx_send_pspoll
.Lb_518074:
    movi.n  a3, 0
    l8ui    a8, a7, 156
    L32R    a2, lit_5033e0
    beqz.n  a8, .Lb_51808c
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x138
    mov.n   a10, a2
    callx8  a8
    s8i     a3, a7, 156
.Lb_51808c:
    s8i     a3, a7, 157
    mov.n   a10, a2
    l32i    a11, a7, 212
    movi.n  a12, 0
    L32R    a8, lit_5031e8
    movi.n  a9, 1
    l32i    a8, a8, 0x134
    s8i     a9, a7, 156
    callx8  a8
.Lb_5180a4:
    retw.n
.Lb_5180a6:
    movi.n  a9, 0
.Lb_5180a8:
    movi.n  a11, 1
    l8ui    a6, a7, 222
    ssl     a2
    movi.n  a8, 1
    sll     a8, a8
    and     a6, a6, a8
    movnez  a6, a11, a6
.Lb_5180bb:
    L32R    a11, lit_5031e8
    s32i.n  a9, a1, 0
    bnez.n  a5, .Lb_5180d6
    mov.n   a8, a11
    l32i    a8, a8, 88
    callx8  a8
    l32i.n  a9, a1, 0
    s32i    a10, a7, 0x114
    bnez.n  a6, .Lb_5180d4
    s32i    a10, a7, 0x118
.Lb_5180d4:
    l32i.n  a10, a7, 4
.Lb_5180d6:
    beqi    a10, 2, .Lb_5180a4
    beqz.n  a9, .Lb_5180e4
    beqz    a6, .Lb_518145
    l8ui    a9, a7, 79
    movnez  a6, a4, a9
.Lb_5180e4:
    beqz    a6, .Lb_518145
    bnez.n  a5, .Lb_5180fc
    addx4   a10, a2, a7
    l32i    a9, a10, 228
    beqi    a9, -1, .Lb_5180fc
    l32i    a11, a7, 0x104
    add.n   a11, a11, a9
    addi.n  a11, a11, 2
    s32i    a11, a10, 244
.Lb_5180fc:
    l8ui    a12, a7, 225
    movi.n  a13, 1
    beqz.n  a12, .Lb_518108
    movi.n  a3, 0
    moveqz  a3, a13, a4
.Lb_518108:
    beqz.n  a3, .Lb_51810d
    call8   pm_apsd_sp_end
.Lb_51810d:
    beqz    a4, .Lb_5180a4
    l8ui    a14, a7, 226
    l8ui    a15, a7, 225
    bnez    a14, .Lb_518066
    l32i    a10, a7, 0x108
    call8   pm_apsd_send_trigger
    retw.n
.Lb_518121:
    l8ui    a15, a7, 81
    bnez    a15, .Lb_5180a6
    l32i.n  a8, a7, 0
    addmi   a8, a8, 0x1300
    l16ui   a8, a8, 32
    bgeu    a6, a8, .Lb_518134
    movi.n  a2, 3
.Lb_518134:
    movi.n  a9, 1
    j       .Lb_5180a8
.Lb_518139:
    l8ui    a9, a7, 220
    beqz.n  a9, .Lb_51814e
    movi.n  a6, 1
    movi.n  a9, 1
    j       .Lb_518063
.Lb_518145:
    beqz.n  a4, .Lb_518153
    movi.n  a10, 0
    call8   pm_send_pspoll
    retw.n
.Lb_51814e:
    movi.n  a6, 0
    j       .Lb_518061
.Lb_518153:
    call8   pm_pspoll_done
    retw.n
    .size pm_rx_data_ind, . - pm_rx_data_ind

# ---- pm_adhoc_set_pm_caps  (code 0x918574, data view 0x518574, 66 bytes)  found by: call
#      module PM; name confidence medium; dbglog PM_ADHOC_SET_PM_CAPS_FAIL on the refuse path
    .section .text.o518574, "ax", @progbits
    .balign 4
    .global pm_adhoc_set_pm_caps
    .type pm_adhoc_set_pm_caps, @function
pm_adhoc_set_pm_caps:
    entry   a1, 32
    L32R    a9, lit_5033d4
    l32i.n  a8, a9, 16
    l8ui    a10, a9, 78
    bnez.n  a8, .Lb_518591
    beqz.n  a10, .Lb_518591
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x1a8
    L32R    a10, lit_503498
    callx8  a8
    retw.n
.Lb_518591:
    l8ui    a10, a3, 0
    s8i     a10, a9, 60
    l16ui   a10, a3, 2
    beqz.n  a10, .Lb_51859f
    s16i    a10, a9, 36
.Lb_51859f:
    l16ui   a10, a3, 4
    beqz.n  a10, .Lb_5185aa
    s32i.n  a10, a9, 28
    addi.n  a11, a10, 10
    s32i.n  a11, a9, 24
.Lb_5185aa:
    l8ui    a10, a3, 1
    beqz.n  a10, .Lb_5185b4
    s8i     a10, a9, 61
    retw.n
.Lb_5185b4:
    retw.n
    .size pm_adhoc_set_pm_caps, . - pm_adhoc_set_pm_caps

# ---- pm_adhoc_atim_retry_timeout  (code 0x9185f4, data view 0x5185f4, 107 bytes)  found by: pointer in data
#      module PM; name confidence low; callback of peer+0xbc
    .section .text.o5185f4, "ax", @progbits
    .balign 4
    .global pm_adhoc_atim_retry_timeout
    .type pm_adhoc_atim_retry_timeout, @function
pm_adhoc_atim_retry_timeout:
    entry   a1, 48
    l32i    a10, a3, 160
    movi.n  a9, 0
    l32i    a8, a10, 0x18c
    L32R    a2, lit_5034a8
    bnez.n  a8, .Lb_518612
    l16ui   a11, a3, 210
    movi.n  a12, 1
    bbci    a11, 8, .Lb_518612
    l8ui    a13, a3, 132
    movnez  a9, a12, a13
.Lb_518612:
    bnez.n  a9, .Lb_518623
    L32R    a15, lit_5034ac
    L32R    a14, lit_5034b0
    memw
    l32i    a14, a14, 116
    memw
.Lb_518623:
    mov.n   a11, a3
    mov.n   a12, a1
    call8   txrx_send_null_ibss
    l32i.n  a11, a1, 0
    movi.n  a9, 0
    beqz.n  a11, .Lb_518638
    l32i    a10, a3, 164
    movi.n  a8, 1
    moveqz  a9, a8, a10
.Lb_518638:
    L32R    a14, lit_50329c
    movi    a15, 0xfffffeff
    bnez.n  a9, .Lb_51864e
    memw
    addmi   a12, a2, 0x300
    addi    a12, a12, 33
    l32i.n  a12, a12, 0
    memw
.Lb_51864e:
    l16ui   a13, a3, 210
    s32i    a11, a3, 164
    and     a13, a13, a15
    or      a13, a13, a14
    s16i    a13, a3, 210
    retw.n
    .size pm_adhoc_atim_retry_timeout, . - pm_adhoc_atim_retry_timeout

# ---- pm_adhoc_atim_wait_timeout  (code 0x918660, data view 0x518660, 73 bytes)  found by: pointer in data
#      module PM; name confidence low; callback of peer+0xa8
    .section .text.o518660, "ax", @progbits
    .balign 4
    .global pm_adhoc_atim_wait_timeout
    .type pm_adhoc_atim_wait_timeout, @function
pm_adhoc_atim_wait_timeout:
    entry   a1, 32
    l32i    a10, a3, 160
    L32R    a12, lit_5034a8
    l32i    a8, a10, 0x18c
    L32R    a11, lit_5034b4
    beqz.n  a8, .Lb_51867d
    L32R    a9, lit_5034b8
    memw
    l32i    a9, a9, 116
    memw
.Lb_51867d:
    L32R    a14, lit_5033d4
    movi.n  a15, 1
    movi.n  a11, -3
    l8ui    a8, a3, 132
    l16ui   a9, a3, 210
    ssl     a8
    and     a9, a9, a11
    movi.n  a8, -1
    sll     a15, a15
    s16i    a9, a3, 210
    l16ui   a13, a14, 34
    xor     a15, a15, a8
    and     a13, a13, a15
    s16i    a13, a14, 34
    call8   pm_adhoc_sleep_if_idle
    retw.n
    .size pm_adhoc_atim_wait_timeout, . - pm_adhoc_atim_wait_timeout

# ---- pm_adhoc_atim_window_timeout  (code 0x918780, data view 0x518780, 179 bytes)  found by: pointer in data
#      module PM; name confidence medium; callback of timer 0x5072b8
    .section .text.o518780, "ax", @progbits
    .balign 4
    .global pm_adhoc_atim_window_timeout
    .type pm_adhoc_atim_window_timeout, @function
pm_adhoc_atim_window_timeout:
    entry   a1, 32
    mov.n   a10, a3
    call8   txrx_ibss_beacon_stop
    movi.n  a4, -2
    movi.n  a2, -9
    L32R    a7, lit_5033d4
    beqz.n  a10, .Lb_5187c1
    mov.n   a10, a3
    call8   wlan_bcn_resync_request
    l16ui   a8, a7, 62
    and     a8, a8, a4
    and     a8, a8, a2
    s16i    a8, a7, 62
    bbci    a8, 8, .Lb_5187bf
    movi.n  a10, 1
    movi.n  a11, 4
    call8   pm_set_powermode
    l16ui   a9, a7, 62
    movi    a10, 0xfffffeff
    and     a9, a9, a10
    s16i    a9, a7, 62
    retw.n
.Lb_5187ba:
    mov.n   a10, a3
    call8   pm_adhoc_sleep_if_idle
.Lb_5187bf:
    retw.n
.Lb_5187c1:
    mov.n   a10, a3
    call8   txrx_tx_done_handler
    mov.n   a10, a3
    call8   txrx_ibss_flush_bcast_list
    l16ui   a11, a7, 62
    and     a11, a11, a4
    and     a11, a11, a2
    s16i    a11, a7, 62
    bbci    a11, 2, .Lb_5187f4
    mov.n   a10, a3
    call8   txrx_ibss_flush_group_pslist
    beqz.n  a10, .Lb_5187ef
    l16ui   a13, a7, 62
    movi.n  a14, 16
    or      a13, a13, a14
    s16i    a13, a7, 62
    j       .Lb_5187f4
.Lb_5187ef:
    mov.n   a10, a3
    call8   pm_adhoc_release_peer_queues
.Lb_5187f4:
    movi    a6, 220
    L32R    a5, lit_5034c4
    movi    a4, 0x3c8
    movi    a2, 0x2f4
    add.n   a2, a3, a2
    add.n   a4, a3, a4
    add.n   a5, a3, a5
.Lb_518806:
    l16ui   a9, a2, 254
    bbsi    a9, 6, .Lb_51880f
    bbci    a9, 7, .Lb_518829
.Lb_51880f:
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x138
    mov.n   a10, a4
    callx8  a8
    mov.n   a10, a4
    L32R    a8, lit_5031e8
    l32i.n  a11, a7, 24
    l32i    a8, a8, 0x134
    movi.n  a12, 0
    callx8  a8
.Lb_518829:
    add.n   a4, a4, a6
    add.n   a2, a2, a6
    bne     a2, a5, .Lb_518806
    j       .Lb_5187ba
    .size pm_adhoc_atim_window_timeout, . - pm_adhoc_atim_window_timeout

# ---- pm_adhoc_beacon_period_intr  (code 0x918884, data view 0x518884, 326 bytes)  found by: pointer in data
#      module PM; name confidence low; interrupt 0x10 handler
    .section .text.o518884, "ax", @progbits
    .balign 4
    .global pm_adhoc_beacon_period_intr
    .type pm_adhoc_beacon_period_intr, @function
pm_adhoc_beacon_period_intr:
    entry   a1, 48
    L32R    a3, lit_5033d4
    l8ui    a8, a3, 60
    l32i.n  a9, a3, 16
    beqz    a8, .Lb_51891f
    bnez    a9, .Lb_51891f
    l16ui   a9, a3, 62
    l16ui   a10, a3, 22
    bbsi    a9, 9, .Lb_5188a3
    addi.n  a10, a10, 1
    s16i    a10, a3, 22
.Lb_5188a3:
    bbsi    a9, 8, .Lb_5188b9
    movi.n  a10, 2
    movi.n  a11, 4
    call8   pm_set_powermode
    l16ui   a9, a3, 62
    movi    a10, 0x100
    or      a9, a9, a10
    s16i    a9, a3, 62
.Lb_5188b9:
    l16ui   a11, a3, 36
    L32R    a4, lit_5031e8
    beqz    a11, .Lb_51891f
    movi.n  a13, -5
    movi    a12, 2
    movi    a5, 0
    s16i    a5, a3, 32
    or      a12, a9, a12
    and     a12, a12, a13
    s16i    a5, a3, 34
    movi.n  a13, -17
    and     a12, a12, a13
    movi    a13, -33
    and     a12, a12, a13
    s16i    a12, a3, 62
    bbci    a12, 3, .Lb_518900
    l32i    a8, a4, 0x138
    L32R    a10, lit_5034c8
    callx8  a8
    l16ui   a9, a3, 62
    movi.n  a10, -9
    and     a9, a9, a10
    movi.n  a10, -2
    and     a9, a9, a10
    s16i    a9, a3, 62
.Lb_518900:
    mov.n   a10, a2
    call8   txrx_ibss_beacon_stop
    beqz.n  a10, .Lb_518923
    mov.n   a10, a2
    call8   wlan_bcn_resync_request
    movi.n  a10, 1
    movi.n  a11, 4
    call8   pm_set_powermode
    movi    a9, 0xfffffeff
.Lb_518916:
    l16ui   a11, a3, 62
    and     a11, a11, a9
    s16i    a11, a3, 62
.Lb_51891f:
    movi.n  a2, 0
    retw.n
.Lb_518923:
    mov.n   a10, a2
    call8   txrx_ibss_beacon_kick
    movi.n  a12, 15
    movi    a9, 0x218
    L32R    a6, lit_5034cc
    movi    a4, 220
    add.n   a4, a2, a4
    add.n   a6, a2, a6
    add.n   a9, a4, a9
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a12, .Lb_518944
    .end transform
    s16i    a5, a9, 254
    movi    a8, 220
    add.n   a9, a9, a8
.Lb_518944:
    mov.n   a10, a2
    call8   txrx_ibss_requeue_at_atim
    mov.n   a10, a2
    call8   txrx_ibss_group_pslist_pending
    beqz.n  a10, .Lb_518966
    l16ui   a9, a3, 62
    bbsi    a9, 6, .Lb_518966
    mov.n   a10, a2
    call8   txrx_send_atim_group
    l16ui   a10, a3, 62
    movi.n  a11, 64
    or      a10, a10, a11
    s16i    a10, a3, 62
.Lb_518966:
    addmi   a5, a4, 0x300
    movi    a8, 0x2ec
    movi    a7, 0x244
    add.n   a7, a4, a7
    add.n   a9, a6, a8
    s32i.n  a9, a1, 0
    add.n   a6, a4, a8
.Lb_518977:
    mov.n   a10, a6
    L32R    a8, lit_5031e8
    movi.n  a9, 0
    l32i    a8, a8, 0x138
    s32i    a9, a4, 0x2e8
    callx8  a8
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x138
    mov.n   a10, a5
    callx8  a8
    l32i    a9, a4, 0x24c
    bnei    a9, 4, .Lb_5189b4
    mov.n   a10, a2
    mov.n   a11, a7
    call8   txrx_ibss_peer_pslist_pending
    beqz.n  a10, .Lb_5189b4
    mov.n   a10, a2
    mov.n   a11, a7
    call8   txrx_send_atim
    l16ui   a10, a3, 62
    movi    a11, 128
    or      a10, a10, a11
    s16i    a10, a3, 62
.Lb_5189b4:
    l32i.n  a12, a1, 0
    movi    a13, 220
    add.n   a4, a4, a13
    add.n   a7, a7, a13
    add.n   a5, a5, a13
    add.n   a6, a6, a13
    bne     a6, a12, .Lb_518977
    movi    a9, 0xfffffdff
    j       .Lb_518916
    .size pm_adhoc_beacon_period_intr, . - pm_adhoc_beacon_period_intr

# ---- pm_adhoc_conn_notify  (code 0x9189cc, data view 0x5189cc, 162 bytes)  found by: call
#      module PM; name confidence medium; IBSS branch of pm_conn_notify
    .section .text.o5189cc, "ax", @progbits
    .balign 4
    .global pm_adhoc_conn_notify
    .type pm_adhoc_conn_notify, @function
pm_adhoc_conn_notify:
    entry   a1, 32
    movi.n  a7, 0
    L32R    a6, lit_50328c
    L32R    a5, lit_5033d4
    movi    a4, 0x244
    l32i.n  a3, a5, 0
    beqz.n  a2, .Lb_518a1d
    l8ui    a9, a5, 60
    beqz.n  a9, .Lb_518a0f
    l32i    a8, a3, 0x190
    bnei    a8, 2, .Lb_5189ee
    s8i     a7, a5, 60
    mov.n   a9, a7
.Lb_5189ee:
    beqz.n  a9, .Lb_518a0f
    l32i.n  a8, a6, 0
    l32i    a8, a8, 132
    movi.n  a10, 17
    callx8  a8
    l32i    a10, a3, 0x1e0
    l16ui   a10, a10, 48
    l16ui   a9, a5, 36
    srli    a10, a10, 1
    bgeu    a10, a9, .Lb_518a14
    s16i    a10, a5, 36
    j       .Lb_518a14
.Lb_518a0f:
    movi.n  a10, 0
    call8   pm_enable
.Lb_518a14:
    add.n   a11, a3, a4
    mov.n   a10, a3
    call8   pm_adhoc_peer_init
    retw.n
.Lb_518a1d:
    l16ui   a9, a5, 62
    bbci    a9, 3, .Lb_518a32
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x138
    addi    a10, a5, 40
    callx8  a8
    l16ui   a9, a5, 62
.Lb_518a32:
    bbci    a9, 8, .Lb_518a3c
    movi.n  a10, 1
    movi.n  a11, 4
    call8   pm_set_powermode
.Lb_518a3c:
    s16i    a7, a5, 62
    s16i    a7, a5, 22
    s16i    a7, a5, 20
    s16i    a7, a5, 32
    l32i.n  a8, a6, 0
    s16i    a7, a5, 34
    l32i    a8, a8, 128
    movi.n  a10, 17
    callx8  a8
    l8ui    a9, a5, 60
    bnez.n  a9, .Lb_518a5f
    movi.n  a10, 1
    call8   pm_enable
.Lb_518a5f:
    movi    a10, 0xfffffdbc
    beq     a3, a10, .Lb_518a6c
    add.n   a11, a3, a4
    mov.n   a10, a3
    call8   pm_adhoc_peer_cleanup
.Lb_518a6c:
    retw.n
    .size pm_adhoc_conn_notify, . - pm_adhoc_conn_notify

# ---- pm_adhoc_enable  (code 0x918a70, data view 0x518a70, 19 bytes)  found by: call
#      module PM; name confidence medium; pm_set_state(1 or 2)
    .section .text.o518a70, "ax", @progbits
    .balign 4
    .global pm_adhoc_enable
    .type pm_adhoc_enable, @function
pm_adhoc_enable:
    entry   a1, 32
    beqz.n  a2, .Lb_518a7c
    movi.n  a10, 1
    call8   pm_set_state
    retw.n
.Lb_518a7c:
    movi.n  a10, 2
    call8   pm_set_state
    retw.n
    .size pm_adhoc_enable, . - pm_adhoc_enable

# ---- pm_adhoc_init  (code 0x918a84, data view 0x518a84, 61 bytes)  found by: call
#      module PM; name confidence medium; registers interrupt handlers 0x10 and 0x1, ATIM timer
    .section .text.o518a84, "ax", @progbits
    .balign 4
    .global pm_adhoc_init
    .type pm_adhoc_init, @function
pm_adhoc_init:
    entry   a1, 32
    mov.n   a10, a2
    movi.n  a11, 16
    L32R    a12, lit_5034d0
    call8   wlan_intr_register
    mov.n   a10, a2
    movi.n  a11, 1
    L32R    a12, lit_5034d4
    call8   wlan_intr_register
    mov.n   a12, a2
    L32R    a8, lit_5031e8
    L32R    a10, lit_5034c8
    l32i    a8, a8, 0x140
    L32R    a11, lit_5034d8
    callx8  a8
    movi.n  a9, 5
    movi.n  a11, 20
    L32R    a10, lit_5033d4
    movi.n  a12, 10
    s16i    a12, a10, 36
    s32i.n  a12, a10, 28
    s32i.n  a11, a10, 24
    s8i     a9, a10, 61
    retw.n
    .size pm_adhoc_init, . - pm_adhoc_init

# ---- pm_set_params  (code 0x918aec, data view 0x518aec, 233 bytes)  found by: call
#      module PM; name confidence high; dbglog PM_SET_PM_PARAMS1/2
    .section .text.o518aec, "ax", @progbits
    .balign 4
    .global pm_set_params
    .type pm_set_params, @function
pm_set_params:
    entry   a1, 32
    l32i.n  a9, a2, 0
    L32R    a3, lit_5033d4
    beqz.n  a9, .Lb_518b0b
    l8ui    a8, a3, 78
    s32i    a9, a3, 0x130
    beqz.n  a8, .Lb_518b0b
    srli    a10, a9, 1
    s32i    a10, a3, 188
    bnez.n  a10, .Lb_518b0b
    movi.n  a11, 1
    s32i    a11, a3, 188
.Lb_518b0b:
    l32i.n  a9, a2, 4
    l8ui    a12, a3, 78
    beqz.n  a9, .Lb_518b22
    addi.n  a9, a9, -1
    s32i    a9, a3, 0x134
    s32i    a9, a3, 0x150
    beqz.n  a12, .Lb_518b22
    s32i    a9, a3, 192
    s32i    a9, a3, 0x120
.Lb_518b22:
    l32i.n  a12, a2, 8
    beqz.n  a12, .Lb_518b31
    l32i.n  a10, a3, 0
    s32i    a12, a3, 0x138
    l16ui   a11, a2, 8
    call8   wlan_set_dtim_policy
.Lb_518b31:
    l32i.n  a9, a2, 12
    l8ui    a13, a3, 78
    beqz.n  a9, .Lb_518b49
    s32i    a9, a3, 0x13c
    beqz.n  a13, .Lb_518b49
    l32i    a14, a3, 200
    srli    a14, a14, 1
    minu    a14, a9, a14
    s32i    a14, a3, 208
.Lb_518b49:
    l32i.n  a11, a2, 16
    l8ui    a15, a3, 78
    beqz.n  a11, .Lb_518b71
    s32i    a11, a3, 0x140
    beqz.n  a15, .Lb_518b71
    movi.n  a9, -1
    or      a10, a3, a3
    movi    a8, 4
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a8, .Lb_518b68
    .end transform
    l32i    a12, a10, 228
    addi.n  a10, a10, 4
    minu    a9, a12, a9
.Lb_518b68:
    srli    a13, a9, 1
    minu    a13, a11, a13
    s32i    a13, a3, 212
.Lb_518b71:
    l32i.n  a14, a2, 20
    bnez.n  a14, .Lb_518b7b
    l32i    a14, a3, 0x144
    j       .Lb_518b7e
.Lb_518b7b:
    s32i    a14, a3, 0x144
.Lb_518b7e:
    l32i.n  a13, a2, 24
    bnez.n  a13, .Lb_518b88
    l32i    a13, a3, 0x148
    j       .Lb_518b8b
.Lb_518b88:
    s32i    a13, a3, 0x148
.Lb_518b8b:
    L32R    a10, lit_5034dc
    l32i    a11, a3, 0x138
    slli    a12, a14, 8
    L32R    a2, lit_5031e8
    l32i    a14, a3, 0x134
    l32i    a8, a2, 0x1b0
    slli    a11, a11, 16
    or      a11, a11, a12
    or      a11, a13, a11
    l32i    a12, a3, 192
    slli    a13, a14, 16
    or      a12, a12, a13
    callx8  a8
    L32R    a10, lit_5034e0
    l32i    a8, a2, 0x1b0
    l32i    a13, a3, 0x140
    l32i    a12, a3, 0x13c
    l32i    a11, a3, 208
    slli    a12, a12, 16
    or      a11, a11, a12
    l32i    a12, a3, 212
    slli    a13, a13, 16
    or      a12, a12, a13
    callx8  a8
    retw.n
    .size pm_set_params, . - pm_set_params

# ---- pm_is_ps_announced  (code 0x918bd8, data view 0x518bd8, 35 bytes)  found by: call
#      module PM; name confidence medium; associated and (state != 2 or fake sleep)
    .section .text.o518bd8, "ax", @progbits
    .balign 4
    .global pm_is_ps_announced
    .type pm_is_ps_announced, @function
pm_is_ps_announced:
    entry   a1, 32
    L32R    a2, lit_5033d4
    l8ui    a3, a2, 78
    l32i.n  a8, a2, 4
    beqz.n  a3, .Lb_518bf7
    bnei    a8, 2, .Lb_518bf3
    l8ui    a9, a2, 76
    slli    a9, a9, 24
    srai    a9, a9, 24
    beqz.n  a9, .Lb_518bf7
.Lb_518bf3:
    movi.n  a2, 1
    retw.n
.Lb_518bf7:
    movi.n  a2, 0
    retw.n
    .size pm_is_ps_announced, . - pm_is_ps_announced

# ---- pm_chan_op_req  (code 0x918bfc, data view 0x518bfc, 97 bytes)  found by: call
#      module PM; name confidence high; dbglog PM_CHAN_OP_REQ
    .section .text.o518bfc, "ax", @progbits
    .balign 4
    .global pm_chan_op_req
    .type pm_chan_op_req, @function
pm_chan_op_req:
    entry   a1, 32
    L32R    a3, lit_5033d4
    l8ui    a12, a3, 227
    beqz.n  a2, .Lb_518c1e
    bnez.n  a12, .Lb_518c13
    movi.n  a10, 2
    movi.n  a11, 1
    call8   pm_set_my_beacon_policy
    l8ui    a12, a3, 227
.Lb_518c13:
    addi.n  a12, a12, 1
    extui   a12, a12, 0, 8
    s8i     a12, a3, 227
    j       .Lb_518c45
.Lb_518c1e:
    addi.n  a8, a12, -1
    extui   a8, a8, 0, 8
    bnez.n  a12, .Lb_518c36
    L32R    a15, lit_5034e4
    L32R    a14, lit_5034e8
    L32R    a13, lit_5034ec
    memw
    l32i.n  a13, a13, 0
    memw
.Lb_518c36:
    s8i     a8, a3, 227
    bnez.n  a8, .Lb_518c42
    movi.n  a10, 1
    movi.n  a11, 1
    call8   pm_set_my_beacon_policy
.Lb_518c42:
    l8ui    a12, a3, 227
.Lb_518c45:
    L32R    a8, lit_5031e8
    mov.n   a11, a2
    l32i    a8, a8, 0x1b0
    L32R    a10, lit_5034f0
    callx8  a8
    l8ui    a9, a3, 78
    bnez.n  a9, .Lb_518c5b
    call8   pm_check_search_opportunity
.Lb_518c5b:
    retw.n
    .size pm_chan_op_req, . - pm_chan_op_req

# ---- pm_check_search_opportunity  (code 0x918c60, data view 0x518c60, 72 bytes)  found by: call
#      module PM; name confidence high; traffic test then dc_search_opportunity
    .section .text.o518c60, "ax", @progbits
    .balign 4
    .global pm_check_search_opportunity
    .type pm_check_search_opportunity, @function
pm_check_search_opportunity:
    entry   a1, 32
    L32R    a2, lit_5033d4
    l8ui    a8, a2, 227
    l8ui    a9, a2, 64
    beqz.n  a8, .Lb_518c7e
    slli    a9, a9, 24
    srai    a9, a9, 24
    beqz.n  a9, .Lb_518c80
    bnei    a9, 1, .Lb_518c7e
    l8ui    a11, a2, 77
    beqz.n  a11, .Lb_518c80
.Lb_518c7e:
    retw.n
.Lb_518c80:
    L32R    a8, lit_5031e8
    l32i    a8, a8, 88
    callx8  a8
    l8ui    a9, a2, 78
    l32i    a12, a2, 0x114
    beqz.n  a9, .Lb_518ca3
    l32i    a11, a2, 0x130
    sub     a12, a10, a12
    bgeu    a11, a12, .Lb_518c7e
    movi    a10, 128
    call8   wlan_intr_is_pending
    bnez    a10, .Lb_518c7e
.Lb_518ca3:
    call8   dc_search_opportunity
    retw.n
    .size pm_check_search_opportunity, . - pm_check_search_opportunity

# ---- pm_conn_notify  (code 0x918cd4, data view 0x518cd4, 64 bytes)  found by: call
#      module PM; name confidence high; dbglog PM_CONN_NOTIFY
    .section .text.o518cd4, "ax", @progbits
    .balign 4
    .global pm_conn_notify
    .type pm_conn_notify, @function
pm_conn_notify:
    entry   a1, 32
    L32R    a10, lit_5034f8
    mov.n   a11, a2
    slli    a13, a3, 16
    slli    a12, a4, 8
    L32R    a8, lit_5031e8
    or      a12, a12, a13
    l32i    a8, a8, 0x1b0
    or      a12, a5, a12
    callx8  a8
    L32R    a9, lit_5033d4
    extui   a10, a2, 0, 8
    s8i     a10, a9, 78
    beqz.n  a2, .Lb_518d07
    s8i     a4, a9, 81
    s8i     a5, a9, 223
    s32i    a6, a9, 200
    s32i.n  a3, a9, 16
.Lb_518d07:
    bnei    a3, 1, .Lb_518d0f
    call8   pm_infra_conn_notify
    retw.n
.Lb_518d0f:
    call8   pm_adhoc_conn_notify
    retw.n
    .size pm_conn_notify, . - pm_conn_notify

# ---- pm_get_chip_state  (code 0x918d14, data view 0x518d14, 10 bytes)
#      module PM; name confidence high; returns pm[8]
    .section .text.o518d14, "ax", @progbits
    .balign 4
    .global pm_get_chip_state
    .type pm_get_chip_state, @function
pm_get_chip_state:
    entry   a1, 32
    L32R    a2, lit_5033d4
    l32i.n  a2, a2, 8
    retw.n
    .size pm_get_chip_state, . - pm_get_chip_state

# ---- pm_set_powermode  (code 0x918d20, data view 0x518d20, 843 bytes)  found by: call
#      module PM; name confidence high; emits PM_SET_POWERMODE; (mode 1 release 2 take 3 fake sleep on 4 off, module); alias pm_update_power_refcount
    .section .text.o518d20, "ax", @progbits
    .balign 4
    .global pm_set_powermode
    .type pm_set_powermode, @function
pm_set_powermode:
    entry   a1, 64
    L32R    a7, lit_50328c
    movi.n  a5, 0
    L32R    a12, lit_5033d4
    addi.n  a8, a2, -1
    addi    a4, a12, 52
    l32i.n  a9, a12, 8
    s32i.n  a9, a1, 24
    beqz    a8, .Lb_518e09
    movi.n  a6, 1
    beqi    a2, 2, .Lb_518d8d
    movi.n  a10, 0
    addi    a11, a2, -3
    beqz    a11, .Lb_518edd
    addi    a14, a2, -4
    beqz    a14, .Lb_518f3c
    movi.n  a5, -1
.Lb_518d4c:
    L32R    a10, lit_5034fc
    slli    a13, a2, 8
    l32i.n  a12, a1, 24
    L32R    a8, lit_5031e8
    l8ui    a11, a4, 24
    l32i    a8, a8, 0x1b0
    slli    a11, a11, 24
    slli    a12, a12, 16
    or      a12, a12, a13
    srai    a11, a11, 24
    l8ui    a13, a4, 12
    or      a12, a3, a12
    slli    a13, a13, 24
    srai    a13, a13, 24
    slli    a13, a13, 16
    or      a11, a11, a13
    callx8  a8
    bnei    a2, 1, .Lb_518d89
    l8ui    a13, a4, 26
    bnez.n  a13, .Lb_518d89
    call8   pm_check_search_opportunity
.Lb_518d89:
    mov.n   a2, a5
    retw.n
.Lb_518d8d:
    l8ui    a9, a12, 64
    slli    a9, a9, 24
    srai    a9, a9, 24
    bnez    a9, .Lb_518df1
    s32i.n  a2, a12, 8
    l32i.n  a11, a7, 0
    l8ui    a10, a12, 78
    l32i    a11, a11, 200
    beqz.n  a10, .Lb_518ddd
    mov.n   a10, a6
    mov.n   a13, a12
    l32i.n  a13, a13, 4
    movi.n  a12, 2
    addi    a13, a13, -3
    moveqz  a10, a12, a13
    callx8  a11
    L32R    a14, lit_5033d4
    l32i.n  a14, a14, 16
    bnei    a14, 1, .Lb_518dd4
    l32i.n  a8, a7, 0
    l32i    a8, a8, 240
    callx8  a8
    l32i.n  a8, a7, 0
    movi    a9, 0x200
    l32i    a8, a8, 236
    or      a10, a10, a9
    callx8  a8
.Lb_518dd4:
    call8   btcoex_pm_awake_hook
    L32R    a12, lit_5033d4
    j       .Lb_518de8
.Lb_518ddd:
    mov.n   a10, a6
    callx8  a11
    call8   btcoex_pm_awake_hook
    L32R    a12, lit_5033d4
.Lb_518de8:
    l8ui    a9, a4, 12
    slli    a9, a9, 24
    srai    a9, a9, 24
.Lb_518df1:
    addi.n  a11, a9, 1
    s8i     a11, a4, 12
    add.n   a11, a3, a12
    l8ui    a10, a11, 65
    slli    a10, a10, 24
    srai    a10, a10, 24
    addi.n  a10, a10, 1
    s8i     a10, a11, 65
    j       .Lb_518d4c
.Lb_518e09:
    l8ui    a13, a12, 64
    add.n   a6, a3, a12
    slli    a13, a13, 24
    srai    a13, a13, 24
    addi.n  a13, a13, -1
    s8i     a13, a12, 64
    l8ui    a11, a6, 65
    slli    a11, a11, 24
    srai    a11, a11, 24
    addi.n  a11, a11, -1
    s8i     a11, a6, 65
    l8ui    a9, a12, 64
    slli    a9, a9, 24
    srai    a9, a9, 24
    bnez    a9, .Lb_518e9b
    l8ui    a14, a12, 78
    s32i.n  a2, a12, 8
    beqz    a14, .Lb_518e82
    l32i.n  a15, a12, 16
    bnei    a15, 1, .Lb_518e6f
    l8ui    a8, a4, 240
    slli    a8, a8, 24
    srai    a8, a8, 24
    bnez.n  a8, .Lb_518e61
    l32i.n  a8, a7, 0
    l32i    a8, a8, 240
    callx8  a8
    l32i.n  a8, a7, 0
    movi    a9, 0xfffffdff
    l32i    a8, a8, 236
    and     a10, a10, a9
    callx8  a8
.Lb_518e61:
    l32i.n  a8, a7, 0
    l32i.n  a8, a8, 24
    mov.n   a10, a1
    callx8  a8
    l32i.n  a9, a1, 16
    s32i    a9, a4, 152
.Lb_518e6f:
    l32i.n  a8, a7, 0
    l32i    a8, a8, 200
    movi.n  a10, 4
    callx8  a8
    call8   btcoex_pm_sleep_hook
    L32R    a12, lit_5033d4
    j       .Lb_518e92
.Lb_518e82:
    l32i.n  a8, a7, 0
    l32i    a8, a8, 200
    movi.n  a10, 3
    callx8  a8
    call8   btcoex_pm_sleep_hook
    L32R    a12, lit_5033d4
.Lb_518e92:
    l8ui    a9, a4, 12
    slli    a9, a9, 24
    srai    a9, a9, 24
.Lb_518e9b:
    bltz    a9, .Lb_518ea7
    l8ui    a10, a6, 65
    extui   a10, a10, 7, 1
    beqz    a10, .Lb_518d4c
.Lb_518ea7:
    movi.n  a7, 0
    mov.n   a6, a12
.Lb_518eab:
    L32R    a10, lit_503500
    mov.n   a11, a7
    l8ui    a12, a6, 65
    L32R    a8, lit_5031e8
    slli    a12, a12, 24
    l32i    a8, a8, 0x1b0
    srai    a12, a12, 24
    callx8  a8
    addi.n  a6, a6, 1
    addi.n  a7, a7, 1
    bnei    a7, 10, .Lb_518eab
    L32R    a10, lit_503508
    L32R    a9, lit_50350c
    L32R    a11, lit_503504
    memw
    l32i.n  a11, a11, 0
    memw
    j       .Lb_518d4c
.Lb_518edd:
    l8ui    a13, a12, 78
    l32i    a11, a12, 0x12c
    beqz    a13, .Lb_518d4c
    ssl     a3
    sll     a14, a6
    s32i.n  a14, a1, 20
    bnone   a11, a14, .Lb_518efc
    L32R    a15, lit_503510
    memw
    l32i.n  a15, a15, 0
    memw
.Lb_518efc:
    l32i.n  a8, a12, 16
    addi.n  a8, a8, -1
    beqz    a8, .Lb_518fc4
    l32i.n  a8, a7, 0
    L32R    a9, lit_5033d4
    movi.n  a10, 0
    s32i.n  a2, a9, 8
    s32i    a10, a9, 84
    l32i    a8, a8, 200
    movi.n  a10, 2
    callx8  a8
    call8   btcoex_pm_awake_hook
    L32R    a12, lit_5033d4
    l32i.n  a13, a1, 20
    l32i    a5, a12, 84
    l8ui    a11, a12, 76
    l32i    a14, a12, 0x12c
    slli    a11, a11, 24
    or      a13, a13, a14
    s32i    a13, a12, 0x12c
    srai    a11, a11, 24
    addi.n  a11, a11, 1
    s8i     a11, a12, 76
    j       .Lb_518d4c
.Lb_518f3c:
    l8ui    a13, a12, 78
    l32i    a11, a12, 0x12c
    beqz    a13, .Lb_518d4c
    ssl     a3
    sll     a14, a6
    s32i.n  a14, a1, 20
    bany    a14, a11, .Lb_518f5e
    L32R    a8, lit_503514
    L32R    a15, lit_503518
    memw
    l32i.n  a15, a15, 36
    memw
.Lb_518f5e:
    l8ui    a9, a12, 76
    l32i.n  a13, a1, 20
    movi.n  a14, -1
    xor     a13, a13, a14
    slli    a9, a9, 24
    srai    a9, a9, 24
    and     a13, a11, a13
    s32i    a13, a12, 0x12c
    addi.n  a9, a9, -1
    slli    a9, a9, 24
    srai    a9, a9, 24
    s8i     a9, a12, 76
    bnez    a9, .Lb_518d4c
    s32i    a10, a12, 84
    l32i.n  a11, a7, 0
    l8ui    a15, a12, 64
    l32i    a11, a11, 200
    slli    a15, a15, 24
    srai    a15, a15, 24
    bnez    a15, .Lb_51903d
    movi.n  a10, 4
    callx8  a11
    call8   btcoex_pm_sleep_hook
.Lb_518f9e:
    L32R    a13, lit_5033d4
    l32i.n  a12, a13, 16
    s32i.n  a6, a13, 8
    addi.n  a12, a12, -1
    bnez    a12, .Lb_518d4c
    mov.n   a14, a13
    l32i.n  a14, a14, 4
    addi    a14, a14, -2
    bnez    a14, .Lb_51905a
    movi.n  a11, 4
    movi.n  a12, 0
    mov.n   a10, a13
    l32i.n  a10, a10, 0
    movi.n  a13, 0
    call8   txrx_send_null
    j       .Lb_519065
.Lb_518fc4:
    l8ui    a9, a12, 76
    slli    a9, a9, 24
    srai    a9, a9, 24
    bnez    a9, .Lb_51902a
    movi.n  a11, 1
    l32i.n  a13, a12, 12
    movi.n  a5, 0
    addi    a10, a13, -3
    addi    a13, a13, -4
    moveqz  a5, a11, a13
    bgeui   a10, 2, .Lb_518fea
    movi.n  a10, 0
    call8   pm_wakeup
    L32R    a12, lit_5033d4
.Lb_518fea:
    l32i.n  a14, a12, 4
    s32i.n  a2, a12, 8
    bnei    a14, 2, .Lb_51904a
    bnez    a5, .Lb_51904a
    movi.n  a11, 4
    L32R    a12, lit_503340
    L32R    a10, lit_5033d4
    movi.n  a13, 2
    l32i.n  a10, a10, 0
    call8   txrx_send_null
    movi.n  a11, 24
.Lb_519005:
    movi.n  a10, 2
    l32i.n  a8, a7, 0
    L32R    a9, lit_5033d4
    l32i    a8, a8, 200
    s32i    a11, a9, 84
    callx8  a8
    call8   btcoex_pm_awake_hook
    call8   pm_cancel_ps_states
    L32R    a12, lit_5033d4
    l8ui    a9, a12, 76
    l32i    a11, a12, 0x12c
    slli    a9, a9, 24
    srai    a9, a9, 24
.Lb_51902a:
    l32i    a5, a12, 84
    l32i.n  a13, a1, 20
    addi.n  a10, a9, 1
    s8i     a10, a12, 76
    or      a13, a13, a11
    s32i    a13, a12, 0x12c
    j       .Lb_518d4c
.Lb_51903d:
    movi.n  a10, 1
    callx8  a11
    call8   btcoex_pm_awake_hook
    movi.n  a6, 2
    j       .Lb_518f9e
.Lb_51904a:
    l32i.n  a8, a7, 0
    l32i    a8, a8, 128
    L32R    a10, lit_5033d8
    callx8  a8
    movi.n  a11, 0
    j       .Lb_519005
.Lb_51905a:
    l32i.n  a8, a7, 0
    l32i    a8, a8, 132
    L32R    a10, lit_5033d8
    callx8  a8
.Lb_519065:
    call8   pm_apsd_restart
    j       .Lb_518d4c
    .size pm_set_powermode, . - pm_set_powermode

# ---- pm_enable  (code 0x91906c, data view 0x51906c, 158 bytes)  found by: call
#      module PM; name confidence high; emits PM_ENABLE (0x8c020000); CORRECTS pm_set_powermode
    .section .text.o51906c, "ax", @progbits
    .balign 4
    .global pm_enable
    .type pm_enable, @function
pm_enable:
    entry   a1, 32
    L32R    a3, lit_503448
    l8ui    a9, a3, 237
    slli    a9, a9, 24
    srai    a9, a9, 24
    beqz    a2, .Lb_5190e9
    bnez.n  a9, .Lb_51908e
    L32R    a11, lit_50351c
    L32R    a10, lit_503520
    memw
    l32i.n  a10, a10, 0
    memw
.Lb_51908e:
    addi.n  a13, a9, -1
.Lb_519090:
    L32R    a10, lit_503524
    l8ui    a12, a3, 19
    L32R    a8, lit_5031e8
    slli    a11, a13, 24
    srai    a11, a11, 24
    s8i     a11, a3, 237
    l32i    a8, a8, 0x1b0
    slli    a11, a11, 8
    or      a11, a2, a11
    callx8  a8
    beqz.n  a2, .Lb_5190d9
    l8ui    a12, a3, 237
    slli    a12, a12, 24
    srai    a12, a12, 24
    bnez.n  a12, .Lb_5190e5
    beqz.n  a2, .Lb_5190d9
.Lb_5190bd:
    l8ui    a13, a3, 19
    extui   a10, a2, 0, 8
    beq     a13, a10, .Lb_5190e5
    L32R    a3, lit_5033d4
    l8ui    a14, a3, 78
    l32i.n  a15, a3, 16
    beqz.n  a14, .Lb_5190ff
    bnei    a15, 1, .Lb_5190ee
    call8   pm_infra_enable
    j       .Lb_5190f9
.Lb_5190d9:
    l8ui    a8, a3, 237
    slli    a8, a8, 24
    srai    a8, a8, 24
    beqi    a8, 1, .Lb_5190bd
.Lb_5190e5:
    movi.n  a2, 0
    retw.n
.Lb_5190e9:
    addi.n  a13, a9, 1
    j       .Lb_519090
.Lb_5190ee:
    call8   pm_adhoc_enable
    j       .Lb_5190f9
.Lb_5190f4:
    movi.n  a10, 2
    call8   pm_set_state
.Lb_5190f9:
    s8i     a2, a3, 77
    j       .Lb_5190e5
.Lb_5190ff:
    beqz    a2, .Lb_5190f4
    movi.n  a10, 1
    call8   pm_set_state
    j       .Lb_5190f9
    .size pm_enable, . - pm_enable

# ---- pm_init  (code 0x91910c, data view 0x51910c, 227 bytes)  found by: call
#      module PM; name confidence high; dbglog PM_INIT
    .section .text.o51910c, "ax", @progbits
    .balign 4
    .global pm_init
    .type pm_init, @function
pm_init:
    entry   a1, 32
    L32R    a4, lit_5031e8
    l32i    a8, a4, 0x1a8
    L32R    a10, lit_503528
    callx8  a8
    movi.n  a11, 0
    movi    a12, 0x160
    L32R    a3, lit_5033d4
    l32i    a8, a4, 188
    mov.n   a10, a3
    callx8  a8
    s32i.n  a2, a3, 0
    movi.n  a11, 10
    movi.n  a12, 63
    movi.n  a14, 50
    movi.n  a15, 2
    L32R    a13, lit_50352c
    movi    a8, 200
    movi.n  a9, 0
    movi.n  a10, 1
    s32i.n  a10, a3, 4
    s32i.n  a10, a3, 8
    s32i.n  a10, a3, 16
    s8i     a10, a3, 77
    s8i     a9, a3, 78
    s32i    a9, a3, 84
    s32i    a8, a13, 152
    s32i    a15, a13, 160
    s32i    a14, a13, 164
    s8i     a12, a13, 192
    s32i    a10, a13, 172
    s32i    a10, a13, 180
    s32i    a10, a13, 144
    s32i    a9, a13, 156
    s32i    a9, a13, 184
    s32i    a11, a13, 168
    s32i.n  a11, a13, 60
    s32i    a9, a13, 188
    movi.n  a11, 4
    s32i    a11, a13, 176
    mov.n   a9, a3
    movi.n  a10, -1
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a11, .Lb_519185
    .end transform
    s32i    a10, a9, 228
    s32i    a10, a9, 244
    addi.n  a9, a9, 4
.Lb_519185:
    L32R    a10, lit_50340c
    L32R    a11, lit_503530
    l32i    a8, a4, 0x140
    mov.n   a12, a3
    callx8  a8
    L32R    a10, lit_503534
    L32R    a11, lit_503538
    l32i    a8, a4, 0x140
    mov.n   a12, a3
    callx8  a8
    L32R    a10, lit_5033ec
    L32R    a11, lit_50353c
    l32i    a8, a4, 0x140
    mov.n   a12, a3
    callx8  a8
    mov.n   a12, a3
    L32R    a10, lit_5033e0
    l32i    a8, a4, 0x140
    L32R    a11, lit_503540
    callx8  a8
    L32R    a10, lit_503544
    movi.n  a11, 2
    call8   txrx_register_drain_cb
    L32R    a10, lit_503548
    movi.n  a11, 2
    call8   txrx_register_txcomplete_cb
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 200
    movi.n  a10, 3
    callx8  a8
    call8   btcoex_pm_sleep_hook
    mov.n   a10, a2
    call8   pm_adhoc_init
    mov.n   a10, a2
    movi    a11, 128
    L32R    a12, lit_50354c
    call8   wlan_intr_register
    retw.n
    .size pm_init, . - pm_init
