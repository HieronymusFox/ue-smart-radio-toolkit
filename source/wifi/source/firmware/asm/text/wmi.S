# wmi.S - functions of module WMI; one section per function (.text.o<stock address>), placed by athwlan.ld

# ---- wmi_data_opt_frame  (code 0x91b294, data view 0x51b294, 254 bytes)  found by: call
#      module WMI; name confidence medium; handler of data-endpoint messages of type 3
    .section .text.o51b294, "ax", @progbits
    .balign 4
    .global wmi_data_opt_frame
    .type wmi_data_opt_frame, @function
wmi_data_opt_frame:
    entry   a1, 32
    L32R    a4, lit_503634
    add.n   a4, a2, a4
    l32i    a8, a4, 0x124
    bnez.n  a8, .Lb_51b2bc
    l8ui    a8, a3, 2
    addi    a8, a8, -3
    extui   a8, a8, 0, 8
    bgeui   a8, 2, .Lb_51b2bc
    L32R    a8, lit_5031e8
    movi.n  a10, 38
    l32i    a8, a8, 0x288
    movi.n  a11, 2
    callx8  a8
    retw.n
.Lb_51b2bc:
    call8   txrx_opt_frame_get
    mov.n   a5, a10
    s32i    a3, a4, 0x128
    l32i.n  a11, a3, 16
    l16ui   a13, a3, 0
    l32i    a12, a11, 76
    s16i    a13, a4, 0x12c
    l16ui   a9, a11, 74
    addi    a12, a12, 18
    s8i     a12, a11, 76
    srli    a13, a12, 8
    s8i     a13, a11, 77
    addi    a9, a9, -18
    srli    a14, a13, 8
    s8i     a14, a11, 78
    s8i     a9, a11, 74
    srli    a15, a14, 8
    s8i     a15, a11, 79
    srli    a12, a9, 8
    s8i     a12, a11, 75
    l8ui    a9, a3, 2
    movi    a6, 0x1f0
    bnei    a9, 1, .Lb_51b311
    add.n   a13, a2, a6
    mov.n   a10, a2
    addi.n  a11, a3, 3
    addi.n  a12, a3, 9
    movi.n  a14, 0
    movi.n  a15, 0
    call8   mgmt_send_probe_req
    j       .Lb_51b388
.Lb_51b311:
    bnei    a9, 2, .Lb_51b33b
    add.n   a12, a2, a6
    mov.n   a10, a2
    l32i    a11, a4, 208
    call8   wlan_bss_set_current
    mov.n   a10, a2
    l32i    a11, a4, 208
    movi.n  a12, 1
    call8   mgmt_build_beacon_body
    mov.n   a11, a10
    beqz    a10, .Lb_51b388
    mov.n   a10, a2
    addi.n  a12, a3, 3
    addi.n  a13, a3, 9
    movi.n  a14, 80
    call8   mgmt_probe_add_header_and_send
    j       .Lb_51b388
.Lb_51b33b:
    bnei    a9, 3, .Lb_51b34f
    l8ui    a14, a10, 4
    beqz.n  a14, .Lb_51b35e
    mov.n   a10, a2
    movi.n  a11, 0
    movi.n  a12, 0
    call8   txrx_opt_frame_stop
    j       .Lb_51b365
.Lb_51b34f:
    bnei    a9, 4, .Lb_51b388
    mov.n   a10, a2
    mov.n   a11, a3
    movi.n  a12, 1
    call8   txrx_opt_frame_stop
    j       .Lb_51b388
.Lb_51b35e:
    movi.n  a10, 2
    movi.n  a11, 10
    call8   pm_set_powermode
.Lb_51b365:
    mov.n   a10, a2
    call8   txrx_opt_frame_vo_params
    movi.n  a10, 2
    call8   pm_set_all_beacon_policy
    mov.n   a10, a2
    addi.n  a11, a3, 3
    addi.n  a12, a3, 9
    movi.n  a13, 0
    movi.n  a14, 64
    movi.n  a15, 16
    call8   mgmt_send_probe_req
    movi.n  a15, 1
    l32i    a8, a4, 0x128
    s32i.n  a8, a5, 0
    s8i     a15, a5, 4
.Lb_51b388:
    movi.n  a9, 0
    s32i    a9, a4, 0x128
    s16i    a9, a4, 0x12c
    retw.n
    .size wmi_data_opt_frame, . - wmi_data_opt_frame

# ---- wmi_cmd_params  (code 0x91b860, data view 0x51b860, 82 bytes)  found by: call
#      module WMI; name confidence high; dbglog:WMI_CMD_PARAMS,WMI_CMD_PARAMS_DUMP_END,WMI_CMD_PARAMS_DUMP_START; callers=10
    .section .text.o51b860, "ax", @progbits
    .balign 4
    .global wmi_cmd_params
    .type wmi_cmd_params, @function
wmi_cmd_params:
    entry   a1, 48
    L32R    a10, lit_5036a0
    mov.n   a12, a4
    mov.n   a11, a2
    L32R    a2, lit_5031e8
    movi.n  a5, 0
    l32i    a8, a2, 0x1b0
    s32i.n  a5, a1, 0
    callx8  a8
    s32i.n  a5, a1, 0
    beqz.n  a4, .Lb_51b8a7
.Lb_51b87b:
    s32i.n  a5, a1, 4
    s32i.n  a5, a1, 8
    mov.n   a10, a3
    mov.n   a11, a4
    mov.n   a12, a1
    addi.n  a13, a1, 8
    call8   wmi_cmd_params_get_word
    mov.n   a10, a3
    mov.n   a11, a4
    mov.n   a12, a1
    addi.n  a13, a1, 4
    call8   wmi_cmd_params_get_word
    L32R    a10, lit_5036a4
    l32i.n  a11, a1, 8
    l32i    a8, a2, 0x1b0
    l32i.n  a12, a1, 4
    callx8  a8
    l32i.n  a9, a1, 0
    bltu    a9, a4, .Lb_51b87b
.Lb_51b8a7:
    l32i    a8, a2, 0x1a8
    L32R    a10, lit_5036a8
    callx8  a8
    retw.n
    .size wmi_cmd_params, . - wmi_cmd_params

# ---- wmi_cmd_extension  (code 0x91b8b4, data view 0x51b8b4, 275 bytes)  found by: jump-table base, pointer in data
#      module WMI; name confidence high; dbglog:WMI_CMD_RX_XTND,WMI_CMD_RX_XTND_PKT_TOO_SHORT,WMI_EXTENDED_CMD_NOT_HANDLED; callers=1
    .section .text.o51b8b4, "ax", @progbits
    .balign 4
    .global wmi_cmd_extension
    .type wmi_cmd_extension, @function
wmi_cmd_extension:
    entry   a1, 48
    extui   a6, a3, 0, 16
    L32R    a2, lit_5031e8
    bgeui   a5, 4, .Lb_51b8cb
    l32i    a8, a2, 0x1a8
    L32R    a10, lit_5036ac
    callx8  a8
    retw.n
.Lb_51b8cb:
    L32R    a10, lit_5036b0
    l32i.n  a3, a4, 0
    l32i    a8, a2, 0x1ac
    mov.n   a11, a3
    callx8  a8
    mov.n   a10, a6
    mov.n   a11, a4
    mov.n   a12, a5
    call8   wmi_cmd_params
    L32R    a9, lit_5036b4
    movi.n  a11, 27
    add.n   a9, a3, a9
    bgeui   a9, 7, .Lb_51b8fe
    L32R    a12, lit_5036b8
    L32R    a13, lit_5036bc
    addx4   a12, a9, a12
    l32i.n  a12, a12, 0
    L32R    a10, lit_503360
    add.n   a12, a12, a13
    jx      a12
.Lb_51b8fe:
    mov.n   a11, a3
    l32i    a8, a2, 0x1ac
    L32R    a10, lit_5036c0
    callx8  a8
    retw.n
.Lb_51b90b:
    l32i.n  a10, a4, 4
    l32i.n  a11, a4, 8
    l32i.n  a12, a4, 12
    l32i    a8, a2, 0x184
    l32i.n  a13, a4, 16
    callx8  a8
    l32i    a8, a2, 0x280
    callx8  a8
    retw.n
.Lb_51b921:
    addi.n  a11, a4, 4
    mov.n   a10, a1
    l32i    a8, a2, 192
    movi.n  a12, 8
    callx8  a8
    l32i    a8, a2, 0x1b8
    mov.n   a10, a1
    callx8  a8
    retw.n
.Lb_51b937:
    l32i    a8, a2, 0x2c4
    addi.n  a10, a4, 4
    callx8  a8
    retw.n
.Lb_51b941:
    l32i    a8, a2, 0x19c
    l32i.n  a10, a4, 4
    callx8  a8
    retw.n
.Lb_51b94b:
    l32i.n  a3, a4, 4
    bgez    a3, .Lb_51b95b
    L32R    a9, lit_5036c4
    memw
    l32i.n  a9, a9, 20
    memw
.Lb_51b95b:
    bge     a11, a3, .Lb_51b969
    memw
    addi    a11, a10, 125
    l32i.n  a11, a11, 36
    memw
.Lb_51b969:
    l32i    a8, a2, 0x190
    mov.n   a10, a3
    callx8  a8
    mov.n   a11, a10
    l32i    a8, a2, 0x284
    mov.n   a10, a3
    callx8  a8
    retw.n
.Lb_51b97d:
    l32i.n  a10, a4, 4
    L32R    a12, lit_5036c8
    bgez    a10, .Lb_51b993
    L32R    a13, lit_5036cc
    L32R    a9, lit_5036d0
    memw
    l32i.n  a9, a9, 52
    memw
.Lb_51b993:
    bge     a11, a10, .Lb_51b9a5
    memw
    addmi   a14, a12, 0x300
    addi    a14, a14, 125
    l32i    a14, a14, 68
    memw
.Lb_51b9a5:
    l32i    a8, a2, 0x18c
    l32i.n  a11, a4, 8
    callx8  a8
    l32i    a8, a2, 0x280
    callx8  a8
    retw.n
.Lb_51b9b5:
    l32i    a8, a2, 0x188
    callx8  a8
    mov.n   a11, a10
    l32i    a8, a2, 0x284
    movi.n  a10, -1
    callx8  a8
    retw.n
    .size wmi_cmd_extension, . - wmi_cmd_extension

# ---- wmi_in_sync  (code 0x91baa4, data view 0x51baa4, 117 bytes)  found by: call
#      module WMI; name confidence high; dbglog:WMI_IN_SYNC; callers=3
    .section .text.o51baa4, "ax", @progbits
    .balign 4
    .global wmi_in_sync
    .type wmi_in_sync, @function
wmi_in_sync:
    entry   a1, 32
    L32R    a4, lit_5031e8
    l32i    a8, a4, 0x1a8
    L32R    a10, lit_5036e0
    callx8  a8
    l8ui    a3, a2, 5
    l8ui    a10, a2, 4
    L32R    a12, lit_50331c
    and     a9, a10, a3
    beq     a3, a9, .Lb_51bacd
    L32R    a11, lit_5036e4
    memw
    l32i.n  a11, a11, 0
    memw
.Lb_51bacd:
    movi.n  a9, 0
    movi.n  a11, -1
    xor     a11, a3, a11
    and     a10, a10, a11
    s8i     a10, a2, 4
    l32i    a8, a4, 0x25c
    s32i.n  a9, a2, 8
    callx8  a8
    l32i    a8, a4, 0x204
    callx8  a8
    L32R    a2, lit_503648
    bbci    a3, 3, .Lb_51baf6
    l32i    a8, a4, 0x204
    l32i.n  a10, a2, 12
    callx8  a8
.Lb_51baf6:
    bbci    a3, 2, .Lb_51bb01
    l32i    a8, a4, 0x204
    l32i.n  a10, a2, 8
    callx8  a8
.Lb_51bb01:
    bbci    a3, 1, .Lb_51bb0c
    l32i    a8, a4, 0x204
    l32i.n  a10, a2, 4
    callx8  a8
.Lb_51bb0c:
    bbci    a3, 0, .Lb_51bb17
    l32i    a8, a4, 0x204
    l32i.n  a10, a2, 0
    callx8  a8
.Lb_51bb17:
    retw.n
    .size wmi_in_sync, . - wmi_in_sync

# ---- wmi_cmd_synchronize  (code 0x91bb1c, data view 0x51bb1c, 51 bytes)  found by: pointer in data
#      module WMI; name confidence high; callers=1
    .section .text.o51bb1c, "ax", @progbits
    .balign 4
    .global wmi_cmd_synchronize
    .type wmi_cmd_synchronize, @function
wmi_cmd_synchronize:
    entry   a1, 32
    L32R    a2, lit_5036e8
    L32R    a3, lit_5031e8
    l8ui    a9, a4, 0
    l32i    a8, a3, 0x25c
    s8i     a9, a2, 9
    callx8  a8
    l32i    a8, a3, 0x200
    callx8  a8
    l8ui    a9, a2, 9
    movi.n  a11, 1
    l8ui    a10, a2, 8
    s32i.n  a11, a2, 12
    and     a10, a10, a9
    bne     a9, a10, .Lb_51bb4d
    L32R    a10, lit_503678
    call8   wmi_in_sync
.Lb_51bb4d:
    retw.n
    .size wmi_cmd_synchronize, . - wmi_cmd_synchronize

# ---- wmi_data_rx  (code 0x91bc04, data view 0x51bc04, 174 bytes)  found by: pointer in data
#      module WMI; name confidence high; data-endpoint receive callback; classifies by WMI data header bits 0..1 (data/sync/control)
    .section .text.o51bc04, "ax", @progbits
    .balign 4
    .global wmi_data_rx
    .type wmi_data_rx, @function
wmi_data_rx:
    entry   a1, 32
    beqz    a3, .Lb_51bc5b
    l32i.n  a8, a3, 0
    l16ui   a15, a3, 8
    bnez.n  a8, .Lb_51bc52
    beqz.n  a15, .Lb_51bc52
    l32i.n  a14, a3, 4
    L32R    a4, lit_503678
    l8ui    a6, a14, 1
    L32R    a5, lit_5031e8
    extui   a9, a6, 0, 2
    bnez.n  a9, .Lb_51bc5d
    mov.n   a12, a3
    extui   a13, a6, 2, 3
    mov.n   a11, a2
    addi.n  a9, a14, 2
    addi    a10, a15, -2
    s16i    a10, a3, 8
    s32i.n  a9, a3, 4
    l32i.n  a10, a4, 0
    call8   txrx_data_from_host
    beqz.n  a10, .Lb_51bc44
    l32i    a8, a5, 0x1a8
    L32R    a10, lit_5036f0
    callx8  a8
.Lb_51bc44:
    movi.n  a3, 0
    j       .Lb_51bc52
.Lb_51bc49:
    l32i    a8, a5, 0x1a8
    L32R    a10, lit_5036f4
    callx8  a8
.Lb_51bc52:
    beqz.n  a3, .Lb_51bc5b
    mov.n   a10, a3
    mov.n   a11, a2
    call8   wmi_data_return_buffers
.Lb_51bc5b:
    retw.n
.Lb_51bc5d:
    bnei    a9, 3, .Lb_51bc6a
    l32i.n  a10, a4, 0
    addi.n  a11, a14, 2
    call8   wmi_data_opt_frame
    j       .Lb_51bc44
.Lb_51bc6a:
    bnei    a9, 2, .Lb_51bc49
    L32R    a10, lit_5036f8
    L32R    a6, lit_50364c
    l32i    a8, a5, 0x1ac
    addx4   a6, a2, a6
    l32i.n  a11, a6, 0
    callx8  a8
    l32i    a8, a5, 0x200
    mov.n   a10, a2
    callx8  a8
    l32i.n  a9, a4, 8
    l8ui    a10, a4, 4
    l32i.n  a12, a6, 0
    movi.n  a11, 1
    ssl     a12
    sll     a11, a11
    or      a10, a10, a11
    extui   a10, a10, 0, 8
    s8i     a10, a4, 4
    bnei    a9, 1, .Lb_51bc52
    l8ui    a13, a4, 5
    and     a14, a10, a13
    bne     a13, a14, .Lb_51bc52
    mov.n   a10, a4
    call8   wmi_in_sync
    j       .Lb_51bc52
    .size wmi_data_rx, . - wmi_data_rx

# ---- wmi_set_power_mode  (code 0x91bcc4, data view 0x51bcc4, 100 bytes)  found by: call
#      module WMI; name confidence high; WMI 0x12; logs WMI ids 26/27; calls pm_enable
    .section .text.o51bcc4, "ax", @progbits
    .balign 4
    .global wmi_set_power_mode
    .type wmi_set_power_mode, @function
wmi_set_power_mode:
    entry   a1, 32
    L32R    a4, lit_5036fc
    l8ui    a10, a3, 0
    l32i.n  a8, a4, 0
    L32R    a5, lit_503700
    beq     a8, a10, .Lb_51bd26
    L32R    a11, lit_5031e8
    L32R    a2, lit_503288
    l32i    a11, a11, 0x1a8
    bnei    a10, 2, .Lb_51bd08
    L32R    a10, lit_503704
    callx8  a11
    memw
    l32i    a13, a2, 0x2c4
    s32i.n  a13, a5, 0
    movi.n  a14, 1
    or      a13, a13, a14
    memw
    s32i    a13, a2, 0x2c4
    movi.n  a10, 0
    memw
    l32i    a12, a2, 0x2c4
    call8   pm_enable
    j       .Lb_51bd21
.Lb_51bd08:
    L32R    a10, lit_503708
    callx8  a11
    l32i.n  a8, a5, 0
    memw
    s32i    a8, a2, 0x2c4
    movi.n  a10, 1
    memw
    l32i    a15, a2, 0x2c4
    call8   pm_enable
.Lb_51bd21:
    l8ui    a9, a3, 0
    s32i.n  a9, a4, 0
.Lb_51bd26:
    retw.n
    .size wmi_set_power_mode, . - wmi_set_power_mode

# ---- wmi_set_powersave_timers  (code 0x91bd28, data view 0x51bd28, 47 bytes)  found by: call
#      module WMI; name confidence high; WMI 0x15 -> pm_set_params [3..6]
    .section .text.o51bd28, "ax", @progbits
    .balign 4
    .global wmi_set_powersave_timers
    .type wmi_set_powersave_timers, @function
wmi_set_powersave_timers:
    entry   a1, 80
    mov.n   a10, a1
    L32R    a8, lit_5031e8
    movi.n  a11, 0
    l32i    a8, a8, 188
    movi.n  a12, 36
    callx8  a8
    l16ui   a11, a2, 2
    l16ui   a12, a2, 0
    s32i.n  a12, a1, 12
    s32i.n  a11, a1, 16
    l32i.n  a10, a2, 4
    addi.n  a10, a10, 1
    s32i.n  a10, a1, 20
    l32i.n  a9, a2, 8
    mov.n   a10, a1
    addi.n  a9, a9, 1
    s32i.n  a9, a1, 24
    call8   pm_set_params
    retw.n
    .size wmi_set_powersave_timers, . - wmi_set_powersave_timers

# ---- wmi_set_power_params  (code 0x91bd58, data view 0x51bd58, 42 bytes)  found by: call
#      module WMI; name confidence high; WMI 0x14 -> pm_set_params [0..2]
    .section .text.o51bd58, "ax", @progbits
    .balign 4
    .global wmi_set_power_params
    .type wmi_set_power_params, @function
wmi_set_power_params:
    entry   a1, 80
    mov.n   a10, a1
    L32R    a8, lit_5031e8
    movi.n  a11, 0
    l32i    a8, a8, 188
    movi.n  a12, 36
    callx8  a8
    mov.n   a10, a1
    l16ui   a9, a2, 0
    l16ui   a12, a2, 2
    l16ui   a11, a2, 4
    addi.n  a12, a12, 1
    s32i.n  a11, a1, 8
    s32i.n  a9, a1, 0
    s32i.n  a12, a1, 4
    call8   pm_set_params
    retw.n
    .size wmi_set_power_params, . - wmi_set_power_params

# ---- wmi_cmd_get_statistics  (code 0x91bda8, data view 0x51bda8, 64 bytes)  found by: pointer in data
#      module WMI; name confidence high; callers=1
    .section .text.o51bda8, "ax", @progbits
    .balign 4
    .global wmi_cmd_get_statistics
    .type wmi_cmd_get_statistics, @function
wmi_cmd_get_statistics:
    entry   a1, 32
    L32R    a3, lit_5031e8
    movi.n  a10, 3
    l32i    a8, a3, 0x24c
    movi    a11, 217
    callx8  a8
    mov.n   a2, a10
    bnez.n  a10, .Lb_51bdce
    L32R    a11, lit_503714
    L32R    a12, lit_50339c
    L32R    a10, lit_503718
    memw
    l32i.n  a10, a10, 52
    memw
.Lb_51bdce:
    L32R    a10, lit_503678
    l32i.n  a11, a2, 16
    l32i.n  a10, a10, 0
    call8   txrx_fill_target_stats
    mov.n   a10, a2
    L32R    a11, lit_50371c
    l32i    a8, a3, 0x250
    movi    a12, 217
    callx8  a8
    retw.n
    .size wmi_cmd_get_statistics, . - wmi_cmd_get_statistics

# ---- wmi_cmd_error_report  (code 0x91be9c, data view 0x51be9c, 12 bytes)  found by: pointer in data
#      module WMI; name confidence high; callers=1
    .section .text.o51be9c, "ax", @progbits
    .balign 4
    .global wmi_cmd_error_report
    .type wmi_cmd_error_report, @function
wmi_cmd_error_report:
    entry   a1, 32
    L32R    a3, lit_5036e8
    l32i.n  a2, a4, 0
    s32i.n  a2, a3, 0
    retw.n
    .size wmi_cmd_error_report, . - wmi_cmd_error_report

# ---- wmi_event_send_filter  (code 0x91bea8, data view 0x51bea8, 50 bytes)  found by: pointer in data
#      module WMI; name confidence high; dbglog:WMI_EVENT_SEND,WMI_EVENT_SEND_XTND; callers=2
    .section .text.o51bea8, "ax", @progbits
    .balign 4
    .global wmi_event_send_filter
    .type wmi_event_send_filter, @function
wmi_event_send_filter:
    entry   a1, 32
    mov.n   a10, a3
    call8   wow_event_filter
    beqz.n  a10, .Lb_51bed6
    L32R    a12, lit_5031e8
    L32R    a8, lit_50373c
    l32i    a12, a12, 0x1ac
    bne     a3, a8, .Lb_51beca
    l16ui   a11, a4, 0
    L32R    a10, lit_503740
    callx8  a12
    j       .Lb_51bed2
.Lb_51beca:
    L32R    a10, lit_503744
    mov.n   a11, a3
    callx8  a12
.Lb_51bed2:
    movi.n  a2, 0
    retw.n
.Lb_51bed6:
    movi.n  a2, 1
    retw.n
    .size wmi_event_send_filter, . - wmi_event_send_filter

# ---- wmi_cmd_main  (code 0x91bedc, data view 0x51bedc, 577 bytes)  found by: pointer in data
#      module WMI; name confidence high; callers=1
    .section .text.o51bedc, "ax", @progbits
    .balign 4
    .global wmi_cmd_main
    .type wmi_cmd_main, @function
wmi_cmd_main:
    entry   a1, 32
    mov.n   a11, a4
    mov.n   a12, a5
    extui   a2, a3, 0, 16
    mov.n   a10, a2
    call8   wmi_cmd_params
    L32R    a3, lit_5031e8
    L32R    a13, lit_503678
    movi.n  a8, 31
    blt     a2, a8, .Lb_51bf02
    bgei    a2, 32, .Lb_51bf3c
    l32i.n  a10, a13, 0
    mov.n   a11, a4
    call8   wmi_delete_bad_ap
    retw.n
.Lb_51bf02:
    movi.n  a10, 13
    blt     a2, a10, .Lb_51bf13
    blt     a10, a2, .Lb_51bf5e
    l32i.n  a10, a13, 0
    mov.n   a11, a4
    call8   wmi_set_disc_timeout
    retw.n
.Lb_51bf13:
    blti    a2, 7, .Lb_51bf2a
    blti    a2, 8, .Lb_51bf1c
    j       .Lb_51bfbd
.Lb_51bf1c:
    or      a10, a13, a13
    or      a11, a4, a4
    or      a12, a5, a5
    call8   wmi_cmd_start_scan
    retw.n
.Lb_51bf2a:
    blti    a2, 2, .Lb_51bf50
    bgei    a2, 3, .Lb_51bf99
    l32i    a10, a13, 0
    or      a11, a4, a4
    call8   wmi_reconnect
    retw
.Lb_51bf3c:
    movi.n  a10, 55
    blt     a2, a10, .Lb_51bf73
    bge     a10, a2, .Lb_51bf47
    j       .Lb_51c00b
.Lb_51bf47:
    l32i.n  a10, a13, 0
    mov.n   a11, a4
    call8   wmi_set_reassoc_mode
    retw.n
.Lb_51bf50:
    bnei    a2, 1, .Lb_51bf85
    mov.n   a10, a13
    mov.n   a11, a4
    mov.n   a12, a5
    call8   wmi_cmd_connect
    retw.n
.Lb_51bf5e:
    movi.n  a10, 27
    blt     a2, a10, .Lb_51bfa6
    bge     a10, a2, .Lb_51bf69
    j       .Lb_51c057
.Lb_51bf69:
    l8ui    a10, a4, 0
    movi.n  a11, 0
    call8   pm_set_txpower_limit
    retw.n
.Lb_51bf73:
    movi.n  a10, 42
    blt     a2, a10, .Lb_51bfce
    bge     a10, a2, .Lb_51bf7e
    j       .Lb_51c083
.Lb_51bf7e:
    mov.n   a10, a13
    call8   wmi_get_roam_table
    retw.n
.Lb_51bf85:
    L32R    a10, lit_50374c
    L32R    a9, lit_503750
    L32R    a11, lit_503748
    memw
    l32i    a11, a11, 68
    memw
    retw.n
.Lb_51bf99:
    bnei    a2, 3, .Lb_51bf85
    l32i.n  a10, a13, 0
    call8   wmi_disconnect
    retw.n
    .byte 0, 0, 0    # 3 zero bytes, never executed
.Lb_51bfa6:
    movi    a10, 17
    blt     a2, a10, .Lb_51bfdf
    blt     a10, a2, .Lb_51c021
    l32i    a10, a13, 0
    or      a11, a4, a4
    extui   a12, a5, 0, 16
    call8   wmi_set_channel_params
    retw.n
.Lb_51bfbd:
    movi.n  a12, 9
    blt     a2, a12, .Lb_51bff9
    bgei    a2, 10, .Lb_51c045
    l32i.n  a10, a13, 0
    mov.n   a11, a4
    call8   wmi_set_bss_filter
    retw.n
.Lb_51bfce:
    movi.n  a10, 37
    blt     a2, a10, .Lb_51bfeb
    blt     a10, a2, .Lb_51c033
    l32i.n  a10, a13, 0
    mov.n   a11, a4
    call8   wmi_set_opt_mode
    retw.n
.Lb_51bfdf:
    movi.n  a14, 14
    bne     a2, a14, .Lb_51bf85
    mov.n   a10, a13
    call8   wmi_get_channel_list
    retw.n
.Lb_51bfeb:
    movi.n  a15, 33
    bne     a2, a15, .Lb_51bf85
    mov.n   a10, a13
    mov.n   a11, a4
    call8   wmi_cmd_rssi_threshold
    retw.n
.Lb_51bff9:
    addi    a8, a2, -8
    bnez    a8, .Lb_51bf85
    l32i    a10, a13, 0
    or      a11, a4, a4
    call8   wmi_set_scan_params
    retw
.Lb_51c00b:
    L32R    a10, lit_503754
    blt     a2, a10, .Lb_51c06e
    bge     a10, a2, .Lb_51c017
    j       .Lb_51c0f3
.Lb_51c017:
    l32i.n  a10, a13, 0
    call8   wmi_abort_scan
    retw.n
    .byte 0, 0, 0    # 3 zero bytes, never executed
.Lb_51c021:
    addi    a9, a2, -26
    bnez    a9, .Lb_51bf85
    l32i    a10, a13, 0
    or      a11, a4, a4
    call8   wmi_set_pmkid
    retw
.Lb_51c033:
    addi    a10, a2, -41
    bnez    a10, .Lb_51bf85
    l32i    a10, a13, 0
    or      a11, a4, a4
    call8   wmi_set_roam_ctrl
    retw
.Lb_51c045:
    addi    a11, a2, -10
    bnez    a11, .Lb_51bf85
    l32i    a10, a13, 0
    or      a11, a4, a4
    call8   wmi_set_probed_ssid
    retw
.Lb_51c057:
    movi    a10, 30
    blt     a2, a10, .Lb_51c092
    bge     a10, a2, .Lb_51c063
    j       .Lb_51bf85
.Lb_51c063:
    l32i    a10, a13, 0
    or      a11, a4, a4
    call8   wmi_add_bad_ap
    retw.n
.Lb_51c06e:
    movi.n  a10, 62
    blt     a2, a10, .Lb_51c0a8
    blt     a10, a2, .Lb_51c0c9
    l32i.n  a10, a13, 0
    call8   wmi_get_keepalive
    l32i    a8, a3, 0x2c8
    callx8  a8
    retw.n
.Lb_51c083:
    movi.n  a10, 51
    blt     a2, a10, .Lb_51c0ba
    blt     a10, a2, .Lb_51c0e1
    l32i.n  a10, a13, 0
    call8   wmi_clr_rssi_snr
    retw.n
.Lb_51c092:
    addi    a9, a2, -28
    bnez    a9, .Lb_51bf85
    l32i.n  a10, a13, 0
    call8   wmi_get_tx_power
    l32i    a8, a3, 0x2cc
    callx8  a8
    retw.n
    .byte 0, 0, 0    # 3 zero bytes, never executed
.Lb_51c0a8:
    addi    a9, a2, -61
    bnez    a9, .Lb_51bf85
    l32i    a10, a13, 0
    or      a11, a4, a4
    call8   wmi_set_keepalive
    retw
.Lb_51c0ba:
    addi    a10, a2, -47
    bnez    a10, .Lb_51bf85
    mov.n   a10, a13
    mov.n   a11, a4
    call8   wmi_cmd_snr_threshold
    retw.n
.Lb_51c0c9:
    L32R    a11, lit_503758
    sub     a11, a2, a11
    bnez    a11, .Lb_51bf85
    l32i    a10, a13, 0
    or      a11, a4, a4
    extui   a12, a5, 0, 16
    call8   wmi_set_whalparam
    retw
.Lb_51c0e1:
    addi    a12, a2, -54
    bnez    a12, .Lb_51bf85
    l32i    a10, a13, 0
    or      a11, a4, a4
    call8   wmi_set_auth_mode
    retw
.Lb_51c0f3:
    L32R    a10, lit_50375c
    blt     a2, a10, .Lb_51c108
    bge     a10, a2, .Lb_51c0ff
    j       .Lb_51bf85
.Lb_51c0ff:
    l32i.n  a10, a13, 0
    mov.n   a11, a4
    call8   wmi_pyxis_operation
    retw.n
.Lb_51c108:
    L32R    a14, lit_503760
    sub     a14, a2, a14
    bnez    a14, .Lb_51bf85
    l32i    a10, a13, 0
    or      a11, a4, a4
    call8   wmi_pyxis_config
    retw
    .size wmi_cmd_main, . - wmi_cmd_main

# ---- wmi_cmd_power  (code 0x91c1bc, data view 0x51c1bc, 89 bytes)  found by: pointer in data
#      module WMI; name confidence high; callers=1
    .section .text.o51c1bc, "ax", @progbits
    .balign 4
    .global wmi_cmd_power
    .type wmi_cmd_power, @function
wmi_cmd_power:
    entry   a1, 32
    mov.n   a12, a5
    mov.n   a11, a4
    extui   a2, a3, 0, 16
    mov.n   a10, a2
    call8   wmi_cmd_params
    L32R    a12, lit_503678
    movi.n  a8, 18
    beq     a2, a8, .Lb_51c1fc
    movi.n  a9, 19
    beq     a2, a9, .Lb_51c205
    movi.n  a10, 20
    beq     a2, a10, .Lb_51c20e
    movi.n  a11, 21
    beq     a2, a11, .Lb_51c1f5
    L32R    a12, lit_503450
    L32R    a13, lit_50344c
    L32R    a14, lit_503770
    memw
    l32i.n  a14, a14, 0
    memw
    retw.n
.Lb_51c1f5:
    mov.n   a10, a4
    call8   wmi_set_powersave_timers
    retw.n
.Lb_51c1fc:
    mov.n   a10, a12
    mov.n   a11, a4
    call8   wmi_set_power_mode
    retw.n
.Lb_51c205:
    l32i.n  a10, a12, 0
    mov.n   a11, a4
    call8   pm_adhoc_set_pm_caps
    retw.n
.Lb_51c20e:
    mov.n   a10, a4
    call8   wmi_set_power_params
    retw.n
    .size wmi_cmd_power, . - wmi_cmd_power

# ---- wmi_cmd_cipher_key  (code 0x91c218, data view 0x51c218, 160 bytes)  found by: pointer in data
#      module WMI; name confidence high; callers=1
    .section .text.o51c218, "ax", @progbits
    .balign 4
    .global wmi_cmd_cipher_key
    .type wmi_cmd_cipher_key, @function
wmi_cmd_cipher_key:
    entry   a1, 32
    mov.n   a12, a5
    mov.n   a11, a4
    extui   a2, a3, 0, 16
    mov.n   a10, a2
    call8   wmi_cmd_params
    L32R    a12, lit_503678
    blti    a2, 32, .Lb_51c23b
    movi.n  a8, 32
    blt     a8, a2, .Lb_51c27e
    l32i.n  a10, a12, 0
    mov.n   a11, a4
    call8   wmi_cmd_set_tkip_countermeasures
    retw.n
.Lb_51c23b:
    movi.n  a10, 24
    blt     a2, a10, .Lb_51c24c
    blt     a10, a2, .Lb_51c293
    l32i.n  a10, a12, 0
    mov.n   a11, a4
    call8   wmi_cmd_add_krk
    retw.n
.Lb_51c24c:
    movi.n  a10, 23
    blt     a2, a10, .Lb_51c25d
    blt     a10, a2, .Lb_51c26b
    l32i.n  a10, a12, 0
    mov.n   a11, a4
    call8   wmi_cmd_delete_cipher_key
    retw.n
.Lb_51c25d:
    movi.n  a9, 22
    bne     a2, a9, .Lb_51c26b
    l32i.n  a10, a12, 0
    mov.n   a11, a4
    call8   wmi_cmd_add_cipher_key
    retw.n
.Lb_51c26b:
    L32R    a11, lit_503778
    L32R    a10, lit_50377c
    L32R    a12, lit_503774
    memw
    l32i.n  a12, a12, 0
    memw
    retw.n
.Lb_51c27e:
    L32R    a10, lit_503780
    L32R    a14, lit_503784
    blt     a2, a10, .Lb_51c29f
    blt     a10, a2, .Lb_51c2ab
    l32i.n  a10, a12, 0
    mov.n   a11, a4
    call8   wmi_cmd_set_pmkid_list
    retw.n
.Lb_51c293:
    movi.n  a13, 25
    bne     a2, a13, .Lb_51c26b
    l32i.n  a10, a12, 0
    call8   wmi_cmd_delete_krk
    retw.n
.Lb_51c29f:
    bne     a2, a14, .Lb_51c26b
    l32i.n  a10, a12, 0
    mov.n   a11, a4
    call8   wmi_cmd_set_akmp_params
    retw.n
.Lb_51c2ab:
    L32R    a15, lit_503788
    bne     a2, a15, .Lb_51c26b
    mov.n   a10, a12
    call8   wmi_get_pmkid_list
    retw.n
    .size wmi_cmd_cipher_key, . - wmi_cmd_cipher_key

# ---- wmi_cmd_bt  (code 0x91c320, data view 0x51c320, 65 bytes)  found by: pointer in data
#      module WMI; name confidence high; WMI 0x3b -> 52be24, 0x3c -> 52bf08; CORRECTS wmi_cmd_keepalive
    .section .text.o51c320, "ax", @progbits
    .balign 4
    .global wmi_cmd_bt
    .type wmi_cmd_bt, @function
wmi_cmd_bt:
    entry   a1, 32
    mov.n   a12, a5
    mov.n   a11, a4
    extui   a2, a3, 0, 16
    mov.n   a10, a2
    call8   wmi_cmd_params
    L32R    a12, lit_503678
    movi.n  a8, 59
    beq     a2, a8, .Lb_51c358
    movi.n  a9, 60
    beq     a2, a9, .Lb_51c34f
    L32R    a10, lit_50379c
    L32R    a11, lit_50345c
    L32R    a12, lit_503798
    memw
    l32i.n  a12, a12, 0
    memw
    retw.n
.Lb_51c34f:
    l32i.n  a10, a12, 0
    mov.n   a11, a4
    call8   btcoex_set_bt_params
    retw.n
.Lb_51c358:
    l32i.n  a10, a12, 0
    mov.n   a11, a4
    call8   btcoex_set_bt_status
    retw.n
    .size wmi_cmd_bt, . - wmi_cmd_bt

# ---- wmi_cmd_host_sleep_wow  (code 0x91c364, data view 0x51c364, 92 bytes)  found by: pointer in data
#      module WMI; name confidence high; callers=1
    .section .text.o51c364, "ax", @progbits
    .balign 4
    .global wmi_cmd_host_sleep_wow
    .type wmi_cmd_host_sleep_wow, @function
wmi_cmd_host_sleep_wow:
    entry   a1, 32
    mov.n   a12, a5
    mov.n   a11, a4
    extui   a2, a3, 0, 16
    mov.n   a10, a2
    call8   wmi_cmd_params
    movi.n  a8, 67
    beq     a2, a8, .Lb_51c3a6
    movi.n  a9, 66
    beq     a2, a9, .Lb_51c3ad
    movi.n  a10, 70
    beq     a2, a10, .Lb_51c3b4
    movi.n  a11, 68
    beq     a2, a11, .Lb_51c3bb
    movi.n  a12, 69
    beq     a2, a12, .Lb_51c39f
    L32R    a13, lit_5037a4
    L32R    a14, lit_50345c
    L32R    a15, lit_5037a0
    memw
    l32i.n  a15, a15, 36
    memw
    retw.n
.Lb_51c39f:
    mov.n   a10, a4
    call8   wow_add_pattern
    retw.n
.Lb_51c3a6:
    mov.n   a10, a4
    call8   wow_set_mode
    retw.n
.Lb_51c3ad:
    mov.n   a10, a4
    call8   wow_set_host_sleep_mode
    retw.n
.Lb_51c3b4:
    mov.n   a10, a4
    call8   wow_del_pattern
    retw.n
.Lb_51c3bb:
    call8   wmi_get_wow_list
    retw.n
    .size wmi_cmd_host_sleep_wow, . - wmi_cmd_host_sleep_wow

# ---- wmi_disconnect  (code 0x91c440, data view 0x51c440, 30 bytes)  found by: call
#      module WMI; name confidence medium; calls cm_disconnect 528988 and clears the profile
    .section .text.o51c440, "ax", @progbits
    .balign 4
    .global wmi_disconnect
    .type wmi_disconnect, @function
wmi_disconnect:
    entry   a1, 32
    movi    a8, 0x1f0
    add.n   a2, a2, a8
    mov.n   a10, a2
    call8   cm_disconnect
    mov.n   a10, a2
    L32R    a8, lit_5031e8
    movi.n  a11, 0
    l32i    a8, a8, 188
    movi.n  a12, 80
    callx8  a8
    retw.n
    .size wmi_disconnect, . - wmi_disconnect

# ---- wmi_start_scan  (code 0x91c46c, data view 0x51c46c, 152 bytes)  found by: call
#      module WMI; name confidence high; WMI 0x07 -> dc_start_search(flags,1,51c42c,..)
    .section .text.o51c46c, "ax", @progbits
    .balign 4
    .global wmi_start_scan
    .type wmi_start_scan, @function
wmi_start_scan:
    entry   a1, 48
    movi.n  a10, 0
    mov.n   a11, a1
    call8   dc_get_param
    movi.n  a12, 50
    l8ui    a11, a3, 16
    movi.n  a10, 15
    movi.n  a9, 12
    l32i.n  a8, a1, 0
    moveqz  a9, a10, a11
    movi.n  a10, 0
    or      a8, a8, a9
    s32i.n  a8, a1, 0
    l32i.n  a9, a3, 8
    addi.n  a11, a1, 4
    movnez  a12, a9, a9
    s32i.n  a12, a1, 4
    call8   co_set_param
    l32i.n  a14, a3, 0
    l32i.n  a15, a1, 0
    beqz.n  a14, .Lb_51c4a5
    movi    a8, 0x100
    or      a15, a15, a8
    s32i.n  a15, a1, 0
.Lb_51c4a5:
    l32i.n  a9, a3, 12
    movi    a11, 0x200
    bnez.n  a9, .Lb_51c4b2
    movi    a12, 100
    j       .Lb_51c4be
.Lb_51c4b2:
    movi.n  a12, 30
    l32i.n  a10, a1, 0
    maxu    a12, a9, a12
    or      a10, a10, a11
    s32i.n  a10, a1, 0
.Lb_51c4be:
    s32i.n  a12, a1, 8
    movi.n  a10, 7
    addi.n  a11, a1, 8
    call8   dc_set_param
    l8ui    a13, a3, 17
    beqz.n  a13, .Lb_51c4e8
    call8   dc_chan_list_clear
    l8ui    a14, a3, 17
    mov.n   a4, a3
    beqz.n  a14, .Lb_51c4e8
    movi.n  a5, 0
.Lb_51c4d8:
    l16ui   a10, a4, 18
    call8   dc_chan_list_append
    addi.n  a4, a4, 2
    l8ui    a15, a3, 17
    addi.n  a5, a5, 1
    bltu    a5, a15, .Lb_51c4d8
.Lb_51c4e8:
    l32i.n  a10, a1, 0
    movi.n  a11, 1
    L32R    a12, lit_5037c8
    mov.n   a13, a2
    call8   dc_start_search
    movi.n  a8, 13
    bne     a10, a8, .Lb_51c502
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x290
    callx8  a8
.Lb_51c502:
    retw.n
    .size wmi_start_scan, . - wmi_start_scan

# ---- wmi_set_scan_params  (code 0x91c504, data view 0x51c504, 383 bytes)  found by: call
#      module WMI; name confidence high; WMI 0x08; decodes scanCtrlFlags
    .section .text.o51c504, "ax", @progbits
    .balign 4
    .global wmi_set_scan_params
    .type wmi_set_scan_params, @function
wmi_set_scan_params:
    entry   a1, 80
    movi.n  a10, 0
    movi.n  a11, 0
    call8   ro_set_periodic_search_mode
    l16ui   a10, a3, 12
    l16ui   a11, a3, 6
    l16ui   a12, a3, 8
    l16ui   a13, a3, 14
    call8   dc_set_scan_params
    mov.n   a11, a1
    l32i.n  a10, a3, 16
    movi    a9, 0x7d0
    mov.n   a8, a10
    moveqz  a8, a9, a10
    movi.n  a10, 6
    s32i.n  a8, a1, 0
    call8   dc_set_param
    movi.n  a10, 0
    addi.n  a11, a1, 4
    call8   dc_get_param
    movi.n  a10, 2
    addi.n  a11, a1, 8
    call8   cm_get_param
    movi.n  a10, 3
    addi.n  a11, a1, 12
    call8   cm_get_param
    movi.n  a4, 2
    movi.n  a13, 1
    l8ui    a9, a3, 11
    movi.n  a12, 0
    bnez.n  a9, .Lb_51c561
    s32i.n  a12, a1, 16
    mov.n   a10, a4
    addi    a11, a1, 16
    call8   dc_set_param
    movi.n  a5, 0
    movi.n  a2, 4
    j       .Lb_51c5cf
.Lb_51c561:
    l32i.n  a10, a1, 8
    extui   a15, a9, 1, 1
    bbsi    a9, 0, .Lb_51c576
    movi.n  a2, 8
    L32R    a5, lit_5037cc
    or      a11, a10, a13
    s32i.n  a11, a1, 8
    j       .Lb_51c581
.Lb_51c576:
    mov.n   a5, a12
    movi.n  a2, 4
    movi.n  a14, -2
    and     a14, a10, a14
    s32i.n  a14, a1, 8
.Lb_51c581:
    l32i.n  a10, a1, 4
    extui   a11, a9, 2, 1
    bnez    a15, .Lb_51c652
    L32R    a8, lit_503340
    or      a10, a10, a8
.Lb_51c58f:
    s32i.n  a10, a1, 4
    bnez    a11, .Lb_51c65b
    L32R    a14, lit_5037d0
    or      a10, a10, a14
.Lb_51c59a:
    extui   a11, a9, 4, 1
    s32i.n  a10, a1, 4
    extui   a15, a9, 3, 1
    l32i.n  a10, a1, 12
    bnez    a15, .Lb_51c664
    movi    a8, 0xfffffebf
    and     a10, a10, a8
.Lb_51c5ad:
    s32i.n  a10, a1, 12
    bnez    a11, .Lb_51c676
    s32i.n  a12, a1, 24
    movi.n  a10, 2
    addi    a11, a1, 24
    call8   dc_set_param
.Lb_51c5bc:
    l8ui    a12, a3, 11
    l32i.n  a10, a1, 12
    extui   a12, a12, 5, 1
    bnez    a12, .Lb_51c66d
    movi    a9, -129
    and     a9, a10, a9
.Lb_51c5cd:
    s32i.n  a9, a1, 12
.Lb_51c5cf:
    l32i.n  a10, a1, 4
    addi    a11, a1, 28
    s32i.n  a10, a1, 28
    movi.n  a10, 0
    call8   dc_set_param
    l32i.n  a11, a1, 8
    movi.n  a10, 2
    s32i.n  a11, a1, 32
    addi    a11, a1, 32
    call8   cm_set_param
    movi.n  a10, 3
    addi    a11, a1, 36
    l32i.n  a12, a1, 12
    s32i.n  a12, a1, 36
    call8   cm_set_param
    or      a12, a2, a4
    movi.n  a10, 0
    l8ui    a13, a3, 10
    movi.n  a14, 3
    movi    a11, 0x400
    or      a11, a5, a11
    call8   ro_set_search_set
    movi.n  a10, 0
    l16ui   a11, a3, 0
    l16ui   a12, a3, 2
    call8   ro_set_search_interval
    movi.n  a10, 1
    movi.n  a11, 0
    movi.n  a12, 0
    movi.n  a13, 0
    movi.n  a14, 0
    call8   ro_set_search_set
    l16ui   a12, a3, 4
    movi.n  a10, 1
    mov.n   a11, a12
    call8   ro_set_search_interval
    l8ui    a12, a3, 11
    bbci    a12, 5, .Lb_51c650
    call8   cm_get_state_flags
    bbci    a10, 0, .Lb_51c643
    call8   btcoex_scan_gate
    beqi    a10, 2, .Lb_51c650
    movi.n  a10, 1
    movi.n  a11, 2
    call8   ro_set_periodic_search_mode
    retw.n
.Lb_51c643:
    call8   cm_get_state_flags
    bbsi    a10, 0, .Lb_51c650
    movi.n  a10, 0
    movi.n  a11, 2
    call8   ro_set_periodic_search_mode
.Lb_51c650:
    retw.n
.Lb_51c652:
    L32R    a14, lit_503440
    and     a10, a10, a14
    j       .Lb_51c58f
.Lb_51c65b:
    L32R    a15, lit_5037d4
    and     a10, a10, a15
    j       .Lb_51c59a
.Lb_51c664:
    movi    a8, 0x140
    or      a10, a10, a8
    j       .Lb_51c5ad
.Lb_51c66d:
    movi    a9, 128
    or      a9, a10, a9
    j       .Lb_51c5cd
.Lb_51c676:
    s32i.n  a13, a1, 20
    movi.n  a10, 2
    addi    a11, a1, 20
    call8   dc_set_param
    j       .Lb_51c5bc
    .size wmi_set_scan_params, . - wmi_set_scan_params

# ---- wmi_set_bss_filter  (code 0x91c69c, data view 0x51c69c, 28 bytes)  found by: call
#      module WMI; name confidence high; WMI 0x09 -> DC params 1 and 10
    .section .text.o51c69c, "ax", @progbits
    .balign 4
    .global wmi_set_bss_filter
    .type wmi_set_bss_filter, @function
wmi_set_bss_filter:
    entry   a1, 48
    movi.n  a10, 1
    mov.n   a11, a1
    l8ui    a8, a3, 0
    s32i.n  a8, a1, 0
    call8   dc_set_param
    movi.n  a10, 10
    addi.n  a11, a1, 4
    l32i.n  a9, a3, 4
    s32i.n  a9, a1, 4
    call8   dc_set_param
    retw.n
    .size wmi_set_bss_filter, . - wmi_set_bss_filter

# ---- wmi_connect  (code 0x91c9f0, data view 0x51c9f0, 486 bytes)  found by: call
#      module WMI; name confidence medium; WMI 0x01; stores the profile at dev+0x1f0
    .section .text.o51c9f0, "ax", @progbits
    .balign 4
    .global wmi_connect
    .type wmi_connect, @function
wmi_connect:
    entry   a1, 64
    L32R    a7, lit_5036d4
    movi.n  a4, 0
    s32i.n  a4, a1, 8
    s8i     a4, a1, 4
    s32i.n  a4, a1, 0
    srli    a7, a7, 4
    slli    a7, a7, 4
    l32i.n  a7, a7, 0
    call8   cm_get_state_flags
    movi.n  a5, 1
    L32R    a6, lit_5031e8
    bbci    a10, 0, .Lb_51ca1e
    mov.n   a10, a5
    l32i    a8, a6, 0x288
    movi.n  a11, 2
    callx8  a8
    retw.n
.Lb_51ca1e:
    movi    a4, 0x170
    l8ui    a8, a3, 0
    movi    a10, 0x1f1
    add.n   a10, a2, a10
    s32i    a8, a2, 0x214
    l8ui    a11, a3, 7
    add.n   a4, a2, a4
    mov.n   a12, a11
    s8i     a11, a4, 128
    l32i    a8, a6, 192
    addi.n  a11, a3, 8
    s32i.n  a11, a1, 20
    callx8  a8
    l8ui    a15, a3, 1
    s32i    a15, a4, 168
    l8ui    a14, a3, 2
    s32i    a14, a4, 172
    l8ui    a13, a3, 3
    s32i    a13, a4, 176
    l8ui    a12, a3, 4
    s8i     a12, a4, 180
    l8ui    a11, a3, 5
    s32i    a11, a4, 184
    l8ui    a10, a3, 6
    s8i     a10, a4, 188
    l8ui    a9, a3, 42
    bnez.n  a9, .Lb_51ca8a
    l8ui    a8, a3, 43
    bnez.n  a8, .Lb_51ca8a
    l8ui    a9, a3, 44
    bnez.n  a9, .Lb_51ca8a
    l8ui    a10, a3, 45
    bnez.n  a10, .Lb_51ca8a
    l8ui    a11, a3, 46
    bnez.n  a11, .Lb_51ca8a
    l8ui    a12, a3, 47
    bnez.n  a12, .Lb_51ca8a
    movi.n  a13, 0
    s32i    a13, a4, 192
    j       .Lb_51ca9d
.Lb_51ca8a:
    addi    a11, a3, 42
    movi.n  a12, 6
    movi    a10, 0x234
    l32i    a8, a6, 192
    add.n   a10, a2, a10
    callx8  a8
    s32i    a5, a4, 192
.Lb_51ca9d:
    l32i.n  a11, a1, 20
    movi.n  a10, 0
    l8ui    a12, a3, 7
    movi.n  a13, 1
    call8   dc_set_probed_ssid
    movi.n  a10, 2
    addi.n  a11, a1, 8
    call8   cm_get_param
    movi.n  a10, 3
    addi.n  a11, a1, 4
    call8   dc_get_param
    l32i.n  a9, a1, 8
    bbci    a9, 0, .Lb_51cad6
    l16ui   a10, a3, 40
    call8   dc_freq_to_chan_record
    l16ui   a11, a10, 4
    bbsi    a11, 8, .Lb_51cad4
    movi.n  a10, 1
    l32i    a8, a6, 0x288
    movi.n  a11, 1
    callx8  a8
    retw.n
.Lb_51cad4:
    l32i.n  a9, a1, 8
.Lb_51cad6:
    movi.n  a13, 4
    l32i.n  a10, a3, 48
    movi.n  a11, 2
    extui   a15, a10, 2, 1
    extui   a12, a10, 0, 1
    beqz    a12, .Lb_51cba0
    extui   a14, a10, 1, 1
    or      a9, a9, a11
    s32i.n  a9, a1, 8
    beqz    a14, .Lb_51cbce
    or      a9, a9, a13
.Lb_51caf3:
    s32i.n  a9, a1, 8
    movi.n  a12, 8
    l8ui    a9, a1, 4
    beqz    a15, .Lb_51cba8
    or      a8, a9, a5
    s8i     a8, a1, 4
.Lb_51cb03:
    s32i    a5, a4, 204
    l32i.n  a10, a3, 48
    l8ui    a9, a1, 4
    extui   a10, a10, 3, 1
    beqz    a10, .Lb_51cbbc
    or      a9, a9, a11
.Lb_51cb14:
    s8i     a9, a1, 4
    l32i.n  a11, a3, 48
    extui   a11, a11, 4, 1
    beqz    a11, .Lb_51cbc5
    or      a10, a9, a13
.Lb_51cb22:
    L32R    a11, lit_503560
    s8i     a10, a1, 4
    l32i.n  a10, a3, 48
    bne     a10, a11, .Lb_51cb39
    movi.n  a13, 0
    s8i     a13, a1, 4
    s32i.n  a13, a1, 8
    s32i    a13, a4, 204
    l32i.n  a10, a3, 48
.Lb_51cb39:
    bnez.n  a10, .Lb_51cb46
    l8ui    a14, a1, 4
    or      a14, a14, a12
    s8i     a14, a1, 4
    l32i.n  a10, a3, 48
.Lb_51cb46:
    beq     a10, a11, .Lb_51cb91
    bbci    a10, 5, .Lb_51cb91
    l8ui    a9, a1, 4
    or      a9, a9, a12
.Lb_51cb52:
    s8i     a9, a1, 4
.Lb_51cb55:
    l32i.n  a10, a1, 8
    addi.n  a11, a1, 12
    s32i.n  a10, a1, 12
    movi.n  a10, 2
    call8   cm_set_param
    l8ui    a11, a1, 4
    movi.n  a10, 3
    s32i.n  a11, a1, 16
    addi    a11, a1, 16
    call8   dc_set_param
    bgeui   a7, 2, .Lb_51cb84
    movi.n  a10, 2
    mov.n   a11, a1
    call8   ro_get_param
    l32i.n  a12, a1, 0
    bnez.n  a12, .Lb_51cb84
    movi.n  a10, 0
    movi.n  a11, 0
    movi.n  a12, 0
    call8   ro_set_search_interval
.Lb_51cb84:
    l16ui   a11, a3, 40
    movi    a10, 0x1f0
    add.n   a10, a2, a10
    call8   cm_start_connect
    retw.n
.Lb_51cb91:
    bbci    a10, 6, .Lb_51cb55
    l8ui    a9, a1, 4
    movi    a10, 247
    and     a9, a9, a10
    j       .Lb_51cb52
.Lb_51cba0:
    movi.n  a12, -7
    and     a9, a9, a12
    j       .Lb_51caf3
.Lb_51cba8:
    movi    a10, 254
    and     a10, a9, a10
    s8i     a10, a1, 4
    l32i    a5, a4, 204
    movi.n  a8, -2
    and     a5, a5, a8
    j       .Lb_51cb03
.Lb_51cbbc:
    movi    a11, 253
    and     a9, a9, a11
    j       .Lb_51cb14
.Lb_51cbc5:
    movi    a10, 251
    and     a10, a9, a10
    j       .Lb_51cb22
.Lb_51cbce:
    movi.n  a12, -5
    and     a9, a9, a12
    j       .Lb_51caf3
    .size wmi_connect, . - wmi_connect

# ---- wmi_cmd_target_event_report  (code 0x91cd54, data view 0x51cd54, 16 bytes)  found by: pointer in data
#      module WMI; name confidence medium; callers=1
    .section .text.o51cd54, "ax", @progbits
    .balign 4
    .global wmi_cmd_target_event_report
    .type wmi_cmd_target_event_report, @function
wmi_cmd_target_event_report:
    entry   a1, 32
    l8ui    a10, a4, 0
    beqi    a10, 1, .Lb_51cd5f
    bnez.n  a10, .Lb_51cd62
.Lb_51cd5f:
    call8   cm_set_target_event_report
.Lb_51cd62:
    retw.n
    .size wmi_cmd_target_event_report, . - wmi_cmd_target_event_report

# ---- wmi_cmd_rate_control  (code 0x91dd38, data view 0x51dd38, 120 bytes)  found by: pointer in data
#      module WMI; name confidence high; callers=1
    .section .text.o51dd38, "ax", @progbits
    .balign 4
    .global wmi_cmd_rate_control
    .type wmi_cmd_rate_control, @function
wmi_cmd_rate_control:
    entry   a1, 32
    mov.n   a12, a5
    mov.n   a11, a4
    extui   a2, a3, 0, 16
    mov.n   a10, a2
    call8   wmi_cmd_params
    movi.n  a8, 48
    beq     a2, a8, .Lb_51dd89
    movi.n  a9, 36
    beq     a2, a9, .Lb_51dd90
    L32R    a11, lit_50386c
    L32R    a12, lit_503870
    beq     a2, a11, .Lb_51dd97
    L32R    a3, lit_5031e8
    beq     a2, a12, .Lb_51dd9e
    movi.n  a13, 52
    beq     a2, a13, .Lb_51dda9
    movi.n  a14, 53
    beq     a2, a14, .Lb_51dd7e
    L32R    a15, lit_503878
    L32R    a8, lit_503860
    L32R    a9, lit_503874
    memw
    l32i    a9, a9, 100
    memw
    retw.n
.Lb_51dd7e:
    call8   rc_get_fixrates_mask
    l32i    a8, a3, 0x2c0
    callx8  a8
    retw.n
.Lb_51dd89:
    mov.n   a10, a4
    call8   rc_set_lq_thresholds
    retw.n
.Lb_51dd90:
    mov.n   a10, a4
    call8   rc_set_retry_limits
    retw.n
.Lb_51dd97:
    mov.n   a10, a4
    call8   rc_set_fixed_rate
    retw.n
.Lb_51dd9e:
    call8   rc_get_last_rate_index
    l32i    a8, a3, 0x2bc
    callx8  a8
    retw.n
.Lb_51dda9:
    mov.n   a10, a4
    call8   rc_set_fixrates_mask
    retw.n
    .size wmi_cmd_rate_control, . - wmi_cmd_rate_control

# ---- wmi_cmd_txrx_qos  (code 0x91f200, data view 0x51f200, 184 bytes)  found by: jump-table base, pointer in data
#      module WMI; name confidence high; callers=1
    .section .text.o51f200, "ax", @progbits
    .balign 4
    .global wmi_cmd_txrx_qos
    .type wmi_cmd_txrx_qos, @function
wmi_cmd_txrx_qos:
    entry   a1, 32
    mov.n   a12, a5
    mov.n   a11, a4
    extui   a2, a3, 0, 16
    mov.n   a10, a2
    call8   wmi_cmd_params
    movi    a13, 0x7b8
    L32R    a12, lit_503900
    movi.n  a8, 53
    addi    a10, a2, -5
    bgeu    a10, a8, .Lb_51f22d
    L32R    a9, lit_503904
    L32R    a11, lit_503908
    addx4   a9, a10, a9
    l32i.n  a9, a9, 0
    add.n   a9, a9, a11
    jx      a9
.Lb_51f22d:
    L32R    a10, lit_50327c
    L32R    a11, lit_50390c
    memw
    l32i.n  a11, a11, 0
    memw
    retw.n
.Lb_51f23d:
    l32i.n  a10, a12, 0
    mov.n   a11, a4
    add.n   a10, a10, a13
    l32i    a10, a10, 0x1fc
    call8   txrx_wmm_create_pstream
    retw.n
.Lb_51f24b:
    l32i.n  a10, a12, 0
    l8ui    a11, a4, 0
    add.n   a10, a10, a13
    l32i    a10, a10, 0x1fc
    call8   txrx_wmm_set_txop
    retw.n
.Lb_51f25a:
    l32i.n  a10, a12, 0
    l8ui    a11, a4, 0
    add.n   a10, a10, a13
    l32i    a10, a10, 0x1fc
    call8   txrx_wmm_set_enable
    retw.n
.Lb_51f269:
    l16ui   a10, a4, 0
    call8   txrx_set_rts_threshold
    retw.n
.Lb_51f271:
    l32i.n  a10, a12, 0
    l8ui    a11, a4, 0
    add.n   a10, a10, a13
    l32i    a10, a10, 0x1fc
    call8   wlan_set_lpreamble
    retw.n
.Lb_51f280:
    l32i.n  a10, a12, 0
    mov.n   a11, a4
    add.n   a10, a10, a13
    l32i    a10, a10, 0x1fc
    call8   txrx_wmm_set_max_sp_len
    retw.n
.Lb_51f28e:
    l32i.n  a10, a12, 0
    mov.n   a11, a4
    add.n   a10, a10, a13
    l32i    a10, a10, 0x1fc
    call8   txrx_wmm_set_voice_pkt_size
    retw.n
.Lb_51f29c:
    l32i.n  a10, a12, 0
    mov.n   a11, a4
    add.n   a10, a10, a13
    l32i    a10, a10, 0x1fc
    call8   txrx_wmm_set_access_params
    retw.n
.Lb_51f2aa:
    l32i.n  a10, a12, 0
    mov.n   a11, a4
    add.n   a10, a10, a13
    l32i    a10, a10, 0x1fc
    call8   txrx_wmm_delete_pstream_cmd
    retw.n
    .size wmi_cmd_txrx_qos, . - wmi_cmd_txrx_qos
