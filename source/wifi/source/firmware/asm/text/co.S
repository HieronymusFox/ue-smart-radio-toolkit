# co.S - functions of module CO; one section per function (.text.o<stock address>), placed by athwlan.ld

# ---- co_init  (code 0x9248b8, data view 0x5248b8, 55 bytes)  found by: call
#      module CO; name confidence high; dbglog CO_INIT(50)
    .section .text.o5248b8, "ax", @progbits
    .balign 4
    .global co_init
    .type co_init, @function
co_init:
    entry   a1, 32
    L32R    a11, lit_503c88
    movi.n  a12, 0
    L32R    a3, lit_503c80
    L32R    a4, lit_5031e8
    s32i.n  a2, a3, 0
    l32i    a8, a4, 0x140
    addi    a10, a3, 40
    callx8  a8
    movi.n  a11, 1
    movi.n  a9, 0
    movi.n  a10, 50
    s32i.n  a10, a3, 60
    s32i    a9, a3, 68
    L32R    a10, lit_503c8c
    call8   txrx_register_drain_cb
    l32i.n  a11, a3, 60
    l32i    a8, a4, 0x1ac
    L32R    a10, lit_503c90
    callx8  a8
    retw.n
    .size co_init, . - co_init

# ---- co_acquire_lock  (code 0x9248f0, data view 0x5248f0, 54 bytes)  found by: call
#      module CO; name confidence high; emits CO_ACQUIRE_LOCK(priority, cancel callback)
    .section .text.o5248f0, "ax", @progbits
    .balign 4
    .global co_acquire_lock
    .type co_acquire_lock, @function
co_acquire_lock:
    entry   a1, 32
    L32R    a5, lit_503c80
    l32i.n  a8, a5, 24
    l8ui    a9, a5, 28
    beqz.n  a8, .Lb_524907
    bgeu    a2, a9, .Lb_524904
    movi.n  a2, 13
    retw.n
.Lb_524904:
    call8   co_cancel_op
.Lb_524907:
    s32i.n  a4, a5, 36
    s8i     a2, a5, 28
    s32i.n  a3, a5, 32
    mov.n   a11, a2
    mov.n   a12, a3
    L32R    a10, lit_503c94
    L32R    a8, lit_5031e8
    movi.n  a9, 1
    l32i    a8, a8, 0x1b0
    s32i.n  a9, a5, 24
    callx8  a8
    movi.n  a2, 0
    retw.n
    .size co_acquire_lock, . - co_acquire_lock

# ---- co_release_lock  (code 0x924928, data view 0x524928, 55 bytes)  found by: call
#      module CO; name confidence high; clears the lock; tail 524944 emits CO_RELEASE_LOCK
    .section .text.o524928, "ax", @progbits
    .balign 4
    .global co_release_lock
    .type co_release_lock, @function
co_release_lock:
    entry   a1, 32
    L32R    a8, lit_5031e8
    L32R    a12, lit_503c80
    movi.n  a11, 0
    s8i     a11, a12, 28
    s32i.n  a11, a12, 24
    s32i.n  a11, a12, 32
    s32i.n  a11, a12, 36
    mov.n   a9, a0
    call0   .Lgetpc_524944
    .balign 4, 0                 # CALL0 target alignment (3 zero bytes)
.Lgetpc_524944:
    mov.n   a10, a0
    mov.n   a0, a9
    extui   a10, a10, 30, 2
    slli    a11, a0, 2
    ssai    2
    src     a11, a10, a11
    l32i    a8, a8, 0x1ac
    L32R    a10, lit_503c98
    callx8  a8
    retw.n
    .size co_release_lock, . - co_release_lock

# ---- co_start_op  (code 0x924960, data view 0x524960, 321 bytes)  found by: call
#      module CO; name confidence high; (channel, dwell_ms, start_cb, end_cb, arg); CO_START_OP2 when busy; CORRECTS co_start_op2
    .section .text.o524960, "ax", @progbits
    .balign 4
    .global co_start_op
    .type co_start_op, @function
co_start_op:
    entry   a1, 48
    mov.n   a14, a2
    mov.n   a9, a4
    L32R    a2, lit_5031e8
    s32i.n  a14, a1, 4
    L32R    a4, lit_503c80
    s32i.n  a9, a1, 0
    l32i.n  a8, a4, 4
    l32i.n  a7, a4, 0
    beqz.n  a8, .Lb_524998
    l32i.n  a11, a4, 16
    l32i    a8, a2, 0x1ac
    L32R    a10, lit_503c9c
    callx8  a8
    movi.n  a2, 13
    retw.n
.Lb_524986:
    mov.n   a10, a7
    movi.n  a11, 0
    movi.n  a12, 1
    call8   txrx_wait_for_txq_drain
    mov.n   a10, a7
    call8   co_drain_tx_complete_cb
.Lb_524994:
    movi.n  a2, 0
    retw.n
.Lb_524998:
    mov.n   a9, a0
    call0   co_start_op_body
    .balign 4, 0                 # CALL0 target alignment (3 zero bytes)
co_start_op_body:
    mov.n   a10, a0
    mov.n   a0, a9
    extui   a10, a10, 30, 2
    slli    a12, a0, 2
    ssai    2
    src     a12, a10, a12
    L32R    a10, lit_503ca0
    l32i    a8, a2, 0x1b0
    mov.n   a11, a9
    callx8  a8
    s32i.n  a3, a4, 8
    s32i.n  a6, a4, 12
    l32i    a11, a4, 68
    s32i.n  a5, a4, 20
    l32i.n  a12, a1, 4
    l32i.n  a13, a1, 0
    s32i.n  a13, a4, 16
    s32i.n  a12, a4, 4
    L32R    a5, lit_5032e0
    beqz.n  a11, .Lb_5249df
    L32R    a15, lit_503c4c
    L32R    a14, lit_503c50
    memw
    l32i.n  a14, a14, 0
    memw
.Lb_5249df:
    movi.n  a10, 2
    movi.n  a11, 6
    movi.n  a6, 1
    s32i    a6, a4, 68
    call8   pm_set_powermode
    call8   cm_get_home_channel
    mov.n   a3, a10
    l32i    a12, a4, 64
    movi.n  a9, 1
    beqz.n  a12, .Lb_5249fc
    bbsi    a12, 2, .Lb_5249fc
    movi.n  a9, 0
.Lb_5249fc:
    bnez.n  a9, .Lb_524a0c
    memw
    addmi   a8, a5, 0x200
    addi    a8, a8, 125
    l32i.n  a8, a8, 36
    memw
.Lb_524a0c:
    L32R    a10, lit_503ca4
    slli    a11, a12, 16
    l32i    a8, a2, 0x1ac
    movi    a12, 0x101
    or      a11, a11, a12
    callx8  a8
    L32R    a10, lit_503ca4
    l32i    a8, a2, 0x1ac
    l32i    a11, a4, 64
    L32R    a12, lit_503c6c
    or      a11, a11, a6
    s32i    a11, a4, 64
    slli    a11, a11, 16
    or      a11, a11, a12
    callx8  a8
    l32i    a12, a4, 64
    movi.n  a13, 16
    or      a12, a12, a13
    s32i    a12, a4, 64
    call8   cm_get_state_flags
    extui   a14, a10, 0, 1
    beqz    a14, .Lb_524986
    l32i    a15, a4, 72
    sub     a15, a15, a3
    bnez    a15, .Lb_524986
    call8   cm_get_state_flags
    bbci    a10, 0, .Lb_524a65
    l32i    a8, a4, 64
    extui   a8, a8, 2, 1
    bnez    a8, .Lb_524986
.Lb_524a65:
    movi.n  a10, 15
    call8   txrx_pause_data_txq
    L32R    a10, lit_503ca4
    l32i    a8, a2, 0x1ac
    l32i    a11, a4, 64
    L32R    a12, lit_503a90
    slli    a11, a11, 16
    or      a11, a11, a12
    callx8  a8
    l32i.n  a11, a4, 60
    movi.n  a13, 8
    l32i    a12, a4, 64
    mov.n   a10, a7
    or      a12, a12, a13
    s32i    a12, a4, 64
    movi.n  a12, 1
    call8   txrx_wait_for_txq_drain
    addi    a14, a10, -5
    beqz    a14, .Lb_524994
    mov.n   a10, a7
    call8   co_drain_tx_complete_cb
    j       .Lb_524994
    .size co_start_op, . - co_start_op

# ---- co_drain_tx_complete_cb  (code 0x924aa4, data view 0x524aa4, 275 bytes)  found by: call, pointer in data
#      module CO; name confidence high; emits CO_DRAIN_TX_COMPLETE_CB; drain client 1; CORRECTS co_change_state
    .section .text.o524aa4, "ax", @progbits
    .balign 4
    .global co_drain_tx_complete_cb
    .type co_drain_tx_complete_cb, @function
co_drain_tx_complete_cb:
    entry   a1, 32
    L32R    a2, lit_503c80
    l32i.n  a8, a2, 4
    L32R    a3, lit_50327c
    bnez.n  a8, .Lb_524abf
    L32R    a10, lit_5033e4
    L32R    a9, lit_503ca8
    memw
    l32i.n  a9, a9, 0
    memw
.Lb_524abf:
    l32i    a12, a2, 64
    bbsi    a12, 0, .Lb_524ad3
    memw
    addmi   a11, a3, 0x100
    addi    a11, a11, 125
    l32i.n  a11, a11, 4
    memw
.Lb_524ad3:
    L32R    a10, lit_503ca4
    slli    a11, a12, 16
    L32R    a4, lit_5031e8
    movi    a12, 0x100
    l32i    a8, a4, 0x1ac
    or      a11, a11, a12
    callx8  a8
    l32i    a8, a4, 0x1a8
    l32i    a9, a2, 64
    movi.n  a10, -2
    and     a9, a9, a10
    s32i    a9, a2, 64
    L32R    a10, lit_503cac
    callx8  a8
    call8   cm_get_state_flags
    extui   a11, a10, 0, 1
    beqz    a11, .Lb_524bb2
    call8   cm_get_home_channel
    l32i    a12, a2, 72
    sub     a12, a12, a10
    bnez    a12, .Lb_524bb2
    call8   cm_get_state_flags
    l32i    a12, a2, 64
    movi.n  a5, 4
    and     a11, a12, a5
    bbci    a10, 0, .Lb_524b25
    bnone   a12, a5, .Lb_524b25
    j       .Lb_524bb2
.Lb_524b25:
    movi.n  a6, 2
    bbci    a12, 1, .Lb_524b38
    memw
    addmi   a14, a3, 0x200
    addi    a14, a14, 33
    l32i.n  a14, a14, 0
    memw
.Lb_524b38:
    beqz.n  a11, .Lb_524b48
    memw
    addmi   a15, a3, 0x200
    addi    a15, a15, 49
    l32i.n  a15, a15, 0
    memw
.Lb_524b48:
    L32R    a10, lit_503ca4
    slli    a11, a12, 16
    l32i    a8, a4, 0x1ac
    movi    a12, 0x201
    or      a11, a11, a12
    callx8  a8
    movi    a10, 3
    l32i    a13, a2, 64
    movi    a11, 6
    or      a13, a13, a6
    s32i    a13, a2, 64
    call8   pm_set_powermode
    movi    a14, 24
    beq     a10, a14, .Lb_524bb5
    L32R    a10, lit_503ca4
    l32i    a8, a4, 0x1ac
    l32i    a11, a2, 64
    movi    a12, 0x200
    slli    a11, a11, 16
    or      a11, a11, a12
    callx8  a8
    L32R    a10, lit_503ca4
    l32i    a8, a4, 0x1ac
    l32i    a11, a2, 64
    movi.n  a12, -3
    and     a11, a11, a12
    s32i    a11, a2, 64
    movi    a12, 0x401
    slli    a11, a11, 16
    or      a11, a11, a12
    callx8  a8
    l32i    a13, a2, 64
    or      a13, a13, a5
    s32i    a13, a2, 64
    call8   co_change_channel
    retw.n
.Lb_524bb2:
    call8   co_change_channel
.Lb_524bb5:
    retw.n
    .size co_drain_tx_complete_cb, . - co_drain_tx_complete_cb

# ---- co_change_channel  (code 0x924bb8, data view 0x524bb8, 281 bytes)  found by: call
#      module CO; name confidence high; dbglog CO_CHANGE_CHANNEL(freq, dwell)
    .section .text.o524bb8, "ax", @progbits
    .balign 4
    .global co_change_channel
    .type co_change_channel, @function
co_change_channel:
    entry   a1, 48
    L32R    a2, lit_503c80
    movi.n  a7, 0
    l32i.n  a3, a2, 4
    l32i.n  a4, a2, 8
    l32i.n  a6, a2, 12
    l32i.n  a5, a2, 16
    s32i.n  a6, a1, 8
    l32i.n  a6, a2, 0
    call8   cm_get_home_channel
    s32i.n  a10, a1, 12
    s32i.n  a5, a1, 4
    call8   cm_get_state_flags
    bbci    a10, 0, .Lb_524bde
    l32i.n  a8, a1, 12
    bne     a8, a3, .Lb_524be0
.Lb_524bde:
    movi.n  a7, 1
.Lb_524be0:
    L32R    a10, lit_503cb0
    L32R    a5, lit_5031e8
    l16ui   a11, a3, 0
    l32i    a8, a5, 0x1b0
    mov.n   a12, a4
    callx8  a8
    l32i    a11, a2, 72
    beqz.n  a11, .Lb_524c1a
    l16ui   a10, a3, 0
    l16ui   a9, a11, 0
    bne     a9, a10, .Lb_524c1a
    l32i    a11, a6, 0x18c
    beqi    a11, 1, .Lb_524c2f
    mov.n   a10, a6
    mov.n   a11, a3
    mov.n   a12, a7
    call8   txrx_change_channel
    l32i    a8, a5, 0x104
    L32R    a10, lit_503cb4
    callx8  a8
    j       .Lb_524c2c
.Lb_524c1a:
    mov.n   a10, a6
    mov.n   a11, a3
    mov.n   a12, a7
    call8   txrx_change_channel
    l32i    a8, a5, 0x104
    L32R    a10, lit_503cb4
    callx8  a8
.Lb_524c2c:
    s32i    a3, a2, 72
.Lb_524c2f:
    L32R    a10, lit_503ca4
    l32i    a8, a5, 0x1ac
    l32i    a11, a2, 64
    L32R    a12, lit_503438
    slli    a11, a11, 16
    or      a11, a11, a12
    callx8  a8
    l32i    a12, a2, 64
    movi.n  a13, -17
    and     a12, a12, a13
    s32i    a12, a2, 64
    call8   cm_get_state_flags
    l32i.n  a11, a2, 4
    bbci    a10, 0, .Lb_524c75
    l32i.n  a14, a1, 12
    l16ui   a15, a11, 4
    l16ui   a14, a14, 4
    extui   a15, a15, 0, 2
    extui   a14, a14, 0, 2
    beq     a14, a15, .Lb_524c75
    movi.n  a10, 5
    mov.n   a11, a1
    movi.n  a15, 1
    s32i.n  a15, a1, 0
    call8   dc_set_param
    l32i.n  a11, a2, 4
.Lb_524c75:
    beqz    a11, .Lb_524ccf
    bnez.n  a4, .Lb_524c8a
    L32R    a10, lit_503cb8
    movi.n  a11, 0
    l32i    a8, a5, 188
    movi.n  a12, 20
    callx8  a8
    j       .Lb_524ca1
.Lb_524c8a:
    L32R    a3, lit_503cbc
    l32i    a8, a5, 0x138
    mov.n   a10, a3
    callx8  a8
    mov.n   a10, a3
    mov.n   a11, a4
    l32i    a8, a5, 0x134
    movi.n  a12, 0
    callx8  a8
.Lb_524ca1:
    l32i.n  a9, a1, 4
    beqz.n  a9, .Lb_524cac
    l32i.n  a10, a1, 8
    movi.n  a11, 0
    callx8  a9
.Lb_524cac:
    l32i    a9, a2, 68
    L32R    a12, lit_5032b0
    beqi    a9, 1, .Lb_524cc3
    L32R    a11, lit_5032b4
    L32R    a10, lit_503cc0
    memw
    l32i.n  a10, a10, 0
    memw
.Lb_524cc3:
    movi.n  a10, 1
    movi.n  a11, 6
    movi.n  a13, 0
    s32i    a13, a2, 68
    call8   pm_set_powermode
.Lb_524ccf:
    retw.n
    .size co_change_channel, . - co_change_channel

# ---- co_change_channel_cb  (code 0x924cd4, data view 0x524cd4, 257 bytes)  found by: call
#      module CO; name confidence high; called by pm_tx_complete_cb for module bit 6; emits id 6 with the status; CORRECTS co_change_state
    .section .text.o524cd4, "ax", @progbits
    .balign 4
    .global co_change_channel_cb
    .type co_change_channel_cb, @function
co_change_channel_cb:
    entry   a1, 32
    L32R    a3, lit_503c80
    l32i.n  a8, a3, 4
    L32R    a4, lit_503604
    bnez.n  a8, .Lb_524cec
    L32R    a9, lit_503cc4
    memw
    l32i.n  a9, a9, 4
    memw
.Lb_524cec:
    l32i    a12, a3, 64
    bbsi    a12, 1, .Lb_524cfe
    memw
    addi    a10, a4, 125
    l32i    a10, a10, 20
    memw
.Lb_524cfe:
    L32R    a10, lit_503ca4
    slli    a11, a12, 16
    L32R    a5, lit_5031e8
    movi    a12, 0x200
    l32i    a8, a5, 0x1ac
    or      a11, a11, a12
    callx8  a8
    or      a11, a2, a2
    l32i    a8, a5, 0x1ac
    l32i    a9, a3, 64
    movi    a10, -3
    and     a9, a9, a10
    s32i    a9, a3, 64
    L32R    a10, lit_503cc8
    callx8  a8
    movi.n  a6, 4
    beqz    a2, .Lb_524db2
    call8   cm_get_state_flags
    extui   a11, a10, 2, 1
    bnez    a11, .Lb_524db2
    movi.n  a10, 4
    movi.n  a11, 6
    call8   pm_set_powermode
    L32R    a10, lit_503ca4
    l32i    a8, a5, 0x1ac
    l32i    a11, a3, 64
    L32R    a12, lit_503438
    slli    a11, a11, 16
    or      a11, a11, a12
    callx8  a8
    l32i    a12, a3, 68
    l32i    a13, a3, 64
    movi.n  a14, -17
    and     a13, a13, a14
    s32i    a13, a3, 64
    beqi    a12, 1, .Lb_524d74
    memw
    addmi   a15, a4, 0x100
    addi    a15, a15, 65
    l32i.n  a15, a15, 0
    memw
.Lb_524d74:
    movi.n  a10, 1
    movi.n  a11, 6
    movi.n  a8, 0
    s32i    a8, a3, 68
    call8   pm_set_powermode
    l32i    a9, a3, 64
    bbci    a9, 3, .Lb_524dab
    movi.n  a10, 15
    call8   txrx_resume_data_txq
    L32R    a10, lit_503ca4
    l32i    a8, a5, 0x1ac
    l32i    a11, a3, 64
    L32R    a12, lit_50329c
    slli    a11, a11, 16
    or      a11, a11, a12
    callx8  a8
    l32i    a12, a3, 64
    movi.n  a13, -9
    and     a12, a12, a13
    s32i    a12, a3, 64
.Lb_524dab:
    movi.n  a10, 18
    call8   co_op_end
    retw.n
.Lb_524db2:
    L32R    a10, lit_503ca4
    l32i    a8, a5, 0x1ac
    l32i    a11, a3, 64
    movi    a12, 0x401
    slli    a11, a11, 16
    or      a11, a11, a12
    callx8  a8
    l32i    a12, a3, 64
    or      a12, a12, a6
    s32i    a12, a3, 64
    call8   co_change_channel
    retw.n
    .size co_change_channel_cb, . - co_change_channel_cb

# ---- co_return_to_home  (code 0x924dd8, data view 0x524dd8, 247 bytes)  found by: call
#      module CO; name confidence high; entry used by dc_stop_search and ro; CO_RETURN_TO_HOME_CHANNEL in trace
    .section .text.o524dd8, "ax", @progbits
    .balign 4
    .global co_return_to_home
    .type co_return_to_home, @function
co_return_to_home:
    entry   a1, 48
    L32R    a2, lit_503c80
    l32i.n  a4, a2, 0
    call8   cm_get_state_flags
    extui   a8, a10, 0, 1
    beqz    a8, .Lb_524ecd
    call8   cm_get_home_channel
    mov.n   a3, a10
    L32R    a5, lit_503604
    bnez.n  a10, .Lb_524e02
    L32R    a11, lit_503b84
    L32R    a10, lit_503b88
    memw
    l32i    a10, a10, 68
    memw
.Lb_524e02:
    L32R    a10, lit_503ccc
    movi.n  a9, 1
    mov.n   a13, a0
    or      a1, a1, a1
    call0   co_return_to_home_body
    .balign 4, 0                 # CALL0 target alignment (1 zero bytes)
co_return_to_home_body:
    mov.n   a14, a0
    mov.n   a0, a13
    extui   a14, a14, 30, 2
    slli    a11, a0, 2
    ssai    2
    src     a11, a14, a11
    l32i    a12, a2, 72
    L32R    a6, lit_5031e8
    sub     a12, a12, a3
    l32i    a8, a6, 0x1b0
    movnez  a12, a9, a12
    callx8  a8
    l32i    a15, a2, 72
    l32i.n  a8, a2, 4
    beq     a15, a3, .Lb_524e57
    beqz.n  a8, .Lb_524e4a
    memw
    addmi   a9, a5, 0x300
    addi    a9, a9, 17
    l32i.n  a9, a9, 0
    memw
.Lb_524e4a:
    mov.n   a10, a3
    movi.n  a11, 0
    movi.n  a12, 0
    movi.n  a13, 0
    movi.n  a14, 0
    call8   co_start_op
.Lb_524e57:
    l32i    a9, a2, 64
    bbci    a9, 2, .Lb_524e84
    movi.n  a10, 4
    movi.n  a11, 6
    call8   pm_set_powermode
    L32R    a10, lit_503ca4
    l32i    a8, a6, 0x1ac
    l32i    a11, a2, 64
    movi    a12, 0x400
    slli    a11, a11, 16
    or      a11, a11, a12
    callx8  a8
    l32i    a9, a2, 64
    movi.n  a10, -5
    and     a9, a9, a10
    s32i    a9, a2, 64
.Lb_524e84:
    bbci    a9, 3, .Lb_524eac
    movi.n  a10, 15
    call8   txrx_resume_data_txq
    L32R    a10, lit_503ca4
    l32i    a8, a6, 0x1ac
    l32i    a11, a2, 64
    L32R    a12, lit_50329c
    slli    a11, a11, 16
    or      a11, a11, a12
    callx8  a8
    l32i    a12, a2, 64
    movi.n  a13, -9
    and     a12, a12, a13
    s32i    a12, a2, 64
.Lb_524eac:
    movi.n  a10, 5
    mov.n   a11, a1
    call8   dc_get_param
    l32i.n  a2, a1, 0
    call8   cm_get_cur_bss
    mov.n   a11, a10
    mov.n   a12, a2
    mov.n   a10, a4
    call8   wlan_home_channel_resync
    beqz.n  a2, .Lb_524ecd
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i.n  a8, a8, 56
    callx8  a8
.Lb_524ecd:
    retw.n
    .size co_return_to_home, . - co_return_to_home

# ---- co_finish_op_timeout  (code 0x924ed0, data view 0x524ed0, 20 bytes)  found by: pointer in data
#      module CO; name confidence high; callback of timer 0x510490
    .section .text.o524ed0, "ax", @progbits
    .balign 4
    .global co_finish_op_timeout
    .type co_finish_op_timeout, @function
co_finish_op_timeout:
    entry   a1, 32
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x1a8
    L32R    a10, lit_503cd0
    callx8  a8
    call8   co_end_op_if_active
    retw.n
    .size co_finish_op_timeout, . - co_finish_op_timeout

# ---- co_end_op_if_active  (code 0x924ee4, data view 0x524ee4, 17 bytes)  found by: call
#      module CO; name confidence high; co_op_end(0) when an operation is active; CORRECTS w_co_op_end
    .section .text.o524ee4, "ax", @progbits
    .balign 4
    .global co_end_op_if_active
    .type co_end_op_if_active, @function
co_end_op_if_active:
    entry   a1, 32
    L32R    a8, lit_503c80
    l32i.n  a8, a8, 4
    beqz.n  a8, .Lb_524ef3
    movi.n  a10, 0
    call8   co_op_end
.Lb_524ef3:
    retw.n
    .size co_end_op_if_active, . - co_end_op_if_active

# ---- co_op_end  (code 0x924ef8, data view 0x524ef8, 49 bytes)  found by: call
#      module CO; name confidence high; dbglog CO_OP_END(status, end callback)
    .section .text.o524ef8, "ax", @progbits
    .balign 4
    .global co_op_end
    .type co_op_end, @function
co_op_end:
    entry   a1, 32
    movi.n  a11, 0
    movi.n  a12, 20
    L32R    a10, lit_503c80
    L32R    a5, lit_5031e8
    l32i.n  a4, a10, 12
    l32i.n  a3, a10, 20
    l32i    a8, a5, 188
    addi.n  a10, a10, 4
    callx8  a8
    L32R    a10, lit_503cd4
    mov.n   a11, a2
    l32i    a8, a5, 0x1b0
    mov.n   a12, a3
    callx8  a8
    beqz.n  a3, .Lb_524f27
    mov.n   a10, a4
    mov.n   a11, a2
    callx8  a3
.Lb_524f27:
    retw.n
    .size co_op_end, . - co_op_end

# ---- co_cancel_op  (code 0x924f2c, data view 0x524f2c, 252 bytes)  found by: call
#      module CO; name confidence high; emits CO_CANCEL_OP; CORRECTS co_change_state
    .section .text.o524f2c, "ax", @progbits
    .balign 4
    .global co_cancel_op
    .type co_cancel_op, @function
co_cancel_op:
    entry   a1, 32
    L32R    a2, lit_503c80
    l32i.n  a3, a2, 32
    l32i.n  a8, a2, 4
    l32i.n  a5, a2, 0
    beqz    a8, .Lb_52501d
    L32R    a10, lit_503cd8
    movi.n  a12, 2
    l32i    a11, a2, 64
    L32R    a4, lit_5031e8
    and     a12, a11, a12
    l32i    a8, a4, 0x1b0
    extui   a11, a11, 0, 1
    callx8  a8
    l32i    a8, a4, 0x138
    L32R    a10, lit_503cbc
    callx8  a8
    l32i    a9, a2, 64
    bbci    a9, 0, .Lb_524f8a
    mov.n   a10, a5
    movi.n  a11, 0
    movi.n  a12, 1
    call8   txrx_wait_for_txq_drain
    L32R    a10, lit_503ca4
    l32i    a8, a4, 0x1ac
    l32i    a11, a2, 64
    movi    a12, 0x100
    slli    a11, a11, 16
    or      a11, a11, a12
    callx8  a8
    l32i    a12, a2, 64
    movi.n  a13, -2
    and     a12, a12, a13
    s32i    a12, a2, 64
.Lb_524f8a:
    call8   cm_get_state_flags
    L32R    a5, lit_5036c8
    l32i    a12, a2, 64
    bbci    a10, 0, .Lb_524fd7
    bbci    a12, 1, .Lb_524fd7
    call8   cm_get_home_channel
    l32i    a15, a2, 72
    beq     a15, a10, .Lb_524fb0
    memw
    addmi   a8, a5, 0x100
    addi    a8, a8, 49
    l32i.n  a8, a8, 0
    memw
.Lb_524fb0:
    movi.n  a10, 4
    movi.n  a11, 6
    call8   pm_set_powermode
    L32R    a10, lit_503ca4
    l32i    a8, a4, 0x1ac
    l32i    a11, a2, 64
    movi    a12, 0x200
    slli    a11, a11, 16
    or      a11, a11, a12
    callx8  a8
    l32i    a12, a2, 64
    movi.n  a13, -3
    and     a12, a12, a13
    s32i    a12, a2, 64
.Lb_524fd7:
    bbci    a12, 4, .Lb_525018
    L32R    a10, lit_503ca4
    L32R    a13, lit_503438
    slli    a11, a12, 16
    l32i    a8, a4, 0x1ac
    or      a11, a11, a13
    callx8  a8
    l32i    a14, a2, 68
    l32i    a15, a2, 64
    movi.n  a8, -17
    and     a15, a15, a8
    s32i    a15, a2, 64
    beqi    a14, 1, .Lb_52500c
    memw
    addmi   a9, a5, 0x100
    addi    a9, a9, 125
    l32i    a9, a9, 84
    memw
.Lb_52500c:
    movi.n  a10, 0
    movi.n  a11, 6
    s32i    a10, a2, 68
    movi.n  a10, 1
    call8   pm_set_powermode
.Lb_525018:
    movi.n  a10, 16
    call8   co_op_end
.Lb_52501d:
    beqz.n  a3, .Lb_525026
    l32i.n  a10, a2, 36
    movi.n  a11, 16
    callx8  a3
.Lb_525026:
    retw.n
    .size co_cancel_op, . - co_cancel_op

# ---- co_get_cur_channel  (code 0x925028, data view 0x525028, 11 bytes)  found by: call
#      module CO; name confidence high; returns co[0x48]
    .section .text.o525028, "ax", @progbits
    .balign 4
    .global co_get_cur_channel
    .type co_get_cur_channel, @function
co_get_cur_channel:
    entry   a1, 32
    L32R    a2, lit_503c80
    l32i    a2, a2, 72
    retw.n
    .size co_get_cur_channel, . - co_get_cur_channel

# ---- co_is_changing  (code 0x925034, data view 0x525034, 16 bytes)
#      module CO; name confidence high; co[0x40] & 0x10
    .section .text.o525034, "ax", @progbits
    .balign 4
    .global co_is_changing
    .type co_is_changing, @function
co_is_changing:
    entry   a1, 32
    L32R    a2, lit_503c80
    l32i    a2, a2, 64
    movi.n  a3, 16
    and     a2, a2, a3
    retw.n
    .size co_is_changing, . - co_is_changing

# ---- co_cancel_if_prio1  (code 0x925074, data view 0x525074, 17 bytes)  found by: call
#      module CO; name confidence medium; cancels when the lock priority is 1
    .section .text.o525074, "ax", @progbits
    .balign 4
    .global co_cancel_if_prio1
    .type co_cancel_if_prio1, @function
co_cancel_if_prio1:
    entry   a1, 32
    L32R    a8, lit_503c80
    l8ui    a8, a8, 28
    bnei    a8, 1, .Lb_525083
    call8   co_cancel_op
.Lb_525083:
    retw.n
    .size co_cancel_if_prio1, . - co_cancel_if_prio1
