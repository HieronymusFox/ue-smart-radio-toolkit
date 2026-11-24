# unassigned_51c000.S - functions with no module yet, stock addresses 0x51c000..+0x4000; one section per function (.text.o<stock address>), placed by athwlan.ld

# ---- wmi_cmd_timing  (code 0x91c120, data view 0x51c120, 155 bytes)  found by: pointer in data
    .section .text.o51c120, "ax", @progbits
    .balign 4
    .global wmi_cmd_timing
    .type wmi_cmd_timing, @function
wmi_cmd_timing:
    entry   a1, 32
    mov.n   a11, a4
    mov.n   a12, a5
    extui   a2, a3, 0, 16
    mov.n   a10, a2
    call8   wmi_cmd_params
    L32R    a12, lit_503678
    addi    a8, a2, -11
    beqz    a8, .Lb_51c197
    addi    a9, a2, -15
    beqz    a9, .Lb_51c1a0
    addi    a10, a2, -12
    beqz    a10, .Lb_51c1a9
    addi    a11, a2, -29
    beqz    a11, .Lb_51c1b2
    movi.n  a13, 63
    beq     a2, a13, .Lb_51c167
    movi.n  a14, 65
    beq     a2, a14, .Lb_51c18d
    L32R    a15, lit_503768
    L32R    a8, lit_50344c
    L32R    a9, lit_503764
    memw
    l32i.n  a9, a9, 36
    memw
    retw.n
.Lb_51c167:
    l8ui    a13, a4, 1
    bltui   a5, 2, .Lb_51c17b
    addi.n  a10, a13, 2
    bltu    a5, a10, .Lb_51c17b
    l32i.n  a10, a12, 0
    mov.n   a11, a4
    call8   wmi_cmd_set_appie
    retw.n
.Lb_51c17b:
    mov.n   a11, a5
    L32R    a8, lit_5031e8
    L32R    a10, lit_50376c
    l32i    a8, a8, 0x104
    movi.n  a12, 3
    callx8  a8
    retw.n
.Lb_51c18d:
    l32i.n  a10, a12, 0
    l8ui    a11, a4, 0
    call8   wmi_cmd_set_wsc_status
    retw.n
.Lb_51c197:
    l32i.n  a10, a12, 0
    mov.n   a11, a4
    call8   wmi_cmd_set_listen_int
    retw.n
.Lb_51c1a0:
    l32i.n  a10, a12, 0
    mov.n   a11, a4
    call8   wmi_cmd_set_beacon_int
    retw.n
.Lb_51c1a9:
    l32i.n  a10, a12, 0
    mov.n   a11, a4
    call8   wmi_cmd_set_bmiss_time
    retw.n
.Lb_51c1b2:
    l32i.n  a10, a12, 0
    mov.n   a11, a4
    call8   wmi_cmd_set_assoc_info
    retw.n
    .size wmi_cmd_timing, . - wmi_cmd_timing

# ---- wmi_get_pmkid_list  (code 0x91c2b8, data view 0x51c2b8, 101 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51c2b8, "ax", @progbits
    .balign 4
    .global wmi_get_pmkid_list
    .type wmi_get_pmkid_list, @function
wmi_get_pmkid_list:
    entry   a1, 32
    movi.n  a11, 0
    l32i.n  a10, a2, 0
    call8   wlan_pmkid_count
    mov.n   a5, a10
    movi.n  a4, 26
    L32R    a6, lit_5031e8
    movi.n  a9, 22
    mull    a9, a10, a9
    l32i    a8, a6, 0x24c
    addi.n  a9, a9, 4
    movnez  a4, a9, a10
    mov.n   a11, a4
    movi.n  a10, 3
    callx8  a8
    mov.n   a3, a10
    bnez.n  a10, .Lb_51c2f2
    L32R    a13, lit_50378c
    L32R    a14, lit_503778
    L32R    a12, lit_503790
    memw
    l32i.n  a12, a12, 0
    memw
.Lb_51c2f2:
    srli    a15, a5, 8
    l32i.n  a11, a3, 16
    l32i.n  a10, a2, 0
    s8i     a5, a11, 0
    s8i     a15, a11, 1
    srli    a15, a15, 8
    s8i     a15, a11, 2
    srli    a8, a15, 8
    s8i     a8, a11, 3
    call8   wlan_pmkid_get_list
    mov.n   a10, a3
    mov.n   a12, a4
    l32i    a8, a6, 0x250
    L32R    a11, lit_503794
    callx8  a8
    retw.n
    .size wmi_get_pmkid_list, . - wmi_get_pmkid_list

# ---- wmi_cmd_register_handlers  (code 0x91c3c0, data view 0x51c3c0, 87 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51c3c0, "ax", @progbits
    .balign 4
    .global wmi_cmd_register_handlers
    .type wmi_cmd_register_handlers, @function
wmi_cmd_register_handlers:
    entry   a1, 32
    L32R    a2, lit_5031e8
    L32R    a3, lit_5037a8
    l32i    a8, a2, 0x248
    mov.n   a10, a3
    callx8  a8
    l32i    a8, a2, 0x248
    L32R    a10, lit_5037ac
    callx8  a8
    l32i    a8, a2, 0x248
    L32R    a10, lit_5037b0
    callx8  a8
    l32i    a8, a2, 0x248
    L32R    a10, lit_5037b4
    callx8  a8
    l32i    a8, a2, 0x248
    L32R    a10, lit_5037b8
    callx8  a8
    l32i    a8, a2, 0x248
    L32R    a10, lit_5037bc
    callx8  a8
    l32i    a8, a2, 0x248
    L32R    a10, lit_5037c0
    callx8  a8
    l32i    a8, a2, 0x248
    L32R    a10, lit_5037c4
    callx8  a8
    L32R    a9, lit_503678
    s32i.n  a9, a3, 20
    retw.n
    .size wmi_cmd_register_handlers, . - wmi_cmd_register_handlers

# ---- wmi_data_service_ptr_set  (code 0x91c418, data view 0x51c418, 19 bytes)
#      module -; name confidence low; callers=1
    .section .text.o51c418, "ax", @progbits
    .balign 4
    .global wmi_data_service_ptr_set
    .type wmi_data_service_ptr_set, @function
wmi_data_service_ptr_set:
    entry   a1, 32
    addx4   a6, a3, a2
    L32R    a7, lit_503664
    addx2   a5, a4, a4
    addx8   a5, a5, a7
    s32i.n  a5, a6, 0
    retw.n
    .size wmi_data_service_ptr_set, . - wmi_data_service_ptr_set

# ---- wmi_scan_complete_cb  (code 0x91c42c, data view 0x51c42c, 19 bytes)  found by: pointer in data
#      module -; name confidence low; callers=3
    .section .text.o51c42c, "ax", @progbits
    .balign 4
    .global wmi_scan_complete_cb
    .type wmi_scan_complete_cb, @function
wmi_scan_complete_cb:
    entry   a1, 32
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x290
    mov.n   a10, a3
    callx8  a8
    call8   dc_chan_list_build_default
    retw.n
    .size wmi_scan_complete_cb, . - wmi_scan_complete_cb

# ---- wmi_cmd_start_scan  (code 0x91c460, data view 0x51c460, 12 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51c460, "ax", @progbits
    .balign 4
    .global wmi_cmd_start_scan
    .type wmi_cmd_start_scan, @function
wmi_cmd_start_scan:
    entry   a1, 32
    mov.n   a11, a3
    l32i.n  a10, a2, 0
    call8   wmi_start_scan
    retw.n
    .size wmi_cmd_start_scan, . - wmi_cmd_start_scan

# ---- wmi_set_disc_timeout  (code 0x91c684, data view 0x51c684, 23 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51c684, "ax", @progbits
    .balign 4
    .global wmi_set_disc_timeout
    .type wmi_set_disc_timeout, @function
wmi_set_disc_timeout:
    entry   a1, 48
    movi.n  a10, 4
    mov.n   a11, a1
    l8ui    a8, a3, 0
    movi    a9, 0x3e8
    mul16s  a8, a8, a9
    s32i.n  a8, a1, 0
    call8   cm_set_param
    retw.n
    .size wmi_set_disc_timeout, . - wmi_set_disc_timeout

# ---- wmi_clr_rssi_snr  (code 0x91c6b8, data view 0x51c6b8, 15 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51c6b8, "ax", @progbits
    .balign 4
    .global wmi_clr_rssi_snr
    .type wmi_clr_rssi_snr, @function
wmi_clr_rssi_snr:
    entry   a1, 32
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i.n  a8, a8, 56
    callx8  a8
    retw.n
    .size wmi_clr_rssi_snr, . - wmi_clr_rssi_snr

# ---- wmi_channel_change_cb  (code 0x91c6c8, data view 0x51c6c8, 21 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o51c6c8, "ax", @progbits
    .balign 4
    .global wmi_channel_change_cb
    .type wmi_channel_change_cb, @function
wmi_channel_change_cb:
    entry   a1, 32
    movi.n  a10, 0
    L32R    a8, lit_5031e8
    l32i.n  a11, a2, 8
    l32i    a8, a8, 0x274
    l16ui   a11, a11, 0
    callx8  a8
    retw.n
    .size wmi_channel_change_cb, . - wmi_channel_change_cb

# ---- wmi_set_channel_params  (code 0x91c6e0, data view 0x51c6e0, 98 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51c6e0, "ax", @progbits
    .balign 4
    .global wmi_set_channel_params
    .type wmi_set_channel_params, @function
wmi_set_channel_params:
    entry   a1, 48
    call8   dc_chan_list_clear
    call8   cm_get_state_flags
    bbci    a10, 0, .Lb_51c6fb
    L32R    a8, lit_5031e8
    movi.n  a10, 17
    l32i    a8, a8, 0x288
    movi.n  a11, 1
    callx8  a8
    retw.n
.Lb_51c6fb:
    l8ui    a10, a3, 2
    addi.n  a11, a3, 4
    l8ui    a12, a3, 3
    call8   dc_set_channel_params
    addmi   a9, a2, 0x1000
    l32i    a9, a9, 88
    L32R    a4, lit_5037d8
    bnei    a9, 1, .Lb_51c719
    mov.n   a10, a4
    call8   dc_goto_ibss_channel
    retw.n
.Lb_51c719:
    call8   txrx_opt_frame_get
    l8ui    a10, a10, 4
    bnez.n  a10, .Lb_51c73b
    l8ui    a11, a3, 1
    beqz.n  a11, .Lb_51c740
    movi.n  a10, 0
    mov.n   a11, a1
    call8   dc_get_param
    movi.n  a10, 15
    movi.n  a11, 1
    L32R    a12, lit_5037c8
    mov.n   a13, a2
    call8   dc_start_search
    retw.n
.Lb_51c73b:
    mov.n   a10, a4
    call8   dc_goto_ibss_channel
.Lb_51c740:
    retw.n
    .size wmi_set_channel_params, . - wmi_set_channel_params

# ---- wmi_set_probed_ssid  (code 0x91c744, data view 0x51c744, 32 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51c744, "ax", @progbits
    .balign 4
    .global wmi_set_probed_ssid
    .type wmi_set_probed_ssid, @function
wmi_set_probed_ssid:
    entry   a1, 32
    l8ui    a14, a3, 0
    l8ui    a12, a3, 2
    bgeui   a14, 16, .Lb_51c762
    movi.n  a8, 32
    bltu    a8, a12, .Lb_51c762
    addi.n  a11, a3, 3
    l8ui    a13, a3, 1
    addi.n  a10, a14, 1
    extui   a10, a10, 0, 8
    call8   dc_set_probed_ssid
.Lb_51c762:
    retw.n
    .size wmi_set_probed_ssid, . - wmi_set_probed_ssid

# ---- wmi_set_pmkid  (code 0x91c764, data view 0x51c764, 31 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51c764, "ax", @progbits
    .balign 4
    .global wmi_set_pmkid
    .type wmi_set_pmkid, @function
wmi_set_pmkid:
    entry   a1, 32
    l8ui    a8, a3, 6
    bnei    a8, 1, .Lb_51c778
    mov.n   a10, a2
    mov.n   a11, a3
    addi.n  a12, a3, 7
    call8   wlan_pmkid_set
    retw.n
.Lb_51c778:
    mov.n   a10, a2
    mov.n   a11, a3
    movi.n  a12, 0
    call8   wlan_pmkid_set
    retw.n
    .size wmi_set_pmkid, . - wmi_set_pmkid

# ---- wmi_add_bad_ap  (code 0x91c784, data view 0x51c784, 19 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51c784, "ax", @progbits
    .balign 4
    .global wmi_add_bad_ap
    .type wmi_add_bad_ap, @function
wmi_add_bad_ap:
    entry   a1, 32
    l8ui    a10, a3, 0
    addi.n  a11, a3, 1
    slli    a10, a10, 24
    srai    a10, a10, 24
    call8   ro_add_bad_ap
    retw.n
    .size wmi_add_bad_ap, . - wmi_add_bad_ap

# ---- wmi_delete_bad_ap  (code 0x91c798, data view 0x51c798, 17 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51c798, "ax", @progbits
    .balign 4
    .global wmi_delete_bad_ap
    .type wmi_delete_bad_ap, @function
wmi_delete_bad_ap:
    entry   a1, 32
    l8ui    a10, a3, 0
    slli    a10, a10, 24
    srai    a10, a10, 24
    call8   ro_delete_bad_ap
    retw.n
    .size wmi_delete_bad_ap, . - wmi_delete_bad_ap

# ---- wmi_reconnect  (code 0x91c7ac, data view 0x51c7ac, 103 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51c7ac, "ax", @progbits
    .balign 4
    .global wmi_reconnect
    .type wmi_reconnect, @function
wmi_reconnect:
    entry   a1, 32
    movi    a4, 0x170
    add.n   a4, a2, a4
    l8ui    a8, a4, 128
    L32R    a15, lit_5031e8
    beqz    a8, .Lb_51c801
    l8ui    a8, a3, 2
    l8ui    a9, a3, 3
    bnez.n  a8, .Lb_51c7ed
    bnez.n  a9, .Lb_51c7ed
    l8ui    a10, a3, 4
    l8ui    a11, a3, 5
    bnez.n  a10, .Lb_51c7ed
    bnez.n  a11, .Lb_51c7ed
    l8ui    a12, a3, 6
    bnez.n  a12, .Lb_51c7ed
    l8ui    a13, a3, 7
    bnez.n  a13, .Lb_51c7ed
    movi.n  a12, 0
.Lb_51c7dd:
    s32i    a12, a4, 192
    l16ui   a11, a3, 0
    movi    a10, 0x1f0
    add.n   a10, a2, a10
    call8   cm_reconnect_cmd
    retw.n
.Lb_51c7ed:
    addi.n  a11, a3, 2
    movi.n  a12, 6
    movi    a10, 0x234
    l32i    a8, a15, 192
    add.n   a10, a2, a10
    callx8  a8
    movi.n  a12, 1
    j       .Lb_51c7dd
.Lb_51c801:
    addi.n  a11, a3, 2
    movi.n  a10, 10
    movi.n  a12, 0
    movi.n  a13, 0
    l32i    a8, a15, 0x2a4
    movi.n  a14, 0
    callx8  a8
    retw.n
    .size wmi_reconnect, . - wmi_reconnect

# ---- wmi_set_roam_ctrl  (code 0x91c814, data view 0x51c814, 233 bytes)  found by: call
#      module -; name confidence medium; str:Command option not sup; callers=2
    .section .text.o51c814, "ax", @progbits
    .balign 4
    .global wmi_set_roam_ctrl
    .type wmi_set_roam_ctrl, @function
wmi_set_roam_ctrl:
    entry   a1, 80
    call8   cm_get_cur_bss
    mov.n   a4, a10
    movi.n  a11, 8
    mov.n   a10, a1
    call8   ro_get_roam_table
    l8ui    a9, a3, 8
    addi.n  a8, a9, -1
    beqz    a8, .Lb_51c8d8
    beqi    a9, 2, .Lb_51c86e
    beqi    a9, 3, .Lb_51c841
    L32R    a8, lit_5031e8
    mov.n   a11, a3
    l32i    a8, a8, 0x104
    L32R    a10, lit_5037dc
    callx8  a8
.Lb_51c83f:
    retw.n
.Lb_51c841:
    l8ui    a9, a3, 0
    movi.n  a2, 0
    beqz    a9, .Lb_51c83f
.Lb_51c849:
    subx8   a4, a2, a2
    add.n   a4, a3, a4
    addi.n  a10, a4, 1
    call8   ro_find_bss
    beqz.n  a10, .Lb_51c861
    l8ui    a11, a4, 7
    slli    a11, a11, 24
    srai    a11, a11, 24
    call8   ro_set_host_bias
.Lb_51c861:
    l8ui    a12, a3, 0
    addi.n  a2, a2, 1
    extui   a2, a2, 0, 8
    bltu    a2, a12, .Lb_51c849
    retw.n
.Lb_51c86e:
    l8ui    a9, a3, 0
    movi.n  a12, 16
    bnei    a9, 2, .Lb_51c882
    s32i.n  a12, a1, 32
    movi.n  a10, 0
    addi    a11, a1, 32
    call8   ro_set_param
    retw.n
.Lb_51c882:
    mov.n   a5, a1
    extui   a3, a10, 0, 8
    bnei    a9, 3, .Lb_51c8b3
    s32i.n  a12, a1, 36
    movi.n  a10, 0
    addi    a11, a1, 36
    call8   ro_set_param
    beqz.n  a3, .Lb_51c8aa
    movi.n  a2, 0
.Lb_51c898:
    movi.n  a11, 0
    addx4   a10, a2, a5
    l32i.n  a10, a10, 0
    call8   ro_set_host_bias
    addi.n  a2, a2, 1
    extui   a2, a2, 0, 8
    bne     a3, a2, .Lb_51c898
.Lb_51c8aa:
    mov.n   a10, a4
    movi.n  a11, 1
    call8   ro_set_host_bias
    retw.n
.Lb_51c8b3:
    movi.n  a10, 0
    addi    a11, a1, 40
    movi.n  a8, 31
    s32i.n  a8, a1, 40
    call8   ro_set_param
    beqz    a3, .Lb_51c83f
    movi.n  a2, 0
.Lb_51c8c4:
    movi.n  a11, 0
    addx4   a10, a2, a5
    l32i.n  a10, a10, 0
    call8   ro_set_host_bias
    addi.n  a2, a2, 1
    extui   a2, a2, 0, 8
    bne     a3, a2, .Lb_51c8c4
    retw.n
.Lb_51c8d8:
    mov.n   a10, a3
    call8   ro_find_bss
    mov.n   a2, a10
    beqz    a10, .Lb_51c83f
    mov.n   a10, a4
    movi.n  a11, 0
    movi.n  a12, 0
    call8   ro_update_connection_state_metric
    mov.n   a10, a2
    movi.n  a11, 15
    movi.n  a12, 0
    call8   ro_update_connection_state_metric
    mov.n   a10, a2
    movi.n  a11, 32
    call8   cm_handoff_source
    retw.n
    .size wmi_set_roam_ctrl, . - wmi_set_roam_ctrl

# ---- wmi_set_opt_mode  (code 0x91c900, data view 0x51c900, 152 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51c900, "ax", @progbits
    .balign 4
    .global wmi_set_opt_mode
    .type wmi_set_opt_mode, @function
wmi_set_opt_mode:
    entry   a1, 160
    L32R    a4, lit_5037e0
    l8ui    a8, a3, 0
    add.n   a4, a2, a4
    l32i    a9, a4, 0x220
    sub     a8, a8, a9
    beqz    a8, .Lb_51c996
    mov.n   a10, a1
    L32R    a8, lit_5031e8
    movi.n  a11, 0
    l32i    a8, a8, 188
    movi.n  a12, 20
    callx8  a8
    l8ui    a9, a3, 0
    s32i    a9, a4, 0x220
    movi.n  a3, 3
    bnei    a9, 1, .Lb_51c962
    movi.n  a10, 0
    call8   pm_enable
    movi.n  a10, 0
    call8   ro_alloc_bss
    s32i    a10, a4, 0x1cc
    beqz    a10, .Lb_51c996
    movi    a12, 255
    L32R    a13, lit_503560
    s32i    a10, a4, 0x22c
    mov.n   a11, a1
    movi    a10, 255
    s8i     a3, a11, 10
    s8i     a13, a11, 0
    s8i     a13, a11, 4
    s8i     a10, a11, 5
    s8i     a12, a11, 1
    mov.n   a10, a2
    call8   wmi_set_scan_params
    retw.n
.Lb_51c962:
    mov.n   a11, a1
    mov.n   a10, a2
    s8i     a3, a11, 10
    movi.n  a3, 0
    s8i     a3, a11, 0
    s8i     a3, a11, 1
    s8i     a3, a11, 4
    s8i     a3, a11, 5
    call8   wmi_set_scan_params
    mov.n   a10, a2
    movi.n  a11, 0
    movi.n  a12, 1
    call8   txrx_opt_frame_stop
    call8   cm_get_state_flags
    bbsi    a10, 0, .Lb_51c98e
    mov.n   a10, a2
    call8   wmi_disconnect
.Lb_51c98e:
    s32i    a3, a4, 0x22c
    movi.n  a10, 1
    call8   pm_enable
.Lb_51c996:
    retw.n
    .size wmi_set_opt_mode, . - wmi_set_opt_mode

# ---- wmi_set_auth_mode  (code 0x91c998, data view 0x51c998, 17 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51c998, "ax", @progbits
    .balign 4
    .global wmi_set_auth_mode
    .type wmi_set_auth_mode, @function
wmi_set_auth_mode:
    entry   a1, 48
    movi.n  a10, 0
    mov.n   a11, a1
    l8ui    a8, a3, 0
    s32i.n  a8, a1, 0
    call8   cm_set_param
    retw.n
    .size wmi_set_auth_mode, . - wmi_set_auth_mode

# ---- wmi_set_reassoc_mode  (code 0x91c9ac, data view 0x51c9ac, 17 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51c9ac, "ax", @progbits
    .balign 4
    .global wmi_set_reassoc_mode
    .type wmi_set_reassoc_mode, @function
wmi_set_reassoc_mode:
    entry   a1, 48
    movi.n  a10, 1
    mov.n   a11, a1
    l8ui    a8, a3, 0
    s32i.n  a8, a1, 0
    call8   cm_set_param
    retw.n
    .size wmi_set_reassoc_mode, . - wmi_set_reassoc_mode

# ---- wmi_set_keepalive  (code 0x91c9c0, data view 0x51c9c0, 13 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51c9c0, "ax", @progbits
    .balign 4
    .global wmi_set_keepalive
    .type wmi_set_keepalive, @function
wmi_set_keepalive:
    entry   a1, 32
    mov.n   a10, a2
    l8ui    a11, a3, 0
    call8   wlan_keepalive_set
    retw.n
    .size wmi_set_keepalive, . - wmi_set_keepalive

# ---- wmi_set_whalparam  (code 0x91c9d0, data view 0x51c9d0, 32 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51c9d0, "ax", @progbits
    .balign 4
    .global wmi_set_whalparam
    .type wmi_set_whalparam, @function
wmi_set_whalparam:
    entry   a1, 32
    bltui   a4, 2, .Lb_51c9ee
    l8ui    a5, a3, 0
    addi.n  a8, a4, -1
    bnei    a5, 1, .Lb_51c9ee
    extui   a8, a8, 0, 16
    beqz.n  a8, .Lb_51c9ee
    addmi   a10, a2, 0x1300
    l8ui    a9, a3, 1
    s16i    a9, a10, 72
    retw.n
.Lb_51c9ee:
    retw.n
    .size wmi_set_whalparam, . - wmi_set_whalparam

# ---- wmi_set_snr_threshold_params  (code 0x91cbd8, data view 0x51cbd8, 55 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51cbd8, "ax", @progbits
    .balign 4
    .global wmi_set_snr_threshold_params
    .type wmi_set_snr_threshold_params, @function
wmi_set_snr_threshold_params:
    entry   a1, 48
    l32i.n  a8, a3, 0
    beqz.n  a8, .Lb_51cbed
    movi.n  a10, 1
    mov.n   a11, a1
    movi.n  a9, 8
    s32i.n  a9, a1, 0
    call8   ro_set_param
    j       .Lb_51cbf8
.Lb_51cbed:
    movi.n  a10, 5
    addi.n  a11, a1, 4
    s32i.n  a10, a1, 4
    movi.n  a10, 1
    call8   ro_set_param
.Lb_51cbf8:
    movi.n  a10, 0
    l32i.n  a11, a3, 0
    l8ui    a12, a3, 4
    call8   ro_sq_set_params
    l8ui    a11, a3, 9
    l8ui    a12, a3, 5
    movi.n  a10, 0
    call8   ro_sq_set_threshold
    retw.n
    .size wmi_set_snr_threshold_params, . - wmi_set_snr_threshold_params

# ---- wmi_set_rssi_threshold_params  (code 0x91cc10, data view 0x51cc10, 55 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51cc10, "ax", @progbits
    .balign 4
    .global wmi_set_rssi_threshold_params
    .type wmi_set_rssi_threshold_params, @function
wmi_set_rssi_threshold_params:
    entry   a1, 48
    l32i.n  a8, a3, 0
    beqz.n  a8, .Lb_51cc25
    movi.n  a10, 1
    mov.n   a11, a1
    movi.n  a9, 8
    s32i.n  a9, a1, 0
    call8   ro_set_param
    j       .Lb_51cc30
.Lb_51cc25:
    movi.n  a10, 5
    addi.n  a11, a1, 4
    s32i.n  a10, a1, 4
    movi.n  a10, 1
    call8   ro_set_param
.Lb_51cc30:
    movi.n  a10, 1
    l32i.n  a11, a3, 0
    l8ui    a12, a3, 28
    call8   ro_sq_set_params
    l8ui    a11, a3, 16
    l8ui    a12, a3, 4
    movi.n  a10, 1
    call8   ro_sq_set_threshold
    retw.n
    .size wmi_set_rssi_threshold_params, . - wmi_set_rssi_threshold_params

# ---- wmi_max_channels  (code 0x91cc48, data view 0x51cc48, 7 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51cc48, "ax", @progbits
    .balign 4
    .global wmi_max_channels
    .type wmi_max_channels, @function
wmi_max_channels:
    entry   a1, 32
    movi.n  a2, 32
    retw.n
    .size wmi_max_channels, . - wmi_max_channels

# ---- wmi_fill_channel_list  (code 0x91cc50, data view 0x51cc50, 15 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51cc50, "ax", @progbits
    .balign 4
    .global wmi_fill_channel_list
    .type wmi_fill_channel_list, @function
wmi_fill_channel_list:
    entry   a1, 32
    addi.n  a10, a3, 2
    movi.n  a11, 32
    call8   dc_get_channel_list
    s8i     a10, a3, 1
    retw.n
    .size wmi_fill_channel_list, . - wmi_fill_channel_list

# ---- wmi_get_tx_power  (code 0x91cc60, data view 0x51cc60, 21 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51cc60, "ax", @progbits
    .balign 4
    .global wmi_get_tx_power
    .type wmi_get_tx_power, @function
wmi_get_tx_power:
    entry   a1, 32
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 0x140
    movi.n  a10, 0
    callx8  a8
    extui   a2, a10, 1, 8
    retw.n
    .size wmi_get_tx_power, . - wmi_get_tx_power

# ---- wmi_fill_roam_table  (code 0x91cc78, data view 0x51cc78, 145 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51cc78, "ax", @progbits
    .balign 4
    .global wmi_fill_roam_table
    .type wmi_fill_roam_table, @function
wmi_fill_roam_table:
    entry   a1, 64
    mov.n   a10, a1
    movi.n  a11, 8
    call8   ro_get_roam_table
    s8i     a10, a3, 2
    extui   a8, a10, 0, 16
    srli    a9, a10, 8
    s8i     a9, a3, 3
    beqz    a8, .Lb_51cd07
    movi.n  a6, 0
    addi.n  a2, a3, 8
    mov.n   a5, a1
    mov.n   a4, a3
.Lb_51cc99:
    mov.n   a10, a2
    movi.n  a12, 6
    movi    a11, 148
    L32R    a8, lit_5031e8
    l32i.n  a7, a5, 0
    l32i    a8, a8, 192
    add.n   a11, a7, a11
    callx8  a8
    l8ui    a13, a7, 12
    s8i     a13, a4, 14
    l8ui    a12, a7, 13
    slli    a12, a12, 24
    srai    a12, a12, 24
    s8i     a12, a4, 15
    l8ui    a11, a7, 14
    s8i     a11, a4, 16
    l8ui    a10, a7, 15
    slli    a10, a10, 24
    srai    a10, a10, 24
    s8i     a10, a4, 17
    l8ui    a9, a7, 16
    mov.n   a10, a7
    slli    a9, a9, 24
    srai    a9, a9, 24
    s8i     a9, a4, 18
    call8   ro_bss_score
    addi    a2, a2, 16
    addi.n  a5, a5, 4
    addi.n  a6, a6, 1
    srli    a15, a10, 8
    s8i     a10, a4, 4
    s8i     a15, a4, 5
    srli    a15, a15, 8
    s8i     a15, a4, 6
    srli    a15, a15, 8
    s8i     a15, a4, 7
    l16ui   a14, a3, 2
    addi    a4, a4, 16
    bltu    a6, a14, .Lb_51cc99
.Lb_51cd07:
    retw.n
    .size wmi_fill_roam_table, . - wmi_fill_roam_table

# ---- wmi_get_keepalive  (code 0x91cd0c, data view 0x51cd0c, 12 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51cd0c, "ax", @progbits
    .balign 4
    .global wmi_get_keepalive
    .type wmi_get_keepalive, @function
wmi_get_keepalive:
    entry   a1, 32
    mov.n   a10, a2
    call8   wlan_keepalive_get
    mov.n   a2, a10
    retw.n
    .size wmi_get_keepalive, . - wmi_get_keepalive

# ---- wmi_install_cmnos_slots  (code 0x91cd18, data view 0x51cd18, 52 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51cd18, "ax", @progbits
    .balign 4
    .global wmi_install_cmnos_slots
    .type wmi_install_cmnos_slots, @function
wmi_install_cmnos_slots:
    entry   a1, 32
    L32R    a9, lit_5037e8
    L32R    a4, lit_50322c
    L32R    a8, lit_5037ec
    L32R    a10, lit_5037e4
    L32R    a3, lit_5037f0
    s32i.n  a3, a2, 24
    s32i.n  a4, a2, 16
    s32i.n  a8, a2, 20
    s32i.n  a10, a2, 0
    srli    a9, a9, 4
    addi    a12, a10, 111
    addi    a11, a10, -16
    s32i.n  a11, a2, 4
    srli    a12, a12, 4
    slli    a9, a9, 4
    s32i.n  a9, a2, 12
    slli    a12, a12, 4
    s32i.n  a12, a2, 8
    retw.n
    .size wmi_install_cmnos_slots, . - wmi_install_cmnos_slots

# ---- wmi_abort_scan  (code 0x91cd4c, data view 0x51cd4c, 8 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51cd4c, "ax", @progbits
    .balign 4
    .global wmi_abort_scan
    .type wmi_abort_scan, @function
wmi_abort_scan:
    entry   a1, 32
    call8   co_cancel_if_prio1
    retw.n
    .size wmi_abort_scan, . - wmi_abort_scan

# ---- wmi_pyxis_config  (code 0x91cd64, data view 0x51cd64, 10 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51cd64, "ax", @progbits
    .balign 4
    .global wmi_pyxis_config
    .type wmi_pyxis_config, @function
wmi_pyxis_config:
    entry   a1, 32
    mov.n   a10, a3
    call8   txrx_mcast_filter_add
    retw.n
    .size wmi_pyxis_config, . - wmi_pyxis_config

# ---- wmi_pyxis_operation  (code 0x91cd70, data view 0x51cd70, 10 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51cd70, "ax", @progbits
    .balign 4
    .global wmi_pyxis_operation
    .type wmi_pyxis_operation, @function
wmi_pyxis_operation:
    entry   a1, 32
    mov.n   a10, a3
    call8   txrx_mcast_filter_del
    retw.n
    .size wmi_pyxis_operation, . - wmi_pyxis_operation

# ---- mgmt_build_wpa_ie  (code 0x91cd7c, data view 0x51cd7c, 322 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51cd7c, "ax", @progbits
    .balign 4
    .global mgmt_build_wpa_ie
    .type mgmt_build_wpa_ie, @function
mgmt_build_wpa_ie:
    entry   a1, 48
    addi.n  a10, a4, 2
    L32R    a11, lit_5037f4
    movi.n  a12, 4
    L32R    a6, lit_5031e8
    movi.n  a7, 0
    movi    a9, 221
    s8i     a9, a4, 0
    s8i     a7, a4, 1
    l32i    a8, a6, 192
    s32i.n  a2, a1, 0
    callx8  a8
    L32R    a2, lit_5037f8
    s8i     a7, a4, 7
    movi.n  a10, 1
    s8i     a10, a4, 6
    l8ui    a13, a3, 0
    addi.n  a5, a2, 12
    bnez    a13, .Lb_51cea1
    l8ui    a12, a3, 1
    movi.n  a11, 12
    bltu    a11, a12, .Lb_51cdba
    j       .Lb_51cea1
.Lb_51cdba:
    addi.n  a10, a4, 8
    mov.n   a11, a2
    l32i    a8, a6, 192
    movi.n  a12, 4
    callx8  a8
.Lb_51cdc6:
    addi.n  a2, a4, 12
    s8i     a7, a4, 13
    s8i     a7, a4, 12
    l8ui    a9, a3, 2
    addi.n  a5, a4, 14
    bbci    a9, 3, .Lb_51cdf3
    mov.n   a10, a5
    addmi   a12, a5, 0xffffff00
    l8ui    a9, a12, 254
    L32R    a11, lit_5037fc
    addi.n  a9, a9, 1
    s8i     a9, a12, 254
    l32i    a8, a6, 192
    movi.n  a12, 4
    callx8  a8
    l8ui    a9, a3, 2
    addi.n  a5, a5, 4
.Lb_51cdf3:
    bbci    a9, 1, .Lb_51ce10
    mov.n   a10, a5
    l8ui    a9, a2, 0
    L32R    a11, lit_503800
    addi.n  a9, a9, 1
    s8i     a9, a2, 0
    l32i    a8, a6, 192
    movi.n  a12, 4
    callx8  a8
    l8ui    a9, a3, 2
    addi.n  a5, a5, 4
.Lb_51ce10:
    bbci    a9, 0, .Lb_51ce35
    l8ui    a12, a2, 0
    movi.n  a10, 12
    addi.n  a12, a12, 1
    s8i     a12, a2, 0
    l8ui    a11, a3, 3
    l32i    a13, a6, 192
    bltu    a10, a11, .Lb_51ce29
    j       .Lb_51ceb1
.Lb_51ce29:
    L32R    a11, lit_5037f8
    mov.n   a10, a5
    movi.n  a12, 4
    callx8  a13
.Lb_51ce33:
    addi.n  a5, a5, 4
.Lb_51ce35:
    s8i     a7, a5, 1
    s8i     a7, a5, 0
    mov.n   a7, a5
    l8ui    a9, a3, 4
    addi.n  a5, a5, 2
    bbci    a9, 0, .Lb_51ce62
    mov.n   a10, a5
    addmi   a12, a5, 0xffffff00
    l8ui    a9, a12, 254
    L32R    a11, lit_503804
    addi.n  a9, a9, 1
    s8i     a9, a12, 254
    l32i    a8, a6, 192
    movi.n  a12, 4
    callx8  a8
    l8ui    a9, a3, 4
    addi.n  a5, a5, 4
.Lb_51ce62:
    bbci    a9, 1, .Lb_51ce7f
    mov.n   a10, a5
    l8ui    a9, a7, 0
    L32R    a11, lit_503808
    addi.n  a9, a9, 1
    s8i     a9, a7, 0
    l32i    a8, a6, 192
    movi.n  a12, 4
    callx8  a8
    l8ui    a9, a3, 4
    addi.n  a5, a5, 4
.Lb_51ce7f:
    bbci    a9, 2, .Lb_51ce93
    l8ui    a10, a7, 0
    mov.n   a11, a5
    addi.n  a10, a10, 1
    s8i     a10, a7, 0
    l32i.n  a10, a1, 0
    call8   ccx_write_cckm_akm_suite
    add.n   a5, a10, a5
.Lb_51ce93:
    sub     a2, a5, a4
    addi    a8, a2, -2
    s8i     a8, a4, 1
    extui   a2, a2, 0, 16
    retw.n
.Lb_51cea1:
    addx4   a11, a13, a5
    addi.n  a10, a4, 8
    l32i    a8, a6, 192
    movi.n  a12, 4
    callx8  a8
    j       .Lb_51cdc6
.Lb_51ceb1:
    L32R    a11, lit_50380c
    mov.n   a10, a5
    movi.n  a12, 4
    callx8  a13
    j       .Lb_51ce33
    .size mgmt_build_wpa_ie, . - mgmt_build_wpa_ie

# ---- mgmt_build_rsn_ie  (code 0x91cec0, data view 0x51cec0, 372 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51cec0, "ax", @progbits
    .balign 4
    .global mgmt_build_rsn_ie
    .type mgmt_build_rsn_ie, @function
mgmt_build_rsn_ie:
    entry   a1, 48
    s32i.n  a3, a1, 12
    s32i.n  a5, a1, 4
    movi.n  a7, 0
    movi.n  a8, 1
    s8i     a8, a6, 2
    s8i     a7, a6, 3
    mov.n   a5, a3
    s8i     a7, a6, 1
    movi.n  a3, 48
    L32R    a7, lit_503810
    s8i     a3, a6, 0
    l8ui    a13, a4, 0
    L32R    a3, lit_5031e8
    bnez    a13, .Lb_51d017
    l8ui    a11, a4, 1
    movi.n  a9, 12
    bltu    a9, a11, .Lb_51cef2
    j       .Lb_51d017
.Lb_51cef2:
    addi.n  a10, a6, 4
    addi    a11, a7, 32
    l32i    a8, a3, 192
    movi.n  a12, 4
    callx8  a8
.Lb_51ceff:
    addi.n  a9, a6, 8
    movi.n  a10, 0
    s8i     a10, a6, 9
    s32i.n  a9, a1, 8
    s8i     a10, a6, 8
    l8ui    a9, a4, 2
    addi.n  a7, a6, 10
    bbci    a9, 3, .Lb_51cf30
    mov.n   a10, a7
    addmi   a12, a7, 0xffffff00
    l8ui    a9, a12, 254
    L32R    a11, lit_503814
    addi.n  a9, a9, 1
    s8i     a9, a12, 254
    l32i    a8, a3, 192
    movi.n  a12, 4
    callx8  a8
    l8ui    a9, a4, 2
    addi.n  a7, a7, 4
.Lb_51cf30:
    bbci    a9, 1, .Lb_51cf4f
    l32i.n  a12, a1, 8
    mov.n   a10, a7
    l8ui    a9, a12, 0
    L32R    a11, lit_503818
    addi.n  a9, a9, 1
    s8i     a9, a12, 0
    l32i    a8, a3, 192
    movi.n  a12, 4
    callx8  a8
    l8ui    a9, a4, 2
    addi.n  a7, a7, 4
.Lb_51cf4f:
    bbci    a9, 0, .Lb_51cf76
    l32i.n  a13, a1, 8
    l8ui    a12, a13, 0
    movi.n  a10, 12
    addi.n  a12, a12, 1
    s8i     a12, a13, 0
    l8ui    a11, a4, 3
    l32i    a13, a3, 192
    bltu    a10, a11, .Lb_51cf6a
    j       .Lb_51d027
.Lb_51cf6a:
    L32R    a11, lit_50381c
    mov.n   a10, a7
    movi.n  a12, 4
    callx8  a13
.Lb_51cf74:
    addi.n  a7, a7, 4
.Lb_51cf76:
    s32i.n  a7, a1, 0
    movi.n  a13, 0
    s8i     a13, a7, 1
    s8i     a13, a7, 0
    l8ui    a9, a4, 4
    addi.n  a7, a7, 2
    bbci    a9, 0, .Lb_51cfa5
    mov.n   a10, a7
    addmi   a12, a7, 0xffffff00
    l8ui    a9, a12, 254
    L32R    a11, lit_503820
    addi.n  a9, a9, 1
    s8i     a9, a12, 254
    l32i    a8, a3, 192
    movi.n  a12, 4
    callx8  a8
    l8ui    a9, a4, 4
    addi.n  a7, a7, 4
.Lb_51cfa5:
    bbci    a9, 1, .Lb_51cfc4
    l32i.n  a12, a1, 0
    mov.n   a10, a7
    l8ui    a9, a12, 0
    L32R    a11, lit_503824
    addi.n  a9, a9, 1
    s8i     a9, a12, 0
    l32i    a8, a3, 192
    movi.n  a12, 4
    callx8  a8
    l8ui    a9, a4, 4
    addi.n  a7, a7, 4
.Lb_51cfc4:
    bbci    a9, 2, .Lb_51cfda
    l32i.n  a11, a1, 0
    l8ui    a10, a11, 0
    addi.n  a10, a10, 1
    s8i     a10, a11, 0
    mov.n   a10, a2
    mov.n   a11, a7
    call8   ccx_write_cckm_akm_suite
    add.n   a7, a10, a7
.Lb_51cfda:
    l32i.n  a11, a1, 4
    mov.n   a10, a2
    s8i     a11, a7, 0
    srli    a11, a11, 8
    s8i     a11, a7, 1
    addi.n  a7, a7, 2
    mov.n   a11, a5
    call8   wlan_pmkid_count
    extui   a13, a10, 0, 8
    beqz.n  a13, .Lb_51d009
    mov.n   a11, a5
    s8i     a10, a7, 0
    srai    a12, a13, 8
    s8i     a12, a7, 1
    mov.n   a10, a2
    addi.n  a7, a7, 2
    mov.n   a12, a7
    call8   wlan_pmkid_write_ie
    add.n   a7, a10, a7
.Lb_51d009:
    sub     a2, a7, a6
    addi    a8, a2, -2
    s8i     a8, a6, 1
    extui   a2, a2, 0, 16
    retw.n
.Lb_51d017:
    addx4   a11, a13, a7
    addi.n  a10, a6, 4
    l32i    a8, a3, 192
    movi.n  a12, 4
    callx8  a8
    j       .Lb_51ceff
.Lb_51d027:
    L32R    a11, lit_503810
    mov.n   a10, a7
    movi.n  a12, 4
    callx8  a13
    j       .Lb_51cf74
    .size mgmt_build_rsn_ie, . - mgmt_build_rsn_ie

# ---- mgmt_build_security_ie  (code 0x91d034, data view 0x51d034, 186 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51d034, "ax", @progbits
    .balign 4
    .global mgmt_build_security_ie
    .type mgmt_build_security_ie, @function
mgmt_build_security_ie:
    entry   a1, 48
    l32i.n  a6, a4, 44
    mov.n   a10, a1
    L32R    a8, lit_5031e8
    movi.n  a11, 0
    l32i    a8, a8, 188
    movi.n  a12, 5
    callx8  a8
    movi.n  a11, 1
    beqi    a6, 2, .Lb_51d050
    bnei    a6, 4, .Lb_51d059
.Lb_51d050:
    l8ui    a9, a1, 4
    or      a9, a9, a11
    s8i     a9, a1, 4
.Lb_51d059:
    addi    a10, a6, -6
    bgeui   a10, 2, .Lb_51d06a
    l8ui    a12, a1, 4
    movi.n  a13, 4
    or      a12, a12, a13
    s8i     a12, a1, 4
.Lb_51d06a:
    movi.n  a10, 2
    beqi    a6, 3, .Lb_51d072
    bnei    a6, 5, .Lb_51d07b
.Lb_51d072:
    l8ui    a14, a1, 4
    or      a14, a14, a10
    s8i     a14, a1, 4
.Lb_51d07b:
    l32i.n  a9, a4, 48
    bnei    a9, 4, .Lb_51d088
    movi.n  a10, 8
.Lb_51d082:
    s8i     a10, a1, 2
    j       .Lb_51d097
.Lb_51d088:
    beqi    a9, 3, .Lb_51d082
    bnei    a9, 2, .Lb_51d097
    s8i     a11, a1, 2
    l8ui    a15, a4, 52
    s8i     a15, a1, 3
.Lb_51d097:
    l32i.n  a9, a4, 56
    addi    a10, a6, -2
    bnei    a9, 4, .Lb_51d0a7
    movi.n  a9, 3
.Lb_51d0a1:
    s8i     a9, a1, 0
    j       .Lb_51d0bd
.Lb_51d0a7:
    bnei    a9, 3, .Lb_51d0af
    mov.n   a9, a11
    j       .Lb_51d0a1
.Lb_51d0af:
    bnei    a9, 2, .Lb_51d0bd
    movi.n  a9, 0
    s8i     a9, a1, 0
    l8ui    a8, a4, 60
    s8i     a8, a1, 1
.Lb_51d0bd:
    bltui   a10, 2, .Lb_51d0e1
    beqi    a6, 6, .Lb_51d0e1
    addi    a11, a6, -4
    bltui   a11, 2, .Lb_51d0d0
    beqi    a6, 7, .Lb_51d0d0
    movi.n  a2, 0
    retw.n
.Lb_51d0d0:
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a12, a1
    movi.n  a13, 0
    mov.n   a14, a5
    call8   mgmt_build_rsn_ie
    mov.n   a2, a10
    retw.n
.Lb_51d0e1:
    mov.n   a10, a2
    mov.n   a11, a1
    mov.n   a12, a5
    call8   mgmt_build_wpa_ie
    mov.n   a2, a10
    retw.n
    .size mgmt_build_security_ie, . - mgmt_build_security_ie

# ---- ieee80211_hook_hdr_len  (code 0x91d0f0, data view 0x51d0f0, 27 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o51d0f0, "ax", @progbits
    .balign 4
    .global ieee80211_hook_hdr_len
    .type ieee80211_hook_hdr_len, @function
ieee80211_hook_hdr_len:
    entry   a1, 32
    l8ui    a5, a2, 0
    L32R    a2, lit_5032b8
    extui   a3, a5, 4, 4
    extui   a5, a5, 2, 2
    slli    a5, a5, 4
    add.n   a2, a2, a5
    add.n   a2, a2, a3
    l8ui    a2, a2, 0
    retw.n
    .size ieee80211_hook_hdr_len, . - ieee80211_hook_hdr_len

# ---- ieee80211_hook_hdr_space  (code 0x91d10c, data view 0x51d10c, 44 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o51d10c, "ax", @progbits
    .balign 4
    .global ieee80211_hook_hdr_space
    .type ieee80211_hook_hdr_space, @function
ieee80211_hook_hdr_space:
    entry   a1, 32
    L32R    a5, lit_5032b8
    l8ui    a8, a3, 0
    addmi   a4, a2, 0x1000
    l32i    a4, a4, 80
    extui   a6, a8, 4, 4
    extui   a8, a8, 2, 2
    slli    a8, a8, 4
    add.n   a5, a5, a8
    add.n   a5, a5, a6
    l8ui    a2, a5, 0
    bbci    a4, 19, .Lb_51d136
    addi.n  a2, a2, 3
    srli    a2, a2, 2
    slli    a2, a2, 2
.Lb_51d136:
    retw.n
    .size ieee80211_hook_hdr_space, . - ieee80211_hook_hdr_space

# ---- ieee80211_install_hdrlen_hooks  (code 0x91d138, data view 0x51d138, 18 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51d138, "ax", @progbits
    .balign 4
    .global ieee80211_install_hdrlen_hooks
    .type ieee80211_install_hdrlen_hooks, @function
ieee80211_install_hdrlen_hooks:
    entry   a1, 32
    L32R    a8, lit_50382c
    L32R    a3, lit_503828
    L32R    a2, lit_503830
    s32i.n  a2, a3, 4
    s32i.n  a8, a3, 0
    retw.n
    .size ieee80211_install_hdrlen_hooks, . - ieee80211_install_hdrlen_hooks

# ---- txrx_bss_port_open  (code 0x91dd04, data view 0x51dd04, 17 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o51dd04, "ax", @progbits
    .balign 4
    .global txrx_bss_port_open
    .type txrx_bss_port_open, @function
txrx_bss_port_open:
    entry   a1, 32
    movi.n  a11, 0
    movi    a10, 0x244
    add.n   a10, a2, a10
    call8   txrx_port_open
    mov.n   a2, a10
    retw.n
    .size txrx_bss_port_open, . - txrx_bss_port_open

# ---- rc_lq_threshold_check  (code 0x91e6dc, data view 0x51e6dc, 328 bytes)  found by: call
    .section .text.o51e6dc, "ax", @progbits
    .balign 4
    .global rc_lq_threshold_check
    .type rc_lq_threshold_check, @function
rc_lq_threshold_check:
    entry   a1, 32
    L32R    a13, lit_50387c
    l8ui    a8, a4, 40
    l32i.n  a13, a13, 0
    addi.n  a8, a8, -1
    slli    a10, a8, 16
    l32i.n  a12, a13, 4
    srai    a10, a10, 16
    bbsi    a8, 15, .Lb_51e70d
    l16ui   a11, a13, 22
    addi.n  a14, a10, 1
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a14, .Lb_51e70d
    .end transform
    bbc     a11, a10, .Lb_51e705
    extui   a9, a10, 0, 8
    j       .Lb_51e70f
.Lb_51e705:
    addi.n  a10, a10, -1
    slli    a10, a10, 16
    srai    a10, a10, 16
.Lb_51e70d:
    movi.n  a9, 0
.Lb_51e70f:
    addi    a11, a9, -4
    extui   a11, a11, 0, 8
    bgeui   a11, 2, .Lb_51e732
    l16ui   a14, a13, 22
    subx8   a11, a9, a9
    addx8   a11, a11, a12
    l16ui   a11, a11, 56
    bbci    a14, 3, .Lb_51e73b
    l16ui   a10, a12, 224
    bgeu    a11, a10, .Lb_51e73b
    mov.n   a11, a10
    j       .Lb_51e73b
.Lb_51e732:
    subx8   a11, a9, a9
    addx8   a11, a11, a12
    l16ui   a11, a11, 56
.Lb_51e73b:
    subx8   a10, a3, a3
    addx2   a13, a3, a4
    l8ui    a13, a13, 1
    addx8   a10, a10, a12
    L32R    a3, lit_5038ac
    l16ui   a10, a10, 56
    movi    a12, 0x3e8
    addx4   a13, a13, a13
    slli    a13, a13, 1
    sub     a12, a12, a13
    mull    a10, a10, a12
    call8   lib_divsi3
    addi.n  a10, a10, 5
    movi.n  a11, 10
    call8   lib_udivsi3
    L32R    a13, lit_5038b0
    add.n   a13, a2, a13
    l32i    a11, a13, 0x1fc
    mov.n   a12, a10
    bgeu    a11, a10, .Lb_51e789
    add.n   a10, a2, a3
    l8ui    a15, a10, 124
    l8ui    a14, a10, 125
    bltu    a12, a15, .Lb_51e79c
    bgeu    a12, a14, .Lb_51e79c
    bgeu    a11, a15, .Lb_51e79c
    movi.n  a10, 1
    j       .Lb_51e7af
.Lb_51e789:
    bgeu    a10, a11, .Lb_51e7ad
    add.n   a10, a2, a3
    l8ui    a15, a10, 128
    bgeu    a12, a15, .Lb_51e7e4
    bltu    a11, a15, .Lb_51e7e4
    movi.n  a10, 2
    j       .Lb_51e7af
.Lb_51e79c:
    l8ui    a15, a10, 126
    bltu    a12, a14, .Lb_51e7cb
    bgeu    a12, a15, .Lb_51e7cb
    bgeu    a11, a14, .Lb_51e7cb
    movi.n  a10, 3
    j       .Lb_51e7af
.Lb_51e7ad:
    movi.n  a10, 0
.Lb_51e7af:
    s32i    a12, a13, 0x1fc
    beqz.n  a10, .Lb_51e7c9
    l32i    a14, a13, 0x200
    beq     a14, a10, .Lb_51e7c9
    L32R    a8, lit_5031e8
    s32i    a10, a13, 0x200
    l32i    a8, a8, 0x29c
    extui   a11, a12, 0, 8
    callx8  a8
.Lb_51e7c9:
    retw.n
.Lb_51e7cb:
    l8ui    a10, a10, 127
    bltu    a12, a15, .Lb_51e7dc
    bltu    a12, a10, .Lb_51e814
.Lb_51e7d4:
    bgeu    a11, a10, .Lb_51e7df
    movi.n  a10, 7
    j       .Lb_51e7af
.Lb_51e7dc:
    bgeu    a12, a10, .Lb_51e7d4
.Lb_51e7df:
    movi.n  a10, 0
    j       .Lb_51e7af
.Lb_51e7e4:
    l8ui    a14, a10, 129
    bltu    a12, a15, .Lb_51e7f5
    bgeu    a12, a14, .Lb_51e7f5
    bltu    a11, a14, .Lb_51e7f5
    movi.n  a10, 4
    j       .Lb_51e7af
.Lb_51e7f5:
    l8ui    a15, a10, 130
    bltu    a12, a14, .Lb_51e80c
    bltu    a12, a15, .Lb_51e81c
.Lb_51e7fe:
    l8ui    a10, a10, 131
    bgeu    a12, a10, .Lb_51e80f
    bltu    a11, a10, .Lb_51e80f
    movi.n  a10, 8
    j       .Lb_51e7af
.Lb_51e80c:
    bgeu    a12, a15, .Lb_51e7fe
.Lb_51e80f:
    movi.n  a10, 0
    j       .Lb_51e7af
.Lb_51e814:
    bgeu    a11, a15, .Lb_51e7dc
    movi.n  a10, 5
    j       .Lb_51e7af
.Lb_51e81c:
    bltu    a11, a15, .Lb_51e80c
    movi.n  a10, 6
    j       .Lb_51e7af
    .size rc_lq_threshold_check, . - rc_lq_threshold_check

# ---- rc_tx_update  (code 0x91e824, data view 0x51e824, 1015 bytes)  found by: pointer in data
    .section .text.o51e824, "ax", @progbits
    .balign 4
    .global rc_tx_update
    .type rc_tx_update, @function
rc_tx_update:
    entry   a1, 64
    L32R    a8, lit_5031e8
    s32i.n  a2, a1, 16
    extui   a9, a5, 0, 8
    s32i.n  a9, a1, 12
    extui   a2, a6, 0, 8
    extui   a9, a7, 0, 8
    l32i    a8, a8, 88
    s32i.n  a9, a1, 24
    callx8  a8
    l32i.n  a12, a1, 24
    mov.n   a13, a10
    movi.n  a11, 0
    beqz    a3, .Lb_51eb75
    L32R    a15, lit_50387c
    L32R    a14, lit_50339c
    l32i.n  a7, a15, 0
    l32i.n  a6, a1, 12
    l32i.n  a7, a7, 4
    s32i.n  a4, a1, 0
    add.n   a6, a7, a6
    l8ui    a6, a6, 4
    movi.n  a8, 14
    addx2   a5, a6, a3
    l8ui    a10, a5, 1
    s32i.n  a10, a1, 8
    bgeu    a8, a2, .Lb_51e876
    L32R    a9, lit_5035b4
    L32R    a8, lit_5038b4
    memw
    l32i.n  a8, a8, 0
    memw
.Lb_51e876:
    movi.n  a4, 0
    l8ui    a15, a3, 40
    L32R    a9, lit_5038b8
    bltu    a6, a15, .Lb_51e88f
    memw
    addmi   a8, a14, 0x100
    addi    a8, a8, 81
    l32i.n  a8, a8, 0
    memw
.Lb_51e88f:
    l32i.n  a14, a1, 0
    s32i.n  a13, a1, 20
    beqz    a14, .Lb_51eb84
    s32i.n  a11, a1, 28
    bnei    a14, 1, .Lb_51e8b5
    beqz.n  a2, .Lb_51e8d0
    movi    a12, 100
    addi    a9, a10, 35
    extui   a9, a9, 0, 8
    s8i     a9, a5, 1
    bgeu    a12, a9, .Lb_51e8af
    s8i     a12, a5, 1
.Lb_51e8af:
    l8ui    a15, a3, 40
    j       .Lb_51e8d0
.Lb_51e8b5:
    blti    a2, 10, .Lb_51e8ba
    movi.n  a2, 9
.Lb_51e8ba:
    srli    a13, a10, 2
    addx4   a12, a2, a9
    l32i.n  a12, a12, 0
    sub     a13, a10, a13
    srli    a12, a12, 2
    add.n   a12, a12, a13
    s8i     a12, a5, 1
    l8ui    a15, a3, 40
.Lb_51e8d0:
    addi.n  a13, a6, 1
    bge     a13, a15, .Lb_51e904
    addx2   a11, a13, a3
    subx8   a14, a6, a6
    subx8   a12, a13, a13
    addx8   a12, a12, a7
    addx8   a14, a14, a7
    l32i.n  a14, a14, 52
.Lb_51e8e6:
    l32i.n  a8, a12, 52
    bne     a8, a14, .Lb_51e904
    addi    a12, a12, 56
    l8ui    a10, a5, 1
    l8ui    a9, a11, 1
    addi.n  a13, a13, 1
    bgeu    a9, a10, .Lb_51e8ff
    s8i     a10, a11, 1
    l8ui    a15, a3, 40
.Lb_51e8ff:
    addi.n  a11, a11, 2
    blt     a13, a15, .Lb_51e8e6
.Lb_51e904:
    l32i.n  a11, a1, 28
    beqz.n  a6, .Lb_51e92c
    l8ui    a12, a3, 25
    l8ui    a11, a5, 0
    l8ui    a13, a3, 24
    addi.n  a14, a11, 2
    addi    a13, a13, -2
    max     a12, a12, a13
    extui   a12, a12, 0, 8
    blt     a14, a12, .Lb_51e922
    j       .Lb_51eb77
.Lb_51e922:
    addi.n  a12, a11, 4
.Lb_51e924:
    movi.n  a11, 1
    s8i     a12, a5, 0
    s8i     a6, a3, 56
.Lb_51e92c:
    l8ui    a14, a3, 42
    beqz.n  a14, .Lb_51e934
    beq     a14, a6, .Lb_51e953
.Lb_51e934:
    beqz.n  a2, .Lb_51e953
    l8ui    a8, a5, 0
    addx4   a8, a8, a8
    slli    a8, a8, 1
    addi.n  a14, a8, 15
    movgez  a14, a8, a8
    srai    a15, a14, 4
    s8i     a15, a3, 24
    s8i     a15, a3, 26
    extui   a14, a14, 4, 8
    s8i     a14, a3, 27
.Lb_51e953:
    s8i     a4, a3, 42
    j       .Lb_51e989
.Lb_51e959:
    l32i.n  a14, a3, 32
    l8ui    a9, a3, 28
.Lb_51e95e:
    add.n   a14, a14, a12
    addi.n  a10, a9, 1
    s32i.n  a14, a3, 32
    extui   a10, a10, 0, 8
    s8i     a10, a3, 28
    bltui   a10, 4, .Lb_51e989
    addi.n  a12, a14, 2
    s8i     a4, a3, 28
    s32i.n  a4, a3, 32
    l8ui    a11, a5, 0
    srli    a12, a12, 2
    addi.n  a13, a11, 2
    bgeu    a12, a13, .Lb_51e987
    bgeu    a15, a11, .Lb_51e987
    addi.n  a13, a11, -1
    s8i     a13, a5, 0
.Lb_51e987:
    movi.n  a11, 1
.Lb_51e989:
    l8ui    a15, a5, 1
    movi.n  a14, 60
    bltu    a14, a15, .Lb_51e994
    j       .Lb_51ea1b
.Lb_51e994:
    beqz    a6, .Lb_51ea1b
    l8ui    a8, a3, 41
    subx8   a12, a6, a6
    addx8   a12, a12, a7
    l16ui   a9, a12, 56
    subx8   a8, a8, a8
    addx8   a8, a8, a7
    l16ui   a8, a8, 56
    bltu    a8, a9, .Lb_51ea1b
    l32i.n  a10, a3, 36
    movi.n  a14, 0
    L32R    a2, lit_50387c
    movi.n  a13, 1
    l32i.n  a2, a2, 0
    l8ui    a15, a3, 40
    l16ui   a2, a2, 22
    s8i     a4, a3, 41
    bltui   a15, 2, .Lb_51ea12
    s32i.n  a12, a1, 4
.Lb_51e9c8:
    mov.n   a12, a13
    ssl     a13
    movi.n  a13, 1
    sll     a13, a13
    bnone   a10, a13, .Lb_51ea0a
    bnone   a2, a13, .Lb_51ea0a
    l32i.n  a8, a1, 4
    subx8   a13, a12, a12
    addx8   a13, a13, a7
    l16ui   a8, a8, 56
    l16ui   a13, a13, 56
    bgeu    a13, a8, .Lb_51ea0a
    beqz.n  a14, .Lb_51ea02
    subx8   a8, a14, a14
    addx8   a8, a8, a7
    l16ui   a8, a8, 56
    bgeu    a8, a13, .Lb_51ea0a
    s8i     a12, a3, 41
    mov.n   a14, a12
    l8ui    a15, a3, 40
    j       .Lb_51ea0a
.Lb_51ea02:
    s8i     a12, a3, 41
    mov.n   a14, a12
    l8ui    a15, a3, 40
.Lb_51ea0a:
    addi.n  a13, a12, 1
    extui   a13, a13, 0, 8
    bltu    a13, a15, .Lb_51e9c8
.Lb_51ea12:
    bnez.n  a14, .Lb_51ea17
    s8i     a6, a3, 41
.Lb_51ea17:
    l32i.n  a14, a1, 20
    s32i.n  a14, a3, 52
.Lb_51ea1b:
    l32i.n  a15, a1, 16
    addmi   a15, a15, 0x1300
    l8ui    a15, a15, 44
    l8ui    a8, a1, 68
    beqz.n  a15, .Lb_51ea3c
    beqz.n  a8, .Lb_51ea3c
    l32i.n  a9, a1, 0
    s32i.n  a11, a1, 28
    bgei    a9, 2, .Lb_51ea3c
    l32i.n  a10, a1, 16
    mov.n   a11, a6
    mov.n   a12, a3
    call8   rc_lq_threshold_check
    l32i.n  a11, a1, 28
.Lb_51ea3c:
    beqz    a11, .Lb_51eaca
    l8ui    a15, a3, 40
    mov.n   a13, a6
    addi.n  a15, a15, -1
    bge     a6, a15, .Lb_51ea7a
    mov.n   a11, a5
    subx8   a12, a6, a6
    addx8   a12, a12, a7
    l32i.n  a14, a12, 52
.Lb_51ea53:
    l32i    a8, a12, 108
    bne     a8, a14, .Lb_51ea7a
    l8ui    a9, a11, 2
    l8ui    a8, a12, 67
    l8ui    a2, a11, 0
    addi    a12, a12, 56
    add.n   a2, a2, a8
    bge     a9, a2, .Lb_51ea72
    s8i     a2, a11, 2
    l8ui    a15, a3, 40
    addi.n  a15, a15, -1
.Lb_51ea72:
    addi.n  a11, a11, 2
    addi    a13, a13, 1
    blt     a13, a15, .Lb_51ea53
.Lb_51ea7a:
    addi.n  a9, a6, -1
    bltz    a9, .Lb_51eaca
    addx2   a11, a9, a3
    subx8   a14, a6, a6
    subx8   a12, a9, a9
    addx8   a12, a12, a7
    addx8   a14, a14, a7
    l32i    a14, a14, 52
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopnez a6, .Lb_51eaca
    .end transform
    l32i.n  a13, a12, 52
    l8ui    a2, a12, 67
    bne     a13, a14, .Lb_51eaca
    l8ui    a8, a11, 0
    l8ui    a15, a11, 2
    add.n   a8, a8, a2
    bge     a15, a8, .Lb_51eac4
    bgeu    a15, a2, .Lb_51eab2
    s8i     a4, a11, 0
    movi.n  a2, 0
    j       .Lb_51eabb
.Lb_51eab2:
    sub     a2, a15, a2
    extui   a2, a2, 0, 8
    s8i     a2, a11, 0
.Lb_51eabb:
    l8ui    a15, a12, 66
    bgeu    a2, a15, .Lb_51eac4
    s8i     a15, a11, 0
.Lb_51eac4:
    addi    a12, a12, -56
    addi    a11, a11, -2
.Lb_51eaca:
    l32i.n  a9, a1, 8
    l8ui    a8, a5, 1
    bgeu    a8, a9, .Lb_51eb03
    addi.n  a9, a6, -1
    bltz    a9, .Lb_51eb03
    addx2   a11, a9, a3
    subx8   a14, a6, a6
    subx8   a12, a9, a9
    addx8   a12, a12, a7
    addx8   a14, a14, a7
    l32i    a14, a14, 52
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopnez a6, .Lb_51eb03
    .end transform
    l32i.n  a13, a12, 52
    bne     a13, a14, .Lb_51eb03
    l8ui    a8, a11, 1
    l8ui    a15, a11, 3
    addi    a12, a12, -56
    bgeu    a15, a8, .Lb_51eb00
    s8i     a15, a11, 1
.Lb_51eb00:
    addi    a11, a11, -2
.Lb_51eb03:
    l32i.n  a10, a3, 48
    l32i.n  a9, a1, 20
    l32i    a14, a7, 0x2d4
    sub     a9, a9, a10
    bltu    a9, a14, .Lb_51eb3b
    l8ui    a15, a3, 40
    movi.n  a13, 0
    blti    a15, 1, .Lb_51eb37
    mov.n   a12, a7
    mov.n   a11, a3
.Lb_51eb1c:
    addi.n  a13, a13, 1
    l8ui    a2, a11, 0
    l8ui    a8, a12, 66
    addi    a12, a12, 56
    bgeu    a8, a2, .Lb_51eb32
    addi.n  a9, a2, -1
    s8i     a9, a11, 0
    l8ui    a15, a3, 40
.Lb_51eb32:
    addi.n  a11, a11, 2
    blt     a13, a15, .Lb_51eb1c
.Lb_51eb37:
    l32i.n  a10, a1, 20
    s32i.n  a10, a3, 48
.Lb_51eb3b:
    l32i    a13, a3, 72
    l32i.n  a11, a1, 20
    srli    a12, a14, 1
    sub     a11, a11, a13
    bltu    a11, a12, .Lb_51eb75
    movi.n  a13, 0
    l8ui    a14, a3, 40
    l32i.n  a10, a1, 20
    blti    a14, 1, .Lb_51eb70
    mov.n   a11, a3
.Lb_51eb55:
    l8ui    a9, a11, 1
    addi.n  a13, a13, 1
    subx8   a9, a9, a9
    addi.n  a8, a9, 7
    movgez  a8, a9, a9
    srai    a8, a8, 3
    s8i     a8, a11, 1
    l8ui    a15, a3, 40
    addi.n  a11, a11, 2
    blt     a13, a15, .Lb_51eb55
.Lb_51eb70:
    s32i    a10, a3, 72
    retw.n
.Lb_51eb75:
    retw.n
.Lb_51eb77:
    addi.n  a12, a12, 2
    bge     a11, a12, .Lb_51eb7f
    j       .Lb_51e924
.Lb_51eb7f:
    mov.n   a12, a14
    j       .Lb_51e924
.Lb_51eb84:
    blti    a2, 10, .Lb_51eb89
    movi.n  a2, 9
.Lb_51eb89:
    srli    a13, a10, 3
    addx4   a8, a2, a9
    l32i.n  a8, a8, 0
    sub     a13, a10, a13
    srli    a8, a8, 3
    add.n   a8, a8, a13
    l32i.n  a13, a1, 20
    s8i     a8, a5, 1
    l8ui    a14, a3, 24
    l8ui    a15, a3, 26
    s8i     a15, a3, 27
    s8i     a12, a3, 24
    s8i     a14, a3, 26
    l8ui    a14, a3, 42
    s32i.n  a13, a3, 44
    beqz.n  a14, .Lb_51ebe3
    bne     a14, a6, .Lb_51ebe3
    bltui   a2, 2, .Lb_51ebc0
    s8i     a4, a3, 42
    j       .Lb_51ebe3
.Lb_51ebc0:
    s8i     a14, a3, 41
    addx2   a14, a14, a3
    l8ui    a10, a14, 1
    movi.n  a9, 45
    bgeu    a9, a10, .Lb_51ebd3
    movi.n  a13, 20
    s8i     a13, a14, 1
.Lb_51ebd3:
    s8i     a4, a3, 42
    l32i    a15, a7, 0x2d0
    l32i.n  a14, a1, 20
    srli    a15, a15, 1
    sub     a14, a14, a15
    s32i.n  a14, a3, 52
.Lb_51ebe3:
    bnez    a2, .Lb_51e989
    l8ui    a14, a3, 57
    movi    a8, 254
    bltu    a8, a14, .Lb_51ebf4
    addi.n  a9, a14, 1
    s8i     a9, a3, 57
.Lb_51ebf4:
    subx8   a15, a6, a6
    addx8   a15, a15, a7
    l8ui    a15, a15, 66
    bgeu    a12, a15, .Lb_51ec03
    j       .Lb_51e989
.Lb_51ec03:
    l8ui    a8, a3, 29
    sub     a8, a8, a6
    beqz    a8, .Lb_51e959
    s8i     a6, a3, 29
    s8i     a4, a3, 28
    s32i.n  a4, a3, 32
    movi.n  a9, 0
    movi.n  a14, 0
    j       .Lb_51e95e
    .size rc_tx_update, . - rc_tx_update

# ---- rc_get_lq_value  (code 0x91ec44, data view 0x51ec44, 10 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51ec44, "ax", @progbits
    .balign 4
    .global rc_get_lq_value
    .type rc_get_lq_value, @function
rc_get_lq_value:
    entry   a1, 32
    addmi   a2, a2, 0x1300
    l32i.n  a2, a2, 56
    retw.n
    .size rc_get_lq_value, . - rc_get_lq_value

# ---- rc_get_rate_table  (code 0x91ec94, data view 0x51ec94, 12 bytes)
#      module -; name confidence low; callers=1
    .section .text.o51ec94, "ax", @progbits
    .balign 4
    .global rc_get_rate_table
    .type rc_get_rate_table, @function
rc_get_rate_table:
    entry   a1, 32
    L32R    a2, lit_50387c
    l32i.n  a2, a2, 0
    l32i.n  a2, a2, 4
    retw.n
    .size rc_get_rate_table, . - rc_get_rate_table

# ---- cm_csa_init  (code 0x91eca0, data view 0x51eca0, 42 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51eca0, "ax", @progbits
    .balign 4
    .global cm_csa_init
    .type cm_csa_init, @function
cm_csa_init:
    entry   a1, 32
    movi.n  a11, 0
    movi.n  a12, 32
    L32R    a4, lit_5031e8
    L32R    a3, lit_5038c0
    l32i    a8, a4, 188
    mov.n   a10, a3
    callx8  a8
    mov.n   a12, a2
    L32R    a10, lit_5038c4
    addmi   a9, a2, 0x1300
    s32i.n  a3, a9, 24
    l32i    a8, a4, 0x140
    L32R    a11, lit_5038c8
    callx8  a8
    retw.n
    .size cm_csa_init, . - cm_csa_init

# ---- wlan_power_constraint_from_ie  (code 0x91eccc, data view 0x51eccc, 19 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o51eccc, "ax", @progbits
    .balign 4
    .global wlan_power_constraint_from_ie
    .type wlan_power_constraint_from_ie, @function
wlan_power_constraint_from_ie:
    entry   a1, 32
    l8ui    a4, a3, 1
    L32R    a2, lit_503560
    beqi    a4, 1, .Lb_51ecda
    retw.n
.Lb_51ecda:
    l8ui    a2, a3, 2
    retw.n
    .size wlan_power_constraint_from_ie, . - wlan_power_constraint_from_ie

# ---- wlan_apply_power_constraint  (code 0x91ece0, data view 0x51ece0, 19 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51ece0, "ax", @progbits
    .balign 4
    .global wlan_apply_power_constraint
    .type wlan_apply_power_constraint, @function
wlan_apply_power_constraint:
    entry   a1, 32
    extui   a10, a3, 0, 16
    call8   dc_get_tx_power_limit
    extui   a10, a10, 0, 8
    movi.n  a11, 1
    call8   pm_set_txpower_limit
    retw.n
    .size wlan_apply_power_constraint, . - wlan_apply_power_constraint

# ---- cm_csa_process_ie  (code 0x91ecf4, data view 0x51ecf4, 134 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o51ecf4, "ax", @progbits
    .balign 4
    .global cm_csa_process_ie
    .type cm_csa_process_ie, @function
cm_csa_process_ie:
    entry   a1, 48
    or      a10, a2, a2
    movi    a9, 148
    L32R    a6, lit_5038cc
    movi    a11, 0
    add     a6, a2, a6
    l32i    a5, a6, 116
    l32i    a4, a6, 0x388
    s8i     a11, a1, 0
    l8ui    a8, a3, 1
    add.n   a5, a5, a9
    addi    a8, a8, -3
    bnez    a8, .Lb_51ed78
    l8ui    a2, a3, 2
    l8ui    a7, a3, 3
    l8ui    a8, a4, 1
    l8ui    a3, a3, 4
    beqz.n  a8, .Lb_51ed2b
    call8   cm_csa_cancel
.Lb_51ed2b:
    mov.n   a11, a5
    addi.n  a10, a4, 3
    s8i     a7, a4, 1
    s8i     a2, a4, 0
    L32R    a2, lit_5031e8
    s8i     a3, a4, 2
    l32i    a8, a2, 192
    movi.n  a12, 6
    callx8  a8
    movi.n  a10, 2
    movi.n  a11, 9
    call8   pm_set_powermode
    movi.n  a10, 3
    mov.n   a11, a1
    call8   dc_get_param
    l32i    a9, a6, 116
    l32i    a13, a2, 0x134
    beqz.n  a9, .Lb_51ed78
    addi.n  a10, a4, 12
    l8ui    a11, a1, 0
    l16ui   a14, a9, 32
    bbsi    a11, 3, .Lb_51ed71
    l8ui    a11, a4, 2
    movi.n  a12, 0
    mull    a11, a11, a14
    callx8  a13
    retw.n
.Lb_51ed71:
    addi.n  a11, a14, 5
    movi.n  a12, 0
    callx8  a13
.Lb_51ed78:
    retw.n
    .size cm_csa_process_ie, . - cm_csa_process_ie

# ---- cm_csa_switch_channel  (code 0x91ed7c, data view 0x51ed7c, 264 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51ed7c, "ax", @progbits
    .balign 4
    .global cm_csa_switch_channel
    .type cm_csa_switch_channel, @function
cm_csa_switch_channel:
    entry   a1, 48
    extui   a5, a4, 0, 8
    call8   cm_get_cur_bss
    mov.n   a4, a10
    mov.n   a10, a5
    call8   wlan_chan_to_freq
    movi.n  a6, 0
    s8i     a6, a1, 0
    s32i.n  a6, a1, 4
    mov.n   a6, a10
    beqz    a4, .Lb_51ee68
    movi.n  a12, 6
    mov.n   a11, a3
    L32R    a3, lit_5031e8
    movi    a10, 148
    l32i    a8, a3, 200
    add.n   a10, a4, a10
    callx8  a8
    bnez    a10, .Lb_51ee68
    l32i.n  a9, a4, 8
    L32R    a7, lit_50327c
    bnez.n  a9, .Lb_51edbf
    L32R    a11, lit_5038d0
    memw
    l32i.n  a11, a11, 20
    memw
.Lb_51edbf:
    l16ui   a10, a9, 4
    extui   a12, a10, 0, 2
    bnez.n  a12, .Lb_51edd3
    bbci    a10, 6, .Lb_51edd3
    L32R    a13, lit_5038d4
    and     a13, a10, a13
    s16i    a13, a9, 4
.Lb_51edd3:
    mov.n   a10, a6
    call8   dc_freq_to_chan_record
    mov.n   a3, a10
    bnez.n  a10, .Lb_51edea
    memw
    addmi   a15, a7, 0x100
    addi    a15, a15, 17
    l32i.n  a15, a15, 0
    memw
.Lb_51edea:
    l16ui   a8, a3, 4
    movi    a6, 0x100
    bbci    a8, 8, .Lb_51edf5
    s32i.n  a3, a4, 8
.Lb_51edf5:
    movi.n  a10, 1
    movi.n  a11, 9
    call8   pm_set_powermode
    movi.n  a10, 3
    mov.n   a11, a1
    call8   dc_get_param
    movi.n  a10, 2
    addi.n  a11, a1, 4
    call8   cm_get_param
    mov.n   a10, a2
    movi.n  a11, 11
    movi.n  a12, 1
    call8   wlan_disconnect
    l8ui    a9, a1, 0
    bbsi    a9, 3, .Lb_51ee6a
    mov.n   a10, a2
    movi.n  a11, 0
    movi    a3, 0x1f0
    add.n   a3, a2, a3
    mov.n   a12, a3
    call8   wlan_profile_clear_wep
    call8   ro_clear_roam_table
    mov.n   a10, a3
    L32R    a8, lit_5031e8
    movi.n  a11, 0
    l32i    a8, a8, 188
    movi.n  a12, 80
    callx8  a8
    movi.n  a10, 1
    call8   btcoex_wlan_state
    retw.n
.Lb_51ee40:
    mov.n   a10, a5
    call8   dc_freq_to_chan_index
    s8i     a10, a1, 8
    addi.n  a11, a1, 8
    movi.n  a10, 4
    call8   dc_set_param
    call8   dc_chan_list_build_default
    l16ui   a10, a3, 4
    bnone   a10, a6, .Lb_51ee7f
    extui   a9, a10, 0, 2
    bnez.n  a9, .Lb_51ee60
    bbsi    a10, 6, .Lb_51ee7f
.Lb_51ee60:
    mov.n   a10, a4
    movi    a11, 0x400
    call8   cm_handoff_source
.Lb_51ee68:
    retw.n
.Lb_51ee6a:
    l16ui   a10, a3, 4
    l32i.n  a11, a1, 4
    bbci    a10, 8, .Lb_51ee40
    bbci    a11, 0, .Lb_51ee40
    call8   co_cancel_op
    mov.n   a10, a4
    call8   cm_connect_request
    retw.n
.Lb_51ee7f:
    call8   cm_reconnect
    retw.n
    .size cm_csa_switch_channel, . - cm_csa_switch_channel

# ---- cm_csa_timer_cb  (code 0x91ee84, data view 0x51ee84, 46 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o51ee84, "ax", @progbits
    .balign 4
    .global cm_csa_timer_cb
    .type cm_csa_timer_cb, @function
cm_csa_timer_cb:
    entry   a1, 32
    addmi   a2, a3, 0x1300
    l32i.n  a2, a2, 24
    mov.n   a10, a3
    l8ui    a12, a2, 1
    addi.n  a3, a2, 3
    mov.n   a11, a3
    call8   cm_csa_switch_channel
    mov.n   a10, a3
    L32R    a8, lit_5031e8
    movi.n  a11, 0
    s8i     a11, a2, 1
    s8i     a11, a2, 2
    s8i     a11, a2, 0
    l32i    a8, a8, 188
    movi.n  a12, 6
    callx8  a8
    retw.n
    .size cm_csa_timer_cb, . - cm_csa_timer_cb

# ---- cm_csa_cancel  (code 0x91eeb4, data view 0x51eeb4, 54 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51eeb4, "ax", @progbits
    .balign 4
    .global cm_csa_cancel
    .type cm_csa_cancel, @function
cm_csa_cancel:
    entry   a1, 32
    addmi   a9, a2, 0x1300
    l32i.n  a2, a9, 24
    l8ui    a8, a2, 1
    beqz.n  a8, .Lb_51eee8
    L32R    a3, lit_5031e8
    l32i    a8, a3, 0x138
    addi.n  a10, a2, 12
    callx8  a8
    movi.n  a10, 1
    movi.n  a11, 9
    call8   pm_set_powermode
    addi.n  a10, a2, 3
    movi.n  a11, 0
    s8i     a11, a2, 1
    s8i     a11, a2, 2
    s8i     a11, a2, 0
    l32i    a8, a3, 188
    movi.n  a12, 6
    callx8  a8
.Lb_51eee8:
    retw.n
    .size cm_csa_cancel, . - cm_csa_cancel

# ---- mgmt_send_tpc_report  (code 0x91eeec, data view 0x51eeec, 69 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51eeec, "ax", @progbits
    .balign 4
    .global mgmt_send_tpc_report
    .type mgmt_send_tpc_report, @function
mgmt_send_tpc_report:
    entry   a1, 48
    movi    a11, 0x300
    slli    a10, a3, 16
    L32R    a8, lit_50328c
    movi.n  a9, 2
    s8i     a9, a1, 9
    l32i.n  a8, a8, 0
    movi.n  a9, 35
    or      a10, a10, a11
    s32i.n  a10, a1, 0
    s8i     a9, a1, 8
    l32i    a8, a8, 0x140
    movi.n  a10, 0
    callx8  a8
    movi.n  a13, 0
    addi.n  a12, a1, 8
    movi    a11, 0x244
    srli    a14, a10, 1
    s8i     a14, a1, 10
    mov.n   a10, a2
    add.n   a11, a2, a11
    s32i.n  a12, a1, 4
    s8i     a13, a1, 11
    movi    a12, 208
    mov.n   a13, a1
    call8   ieee80211_send_mgmt
    retw.n
    .size mgmt_send_tpc_report, . - mgmt_send_tpc_report

# ---- mgmt_send_tpc_request  (code 0x91ef34, data view 0x51ef34, 39 bytes)
#      module -; name confidence low; callers=1
    .section .text.o51ef34, "ax", @progbits
    .balign 4
    .global mgmt_send_tpc_request
    .type mgmt_send_tpc_request, @function
mgmt_send_tpc_request:
    entry   a1, 48
    mov.n   a10, a2
    movi.n  a13, 0
    addi.n  a12, a1, 8
    movi    a11, 0x244
    movi.n  a14, 34
    L32R    a15, lit_5038d8
    s32i.n  a15, a1, 0
    s8i     a14, a1, 8
    add.n   a11, a2, a11
    s32i.n  a12, a1, 4
    s8i     a13, a1, 9
    movi    a12, 208
    mov.n   a13, a1
    call8   ieee80211_send_mgmt
    retw.n
    .size mgmt_send_tpc_request, . - mgmt_send_tpc_request

# ---- mgmt_add_erp_ie  (code 0x91ef5c, data view 0x51ef5c, 22 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51ef5c, "ax", @progbits
    .balign 4
    .global mgmt_add_erp_ie
    .type mgmt_add_erp_ie, @function
mgmt_add_erp_ie:
    entry   a1, 32
    movi.n  a8, 42
    movi.n  a2, 6
    movi.n  a4, 1
    s8i     a4, a3, 1
    s8i     a2, a3, 2
    s8i     a8, a3, 0
    addi.n  a2, a3, 3
    retw.n
    .size mgmt_add_erp_ie, . - mgmt_add_erp_ie

# ---- wlan_chan_to_freq  (code 0x91f128, data view 0x51f128, 50 bytes)  found by: call
#      module -; name confidence low; callers=5
    .section .text.o51f128, "ax", @progbits
    .balign 4
    .global wlan_chan_to_freq
    .type wlan_chan_to_freq, @function
wlan_chan_to_freq:
    entry   a1, 32
    movi.n  a3, 14
    bne     a2, a3, .Lb_51f135
    L32R    a2, lit_5038e0
    retw.n
.Lb_51f135:
    movi.n  a4, 13
    blt     a4, a2, .Lb_51f14f
    L32R    a4, lit_5038e4
.Lb_51f13d:
    addx4   a2, a2, a2
    add.n   a2, a2, a4
    retw.n
.Lb_51f144:
    L32R    a3, lit_5038e8
    addx4   a2, a2, a2
    addx4   a2, a2, a3
    retw.n
.Lb_51f14f:
    movi.n  a4, 26
    bge     a4, a2, .Lb_51f144
    L32R    a4, lit_5033b8
    j       .Lb_51f13d
    .size wlan_chan_to_freq, . - wlan_chan_to_freq

# ---- wlan_freq_to_chan  (code 0x91f15c, data view 0x51f15c, 125 bytes)  found by: call
#      module -; name confidence low; callers=8
    .section .text.o51f15c, "ax", @progbits
    .balign 4
    .global wlan_freq_to_chan
    .type wlan_freq_to_chan, @function
wlan_freq_to_chan:
    entry   a1, 32
    l16ui   a12, a2, 0
    L32R    a10, lit_5038e0
    L32R    a11, lit_5038ec
    L32R    a14, lit_5038f0
    l16ui   a9, a2, 4
    L32R    a13, lit_5038f4
    extui   a9, a9, 0, 2
    beqi    a9, 1, .Lb_51f1af
    beqi    a9, 3, .Lb_51f1af
    beqi    a9, 2, .Lb_51f1af
    L32R    a15, lit_5038f8
    bnez.n  a9, .Lb_51f18d
    add.n   a10, a12, a15
    movi.n  a11, 5
    call8   lib_divsi3
    mov.n   a2, a10
    retw.n
.Lb_51f18d:
    beq     a12, a10, .Lb_51f1d5
    bltu    a11, a12, .Lb_51f19e
    add.n   a10, a12, a14
    movi.n  a11, 5
    call8   lib_divsi3
    mov.n   a2, a10
    retw.n
.Lb_51f19e:
    L32R    a10, lit_5038fc
    bltu    a10, a12, .Lb_51f1ca
    add.n   a10, a12, a13
    movi.n  a11, 20
    call8   lib_divsi3
.Lb_51f1ab:
    addi.n  a2, a10, 15
    retw.n
.Lb_51f1af:
    beq     a12, a10, .Lb_51f1d5
    bltu    a11, a12, .Lb_51f1c0
    add.n   a10, a12, a14
    movi.n  a11, 5
    call8   lib_divsi3
    mov.n   a2, a10
    retw.n
.Lb_51f1c0:
    add.n   a10, a12, a13
    movi.n  a11, 20
    call8   lib_divsi3
    j       .Lb_51f1ab
.Lb_51f1ca:
    add.n   a10, a12, a15
    movi.n  a11, 5
    call8   lib_divsi3
    mov.n   a2, a10
    retw.n
.Lb_51f1d5:
    movi.n  a2, 14
    retw.n
    .size wlan_freq_to_chan, . - wlan_freq_to_chan

# ---- txrx_delay_bin  (code 0x91f1dc, data view 0x51f1dc, 34 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51f1dc, "ax", @progbits
    .balign 4
    .global txrx_delay_bin
    .type txrx_delay_bin, @function
txrx_delay_bin:
    entry   a1, 32
    movi.n  a3, 10
    bltu    a3, a2, .Lb_51f1e8
    movi.n  a2, 0
    retw.n
.Lb_51f1e8:
    movi.n  a4, 20
    bltu    a4, a2, .Lb_51f1f1
    movi.n  a2, 1
    retw.n
.Lb_51f1f1:
    movi.n  a8, 40
    bltu    a8, a2, .Lb_51f1fa
    movi.n  a2, 2
    retw.n
.Lb_51f1fa:
    movi.n  a2, 3
    retw.n
    .size txrx_delay_bin, . - txrx_delay_bin
