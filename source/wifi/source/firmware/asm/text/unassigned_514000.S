# unassigned_514000.S - functions with no module yet, stock addresses 0x514000..+0x4000; one section per function (.text.o<stock address>), placed by athwlan.ld

# ---- wlan_app_start  (code 0x915000, data view 0x515000, 106 bytes)  found by: ROM default application start 0x915000, pointer in data
    .section .text.o515000, "ax", @progbits
    .balign 4
    .global wlan_app_start
    .type wlan_app_start, @function
wlan_app_start:
    entry   a1, 48
    L32R    a10, lit_5031ec
    L32R    a2, lit_5031e8
    L32R    a12, lit_5031f4
    l32i.n  a8, a2, 4
    l32i.n  a12, a12, 0
    beq     a8, a10, .Lb_515025
    L32R    a11, lit_5031f0
    mov.n   a9, a10
    sub     a11, a11, a10
    movi.n  a10, 0
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a11, .Lb_515025
    .end transform
    s8i     a10, a9, 0
    addi.n  a9, a9, 1
.Lb_515025:
    beqz.n  a12, .Lb_51503e
    L32R    a10, lit_5031f8
    L32R    a11, lit_5031fc
    bgeu    a11, a10, .Lb_51503e
    sub     a13, a10, a11
    addi    a13, a13, 3
    srli    a13, a13, 2
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopnez a13, .Lb_51503e
    .end transform
    nop.n
.Lb_51503e:
    mov.n   a11, a1
    l32i.n  a8, a2, 0
    movi    a9, 0x344
    movi.n  a10, 4
    s32i.n  a10, a1, 0
    s32i.n  a9, a1, 4
    movi.n  a10, 8
    callx8  a8
    bnez.n  a10, .Lb_51505d
    l32i    a8, a2, 0x104
    L32R    a10, lit_503200
    callx8  a8
    retw.n
.Lb_51505d:
    l32i    a8, a2, 0x148
    movi.n  a10, 6
    callx8  a8
    call8   wlan_main_init
    retw.n
    .size wlan_app_start, . - wlan_app_start

# ---- wlan_first_search_done_cb  (code 0x91506c, data view 0x51506c, 45 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o51506c, "ax", @progbits
    .balign 4
    .global wlan_first_search_done_cb
    .type wlan_first_search_done_cb, @function
wlan_first_search_done_cb:
    entry   a1, 32
    call8   dc_chan_list_build_default
    L32R    a4, lit_5031e8
    L32R    a3, lit_503204
    movi    a10, 0x1d4
    add.n   a10, a2, a10
    add.n   a3, a2, a3
    l32i    a8, a4, 0x264
    l32i    a11, a3, 0x1fc
    callx8  a8
    l32i    a10, a2, 0x1e4
    call8   wmi_publish_host_app_area
    l32i    a8, a4, 0x2a8
    l32i    a10, a3, 0x200
    callx8  a8
    retw.n
    .size wlan_first_search_done_cb, . - wlan_first_search_done_cb

# ---- wlan_htc_ready_cb  (code 0x91509c, data view 0x51509c, 74 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o51509c, "ax", @progbits
    .balign 4
    .global wlan_htc_ready_cb
    .type wlan_htc_ready_cb, @function
wlan_htc_ready_cb:
    entry   a1, 48
    L32R    a3, lit_503208
    mov.n   a10, a3
    call8   txrx_recv_start
    L32R    a8, lit_5031e8
    L32R    a10, lit_50320c
    l32i    a8, a8, 0x238
    l32i    a10, a10, 0x1fc
    callx8  a8
    L32R    a2, lit_503210
    beqz.n  a10, .Lb_5150c9
    L32R    a10, lit_503214
    movi.n  a11, 2
    mov.n   a12, a2
    mov.n   a13, a3
    call8   dc_start_search
    retw.n
.Lb_5150c9:
    mov.n   a10, a1
    movi.n  a11, 1
    call8   dc_get_channel_list
    call8   dc_chan_list_clear
    l16ui   a10, a1, 0
    call8   dc_chan_list_append
    movi.n  a10, 15
    movi.n  a11, 2
    mov.n   a12, a2
    mov.n   a13, a3
    call8   dc_start_search
    retw.n
    .size wlan_htc_ready_cb, . - wlan_htc_ready_cb

# ---- wlan_main_init  (code 0x9150e8, data view 0x5150e8, 591 bytes)  found by: call
#      module -; name confidence medium; str:Installing HTC 2.0 (HD|Begin WLAN version 0x%; callers=2
    .section .text.o5150e8, "ax", @progbits
    .balign 4
    .global wlan_main_init
    .type wlan_main_init, @function
wlan_main_init:
    entry   a1, 64
    L32R    a10, lit_503218
    call8   dbglog_module_install
    L32R    a10, lit_50321c
    call8   cmnos_gpio_module_install
    L32R    a10, lit_503220
    call8   regdb_install_table
    L32R    a10, lit_503224
    call8   md5_install_table
    L32R    a10, lit_503230
    L32R    a2, lit_503228
    L32R    a4, lit_50322c
    l32i    a8, a2, 0x200
    s32i.n  a8, a4, 0
    call8   wmi_install_cmnos_slots
    L32R    a10, lit_503234
    call8   wmi_event_install_table
    L32R    a10, lit_503238
    call8   pmkid_install_table
    L32R    a3, lit_5031e8
    L32R    a10, lit_50323c
    l32i    a8, a3, 0x104
    movi.n  a11, 6
    callx8  a8
    L32R    a10, lit_503240
    call8   mbox_install_table
    L32R    a10, lit_503244
    call8   htc_install_table
    call8   htc_install_resume_recv
    call8   cmnos_timer_service_install
    L32R    a10, lit_503248
    call8   whal_ini_install_table
    L32R    a10, lit_50324c
    call8   word_clear
    L32R    a10, lit_503250
    call8   wmi_install_table
    L32R    a10, lit_503254
    call8   ie_install_table
    L32R    a10, lit_503258
    L32R    a11, lit_50325c
    L32R    a12, lit_503260
    l32i    a8, a3, 0x104
    L32R    a13, lit_503264
    callx8  a8
    l32i.n  a8, a3, 12
    L32R    a12, lit_503268
    L32R    a11, lit_50326c
    L32R    a10, lit_5031f0
    and     a11, a11, a12
    and     a12, a10, a12
    sub     a11, a11, a12
    callx8  a8
    call8   wmi_event_overrides_init
    L32R    a10, lit_503270
    l32i    a8, a3, 0x1ec
    movi    a11, 0x608
    callx8  a8
    l32i.n  a8, a3, 24
    callx8  a8
    L32R    a11, lit_503274
    mov.n   a12, a1
    L32R    a13, lit_503278
    call8   whal_init
    s32i.n  a10, a4, 4
    L32R    a6, lit_50327c
    bnez.n  a10, .Lb_5151b2
    L32R    a11, lit_503280
    memw
    l32i.n  a11, a11, 0
    memw
.Lb_5151b2:
    L32R    a2, lit_503284
    l16ui   a11, a2, 252
    call8   whal_install_ram_slots
    l32i    a10, a2, 252
    l32i    a8, a3, 0x23c
    extui   a10, a10, 8, 8
    callx8  a8
    movi    a10, 0x190
    l32i    a9, a2, 252
    movi    a11, 100
    extui   a9, a9, 0, 8
    s32i    a9, a2, 252
    movi.n  a12, 0
    L32R    a13, lit_503288
    L32R    a7, lit_50328c
    memw
    l32i.n  a8, a7, 0
    movi.n  a9, 3
    l32i    a8, a8, 76
    s32i    a9, a13, 0x2d0
    callx8  a8
    l32i    a8, a3, 0x210
    callx8  a8
    l32i    a9, a2, 252
    bnei    a9, 2, .Lb_515202
    l32i    a8, a3, 0x22c
    movi.n  a10, 1
    callx8  a8
.Lb_515202:
    l32i    a8, a3, 0x230
    l32i.n  a10, a1, 0
    callx8  a8
    l32i    a8, a3, 0x21c
    mov.n   a5, a10
    callx8  a8
    l32i    a8, a3, 0x228
    callx8  a8
    l32i    a8, a3, 0x224
    addi.n  a10, a1, 4
    callx8  a8
    beqz.n  a10, .Lb_515239
    l32i    a8, a3, 0x104
    L32R    a10, lit_503290
    callx8  a8
    memw
    addmi   a9, a6, 0x200
    addi    a9, a9, 113
    l32i.n  a9, a9, 0
    memw
.Lb_515239:
    movi.n  a12, 2
    l32i.n  a8, a7, 0
    l8ui    a9, a1, 6
    l16ui   a11, a1, 4
    l8ui    a10, a1, 7
    s8i     a10, a1, 14
    s16i    a11, a1, 12
    l32i    a10, a4, 0x190
    extui   a9, a9, 0, 2
    s8i     a9, a1, 15
    l32i    a8, a8, 0x10c
    addi.n  a11, a1, 12
    callx8  a8
    mov.n   a11, a10
    bnez.n  a10, .Lb_515278
    l32i    a8, a3, 0x104
    L32R    a10, lit_503294
    callx8  a8
    memw
    addmi   a9, a6, 0x300
    addi    a9, a9, 17
    l32i.n  a9, a9, 0
    memw
.Lb_515278:
    addi    a10, a1, 16
    l32i    a8, a3, 0x220
    addi    a11, a1, 18
    callx8  a8
    s32i    a10, a2, 0x100
    beq     a5, a10, .Lb_515298
    memw
    addmi   a9, a6, 0x300
    addi    a9, a9, 81
    l32i.n  a9, a9, 0
    memw
.Lb_515298:
    mov.n   a10, a5
    l32i.n  a8, a7, 0
    addi    a11, a1, 18
    l32i    a8, a8, 100
    addi    a12, a1, 16
    callx8  a8
    L32R    a2, lit_503208
    mov.n   a10, a2
    call8   wmi_attach
    movi    a11, 0x200
    s32i    a10, a4, 0x1e8
    L32R    a12, lit_503298
    mov.n   a10, a2
    call8   wlan_intr_register
    mov.n   a10, a2
    L32R    a11, lit_50329c
    L32R    a12, lit_5032a0
    call8   wlan_intr_register
    mov.n   a10, a2
    call8   rc_init
    mov.n   a10, a2
    call8   txrx_init
    l32i    a8, a3, 0x180
    L32R    a5, lit_503228
    callx8  a8
    L32R    a10, lit_5032a4
    L32R    a11, lit_5032a8
    movi    a9, 0x200
    l32i    a12, a5, 0x214
    memw
    moveqz  a9, a11, a12
    s32i    a9, a10, 0x214
    mov.n   a10, a2
    call8   btcoex_init
    mov.n   a10, a2
    call8   pm_init
    mov.n   a10, a2
    call8   cserv_init_contexts
    s32i.n  a10, a4, 8
    mov.n   a10, a2
    call8   co_init
    mov.n   a10, a2
    call8   dc_init
    mov.n   a10, a2
    call8   ro_init
    mov.n   a10, a2
    call8   cm_init
    mov.n   a10, a2
    call8   cm_csa_init
    mov.n   a10, a2
    call8   wlan_conn_init
    mov.n   a10, a2
    call8   wlan_crypto_init
    mov.n   a10, a2
    call8   ccx_init
    mov.n   a10, a2
    call8   wow_init
    l32i    a8, a3, 0x1f4
    callx8  a8
    retw.n
    .size wlan_main_init, . - wlan_main_init

# ---- wlan_isr_cause200_assert  (code 0x915338, data view 0x515338, 24 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o515338, "ax", @progbits
    .balign 4
    .global wlan_isr_cause200_assert
    .type wlan_isr_cause200_assert, @function
wlan_isr_cause200_assert:
    entry   a1, 32
    L32R    a3, lit_5032b0
    memw
    L32R    a8, lit_5032ac
    L32R    a2, lit_5032b4
    movi.n  a2, 0
    l32i.n  a8, a8, 0
    memw
    retw.n
    .size wlan_isr_cause200_assert, . - wlan_isr_cause200_assert

# ---- wlan_isr_mib  (code 0x915350, data view 0x515350, 31 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o515350, "ax", @progbits
    .balign 4
    .global wlan_isr_mib
    .type wlan_isr_mib, @function
wlan_isr_mib:
    entry   a1, 32
    movi.n  a10, 2
    movi.n  a11, 3
    call8   pm_set_powermode
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i.n  a8, a8, 4
    callx8  a8
    movi.n  a10, 1
    movi.n  a11, 3
    call8   pm_set_powermode
    movi.n  a2, 0
    retw.n
    .size wlan_isr_mib, . - wlan_isr_mib

# ---- wlan_crypto_hdr_space  (code 0x915370, data view 0x515370, 44 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o515370, "ax", @progbits
    .balign 4
    .global wlan_crypto_hdr_space
    .type wlan_crypto_hdr_space, @function
wlan_crypto_hdr_space:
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
    bbci    a4, 19, .Lb_51539a
    addi.n  a2, a2, 3
    srli    a2, a2, 2
    slli    a2, a2, 2
.Lb_51539a:
    retw.n
    .size wlan_crypto_hdr_space, . - wlan_crypto_hdr_space

# ---- wlan_crypto_init  (code 0x91539c, data view 0x51539c, 120 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51539c, "ax", @progbits
    .balign 4
    .global wlan_crypto_init
    .type wlan_crypto_init, @function
wlan_crypto_init:
    entry   a1, 32
    movi.n  a9, 1
    L32R    a12, lit_5032c0
    L32R    a5, lit_5032c4
    L32R    a4, lit_5032c8
    L32R    a14, lit_5032cc
    L32R    a11, lit_5032d0
    L32R    a3, lit_5032d4
    L32R    a15, lit_5032d8
    L32R    a13, lit_5032dc
    movi.n  a8, 4
    L32R    a10, lit_5032bc
    s32i    a10, a2, 0x1ec
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a8, .Lb_5153e5
    .end transform
    beqi    a9, 2, .Lb_5153dd
    beqi    a9, 3, .Lb_5153d4
    bnei    a9, 4, .Lb_5153e1
    s32i.n  a12, a10, 4
    s32i.n  a11, a10, 24
    j       .Lb_5153e1
.Lb_5153d4:
    s32i.n  a15, a10, 24
    s32i.n  a4, a10, 4
    s32i.n  a5, a3, 0
    j       .Lb_5153e1
.Lb_5153dd:
    s32i.n  a14, a10, 4
    s32i.n  a13, a10, 24
.Lb_5153e1:
    addi.n  a9, a9, 1
    addi.n  a10, a10, 4
.Lb_5153e5:
    call8   ieee80211_install_hdrlen_hooks
    mov.n   a10, a2
    call8   wlan_pmkid_cache_init
    mov.n   a10, a2
    call8   wlan_wep_static_key_clear
    movi.n  a12, 6
    movi    a11, 0x688
    l32i    a10, a2, 0x1ec
    L32R    a8, lit_5031e8
    add.n   a10, a10, a11
    l32i    a8, a8, 188
    movi.n  a11, 0
    callx8  a8
    l32i    a13, a2, 0x1ec
    movi.n  a12, 0
    addmi   a13, a13, 0x600
    s32i    a12, a13, 144
    retw.n
    .size wlan_crypto_init, . - wlan_crypto_init

# ---- wlan_crypto_encap  (code 0x915414, data view 0x515414, 63 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o515414, "ax", @progbits
    .balign 4
    .global wlan_crypto_encap
    .type wlan_crypto_encap, @function
wlan_crypto_encap:
    entry   a1, 32
    mov.n   a13, a5
    mov.n   a12, a4
    mov.n   a11, a3
    extui   a14, a7, 0, 8
    mov.n   a10, a2
    l32i    a9, a2, 0x1ec
    L32R    a15, lit_5032e0
    addx4   a2, a6, a9
    bnez.n  a9, .Lb_515438
    L32R    a8, lit_5032e4
    memw
    l32i.n  a8, a8, 52
    memw
.Lb_515438:
    l32i.n  a8, a2, 20
    bnez.n  a8, .Lb_515448
    memw
    addi    a9, a15, 125
    l32i    a9, a9, 116
    memw
.Lb_515448:
    l32i.n  a8, a2, 0
    l32i.n  a15, a1, 32
    callx8  a8
    mov.n   a2, a10
    retw.n
    .size wlan_crypto_encap, . - wlan_crypto_encap

# ---- wlan_crypto_decap  (code 0x915454, data view 0x515454, 83 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o515454, "ax", @progbits
    .balign 4
    .global wlan_crypto_decap
    .type wlan_crypto_decap, @function
wlan_crypto_decap:
    entry   a1, 32
    extui   a9, a5, 0, 8
    l32i    a11, a2, 0x1ec
    extui   a14, a6, 0, 8
    addi    a10, a11, 40
    bnez.n  a11, .Lb_515477
    L32R    a13, lit_5032e0
    L32R    a12, lit_5032e8
    L32R    a8, lit_5032ec
    memw
    l32i    a8, a8, 84
    memw
.Lb_515477:
    bgeui   a9, 5, .Lb_5154a3
    movi    a13, 0x118
    mul16u  a13, a9, a13
    add.n   a13, a10, a13
    l8ui    a15, a13, 1
    l32i.n  a5, a13, 4
    beqz.n  a15, .Lb_5154a3
    addx4   a5, a5, a11
    l32i.n  a5, a5, 20
    bnez.n  a5, .Lb_515494
    movi.n  a2, -1
    retw.n
.Lb_515494:
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a12, a4
    mov.n   a15, a7
    callx8  a5
    mov.n   a2, a10
    retw.n
.Lb_5154a3:
    movi.n  a2, 10
    retw.n
    .size wlan_crypto_decap, . - wlan_crypto_decap

# ---- wlan_crypto_tkip_mic_check  (code 0x9154a8, data view 0x5154a8, 46 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5154a8, "ax", @progbits
    .balign 4
    .global wlan_crypto_tkip_mic_check
    .type wlan_crypto_tkip_mic_check, @function
wlan_crypto_tkip_mic_check:
    entry   a1, 32
    movi    a8, 0x118
    mul16u  a8, a5, a8
    l32i    a5, a2, 0x1ec
    add.n   a8, a5, a8
    l32i.n  a8, a8, 44
    bnei    a8, 3, .Lb_5154d2
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a12, a4
    mov.n   a14, a6
    mov.n   a15, a7
    movi    a13, 0x680
    add.n   a13, a5, a13
    call8   crypto_tkip_mic
    extui   a2, a10, 0, 16
    retw.n
.Lb_5154d2:
    movi.n  a2, 1
    retw.n
    .size wlan_crypto_tkip_mic_check, . - wlan_crypto_tkip_mic_check

# ---- wlan_get_crypto_type  (code 0x9154d8, data view 0x5154d8, 44 bytes)  found by: call
#      module -; name confidence high; strid:"wlan_get_crypto_type"; callers=3
    .section .text.o5154d8, "ax", @progbits
    .balign 4
    .global wlan_get_crypto_type
    .type wlan_get_crypto_type, @function
wlan_get_crypto_type:
    entry   a1, 32
    beqz.n  a2, .Lb_5154f8
    beqi    a2, 2, .Lb_515500
    beqi    a2, 4, .Lb_5154fc
    mov.n   a12, a2
    L32R    a8, lit_5031e8
    L32R    a10, lit_5032f0
    l32i    a8, a8, 0x104
    L32R    a11, lit_5032f4
    callx8  a8
    movi.n  a2, 1
    retw.n
.Lb_5154f8:
    movi.n  a2, 2
    retw.n
.Lb_5154fc:
    movi.n  a2, 3
    retw.n
.Lb_515500:
    movi.n  a2, 4
    retw.n
    .size wlan_get_crypto_type, . - wlan_get_crypto_type

# ---- wlan_crypto_leave_cleanup  (code 0x915504, data view 0x515504, 56 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o515504, "ax", @progbits
    .balign 4
    .global wlan_crypto_leave_cleanup
    .type wlan_crypto_leave_cleanup, @function
wlan_crypto_leave_cleanup:
    entry   a1, 32
    L32R    a3, lit_5032f8
    add.n   a3, a2, a3
    l32i    a8, a3, 0x1fc
    movi.n  a4, 0
    bnei    a8, 1, .Lb_51551e
    movi.n  a10, 1
    movi.n  a11, 2
    call8   pm_set_powermode
    s32i    a4, a3, 0x1fc
.Lb_51551e:
    l32i    a10, a2, 0x1ec
    addmi   a10, a10, 0x600
    l32i    a10, a10, 148
    beqz.n  a10, .Lb_51553a
    l32i.n  a11, a10, 16
    l8ui    a11, a11, 56
    call8   txrx_host_buf_return
    l32i    a12, a2, 0x1ec
    addmi   a12, a12, 0x600
    s32i    a4, a12, 148
.Lb_51553a:
    retw.n
    .size wlan_crypto_leave_cleanup, . - wlan_crypto_leave_cleanup

# ---- wlan_wep_static_key_clear  (code 0x91553c, data view 0x51553c, 32 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o51553c, "ax", @progbits
    .balign 4
    .global wlan_wep_static_key_clear
    .type wlan_wep_static_key_clear, @function
wlan_wep_static_key_clear:
    entry   a1, 32
    movi.n  a11, 0
    movi.n  a12, 44
    movi    a10, 0x654
    l32i    a9, a2, 0x1ec
    L32R    a8, lit_5031e8
    add.n   a2, a9, a10
    l32i    a8, a8, 188
    mov.n   a10, a2
    callx8  a8
    movi.n  a11, 5
    s32i.n  a11, a2, 4
    retw.n
    .size wlan_wep_static_key_clear, . - wlan_wep_static_key_clear

# ---- wlan_wep_static_key_is_set  (code 0x91555c, data view 0x51555c, 21 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o51555c, "ax", @progbits
    .balign 4
    .global wlan_wep_static_key_is_set
    .type wlan_wep_static_key_is_set, @function
wlan_wep_static_key_is_set:
    entry   a1, 32
    movi.n  a3, 1
    l32i    a4, a2, 0x1ec
    movi.n  a2, 0
    addmi   a4, a4, 0x600
    l32i    a4, a4, 88
    moveqz  a2, a3, a4
    retw.n
    .size wlan_wep_static_key_is_set, . - wlan_wep_static_key_is_set

# ---- wlan_wep_static_key_apply  (code 0x915574, data view 0x515574, 69 bytes)  found by: call
#      module -; name confidence low; callers=5
    .section .text.o515574, "ax", @progbits
    .balign 4
    .global wlan_wep_static_key_apply
    .type wlan_wep_static_key_apply, @function
wlan_wep_static_key_apply:
    entry   a1, 32
    movi    a13, 0x118
    movi    a9, 0x654
    L32R    a10, lit_5032fc
    l32i    a11, a2, 0x1ec
    add.n   a10, a2, a10
    add.n   a9, a11, a9
    addi    a11, a11, 40
    l8ui    a9, a9, 0
    s8i     a9, a3, 133
    mul16u  a13, a9, a13
    l32i    a12, a10, 0x120
    add.n   a13, a11, a13
    beqz.n  a12, .Lb_51559d
    s8i     a9, a12, 96
.Lb_51559d:
    l32i    a12, a10, 0x2dc
    s32i    a13, a3, 136
    beqz.n  a12, .Lb_5155b7
    mov.n   a11, a3
    mov.n   a10, a2
    movi.n  a12, 0
    call8   wlan_crypto_key_install_done
    l32i    a14, a2, 0x218
    bnei    a14, 2, .Lb_5155b7
    call8   cm_handshake_complete
.Lb_5155b7:
    retw.n
    .size wlan_wep_static_key_apply, . - wlan_wep_static_key_apply

# ---- wlan_wep_static_key_store  (code 0x9155bc, data view 0x5155bc, 85 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5155bc, "ax", @progbits
    .balign 4
    .global wlan_wep_static_key_store
    .type wlan_wep_static_key_store, @function
wlan_wep_static_key_store:
    entry   a1, 32
    L32R    a9, lit_5032b0
    extui   a14, a4, 0, 8
    l32i    a13, a2, 0x1ec
    movi    a15, 0x654
    add.n   a13, a13, a15
    bltui   a14, 4, .Lb_5155df
    L32R    a10, lit_5032b4
    L32R    a8, lit_503300
    memw
    l32i    a8, a8, 100
    memw
.Lb_5155df:
    l32i.n  a11, a3, 0
    beqz.n  a11, .Lb_5155f2
    memw
    addmi   a12, a9, 0x300
    addi    a12, a12, 125
    l32i    a12, a12, 116
    memw
.Lb_5155f2:
    addi.n  a11, a3, 6
    L32R    a8, lit_5031e8
    s8i     a14, a13, 0
    movi.n  a10, 0
    s32i.n  a10, a13, 4
    l16ui   a9, a3, 4
    addi.n  a10, a13, 10
    s16i    a9, a13, 8
    l32i    a8, a8, 192
    l16ui   a12, a3, 4
    callx8  a8
    retw.n
    .size wlan_wep_static_key_store, . - wlan_wep_static_key_store

# ---- wlan_crypto_set_bssid  (code 0x915614, data view 0x515614, 26 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o515614, "ax", @progbits
    .balign 4
    .global wlan_crypto_set_bssid
    .type wlan_crypto_set_bssid, @function
wlan_crypto_set_bssid:
    entry   a1, 32
    mov.n   a11, a3
    movi    a12, 0x688
    l32i    a10, a2, 0x1ec
    L32R    a8, lit_5031e8
    add.n   a10, a10, a12
    l32i    a8, a8, 192
    movi.n  a12, 6
    callx8  a8
    retw.n
    .size wlan_crypto_set_bssid, . - wlan_crypto_set_bssid

# ---- wlan_crypto_key_install_done  (code 0x915630, data view 0x515630, 67 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o515630, "ax", @progbits
    .balign 4
    .global wlan_crypto_key_install_done
    .type wlan_crypto_key_install_done, @function
wlan_crypto_key_install_done:
    entry   a1, 32
    L32R    a12, lit_503304
    bnez.n  a4, .Lb_51565e
    movi.n  a10, 64
    l16ui   a9, a3, 36
    movi.n  a11, 2
    s8i     a11, a3, 140
    or      a9, a9, a10
    l32i    a8, a2, 0x18c
    s16i    a9, a3, 36
    beqz.n  a8, .Lb_515671
    mov.n   a10, a2
    add.n   a11, a2, a12
    l32i    a11, a11, 92
    movi    a12, 148
    add.n   a11, a11, a12
    call8   ccx_on_connected
    retw.n
.Lb_51565e:
    add.n   a2, a2, a12
    l32i    a13, a2, 0x39c
    beqz.n  a13, .Lb_515671
    movi.n  a10, 1
    movi.n  a11, 2
    call8   pm_set_powermode
    movi.n  a14, 0
    s32i    a14, a2, 0x39c
.Lb_515671:
    retw.n
    .size wlan_crypto_key_install_done, . - wlan_crypto_key_install_done

# ---- wlan_install_group_key  (code 0x915674, data view 0x515674, 92 bytes)  found by: call
#      module -; name confidence high; strid:"wlan_install_group_key"; callers=2
    .section .text.o515674, "ax", @progbits
    .balign 4
    .global wlan_install_group_key
    .type wlan_install_group_key, @function
wlan_install_group_key:
    entry   a1, 32
    bltui   a4, 4, .Lb_51569e
    movi.n  a2, -1
    retw.n
.Lb_51567e:
    l32i    a8, a3, 0x13c
    beqz.n  a8, .Lb_515686
    call8   cm_handshake_complete
.Lb_515686:
    movi.n  a2, 0
.Lb_515688:
    l32i    a9, a3, 0x2c0
    bnei    a9, 1, .Lb_51569c
    movi.n  a10, 1
    movi.n  a11, 2
    call8   pm_set_powermode
    movi.n  a10, 0
    s32i    a10, a3, 0x2c0
    retw.n
.Lb_51569c:
    retw.n
.Lb_51569e:
    mov.n   a11, a3
    L32R    a8, lit_50328c
    extui   a10, a4, 0, 16
    l32i.n  a8, a8, 0
    movi.n  a12, 0
    l32i    a8, a8, 144
    movi.n  a13, 0
    callx8  a8
    L32R    a3, lit_503308
    add.n   a3, a2, a3
    beqi    a10, 1, .Lb_51567e
    mov.n   a12, a4
    L32R    a8, lit_5031e8
    L32R    a10, lit_50330c
    l32i    a8, a8, 0x104
    L32R    a11, lit_503310
    callx8  a8
    movi.n  a2, -1
    j       .Lb_515688
    .size wlan_install_group_key, . - wlan_install_group_key

# ---- wlan_install_pairwise_key  (code 0x9156d0, data view 0x5156d0, 58 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5156d0, "ax", @progbits
    .balign 4
    .global wlan_install_pairwise_key
    .type wlan_install_pairwise_key, @function
wlan_install_pairwise_key:
    entry   a1, 32
    mov.n   a11, a4
    extui   a10, a6, 0, 16
    L32R    a8, lit_50328c
    movi.n  a13, 0
    l32i.n  a8, a8, 0
    movi.n  a12, 0
    l32i    a8, a8, 144
    movnez  a12, a3, a5
    callx8  a8
    bnei    a10, 1, .Lb_5156fd
    s8i     a6, a3, 133
    mov.n   a10, a2
    mov.n   a11, a3
    movi.n  a12, 0
    call8   wlan_crypto_key_install_done
    movi.n  a2, 0
    retw.n
.Lb_5156fd:
    mov.n   a10, a2
    mov.n   a11, a3
    movi.n  a12, -1
    call8   wlan_crypto_key_install_done
    movi.n  a2, -1
    retw.n
    .size wlan_install_pairwise_key, . - wlan_install_pairwise_key

# ---- wlan_key_slot_delete  (code 0x91570c, data view 0x51570c, 38 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51570c, "ax", @progbits
    .balign 4
    .global wlan_key_slot_delete
    .type wlan_key_slot_delete, @function
wlan_key_slot_delete:
    entry   a1, 32
    L32R    a8, lit_50328c
    extui   a10, a3, 0, 16
    l32i.n  a8, a8, 0
    l32i    a9, a2, 0x1ec
    l32i    a8, a8, 148
    addi    a2, a9, 40
    callx8  a8
    movi    a9, 0x118
    mul16u  a9, a3, a9
    add.n   a9, a2, a9
    movi.n  a2, 0
    s8i     a2, a9, 1
    retw.n
    .size wlan_key_slot_delete, . - wlan_key_slot_delete

# ---- wlan_node_key_delete  (code 0x915734, data view 0x515734, 59 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o515734, "ax", @progbits
    .balign 4
    .global wlan_node_key_delete
    .type wlan_node_key_delete, @function
wlan_node_key_delete:
    entry   a1, 32
    L32R    a8, lit_50328c
    l8ui    a10, a3, 133
    l32i.n  a8, a8, 0
    l32i    a9, a2, 0x1ec
    l32i    a8, a8, 148
    addi    a2, a9, 40
    callx8  a8
    L32R    a12, lit_503314
    movi    a10, 0x118
    l8ui    a9, a3, 133
    l16ui   a11, a3, 36
    mul16u  a9, a9, a10
    movi    a10, 255
    and     a11, a11, a12
    s16i    a11, a3, 36
    add.n   a9, a2, a9
    s8i     a10, a3, 133
    movi.n  a2, 0
    s8i     a2, a9, 1
    retw.n
    .size wlan_node_key_delete, . - wlan_node_key_delete

# ---- wlan_keys_delete_all  (code 0x915770, data view 0x515770, 40 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o515770, "ax", @progbits
    .balign 4
    .global wlan_keys_delete_all
    .type wlan_keys_delete_all, @function
wlan_keys_delete_all:
    entry   a1, 32
    l32i    a8, a2, 0x1ec
    addmi   a8, a8, 0x600
    l32i    a8, a8, 88
    movi.n  a4, 0
    beqz.n  a8, .Lb_515796
.Lb_515780:
    mov.n   a10, a2
    mov.n   a11, a4
    call8   wlan_key_slot_delete
    addi.n  a4, a4, 1
    extui   a4, a4, 0, 8
    bnei    a4, 4, .Lb_515780
    mov.n   a10, a2
    mov.n   a11, a3
    call8   wlan_node_key_delete
.Lb_515796:
    retw.n
    .size wlan_keys_delete_all, . - wlan_keys_delete_all

# ---- wlan_group_key_add  (code 0x915798, data view 0x515798, 111 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o515798, "ax", @progbits
    .balign 4
    .global wlan_group_key_add
    .type wlan_group_key_add, @function
wlan_group_key_add:
    entry   a1, 32
    l32i    a11, a2, 0x1ec
    l32i.n  a10, a3, 0
    addi    a11, a11, 40
    beqz.n  a10, .Lb_5157d4
    movi    a7, 0x118
    mul16u  a7, a5, a7
    add.n   a7, a11, a7
    bbci    a6, 1, .Lb_5157c4
    mov.n   a11, a4
    movi.n  a12, 8
    L32R    a8, lit_5031e8
    movi    a10, 0x108
    l32i    a8, a8, 192
    add.n   a10, a7, a10
    callx8  a8
    l32i.n  a10, a3, 0
.Lb_5157c4:
    bbci    a6, 0, .Lb_5157dc
    movi.n  a11, 1
    movi.n  a12, 0
    s32i    a12, a7, 0x114
    s32i    a11, a7, 0x110
    j       .Lb_5157dc
.Lb_5157d4:
    movi    a7, 0x118
    mul16u  a7, a5, a7
    add.n   a7, a11, a7
.Lb_5157dc:
    s8i     a5, a7, 0
    call8   wlan_get_crypto_type
    mov.n   a11, a3
    s32i.n  a10, a7, 4
    mov.n   a12, a5
    mov.n   a10, a2
    call8   wlan_install_group_key
    bnez.n  a10, .Lb_515805
    movi.n  a9, 1
    s8i     a9, a7, 1
    l32i    a8, a2, 0x21c
    addmi   a10, a2, 0x1000
    addi    a8, a8, -2
    bgeui   a8, 6, .Lb_515805
    l32i.n  a10, a10, 4
    s8i     a5, a10, 96
.Lb_515805:
    retw.n
    .size wlan_group_key_add, . - wlan_group_key_add

# ---- wlan_pairwise_key_add  (code 0x915808, data view 0x515808, 154 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o515808, "ax", @progbits
    .balign 4
    .global wlan_pairwise_key_add
    .type wlan_pairwise_key_add, @function
wlan_pairwise_key_add:
    entry   a1, 48
    s32i.n  a3, a1, 12
    l32i    a7, a2, 0x1ec
    l32i.n  a10, a4, 0
    addi    a7, a7, 40
    beqz    a10, .Lb_515872
    s32i.n  a5, a1, 4
    s32i.n  a2, a1, 8
    l8ui    a9, a1, 48
    s32i.n  a9, a1, 0
    bbci    a9, 1, .Lb_515849
    L32R    a2, lit_5031e8
    movi    a5, 0x468
    movi.n  a3, 0
.Lb_51582c:
    mov.n   a11, a6
    movi.n  a12, 8
    l32i    a8, a2, 192
    slli    a10, a3, 4
    add.n   a10, a7, a10
    add.n   a10, a10, a5
    callx8  a8
    addi.n  a3, a3, 1
    extui   a3, a3, 0, 8
    bnei    a3, 16, .Lb_51582c
    l32i.n  a9, a1, 0
    l32i.n  a10, a4, 0
.Lb_515849:
    l32i.n  a2, a1, 8
    l32i.n  a5, a1, 4
    bbci    a9, 0, .Lb_515872
    movi    a13, 0x278
    movi.n  a3, 0
    movi.n  a12, 0
    movi    a9, 1
    movi    a8, 16
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a8, .Lb_515872
    .end transform
    slli    a8, a3, 4
    add.n   a8, a7, a8
    addi.n  a3, a3, 1
    extui   a3, a3, 0, 8
    add.n   a8, a8, a13
    s32i    a12, a8, 0x1fc
    s32i    a9, a8, 0x1f8
.Lb_515872:
    l32i.n  a3, a1, 12
    movi.n  a11, 0
    movi    a6, 0x3e0
    movi    a9, 0x460
    add.n   a9, a7, a9
    add.n   a6, a7, a6
    s8i     a11, a6, 128
    s32i    a9, a3, 136
    call8   wlan_get_crypto_type
    mov.n   a11, a3
    mov.n   a12, a4
    mov.n   a13, a5
    s32i    a10, a6, 132
    movi.n  a14, 4
    mov.n   a10, a2
    call8   wlan_install_pairwise_key
    bnez.n  a10, .Lb_5158a0
    movi.n  a9, 1
    s8i     a9, a6, 129
.Lb_5158a0:
    retw.n
    .size wlan_pairwise_key_add, . - wlan_pairwise_key_add

# ---- wlan_pmkid_cache_init  (code 0x9158a4, data view 0x5158a4, 22 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5158a4, "ax", @progbits
    .balign 4
    .global wlan_pmkid_cache_init
    .type wlan_pmkid_cache_init, @function
wlan_pmkid_cache_init:
    entry   a1, 32
    movi    a11, 0x5a0
    L32R    a8, lit_5031e8
    l32i    a10, a2, 0x1ec
    l32i    a8, a8, 0x2ec
    add.n   a10, a10, a11
    callx8  a8
    retw.n
    .size wlan_pmkid_cache_init, . - wlan_pmkid_cache_init

# ---- wlan_pmkid_write_ie  (code 0x9158bc, data view 0x5158bc, 53 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5158bc, "ax", @progbits
    .balign 4
    .global wlan_pmkid_write_ie
    .type wlan_pmkid_write_ie, @function
wlan_pmkid_write_ie:
    entry   a1, 32
    movi.n  a12, 0
    beqz.n  a3, .Lb_5158ca
    l32i.n  a9, a3, 20
    movi.n  a8, 1
    movnez  a12, a8, a9
.Lb_5158ca:
    mov.n   a14, a4
    movi    a10, 0x5a0
    l32i    a11, a2, 0x1ec
    L32R    a8, lit_5031e8
    movi.n  a9, 0
    movi    a13, 148
    add.n   a13, a3, a13
    moveqz  a13, a9, a12
    l32i    a8, a8, 0x300
    add.n   a10, a11, a10
    addmi   a11, a11, 0x600
    l32i    a11, a11, 144
    callx8  a8
    mov.n   a2, a10
    retw.n
    .size wlan_pmkid_write_ie, . - wlan_pmkid_write_ie

# ---- wlan_pmkid_lookup  (code 0x9158f4, data view 0x5158f4, 26 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o5158f4, "ax", @progbits
    .balign 4
    .global wlan_pmkid_lookup
    .type wlan_pmkid_lookup, @function
wlan_pmkid_lookup:
    entry   a1, 32
    mov.n   a11, a3
    movi    a12, 0x5a0
    L32R    a8, lit_5031e8
    l32i    a10, a2, 0x1ec
    l32i    a8, a8, 0x2f8
    add.n   a10, a10, a12
    callx8  a8
    mov.n   a2, a10
    retw.n
    .size wlan_pmkid_lookup, . - wlan_pmkid_lookup

# ---- wlan_pmkid_set  (code 0x915910, data view 0x515910, 220 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o515910, "ax", @progbits
    .balign 4
    .global wlan_pmkid_set
    .type wlan_pmkid_set, @function
wlan_pmkid_set:
    entry   a1, 48
    s32i.n  a4, a1, 4
    mov.n   a10, a3
    l32i    a8, a2, 0x1ec
    movi    a9, 0x5a0
    add.n   a8, a8, a9
    s32i.n  a8, a1, 0
    call8   ro_find_bss
    s32i.n  a10, a1, 8
    movi.n  a6, 0
    L32R    a7, lit_5031e8
    movi    a8, 177
    l32i.n  a4, a1, 0
    movi.n  a9, 0
    s32i.n  a9, a1, 12
    mov.n   a2, a4
    addi.n  a5, a4, 1
    add.n   a4, a4, a8
.Lb_51593a:
    mov.n   a10, a5
    mov.n   a11, a3
    l32i    a8, a7, 200
    movi.n  a12, 6
    callx8  a8
    bnez.n  a10, .Lb_51594d
    movi.n  a9, 1
    j       .Lb_51598a
.Lb_51594d:
    l8ui    a9, a2, 1
    l8ui    a10, a2, 2
    bnez.n  a9, .Lb_515970
    bnez.n  a10, .Lb_515970
    l8ui    a11, a2, 3
    bnez.n  a11, .Lb_515970
    l8ui    a12, a2, 4
    bnez.n  a12, .Lb_515970
    l8ui    a13, a2, 5
    bnez.n  a13, .Lb_515970
    l8ui    a15, a2, 6
    l32i.n  a14, a1, 12
    moveqz  a14, a5, a15
    s32i.n  a14, a1, 12
.Lb_515970:
    addi    a2, a2, 22
    mov.n   a12, a6
    addi    a5, a5, 22
    addi.n  a6, a6, 1
    bne     a5, a4, .Lb_51593a
    l32i.n  a5, a1, 0
    movi.n  a8, 22
    mull    a8, a12, a8
    movi.n  a9, 0
    add.n   a5, a5, a8
    addi.n  a5, a5, 1
.Lb_51598a:
    l32i.n  a10, a1, 4
    beqz.n  a10, .Lb_51599e
    beqz.n  a9, .Lb_5159c2
    addi.n  a10, a5, 6
    l32i.n  a11, a1, 4
    l32i    a8, a7, 192
    movi.n  a12, 16
    callx8  a8
    retw.n
.Lb_51599e:
    beqz.n  a9, .Lb_5159c0
    mov.n   a10, a5
    movi.n  a11, 0
    l32i    a8, a7, 188
    movi.n  a12, 6
    callx8  a8
    addi.n  a10, a5, 6
    movi.n  a11, 0
    l32i    a8, a7, 188
    movi.n  a12, 16
    callx8  a8
    l32i.n  a9, a1, 8
    movi.n  a10, 0
    beqz.n  a9, .Lb_5159c0
    s32i.n  a10, a9, 20
.Lb_5159c0:
    retw.n
.Lb_5159c2:
    l32i.n  a12, a1, 12
    beqz    a12, .Lb_5159c0
    mov.n   a11, a3
    mov.n   a10, a12
    l32i    a8, a7, 192
    movi.n  a12, 6
    callx8  a8
    l32i.n  a11, a1, 4
    movi.n  a12, 16
    l32i.n  a10, a1, 12
    l32i    a8, a7, 192
    addi.n  a10, a10, 6
    callx8  a8
    l32i.n  a11, a1, 8
    movi.n  a12, 1
    beqz    a11, .Lb_5159c0
    s32i.n  a12, a11, 20
    retw.n
    .size wlan_pmkid_set, . - wlan_pmkid_set

# ---- wmi_cmd_add_cipher_key  (code 0x9159ec, data view 0x5159ec, 302 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5159ec, "ax", @progbits
    .balign 4
    .global wmi_cmd_add_cipher_key
    .type wmi_cmd_add_cipher_key, @function
wmi_cmd_add_cipher_key:
    entry   a1, 96
    L32R    a12, lit_5031e8
    l8ui    a5, a3, 44
    l8ui    a4, a3, 1
    L32R    a6, lit_503318
    beqi    a4, 2, .Lb_515a16
    add.n   a8, a2, a6
    l32i    a8, a8, 0x1fc
    beqz    a8, .Lb_515b0e
    l32i    a9, a2, 0x220
    l32i    a10, a2, 0x228
    addi.n  a9, a9, -1
    beqz    a9, .Lb_515b0e
    addi.n  a10, a10, -1
    beqz    a10, .Lb_515b0e
.Lb_515a16:
    l8ui    a11, a3, 0
    movi.n  a7, 0
    bltui   a11, 4, .Lb_515a2d
    L32R    a14, lit_50331c
    L32R    a13, lit_503320
    memw
    l32i    a13, a13, 68
    memw
.Lb_515a2d:
    movi.n  a13, 2
    beqi    a4, 4, .Lb_515a42
    bnei    a4, 3, .Lb_515a3a
    movi.n  a13, 4
    j       .Lb_515a42
.Lb_515a3a:
    l32i.n  a13, a1, 16
    addi    a15, a4, -2
    moveqz  a13, a7, a15
.Lb_515a42:
    addi    a10, a1, 22
    addi.n  a11, a3, 12
    L32R    a8, lit_5031e8
    movi.n  a9, 1
    s32i.n  a13, a1, 16
    l8ui    a12, a3, 3
    s16i    a12, a1, 20
    s8i     a9, a1, 54
    l32i    a8, a8, 192
    s8i     a7, a1, 55
    callx8  a8
    l8ui    a10, a3, 2
    add.n   a12, a2, a6
    bbci    a10, 0, .Lb_515a91
    bbci    a10, 1, .Lb_515a80
    mov.n   a10, a2
    addi    a11, a1, 16
    l8ui    a12, a3, 0
    call8   wlan_wep_static_key_store
    mov.n   a10, a2
    movi    a11, 0x244
    add.n   a11, a2, a11
    call8   wlan_wep_static_key_apply
.Lb_515a80:
    mov.n   a10, a2
    addi.n  a12, a3, 4
    l8ui    a13, a3, 0
    addi    a11, a1, 16
    mov.n   a14, a5
    call8   wlan_group_key_add
    retw.n
.Lb_515a91:
    l32i    a12, a12, 0x1fc
    bnez.n  a12, .Lb_515aa5
    L32R    a8, lit_5031e8
    movi.n  a10, 22
    l32i    a8, a8, 0x288
    movi.n  a11, 2
    callx8  a8
    retw.n
.Lb_515aa5:
    l32i    a11, a2, 0x1ec
    addmi   a11, a11, 0x600
    l32i    a11, a11, 148
    beqz.n  a11, .Lb_515abe
    mov.n   a10, a2
    call8   txrx_encap_and_send
    l32i    a12, a2, 0x1ec
    addmi   a12, a12, 0x600
    s32i    a7, a12, 148
.Lb_515abe:
    addi.n  a14, a3, 4
    mov.n   a10, a2
    addi    a12, a1, 16
    movi.n  a13, 1
    movi    a11, 0x244
    l8ui    a15, a3, 0
    s32i.n  a5, a1, 0
    add.n   a11, a2, a11
    call8   wlan_pairwise_key_add
    L32R    a13, lit_503324
    movi    a3, 0x16a
    add.n   a3, a2, a3
    l16ui   a12, a3, 254
    and     a12, a12, a13
    s16i    a12, a3, 254
    bnei    a4, 3, .Lb_515b0c
    movi.n  a12, 8
    movi    a11, 0x680
    l32i    a10, a2, 0x1ec
    L32R    a8, lit_5031e8
    add.n   a10, a10, a11
    l32i    a8, a8, 192
    addi    a11, a1, 46
    callx8  a8
    l16ui   a12, a3, 254
    movi    a13, 0x100
    or      a12, a12, a13
    s16i    a12, a3, 254
    retw.n
.Lb_515b0c:
    retw.n
.Lb_515b0e:
    movi.n  a10, 22
    l32i    a8, a12, 0x288
    movi.n  a11, 2
    callx8  a8
    retw.n
    .size wmi_cmd_add_cipher_key, . - wmi_cmd_add_cipher_key

# ---- wmi_cmd_set_tkip_countermeasures  (code 0x915b1c, data view 0x515b1c, 120 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o515b1c, "ax", @progbits
    .balign 4
    .global wmi_cmd_set_tkip_countermeasures
    .type wmi_cmd_set_tkip_countermeasures, @function
wmi_cmd_set_tkip_countermeasures:
    entry   a1, 48
    L32R    a5, lit_5031e8
    l8ui    a8, a3, 0
    movi    a4, 0x16a
    add.n   a4, a2, a4
    movi.n  a3, 1
    l32i    a13, a5, 188
    bnei    a8, 1, .Lb_515b6e
    mov.n   a10, a1
    movi.n  a11, 0
    movi.n  a12, 7
    callx8  a13
    movi    a12, 0x688
    l32i    a8, a5, 192
    s8i     a3, a1, 0
    l16ui   a13, a4, 254
    movi    a14, 128
    or      a13, a13, a14
    s16i    a13, a4, 254
    l32i    a11, a2, 0x1ec
    addi.n  a2, a1, 1
    add.n   a11, a11, a12
    mov.n   a10, a2
    movi.n  a12, 6
    callx8  a8
    l8ui    a10, a1, 0
    mov.n   a11, a2
    slli    a10, a10, 24
    srai    a10, a10, 24
    call8   ro_add_bad_ap
    retw.n
.Lb_515b6e:
    addi.n  a10, a1, 7
    movi.n  a11, 0
    mov.n   a12, a3
    callx8  a13
    L32R    a12, lit_503328
    s8i     a3, a1, 7
    l16ui   a11, a4, 254
    and     a11, a11, a12
    s16i    a11, a4, 254
    l8ui    a10, a1, 7
    slli    a10, a10, 24
    srai    a10, a10, 24
    call8   ro_delete_bad_ap
    retw.n
    .size wmi_cmd_set_tkip_countermeasures, . - wmi_cmd_set_tkip_countermeasures

# ---- wlan_tkip_mic_failure  (code 0x915b94, data view 0x515b94, 47 bytes)  found by: call, pointer in data
#      module -; name confidence low; callers=2
    .section .text.o515b94, "ax", @progbits
    .balign 4
    .global wlan_tkip_mic_failure
    .type wlan_tkip_mic_failure, @function
wlan_tkip_mic_failure:
    entry   a1, 32
    mov.n   a10, a2
    l8ui    a4, a3, 4
    mov.n   a11, a3
    extui   a4, a4, 0, 1
    call8   wlan_crypto_hdr_space
    bnez.n  a4, .Lb_515bab
    movi.n  a10, 0
    j       .Lb_515bb6
.Lb_515bab:
    extui   a10, a10, 0, 16
    add.n   a10, a3, a10
    l8ui    a10, a10, 3
    extui   a10, a10, 6, 8
.Lb_515bb6:
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x268
    mov.n   a11, a4
    callx8  a8
    retw.n
    .size wlan_tkip_mic_failure, . - wlan_tkip_mic_failure

# ---- wlan_rx_decrypt_error  (code 0x915bc4, data view 0x515bc4, 122 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o515bc4, "ax", @progbits
    .balign 4
    .global wlan_rx_decrypt_error
    .type wlan_rx_decrypt_error, @function
wlan_rx_decrypt_error:
    entry   a1, 32
    mov.n   a10, a2
    l8ui    a4, a3, 4
    mov.n   a11, a3
    extui   a4, a4, 0, 1
    call8   wlan_crypto_hdr_space
    movi    a11, 0x118
    bnez.n  a4, .Lb_515be2
    addmi   a9, a2, 0x200
    l8ui    a9, a9, 201
    j       .Lb_515bed
.Lb_515be2:
    extui   a9, a10, 0, 16
    add.n   a9, a3, a9
    l8ui    a9, a9, 3
    extui   a9, a9, 6, 8
.Lb_515bed:
    mul16s  a11, a9, a11
    l32i    a10, a2, 0x1ec
    add.n   a10, a10, a11
    l8ui    a10, a10, 41
    bnez.n  a10, .Lb_515c18
    l32i.n  a12, a6, 44
    movi.n  a10, 2
    addi.n  a12, a12, 1
    s8i     a12, a6, 44
    srli    a12, a12, 8
    s8i     a12, a6, 45
    srli    a12, a12, 8
    s8i     a12, a6, 46
    srli    a12, a12, 8
    s8i     a12, a6, 47
    j       .Lb_515c33
.Lb_515c18:
    l32i.n  a13, a6, 48
    movi.n  a10, 4
    addi.n  a13, a13, 1
    s8i     a13, a6, 48
    srli    a13, a13, 8
    s8i     a13, a6, 49
    srli    a13, a13, 8
    s8i     a13, a6, 50
    srli    a13, a13, 8
    s8i     a13, a6, 51
.Lb_515c33:
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x26c
    callx8  a8
    retw.n
    .size wlan_rx_decrypt_error, . - wlan_rx_decrypt_error

# ---- wmi_cmd_delete_cipher_key  (code 0x915c40, data view 0x515c40, 5 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o515c40, "ax", @progbits
    .balign 4
    .global wmi_cmd_delete_cipher_key
    .type wmi_cmd_delete_cipher_key, @function
wmi_cmd_delete_cipher_key:
    entry   a1, 32
    retw.n
    .size wmi_cmd_delete_cipher_key, . - wmi_cmd_delete_cipher_key

# ---- wmi_cmd_add_krk  (code 0x915c48, data view 0x515c48, 12 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o515c48, "ax", @progbits
    .balign 4
    .global wmi_cmd_add_krk
    .type wmi_cmd_add_krk, @function
wmi_cmd_add_krk:
    entry   a1, 32
    mov.n   a11, a3
    mov.n   a10, a2
    call8   ccx_add_krk
    retw.n
    .size wmi_cmd_add_krk, . - wmi_cmd_add_krk

# ---- wmi_cmd_delete_krk  (code 0x915c54, data view 0x515c54, 10 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o515c54, "ax", @progbits
    .balign 4
    .global wmi_cmd_delete_krk
    .type wmi_cmd_delete_krk, @function
wmi_cmd_delete_krk:
    entry   a1, 32
    mov.n   a10, a2
    call8   ccx_delete_krk
    retw.n
    .size wmi_cmd_delete_krk, . - wmi_cmd_delete_krk

# ---- wmi_cmd_set_akmp_params  (code 0x915c60, data view 0x515c60, 28 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o515c60, "ax", @progbits
    .balign 4
    .global wmi_cmd_set_akmp_params
    .type wmi_cmd_set_akmp_params, @function
wmi_cmd_set_akmp_params:
    entry   a1, 32
    l32i.n  a4, a3, 0
    movi    a8, 0x494
    l32i    a5, a2, 0x1ec
    movi.n  a2, 1
    add.n   a5, a5, a8
    bbci    a4, 0, .Lb_515c77
.Lb_515c72:
    s32i    a2, a5, 0x1fc
    retw.n
.Lb_515c77:
    movi.n  a2, 0
    j       .Lb_515c72
    .size wmi_cmd_set_akmp_params, . - wmi_cmd_set_akmp_params

# ---- wmi_cmd_set_pmkid_list  (code 0x915c7c, data view 0x515c7c, 24 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o515c7c, "ax", @progbits
    .balign 4
    .global wmi_cmd_set_pmkid_list
    .type wmi_cmd_set_pmkid_list, @function
wmi_cmd_set_pmkid_list:
    entry   a1, 32
    mov.n   a10, a3
    movi    a12, 0x5a0
    L32R    a8, lit_5031e8
    l32i    a11, a2, 0x1ec
    l32i    a8, a8, 0x2f4
    add.n   a11, a11, a12
    callx8  a8
    retw.n
    .size wmi_cmd_set_pmkid_list, . - wmi_cmd_set_pmkid_list

# ---- wlan_pmkid_count  (code 0x915c94, data view 0x515c94, 46 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o515c94, "ax", @progbits
    .balign 4
    .global wlan_pmkid_count
    .type wlan_pmkid_count, @function
wlan_pmkid_count:
    entry   a1, 32
    bnez.n  a3, .Lb_515c9e
    movi.n  a13, 0
    j       .Lb_515ca0
.Lb_515c9e:
    l32i.n  a13, a3, 20
.Lb_515ca0:
    movi    a10, 0x5a0
    movi.n  a11, 1
    mov.n   a12, a3
    L32R    a8, lit_5031e8
    movnez  a12, a11, a12
    l32i    a11, a2, 0x1ec
    l32i    a8, a8, 0x2fc
    add.n   a10, a11, a10
    addmi   a11, a11, 0x600
    l32i    a11, a11, 144
    callx8  a8
    mov.n   a2, a10
    retw.n
    .size wlan_pmkid_count, . - wlan_pmkid_count

# ---- wlan_pmkid_get_list  (code 0x915cc4, data view 0x515cc4, 30 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o515cc4, "ax", @progbits
    .balign 4
    .global wlan_pmkid_get_list
    .type wlan_pmkid_get_list, @function
wlan_pmkid_get_list:
    entry   a1, 32
    mov.n   a10, a3
    movi    a11, 0x5a0
    L32R    a8, lit_5031e8
    l32i    a12, a2, 0x1ec
    l32i    a8, a8, 0x2f0
    add.n   a11, a12, a11
    addmi   a12, a12, 0x600
    l32i    a12, a12, 144
    callx8  a8
    retw.n
    .size wlan_pmkid_get_list, . - wlan_pmkid_get_list

# ---- wlan_rates_mark_default_basic  (code 0x915d54, data view 0x515d54, 73 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o515d54, "ax", @progbits
    .balign 4
    .global wlan_rates_mark_default_basic
    .type wlan_rates_mark_default_basic, @function
wlan_rates_mark_default_basic:
    entry   a1, 32
    l8ui    a4, a2, 0
    blti    a4, 1, .Lb_515d9b
    movi.n  a7, 0
    L32R    a10, lit_503330
    slli    a11, a3, 4
    add.n   a10, a10, a11
    l8ui    a9, a10, 0
    movi    a11, 128
    j       .Lb_515d80
    .byte 0, 0    # 2 zero bytes, never executed
.Lb_515d72:
    or      a12, a6, a11
    s8i     a12, a8, 1
.Lb_515d78:
    l8ui    a13, a2, 0
    addi.n  a7, a7, 1
    bge     a7, a13, .Lb_515d9b
.Lb_515d80:
    add.n   a8, a7, a2
    l8ui    a6, a8, 1
    mov.n   a3, a10
    extui   a6, a6, 0, 7
    s8i     a6, a8, 1
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a9, .Lb_515d98
    .end transform
    l8ui    a12, a3, 1
    addi.n  a3, a3, 1
    beq     a12, a6, .Lb_515d72
.Lb_515d98:
    j       .Lb_515d78
.Lb_515d9b:
    retw.n
    .size wlan_rates_mark_default_basic, . - wlan_rates_mark_default_basic

# ---- wlan_rates_sort  (code 0x915da0, data view 0x515da0, 62 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o515da0, "ax", @progbits
    .balign 4
    .global wlan_rates_sort
    .type wlan_rates_sort, @function
wlan_rates_sort:
    entry   a1, 32
    l8ui    a6, a3, 0
    beqz.n  a6, .Lb_515ddc
    movi.n  a7, 0
.Lb_515daa:
    addi.n  a11, a7, 1
    extui   a5, a11, 0, 8
    bgeu    a5, a6, .Lb_515dd6
    add.n   a7, a3, a7
.Lb_515db4:
    l8ui    a9, a7, 1
    add.n   a10, a5, a3
    l8ui    a8, a10, 1
    addi.n  a5, a5, 1
    extui   a5, a5, 0, 8
    extui   a4, a9, 0, 7
    extui   a2, a8, 0, 7
    bgeu    a2, a4, .Lb_515dd3
    s8i     a8, a7, 1
    s8i     a9, a10, 1
    l8ui    a6, a3, 0
.Lb_515dd3:
    bltu    a5, a6, .Lb_515db4
.Lb_515dd6:
    extui   a7, a11, 0, 8
    bltu    a7, a6, .Lb_515daa
.Lb_515ddc:
    retw.n
    .size wlan_rates_sort, . - wlan_rates_sort

# ---- wlan_build_own_rateset  (code 0x915de0, data view 0x515de0, 316 bytes)  found by: call
#      module -; name confidence low; callers=5
    .section .text.o515de0, "ax", @progbits
    .balign 4
    .global wlan_build_own_rateset
    .type wlan_build_own_rateset, @function
wlan_build_own_rateset:
    entry   a1, 48
    mov.n   a10, a2
    call8   rc_get_table
    l32i.n  a9, a10, 0
    mov.n   a5, a10
    blti    a9, 16, .Lb_515df4
    movi.n  a12, 15
    j       .Lb_515df7
.Lb_515df4:
    extui   a12, a9, 0, 8
.Lb_515df7:
    movi.n  a10, 0
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopnez a12, .Lb_515e0f
    .end transform
    add.n   a13, a3, a10
    subx8   a11, a10, a10
    addx8   a11, a11, a5
    addi.n  a10, a10, 1
    l8ui    a11, a11, 64
    s8i     a11, a13, 1
    extui   a10, a10, 0, 8
.Lb_515e0f:
    s8i     a12, a3, 0
    l32i    a11, a2, 0x190
    beqz.n  a11, .Lb_515e1f
    mov.n   a10, a3
    call8   wlan_rates_mark_default_basic
    l8ui    a12, a3, 0
.Lb_515e1f:
    L32R    a13, lit_503334
    L32R    a6, lit_503338
    add.n   a13, a2, a13
    add.n   a6, a2, a6
    l32i    a9, a6, 0x1fc
    l16ui   a15, a13, 254
    beqz    a9, .Lb_515eb6
    addi    a7, a9, 40
    sub     a14, a7, a3
    beqz    a14, .Lb_515eb6
    bnez    a4, .Lb_515eb6
    beqz.n  a12, .Lb_515e58
    movi.n  a10, 0
.Lb_515e42:
    add.n   a12, a3, a10
    l8ui    a11, a12, 1
    addi.n  a10, a10, 1
    extui   a11, a11, 0, 7
    s8i     a11, a12, 1
    l8ui    a12, a3, 0
    extui   a10, a10, 0, 8
    bltu    a10, a12, .Lb_515e42
.Lb_515e58:
    s32i.n  a13, a1, 8
    l8ui    a14, a7, 0
    s32i.n  a14, a1, 4
    beqz    a14, .Lb_515ea8
    movi.n  a10, 0
    s32i.n  a13, a1, 8
.Lb_515e66:
    add.n   a9, a7, a10
    l8ui    a9, a9, 1
    addi.n  a10, a10, 1
    bbci    a9, 7, .Lb_515e97
    movi.n  a11, 0
    s32i.n  a9, a1, 0
    movi    a13, -129
    and     a13, a9, a13
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopnez a12, .Lb_515ea5
    .end transform
    add.n   a14, a3, a11
    l8ui    a8, a14, 1
    addi.n  a11, a11, 1
    extui   a8, a8, 0, 7
    bne     a13, a8, .Lb_515ea2
    l32i.n  a11, a1, 0
    s8i     a11, a14, 1
    l8ui    a12, a3, 0
    l8ui    a9, a7, 0
    s32i.n  a9, a1, 4
.Lb_515e97:
    l32i.n  a13, a1, 4
    extui   a10, a10, 0, 8
    bltu    a10, a13, .Lb_515e66
    j       .Lb_515ea8
.Lb_515ea2:
    extui   a11, a11, 0, 8
.Lb_515ea5:
    j       .Lb_515e97
.Lb_515ea8:
    l32i    a14, a6, 0x1fc
    l8ui    a14, a14, 24
    l32i.n  a13, a1, 8
    bbci    a14, 4, .Lb_515eb6
    extui   a15, a15, 0, 4
.Lb_515eb6:
    l32i    a11, a2, 0x190
    beqz.n  a11, .Lb_515ebe
    bnei    a11, 3, .Lb_515ec4
.Lb_515ebe:
    l16ui   a15, a13, 254
    extui   a15, a15, 4, 16
.Lb_515ec4:
    beqz.n  a12, .Lb_515eed
    movi.n  a13, 0
    movi.n  a10, 0
.Lb_515eca:
    add.n   a11, a3, a10
    l8ui    a11, a11, 1
    add.n   a14, a3, a13
    bbsi    a11, 7, .Lb_515ed7
    bbc     a15, a10, .Lb_515ee2
.Lb_515ed7:
    s8i     a11, a14, 1
    addi.n  a13, a13, 1
    extui   a13, a13, 0, 8
    l8ui    a12, a3, 0
.Lb_515ee2:
    addi.n  a10, a10, 1
    extui   a10, a10, 0, 8
    bltu    a10, a12, .Lb_515eca
    j       .Lb_515eef
.Lb_515eed:
    movi.n  a13, 0
.Lb_515eef:
    s8i     a13, a3, 0
    mov.n   a10, a2
    mov.n   a11, a3
    call8   wlan_rates_sort
    l32i    a11, a6, 0x1fc
    beqz.n  a11, .Lb_515f1a
    bnez.n  a4, .Lb_515f1a
    l32i    a12, a2, 0x190
    bnei    a12, 1, .Lb_515f13
    mov.n   a10, a2
    mov.n   a11, a5
    call8   wlan_rates_cck_protection
    extui   a11, a10, 0, 8
    j       .Lb_515f15
.Lb_515f13:
    movi.n  a11, 0
.Lb_515f15:
    mov.n   a10, a2
    call8   rc_set_protection_rate
.Lb_515f1a:
    retw.n
    .size wlan_build_own_rateset, . - wlan_build_own_rateset

# ---- wlan_isr_gen_timer  (code 0x915f1c, data view 0x515f1c, 59 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o515f1c, "ax", @progbits
    .balign 4
    .global wlan_isr_gen_timer
    .type wlan_isr_gen_timer, @function
wlan_isr_gen_timer:
    entry   a1, 32
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 128
    L32R    a10, lit_50333c
    callx8  a8
    addmi   a9, a2, 0x1000
    l32i.n  a9, a9, 4
    bnez.n  a9, .Lb_515f38
    movi.n  a2, 0
    retw.n
.Lb_515f38:
    call8   pm_is_ps_announced
    mov.n   a11, a10
    movi.n  a12, 0
    L32R    a10, lit_503340
    movi.n  a13, 0
    movnez  a12, a10, a11
    mov.n   a10, a2
    movi.n  a11, 3
    call8   txrx_send_null
    mov.n   a10, a2
    call8   wlan_bcn_resync_request
    mov.n   a2, a10
    retw.n
    .size wlan_isr_gen_timer, . - wlan_isr_gen_timer

# ---- wlan_conn_init  (code 0x915f58, data view 0x515f58, 115 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o515f58, "ax", @progbits
    .balign 4
    .global wlan_conn_init
    .type wlan_conn_init, @function
wlan_conn_init:
    entry   a1, 32
    movi.n  a11, 0
    movi    a12, 0x470
    L32R    a4, lit_5031e8
    L32R    a3, lit_503344
    l32i    a8, a4, 188
    mov.n   a10, a3
    callx8  a8
    l32i    a8, a4, 0x140
    L32R    a12, lit_503348
    movi.n  a11, 2
    movi    a10, 0x5dc
    movi.n  a5, 0
    movi.n  a9, 1
    movi    a13, 100
    s16i    a13, a3, 40
    s16i    a13, a3, 44
    s16i    a13, a3, 48
    s16i    a9, a3, 54
    s16i    a5, a3, 52
    s32i.n  a5, a3, 60
    s32i    a5, a3, 64
    s16i    a5, a3, 82
    s16i    a10, a3, 50
    s16i    a11, a12, 254
    mov.n   a10, a3
    L32R    a11, lit_50334c
    mov.n   a12, a2
    callx8  a8
    L32R    a10, lit_503350
    L32R    a11, lit_503354
    l32i    a8, a4, 0x140
    mov.n   a12, a2
    callx8  a8
    mov.n   a10, a2
    L32R    a11, lit_50333c
    L32R    a12, lit_503358
    call8   wlan_intr_register
    s32i    a3, a2, 0x1e0
    addmi   a9, a2, 0x1300
    s32i    a5, a9, 68
    retw.n
    .size wlan_conn_init, . - wlan_conn_init

# ---- wmi_cmd_set_listen_int  (code 0x915fcc, data view 0x515fcc, 135 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o515fcc, "ax", @progbits
    .balign 4
    .global wmi_cmd_set_listen_int
    .type wmi_cmd_set_listen_int, @function
wmi_cmd_set_listen_int:
    entry   a1, 32
    L32R    a9, lit_50335c
    l16ui   a11, a3, 0
    add.n   a9, a2, a9
    l32i.n  a8, a9, 56
    L32R    a10, lit_5032fc
    bnez.n  a8, .Lb_515fe3
    movi.n  a12, 0
    j       .Lb_515ff4
.Lb_515fe3:
    add.n   a12, a2, a10
    l32i    a12, a12, 0x120
    l16ui   a13, a9, 0x1c2
    l16ui   a12, a12, 32
    mul16u  a12, a12, a13
    extui   a12, a12, 0, 16
.Lb_515ff4:
    beqz.n  a11, .Lb_51600f
    l32i    a13, a2, 0x1e0
    add.n   a14, a2, a10
    l32i    a14, a14, 0x2dc
    s16i    a11, a13, 44
    beqz    a14, .Lb_51604e
    bltu    a12, a11, .Lb_516049
    s16i    a11, a13, 40
    movi.n  a11, 1
    j       .Lb_516012
.Lb_51600f:
    movi    a11, 0
.Lb_516012:
    l16ui   a9, a3, 2
    add     a14, a2, a10
    beqz    a9, .Lb_51603a
    l32i    a13, a2, 0x1e0
    l32i    a15, a14, 0x2dc
    s16i    a9, a13, 46
    beqz.n  a15, .Lb_51603a
    l32i    a8, a14, 0x120
    l16ui   a8, a8, 32
    mul16u  a8, a8, a9
    extui   a8, a8, 0, 16
    bltu    a12, a8, .Lb_51603a
    s16i    a9, a13, 42
    movi.n  a11, 1
.Lb_51603a:
    beqz.n  a11, .Lb_516047
    l32i    a9, a2, 0x18c
    bnei    a9, 1, .Lb_516047
    mov.n   a10, a2
    call8   wlan_bcn_resync_request
.Lb_516047:
    retw.n
.Lb_516049:
    movi.n  a11, 0
    j       .Lb_516012
.Lb_51604e:
    movi.n  a11, 0
    j       .Lb_516012
    .size wmi_cmd_set_listen_int, . - wmi_cmd_set_listen_int

# ---- wmi_cmd_set_beacon_int  (code 0x916054, data view 0x516054, 16 bytes)  found by: call
    .section .text.o516054, "ax", @progbits
    .balign 4
    .global wmi_cmd_set_beacon_int
    .type wmi_cmd_set_beacon_int, @function
wmi_cmd_set_beacon_int:
    entry   a1, 32
    l16ui   a3, a3, 0
    beqz.n  a3, .Lb_516062
    l32i    a4, a2, 0x1e0
    s16i    a3, a4, 48
.Lb_516062:
    retw.n
    .size wmi_cmd_set_beacon_int, . - wmi_cmd_set_beacon_int

# ---- wmi_cmd_set_bmiss_time  (code 0x916064, data view 0x516064, 55 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o516064, "ax", @progbits
    .balign 4
    .global wmi_cmd_set_bmiss_time
    .type wmi_cmd_set_bmiss_time, @function
wmi_cmd_set_bmiss_time:
    entry   a1, 32
    L32R    a12, lit_5032fc
    l16ui   a9, a3, 2
    add.n   a12, a2, a12
    beqz.n  a9, .Lb_516077
    l32i    a8, a2, 0x1e0
    s16i    a9, a8, 52
.Lb_516077:
    l16ui   a10, a3, 0
    l32i    a9, a12, 0x2dc
    beqz.n  a10, .Lb_516092
    mov.n   a11, a10
    beqz.n  a9, .Lb_51608c
    l32i    a11, a12, 0x120
    l16ui   a11, a11, 32
    maxu    a11, a11, a10
.Lb_51608c:
    l32i    a12, a2, 0x1e0
    s16i    a11, a12, 50
.Lb_516092:
    beqz.n  a9, .Lb_516099
    mov.n   a10, a2
    call8   wlan_bcn_resync_request
.Lb_516099:
    retw.n
    .size wmi_cmd_set_bmiss_time, . - wmi_cmd_set_bmiss_time

# ---- wlan_bmiss_rearm_timers  (code 0x91609c, data view 0x51609c, 27 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o51609c, "ax", @progbits
    .balign 4
    .global wlan_bmiss_rearm_timers
    .type wlan_bmiss_rearm_timers, @function
wlan_bmiss_rearm_timers:
    entry   a1, 32
    mov.n   a11, a3
    mov.n   a10, a2
    movi.n  a12, 0
    l32i    a9, a2, 0x1e0
    movi.n  a8, 1
    s32i    a8, a9, 64
    call8   wlan_beacon_timers_config
    mov.n   a10, a2
    call8   wlan_bcn_resync_request
    retw.n
    .size wlan_bmiss_rearm_timers, . - wlan_bmiss_rearm_timers

# ---- wmi_cmd_set_assoc_info  (code 0x9160b8, data view 0x5160b8, 60 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5160b8, "ax", @progbits
    .balign 4
    .global wmi_cmd_set_assoc_info
    .type wmi_cmd_set_assoc_info, @function
wmi_cmd_set_assoc_info:
    entry   a1, 32
    l8ui    a13, a3, 0
    bgeui   a13, 2, .Lb_5160e8
    addi.n  a11, a3, 2
    L32R    a8, lit_5031e8
    movi    a14, 0x134
    l32i    a10, a2, 0x1e0
    l8ui    a9, a3, 1
    movi    a15, 241
    mul16u  a13, a13, a15
    mov.n   a12, a9
    add.n   a10, a10, a13
    add.n   a10, a10, a14
    s8i     a9, a10, 0
    l32i    a8, a8, 192
    addi.n  a10, a10, 1
    callx8  a8
    retw.n
.Lb_5160e8:
    bnei    a13, 2, .Lb_5160f2
    mov.n   a10, a2
    addi.n  a11, a3, 2
    call8   ccx_parse_version_ie
.Lb_5160f2:
    retw.n
    .size wmi_cmd_set_assoc_info, . - wmi_cmd_set_assoc_info

# ---- wmi_cmd_set_appie  (code 0x9160f4, data view 0x5160f4, 76 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5160f4, "ax", @progbits
    .balign 4
    .global wmi_cmd_set_appie
    .type wmi_cmd_set_appie, @function
wmi_cmd_set_appie:
    entry   a1, 32
    l32i    a10, a2, 0x1e0
    l8ui    a12, a3, 1
    movi.n  a8, 78
    bltu    a8, a12, .Lb_51612c
    l8ui    a9, a3, 0
    beqz.n  a9, .Lb_51612e
    beqi    a9, 1, .Lb_516134
    beqi    a9, 2, .Lb_51613a
    beqi    a9, 3, .Lb_516115
    movi.n  a13, 0
    j       .Lb_51611a
.Lb_516115:
    movi    a9, 0x365
.Lb_516118:
    add.n   a13, a10, a9
.Lb_51611a:
    beqz.n  a13, .Lb_51612c
    addi.n  a10, a13, 1
    L32R    a8, lit_5031e8
    s8i     a12, a13, 0
    l32i    a8, a8, 192
    addi.n  a11, a3, 2
    callx8  a8
.Lb_51612c:
    retw.n
.Lb_51612e:
    movi    a9, 0x403
    j       .Lb_516118
.Lb_516134:
    movi    a9, 0x316
    j       .Lb_516118
.Lb_51613a:
    movi    a9, 0x3b4
    j       .Lb_516118
    .size wmi_cmd_set_appie, . - wmi_cmd_set_appie

# ---- wmi_cmd_set_wsc_status  (code 0x916140, data view 0x516140, 11 bytes)  found by: call
    .section .text.o516140, "ax", @progbits
    .balign 4
    .global wmi_cmd_set_wsc_status
    .type wmi_cmd_set_wsc_status, @function
wmi_cmd_set_wsc_status:
    entry   a1, 32
    addmi   a4, a2, 0x1300
    s32i    a3, a4, 80
    retw.n
    .size wmi_cmd_set_wsc_status, . - wmi_cmd_set_wsc_status

# ---- wlan_join_bss  (code 0x91614c, data view 0x51614c, 530 bytes)  found by: call
#      module -; name confidence medium; str:rt is NULL; callers=2
    .section .text.o51614c, "ax", @progbits
    .balign 4
    .global wlan_join_bss
    .type wlan_join_bss, @function
wlan_join_bss:
    entry   a1, 48
    l32i    a13, a2, 0x1e0
    mov.n   a11, a6
    mov.n   a14, a7
    L32R    a6, lit_5031e8
    s32i.n  a14, a1, 0
    movi.n  a7, 0
    s32i    a5, a13, 68
    s32i    a7, a13, 72
    beqz.n  a5, .Lb_516183
    bnez.n  a11, .Lb_516178
    L32R    a10, lit_503360
    L32R    a9, lit_503364
    L32R    a8, lit_503368
    memw
    l32i.n  a8, a8, 4
    memw
.Lb_516178:
    addi    a10, a13, 76
    l32i    a8, a6, 192
    movi.n  a12, 6
    callx8  a8
.Lb_516183:
    movi.n  a12, 1
    movi.n  a11, 0
    movi.n  a14, 2
    L32R    a10, lit_50336c
    movi    a5, 0x248
    add.n   a5, a2, a5
    s8i     a7, a5, 128
    add.n   a10, a2, a10
    s32i.n  a10, a1, 4
    l32i.n  a13, a4, 36
    l32i    a9, a2, 0x18c
    and     a13, a13, a14
    s32i    a3, a10, 112
    moveqz  a11, a12, a13
    beq     a9, a11, .Lb_5161b8
    s32i    a11, a2, 0x18c
    mov.n   a10, a2
    call8   txrx_wmm_apply_default_params
    mov.n   a10, a2
    call8   txrx_uapsd_state_get
    s32i.n  a7, a10, 0
.Lb_5161b8:
    l32i    a8, a2, 0x190
    movi.n  a9, 4
    bnez.n  a8, .Lb_5161c8
    l8ui    a10, a3, 36
    or      a10, a10, a9
    s8i     a10, a3, 36
.Lb_5161c8:
    mov.n   a10, a2
    call8   rc_get_table
    bnez.n  a10, .Lb_5161da
    l32i    a8, a6, 0x104
    L32R    a10, lit_503370
    callx8  a8
    retw.n
.Lb_5161da:
    movi.n  a10, 2
    movi.n  a11, 2
    call8   pm_set_powermode
    l32i.n  a9, a5, 4
    beqz.n  a9, .Lb_5161f3
    L32R    a11, lit_503374
    L32R    a10, lit_503378
    memw
    l32i.n  a10, a10, 4
    memw
.Lb_5161f3:
    L32R    a7, lit_50328c
    l32i.n  a8, a7, 0
    l32i    a8, a8, 0x134
    l32i    a10, a2, 0x18c
    callx8  a8
    mov.n   a10, a2
    movi    a6, 0x244
    add.n   a6, a2, a6
    mov.n   a11, a6
    call8   wlan_node_reset
    l8ui    a8, a3, 37
    movi    a11, 0x200
    beqz.n  a8, .Lb_51622a
    l32i.n  a12, a1, 4
    l16ui   a10, a5, 32
    l32i    a12, a12, 0x388
    mov.n   a9, a10
    beqz.n  a12, .Lb_51622d
    or      a9, a10, a11
    s16i    a9, a5, 32
    j       .Lb_51622d
.Lb_51622a:
    l16ui   a9, a5, 32
.Lb_51622d:
    bbsi    a9, 9, .Lb_516237
    mov.n   a10, a2
    movi.n  a11, 0
    call8   wlan_keepalive_set
.Lb_516237:
    l8ui    a9, a3, 24
    bbci    a9, 2, .Lb_516248
    mov.n   a10, a2
    l8ui    a11, a3, 34
    call8   wlan_apply_power_constraint
    j       .Lb_516253
.Lb_516248:
    bbci    a9, 3, .Lb_516253
    mov.n   a10, a2
    l8ui    a11, a3, 34
    call8   ccx_apply_dtpc_power
.Lb_516253:
    l32i.n  a10, a4, 40
    movi    a9, 128
    bnei    a10, 1, .Lb_516260
    movi.n  a11, 0
    j       .Lb_516270
.Lb_516260:
    bnei    a10, 2, .Lb_516268
    movi.n  a11, 1
    j       .Lb_516270
.Lb_516268:
    addi    a13, a10, -4
    movi.n  a11, 0
    moveqz  a11, a9, a13
.Lb_516270:
    l32i    a14, a2, 0x1e0
    mov.n   a10, a2
    s8i     a11, a14, 56
    call8   wlan_wep_static_key_is_set
    beqz.n  a10, .Lb_516289
    l32i.n  a15, a4, 40
    bnei    a15, 2, .Lb_516289
    mov.n   a10, a2
    mov.n   a11, a6
    call8   wlan_wep_static_key_apply
.Lb_516289:
    l32i    a8, a2, 0x18c
    addi.n  a8, a8, -1
    bnez    a8, .Lb_5162f5
    mov.n   a10, a6
    movi.n  a12, 6
    L32R    a8, lit_5031e8
    movi    a11, 148
    l32i    a8, a8, 192
    add.n   a11, a3, a11
    callx8  a8
    l32i    a9, a4, 76
    bbci    a9, 0, .Lb_5162bc
    l8ui    a12, a3, 97
    beqz.n  a12, .Lb_5162bc
    mov.n   a10, a2
    addi    a11, a3, 98
    addi    a13, a4, 60
    addi    a14, a4, 56
    call8   ieee80211_ie_group_cipher
.Lb_5162bc:
    or      a11, a3, a3
    or      a12, a4, a4
    l32i    a13, a2, 0x1e0
    or      a10, a2, a2
    addi    a13, a13, 84
    call8   mgmt_build_security_ie
    movi.n  a11, 0
    movi    a12, 0x5dc
    l32i    a9, a2, 0x1e0
    l32i.n  a8, a7, 0
    s16i    a10, a9, 82
    l32i    a8, a8, 84
    movi.n  a10, 0
    callx8  a8
    l32i.n  a10, a1, 0
    beqz    a10, .Lb_516351
    mov.n   a10, a2
    mov.n   a11, a6
    movi.n  a12, 2
    movi.n  a13, 0
    call8   ieee80211_new_state
    retw.n
.Lb_5162f5:
    l32i.n  a8, a7, 0
    l32i    a8, a8, 64
    callx8  a8
    l32i.n  a8, a7, 0
    l32i    a8, a8, 240
    callx8  a8
    l32i.n  a8, a7, 0
    movi    a9, 128
    l32i    a8, a8, 236
    or      a10, a10, a9
    callx8  a8
    L32R    a3, lit_5031e8
    movi.n  a10, 2
    call8   pm_set_all_beacon_policy
    mov.n   a10, a6
    movi.n  a12, 6
    movi    a11, 0x1d4
    l32i    a8, a3, 192
    add.n   a11, a2, a11
    callx8  a8
    l32i.n  a12, a4, 48
    bnei    a12, 2, .Lb_51633a
    l16ui   a13, a5, 32
    movi.n  a14, 32
    or      a13, a13, a14
    s16i    a13, a5, 32
.Lb_51633a:
    or      a11, a6, a6
    or      a10, a2, a2
    movi    a12, 4
    movi.n  a13, 0
    call8   ieee80211_new_state
    l32i    a8, a2, 0x1e0
    movi.n  a15, 1
    s32i.n  a15, a8, 60
    retw.n
.Lb_516351:
    mov.n   a10, a2
    mov.n   a11, a6
    movi.n  a12, 3
    movi.n  a13, 0
    call8   ieee80211_new_state
    retw.n
    .size wlan_join_bss, . - wlan_join_bss

# ---- wlan_ibss_create  (code 0x916360, data view 0x516360, 259 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o516360, "ax", @progbits
    .balign 4
    .global wlan_ibss_create
    .type wlan_ibss_create, @function
wlan_ibss_create:
    entry   a1, 32
    movi.n  a10, 2
    movi.n  a11, 2
    call8   pm_set_powermode
    mov.n   a10, a2
    addmi   a8, a2, 0x1000
    l32i    a9, a2, 0x1e0
    movi.n  a6, 0
    s32i    a6, a9, 72
    s32i.n  a3, a8, 4
    s32i    a6, a2, 0x18c
    call8   txrx_wmm_apply_default_params
    mov.n   a10, a2
    call8   txrx_uapsd_state_get
    L32R    a5, lit_50328c
    l32i.n  a8, a5, 0
    s32i.n  a6, a10, 0
    l32i    a8, a8, 0x134
    l32i    a10, a2, 0x18c
    callx8  a8
    l32i.n  a8, a5, 0
    l32i    a8, a8, 240
    callx8  a8
    l32i.n  a8, a5, 0
    movi    a9, 128
    l32i    a8, a8, 236
    or      a10, a10, a9
    callx8  a8
    movi.n  a10, 2
    call8   pm_set_all_beacon_policy
    mov.n   a10, a2
    call8   pm_adhoc_ps_enabled
    bnez.n  a10, .Lb_5163c6
    l8ui    a10, a3, 36
    movi.n  a11, 4
    or      a10, a10, a11
    movi.n  a11, 2
    or      a10, a10, a11
    s8i     a10, a3, 36
.Lb_5163c6:
    mov.n   a10, a2
    addi    a11, a3, 40
    movi.n  a12, 0
    call8   wlan_build_own_rateset
    mov.n   a10, a2
    movi    a6, 0x244
    add.n   a6, a2, a6
    mov.n   a11, a6
    call8   wlan_node_reset
    l32i.n  a8, a5, 0
    l32i    a8, a8, 0x138
    movi.n  a10, 0
    callx8  a8
    mov.n   a10, a6
    movi.n  a12, 6
    L32R    a7, lit_5031e8
    l32i    a9, a2, 0x1e0
    movi    a11, 0x1d4
    add.n   a11, a2, a11
    l16ui   a9, a9, 48
    l32i    a8, a7, 192
    s16i    a9, a3, 32
    callx8  a8
    movi    a13, 148
    l32i    a12, a4, 64
    add.n   a13, a3, a13
    bnei    a12, 1, .Lb_51641c
    mov.n   a10, a13
    addi    a11, a4, 68
    l32i    a8, a7, 192
    movi.n  a12, 6
    callx8  a8
    j       .Lb_516423
.Lb_51641c:
    mov.n   a10, a2
    mov.n   a11, a13
    call8   wlan_ibss_random_bssid
.Lb_516423:
    l32i.n  a9, a4, 48
    bnei    a9, 2, .Lb_516438
    movi    a11, 0x16a
    add.n   a11, a2, a11
    l16ui   a10, a11, 254
    movi.n  a12, 32
    or      a10, a10, a12
    s16i    a10, a11, 254
.Lb_516438:
    mov.n   a11, a6
    mov.n   a10, a2
    movi.n  a12, 4
    movi.n  a13, 0
    call8   ieee80211_new_state
    l32i.n  a8, a5, 0
    l32i    a8, a8, 64
    callx8  a8
    mov.n   a10, a2
    mov.n   a11, a3
    movi.n  a12, 0
    s32i    a12, a3, 92
    s32i    a12, a3, 88
    call8   wlan_beacon_timers_config
    movi.n  a10, 1
    movi.n  a11, 2
    call8   pm_set_powermode
    retw.n
    .size wlan_ibss_create, . - wlan_ibss_create

# ---- wlan_bss_set_current  (code 0x916464, data view 0x516464, 74 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o516464, "ax", @progbits
    .balign 4
    .global wlan_bss_set_current
    .type wlan_bss_set_current, @function
wlan_bss_set_current:
    entry   a1, 32
    addi    a11, a3, 40
    movi.n  a12, 0
    movi.n  a9, 4
    addmi   a10, a2, 0x1000
    s32i.n  a3, a10, 4
    l8ui    a8, a3, 36
    mov.n   a10, a2
    or      a8, a8, a9
    s8i     a8, a3, 36
    call8   wlan_build_own_rateset
    l32i    a11, a2, 0x1e0
    l16ui   a11, a11, 48
    s16i    a11, a3, 32
    call8   co_get_cur_channel
    l32i.n  a12, a4, 48
    s32i.n  a10, a3, 8
    bnei    a12, 2, .Lb_5164a4
    movi    a14, 0x16a
    add.n   a14, a2, a14
    l16ui   a13, a14, 254
    movi.n  a15, 32
    or      a13, a13, a15
    s16i    a13, a14, 254
.Lb_5164a4:
    movi.n  a15, 0
    s32i    a15, a3, 92
    s32i    a15, a3, 88
    retw.n
    .size wlan_bss_set_current, . - wlan_bss_set_current

# ---- wlan_bcn_resync_request  (code 0x9164b0, data view 0x5164b0, 28 bytes)  found by: call
#      module -; name confidence low; callers=10
    .section .text.o5164b0, "ax", @progbits
    .balign 4
    .global wlan_bcn_resync_request
    .type wlan_bcn_resync_request, @function
wlan_bcn_resync_request:
    entry   a1, 32
    l32i    a8, a2, 0x1e0
    l32i.n  a8, a8, 60
    bnez.n  a8, .Lb_5164c8
    movi.n  a10, 2
    movi.n  a11, 2
    call8   pm_set_powermode
    l32i    a10, a2, 0x1e0
    movi.n  a9, 1
    s32i.n  a9, a10, 60
.Lb_5164c8:
    movi.n  a2, 0
    retw.n
    .size wlan_bcn_resync_request, . - wlan_bcn_resync_request

# ---- wlan_home_channel_resync  (code 0x9164cc, data view 0x5164cc, 97 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5164cc, "ax", @progbits
    .balign 4
    .global wlan_home_channel_resync
    .type wlan_home_channel_resync, @function
wlan_home_channel_resync:
    entry   a1, 32
    bnez.n  a3, .Lb_5164e2
    L32R    a10, lit_50331c
    L32R    a9, lit_50337c
    L32R    a8, lit_503380
    memw
    l32i.n  a8, a8, 4
    memw
.Lb_5164e2:
    l32i    a9, a2, 0x190
    beqi    a9, 1, .Lb_5164eb
    bnei    a9, 3, .Lb_5164f9
.Lb_5164eb:
    mov.n   a10, a2
    l16ui   a11, a3, 26
    movi    a12, 0x400
    and     a11, a11, a12
    call8   wlan_set_short_slot
.Lb_5164f9:
    l32i    a9, a2, 0x18c
    bnei    a9, 1, .Lb_516520
    bnei    a4, 1, .Lb_516520
    movi.n  a10, 2
    movi.n  a11, 2
    call8   pm_set_powermode
    mov.n   a11, a3
    mov.n   a10, a2
    movi.n  a12, 0
    call8   wlan_beacon_timers_config
    mov.n   a10, a2
    call8   wlan_bcn_resync_request
    movi.n  a10, 1
    movi.n  a11, 2
    call8   pm_set_powermode
    retw.n
.Lb_516520:
    bnez.n  a9, .Lb_51652b
    mov.n   a10, a2
    mov.n   a11, a3
    movi.n  a12, 0
    call8   wlan_beacon_timers_config
.Lb_51652b:
    retw.n
    .size wlan_home_channel_resync, . - wlan_home_channel_resync

# ---- wlan_bcn_resync_clear  (code 0x916530, data view 0x516530, 23 bytes)  found by: call
#      module -; name confidence low; callers=5
    .section .text.o516530, "ax", @progbits
    .balign 4
    .global wlan_bcn_resync_clear
    .type wlan_bcn_resync_clear, @function
wlan_bcn_resync_clear:
    entry   a1, 32
    l32i    a12, a2, 0x1e0
    l32i.n  a8, a12, 60
    beqz.n  a8, .Lb_516545
    movi.n  a10, 1
    movi.n  a11, 2
    movi.n  a9, 0
    s32i.n  a9, a12, 60
    call8   pm_set_powermode
.Lb_516545:
    retw.n
    .size wlan_bcn_resync_clear, . - wlan_bcn_resync_clear

# ---- wlan_disconnect  (code 0x916548, data view 0x516548, 120 bytes)  found by: call
#      module -; name confidence low; callers=9
    .section .text.o516548, "ax", @progbits
    .balign 4
    .global wlan_disconnect
    .type wlan_disconnect, @function
wlan_disconnect:
    entry   a1, 32
    l32i    a8, a2, 0x24c
    beqz    a8, .Lb_5165be
    or      a10, a2, a2
    movi    a5, 0x244
    add     a7, a2, a5
    or      a11, a7, a7
    call8   wlan_leave_cleanup
    mov.n   a10, a2
    call8   wlan_bcn_resync_clear
    l32i    a9, a2, 0x18c
    movi.n  a6, 1
    bnez.n  a9, .Lb_516594
.Lb_51656c:
    mov.n   a10, a2
    movi    a11, 220
    mul16u  a11, a6, a11
    mov.n   a12, a6
    add.n   a11, a2, a11
    add.n   a11, a11, a5
    call8   wlan_ibss_peer_free
    addi.n  a6, a6, 1
    extui   a6, a6, 0, 8
    bnei    a6, 16, .Lb_51656c
    mov.n   a10, a2
    addmi   a9, a2, 0x1300
    movi.n  a8, 0
    s32i.n  a8, a9, 36
    call8   txrx_ibss_beacon_teardown
    j       .Lb_5165a8
.Lb_516594:
    L32R    a8, lit_50328c
    movi.n  a10, 0
    l32i.n  a8, a8, 0
    movi.n  a11, 0
    l32i    a8, a8, 84
    movi.n  a12, 0
    callx8  a8
    call8   whal_beacon_timers_disable
.Lb_5165a8:
    movi.n  a10, 2
    movi.n  a11, 2
    call8   pm_set_powermode
    mov.n   a10, a2
    mov.n   a11, a7
    mov.n   a12, a3
    mov.n   a14, a4
    movi.n  a13, 0
    movi.n  a15, 0
    call8   ieee80211_sta_leave
.Lb_5165be:
    retw.n
    .size wlan_disconnect, . - wlan_disconnect

# ---- wlan_profile_clear_wep  (code 0x9165c0, data view 0x5165c0, 12 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o5165c0, "ax", @progbits
    .balign 4
    .global wlan_profile_clear_wep
    .type wlan_profile_clear_wep, @function
wlan_profile_clear_wep:
    entry   a1, 32
    mov.n   a10, a2
    call8   wlan_wep_static_key_clear
    movi.n  a2, 0
    retw.n
    .size wlan_profile_clear_wep, . - wlan_profile_clear_wep

# ---- wlan_lost_link_unused  (code 0x9165cc, data view 0x5165cc, 32 bytes)
#      module -; name confidence low; callers=1
    .section .text.o5165cc, "ax", @progbits
    .balign 4
    .global wlan_lost_link_unused
    .type wlan_lost_link_unused, @function
wlan_lost_link_unused:
    entry   a1, 32
    movi.n  a10, 2
    movi.n  a11, 2
    call8   pm_set_powermode
    mov.n   a10, a2
    movi.n  a12, 2
    movi.n  a13, 0
    movi.n  a14, 1
    movi.n  a15, 0
    movi    a11, 0x244
    add.n   a11, a2, a11
    call8   ieee80211_sta_leave
    movi.n  a2, 0
    retw.n
    .size wlan_lost_link_unused, . - wlan_lost_link_unused

# ---- wlan_assert_unused  (code 0x9165ec, data view 0x5165ec, 23 bytes)
#      module -; name confidence low; callers=1
    .section .text.o5165ec, "ax", @progbits
    .balign 4
    .global wlan_assert_unused
    .type wlan_assert_unused, @function
wlan_assert_unused:
    entry   a1, 32
    L32R    a8, lit_503388
    L32R    a2, lit_50338c
    L32R    a9, lit_503384
    memw
    l32i    a9, a9, 100
    memw
    retw.n
    .size wlan_assert_unused, . - wlan_assert_unused

# ---- wlan_mgmt_timeout_cb  (code 0x916604, data view 0x516604, 72 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o516604, "ax", @progbits
    .balign 4
    .global wlan_mgmt_timeout_cb
    .type wlan_mgmt_timeout_cb, @function
wlan_mgmt_timeout_cb:
    entry   a1, 32
    l32i    a8, a3, 0x18c
    movi.n  a11, 0
    bnei    a8, 1, .Lb_516617
    movi    a11, 0x244
    add.n   a11, a3, a11
    j       .Lb_516617
.Lb_516617:
    l32i.n  a9, a11, 8
    bnei    a9, 2, .Lb_51662b
    mov.n   a10, a3
    movi.n  a12, 5
    movi.n  a13, 0
    movi.n  a14, 1
    movi.n  a15, 0
    call8   ieee80211_sta_leave
    retw.n
.Lb_51662b:
    bnei    a9, 3, .Lb_51663d
    mov.n   a10, a3
    movi.n  a12, 6
    movi.n  a13, 0
    movi.n  a14, 1
    movi.n  a15, 0
    call8   ieee80211_sta_leave
    retw.n
.Lb_51663d:
    mov.n   a10, a3
    movi.n  a12, 2
    movi.n  a13, 0
    movi.n  a14, 1
    movi.n  a15, 0
    call8   ieee80211_sta_leave
    retw.n
    .size wlan_mgmt_timeout_cb, . - wlan_mgmt_timeout_cb

# ---- ieee80211_sta_leave  (code 0x91664c, data view 0x51664c, 236 bytes)  found by: call
#      module -; name confidence low; callers=6
    .section .text.o51664c, "ax", @progbits
    .balign 4
    .global ieee80211_sta_leave
    .type ieee80211_sta_leave, @function
ieee80211_sta_leave:
    entry   a1, 64
    extui   a7, a7, 0, 16
    or      a9, a5, a5
    or      a10, a6, a6
    movi    a5, 0
    s32i.n  a10, a1, 16
    s32i.n  a9, a1, 12
    s32i.n  a7, a1, 0
    L32R    a6, lit_503338
    movi.n  a7, 0
    s32i.n  a7, a1, 8
    add.n   a6, a2, a6
    s32i.n  a6, a1, 4
    l32i.n  a7, a3, 8
    l32i    a6, a6, 0x1fc
    beqz    a7, .Lb_516736
    l32i.n  a7, a1, 16
    L32R    a8, lit_5031e8
    movi    a10, 164
    l32i    a8, a8, 0x138
    add.n   a10, a3, a10
    callx8  a8
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a12, a4
    call8   ieee80211_sta_goodbye
    mov.n   a10, a2
    call8   wlan_bcn_resync_clear
    l32i    a9, a2, 0x18c
    bnez.n  a9, .Lb_51669c
    movi.n  a10, 1
    call8   pm_set_all_beacon_policy
.Lb_51669c:
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 240
    callx8  a8
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    movi.n  a9, 7
    l32i    a8, a8, 236
    or      a10, a10, a9
    callx8  a8
    bnez.n  a6, .Lb_5166ca
    L32R    a11, lit_503390
    L32R    a10, lit_503394
    L32R    a9, lit_503398
    memw
    l32i.n  a9, a9, 36
    memw
.Lb_5166ca:
    movi.n  a10, 0
    l32i    a11, a2, 0x18c
    movi.n  a12, 0
    movi.n  a13, 0
    movi.n  a14, 0
    call8   pm_conn_notify
    bnei    a4, 3, .Lb_5166e7
    mov.n   a10, a2
    mov.n   a11, a6
    movi    a12, 0x1f0
    add.n   a12, a2, a12
    call8   wlan_profile_clear_wep
.Lb_5166e7:
    beqz.n  a7, .Lb_5166f0
    mov.n   a10, a2
    mov.n   a11, a3
    call8   wlan_keys_delete_all
.Lb_5166f0:
    l32i.n  a7, a1, 12
    movi.n  a10, 0
    call8   dc_clear_probed_ssid
    mov.n   a10, a3
    L32R    a8, lit_5031e8
    movi.n  a11, 0
    l32i    a8, a8, 188
    movi    a12, 220
    callx8  a8
    movi.n  a11, 2
    movi.n  a9, 0
    l32i.n  a10, a1, 4
    s32i.n  a9, a3, 8
    s32i    a9, a10, 0x1fc
    movi.n  a10, 1
    call8   pm_set_powermode
    beqz.n  a7, .Lb_516722
    l32i.n  a11, a7, 16
    l8ui    a5, a11, 44
    l32i.n  a11, a11, 40
    s32i.n  a11, a1, 8
.Lb_516722:
    mov.n   a10, a2
    movi.n  a11, 0
    call8   txrx_fifth_queue_setup
    mov.n   a10, a6
    mov.n   a11, a4
    mov.n   a12, a5
    l32i.n  a13, a1, 8
    l32i.n  a14, a1, 0
    call8   cm_disconnect_event
.Lb_516736:
    retw.n
    .size ieee80211_sta_leave, . - ieee80211_sta_leave

# ---- wlan_leave_cleanup  (code 0x916738, data view 0x516738, 27 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o516738, "ax", @progbits
    .balign 4
    .global wlan_leave_cleanup
    .type wlan_leave_cleanup, @function
wlan_leave_cleanup:
    entry   a1, 32
    mov.n   a11, a3
    mov.n   a10, a2
    call8   wlan_release_conn_awake
    mov.n   a10, a2
    movi    a12, 0x1f0
    addmi   a11, a2, 0x1000
    l32i.n  a11, a11, 4
    add.n   a12, a2, a12
    call8   wlan_crypto_leave_cleanup
    retw.n
    .size wlan_leave_cleanup, . - wlan_leave_cleanup

# ---- wlan_release_conn_awake  (code 0x916754, data view 0x516754, 17 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o516754, "ax", @progbits
    .balign 4
    .global wlan_release_conn_awake
    .type wlan_release_conn_awake, @function
wlan_release_conn_awake:
    entry   a1, 32
    l32i.n  a8, a3, 8
    beqi    a8, 4, .Lb_516763
    movi.n  a10, 1
    movi.n  a11, 2
    call8   pm_set_powermode
.Lb_516763:
    retw.n
    .size wlan_release_conn_awake, . - wlan_release_conn_awake

# ---- wlan_set_dtim_policy  (code 0x916768, data view 0x516768, 68 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o516768, "ax", @progbits
    .balign 4
    .global wlan_set_dtim_policy
    .type wlan_set_dtim_policy, @function
wlan_set_dtim_policy:
    entry   a1, 32
    l32i    a4, a2, 0x1e0
    movi    a8, 0x370
    add.n   a4, a4, a8
    l16ui   a8, a4, 254
    beq     a8, a3, .Lb_5167aa
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 72
    mov.n   a10, a3
    callx8  a8
    L32R    a13, lit_5032fc
    add.n   a13, a2, a13
    l32i    a9, a13, 0x2dc
    s16i    a3, a4, 254
    beqz.n  a9, .Lb_5167aa
    l32i    a14, a2, 0x18c
    bnei    a14, 1, .Lb_5167aa
    l32i    a11, a13, 0x120
    mov.n   a10, a2
    movi.n  a12, 0
    call8   wlan_beacon_timers_config
    mov.n   a10, a2
    call8   wlan_bcn_resync_request
    retw.n
.Lb_5167aa:
    retw.n
    .size wlan_set_dtim_policy, . - wlan_set_dtim_policy

# ---- wlan_beacon_timers_config  (code 0x9167ac, data view 0x5167ac, 742 bytes)  found by: call
#      module -; name confidence low; callers=9
    .section .text.o5167ac, "ax", @progbits
    .balign 4
    .global wlan_beacon_timers_config
    .type wlan_beacon_timers_config, @function
wlan_beacon_timers_config:
    entry   a1, 112
    L32R    a10, lit_50328c
    l32i    a8, a2, 0x1e0
    l16ui   a7, a3, 32
    s32i    a8, a1, 68
    bnez.n  a7, .Lb_5167cc
    L32R    a12, lit_50339c
    L32R    a9, lit_5033a0
    memw
    l32i    a9, a9, 100
    memw
.Lb_5167cc:
    bnez.n  a4, .Lb_5167e1
    l32i.n  a8, a10, 0
    l32i.n  a8, a8, 44
    callx8  a8
    l16ui   a7, a3, 32
    ssai    10
    src     a5, a11, a10
    j       .Lb_51680b
.Lb_5167e1:
    ssai    10
    l8ui    a8, a3, 90
    l8ui    a11, a3, 89
    l8ui    a12, a3, 91
    slli    a11, a11, 8
    slli    a12, a12, 24
    slli    a8, a8, 16
    or      a8, a8, a12
    or      a8, a8, a11
    l8ui    a11, a3, 93
    l8ui    a5, a3, 92
    slli    a11, a11, 8
    or      a5, a5, a11
    src     a5, a5, a8
.Lb_51680b:
    slli    a6, a7, 10
    mov.n   a10, a5
    mov.n   a11, a7
    call8   lib_udivsi3
    l32i    a14, a2, 0x18c
    addi.n  a5, a10, 2
    bnei    a14, 1, .Lb_516863
    addi.n  a5, a10, 1
    l16ui   a9, a3, 38
    mull    a5, a6, a5
    beqz    a9, .Lb_51691a
    movi.n  a12, 0
    extui   a9, a9, 0, 8
    beqz.n  a4, .Lb_51683c
    l32i.n  a10, a4, 48
    beqz.n  a10, .Lb_51683c
    l8ui    a8, a10, 3
    l8ui    a12, a10, 2
    movnez  a9, a8, a8
.Lb_51683c:
    L32R    a4, lit_5031e8
    l32i    a13, a2, 0x1e0
    addi.n  a10, a12, -1
    slli    a12, a10, 16
    srai    a12, a12, 16
    bbci    a10, 15, .Lb_516855
    addi.n  a12, a9, -1
    slli    a12, a12, 16
    srai    a12, a12, 16
.Lb_516855:
    s32i    a9, a1, 72
    l16ui   a11, a13, 42
    s32i.n  a12, a1, 56
    bnez    a11, .Lb_516930
    j       .Lb_51691c
.Lb_516863:
    mull    a5, a6, a5
    beqz.n  a4, .Lb_516872
    l16ui   a11, a4, 68
    beqz.n  a11, .Lb_516872
    mov.n   a10, a2
    call8   pm_adhoc_set_atim_window
.Lb_516872:
    mov.n   a10, a2
    mov.n   a11, a3
    movi.n  a12, 0
    call8   mgmt_build_beacon_body
    beqz    a10, .Lb_51691a
    l32i.n  a14, a10, 16
    s32i.n  a10, a1, 40
    l32i    a13, a14, 76
    addi    a8, a14, 80
    addi    a13, a13, -24
    bgeu    a13, a8, .Lb_51689d
    L32R    a8, lit_5033a4
    L32R    a15, lit_5033a8
    memw
    l32i    a15, a15, 68
    memw
.Lb_51689d:
    L32R    a7, lit_5031e8
    movi    a9, 128
    movi.n  a10, 0
    s8i     a13, a14, 76
    l16ui   a11, a14, 74
    srli    a12, a13, 8
    s8i     a12, a14, 77
    srli    a15, a12, 8
    s8i     a15, a14, 78
    addi    a11, a11, 24
    srli    a4, a15, 8
    s8i     a4, a14, 79
    s8i     a11, a14, 74
    srli    a12, a11, 8
    L32R    a11, lit_5033ac
    s8i     a12, a14, 75
    l32i    a4, a14, 76
    movi.n  a12, 6
    s16i    a10, a4, 2
    s8i     a10, a4, 1
    s8i     a9, a4, 0
    l32i    a8, a7, 192
    addi.n  a10, a4, 4
    callx8  a8
    addi.n  a10, a4, 10
    movi.n  a12, 6
    movi    a11, 0x1d4
    l32i    a8, a7, 192
    add.n   a11, a2, a11
    callx8  a8
    addi    a10, a4, 16
    movi.n  a12, 6
    movi    a11, 148
    l32i    a8, a7, 192
    add.n   a11, a3, a11
    callx8  a8
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a13, a5
    movi.n  a12, 0
    mov.n   a14, a6
    s16i    a12, a4, 22
    l32i.n  a12, a1, 40
    call8   txrx_ibss_beacon_setup
.Lb_516913:
    mov.n   a10, a2
    call8   wlan_bcn_resync_clear
    retw.n
.Lb_51691a:
    retw.n
.Lb_51691c:
    l16ui   a10, a13, 40
    mov.n   a11, a7
    addi.n  a10, a10, -1
    call8   lib_divsi3
    l32i.n  a12, a1, 56
    l32i    a9, a1, 72
    addi.n  a11, a10, 1
    extui   a11, a11, 0, 16
.Lb_516930:
    l32i    a13, a1, 68
    mull    a14, a9, a6
    addmi   a13, a13, 0x400
    l16ui   a13, a13, 110
    s32i    a14, a1, 64
    addi    a13, a13, -3
    bnez    a13, .Lb_516a39
    mov.n   a7, a14
    s32i.n  a9, a1, 60
    s32i.n  a12, a1, 56
.Lb_51694b:
    mov.n   a10, a1
    movi.n  a11, 0
    l32i.n  a9, a1, 56
    movi.n  a12, 40
    mull    a9, a9, a6
    l32i    a8, a4, 188
    add.n   a9, a5, a9
    s32i.n  a9, a1, 48
    callx8  a8
    s32i.n  a7, a1, 52
    movi.n  a10, 10
    l32i.n  a13, a1, 48
    l32i    a14, a1, 64
    addmi   a12, a2, 0x1300
    l16ui   a12, a12, 72
    s32i.n  a6, a1, 8
    s32i.n  a5, a1, 0
    s32i.n  a14, a1, 12
    s32i.n  a13, a1, 4
    mov.n   a11, a12
    moveqz  a11, a10, a12
    s32i.n  a11, a1, 24
    l32i    a12, a2, 0x1e0
    s32i    a12, a1, 76
    s32i.n  a10, a1, 28
    l16ui   a9, a12, 52
    s32i.n  a7, a1, 20
    beqz.n  a9, .Lb_516998
    s16i    a9, a1, 16
    l16ui   a7, a3, 32
    mov.n   a3, a9
    j       .Lb_5169b3
.Lb_516998:
    l32i    a10, a1, 76
    l16ui   a7, a3, 32
    l16ui   a10, a10, 50
    mov.n   a11, a7
    addi.n  a10, a10, -1
    call8   lib_divsi3
    l32i    a12, a1, 76
    addi.n  a3, a10, 1
    extui   a3, a3, 0, 16
    s16i    a3, a1, 16
.Lb_5169b3:
    mull    a5, a7, a3
    s32i.n  a5, a1, 36
    l32i    a8, a12, 64
    beqz    a8, .Lb_516a62
    l16ui   a10, a1, 16
    movi.n  a11, 0
    s32i    a11, a12, 64
    addx4   a10, a10, a10
    slli    a10, a10, 3
    movi    a11, 100
    call8   lib_divsi3
    l32i.n  a11, a1, 36
    mov.n   a3, a10
    extui   a3, a3, 0, 16
    s16i    a3, a1, 16
    addx4   a10, a11, a11
    slli    a10, a10, 3
    movi    a11, 100
    call8   lib_udivsi3
    mov.n   a12, a10
.Lb_5169ea:
    s32i.n  a12, a1, 36
.Lb_5169ec:
    movi.n  a5, 3
    addi.n  a10, a3, -1
    l32i.n  a11, a1, 60
    maxu    a12, a7, a12
    s32i.n  a12, a1, 36
    call8   lib_divsi3
    l32i    a8, a4, 116
    maxu    a9, a3, a5
    addi.n  a10, a10, 1
    extui   a10, a10, 0, 16
    s16i    a9, a1, 16
    maxu    a10, a10, a5
    s16i    a10, a1, 18
    movi.n  a10, 9
    callx8  a8
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 68
    mov.n   a10, a1
    callx8  a8
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 132
    L32R    a10, lit_50333c
    callx8  a8
    l32i    a8, a4, 120
    movi.n  a10, 9
    callx8  a8
    j       .Lb_516913
.Lb_516a39:
    s32i.n  a11, a1, 44
    s32i.n  a11, a1, 60
    addi.n  a10, a12, 1
    bge     a11, a10, .Lb_516a5d
    l32i.n  a11, a1, 44
    call8   lib_modsi3
    l32i.n  a11, a1, 44
    extui   a9, a10, 0, 16
    bnez.n  a9, .Lb_516a50
    mov.n   a9, a11
.Lb_516a50:
    addi.n  a9, a9, -1
.Lb_516a52:
    mull    a7, a11, a6
    extui   a10, a9, 0, 16
    s32i.n  a10, a1, 56
    j       .Lb_51694b
.Lb_516a5d:
    mov.n   a9, a12
    j       .Lb_516a52
.Lb_516a62:
    movi    a11, 100
    movi.n  a10, 60
    mul16u  a10, a3, a10
    call8   lib_divsi3
    movi    a11, 100
    extui   a3, a10, 0, 16
    s16i    a3, a1, 16
    movi.n  a10, 60
    mull    a10, a5, a10
    call8   lib_udivsi3
    mov.n   a12, a10
    l32i.n  a13, a1, 52
    s32i.n  a10, a1, 36
    srli    a13, a13, 10
    bgeu    a13, a10, .Lb_516a8d
    j       .Lb_5169ec
.Lb_516a8d:
    add.n   a12, a7, a13
    j       .Lb_5169ea
    .size wlan_beacon_timers_config, . - wlan_beacon_timers_config

# ---- ieee80211_new_state  (code 0x916a94, data view 0x516a94, 400 bytes)  found by: call
#      module -; name confidence low; callers=7
    .section .text.o516a94, "ax", @progbits
    .balign 4
    .global ieee80211_new_state
    .type ieee80211_new_state, @function
ieee80211_new_state:
    entry   a1, 48
    L32R    a9, lit_5031e8
    L32R    a6, lit_503304
    movi    a7, 148
    add.n   a6, a2, a6
    l32i    a12, a6, 92
    bnez.n  a4, .Lb_516ac0
    l32i    a11, a9, 0x138
    l32i    a14, a2, 0x1e0
    movi.n  a10, 0
    l32i    a8, a2, 0x18c
    s32i    a10, a6, 0x218
    bnez    a8, .Lb_516c19
    mov.n   a10, a14
    callx8  a11
    j       .Lb_516af2
.Lb_516ac0:
    L32R    a13, lit_50328c
    bnei    a4, 4, .Lb_516adc
    l32i    a11, a2, 0x18c
    bnei    a11, 1, .Lb_516adc
    l32i.n  a8, a13, 0
    add.n   a10, a12, a7
    l32i    a8, a8, 0x13c
    l16ui   a11, a3, 160
    callx8  a8
    j       .Lb_516ae8
.Lb_516adc:
    l32i.n  a8, a13, 0
    add.n   a10, a12, a7
    l32i    a8, a8, 0x13c
    movi.n  a11, 0
    callx8  a8
.Lb_516ae8:
    bnei    a4, 4, .Lb_516af2
    mov.n   a10, a2
    mov.n   a11, a3
    call8   rc_node_init_lowest_mgmt_rate
.Lb_516af2:
    or      a10, a2, a2
    or      a11, a3, a3
    or      a12, a4, a4
    mov.n   a13, a5
    call8   ieee80211_new_state_dispatch
    mov.n   a5, a10
    beqz.n  a10, .Lb_516b16
    mov.n   a10, a2
    mov.n   a11, a3
    movi.n  a12, 1
    movi.n  a13, 0
    movi.n  a14, 1
    movi.n  a15, 0
    call8   ieee80211_sta_leave
    j       .Lb_516b8f
.Lb_516b16:
    addi    a9, a4, -4
    bnez    a9, .Lb_516b8f
    movi.n  a9, 2
    movi.n  a13, 1
    L32R    a14, lit_50335c
    l32i    a4, a2, 0x1e0
    l16ui   a11, a3, 36
    l32i    a4, a4, 72
    extui   a12, a11, 1, 1
    add.n   a14, a2, a14
    s32i.n  a14, a1, 8
    s32i.n  a12, a1, 0
    extui   a11, a11, 11, 1
    s32i.n  a13, a14, 56
    l32i    a10, a2, 0x220
    s32i.n  a11, a1, 4
    addi.n  a10, a10, -1
    bnez    a10, .Lb_516b93
    s8i     a9, a3, 140
    j       .Lb_516bb0
.Lb_516b4a:
    l32i.n  a14, a4, 16
    l32i.n  a13, a14, 40
    l16ui   a14, a14, 44
    addi    a13, a13, 24
    addi    a14, a14, -24
    extui   a14, a14, 0, 8
.Lb_516b5a:
    l32i    a10, a6, 92
    l16ui   a11, a15, 0x1c2
    l16ui   a12, a10, 32
    mul16u  a11, a11, a12
    extui   a11, a11, 0, 16
    call8   cm_connect_event
    l32i    a12, a2, 0x18c
    beqz.n  a12, .Lb_516b81
    l32i    a13, a2, 0x220
    bnei    a13, 1, .Lb_516b81
    l32i    a11, a6, 92
    mov.n   a10, a2
    add.n   a11, a11, a7
    call8   ccx_on_connected
.Lb_516b81:
    mov.n   a10, a2
    call8   wlan_wep_static_key_is_set
    beqz.n  a10, .Lb_516b8f
    mov.n   a10, a2
    mov.n   a11, a3
    call8   wlan_wep_static_key_apply
.Lb_516b8f:
    mov.n   a2, a5
    retw.n
.Lb_516b93:
    mov.n   a10, a2
    movi.n  a13, 1
    s8i     a13, a3, 140
    call8   wlan_wep_static_key_is_set
    bnez.n  a10, .Lb_516bb0
    l32i    a14, a6, 0x39c
    bnez.n  a14, .Lb_516bb0
    movi.n  a10, 2
    movi.n  a11, 2
    movi.n  a15, 1
    s32i    a15, a6, 0x39c
    call8   pm_set_powermode
.Lb_516bb0:
    l32i    a11, a6, 92
    mov.n   a10, a2
    add.n   a11, a11, a7
    call8   wlan_crypto_set_bssid
    l32i    a11, a2, 0x18c
    l32i    a14, a2, 0x1e0
    bnez.n  a11, .Lb_516bf7
    mov.n   a10, a14
    L32R    a8, lit_5031e8
    L32R    a11, lit_5033b0
    l32i    a8, a8, 0x134
    movi.n  a12, 1
    callx8  a8
.Lb_516bd2:
    l32i    a11, a2, 0x18c
.Lb_516bd5:
    l32i.n  a12, a1, 0
    l32i.n  a13, a1, 4
    l32i    a14, a6, 92
    movi.n  a10, 1
    l16ui   a14, a14, 32
    call8   pm_conn_notify
    mov.n   a10, a2
    movi.n  a11, 1
    call8   txrx_fifth_queue_setup
    l32i.n  a15, a1, 8
    bnez    a4, .Lb_516b4a
    movi.n  a14, 0
    movi.n  a13, 0
    j       .Lb_516b5a
.Lb_516bf7:
    addmi   a15, a14, 0x400
    l8ui    a15, a15, 108
    beqz    a15, .Lb_516bd5
    movi.n  a12, 1
    movi    a11, 0x3e8
    movi    a10, 0x458
    L32R    a8, lit_5031e8
    add.n   a10, a14, a10
    l32i    a8, a8, 0x134
    mull    a11, a15, a11
    callx8  a8
    j       .Lb_516bd2
.Lb_516c19:
    movi    a10, 0x458
    add.n   a10, a14, a10
    callx8  a11
    j       .Lb_516af2
    .size ieee80211_new_state, . - ieee80211_new_state

# ---- ieee80211_new_state_dispatch  (code 0x916c24, data view 0x516c24, 74 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o516c24, "ax", @progbits
    .balign 4
    .global ieee80211_new_state_dispatch
    .type ieee80211_new_state_dispatch, @function
ieee80211_new_state_dispatch:
    entry   a1, 32
    l32i.n  a12, a3, 8
    s32i.n  a4, a3, 8
    beqz.n  a4, .Lb_516c3a
    beqi    a4, 2, .Lb_516c54
    beqi    a4, 3, .Lb_516c61
    beqi    a4, 4, .Lb_516c47
    movi.n  a2, 0
    retw.n
.Lb_516c3a:
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a13, a5
    call8   ieee80211_newstate_init
    mov.n   a2, a10
    retw.n
.Lb_516c47:
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a13, a5
    call8   ieee80211_newstate_run
    mov.n   a2, a10
    retw.n
.Lb_516c54:
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a13, a5
    call8   ieee80211_newstate_auth
    mov.n   a2, a10
    retw.n
.Lb_516c61:
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a13, a5
    call8   ieee80211_newstate_assoc
    mov.n   a2, a10
    retw.n
    .size ieee80211_new_state_dispatch, . - ieee80211_new_state_dispatch

# ---- ieee80211_newstate_init  (code 0x916c70, data view 0x516c70, 140 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o516c70, "ax", @progbits
    .balign 4
    .global ieee80211_newstate_init
    .type ieee80211_newstate_init, @function
ieee80211_newstate_init:
    entry   a1, 48
    mov.n   a10, a1
    L32R    a6, lit_5031e8
    movi.n  a11, 0
    l32i    a8, a6, 188
    movi.n  a12, 8
    callx8  a8
    beqz.n  a4, .Lb_516c8f
    movi.n  a7, 3
    beqi    a4, 4, .Lb_516c97
    beqi    a4, 3, .Lb_516ccb
    beqi    a4, 2, .Lb_516c93
.Lb_516c8f:
    movi.n  a2, 0
    retw.n
.Lb_516c93:
    movi.n  a2, 0
    retw.n
.Lb_516c97:
    l32i    a9, a2, 0x18c
    movi.n  a14, 8
    bnei    a9, 1, .Lb_516c93
    bnei    a5, 2, .Lb_516cd5
    s32i.n  a14, a1, 0
    mov.n   a10, a2
    mov.n   a11, a3
    movi    a12, 160
    mov.n   a13, a1
    call8   ieee80211_send_mgmt
    l32i    a8, a6, 76
    movi    a10, 0x3e8
    callx8  a8
    s32i.n  a7, a1, 0
    mov.n   a10, a2
    mov.n   a11, a3
    movi    a12, 192
    mov.n   a13, a1
    call8   ieee80211_send_mgmt
    mov.n   a2, a10
    retw.n
.Lb_516ccb:
    l32i    a9, a2, 0x18c
    beqi    a9, 1, .Lb_516cea
    movi.n  a2, 0
    retw.n
.Lb_516cd5:
    bnez    a5, .Lb_516c93
    s32i.n  a14, a1, 0
    mov.n   a10, a2
    mov.n   a11, a3
    movi    a12, 160
    mov.n   a13, a1
    call8   ieee80211_send_mgmt
    mov.n   a2, a10
    retw.n
.Lb_516cea:
    s32i.n  a7, a1, 0
    mov.n   a10, a2
    mov.n   a11, a3
    movi    a12, 192
    mov.n   a13, a1
    call8   ieee80211_send_mgmt
    mov.n   a2, a10
    retw.n
    .size ieee80211_newstate_init, . - ieee80211_newstate_init

# ---- ieee80211_newstate_auth  (code 0x916cfc, data view 0x516cfc, 60 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o516cfc, "ax", @progbits
    .balign 4
    .global ieee80211_newstate_auth
    .type ieee80211_newstate_auth, @function
ieee80211_newstate_auth:
    entry   a1, 48
    mov.n   a10, a1
    L32R    a8, lit_5031e8
    movi.n  a11, 0
    l32i    a8, a8, 188
    movi.n  a12, 8
    callx8  a8
    beqz.n  a4, .Lb_516d24
    mov.n   a10, a2
    mov.n   a11, a3
    movi    a12, 176
    mov.n   a13, a1
    movi.n  a9, 2
    s32i.n  a9, a1, 0
    call8   ieee80211_send_mgmt
    mov.n   a2, a10
    retw.n
.Lb_516d24:
    mov.n   a11, a3
    movi    a12, 176
    movi.n  a10, 1
    mov.n   a13, a1
    s32i.n  a10, a1, 0
    mov.n   a10, a2
    call8   ieee80211_send_mgmt
    mov.n   a2, a10
    retw.n
    .size ieee80211_newstate_auth, . - ieee80211_newstate_auth

# ---- ieee80211_newstate_assoc  (code 0x916d38, data view 0x516d38, 95 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o516d38, "ax", @progbits
    .balign 4
    .global ieee80211_newstate_assoc
    .type ieee80211_newstate_assoc, @function
ieee80211_newstate_assoc:
    entry   a1, 48
    mov.n   a10, a1
    movi.n  a11, 0
    movi.n  a12, 8
    movi.n  a9, 1
    movi.n  a5, 0
    l32i    a15, a2, 0x1e0
    L32R    a8, lit_5031e8
    l32i    a13, a15, 68
    l16ui   a14, a15, 46
    l32i    a8, a8, 188
    l16ui   a6, a15, 44
    s16i    a6, a15, 40
    s16i    a14, a15, 42
    addi.n  a13, a13, -1
    moveqz  a5, a9, a13
    callx8  a8
    beqi    a4, 2, .Lb_516d71
    beqz.n  a4, .Lb_516d85
    beqi    a4, 4, .Lb_516d88
.Lb_516d6d:
    movi.n  a2, 0
    retw.n
.Lb_516d71:
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a13, a1
    movi.n  a9, 32
    movi.n  a12, 0
    movnez  a12, a9, a5
    call8   ieee80211_send_mgmt
    mov.n   a2, a10
    retw.n
.Lb_516d85:
    beqz    a5, .Lb_516d6d
.Lb_516d88:
    mov.n   a10, a2
    mov.n   a11, a3
    movi.n  a12, 32
    mov.n   a13, a1
    call8   ieee80211_send_mgmt
    mov.n   a2, a10
    retw.n
    .size ieee80211_newstate_assoc, . - ieee80211_newstate_assoc

# ---- ieee80211_newstate_run  (code 0x916d98, data view 0x516d98, 23 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o516d98, "ax", @progbits
    .balign 4
    .global ieee80211_newstate_run
    .type ieee80211_newstate_run, @function
ieee80211_newstate_run:
    entry   a1, 32
    bnei    a4, 3, .Lb_516dab
    l32i    a3, a2, 0x18c
    bnei    a3, 1, .Lb_516dab
    l32i    a8, a2, 0x1e0
    movi.n  a4, 1
    s32i.n  a4, a8, 60
.Lb_516dab:
    movi.n  a2, 0
    retw.n
    .size ieee80211_newstate_run, . - ieee80211_newstate_run

# ---- ieee80211_sta_goodbye  (code 0x916db0, data view 0x516db0, 150 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o516db0, "ax", @progbits
    .balign 4
    .global ieee80211_sta_goodbye
    .type ieee80211_sta_goodbye, @function
ieee80211_sta_goodbye:
    entry   a1, 48
    movi.n  a10, 1
    mov.n   a11, a1
    call8   cm_get_param
    bnei    a4, 3, .Lb_516dc5
    l16ui   a9, a3, 36
    movi.n  a4, 2
    j       .Lb_516de5
.Lb_516dc5:
    movi    a8, 0x408
    bne     a4, a8, .Lb_516dd1
    l8ui    a9, a1, 0
    beqz    a9, .Lb_516e3e
.Lb_516dd1:
    l16ui   a9, a3, 36
    movi    a10, 0x208
    sub     a10, a4, a10
    beqz    a10, .Lb_516e41
    extui   a11, a9, 7, 1
    bnez    a11, .Lb_516e41
    movi.n  a4, 1
.Lb_516de5:
    bbci    a9, 10, .Lb_516df3
    L32R    a12, lit_5033b4
    movi.n  a4, 1
    and     a12, a9, a12
    s16i    a12, a3, 36
.Lb_516df3:
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 128
    movi.n  a10, 64
    callx8  a8
    mov.n   a10, a2
    movi.n  a5, 31
    l32i    a9, a2, 0x18c
    movi.n  a6, 15
    mov.n   a11, a6
    addi.n  a9, a9, -1
    moveqz  a11, a5, a9
    call8   txrx_flush_txqs
    mov.n   a11, a3
    mov.n   a10, a2
    movi.n  a12, 0
    mov.n   a13, a4
    call8   ieee80211_new_state
    beqi    a4, 1, .Lb_516e2d
    L32R    a8, lit_5031e8
    l32i    a8, a8, 76
    L32R    a10, lit_5033b8
    callx8  a8
.Lb_516e2d:
    mov.n   a10, a2
    l32i    a9, a2, 0x18c
    mov.n   a11, a6
    addi.n  a9, a9, -1
    moveqz  a11, a5, a9
    call8   txrx_flush_txqs
    retw.n
.Lb_516e3e:
    l16ui   a9, a3, 36
.Lb_516e41:
    movi.n  a4, 0
    j       .Lb_516de5
    .size ieee80211_sta_goodbye, . - ieee80211_sta_goodbye

# ---- wlan_ibss_peer_age_timeout  (code 0x916e48, data view 0x516e48, 117 bytes)  found by: pointer in data
    .section .text.o516e48, "ax", @progbits
    .balign 4
    .global wlan_ibss_peer_age_timeout
    .type wlan_ibss_peer_age_timeout, @function
wlan_ibss_peer_age_timeout:
    entry   a1, 32
    L32R    a8, lit_5031e8
    l32i    a8, a8, 88
    callx8  a8
    mov.n   a6, a10
    movi.n  a2, 1
    movi.n  a4, 0
    L32R    a5, lit_5033bc
    movi.n  a7, 1
    movi    a13, 220
.Lb_516e62:
    mul16u  a13, a2, a13
    add.n   a13, a3, a13
    l32i    a10, a13, 0x24c
    beqz.n  a10, .Lb_516e83
    l32i    a14, a13, 0x264
    add.n   a14, a14, a5
    bgeu    a14, a6, .Lb_516e83
    mov.n   a10, a3
    mov.n   a12, a2
    movi    a11, 0x244
    add.n   a11, a13, a11
    call8   wlan_ibss_peer_free
    j       .Lb_516e89
.Lb_516e83:
    l32i    a12, a13, 0x31c
    movnez  a4, a7, a12
.Lb_516e89:
    movi    a13, 220
    addi.n  a2, a2, 1
    extui   a2, a2, 0, 8
    bnei    a2, 16, .Lb_516e62
    L32R    a9, lit_5033c0
    bnez.n  a4, .Lb_516eaa
    add.n   a8, a3, a9
    l32i    a8, a8, 0x1fc
    bnei    a8, 1, .Lb_516eaa
    mov.n   a10, a3
    movi.n  a11, 0
    call8   txrx_ibss_beacon_set_cw
    retw.n
.Lb_516eaa:
    bnei    a4, 1, .Lb_516ebb
    add.n   a10, a3, a9
    l32i    a10, a10, 0x1fc
    bnez.n  a10, .Lb_516ebb
    mov.n   a10, a3
    movi.n  a11, 1
    call8   txrx_ibss_beacon_set_cw
.Lb_516ebb:
    retw.n
    .size wlan_ibss_peer_age_timeout, . - wlan_ibss_peer_age_timeout

# ---- wlan_ibss_node_setup  (code 0x916ec0, data view 0x516ec0, 192 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o516ec0, "ax", @progbits
    .balign 4
    .global wlan_ibss_node_setup
    .type wlan_ibss_node_setup, @function
wlan_ibss_node_setup:
    entry   a1, 32
    movi.n  a14, 1
    movi.n  a13, 16
    mov.n   a4, a2
    l32i    a8, a2, 0x18c
    movi.n  a2, 0
    beqz.n  a8, .Lb_516ee1
    L32R    a10, lit_5033c8
    L32R    a11, lit_5033c4
    L32R    a9, lit_5033cc
    memw
    l32i.n  a9, a9, 52
    memw
.Lb_516ee1:
    L32R    a11, lit_503344
    movi.n  a10, 0
    l16ui   a12, a11, 54
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a13, .Lb_516f4d
    .end transform
    ssl     a10
    sll     a13, a14
    extui   a13, a13, 0, 16
    bany    a13, a12, .Lb_516f48
    movi    a2, 0x244
    or      a15, a13, a12
    movi    a14, 220
    mul16u  a14, a10, a14
    s16i    a15, a11, 54
    add     a14, a4, a14
    add     a2, a14, a2
    addmi   a14, a14, 0x200
    s8i     a10, a14, 200
.Lb_516f13:
    beqz    a2, .Lb_516f7e
    or      a11, a3, a3
    L32R    a8, lit_5031e8
    mov.n   a10, a2
    l32i    a8, a8, 192
    movi.n  a12, 6
    callx8  a8
    mov.n   a10, a4
    mov.n   a11, a2
    call8   wlan_node_reset
    mov.n   a10, a4
    mov.n   a11, a2
    call8   rc_node_init_lowest_mgmt_rate
    movi.n  a9, 4
    s32i.n  a9, a2, 8
    l32i    a9, a4, 0x220
    bnei    a9, 2, .Lb_516f50
    mov.n   a10, a4
    mov.n   a11, a2
    call8   wlan_wep_static_key_apply
    j       .Lb_516f72
.Lb_516f48:
    addi.n  a10, a10, 1
    extui   a10, a10, 0, 8
.Lb_516f4d:
    j       .Lb_516f13
.Lb_516f50:
    bnei    a9, 4, .Lb_516f72
    l32i    a11, a4, 0x21c
    bnei    a11, 1, .Lb_516f72
    movi.n  a14, 64
    l16ui   a13, a2, 36
    movi.n  a15, 0
    s8i     a15, a2, 133
    or      a13, a13, a14
    l32i    a12, a4, 0x1ec
    s16i    a13, a2, 36
    addi    a12, a12, 40
    s32i    a12, a2, 136
.Lb_516f72:
    mov.n   a10, a4
    mov.n   a11, a2
    movi.n  a8, 2
    s8i     a8, a2, 140
    call8   pm_adhoc_peer_init
.Lb_516f7e:
    retw.n
    .size wlan_ibss_node_setup, . - wlan_ibss_node_setup

# ---- wlan_ibss_peer_free  (code 0x916f80, data view 0x516f80, 80 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o516f80, "ax", @progbits
    .balign 4
    .global wlan_ibss_peer_free
    .type wlan_ibss_peer_free, @function
wlan_ibss_peer_free:
    entry   a1, 32
    mov.n   a10, a2
    l8ui    a11, a3, 132
    call8   txrx_pslist_discard
    L32R    a2, lit_5031e8
    movi    a10, 168
    l32i    a8, a2, 0x138
    add.n   a10, a3, a10
    callx8  a8
    movi    a10, 188
    l32i    a8, a2, 0x138
    add.n   a10, a3, a10
    callx8  a8
    l32i    a8, a2, 188
    movi.n  a12, -1
    L32R    a10, lit_503344
    ssl     a4
    movi.n  a11, 1
    sll     a11, a11
    l16ui   a9, a10, 54
    xor     a11, a11, a12
    movi    a12, 220
    and     a9, a9, a11
    s16i    a9, a10, 54
    movi.n  a11, 0
    mov.n   a10, a3
    callx8  a8
    movi.n  a12, 0
    s32i.n  a12, a3, 8
    retw.n
    .size wlan_ibss_peer_free, . - wlan_ibss_peer_free

# ---- wlan_node_reset  (code 0x916fd0, data view 0x516fd0, 29 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o516fd0, "ax", @progbits
    .balign 4
    .global wlan_node_reset
    .type wlan_node_reset, @function
wlan_node_reset:
    entry   a1, 32
    mov.n   a10, a2
    mov.n   a11, a3
    movi.n  a8, 0
    s16i    a8, a3, 36
    s8i     a8, a3, 140
    call8   rc_node_init_fixed_mgmt_rate
    mov.n   a10, a2
    addi.n  a11, a3, 12
    movi.n  a12, 0
    call8   wlan_build_own_rateset
    retw.n
    .size wlan_node_reset, . - wlan_node_reset

# ---- ieee80211_fix_rate  (code 0x916ff0, data view 0x516ff0, 336 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o516ff0, "ax", @progbits
    .balign 4
    .global ieee80211_fix_rate
    .type ieee80211_fix_rate, @function
ieee80211_fix_rate:
    entry   a1, 64
    mov.n   a5, a2
    mov.n   a6, a4
    movi.n  a4, 2
    bbci    a6, 1, .Lb_517009
    mov.n   a10, a2
    call8   rc_get_fixed_rate
    bnei    a10, -1, .Lb_517009
    movi.n  a8, -3
    and     a6, a6, a8
.Lb_517009:
    l8ui    a12, a3, 0
    l32i    a2, a5, 0x190
    movi    a8, 0x194
    slli    a2, a2, 4
    add.n   a2, a5, a2
    add.n   a2, a2, a8
    bgei    a12, 1, .Lb_51701f
    j       .Lb_51711c
.Lb_51701f:
    s32i.n  a6, a1, 24
    movi.n  a7, 0
    s32i.n  a5, a1, 0
    movi.n  a9, 4
    movi.n  a8, 8
    movi.n  a11, 0
    extui   a13, a6, 0, 1
    and     a14, a6, a4
    s32i.n  a14, a1, 8
    s32i.n  a13, a1, 12
    s32i.n  a11, a1, 4
    movi.n  a4, 0
    and     a8, a6, a8
    and     a9, a6, a9
    s32i.n  a9, a1, 16
    s32i.n  a8, a1, 20
.Lb_517043:
    l32i.n  a15, a1, 12
    addi.n  a11, a7, 1
    beqz.n  a15, .Lb_517079
    blt     a11, a12, .Lb_51704f
    j       .Lb_517111
.Lb_51704f:
    add.n   a6, a7, a3
    l8ui    a15, a6, 1
    extui   a5, a15, 0, 7
.Lb_517057:
    add.n   a14, a11, a3
    l8ui    a13, a14, 1
    addi.n  a11, a11, 1
    extui   a8, a13, 0, 7
    bgeu    a8, a5, .Lb_517073
    s8i     a13, a6, 1
    s8i     a15, a14, 1
    l8ui    a15, a6, 1
    l8ui    a12, a3, 0
    extui   a5, a15, 0, 7
.Lb_517073:
    blt     a11, a12, .Lb_517057
    j       .Lb_517081
.Lb_517079:
    add.n   a6, a7, a3
    l8ui    a5, a6, 1
    extui   a5, a5, 0, 7
.Lb_517081:
    l32i.n  a8, a1, 8
    beqz.n  a8, .Lb_51709b
    l32i.n  a10, a1, 0
    call8   rc_get_fixed_rate
    add.n   a9, a10, a2
    l8ui    a9, a9, 1
    l8ui    a12, a3, 0
    extui   a9, a9, 0, 7
    sub     a9, a5, a9
    moveqz  a4, a5, a9
.Lb_51709b:
    l32i.n  a10, a1, 16
    l32i.n  a8, a1, 20
    beqz.n  a10, .Lb_5170ca
    l8ui    a14, a2, 0
    or      a13, a2, a2
    blti    a14, 1, .Lb_5170c0
    movi    a11, 0
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopnez a14, .Lb_5170bd
    .end transform
    l8ui    a15, a13, 1
    addi.n  a13, a13, 1
    extui   a15, a15, 0, 7
    beq     a5, a15, .Lb_5170c2
    addi.n  a11, a11, 1
.Lb_5170bd:
    j       .Lb_5170c2
.Lb_5170c0:
    movi.n  a11, 0
.Lb_5170c2:
    bne     a11, a14, .Lb_51710c
    movi.n  a9, 1
    j       .Lb_5170cc
.Lb_5170ca:
    movi.n  a9, 0
.Lb_5170cc:
    beqz.n  a8, .Lb_5170fa
    beqz.n  a9, .Lb_5170fc
    mov.n   a11, a7
    movi.n  a14, 0
    addi.n  a9, a12, -1
    extui   a9, a9, 0, 8
    s8i     a9, a3, 0
    bge     a7, a9, .Lb_5170ef
.Lb_5170df:
    add.n   a13, a11, a3
    l8ui    a12, a13, 2
    s8i     a12, a13, 1
    l8ui    a10, a3, 0
    addi.n  a11, a11, 1
    blt     a11, a10, .Lb_5170df
.Lb_5170ef:
    add.n   a15, a11, a3
    s8i     a14, a15, 1
    l8ui    a12, a3, 0
    j       .Lb_517103
.Lb_5170fa:
    bnez.n  a9, .Lb_517101
.Lb_5170fc:
    l8ui    a8, a6, 1
    s32i.n  a8, a1, 4
.Lb_517101:
    addi.n  a7, a7, 1
.Lb_517103:
    bge     a7, a12, .Lb_517109
    j       .Lb_517043
.Lb_517109:
    j       .Lb_517126
.Lb_51710c:
    movi.n  a9, 0
    j       .Lb_5170cc
.Lb_517111:
    add.n   a6, a7, a3
    l8ui    a5, a6, 1
    extui   a5, a5, 0, 7
    j       .Lb_517081
.Lb_51711c:
    movi.n  a5, 0
    movi.n  a4, 0
    s32i.n  a6, a1, 24
    movi.n  a8, 0
    s32i.n  a8, a1, 4
.Lb_517126:
    l32i.n  a9, a1, 4
    l32i.n  a6, a1, 24
    beqz.n  a9, .Lb_517138
    bbci    a6, 1, .Lb_517131
    beqz.n  a4, .Lb_517138
.Lb_517131:
    l32i.n  a2, a1, 4
    extui   a2, a2, 0, 7
    retw.n
.Lb_517138:
    movi    a2, 128
    or      a2, a5, a2
    retw.n
    .size ieee80211_fix_rate, . - ieee80211_fix_rate

# ---- ieee80211_setup_rates  (code 0x917140, data view 0x517140, 101 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o517140, "ax", @progbits
    .balign 4
    .global ieee80211_setup_rates
    .type ieee80211_setup_rates, @function
ieee80211_setup_rates:
    entry   a1, 32
    mov.n   a10, a3
    L32R    a7, lit_5031e8
    movi.n  a11, 0
    l32i    a8, a7, 188
    movi.n  a12, 16
    callx8  a8
    addi.n  a11, a4, 2
    l8ui    a12, a4, 1
    s8i     a12, a3, 0
    l32i    a8, a7, 192
    addi.n  a10, a3, 1
    callx8  a8
    beqz.n  a5, .Lb_51719a
    l8ui    a13, a3, 0
    l8ui    a4, a5, 1
    L32R    a11, lit_5033d0
    add.n   a9, a4, a13
    blti    a9, 16, .Lb_517184
    add.n   a11, a2, a11
    movi.n  a4, 15
    sub     a4, a4, a13
    l32i    a10, a11, 0x1fc
    extui   a4, a4, 0, 8
    addi.n  a10, a10, 1
    s32i    a10, a11, 0x1fc
.Lb_517184:
    addi.n  a11, a5, 2
    mov.n   a12, a4
    add.n   a10, a13, a3
    l32i    a8, a7, 192
    addi.n  a10, a10, 1
    callx8  a8
    l8ui    a11, a3, 0
    add.n   a11, a11, a4
    s8i     a11, a3, 0
.Lb_51719a:
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a12, a6
    call8   ieee80211_fix_rate
    retw.n
    .size ieee80211_setup_rates, . - ieee80211_setup_rates

# ---- wlan_rates_cck_protection  (code 0x9171a8, data view 0x5171a8, 149 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5171a8, "ax", @progbits
    .balign 4
    .global wlan_rates_cck_protection
    .type wlan_rates_cck_protection, @function
wlan_rates_cck_protection:
    entry   a1, 32
    movi.n  a11, 0
    movi    a12, -129
    L32R    a9, lit_5033ac
    addmi   a4, a2, 0x1000
    l8ui    a10, a9, 32
    l32i    a4, a4, 4
    addi    a9, a9, 16
    l8ui    a2, a4, 40
    addi    a8, a4, 40
.Lb_5171c5:
    or      a6, a2, a2
    beqz.n  a2, .Lb_5171dd
    extui   a13, a2, 0, 8
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopnez a13, .Lb_5171dd
    .end transform
    add.n   a14, a6, a8
    l8ui    a14, a14, 1
    bbsi    a14, 7, .Lb_5171dd
    addi.n  a6, a6, -1
    extui   a6, a6, 0, 8
.Lb_5171dd:
    beqz.n  a10, .Lb_5171f8
    add.n   a7, a6, a8
    l8ui    a7, a7, 1
    movi.n  a2, 0
    and     a7, a7, a12
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopnez a10, .Lb_517232
    .end transform
    add.n   a13, a2, a9
    l8ui    a13, a13, 17
    addi.n  a2, a2, 1
    bne     a7, a13, .Lb_51722f
    movi.n  a11, 1
.Lb_5171f8:
    beqz.n  a6, .Lb_517202
    addi.n  a2, a6, -1
    extui   a2, a2, 0, 8
    beqz    a11, .Lb_5171c5
.Lb_517202:
    bnei    a11, 1, .Lb_517235
    l32i.n  a5, a3, 0
    bltz    a5, .Lb_517239
    movi.n  a2, 0
    add.n   a7, a6, a8
    l8ui    a7, a7, 1
    addi.n  a4, a5, 1
    and     a7, a7, a12
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a4, .Lb_51722d
    .end transform
    subx8   a8, a2, a2
    addx8   a8, a8, a3
    l8ui    a8, a8, 64
    and     a8, a8, a12
    beq     a7, a8, .Lb_517237
    addi.n  a2, a2, 1
    extui   a2, a2, 0, 8
.Lb_51722d:
    retw.n
.Lb_51722f:
    extui   a2, a2, 0, 8
.Lb_517232:
    j       .Lb_5171f8
.Lb_517235:
    movi.n  a2, 0
.Lb_517237:
    retw.n
.Lb_517239:
    movi.n  a2, 0
    retw.n
    .size wlan_rates_cck_protection, . - wlan_rates_cck_protection

# ---- wlan_ibss_random_bssid  (code 0x917240, data view 0x517240, 72 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o517240, "ax", @progbits
    .balign 4
    .global wlan_ibss_random_bssid
    .type wlan_ibss_random_bssid, @function
wlan_ibss_random_bssid:
    entry   a1, 48
    L32R    a8, lit_5031e8
    l32i    a8, a8, 88
    callx8  a8
    movi.n  a9, 0
    mov.n   a12, a1
    movi    a11, 0x154
    s32i    a10, a1, 0
    movi    a10, 6
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a10, .Lb_517275
    .end transform
    add.n   a14, a3, a9
    addi.n  a8, a9, 1
    add.n   a15, a2, a9
    add.n   a13, a9, a12
    l8ui    a13, a13, 0
    add.n   a15, a15, a11
    l8ui    a15, a15, 128
    extui   a9, a8, 0, 8
    xor     a13, a13, a15
    s8i     a13, a14, 0
.Lb_517275:
    l8ui    a14, a3, 0
    movi    a15, 252
    and     a14, a14, a15
    movi.n  a15, 2
    or      a14, a14, a15
    s8i     a14, a3, 0
    retw.n
    .size wlan_ibss_random_bssid, . - wlan_ibss_random_bssid

# ---- wlan_ibss_no_peers  (code 0x917334, data view 0x517334, 25 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o517334, "ax", @progbits
    .balign 4
    .global wlan_ibss_no_peers
    .type wlan_ibss_no_peers, @function
wlan_ibss_no_peers:
    entry   a1, 32
    L32R    a2, lit_503344
    l16ui   a2, a2, 54
    bbci    a2, 0, .Lb_517345
    extui   a3, a2, 1, 15
    beqz.n  a3, .Lb_517349
.Lb_517345:
    movi.n  a2, 0
    retw.n
.Lb_517349:
    movi.n  a2, 1
    retw.n
    .size wlan_ibss_no_peers, . - wlan_ibss_no_peers
