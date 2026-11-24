# unassigned_524000.S - functions with no module yet, stock addresses 0x524000..+0x4000; one section per function (.text.o<stock address>), placed by athwlan.ld

# ---- whal_intr_restore_ram  (code 0x92420c, data view 0x52420c, 41 bytes)  found by: pointer in data
    .section .text.o52420c, "ax", @progbits
    .balign 4
    .global whal_intr_restore_ram
    .type whal_intr_restore_ram, @function
whal_intr_restore_ram:
    entry   a1, 32
    L32R    a9, lit_503bb0
    l32i.n  a9, a9, 0
    movi.n  a10, 0
    l32i    a9, a9, 0x1a0
    bbci    a2, 0, .Lb_524226
    s16i    a10, a9, 4
    s32i.n  a10, a9, 0
    s32i.n  a10, a9, 16
    j       .Lb_524228
.Lb_524226:
    l32i.n  a10, a9, 16
.Lb_524228:
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 132
    callx8  a8
    retw.n
    .size whal_intr_restore_ram, . - whal_intr_restore_ram

# ---- txrx_alloc_mgmt_buf  (code 0x9245e4, data view 0x5245e4, 201 bytes)  found by: pointer in data
#      module -; name confidence high; callers=2; cmnos slot 0x24c (live dump)
    .section .text.o5245e4, "ax", @progbits
    .balign 4
    .global txrx_alloc_mgmt_buf
    .type txrx_alloc_mgmt_buf, @function
txrx_alloc_mgmt_buf:
    entry   a1, 32
    L32R    a15, lit_5031e8
    L32R    a9, lit_503c48
    mov.n   a11, a2
    l32i.n  a10, a9, 0
    L32R    a2, lit_503860
    bnez.n  a10, .Lb_52460a
    l32i    a10, a15, 0x260
    l32i.n  a10, a10, 0
    s32i.n  a10, a9, 0
    bnez.n  a10, .Lb_52460a
    L32R    a12, lit_503a8c
    memw
    l32i.n  a12, a12, 4
    memw
.Lb_52460a:
    beqz    a11, .Lb_52468b
    l32i.n  a13, a10, 8
    beqz    a13, .Lb_524687
    beqz    a11, .Lb_52468b
    addx8   a12, a11, a10
    l32i.n  a14, a12, 24
    l32i.n  a13, a12, 28
.Lb_52461c:
    blt     a13, a14, .Lb_524632
    blti    a11, 2, .Lb_524687
    bnez.n  a11, .Lb_524632
    memw
    addmi   a14, a2, 0x300
    addi    a14, a14, 65
    l32i.n  a14, a14, 0
    memw
.Lb_524632:
    addi.n  a8, a13, 1
    s32i.n  a8, a12, 28
    movi.n  a12, 1
    beqz    a11, .Lb_5246a6
    l32i.n  a9, a10, 8
    l32i.n  a13, a10, 0
    addi.n  a9, a9, -1
    s32i.n  a9, a10, 8
    beqz    a11, .Lb_5246a6
    l32i.n  a2, a10, 16
.Lb_524648:
    movi.n  a10, 0
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a13, .Lb_524673
    .end transform
    l16ui   a9, a2, 28
    bbsi    a9, 0, .Lb_52466e
    or      a14, a9, a12
    s16i    a14, a2, 28
.Lb_524659:
    bge     a10, a13, .Lb_524676
    s32i.n  a11, a2, 24
    beqz.n  a11, .Lb_524689
    mov.n   a12, a3
    l32i.n  a10, a2, 16
    l32i    a8, a15, 188
    movi.n  a11, 0
    callx8  a8
    retw.n
.Lb_52466e:
    addi.n  a10, a10, 1
    addi    a2, a2, 32
.Lb_524673:
    j       .Lb_524659
.Lb_524676:
    L32R    a11, lit_5032e0
    L32R    a10, lit_503c4c
    L32R    a9, lit_503c50
    memw
    l32i.n  a9, a9, 0
    memw
.Lb_524687:
    movi.n  a2, 0
.Lb_524689:
    retw.n
.Lb_52468b:
    L32R    a8, lit_503c54
    addx8   a12, a11, a10
    l32i.n  a13, a12, 28
    l32i.n  a14, a12, 24
    sub     a8, a3, a8
    beqz    a8, .Lb_52461c
    addi.n  a9, a14, -1
    bge     a13, a9, .Lb_5246a3
    j       .Lb_52461c
.Lb_5246a3:
    j       .Lb_524687
.Lb_5246a6:
    l32i.n  a13, a10, 4
    l32i.n  a2, a10, 20
    j       .Lb_524648
    .size txrx_alloc_mgmt_buf, . - txrx_alloc_mgmt_buf

# ---- wmi_evt_bigbuf_release  (code 0x9246b0, data view 0x5246b0, 12 bytes)  found by: pointer in data
    .section .text.o5246b0, "ax", @progbits
    .balign 4
    .global wmi_evt_bigbuf_release
    .type wmi_evt_bigbuf_release, @function
wmi_evt_bigbuf_release:
    entry   a1, 32
    L32R    a3, lit_503c48
    movi.n  a2, 0
    s32i.n  a2, a3, 8
    retw.n
    .size wmi_evt_bigbuf_release, . - wmi_evt_bigbuf_release

# ---- wmi_send_connect_event  (code 0x9246bc, data view 0x5246bc, 309 bytes)  found by: pointer in data
#      module -; name confidence medium; callers=2; cmnos dispatch slot 0x2a0 (live dump)
    .section .text.o5246bc, "ax", @progbits
    .balign 4
    .global wmi_send_connect_event
    .type wmi_send_connect_event, @function
wmi_send_connect_event:
    entry   a1, 64
    movi    a8, 0x100
    s32i.n  a2, a1, 16
    l8ui    a7, a2, 16
    mov.n   a14, a3
    mov.n   a10, a5
    mov.n   a13, a4
    s32i.n  a13, a1, 4
    s32i.n  a10, a1, 0
    s32i.n  a14, a1, 20
    l8ui    a5, a2, 17
    l8ui    a3, a2, 18
    s32i.n  a3, a1, 12
    add.n   a4, a5, a7
    L32R    a2, lit_5031e8
    add.n   a3, a3, a4
    L32R    a4, lit_50327c
    l32i    a15, a2, 0x24c
    addi    a3, a3, 20
    blt     a8, a3, .Lb_524710
    movi.n  a10, 2
    mov.n   a11, a3
    callx8  a15
    s32i.n  a10, a1, 8
    bnez.n  a10, .Lb_52470b
    L32R    a13, lit_5032e0
    L32R    a12, lit_503888
    L32R    a11, lit_50388c
    memw
    l32i    a11, a11, 100
    memw
.Lb_52470b:
    l32i.n  a6, a10, 16
    j       .Lb_52475e
.Lb_524710:
    L32R    a6, lit_503c48
    movi    a14, 0x213
    bgeu    a14, a3, .Lb_524724
    L32R    a8, lit_5035f4
    memw
    l32i.n  a8, a8, 0
    memw
.Lb_524724:
    l32i.n  a9, a6, 8
    beqz.n  a9, .Lb_524733
    memw
    addi    a10, a4, 97
    l32i.n  a10, a10, 0
    memw
.Lb_524733:
    movi.n  a10, 0
    L32R    a11, lit_503c54
    callx8  a15
    s32i.n  a10, a1, 8
    movi.n  a9, 1
    movi.n  a15, 0
    L32R    a8, lit_503c58
    bnez.n  a10, .Lb_524752
    memw
    addi    a13, a4, 125
    l32i    a13, a13, 100
    memw
.Lb_524752:
    s32i.n  a15, a10, 20
    s32i.n  a8, a10, 16
    l32i.n  a14, a6, 4
    s32i.n  a9, a6, 8
    addi.n  a6, a14, 8
    s32i.n  a6, a10, 4
.Lb_52475e:
    mov.n   a10, a6
    movi.n  a11, 0
    l32i    a8, a2, 188
    mov.n   a12, a3
    callx8  a8
    l32i.n  a11, a1, 16
    mov.n   a10, a6
    l32i    a8, a2, 192
    movi.n  a12, 20
    callx8  a8
    l32i.n  a13, a1, 20
    beqz.n  a7, .Lb_524798
    bnez.n  a13, .Lb_52478b
    memw
    addmi   a9, a4, 0x100
    addi    a9, a9, 125
    l32i    a9, a9, 116
    memw
.Lb_52478b:
    mov.n   a11, a13
    addi    a10, a6, 19
    l32i    a8, a2, 192
    mov.n   a12, a7
    callx8  a8
.Lb_524798:
    beqz.n  a5, .Lb_5247bb
    l32i.n  a9, a1, 4
    bnez.n  a9, .Lb_5247ac
    memw
    addmi   a10, a4, 0x200
    addi    a10, a10, 49
    l32i.n  a10, a10, 0
    memw
.Lb_5247ac:
    l32i.n  a11, a1, 4
    mov.n   a12, a5
    add.n   a10, a6, a7
    l32i    a8, a2, 192
    addi    a10, a10, 19
    callx8  a8
.Lb_5247bb:
    l32i.n  a11, a1, 12
    l32i.n  a12, a1, 0
    beqz.n  a11, .Lb_5247e2
    bnez.n  a12, .Lb_5247d1
    memw
    addmi   a13, a4, 0x200
    addi    a13, a13, 125
    l32i.n  a13, a13, 4
    memw
.Lb_5247d1:
    l32i.n  a11, a1, 0
    l32i.n  a12, a1, 12
    l32i    a8, a2, 192
    add.n   a10, a6, a7
    add.n   a10, a5, a10
    addi    a10, a10, 19
    callx8  a8
.Lb_5247e2:
    l32i.n  a10, a1, 8
    mov.n   a12, a3
    l32i    a8, a2, 0x250
    L32R    a11, lit_503c5c
    callx8  a8
    retw.n
    .size wmi_send_connect_event, . - wmi_send_connect_event

# ---- wmi_send_ready_event  (code 0x9247f4, data view 0x5247f4, 92 bytes)  found by: pointer in data
#      module -; name confidence medium; callers=2; cmnos dispatch slot 0x264 (live dump)
    .section .text.o5247f4, "ax", @progbits
    .balign 4
    .global wmi_send_ready_event
    .type wmi_send_ready_event, @function
wmi_send_ready_event:
    entry   a1, 32
    L32R    a5, lit_5031e8
    movi.n  a10, 3
    l32i    a8, a5, 0x24c
    movi.n  a11, 11
    callx8  a8
    mov.n   a4, a10
    bnez.n  a10, .Lb_524819
    L32R    a11, lit_5033f0
    L32R    a12, lit_50327c
    L32R    a10, lit_503c60
    memw
    l32i.n  a10, a10, 0
    memw
.Lb_524819:
    mov.n   a11, a2
    movi.n  a12, 6
    l32i.n  a2, a4, 16
    l32i    a8, a5, 192
    addi.n  a10, a2, 4
    callx8  a8
    L32R    a11, lit_503c64
    L32R    a10, lit_503c68
    L32R    a12, lit_50325c
    s8i     a3, a2, 10
    movi.n  a9, 33
    s8i     a9, a2, 3
    l32i    a8, a5, 0x250
    s8i     a12, a2, 0
    s8i     a10, a2, 2
    s8i     a11, a2, 1
    mov.n   a10, a4
    L32R    a11, lit_503c6c
    movi.n  a12, 11
    callx8  a8
    retw.n
    .size wmi_send_ready_event, . - wmi_send_ready_event

# ---- wmi_event_overrides_init  (code 0x924850, data view 0x524850, 61 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o524850, "ax", @progbits
    .balign 4
    .global wmi_event_overrides_init
    .type wmi_event_overrides_init, @function
wmi_event_overrides_init:
    entry   a1, 32
    L32R    a9, lit_503c78
    L32R    a10, lit_503c74
    L32R    a8, lit_503b70
    L32R    a11, lit_503c70
    s32i    a11, a8, 76
    s32i    a10, a8, 160
    s32i    a9, a8, 100
    movi.n  a10, 0
    addmi   a8, a8, 0xfffffe00
    l32i.n  a8, a8, 16
    movi    a11, 0x21c
    callx8  a8
    L32R    a14, lit_503c48
    L32R    a8, lit_5032b0
    s32i.n  a10, a14, 4
    bnez.n  a10, .Lb_52488b
    L32R    a15, lit_503c7c
    memw
    l32i    a15, a15, 100
    memw
.Lb_52488b:
    retw.n
    .size wmi_event_overrides_init, . - wmi_event_overrides_init

# ---- co_attach  (code 0x924890, data view 0x524890, 38 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o524890, "ax", @progbits
    .balign 4
    .global co_attach
    .type co_attach, @function
co_attach:
    entry   a1, 32
    movi.n  a11, 0
    movi.n  a12, 76
    L32R    a4, lit_5031e8
    L32R    a3, lit_503c80
    l32i    a8, a4, 188
    mov.n   a10, a3
    callx8  a8
    mov.n   a10, a2
    L32R    a11, lit_503c84
    l32i    a8, a4, 192
    movi.n  a12, 0
    callx8  a8
    mov.n   a2, a3
    retw.n
    .size co_attach, . - co_attach

# ---- co_param_ptr  (code 0x925044, data view 0x525044, 20 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o525044, "ax", @progbits
    .balign 4
    .global co_param_ptr
    .type co_param_ptr, @function
co_param_ptr:
    entry   a1, 32
    beqz.n  a2, .Lb_52504f
    movi.n  a2, 0
    s32i.n  a2, a3, 0
    retw.n
.Lb_52504f:
    movi.n  a2, 4
    s32i.n  a2, a3, 0
    L32R    a2, lit_503cdc
    retw.n
    .size co_param_ptr, . - co_param_ptr

# ---- co_set_param  (code 0x925058, data view 0x525058, 25 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o525058, "ax", @progbits
    .balign 4
    .global co_set_param
    .type co_set_param, @function
co_set_param:
    entry   a1, 48
    mov.n   a10, a2
    mov.n   a11, a1
    call8   co_param_ptr
    L32R    a8, lit_5031e8
    mov.n   a11, a3
    l32i    a8, a8, 192
    l32i.n  a12, a1, 0
    callx8  a8
    retw.n
    .size co_set_param, . - co_set_param

# ---- dc_attach  (code 0x925088, data view 0x525088, 39 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o525088, "ax", @progbits
    .balign 4
    .global dc_attach
    .type dc_attach, @function
dc_attach:
    entry   a1, 32
    movi.n  a11, 0
    movi    a12, 0x3f4
    L32R    a4, lit_5031e8
    L32R    a3, lit_503ce0
    l32i    a8, a4, 188
    mov.n   a10, a3
    callx8  a8
    mov.n   a10, a2
    L32R    a11, lit_503ce4
    l32i    a8, a4, 192
    movi.n  a12, 0
    callx8  a8
    mov.n   a2, a3
    retw.n
    .size dc_attach, . - dc_attach

# ---- dc_chan_list_append  (code 0x925488, data view 0x525488, 26 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o525488, "ax", @progbits
    .balign 4
    .global dc_chan_list_append
    .type dc_chan_list_append, @function
dc_chan_list_append:
    entry   a1, 32
    L32R    a3, lit_503ce0
    mov.n   a10, a2
    l8ui    a2, a3, 188
    addi.n  a8, a2, 1
    s8i     a8, a3, 188
    call8   dc_freq_to_chan_index
    add.n   a9, a2, a3
    s8i     a10, a9, 124
    retw.n
    .size dc_chan_list_append, . - dc_chan_list_append

# ---- dc_freq_to_chan_index  (code 0x9254a4, data view 0x5254a4, 55 bytes)  found by: call
#      module -; name confidence low; callers=9
    .section .text.o5254a4, "ax", @progbits
    .balign 4
    .global dc_freq_to_chan_index
    .type dc_freq_to_chan_index, @function
dc_freq_to_chan_index:
    entry   a1, 32
    L32R    a6, lit_5038dc
    l32i    a6, a6, 16
    l32i    a7, a6, 0x188
    movi    a5, 0
    beqz.n  a7, .Lb_5254cc
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopnez a7, .Lb_5254c9
    .end transform
    addx2   a8, a5, a5
    addx2   a8, a8, a6
    l16ui   a8, a8, 8
    beq     a8, a2, .Lb_5254ce
    addi.n  a5, a5, 1
    extui   a5, a5, 0, 8
.Lb_5254c9:
    j       .Lb_5254ce
.Lb_5254cc:
    movi.n  a5, 0
.Lb_5254ce:
    extui   a6, a5, 0, 8
    movi    a2, 255
    bgeu    a5, a7, .Lb_5254d9
    mov.n   a2, a6
.Lb_5254d9:
    retw.n
    .size dc_freq_to_chan_index, . - dc_freq_to_chan_index

# ---- dc_freq_to_chan_record  (code 0x9254dc, data view 0x5254dc, 33 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o5254dc, "ax", @progbits
    .balign 4
    .global dc_freq_to_chan_record
    .type dc_freq_to_chan_record, @function
dc_freq_to_chan_record:
    entry   a1, 32
    mov.n   a10, a2
    call8   dc_freq_to_chan_index
    movi    a8, 255
    beq     a10, a8, .Lb_5254f9
    L32R    a8, lit_5038dc
    l32i.n  a8, a8, 16
    addx2   a2, a10, a10
    addx2   a2, a2, a8
    addi.n  a2, a2, 8
    retw.n
.Lb_5254f9:
    movi.n  a2, 0
    retw.n
    .size dc_freq_to_chan_record, . - dc_freq_to_chan_record

# ---- dc_chan_list_clear  (code 0x925500, data view 0x525500, 32 bytes)  found by: call
#      module -; name confidence low; callers=5
    .section .text.o525500, "ax", @progbits
    .balign 4
    .global dc_chan_list_clear
    .type dc_chan_list_clear, @function
dc_chan_list_clear:
    entry   a1, 32
    movi    a4, 255
    movi.n  a2, 64
    L32R    a5, lit_503ce0
    movi    a3, 0
    s8i     a3, a5, 188
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a2, .Lb_52551e
    .end transform
    add.n   a8, a3, a5
    s8i     a4, a8, 124
    addi.n  a3, a3, 1
    extui   a3, a3, 0, 8
.Lb_52551e:
    retw.n
    .size dc_chan_list_clear, . - dc_chan_list_clear

# ---- dc_chan_list_build_default  (code 0x925520, data view 0x525520, 116 bytes)  found by: call
#      module -; name confidence low; callers=8
    .section .text.o525520, "ax", @progbits
    .balign 4
    .global dc_chan_list_build_default
    .type dc_chan_list_build_default, @function
dc_chan_list_build_default:
    entry   a1, 32
    call8   cm_get_home_channel
    L32R    a11, lit_5038dc
    L32R    a13, lit_503ce0
    bnez.n  a10, .Lb_525547
    L32R    a9, lit_503d4c
    l32i.n  a14, a11, 16
    l8ui    a11, a9, 128
    movi    a8, 255
    beq     a11, a8, .Lb_525549
    addx2   a10, a11, a11
    addx2   a10, a10, a14
    addi.n  a10, a10, 8
    j       .Lb_525549
.Lb_525547:
    l32i.n  a14, a11, 16
.Lb_525549:
    addmi   a11, a14, 0x100
    l8ui    a11, a11, 136
    s8i     a11, a13, 188
    beqz.n  a11, .Lb_52557e
    movi.n  a15, 0
    movi.n  a12, 0
    movi.n  a11, 0
.Lb_52555a:
    bnez.n  a12, .Lb_52556b
    addx2   a8, a11, a11
    addx2   a8, a8, a14
    addi.n  a8, a8, 8
    bne     a10, a8, .Lb_52556b
    mov.n   a15, a11
    movi.n  a12, 1
.Lb_52556b:
    add.n   a8, a11, a13
    s8i     a11, a8, 124
    l8ui    a9, a13, 188
    addi.n  a11, a11, 1
    extui   a11, a11, 0, 8
    bltu    a11, a9, .Lb_52555a
    j       .Lb_525582
.Lb_52557e:
    movi.n  a12, 0
    movi.n  a15, 0
.Lb_525582:
    beqz.n  a12, .Lb_525592
    l8ui    a9, a13, 124
    add.n   a10, a15, a13
    l8ui    a11, a10, 124
    s8i     a11, a13, 124
    s8i     a9, a10, 124
.Lb_525592:
    retw.n
    .size dc_chan_list_build_default, . - dc_chan_list_build_default

# ---- dc_set_probed_ssid  (code 0x9259a0, data view 0x5259a0, 95 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o5259a0, "ax", @progbits
    .balign 4
    .global dc_set_probed_ssid
    .type dc_set_probed_ssid, @function
dc_set_probed_ssid:
    entry   a1, 32
    L32R    a7, lit_503ce0
    L32R    a8, lit_503d88
    ssl     a2
    movi.n  a6, 1
    sll     a6, a6
    add.n   a8, a2, a8
    s8i     a5, a8, 128
    bnei    a5, 1, .Lb_5259f1
    mov.n   a12, a4
    movi    a11, 221
    L32R    a8, lit_5031e8
    slli    a10, a2, 5
    add.n   a10, a2, a10
    add.n   a10, a7, a10
    s8i     a4, a10, 220
    l32i    a8, a8, 192
    add.n   a10, a10, a11
    mov.n   a11, a3
    callx8  a8
    l32i    a9, a7, 0x328
    or      a9, a6, a9
.Lb_5259db:
    s32i    a9, a7, 0x328
    bnei    a2, 1, .Lb_5259ea
    bnei    a5, 2, .Lb_5259ea
    or      a10, a6, a9
    s32i    a10, a7, 0x328
.Lb_5259ea:
    movi.n  a10, 4
    call8   dc_chan_class_clear
    retw.n
.Lb_5259f1:
    l32i    a9, a7, 0x328
    movi.n  a10, -1
    xor     a10, a6, a10
    and     a9, a9, a10
    j       .Lb_5259db
    .size dc_set_probed_ssid, . - dc_set_probed_ssid

# ---- dc_clear_probed_ssid  (code 0x925a00, data view 0x525a00, 55 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o525a00, "ax", @progbits
    .balign 4
    .global dc_clear_probed_ssid
    .type dc_clear_probed_ssid, @function
dc_clear_probed_ssid:
    entry   a1, 32
    movi.n  a10, 4
    movi.n  a12, -1
    movi.n  a13, 0
    L32R    a15, lit_503d88
    L32R    a9, lit_503ce0
    ssl     a2
    movi.n  a11, 1
    slli    a14, a2, 5
    add.n   a14, a2, a14
    sll     a11, a11
    add.n   a14, a9, a14
    add.n   a15, a2, a15
    s8i     a13, a15, 128
    s8i     a13, a14, 220
    l32i    a8, a9, 0x328
    xor     a11, a11, a12
    and     a8, a8, a11
    s32i    a8, a9, 0x328
    call8   dc_chan_class_clear
    retw.n
    .size dc_clear_probed_ssid, . - dc_clear_probed_ssid

# ---- dc_ssid_probe_cb  (code 0x925af4, data view 0x525af4, 77 bytes)  found by: pointer in data
    .section .text.o525af4, "ax", @progbits
    .balign 4
    .global dc_ssid_probe_cb
    .type dc_ssid_probe_cb, @function
dc_ssid_probe_cb:
    entry   a1, 32
    L32R    a2, lit_5031e8
    L32R    a10, lit_503d9c
    l32i    a8, a2, 0x1ac
    mov.n   a11, a4
    callx8  a8
    L32R    a11, lit_503d98
    l32i.n  a10, a3, 16
    movi.n  a12, 6
    l32i    a10, a10, 76
    l32i    a8, a2, 200
    addi    a10, a10, 16
    callx8  a8
    L32R    a9, lit_503ce0
    beqz.n  a10, .Lb_525b2b
    L32R    a13, lit_50339c
    L32R    a12, lit_5033a0
    memw
    l32i.n  a12, a12, 36
    memw
.Lb_525b2b:
    bnez.n  a4, .Lb_525b3a
    l32i    a14, a9, 0x320
    addi.n  a14, a14, -1
    bgeui   a14, 16, .Lb_525b3f
    call8   dc_send_next_ssid_probe
    retw.n
.Lb_525b3a:
    movi.n  a15, 0
    s32i    a15, a9, 0x320
.Lb_525b3f:
    retw.n
    .size dc_ssid_probe_cb, . - dc_ssid_probe_cb

# ---- dc_chan_class_clear  (code 0x925b78, data view 0x525b78, 84 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o525b78, "ax", @progbits
    .balign 4
    .global dc_chan_class_clear
    .type dc_chan_class_clear, @function
dc_chan_class_clear:
    entry   a1, 32
    L32R    a10, lit_503ce0
    bbci    a2, 0, .Lb_525b92
    L32R    a8, lit_503724
    L32R    a9, lit_503720
    L32R    a3, lit_503da4
    memw
    l32i.n  a3, a3, 0
    memw
.Lb_525b92:
    l8ui    a7, a10, 188
    movi.n  a6, 0
    blti    a7, 1, .Lb_525bca
    mov.n   a5, a10
    movi.n  a9, -1
    L32R    a8, lit_5038dc
    xor     a9, a2, a9
    l32i.n  a8, a8, 16
.Lb_525ba6:
    l8ui    a2, a5, 124
    addi.n  a6, a6, 1
    addx2   a11, a2, a2
    addx2   a11, a11, a8
    l16ui   a11, a11, 12
    addi.n  a5, a5, 1
    bbci    a11, 8, .Lb_525bc7
    add.n   a13, a2, a10
    l8ui    a12, a13, 60
    and     a12, a12, a9
    s8i     a12, a13, 60
    l8ui    a7, a10, 188
.Lb_525bc7:
    blt     a6, a7, .Lb_525ba6
.Lb_525bca:
    retw.n
    .size dc_chan_class_clear, . - dc_chan_class_clear

# ---- dc_bss_basic_rates_supported  (code 0x925d10, data view 0x525d10, 161 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o525d10, "ax", @progbits
    .balign 4
    .global dc_bss_basic_rates_supported
    .type dc_bss_basic_rates_supported, @function
dc_bss_basic_rates_supported:
    entry   a1, 32
    l32i.n  a11, a2, 16
    L32R    a4, lit_503ce0
    l32i.n  a8, a2, 12
    l32i.n  a4, a4, 0
    l8ui    a7, a8, 1
    beqz.n  a11, .Lb_525d34
    l8ui    a10, a11, 1
    add.n   a9, a7, a10
    blti    a9, 16, .Lb_525d36
    movi.n  a10, 15
    sub     a10, a10, a7
    extui   a10, a10, 0, 8
    j       .Lb_525d36
.Lb_525d34:
    movi.n  a10, 0
.Lb_525d36:
    l32i    a9, a4, 0x190
    movi    a12, 0x194
    slli    a9, a9, 4
    add.n   a9, a4, a9
    add.n   a9, a9, a12
    blti    a7, 1, .Lb_525d76
    movi.n  a6, 0
.Lb_525d48:
    add.n   a2, a6, a8
    l8ui    a2, a2, 2
    addi.n  a6, a6, 1
    bbci    a2, 7, .Lb_525d73
    extui   a5, a2, 0, 7
    l8ui    a3, a9, 0
    mov.n   a2, a9
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a3, .Lb_525d6f
    .end transform
    l8ui    a4, a2, 1
    addi.n  a2, a2, 1
    extui   a4, a4, 0, 7
    bne     a5, a4, .Lb_525d6d
    movi.n  a2, 1
    j       .Lb_525d71
.Lb_525d6d:
    nop.n
.Lb_525d6f:
    movi.n  a2, 0
.Lb_525d71:
    beqz.n  a2, .Lb_525dad
.Lb_525d73:
    bne     a6, a7, .Lb_525d48
.Lb_525d76:
    blti    a10, 1, .Lb_525da9
    movi.n  a6, 0
.Lb_525d7b:
    add.n   a2, a6, a11
    l8ui    a2, a2, 2
    addi.n  a6, a6, 1
    bbci    a2, 7, .Lb_525da6
    extui   a5, a2, 0, 7
    l8ui    a3, a9, 0
    mov.n   a2, a9
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a3, .Lb_525da2
    .end transform
    l8ui    a4, a2, 1
    addi.n  a2, a2, 1
    extui   a4, a4, 0, 7
    bne     a5, a4, .Lb_525da0
    movi.n  a2, 1
    j       .Lb_525da4
.Lb_525da0:
    nop.n
.Lb_525da2:
    movi.n  a2, 0
.Lb_525da4:
    beqz.n  a2, .Lb_525dad
.Lb_525da6:
    bne     a6, a10, .Lb_525d7b
.Lb_525da9:
    movi.n  a2, 1
    retw.n
.Lb_525dad:
    movi.n  a2, 0
    retw.n
    .size dc_bss_basic_rates_supported, . - dc_bss_basic_rates_supported

# ---- dc_ssid_is_hidden  (code 0x925db4, data view 0x525db4, 60 bytes)
#      module -; name confidence low; callers=1
    .section .text.o525db4, "ax", @progbits
    .balign 4
    .global dc_ssid_is_hidden
    .type dc_ssid_is_hidden, @function
dc_ssid_is_hidden:
    entry   a1, 32
    bnei    a4, 1, .Lb_525dc5
    l8ui    a5, a3, 0
    bnez.n  a5, .Lb_525dc5
    movi.n  a2, 1
    retw.n
    .byte 0, 0    # 2 zero bytes, never executed
.Lb_525dc5:
    l8ui    a7, a2, 0
    movi.n  a2, 0
    bne     a7, a4, .Lb_525dee
    beqz.n  a7, .Lb_525de0
    movi.n  a2, 0
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopnez a7, .Lb_525ddd
    .end transform
    l8ui    a8, a3, 0
    addi.n  a3, a3, 1
    bnez.n  a8, .Lb_525de2
    addi.n  a2, a2, 1
.Lb_525ddd:
    j       .Lb_525de2
.Lb_525de0:
    movi.n  a2, 0
.Lb_525de2:
    sub     a10, a7, a2
    movi.n  a9, 1
    movi.n  a2, 0
    moveqz  a2, a9, a10
    retw.n
.Lb_525dee:
    retw.n
    .size dc_ssid_is_hidden, . - dc_ssid_is_hidden

# ---- dc_beacon_update_pending  (code 0x926380, data view 0x526380, 11 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o526380, "ax", @progbits
    .balign 4
    .global dc_beacon_update_pending
    .type dc_beacon_update_pending, @function
dc_beacon_update_pending:
    entry   a1, 32
    L32R    a2, lit_503ce0
    l32i    a2, a2, 0x3ac
    retw.n
    .size dc_beacon_update_pending, . - dc_beacon_update_pending

# ---- dc_bss_record_init  (code 0x9265f4, data view 0x5265f4, 115 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5265f4, "ax", @progbits
    .balign 4
    .global dc_bss_record_init
    .type dc_bss_record_init, @function
dc_bss_record_init:
    entry   a1, 32
    addi    a11, a4, 16
    movi.n  a12, 6
    L32R    a5, lit_503ce0
    movi    a10, 148
    L32R    a6, lit_5031e8
    add.n   a10, a2, a10
    l32i    a8, a6, 192
    l32i.n  a5, a5, 0
    callx8  a8
    addi.n  a11, a4, 10
    mov.n   a10, a2
    l32i    a8, a6, 192
    movi.n  a12, 6
    callx8  a8
    l8ui    a9, a3, 70
    s8i     a9, a2, 37
    l32i.n  a11, a3, 56
    beqz.n  a11, .Lb_52663e
    l8ui    a10, a11, 0
    bnei    a10, 32, .Lb_52664e
    mov.n   a10, a5
    l8ui    a12, a2, 24
    movi.n  a13, 4
    or      a12, a12, a13
    s8i     a12, a2, 24
    call8   wlan_power_constraint_from_ie
.Lb_52663b:
    s16i    a10, a2, 34
.Lb_52663e:
    mov.n   a10, a5
    addi    a11, a2, 40
    l32i.n  a12, a3, 12
    l32i.n  a13, a3, 16
    movi.n  a14, 15
    call8   ieee80211_setup_rates
    retw.n
.Lb_52664e:
    mov.n   a10, a5
    call8   ccx_parse_dtpc_ie
    L32R    a14, lit_503560
    movi.n  a8, 8
    beq     a10, a14, .Lb_52663e
    l8ui    a15, a2, 24
    or      a15, a15, a8
    s8i     a15, a2, 24
    j       .Lb_52663b
    .size dc_bss_record_init, . - dc_bss_record_init

# ---- dc_bss_record_update  (code 0x926668, data view 0x526668, 374 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o526668, "ax", @progbits
    .balign 4
    .global dc_bss_record_update
    .type dc_bss_record_update, @function
dc_bss_record_update:
    entry   a1, 32
    L32R    a6, lit_5031e8
    L32R    a7, lit_503ce0
    l32i    a8, a6, 88
    l32i.n  a7, a7, 0
    callx8  a8
    l16ui   a9, a3, 46
    s16i    a9, a2, 32
    l16ui   a8, a3, 44
    s32i.n  a10, a2, 28
    s16i    a8, a2, 26
    call8   co_get_cur_channel
    movi.n  a12, 8
    l32i    a8, a6, 192
    s32i.n  a10, a2, 8
    l32i.n  a11, a3, 32
    l32i.n  a9, a3, 36
    movi.n  a10, 1
    movnez  a9, a10, a9
    movnez  a11, a10, a11
    s32i    a11, a2, 132
    s32i    a9, a2, 136
    l32i.n  a11, a3, 4
    addi    a10, a2, 88
    callx8  a8
    l8ui    a10, a2, 24
    movi    a11, 239
    and     a10, a10, a11
    s8i     a10, a2, 24
    l32i    a9, a3, 64
    beqz.n  a9, .Lb_5266c5
    l8ui    a12, a9, 0
    s8i     a12, a2, 36
    j       .Lb_5266de
.Lb_5266c5:
    l32i.n  a9, a2, 8
    l16ui   a9, a9, 4
    extui   a9, a9, 0, 2
    beqi    a9, 2, .Lb_5266d6
    beqi    a9, 1, .Lb_5266d6
    bnei    a9, 3, .Lb_5266de
.Lb_5266d6:
    movi.n  a11, 16
    or      a11, a10, a11
    s8i     a11, a2, 24
.Lb_5266de:
    l32i.n  a12, a3, 32
    beqz.n  a12, .Lb_5266f0
    addi    a10, a2, 56
    addi    a11, a3, 80
    l32i    a8, a6, 192
    movi.n  a12, 26
    callx8  a8
.Lb_5266f0:
    beqz    a5, .Lb_52677f
    mov.n   a10, a7
    mov.n   a11, a4
    mov.n   a12, a3
    call8   ieee80211_rsn_ie_preauth
    L32R    a13, lit_503a38
    l32i.n  a11, a3, 28
    s32i    a10, a2, 144
    l32i    a9, a7, 0x21c
    beqz.n  a11, .Lb_526712
    beqi    a9, 4, .Lb_526754
    beqi    a9, 7, .Lb_526754
    beqi    a9, 5, .Lb_526754
.Lb_526712:
    movi.n  a10, 1
    l32i.n  a11, a3, 24
    movi.n  a14, 1
    mov.n   a12, a11
    movnez  a12, a14, a12
    beqi    a9, 2, .Lb_526728
    beqi    a9, 6, .Lb_526728
    beqi    a9, 3, .Lb_526728
    movi.n  a10, 0
.Lb_526728:
    bany    a10, a12, .Lb_52672e
    j       .Lb_5267d9
.Lb_52672e:
    l8ui    a12, a11, 1
    movi.n  a15, 32
    addi.n  a12, a12, 2
    bgeu    a15, a12, .Lb_526746
    memw
    addmi   a14, a13, 0x300
    addi    a14, a14, 49
    l32i.n  a14, a14, 0
    memw
.Lb_526746:
    l32i    a8, a6, 192
    addi    a10, a2, 98
    callx8  a8
    l32i.n  a9, a3, 24
    j       .Lb_526777
.Lb_526754:
    l8ui    a12, a11, 1
    movi.n  a9, 32
    addi.n  a12, a12, 2
    bgeu    a9, a12, .Lb_52676c
    memw
    addmi   a14, a13, 0x200
    addi    a14, a14, 125
    l32i.n  a14, a14, 52
    memw
.Lb_52676c:
    l32i    a8, a6, 192
    addi    a10, a2, 98
    callx8  a8
    l32i.n  a9, a3, 28
.Lb_526777:
    l8ui    a9, a9, 1
    addi.n  a9, a9, 2
.Lb_52677c:
    s8i     a9, a2, 97
.Lb_52677f:
    l32i.n  a12, a3, 20
    beqz.n  a12, .Lb_526796
    l8ui    a11, a12, 1
    bltui   a11, 7, .Lb_526796
    addi.n  a10, a12, 2
    movi    a11, 140
    l32i    a8, a6, 0x214
    add.n   a11, a2, a11
    callx8  a8
.Lb_526796:
    call8   cm_get_cur_bss
    bne     a10, a2, .Lb_5267d7
    l16ui   a14, a3, 44
    l16ui   a13, a2, 26
    xor     a13, a13, a14
    bbci    a13, 8, .Lb_5267d7
    call8   co_get_cur_channel
    l16ui   a15, a10, 4
    extui   a15, a15, 0, 2
    bnez.n  a15, .Lb_5267d7
    L32R    a8, lit_503ce0
    l32i    a8, a8, 0x3cc
    beqz.n  a8, .Lb_5267ca
    L32R    a10, lit_50348c
    L32R    a9, lit_503df8
    memw
    l32i    a9, a9, 100
    memw
.Lb_5267ca:
    movi.n  a10, 2
    L32R    a12, lit_503ce0
    movi.n  a11, 1
    s32i    a11, a12, 0x3cc
    call8   pm_set_my_beacon_policy
.Lb_5267d7:
    retw.n
.Lb_5267d9:
    movi.n  a9, 0
    j       .Lb_52677c
    .size dc_bss_record_update, . - dc_bss_record_update

# ---- dc_country_ie_note  (code 0x9267e0, data view 0x5267e0, 31 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5267e0, "ax", @progbits
    .balign 4
    .global dc_country_ie_note
    .type dc_country_ie_note, @function
dc_country_ie_note:
    entry   a1, 32
    L32R    a8, lit_503ce0
    l32i    a8, a8, 0x32c
    bnei    a8, 1, .Lb_5267fd
    beqz.n  a2, .Lb_5267fd
    l8ui    a9, a2, 1
    bltui   a9, 6, .Lb_5267fd
    mov.n   a10, a2
    mov.n   a11, a3
    call8   dc_country_ie_vote
    retw.n
.Lb_5267fd:
    retw.n
    .size dc_country_ie_note, . - dc_country_ie_note

# ---- dc_country_ie_vote  (code 0x926800, data view 0x526800, 106 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o526800, "ax", @progbits
    .balign 4
    .global dc_country_ie_vote
    .type dc_country_ie_vote, @function
dc_country_ie_vote:
    entry   a1, 48
    L32R    a4, lit_5031e8
    addi.n  a10, a2, 2
    l32i    a8, a4, 0x214
    mov.n   a11, a1
    callx8  a8
    bnez    a10, .Lb_526868
    l32i.n  a12, a1, 0
    movi.n  a10, 0
    L32R    a14, lit_503ce0
    movi.n  a9, 4
    mov.n   a13, a14
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a9, .Lb_526840
    .end transform
    l32i    a11, a13, 0x330
    bne     a11, a12, .Lb_526832
    l32i    a9, a13, 0x334
    add.n   a9, a9, a3
.Lb_52682c:
    s32i    a9, a13, 0x334
    j       .Lb_526840
.Lb_526832:
    bnez.n  a11, .Lb_52683c
    s32i    a12, a13, 0x330
    mov.n   a9, a3
    j       .Lb_52682c
.Lb_52683c:
    addi.n  a10, a10, 1
    addi.n  a13, a13, 8
.Lb_526840:
    bgei    a10, 4, .Lb_526868
    l32i    a11, a14, 0x354
    addx8   a13, a10, a14
    l32i    a12, a13, 0x334
    bge     a11, a12, .Lb_526868
    mov.n   a11, a2
    movi.n  a12, 17
    l32i    a10, a13, 0x330
    l32i    a8, a4, 192
    s32i    a10, a14, 0x350
    L32R    a10, lit_503dfc
    l32i    a9, a13, 0x334
    s32i    a9, a14, 0x354
    callx8  a8
.Lb_526868:
    retw.n
    .size dc_country_ie_vote, . - dc_country_ie_vote

# ---- dc_country_apply_after_search  (code 0x92686c, data view 0x52686c, 77 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52686c, "ax", @progbits
    .balign 4
    .global dc_country_apply_after_search
    .type dc_country_apply_after_search, @function
dc_country_apply_after_search:
    entry   a1, 32
    L32R    a2, lit_503ce0
    l32i    a8, a2, 0x32c
    l32i.n  a11, a2, 0
    bnei    a8, 1, .Lb_5268b7
    l32i    a3, a2, 0x350
    l32i    a10, a2, 0x358
    beqz.n  a3, .Lb_52689e
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x238
    callx8  a8
    bnez.n  a10, .Lb_526893
    l32i    a9, a2, 0x358
    beq     a9, a3, .Lb_5268af
.Lb_526893:
    mov.n   a10, a3
    l32i    a11, a2, 0x398
    call8   dc_set_reg_domain
    j       .Lb_5268af
.Lb_52689e:
    addmi   a12, a11, 0x1100
    l32i    a12, a12, 200
    beq     a10, a12, .Lb_5268af
    mov.n   a10, a12
    l32i    a11, a2, 0x398
    call8   dc_set_reg_domain
.Lb_5268af:
    call8   dc_country_votes_reset
    movi.n  a13, 0
    s32i    a13, a2, 0x32c
.Lb_5268b7:
    retw.n
    .size dc_country_apply_after_search, . - dc_country_apply_after_search

# ---- dc_country_votes_reset  (code 0x9268bc, data view 0x5268bc, 32 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5268bc, "ax", @progbits
    .balign 4
    .global dc_country_votes_reset
    .type dc_country_votes_reset, @function
dc_country_votes_reset:
    entry   a1, 32
    movi.n  a4, 0
    L32R    a5, lit_503ce0
    movi.n  a2, 4
    or      a3, a5, a5
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a2, .Lb_5268d4
    .end transform
    s32i    a4, a3, 0x330
    s32i    a4, a3, 0x334
    addi.n  a3, a3, 8
.Lb_5268d4:
    s32i    a4, a5, 0x350
    s32i    a4, a5, 0x354
    retw.n
    .size dc_country_votes_reset, . - dc_country_votes_reset

# ---- dc_set_reg_domain  (code 0x9268dc, data view 0x5268dc, 821 bytes)  found by: call
#      module -; name confidence medium; str:Reg Code: 0x%x|Country: %s; callers=3
    .section .text.o5268dc, "ax", @progbits
    .balign 4
    .global dc_set_reg_domain
    .type dc_set_reg_domain, @function
dc_set_reg_domain:
    entry   a1, 80
    L32R    a5, lit_5031e8
    L32R    a10, lit_503ce0
    L32R    a9, lit_5038dc
    l32i.n  a4, a10, 0
    bnez.n  a2, .Lb_526910
    movi.n  a6, 1
    mov.n   a10, a1
    l32i    a8, a5, 0x220
    addi.n  a11, a1, 2
    callx8  a8
    movi.n  a11, 0
    movi.n  a12, 42
    l32i    a8, a5, 188
    addmi   a9, a4, 0x1100
    mov.n   a2, a10
    s32i    a10, a9, 200
    L32R    a10, lit_503e00
    callx8  a8
    j       .Lb_526931
.Lb_526910:
    L32R    a11, lit_503e04
    l32i.n  a12, a9, 16
    l8ui    a13, a10, 188
    movi.n  a6, 0
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a13, .Lb_526931
    .end transform
    l8ui    a15, a10, 124
    addx2   a15, a15, a15
    addx2   a15, a15, a12
    l16ui   a14, a15, 12
    addi.n  a10, a10, 1
    and     a14, a14, a11
    s16i    a14, a15, 12
.Lb_526931:
    L32R    a4, lit_503e08
    l32i    a8, a4, 136
    movi.n  a7, 0
    beq     a8, a2, .Lb_526946
    l32i    a8, a5, 0x21c
    mov.n   a10, a2
    callx8  a8
    movi.n  a6, 1
.Lb_526946:
    mov.n   a10, a1
    l32i    a8, a5, 0x220
    addi.n  a11, a1, 2
    callx8  a8
    mov.n   a11, a10
    s32i    a10, a4, 136
    beq     a10, a2, .Lb_526966
    L32R    a10, lit_503a48
    L32R    a9, lit_503a4c
    memw
    l32i.n  a9, a9, 52
    memw
.Lb_526966:
    l32i    a8, a5, 0x104
    L32R    a10, lit_503e0c
    callx8  a8
    addi.n  a10, a1, 4
    movi.n  a11, 0
    l32i    a8, a5, 188
    movi.n  a12, 3
    callx8  a8
    addi.n  a11, a1, 4
    l32i    a8, a5, 0x218
    l32i    a10, a4, 136
    callx8  a8
    bnez.n  a10, .Lb_526993
    L32R    a10, lit_503e10
    l32i    a8, a5, 0x104
    addi.n  a11, a1, 4
    callx8  a8
.Lb_526993:
    L32R    a8, lit_50328c
    l32i    a10, a4, 136
    l32i.n  a8, a8, 0
    addi.n  a11, a1, 2
    l32i    a8, a8, 100
    mov.n   a12, a1
    callx8  a8
    l32i    a8, a5, 0x228
    s32i.n  a7, a1, 24
    callx8  a8
    movi.n  a7, 0
    L32R    a9, lit_503dfc
    movi.n  a13, -6
    movi.n  a14, 0
    s32i.n  a14, a1, 32
    s32i.n  a13, a1, 36
    s32i.n  a9, a1, 28
.Lb_5269bc:
    l32i    a8, a5, 0x224
    addi.n  a10, a1, 8
    callx8  a8
    bnez    a10, .Lb_526be9
    l8ui    a10, a1, 10
    movi    a9, 0xffffff00
    bnone   a9, a10, .Lb_5269e1
    memw
    L32R    a11, lit_5034a8
    L32R    a11, lit_5034b4
    L32R    a11, lit_503e14
    l32i.n  a11, a11, 0
    memw
.Lb_5269e1:
    l16ui   a10, a1, 8
    beqz    a6, .Lb_526a70
    l32i.n  a13, a1, 36
    L32R    a11, lit_5038dc
    addi.n  a13, a13, 6
    l32i.n  a11, a11, 16
    s32i.n  a13, a1, 36
    add.n   a13, a13, a11
    s16i    a10, a13, 8
    l8ui    a12, a1, 10
    s16i    a12, a13, 12
    l32i.n  a13, a1, 32
    addi.n  a7, a7, 1
    add.n   a11, a13, a11
    addi.n  a11, a11, 8
    addi.n  a13, a13, 6
    s32i.n  a13, a1, 32
    bbci    a12, 7, .Lb_526a4f
    s32i.n  a11, a1, 16
    l8ui    a10, a4, 158
    movi.n  a12, 19
    addi.n  a10, a10, 2
    extui   a10, a10, 0, 8
    s8i     a10, a4, 158
    srli    a13, a10, 1
    addi.n  a13, a13, -1
    extui   a13, a13, 0, 8
    s32i.n  a13, a1, 20
    bltu    a12, a13, .Lb_526a42
    mov.n   a10, a11
    call8   wlan_freq_to_chan
    l32i.n  a11, a1, 16
    L32R    a14, lit_503e18
    l32i.n  a13, a1, 20
    movi.n  a12, 1
    addx2   a13, a13, a14
    s8i     a10, a13, 127
    s8i     a12, a13, 128
    j       .Lb_526abc
.Lb_526a42:
    movi.n  a15, 1
    addi    a8, a10, -2
    s8i     a8, a4, 158
    s32i.n  a15, a1, 24
    j       .Lb_526abc
.Lb_526a4f:
    l32i.n  a9, a1, 24
    bnez    a9, .Lb_526abc
    l8ui    a12, a4, 158
    L32R    a13, lit_503e18
    srli    a12, a12, 1
    addi.n  a12, a12, -1
    extui   a12, a12, 0, 8
    addx2   a12, a12, a13
    l8ui    a10, a12, 128
    addi.n  a10, a10, 1
    s8i     a10, a12, 128
    j       .Lb_526abc
.Lb_526a70:
    call8   dc_freq_to_chan_index
    L32R    a13, lit_5038dc
    l32i.n  a13, a13, 16
    addx2   a12, a10, a10
    addx2   a12, a12, a13
    addi.n  a11, a12, 8
    movi.n  a13, -8
    bne     a12, a13, .Lb_526a96
    memw
    L32R    a14, lit_503e1c
    L32R    a14, lit_503e20
    L32R    a14, lit_503e24
    l32i.n  a14, a14, 0
    memw
.Lb_526a96:
    l16ui   a8, a1, 8
    l16ui   a15, a12, 8
    beq     a15, a8, .Lb_526ab0
    memw
    L32R    a9, lit_503e1c
    L32R    a9, lit_503e20
    L32R    a9, lit_503e28
    l32i.n  a9, a9, 0
    memw
.Lb_526ab0:
    l16ui   a13, a12, 12
    l8ui    a10, a1, 10
    or      a10, a10, a13
    s16i    a10, a12, 12
.Lb_526abc:
    l8ui    a14, a1, 11
    l16ui   a10, a11, 4
    s8i     a14, a11, 2
    extui   a9, a10, 0, 2
    bnez.n  a9, .Lb_526aeb
    bbci    a10, 6, .Lb_526ad6
    L32R    a15, lit_503e2c
    and     a10, a10, a15
    s16i    a10, a11, 4
.Lb_526ad6:
    beqi    a3, 2, .Lb_526adf
    addi    a8, a3, -4
    bnez    a8, .Lb_526b8e
.Lb_526adf:
    movi    a9, 0x200
    or      a10, a10, a9
    s16i    a10, a11, 4
    j       .Lb_526b8e
.Lb_526aeb:
    beqi    a9, 1, .Lb_526af7
    beqi    a9, 3, .Lb_526af7
    addi    a12, a9, -2
    bnez    a12, .Lb_526b8e
.Lb_526af7:
    addi.n  a13, a3, -1
    beqz    a13, .Lb_526b85
    beqi    a3, 3, .Lb_526b55
    beqi    a3, 2, .Lb_526b55
    beqi    a3, 4, .Lb_526b4d
    beqi    a3, 5, .Lb_526b19
    memw
    L32R    a14, lit_503a58
    L32R    a14, lit_503e30
    l32i.n  a14, a14, 0
    memw
    j       .Lb_526b8e
.Lb_526b19:
    beqi    a9, 1, .Lb_526b1f
    bnei    a9, 3, .Lb_526b27
.Lb_526b1f:
    movi.n  a15, 3
    s8i     a15, a11, 3
    j       .Lb_526b47
.Lb_526b27:
    movi.n  a10, 1
    beqi    a9, 2, .Lb_526b2e
    movi.n  a10, 0
.Lb_526b2e:
    bnez.n  a10, .Lb_526b42
    memw
    L32R    a8, lit_503e1c
    L32R    a8, lit_503e34
    L32R    a8, lit_503e38
    l32i    a8, a8, 100
    memw
.Lb_526b42:
    movi.n  a9, 2
    s8i     a9, a11, 3
.Lb_526b47:
    l16ui   a10, a11, 4
    j       .Lb_526b8e
.Lb_526b4d:
    movi.n  a10, 2
    s8i     a10, a11, 3
    j       .Lb_526b47
.Lb_526b55:
    beqi    a9, 1, .Lb_526b5b
    bnei    a9, 3, .Lb_526b63
.Lb_526b5b:
    movi.n  a12, 1
    s8i     a12, a11, 3
    j       .Lb_526b47
.Lb_526b63:
    movi.n  a10, 1
    beqi    a9, 2, .Lb_526b6a
    movi.n  a10, 0
.Lb_526b6a:
    movi.n  a14, 2
    bnez.n  a10, .Lb_526b7f
    memw
    L32R    a13, lit_503e1c
    L32R    a13, lit_503e34
    L32R    a13, lit_503e3c
    l32i.n  a13, a13, 0
    memw
.Lb_526b7f:
    s8i     a14, a11, 3
    j       .Lb_526b47
.Lb_526b85:
    movi    a15, 0x200
    or      a10, a10, a15
    s16i    a10, a11, 4
.Lb_526b8e:
    extui   a8, a10, 9, 2
    bnez    a8, .Lb_526b9d
    movi    a9, 0x100
    or      a9, a10, a9
    s16i    a9, a11, 4
.Lb_526b9d:
    l32i    a10, a4, 128
    s32i    a11, a1, 16
    sub     a10, a10, a2
    bnez    a10, .Lb_5269bc
    l32i    a8, a5, 0x234
    or      a10, a2, a2
    callx8  a8
    bnez.n  a10, .Lb_526bc3
    memw
    L32R    a10, lit_503a58
    L32R    a10, lit_503e40
    l32i    a10, a10, 84
    memw
.Lb_526bc3:
    l32i.n  a10, a1, 16
    call8   wlan_freq_to_chan
    mov.n   a11, a10
    l32i.n  a10, a1, 28
    call8   dc_country_ie_max_power
    l32i.n  a12, a1, 16
    beqz    a10, .Lb_5269bc
    l8ui    a13, a12, 2
    slli    a13, a13, 24
    srai    a13, a13, 24
    blt     a10, a13, .Lb_526be3
    j       .Lb_5269bc
.Lb_526be3:
    s8i     a10, a12, 2
    j       .Lb_5269bc
.Lb_526be9:
    beqz.n  a6, .Lb_526bf6
    L32R    a14, lit_5038dc
    l32i.n  a14, a14, 16
    s32i    a7, a14, 0x188
    call8   dc_chan_list_build_default
.Lb_526bf6:
    l32i    a8, a5, 0x238
    l32i    a10, a4, 136
    callx8  a8
    beqz.n  a10, .Lb_526c06
    movi.n  a10, 1
    s32i    a10, a4, 92
.Lb_526c06:
    l32i    a8, a5, 0x2a8
    l32i    a10, a4, 136
    callx8  a8
    retw.n
    .size dc_set_reg_domain, . - dc_set_reg_domain

# ---- dc_copy_supported_channels_ie  (code 0x926c14, data view 0x526c14, 21 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o526c14, "ax", @progbits
    .balign 4
    .global dc_copy_supported_channels_ie
    .type dc_copy_supported_channels_ie, @function
dc_copy_supported_channels_ie:
    entry   a1, 32
    mov.n   a10, a2
    L32R    a8, lit_5031e8
    L32R    a11, lit_503e00
    l32i    a8, a8, 192
    movi.n  a12, 42
    callx8  a8
    retw.n
    .size dc_copy_supported_channels_ie, . - dc_copy_supported_channels_ie

# ---- dc_country_ie_max_power  (code 0x926c2c, data view 0x526c2c, 49 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o526c2c, "ax", @progbits
    .balign 4
    .global dc_country_ie_max_power
    .type dc_country_ie_max_power, @function
dc_country_ie_max_power:
    entry   a1, 32
    bnez.n  a2, .Lb_526c34
    L32R    a2, lit_503dfc
.Lb_526c34:
    l8ui    a6, a2, 1
    blti    a6, 6, .Lb_526c59
.Lb_526c3a:
    addi    a6, a6, -3
    bltui   a6, 3, .Lb_526c59
    l8ui    a7, a2, 5
    bltu    a3, a7, .Lb_526c3a
    l8ui    a4, a2, 6
    add.n   a4, a4, a7
    bgeu    a3, a4, .Lb_526c3a
    l8ui    a2, a2, 7
    slli    a2, a2, 24
    srai    a2, a2, 24
    retw.n
.Lb_526c59:
    movi.n  a2, 0
    retw.n
    .size dc_country_ie_max_power, . - dc_country_ie_max_power

# ---- dc_set_channel_params  (code 0x926c60, data view 0x526c60, 358 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o526c60, "ax", @progbits
    .balign 4
    .global dc_set_channel_params
    .type dc_set_channel_params, @function
dc_set_channel_params:
    entry   a1, 32
    call8   cm_get_cur_bss
    movi.n  a6, 0
    L32R    a9, lit_503ce0
    L32R    a5, lit_5038dc
    s32i    a2, a9, 0x398
    l32i.n  a5, a5, 16
    s8i     a6, a9, 188
    l32i    a8, a5, 0x188
    beqz    a8, .Lb_526d2f
    L32R    a7, lit_503e44
    movi.n  a15, 0
    add.n   a11, a15, a5
.Lb_526c83:
    addi.n  a14, a11, 8
    l16ui   a12, a11, 12
    addi.n  a15, a15, 6
    and     a12, a12, a7
    s16i    a12, a11, 12
    extui   a9, a12, 0, 2
    bnez.n  a9, .Lb_526ca1
    addi    a13, a2, -2
    beqz    a13, .Lb_526d82
    addi    a8, a2, -4
    beqz    a8, .Lb_526d82
.Lb_526ca1:
    L32R    a5, lit_5038dc
    addi.n  a13, a9, -1
    beqz    a13, .Lb_526d31
    addi    a8, a9, -3
    beqz    a8, .Lb_526d31
    addi    a13, a9, -2
    beqz    a13, .Lb_526d31
.Lb_526cb5:
    l32i.n  a5, a5, 16
.Lb_526cb7:
    beqz.n  a4, .Lb_526cde
    movi.n  a12, 0
    beqz.n  a4, .Lb_526ccf
    mov.n   a11, a3
    l16ui   a13, a14, 0
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopnez a4, .Lb_526ccf
    .end transform
    l16ui   a8, a11, 0
    addi.n  a11, a11, 2
    beq     a8, a13, .Lb_526ccf
    addi.n  a12, a12, 1
.Lb_526ccf:
    bltu    a12, a4, .Lb_526cde
    l16ui   a9, a14, 4
    movi    a11, 0x200
    or      a9, a9, a11
    s16i    a9, a14, 4
.Lb_526cde:
    beqz.n  a10, .Lb_526cf4
    l32i.n  a11, a10, 8
    l16ui   a13, a14, 0
    l16ui   a12, a11, 0
    l16ui   a8, a11, 4
    bne     a12, a13, .Lb_526cf4
    and     a8, a8, a7
    s16i    a8, a11, 4
.Lb_526cf4:
    l16ui   a11, a14, 4
    movi    a9, 0x600
    bnone   a9, a11, .Lb_526d09
    L32R    a12, lit_503324
    and     a12, a11, a12
    s16i    a12, a14, 4
    j       .Lb_526d22
.Lb_526d09:
    L32R    a8, lit_503ce0
    movi    a12, 0x100
    or      a12, a11, a12
    s16i    a12, a14, 4
    l8ui    a13, a8, 188
    addi.n  a9, a13, 1
    s8i     a9, a8, 188
    add.n   a13, a13, a8
    s8i     a6, a13, 124
.Lb_526d22:
    add.n   a11, a15, a5
    l32i    a13, a5, 0x188
    addi.n  a6, a6, 1
    bgeu    a6, a13, .Lb_526d2f
    j       .Lb_526c83
.Lb_526d2f:
    retw.n
.Lb_526d31:
    beqi    a2, 1, .Lb_526d76
    beqi    a2, 3, .Lb_526d52
    beqi    a2, 2, .Lb_526d52
    beqi    a2, 4, .Lb_526dae
    beqi    a2, 5, .Lb_526d8e
    memw
    L32R    a8, lit_503e48
    L32R    a8, lit_503e4c
    l32i    a8, a8, 68
    memw
    j       .Lb_526cb5
.Lb_526d52:
    beqi    a9, 1, .Lb_526db6
    beqi    a9, 3, .Lb_526db6
    l8ui    a9, a11, 11
    addi    a9, a9, -2
    beqz    a9, .Lb_526cb5
    memw
    L32R    a11, lit_503a64
    L32R    a11, lit_503e50
    L32R    a11, lit_503e54
    l32i    a11, a11, 100
    memw
    j       .Lb_526cb5
.Lb_526d76:
    movi    a13, 0x200
    or      a13, a12, a13
    s16i    a13, a11, 12
    j       .Lb_526cb5
.Lb_526d82:
    movi    a8, 0x200
    or      a8, a12, a8
    s16i    a8, a11, 12
    j       .Lb_526cb7
.Lb_526d8e:
    beqi    a9, 1, .Lb_526dbe
    beqi    a9, 3, .Lb_526dbe
    l8ui    a9, a11, 11
    addi    a9, a9, -2
    beqz    a9, .Lb_526cb5
    memw
    L32R    a11, lit_503e48
    L32R    a11, lit_503e4c
    l32i.n  a11, a11, 4
    memw
    j       .Lb_526cb5
.Lb_526dae:
    movi.n  a12, 2
    s8i     a12, a11, 11
    j       .Lb_526cb5
.Lb_526db6:
    movi.n  a13, 1
    s8i     a13, a11, 11
    j       .Lb_526cb5
.Lb_526dbe:
    movi.n  a8, 3
    s8i     a8, a11, 11
    j       .Lb_526cb5
    .size dc_set_channel_params, . - dc_set_channel_params

# ---- dc_get_channel_list  (code 0x926dc8, data view 0x526dc8, 43 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o526dc8, "ax", @progbits
    .balign 4
    .global dc_get_channel_list
    .type dc_get_channel_list, @function
dc_get_channel_list:
    entry   a1, 32
    L32R    a5, lit_503ce0
    L32R    a6, lit_5038dc
    l8ui    a4, a5, 188
    l32i.n  a6, a6, 16
    minu    a3, a4, a3
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopnez a3, .Lb_526def
    .end transform
    l8ui    a8, a5, 124
    addi.n  a5, a5, 1
    addx2   a8, a8, a8
    addx2   a8, a8, a6
    l16ui   a8, a8, 8
    s16i    a8, a2, 0
    addi.n  a2, a2, 2
.Lb_526def:
    mov.n   a2, a3
    retw.n
    .size dc_get_channel_list, . - dc_get_channel_list

# ---- dc_send_neighbor_report  (code 0x926df4, data view 0x526df4, 227 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o526df4, "ax", @progbits
    .balign 4
    .global dc_send_neighbor_report
    .type dc_send_neighbor_report, @function
dc_send_neighbor_report:
    entry   a1, 160
    mov.n   a10, a1
    L32R    a4, lit_503ce0
    movi.n  a11, 8
    l32i.n  a4, a4, 0
    call8   ro_get_roam_table
    beqz    a10, .Lb_526e76
    movi.n  a5, 0
    movi.n  a7, 0
    addi    a2, a1, 32
    s32i    a4, a1, 104
    mov.n   a3, a1
    movi.n  a13, 0
    s32i    a13, a1, 108
    addx4   a8, a10, a3
    s32i    a8, a1, 112
.Lb_526e1d:
    l32i    a10, a1, 104
    l32i.n  a4, a3, 0
    movi    a6, 148
    add.n   a6, a4, a6
    mov.n   a11, a6
    call8   wlan_pmkid_lookup
    movi.n  a12, 6
    mov.n   a11, a6
    L32R    a8, lit_5031e8
    mov.n   a6, a10
    l32i    a8, a8, 192
    mov.n   a10, a2
    callx8  a8
    movi.n  a9, 0
    s8i     a9, a2, 6
    l32i    a10, a4, 144
    movi.n  a12, 0
    beqz.n  a10, .Lb_526e50
    movi.n  a12, 1
    movi.n  a11, 1
    s8i     a11, a2, 6
.Lb_526e50:
    beqz.n  a6, .Lb_526e5a
    movi.n  a13, 2
    or      a13, a12, a13
    s8i     a13, a2, 6
.Lb_526e5a:
    mov.n   a10, a4
    call8   ro_bss_score
    bgeu    a7, a10, .Lb_526e67
    s32i    a2, a1, 108
    mov.n   a7, a10
.Lb_526e67:
    addi.n  a5, a5, 1
    addi.n  a2, a2, 7
    l32i    a15, a1, 112
    addi.n  a3, a3, 4
    bne     a3, a15, .Lb_526e1d
    j       .Lb_526e7f
.Lb_526e76:
    movi.n  a7, 0
    movi.n  a5, 0
    movi.n  a8, 0
    s32i    a8, a1, 108
.Lb_526e7f:
    L32R    a6, lit_5031e8
    beqz    a5, .Lb_526ed5
    beqz.n  a7, .Lb_526ec0
    addi    a10, a1, 96
    addi    a11, a1, 32
    l32i    a8, a6, 192
    movi.n  a12, 6
    callx8  a8
    addi    a10, a1, 32
    l32i    a11, a1, 108
    l32i    a8, a6, 192
    movi.n  a12, 6
    callx8  a8
    l32i    a10, a1, 108
    addi    a11, a1, 96
    l32i    a8, a6, 192
    movi.n  a12, 6
    callx8  a8
    l32i    a11, a1, 108
    l8ui    a9, a1, 38
    l8ui    a12, a11, 6
    s8i     a12, a1, 38
    s8i     a9, a11, 6
.Lb_526ec0:
    call8   cm_get_state_flags
    bbci    a10, 0, .Lb_526ed5
    addi    a11, a1, 32
    slli    a10, a5, 24
    l32i    a8, a6, 0x2ac
    srai    a10, a10, 24
    callx8  a8
.Lb_526ed5:
    retw.n
    .size dc_send_neighbor_report, . - dc_send_neighbor_report

# ---- dc_pick_start_channel  (code 0x926ed8, data view 0x526ed8, 168 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o526ed8, "ax", @progbits
    .balign 4
    .global dc_pick_start_channel
    .type dc_pick_start_channel, @function
dc_pick_start_channel:
    entry   a1, 32
    L32R    a7, lit_503e58
    L32R    a6, lit_5038dc
    addi    a5, a7, -124
    bbci    a2, 1, .Lb_526f01
    L32R    a2, lit_503d4c
    l8ui    a2, a2, 128
    movi    a3, 255
    beq     a2, a3, .Lb_526f31
    l32i.n  a3, a6, 16
    addx2   a2, a2, a2
    addx2   a2, a2, a3
    addi.n  a2, a2, 8
    retw.n
    .byte 0, 0    # 2 zero bytes, never executed
.Lb_526f01:
    bbci    a2, 3, .Lb_526f2b
    l8ui    a8, a7, 64
    l32i.n  a6, a6, 16
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopnez a8, .Lb_526f26
    .end transform
    l8ui    a2, a5, 124
    addi.n  a5, a5, 1
    addx2   a2, a2, a2
    addx2   a2, a2, a6
    l16ui   a9, a2, 12
    addi.n  a2, a2, 8
    bbci    a9, 8, .Lb_526f24
    mov.n   a9, a2
    j       .Lb_526f2d
.Lb_526f24:
    nop.n
.Lb_526f26:
    movi.n  a9, 0
    j       .Lb_526f2d
.Lb_526f2b:
    movi.n  a9, 0
.Lb_526f2d:
    mov.n   a2, a9
.Lb_526f2f:
    retw.n
.Lb_526f31:
    l8ui    a2, a7, 64
    l32i.n  a6, a6, 16
    beqz    a2, .Lb_526f7b
    L32R    a10, lit_503e5c
    movi    a8, 0x120
    movi.n  a9, 0
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopnez a2, .Lb_526f78
    .end transform
    l8ui    a2, a5, 124
    addi.n  a5, a5, 1
    addx2   a2, a2, a2
    addx2   a2, a2, a6
    l16ui   a7, a2, 12
    addi.n  a2, a2, 8
    and     a3, a7, a8
    bne     a3, a8, .Lb_526f76
    moveqz  a9, a2, a9
    l16ui   a3, a9, 4
    extui   a4, a7, 0, 2
    extui   a3, a3, 0, 2
    bnez.n  a3, .Lb_526f70
    beqi    a4, 1, .Lb_526f6e
    bnei    a4, 3, .Lb_526f70
.Lb_526f6e:
    mov.n   a9, a2
.Lb_526f70:
    l16ui   a4, a2, 0
    beq     a4, a10, .Lb_526f2f
.Lb_526f76:
    nop.n
.Lb_526f78:
    j       .Lb_526f2d
.Lb_526f7b:
    movi.n  a9, 0
    j       .Lb_526f2d
    .size dc_pick_start_channel, . - dc_pick_start_channel

# ---- dc_goto_ibss_channel  (code 0x926f80, data view 0x526f80, 125 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o526f80, "ax", @progbits
    .balign 4
    .global dc_goto_ibss_channel
    .type dc_goto_ibss_channel, @function
dc_goto_ibss_channel:
    entry   a1, 32
    L32R    a4, lit_503ce0
    l32i.n  a4, a4, 0
    call8   cm_get_state_flags
    bbsi    a10, 0, .Lb_526f98
    movi.n  a10, 8
    call8   dc_pick_start_channel
    mov.n   a3, a10
    j       .Lb_526f9d
.Lb_526f98:
    call8   co_get_cur_channel
    mov.n   a3, a10
.Lb_526f9d:
    bnez.n  a3, .Lb_526fa3
    movi.n  a2, -1
    retw.n
.Lb_526fa3:
    L32R    a9, lit_5037e0
    add.n   a4, a4, a9
    l32i    a10, a4, 0x1cc
    bnez.n  a10, .Lb_526fc0
    l32i    a10, a4, 0x22c
    bnez.n  a10, .Lb_526fc9
    movi.n  a10, 0
    call8   ro_alloc_bss
    s32i    a10, a4, 0x22c
    s32i    a10, a4, 0x1cc
    j       .Lb_526fcc
.Lb_526fc0:
    l32i.n  a11, a10, 8
    bne     a11, a3, .Lb_526fcc
.Lb_526fc5:
    movi.n  a2, 0
    retw.n
.Lb_526fc9:
    s32i    a10, a4, 0x1cc
.Lb_526fcc:
    bnez.n  a10, .Lb_526fe0
    L32R    a14, lit_503e60
    L32R    a13, lit_503e64
    L32R    a12, lit_503e68
    memw
    l32i    a12, a12, 84
    memw
.Lb_526fe0:
    s32i.n  a3, a10, 8
    movi.n  a11, 10
    movi.n  a12, 0
    call8   ro_update_connection_state_metric
    call8   co_cancel_op
    mov.n   a10, a3
    mov.n   a12, a2
    mov.n   a13, a2
    l32i    a14, a4, 0x1cc
    movi.n  a11, 0
    call8   co_start_op
    j       .Lb_526fc5
    .size dc_goto_ibss_channel, . - dc_goto_ibss_channel

# ---- dc_get_tx_power_limit  (code 0x9270ac, data view 0x5270ac, 70 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o5270ac, "ax", @progbits
    .balign 4
    .global dc_get_tx_power_limit
    .type dc_get_tx_power_limit, @function
dc_get_tx_power_limit:
    entry   a1, 32
    L32R    a8, lit_503ce0
    l32i    a8, a8, 0x32c
    mov.n   a4, a2
    bnez.n  a8, .Lb_5270c8
    call8   co_get_cur_channel
    l8ui    a3, a10, 2
    slli    a3, a3, 24
    srai    a3, a3, 24
    j       .Lb_5270d7
.Lb_5270c8:
    call8   co_get_cur_channel
    call8   wlan_freq_to_chan
    mov.n   a11, a10
    movi.n  a10, 0
    call8   dc_country_ie_max_power
    mov.n   a3, a10
.Lb_5270d7:
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 0x140
    movi.n  a10, 0
    callx8  a8
    sub     a2, a3, a4
    extui   a2, a2, 0, 16
    minu    a2, a10, a2
    extui   a2, a2, 0, 16
    retw.n
    .size dc_get_tx_power_limit, . - dc_get_tx_power_limit

# ---- dc_is_dwelling  (code 0x9270f4, data view 0x5270f4, 16 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5270f4, "ax", @progbits
    .balign 4
    .global dc_is_dwelling
    .type dc_is_dwelling, @function
dc_is_dwelling:
    entry   a1, 32
    L32R    a2, lit_503ce0
    l32i    a2, a2, 216
    movi.n  a3, 2
    and     a2, a2, a3
    retw.n
    .size dc_is_dwelling, . - dc_is_dwelling

# ---- ro_sq_auto_thresholds  (code 0x927280, data view 0x527280, 41 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o527280, "ax", @progbits
    .balign 4
    .global ro_sq_auto_thresholds
    .type ro_sq_auto_thresholds, @function
ro_sq_auto_thresholds:
    entry   a1, 32
    L32R    a8, lit_503eb8
    l32i.n  a8, a8, 44
    bbci    a8, 0, .Lb_5272a7
    call8   ro_get_stats
    l8ui    a11, a10, 12
    movi.n  a10, 2
    slli    a13, a11, 6
    slli    a11, a11, 8
    add.n   a12, a11, a13
    extui   a12, a12, 8, 8
    sub     a11, a11, a13
    extui   a11, a11, 8, 8
    call8   ro_sq_set_threshold
.Lb_5272a7:
    retw.n
    .size ro_sq_auto_thresholds, . - ro_sq_auto_thresholds

# ---- ro_sq_set_threshold  (code 0x9272ac, data view 0x5272ac, 169 bytes)  found by: call
#      module -; name confidence low; callers=5
    .section .text.o5272ac, "ax", @progbits
    .balign 4
    .global ro_sq_set_threshold
    .type ro_sq_set_threshold, @function
ro_sq_set_threshold:
    entry   a1, 32
    mov.n   a14, a0
    call0   ro_configure_sq_threshold
    .balign 4, 0                 # CALL0 target alignment (0 zero bytes here)
ro_configure_sq_threshold:
    mov.n   a15, a0
    mov.n   a0, a14
    extui   a15, a15, 30, 2
    slli    a11, a0, 2
    ssai    2
    src     a11, a15, a11
    L32R    a10, lit_503ebc
    L32R    a5, lit_5031e8
    extui   a6, a4, 0, 8
    extui   a7, a3, 0, 8
    slli    a13, a7, 16
    slli    a12, a6, 24
    l32i    a8, a5, 0x1b0
    or      a12, a12, a13
    or      a12, a2, a12
    callx8  a8
    L32R    a10, lit_503ec4
    L32R    a9, lit_503ec0
    l8ui    a3, a10, 127
    bnei    a2, 2, .Lb_5272fd
    s16i    a6, a9, 254
    s16i    a6, a9, 0x10a
    s16i    a7, a9, 0x100
    s16i    a7, a9, 0x10c
    j       .Lb_527309
.Lb_5272fd:
    addx2   a8, a2, a2
    addx4   a8, a8, a9
    s16i    a6, a8, 254
    s16i    a7, a8, 0x100
.Lb_527309:
    l16ui   a13, a10, 128
    l16ui   a11, a10, 118
    l8ui    a8, a10, 139
    l16ui   a14, a10, 130
    maxu    a3, a3, a8
    extui   a3, a3, 0, 8
    l16ui   a10, a10, 116
    bgeu    a14, a11, .Lb_527323
    mov.n   a14, a11
.Lb_527323:
    bgeu    a10, a13, .Lb_527328
    mov.n   a13, a10
.Lb_527328:
    L32R    a10, lit_503ec8
    l32i    a8, a5, 0x1b0
    extui   a4, a13, 0, 8
    slli    a12, a2, 16
    or      a12, a3, a12
    slli    a11, a4, 16
    extui   a2, a14, 0, 8
    or      a11, a2, a11
    callx8  a8
    L32R    a8, lit_50328c
    mov.n   a10, a3
    l32i.n  a8, a8, 0
    mov.n   a11, a2
    l32i.n  a8, a8, 60
    mov.n   a12, a4
    callx8  a8
    retw.n
    .size ro_sq_set_threshold, . - ro_sq_set_threshold

# ---- ro_sq_set_params  (code 0x9273f0, data view 0x5273f0, 196 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o5273f0, "ax", @progbits
    .balign 4
    .global ro_sq_set_params
    .type ro_sq_set_params, @function
ro_sq_set_params:
    entry   a1, 32
    mov.n   a14, a0
    call0   ro_configure_sq_params
    .balign 4, 0                 # CALL0 target alignment (0 zero bytes here)
ro_configure_sq_params:
    mov.n   a15, a0
    mov.n   a0, a14
    extui   a15, a15, 30, 2
    slli    a11, a0, 2
    ssai    2
    src     a11, a15, a11
    L32R    a10, lit_503ed4
    L32R    a8, lit_5031e8
    slli    a13, a2, 24
    extui   a5, a4, 0, 8
    slli    a12, a5, 16
    or      a12, a12, a13
    l32i    a8, a8, 0x1b0
    or      a12, a3, a12
    callx8  a8
    bnei    a2, 2, .Lb_52742d
    movi.n  a10, 0
.Lb_527428:
    movi.n  a11, 1
    j       .Lb_527438
.Lb_52742d:
    beqz.n  a2, .Lb_527434
    addi.n  a8, a2, -1
    beqz    a8, .Lb_5274af
.Lb_527434:
    movi.n  a10, 0
    movi.n  a11, 0
.Lb_527438:
    bltu    a11, a10, .Lb_5274ad
    movi.n  a7, 0
    L32R    a6, lit_503ed8
    addx2   a2, a10, a10
    addi.n  a4, a11, 1
    L32R    a10, lit_503ee0
    addx2   a4, a4, a4
    slli    a2, a2, 2
    add.n   a2, a2, a6
    addx4   a4, a4, a6
    l32i.n  a12, a10, 0
    L32R    a6, lit_503edc
.Lb_527458:
    s8i     a5, a2, 128
    s8i     a3, a2, 121
    srli    a9, a3, 8
    s8i     a9, a2, 122
    srli    a8, a9, 8
    s8i     a8, a2, 123
    srli    a11, a8, 8
    s8i     a11, a2, 124
    beqz.n  a3, .Lb_52748b
    s8i     a9, a2, 126
    s8i     a3, a2, 125
    bnez.n  a12, .Lb_5274a8
    movi.n  a10, 2
    movi.n  a11, 1
    call8   pm_set_my_beacon_policy
    L32R    a10, lit_503ee0
    movi.n  a12, 1
    s32i.n  a12, a10, 0
    j       .Lb_5274a8
.Lb_52748b:
    l32i    a14, a6, 0x1f8
    s8i     a7, a2, 127
    bnez.n  a14, .Lb_5274a8
    l32i    a15, a6, 0x204
    bnez.n  a15, .Lb_5274a8
    beqz.n  a12, .Lb_5274a8
    movi.n  a10, 1
    movi.n  a11, 1
    call8   pm_set_my_beacon_policy
    L32R    a10, lit_503ee0
    movi.n  a12, 0
    s32i.n  a12, a10, 0
.Lb_5274a8:
    addi.n  a2, a2, 12
    bne     a2, a4, .Lb_527458
.Lb_5274ad:
    retw.n
.Lb_5274af:
    movi.n  a10, 1
    j       .Lb_527428
    .size ro_sq_set_params, . - ro_sq_set_params

# ---- ro_sq_disable_threshold  (code 0x9274b4, data view 0x5274b4, 70 bytes)  found by: call
#      module -; name confidence low; callers=4
    .section .text.o5274b4, "ax", @progbits
    .balign 4
    .global ro_sq_disable_threshold
    .type ro_sq_disable_threshold, @function
ro_sq_disable_threshold:
    entry   a1, 32
    mov.n   a9, a0
    call0   ro_disable_sq_threshold
    .balign 4, 0                 # CALL0 target alignment (0 zero bytes here)
ro_disable_sq_threshold:
    mov.n   a10, a0
    mov.n   a0, a9
    extui   a10, a10, 30, 2
    slli    a11, a0, 2
    ssai    2
    src     a11, a10, a11
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x1ac
    L32R    a10, lit_503ee4
    callx8  a8
    L32R    a9, lit_503ed0
    movi.n  a12, 0
    l32i    a11, a9, 0x1fc
    s32i    a12, a9, 0x1f4
    beqz.n  a11, .Lb_5274ea
    l32i    a13, a9, 0x208
    bnez.n  a13, .Lb_5274f8
.Lb_5274ea:
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 128
    L32R    a10, lit_503444
    callx8  a8
.Lb_5274f8:
    retw.n
    .size ro_sq_disable_threshold, . - ro_sq_disable_threshold

# ---- ro_sq_enable_threshold  (code 0x9274fc, data view 0x5274fc, 70 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5274fc, "ax", @progbits
    .balign 4
    .global ro_sq_enable_threshold
    .type ro_sq_enable_threshold, @function
ro_sq_enable_threshold:
    entry   a1, 32
    mov.n   a9, a0
    call0   ro_enable_sq_threshold
    .balign 4, 0                 # CALL0 target alignment (0 zero bytes here)
ro_enable_sq_threshold:
    mov.n   a10, a0
    mov.n   a0, a9
    extui   a10, a10, 30, 2
    slli    a11, a0, 2
    ssai    2
    src     a11, a10, a11
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x1ac
    L32R    a10, lit_503ee8
    callx8  a8
    L32R    a9, lit_503ed0
    movi.n  a12, 1
    l32i    a11, a9, 0x1fc
    s32i    a12, a9, 0x1f4
    beqz.n  a11, .Lb_527532
    l32i    a13, a9, 0x208
    bnez.n  a13, .Lb_527540
.Lb_527532:
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 132
    L32R    a10, lit_503444
    callx8  a8
.Lb_527540:
    retw.n
    .size ro_sq_enable_threshold, . - ro_sq_enable_threshold

# ---- ro_get_stats  (code 0x9275d4, data view 0x5275d4, 35 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o5275d4, "ax", @progbits
    .balign 4
    .global ro_get_stats
    .type ro_get_stats, @function
ro_get_stats:
    entry   a1, 32
    call8   cm_get_cur_bss
    L32R    a3, lit_503ef0
    beqz.n  a10, .Lb_5275e5
    l8ui    a9, a10, 12
    s8i     a9, a3, 127
.Lb_5275e5:
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i.n  a8, a8, 36
    callx8  a8
    s8i     a10, a3, 128
    L32R    a2, lit_503ef4
    retw.n
    .size ro_get_stats, . - ro_get_stats

# ---- ro_clear_stats  (code 0x9275f8, data view 0x5275f8, 21 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o5275f8, "ax", @progbits
    .balign 4
    .global ro_clear_stats
    .type ro_clear_stats, @function
ro_clear_stats:
    entry   a1, 32
    L32R    a10, lit_503ef4
    L32R    a8, lit_5031e8
    movi.n  a11, 0
    l32i    a8, a8, 188
    movi.n  a12, 16
    callx8  a8
    retw.n
    .size ro_clear_stats, . - ro_clear_stats

# ---- ro_ctx_alloc  (code 0x927610, data view 0x527610, 39 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o527610, "ax", @progbits
    .balign 4
    .global ro_ctx_alloc
    .type ro_ctx_alloc, @function
ro_ctx_alloc:
    entry   a1, 32
    movi.n  a11, 0
    movi    a12, 0x600
    L32R    a4, lit_5031e8
    L32R    a3, lit_503eb8
    l32i    a8, a4, 188
    mov.n   a10, a3
    callx8  a8
    mov.n   a10, a2
    L32R    a11, lit_503ef8
    l32i    a8, a4, 192
    movi.n  a12, 0
    callx8  a8
    mov.n   a2, a3
    retw.n
    .size ro_ctx_alloc, . - ro_ctx_alloc

# ---- ro_next_refresh_candidate  (code 0x9277bc, data view 0x5277bc, 89 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o5277bc, "ax", @progbits
    .balign 4
    .global ro_next_refresh_candidate
    .type ro_next_refresh_candidate, @function
ro_next_refresh_candidate:
    entry   a1, 32
    L32R    a6, lit_503f18
    L32R    a8, lit_503f40
    l8ui    a3, a6, 36
    l32i    a8, a8, 0x3a0
    slli    a3, a3, 24
    srai    a3, a3, 24
    bgeu    a3, a8, .Lb_527811
    movi    a10, 0x110
    l8ui    a5, a6, 36
    addi    a9, a6, -108
    slli    a5, a5, 24
    srai    a5, a5, 24
    addx4   a2, a5, a9
.Lb_5277e6:
    l32i    a2, a2, 108
    addi.n  a5, a5, 1
    slli    a5, a5, 24
    srai    a5, a5, 24
    s8i     a5, a9, 144
    l32i.n  a7, a2, 8
    l8ui    a3, a6, 36
    l16ui   a7, a7, 4
    slli    a3, a3, 24
    and     a11, a7, a10
    bne     a11, a10, .Lb_527808
    bbci    a7, 11, .Lb_527813
.Lb_527808:
    addx4   a2, a5, a9
    srai    a3, a3, 24
    bltu    a3, a8, .Lb_5277e6
.Lb_527811:
    movi.n  a2, 0
.Lb_527813:
    retw.n
    .size ro_next_refresh_candidate, . - ro_next_refresh_candidate

# ---- ro_set_host_bias  (code 0x927e18, data view 0x527e18, 25 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o527e18, "ax", @progbits
    .balign 4
    .global ro_set_host_bias
    .type ro_set_host_bias, @function
ro_set_host_bias:
    entry   a1, 32
    s8i     a3, a2, 16
    slli    a8, a3, 24
    srai    a8, a8, 24
    blti    a8, 1, .Lb_527e2f
    mov.n   a10, a2
    movi    a11, 0x200
    call8   cm_handoff_source
.Lb_527e2f:
    retw.n
    .size ro_set_host_bias, . - ro_set_host_bias

# ---- ro_remove_bss  (code 0x927fa8, data view 0x527fa8, 166 bytes)  found by: call
#      module -; name confidence low; callers=6
    .section .text.o527fa8, "ax", @progbits
    .balign 4
    .global ro_remove_bss
    .type ro_remove_bss, @function
ro_remove_bss:
    entry   a1, 32
    movi.n  a4, 0
    L32R    a5, lit_503f40
    L32R    a6, lit_503f78
    l32i    a8, a5, 0x3a0
    mov.n   a3, a6
    mov.n   a10, a8
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopnez a8, .Lb_52804b
    .end transform
    l32i    a9, a3, 0x1fc
    sub     a9, a9, a2
    bnez    a9, .Lb_528047
    mov.n   a15, a0
    or      a1, a1, a1
    call0   ro_remove_bss_from_roam_table
    .balign 4, 0                 # CALL0 target alignment (2 zero bytes)
ro_remove_bss_from_roam_table:
    mov.n   a7, a0
    mov.n   a0, a15
    extui   a7, a7, 30, 2
    slli    a12, a0, 2
    ssai    2
    src     a12, a7, a12
    L32R    a10, lit_503f88
    l8ui    a11, a2, 150
    L32R    a7, lit_5031e8
    l8ui    a14, a2, 153
    l8ui    a13, a2, 152
    slli    a14, a14, 24
    slli    a13, a13, 16
    or      a13, a13, a14
    l8ui    a14, a2, 151
    l32i    a8, a7, 0x1b0
    slli    a14, a14, 8
    or      a11, a11, a14
    or      a11, a11, a13
    callx8  a8
    mov.n   a10, a2
    movi.n  a11, 0
    l32i    a8, a7, 188
    movi    a12, 160
    callx8  a8
    L32R    a10, lit_503f8c
    movi.n  a11, 0
    s8i     a11, a2, 24
    s32i    a11, a3, 0x1fc
    l32i    a9, a10, 0x1fc
    addi.n  a9, a9, -1
    s32i    a9, a10, 0x1fc
    l32i    a10, a5, 0x3a0
.Lb_52802d:
    movi.n  a2, 0
    bgeu    a4, a10, .Lb_528045
    addx4   a3, a4, a6
.Lb_528035:
    addi.n  a4, a4, 1
    l32i    a13, a3, 0x200
    s32i    a13, a3, 0x1fc
    l32i    a12, a5, 0x3a0
    addi.n  a3, a3, 4
    bltu    a4, a12, .Lb_528035
.Lb_528045:
    retw.n
.Lb_528047:
    addi.n  a4, a4, 1
    addi.n  a3, a3, 4
.Lb_52804b:
    j       .Lb_52802d
    .size ro_remove_bss, . - ro_remove_bss
