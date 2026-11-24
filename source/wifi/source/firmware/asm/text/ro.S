# ro.S - functions of module RO; one section per function (.text.o<stock address>), placed by athwlan.ld

# ---- ro_bmiss_clear  (code 0x927104, data view 0x527104, 31 bytes)  found by: call
#      module RO; name confidence high; own beacon after a first beacon miss: release module 8
    .section .text.o527104, "ax", @progbits
    .balign 4
    .global ro_bmiss_clear
    .type ro_bmiss_clear, @function
ro_bmiss_clear:
    entry   a1, 32
    L32R    a12, lit_503e9c
    l32i    a8, a12, 0x1fc
    bnei    a8, 1, .Lb_527121
    movi.n  a10, 1
    movi.n  a11, 8
    movi.n  a9, 0
    s32i    a9, a12, 0x1fc
    call8   pm_set_powermode
    movi.n  a10, 1
    call8   btcoex_bmiss_gate
.Lb_527121:
    retw.n
    .size ro_bmiss_clear, . - ro_bmiss_clear

# ---- ro_bmiss_handler  (code 0x927124, data view 0x527124, 182 bytes)  found by: pointer in data
#      module RO; name confidence high; interrupt 0x40 handler; emits RO_BMISS_STATE1 then RO_BMISS_STATE2; CORRECTS ro_bmiss_state1
    .section .text.o527124, "ax", @progbits
    .balign 4
    .global ro_bmiss_handler
    .type ro_bmiss_handler, @function
ro_bmiss_handler:
    entry   a1, 48
    call8   cm_get_cur_bss
    mov.n   a3, a10
    call8   cm_get_state_flags
    movi.n  a5, 1
    extui   a8, a10, 0, 1
    beqz    a8, .Lb_5271d6
    L32R    a4, lit_503e9c
    l32i    a9, a4, 0x1fc
    movi.n  a10, 0
    addi.n  a9, a9, -1
    moveqz  a10, a5, a9
    call8   btcoex_bmiss_gate
    addi    a10, a10, -4
    beqz    a10, .Lb_5271d6
    L32R    a12, lit_503ea0
    l32i    a11, a12, 0x1fc
    mov.n   a10, a2
    addi.n  a11, a11, 1
    s32i    a11, a12, 0x1fc
    call8   pm_bmiss_notify
    s32i.n  a5, a1, 0
    movi.n  a10, 5
    mov.n   a11, a1
    call8   dc_set_param
    mov.n   a10, a3
    movi.n  a11, -1
    movi.n  a12, 1
    call8   ro_update_connection_state_metric
    L32R    a10, lit_50328c
    L32R    a6, lit_5031e8
    l32i.n  a10, a10, 0
    l32i    a12, a4, 0x1fc
    l32i.n  a10, a10, 36
    bnei    a12, 1, .Lb_5271b4
    callx8  a10
    mov.n   a11, a10
    l32i    a8, a6, 0x1ac
    L32R    a10, lit_503ea4
    callx8  a8
    mov.n   a10, a3
    movi.n  a11, -5
    movi.n  a12, 1
    call8   ro_update_connection_state_metric
    movi.n  a10, 1
    movi.n  a11, 8
    movi.n  a9, 0
    s32i    a9, a4, 0x1fc
    call8   pm_set_powermode
    l32i    a8, a6, 0x26c
    movi.n  a10, 8
    callx8  a8
    mov.n   a10, a3
    movi.n  a11, 64
    call8   cm_handoff_source
    j       .Lb_5271d6
.Lb_5271b4:
    callx8  a10
    mov.n   a11, a10
    l32i    a8, a6, 0x1ac
    L32R    a10, lit_503ea8
    callx8  a8
    s32i    a5, a4, 0x1fc
    movi.n  a10, 2
    movi.n  a11, 8
    call8   pm_set_powermode
    call8   cm_get_cur_bss
    mov.n   a11, a10
    mov.n   a10, a2
    call8   wlan_bmiss_rearm_timers
.Lb_5271d6:
    movi.n  a2, 0
    retw.n
    .size ro_bmiss_handler, . - ro_bmiss_handler

# ---- ro_rssi_int_400  (code 0x9271dc, data view 0x5271dc, 31 bytes)  found by: pointer in data
#      module RO; name confidence medium; interrupt 0x400 handler; signal-quality check
    .section .text.o5271dc, "ax", @progbits
    .balign 4
    .global ro_rssi_int_400
    .type ro_rssi_int_400, @function
ro_rssi_int_400:
    entry   a1, 32
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i.n  a8, a8, 36
    callx8  a8
    L32R    a11, lit_503eac
    l32i    a9, a11, 0x1fc
    addi.n  a9, a9, 1
    s32i    a9, a11, 0x1fc
    call8   ro_sq_check
    movi.n  a2, 0
    retw.n
    .size ro_rssi_int_400, . - ro_rssi_int_400

# ---- ro_rssi_int_2000  (code 0x9271fc, data view 0x5271fc, 31 bytes)  found by: pointer in data
#      module RO; name confidence medium; interrupt 0x2000 handler; signal-quality check
    .section .text.o5271fc, "ax", @progbits
    .balign 4
    .global ro_rssi_int_2000
    .type ro_rssi_int_2000, @function
ro_rssi_int_2000:
    entry   a1, 32
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i.n  a8, a8, 36
    callx8  a8
    L32R    a11, lit_503eb0
    l32i    a9, a11, 0x1fc
    addi.n  a9, a9, 1
    s32i    a9, a11, 0x1fc
    call8   ro_sq_check
    movi.n  a2, 0
    retw.n
    .size ro_rssi_int_2000, . - ro_rssi_int_2000

# ---- ro_high_signal_quality_event  (code 0x92721c, data view 0x52721c, 99 bytes)  found by: call
#      module RO; name confidence high; dbglog
    .section .text.o52721c, "ax", @progbits
    .balign 4
    .global ro_high_signal_quality_event
    .type ro_high_signal_quality_event, @function
ro_high_signal_quality_event:
    entry   a1, 32
    call8   cm_get_cur_bss
    mov.n   a4, a10
    slli    a11, a2, 16
    L32R    a5, lit_5031e8
    or      a11, a3, a11
    l32i    a8, a5, 0x1ac
    L32R    a10, lit_503eb4
    callx8  a8
    mov.n   a10, a4
    mov.n   a11, a3
    movi.n  a12, 2
    call8   ro_update_rssi
    L32R    a12, lit_503eb8
    l32i.n  a12, a12, 44
    bbsi    a12, 0, .Lb_52727a
    bnez.n  a2, .Lb_527256
    mov.n   a11, a3
    l32i    a8, a5, 0x294
    movi.n  a10, 1
    callx8  a8
    j       .Lb_527267
.Lb_527256:
    bnei    a2, 1, .Lb_527267
    movi.n  a10, 1
    slli    a11, a3, 16
    l32i    a8, a5, 0x298
    srai    a11, a11, 16
    callx8  a8
.Lb_527267:
    L32R    a8, lit_50328c
    movi.n  a10, 13
    l32i.n  a8, a8, 0
    movi.n  a11, 0
    l32i.n  a8, a8, 60
    movi    a12, 128
    callx8  a8
    retw.n
.Lb_52727a:
    call8   ro_sq_auto_thresholds
    retw.n
    .size ro_high_signal_quality_event, . - ro_high_signal_quality_event

# ---- ro_low_signal_quality_event  (code 0x927358, data view 0x527358, 85 bytes)  found by: call
#      module RO; name confidence high; dbglog; cm_handoff_source(bss, 0x100)
    .section .text.o527358, "ax", @progbits
    .balign 4
    .global ro_low_signal_quality_event
    .type ro_low_signal_quality_event, @function
ro_low_signal_quality_event:
    entry   a1, 32
    call8   cm_get_cur_bss
    mov.n   a4, a10
    slli    a11, a2, 16
    L32R    a5, lit_5031e8
    or      a11, a3, a11
    l32i    a8, a5, 0x1ac
    L32R    a10, lit_503ecc
    callx8  a8
    mov.n   a10, a4
    mov.n   a11, a3
    movi.n  a12, 2
    call8   ro_update_rssi
    L32R    a12, lit_503eb8
    l32i.n  a12, a12, 44
    bbsi    a12, 0, .Lb_5273a3
    bnez.n  a2, .Lb_527392
    mov.n   a11, a3
    l32i    a8, a5, 0x294
    movi.n  a10, 0
    callx8  a8
    j       .Lb_5273a3
.Lb_527392:
    bnei    a2, 1, .Lb_5273a3
    movi.n  a10, 0
    slli    a11, a3, 16
    l32i    a8, a5, 0x298
    srai    a11, a11, 16
    callx8  a8
.Lb_5273a3:
    mov.n   a10, a4
    movi    a11, 0x100
    call8   cm_handoff_source
    retw.n
    .size ro_low_signal_quality_event, . - ro_low_signal_quality_event

# ---- ro_sq_beacon_tick  (code 0x9273b0, data view 0x5273b0, 63 bytes)  found by: call
#      module RO; name confidence medium; per own beacon: counts down the sampling interval, then ro_sq_check
    .section .text.o5273b0, "ax", @progbits
    .balign 4
    .global ro_sq_beacon_tick
    .type ro_sq_beacon_tick, @function
ro_sq_beacon_tick:
    entry   a1, 32
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i.n  a8, a8, 36
    callx8  a8
    L32R    a2, lit_503ed0
    mov.n   a4, a10
    addi    a3, a2, 24
.Lb_5273c5:
    l32i    a9, a2, 0x1fc
    addmi   a11, a2, 0x200
    beqz.n  a9, .Lb_5273e8
    l16ui   a10, a11, 0
    addi.n  a10, a10, -1
    extui   a10, a10, 0, 16
    s16i    a10, a11, 0
    bnez.n  a10, .Lb_5273e8
    mov.n   a10, a4
    call8   ro_sq_check
    addmi   a12, a2, 0x200
    l32i    a11, a2, 0x1fc
    s16i    a11, a12, 0
.Lb_5273e8:
    addi.n  a2, a2, 12
    bne     a2, a3, .Lb_5273c5
    retw.n
    .size ro_sq_beacon_tick, . - ro_sq_beacon_tick

# ---- ro_sq_check  (code 0x927544, data view 0x527544, 144 bytes)  found by: call
#      module RO; name confidence high; compares the value with low/high thresholds; raises the events
    .section .text.o527544, "ax", @progbits
    .balign 4
    .global ro_sq_check
    .type ro_sq_check, @function
ro_sq_check:
    entry   a1, 48
    L32R    a8, lit_503eec
    l32i    a8, a8, 0x1fc
    s32i.n  a2, a1, 0
    beqz.n  a8, .Lb_527577
    call8   cm_get_state_flags
    bbci    a10, 0, .Lb_527577
    l32i.n  a11, a1, 0
    movi    a10, 101
    bltu    a10, a11, .Lb_527577
    L32R    a2, lit_503eb8
    movi    a7, 128
    l32i.n  a12, a2, 44
    L32R    a3, lit_503ec0
    bbci    a12, 0, .Lb_527579
    add.n   a13, a3, a7
    movi.n  a9, 0
    s8i     a9, a13, 136
    j       .Lb_52757b
.Lb_527577:
    retw.n
.Lb_527579:
    movi.n  a9, 1
.Lb_52757b:
    movi.n  a4, 0
    l32i.n  a5, a1, 0
    addi.n  a6, a9, 1
    extui   a5, a5, 0, 16
.Lb_527584:
    l32i.n  a8, a2, 44
    l16ui   a12, a3, 254
    bbci    a8, 3, .Lb_527595
    addmi   a9, a3, 0x100
    addi.n  a9, a9, 2
    l32i.n  a9, a9, 0
    beqz.n  a9, .Lb_5275ca
.Lb_527595:
    bltu    a5, a12, .Lb_5275a2
    add.n   a10, a3, a7
    l8ui    a10, a10, 136
    beqz.n  a10, .Lb_5275bc
    bltu    a10, a12, .Lb_5275bc
.Lb_5275a2:
    l16ui   a12, a3, 0x100
    add.n   a10, a3, a7
    bltu    a12, a5, .Lb_5275ca
    l8ui    a10, a10, 136
    beqz.n  a10, .Lb_5275b2
    bgeu    a12, a10, .Lb_5275ca
.Lb_5275b2:
    mov.n   a10, a4
    l32i.n  a11, a1, 0
    call8   ro_low_signal_quality_event
    j       .Lb_5275c3
.Lb_5275bc:
    mov.n   a10, a4
    l32i.n  a11, a1, 0
    call8   ro_high_signal_quality_event
.Lb_5275c3:
    add.n   a12, a3, a7
    l32i.n  a11, a1, 0
    s8i     a11, a12, 136
.Lb_5275ca:
    addi.n  a3, a3, 12
    addi.n  a4, a4, 1
    bne     a6, a4, .Lb_527584
    j       .Lb_527577
    .size ro_sq_check, . - ro_sq_check

# ---- ro_init  (code 0x927638, data view 0x527638, 264 bytes)  found by: call
#      module RO; name confidence high; dbglog RO_INIT
    .section .text.o527638, "ax", @progbits
    .balign 4
    .global ro_init
    .type ro_init, @function
ro_init:
    entry   a1, 32
    L32R    a11, lit_503efc
    movi.n  a12, 0
    L32R    a6, lit_503eb8
    L32R    a3, lit_5031e8
    s32i.n  a2, a6, 0
    l32i    a8, a3, 0x140
    addi    a10, a6, 104
    callx8  a8
    L32R    a4, lit_503f00
    addi    a5, a4, 24
.Lb_527657:
    mov.n   a10, a4
    movi.n  a11, 0
    l32i    a8, a3, 188
    movi.n  a12, 12
    callx8  a8
    addi.n  a4, a4, 12
    bne     a4, a5, .Lb_527657
    call8   ro_sq_disable_threshold
    movi.n  a10, 2
    movi.n  a11, 0
    movi.n  a12, 13
    call8   ro_sq_set_params
    movi.n  a10, 2
    movi.n  a11, 0
    movi    a12, 128
    call8   ro_sq_set_threshold
    mov.n   a10, a2
    movi.n  a11, 64
    L32R    a12, lit_503f04
    call8   wlan_intr_register
    mov.n   a10, a2
    movi    a11, 0x400
    L32R    a12, lit_503f08
    call8   wlan_intr_register
    mov.n   a10, a2
    L32R    a11, lit_503340
    L32R    a12, lit_503f0c
    call8   wlan_intr_register
    L32R    a10, lit_503f14
    movi    a12, 0x500
    l32i    a8, a3, 188
    L32R    a2, lit_503f10
    movi.n  a4, 0
    mov.n   a11, a4
    s32i    a4, a2, 124
    s8i     a4, a2, 128
    callx8  a8
    L32R    a10, lit_503f18
    movi.n  a11, 0
    l32i    a8, a3, 188
    movi.n  a12, 32
    callx8  a8
    L32R    a10, lit_503f1c
    movi.n  a11, 0
    l32i    a8, a3, 188
    movi.n  a12, 4
    callx8  a8
    L32R    a10, lit_503f20
    movi.n  a11, 0
    l32i    a8, a3, 188
    movi.n  a12, 4
    callx8  a8
    s32i    a4, a2, 156
    s32i    a4, a6, 124
    movi.n  a10, 0
    movi    a11, 0x400
    movi.n  a12, 6
    movi.n  a13, 3
    movi.n  a14, 2
    movi.n  a9, 31
    s32i.n  a9, a6, 40
    call8   ro_set_search_set
    movi.n  a10, 0
    movi.n  a11, 1
    movi.n  a12, 60
    call8   ro_set_search_interval
    movi.n  a10, 1
    movi.n  a11, 0
    movi.n  a12, 0
    movi.n  a13, 0
    movi.n  a14, 0
    call8   ro_set_search_set
    movi.n  a10, 1
    movi.n  a11, 60
    movi.n  a12, 60
    call8   ro_set_search_interval
    movi.n  a10, 0
    movi.n  a11, 1
    call8   ro_set_periodic_search_mode
    movi.n  a10, 1
    movi.n  a11, 1
    call8   ro_set_periodic_search_mode
    movi.n  a10, 5
    s32i.n  a10, a6, 44
    call8   ro_clear_stats
    s32i    a4, a2, 196
    L32R    a10, lit_503f24
    movi.n  a11, 8
    call8   txrx_register_txcomplete_cb
    l32i    a8, a3, 0x1a8
    L32R    a10, lit_503f28
    callx8  a8
    retw.n
    .size ro_init, . - ro_init

# ---- ro_refresh_roam_table  (code 0x927740, data view 0x527740, 122 bytes)  found by: call
#      module RO; name confidence high; dbglog
    .section .text.o527740, "ax", @progbits
    .balign 4
    .global ro_refresh_roam_table
    .type ro_refresh_roam_table, @function
ro_refresh_roam_table:
    entry   a1, 48
    L32R    a10, lit_503f2c
    L32R    a8, lit_5031e8
    mov.n   a11, a2
    l32i    a8, a8, 0x1b0
    mov.n   a12, a3
    callx8  a8
    L32R    a11, lit_503f30
    movi.n  a12, 0
    mov.n   a10, a2
    L32R    a9, lit_503eb8
    movi.n  a2, 1
    s32i.n  a3, a9, 4
    s32i.n  a4, a9, 8
    s32i.n  a2, a9, 12
    call8   co_acquire_lock
    beqz.n  a10, .Lb_527779
    movi.n  a2, 13
    retw.n
.Lb_52776e:
    movi.n  a10, 0
    movi.n  a11, 0
    call8   ro_refresh_roam_table_done
    movi.n  a2, 0
    retw.n
.Lb_527779:
    L32R    a12, lit_503f34
    L32R    a14, lit_50327c
    l32i    a10, a12, 0x1fc
    L32R    a13, lit_503f38
    beqz    a10, .Lb_527794
    L32R    a11, lit_503f3c
    memw
    l32i    a11, a11, 0
    memw
.Lb_527794:
    s32i    a2, a12, 0x1fc
    movi    a10, 2
    movi.n  a11, 8
    call8   pm_set_powermode
    movi.n  a10, 0
    mov.n   a11, a1
    call8   dc_get_param
    l32i.n  a15, a1, 0
    bbsi    a15, 14, .Lb_52776e
    call8   ro_next_refresh_candidate
    beqz    a10, .Lb_52776e
    movi.n  a11, 0
    call8   ro_update_roam_candidate
    movi.n  a2, 24
    retw.n
    .size ro_refresh_roam_table, . - ro_refresh_roam_table

# ---- ro_update_roam_candidate  (code 0x927818, data view 0x527818, 183 bytes)  found by: call, pointer in data
#      module RO; name confidence high; dbglog
    .section .text.o527818, "ax", @progbits
    .balign 4
    .global ro_update_roam_candidate
    .type ro_update_roam_candidate, @function
ro_update_roam_candidate:
    entry   a1, 48
    L32R    a4, lit_503eb8
    L32R    a5, lit_5032b0
    l32i.n  a4, a4, 0
    bnez.n  a2, .Lb_527833
    L32R    a9, lit_503654
    L32R    a8, lit_503f44
    memw
    l32i.n  a8, a8, 0
    memw
.Lb_527833:
    L32R    a8, lit_5031e8
    L32R    a10, lit_503f48
    l32i    a8, a8, 0x1ac
    or      a11, a3, a3
    callx8  a8
    addi    a9, a3, -16
    beqz    a9, .Lb_5278cd
    or      a10, a2, a2
    movi    a11, -1
    movi.n  a12, 1
    call8   ro_update_probe_count
    call8   co_get_cur_channel
    l32i.n  a15, a2, 8
    movi    a13, 0x110
    beq     a10, a15, .Lb_527880
    mov.n   a10, a15
    movi.n  a11, 0
    L32R    a13, lit_503f4c
    mov.n   a14, a2
    mov.n   a12, a13
    call8   co_start_op
    beqz    a10, .Lb_5278cd
    memw
    addmi   a10, a5, 0x200
    addi    a10, a10, 125
    l32i    a10, a10, 68
    memw
    retw.n
.Lb_527880:
    l16ui   a11, a15, 4
    movi.n  a10, 0
    and     a12, a11, a13
    bne     a12, a13, .Lb_527890
    bbsi    a11, 11, .Lb_527890
    movi.n  a10, 1
.Lb_527890:
    bnez.n  a10, .Lb_5278a1
    memw
    addmi   a14, a5, 0x200
    addi    a14, a14, 125
    l32i    a14, a14, 100
    memw
.Lb_5278a1:
    movi.n  a10, 0
    mov.n   a11, a1
    call8   dc_get_param
    l32i.n  a15, a1, 0
    bbsi    a15, 14, .Lb_5278cd
    mov.n   a10, a4
    mov.n   a11, a2
    movi.n  a14, 0
    movi    a12, 148
    movi    a13, 0x1f0
    addmi   a15, a4, 0x100
    l8ui    a15, a15, 240
    add.n   a13, a4, a13
    add.n   a12, a2, a12
    moveqz  a13, a14, a15
    movi.n  a14, 0
    movi.n  a15, 8
    call8   mgmt_send_probe_req
.Lb_5278cd:
    retw.n
    .size ro_update_roam_candidate, . - ro_update_roam_candidate

# ---- ro_update_roam_candidate_cb  (code 0x9278d0, data view 0x5278d0, 109 bytes)  found by: pointer in data
#      module RO; name confidence high; emits RO_UPDATE_ROAM_CANDIDATE_CB; transmit-complete client 8
    .section .text.o5278d0, "ax", @progbits
    .balign 4
    .global ro_update_roam_candidate_cb
    .type ro_update_roam_candidate_cb, @function
ro_update_roam_candidate_cb:
    entry   a1, 32
    L32R    a10, lit_503f50
    mov.n   a12, a4
    l32i.n  a2, a3, 16
    L32R    a8, lit_5031e8
    l32i    a2, a2, 76
    l32i    a8, a8, 0x1b0
    l8ui    a11, a2, 18
    l8ui    a15, a2, 19
    l8ui    a14, a2, 21
    l8ui    a13, a2, 20
    slli    a14, a14, 24
    slli    a13, a13, 16
    slli    a15, a15, 8
    or      a11, a11, a15
    or      a13, a13, a14
    or      a11, a11, a13
    callx8  a8
    L32R    a8, lit_503eb8
    l32i.n  a8, a8, 12
    bnei    a8, 1, .Lb_527927
    addi    a10, a2, 16
    call8   ro_find_bss
    beqz.n  a10, .Lb_527930
    bnez.n  a4, .Lb_527929
    movi.n  a11, 5
    movi.n  a12, 0
    call8   ro_update_probe_count
    j       .Lb_527930
.Lb_527920:
    movi.n  a10, 0
    movi.n  a11, 0
    call8   ro_refresh_roam_table_done
.Lb_527927:
    retw.n
.Lb_527929:
    movi.n  a11, -3
    movi.n  a12, 1
    call8   ro_update_connection_state_metric
.Lb_527930:
    call8   ro_next_refresh_candidate
    beqz    a10, .Lb_527920
    movi.n  a11, 0
    call8   ro_update_roam_candidate
    retw.n
    .size ro_update_roam_candidate_cb, . - ro_update_roam_candidate_cb

# ---- ro_update_roam_candidate_finish  (code 0x927940, data view 0x527940, 26 bytes)
#      module RO; name confidence high; dbglog:RO_UPDATE_ROAM_CANDIDATE_FINISH; callers=1
    .section .text.o527940, "ax", @progbits
    .balign 4
    .global ro_update_roam_candidate_finish
    .type ro_update_roam_candidate_finish, @function
ro_update_roam_candidate_finish:
    entry   a1, 32
    L32R    a8, lit_5031e8
    L32R    a10, lit_503f54
    l32i    a8, a8, 0x1ac
    mov.n   a11, a3
    callx8  a8
    movi.n  a10, 0
    mov.n   a11, a3
    call8   ro_refresh_roam_table_done
    retw.n
    .size ro_update_roam_candidate_finish, . - ro_update_roam_candidate_finish

# ---- ro_refresh_roam_table_done  (code 0x92795c, data view 0x52795c, 89 bytes)  found by: call, pointer in data
#      module RO; name confidence high; dbglog
    .section .text.o52795c, "ax", @progbits
    .balign 4
    .global ro_refresh_roam_table_done
    .type ro_refresh_roam_table_done, @function
ro_refresh_roam_table_done:
    entry   a1, 32
    L32R    a10, lit_503f58
    mov.n   a11, a3
    L32R    a7, lit_503eb8
    L32R    a8, lit_5031e8
    l32i.n  a2, a7, 4
    l32i    a8, a8, 0x1ac
    l32i.n  a4, a7, 8
    callx8  a8
    L32R    a5, lit_503f10
    L32R    a12, lit_5033fc
    l32i    a9, a5, 196
    L32R    a11, lit_503698
    beqi    a9, 1, .Lb_52798f
    L32R    a10, lit_503f5c
    memw
    l32i    a10, a10, 116
    memw
.Lb_52798f:
    movi.n  a10, 1
    movi.n  a11, 8
    movi.n  a6, 0
    s32i    a6, a5, 196
    call8   pm_set_powermode
    s8i     a6, a5, 128
    s32i.n  a6, a7, 4
    s32i.n  a6, a7, 8
    s32i.n  a6, a7, 12
    call8   co_return_to_home
    call8   co_release_lock
    beqz.n  a2, .Lb_5279b3
    mov.n   a10, a4
    mov.n   a11, a3
    callx8  a2
.Lb_5279b3:
    retw.n
    .size ro_refresh_roam_table_done, . - ro_refresh_roam_table_done

# ---- ro_periodic_search_cb  (code 0x9279b8, data view 0x5279b8, 128 bytes)  found by: call, pointer in data
#      module RO; name confidence high; dbglog
    .section .text.o5279b8, "ax", @progbits
    .balign 4
    .global ro_periodic_search_cb
    .type ro_periodic_search_cb, @function
ro_periodic_search_cb:
    entry   a1, 32
    L32R    a10, lit_503f60
    mov.n   a11, a3
    L32R    a2, lit_503eb8
    L32R    a5, lit_5031e8
    l32i.n  a4, a2, 0
    l32i    a8, a5, 0x1ac
    l32i    a2, a2, 124
    callx8  a8
    beqz    a2, .Lb_527a36
    l32i.n  a8, a2, 24
    l32i.n  a11, a2, 12
    bbci    a8, 1, .Lb_5279e8
    addi.n  a11, a11, 1
    l32i.n  a9, a2, 0
    s32i.n  a11, a2, 12
    bgeu    a9, a11, .Lb_5279e8
    movi.n  a12, 0
    s32i.n  a12, a2, 12
.Lb_5279e8:
    bnez    a3, .Lb_5279f1
    or      a10, a2, a2
    call8   ro_next_search_interval
.Lb_5279f1:
    movi    a9, 0x140
    add     a9, a4, a9
    l8ui    a13, a9, 176
    beqz.n  a13, .Lb_527a1d
    bnez.n  a3, .Lb_527a1d
    l32i    a11, a4, 0x18c
    bnei    a11, 1, .Lb_527a1d
    call8   dc_beacon_update_pending
    beqz.n  a10, .Lb_527a12
    movi.n  a10, 0
    movi.n  a11, 0
    movi.n  a12, 0
    call8   dc_set_beacon_update
.Lb_527a12:
    call8   cm_get_cur_bss
    L32R    a11, lit_50329c
    call8   cm_handoff_source
    retw.n
.Lb_527a1d:
    L32R    a3, lit_503f64
    l32i    a8, a5, 0x138
    mov.n   a10, a3
    callx8  a8
    l32i.n  a11, a2, 16
    beqz.n  a11, .Lb_527a36
    mov.n   a10, a3
    l32i    a8, a5, 0x134
    movi.n  a12, 0
    callx8  a8
.Lb_527a36:
    retw.n
    .size ro_periodic_search_cb, . - ro_periodic_search_cb

# ---- ro_periodic_search_timeout  (code 0x927a38, data view 0x527a38, 64 bytes)  found by: call, pointer in data
#      module RO; name confidence high; dbglog; callback of timer 0x510918
    .section .text.o527a38, "ax", @progbits
    .balign 4
    .global ro_periodic_search_timeout
    .type ro_periodic_search_timeout, @function
ro_periodic_search_timeout:
    entry   a1, 32
    L32R    a12, lit_503eb8
    l32i    a12, a12, 124
    beqz.n  a12, .Lb_527a76
    L32R    a10, lit_503f68
    l32i.n  a2, a12, 20
    l32i.n  a9, a12, 12
    movi.n  a8, 12
    movi.n  a3, 15
    movnez  a3, a8, a9
    or      a2, a2, a3
    L32R    a8, lit_5031e8
    l32i.n  a3, a12, 4
    l32i    a8, a8, 0x1ac
    mov.n   a11, a2
    callx8  a8
    mov.n   a10, a2
    mov.n   a11, a3
    L32R    a12, lit_503f6c
    movi.n  a13, 0
    call8   dc_start_search
    mov.n   a11, a10
    beqz.n  a10, .Lb_527a76
    movi.n  a10, 0
    call8   ro_periodic_search_cb
.Lb_527a76:
    retw.n
    .size ro_periodic_search_timeout, . - ro_periodic_search_timeout

# ---- ro_set_search_interval  (code 0x927a78, data view 0x527a78, 107 bytes)  found by: call
#      module RO; name confidence high; (set, min_s, max_s) -> ms at ro+0x38/0x3a
    .section .text.o527a78, "ax", @progbits
    .balign 4
    .global ro_set_search_interval
    .type ro_set_search_interval, @function
ro_set_search_interval:
    entry   a1, 32
    bnez.n  a2, .Lb_527a8f
    call8   cm_get_state_flags
    movi.n  a11, 60
    extui   a8, a10, 0, 1
    movi.n  a12, 1
    movi.n  a13, 0
    moveqz  a13, a12, a8
    j       .Lb_527aa5
.Lb_527a8f:
    bnei    a2, 1, .Lb_527a9f
    call8   cm_get_state_flags
    extui   a13, a10, 0, 1
    movi.n  a11, 60
    movi.n  a12, 60
    j       .Lb_527aa5
.Lb_527a9f:
    movi.n  a13, 0
    movi.n  a12, 0
    movi.n  a11, 0
.Lb_527aa5:
    L32R    a8, lit_503eb8
    subx8   a2, a2, a2
    L32R    a9, lit_503560
    addx4   a2, a2, a8
    bne     a3, a9, .Lb_527ac6
    movi.n  a10, 0
    s16i    a10, a2, 56
    s16i    a10, a2, 58
    beqz.n  a13, .Lb_527adb
    movi.n  a11, 0
    call8   ro_set_periodic_search_mode
    j       .Lb_527adb
.Lb_527ac6:
    movnez  a11, a4, a4
    movi    a9, 0x3e8
    movnez  a12, a3, a3
    mul16s  a10, a12, a9
    mul16s  a13, a11, a9
    s16i    a13, a2, 58
    s16i    a10, a2, 56
.Lb_527adb:
    l16ui   a14, a2, 56
    s32i    a14, a2, 64
    retw.n
    .size ro_set_search_interval, . - ro_set_search_interval

# ---- ro_set_search_set  (code 0x927ae4, data view 0x527ae4, 35 bytes)  found by: call
#      module RO; name confidence high; (set, flags, control, short ratio, lock priority)
    .section .text.o527ae4, "ax", @progbits
    .balign 4
    .global ro_set_search_set
    .type ro_set_search_set, @function
ro_set_search_set:
    entry   a1, 32
    L32R    a8, lit_503eb8
    subx8   a7, a2, a2
    addx4   a2, a7, a8
    s32i    a4, a2, 72
    s32i    a3, a2, 68
    s32i.n  a5, a2, 48
    movi.n  a3, 0
    s32i.n  a3, a2, 60
    beqz.n  a6, .Lb_527b02
.Lb_527afe:
    s32i.n  a6, a2, 52
    retw.n
.Lb_527b02:
    mov.n   a6, a3
    j       .Lb_527afe
    .size ro_set_search_set, . - ro_set_search_set

# ---- ro_set_periodic_search_mode  (code 0x927b08, data view 0x527b08, 198 bytes)  found by: call
#      module RO; name confidence high; emits RO_SET_PERIODIC_SEARCH_MODE
    .section .text.o527b08, "ax", @progbits
    .balign 4
    .global ro_set_periodic_search_mode
    .type ro_set_periodic_search_mode, @function
ro_set_periodic_search_mode:
    entry   a1, 32
    L32R    a4, lit_503eb8
    movi.n  a5, 0
    movi.n  a8, 4
    and     a6, a3, a8
    bnone   a3, a8, .Lb_527b29
    subx8   a10, a2, a2
    addx4   a10, a10, a4
    l32i    a9, a10, 72
    movi.n  a11, -3
    and     a9, a9, a11
    s32i    a9, a10, 72
.Lb_527b29:
    L32R    a7, lit_5031e8
    movi.n  a12, 2
    bbci    a3, 0, .Lb_527b4c
    subx8   a9, a2, a2
    addx4   a9, a9, a4
    s32i.n  a5, a9, 60
    l16ui   a11, a9, 56
    s32i    a11, a9, 64
    bnez.n  a2, .Lb_527b4c
    l32i    a10, a9, 72
    movi.n  a11, 3
    or      a10, a10, a11
    s32i    a10, a9, 72
.Lb_527b4c:
    and     a11, a3, a12
    bnone   a3, a12, .Lb_527ba6
    l32i    a13, a4, 124
    bnez    a13, .Lb_527ba6
    L32R    a10, lit_503f70
    l32i    a8, a7, 0x1b0
    slli    a13, a3, 16
    slli    a12, a2, 24
    subx8   a5, a2, a2
    addx4   a5, a5, a4
    l32i    a11, a5, 72
    or      a12, a12, a13
    or      a11, a11, a12
    l32i    a12, a5, 64
    callx8  a8
    l32i    a8, a5, 72
    addi    a11, a5, 48
    bbsi    a8, 3, .Lb_527b89
    bnez.n  a6, .Lb_527b89
    l16ui   a9, a5, 56
    beqz.n  a9, .Lb_527bb9
.Lb_527b89:
    s32i    a11, a4, 124
    l32i    a10, a5, 72
    bbci    a10, 0, .Lb_527bbb
    movi.n  a10, 0
    movi.n  a11, 0
    call8   ro_periodic_search_timeout
    l32i    a12, a5, 72
    movi.n  a13, -2
    and     a12, a12, a13
    s32i    a12, a5, 72
    retw.n
.Lb_527ba6:
    bnez.n  a11, .Lb_527bb9
    l32i    a14, a4, 124
    beqz.n  a14, .Lb_527bb9
    l32i    a8, a7, 0x138
    L32R    a10, lit_503f64
    callx8  a8
    s32i    a5, a4, 124
.Lb_527bb9:
    retw.n
.Lb_527bbb:
    l32i    a11, a5, 64
    beqz    a11, .Lb_527bb9
    L32R    a10, lit_503f64
    l32i    a8, a7, 0x134
    movi.n  a12, 0
    callx8  a8
    retw.n
    .size ro_set_periodic_search_mode, . - ro_set_periodic_search_mode

# ---- ro_next_search_interval  (code 0x927bd0, data view 0x527bd0, 61 bytes)  found by: call
#      module RO; name confidence high; doubling between min and max
    .section .text.o527bd0, "ax", @progbits
    .balign 4
    .global ro_next_search_interval
    .type ro_next_search_interval, @function
ro_next_search_interval:
    entry   a1, 32
    l32i.n  a4, a2, 24
    l32i.n  a7, a2, 16
    bbci    a4, 2, .Lb_527bf3
    mov.n   a5, a7
    beqz.n  a7, .Lb_527c05
    l16ui   a6, a2, 10
    bgeu    a7, a6, .Lb_527c01
    slli    a5, a7, 1
    s32i.n  a5, a2, 16
    bgeu    a6, a5, .Lb_527c01
    s32i.n  a6, a2, 16
    mov.n   a5, a6
    j       .Lb_527c01
.Lb_527bf3:
    bbci    a4, 3, .Lb_527bff
    movi.n  a5, 0
    movi.n  a3, 0
    s32i.n  a3, a2, 16
    j       .Lb_527c01
.Lb_527bff:
    l32i.n  a5, a2, 16
.Lb_527c01:
    mov.n   a2, a5
    retw.n
.Lb_527c05:
    l16ui   a5, a2, 8
    s32i.n  a5, a2, 16
    j       .Lb_527c01
    .size ro_next_search_interval, . - ro_next_search_interval

# ---- ro_update_probe_count  (code 0x927c10, data view 0x527c10, 30 bytes)  found by: call
#      module RO; name confidence medium; bss+0x11; source 1 at zero
    .section .text.o527c10, "ax", @progbits
    .balign 4
    .global ro_update_probe_count
    .type ro_update_probe_count, @function
ro_update_probe_count:
    entry   a1, 32
    beqz.n  a4, .Lb_527c1d
    l8ui    a9, a2, 17
    bnei    a4, 1, .Lb_527c23
    add.n   a3, a3, a9
.Lb_527c1d:
    extui   a9, a3, 0, 8
    s8i     a9, a2, 17
.Lb_527c23:
    bnez.n  a9, .Lb_527c2c
    mov.n   a10, a2
    movi.n  a11, 1
    call8   cm_handoff_source
.Lb_527c2c:
    retw.n
    .size ro_update_probe_count, . - ro_update_probe_count

# ---- ro_update_rssi  (code 0x927c30, data view 0x527c30, 134 bytes)  found by: call
#      module RO; name confidence high; bss+0xc average, +0xd trend; sources 4 and 8
    .section .text.o527c30, "ax", @progbits
    .balign 4
    .global ro_update_rssi
    .type ro_update_rssi, @function
ro_update_rssi:
    entry   a1, 32
    s8i     a3, a2, 14
    call8   cm_get_cur_bss
    bne     a10, a2, .Lb_527c4e
    beqz.n  a3, .Lb_527c4e
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i.n  a8, a8, 36
    callx8  a8
    l8ui    a9, a2, 12
    j       .Lb_527c70
.Lb_527c4e:
    l8ui    a9, a2, 12
    bnez.n  a4, .Lb_527c58
    mov.n   a10, a3
    j       .Lb_527c70
.Lb_527c58:
    addx2   a12, a3, a3
    addx2   a13, a9, a9
    addx4   a13, a13, a9
    add.n   a12, a12, a13
    addi.n  a11, a12, 15
    movgez  a11, a12, a12
    srai    a11, a11, 4
    movnez  a3, a11, a9
    mov.n   a10, a3
.Lb_527c70:
    extui   a13, a10, 0, 8
    beqz.n  a9, .Lb_527c9b
    l8ui    a8, a2, 13
    sub     a14, a10, a9
    addx2   a12, a14, a14
    slli    a12, a12, 1
    slli    a8, a8, 24
    srai    a8, a8, 24
    addx4   a11, a8, a8
    addx2   a11, a11, a12
    addi.n  a15, a11, 15
    movgez  a15, a11, a11
    srai    a15, a15, 4
    movnez  a14, a15, a8
    s8i     a14, a2, 13
.Lb_527c9b:
    s8i     a10, a2, 12
    bnez.n  a13, .Lb_527ca7
    mov.n   a10, a2
    movi.n  a11, 4
    call8   cm_handoff_source
.Lb_527ca7:
    l8ui    a14, a2, 13
    bbci    a14, 7, .Lb_527cb4
    mov.n   a10, a2
    movi.n  a11, 8
    call8   cm_handoff_source
.Lb_527cb4:
    retw.n
    .size ro_update_rssi, . - ro_update_rssi

# ---- ro_update_connection_state_metric  (code 0x927cb8, data view 0x527cb8, 154 bytes)  found by: call
#      module RO; name confidence high; emits RO_UPDATE_CONNECTION_STATE_METRIC; bss+0xf
    .section .text.o527cb8, "ax", @progbits
    .balign 4
    .global ro_update_connection_state_metric
    .type ro_update_connection_state_metric, @function
ro_update_connection_state_metric:
    entry   a1, 32
    bnei    a4, 1, .Lb_527cd5
    l8ui    a9, a2, 15
    slli    a9, a9, 24
    srai    a9, a9, 24
    add.n   a9, a9, a3
.Lb_527cc9:
    slli    a12, a9, 24
    srai    a12, a12, 24
    s8i     a12, a2, 15
    j       .Lb_527ce5
.Lb_527cd5:
    bnez.n  a4, .Lb_527cdc
    mov.n   a9, a3
    j       .Lb_527cc9
.Lb_527cdc:
    l8ui    a12, a2, 15
    slli    a12, a12, 24
    srai    a12, a12, 24
.Lb_527ce5:
    bgez    a12, .Lb_527ced
    movi.n  a13, 0
    s8i     a13, a2, 15
.Lb_527ced:
    call8   cm_get_cur_bss
    sub     a14, a10, a2
    movi.n  a13, 15
    l8ui    a12, a2, 15
    movi.n  a11, 10
    slli    a12, a12, 24
    srai    a12, a12, 24
    moveqz  a11, a13, a14
    bge     a11, a12, .Lb_527d0f
    slli    a12, a11, 24
    srai    a12, a12, 24
    s8i     a12, a2, 15
.Lb_527d0f:
    bnez.n  a12, .Lb_527d2f
    call8   cm_get_cur_bss
    bne     a10, a2, .Lb_527d21
    mov.n   a10, a2
    movi.n  a11, 2
    call8   cm_handoff_source
    j       .Lb_527d26
.Lb_527d21:
    mov.n   a10, a2
    call8   ro_remove_bss
.Lb_527d26:
    l8ui    a12, a2, 15
    slli    a12, a12, 24
    srai    a12, a12, 24
.Lb_527d2f:
    mov.n   a9, a0
    call0   .Lgetpc_527d34
    .balign 4, 0                 # CALL0 target alignment (0 zero bytes here)
.Lgetpc_527d34:
    mov.n   a10, a0
    mov.n   a0, a9
    extui   a10, a10, 30, 2
    slli    a11, a0, 2
    ssai    2
    src     a11, a10, a11
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x1b0
    L32R    a10, lit_503f74
    callx8  a8
    retw.n
    .size ro_update_connection_state_metric, . - ro_update_connection_state_metric

# ---- ro_bss_score  (code 0x927d54, data view 0x527d54, 93 bytes)  found by: call
#      module RO; name confidence high; metric x RSSI (+2, x2, + bias) under ro[0x28] bits
    .section .text.o527d54, "ax", @progbits
    .balign 4
    .global ro_bss_score
    .type ro_bss_score, @function
ro_bss_score:
    entry   a1, 32
    L32R    a5, lit_503eb8
    mov.n   a6, a2
    l32i.n  a5, a5, 40
    movi.n  a7, 2
    bbci    a5, 0, .Lb_527d78
    l8ui    a2, a2, 15
    slli    a2, a2, 24
    srai    a2, a2, 24
    bnone   a5, a7, .Lb_527d83
    l8ui    a3, a6, 12
    mull    a2, a2, a3
    j       .Lb_527d83
.Lb_527d78:
    bnone   a5, a7, .Lb_527d81
    l8ui    a2, a2, 12
    j       .Lb_527d83
.Lb_527d81:
    movi.n  a2, 0
.Lb_527d83:
    bbci    a5, 2, .Lb_527d96
    beqz.n  a2, .Lb_527d96
    l8ui    a8, a6, 13
    addi.n  a4, a2, 2
    slli    a8, a8, 24
    srai    a8, a8, 24
    movnez  a2, a4, a8
.Lb_527d96:
    bbci    a5, 3, .Lb_527da1
    l32i.n  a10, a6, 20
    slli    a9, a2, 1
    movnez  a2, a9, a10
.Lb_527da1:
    bbci    a5, 4, .Lb_527daf
    l8ui    a11, a6, 16
    slli    a11, a11, 24
    srai    a11, a11, 24
    add.n   a2, a11, a2
.Lb_527daf:
    retw.n
    .size ro_bss_score, . - ro_bss_score

# ---- ro_select_best  (code 0x927db4, data view 0x527db4, 100 bytes)  found by: call
#      module RO; name confidence high; highest ro_bss_score in the roam table
    .section .text.o527db4, "ax", @progbits
    .balign 4
    .global ro_select_best
    .type ro_select_best, @function
ro_select_best:
    entry   a1, 48
    L32R    a6, lit_503eb8
    L32R    a3, lit_503f78
    addmi   a7, a6, 0x200
    l32i    a8, a7, 0x3a0
    l32i.n  a6, a6, 0
    beqz    a8, .Lb_527e0e
    movi.n  a5, 0
    movi    a2, 0x234
    movi.n  a10, 0
    movi.n  a11, 0
    s32i.n  a11, a1, 0
    s32i.n  a10, a1, 4
    add.n   a2, a6, a2
.Lb_527dd7:
    l32i    a12, a6, 0x230
    l32i    a4, a3, 0x1fc
    beqz.n  a12, .Lb_527df3
    mov.n   a10, a2
    movi.n  a12, 6
    L32R    a8, lit_5031e8
    movi    a11, 148
    l32i    a8, a8, 200
    add.n   a11, a4, a11
    callx8  a8
    bnez.n  a10, .Lb_527e01
.Lb_527df3:
    mov.n   a10, a4
    call8   ro_bss_score
    l32i.n  a12, a1, 4
    bge     a12, a10, .Lb_527e01
    s32i.n  a4, a1, 0
    s32i.n  a10, a1, 4
.Lb_527e01:
    addi.n  a3, a3, 4
    l32i    a15, a7, 0x3a0
    addi.n  a5, a5, 1
    bltu    a5, a15, .Lb_527dd7
    j       .Lb_527e12
.Lb_527e0e:
    movi.n  a8, 0
    s32i.n  a8, a1, 0
.Lb_527e12:
    l32i.n  a9, a1, 0
    mov.n   a2, a9
    retw.n
    .size ro_select_best, . - ro_select_best

# ---- ro_find_bss  (code 0x927e34, data view 0x527e34, 74 bytes)  found by: call
#      module RO; name confidence high; roam table lookup by BSSID
    .section .text.o527e34, "ax", @progbits
    .balign 4
    .global ro_find_bss
    .type ro_find_bss, @function
ro_find_bss:
    entry   a1, 32
    L32R    a6, lit_503f40
    mov.n   a5, a2
    l32i    a8, a6, 0x3a0
    movi.n  a4, 0
    beqz.n  a8, .Lb_527e7a
    L32R    a3, lit_503f78
    L32R    a7, lit_5031e8
.Lb_527e49:
    l32i    a2, a3, 0x1fc
    bnez.n  a2, .Lb_527e5f
    memw
    L32R    a11, lit_503390
    L32R    a11, lit_503394
    L32R    a11, lit_503f7c
    l32i.n  a11, a11, 0
    memw
.Lb_527e5f:
    mov.n   a11, a5
    movi.n  a12, 6
    movi    a10, 148
    l32i    a8, a7, 200
    add.n   a10, a2, a10
    callx8  a8
    beqz.n  a10, .Lb_527e7c
    addi.n  a3, a3, 4
    l32i    a11, a6, 0x3a0
    addi.n  a4, a4, 1
    bltu    a4, a11, .Lb_527e49
.Lb_527e7a:
    movi.n  a2, 0
.Lb_527e7c:
    retw.n
    .size ro_find_bss, . - ro_find_bss

# ---- ro_alloc_bss  (code 0x927e80, data view 0x527e80, 156 bytes)  found by: call
#      module RO; name confidence medium; takes a free record or evicts the lowest score
    .section .text.o527e80, "ax", @progbits
    .balign 4
    .global ro_alloc_bss
    .type ro_alloc_bss, @function
ro_alloc_bss:
    entry   a1, 48
    movi    a7, 128
    L32R    a3, lit_503f14
    L32R    a4, lit_503eb8
    mov.n   a6, a2
    movi.n  a9, -1
    s32i.n  a9, a1, 4
    movi.n  a2, 0
    l32i.n  a5, a4, 0
    s32i.n  a5, a1, 0
    addmi   a5, a3, 0x500
.Lb_527e9b:
    add.n   a9, a4, a7
    l8ui    a11, a9, 148
    l8ui    a12, a9, 149
    bnez    a11, .Lb_527ef8
    bnez    a12, .Lb_527ef8
    l8ui    a13, a9, 150
    l8ui    a14, a9, 151
    bnez    a13, .Lb_527ef8
    bnez    a14, .Lb_527ef8
    l8ui    a15, a9, 152
    l8ui    a8, a9, 153
    bnez.n  a15, .Lb_527ef8
    bnez.n  a8, .Lb_527ef8
    mov.n   a2, a3
.Lb_527ec1:
    mov.n   a10, a2
    call8   ro_remove_bss
    movi.n  a3, 1
    beqz.n  a6, .Lb_527ef3
    l8ui    a9, a6, 0
    l8ui    a10, a6, 1
    bnez.n  a9, .Lb_527ee8
    bnez.n  a10, .Lb_527ee8
    l8ui    a11, a6, 2
    l8ui    a12, a6, 3
    bnez.n  a11, .Lb_527ee8
    bnez.n  a12, .Lb_527ee8
    l8ui    a13, a6, 4
    bnez.n  a13, .Lb_527ee8
    l8ui    a14, a6, 5
    beqz.n  a14, .Lb_527ef3
.Lb_527ee8:
    l32i.n  a10, a1, 0
    mov.n   a11, a6
    call8   wlan_pmkid_lookup
    beqz.n  a10, .Lb_527ef3
    s32i.n  a3, a2, 20
.Lb_527ef3:
    s8i     a3, a2, 24
    retw.n
.Lb_527ef8:
    call8   cm_get_cur_bss
    beq     a10, a3, .Lb_527f0c
    mov.n   a10, a3
    call8   ro_bss_score
    l32i.n  a9, a1, 4
    bgeu    a10, a9, .Lb_527f0c
    mov.n   a2, a3
    s32i.n  a10, a1, 4
.Lb_527f0c:
    movi    a13, 160
    add.n   a4, a4, a13
    add.n   a3, a3, a13
    sub     a12, a3, a5
    bnez    a12, .Lb_527e9b
    j       .Lb_527ec1
    .size ro_alloc_bss, . - ro_alloc_bss

# ---- ro_add_bss_to_roam_table  (code 0x927f1c, data view 0x527f1c, 138 bytes)  found by: call
#      module RO; name confidence high; emits RO_ADD_BSS_TO_ROAM_TABLE
    .section .text.o527f1c, "ax", @progbits
    .balign 4
    .global ro_add_bss_to_roam_table
    .type ro_add_bss_to_roam_table, @function
ro_add_bss_to_roam_table:
    entry   a1, 32
    L32R    a10, lit_503f80
    l8ui    a11, a2, 150
    L32R    a8, lit_5031e8
    l8ui    a13, a2, 153
    l8ui    a12, a2, 152
    slli    a13, a13, 24
    slli    a12, a12, 16
    or      a12, a12, a13
    l8ui    a13, a2, 151
    l32i    a8, a8, 0x1ac
    slli    a13, a13, 8
    or      a11, a11, a13
    or      a11, a11, a12
    callx8  a8
    L32R    a3, lit_503f84
    L32R    a9, lit_503f40
    addi    a15, a3, 36
    l32i    a14, a3, 0x220
    l32i    a9, a9, 0x3a0
    mov.n   a13, a14
    beqz.n  a9, .Lb_527f71
    movi.n  a11, 0
    mov.n   a10, a3
    l32i.n  a12, a2, 8
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopnez a9, .Lb_527f8e
    .end transform
    l32i    a8, a10, 0x200
    l32i.n  a8, a8, 8
    addi.n  a10, a10, 4
    bne     a8, a12, .Lb_527f8c
    mov.n   a13, a11
.Lb_527f71:
    bgeu    a13, a14, .Lb_527f91
    slli    a9, a13, 2
    addx4   a10, a14, a3
    sub     a11, a14, a13
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopnez a11, .Lb_527f89
    .end transform
    l32i    a12, a10, 0x1fc
    addi    a10, a10, -4
    s32i    a12, a10, 0x204
.Lb_527f89:
    j       .Lb_527f94
.Lb_527f8c:
    addi.n  a11, a11, 1
.Lb_527f8e:
    j       .Lb_527f71
.Lb_527f91:
    slli    a9, a13, 2
.Lb_527f94:
    L32R    a14, lit_503f78
    add.n   a14, a9, a14
    s32i    a2, a14, 0x1fc
    l32i    a13, a15, 0x1fc
    addi.n  a13, a13, 1
    s32i    a13, a15, 0x1fc
    retw.n
    .size ro_add_bss_to_roam_table, . - ro_add_bss_to_roam_table

# ---- ro_is_bss_excluded  (code 0x92819c, data view 0x52819c, 53 bytes)  found by: call
#      module RO; name confidence medium; checks the four addresses at ro+0x5a5
    .section .text.o52819c, "ax", @progbits
    .balign 4
    .global ro_is_bss_excluded
    .type ro_is_bss_excluded, @function
ro_is_bss_excluded:
    entry   a1, 32
    movi.n  a3, 0
    L32R    a6, lit_503eb8
    L32R    a5, lit_5031e8
    movi    a4, 0x5a5
.Lb_5281aa:
    mov.n   a11, a2
    movi.n  a12, 6
    l32i    a8, a5, 200
    addx2   a10, a3, a3
    addx2   a10, a10, a6
    add.n   a10, a10, a4
    callx8  a8
    bnez.n  a10, .Lb_5281c2
    movi.n  a2, 1
    retw.n
.Lb_5281c2:
    addi.n  a3, a3, 1
    slli    a3, a3, 24
    srai    a3, a3, 24
    bnei    a3, 4, .Lb_5281aa
    movi.n  a2, 0
    retw.n
    .size ro_is_bss_excluded, . - ro_is_bss_excluded
