# btcoex.S - functions of module BTCOEX; one section per function (.text.o<stock address>), placed by athwlan.ld

# ---- btcoex_gpio_isr  (code 0x928fb8, data view 0x528fb8, 1154 bytes)  found by: pointer in data
#      module BTCOEX; name confidence medium; interrupt 6 handler registered in btcoex_init
    .section .text.o528fb8, "ax", @progbits
    .balign 4
    .global btcoex_gpio_isr
    .type btcoex_gpio_isr, @function
btcoex_gpio_isr:
    entry   a1, 48
    L32R    a3, lit_5032a4
    memw
    l32i    a8, a3, 0x21c
    movi.n  a9, 8
    bbsi    a8, 3, .Lb_528fcd
    movi.n  a2, 2
    retw.n
.Lb_528fcd:
    movi.n  a10, 1
    movi.n  a15, 2
    memw
    l32i    a12, a3, 0x234
    movi.n  a13, 0
    srli    a11, a12, 7
    extui   a13, a12, 7, 1
    bbsi    a12, 7, .Lb_528fe9
    bbsi    a11, 1, .Lb_528fe9
.Lb_528fe5:
    movi.n  a2, 1
    retw.n
.Lb_528fe9:
    L32R    a2, lit_503288
    L32R    a6, lit_5031e8
    movi.n  a14, -9
    movi.n  a7, -1
    movi.n  a4, 0
    movi.n  a12, -3
    L32R    a5, lit_504058
    beqz    a13, .Lb_529121
    l32i.n  a13, a5, 0
    l32i    a8, a13, 100
    bbci    a8, 0, .Lb_529033
    l32i    a9, a13, 148
    bnez    a9, .Lb_5290e1
    memw
    s32i    a7, a2, 0x268
    memw
    l32i    a14, a2, 0x268
    memw
    s32i    a10, a2, 0x270
    movi.n  a11, 16
    memw
    l32i    a9, a13, 100
    l32i    a12, a2, 0x270
    or      a9, a9, a11
.Lb_52902b:
    s32i    a9, a13, 100
.Lb_52902e:
    movi.n  a11, 1
    j       .Lb_529035
.Lb_529033:
    mov.n   a11, a4
.Lb_529035:
    l32i    a15, a13, 216
    l32i    a12, a13, 220
    bbci    a15, 7, .Lb_529064
    bbci    a15, 2, .Lb_529084
    l32i    a15, a13, 0x214
    s32i.n  a11, a1, 0
    bnez.n  a15, .Lb_529084
    movi.n  a11, 0
    movi.n  a12, 0
    l32i    a8, a6, 0x134
    movi.n  a9, 32
    movi    a10, 0x1bc
    add.n   a10, a13, a10
    or      a9, a15, a9
    s32i    a9, a13, 0x214
    callx8  a8
    l32i.n  a11, a1, 0
    j       .Lb_52909e
.Lb_529064:
    bbci    a12, 10, .Lb_52909e
    memw
    s32i    a7, a2, 0x278
    memw
    l32i    a14, a2, 0x278
    memw
    s32i    a10, a2, 0x280
    movi.n  a11, 1
    memw
    l32i    a13, a2, 0x280
    j       .Lb_52909e
.Lb_529084:
    memw
    s32i    a7, a2, 0x278
    memw
    l32i    a8, a2, 0x278
    memw
    s32i    a10, a2, 0x280
    movi.n  a11, 1
    memw
    l32i    a15, a2, 0x280
.Lb_52909e:
    memw
    s32i    a4, a3, 0x234
    movi.n  a10, 8
    memw
    l32i    a12, a3, 0x234
    memw
    s32i    a10, a3, 0x224
    addi.n  a15, a11, -1
    memw
    l32i    a9, a3, 0x21c
    bnei    a11, 2, .Lb_5290cc
    memw
    movi    a14, 128
    s32i    a14, a3, 0x234
    memw
    l32i    a13, a3, 0x234
.Lb_5290cc:
    bnez    a15, .Lb_528fe5
    memw
    movi    a9, 0x100
    s32i    a9, a3, 0x234
    memw
    l32i    a8, a3, 0x234
    j       .Lb_528fe5
.Lb_5290e1:
    memw
    s32i    a4, a2, 0x270
    memw
    l32i    a9, a2, 0x270
    memw
    s32i    a4, a2, 0x274
    memw
    l32i    a11, a13, 100
    l32i    a8, a2, 0x274
    extui   a15, a11, 3, 1
    beqz    a15, .Lb_52902e
    memw
    l32i    a8, a2, 0x27c
    movi.n  a15, 19
    bltu    a15, a8, .Lb_52911b
    and     a11, a11, a12
    l32i    a9, a13, 96
    s32i    a11, a13, 100
    addi.n  a9, a9, 1
    s32i    a9, a13, 96
.Lb_52911b:
    and     a9, a11, a14
    j       .Lb_52902b
.Lb_529121:
    extui   a13, a11, 1, 1
    beqz    a13, .Lb_529199
    l32i.n  a13, a5, 0
    l32i.n  a9, a13, 60
    bbci    a9, 6, .Lb_529168
    memw
    s32i    a7, a2, 0x268
    memw
    l32i    a15, a2, 0x268
    memw
    s32i    a10, a2, 0x270
    movi    a11, -65
    memw
    l32i    a15, a13, 216
    l32i.n  a9, a13, 60
    l32i    a14, a2, 0x270
    and     a9, a9, a11
    s32i.n  a9, a13, 60
    bbci    a9, 8, .Lb_52916b
    bbci    a15, 3, .Lb_52916b
    l32i.n  a8, a13, 40
    l32i.n  a11, a13, 20
    addi.n  a8, a8, 1
    addi.n  a11, a11, 1
    s32i.n  a11, a13, 20
    s32i.n  a8, a13, 40
    j       .Lb_52916b
.Lb_529168:
    l32i    a15, a13, 216
.Lb_52916b:
    movi.n  a11, 5
    movi    a14, -129
    bbci    a15, 7, .Lb_52919e
    extui   a9, a15, 2, 1
    beqz    a9, .Lb_529264
    l32i    a15, a13, 0x214
    bnez    a15, .Lb_529264
    movi.n  a12, 0
    l32i    a8, a6, 0x134
    movi    a10, 0x1bc
    movi.n  a11, 64
    or      a11, a15, a11
    add.n   a10, a13, a10
    s32i    a11, a13, 0x214
    movi.n  a11, 0
    callx8  a8
    j       .Lb_5292c3
.Lb_529199:
    mov.n   a11, a4
    j       .Lb_52909e
.Lb_52919e:
    bbci    a9, 7, .Lb_5291c3
    memw
    s32i    a7, a2, 0x268
    memw
    l32i    a15, a2, 0x268
    memw
    s32i    a10, a2, 0x270
    memw
    l32i    a15, a13, 216
    l32i.n  a8, a13, 60
    l32i    a9, a2, 0x270
    and     a8, a8, a14
    s32i.n  a8, a13, 60
.Lb_5291c3:
    bbci    a15, 8, .Lb_529206
    l32i    a10, a13, 200
    l32i    a12, a13, 204
    L32R    a11, lit_50405c
    L32R    a8, lit_50328c
    movi    a9, 0xfffffeff
    l32i.n  a8, a8, 0
    and     a9, a15, a9
    l32i    a8, a8, 184
    s32i    a9, a13, 216
    callx8  a8
    memw
    s32i    a4, a3, 0x22c
    movi.n  a13, 2
    memw
    l32i    a15, a3, 0x22c
    memw
    s32i    a13, a3, 0x210
    movi.n  a10, 1
    movi.n  a12, -3
    movi    a14, -129
    memw
    l32i    a11, a3, 0x210
    l32i.n  a13, a5, 0
.Lb_529206:
    l32i    a11, a13, 100
    extui   a8, a11, 0, 1
    beqz    a8, .Lb_529296
    l32i    a9, a13, 148
    bnez    a9, .Lb_5292c8
    extui   a10, a11, 4, 1
    beqz    a10, .Lb_529353
    memw
    l32i    a8, a2, 0x26c
    movi.n  a15, 34
    bgeu    a15, a8, .Lb_529229
    j       .Lb_529337
.Lb_529229:
    bbsi    a11, 1, .Lb_52925e
    bbsi    a11, 7, .Lb_52925e
    l32i    a10, a13, 112
    l32i    a9, a13, 92
    bltu    a9, a10, .Lb_52925e
    l32i    a8, a6, 0x138
    movi.n  a9, 2
    movi    a7, 0x1a8
    add.n   a10, a13, a7
    or      a9, a11, a9
    s32i    a9, a13, 100
    callx8  a8
    movi.n  a11, 0
    movi.n  a12, 0
    l32i.n  a10, a5, 0
    l32i    a8, a6, 0x134
    add.n   a10, a10, a7
    callx8  a8
    l32i.n  a13, a5, 0
    l32i    a11, a13, 100
.Lb_52925e:
    s32i    a4, a13, 92
    j       .Lb_529353
.Lb_529264:
    memw
    l32i    a10, a2, 0x27c
    memw
    s32i    a4, a2, 0x280
    memw
    l32i    a8, a2, 0x280
    memw
    s32i    a4, a2, 0x284
    memw
    l32i    a12, a13, 64
    l32i    a15, a2, 0x284
    bgeu    a12, a10, .Lb_529291
    l32i    a9, a13, 68
    bgeu    a10, a9, .Lb_529291
    j       .Lb_5293c9
.Lb_529291:
    movi.n  a11, 2
    j       .Lb_52909e
.Lb_529296:
    movi.n  a11, 0
.Lb_529298:
    l32i    a10, a13, 220
    extui   a12, a10, 10, 1
    beqz    a12, .Lb_52909e
    memw
    l32i    a12, a13, 160
    l32i    a14, a2, 0x27c
    extui   a15, a12, 3, 1
    beqz    a15, .Lb_529360
    l32i    a8, a13, 196
    addi.n  a8, a8, 1
    s32i    a8, a13, 196
    bltui   a8, 5, .Lb_529291
    movi.n  a9, -9
    and     a9, a12, a9
    s32i    a9, a13, 160
.Lb_5292c3:
    movi.n  a11, 0
    j       .Lb_52909e
.Lb_5292c8:
    l32i    a14, a13, 116
    addi.n  a14, a14, 1
    s32i    a14, a13, 116
    bltui   a14, 4, .Lb_5292d9
    and     a15, a11, a12
    s32i    a15, a13, 100
.Lb_5292d9:
    memw
    s32i    a4, a2, 0x270
    memw
    l32i    a12, a2, 0x270
    memw
    s32i    a4, a2, 0x274
    movi.n  a11, 0
    memw
    l32i    a8, a13, 96
    l32i    a9, a2, 0x274
    beqz.n  a8, .Lb_529314
    memw
    movi.n  a9, 20
    s32i    a9, a2, 0x268
    movi.n  a15, 5
    memw
    l32i    a8, a2, 0x268
    memw
    s32i    a15, a2, 0x270
    memw
    l32i    a14, a2, 0x270
.Lb_529314:
    memw
    s32i    a7, a2, 0x278
    memw
    l32i    a14, a2, 0x278
    memw
    s32i    a10, a2, 0x280
    movi.n  a11, 8
    memw
    l32i    a9, a13, 100
    l32i    a12, a2, 0x280
    or      a9, a9, a11
    j       .Lb_529358
.Lb_529337:
    l32i    a8, a13, 112
    l32i    a15, a13, 92
    and     a10, a11, a12
    s32i    a10, a13, 100
    mov.n   a11, a10
    addi.n  a15, a15, 1
    s32i    a15, a13, 92
    bltu    a15, a8, .Lb_529353
    and     a11, a10, a14
    s32i    a11, a13, 100
.Lb_529353:
    movi.n  a9, -17
    and     a9, a11, a9
.Lb_529358:
    s32i    a9, a13, 100
    movi.n  a11, 2
    j       .Lb_529298
.Lb_529360:
    addi    a8, a14, -51
    movi.n  a15, 88
    bgeu    a15, a8, .Lb_52936b
    j       .Lb_529291
.Lb_52936b:
    l32i    a9, a13, 216
    extui   a9, a9, 10, 1
    bnez    a9, .Lb_529291
    extui   a14, a12, 2, 1
    bnez    a14, .Lb_529291
    l32i    a9, a13, 244
    addi    a15, a9, -5
    beqz    a15, .Lb_52909e
    addi    a8, a9, -3
    beqz    a8, .Lb_52909e
    extui   a9, a10, 0, 1
    bnez    a9, .Lb_52909e
    extui   a12, a10, 1, 1
    bnez    a12, .Lb_52909e
    l32i    a14, a13, 0x104
    beqz.n  a14, .Lb_5293a0
    l32i    a15, a13, 0x108
    bnez    a15, .Lb_52909e
.Lb_5293a0:
    movi    a7, 0x194
    l32i    a8, a6, 0x138
    add.n   a10, a13, a7
    callx8  a8
    movi.n  a2, 4
    movi.n  a11, 0
    movi.n  a12, 0
    l32i.n  a10, a5, 0
    l32i    a8, a6, 0x134
    add.n   a10, a10, a7
    callx8  a8
    l32i.n  a12, a5, 0
    l32i    a11, a12, 160
    or      a11, a11, a2
    s32i    a11, a12, 160
    j       .Lb_529291
.Lb_5293c9:
    l32i    a10, a13, 216
    and     a10, a10, a14
    s32i    a10, a13, 216
    bbci    a10, 9, .Lb_5293f2
    l8ui    a10, a13, 232
    call8   txrx_resume_hw_txq
    l32i.n  a12, a5, 0
    s32i    a4, a12, 232
    l32i    a12, a12, 0x110
    memw
    s32i    a12, a2, 0x2c4
    memw
    l32i    a11, a2, 0x2c4
    j       .Lb_5292c3
.Lb_5293f2:
    l32i.n  a9, a13, 60
    bbci    a9, 3, .Lb_529409
    movi.n  a11, 0
    movi.n  a12, 0
    movi    a10, 0x1d0
    l32i    a8, a6, 0x134
    add.n   a10, a13, a10
    callx8  a8
    j       .Lb_5292c3
.Lb_529409:
    extui   a12, a10, 1, 1
    beqz    a12, .Lb_5292c3
    extui   a14, a9, 0, 1
    bnez    a14, .Lb_5292c3
    movi.n  a12, 33
    or      a12, a9, a12
    s32i.n  a12, a13, 60
    l32i    a10, a13, 76
    memw
    s32i    a10, a2, 0x278
    memw
    l32i    a8, a2, 0x278
    memw
    s32i    a11, a2, 0x280
    memw
    l32i    a15, a2, 0x280
    j       .Lb_5292c3
    .size btcoex_gpio_isr, . - btcoex_gpio_isr

# ---- btcoex_set_default_weights  (code 0x929594, data view 0x529594, 95 bytes)  found by: call
#      module BTCOEX; name confidence medium; hal slot 0xb8 and GPIO writes
    .section .text.o529594, "ax", @progbits
    .balign 4
    .global btcoex_set_default_weights
    .type btcoex_set_default_weights, @function
btcoex_set_default_weights:
    entry   a1, 32
    movi.n  a3, 2
    L32R    a2, lit_5032a4
    L32R    a13, lit_50328c
    L32R    a14, lit_504058
    l32i.n  a13, a13, 0
    l32i.n  a14, a14, 0
    l32i    a13, a13, 184
    l32i    a8, a14, 0x100
    l32i    a12, a14, 204
    bnei    a8, 3, .Lb_5295d7
    l32i    a10, a14, 200
    L32R    a11, lit_504060
    callx8  a13
    memw
    movi.n  a8, 0
    s32i    a8, a2, 0x22c
    memw
    l32i    a15, a2, 0x22c
    memw
    s32i    a3, a2, 0x210
    memw
    l32i    a14, a2, 0x210
    retw.n
.Lb_5295d7:
    L32R    a10, lit_504064
    movi.n  a11, 0
    callx8  a13
    memw
    s32i    a3, a2, 0x210
    memw
    l32i    a9, a2, 0x22c
    memw
    s32i    a3, a2, 0x208
    retw.n
    .size btcoex_set_default_weights, . - btcoex_set_default_weights

# ---- btcoex_is_busy  (code 0x92b0fc, data view 0x52b0fc, 27 bytes)  found by: call
#      module BTCOEX; name confidence medium; ctx[0xd4] != 0 or ctx[0xd8] bit 3
    .section .text.o52b0fc, "ax", @progbits
    .balign 4
    .global btcoex_is_busy
    .type btcoex_is_busy, @function
btcoex_is_busy:
    entry   a1, 32
    L32R    a2, lit_504058
    l32i.n  a2, a2, 0
    l32i    a3, a2, 212
    bnez.n  a3, .Lb_52b111
    l32i    a3, a2, 216
    movi.n  a2, 0
    bbci    a3, 3, .Lb_52b115
.Lb_52b111:
    movi.n  a2, 1
    retw.n
.Lb_52b115:
    retw.n
    .size btcoex_is_busy, . - btcoex_is_busy

# ---- btcoex_bmiss_gate  (code 0x92b118, data view 0x52b118, 343 bytes)  found by: call
#      module BTCOEX; name confidence low; returns 4 to defer beacon-miss handling
    .section .text.o52b118, "ax", @progbits
    .balign 4
    .global btcoex_bmiss_gate
    .type btcoex_bmiss_gate, @function
btcoex_bmiss_gate:
    entry   a1, 32
    L32R    a7, lit_504058
    l32i.n  a13, a7, 0
    l32i    a8, a13, 0x100
    addi    a8, a8, -3
    bnez    a8, .Lb_52b1fc
    movi.n  a6, 2
    movi.n  a4, 0
    L32R    a15, lit_503438
    L32R    a3, lit_5032a4
    l32i    a14, a13, 220
    L32R    a5, lit_50328c
    extui   a9, a14, 12, 1
    beqz    a9, .Lb_52b200
    beqz    a2, .Lb_52b200
    l32i    a10, a13, 200
    l32i    a12, a13, 204
    L32R    a11, lit_504060
    L32R    a9, lit_503a68
    l32i.n  a8, a5, 0
    and     a9, a14, a9
    l32i    a8, a8, 184
    s32i    a9, a13, 220
    callx8  a8
    memw
    s32i    a4, a3, 0x22c
    memw
    l32i    a11, a3, 0x22c
    memw
    s32i    a6, a3, 0x210
    memw
    l32i    a10, a3, 0x210
    j       .Lb_52b1fc
.Lb_52b177:
    call8   btcoex_clear_bmiss_state
    call8   pm_is_ps_announced
    mov.n   a11, a10
    movi.n  a10, 0
    call8   btcoex_send_pspoll
    bnez    a10, .Lb_52b1fc
    l32i.n  a13, a7, 0
    movi.n  a15, 8
    l32i    a12, a13, 220
    l32i    a14, a13, 0x21c
    or      a12, a12, a15
    s32i    a12, a13, 220
    bnez.n  a14, .Lb_52b1ce
    movi.n  a10, 2
    movi.n  a11, 5
    call8   pm_set_powermode
    l32i.n  a13, a7, 0
    l32i    a11, a13, 220
    movi    a12, 0x100
    or      a11, a11, a12
    s32i    a11, a13, 220
    L32R    a8, lit_503288
    memw
    l32i    a9, a8, 0x2c4
    s32i    a9, a13, 0x110
    movi.n  a10, 1
    or      a9, a9, a10
    memw
    s32i    a9, a8, 0x2c4
    memw
    l32i    a8, a8, 0x2c4
    l32i    a14, a13, 0x21c
.Lb_52b1ce:
    l32i    a10, a13, 200
    l32i    a12, a13, 204
    movi    a11, -171
    l32i.n  a8, a5, 0
    addi.n  a9, a14, 1
    l32i    a8, a8, 184
    s32i    a9, a13, 0x21c
    callx8  a8
    memw
    s32i    a4, a3, 0x22c
    memw
    l32i    a11, a3, 0x22c
    memw
    s32i    a6, a3, 0x210
    memw
    l32i    a10, a3, 0x210
.Lb_52b1fc:
    movi.n  a2, 3
    retw.n
.Lb_52b200:
    l32i    a8, a13, 216
    movi    a12, 0x406
    bnone   a12, a8, .Lb_52b20d
    movi.n  a2, 4
    retw.n
.Lb_52b20d:
    s32i    a4, a13, 0x224
    extui   a11, a14, 0, 1
    bnez    a11, .Lb_52b177
    extui   a12, a14, 1, 1
    bnez    a12, .Lb_52b177
    movi    a9, 0x400
    bbsi    a14, 10, .Lb_52b237
    or      a11, a14, a9
    s32i    a11, a13, 220
    movi    a10, 128
    memw
    s32i    a10, a3, 0x234
    memw
    l32i    a8, a3, 0x234
.Lb_52b237:
    bnez    a2, .Lb_52b1fc
    l32i    a10, a13, 200
    l32i    a12, a13, 204
    movi    a11, -171
    l32i    a9, a13, 220
    l32i.n  a8, a5, 0
    or      a9, a9, a15
    l32i    a8, a8, 184
    s32i    a9, a13, 220
    callx8  a8
    memw
    s32i    a4, a3, 0x22c
    memw
    l32i    a11, a3, 0x22c
    memw
    s32i    a6, a3, 0x210
    memw
    l32i    a10, a3, 0x210
    j       .Lb_52b1fc
    .size btcoex_bmiss_gate, . - btcoex_bmiss_gate

# ---- btcoex_tim_gate  (code 0x92b270, data view 0x52b270, 61 bytes)  found by: call
#      module BTCOEX; name confidence low; returns 4 to defer TIM handling
    .section .text.o52b270, "ax", @progbits
    .balign 4
    .global btcoex_tim_gate
    .type btcoex_tim_gate, @function
btcoex_tim_gate:
    entry   a1, 32
    L32R    a9, lit_504058
    l32i.n  a9, a9, 0
    l32i    a8, a9, 0x100
    movi.n  a2, 3
    bnei    a8, 3, .Lb_52b296
    l32i    a10, a9, 216
    bbci    a10, 1, .Lb_52b298
    l32i    a10, a9, 220
    bbsi    a10, 8, .Lb_52b28f
    call8   btcoex_sco_protect_start
.Lb_52b28f:
    movi.n  a2, 4
    retw.n
.Lb_52b293:
    bbsi    a10, 10, .Lb_52b28f
.Lb_52b296:
    retw.n
.Lb_52b298:
    bbci    a10, 2, .Lb_52b293
    l32i    a11, a9, 220
    bbci    a11, 8, .Lb_52b293
    l32i    a12, a9, 100
    bbci    a12, 1, .Lb_52b28f
    call8   btcoex_a2dp_window_step
    j       .Lb_52b28f
    .size btcoex_tim_gate, . - btcoex_tim_gate

# ---- btcoex_pm_awake_hook  (code 0x92b2b0, data view 0x52b2b0, 95 bytes)  found by: call
#      module BTCOEX; name confidence medium; called by pm_set_powermode on wake
    .section .text.o52b2b0, "ax", @progbits
    .balign 4
    .global btcoex_pm_awake_hook
    .type btcoex_pm_awake_hook, @function
btcoex_pm_awake_hook:
    entry   a1, 32
    L32R    a3, lit_504058
    l32i.n  a2, a3, 0
    l32i    a8, a2, 0x100
    l32i    a2, a2, 0x118
    bnei    a8, 3, .Lb_52b2ff
    call8   cm_get_state_flags
    bbci    a10, 0, .Lb_52b2ff
    l32i    a8, a2, 0x18c
    l32i.n  a10, a3, 0
    bnei    a8, 1, .Lb_52b2ff
    l32i    a11, a10, 244
    beqi    a11, 5, .Lb_52b301
    l32i    a9, a10, 220
    beqi    a11, 3, .Lb_52b304
    bbsi    a9, 0, .Lb_52b304
    bbsi    a9, 1, .Lb_52b304
    movi    a12, 0x400
    bbsi    a9, 10, .Lb_52b2ff
    or      a14, a9, a12
    s32i    a14, a10, 220
    movi    a13, 128
    L32R    a11, lit_5032a4
    memw
    s32i    a13, a11, 0x234
    memw
    l32i    a11, a11, 0x234
.Lb_52b2ff:
    retw.n
.Lb_52b301:
    l32i    a9, a10, 220
.Lb_52b304:
    movi    a15, 0xfffffbff
    and     a15, a9, a15
    s32i    a15, a10, 220
    retw.n
    .size btcoex_pm_awake_hook, . - btcoex_pm_awake_hook

# ---- btcoex_pm_sleep_hook  (code 0x92b310, data view 0x52b310, 103 bytes)  found by: call
#      module BTCOEX; name confidence medium; called by pm_set_powermode on sleep
    .section .text.o52b310, "ax", @progbits
    .balign 4
    .global btcoex_pm_sleep_hook
    .type btcoex_pm_sleep_hook, @function
btcoex_pm_sleep_hook:
    entry   a1, 32
    L32R    a3, lit_504058
    l32i.n  a2, a3, 0
    l32i    a8, a2, 0x100
    l32i    a2, a2, 0x118
    bnei    a8, 3, .Lb_52b36a
    call8   cm_get_state_flags
    bbci    a10, 0, .Lb_52b36a
    l32i    a8, a2, 0x18c
    bnei    a8, 1, .Lb_52b36a
    l32i.n  a10, a3, 0
    l32i    a11, a10, 244
    movi    a12, 0xfffffbff
    beqi    a11, 5, .Lb_52b36c
    l32i    a9, a10, 220
    beqi    a11, 3, .Lb_52b36f
    bbsi    a9, 0, .Lb_52b36f
    bbsi    a9, 1, .Lb_52b36f
    bbci    a9, 10, .Lb_52b36a
    and     a15, a9, a12
    s32i    a15, a10, 220
    movi.n  a13, 0
    L32R    a11, lit_503288
    memw
    s32i    a13, a11, 0x280
    memw
    l32i    a14, a11, 0x280
    memw
    s32i    a13, a11, 0x284
    memw
    l32i    a11, a11, 0x284
.Lb_52b36a:
    retw.n
.Lb_52b36c:
    l32i    a9, a10, 220
.Lb_52b36f:
    and     a8, a9, a12
    s32i    a8, a10, 220
    retw.n
    .size btcoex_pm_sleep_hook, . - btcoex_pm_sleep_hook

# ---- btcoex_scan_gate  (code 0x92b378, data view 0x52b378, 25 bytes)  found by: call
#      module BTCOEX; name confidence low; 2 while ctx[0xd8] bits 1 or 2
    .section .text.o52b378, "ax", @progbits
    .balign 4
    .global btcoex_scan_gate
    .type btcoex_scan_gate, @function
btcoex_scan_gate:
    entry   a1, 32
    L32R    a2, lit_504058
    l32i.n  a2, a2, 0
    l32i    a2, a2, 216
    bbsi    a2, 1, .Lb_52b38d
    bbsi    a2, 2, .Lb_52b38d
    movi.n  a2, 3
    retw.n
.Lb_52b38d:
    movi.n  a2, 2
    retw.n
    .size btcoex_scan_gate, . - btcoex_scan_gate

# ---- btcoex_tx_complete_cb  (code 0x92b394, data view 0x52b394, 528 bytes)  found by: pointer in data
#      module BTCOEX; name confidence medium; transmit-complete client 1
    .section .text.o52b394, "ax", @progbits
    .balign 4
    .global btcoex_tx_complete_cb
    .type btcoex_tx_complete_cb, @function
btcoex_tx_complete_cb:
    entry   a1, 48
    L32R    a3, lit_504058
    movi.n  a5, 0
    l32i.n  a13, a3, 0
    movi.n  a6, 0
    l32i    a11, a13, 212
    s32i.n  a2, a1, 0
    bnez.n  a11, .Lb_52b3b8
    L32R    a10, lit_5034a8
    L32R    a9, lit_5034ac
    L32R    a8, lit_5040f8
    memw
    l32i.n  a8, a8, 0
    memw
.Lb_52b3b8:
    movi    a10, 0x1f8
    addi.n  a11, a11, -1
    L32R    a7, lit_5031e8
    s32i    a11, a13, 212
    l32i    a8, a7, 0x138
    add.n   a10, a13, a10
    callx8  a8
    movi.n  a12, 2
    l32i.n  a13, a3, 0
    movi.n  a11, 0
    l32i    a14, a13, 220
    movi    a2, 0x11c
    bbci    a14, 3, .Lb_52b3f6
    bnez    a4, .Lb_52b47e
    s32i    a11, a13, 0x224
    movi.n  a4, 1
    bbci    a14, 0, .Lb_52b3eb
    extui   a12, a14, 1, 1
    beqz    a12, .Lb_52b4ba
.Lb_52b3eb:
    call8   btcoex_clear_bmiss_state
    l32i.n  a10, a1, 0
    call8   wlan_bcn_resync_request
    j       .Lb_52b4ba
.Lb_52b3f6:
    l32i    a14, a13, 216
    l32i    a9, a13, 224
    and     a15, a14, a12
    bany    a14, a12, .Lb_52b428
    bbsi    a14, 2, .Lb_52b428
    bbsi    a14, 10, .Lb_52b428
    add.n   a10, a13, a2
    l32i    a8, a7, 0x138
    movi.n  a9, 8
    or      a9, a14, a9
    s32i    a9, a13, 216
    callx8  a8
    movi.n  a11, 10
    movi.n  a12, 0
    l32i.n  a10, a3, 0
    l32i    a8, a7, 0x134
    add.n   a10, a10, a2
    callx8  a8
    retw.n
.Lb_52b428:
    beqz    a4, .Lb_52b556
    movi.n  a8, 29
    addi.n  a9, a9, 1
    s32i    a9, a13, 224
    bltu    a8, a9, .Lb_52b438
    j       .Lb_52b4e2
.Lb_52b438:
    L32R    a10, lit_5040fc
    movi.n  a4, 0
    l32i    a8, a7, 0x104
    s32i    a4, a13, 224
    callx8  a8
    L32R    a11, lit_504060
    L32R    a8, lit_50328c
    l32i.n  a12, a3, 0
    l32i.n  a8, a8, 0
    l32i    a10, a12, 200
    l32i    a8, a8, 184
    l32i    a12, a12, 204
    callx8  a8
    memw
    L32R    a9, lit_5032a4
    s32i    a4, a9, 0x22c
    movi.n  a10, 2
    memw
    l32i    a11, a9, 0x22c
    memw
    s32i    a10, a9, 0x210
    memw
    l32i    a9, a9, 0x210
    call8   cm_reconnect
    retw.n
.Lb_52b47e:
    movi.n  a12, 11
    bne     a4, a12, .Lb_52b49e
    mov.n   a4, a11
    l32i    a8, a7, 0x138
    add.n   a10, a13, a2
    callx8  a8
    movi.n  a11, 0
    movi.n  a12, 0
    l32i.n  a10, a3, 0
    l32i    a8, a7, 0x134
    add.n   a10, a10, a2
    callx8  a8
    j       .Lb_52b4ba
.Lb_52b49e:
    l32i    a10, a13, 0x224
    movi.n  a4, 1
    bgeui   a10, 3, .Lb_52b4ba
    addi.n  a11, a10, 1
    s32i    a11, a13, 0x224
    call8   pm_is_ps_announced
    mov.n   a11, a10
    movi.n  a10, 0
    call8   btcoex_send_pspoll
    movi.n  a4, 0
    j       .Lb_52b4ba
.Lb_52b4ba:
    beqz    a4, .Lb_52b554
    l32i    a8, a7, 0x138
    l32i.n  a11, a3, 0
    movi.n  a12, 8
    l32i    a9, a11, 216
    add.n   a10, a11, a2
    or      a9, a9, a12
    s32i    a9, a11, 216
    callx8  a8
    movi.n  a11, 10
    movi.n  a12, 0
    l32i.n  a10, a3, 0
    l32i    a8, a7, 0x134
    add.n   a10, a10, a2
    callx8  a8
    retw.n
.Lb_52b4e2:
    beqz    a15, .Lb_52b56b
    l32i.n  a12, a13, 60
    movi    a14, 0xfffffeff
    and     a12, a12, a14
    s32i.n  a12, a13, 60
.Lb_52b4ef:
    movi.n  a5, 2
.Lb_52b4f1:
    movi.n  a6, 0
    j       .Lb_52b4f9
.Lb_52b4f6:
    call8   btcoex_set_default_weights
.Lb_52b4f9:
    beqz.n  a6, .Lb_52b52f
    movi.n  a4, 0
    mov.n   a11, a6
    L32R    a8, lit_50328c
    l32i.n  a12, a3, 0
    l32i.n  a8, a8, 0
    l32i    a10, a12, 200
    l32i    a8, a8, 184
    l32i    a12, a12, 204
    callx8  a8
    memw
    L32R    a9, lit_5032a4
    s32i    a4, a9, 0x22c
    movi.n  a10, 2
    memw
    l32i    a11, a9, 0x22c
    memw
    s32i    a10, a9, 0x210
    memw
    l32i    a9, a9, 0x210
.Lb_52b52f:
    beqz.n  a5, .Lb_52b554
    l32i    a8, a7, 0x138
    l32i.n  a11, a3, 0
    movi.n  a12, 8
    l32i    a9, a11, 216
    add.n   a10, a11, a2
    or      a9, a9, a12
    s32i    a9, a11, 216
    callx8  a8
    mov.n   a11, a5
    movi.n  a12, 0
    l32i.n  a10, a3, 0
    l32i    a8, a7, 0x134
    add.n   a10, a10, a2
    callx8  a8
.Lb_52b554:
    retw.n
.Lb_52b556:
    s32i    a11, a13, 224
    bbci    a14, 2, .Lb_52b562
    l32i    a5, a13, 124
    j       .Lb_52b4f1
.Lb_52b562:
    bbci    a14, 10, .Lb_52b576
    l32i    a5, a13, 168
    j       .Lb_52b570
.Lb_52b56b:
    bbci    a14, 2, .Lb_52b59b
    movi.n  a5, 3
.Lb_52b570:
    movi    a6, -171
    j       .Lb_52b4f9
.Lb_52b576:
    beqz    a15, .Lb_52b4f9
    l32i.n  a9, a13, 60
    l32i    a5, a13, 80
    bbsi    a9, 3, .Lb_52b570
    l32i    a12, a13, 0x100
    movi    a14, 0x100
    or      a9, a9, a14
    s32i.n  a9, a13, 60
    beqi    a12, 3, .Lb_52b595
    extui   a15, a9, 1, 1
    beqz    a15, .Lb_52b4f6
.Lb_52b595:
    movi    a6, -171
    j       .Lb_52b4f9
.Lb_52b59b:
    extui   a8, a14, 10, 1
    beqz    a8, .Lb_52b4f9
    j       .Lb_52b4ef
    .size btcoex_tx_complete_cb, . - btcoex_tx_complete_cb

# ---- btcoex_rx_data_ind  (code 0x92b5c4, data view 0x52b5c4, 1140 bytes)  found by: call
#      module BTCOEX; name confidence medium; called from 51d14c per unicast data frame
    .section .text.o52b5c4, "ax", @progbits
    .balign 4
    .global btcoex_rx_data_ind
    .type btcoex_rx_data_ind, @function
btcoex_rx_data_ind:
    entry   a1, 64
    L32R    a7, lit_5031e8
    movi.n  a15, -9
    L32R    a6, lit_504058
    mov.n   a14, a5
    mov.n   a11, a3
    mov.n   a9, a2
    L32R    a3, lit_5032a4
    L32R    a2, lit_50328c
    s32i.n  a14, a1, 12
    s32i.n  a11, a1, 8
    s32i.n  a9, a1, 4
    l32i.n  a13, a6, 0
    movi.n  a5, 0
    l32i    a12, a13, 216
    l32i    a8, a13, 220
    l32i    a10, a13, 0x118
    s32i.n  a10, a1, 16
    extui   a8, a8, 3, 1
    and     a12, a12, a15
    s32i.n  a5, a1, 0
    s32i    a12, a13, 216
    beqz    a8, .Lb_52b67c
    movi    a10, 0x11c
    l32i    a8, a7, 0x138
    add.n   a10, a13, a10
    callx8  a8
    L32R    a11, lit_504060
    movi.n  a14, -9
    l32i.n  a13, a6, 0
    l32i.n  a8, a2, 0
    l32i    a10, a13, 200
    l32i    a12, a13, 204
    l32i    a9, a13, 220
    l32i    a8, a8, 184
    and     a9, a9, a14
    s32i    a9, a13, 220
    callx8  a8
    memw
    s32i    a5, a3, 0x22c
    movi.n  a12, 2
    memw
    l32i    a13, a3, 0x22c
    memw
    s32i    a12, a3, 0x210
    memw
    l32i.n  a13, a6, 0
    movi.n  a11, 0
    l32i    a9, a13, 0x21c
    l32i    a10, a3, 0x210
    addi.n  a9, a9, -1
    s32i    a9, a13, 0x21c
    bnez.n  a9, .Lb_52b676
    movi.n  a10, 1
    movi.n  a11, 5
    call8   pm_set_powermode
    l32i.n  a13, a6, 0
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
.Lb_52b676:
    l32i    a12, a13, 216
    s32i    a5, a13, 0x224
.Lb_52b67c:
    extui   a10, a12, 1, 1
    beqz    a10, .Lb_52b6fa
    bbci    a12, 2, .Lb_52b693
    L32R    a9, lit_503e48
    L32R    a8, lit_504100
    memw
    l32i.n  a8, a8, 0
    memw
.Lb_52b693:
    movi    a10, 0x11c
    l32i    a8, a7, 0x138
    add.n   a10, a13, a10
    callx8  a8
    l32i.n  a13, a6, 0
    l32i    a11, a13, 0x100
    movi.n  a2, 0
    addi    a11, a11, -3
    beqz    a11, .Lb_52b883
    movi.n  a10, 0
    mov.n   a11, a1
    call8   btcoex_sco_slot_check
    addi    a12, a10, -2
    beqz    a12, .Lb_52b8d7
    call8   btcoex_set_wlan_window_weights
.Lb_52b6bb:
    l32i.n  a13, a6, 0
    j       .Lb_52b6c3
.Lb_52b6c0:
    L32R    a2, lit_50405c
.Lb_52b6c3:
    beqz.n  a2, .Lb_52b6f4
    L32R    a8, lit_50328c
    mov.n   a11, a2
    l32i.n  a8, a8, 0
    l32i    a10, a13, 200
    l32i    a8, a8, 184
    l32i    a12, a13, 204
    callx8  a8
    memw
    s32i    a5, a3, 0x22c
    movi.n  a10, 2
    memw
    l32i    a11, a3, 0x22c
    memw
    s32i    a10, a3, 0x210
    memw
    l32i    a9, a3, 0x210
    l32i.n  a13, a6, 0
.Lb_52b6f4:
    l32i    a12, a13, 216
    L32R    a2, lit_50328c
.Lb_52b6fa:
    extui   a14, a12, 2, 1
    beqz    a14, .Lb_52b7ca
    movi    a10, 0x11c
    l32i    a8, a7, 0x138
    add.n   a10, a13, a10
    callx8  a8
    l32i.n  a13, a6, 0
    l32i    a11, a13, 216
    bbci    a11, 1, .Lb_52b724
    L32R    a15, lit_503e60
    L32R    a14, lit_504104
    L32R    a12, lit_504108
    memw
    l32i.n  a12, a12, 0
    memw
.Lb_52b724:
    l32i    a10, a13, 200
    l32i.n  a8, a2, 0
    l32i    a12, a13, 204
    l32i    a8, a8, 184
    L32R    a11, lit_504060
    callx8  a8
    memw
    s32i    a5, a3, 0x22c
    movi.n  a13, 2
    memw
    l32i    a14, a3, 0x22c
    memw
    s32i    a13, a3, 0x210
    movi.n  a12, 0
    memw
    l32i.n  a9, a1, 8
    l32i    a11, a3, 0x210
    bnez.n  a9, .Lb_52b774
    movi    a11, 0x130
    l32i.n  a10, a6, 0
    l32i    a8, a7, 0x138
    add.n   a10, a10, a11
    callx8  a8
    movi    a11, 0x1f4
    movi.n  a12, 0
    movi    a13, 0x130
    l32i.n  a10, a6, 0
    l32i    a8, a7, 0x134
    add.n   a10, a10, a13
    callx8  a8
.Lb_52b774:
    l32i.n  a13, a6, 0
    l32i    a9, a13, 100
    extui   a14, a9, 6, 1
    beqz    a14, .Lb_52b8a1
    l32i.n  a15, a1, 4
    movi    a8, -65
    and     a8, a9, a8
    s32i    a8, a13, 100
    beqz    a15, .Lb_52b900
    call8   btcoex_a2dp_window_restart
    retw.n
.Lb_52b792:
    l32i    a9, a13, 148
    bnei    a9, 1, .Lb_52b7c5
    l32i    a8, a7, 88
    callx8  a8
    l32i.n  a13, a6, 0
    l32i    a9, a13, 104
    sub     a9, a10, a9
    bgei    a9, 10, .Lb_52b7c5
    movi    a10, 128
    l32i    a8, a7, 0x138
    add.n   a10, a13, a10
    callx8  a8
    movi.n  a11, 10
    movi.n  a12, 0
    movi    a13, 128
    l32i.n  a10, a6, 0
    l32i    a8, a7, 0x134
    add.n   a10, a10, a13
    callx8  a8
.Lb_52b7c5:
    l32i.n  a13, a6, 0
    l32i    a12, a13, 216
.Lb_52b7ca:
    bbci    a12, 10, .Lb_52b7ec
    movi    a10, 0x11c
    l32i    a8, a7, 0x138
    add.n   a10, a13, a10
    callx8  a8
    l32i.n  a11, a1, 8
    l32i.n  a13, a6, 0
    bnez.n  a11, .Lb_52b7ee
    l32i    a8, a7, 88
    callx8  a8
    l32i.n  a13, a6, 0
    s32i    a10, a13, 0x218
    j       .Lb_52b7ee
.Lb_52b7ec:
    retw.n
.Lb_52b7ee:
    l32i    a9, a13, 164
    bgeui   a4, 7, .Lb_52b7f7
    j       .Lb_52b89c
.Lb_52b7f7:
    movi.n  a10, 5
    minu    a10, a9, a10
.Lb_52b7fc:
    l32i    a8, a7, 88
    s32i    a10, a13, 168
    callx8  a8
    l32i.n  a9, a6, 0
    l32i    a9, a9, 160
    mov.n   a4, a10
    bbci    a9, 0, .Lb_52b851
    l32i.n  a10, a1, 4
    beqz.n  a10, .Lb_52b81d
    movi.n  a10, 0
    movi.n  a11, 1
    call8   btcoex_send_pspoll
    beqz    a10, .Lb_52b8f4
.Lb_52b81d:
    movi.n  a10, 15
    call8   txrx_hw_txq_all_empty
    beqz    a10, .Lb_52b8f4
    l32i.n  a13, a6, 0
    l32i    a11, a13, 172
    sub     a11, a4, a11
    bgei    a11, 10, .Lb_52b851
    l32i    a14, a13, 156
    movi.n  a12, 29
    bgeu    a12, a14, .Lb_52b851
    movi    a4, 176
    l32i    a8, a7, 0x138
    add.n   a10, a13, a4
    callx8  a8
    movi.n  a11, 10
    movi.n  a12, 0
    l32i.n  a10, a6, 0
    l32i    a8, a7, 0x134
    add.n   a10, a10, a4
    callx8  a8
.Lb_52b851:
    L32R    a11, lit_504060
.Lb_52b854:
    beqz    a11, .Lb_52b7ec
    l32i.n  a12, a6, 0
    l32i.n  a8, a2, 0
    l32i    a10, a12, 200
    l32i    a8, a8, 184
    l32i    a12, a12, 204
    callx8  a8
    memw
    s32i    a5, a3, 0x22c
    movi.n  a14, 2
    memw
    l32i    a15, a3, 0x22c
    memw
    s32i    a14, a3, 0x210
    memw
    l32i    a13, a3, 0x210
    retw.n
.Lb_52b883:
    l32i.n  a11, a13, 60
    movi.n  a8, 24
    bnone   a8, a11, .Lb_52b8c0
    l32i.n  a9, a1, 4
    movi.n  a10, -25
    and     a10, a11, a10
    s32i.n  a10, a13, 60
    beqz    a9, .Lb_52b8fa
    call8   btcoex_sco_protect_start
    j       .Lb_52b6bb
.Lb_52b89c:
    mov.n   a10, a9
    j       .Lb_52b7fc
.Lb_52b8a1:
    l32i    a10, a13, 120
    bltui   a4, 7, .Lb_52b8ac
    movi.n  a11, 5
    minu    a10, a10, a11
.Lb_52b8ac:
    l32i.n  a12, a1, 4
    s32i    a10, a13, 124
    beqz    a12, .Lb_52b792
    extui   a13, a9, 1, 1
    beqz    a13, .Lb_52b7c5
    call8   btcoex_a2dp_window_step
    j       .Lb_52b7c5
.Lb_52b8c0:
    l32i.n  a11, a13, 40
    l32i.n  a14, a13, 44
    bgeu    a14, a11, .Lb_52b8c9
    s32i.n  a11, a13, 44
.Lb_52b8c9:
    l32i.n  a15, a1, 8
    beqz.n  a15, .Lb_52b905
    l32i.n  a2, a13, 8
    s32i.n  a2, a13, 4
    L32R    a2, lit_504060
    j       .Lb_52b6c3
.Lb_52b8d7:
    l32i.n  a11, a6, 0
    l32i    a10, a11, 216
    movi    a9, 0x100
    or      a10, a10, a9
    s32i    a10, a11, 216
    memw
    s32i    a9, a3, 0x234
    memw
    l32i    a8, a3, 0x234
    j       .Lb_52b6bb
.Lb_52b8f4:
    L32R    a11, lit_50405c
    j       .Lb_52b854
.Lb_52b8fa:
    call8   btcoex_sco_release
    j       .Lb_52b6bb
.Lb_52b900:
    call8   btcoex_a2dp_release
    retw.n
.Lb_52b905:
    movi    a10, 0x130
    l32i    a8, a7, 0x138
    add.n   a10, a13, a10
    callx8  a8
    movi    a11, 0x1f4
    movi.n  a12, 0
    movi    a13, 0x130
    l32i.n  a10, a6, 0
    l32i    a8, a7, 0x134
    add.n   a10, a10, a13
    callx8  a8
    l32i.n  a13, a6, 0
    s32i.n  a5, a13, 4
    l32i    a9, a13, 84
    bgeui   a4, 7, .Lb_52b92f
    j       .Lb_52b9bf
.Lb_52b92f:
    movi.n  a14, 5
    minu    a9, a9, a14
.Lb_52b934:
    s32i    a9, a13, 80
    bltui   a4, 7, .Lb_52b93d
    j       .Lb_52b9d2
.Lb_52b93d:
    l32i    a9, a13, 248
    addi.n  a9, a9, 1
    s32i    a9, a13, 248
    bgeui   a4, 2, .Lb_52b977
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i.n  a8, a8, 36
    callx8  a8
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 0x130
    mov.n   a2, a10
    callx8  a8
    l32i.n  a13, a6, 0
    add.n   a10, a10, a2
    movi    a9, -90
    blt     a9, a10, .Lb_52b96c
    j       .Lb_52ba27
.Lb_52b96c:
    l32i    a11, a13, 252
    addi.n  a11, a11, 1
    s32i    a11, a13, 252
    j       .Lb_52ba2c
.Lb_52b977:
    l32i    a11, a13, 252
.Lb_52b97a:
    beqz.n  a9, .Lb_52b990
    l32i.n  a12, a13, 60
    bbsi    a12, 9, .Lb_52b990
    movi.n  a15, 64
    l32i.n  a8, a13, 16
    l32i    a14, a13, 216
    s32i.n  a8, a13, 12
    or      a14, a14, a15
    s32i    a14, a13, 216
.Lb_52b990:
    l32i    a9, a13, 0x114
    bne     a9, a11, .Lb_52b9b9
    l32i    a8, a7, 0x104
    L32R    a10, lit_50410c
    callx8  a8
    l32i.n  a10, a1, 16
    l32i.n  a9, a6, 0
    movi.n  a11, 3
    s32i    a5, a9, 248
    s32i    a5, a9, 252
    call8   btcoex_sco_coex
    l32i.n  a11, a6, 0
    movi    a10, 200
    s32i    a10, a11, 0x114
    call8   cm_reconnect
.Lb_52b9b9:
    L32R    a2, lit_50405c
    j       .Lb_52b6bb
.Lb_52b9bf:
    bgeui   a4, 2, .Lb_52b9ca
    movi.n  a12, 20
    minu    a9, a9, a12
    j       .Lb_52b934
.Lb_52b9ca:
    movi.n  a14, 10
    minu    a9, a9, a14
    j       .Lb_52b934
.Lb_52b9d2:
    s32i    a5, a13, 248
    s32i    a5, a13, 252
    movi.n  a10, 0
    mov.n   a11, a1
    l32i    a15, a13, 216
    movi    a8, -65
    and     a15, a15, a8
    s32i    a15, a13, 216
    call8   btcoex_sco_slot_check
    l32i.n  a13, a6, 0
    bnez    a10, .Lb_52b6c0
    l32i.n  a9, a13, 60
    bbsi    a9, 9, .Lb_52ba0a
    l32i.n  a11, a1, 12
    movi    a10, 99
    bgeu    a10, a11, .Lb_52ba0a
    movi.n  a10, 15
    call8   txrx_hw_txq_all_empty
    beqz    a10, .Lb_52b9b9
    l32i.n  a12, a1, 4
    beqz    a12, .Lb_52b9b9
.Lb_52ba0a:
    movi.n  a10, 0
    movi.n  a11, 1
    call8   btcoex_send_pspoll
    l32i.n  a13, a6, 0
    bnez.n  a10, .Lb_52ba32
    s32i.n  a5, a13, 40
    movi    a2, -171
    l32i.n  a15, a13, 60
    movi    a8, 0xfffffeff
    and     a15, a15, a8
    s32i.n  a15, a13, 60
    j       .Lb_52b6c3
.Lb_52ba27:
    s32i    a5, a13, 252
    movi.n  a11, 0
.Lb_52ba2c:
    l32i    a9, a13, 248
    j       .Lb_52b97a
.Lb_52ba32:
    L32R    a2, lit_50405c
    j       .Lb_52b6c3
    .size btcoex_rx_data_ind, . - btcoex_rx_data_ind

# ---- btcoex_wlan_state  (code 0x92ba38, data view 0x52ba38, 558 bytes)  found by: call
#      module BTCOEX; name confidence medium; (1 disconnected 2 connected 3 scan 4 connecting 5 scan end)
    .section .text.o52ba38, "ax", @progbits
    .balign 4
    .global btcoex_wlan_state
    .type btcoex_wlan_state, @function
btcoex_wlan_state:
    entry   a1, 32
    movi.n  a7, 2
    L32R    a4, lit_504058
    movi.n  a5, 0
    l32i.n  a13, a4, 0
    addi.n  a8, a2, -1
    s32i    a2, a13, 240
    l32i    a3, a13, 0x118
    beqz    a8, .Lb_52bb59
    L32R    a6, lit_5032a4
    addi    a11, a2, -3
    beqz    a11, .Lb_52baf9
    addi    a12, a2, -4
    beqz    a12, .Lb_52baf9
    beqi    a2, 5, .Lb_52bab7
    beqi    a2, 2, .Lb_52ba77
    L32R    a13, lit_504114
    L32R    a14, lit_503a74
    L32R    a15, lit_504110
    memw
    l32i.n  a15, a15, 0
    memw
    retw.n
.Lb_52ba77:
    l32i    a8, a3, 0x18c
    bnei    a8, 1, .Lb_52bab2
    call8   co_get_cur_channel
    l32i.n  a13, a4, 0
    L32R    a12, lit_50406c
    l16ui   a11, a10, 0
    movi.n  a9, 84
    add.n   a10, a11, a12
    extui   a10, a10, 0, 16
    bgeu    a9, a10, .Lb_52ba94
    movi.n  a5, 1
.Lb_52ba94:
    s32i    a5, a13, 0x108
    mov.n   a10, a11
    call8   btcoex_channel_check
    l32i.n  a13, a4, 0
    beqz    a10, .Lb_52bb47
    l32i    a9, a13, 244
    addi.n  a14, a9, -1
    bnez    a14, .Lb_52bb2f
    mov.n   a10, a3
    movi.n  a11, 2
    call8   btcoex_bt_scan_coex
    retw.n
.Lb_52bab2:
    call8   btcoex_set_default_weights
    retw.n
.Lb_52bab7:
    l32i    a15, a13, 0x100
    addi    a15, a15, -3
    bnez    a15, .Lb_52bb2d
    call8   cm_get_state_flags
    l32i.n  a13, a4, 0
    bbci    a10, 0, .Lb_52bacb
    s32i    a7, a13, 240
.Lb_52bacb:
    L32R    a8, lit_50328c
    l32i    a10, a13, 200
    l32i.n  a8, a8, 0
    l32i    a12, a13, 204
    l32i    a8, a8, 184
    L32R    a11, lit_504060
    callx8  a8
    memw
    s32i    a5, a6, 0x22c
    memw
    l32i    a10, a6, 0x22c
    memw
    s32i    a7, a6, 0x210
    memw
    l32i    a9, a6, 0x210
    retw.n
.Lb_52baf9:
    l32i    a11, a13, 0x100
    bnei    a11, 3, .Lb_52bb2d
    L32R    a8, lit_50328c
    l32i    a10, a13, 200
    l32i.n  a8, a8, 0
    l32i    a12, a13, 204
    l32i    a8, a8, 184
    movi    a11, -171
    callx8  a8
    memw
    s32i    a5, a6, 0x22c
    memw
    l32i    a10, a6, 0x22c
    memw
    s32i    a7, a6, 0x210
    memw
    l32i    a9, a6, 0x210
    retw.n
.Lb_52bb2d:
    retw.n
.Lb_52bb2f:
    bnei    a9, 3, .Lb_52bb3b
    mov.n   a10, a3
    movi.n  a11, 2
    call8   btcoex_sco_coex
    retw.n
.Lb_52bb3b:
    bnei    a9, 5, .Lb_52bb47
    mov.n   a10, a3
    movi.n  a11, 2
    call8   btcoex_a2dp_coex
    retw.n
.Lb_52bb47:
    l32i    a11, a13, 216
    extui   a11, a11, 10, 1
    beqz    a11, .Lb_52bab2
    movi.n  a10, 2
    movi.n  a11, 0
    call8   btcoex_acl_coex_set
    retw.n
.Lb_52bb59:
    call8   btcoex_hold_cancel
    L32R    a7, lit_5031e8
    l32i.n  a13, a4, 0
    movi    a6, 0x11c
    l32i    a11, a13, 220
    L32R    a2, lit_503288
    bbci    a11, 3, .Lb_52bbb6
    add.n   a10, a13, a6
    l32i    a9, a13, 216
    l32i    a8, a7, 0x138
    movi.n  a12, -9
    and     a14, a11, a12
    s32i    a14, a13, 220
    and     a9, a9, a12
    s32i    a9, a13, 216
    callx8  a8
    l32i.n  a13, a4, 0
    l32i    a15, a13, 0x21c
    addi.n  a15, a15, -1
    s32i    a15, a13, 0x21c
    bnez.n  a15, .Lb_52bbb6
    movi.n  a10, 1
    movi.n  a11, 5
    call8   pm_set_powermode
    l32i.n  a13, a4, 0
    l32i    a10, a13, 220
    movi    a11, 0xfffffeff
    and     a10, a10, a11
    s32i    a10, a13, 220
    l32i    a9, a13, 0x110
    memw
    s32i    a9, a2, 0x2c4
    memw
    l32i    a8, a2, 0x2c4
.Lb_52bbb6:
    l32i    a12, a13, 244
    bnei    a12, 1, .Lb_52bbc5
    mov.n   a10, a3
    movi.n  a11, 3
    call8   btcoex_bt_scan_coex
    l32i.n  a13, a4, 0
.Lb_52bbc5:
    l32i    a9, a13, 216
    bbci    a9, 1, .Lb_52bc23
    mov.n   a10, a3
    movi.n  a11, 3
    call8   btcoex_sco_coex
.Lb_52bbd2:
    l32i.n  a13, a4, 0
    l32i    a9, a13, 216
.Lb_52bbd7:
    extui   a14, a9, 3, 1
    beqz    a14, .Lb_52bb2d
    l32i    a8, a7, 0x138
    add.n   a10, a13, a6
    callx8  a8
    l32i.n  a10, a4, 0
    movi.n  a12, -9
    l32i    a9, a10, 0x21c
    l32i    a11, a10, 216
    addi.n  a9, a9, -1
    and     a11, a11, a12
    s32i    a11, a10, 216
    s32i    a9, a10, 0x21c
    bnez    a9, .Lb_52bb2d
    movi.n  a10, 1
    movi.n  a11, 5
    call8   pm_set_powermode
    l32i.n  a11, a4, 0
    l32i    a12, a11, 220
    movi    a13, 0xfffffeff
    and     a12, a12, a13
    s32i    a12, a11, 220
    l32i    a11, a11, 0x110
    memw
    s32i    a11, a2, 0x2c4
    memw
    l32i    a10, a2, 0x2c4
    retw.n
.Lb_52bc23:
    bbci    a9, 9, .Lb_52bc43
    l8ui    a10, a13, 232
    call8   txrx_resume_hw_txq
    l32i.n  a13, a4, 0
    movi    a10, 0xfffffdff
    s32i    a5, a13, 232
    l32i    a9, a13, 216
    s32i    a5, a13, 236
    and     a9, a9, a10
    s32i    a9, a13, 216
    j       .Lb_52bbd7
.Lb_52bc43:
    l32i    a11, a13, 244
    bnei    a11, 5, .Lb_52bc53
    mov.n   a10, a3
    movi.n  a11, 3
    call8   btcoex_a2dp_coex
    j       .Lb_52bbd2
.Lb_52bc53:
    bbci    a9, 10, .Lb_52bc60
    movi.n  a10, 3
    movi.n  a11, 0
    call8   btcoex_acl_coex_set
    j       .Lb_52bbd2
.Lb_52bc60:
    call8   btcoex_set_default_weights
    j       .Lb_52bbd2
    .size btcoex_wlan_state, . - btcoex_wlan_state

# ---- btcoex_bt_state  (code 0x92bc68, data view 0x52bc68, 340 bytes)  found by: call
#      module BTCOEX; name confidence medium; state 1..6 from the stream type and status
    .section .text.o52bc68, "ax", @progbits
    .balign 4
    .global btcoex_bt_state
    .type btcoex_bt_state, @function
btcoex_bt_state:
    entry   a1, 32
    L32R    a5, lit_504058
    l32i.n  a3, a5, 0
    l32i    a3, a3, 0x118
    call8   co_get_cur_channel
    l32i.n  a9, a5, 0
    l16ui   a4, a10, 0
    l32i    a8, a9, 0x104
    s32i    a2, a9, 244
    beqz.n  a8, .Lb_52bc8b
    mov.n   a10, a4
    call8   btcoex_channel_check
    beqz    a10, .Lb_52bcd4
.Lb_52bc8b:
    call8   cm_get_state_flags
    bbci    a10, 0, .Lb_52bccc
    l32i    a9, a3, 0x18c
    addi.n  a11, a2, -1
    bnei    a9, 1, .Lb_52bccc
    beqz    a11, .Lb_52bd67
    L32R    a6, lit_5032a4
    addi    a12, a2, -2
    beqz    a12, .Lb_52bd79
    movi.n  a7, 0
    beqi    a2, 3, .Lb_52bd01
    beqi    a2, 4, .Lb_52bcd6
    addi    a13, a2, -5
    beqz    a13, .Lb_52bda5
    addi    a14, a2, -6
    beqz    a14, .Lb_52bd4d
    L32R    a15, lit_50411c
    L32R    a8, lit_503508
    L32R    a9, lit_504118
    memw
    l32i.n  a9, a9, 0
    memw
    retw.n
.Lb_52bccc:
    call8   btcoex_set_default_weights
    retw.n
.Lb_52bcd1:
    call8   btcoex_set_default_weights
.Lb_52bcd4:
    retw.n
.Lb_52bcd6:
    l32i.n  a11, a5, 0
    l32i    a10, a11, 216
    bbci    a10, 9, .Lb_52bcf5
    l8ui    a10, a11, 232
    call8   txrx_resume_hw_txq
    l32i.n  a12, a5, 0
    movi    a13, 0xfffffdff
    l32i    a11, a12, 216
    s32i    a7, a12, 232
    and     a11, a11, a13
    s32i    a11, a12, 216
.Lb_52bcf5:
    call8   btcoex_set_default_weights
    mov.n   a10, a3
    movi.n  a11, 3
    call8   btcoex_sco_coex
    retw.n
.Lb_52bd01:
    call8   cm_get_state_flags
    bbci    a10, 0, .Lb_52bd62
    mov.n   a10, a4
    call8   btcoex_channel_check
    beqz    a10, .Lb_52bd62
    L32R    a11, lit_50405c
    L32R    a8, lit_50328c
    l32i.n  a12, a5, 0
    l32i.n  a8, a8, 0
    l32i    a10, a12, 200
    l32i    a8, a8, 184
    l32i    a12, a12, 204
    callx8  a8
    memw
    s32i    a7, a6, 0x22c
    movi.n  a11, 2
    memw
    l32i    a13, a6, 0x22c
    memw
    s32i    a11, a6, 0x210
    movi.n  a9, 50
    memw
    l32i.n  a10, a5, 0
    l32i    a12, a6, 0x210
    s32i    a9, a10, 0x114
    mov.n   a10, a3
    call8   btcoex_sco_coex
    retw.n
.Lb_52bd4d:
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x104
    L32R    a10, lit_504120
    callx8  a8
    mov.n   a10, a3
    movi.n  a11, 3
    call8   btcoex_a2dp_coex
    retw.n
.Lb_52bd62:
    call8   btcoex_set_default_weights
    retw.n
.Lb_52bd67:
    call8   cm_get_state_flags
    extui   a9, a10, 0, 1
    beqz    a9, .Lb_52bcd1
    mov.n   a10, a3
    movi.n  a11, 2
    call8   btcoex_bt_scan_coex
    retw.n
.Lb_52bd79:
    call8   cm_get_state_flags
    bbci    a10, 0, .Lb_52bdb7
    mov.n   a10, a3
    movi.n  a11, 3
    call8   btcoex_bt_scan_coex
    l32i.n  a13, a5, 0
    l32i    a12, a13, 220
    movi    a14, 0x400
    or      a12, a12, a14
    s32i    a12, a13, 220
    movi    a11, 128
    memw
    s32i    a11, a6, 0x234
    memw
    l32i    a10, a6, 0x234
    retw.n
.Lb_52bda5:
    call8   cm_get_state_flags
    extui   a15, a10, 0, 1
    beqz    a15, .Lb_52bcd4
    mov.n   a10, a3
    movi.n  a11, 2
    call8   btcoex_a2dp_coex
    retw.n
.Lb_52bdb7:
    call8   btcoex_set_default_weights
    retw.n
    .size btcoex_bt_state, . - btcoex_bt_state

# ---- btcoex_set_bt_status  (code 0x92be24, data view 0x52be24, 228 bytes)  found by: call
#      module BTCOEX; name confidence high; WMI 0x3b; string "stream =%d, status = %d"
    .section .text.o52be24, "ax", @progbits
    .balign 4
    .global btcoex_set_bt_status
    .type btcoex_set_bt_status, @function
btcoex_set_bt_status:
    entry   a1, 32
    L32R    a10, lit_504124
    L32R    a2, lit_5031e8
    l8ui    a11, a3, 0
    l32i    a8, a2, 0x104
    l8ui    a12, a3, 1
    callx8  a8
    l8ui    a11, a3, 0
    L32R    a13, lit_504058
    bgeui   a11, 5, .Lb_52be89
    l32i.n  a10, a13, 0
    l8ui    a12, a10, 0
    beq     a11, a12, .Lb_52be59
    l32i    a9, a10, 0x100
    beqi    a9, 3, .Lb_52be59
    l8ui    a9, a10, 2
    beqi    a9, 1, .Lb_52be77
    beqi    a9, 3, .Lb_52be77
.Lb_52be59:
    l8ui    a9, a3, 1
.Lb_52be5c:
    s8i     a11, a10, 0
    l32i.n  a12, a13, 0
    L32R    a3, lit_504128
    s8i     a9, a12, 2
    beqi    a9, 1, .Lb_52beb5
    beqi    a9, 3, .Lb_52beb5
    beqi    a9, 2, .Lb_52be8d
    beqi    a9, 4, .Lb_52be8d
.Lb_52be73:
    movi.n  a2, 0
    retw.n
.Lb_52be77:
    l8ui    a9, a3, 1
    beqi    a9, 1, .Lb_52be80
    bnei    a9, 3, .Lb_52be5c
.Lb_52be80:
    l32i    a8, a2, 0x104
    L32R    a10, lit_50412c
    callx8  a8
.Lb_52be89:
    movi.n  a2, -1
    retw.n
.Lb_52be8d:
    beqi    a11, 1, .Lb_52bed7
    beqi    a11, 4, .Lb_52bed7
    beqi    a11, 3, .Lb_52bee7
    beqi    a11, 2, .Lb_52becf
    L32R    a10, lit_504130
    l32i    a8, a2, 0x104
    movi.n  a12, 2
    callx8  a8
    memw
    addmi   a9, a3, 0x100
    addi    a9, a9, 113
    l32i.n  a9, a9, 0
    memw
    j       .Lb_52be73
.Lb_52beb5:
    beqi    a11, 1, .Lb_52bf00
    beqi    a11, 4, .Lb_52bf00
    beqi    a11, 3, .Lb_52bedf
    beqi    a11, 2, .Lb_52beef
    memw
    addi    a10, a3, 49
    l32i.n  a10, a10, 0
    memw
    j       .Lb_52be73
.Lb_52becf:
    movi.n  a10, 6
    call8   btcoex_bt_state
    j       .Lb_52be73
.Lb_52bed7:
    movi.n  a10, 4
    call8   btcoex_bt_state
    j       .Lb_52be73
.Lb_52bedf:
    movi.n  a10, 1
    call8   btcoex_bt_state
    j       .Lb_52be73
.Lb_52bee7:
    movi.n  a10, 2
    call8   btcoex_bt_state
    j       .Lb_52be73
.Lb_52beef:
    l32i    a8, a2, 0x104
    L32R    a10, lit_504134
    callx8  a8
    movi.n  a10, 5
    call8   btcoex_bt_state
    j       .Lb_52be73
.Lb_52bf00:
    movi.n  a10, 3
    call8   btcoex_bt_state
    j       .Lb_52be73
    .size btcoex_set_bt_status, . - btcoex_set_bt_status

# ---- btcoex_set_bt_params  (code 0x92bf08, data view 0x52bf08, 465 bytes)  found by: call
#      module BTCOEX; name confidence high; WMI 0x3c; strings
    .section .text.o52bf08, "ax", @progbits
    .balign 4
    .global btcoex_set_bt_params
    .type btcoex_set_bt_params, @function
btcoex_set_bt_params:
    entry   a1, 32
    movi.n  a2, 2
    movi.n  a5, 1
    L32R    a6, lit_5031e8
    l8ui    a9, a3, 16
    L32R    a4, lit_504058
    bnei    a9, 1, .Lb_52bf5a
    L32R    a10, lit_504138
    l32i.n  a11, a3, 0
    l32i.n  a12, a3, 4
    l32i    a8, a6, 0x104
    l32i.n  a13, a3, 8
    callx8  a8
    L32R    a10, lit_50413c
    l8ui    a11, a3, 12
    l32i    a8, a6, 0x104
    l8ui    a12, a3, 13
    callx8  a8
    l32i.n  a15, a4, 0
    l32i.n  a12, a3, 0
    s32i.n  a12, a15, 4
    s32i.n  a12, a15, 8
    l32i.n  a11, a3, 4
    s32i    a11, a15, 84
    l8ui    a10, a3, 12
    s32i.n  a10, a15, 16
    l8ui    a11, a3, 13
    addi.n  a9, a11, -1
    bnez    a9, .Lb_52c083
    s32i.n  a5, a15, 52
    s32i.n  a2, a15, 48
    j       .Lb_52c0a2
.Lb_52bf5a:
    bnei    a9, 3, .Lb_52bf6f
    l8ui    a13, a3, 0
    L32R    a11, lit_504158
    addi    a13, a13, -3
    bnez    a13, .Lb_52bff3
    L32R    a11, lit_504140
    j       .Lb_52bff3
.Lb_52bf6f:
    bnei    a9, 4, .Lb_52bf93
    l8ui    a10, a3, 0
    L32R    a9, lit_504144
    L32R    a11, lit_504148
    l32i    a8, a6, 0x104
    moveqz  a11, a9, a10
    L32R    a10, lit_50414c
    callx8  a8
    movi.n  a2, -1
    l32i.n  a12, a4, 0
    l8ui    a11, a3, 0
    s32i    a11, a12, 0x10c
    retw.n
.Lb_52bf93:
    bnei    a9, 2, .Lb_52bfb8
    L32R    a10, lit_504150
    l32i    a8, a6, 0x104
    l32i.n  a9, a4, 0
    l32i.n  a11, a3, 0
    s32i    a11, a9, 108
    l32i.n  a12, a3, 4
    s32i    a12, a9, 112
    l32i.n  a13, a3, 8
    s32i    a13, a9, 120
    l32i.n  a14, a3, 12
    s32i    a14, a9, 148
    callx8  a8
    j       .Lb_52bfef
.Lb_52bfb8:
    bnei    a9, 5, .Lb_52bfcf
    l32i.n  a11, a4, 0
    l32i.n  a13, a3, 0
    s32i    a13, a11, 156
    l32i.n  a12, a3, 4
    s32i    a12, a11, 152
    l32i.n  a10, a3, 8
    s32i    a10, a11, 164
    j       .Lb_52bfef
.Lb_52bfcf:
    bnei    a9, 6, .Lb_52bfef
    l32i    a8, a6, 0x104
    L32R    a10, lit_504154
    callx8  a8
    l32i.n  a9, a4, 0
    s32i    a5, a9, 0x104
    j       .Lb_52bfef
.Lb_52bfe3:
    L32R    a11, lit_50391c
    or      a10, a14, a13
    or      a10, a10, a11
    s32i    a10, a15, 204
.Lb_52bfef:
    movi.n  a2, 0
    retw.n
.Lb_52bff3:
    l32i    a8, a6, 0x104
    L32R    a10, lit_50415c
    callx8  a8
    L32R    a13, lit_5040f4
    l32i.n  a15, a4, 0
    l8ui    a9, a3, 0
    l32i    a14, a15, 204
    s32i    a9, a15, 0x100
    bnei    a9, 3, .Lb_52bfe3
    L32R    a10, lit_503438
    L32R    a11, lit_503c00
    l32i    a9, a15, 200
    or      a11, a14, a11
    s32i    a11, a15, 204
    or      a9, a9, a10
    s32i    a9, a15, 200
    L32R    a8, lit_50328c
    L32R    a11, lit_504060
    L32R    a10, lit_503bd0
    memw
    l32i    a9, a10, 0x320
    memw
    l32i.n  a8, a8, 0
    or      a9, a9, a13
    l32i    a8, a8, 184
    s32i    a9, a10, 0x320
    l32i    a10, a15, 200
    l32i    a12, a15, 204
    callx8  a8
    memw
    L32R    a8, lit_5032a4
    movi.n  a10, 0
    s32i    a10, a8, 0x22c
    memw
    l32i    a9, a8, 0x22c
    memw
    s32i    a2, a8, 0x210
    L32R    a14, lit_503340
    movi    a15, 0x3f0
    L32R    a13, lit_503be0
    memw
    l32i    a8, a8, 0x210
    memw
    l32i    a12, a13, 0x310
    memw
    and     a12, a12, a15
    or      a12, a12, a14
    s32i    a12, a13, 0x310
    j       .Lb_52bfef
.Lb_52c083:
    bnei    a11, 2, .Lb_52c08d
    s32i.n  a5, a15, 48
.Lb_52c088:
    s32i.n  a5, a15, 52
    j       .Lb_52c0a0
.Lb_52c08d:
    bnei    a11, 3, .Lb_52c097
    s32i.n  a2, a15, 48
    movi.n  a5, 3
    j       .Lb_52c088
.Lb_52c097:
    l32i    a8, a6, 0x104
    L32R    a10, lit_504160
    callx8  a8
.Lb_52c0a0:
    l32i.n  a15, a4, 0
.Lb_52c0a2:
    l32i.n  a9, a3, 8
    beqi    a9, 2, .Lb_52c0ac
    bnei    a9, 3, .Lb_52c0b3
    movi.n  a2, 4
.Lb_52c0ac:
    l32i.n  a9, a15, 60
    or      a9, a9, a2
    s32i.n  a9, a15, 60
.Lb_52c0b3:
    L32R    a10, lit_504164
    l8ui    a9, a3, 14
    s8i     a9, a15, 88
    l32i.n  a8, a4, 0
    l8ui    a15, a3, 15
    s8i     a15, a8, 89
    l32i.n  a14, a4, 0
    l32i    a8, a6, 0x104
    l8ui    a11, a14, 88
    l8ui    a12, a14, 89
    l32i.n  a13, a14, 52
    l32i.n  a14, a14, 48
    callx8  a8
    j       .Lb_52bfef
    .size btcoex_set_bt_params, . - btcoex_set_bt_params

# ---- btcoex_init  (code 0x92c0dc, data view 0x52c0dc, 473 bytes)  found by: call
#      module BTCOEX; name confidence high; allocates 0x228 bytes, 14 timers, registers interrupt 6
    .section .text.o52c0dc, "ax", @progbits
    .balign 4
    .global btcoex_init
    .type btcoex_init, @function
btcoex_init:
    entry   a1, 32
    L32R    a3, lit_504058
    l32i.n  a12, a3, 0
    L32R    a4, lit_5031e8
    bnez.n  a12, .Lb_52c0f7
    movi.n  a10, 0
    l32i.n  a8, a4, 16
    movi    a11, 0x228
    callx8  a8
    mov.n   a12, a10
    s32i.n  a10, a3, 0
.Lb_52c0f7:
    movi.n  a11, 4
    s32i    a2, a12, 0x118
    l32i.n  a15, a3, 0
    movi.n  a5, 0
    s8i     a5, a15, 0
    l32i.n  a14, a3, 0
    movi.n  a6, 2
    s8i     a5, a14, 2
    l32i.n  a13, a3, 0
    movi.n  a7, 10
    s32i.n  a7, a13, 4
    s32i.n  a6, a13, 16
    s8i     a6, a13, 88
    l32i.n  a12, a3, 0
    s32i.n  a7, a13, 8
    s8i     a11, a12, 89
    l32i.n  a10, a3, 0
    movi.n  a9, 20
    s32i    a7, a10, 80
    s32i    a9, a10, 84
    mov.n   a10, a6
    call8   btcoex_sco_compute_timing
    movi    a11, 0x11c
    movi.n  a12, 3
    movi.n  a13, 30
    l32i.n  a10, a3, 0
    l32i    a8, a4, 0x140
    s32i    a7, a10, 164
    s32i    a7, a10, 120
    s32i    a5, a10, 0x10c
    s32i    a5, a10, 0x108
    s32i    a13, a10, 156
    s32i    a13, a10, 152
    s32i    a12, a10, 112
    s32i    a13, a10, 108
    mov.n   a12, a2
    add.n   a10, a10, a11
    L32R    a11, lit_504168
    callx8  a8
    movi.n  a12, 0
    movi    a11, 0x1d0
    l32i.n  a10, a3, 0
    l32i    a8, a4, 0x140
    add.n   a10, a10, a11
    L32R    a11, lit_50416c
    callx8  a8
    movi.n  a12, 0
    movi    a11, 0x130
    l32i.n  a10, a3, 0
    l32i    a8, a4, 0x140
    add.n   a10, a10, a11
    L32R    a11, lit_504170
    callx8  a8
    movi.n  a12, 0
    movi    a11, 0x144
    l32i.n  a10, a3, 0
    l32i    a8, a4, 0x140
    add.n   a10, a10, a11
    L32R    a11, lit_504174
    callx8  a8
    movi.n  a12, 0
    movi    a11, 0x16c
    l32i.n  a10, a3, 0
    l32i    a8, a4, 0x140
    add.n   a10, a10, a11
    L32R    a11, lit_504178
    callx8  a8
    movi.n  a12, 0
    movi    a11, 0x158
    l32i.n  a10, a3, 0
    l32i    a8, a4, 0x140
    add.n   a10, a10, a11
    L32R    a11, lit_50417c
    callx8  a8
    movi.n  a12, 0
    movi    a11, 0x194
    l32i.n  a10, a3, 0
    l32i    a8, a4, 0x140
    add.n   a10, a10, a11
    L32R    a11, lit_504180
    callx8  a8
    movi.n  a12, 0
    movi    a11, 0x180
    l32i.n  a10, a3, 0
    l32i    a8, a4, 0x140
    add.n   a10, a10, a11
    L32R    a11, lit_504184
    callx8  a8
    movi.n  a12, 0
    movi    a11, 0x1a8
    l32i.n  a10, a3, 0
    l32i    a8, a4, 0x140
    add.n   a10, a10, a11
    L32R    a11, lit_504188
    callx8  a8
    movi.n  a12, 0
    movi    a11, 0x1bc
    l32i.n  a10, a3, 0
    l32i    a8, a4, 0x140
    add.n   a10, a10, a11
    L32R    a11, lit_50418c
    callx8  a8
    movi.n  a12, 0
    movi    a11, 0x1e4
    l32i.n  a10, a3, 0
    l32i    a8, a4, 0x140
    add.n   a10, a10, a11
    L32R    a11, lit_504190
    callx8  a8
    movi.n  a12, 0
    movi    a11, 128
    l32i.n  a10, a3, 0
    l32i    a8, a4, 0x140
    add.n   a10, a10, a11
    L32R    a11, lit_504194
    callx8  a8
    movi.n  a12, 0
    movi    a11, 176
    l32i.n  a10, a3, 0
    l32i    a8, a4, 0x140
    add.n   a10, a10, a11
    L32R    a11, lit_504198
    callx8  a8
    movi.n  a12, 0
    movi    a11, 0x1f8
    l32i.n  a10, a3, 0
    l32i    a8, a4, 0x140
    add.n   a10, a10, a11
    L32R    a11, lit_50419c
    callx8  a8
    movi.n  a9, 50
    L32R    a11, lit_5041a4
    l32i    a8, a4, 0x194
    l32i.n  a10, a3, 0
    L32R    a12, lit_5041a0
    s32i    a12, a10, 200
    s32i    a11, a10, 204
    s32i    a9, a10, 0x114
    movi.n  a11, 0
    L32R    a10, lit_5041a8
    callx8  a8
    L32R    a10, lit_5041ac
    movi.n  a11, 1
    call8   txrx_register_txcomplete_cb
    movi.n  a10, 6
    L32R    a11, lit_5041b0
    l32i    a8, a4, 108
    movi.n  a12, 0
    callx8  a8
    l32i    a8, a4, 120
    movi.n  a10, 6
    callx8  a8
    l32i.n  a10, a3, 0
    L32R    a11, lit_503c00
    l32i    a9, a10, 204
    or      a9, a9, a11
    s32i    a9, a10, 204
    call8   btcoex_set_default_weights
    L32R    a12, lit_5032a4
    memw
    s32i    a6, a12, 0x210
    L32R    a14, lit_503438
    memw
    l32i    a15, a12, 0x210
    memw
    s32i    a14, a12, 0x22c
    memw
    l32i    a13, a12, 0x22c
    memw
    s32i    a6, a12, 0x208
    retw.n
    .size btcoex_init, . - btcoex_init
