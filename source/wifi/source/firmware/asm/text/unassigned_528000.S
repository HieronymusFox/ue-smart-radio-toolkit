# unassigned_528000.S - functions with no module yet, stock addresses 0x528000..+0x4000; one section per function (.text.o<stock address>), placed by athwlan.ld

# ---- ro_clear_roam_table  (code 0x928050, data view 0x528050, 56 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o528050, "ax", @progbits
    .balign 4
    .global ro_clear_roam_table
    .type ro_clear_roam_table, @function
ro_clear_roam_table:
    entry   a1, 32
    L32R    a4, lit_503f40
    movi.n  a5, 0
    l32i    a8, a4, 0x3a0
    mov.n   a3, a5
    beqz.n  a8, .Lb_528080
    L32R    a2, lit_503f78
    L32R    a6, lit_5031e8
.Lb_528065:
    l32i    a10, a2, 0x1fc
    movi.n  a11, 0
    l32i    a8, a6, 188
    movi    a12, 160
    callx8  a8
    addi.n  a3, a3, 1
    s32i    a5, a2, 0x1fc
    l32i    a9, a4, 0x3a0
    addi.n  a2, a2, 4
    bltu    a3, a9, .Lb_528065
.Lb_528080:
    L32R    a10, lit_503f8c
    s32i    a5, a10, 0x1fc
    retw.n
    .size ro_clear_roam_table, . - ro_clear_roam_table

# ---- ro_get_roam_table  (code 0x928088, data view 0x528088, 41 bytes)  found by: call
#      module -; name confidence low; callers=5
    .section .text.o528088, "ax", @progbits
    .balign 4
    .global ro_get_roam_table
    .type ro_get_roam_table, @function
ro_get_roam_table:
    entry   a1, 32
    L32R    a7, lit_503f40
    L32R    a6, lit_503f78
    l32i    a3, a7, 0x3a0
    movi.n  a5, 0
    beqz.n  a3, .Lb_5280a9
.Lb_528098:
    l32i    a4, a7, 0x3a0
    addi.n  a5, a5, 1
    l32i    a8, a6, 0x1fc
    s32i.n  a8, a2, 0
    addi.n  a6, a6, 4
    addi.n  a2, a2, 4
    bltu    a5, a4, .Lb_528098
.Lb_5280a9:
    L32R    a2, lit_503f8c
    l32i    a2, a2, 0x1fc
    retw.n
    .size ro_get_roam_table, . - ro_get_roam_table

# ---- ro_add_bad_ap  (code 0x9280b4, data view 0x5280b4, 149 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o5280b4, "ax", @progbits
    .balign 4
    .global ro_add_bad_ap
    .type ro_add_bad_ap, @function
ro_add_bad_ap:
    entry   a1, 48
    blti    a2, 2, .Lb_5280be
    movi.n  a2, 5
    retw.n
.Lb_5280be:
    L32R    a4, lit_503eb8
    L32R    a5, lit_5031e8
    movi    a6, 0x5a5
    bnei    a2, -1, .Lb_5280fe
    mov.n   a10, a1
    movi.n  a11, 0
    l32i    a8, a5, 188
    movi.n  a12, 6
    callx8  a8
    movi.n  a2, 2
.Lb_5280d8:
    mov.n   a11, a1
    movi.n  a12, 6
    l32i    a8, a5, 200
    addx2   a10, a2, a2
    addx2   a10, a10, a4
    add.n   a10, a10, a6
    callx8  a8
    beqz.n  a10, .Lb_5280f7
    addi.n  a2, a2, 1
    slli    a2, a2, 24
    srai    a2, a2, 24
    bnei    a2, 4, .Lb_5280d8
.Lb_5280f7:
    blti    a2, 4, .Lb_52812b
    movi.n  a2, -1
    retw.n
.Lb_5280fe:
    mov.n   a11, a3
    movi.n  a12, 6
    l32i    a8, a5, 192
    addx2   a10, a2, a2
    addx2   a10, a10, a4
    add.n   a10, a10, a6
    callx8  a8
    mov.n   a10, a3
    call8   ro_find_bss
    mov.n   a2, a10
    beqz.n  a10, .Lb_52813d
    call8   cm_get_cur_bss
    bne     a2, a10, .Lb_528141
    l32i.n  a10, a4, 0
    movi.n  a11, 3
    movi.n  a12, 1
    call8   wlan_disconnect
    j       .Lb_52813d
.Lb_52812b:
    mov.n   a11, a3
    movi.n  a12, 6
    l32i    a8, a5, 192
    addx2   a10, a2, a2
    addx2   a10, a10, a4
    add.n   a10, a10, a6
    callx8  a8
.Lb_52813d:
    movi.n  a2, 0
    retw.n
.Lb_528141:
    mov.n   a10, a2
    call8   ro_remove_bss
    j       .Lb_52813d
    .size ro_add_bad_ap, . - ro_add_bad_ap

# ---- ro_delete_bad_ap  (code 0x92814c, data view 0x52814c, 77 bytes)  found by: call
#      module -; name confidence low; callers=5
    .section .text.o52814c, "ax", @progbits
    .balign 4
    .global ro_delete_bad_ap
    .type ro_delete_bad_ap, @function
ro_delete_bad_ap:
    entry   a1, 32
    slli    a3, a2, 24
    srai    a3, a3, 24
    bgei    a3, 2, .Lb_528197
    L32R    a2, lit_503eb8
    L32R    a4, lit_5031e8
    movi    a5, 0x5a5
    bnei    a3, -1, .Lb_528185
    movi.n  a3, 2
.Lb_528166:
    movi.n  a11, 0
    movi.n  a12, 6
    l32i    a8, a4, 188
    addx2   a10, a3, a3
    addx2   a10, a10, a2
    add.n   a10, a10, a5
    callx8  a8
    addi.n  a3, a3, 1
    slli    a3, a3, 24
    srai    a3, a3, 24
    bnei    a3, 4, .Lb_528166
    retw.n
.Lb_528185:
    movi.n  a11, 0
    movi.n  a12, 6
    l32i    a8, a4, 188
    addx2   a10, a3, a3
    addx2   a10, a10, a2
    add.n   a10, a10, a5
    callx8  a8
.Lb_528197:
    retw.n
    .size ro_delete_bad_ap, . - ro_delete_bad_ap

# ---- ro_send_aplist_event  (code 0x9281d4, data view 0x5281d4, 20 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5281d4, "ax", @progbits
    .balign 4
    .global ro_send_aplist_event
    .type ro_send_aplist_event, @function
ro_send_aplist_event:
    entry   a1, 32
    mov.n   a12, a4
    L32R    a8, lit_5031e8
    mov.n   a11, a3
    l32i    a8, a8, 0x2b4
    mov.n   a10, a2
    callx8  a8
    retw.n
    .size ro_send_aplist_event, . - ro_send_aplist_event

# ---- ro_param_ptr  (code 0x9281e8, data view 0x5281e8, 40 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o5281e8, "ax", @progbits
    .balign 4
    .global ro_param_ptr
    .type ro_param_ptr, @function
ro_param_ptr:
    entry   a1, 32
    movi.n  a5, 4
    beqz.n  a2, .Lb_528204
    beqi    a2, 1, .Lb_52820a
    beqi    a2, 2, .Lb_5281fb
    movi.n  a2, 0
    s32i.n  a2, a3, 0
    retw.n
.Lb_5281fb:
    movi.n  a5, 2
    L32R    a2, lit_503f90
.Lb_528200:
    s32i.n  a5, a3, 0
    retw.n
.Lb_528204:
    L32R    a2, lit_503f94
    j       .Lb_528200
.Lb_52820a:
    L32R    a2, lit_503f98
    j       .Lb_528200
    .size ro_param_ptr, . - ro_param_ptr

# ---- ro_set_param  (code 0x928210, data view 0x528210, 25 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o528210, "ax", @progbits
    .balign 4
    .global ro_set_param
    .type ro_set_param, @function
ro_set_param:
    entry   a1, 48
    mov.n   a10, a2
    mov.n   a11, a1
    call8   ro_param_ptr
    L32R    a8, lit_5031e8
    mov.n   a11, a3
    l32i    a8, a8, 192
    l32i.n  a12, a1, 0
    callx8  a8
    retw.n
    .size ro_set_param, . - ro_set_param

# ---- ro_get_param  (code 0x92822c, data view 0x52822c, 29 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52822c, "ax", @progbits
    .balign 4
    .global ro_get_param
    .type ro_get_param, @function
ro_get_param:
    entry   a1, 48
    mov.n   a10, a2
    mov.n   a11, a1
    call8   ro_param_ptr
    l32i.n  a12, a1, 0
    L32R    a8, lit_5031e8
    mov.n   a11, a10
    l32i    a8, a8, 192
    mov.n   a10, a3
    callx8  a8
    l32i.n  a2, a1, 0
    retw.n
    .size ro_get_param, . - ro_get_param

# ---- cm_ctx_alloc  (code 0x92824c, data view 0x52824c, 39 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52824c, "ax", @progbits
    .balign 4
    .global cm_ctx_alloc
    .type cm_ctx_alloc, @function
cm_ctx_alloc:
    entry   a1, 32
    movi.n  a11, 0
    movi    a12, 0x170
    L32R    a4, lit_5031e8
    L32R    a3, lit_503f9c
    l32i    a8, a4, 188
    mov.n   a10, a3
    callx8  a8
    mov.n   a10, a2
    L32R    a11, lit_503fa0
    l32i    a8, a4, 192
    movi.n  a12, 0
    callx8  a8
    mov.n   a2, a3
    retw.n
    .size cm_ctx_alloc, . - cm_ctx_alloc

# ---- cm_start_ibss_cb  (code 0x9284b0, data view 0x5284b0, 113 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o5284b0, "ax", @progbits
    .balign 4
    .global cm_start_ibss_cb
    .type cm_start_ibss_cb, @function
cm_start_ibss_cb:
    entry   a1, 32
    L32R    a6, lit_503f9c
    movi.n  a10, 0
    l32i.n  a5, a6, 0
    call8   ro_alloc_bss
    mov.n   a4, a10
    L32R    a15, lit_5031e8
    bnez.n  a10, .Lb_5284d6
    L32R    a11, lit_5032b0
    L32R    a10, lit_503654
    L32R    a9, lit_503fe8
    memw
    l32i    a9, a9, 84
    memw
.Lb_5284d6:
    beqz.n  a3, .Lb_5284ed
    movi.n  a11, 0
    movi.n  a12, 0
    movi.n  a13, 0
    movi.n  a14, 0
    movi.n  a10, 1
    l32i    a8, a15, 0x2a4
    s32i    a10, a6, 0x16c
    callx8  a8
    retw.n
.Lb_5284ed:
    s32i.n  a2, a4, 8
    mov.n   a10, a4
    movi.n  a12, 6
    movi    a11, 0x1d4
    l32i    a8, a15, 192
    add.n   a11, a5, a11
    callx8  a8
    mov.n   a10, a4
    call8   ro_add_bss_to_roam_table
    mov.n   a11, a4
    mov.n   a10, a5
    movi    a12, 0x1f0
    add.n   a12, a5, a12
    call8   wlan_ibss_create
    mov.n   a10, a5
    call8   pm_adhoc_ps_enabled
    beqz.n  a10, .Lb_52851f
    movi.n  a10, 1
    movi.n  a11, 20
    movi.n  a12, 0
    call8   dc_set_beacon_update
.Lb_52851f:
    retw.n
    .size cm_start_ibss_cb, . - cm_start_ibss_cb

# ---- cm_connected_beacons_cb  (code 0x928858, data view 0x528858, 39 bytes)  found by: pointer in data
#      module -; name confidence low; callers=3
    .section .text.o528858, "ax", @progbits
    .balign 4
    .global cm_connected_beacons_cb
    .type cm_connected_beacons_cb, @function
cm_connected_beacons_cb:
    entry   a1, 32
    bnez.n  a3, .Lb_52887d
    call8   ro_sq_auto_thresholds
    movi.n  a10, 0
    movi.n  a11, 0
    call8   ro_set_periodic_search_mode
    L32R    a8, lit_503f9c
    l32i    a8, a8, 0x120
    bbsi    a8, 0, .Lb_52887d
    L32R    a10, lit_50372c
    movi.n  a11, 0
    L32R    a12, lit_504010
    movi.n  a13, 0
    call8   dc_start_search
.Lb_52887d:
    retw.n
    .size cm_connected_beacons_cb, . - cm_connected_beacons_cb

# ---- cm_stay_beacons_cb  (code 0x928880, data view 0x528880, 18 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o528880, "ax", @progbits
    .balign 4
    .global cm_stay_beacons_cb
    .type cm_stay_beacons_cb, @function
cm_stay_beacons_cb:
    entry   a1, 32
    bnez.n  a3, .Lb_528888
    call8   ro_sq_auto_thresholds
.Lb_528888:
    movi    a10, 0x140
    movi.n  a11, 1
    call8   cm_set_handoff_triggers
    retw.n
    .size cm_stay_beacons_cb, . - cm_stay_beacons_cb

# ---- cm_save_assoc_req_info  (code 0x928894, data view 0x528894, 57 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o528894, "ax", @progbits
    .balign 4
    .global cm_save_assoc_req_info
    .type cm_save_assoc_req_info, @function
cm_save_assoc_req_info:
    entry   a1, 32
    L32R    a10, lit_503fb8
    movi    a2, 255
    min     a2, a4, a2
    L32R    a4, lit_5031e8
    mov.n   a11, a3
    l32i    a8, a4, 192
    movi.n  a12, 4
    callx8  a8
    addi.n  a3, a3, 4
    bnei    a5, 32, .Lb_5288b7
    addi.n  a3, a3, 6
    addi    a2, a2, -6
.Lb_5288b7:
    mov.n   a11, a3
    L32R    a10, lit_504014
    l32i    a8, a4, 192
    addi    a12, a2, -4
    callx8  a8
    L32R    a9, lit_503f9c
    s8i     a2, a9, 6
    retw.n
    .size cm_save_assoc_req_info, . - cm_save_assoc_req_info

# ---- cm_reconnect_cmd  (code 0x9288d0, data view 0x5288d0, 52 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5288d0, "ax", @progbits
    .balign 4
    .global cm_reconnect_cmd
    .type cm_reconnect_cmd, @function
cm_reconnect_cmd:
    entry   a1, 48
    call8   co_cancel_op
    beqz.n  a3, .Lb_5288ea
    mov.n   a10, a3
    call8   dc_freq_to_chan_index
    s8i     a10, a1, 0
    mov.n   a11, a1
    movi.n  a10, 4
    call8   dc_set_param
    call8   dc_chan_list_build_default
.Lb_5288ea:
    movi.n  a10, 0
    movi.n  a11, 0
    call8   ro_set_periodic_search_mode
    movi.n  a10, 0
    movi.n  a11, 1
    call8   ro_set_periodic_search_mode
    movi.n  a10, 1
    movi.n  a11, 1
    call8   ro_set_periodic_search_mode
    call8   cm_reconnect
    retw.n
    .size cm_reconnect_cmd, . - cm_reconnect_cmd

# ---- cm_disconnect_timeout  (code 0x928c98, data view 0x528c98, 86 bytes)  found by: pointer in data
    .section .text.o528c98, "ax", @progbits
    .balign 4
    .global cm_disconnect_timeout
    .type cm_disconnect_timeout, @function
cm_disconnect_timeout:
    entry   a1, 32
    movi.n  a5, 1
    L32R    a2, lit_503fd0
    L32R    a10, lit_503f9c
    l8ui    a8, a2, 128
    l32i.n  a10, a10, 0
    bbci    a8, 0, .Lb_528cb4
    mov.n   a11, a5
    movi.n  a12, 1
    call8   wlan_disconnect
    retw.n
.Lb_528cb4:
    addi    a4, a2, 100
    l32i    a11, a2, 132
    movi    a3, 148
    add.n   a3, a11, a3
    moveqz  a3, a4, a11
    call8   ccx_prev_ap_forget
    mov.n   a10, a4
    s32i    a5, a2, 140
    L32R    a2, lit_5031e8
    movi.n  a11, 0
    l32i    a8, a2, 188
    movi.n  a12, 6
    callx8  a8
    mov.n   a11, a3
    movi.n  a10, 1
    movi.n  a12, 0
    movi.n  a13, 0
    l32i    a8, a2, 0x2a4
    movi.n  a14, 0
    callx8  a8
    movi.n  a10, 1
    call8   btcoex_wlan_state
    retw.n
    .size cm_disconnect_timeout, . - cm_disconnect_timeout

# ---- cm_handshake_complete  (code 0x928cf0, data view 0x528cf0, 88 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o528cf0, "ax", @progbits
    .balign 4
    .global cm_handshake_complete
    .type cm_handshake_complete, @function
cm_handshake_complete:
    entry   a1, 32
    L32R    a9, lit_503f9c
    movi    a13, 0x170
    l32i    a2, a9, 0x164
    l32i.n  a9, a9, 0
    bnez.n  a2, .Lb_528d0e
    L32R    a11, lit_503420
    L32R    a10, lit_504034
    memw
    l32i.n  a10, a10, 4
    memw
.Lb_528d0e:
    add.n   a9, a9, a13
    l8ui    a12, a9, 128
    beqz.n  a12, .Lb_528d46
    l32i    a14, a9, 164
    l32i    a15, a9, 172
    bbci    a14, 0, .Lb_528d46
    addi    a15, a15, -2
    bgeui   a15, 4, .Lb_528d46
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
.Lb_528d46:
    retw.n
    .size cm_handshake_complete, . - cm_handshake_complete

# ---- cm_get_stats  (code 0x928e70, data view 0x528e70, 8 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o528e70, "ax", @progbits
    .balign 4
    .global cm_get_stats
    .type cm_get_stats, @function
cm_get_stats:
    entry   a1, 32
    L32R    a2, lit_504040
    retw.n
    .size cm_get_stats, . - cm_get_stats

# ---- cm_clear_stats  (code 0x928e78, data view 0x528e78, 21 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o528e78, "ax", @progbits
    .balign 4
    .global cm_clear_stats
    .type cm_clear_stats, @function
cm_clear_stats:
    entry   a1, 32
    L32R    a10, lit_504040
    L32R    a8, lit_5031e8
    movi.n  a11, 0
    l32i    a8, a8, 188
    movi.n  a12, 20
    callx8  a8
    retw.n
    .size cm_clear_stats, . - cm_clear_stats

# ---- cm_set_param  (code 0x928f10, data view 0x528f10, 25 bytes)  found by: call
#      module -; name confidence low; callers=6
    .section .text.o528f10, "ax", @progbits
    .balign 4
    .global cm_set_param
    .type cm_set_param, @function
cm_set_param:
    entry   a1, 48
    mov.n   a10, a2
    mov.n   a11, a1
    call8   cm_param_ptr
    L32R    a8, lit_5031e8
    mov.n   a11, a3
    l32i    a8, a8, 192
    l32i.n  a12, a1, 0
    callx8  a8
    retw.n
    .size cm_set_param, . - cm_set_param

# ---- cm_get_param  (code 0x928f2c, data view 0x528f2c, 29 bytes)  found by: call
#      module -; name confidence low; callers=5
    .section .text.o528f2c, "ax", @progbits
    .balign 4
    .global cm_get_param
    .type cm_get_param, @function
cm_get_param:
    entry   a1, 48
    mov.n   a10, a2
    mov.n   a11, a1
    call8   cm_param_ptr
    l32i.n  a12, a1, 0
    L32R    a8, lit_5031e8
    mov.n   a11, a10
    l32i    a8, a8, 192
    mov.n   a10, a3
    callx8  a8
    l32i.n  a2, a1, 0
    retw.n
    .size cm_get_param, . - cm_get_param

# ---- cm_set_target_event_report  (code 0x928f4c, data view 0x528f4c, 11 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o528f4c, "ax", @progbits
    .balign 4
    .global cm_set_target_event_report
    .type cm_set_target_event_report, @function
cm_set_target_event_report:
    entry   a1, 32
    L32R    a3, lit_503f9c
    s32i    a2, a3, 0x168
    retw.n
    .size cm_set_target_event_report, . - cm_set_target_event_report

# ---- btcoex_sco_lftimer3_reload  (code 0x928f58, data view 0x528f58, 95 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o528f58, "ax", @progbits
    .balign 4
    .global btcoex_sco_lftimer3_reload
    .type btcoex_sco_lftimer3_reload, @function
btcoex_sco_lftimer3_reload:
    entry   a1, 32
    L32R    a4, lit_504058
    l32i.n  a4, a4, 0
    l32i.n  a2, a4, 60
    movi.n  a8, -2
    bbsi    a2, 0, .Lb_528f6e
    bbci    a2, 5, .Lb_528f6e
    movi.n  a2, 2
    retw.n
.Lb_528f6e:
    and     a8, a2, a8
    s32i.n  a8, a4, 60
    L32R    a2, lit_503288
    bbci    a8, 5, .Lb_528f99
    l32i    a12, a4, 72
    memw
    s32i    a12, a2, 0x278
    movi.n  a10, 7
    memw
    l32i    a11, a2, 0x278
    memw
    s32i    a10, a2, 0x280
    memw
    l32i    a9, a2, 0x280
    j       .Lb_528fb3
.Lb_528f99:
    memw
    movi.n  a14, 0
    s32i    a14, a2, 0x280
    memw
    l32i    a15, a2, 0x280
    memw
    s32i    a14, a2, 0x284
    memw
    l32i    a13, a2, 0x284
.Lb_528fb3:
    movi.n  a2, 1
    retw.n
    .size btcoex_sco_lftimer3_reload, . - btcoex_sco_lftimer3_reload

# ---- btcoex_sco_null_timer_cb  (code 0x92943c, data view 0x52943c, 92 bytes)  found by: pointer in data
    .section .text.o52943c, "ax", @progbits
    .balign 4
    .global btcoex_sco_null_timer_cb
    .type btcoex_sco_null_timer_cb, @function
btcoex_sco_null_timer_cb:
    entry   a1, 32
    L32R    a2, lit_504058
    l32i.n  a8, a2, 0
    l32i    a8, a8, 216
    movi.n  a3, 2
    bbci    a8, 1, .Lb_529496
    movi.n  a10, 1
    movi.n  a11, 1
    call8   btcoex_send_pspoll
    l32i.n  a13, a2, 0
    bnez.n  a10, .Lb_52948a
    L32R    a8, lit_50328c
    l32i    a10, a13, 200
    l32i.n  a8, a8, 0
    l32i    a12, a13, 204
    l32i    a8, a8, 184
    L32R    a11, lit_50405c
    callx8  a8
    memw
    L32R    a9, lit_5032a4
    movi.n  a11, 0
    s32i    a11, a9, 0x22c
    memw
    l32i    a10, a9, 0x22c
    memw
    s32i    a3, a9, 0x210
    memw
    l32i    a9, a9, 0x210
    retw.n
.Lb_52948a:
    l32i.n  a12, a13, 60
    movi.n  a14, -9
    and     a12, a12, a14
    s32i.n  a12, a13, 60
    call8   btcoex_sco_release
.Lb_529496:
    retw.n
    .size btcoex_sco_null_timer_cb, . - btcoex_sco_null_timer_cb

# ---- btcoex_gpio_event_cb  (code 0x929498, data view 0x529498, 46 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o529498, "ax", @progbits
    .balign 4
    .global btcoex_gpio_event_cb
    .type btcoex_gpio_event_cb, @function
btcoex_gpio_event_cb:
    entry   a1, 32
    bbsi    a2, 3, .Lb_5294b3
    L32R    a3, lit_5031e8
    l32i    a8, a3, 0x188
    callx8  a8
    mov.n   a11, a10
    l32i    a8, a3, 0x27c
    mov.n   a10, a2
    callx8  a8
    retw.n
.Lb_5294b3:
    L32R    a9, lit_503944
    L32R    a10, lit_5036c8
    L32R    a11, lit_503940
    memw
    l32i.n  a11, a11, 20
    memw
    retw.n
    .size btcoex_gpio_event_cb, . - btcoex_gpio_event_cb

# ---- btcoex_antenna_2g  (code 0x9294c8, data view 0x5294c8, 123 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o5294c8, "ax", @progbits
    .balign 4
    .global btcoex_antenna_2g
    .type btcoex_antenna_2g, @function
btcoex_antenna_2g:
    entry   a1, 32
    memw
    L32R    a2, lit_5032a4
    movi.n  a4, 2
    s32i    a4, a2, 0x210
    L32R    a14, lit_503438
    memw
    l32i    a15, a2, 0x210
    memw
    s32i    a14, a2, 0x22c
    memw
    l32i    a13, a2, 0x22c
    memw
    s32i    a4, a2, 0x208
    L32R    a11, lit_504060
    L32R    a9, lit_504058
    movi.n  a3, 0
    memw
    s32i    a3, a2, 0x234
    L32R    a8, lit_50328c
    movi.n  a10, 8
    L32R    a13, lit_503c00
    memw
    l32i    a12, a2, 0x234
    memw
    s32i    a10, a2, 0x208
    l32i.n  a8, a8, 0
    l32i.n  a9, a9, 0
    l32i    a8, a8, 184
    l32i    a12, a9, 204
    l32i    a10, a9, 200
    or      a12, a12, a13
    s32i    a12, a9, 204
    callx8  a8
    memw
    s32i    a3, a2, 0x22c
    memw
    l32i    a9, a2, 0x22c
    memw
    s32i    a4, a2, 0x210
    memw
    l32i    a8, a2, 0x210
    retw.n
    .size btcoex_antenna_2g, . - btcoex_antenna_2g

# ---- btcoex_antenna_5g  (code 0x929544, data view 0x529544, 78 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o529544, "ax", @progbits
    .balign 4
    .global btcoex_antenna_5g
    .type btcoex_antenna_5g, @function
btcoex_antenna_5g:
    entry   a1, 32
    L32R    a10, lit_504064
    memw
    L32R    a14, lit_5032a4
    movi.n  a11, 2
    s32i    a11, a14, 0x214
    L32R    a13, lit_504068
    movi.n  a12, 8
    L32R    a8, lit_503438
    memw
    l32i    a9, a14, 0x214
    memw
    s32i    a8, a14, 0x234
    movi.n  a11, 0
    L32R    a9, lit_504058
    L32R    a8, lit_50328c
    memw
    l32i    a15, a14, 0x234
    memw
    l32i.n  a8, a8, 0
    l32i.n  a9, a9, 0
    s32i    a12, a14, 0x208
    l32i    a12, a9, 204
    l32i    a8, a8, 184
    and     a12, a12, a13
    s32i    a12, a9, 204
    callx8  a8
    retw.n
    .size btcoex_antenna_5g, . - btcoex_antenna_5g

# ---- btcoex_channel_check  (code 0x9295f4, data view 0x5295f4, 66 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o5295f4, "ax", @progbits
    .balign 4
    .global btcoex_channel_check
    .type btcoex_channel_check, @function
btcoex_channel_check:
    entry   a1, 32
    L32R    a10, lit_504058
    L32R    a11, lit_50406c
    l32i.n  a10, a10, 0
    movi.n  a12, 84
    l32i    a8, a10, 0x104
    l32i    a10, a10, 0x100
    beqz.n  a8, .Lb_52961a
    bnei    a10, 3, .Lb_529625
    add.n   a11, a2, a11
    extui   a11, a11, 0, 16
    bltu    a12, a11, .Lb_529629
    call8   btcoex_antenna_2g
    j       .Lb_529625
.Lb_52961a:
    beqi    a10, 3, .Lb_529625
    add.n   a13, a2, a11
    extui   a13, a13, 0, 16
    bltu    a12, a13, .Lb_529632
.Lb_529625:
    movi.n  a2, 1
    retw.n
.Lb_529629:
    bnei    a10, 3, .Lb_529625
    bgeu    a12, a11, .Lb_529625
    call8   btcoex_antenna_5g
.Lb_529632:
    movi.n  a2, 0
    retw.n
    .size btcoex_channel_check, . - btcoex_channel_check

# ---- btcoex_sco_during_a2dp_cb  (code 0x929638, data view 0x529638, 77 bytes)  found by: pointer in data
#      module -; name confidence medium; str:handling sco during a2|sco during a2dp fl edg; callers=2
    .section .text.o529638, "ax", @progbits
    .balign 4
    .global btcoex_sco_during_a2dp_cb
    .type btcoex_sco_during_a2dp_cb, @function
btcoex_sco_during_a2dp_cb:
    entry   a1, 32
    L32R    a4, lit_504058
    l32i.n  a9, a4, 0
    L32R    a2, lit_503360
    l32i    a9, a9, 0x214
    L32R    a3, lit_5031e8
    bbci    a9, 5, .Lb_529668
    l32i    a8, a3, 0x104
    L32R    a10, lit_504070
    callx8  a8
    memw
    addmi   a10, a2, 0x200
    addi    a10, a10, 125
    l32i.n  a10, a10, 36
    memw
    l32i.n  a9, a4, 0
    l32i    a9, a9, 0x214
.Lb_529668:
    bbci    a9, 6, .Lb_529683
    l32i    a8, a3, 0x104
    L32R    a10, lit_504074
    callx8  a8
    memw
    addmi   a9, a2, 0x200
    addi    a9, a9, 125
    l32i    a9, a9, 100
    memw
.Lb_529683:
    retw.n
    .size btcoex_sco_during_a2dp_cb, . - btcoex_sco_during_a2dp_cb

# ---- btcoex_limit_rates  (code 0x929688, data view 0x529688, 43 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o529688, "ax", @progbits
    .balign 4
    .global btcoex_limit_rates
    .type btcoex_limit_rates, @function
btcoex_limit_rates:
    entry   a1, 32
    L32R    a3, lit_504058
    beqz.n  a2, .Lb_5296a9
    call8   rc_get_host_rate_mask
    l32i.n  a9, a3, 0
    movi.n  a8, -8
    and     a11, a10, a8
    s32i    a10, a9, 0x220
    bany    a10, a8, .Lb_5296a2
    mov.n   a11, a10
.Lb_5296a2:
    mov.n   a10, a11
    call8   rc_set_host_rate_mask
    retw.n
.Lb_5296a9:
    l32i.n  a10, a3, 0
    l32i    a10, a10, 0x220
    call8   rc_set_host_rate_mask
    retw.n
    .size btcoex_limit_rates, . - btcoex_limit_rates

# ---- btcoex_acl_detect_timer_cb  (code 0x9296b4, data view 0x5296b4, 80 bytes)  found by: pointer in data
#      module -; name confidence medium; str:no more bt-acl; callers=2
    .section .text.o5296b4, "ax", @progbits
    .balign 4
    .global btcoex_acl_detect_timer_cb
    .type btcoex_acl_detect_timer_cb, @function
btcoex_acl_detect_timer_cb:
    entry   a1, 32
    L32R    a10, lit_504058
    movi    a8, 0x400
    l32i.n  a10, a10, 0
    movi.n  a12, 8
    l32i    a9, a10, 160
    movi.n  a14, 0
    bbci    a9, 3, .Lb_5296de
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x104
    L32R    a10, lit_504078
    callx8  a8
    movi.n  a10, 3
    movi.n  a11, 1
    call8   btcoex_acl_coex_set
    retw.n
.Lb_5296de:
    s32i    a14, a10, 196
    l32i    a15, a10, 220
    or      a11, a9, a12
    s32i    a11, a10, 160
    or      a15, a15, a8
    s32i    a15, a10, 220
    movi    a13, 128
    L32R    a11, lit_5032a4
    memw
    s32i    a13, a11, 0x234
    memw
    l32i    a11, a11, 0x234
    retw.n
    .size btcoex_acl_detect_timer_cb, . - btcoex_acl_detect_timer_cb

# ---- btcoex_acl_try_on_cb  (code 0x929704, data view 0x529704, 12 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o529704, "ax", @progbits
    .balign 4
    .global btcoex_acl_try_on_cb
    .type btcoex_acl_try_on_cb, @function
btcoex_acl_try_on_cb:
    entry   a1, 32
    movi.n  a10, 2
    movi.n  a11, 0
    call8   btcoex_acl_coex_set
    retw.n
    .size btcoex_acl_try_on_cb, . - btcoex_acl_try_on_cb

# ---- btcoex_acl_bt_slot_cb  (code 0x929710, data view 0x529710, 117 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o529710, "ax", @progbits
    .balign 4
    .global btcoex_acl_bt_slot_cb
    .type btcoex_acl_bt_slot_cb, @function
btcoex_acl_bt_slot_cb:
    entry   a1, 32
    L32R    a2, lit_504058
    movi.n  a10, -2
    l32i.n  a13, a2, 0
    movi.n  a3, 2
    l32i    a9, a13, 160
    l32i    a8, a13, 216
    or      a9, a9, a3
    and     a9, a9, a10
    s32i    a9, a13, 160
    bbsi    a8, 3, .Lb_529766
    l32i    a10, a13, 212
    bnez.n  a10, .Lb_529766
    L32R    a8, lit_50328c
    l32i    a10, a13, 200
    l32i.n  a8, a8, 0
    l32i    a12, a13, 204
    l32i    a8, a8, 184
    L32R    a11, lit_504060
    callx8  a8
    memw
    L32R    a9, lit_5032a4
    movi.n  a11, 0
    s32i    a11, a9, 0x22c
    memw
    l32i    a10, a9, 0x22c
    memw
    s32i    a3, a9, 0x210
    memw
    l32i    a9, a9, 0x210
    l32i.n  a13, a2, 0
.Lb_529766:
    L32R    a4, lit_5031e8
    movi    a3, 0x16c
    l32i    a8, a4, 0x138
    add.n   a10, a13, a3
    callx8  a8
    movi.n  a12, 0
    l32i.n  a11, a2, 0
    l32i    a8, a4, 0x134
    add.n   a10, a11, a3
    l32i    a11, a11, 152
    callx8  a8
    retw.n
    .size btcoex_acl_bt_slot_cb, . - btcoex_acl_bt_slot_cb

# ---- btcoex_acl_wlan_slot_cb  (code 0x929788, data view 0x529788, 128 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o529788, "ax", @progbits
    .balign 4
    .global btcoex_acl_wlan_slot_cb
    .type btcoex_acl_wlan_slot_cb, @function
btcoex_acl_wlan_slot_cb:
    entry   a1, 32
    movi.n  a12, 1
    movi.n  a13, -3
    movi    a4, 0x180
    L32R    a2, lit_504058
    L32R    a3, lit_5031e8
    l32i.n  a11, a2, 0
    l32i    a8, a3, 0x138
    l32i    a9, a11, 160
    add.n   a10, a11, a4
    and     a9, a9, a13
    or      a9, a9, a12
    s32i    a9, a11, 160
    callx8  a8
    movi.n  a12, 0
    l32i.n  a11, a2, 0
    l32i    a8, a3, 0x134
    add.n   a10, a11, a4
    l32i    a11, a11, 156
    callx8  a8
    l32i    a8, a3, 88
    callx8  a8
    l32i.n  a9, a2, 0
    movi.n  a11, 1
    s32i    a10, a9, 172
    movi.n  a10, 0
    call8   btcoex_send_pspoll
    bnez.n  a10, .Lb_529806
    L32R    a11, lit_50405c
    L32R    a8, lit_50328c
    l32i.n  a12, a2, 0
    l32i.n  a8, a8, 0
    l32i    a10, a12, 200
    l32i    a8, a8, 184
    l32i    a12, a12, 204
    callx8  a8
    memw
    L32R    a9, lit_5032a4
    movi.n  a12, 0
    s32i    a12, a9, 0x22c
    movi.n  a10, 2
    memw
    l32i    a11, a9, 0x22c
    memw
    s32i    a10, a9, 0x210
    memw
    l32i    a9, a9, 0x210
.Lb_529806:
    retw.n
    .size btcoex_acl_wlan_slot_cb, . - btcoex_acl_wlan_slot_cb

# ---- btcoex_acl_coex_on  (code 0x929808, data view 0x529808, 132 bytes)  found by: call
#      module -; name confidence medium; str:acl coex on; callers=3
    .section .text.o529808, "ax", @progbits
    .balign 4
    .global btcoex_acl_coex_on
    .type btcoex_acl_coex_on, @function
btcoex_acl_coex_on:
    entry   a1, 32
    movi.n  a12, -5
    movi    a4, 0x180
    L32R    a3, lit_504058
    L32R    a2, lit_5031e8
    l32i.n  a11, a3, 0
    l32i    a8, a2, 0x138
    l32i    a9, a11, 160
    add.n   a10, a11, a4
    and     a9, a9, a12
    s32i    a9, a11, 160
    callx8  a8
    movi.n  a12, 1
    movi    a11, 0x158
    l32i.n  a10, a3, 0
    l32i    a8, a2, 0x134
    add.n   a10, a10, a11
    movi    a11, 0x3e8
    callx8  a8
    l32i    a8, a2, 0x104
    L32R    a10, lit_50407c
    callx8  a8
    movi    a15, 0x400
    l32i.n  a10, a3, 0
    movi.n  a13, 0
    l32i    a14, a10, 216
    s32i    a13, a10, 196
    or      a14, a14, a15
    s32i    a14, a10, 216
    L32R    a9, lit_5032a4
    memw
    s32i    a13, a9, 0x234
    movi.n  a11, 8
    memw
    l32i    a12, a9, 0x234
    memw
    s32i    a11, a9, 0x224
    add.n   a10, a10, a4
    memw
    l32i    a8, a2, 0x138
    l32i    a9, a9, 0x21c
    callx8  a8
    movi.n  a11, 0
    movi.n  a12, 0
    l32i.n  a10, a3, 0
    l32i    a8, a2, 0x134
    add.n   a10, a10, a4
    callx8  a8
    retw.n
    .size btcoex_acl_coex_on, . - btcoex_acl_coex_on

# ---- btcoex_acl_coex_set  (code 0x92988c, data view 0x52988c, 570 bytes)  found by: call
#      module -; name confidence medium; str:acl W N|acl coex off; callers=7
    .section .text.o52988c, "ax", @progbits
    .balign 4
    .global btcoex_acl_coex_set
    .type btcoex_acl_coex_set, @function
btcoex_acl_coex_set:
    entry   a1, 32
    L32R    a6, lit_5031e8
    L32R    a7, lit_5032a4
    movi    a15, 0x400
    mov.n   a12, a2
    L32R    a4, lit_504058
    movi.n  a2, 0
    l32i.n  a13, a4, 0
    addi    a8, a12, -2
    l32i    a14, a13, 216
    l32i    a5, a13, 0x118
    and     a15, a14, a15
    bnez    a8, .Lb_52999f
    movi.n  a3, 1
    movi    a8, 0x400
    bnone   a14, a8, .Lb_5298bb
    j       .Lb_529ab2
.Lb_5298bb:
    l32i    a9, a13, 220
    movi.n  a5, 32
    extui   a9, a9, 5, 1
    bnez    a9, .Lb_529ab2
    call8   cm_get_state_flags
    l32i.n  a13, a4, 0
    extui   a10, a10, 0, 1
    beqz    a10, .Lb_529ab4
    l32i    a9, a13, 244
    addi    a11, a9, -5
    beqz    a11, .Lb_529ab4
    addi    a12, a9, -3
    beqz    a12, .Lb_529ab4
    l32i    a9, a13, 220
    extui   a14, a9, 0, 1
    bnez    a14, .Lb_529ab4
    extui   a15, a9, 1, 1
    bnez    a15, .Lb_529ab4
    l32i    a10, a13, 0x21c
    bnez.n  a10, .Lb_529927
    movi.n  a10, 2
    movi.n  a11, 5
    call8   pm_set_powermode
    l32i.n  a13, a4, 0
    l32i    a10, a13, 220
    movi    a11, 0x100
    or      a10, a10, a11
    s32i    a10, a13, 220
    L32R    a8, lit_503288
    memw
    l32i    a9, a8, 0x2c4
    s32i    a9, a13, 0x110
    or      a9, a9, a3
    memw
    s32i    a9, a8, 0x2c4
    memw
    l32i    a8, a8, 0x2c4
    l32i    a10, a13, 0x21c
.Lb_529927:
    addi    a12, a10, 1
    s32i    a12, a13, 0x21c
    call8   btcoex_clear_bmiss_state
    movi    a10, 1
    call8   btcoex_limit_rates
    l32i    a13, a4, 0
    l32i    a14, a13, 216
    extui   a15, a14, 0, 1
    bnez    a15, .Lb_529ab2
    movi.n  a10, 3
    movi.n  a11, 5
    or      a8, a14, a3
    s32i    a8, a13, 216
    call8   pm_set_powermode
    addi    a9, a10, -24
    bnez    a9, .Lb_529ac1
    l32i    a8, a6, 0x104
    L32R    a10, lit_504080
    callx8  a8
    movi    a11, -171
    movi    a14, 0x200
    l32i.n  a13, a4, 0
    L32R    a8, lit_50328c
    l32i    a10, a13, 200
    l32i    a12, a13, 204
    l32i.n  a8, a8, 0
    l32i    a9, a13, 220
    l32i    a8, a8, 184
    or      a9, a9, a14
    or      a9, a9, a5
    s32i    a9, a13, 220
    callx8  a8
    memw
    s32i    a2, a7, 0x22c
    movi.n  a10, 2
    memw
    l32i    a11, a7, 0x22c
    memw
    s32i    a10, a7, 0x210
    memw
    l32i    a9, a7, 0x210
    retw.n
.Lb_52999f:
    beqi    a12, 3, .Lb_5299b3
    L32R    a13, lit_503d64
    L32R    a14, lit_50331c
    L32R    a12, lit_504084
    memw
    l32i.n  a12, a12, 0
    memw
.Lb_5299b3:
    beqz    a15, .Lb_529ab2
    l32i    a8, a6, 0x104
    L32R    a10, lit_504088
    callx8  a8
    l32i.n  a11, a4, 0
    movi.n  a10, 0
    l32i    a9, a11, 216
    movi    a12, 0xfffffbff
    and     a9, a9, a12
    s32i    a9, a11, 216
    call8   btcoex_limit_rates
    l32i.n  a13, a4, 0
    l32i    a14, a13, 216
    bbci    a14, 0, .Lb_5299eb
    movi.n  a10, 4
    movi.n  a11, 5
    movi.n  a15, -2
    and     a14, a14, a15
    s32i    a14, a13, 216
    call8   pm_set_powermode
    l32i.n  a13, a4, 0
.Lb_5299eb:
    l32i    a8, a6, 0x138
    movi    a10, 0x158
    s32i    a2, a13, 160
    add.n   a10, a13, a10
    callx8  a8
    movi    a11, 0x180
    l32i.n  a10, a4, 0
    l32i    a8, a6, 0x138
    add.n   a10, a10, a11
    callx8  a8
    movi    a11, 0x16c
    l32i.n  a10, a4, 0
    l32i    a8, a6, 0x138
    add.n   a10, a10, a11
    callx8  a8
    movi    a11, 0x194
    l32i.n  a10, a4, 0
    l32i    a8, a6, 0x138
    add.n   a10, a10, a11
    callx8  a8
    movi.n  a15, -9
    l32i.n  a13, a4, 0
    addmi   a11, a5, 0x1000
    l32i.n  a11, a11, 4
    l32i    a12, a13, 160
    l32i    a14, a13, 220
    and     a12, a12, a15
    s32i    a12, a13, 160
    movi    a15, 0xfffffbff
    and     a14, a14, a15
    s32i    a14, a13, 220
    beqz.n  a11, .Lb_529a4b
    beqz.n  a3, .Lb_529a4b
    mov.n   a10, a5
    movi.n  a12, 0
    call8   wlan_beacon_timers_config
    l32i.n  a13, a4, 0
.Lb_529a4b:
    l32i    a12, a13, 216
    bbsi    a12, 3, .Lb_529ab2
    l32i    a14, a13, 0x21c
    addi.n  a14, a14, -1
    s32i    a14, a13, 0x21c
    bnez.n  a14, .Lb_529a82
    movi.n  a10, 1
    movi.n  a11, 5
    call8   pm_set_powermode
    l32i.n  a13, a4, 0
    l32i    a9, a13, 220
    movi    a10, 0xfffffeff
    and     a9, a9, a10
    s32i    a9, a13, 220
    L32R    a15, lit_503288
    l32i    a8, a13, 0x110
    memw
    s32i    a8, a15, 0x2c4
    memw
    l32i    a15, a15, 0x2c4
.Lb_529a82:
    L32R    a8, lit_50328c
    l32i    a10, a13, 200
    l32i.n  a8, a8, 0
    l32i    a12, a13, 204
    l32i    a8, a8, 184
    L32R    a11, lit_504060
    callx8  a8
    memw
    s32i    a2, a7, 0x22c
    movi.n  a10, 2
    memw
    l32i    a11, a7, 0x22c
    memw
    s32i    a10, a7, 0x210
    memw
    l32i    a9, a7, 0x210
    retw.n
.Lb_529ab2:
    retw.n
.Lb_529ab4:
    l32i    a12, a13, 160
    movi.n  a14, -5
    and     a12, a12, a14
    s32i    a12, a13, 160
    retw.n
.Lb_529ac1:
    call8   btcoex_acl_coex_on
    retw.n
    .size btcoex_acl_coex_set, . - btcoex_acl_coex_set

# ---- btcoex_a2dp_rx_timer_cb  (code 0x929ac8, data view 0x529ac8, 19 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o529ac8, "ax", @progbits
    .balign 4
    .global btcoex_a2dp_rx_timer_cb
    .type btcoex_a2dp_rx_timer_cb, @function
btcoex_a2dp_rx_timer_cb:
    entry   a1, 32
    L32R    a8, lit_504058
    l32i.n  a8, a8, 0
    l32i    a8, a8, 100
    bbci    a8, 1, .Lb_529ad9
    call8   btcoex_a2dp_window_step
.Lb_529ad9:
    retw.n
    .size btcoex_a2dp_rx_timer_cb, . - btcoex_a2dp_rx_timer_cb

# ---- btcoex_acl_rx_timer_cb  (code 0x929adc, data view 0x529adc, 78 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o529adc, "ax", @progbits
    .balign 4
    .global btcoex_acl_rx_timer_cb
    .type btcoex_acl_rx_timer_cb, @function
btcoex_acl_rx_timer_cb:
    entry   a1, 32
    L32R    a2, lit_504058
    l32i.n  a8, a2, 0
    l32i    a8, a8, 160
    bbci    a8, 0, .Lb_529b28
    movi.n  a10, 0
    movi.n  a11, 1
    call8   btcoex_send_pspoll
    bnez.n  a10, .Lb_529b28
    L32R    a11, lit_50405c
    L32R    a8, lit_50328c
    l32i.n  a12, a2, 0
    l32i.n  a8, a8, 0
    l32i    a10, a12, 200
    l32i    a8, a8, 184
    l32i    a12, a12, 204
    callx8  a8
    memw
    L32R    a9, lit_5032a4
    movi.n  a12, 0
    s32i    a12, a9, 0x22c
    movi.n  a10, 2
    memw
    l32i    a11, a9, 0x22c
    memw
    s32i    a10, a9, 0x210
    memw
    l32i    a9, a9, 0x210
.Lb_529b28:
    retw.n
    .size btcoex_acl_rx_timer_cb, . - btcoex_acl_rx_timer_cb

# ---- btcoex_hold_timeout_cb  (code 0x929b2c, data view 0x529b2c, 21 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o529b2c, "ax", @progbits
    .balign 4
    .global btcoex_hold_timeout_cb
    .type btcoex_hold_timeout_cb, @function
btcoex_hold_timeout_cb:
    entry   a1, 32
    L32R    a3, lit_504058
    movi.n  a4, -3
    l32i.n  a3, a3, 0
    l32i    a2, a3, 220
    and     a2, a2, a4
    s32i    a2, a3, 220
    retw.n
    .size btcoex_hold_timeout_cb, . - btcoex_hold_timeout_cb

# ---- btcoex_hold_cancel  (code 0x929b44, data view 0x529b44, 43 bytes)  found by: call
#      module -; name confidence low; callers=5
    .section .text.o529b44, "ax", @progbits
    .balign 4
    .global btcoex_hold_cancel
    .type btcoex_hold_cancel, @function
btcoex_hold_cancel:
    entry   a1, 32
    L32R    a2, lit_504058
    l32i.n  a11, a2, 0
    l32i    a8, a11, 220
    bbci    a8, 1, .Lb_529b6d
    L32R    a8, lit_5031e8
    movi    a10, 0x1e4
    l32i    a8, a8, 0x138
    add.n   a10, a11, a10
    callx8  a8
    l32i.n  a10, a2, 0
    l32i    a9, a10, 220
    movi.n  a11, -3
    and     a9, a9, a11
    s32i    a9, a10, 220
.Lb_529b6d:
    retw.n
    .size btcoex_hold_cancel, . - btcoex_hold_cancel

# ---- btcoex_clear_bmiss_state  (code 0x929b70, data view 0x529b70, 37 bytes)  found by: call
#      module -; name confidence low; callers=5
    .section .text.o529b70, "ax", @progbits
    .balign 4
    .global btcoex_clear_bmiss_state
    .type btcoex_clear_bmiss_state, @function
btcoex_clear_bmiss_state:
    entry   a1, 48
    L32R    a2, lit_504058
    l32i.n  a2, a2, 0
    l32i    a2, a2, 0x118
    call8   ro_bmiss_clear
    movi.n  a10, 5
    mov.n   a11, a1
    movi.n  a8, 0
    s32i.n  a8, a1, 0
    call8   dc_set_param
    movi.n  a10, 0
    call8   pm_my_beacon_notify
    mov.n   a10, a2
    call8   wlan_bcn_resync_clear
    retw.n
    .size btcoex_clear_bmiss_state, . - btcoex_clear_bmiss_state

# ---- btcoex_null_complete_timer_cb  (code 0x929b98, data view 0x529b98, 422 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o529b98, "ax", @progbits
    .balign 4
    .global btcoex_null_complete_timer_cb
    .type btcoex_null_complete_timer_cb, @function
btcoex_null_complete_timer_cb:
    entry   a1, 48
    movi.n  a3, 2
    movi.n  a2, 0
    movi    a6, 0xfffffeff
    L32R    a4, lit_504058
    L32R    a5, lit_503288
    l32i.n  a11, a4, 0
    movi.n  a12, -9
    l32i    a9, a11, 220
    l32i    a10, a11, 216
    extui   a8, a9, 3, 1
    and     a10, a10, a12
    s32i    a10, a11, 216
    beqz    a8, .Lb_529c27
    l32i    a13, a11, 0x21c
    and     a14, a9, a12
    s32i    a14, a11, 220
    addi.n  a13, a13, -1
    s32i    a13, a11, 0x21c
    bnez.n  a13, .Lb_529bef
    movi.n  a10, 1
    movi.n  a11, 5
    call8   pm_set_powermode
    l32i.n  a11, a4, 0
    l32i    a9, a11, 220
    and     a9, a9, a6
    s32i    a9, a11, 220
    l32i    a8, a11, 0x110
    memw
    s32i    a8, a5, 0x2c4
    memw
    l32i    a15, a5, 0x2c4
.Lb_529bef:
    s32i    a2, a11, 0x224
.Lb_529bf2:
    L32R    a11, lit_504060
.Lb_529bf5:
    beqz.n  a11, .Lb_529c25
    L32R    a8, lit_50328c
    l32i.n  a12, a4, 0
    l32i.n  a8, a8, 0
    l32i    a10, a12, 200
    l32i    a8, a8, 184
    l32i    a12, a12, 204
    callx8  a8
    L32R    a9, lit_5032a4
    memw
    s32i    a2, a9, 0x22c
    memw
    l32i    a10, a9, 0x22c
    memw
    s32i    a3, a9, 0x210
    memw
    l32i    a9, a9, 0x210
.Lb_529c25:
    retw.n
.Lb_529c27:
    bbci    a10, 2, .Lb_529c41
    l32i    a12, a11, 120
    l32i    a9, a11, 100
    s32i    a12, a11, 124
    bbci    a9, 5, .Lb_529c5d
    call8   btcoex_a2dp_release
.Lb_529c39:
    movi.n  a11, 0
    j       .Lb_529bf5
    .byte 0, 0, 0    # 3 zero bytes, never executed
.Lb_529c41:
    bbci    a10, 1, .Lb_529c6b
    movi.n  a13, 24
    l32i    a14, a11, 84
    l32i.n  a12, a11, 60
    s32i    a14, a11, 80
    bany    a13, a12, .Lb_529c54
    j       .Lb_529ce7
.Lb_529c54:
    call8   btcoex_sco_release
    j       .Lb_529c39
    .byte 0, 0, 0    # 3 zero bytes, never executed
.Lb_529c5d:
    bbci    a9, 1, .Lb_529cac
    call8   btcoex_a2dp_window_step
    movi.n  a11, 0
    j       .Lb_529bf5
    .byte 0, 0, 0    # 3 zero bytes, never executed
.Lb_529c6b:
    bbci    a10, 10, .Lb_529cb2
    L32R    a8, lit_5031e8
    l32i    a8, a8, 88
    callx8  a8
    l32i    a11, a4, 0
    l32i    a12, a11, 164
    l32i    a9, a11, 160
    s32i    a12, a11, 168
    extui   a9, a9, 0, 1
    beqz    a9, .Lb_529bf2
    l32i    a14, a11, 172
    l32i    a13, a11, 156
    add     a13, a13, a14
    sub     a13, a13, a10
    bgeui   a13, 4, .Lb_529c9b
    j       .Lb_529bf2
.Lb_529c9b:
    movi    a10, 0
    movi.n  a11, 1
    call8   btcoex_send_pspoll
    bnez    a10, .Lb_529bf2
.Lb_529ca6:
    L32R    a11, lit_50405c
    j       .Lb_529bf5
.Lb_529cac:
    L32R    a11, lit_504060
    j       .Lb_529bf5
.Lb_529cb2:
    extui   a15, a9, 8, 1
    beqz    a15, .Lb_529bf2
    l32i    a8, a11, 0x21c
    addi.n  a8, a8, -1
    s32i    a8, a11, 0x21c
    bnez    a8, .Lb_529bf2
    movi.n  a10, 1
    movi.n  a11, 5
    call8   pm_set_powermode
    l32i.n  a10, a4, 0
    l32i    a11, a10, 220
    and     a11, a11, a6
    s32i    a11, a10, 220
    l32i    a10, a10, 0x110
    memw
    s32i    a10, a5, 0x2c4
    memw
    l32i    a9, a5, 0x2c4
    j       .Lb_529bf2
.Lb_529ce7:
    l32i.n  a13, a11, 40
    L32R    a9, lit_50405c
    beqz.n  a13, .Lb_529d08
    l32i.n  a14, a11, 16
    movi.n  a15, 16
    or      a15, a10, a15
    s32i.n  a14, a11, 12
    s32i    a15, a11, 216
    L32R    a11, lit_504060
    bltui   a14, 2, .Lb_529d03
    j       .Lb_529bf5
.Lb_529d03:
    mov.n   a11, a9
    j       .Lb_529bf5
.Lb_529d08:
    s32i    a2, a1, 0
    bbci    a12, 9, .Lb_529ca6
    movi    a10, 1
    mov.n   a11, a1
    call8   btcoex_sco_slot_check
    bnez    a10, .Lb_529ca6
    l32i.n  a8, a4, 0
    l32i.n  a8, a8, 60
    extui   a8, a8, 8, 1
    bnez    a8, .Lb_529ca6
    movi.n  a10, 0
    movi.n  a11, 1
    call8   btcoex_send_pspoll
    bnez    a10, .Lb_529ca6
    l32i.n  a10, a4, 0
    movi    a11, -171
    l32i.n  a9, a10, 60
    s32i.n  a2, a10, 40
    and     a9, a9, a6
    s32i.n  a9, a10, 60
    j       .Lb_529bf5
    .size btcoex_null_complete_timer_cb, . - btcoex_null_complete_timer_cb

# ---- btcoex_protect_timeout_cb  (code 0x929d40, data view 0x529d40, 64 bytes)  found by: pointer in data
    .section .text.o529d40, "ax", @progbits
    .balign 4
    .global btcoex_protect_timeout_cb
    .type btcoex_protect_timeout_cb, @function
btcoex_protect_timeout_cb:
    entry   a1, 32
    L32R    a2, lit_504058
    l32i.n  a10, a2, 0
    l32i    a8, a10, 220
    l32i    a9, a10, 216
    bbci    a8, 8, .Lb_529d5c
    bbci    a9, 1, .Lb_529d5c
    call8   btcoex_sco_release
    l32i.n  a10, a2, 0
    l32i    a9, a10, 216
.Lb_529d5c:
    bbci    a9, 2, .Lb_529d6d
    l32i    a11, a10, 220
    bbci    a11, 8, .Lb_529d6d
    call8   btcoex_a2dp_release
    l32i.n  a9, a2, 0
    l32i    a9, a9, 216
.Lb_529d6d:
    bbci    a9, 10, .Lb_529d7e
    L32R    a11, lit_503420
    L32R    a10, lit_50408c
    memw
    l32i.n  a10, a10, 0
    memw
.Lb_529d7e:
    retw.n
    .size btcoex_protect_timeout_cb, . - btcoex_protect_timeout_cb

# ---- btcoex_beacon_period_timer_cb  (code 0x929d80, data view 0x529d80, 405 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o529d80, "ax", @progbits
    .balign 4
    .global btcoex_beacon_period_timer_cb
    .type btcoex_beacon_period_timer_cb, @function
btcoex_beacon_period_timer_cb:
    entry   a1, 32
    movi    a4, 2
    L32R    a2, lit_504058
    movi    a6, 0
    l32i    a12, a2, 0
    L32R    a5, lit_5031e8
    l32i    a13, a12, 216
    L32R    a3, lit_5032a4
    extui   a8, a13, 2, 1
    beqz    a8, .Lb_529e2b
    l32i    a9, a12, 220
    L32R    a7, lit_50328c
    extui   a9, a9, 8, 1
    bnez    a9, .Lb_529eca
    l32i    a13, a12, 0x21c
    bnez.n  a13, .Lb_529de4
    mov.n   a10, a4
    movi.n  a11, 5
    call8   pm_set_powermode
    l32i.n  a12, a2, 0
    l32i    a14, a12, 220
    movi    a15, 0x100
    or      a14, a14, a15
    s32i    a14, a12, 220
    L32R    a10, lit_503288
    memw
    l32i    a11, a10, 0x2c4
    s32i    a11, a12, 0x110
    movi.n  a13, 1
    or      a11, a11, a13
    memw
    s32i    a11, a10, 0x2c4
    memw
    l32i    a10, a10, 0x2c4
    l32i    a13, a12, 0x21c
.Lb_529de4:
    movi.n  a10, 1
    movi.n  a11, 1
    addi.n  a8, a13, 1
    s32i    a8, a12, 0x21c
    call8   btcoex_send_pspoll
    bnez    a10, .Lb_529ec3
    movi    a11, -171
    movi.n  a14, 64
    l32i.n  a13, a2, 0
    l32i.n  a8, a7, 0
    l32i    a10, a13, 200
    l32i    a12, a13, 204
    l32i    a9, a13, 100
    l32i    a8, a8, 184
    or      a9, a9, a14
    s32i    a9, a13, 100
    callx8  a8
    memw
    s32i    a6, a3, 0x22c
    memw
    l32i    a10, a3, 0x22c
    memw
    s32i    a4, a3, 0x210
    memw
    l32i    a9, a3, 0x210
    retw.n
.Lb_529e2b:
    extui   a14, a13, 1, 1
    beqz    a14, .Lb_529ec8
    l32i    a15, a12, 220
    extui   a15, a15, 8, 1
    bnez    a15, .Lb_529eaa
    l32i    a13, a12, 0x21c
    bnez.n  a13, .Lb_529e74
    mov.n   a10, a4
    movi.n  a11, 5
    call8   pm_set_powermode
    l32i.n  a12, a2, 0
    l32i    a13, a12, 220
    movi    a14, 0x100
    or      a13, a13, a14
    s32i    a13, a12, 220
    L32R    a8, lit_503288
    memw
    l32i    a9, a8, 0x2c4
    s32i    a9, a12, 0x110
    movi.n  a11, 1
    or      a9, a9, a11
    memw
    s32i    a9, a8, 0x2c4
    memw
    l32i    a13, a12, 0x21c
    l32i    a8, a8, 0x2c4
.Lb_529e74:
    addi.n  a9, a13, 1
    l32i    a8, a5, 124
    s32i    a9, a12, 0x21c
    callx8  a8
    l32i.n  a11, a2, 0
    l32i.n  a14, a11, 60
    movi.n  a15, 8
    or      a14, a14, a15
    s32i.n  a14, a11, 60
    movi    a12, 128
    memw
    s32i    a12, a3, 0x234
    memw
    l32i    a8, a5, 128
    l32i    a9, a11, 216
    l32i    a13, a3, 0x234
    or      a9, a9, a12
    s32i    a9, a11, 216
    callx8  a8
    l32i.n  a12, a2, 0
.Lb_529eaa:
    l32i.n  a8, a12, 28
    l32i.n  a10, a12, 20
    l32i.n  a9, a12, 24
    l32i.n  a11, a12, 32
    addi.n  a9, a9, 1
    s32i.n  a9, a12, 24
    add.n   a11, a11, a10
    bgeu    a8, a10, .Lb_529ebd
    s32i.n  a10, a12, 28
.Lb_529ebd:
    s32i.n  a6, a12, 20
    s32i.n  a11, a12, 32
    retw.n
.Lb_529ec3:
    call8   btcoex_a2dp_release
    retw.n
.Lb_529ec8:
    retw.n
.Lb_529eca:
    l32i    a8, a5, 88
    callx8  a8
    l32i.n  a11, a2, 0
    l32i    a11, a11, 0x20c
    movi    a9, 100
    sub     a10, a10, a11
    bge     a9, a10, .Lb_529ec8
    movi.n  a10, 0
    movi.n  a11, 1
    call8   btcoex_send_pspoll
    bnez    a10, .Lb_529ec8
    movi    a11, -171
    l32i.n  a12, a2, 0
    l32i.n  a8, a7, 0
    l32i    a10, a12, 200
    l32i    a8, a8, 184
    l32i    a12, a12, 204
    callx8  a8
    memw
    s32i    a6, a3, 0x22c
    memw
    l32i    a14, a3, 0x22c
    memw
    s32i    a4, a3, 0x210
    memw
    l32i    a13, a3, 0x210
    retw.n
    .size btcoex_beacon_period_timer_cb, . - btcoex_beacon_period_timer_cb

# ---- btcoex_a2dp_lftimer2_isr  (code 0x929f18, data view 0x529f18, 112 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o529f18, "ax", @progbits
    .balign 4
    .global btcoex_a2dp_lftimer2_isr
    .type btcoex_a2dp_lftimer2_isr, @function
btcoex_a2dp_lftimer2_isr:
    entry   a1, 32
    L32R    a2, lit_504058
    l32i.n  a10, a2, 0
    l32i    a8, a10, 216
    L32R    a3, lit_5031e8
    bbsi    a8, 2, .Lb_529f33
    l32i    a8, a3, 104
    movi.n  a10, 20
    callx8  a8
    l32i.n  a10, a2, 0
.Lb_529f33:
    l32i    a9, a10, 148
    bnez.n  a9, .Lb_529f49
    L32R    a14, lit_50339c
    L32R    a13, lit_5035b4
    L32R    a12, lit_504090
    memw
    l32i.n  a12, a12, 0
    memw
.Lb_529f49:
    movi.n  a11, 2
    l32i    a9, a10, 100
    l32i    a8, a3, 88
    movi.n  a12, 0
    s32i    a12, a10, 116
    or      a9, a9, a11
    s32i    a12, a10, 96
    movi    a11, -129
    and     a9, a9, a11
    s32i    a9, a10, 100
    callx8  a8
    l32i.n  a8, a2, 0
    s32i    a10, a8, 104
    L32R    a13, lit_5032a4
    movi    a15, 128
    memw
    s32i    a15, a13, 0x234
    mov.n   a14, a10
    memw
    l32i    a13, a13, 0x234
    call8   btcoex_a2dp_window_step
    movi.n  a2, 1
    retw.n
    .size btcoex_a2dp_lftimer2_isr, . - btcoex_a2dp_lftimer2_isr

# ---- btcoex_sco_stop_lftimer3  (code 0x929f88, data view 0x529f88, 76 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o529f88, "ax", @progbits
    .balign 4
    .global btcoex_sco_stop_lftimer3
    .type btcoex_sco_stop_lftimer3, @function
btcoex_sco_stop_lftimer3:
    entry   a1, 32
    L32R    a2, lit_5031e8
    l32i    a8, a2, 124
    callx8  a8
    L32R    a14, lit_504058
    movi    a8, -129
    l32i.n  a14, a14, 0
    movi    a9, -34
    l32i.n  a13, a14, 60
    l32i    a15, a14, 216
    and     a13, a13, a9
    and     a15, a15, a8
    s32i    a15, a14, 216
    s32i.n  a13, a14, 60
    movi.n  a11, 0
    L32R    a9, lit_503288
    memw
    s32i    a11, a9, 0x280
    memw
    l32i    a12, a9, 0x280
    memw
    s32i    a11, a9, 0x284
    memw
    l32i    a8, a2, 128
    l32i    a9, a9, 0x284
    callx8  a8
    retw.n
    .size btcoex_sco_stop_lftimer3, . - btcoex_sco_stop_lftimer3

# ---- btcoex_sco_release  (code 0x929fd4, data view 0x529fd4, 174 bytes)  found by: call
#      module -; name confidence low; callers=5
    .section .text.o529fd4, "ax", @progbits
    .balign 4
    .global btcoex_sco_release
    .type btcoex_sco_release, @function
btcoex_sco_release:
    entry   a1, 32
    L32R    a2, lit_504058
    l32i.n  a13, a2, 0
    movi.n  a3, 2
    l32i    a9, a13, 216
    l32i    a11, a13, 212
    extui   a8, a9, 1, 1
    beqz    a8, .Lb_52a075
    extui   a10, a9, 3, 1
    bnez    a10, .Lb_52a077
    bnez    a11, .Lb_52a077
    l32i    a12, a13, 220
    bbci    a12, 8, .Lb_52a02a
    l32i    a14, a13, 0x21c
    addi.n  a14, a14, -1
    s32i    a14, a13, 0x21c
    bnez.n  a14, .Lb_52a02a
    movi.n  a10, 1
    movi.n  a11, 5
    call8   pm_set_powermode
    l32i.n  a13, a2, 0
    l32i    a9, a13, 220
    movi    a10, 0xfffffeff
    and     a9, a9, a10
    s32i    a9, a13, 220
    L32R    a15, lit_503288
    l32i    a8, a13, 0x110
    memw
    s32i    a8, a15, 0x2c4
    memw
    l32i    a15, a15, 0x2c4
.Lb_52a02a:
    L32R    a8, lit_50328c
    l32i    a10, a13, 200
    l32i.n  a8, a8, 0
    l32i    a12, a13, 204
    l32i    a8, a8, 184
    L32R    a11, lit_504060
    callx8  a8
    memw
    L32R    a14, lit_5032a4
    movi.n  a8, 0
    s32i    a8, a14, 0x22c
    memw
    l32i    a15, a14, 0x22c
    memw
    s32i    a3, a14, 0x210
    movi.n  a12, -25
    movi    a13, -129
    memw
    l32i.n  a10, a2, 0
    l32i    a14, a14, 0x210
    l32i    a9, a10, 216
    l32i.n  a11, a10, 60
    and     a9, a9, a13
    and     a11, a11, a12
    s32i.n  a11, a10, 60
    s32i    a9, a10, 216
    call8   btcoex_sco_stop_lftimer3
.Lb_52a075:
    retw.n
.Lb_52a077:
    l32i.n  a9, a13, 60
    movi.n  a10, 16
    or      a9, a9, a10
    s32i.n  a9, a13, 60
    retw.n
    .size btcoex_sco_release, . - btcoex_sco_release

# ---- btcoex_sco_protect_start  (code 0x92a084, data view 0x52a084, 234 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o52a084, "ax", @progbits
    .balign 4
    .global btcoex_sco_protect_start
    .type btcoex_sco_protect_start, @function
btcoex_sco_protect_start:
    entry   a1, 32
    L32R    a2, lit_5031e8
    l32i    a8, a2, 124
    callx8  a8
    L32R    a4, lit_504058
    movi    a6, 0x100
    l32i.n  a11, a4, 0
    L32R    a12, lit_503720
    l32i    a9, a11, 216
    mov.n   a3, a10
    bbsi    a9, 1, .Lb_52a0ae
    L32R    a10, lit_503994
    memw
    l32i.n  a10, a10, 52
    memw
.Lb_52a0ae:
    l32i    a13, a11, 220
    extui   a13, a13, 8, 1
    bnez.n  a13, .Lb_52a0f2
    l32i    a9, a11, 0x21c
    bnez.n  a9, .Lb_52a0ed
    movi.n  a10, 2
    movi.n  a11, 5
    call8   pm_set_powermode
    l32i.n  a11, a4, 0
    l32i    a9, a11, 220
    or      a9, a9, a6
    s32i    a9, a11, 220
    L32R    a14, lit_503288
    memw
    l32i    a15, a14, 0x2c4
    s32i    a15, a11, 0x110
    movi.n  a8, 1
    or      a15, a15, a8
    memw
    s32i    a15, a14, 0x2c4
    memw
    l32i    a9, a11, 0x21c
    l32i    a14, a14, 0x2c4
.Lb_52a0ed:
    addi.n  a10, a9, 1
    s32i    a10, a11, 0x21c
.Lb_52a0f2:
    movi.n  a14, -25
    memw
    L32R    a5, lit_5032a4
    movi    a13, 128
    s32i    a13, a5, 0x234
    movi.n  a7, 0
    movi    a6, 0x130
    add.n   a10, a11, a6
    memw
    l32i    a12, a11, 216
    l32i.n  a9, a11, 60
    l32i    a8, a2, 0x138
    l32i    a15, a5, 0x234
    s32i.n  a7, a11, 56
    and     a9, a9, a14
    or      a12, a12, a13
    s32i    a12, a11, 216
    s32i.n  a9, a11, 60
    callx8  a8
    movi    a11, 0x1f4
    movi.n  a12, 0
    l32i.n  a10, a4, 0
    l32i    a8, a2, 0x134
    add.n   a10, a10, a6
    callx8  a8
    movi.n  a6, 2
    L32R    a11, lit_50405c
    L32R    a8, lit_50328c
    l32i.n  a12, a4, 0
    l32i.n  a8, a8, 0
    l32i    a10, a12, 200
    l32i    a8, a8, 184
    l32i    a12, a12, 204
    callx8  a8
    memw
    s32i    a7, a5, 0x22c
    memw
    l32i    a10, a5, 0x22c
    memw
    s32i    a6, a5, 0x210
    mov.n   a10, a3
    memw
    l32i    a8, a2, 128
    l32i    a9, a5, 0x210
    callx8  a8
    retw.n
    .size btcoex_sco_protect_start, . - btcoex_sco_protect_start

# ---- btcoex_set_wlan_window_weights  (code 0x92a170, data view 0x52a170, 61 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52a170, "ax", @progbits
    .balign 4
    .global btcoex_set_wlan_window_weights
    .type btcoex_set_wlan_window_weights, @function
btcoex_set_wlan_window_weights:
    entry   a1, 32
    L32R    a11, lit_50405c
    L32R    a12, lit_504058
    L32R    a8, lit_50328c
    l32i.n  a12, a12, 0
    l32i.n  a8, a8, 0
    l32i    a10, a12, 200
    l32i    a8, a8, 184
    l32i    a12, a12, 204
    callx8  a8
    memw
    L32R    a13, lit_5032a4
    movi.n  a8, 0
    s32i    a8, a13, 0x22c
    movi.n  a14, 2
    memw
    l32i    a15, a13, 0x22c
    memw
    s32i    a14, a13, 0x210
    memw
    l32i    a13, a13, 0x210
    retw.n
    .size btcoex_set_wlan_window_weights, . - btcoex_set_wlan_window_weights

# ---- btcoex_sco_lftimer3_isr  (code 0x92a1b0, data view 0x52a1b0, 218 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o52a1b0, "ax", @progbits
    .balign 4
    .global btcoex_sco_lftimer3_isr
    .type btcoex_sco_lftimer3_isr, @function
btcoex_sco_lftimer3_isr:
    entry   a1, 32
    L32R    a3, lit_504058
    movi.n  a2, 0
    l32i.n  a12, a3, 0
    movi.n  a8, 2
    l32i    a13, a12, 216
    l32i    a14, a12, 220
    bany    a13, a8, .Lb_52a1c8
    j       .Lb_52a288
.Lb_52a1c8:
    l32i.n  a9, a12, 60
    movi    a4, 0x100
    extui   a11, a9, 5, 1
    beqz    a11, .Lb_52a288
    extui   a14, a14, 8, 1
    beqz    a14, .Lb_52a284
    extui   a15, a9, 4, 1
    bnez    a15, .Lb_52a284
    movi.n  a6, 0
    L32R    a2, lit_5032a4
    l32i.n  a9, a12, 4
    movi    a5, 128
    beqz.n  a9, .Lb_52a1ef
    addi.n  a9, a9, -1
    s32i.n  a9, a12, 4
.Lb_52a1ef:
    bnez    a9, .Lb_52a239
    movi.n  a8, 80
    bnone   a8, a13, .Lb_52a202
    l32i.n  a9, a12, 12
    beqz.n  a9, .Lb_52a202
    addi.n  a11, a9, -1
    s32i.n  a11, a12, 12
    j       .Lb_52a239
.Lb_52a202:
    movi    a10, 0
    movi    a11, 1
    movi    a14, -65
    movi    a15, -17
    and     a13, a13, a15
    and     a13, a13, a14
    s32i    a13, a12, 216
    call8   btcoex_send_pspoll
    l32i.n  a12, a3, 0
    bnez.n  a10, .Lb_52a239
    s32i.n  a6, a12, 40
    l32i.n  a11, a12, 60
    movi    a13, 0xfffffeff
    or      a11, a11, a5
    and     a11, a11, a13
    s32i.n  a11, a12, 60
    memw
    s32i    a4, a2, 0x234
    memw
    l32i    a9, a2, 0x234
.Lb_52a239:
    l32i.n  a13, a12, 56
    movi    a14, 104
    addi.n  a13, a13, 1
    s32i.n  a13, a12, 56
    bne     a13, a14, .Lb_52a26f
    L32R    a7, lit_5031e8
    l32i    a8, a7, 124
    callx8  a8
    memw
    s32i    a5, a2, 0x234
    memw
    l32i    a12, a2, 0x234
    l32i.n  a11, a3, 0
    l32i    a8, a7, 128
    l32i    a9, a11, 216
    s32i.n  a6, a11, 56
    or      a9, a9, a5
    s32i    a9, a11, 216
    callx8  a8
    l32i.n  a12, a3, 0
.Lb_52a26f:
    l32i.n  a14, a12, 60
    movi.n  a15, 64
    or      a14, a14, a15
    s32i.n  a14, a12, 60
    memw
    s32i    a4, a2, 0x234
    memw
    l32i    a13, a2, 0x234
.Lb_52a284:
    movi.n  a2, 1
    retw.n
.Lb_52a288:
    retw.n
    .size btcoex_sco_lftimer3_isr, . - btcoex_sco_lftimer3_isr

# ---- btcoex_sco_compute_timing  (code 0x92a28c, data view 0x52a28c, 116 bytes)  found by: call
#      module -; name confidence medium; str:Its 2-EV3 pkt; callers=3
    .section .text.o52a28c, "ax", @progbits
    .balign 4
    .global btcoex_sco_compute_timing
    .type btcoex_sco_compute_timing, @function
btcoex_sco_compute_timing:
    entry   a1, 32
    L32R    a11, lit_504098
    L32R    a4, lit_504058
    L32R    a10, lit_504094
    l32i.n  a4, a4, 0
    mull    a10, a2, a10
    call8   lib_divsi3
    mov.n   a11, a10
    s32i    a11, a4, 64
    L32R    a10, lit_50409c
    L32R    a11, lit_504098
    mull    a10, a2, a10
    call8   lib_divsi3
    s32i    a10, a4, 68
    L32R    a11, lit_50409c
    add.n   a10, a2, a3
    mull    a10, a10, a11
    L32R    a11, lit_504098
    call8   lib_divsi3
    mov.n   a11, a10
    s32i    a11, a4, 72
    L32R    a10, lit_5040a0
    L32R    a11, lit_504098
    mull    a10, a3, a10
    call8   lib_divsi3
    s32i    a10, a4, 76
    bnei    a3, 10, .Lb_52a2f4
    bnei    a2, 2, .Lb_52a2f4
    movi    a10, 0x200
    L32R    a8, lit_5031e8
    l32i.n  a9, a4, 60
    l32i    a8, a8, 0x104
    or      a9, a9, a10
    s32i.n  a9, a4, 60
    L32R    a10, lit_5040a4
    callx8  a8
    retw.n
.Lb_52a2f4:
    l32i.n  a11, a4, 60
    movi    a12, 0xfffffdff
    and     a11, a11, a12
    s32i.n  a11, a4, 60
    retw.n
    .size btcoex_sco_compute_timing, . - btcoex_sco_compute_timing

# ---- btcoex_sco_coex_on  (code 0x92a300, data view 0x52a300, 154 bytes)  found by: call
#      module -; name confidence medium; str:Sco coex on ; callers=3
    .section .text.o52a300, "ax", @progbits
    .balign 4
    .global btcoex_sco_coex_on
    .type btcoex_sco_coex_on, @function
btcoex_sco_coex_on:
    entry   a1, 32
    movi    a12, -65
    movi.n  a13, -17
    L32R    a4, lit_504058
    movi.n  a3, 0
    l32i.n  a9, a4, 0
    movi.n  a15, 10
    s32i    a15, a9, 80
    l8ui    a10, a9, 88
    l8ui    a11, a9, 89
    s32i    a3, a9, 224
    s32i.n  a3, a9, 60
    s32i.n  a3, a9, 20
    s32i.n  a3, a9, 24
    s32i.n  a3, a9, 28
    s32i.n  a3, a9, 32
    s32i.n  a3, a9, 40
    s32i.n  a3, a9, 44
    l32i    a8, a9, 216
    l32i.n  a14, a9, 8
    s32i.n  a14, a9, 4
    and     a8, a8, a13
    and     a8, a8, a12
    s32i    a8, a9, 216
    l32i    a3, a9, 0x118
    call8   btcoex_sco_compute_timing
    movi    a5, 0x144
    L32R    a2, lit_5031e8
    l32i.n  a10, a4, 0
    l32i    a8, a2, 0x138
    add.n   a10, a10, a5
    callx8  a8
    movi.n  a12, 1
    l32i    a8, a2, 0x134
    l32i.n  a10, a4, 0
    addmi   a11, a3, 0x1000
    l32i.n  a11, a11, 4
    add.n   a10, a10, a5
    l16ui   a11, a11, 32
    callx8  a8
    l32i    a8, a2, 0x104
    L32R    a10, lit_5040a8
    callx8  a8
    mov.n   a12, a3
    movi.n  a10, 21
    L32R    a11, lit_5040ac
    l32i.n  a13, a4, 0
    l32i    a8, a2, 100
    l32i    a9, a13, 216
    movi.n  a14, 2
    or      a9, a9, a14
    s32i    a9, a13, 216
    callx8  a8
    movi.n  a10, 21
    L32R    a11, lit_5040b0
    l32i    a8, a2, 108
    movi.n  a12, 0
    callx8  a8
    call8   btcoex_sco_protect_start
    retw.n
    .size btcoex_sco_coex_on, . - btcoex_sco_coex_on

# ---- btcoex_bt_scan_coex  (code 0x92a39c, data view 0x52a39c, 457 bytes)  found by: call
#      module -; name confidence medium; str:I w; callers=3
    .section .text.o52a39c, "ax", @progbits
    .balign 4
    .global btcoex_bt_scan_coex
    .type btcoex_bt_scan_coex, @function
btcoex_bt_scan_coex:
    entry   a1, 32
    movi.n  a5, 2
    movi.n  a9, 1
    movi.n  a6, 0
    L32R    a4, lit_5031e8
    L32R    a7, lit_5032a4
    L32R    a2, lit_504058
    addi    a8, a3, -2
    l32i.n  a13, a2, 0
    L32R    a3, lit_503288
    l32i    a11, a13, 220
    bnez    a8, .Lb_52a4b4
    or      a12, a11, a9
    l32i    a10, a13, 216
    s32i    a12, a13, 220
    bbci    a10, 10, .Lb_52a3cf
    movi.n  a10, 3
    mov.n   a11, a6
    call8   btcoex_acl_coex_set
.Lb_52a3cf:
    call8   btcoex_hold_cancel
    call8   btcoex_clear_bmiss_state
    memw
    s32i    a6, a3, 0x280
    memw
    l32i    a12, a3, 0x280
    memw
    s32i    a6, a3, 0x284
    memw
    l32i    a11, a3, 0x284
    memw
    s32i    a6, a3, 0x270
    memw
    l32i    a10, a3, 0x270
    memw
    s32i    a6, a3, 0x274
    movi    a15, 0xfffffbff
    movi.n  a9, 0
    memw
    l32i.n  a13, a2, 0
    l32i    a8, a3, 0x274
    l32i    a14, a13, 220
    l32i    a9, a13, 0x21c
    and     a14, a14, a15
    s32i    a14, a13, 220
    bnez.n  a9, .Lb_52a44c
    movi.n  a10, 2
    movi.n  a11, 5
    call8   pm_set_powermode
    l32i.n  a13, a2, 0
    l32i    a9, a13, 220
    movi    a10, 0x100
    or      a9, a9, a10
    s32i    a9, a13, 220
    memw
    l32i    a15, a3, 0x2c4
    s32i    a15, a13, 0x110
    movi.n  a8, 1
    or      a15, a15, a8
    memw
    s32i    a15, a3, 0x2c4
    memw
    l32i    a9, a13, 0x21c
    l32i    a14, a3, 0x2c4
.Lb_52a44c:
    addi.n  a14, a9, 1
    l32i    a12, a13, 216
    s32i    a14, a13, 0x21c
    extui   a11, a12, 0, 1
    bnez    a11, .Lb_52a563
    movi.n  a10, 3
    movi.n  a11, 5
    movi.n  a15, 1
    or      a15, a12, a15
    s32i    a15, a13, 216
    call8   pm_set_powermode
    addi    a8, a10, -24
    bnez    a8, .Lb_52a563
    movi    a11, -171
    movi    a14, 0x200
    l32i.n  a13, a2, 0
    L32R    a8, lit_50328c
    l32i    a10, a13, 200
    l32i    a12, a13, 204
    l32i    a9, a13, 220
    l32i.n  a8, a8, 0
    or      a9, a9, a14
    l32i    a8, a8, 184
    s32i    a9, a13, 220
    callx8  a8
    memw
    s32i    a6, a7, 0x22c
    memw
    l32i    a10, a7, 0x22c
    memw
    s32i    a5, a7, 0x210
    L32R    a10, lit_5040b4
    memw
    l32i    a8, a4, 0x104
    l32i    a9, a7, 0x210
    callx8  a8
    retw.n
.Lb_52a4b4:
    l32i    a12, a13, 216
    movi    a8, 0xfffffdff
    movi.n  a14, -2
    and     a15, a11, a14
    and     a15, a15, a8
    s32i    a15, a13, 220
    bbci    a12, 0, .Lb_52a4d7
    movi.n  a10, 4
    movi.n  a11, 5
    and     a9, a12, a14
    s32i    a9, a13, 216
    call8   pm_set_powermode
    l32i.n  a13, a2, 0
.Lb_52a4d7:
    l32i    a10, a13, 0x21c
    addi.n  a10, a10, -1
    s32i    a10, a13, 0x21c
    bnez.n  a10, .Lb_52a505
    movi.n  a10, 1
    movi.n  a11, 5
    call8   pm_set_powermode
    l32i.n  a13, a2, 0
    l32i    a14, a13, 220
    movi    a15, 0xfffffeff
    and     a14, a14, a15
    s32i    a14, a13, 220
    l32i    a12, a13, 0x110
    memw
    s32i    a12, a3, 0x2c4
    memw
    l32i    a11, a3, 0x2c4
.Lb_52a505:
    l32i    a8, a13, 216
    l32i    a9, a13, 212
    bbsi    a8, 3, .Lb_52a53e
    bnez.n  a9, .Lb_52a53e
    L32R    a8, lit_50328c
    l32i    a10, a13, 200
    l32i.n  a8, a8, 0
    l32i    a12, a13, 204
    l32i    a8, a8, 184
    L32R    a11, lit_504060
    callx8  a8
    memw
    s32i    a6, a7, 0x22c
    memw
    l32i    a10, a7, 0x22c
    memw
    s32i    a5, a7, 0x210
    memw
    l32i    a9, a7, 0x210
    l32i.n  a13, a2, 0
.Lb_52a53e:
    movi    a3, 0x1e4
    l32i    a8, a4, 0x138
    add.n   a10, a13, a3
    callx8  a8
    L32R    a11, lit_5040b8
    movi.n  a12, 0
    l32i.n  a10, a2, 0
    l32i    a8, a4, 0x134
    add.n   a10, a10, a3
    callx8  a8
    l32i.n  a12, a2, 0
    l32i    a11, a12, 220
    or      a11, a11, a5
    s32i    a11, a12, 220
.Lb_52a563:
    retw.n
    .size btcoex_bt_scan_coex, . - btcoex_bt_scan_coex

# ---- btcoex_sco_coex  (code 0x92a568, data view 0x52a568, 649 bytes)  found by: call
#      module -; name confidence medium; str:SCO OFF; callers=5
    .section .text.o52a568, "ax", @progbits
    .balign 4
    .global btcoex_sco_coex
    .type btcoex_sco_coex, @function
btcoex_sco_coex:
    entry   a1, 32
    movi.n  a6, 0
    L32R    a4, lit_504058
    L32R    a5, lit_503288
    L32R    a7, lit_5032a4
    mov.n   a12, a3
    L32R    a3, lit_50328c
    bnei    a12, 2, .Lb_52a594
    l32i.n  a13, a4, 0
    movi    a9, 0x200
    l32i    a8, a13, 236
    l32i    a12, a13, 216
    beqz    a8, .Lb_52a698
    or      a10, a12, a9
    s32i    a10, a13, 216
    retw.n
.Lb_52a594:
    addi    a13, a12, -3
    bnez    a13, .Lb_52a696
    L32R    a3, lit_5031e8
    l32i    a8, a3, 0x104
    L32R    a10, lit_5040bc
    callx8  a8
    l32i.n  a13, a4, 0
    l32i    a12, a13, 216
    extui   a9, a12, 1, 1
    beqz    a9, .Lb_52a696
    movi.n  a15, -25
    l32i.n  a14, a13, 60
    l32i    a8, a3, 0x138
    movi.n  a11, -3
    movi    a10, 0x144
    add.n   a10, a13, a10
    and     a11, a12, a11
    s32i    a11, a13, 216
    and     a14, a14, a15
    s32i.n  a14, a13, 60
    callx8  a8
    movi    a11, 0x130
    l32i.n  a10, a4, 0
    l32i    a8, a3, 0x138
    add.n   a10, a10, a11
    callx8  a8
    l32i.n  a12, a4, 0
    s32i    a6, a12, 224
    call8   btcoex_sco_stop_lftimer3
    movi.n  a10, 0
    call8   btcoex_limit_rates
    l32i.n  a13, a4, 0
    l32i    a12, a13, 216
    bbci    a12, 0, .Lb_52a603
    movi.n  a10, 4
    movi.n  a11, 5
    movi.n  a14, -2
    and     a14, a12, a14
    s32i    a14, a13, 216
    call8   pm_set_powermode
    l32i.n  a13, a4, 0
    l32i    a12, a13, 216
.Lb_52a603:
    extui   a15, a12, 3, 1
    bnez    a15, .Lb_52a680
    l32i    a8, a13, 212
    bnez    a8, .Lb_52a680
    L32R    a8, lit_50328c
    l32i    a10, a13, 200
    l32i.n  a8, a8, 0
    l32i    a12, a13, 204
    l32i    a8, a8, 184
    L32R    a11, lit_504060
    callx8  a8
    memw
    s32i    a6, a7, 0x22c
    movi.n  a13, 2
    memw
    l32i    a14, a7, 0x22c
    memw
    s32i    a13, a7, 0x210
    movi    a11, 0x11c
    memw
    l32i    a12, a7, 0x210
    l32i.n  a10, a4, 0
    l32i    a8, a3, 0x138
    add.n   a10, a10, a11
    callx8  a8
    l32i.n  a13, a4, 0
    l32i    a15, a13, 220
    bbci    a15, 8, .Lb_52a680
    l32i    a8, a13, 0x21c
    addi.n  a8, a8, -1
    s32i    a8, a13, 0x21c
    bnez.n  a8, .Lb_52a680
    movi.n  a10, 1
    movi.n  a11, 5
    call8   pm_set_powermode
    l32i.n  a10, a4, 0
    l32i    a11, a10, 220
    movi    a12, 0xfffffeff
    and     a11, a11, a12
    s32i    a11, a10, 220
    l32i    a10, a10, 0x110
    memw
    s32i    a10, a5, 0x2c4
    memw
    l32i    a9, a5, 0x2c4
.Lb_52a680:
    addmi   a11, a2, 0x1000
    l32i.n  a11, a11, 4
    beqz.n  a11, .Lb_52a68e
    mov.n   a10, a2
    movi.n  a12, 0
    call8   wlan_beacon_timers_config
.Lb_52a68e:
    l32i    a8, a3, 112
    movi.n  a10, 21
    callx8  a8
.Lb_52a696:
    retw.n
.Lb_52a698:
    bbsi    a12, 1, .Lb_52a696
    l32i    a9, a13, 220
    L32R    a2, lit_50329c
    bbsi    a9, 11, .Lb_52a696
    bbci    a12, 10, .Lb_52a6ae
    movi.n  a10, 3
    mov.n   a11, a6
    call8   btcoex_acl_coex_set
.Lb_52a6ae:
    call8   btcoex_hold_cancel
    l32i.n  a13, a4, 0
    l32i    a8, a13, 220
    movi    a9, 0xfffffbff
    and     a8, a8, a9
    s32i    a8, a13, 220
    memw
    s32i    a6, a5, 0x280
    memw
    l32i    a15, a5, 0x280
    memw
    s32i    a6, a5, 0x284
    memw
    l32i    a14, a5, 0x284
    memw
    s32i    a6, a5, 0x270
    memw
    l32i    a12, a5, 0x270
    memw
    s32i    a6, a5, 0x274
    memw
    l32i    a10, a13, 216
    l32i    a11, a5, 0x274
    bbci    a10, 2, .Lb_52a704
    L32R    a11, lit_50344c
    L32R    a10, lit_5040c0
    memw
    l32i    a10, a10, 116
    memw
.Lb_52a704:
    l32i    a11, a13, 0x21c
    bnez.n  a11, .Lb_52a73b
    movi.n  a10, 2
    movi.n  a11, 5
    call8   pm_set_powermode
    l32i.n  a13, a4, 0
    l32i    a8, a13, 220
    movi    a9, 0x100
    or      a8, a8, a9
    s32i    a8, a13, 220
    memw
    l32i    a14, a5, 0x2c4
    s32i    a14, a13, 0x110
    movi.n  a15, 1
    or      a14, a14, a15
    memw
    s32i    a14, a5, 0x2c4
    memw
    l32i    a11, a13, 0x21c
    l32i    a12, a5, 0x2c4
.Lb_52a73b:
    addi.n  a10, a11, 1
    s32i    a10, a13, 0x21c
    movi.n  a10, 1
    call8   btcoex_limit_rates
    l32i.n  a13, a4, 0
    movi    a14, 0x220
    l32i    a12, a13, 216
    l32i    a9, a13, 220
    bbsi    a12, 0, .Lb_52a7a6
    movi.n  a11, 1
    movi.n  a10, 3
    or      a11, a12, a11
    s32i    a11, a13, 216
    movi.n  a11, 5
    call8   pm_set_powermode
    addi    a12, a10, -24
    bnez    a12, .Lb_52a7ec
    movi    a11, -171
    movi    a14, 0x200
    l32i.n  a13, a4, 0
    l32i.n  a8, a3, 0
    l32i    a10, a13, 200
    l32i    a12, a13, 204
    l32i    a9, a13, 220
    l32i    a8, a8, 184
    or      a9, a9, a14
    or      a9, a9, a2
    s32i    a9, a13, 220
    callx8  a8
    memw
    s32i    a6, a7, 0x22c
    movi.n  a10, 2
    memw
    l32i    a11, a7, 0x22c
    memw
    s32i    a10, a7, 0x210
    memw
    l32i    a9, a7, 0x210
    retw.n
.Lb_52a7a6:
    and     a12, a9, a14
    sub     a12, a12, a14
    bnez    a12, .Lb_52a696
    l32i    a15, a13, 0x21c
    movi    a8, -33
    and     a8, a9, a8
    addi.n  a15, a15, -1
    or      a8, a8, a2
    s32i    a8, a13, 220
    s32i    a15, a13, 0x21c
    bnez    a15, .Lb_52a696
    movi.n  a10, 1
    movi.n  a11, 5
    call8   pm_set_powermode
    l32i.n  a10, a4, 0
    l32i    a11, a10, 220
    movi    a12, 0xfffffeff
    and     a11, a11, a12
    s32i    a11, a10, 220
    l32i    a10, a10, 0x110
    memw
    s32i    a10, a5, 0x2c4
    memw
    l32i    a9, a5, 0x2c4
    retw.n
.Lb_52a7ec:
    call8   btcoex_sco_coex_on
    retw.n
    .size btcoex_sco_coex, . - btcoex_sco_coex

# ---- btcoex_a2dp_window_timer_cb  (code 0x92a7f4, data view 0x52a7f4, 56 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o52a7f4, "ax", @progbits
    .balign 4
    .global btcoex_a2dp_window_timer_cb
    .type btcoex_a2dp_window_timer_cb, @function
btcoex_a2dp_window_timer_cb:
    entry   a1, 32
    L32R    a2, lit_504058
    l32i.n  a9, a2, 0
    l32i    a8, a9, 216
    bbci    a8, 2, .Lb_52a82a
    l32i    a11, a9, 148
    bnei    a11, 1, .Lb_52a819
    L32R    a14, lit_503778
    L32R    a13, lit_5040c4
    L32R    a12, lit_5040c8
    memw
    l32i.n  a12, a12, 20
    memw
.Lb_52a819:
    L32R    a8, lit_5031e8
    l32i    a8, a8, 88
    callx8  a8
    l32i.n  a9, a2, 0
    s32i    a10, a9, 104
    call8   btcoex_a2dp_window_step
.Lb_52a82a:
    retw.n
    .size btcoex_a2dp_window_timer_cb, . - btcoex_a2dp_window_timer_cb

# ---- btcoex_a2dp_window_step  (code 0x92a82c, data view 0x52a82c, 179 bytes)  found by: call
#      module -; name confidence low; callers=7
    .section .text.o52a82c, "ax", @progbits
    .balign 4
    .global btcoex_a2dp_window_step
    .type btcoex_a2dp_window_step, @function
btcoex_a2dp_window_step:
    entry   a1, 32
    L32R    a7, lit_5031e8
    l32i    a8, a7, 88
    callx8  a8
    L32R    a6, lit_504058
    movi    a15, 128
    l32i    a13, a6, 0
    movi    a5, 2
    l32i    a14, a13, 100
    movi    a3, 0
    extui   a9, a14, 7, 1
    bnez    a9, .Lb_52a8a7
    L32R    a4, lit_50328c
    L32R    a2, lit_5032a4
    l32i    a12, a13, 104
    l32i    a11, a13, 108
    sub     a12, a10, a12
    bltu    a11, a12, .Lb_52a8a9
    l32i    a8, a13, 216
    bbsi    a8, 11, .Lb_52a8a9
    mov.n   a10, a3
    movi.n  a11, 1
    call8   btcoex_send_pspoll
    bnez.n  a10, .Lb_52a8a7
    l32i    a8, a7, 88
    callx8  a8
    movi    a11, -171
    l32i.n  a12, a6, 0
    l32i.n  a8, a4, 0
    s32i    a10, a12, 0x20c
    l32i    a10, a12, 200
    l32i    a8, a8, 184
    l32i    a12, a12, 204
    callx8  a8
    memw
    s32i    a3, a2, 0x22c
    memw
    l32i    a14, a2, 0x22c
    memw
    s32i    a5, a2, 0x210
    memw
    l32i    a13, a2, 0x210
    retw.n
.Lb_52a8a7:
    retw.n
.Lb_52a8a9:
    l32i    a10, a13, 200
    l32i    a12, a13, 204
    L32R    a11, lit_504060
    l32i.n  a8, a4, 0
    movi.n  a9, -3
    and     a9, a14, a9
    or      a9, a9, a15
    l32i    a8, a8, 184
    s32i    a9, a13, 100
    callx8  a8
    memw
    s32i    a3, a2, 0x22c
    memw
    l32i    a11, a2, 0x22c
    memw
    s32i    a5, a2, 0x210
    memw
    l32i    a10, a2, 0x210
    retw.n
    .size btcoex_a2dp_window_step, . - btcoex_a2dp_window_step

# ---- btcoex_a2dp_coex_on  (code 0x92a8e0, data view 0x52a8e0, 169 bytes)  found by: call
#      module -; name confidence medium; str:a2dp coex on; callers=3
    .section .text.o52a8e0, "ax", @progbits
    .balign 4
    .global btcoex_a2dp_coex_on
    .type btcoex_a2dp_coex_on, @function
btcoex_a2dp_coex_on:
    entry   a1, 32
    movi    a5, 0x130
    L32R    a2, lit_504058
    L32R    a3, lit_5031e8
    l32i.n  a10, a2, 0
    l32i    a8, a3, 0x138
    l32i    a4, a10, 0x118
    add.n   a10, a10, a5
    callx8  a8
    movi    a11, 0x1f4
    movi.n  a12, 0
    l32i.n  a10, a2, 0
    l32i    a8, a3, 0x134
    add.n   a10, a10, a5
    callx8  a8
    movi    a5, 0x144
    l32i.n  a10, a2, 0
    l32i    a8, a3, 0x138
    add.n   a10, a10, a5
    callx8  a8
    movi.n  a12, 1
    l32i    a8, a3, 0x134
    l32i.n  a10, a2, 0
    addmi   a11, a4, 0x1000
    l32i.n  a11, a11, 4
    add.n   a10, a10, a5
    l16ui   a11, a11, 32
    callx8  a8
    movi.n  a10, 20
    L32R    a11, lit_5040cc
    l32i.n  a9, a2, 0
    movi.n  a12, 0
    l32i    a8, a3, 100
    s32i    a12, a9, 100
    callx8  a8
    l32i.n  a10, a2, 0
    L32R    a13, lit_50345c
    l32i    a10, a10, 216
    L32R    a12, lit_50379c
    bbci    a10, 1, .Lb_52a954
    L32R    a11, lit_5040d0
    memw
    l32i.n  a11, a11, 0
    memw
.Lb_52a954:
    l32i    a8, a3, 0x104
    L32R    a10, lit_5040d4
    callx8  a8
    movi.n  a15, 1
    l32i.n  a12, a2, 0
    movi.n  a13, 4
    l32i    a11, a12, 216
    l32i    a14, a12, 100
    or      a11, a11, a13
    or      a14, a14, a15
    s32i    a14, a12, 100
    s32i    a11, a12, 216
    L32R    a9, lit_5032a4
    movi    a10, 128
    memw
    s32i    a10, a9, 0x234
    memw
    l32i    a9, a9, 0x234
    retw.n
    .size btcoex_a2dp_coex_on, . - btcoex_a2dp_coex_on

# ---- btcoex_a2dp_coex  (code 0x92a98c, data view 0x52a98c, 506 bytes)  found by: call
#      module -; name confidence medium; str:a2dp coex off; callers=3
    .section .text.o52a98c, "ax", @progbits
    .balign 4
    .global btcoex_a2dp_coex
    .type btcoex_a2dp_coex, @function
btcoex_a2dp_coex:
    entry   a1, 32
    movi.n  a7, 1
    movi.n  a6, 0
    L32R    a4, lit_504058
    L32R    a5, lit_503288
    addi    a8, a3, -2
    bnez    a8, .Lb_52aaa1
    l32i.n  a12, a4, 0
    movi.n  a2, 16
    l32i    a9, a12, 216
    l32i    a11, a12, 220
    extui   a10, a9, 2, 1
    bnez    a10, .Lb_52ab3b
    extui   a11, a11, 4, 1
    bnez    a11, .Lb_52ab3b
    bbci    a9, 10, .Lb_52a9bf
    movi.n  a10, 3
    mov.n   a11, a6
    call8   btcoex_acl_coex_set
.Lb_52a9bf:
    call8   btcoex_hold_cancel
    movi.n  a10, 1
    call8   btcoex_limit_rates
    l32i.n  a12, a4, 0
    l32i    a10, a12, 220
    movi    a11, 0xfffffbff
    and     a10, a10, a11
    s32i    a10, a12, 220
    memw
    s32i    a6, a5, 0x280
    memw
    l32i    a9, a5, 0x280
    memw
    s32i    a6, a5, 0x284
    memw
    l32i    a8, a5, 0x284
    memw
    s32i    a6, a5, 0x270
    memw
    l32i    a15, a5, 0x270
    memw
    s32i    a6, a5, 0x274
    movi.n  a14, 0
    memw
    l32i    a10, a12, 0x21c
    l32i    a13, a5, 0x274
    bnez.n  a10, .Lb_52aa3c
    movi.n  a10, 2
    movi.n  a11, 5
    call8   pm_set_powermode
    l32i.n  a12, a4, 0
    l32i    a15, a12, 220
    movi    a8, 0x100
    or      a15, a15, a8
    s32i    a15, a12, 220
    memw
    l32i    a14, a5, 0x2c4
    s32i    a14, a12, 0x110
    or      a14, a14, a7
    memw
    s32i    a14, a5, 0x2c4
    memw
    l32i    a10, a12, 0x21c
    l32i    a13, a5, 0x2c4
.Lb_52aa3c:
    addi.n  a11, a10, 1
    l32i    a13, a12, 216
    s32i    a11, a12, 0x21c
    extui   a9, a13, 0, 1
    bnez    a9, .Lb_52ab3d
    movi.n  a10, 3
    movi.n  a11, 5
    or      a13, a13, a7
    s32i    a13, a12, 216
    call8   pm_set_powermode
    addi    a14, a10, -24
    bnez    a14, .Lb_52ab81
    movi    a11, -171
    movi    a14, 0x200
    l32i.n  a13, a4, 0
    L32R    a8, lit_50328c
    l32i    a10, a13, 200
    l32i    a12, a13, 204
    l32i.n  a8, a8, 0
    l32i    a9, a13, 220
    l32i    a8, a8, 184
    or      a9, a9, a14
    or      a9, a9, a2
    s32i    a9, a13, 220
    callx8  a8
    L32R    a9, lit_5032a4
    memw
    s32i    a6, a9, 0x22c
    movi.n  a10, 2
    memw
    l32i    a11, a9, 0x22c
    memw
    s32i    a10, a9, 0x210
    memw
    l32i    a9, a9, 0x210
    retw.n
.Lb_52aaa1:
    addi    a12, a3, -3
    bnez    a12, .Lb_52ab3b
    l32i    a13, a4, 0
    l32i    a13, a13, 216
    extui   a13, a13, 2, 1
    beqz    a13, .Lb_52ab3b
    L32R    a3, lit_5031e8
    l32i    a8, a3, 0x104
    L32R    a10, lit_5040d8
    callx8  a8
    movi    a12, -5
    movi    a10, 0x144
    l32i    a11, a4, 0
    l32i    a8, a3, 0x138
    s32i    a6, a11, 100
    l32i    a9, a11, 216
    add.n   a10, a11, a10
    and     a9, a9, a12
    s32i    a9, a11, 216
    callx8  a8
    movi    a11, 0x130
    l32i.n  a10, a4, 0
    l32i    a8, a3, 0x138
    add.n   a10, a10, a11
    callx8  a8
    movi    a11, 0x1a8
    l32i.n  a10, a4, 0
    l32i    a8, a3, 0x138
    add.n   a10, a10, a11
    callx8  a8
    movi.n  a10, 0
    call8   btcoex_limit_rates
    l32i.n  a12, a4, 0
    l32i    a13, a12, 216
    bbci    a13, 0, .Lb_52ab12
    movi.n  a10, 4
    movi.n  a11, 5
    movi.n  a14, -2
    and     a13, a13, a14
    s32i    a13, a12, 216
    call8   pm_set_powermode
.Lb_52ab12:
    memw
    s32i    a6, a5, 0x270
    memw
    l32i    a8, a5, 0x270
    memw
    s32i    a6, a5, 0x274
    memw
    l32i    a15, a5, 0x274
    call8   btcoex_a2dp_release
    addmi   a11, a2, 0x1000
    l32i.n  a11, a11, 4
    beqz.n  a11, .Lb_52ab3b
    mov.n   a10, a2
    movi.n  a12, 0
    call8   wlan_beacon_timers_config
.Lb_52ab3b:
    retw.n
.Lb_52ab3d:
    l32i    a11, a12, 220
    movi    a14, 0x220
    and     a13, a11, a14
    bne     a13, a14, .Lb_52ab3b
    s32i    a10, a12, 0x21c
    movi    a15, -33
    and     a15, a11, a15
    or      a15, a15, a2
    s32i    a15, a12, 220
    bnez    a10, .Lb_52ab3b
    movi.n  a10, 1
    movi.n  a11, 5
    call8   pm_set_powermode
    l32i.n  a9, a4, 0
    l32i    a10, a9, 220
    movi    a11, 0xfffffeff
    and     a10, a10, a11
    s32i    a10, a9, 220
    l32i    a9, a9, 0x110
    memw
    s32i    a9, a5, 0x2c4
    memw
    l32i    a8, a5, 0x2c4
    retw.n
.Lb_52ab81:
    call8   btcoex_a2dp_coex_on
    retw.n
    .size btcoex_a2dp_coex, . - btcoex_a2dp_coex

# ---- btcoex_a2dp_release  (code 0x92ab88, data view 0x52ab88, 194 bytes)  found by: call
#      module -; name confidence low; callers=6
    .section .text.o52ab88, "ax", @progbits
    .balign 4
    .global btcoex_a2dp_release
    .type btcoex_a2dp_release, @function
btcoex_a2dp_release:
    entry   a1, 32
    L32R    a2, lit_504058
    movi.n  a3, 2
    l32i.n  a13, a2, 0
    L32R    a10, lit_5033c4
    l32i    a9, a13, 216
    L32R    a8, lit_5040dc
    bbci    a9, 1, .Lb_52aba6
    memw
    l32i.n  a8, a8, 0
    memw
.Lb_52aba6:
    bbsi    a9, 3, .Lb_52abae
    l32i    a11, a13, 212
    beqz.n  a11, .Lb_52abbb
.Lb_52abae:
    l32i    a9, a13, 100
    movi.n  a10, 32
    or      a9, a9, a10
.Lb_52abb6:
    s32i    a9, a13, 100
    retw.n
.Lb_52abbb:
    l32i    a11, a13, 220
    bbci    a11, 8, .Lb_52abf2
    l32i    a12, a13, 0x21c
    addi.n  a12, a12, -1
    s32i    a12, a13, 0x21c
    bnez.n  a12, .Lb_52abf2
    movi.n  a10, 1
    movi.n  a11, 5
    call8   pm_set_powermode
    l32i.n  a13, a2, 0
    l32i    a8, a13, 220
    movi    a9, 0xfffffeff
    and     a8, a8, a9
    s32i    a8, a13, 220
    L32R    a14, lit_503288
    l32i    a15, a13, 0x110
    memw
    s32i    a15, a14, 0x2c4
    memw
    l32i    a14, a14, 0x2c4
.Lb_52abf2:
    L32R    a8, lit_50328c
    l32i    a10, a13, 200
    l32i.n  a8, a8, 0
    l32i    a12, a13, 204
    l32i    a8, a8, 184
    L32R    a11, lit_504060
    callx8  a8
    memw
    L32R    a15, lit_5032a4
    movi.n  a14, 0
    s32i    a14, a15, 0x22c
    memw
    l32i    a8, a15, 0x22c
    memw
    s32i    a3, a15, 0x210
    movi.n  a9, -2
    movi    a11, -33
    movi.n  a12, -3
    memw
    l32i.n  a13, a2, 0
    l32i    a15, a15, 0x210
    s32i    a14, a13, 92
    s32i    a14, a13, 116
    l32i    a10, a13, 100
    s32i    a14, a13, 96
    and     a10, a10, a12
    s32i    a10, a13, 100
    and     a10, a10, a11
    and     a9, a10, a9
    s32i    a10, a13, 100
    j       .Lb_52abb6
    .size btcoex_a2dp_release, . - btcoex_a2dp_release

# ---- btcoex_a2dp_window_restart  (code 0x92ac4c, data view 0x52ac4c, 102 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52ac4c, "ax", @progbits
    .balign 4
    .global btcoex_a2dp_window_restart
    .type btcoex_a2dp_window_restart, @function
btcoex_a2dp_window_restart:
    entry   a1, 32
    L32R    a4, lit_504058
    L32R    a12, lit_5033c4
    l32i.n  a11, a4, 0
    L32R    a10, lit_5040e0
    l32i    a8, a11, 216
    L32R    a9, lit_5040e4
    bbci    a8, 1, .Lb_52ac6b
    memw
    l32i.n  a9, a9, 0
    memw
.Lb_52ac6b:
    l32i    a15, a11, 100
    movi.n  a2, 1
    or      a15, a15, a2
    s32i    a15, a11, 100
    movi.n  a12, -3
    L32R    a13, lit_5032a4
    movi    a14, 128
    memw
    s32i    a14, a13, 0x234
    L32R    a3, lit_5031e8
    movi    a2, 0x130
    add.n   a10, a11, a2
    memw
    l32i    a8, a3, 0x138
    l32i    a9, a11, 100
    l32i    a13, a13, 0x234
    and     a9, a9, a12
    s32i    a9, a11, 100
    callx8  a8
    movi    a11, 0x1f4
    movi.n  a12, 0
    l32i.n  a10, a4, 0
    l32i    a8, a3, 0x134
    add.n   a10, a10, a2
    callx8  a8
    retw.n
    .size btcoex_a2dp_window_restart, . - btcoex_a2dp_window_restart

# ---- btcoex_send_pspoll  (code 0x92acb4, data view 0x52acb4, 157 bytes)  found by: call
#      module -; name confidence low; callers=11
    .section .text.o52acb4, "ax", @progbits
    .balign 4
    .global btcoex_send_pspoll
    .type btcoex_send_pspoll, @function
btcoex_send_pspoll:
    entry   a1, 32
    L32R    a5, lit_504058
    l32i.n  a4, a5, 0
    l32i    a8, a4, 212
    l32i    a4, a4, 0x118
    beqz    a8, .Lb_52ad20
    mov.n   a10, a4
    movi.n  a11, 16
    call8   txrx_tx_reap_queue
.Lb_52accc:
    movi.n  a2, -1
    retw.n
.Lb_52acd0:
    bbsi    a9, 11, .Lb_52accc
    L32R    a6, lit_5031e8
    bbci    a9, 2, .Lb_52ace4
    l32i    a8, a6, 88
    callx8  a8
    l32i.n  a9, a5, 0
    s32i    a10, a9, 0x20c
.Lb_52ace4:
    mov.n   a10, a4
    movi.n  a11, 4
    L32R    a14, lit_5037d0
    L32R    a15, lit_503340
    movi.n  a12, 0
    mov.n   a13, a12
    movnez  a13, a15, a3
    moveqz  a12, a14, a2
    or      a12, a12, a13
    movi.n  a13, 1
    call8   txrx_send_pspoll
    bnez    a10, .Lb_52accc
    movi.n  a11, 15
    movi.n  a12, 0
    l32i    a8, a6, 0x134
    l32i.n  a13, a5, 0
    movi    a10, 0x1f8
    l32i    a9, a13, 212
    add.n   a10, a13, a10
    addi.n  a9, a9, 1
    s32i    a9, a13, 212
    callx8  a8
    movi.n  a2, 0
    retw.n
.Lb_52ad20:
    call8   cm_get_state_flags
    bbci    a10, 1, .Lb_52accc
    l32i.n  a10, a5, 0
    l32i    a9, a10, 216
    extui   a12, a9, 3, 1
    bnez    a12, .Lb_52accc
    extui   a13, a9, 8, 1
    beqz    a13, .Lb_52acd0
    l32i    a14, a10, 0x100
    addi    a14, a14, -3
    bnez    a14, .Lb_52accc
    L32R    a15, lit_5039f8
    L32R    a8, lit_5040e8
    memw
    l32i.n  a8, a8, 0
    memw
    j       .Lb_52accc
    .size btcoex_send_pspoll, . - btcoex_send_pspoll

# ---- btcoex_pspoll_timeout_cb  (code 0x92ad54, data view 0x52ad54, 53 bytes)  found by: pointer in data
    .section .text.o52ad54, "ax", @progbits
    .balign 4
    .global btcoex_pspoll_timeout_cb
    .type btcoex_pspoll_timeout_cb, @function
btcoex_pspoll_timeout_cb:
    entry   a1, 32
    L32R    a3, lit_504058
    l32i.n  a2, a3, 0
    l32i    a8, a2, 212
    l32i    a2, a2, 0x118
    bnez.n  a8, .Lb_52ad76
    L32R    a10, lit_5039f8
    L32R    a9, lit_503ddc
    L32R    a8, lit_503de0
    memw
    l32i    a8, a8, 84
    memw
.Lb_52ad76:
    call8   btcoex_set_default_weights
    l32i.n  a11, a3, 0
    l32i    a11, a11, 212
    beqz.n  a11, .Lb_52ad87
    mov.n   a10, a2
    movi.n  a11, 16
    call8   txrx_flush_txqs
.Lb_52ad87:
    retw.n
    .size btcoex_pspoll_timeout_cb, . - btcoex_pspoll_timeout_cb

# ---- btcoex_sco_slot_check  (code 0x92ad8c, data view 0x52ad8c, 213 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o52ad8c, "ax", @progbits
    .balign 4
    .global btcoex_sco_slot_check
    .type btcoex_sco_slot_check, @function
btcoex_sco_slot_check:
    entry   a1, 32
    L32R    a13, lit_504058
    L32R    a10, lit_503288
    movi.n  a4, 0
    s8i     a4, a3, 0
    bnez.n  a2, .Lb_52adc7
    memw
    l32i    a11, a10, 0x26c
    s8i     a11, a3, 0
    l32i.n  a13, a13, 0
    l32i    a10, a13, 76
    l32i    a14, a13, 216
    bgeu    a10, a11, .Lb_52ae1d
    l32i.n  a8, a13, 60
    extui   a8, a8, 8, 1
    beqz    a8, .Lb_52ae1d
    l32i.n  a9, a13, 40
    l32i.n  a12, a13, 20
    addi.n  a9, a9, 1
    addi.n  a12, a12, 1
    s32i.n  a12, a13, 20
    s32i.n  a9, a13, 40
    j       .Lb_52ae1f
.Lb_52adc7:
    bnei    a2, 1, .Lb_52adec
    memw
    l32i    a11, a10, 0x26c
    s8i     a11, a3, 0
    l32i.n  a14, a13, 0
    l32i.n  a12, a14, 52
    l32i.n  a15, a14, 48
    l32i    a14, a14, 76
    ssr     a15
    srl     a14, a14
    mull    a12, a12, a14
    bltu    a11, a12, .Lb_52ae19
.Lb_52ade8:
    movi.n  a2, 1
    retw.n
.Lb_52adec:
    L32R    a8, lit_503a18
    memw
    L32R    a15, lit_5040f0
    L32R    a2, lit_5040ec
    movi.n  a2, 2
    l32i.n  a15, a15, 4
    memw
    retw.n
.Lb_52ae01:
    l32i.n  a9, a13, 52
    movi.n  a12, -17
    l32i.n  a8, a13, 48
    and     a12, a14, a12
    ssr     a8
    srl     a15, a10
    mull    a9, a9, a15
    s32i    a12, a13, 216
    bgeu    a11, a9, .Lb_52ade8
.Lb_52ae19:
    movi.n  a2, 0
    retw.n
.Lb_52ae1d:
    l32i.n  a9, a13, 40
.Lb_52ae1f:
    beqz    a9, .Lb_52ae01
    l32i    a12, a13, 204
    L32R    a11, lit_504060
    L32R    a8, lit_50328c
    movi.n  a10, 16
    l32i.n  a9, a13, 16
    s32i.n  a9, a13, 12
    or      a10, a14, a10
    l32i.n  a8, a8, 0
    s32i    a10, a13, 216
    l32i    a8, a8, 184
    l32i    a10, a13, 200
    callx8  a8
    L32R    a11, lit_5032a4
    memw
    s32i    a4, a11, 0x22c
    movi.n  a2, 2
    memw
    l32i    a12, a11, 0x22c
    memw
    s32i    a2, a11, 0x210
    memw
    l32i    a11, a11, 0x210
    retw.n
    .size btcoex_sco_slot_check, . - btcoex_sco_slot_check

# ---- btcoex_ps_null_done  (code 0x92ae64, data view 0x52ae64, 141 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52ae64, "ax", @progbits
    .balign 4
    .global btcoex_ps_null_done
    .type btcoex_ps_null_done, @function
btcoex_ps_null_done:
    entry   a1, 32
    L32R    a13, lit_504058
    l32i.n  a13, a13, 0
    l32i    a10, a13, 220
    movi    a14, 0xfffffdff
    bbci    a10, 9, .Lb_52ae9b
    and     a10, a10, a14
    s32i    a10, a13, 220
    bbci    a10, 11, .Lb_52ae9d
    L32R    a15, lit_503aa8
    and     a15, a10, a15
    s32i    a15, a13, 220
    call8   btcoex_sco_coex_on
    retw.n
.Lb_52ae8c:
    bbci    a10, 5, .Lb_52ae9b
    movi    a8, -33
    and     a8, a10, a8
    s32i    a8, a13, 220
    call8   btcoex_acl_coex_on
.Lb_52ae9b:
    retw.n
.Lb_52ae9d:
    bbci    a10, 4, .Lb_52aead
    movi.n  a9, -17
    and     a9, a10, a9
    s32i    a9, a13, 220
    call8   btcoex_a2dp_coex_on
    retw.n
.Lb_52aead:
    bbci    a10, 0, .Lb_52ae8c
    l32i    a11, a13, 216
    l32i    a12, a13, 212
    bbsi    a11, 3, .Lb_52ae8c
    bnez    a12, .Lb_52ae8c
    L32R    a8, lit_50328c
    l32i    a10, a13, 200
    l32i.n  a8, a8, 0
    l32i    a12, a13, 204
    l32i    a8, a8, 184
    L32R    a11, lit_504060
    callx8  a8
    memw
    L32R    a9, lit_5032a4
    movi.n  a12, 0
    s32i    a12, a9, 0x22c
    movi.n  a10, 2
    memw
    l32i    a11, a9, 0x22c
    memw
    s32i    a10, a9, 0x210
    memw
    l32i    a9, a9, 0x210
    retw.n
    .size btcoex_ps_null_done, . - btcoex_ps_null_done

# ---- btcoex_wmm_ts_change  (code 0x92aef4, data view 0x52aef4, 168 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o52aef4, "ax", @progbits
    .balign 4
    .global btcoex_wmm_ts_change
    .type btcoex_wmm_ts_change, @function
btcoex_wmm_ts_change:
    entry   a1, 32
    ssl     a2
    L32R    a2, lit_504058
    movi.n  a12, 1
    l32i.n  a11, a2, 0
    sll     a12, a12
    l32i    a13, a11, 236
    l32i    a4, a11, 0x118
    beqz    a3, .Lb_52af66
    movi.n  a3, 2
    or      a15, a12, a13
    l32i    a14, a11, 216
    s32i    a15, a11, 236
    extui   a14, a14, 1, 1
    beqz    a14, .Lb_52af9a
    mov.n   a10, a4
    movi.n  a11, 3
    call8   btcoex_sco_coex
    L32R    a11, lit_50405c
    movi    a14, 0x200
    l32i.n  a13, a2, 0
    L32R    a8, lit_50328c
    l32i    a10, a13, 200
    l32i    a12, a13, 204
    l32i    a9, a13, 216
    l32i.n  a8, a8, 0
    or      a9, a9, a14
    l32i    a8, a8, 184
    s32i    a9, a13, 216
    callx8  a8
    memw
    L32R    a9, lit_5032a4
    movi.n  a11, 0
    s32i    a11, a9, 0x22c
    memw
    l32i    a10, a9, 0x22c
    memw
    s32i    a3, a9, 0x210
    memw
    l32i    a9, a9, 0x210
    retw.n
.Lb_52af66:
    movi.n  a14, -1
    xor     a14, a12, a14
    and     a15, a13, a14
    s32i    a15, a11, 236
    bany    a13, a14, .Lb_52af9a
    l32i    a15, a11, 216
    movi    a8, 0xfffffdff
    and     a15, a15, a8
    s32i    a15, a11, 216
    call8   co_get_cur_channel
    l32i.n  a9, a2, 0
    l32i    a9, a9, 244
    bnei    a9, 3, .Lb_52af9a
    l16ui   a10, a10, 0
    call8   btcoex_channel_check
    beqz.n  a10, .Lb_52af9a
    mov.n   a10, a4
    movi.n  a11, 2
    call8   btcoex_sco_coex
.Lb_52af9a:
    retw.n
    .size btcoex_wmm_ts_change, . - btcoex_wmm_ts_change

# ---- btcoex_tx_frame_hook  (code 0x92af9c, data view 0x52af9c, 207 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52af9c, "ax", @progbits
    .balign 4
    .global btcoex_tx_frame_hook
    .type btcoex_tx_frame_hook, @function
btcoex_tx_frame_hook:
    entry   a1, 32
    L32R    a3, lit_504058
    l32i.n  a12, a2, 16
    l32i.n  a11, a3, 0
    l8ui    a8, a12, 60
    l32i    a9, a11, 216
    l32i    a10, a12, 64
    bbci    a9, 9, .Lb_52afc8
    bbci    a10, 10, .Lb_52afc6
    ssl     a8
    movi.n  a2, 1
    l32i    a13, a11, 232
    sll     a12, a2
    beqz    a13, .Lb_52b025
    beqz    a12, .Lb_52b025
.Lb_52afc6:
    retw.n
.Lb_52afc8:
    bbci    a10, 3, .Lb_52afc6
    movi    a4, 0x130
    L32R    a2, lit_5031e8
    bbci    a9, 2, .Lb_52aff3
    l32i    a9, a11, 220
    bbci    a9, 8, .Lb_52afc6
    l32i    a8, a2, 0x138
    add.n   a10, a11, a4
    callx8  a8
    movi    a11, 0x1f4
    movi.n  a12, 0
    l32i.n  a10, a3, 0
    l32i    a8, a2, 0x134
    add.n   a10, a10, a4
    callx8  a8
    retw.n
.Lb_52aff3:
    bbci    a9, 1, .Lb_52b015
    l32i    a12, a11, 220
    bbci    a12, 8, .Lb_52afc6
    l32i    a8, a2, 0x138
    add.n   a10, a11, a4
    callx8  a8
    movi    a11, 0x1f4
    movi.n  a12, 0
    l32i.n  a10, a3, 0
    l32i    a8, a2, 0x134
    add.n   a10, a10, a4
    callx8  a8
    retw.n
.Lb_52b015:
    bbci    a9, 10, .Lb_52afc6
    l32i    a8, a2, 88
    callx8  a8
    l32i.n  a9, a3, 0
    s32i    a10, a9, 0x218
    retw.n
.Lb_52b025:
    or      a10, a12, a13
    s32i    a10, a11, 232
    extui   a10, a10, 0, 8
    call8   txrx_pause_hw_txq
    l32i.n  a15, a3, 0
    l32i    a8, a15, 216
    movi    a12, 128
    or      a8, a8, a12
    s32i    a8, a15, 216
    L32R    a13, lit_503288
    memw
    l32i    a14, a13, 0x2c4
    s32i    a14, a15, 0x110
    or      a14, a14, a2
    memw
    s32i    a14, a13, 0x2c4
    L32R    a11, lit_5032a4
    memw
    l32i    a13, a13, 0x2c4
    memw
    s32i    a12, a11, 0x234
    memw
    l32i    a11, a11, 0x234
    retw.n
    .size btcoex_tx_frame_hook, . - btcoex_tx_frame_hook

# ---- btcoex_channel_change_hook  (code 0x92b06c, data view 0x52b06c, 141 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52b06c, "ax", @progbits
    .balign 4
    .global btcoex_channel_change_hook
    .type btcoex_channel_change_hook, @function
btcoex_channel_change_hook:
    entry   a1, 32
    L32R    a5, lit_504058
    l32i.n  a8, a5, 0
    l32i    a8, a8, 0x100
    L32R    a9, lit_503be0
    bnei    a8, 3, .Lb_52b0a9
    bnez.n  a2, .Lb_52b0ab
    L32R    a15, lit_503340
    memw
    l32i    a14, a9, 0x310
    memw
    or      a14, a14, a15
    s32i    a14, a9, 0x310
    L32R    a13, lit_5040f4
    L32R    a12, lit_503bd0
    memw
    l32i    a11, a12, 0x320
    memw
    or      a11, a11, a13
    s32i    a11, a12, 0x320
    j       .Lb_52b0bd
.Lb_52b0a9:
    retw.n
.Lb_52b0ab:
    memw
    L32R    a11, lit_503440
    l32i    a8, a9, 0x310
    memw
    and     a8, a8, a11
    s32i    a8, a9, 0x310
.Lb_52b0bd:
    L32R    a4, lit_50406c
    movi.n  a6, 84
    add.n   a4, a3, a4
    extui   a4, a4, 0, 16
    bltu    a6, a4, .Lb_52b0e1
    bnez.n  a2, .Lb_52b0de
    call8   cm_get_state_flags
    bbci    a10, 0, .Lb_52b0de
    l32i.n  a9, a5, 0
    l32i    a9, a9, 0x104
    beqz.n  a9, .Lb_52b0de
    mov.n   a10, a3
    call8   btcoex_antenna_2g
.Lb_52b0de:
    bgeu    a6, a4, .Lb_52b0a9
.Lb_52b0e1:
    bnez    a2, .Lb_52b0a9
    call8   cm_get_state_flags
    bbci    a10, 0, .Lb_52b0a9
    l32i.n  a10, a5, 0
    l32i    a10, a10, 0x104
    beqz    a10, .Lb_52b0a9
    mov.n   a10, a3
    call8   btcoex_antenna_5g
    retw.n
    .size btcoex_channel_change_hook, . - btcoex_channel_change_hook

# ---- btcoex_set_rx_overrun  (code 0x92b5a4, data view 0x52b5a4, 31 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o52b5a4, "ax", @progbits
    .balign 4
    .global btcoex_set_rx_overrun
    .type btcoex_set_rx_overrun, @function
btcoex_set_rx_overrun:
    entry   a1, 32
    L32R    a5, lit_504058
    l32i.n  a5, a5, 0
    L32R    a3, lit_503aa8
    l32i    a4, a5, 216
    L32R    a6, lit_50329c
    and     a3, a4, a3
    or      a4, a4, a6
    moveqz  a4, a3, a2
    s32i    a4, a5, 216
    retw.n
    .size btcoex_set_rx_overrun, . - btcoex_set_rx_overrun

# ---- btcoex_ibss_txq_event  (code 0x92bdbc, data view 0x52bdbc, 103 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o52bdbc, "ax", @progbits
    .balign 4
    .global btcoex_ibss_txq_event
    .type btcoex_ibss_txq_event, @function
btcoex_ibss_txq_event:
    entry   a1, 32
    L32R    a13, lit_504058
    l32i.n  a13, a13, 0
    l32i    a8, a13, 0x100
    movi.n  a4, 2
    beqi    a8, 3, .Lb_52be21
    l32i    a14, a13, 216
    bbci    a14, 1, .Lb_52be21
    l32i    a15, a2, 0x18c
    bnez    a15, .Lb_52be21
    bnei    a3, 1, .Lb_52be1b
    l8ui    a9, a13, 0
    bnei    a9, 2, .Lb_52bde7
    L32R    a11, lit_504060
    j       .Lb_52bded
.Lb_52bde7:
    bnei    a9, 1, .Lb_52be21
    L32R    a11, lit_50405c
.Lb_52bded:
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a10, a13, 200
    l32i    a8, a8, 184
    l32i    a12, a13, 204
    callx8  a8
    memw
    L32R    a9, lit_5032a4
    movi.n  a11, 0
    s32i    a11, a9, 0x22c
    memw
    l32i    a10, a9, 0x22c
    memw
    s32i    a4, a9, 0x210
    memw
    l32i    a9, a9, 0x210
.Lb_52be1b:
    bnei    a3, 2, .Lb_52be21
    call8   btcoex_set_default_weights
.Lb_52be21:
    retw.n
    .size btcoex_ibss_txq_event, . - btcoex_ibss_txq_event
