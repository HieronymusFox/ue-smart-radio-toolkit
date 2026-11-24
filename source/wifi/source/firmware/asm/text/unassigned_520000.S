# unassigned_520000.S - functions with no module yet, stock addresses 0x520000..+0x4000; one section per function (.text.o<stock address>), placed by athwlan.ld

# ---- txrx_wait_for_txq_sfq_drain  (code 0x920290, data view 0x520290, 57 bytes)  found by: unreferenced (found in a gap)
    .section .text.o520290, "ax", @progbits
    .balign 4
    .global txrx_wait_for_txq_sfq_drain
    .type txrx_wait_for_txq_sfq_drain, @function
txrx_wait_for_txq_sfq_drain:
    entry   a1, 32
    L32R    a8, lit_5031e8
    mov.n   a3, a2
    l32i    a8, a8, 0x1a8
    L32R    a10, lit_5039d0
    callx8  a8
    movi.n  a10, 15
    call8   txrx_hw_txq_all_empty
    beqz.n  a10, .Lb_5202b3
    movi.n  a10, 15
    call8   txrx_data_holdq_all_empty
    beqz.n  a10, .Lb_5202b3
    movi.n  a2, 2
    retw.n
.Lb_5202b3:
    movi.n  a2, 5
    L32R    a10, lit_503900
    movi.n  a9, 2
    l32i.n  a10, a10, 0
    movi    a11, 0x780
    add.n   a10, a10, a11
    s32i    a3, a10, 0x208
    s32i    a9, a10, 0x1f4
    retw.n
    .size txrx_wait_for_txq_sfq_drain, . - txrx_wait_for_txq_sfq_drain

# ---- txrx_register_rx_snap_hook  (code 0x921730, data view 0x521730, 50 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o521730, "ax", @progbits
    .balign 4
    .global txrx_register_rx_snap_hook
    .type txrx_register_rx_snap_hook, @function
txrx_register_rx_snap_hook:
    entry   a1, 32
    L32R    a2, lit_503900
    l32i.n  a2, a2, 0
    movi    a4, 0x524
    add.n   a2, a2, a4
    l32i    a4, a2, 0x1fc
    beqz.n  a4, .Lb_521746
    movi.n  a2, -1
    retw.n
.Lb_521746:
    l32i.n  a4, a3, 0
    bnez.n  a4, .Lb_52175b
    L32R    a10, lit_503508
    L32R    a9, lit_503a84
    L32R    a8, lit_503a88
    memw
    l32i.n  a8, a8, 36
    memw
.Lb_52175b:
    s32i    a3, a2, 0x1fc
    movi.n  a2, 0
    retw.n
    .size txrx_register_rx_snap_hook, . - txrx_register_rx_snap_hook

# ---- txrx_get_rx_snap_hook  (code 0x921764, data view 0x521764, 15 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o521764, "ax", @progbits
    .balign 4
    .global txrx_get_rx_snap_hook
    .type txrx_get_rx_snap_hook, @function
txrx_get_rx_snap_hook:
    entry   a1, 32
    L32R    a2, lit_503900
    l32i.n  a2, a2, 0
    addmi   a2, a2, 0x700
    l32i.n  a2, a2, 32
    retw.n
    .size txrx_get_rx_snap_hook, . - txrx_get_rx_snap_hook

# ---- wlan_set_lpreamble  (code 0x921784, data view 0x521784, 11 bytes)  found by: call
#      module -; name confidence low; callers=1
    .section .text.o521784, "ax", @progbits
    .balign 4
    .global wlan_set_lpreamble
    .type wlan_set_lpreamble, @function
wlan_set_lpreamble:
    entry   a1, 32
    addmi   a4, a2, 0x1300
    s8i     a3, a4, 64
    retw.n
    .size wlan_set_lpreamble, . - wlan_set_lpreamble

# ---- txrx_bss_qbss_admission_ok  (code 0x921790, data view 0x521790, 39 bytes)
#      module -; name confidence low; callers=1
    .section .text.o521790, "ax", @progbits
    .balign 4
    .global txrx_bss_qbss_admission_ok
    .type txrx_bss_qbss_admission_ok, @function
txrx_bss_qbss_admission_ok:
    entry   a1, 32
    l32i.n  a14, a4, 60
    beqz.n  a14, .Lb_5217b3
    mov.n   a10, a2
    mov.n   a11, a3
    l8ui    a13, a14, 6
    l8ui    a12, a14, 5
    slli    a13, a13, 8
    or      a12, a12, a13
    extui   a12, a12, 0, 16
    mov.n   a13, a5
    call8   txrx_admission_capacity_ok
    mov.n   a2, a10
    retw.n
.Lb_5217b3:
    movi.n  a2, 1
    retw.n
    .size txrx_bss_qbss_admission_ok, . - txrx_bss_qbss_admission_ok

# ---- txrx_admission_capacity_ok  (code 0x9217b8, data view 0x5217b8, 32 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o5217b8, "ax", @progbits
    .balign 4
    .global txrx_admission_capacity_ok
    .type txrx_admission_capacity_ok, @function
txrx_admission_capacity_ok:
    entry   a1, 32
    bbci    a5, 4, .Lb_5217c2
    movi.n  a2, 1
    retw.n
.Lb_5217c2:
    L32R    a3, lit_503900
    l32i.n  a3, a3, 0
    addmi   a3, a3, 0x700
    l32i    a3, a3, 152
    movi.n  a2, 1
    bgeu    a4, a3, .Lb_5217d6
    movi.n  a2, 0
    retw.n
.Lb_5217d6:
    retw.n
    .size txrx_admission_capacity_ok, . - txrx_admission_capacity_ok

# ---- txrx_mcast_filter_clear  (code 0x9217f8, data view 0x5217f8, 27 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5217f8, "ax", @progbits
    .balign 4
    .global txrx_mcast_filter_clear
    .type txrx_mcast_filter_clear, @function
txrx_mcast_filter_clear:
    entry   a1, 32
    L32R    a3, lit_503900
    movi.n  a4, 0
    movi    a2, 4
    s8i     a4, a3, 4
    addi    a3, a3, 4
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a2, .Lb_521811
    .end transform
    s8i     a4, a3, 1
    addi.n  a3, a3, 7
.Lb_521811:
    retw.n
    .size txrx_mcast_filter_clear, . - txrx_mcast_filter_clear

# ---- txrx_mcast_filter_add  (code 0x92184c, data view 0x52184c, 61 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52184c, "ax", @progbits
    .balign 4
    .global txrx_mcast_filter_add
    .type txrx_mcast_filter_add, @function
txrx_mcast_filter_add:
    entry   a1, 32
    L32R    a4, lit_503900
    movi.n  a9, 4
    l8ui    a8, a4, 4
    addi    a3, a4, 4
    beqi    a8, 4, .Lb_521885
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a9, .Lb_521885
    .end transform
    l8ui    a10, a3, 1
    bnez.n  a10, .Lb_521883
    mov.n   a11, a2
    L32R    a8, lit_5031e8
    addi.n  a10, a3, 2
    l32i    a8, a8, 192
    movi.n  a12, 6
    callx8  a8
    movi.n  a2, 1
    s8i     a2, a3, 1
    l8ui    a9, a4, 4
    addi.n  a9, a9, 1
    s8i     a9, a4, 4
    retw.n
.Lb_521883:
    addi.n  a3, a3, 7
.Lb_521885:
    movi.n  a2, 0
    retw.n
    .size txrx_mcast_filter_add, . - txrx_mcast_filter_add

# ---- txrx_mcast_filter_del  (code 0x92188c, data view 0x52188c, 69 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52188c, "ax", @progbits
    .balign 4
    .global txrx_mcast_filter_del
    .type txrx_mcast_filter_del, @function
txrx_mcast_filter_del:
    entry   a1, 32
    L32R    a6, lit_503900
    L32R    a7, lit_5031e8
    l8ui    a8, a6, 4
    addi.n  a3, a6, 4
    beqz.n  a8, .Lb_5218cd
    addi.n  a4, a6, 6
    addi    a5, a6, 32
.Lb_5218a1:
    l8ui    a9, a3, 1
    bnei    a9, 1, .Lb_5218c6
    mov.n   a10, a4
    mov.n   a11, a2
    l32i    a8, a7, 200
    movi.n  a12, 6
    callx8  a8
    bnez.n  a10, .Lb_5218c6
    movi.n  a10, 0
    s8i     a10, a3, 1
    l8ui    a9, a6, 4
    movi.n  a2, 1
    addi.n  a9, a9, -1
    s8i     a9, a6, 4
    retw.n
.Lb_5218c6:
    addi.n  a4, a4, 7
    addi.n  a3, a3, 7
    bne     a3, a5, .Lb_5218a1
.Lb_5218cd:
    movi.n  a2, 0
    retw.n
    .size txrx_mcast_filter_del, . - txrx_mcast_filter_del

# ---- txrx_ibss_group_pslist_pending  (code 0x921ac4, data view 0x521ac4, 20 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o521ac4, "ax", @progbits
    .balign 4
    .global txrx_ibss_group_pslist_pending
    .type txrx_ibss_group_pslist_pending, @function
txrx_ibss_group_pslist_pending:
    entry   a1, 32
    L32R    a4, lit_503900
    l32i.n  a4, a4, 0
    movi.n  a3, 0
    l32i    a4, a4, 0x178
    movi.n  a2, 1
    moveqz  a2, a3, a4
    retw.n
    .size txrx_ibss_group_pslist_pending, . - txrx_ibss_group_pslist_pending

# ---- txrx_ibss_peer_pslist_pending  (code 0x921ad8, data view 0x521ad8, 59 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o521ad8, "ax", @progbits
    .balign 4
    .global txrx_ibss_peer_pslist_pending
    .type txrx_ibss_peer_pslist_pending, @function
txrx_ibss_peer_pslist_pending:
    entry   a1, 32
    movi.n  a5, 0
    l8ui    a2, a3, 132
    beqz.n  a3, .Lb_521ae9
    beqz.n  a2, .Lb_521ae9
    bgeui   a2, 16, .Lb_521ae9
    movi.n  a5, 1
.Lb_521ae9:
    L32R    a12, lit_503900
    movi.n  a10, 0
    bnez.n  a5, .Lb_521b01
    L32R    a9, lit_5032e0
    L32R    a8, lit_503888
    L32R    a4, lit_503aa4
    memw
    l32i.n  a4, a4, 0
    memw
.Lb_521b01:
    l32i.n  a12, a12, 0
    addx2   a11, a2, a2
    addx8   a11, a11, a12
    l32i    a11, a11, 0x178
    movi.n  a2, 1
    moveqz  a2, a10, a11
    retw.n
    .size txrx_ibss_peer_pslist_pending, . - txrx_ibss_peer_pslist_pending

# ---- txrx_ibss_flush_bcast_list  (code 0x921bd8, data view 0x521bd8, 53 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o521bd8, "ax", @progbits
    .balign 4
    .global txrx_ibss_flush_bcast_list
    .type txrx_ibss_flush_bcast_list, @function
txrx_ibss_flush_bcast_list:
    entry   a1, 32
    movi.n  a14, 0
    movi    a12, 0x2f0
    mov.n   a10, a2
    L32R    a11, lit_503900
    movi    a13, 0x244
    l32i.n  a11, a11, 0
    add.n   a13, a2, a13
    l32i    a2, a11, 0x380
    add.n   a11, a11, a12
    mov.n   a12, a2
    call8   txrx_pslist_to_txq
    beqz.n  a10, .Lb_521c09
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 0x170
    l32i.n  a10, a2, 0
    callx8  a8
    movi.n  a2, 1
    retw.n
.Lb_521c09:
    movi.n  a2, 0
    retw.n
    .size txrx_ibss_flush_bcast_list, . - txrx_ibss_flush_bcast_list

# ---- txrx_ibss_flush_group_pslist  (code 0x921c10, data view 0x521c10, 53 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o521c10, "ax", @progbits
    .balign 4
    .global txrx_ibss_flush_group_pslist
    .type txrx_ibss_flush_group_pslist, @function
txrx_ibss_flush_group_pslist:
    entry   a1, 32
    movi.n  a14, 0
    movi    a12, 0x170
    mov.n   a10, a2
    L32R    a11, lit_503900
    movi    a13, 0x244
    l32i.n  a11, a11, 0
    add.n   a13, a2, a13
    l32i    a2, a11, 0x380
    add.n   a11, a11, a12
    mov.n   a12, a2
    call8   txrx_pslist_to_txq
    beqz.n  a10, .Lb_521c41
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 0x170
    l32i.n  a10, a2, 0
    callx8  a8
    movi.n  a2, 1
    retw.n
.Lb_521c41:
    movi.n  a2, 0
    retw.n
    .size txrx_ibss_flush_group_pslist, . - txrx_ibss_flush_group_pslist

# ---- txrx_ibss_queue_evict_peer  (code 0x921c48, data view 0x521c48, 46 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o521c48, "ax", @progbits
    .balign 4
    .global txrx_ibss_queue_evict_peer
    .type txrx_ibss_queue_evict_peer, @function
txrx_ibss_queue_evict_peer:
    entry   a1, 32
    L32R    a11, lit_503900
    l32i.n  a11, a11, 0
    L32R    a13, lit_50329c
    addx4   a11, a3, a11
    addmi   a11, a11, 0x600
    l32i    a11, a11, 216
    movi    a14, 0xfffffeff
    beqz.n  a11, .Lb_521c74
    l16ui   a12, a11, 210
    and     a12, a12, a14
    or      a12, a12, a13
    s16i    a12, a11, 210
    beqz.n  a4, .Lb_521c74
    mov.n   a10, a2
    call8   pm_adhoc_peer_clear_active
.Lb_521c74:
    retw.n
    .size txrx_ibss_queue_evict_peer, . - txrx_ibss_queue_evict_peer

# ---- txrx_ibss_send_to_awake_peers  (code 0x921c78, data view 0x521c78, 151 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o521c78, "ax", @progbits
    .balign 4
    .global txrx_ibss_send_to_awake_peers
    .type txrx_ibss_send_to_awake_peers, @function
txrx_ibss_send_to_awake_peers:
    entry   a1, 48
    movi.n  a5, 0
    movi    a11, 220
    L32R    a6, lit_5034c4
    movi    a4, 0x320
    movi    a3, 0x2f4
    movi.n  a12, 0
    s32i.n  a12, a1, 0
    add.n   a3, a2, a3
    add.n   a4, a2, a4
    add.n   a6, a2, a6
.Lb_521c93:
    l16ui   a13, a3, 254
    addi.n  a9, a5, 1
    bbci    a13, 8, .Lb_521d04
    movi.n  a5, 1
    bgeui   a9, 4, .Lb_521ca2
    mov.n   a5, a9
.Lb_521ca2:
    mov.n   a10, a2
    mov.n   a11, a5
    movi.n  a12, 0
    call8   txrx_ibss_queue_evict_peer
    mov.n   a10, a2
    mov.n   a13, a4
    movi.n  a14, 1
    L32R    a15, lit_503900
    movi.n  a9, -29
    l16ui   a7, a3, 254
    extui   a8, a5, 0, 3
    slli    a8, a8, 2
    and     a7, a7, a9
    or      a7, a7, a8
    s16i    a7, a3, 254
    l32i.n  a15, a15, 0
    movi    a7, 0x330
    addx4   a12, a5, a15
    add.n   a12, a12, a7
    l32i    a7, a12, 80
    s32i    a4, a12, 0x3a8
    l8ui    a11, a3, 176
    mov.n   a12, a7
    addx2   a11, a11, a11
    addx8   a11, a11, a15
    movi    a15, 0x170
    add.n   a11, a11, a15
    call8   txrx_pslist_to_txq
    movi    a11, 220
    beqz.n  a10, .Lb_521d04
    L32R    a8, lit_50328c
    l32i.n  a8, a8, 0
    l32i    a8, a8, 0x170
    l32i.n  a10, a7, 0
    callx8  a8
    movi    a11, 220
    movi.n  a9, 1
    s32i.n  a9, a1, 0
.Lb_521d04:
    add.n   a4, a4, a11
    add.n   a3, a3, a11
    bne     a3, a6, .Lb_521c93
    l32i.n  a2, a1, 0
    retw.n
    .size txrx_ibss_send_to_awake_peers, . - txrx_ibss_send_to_awake_peers

# ---- txrx_ibss_peer_frame_done  (code 0x921d10, data view 0x521d10, 24 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o521d10, "ax", @progbits
    .balign 4
    .global txrx_ibss_peer_frame_done
    .type txrx_ibss_peer_frame_done, @function
txrx_ibss_peer_frame_done:
    entry   a1, 32
    l32i    a8, a3, 164
    bne     a8, a4, .Lb_521d24
    mov.n   a10, a2
    mov.n   a11, a3
    call8   txrx_ibss_peer_clear_direct
    movi.n  a2, 1
    retw.n
.Lb_521d24:
    movi.n  a2, 0
    retw.n
    .size txrx_ibss_peer_frame_done, . - txrx_ibss_peer_frame_done

# ---- txrx_ibss_peer_assign_queue  (code 0x921d28, data view 0x521d28, 161 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o521d28, "ax", @progbits
    .balign 4
    .global txrx_ibss_peer_assign_queue
    .type txrx_ibss_peer_assign_queue, @function
txrx_ibss_peer_assign_queue:
    entry   a1, 32
    movi    a6, 0x4dc
    L32R    a7, lit_503900
    l16ui   a13, a4, 210
    l32i.n  a12, a7, 0
    extui   a5, a13, 2, 3
    addx4   a11, a5, a12
    add.n   a11, a11, a6
    l32i    a8, a11, 0x1fc
    addi.n  a9, a12, 4
    sub     a8, a8, a4
    beqz    a8, .Lb_521d9d
    movi.n  a10, 1
    movi    a5, 4
    movi    a14, 3
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopgtz a14, .Lb_521d70
    .end transform
    l32i    a15, a9, 0x380
    l32i.n  a15, a15, 8
    addi.n  a9, a9, 4
    bnez.n  a15, .Lb_521d6e
    addx4   a8, a5, a12
    add.n   a8, a8, a6
    l32i    a8, a8, 0x1fc
    mov.n   a5, a10
    bnez.n  a8, .Lb_521d6e
    mov.n   a5, a10
    j       .Lb_521d70
.Lb_521d6e:
    addi.n  a10, a10, 1
.Lb_521d70:
    bltui   a5, 4, .Lb_521d8d
    mov.n   a11, a4
    L32R    a10, lit_50329c
    movi    a9, 0xfffffeff
    and     a9, a13, a9
    or      a9, a9, a10
    s16i    a9, a4, 210
    mov.n   a10, a2
    call8   pm_adhoc_peer_clear_active
    movi.n  a2, 0
    retw.n
.Lb_521d8d:
    mov.n   a10, a2
    mov.n   a11, a5
    movi.n  a12, 1
    call8   txrx_ibss_queue_evict_peer
    l32i.n  a11, a7, 0
    addx4   a11, a5, a11
    add.n   a11, a11, a6
.Lb_521d9d:
    L32R    a8, lit_5031e8
    extui   a10, a5, 0, 3
    s32i    a4, a11, 0x1fc
    s32i    a3, a4, 164
    slli    a10, a10, 2
    l16ui   a9, a4, 210
    movi.n  a11, -29
    and     a9, a9, a11
    or      a9, a9, a10
    movi    a10, 188
    s16i    a9, a4, 210
    l32i    a8, a8, 0x138
    add.n   a10, a4, a10
    callx8  a8
    movi.n  a2, 1
    retw.n
    .size txrx_ibss_peer_assign_queue, . - txrx_ibss_peer_assign_queue

# ---- txrx_ibss_peer_tx_admit  (code 0x921dcc, data view 0x521dcc, 181 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o521dcc, "ax", @progbits
    .balign 4
    .global txrx_ibss_peer_tx_admit
    .type txrx_ibss_peer_tx_admit, @function
txrx_ibss_peer_tx_admit:
    entry   a1, 32
    l32i    a11, a4, 164
    movi.n  a9, 0
    L32R    a12, lit_5033fc
    beqz.n  a4, .Lb_521de3
    l8ui    a10, a4, 132
    beqz.n  a10, .Lb_521de3
    bgeui   a10, 16, .Lb_521de3
    movi.n  a9, 1
.Lb_521de3:
    bnez.n  a9, .Lb_521df0
    L32R    a8, lit_503aac
    memw
    l32i.n  a8, a8, 20
    memw
.Lb_521df0:
    l16ui   a10, a4, 210
    movi    a14, 0x4dc
    bbsi    a10, 11, .Lb_521e31
    L32R    a13, lit_503900
    bbsi    a10, 8, .Lb_521e35
    bbci    a10, 1, .Lb_521e28
    bnez    a11, .Lb_521e5d
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a12, a4
    call8   txrx_ibss_peer_assign_queue
    beqz.n  a10, .Lb_521e31
    mov.n   a10, a2
    mov.n   a11, a4
    call8   pm_adhoc_peer_set_active
.Lb_521e17:
    movi.n  a2, 1
    retw.n
.Lb_521e1b:
    mov.n   a10, a2
    mov.n   a11, a3
    mov.n   a12, a4
    call8   txrx_ibss_peer_assign_queue
    mov.n   a2, a10
    retw.n
.Lb_521e28:
    L32R    a9, lit_50329c
    or      a9, a10, a9
    s16i    a9, a4, 210
.Lb_521e31:
    movi.n  a2, 0
    retw.n
.Lb_521e35:
    beqz    a11, .Lb_521e1b
    l32i.n  a15, a13, 0
    extui   a11, a10, 2, 3
    addx4   a11, a11, a15
    add.n   a11, a11, a14
    l32i    a11, a11, 0x1fc
    beq     a11, a4, .Lb_521e57
    memw
    addmi   a8, a12, 0x200
    addi    a8, a8, 125
    l32i    a8, a8, 68
    memw
.Lb_521e57:
    s32i    a3, a4, 164
    j       .Lb_521e17
.Lb_521e5d:
    l32i.n  a11, a13, 0
    extui   a9, a10, 2, 3
    addx4   a9, a9, a11
    add.n   a9, a9, a14
    l32i    a9, a9, 0x1fc
    beq     a9, a4, .Lb_521e7b
    memw
    addmi   a13, a12, 0x200
    addi    a13, a13, 17
    l32i.n  a13, a13, 0
    memw
.Lb_521e7b:
    s32i    a3, a4, 164
    j       .Lb_521e17
    .size txrx_ibss_peer_tx_admit, . - txrx_ibss_peer_tx_admit

# ---- txrx_ibss_peer_clear_direct  (code 0x921e84, data view 0x521e84, 41 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o521e84, "ax", @progbits
    .balign 4
    .global txrx_ibss_peer_clear_direct
    .type txrx_ibss_peer_clear_direct, @function
txrx_ibss_peer_clear_direct:
    entry   a1, 32
    movi    a12, 0xfffffeff
    movi.n  a10, 0
    bnez.n  a3, .Lb_521e9f
    L32R    a9, lit_5033fc
    L32R    a8, lit_503400
    L32R    a2, lit_503ab0
    memw
    l32i.n  a2, a2, 4
    memw
.Lb_521e9f:
    l16ui   a11, a3, 210
    s32i    a10, a3, 164
    and     a11, a11, a12
    s16i    a11, a3, 210
    retw.n
    .size txrx_ibss_peer_clear_direct, . - txrx_ibss_peer_clear_direct

# ---- txrx_ibss_beacon_kick  (code 0x921f0c, data view 0x521f0c, 96 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o521f0c, "ax", @progbits
    .balign 4
    .global txrx_ibss_beacon_kick
    .type txrx_ibss_beacon_kick, @function
txrx_ibss_beacon_kick:
    entry   a1, 32
    L32R    a2, lit_503900
    movi.n  a8, 0
    l32i.n  a9, a2, 0
    movi    a3, 0x650
    add.n   a9, a9, a3
    l32i    a11, a9, 128
    s8i     a8, a9, 132
    bnez.n  a11, .Lb_521f34
    L32R    a13, lit_5036c8
    L32R    a12, lit_503944
    L32R    a10, lit_503940
    memw
    l32i.n  a10, a10, 20
    memw
.Lb_521f34:
    l32i.n  a4, a11, 16
    L32R    a5, lit_50328c
    l32i.n  a10, a2, 0
    l32i.n  a8, a5, 0
    add.n   a10, a10, a3
    l32i    a8, a8, 0x184
    l32i    a10, a10, 124
    callx8  a8
    bnez.n  a10, .Lb_521f5b
    mov.n   a11, a4
    l32i.n  a10, a2, 0
    l32i.n  a8, a5, 0
    add.n   a10, a10, a3
    l32i    a8, a8, 0x16c
    l32i    a10, a10, 124
    callx8  a8
.Lb_521f5b:
    l32i.n  a10, a2, 0
    l32i.n  a8, a5, 0
    add.n   a10, a10, a3
    l32i    a8, a8, 0x170
    l32i    a10, a10, 124
    callx8  a8
    retw.n
    .size txrx_ibss_beacon_kick, . - txrx_ibss_beacon_kick

# ---- txrx_ibss_beacon_set_cw  (code 0x922524, data view 0x522524, 119 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o522524, "ax", @progbits
    .balign 4
    .global txrx_ibss_beacon_set_cw
    .type txrx_ibss_beacon_set_cw, @function
txrx_ibss_beacon_set_cw:
    entry   a1, 96
    l32i    a8, a2, 0x18c
    l32i    a9, a2, 0x190
    addi.n  a8, a8, -1
    beqz    a8, .Lb_522599
    addi    a9, a9, -2
    beqz    a9, .Lb_522599
    mov.n   a10, a2
    call8   pm_adhoc_ps_enabled
    bnez    a10, .Lb_522599
    L32R    a11, lit_5033c0
    L32R    a4, lit_503900
    add.n   a11, a2, a11
    l32i.n  a10, a4, 0
    movi    a2, 0x4d0
    add.n   a10, a10, a2
    bnez.n  a3, .Lb_522561
    movi.n  a12, 0
    s32i    a12, a11, 0x1fc
    l32i    a10, a10, 0x1fc
    movi.n  a9, 1
    moveqz  a9, a12, a10
    j       .Lb_52256e
.Lb_522561:
    movi.n  a9, 1
    s32i    a9, a11, 0x1fc
    l32i    a10, a10, 0x1fc
    movi.n  a13, 0
    moveqz  a9, a13, a10
.Lb_52256e:
    beqz.n  a9, .Lb_522599
    L32R    a3, lit_50328c
    l32i.n  a8, a3, 0
    l32i    a8, a8, 0x154
    mov.n   a11, a1
    callx8  a8
    mov.n   a11, a1
    movi.n  a12, 1
    l32i.n  a8, a3, 0
    l32i.n  a10, a4, 0
    movi    a13, 0x3ff
    movi.n  a14, 31
    s32i.n  a14, a1, 24
    s32i.n  a13, a1, 28
    add.n   a10, a10, a2
    l32i    a8, a8, 0x158
    l32i    a10, a10, 0x1fc
    callx8  a8
.Lb_522599:
    retw.n
    .size txrx_ibss_beacon_set_cw, . - txrx_ibss_beacon_set_cw

# ---- txrx_opt_frame_get  (code 0x9225f4, data view 0x5225f4, 15 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o5225f4, "ax", @progbits
    .balign 4
    .global txrx_opt_frame_get
    .type txrx_opt_frame_get, @function
txrx_opt_frame_get:
    entry   a1, 32
    L32R    a2, lit_503900
    l32i.n  a2, a2, 0
    movi    a3, 0x6ec
    add.n   a2, a2, a3
    retw.n
    .size txrx_opt_frame_get, . - txrx_opt_frame_get

# ---- txrx_opt_frame_vo_params  (code 0x922604, data view 0x522604, 33 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o522604, "ax", @progbits
    .balign 4
    .global txrx_opt_frame_vo_params
    .type txrx_opt_frame_vo_params, @function
txrx_opt_frame_vo_params:
    entry   a1, 48
    mov.n   a10, a2
    mov.n   a11, a1
    movi.n  a8, 2
    movi.n  a12, 3
    movi.n  a9, 0
    s8i     a9, a1, 0
    s8i     a9, a1, 1
    s16i    a9, a1, 4
    s8i     a12, a1, 3
    s8i     a8, a1, 2
    call8   txrx_wmm_set_ac_params
    retw.n
    .size txrx_opt_frame_vo_params, . - txrx_opt_frame_vo_params

# ---- txrx_opt_frame_on_beacon  (code 0x922628, data view 0x522628, 67 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o522628, "ax", @progbits
    .balign 4
    .global txrx_opt_frame_on_beacon
    .type txrx_opt_frame_on_beacon, @function
txrx_opt_frame_on_beacon:
    entry   a1, 32
    L32R    a4, lit_503900
    l32i.n  a4, a4, 0
    movi    a2, 0x6ec
    add.n   a2, a4, a2
    addmi   a8, a4, 0x600
    l8ui    a8, a8, 240
    l32i    a4, a4, 0x38c
    beqz.n  a8, .Lb_522667
    mov.n   a10, a3
    call8   wlan_chan_to_freq
    l16ui   a8, a2, 28
    bne     a10, a8, .Lb_522667
    l8ui    a9, a2, 4
    bnei    a9, 2, .Lb_522655
    movi.n  a2, 28
    retw.n
.Lb_522655:
    L32R    a8, lit_50328c
    movi.n  a9, 2
    s8i     a9, a2, 4
    l32i.n  a8, a8, 0
    l32i    a8, a8, 0x170
    l32i.n  a10, a4, 0
    callx8  a8
.Lb_522667:
    movi.n  a2, 0
    retw.n
    .size txrx_opt_frame_on_beacon, . - txrx_opt_frame_on_beacon

# ---- txrx_wmm_init  (code 0x922764, data view 0x522764, 204 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o522764, "ax", @progbits
    .balign 4
    .global txrx_wmm_init
    .type txrx_wmm_init, @function
txrx_wmm_init:
    entry   a1, 32
    movi.n  a5, 0
    L32R    a3, lit_503900
    L32R    a4, lit_5031e8
    movi    a7, 0x3b0
    movi    a6, 0x3c4
.Lb_522775:
    L32R    a11, lit_503ad8
    l32i.n  a12, a3, 0
    l32i    a8, a4, 0x140
    add.n   a12, a12, a5
    add.n   a10, a12, a7
    add.n   a12, a12, a6
    callx8  a8
    movi    a13, 0x2b0
    movi    a14, 172
    add.n   a5, a5, a14
    bne     a5, a13, .Lb_522775
    movi.n  a5, 0
    movi.n  a6, 0
    movi    a7, 0x79c
    movi    a15, 0x190
    movi.n  a9, 1
    L32R    a12, lit_503adc
    L32R    a11, lit_503ae0
    L32R    a8, lit_503ae4
    add.n   a11, a2, a11
    l32i    a10, a11, 0x1fc
    add.n   a8, a2, a8
    or      a10, a10, a12
    s32i    a10, a11, 0x1fc
    s8i     a9, a8, 143
    s16i    a15, a8, 110
.Lb_5227b9:
    movi.n  a11, 0
    movi.n  a12, 64
    l32i.n  a10, a3, 0
    l32i    a8, a4, 188
    add.n   a10, a10, a5
    add.n   a10, a10, a7
    callx8  a8
    L32R    a11, lit_503ae8
    movi    a10, 0x72c
    movi    a13, 255
    l32i.n  a14, a3, 0
    movi    a15, 0x720
    add.n   a14, a14, a5
    add.n   a14, a14, a15
    s8i     a13, a14, 128
    l32i    a8, a4, 0x140
    l32i.n  a12, a3, 0
    movi    a13, 0x728
    add.n   a12, a12, a6
    add.n   a10, a12, a10
    add.n   a12, a12, a13
    callx8  a8
    addi    a6, a6, 28
    addi    a5, a5, 64
    bnei    a5, 0x100, .Lb_5227b9
    mov.n   a12, a2
    L32R    a11, lit_503aec
    l32i.n  a10, a3, 0
    l32i    a8, a4, 0x140
    add.n   a10, a10, a11
    L32R    a11, lit_503af0
    callx8  a8
    mov.n   a10, a2
    call8   txrx_tspec_inactivity_reset
    mov.n   a10, a2
    call8   txrx_wmm_default_params_init
    movi.n  a12, 0
    l32i.n  a8, a3, 0
    movi    a14, 0x694
    add.n   a8, a8, a14
    s8i     a12, a8, 132
    l32i.n  a15, a3, 0
    add.n   a15, a15, a14
    s8i     a12, a15, 125
    l32i.n  a13, a3, 0
    add.n   a13, a13, a14
    s8i     a12, a13, 124
    retw.n
    .size txrx_wmm_init, . - txrx_wmm_init

# ---- txrx_tspec_inactivity_reset  (code 0x922830, data view 0x522830, 64 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o522830, "ax", @progbits
    .balign 4
    .global txrx_tspec_inactivity_reset
    .type txrx_tspec_inactivity_reset, @function
txrx_tspec_inactivity_reset:
    entry   a1, 32
    movi.n  a3, 0
    L32R    a6, lit_503900
    movi    a5, 0x3ac
    movi.n  a7, 0
    movi    a12, 172
.Lb_522840:
    mul16u  a12, a3, a12
    l32i.n  a11, a6, 0
    add.n   a11, a11, a12
    l32i    a9, a11, 0x3ac
    add.n   a4, a11, a5
    beqz.n  a9, .Lb_52285e
    L32R    a8, lit_5031e8
    movi    a10, 0x3b0
    l32i    a8, a8, 0x138
    add.n   a10, a11, a10
    callx8  a8
    s32i.n  a7, a4, 0
.Lb_52285e:
    s32i.n  a2, a4, 24
    movi    a12, 172
    s8i     a3, a4, 28
    addi.n  a3, a3, 1
    extui   a3, a3, 0, 8
    bnei    a3, 4, .Lb_522840
    retw.n
    .size txrx_tspec_inactivity_reset, . - txrx_tspec_inactivity_reset

# ---- txrx_wmm_apply_default_params  (code 0x922870, data view 0x522870, 22 bytes)  found by: call
#      module -; name confidence low; callers=5
    .section .text.o522870, "ax", @progbits
    .balign 4
    .global txrx_wmm_apply_default_params
    .type txrx_wmm_apply_default_params, @function
txrx_wmm_apply_default_params:
    entry   a1, 32
    mov.n   a10, a2
    L32R    a11, lit_503900
    movi.n  a12, 1
    l32i.n  a11, a11, 0
    movi    a13, 0x6b0
    add.n   a11, a11, a13
    call8   txrx_wmm_apply_params
    retw.n
    .size txrx_wmm_apply_default_params, . - txrx_wmm_apply_default_params

# ---- txrx_wmm_default_params_init  (code 0x922888, data view 0x522888, 202 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o522888, "ax", @progbits
    .balign 4
    .global txrx_wmm_default_params_init
    .type txrx_wmm_default_params_init, @function
txrx_wmm_default_params_init:
    entry   a1, 32
    call8   rc_default_retry_limits
    L32R    a11, lit_503900
    l32i.n  a15, a11, 0
    movi.n  a14, -1
    addmi   a15, a15, 0x600
    s8i     a14, a15, 176
    l32i.n  a13, a11, 0
    movi.n  a12, 1
    addmi   a13, a13, 0x900
    s8i     a12, a13, 72
    l32i.n  a10, a11, 0
    movi.n  a14, 0
    addmi   a10, a10, 0x600
    s8i     a14, a10, 178
    l32i.n  a9, a11, 0
    movi.n  a15, 2
    addmi   a9, a9, 0x600
    s8i     a15, a9, 179
    l32i.n  a8, a11, 0
    movi.n  a3, 4
    addmi   a8, a8, 0x600
    s8i     a3, a8, 180
    l32i.n  a13, a11, 0
    movi.n  a8, 10
    addmi   a13, a13, 0x600
    s8i     a8, a13, 181
    l32i.n  a10, a11, 0
    movi.n  a13, 7
    addmi   a10, a10, 0x600
    s8i     a14, a10, 184
    l32i.n  a9, a11, 0
    s16i    a14, a10, 182
    addmi   a9, a9, 0x600
    s8i     a13, a9, 185
    l32i.n  a10, a11, 0
    addmi   a10, a10, 0x600
    s8i     a3, a10, 186
    l32i.n  a9, a11, 0
    addmi   a9, a9, 0x600
    s8i     a8, a9, 187
    l32i.n  a13, a11, 0
    addmi   a13, a13, 0x600
    s8i     a14, a13, 190
    l32i.n  a10, a11, 0
    s16i    a14, a13, 188
    addmi   a10, a10, 0x600
    s8i     a15, a10, 191
    l32i.n  a9, a11, 0
    movi.n  a13, 3
    addmi   a9, a9, 0x600
    s8i     a13, a9, 192
    l32i.n  a8, a11, 0
    addmi   a8, a8, 0x600
    s8i     a3, a8, 193
    l32i.n  a10, a11, 0
    movi.n  a9, 94
    addmi   a10, a10, 0x600
    s8i     a14, a10, 196
    l32i.n  a8, a11, 0
    s16i    a9, a10, 194
    addmi   a8, a8, 0x600
    s8i     a15, a8, 197
    l32i.n  a3, a11, 0
    addmi   a3, a3, 0x600
    s8i     a15, a3, 198
    l32i.n  a14, a11, 0
    mov.n   a10, a2
    addmi   a14, a14, 0x600
    s8i     a13, a14, 199
    movi    a13, 0x6b0
    l32i.n  a11, a11, 0
    movi.n  a14, 47
    addmi   a15, a11, 0x600
    s16i    a14, a15, 200
    add.n   a11, a11, a13
    call8   txrx_wmm_apply_params
    retw.n
    .size txrx_wmm_default_params_init, . - txrx_wmm_default_params_init

# ---- txrx_wmm_set_access_params  (code 0x922954, data view 0x522954, 71 bytes)  found by: call
#      module -; name confidence low; callers=1
    .section .text.o522954, "ax", @progbits
    .balign 4
    .global txrx_wmm_set_access_params
    .type txrx_wmm_set_access_params, @function
txrx_wmm_set_access_params:
    entry   a1, 32
    movi    a8, 0xfffffdbc
    L32R    a13, lit_503900
    movi    a10, 0x6b2
    l32i.n  a15, a13, 0
    l8ui    a14, a3, 4
    add.n   a10, a15, a10
    addmi   a15, a15, 0x600
    s8i     a14, a15, 179
    l8ui    a12, a3, 2
    s8i     a12, a10, 2
    l8ui    a11, a3, 3
    s8i     a11, a10, 3
    l16ui   a9, a3, 0
    s16i    a9, a10, 4
    beq     a2, a8, .Lb_52298b
    addmi   a11, a2, 0x200
    l16ui   a11, a11, 104
    bbsi    a11, 1, .Lb_522999
.Lb_52298b:
    movi    a12, 0x6b0
    l32i.n  a11, a13, 0
    mov.n   a10, a2
    add.n   a11, a11, a12
    movi.n  a12, 1
    call8   txrx_wmm_apply_params
.Lb_522999:
    retw.n
    .size txrx_wmm_set_access_params, . - txrx_wmm_set_access_params

# ---- txrx_wmm_set_voice_pkt_size  (code 0x92299c, data view 0x52299c, 14 bytes)  found by: call
#      module -; name confidence low; callers=1
    .section .text.o52299c, "ax", @progbits
    .balign 4
    .global txrx_wmm_set_voice_pkt_size
    .type txrx_wmm_set_voice_pkt_size, @function
txrx_wmm_set_voice_pkt_size:
    entry   a1, 32
    addmi   a5, a2, 0x1300
    l16ui   a4, a3, 0
    s16i    a4, a5, 32
    retw.n
    .size txrx_wmm_set_voice_pkt_size, . - txrx_wmm_set_voice_pkt_size

# ---- txrx_wmm_set_max_sp_len  (code 0x9229ac, data view 0x5229ac, 20 bytes)  found by: call
#      module -; name confidence low; callers=1
    .section .text.o5229ac, "ax", @progbits
    .balign 4
    .global txrx_wmm_set_max_sp_len
    .type txrx_wmm_set_max_sp_len, @function
txrx_wmm_set_max_sp_len:
    entry   a1, 32
    mov.n   a10, a2
    l8ui    a2, a3, 0
    movi.n  a8, 3
    minu    a2, a2, a8
    call8   txrx_uapsd_state_get
    s32i.n  a2, a10, 8
    retw.n
    .size txrx_wmm_set_max_sp_len, . - txrx_wmm_set_max_sp_len

# ---- txrx_wmm_apply_params  (code 0x9229c0, data view 0x5229c0, 144 bytes)  found by: call
#      module -; name confidence low; callers=6
    .section .text.o5229c0, "ax", @progbits
    .balign 4
    .global txrx_wmm_apply_params
    .type txrx_wmm_apply_params, @function
txrx_wmm_apply_params:
    entry   a1, 32
    movi    a6, 0x616
    L32R    a5, lit_503900
    bnez    a4, .Lb_5229ea
    l8ui    a8, a3, 0
    l32i    a9, a5, 0
    slli    a8, a8, 24
    add     a9, a9, a6
    l8ui    a9, a9, 128
    srai    a8, a8, 24
    slli    a9, a9, 24
    srai    a9, a9, 24
    sub     a8, a8, a9
    beqz    a8, .Lb_522a4e
.Lb_5229ea:
    l32i    a9, a2, 0x18c
    addi.n  a4, a3, 2
    bnei    a9, 1, .Lb_522a1a
    mov.n   a10, a2
    addi.n  a11, a3, 8
    movi.n  a12, 1
    call8   txrx_wmm_set_ac_params
    mov.n   a11, a4
    mov.n   a10, a2
    movi.n  a12, 0
    call8   txrx_wmm_set_ac_params
    mov.n   a10, a2
    addi.n  a11, a3, 14
    movi.n  a12, 2
    call8   txrx_wmm_set_ac_params
    mov.n   a10, a2
    addi    a11, a3, 20
    movi.n  a12, 3
    call8   txrx_wmm_set_ac_params
    j       .Lb_522a3e
.Lb_522a1a:
    mov.n   a10, a2
    mov.n   a11, a4
    movi.n  a12, 1
    call8   txrx_wmm_set_ac_params
    mov.n   a10, a2
    mov.n   a11, a4
    movi.n  a12, 0
    call8   txrx_wmm_set_ac_params
    mov.n   a10, a2
    mov.n   a11, a4
    movi.n  a12, 2
    call8   txrx_wmm_set_ac_params
    mov.n   a10, a2
    mov.n   a11, a4
    movi.n  a12, 3
    call8   txrx_wmm_set_ac_params
.Lb_522a3e:
    l32i.n  a11, a5, 0
    l8ui    a10, a3, 0
    add.n   a11, a11, a6
    slli    a10, a10, 24
    srai    a10, a10, 24
    s8i     a10, a11, 128
.Lb_522a4e:
    retw.n
    .size txrx_wmm_apply_params, . - txrx_wmm_apply_params

# ---- txrx_uapsd_state_get  (code 0x922a50, data view 0x522a50, 15 bytes)  found by: call
#      module -; name confidence low; callers=7
    .section .text.o522a50, "ax", @progbits
    .balign 4
    .global txrx_uapsd_state_get
    .type txrx_uapsd_state_get, @function
txrx_uapsd_state_get:
    entry   a1, 32
    L32R    a2, lit_503900
    l32i.n  a2, a2, 0
    movi    a3, 0x70c
    add.n   a2, a2, a3
    retw.n
    .size txrx_uapsd_state_get, . - txrx_uapsd_state_get

# ---- txrx_pstream_timeout_event_send  (code 0x922a60, data view 0x522a60, 54 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o522a60, "ax", @progbits
    .balign 4
    .global txrx_pstream_timeout_event_send
    .type txrx_pstream_timeout_event_send, @function
txrx_pstream_timeout_event_send:
    entry   a1, 32
    L32R    a2, lit_5031e8
    movi.n  a10, 2
    l32i    a8, a2, 0x24c
    movi.n  a11, 4
    callx8  a8
    bnez.n  a10, .Lb_522a84
    L32R    a12, lit_5032b4
    L32R    a13, lit_5032b0
    L32R    a11, lit_503300
    memw
    l32i    a11, a11, 68
    memw
.Lb_522a84:
    l32i.n  a9, a10, 16
    L32R    a11, lit_503af4
    s8i     a3, a9, 3
    l32i    a8, a2, 0x250
    movi.n  a12, 4
    callx8  a8
    retw.n
    .size txrx_pstream_timeout_event_send, . - txrx_pstream_timeout_event_send

# ---- txrx_tspec_inactivity_timer_cb  (code 0x922a98, data view 0x522a98, 88 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o522a98, "ax", @progbits
    .balign 4
    .global txrx_tspec_inactivity_timer_cb
    .type txrx_tspec_inactivity_timer_cb, @function
txrx_tspec_inactivity_timer_cb:
    entry   a1, 32
    movi    a9, 0x3ac
    L32R    a6, lit_5031e8
    movi    a10, 172
    l32i.n  a4, a3, 0
    L32R    a5, lit_503900
    l8ui    a3, a3, 4
    l32i.n  a2, a5, 0
    mul16u  a10, a3, a10
    l32i    a8, a6, 88
    add.n   a2, a2, a10
    add.n   a2, a2, a9
    callx8  a8
    l32i.n  a12, a5, 0
    addx4   a12, a3, a12
    addmi   a12, a12, 0x900
    l32i.n  a12, a12, 56
    l32i.n  a11, a2, 0
    sub     a12, a10, a12
    bgeu    a11, a12, .Lb_522ae4
    mov.n   a11, a3
    l8ui    a12, a2, 168
    l32i    a10, a4, 0x1e4
    movi.n  a13, 0
    l32i    a14, a2, 164
    s32i.n  a13, a2, 0
    l8ui    a13, a2, 169
    call8   txrx_pstream_timeout_event_send
    retw.n
.Lb_522ae4:
    addi.n  a10, a2, 4
    l32i    a8, a6, 0x134
    movi.n  a12, 0
    callx8  a8
    retw.n
    .size txrx_tspec_inactivity_timer_cb, . - txrx_tspec_inactivity_timer_cb

# ---- txrx_addts_timeout_cb  (code 0x922af0, data view 0x522af0, 64 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o522af0, "ax", @progbits
    .balign 4
    .global txrx_addts_timeout_cb
    .type txrx_addts_timeout_cb, @function
txrx_addts_timeout_cb:
    entry   a1, 32
    l8ui    a2, a3, 24
    movi.n  a10, 1
    movi.n  a11, 3
    call8   pm_set_powermode
    movi.n  a13, 0
    L32R    a8, lit_5031e8
    movi    a12, 0x6a4
    ssl     a2
    L32R    a10, lit_503900
    movi.n  a11, 1
    l32i.n  a10, a10, 0
    sll     a11, a11
    add.n   a10, a10, a12
    movi.n  a12, -1
    l8ui    a9, a10, 128
    xor     a11, a11, a12
    movi.n  a12, 0
    and     a9, a9, a11
    movi.n  a11, 3
    s8i     a9, a10, 128
    l32i    a8, a8, 0x270
    mov.n   a10, a2
    callx8  a8
    retw.n
    .size txrx_addts_timeout_cb, . - txrx_addts_timeout_cb

# ---- txrx_medium_time_reset_cb  (code 0x922b30, data view 0x522b30, 28 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o522b30, "ax", @progbits
    .balign 4
    .global txrx_medium_time_reset_cb
    .type txrx_medium_time_reset_cb, @function
txrx_medium_time_reset_cb:
    entry   a1, 32
    movi.n  a11, 0
    movi.n  a12, 16
    L32R    a13, lit_503af8
    L32R    a10, lit_503900
    L32R    a8, lit_5031e8
    l32i.n  a10, a10, 0
    l32i    a8, a8, 188
    add.n   a10, a10, a13
    callx8  a8
    retw.n
    .size txrx_medium_time_reset_cb, . - txrx_medium_time_reset_cb

# ---- txrx_wmm_create_pstream  (code 0x922b4c, data view 0x522b4c, 760 bytes)  found by: call
    .section .text.o522b4c, "ax", @progbits
    .balign 4
    .global txrx_wmm_create_pstream
    .type txrx_wmm_create_pstream, @function
txrx_wmm_create_pstream:
    entry   a1, 128
    movi.n  a7, 0
    l8ui    a13, a3, 61
    movi    a9, 172
    L32R    a14, lit_503900
    l8ui    a4, a3, 56
    l32i.n  a5, a14, 0
    mul16u  a9, a4, a9
    movi    a8, 0x3ac
    add.n   a5, a5, a9
    add.n   a5, a5, a8
    bltui   a4, 4, .Lb_522b7d
    L32R    a11, lit_5036cc
    L32R    a12, lit_5036c8
    L32R    a10, lit_503afc
    memw
    l32i.n  a10, a10, 0
    memw
.Lb_522b7d:
    mov.n   a10, a1
    movi.n  a11, 0
    L32R    a8, lit_5031e8
    movi.n  a12, 8
    l32i    a8, a8, 188
    s32i    a13, a1, 76
    callx8  a8
    mov.n   a10, a2
    L32R    a6, lit_503900
    mov.n   a11, a4
    l32i.n  a6, a6, 0
    movi    a8, 0x70c
    add.n   a6, a6, a8
    call8   txrx_tspec_get
    l32i.n  a12, a5, 0
    l8ui    a11, a3, 61
    movi    a8, 255
    bne     a11, a8, .Lb_522bd6
    beqz.n  a12, .Lb_522bbe
    L32R    a11, lit_503360
    L32R    a10, lit_503364
    L32R    a9, lit_503b00
    memw
    l32i.n  a9, a9, 0
    memw
.Lb_522bbe:
    l32i.n  a11, a3, 8
    beqz    a11, .Lb_522d1e
    L32R    a8, lit_5031e8
    addi.n  a10, a5, 4
    l32i    a8, a8, 0x134
    movi.n  a12, 0
    callx8  a8
    l32i.n  a9, a3, 8
    s32i.n  a9, a5, 0
    retw.n
.Lb_522bd6:
    s32i    a10, a1, 72
    beqz.n  a12, .Lb_522bed
    L32R    a8, lit_5031e8
    l32i    a8, a8, 0x138
    addi.n  a10, a5, 4
    callx8  a8
    movi.n  a9, 0
    s32i.n  a9, a5, 0
    l8ui    a11, a3, 61
.Lb_522bed:
    movi.n  a13, 3
    l16ui   a10, a5, 32
    movi.n  a15, 1
    l32i    a12, a1, 76
    ssl     a11
    l8ui    a11, a3, 60
    addx8   a12, a12, a5
    sll     a14, a15
    bnone   a10, a14, .Lb_522c3d
    l8ui    a14, a12, 41
    slli    a8, a4, 1
    sub     a14, a14, a11
    bnez    a14, .Lb_522d1e
    l8ui    a15, a6, 5
    ssl     a8
    sll     a9, a13
    ssr     a8
    and     a15, a15, a9
    sra     a15, a15
    bgei    a15, 1, .Lb_522c2a
    j       .Lb_522cc8
.Lb_522c2a:
    movi.n  a10, 1
    mov.n   a11, a4
    l32i.n  a12, a3, 0
    call8   pm_apsd_enable
    mov.n   a10, a4
    movi.n  a11, 1
    call8   btcoex_wmm_ts_change
    j       .Lb_522cc8
.Lb_522c3d:
    movi.n  a15, -1
    s8i     a11, a12, 41
    l32i.n  a9, a3, 8
    s32i.n  a9, a12, 36
    l16ui   a8, a5, 32
    addi    a10, a11, -2
    or      a8, a14, a8
    s16i    a8, a5, 32
    beqz    a10, .Lb_522d8b
    addi.n  a10, a11, -1
    bnez    a10, .Lb_522cc8
    l8ui    a9, a6, 5
    slli    a12, a4, 1
    ssl     a12
    sll     a13, a13
    ssr     a12
    and     a11, a13, a9
    sra     a11, a11
    bgei    a11, 1, .Lb_522cb8
    xor     a5, a13, a15
    l8ui    a10, a6, 12
    l8ui    a8, a6, 4
    ssl     a12
    addi.n  a14, a11, 1
    extui   a14, a14, 0, 8
    sll     a14, a14
    and     a7, a13, a8
    addi.n  a10, a10, 1
    s8i     a10, a6, 12
    and     a8, a8, a5
    ssr     a12
    sra     a7, a7
    and     a5, a5, a9
    ssl     a12
    addi.n  a7, a7, 1
    or      a14, a14, a5
    s8i     a14, a6, 5
    extui   a7, a7, 0, 8
    sll     a7, a7
    or      a7, a7, a8
    s8i     a7, a6, 4
    l32i.n  a7, a6, 0
    movi.n  a8, 1
    movnez  a7, a8, a7
.Lb_522cb8:
    movi.n  a10, 1
    mov.n   a11, a4
    l32i.n  a12, a3, 0
    call8   pm_apsd_enable
    mov.n   a10, a4
    movi.n  a11, 1
    call8   btcoex_wmm_ts_change
.Lb_522cc8:
    or      a10, a2, a2
    or      a11, a3, a3
    addi    a12, a1, 8
    call8   txrx_tspec_build
    addi.n  a11, a1, 8
    movi.n  a12, 64
    L32R    a8, lit_5031e8
    l32i    a10, a1, 72
    l32i    a8, a8, 192
    l8ui    a5, a10, 4
    callx8  a8
    addmi   a9, a2, 0x1300
    slli    a10, a4, 24
    l32i    a12, a1, 72
    addi.n  a11, a4, 1
    slli    a11, a11, 16
    s8i     a5, a12, 4
    or      a10, a10, a11
    movi.n  a11, 17
    or      a10, a10, a11
    s32i.n  a10, a1, 0
    l8ui    a9, a9, 65
    beqz.n  a9, .Lb_522d1e
    l8ui    a13, a3, 60
    bnei    a13, 2, .Lb_522d20
    beqz.n  a7, .Lb_522d20
.Lb_522d0f:
    addmi   a14, a2, 0x1100
    l32i    a14, a14, 192
    beqz.n  a14, .Lb_522d1e
    beqz.n  a7, .Lb_522d1e
    call8   cm_reconnect
    retw.n
.Lb_522d1e:
    retw.n
.Lb_522d20:
    or      a10, a2, a2
    or      a11, a4, a4
    call8   txrx_wmm_ac_acm
    beqz    a10, .Lb_522d0f
    L32R    a3, lit_503900
    or      a10, a2, a2
    movi    a12, 208
    mov.n   a13, a1
    movi    a11, 0x244
    add.n   a11, a2, a11
    call8   ieee80211_send_mgmt
    L32R    a8, lit_5031e8
    subx8   a10, a4, a4
    ssl     a4
    l32i.n  a14, a3, 0
    movi    a15, 0x6a4
    add.n   a14, a14, a15
    l8ui    a13, a14, 128
    movi.n  a15, 1
    sll     a15, a15
    or      a13, a13, a15
    s8i     a13, a14, 128
    l32i.n  a12, a3, 0
    movi    a13, 0x6b4
    addx4   a12, a10, a12
    add.n   a12, a12, a13
    s8i     a4, a12, 140
    l32i    a8, a8, 0x134
    l32i.n  a11, a3, 0
    s32i    a2, a12, 116
    addx4   a10, a10, a11
    movi.n  a12, 0
    movi    a11, 0x72c
    add.n   a10, a10, a11
    movi    a11, 0x1f4
    callx8  a8
    movi.n  a10, 2
    movi.n  a11, 3
    call8   pm_set_powermode
    retw.n
.Lb_522d8b:
    l32i.n  a8, a6, 0
    beqz.n  a8, .Lb_522da8
    l8ui    a9, a6, 5
    extui   a10, a9, 6, 2
    beqz.n  a10, .Lb_522da6
    extui   a11, a9, 4, 2
    beqz.n  a11, .Lb_522da6
    extui   a12, a9, 2, 2
    beqz.n  a12, .Lb_522da6
    extui   a14, a9, 0, 2
    bnez.n  a14, .Lb_522da8
.Lb_522da6:
    movi.n  a7, 1
.Lb_522da8:
    movi.n  a11, 4
    movi.n  a5, 0
    slli    a14, a5, 1
    ssl     a14
    sll     a12, a13
.Lb_522db5:
    l8ui    a15, a6, 5
    ssr     a14
    and     a9, a12, a15
    sra     a9, a9
    bgei    a9, 1, .Lb_522e0b
    s32i    a2, a1, 92
    l8ui    a8, a6, 4
    ssl     a14
    addi.n  a10, a9, 1
    extui   a10, a10, 0, 8
    l8ui    a9, a6, 12
    sll     a10, a10
    ssr     a14
    and     a2, a12, a8
    addi.n  a9, a9, 1
    s8i     a9, a6, 12
    sra     a2, a2
    ssl     a14
    addi.n  a2, a2, 1
    extui   a2, a2, 0, 8
    movi.n  a14, -1
    xor     a14, a12, a14
    sll     a2, a2
    and     a8, a8, a14
    and     a14, a15, a14
    or      a2, a2, a8
    s8i     a2, a6, 4
    or      a10, a10, a14
    s8i     a10, a6, 5
    l32i    a2, a1, 92
.Lb_522e0b:
    bne     a5, a4, .Lb_522e16
    l32i.n  a12, a3, 0
    s32i    a11, a1, 80
    j       .Lb_522e1b
.Lb_522e16:
    movi.n  a12, -1
    s32i    a11, a1, 80
.Lb_522e1b:
    movi.n  a10, 1
    mov.n   a11, a5
    call8   pm_apsd_enable
    mov.n   a10, a5
    movi.n  a11, 1
    call8   btcoex_wmm_ts_change
    movi.n  a13, 3
    l32i    a11, a1, 80
    addi.n  a5, a5, 1
    extui   a5, a5, 0, 8
    addi.n  a11, a11, -1
    slli    a14, a5, 1
    ssl     a14
    sll     a12, a13
    bnez    a11, .Lb_522db5
    j       .Lb_522cc8
    .size txrx_wmm_create_pstream, . - txrx_wmm_create_pstream

# ---- txrx_wmm_delete_pstream_cmd  (code 0x922e44, data view 0x522e44, 25 bytes)  found by: call
    .section .text.o522e44, "ax", @progbits
    .balign 4
    .global txrx_wmm_delete_pstream_cmd
    .type txrx_wmm_delete_pstream_cmd, @function
txrx_wmm_delete_pstream_cmd:
    entry   a1, 32
    mov.n   a10, a2
    l8ui    a11, a3, 0
    l8ui    a12, a3, 1
    l8ui    a13, a3, 2
    l8ui    a14, a3, 3
    l8ui    a15, a3, 4
    call8   txrx_wmm_delete_pstream
    retw.n
    .size txrx_wmm_delete_pstream_cmd, . - txrx_wmm_delete_pstream_cmd

# ---- txrx_wmm_delete_pstream  (code 0x922e60, data view 0x522e60, 1004 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o522e60, "ax", @progbits
    .balign 4
    .global txrx_wmm_delete_pstream
    .type txrx_wmm_delete_pstream, @function
txrx_wmm_delete_pstream:
    entry   a1, 64
    extui   a3, a7, 0, 8
    movi.n  a12, 8
    L32R    a8, lit_5031e8
    L32R    a5, lit_503900
    movi    a11, 172
    extui   a4, a6, 0, 8
    movi.n  a9, 0
    s32i.n  a9, a1, 12
    mul16u  a11, a4, a11
    l32i.n  a10, a5, 0
    l32i    a8, a8, 188
    add.n   a10, a10, a11
    movi    a11, 0x3ac
    add.n   a10, a10, a11
    s32i.n  a10, a1, 20
    movi.n  a11, 0
    mov.n   a10, a1
    callx8  a8
    ssl     a3
    l32i.n  a6, a1, 20
    movi.n  a7, 1
    addx8   a11, a3, a6
    l16ui   a12, a6, 32
    sll     a7, a7
    bany    a7, a12, .Lb_522eb2
    L32R    a9, lit_50337c
    L32R    a8, lit_503380
    memw
    l32i    a8, a8, 84
    memw
.Lb_522eb2:
    movi.n  a9, 3
    s32i.n  a11, a1, 8
    l8ui    a11, a11, 41
    s32i.n  a7, a1, 16
    addi    a12, a11, -2
    bnez    a12, .Lb_522f84
    movi.n  a3, 0
    movi.n  a7, 4
.Lb_522ec5:
    l32i.n  a13, a5, 0
    slli    a14, a3, 1
    ssl     a14
    sll     a12, a9
    addmi   a13, a13, 0x700
    l8ui    a11, a13, 17
    ssr     a14
    and     a11, a12, a11
    sra     a11, a11
    blti    a11, 1, .Lb_522f59
    l8ui    a10, a13, 24
    extui   a11, a11, 0, 8
    bnez.n  a10, .Lb_522efb
    memw
    L32R    a15, lit_50331c
    L32R    a15, lit_503b04
    L32R    a15, lit_503b08
    l32i.n  a15, a15, 0
    memw
.Lb_522efb:
    ssl     a14
    addi.n  a15, a11, -1
    extui   a15, a15, 0, 8
    sll     a15, a15
    bnez.n  a11, .Lb_522f19
    memw
    L32R    a8, lit_50331c
    L32R    a8, lit_503b04
    L32R    a8, lit_503b08
    l32i.n  a8, a8, 0
    memw
.Lb_522f19:
    addi.n  a8, a10, -1
    s8i     a8, a13, 24
    l32i.n  a8, a5, 0
    movi.n  a11, -1
    addmi   a8, a8, 0x700
    l8ui    a10, a8, 17
    xor     a11, a12, a11
    and     a10, a10, a11
    or      a15, a15, a10
    s8i     a15, a8, 17
    l32i.n  a10, a5, 0
    addmi   a10, a10, 0x700
    l8ui    a8, a10, 16
    ssr     a14
    and     a11, a8, a11
    and     a8, a12, a8
    sra     a8, a8
    ssl     a14
    addi.n  a8, a8, -1
    extui   a8, a8, 0, 8
    sll     a8, a8
    or      a8, a8, a11
    s8i     a8, a10, 16
.Lb_522f59:
    movi.n  a10, 0
    mov.n   a11, a3
    movi.n  a12, 0
    call8   pm_apsd_enable
    mov.n   a10, a3
    movi.n  a11, 0
    call8   btcoex_wmm_ts_change
    movi.n  a9, 3
    addi.n  a7, a7, -1
    addi.n  a3, a3, 1
    extui   a3, a3, 0, 8
    bnez    a7, .Lb_522ec5
    l32i.n  a13, a5, 0
    addmi   a13, a13, 0x700
    l32i.n  a8, a13, 12
    l32i.n  a7, a1, 16
    beqz    a8, .Lb_523041
    j       .Lb_523206
.Lb_522f84:
    beqz    a11, .Lb_523041
    l32i.n  a13, a5, 0
    slli    a15, a4, 1
    ssl     a15
    sll     a14, a9
    addmi   a13, a13, 0x700
    l8ui    a3, a13, 17
    ssr     a15
    and     a3, a14, a3
    sra     a3, a3
    blti    a3, 1, .Lb_523017
    L32R    a12, lit_503854
    l8ui    a10, a13, 24
    extui   a11, a3, 0, 8
    bnez.n  a10, .Lb_522fba
    L32R    a8, lit_503b0c
    memw
    l32i.n  a8, a8, 0
    memw
.Lb_522fba:
    ssl     a15
    addi.n  a3, a10, -1
    bnez.n  a11, .Lb_522fcc
    memw
    addi    a8, a12, 17
    l32i.n  a8, a8, 0
    memw
.Lb_522fcc:
    addi.n  a8, a11, -1
    s8i     a3, a13, 24
    movi.n  a12, -1
    xor     a12, a14, a12
    l32i.n  a3, a5, 0
    extui   a13, a8, 0, 8
    addmi   a3, a3, 0x700
    l8ui    a8, a3, 17
    sll     a13, a13
    and     a8, a8, a12
    or      a13, a13, a8
    s8i     a13, a3, 17
    l32i.n  a8, a5, 0
    addmi   a8, a8, 0x700
    l8ui    a3, a8, 16
    ssr     a15
    and     a12, a3, a12
    and     a3, a14, a3
    sra     a3, a3
    ssl     a15
    addi.n  a3, a3, -1
    extui   a3, a3, 0, 8
    sll     a3, a3
    or      a3, a3, a12
    s8i     a3, a8, 16
    l32i.n  a13, a5, 0
    addmi   a13, a13, 0x700
.Lb_523017:
    l32i.n  a8, a13, 12
    beqz.n  a8, .Lb_52302e
    l8ui    a10, a13, 17
    ssr     a15
    and     a10, a14, a10
    sra     a10, a10
    bgei    a10, 1, .Lb_52302e
    movi.n  a11, 1
    s32i.n  a11, a1, 12
.Lb_52302e:
    movi    a10, 0
    or      a11, a4, a4
    movi    a12, 0
    call8   pm_apsd_enable
    mov.n   a10, a4
    movi.n  a11, 0
    call8   btcoex_wmm_ts_change
.Lb_523041:
    addmi   a12, a2, 0x1300
    l8ui    a12, a12, 65
    beqz    a12, .Lb_523168
    mov.n   a10, a2
    mov.n   a11, a4
    call8   txrx_tspec_get
    mov.n   a3, a10
    mov.n   a11, a4
    mov.n   a10, a2
    call8   txrx_wmm_ac_acm
    beqz    a10, .Lb_523225
    l32i.n  a13, a3, 0
    l8ui    a10, a3, 4
    beqz    a13, .Lb_523168
    beqz.n  a10, .Lb_52306d
    movi    a14, 153
    bne     a10, a14, .Lb_523098
.Lb_52306d:
    mov.n   a10, a2
    movi    a13, 0x211
    slli    a12, a4, 24
    movi    a11, 0x244
    add.n   a11, a2, a11
    or      a12, a12, a13
    s32i.n  a12, a1, 0
    mov.n   a13, a1
    movi    a12, 208
    call8   ieee80211_send_mgmt
    mov.n   a10, a4
    movi.n  a11, 2
    L32R    a8, lit_5031e8
    movi.n  a12, 48
    l32i    a8, a8, 0x270
    movi.n  a13, 0
    callx8  a8
.Lb_523098:
    or      a10, a2, a2
    call8   txrx_tspec_medium_time_update
    or      a10, a3, a3
    L32R    a8, lit_5031e8
    movi    a11, 0
    l32i    a8, a8, 188
    movi.n  a12, 64
    callx8  a8
    l32i.n  a11, a1, 8
    movi.n  a12, 0
    s32i.n  a12, a3, 0
    l8ui    a11, a11, 41
    addi    a9, a11, -2
    bnez    a9, .Lb_523178
    movi.n  a3, 0
    movi.n  a4, 4
.Lb_5230c2:
    l32i    a13, a5, 0
    addmi   a13, a13, 0x700
    l8ui    a14, a13, 28
    l8ui    a12, a13, 17
    bbs     a14, a3, .Lb_5230d4
    j       .Lb_52315e
.Lb_5230d4:
    movi    a14, 3
    sub     a15, a14, a3
    slli    a15, a15, 1
    ssl     a15
    sll     a14, a14
    ssr     a15
    and     a12, a14, a12
    sra     a12, a12
    bgei    a12, 1, .Lb_52315e
    ssl     a15
    addi    a11, a12, 1
    l8ui    a8, a13, 24
    movi.n  a10, -1
    xor     a10, a14, a10
    addi.n  a8, a8, 1
    s8i     a8, a13, 24
    l32i.n  a12, a5, 0
    extui   a11, a11, 0, 8
    addmi   a12, a12, 0x700
    l8ui    a13, a12, 17
    sll     a11, a11
    and     a13, a13, a10
    or      a11, a11, a13
    s8i     a11, a12, 17
    l32i.n  a9, a5, 0
    ssr     a15
    addmi   a9, a9, 0x700
    l8ui    a8, a9, 16
    mov.n   a11, a3
    and     a10, a8, a10
    and     a8, a14, a8
    sra     a8, a8
    addi.n  a8, a8, 1
    ssl     a15
    extui   a8, a8, 0, 8
    sll     a8, a8
    or      a8, a8, a10
    mov.n   a10, a2
    s8i     a8, a9, 16
    call8   txrx_tspec_get
    l32i.n  a9, a10, 0
    bnez.n  a9, .Lb_52314e
    movi.n  a12, -1
    j       .Lb_523150
.Lb_52314e:
    l32i.n  a12, a10, 12
.Lb_523150:
    movi.n  a10, 1
    mov.n   a11, a3
    call8   pm_apsd_enable
    mov.n   a10, a3
    movi.n  a11, 1
    call8   btcoex_wmm_ts_change
.Lb_52315e:
    addi.n  a4, a4, -1
    addi.n  a3, a3, 1
    extui   a3, a3, 0, 8
    bnez    a4, .Lb_5230c2
.Lb_523168:
    l16ui   a8, a6, 32
    movi.n  a9, -1
    xor     a9, a7, a9
    and     a8, a8, a9
    s16i    a8, a6, 32
    retw.n
.Lb_523178:
    beqz    a11, .Lb_523168
    l32i.n  a13, a5, 0
    movi.n  a11, 3
    addmi   a13, a13, 0x700
    l8ui    a10, a13, 28
    sub     a11, a11, a4
    bbc     a10, a11, .Lb_523168
    l8ui    a3, a13, 17
    movi.n  a14, 3
    slli    a15, a4, 1
    ssl     a15
    sll     a14, a14
    ssr     a15
    and     a3, a14, a3
    sra     a3, a3
    bgei    a3, 1, .Lb_523168
    ssl     a15
    addi.n  a12, a3, 1
    l8ui    a2, a13, 24
    movi.n  a11, -1
    xor     a11, a14, a11
    addi.n  a2, a2, 1
    s8i     a2, a13, 24
    l32i.n  a13, a5, 0
    extui   a12, a12, 0, 8
    addmi   a13, a13, 0x700
    l8ui    a2, a13, 17
    sll     a12, a12
    and     a2, a2, a11
    or      a12, a12, a2
    s8i     a12, a13, 17
    l32i.n  a10, a5, 0
    ssr     a15
    addmi   a10, a10, 0x700
    l8ui    a9, a10, 16
    movi.n  a12, -1
    and     a11, a9, a11
    and     a9, a14, a9
    sra     a9, a9
    ssl     a15
    addi.n  a9, a9, 1
    extui   a9, a9, 0, 8
    sll     a9, a9
    or      a9, a9, a11
    s8i     a9, a10, 16
    mov.n   a11, a4
    movi.n  a10, 1
    call8   pm_apsd_enable
    mov.n   a10, a4
    movi.n  a11, 1
    call8   btcoex_wmm_ts_change
    j       .Lb_523168
.Lb_523206:
    l8ui    a10, a13, 17
    extui   a14, a10, 2, 2
    beqz.n  a14, .Lb_52321e
    extui   a15, a10, 0, 2
    beqz.n  a15, .Lb_52321e
    extui   a8, a10, 4, 2
    beqz.n  a8, .Lb_52321e
    extui   a11, a10, 6, 2
    bnez    a11, .Lb_523041
.Lb_52321e:
    movi.n  a12, 1
    s32i.n  a12, a1, 12
    j       .Lb_523041
.Lb_523225:
    mov.n   a10, a3
    L32R    a8, lit_5031e8
    movi.n  a11, 0
    l32i    a8, a8, 188
    movi.n  a12, 64
    callx8  a8
    addmi   a9, a2, 0x1100
    movi.n  a10, 0
    s32i.n  a10, a3, 0
    l32i    a9, a9, 192
    beqz    a9, .Lb_523168
    l32i.n  a11, a1, 12
    beqz    a11, .Lb_523168
    call8   cm_reconnect
    j       .Lb_523168
    .size txrx_wmm_delete_pstream, . - txrx_wmm_delete_pstream

# ---- txrx_wmm_set_ac_params  (code 0x9233a8, data view 0x5233a8, 87 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o5233a8, "ax", @progbits
    .balign 4
    .global txrx_wmm_set_ac_params
    .type txrx_wmm_set_ac_params, @function
txrx_wmm_set_ac_params:
    entry   a1, 32
    mov.n   a10, a2
    extui   a11, a4, 0, 8
    l8ui    a14, a3, 0
    L32R    a13, lit_503900
    movi    a12, 0x61a
    l32i.n  a15, a13, 0
    addx2   a9, a4, a4
    addx2   a15, a9, a15
    add.n   a15, a15, a12
    s8i     a14, a15, 126
    l32i.n  a8, a13, 0
    l8ui    a15, a3, 1
    addx2   a8, a9, a8
    add.n   a8, a8, a12
    s8i     a15, a8, 127
    l32i.n  a14, a13, 0
    l8ui    a8, a3, 2
    addx2   a14, a9, a14
    add.n   a14, a14, a12
    s8i     a8, a14, 128
    l32i.n  a15, a13, 0
    l8ui    a14, a3, 3
    addx2   a15, a9, a15
    add.n   a15, a15, a12
    s8i     a14, a15, 129
    l32i.n  a13, a13, 0
    l16ui   a8, a3, 4
    addx2   a9, a9, a13
    add.n   a9, a9, a12
    s16i    a8, a9, 130
    call8   txrx_ac_set_contention
    retw.n
    .size txrx_wmm_set_ac_params, . - txrx_wmm_set_ac_params

# ---- txrx_tspec_get  (code 0x923400, data view 0x523400, 43 bytes)  found by: call
#      module -; name confidence low; callers=10
    .section .text.o523400, "ax", @progbits
    .balign 4
    .global txrx_tspec_get
    .type txrx_tspec_get, @function
txrx_tspec_get:
    entry   a1, 32
    extui   a4, a3, 0, 8
    bltui   a4, 4, .Lb_52341a
    L32R    a8, lit_503b10
    L32R    a9, lit_503420
    L32R    a2, lit_503b14
    memw
    l32i.n  a2, a2, 0
    memw
.Lb_52341a:
    L32R    a2, lit_503900
    l32i.n  a2, a2, 0
    slli    a3, a4, 6
    add.n   a2, a2, a3
    movi    a3, 0x79c
    add.n   a2, a2, a3
    retw.n
    .size txrx_tspec_get, . - txrx_tspec_get

# ---- txrx_tspec_build  (code 0x92342c, data view 0x52342c, 227 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o52342c, "ax", @progbits
    .balign 4
    .global txrx_tspec_build
    .type txrx_tspec_build, @function
txrx_tspec_build:
    entry   a1, 32
    bnez.n  a4, .Lb_523442
    L32R    a10, lit_503420
    L32R    a9, lit_503b18
    L32R    a8, lit_503b1c
    memw
    l32i.n  a8, a8, 0
    memw
.Lb_523442:
    mov.n   a10, a4
    L32R    a8, lit_5031e8
    movi.n  a11, 0
    l32i    a8, a8, 188
    movi.n  a12, 64
    callx8  a8
    movi.n  a12, -8
    l16ui   a10, a4, 6
    movi.n  a11, 1
    movi    a13, 255
    s8i     a13, a4, 4
    s32i.n  a11, a4, 0
    l8ui    a9, a3, 62
    and     a10, a10, a12
    extui   a9, a9, 0, 3
    or      a9, a9, a10
    s16i    a9, a4, 6
    l8ui    a10, a3, 60
    l32i.n  a15, a3, 0
    movnez  a10, a11, a10
    movi.n  a11, -9
    slli    a10, a10, 3
    and     a9, a9, a11
    or      a9, a9, a10
    movi    a10, -97
    movi    a11, 0xfffffe7f
    and     a9, a9, a10
    movi.n  a10, 32
    or      a9, a9, a10
    s16i    a9, a4, 6
    and     a9, a9, a11
    l8ui    a10, a3, 57
    L32R    a11, lit_503b20
    extui   a10, a10, 0, 2
    slli    a10, a10, 7
    or      a9, a9, a10
    s16i    a9, a4, 6
    and     a9, a9, a11
    l8ui    a10, a3, 61
    L32R    a11, lit_503440
    extui   a10, a10, 0, 4
    slli    a10, a10, 9
    or      a9, a9, a10
    s16i    a9, a4, 6
    l8ui    a10, a3, 59
    and     a9, a9, a11
    extui   a10, a10, 0, 1
    slli    a10, a10, 13
    or      a9, a9, a10
    s16i    a9, a4, 6
    l16ui   a8, a3, 52
    s16i    a8, a4, 8
    l16ui   a9, a3, 54
    s32i.n  a15, a4, 12
    l32i.n  a14, a3, 4
    s32i.n  a14, a4, 16
    l32i.n  a13, a3, 8
    s32i.n  a13, a4, 20
    l32i.n  a12, a3, 12
    s32i.n  a12, a4, 24
    l32i.n  a11, a3, 16
    s32i.n  a11, a4, 28
    l32i.n  a10, a3, 20
    s32i.n  a10, a4, 32
    l32i.n  a8, a3, 24
    s32i.n  a8, a4, 36
    l32i.n  a15, a3, 28
    s32i.n  a15, a4, 40
    l32i.n  a14, a3, 32
    s32i.n  a14, a4, 44
    l32i.n  a13, a3, 36
    s32i.n  a13, a4, 48
    l32i.n  a12, a3, 40
    s32i.n  a12, a4, 52
    l32i.n  a11, a3, 44
    s32i.n  a11, a4, 56
    l32i.n  a10, a3, 48
    s32i.n  a10, a4, 60
    s16i    a9, a4, 10
    retw.n
    .size txrx_tspec_build, . - txrx_tspec_build

# ---- txrx_wmm_ac_acm  (code 0x923510, data view 0x523510, 42 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o523510, "ax", @progbits
    .balign 4
    .global txrx_wmm_ac_acm
    .type txrx_wmm_ac_acm, @function
txrx_wmm_ac_acm:
    entry   a1, 32
    extui   a4, a3, 0, 8
    L32R    a3, lit_503900
    bltui   a4, 4, .Lb_52352a
    L32R    a8, lit_50339c
    L32R    a2, lit_503b24
    memw
    l32i.n  a2, a2, 0
    memw
.Lb_52352a:
    l32i.n  a3, a3, 0
    addx2   a2, a4, a4
    addx2   a2, a2, a3
    addmi   a2, a2, 0x600
    l8ui    a2, a2, 152
    retw.n
    .size txrx_wmm_ac_acm, . - txrx_wmm_ac_acm

# ---- txrx_tspec_medium_time_update  (code 0x92353c, data view 0x52353c, 132 bytes)  found by: call
#      module -; name confidence medium; str:Disarming the TSPEC me|Arming the periodic T-; callers=4
    .section .text.o52353c, "ax", @progbits
    .balign 4
    .global txrx_tspec_medium_time_update
    .type txrx_tspec_medium_time_update, @function
txrx_tspec_medium_time_update:
    entry   a1, 32
    movi.n  a4, 0
    movi.n  a3, 0
.Lb_523543:
    mov.n   a10, a2
    mov.n   a11, a4
    call8   txrx_tspec_get
    addi.n  a4, a4, 1
    l32i.n  a8, a10, 0
    extui   a4, a4, 0, 8
    beqz.n  a8, .Lb_52355c
    l8ui    a9, a10, 4
    bnez.n  a9, .Lb_52355c
    l32i.n  a11, a10, 60
    add.n   a3, a11, a3
.Lb_52355c:
    bnei    a4, 4, .Lb_523543
    L32R    a2, lit_5031e8
    L32R    a4, lit_503900
    L32R    a6, lit_503aec
    l32i.n  a11, a4, 0
    movi    a5, 0x59c
    add.n   a11, a11, a5
    l32i    a11, a11, 0x1fc
    beqz.n  a3, .Lb_5235a7
    bnez.n  a11, .Lb_523591
    l32i    a8, a2, 0x104
    L32R    a10, lit_503b28
    callx8  a8
    movi    a11, 0x3e8
    movi.n  a12, 1
    l32i.n  a10, a4, 0
    l32i    a8, a2, 0x134
    add.n   a10, a10, a6
    callx8  a8
    j       .Lb_52359e
.Lb_523591:
    beqz.n  a3, .Lb_5235a7
.Lb_523593:
    L32R    a10, lit_503b2c
    l32i    a8, a2, 0x104
    mov.n   a12, a3
    callx8  a8
.Lb_52359e:
    l32i.n  a9, a4, 0
    add.n   a9, a9, a5
    s32i    a3, a9, 0x1fc
    retw.n
.Lb_5235a7:
    beqz    a11, .Lb_523593
    l32i    a8, a2, 0x104
    L32R    a10, lit_503b30
    callx8  a8
    l32i.n  a10, a4, 0
    l32i    a8, a2, 0x138
    add.n   a10, a10, a6
    callx8  a8
    j       .Lb_52359e
    .size txrx_tspec_medium_time_update, . - txrx_tspec_medium_time_update

# ---- txrx_wmm_addts_resp  (code 0x9235c0, data view 0x5235c0, 236 bytes)  found by: call
#      module -; name confidence medium; str:up %d ac %d|mediumTime %d, status ; callers=3
    .section .text.o5235c0, "ax", @progbits
    .balign 4
    .global txrx_wmm_addts_resp
    .type txrx_wmm_addts_resp, @function
txrx_wmm_addts_resp:
    entry   a1, 32
    L32R    a7, lit_5031e8
    movi.n  a11, 1
    movi    a15, 0x6a4
    L32R    a5, lit_5035c4
    L32R    a14, lit_503900
    l8ui    a6, a3, 9
    l32i.n  a13, a14, 0
    extui   a6, a6, 3, 3
    add.n   a5, a6, a5
    add.n   a13, a13, a15
    l8ui    a5, a5, 0
    l8ui    a12, a13, 128
    ssl     a5
    sll     a11, a11
    bnone   a12, a11, .Lb_523611
    subx8   a10, a5, a5
    movi.n  a15, -1
    xor     a15, a11, a15
    and     a12, a12, a15
    s8i     a12, a13, 128
    l32i.n  a11, a14, 0
    l32i    a8, a7, 0x138
    addx4   a10, a10, a11
    movi    a11, 0x72c
    add.n   a10, a10, a11
    callx8  a8
    movi.n  a10, 1
    movi.n  a11, 3
    call8   pm_set_powermode
.Lb_523611:
    mov.n   a11, a6
    L32R    a10, lit_503b34
    l32i    a8, a7, 0x104
    mov.n   a12, a5
    callx8  a8
    mov.n   a10, a2
    mov.n   a11, a5
    call8   txrx_tspec_get
    l8ui    a11, a3, 62
    l8ui    a9, a3, 61
    slli    a11, a11, 8
    s8i     a4, a10, 4
    or      a9, a9, a11
    extui   a9, a9, 0, 16
    s32i.n  a9, a10, 60
    mov.n   a10, a2
    call8   txrx_tspec_medium_time_update
    mov.n   a12, a4
    L32R    a10, lit_503b38
    l32i    a8, a7, 0x104
    l8ui    a13, a3, 62
    l8ui    a11, a3, 61
    slli    a13, a13, 8
    or      a11, a11, a13
    extui   a11, a11, 0, 16
    callx8  a8
    l8ui    a14, a3, 63
    movi    a15, 221
    bne     a14, a15, .Lb_52369a
    movi.n  a10, 0
    l8ui    a8, a3, 64
    addi    a14, a3, 63
    bltui   a8, 5, .Lb_523692
    l8ui    a9, a3, 65
    l8ui    a12, a3, 67
    l8ui    a13, a3, 68
    l8ui    a11, a3, 66
    slli    a13, a13, 24
    slli    a11, a11, 8
    slli    a12, a12, 16
    or      a9, a9, a11
    L32R    a11, lit_5035bc
    or      a12, a12, a13
    or      a9, a9, a12
    bne     a9, a11, .Lb_523692
    movi.n  a10, 1
.Lb_523692:
    movi.n  a12, 0
    movnez  a12, a14, a10
    j       .Lb_52369c
.Lb_52369a:
    movi.n  a12, 0
.Lb_52369c:
    beqz.n  a12, .Lb_5236aa
    mov.n   a10, a2
    movi.n  a13, 0
    movi    a11, 0x244
    add.n   a11, a2, a11
    call8   ccx_tsm_ie_update
.Lb_5236aa:
    retw.n
    .size txrx_wmm_addts_resp, . - txrx_wmm_addts_resp

# ---- txrx_wmm_set_enable  (code 0x9236ac, data view 0x5236ac, 18 bytes)  found by: call
#      module -; name confidence low; callers=1
    .section .text.o5236ac, "ax", @progbits
    .balign 4
    .global txrx_wmm_set_enable
    .type txrx_wmm_set_enable, @function
txrx_wmm_set_enable:
    entry   a1, 32
    addmi   a8, a2, 0x1300
    s8i     a3, a8, 65
    bnez.n  a3, .Lb_5236bc
    mov.n   a10, a2
    call8   txrx_wmm_apply_default_params
.Lb_5236bc:
    retw.n
    .size txrx_wmm_set_enable, . - txrx_wmm_set_enable

# ---- txrx_wmm_set_txop  (code 0x9236c0, data view 0x5236c0, 16 bytes)  found by: call
#      module -; name confidence low; callers=1
    .section .text.o5236c0, "ax", @progbits
    .balign 4
    .global txrx_wmm_set_txop
    .type txrx_wmm_set_txop, @function
txrx_wmm_set_txop:
    entry   a1, 32
    L32R    a2, lit_503900
    l32i.n  a2, a2, 0
    addmi   a2, a2, 0x900
    s8i     a3, a2, 72
    retw.n
    .size txrx_wmm_set_txop, . - txrx_wmm_set_txop

# ---- txrx_uapsd_ac_flags_get  (code 0x9236d0, data view 0x5236d0, 15 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5236d0, "ax", @progbits
    .balign 4
    .global txrx_uapsd_ac_flags_get
    .type txrx_uapsd_ac_flags_get, @function
txrx_uapsd_ac_flags_get:
    entry   a1, 32
    L32R    a2, lit_503900
    l32i.n  a2, a2, 0
    movi    a3, 0x71c
    add.n   a2, a2, a3
    retw.n
    .size txrx_uapsd_ac_flags_get, . - txrx_uapsd_ac_flags_get

# ---- wow_signal_host_wake  (code 0x9236e0, data view 0x5236e0, 8 bytes)  found by: call
#      module -; name confidence low; callers=3
    .section .text.o5236e0, "ax", @progbits
    .balign 4
    .global wow_signal_host_wake
    .type wow_signal_host_wake, @function
wow_signal_host_wake:
    entry   a1, 32
    call8   wow_host_wake_pin_assert
    retw.n
    .size wow_signal_host_wake, . - wow_signal_host_wake

# ---- wow_event_filter  (code 0x9236e8, data view 0x5236e8, 67 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o5236e8, "ax", @progbits
    .balign 4
    .global wow_event_filter
    .type wow_event_filter, @function
wow_event_filter:
    entry   a1, 32
    L32R    a10, lit_503b3c
    l32i.n  a10, a10, 0
    l32i.n  a8, a10, 12
    l32i.n  a11, a10, 8
    beqi    a8, 1, .Lb_523727
    beqz.n  a11, .Lb_52370a
    L32R    a12, lit_503b40
    L32R    a13, lit_50371c
    add.n   a12, a2, a12
    extui   a12, a12, 0, 16
    bltui   a12, 2, .Lb_52371c
    beq     a2, a13, .Lb_52371c
.Lb_52370a:
    l16ui   a14, a10, 24
    movi.n  a2, 0
    addi.n  a14, a14, 1
    s8i     a14, a10, 24
    srli    a14, a14, 8
    s8i     a14, a10, 25
    retw.n
.Lb_52371c:
    l8ui    a15, a10, 27
    addi.n  a15, a15, 1
    s8i     a15, a10, 27
    call8   wow_signal_host_wake
.Lb_523727:
    movi.n  a2, 1
    retw.n
    .size wow_event_filter, . - wow_event_filter

# ---- wow_empty_stub  (code 0x92372c, data view 0x52372c, 5 bytes)
#      module -; name confidence low; callers=1
    .section .text.o52372c, "ax", @progbits
    .balign 4
    .global wow_empty_stub
    .type wow_empty_stub, @function
wow_empty_stub:
    entry   a1, 32
    retw.n
    .size wow_empty_stub, . - wow_empty_stub

# ---- wow_stats_clear  (code 0x923734, data view 0x523734, 26 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o523734, "ax", @progbits
    .balign 4
    .global wow_stats_clear
    .type wow_stats_clear, @function
wow_stats_clear:
    entry   a1, 32
    movi.n  a11, 0
    movi.n  a12, 8
    L32R    a10, lit_503b3c
    L32R    a8, lit_5031e8
    l32i.n  a10, a10, 0
    l32i    a8, a8, 188
    addi    a10, a10, 20
    callx8  a8
    retw.n
    .size wow_stats_clear, . - wow_stats_clear

# ---- wow_host_wake_pin_init  (code 0x923838, data view 0x523838, 76 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o523838, "ax", @progbits
    .balign 4
    .global wow_host_wake_pin_init
    .type wow_host_wake_pin_init, @function
wow_host_wake_pin_init:
    entry   a1, 32
    L32R    a3, lit_503b3c
    l32i.n  a3, a3, 0
    l8ui    a2, a3, 16
    l8ui    a8, a3, 17
    beqz.n  a2, .Lb_523882
    beqz.n  a8, .Lb_523882
    L32R    a9, lit_5032a4
    L32R    a13, lit_50329c
    L32R    a14, lit_503b58
    l16ui   a12, a3, 18
    memw
    slli    a11, a12, 2
    addi    a11, a11, 40
    or      a11, a11, a14
    l32i.n  a14, a11, 0
    memw
    s32i.n  a13, a11, 0
    movi.n  a10, 1
    ssl     a12
    sll     a10, a10
    memw
    l32i.n  a11, a11, 0
    memw
    s32i    a10, a9, 0x210
    memw
    l32i    a9, a9, 0x20c
.Lb_523882:
    retw.n
    .size wow_host_wake_pin_init, . - wow_host_wake_pin_init

# ---- wow_host_wake_pin_assert  (code 0x923884, data view 0x523884, 57 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o523884, "ax", @progbits
    .balign 4
    .global wow_host_wake_pin_assert
    .type wow_host_wake_pin_assert, @function
wow_host_wake_pin_assert:
    entry   a1, 32
    L32R    a11, lit_503b3c
    l32i.n  a11, a11, 0
    l8ui    a8, a11, 16
    l8ui    a12, a11, 17
    beqz.n  a8, .Lb_5238bb
    beqz.n  a12, .Lb_5238bb
    L32R    a8, lit_5031e8
    l16ui   a2, a11, 18
    l32i    a8, a8, 252
    movi.n  a10, 0
    callx8  a8
    memw
    L32R    a9, lit_5032a4
    ssl     a2
    movi.n  a10, 1
    sll     a10, a10
    s32i    a10, a9, 0x204
    memw
    l32i    a9, a9, 0x200
.Lb_5238bb:
    retw.n
    .size wow_host_wake_pin_assert, . - wow_host_wake_pin_assert

# ---- wow_get_list_fill  (code 0x923a2c, data view 0x523a2c, 129 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o523a2c, "ax", @progbits
    .balign 4
    .global wow_get_list_fill
    .type wow_get_list_fill, @function
wow_get_list_fill:
    entry   a1, 48
    L32R    a10, lit_503b3c
    movi.n  a6, 0
    l32i.n  a5, a10, 0
    movi.n  a4, 0
    addi    a5, a5, 28
.Lb_523a3b:
    movi    a14, 132
    mul16u  a7, a4, a14
    add.n   a7, a5, a7
    l8ui    a13, a7, 4
    bnei    a13, 1, .Lb_523a94
    addi.n  a11, a7, 8
    l8ui    a9, a7, 7
    l8ui    a8, a7, 5
    mul16u  a12, a6, a14
    l8ui    a15, a7, 6
    add.n   a12, a2, a12
    s32i.n  a12, a1, 0
    addi.n  a10, a12, 8
    s8i     a15, a12, 6
    s8i     a13, a12, 4
    s8i     a8, a12, 5
    L32R    a8, lit_5031e8
    s8i     a9, a12, 7
    l32i    a8, a8, 192
    l8ui    a12, a7, 6
    callx8  a8
    addi    a11, a7, 72
    l8ui    a12, a7, 6
    L32R    a8, lit_5031e8
    l32i.n  a10, a1, 0
    l32i    a8, a8, 192
    addi    a10, a10, 72
    callx8  a8
    L32R    a10, lit_503b3c
    addi.n  a6, a6, 1
    extui   a6, a6, 0, 8
    bge     a6, a3, .Lb_523a9c
.Lb_523a94:
    addi.n  a4, a4, 1
    extui   a4, a4, 0, 8
    bnei    a4, 4, .Lb_523a3b
.Lb_523a9c:
    l32i.n  a8, a10, 0
    s8i     a6, a2, 0
    l32i.n  a9, a8, 8
    s8i     a9, a2, 2
    l32i.n  a8, a8, 12
    s8i     a8, a2, 3
    retw.n
    .size wow_get_list_fill, . - wow_get_list_fill

# ---- wow_filter_match  (code 0x923ab0, data view 0x523ab0, 81 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o523ab0, "ax", @progbits
    .balign 4
    .global wow_filter_match
    .type wow_filter_match, @function
wow_filter_match:
    entry   a1, 32
    l32i.n  a6, a3, 0
    l8ui    a8, a2, 2
    l32i.n  a6, a6, 16
    l8ui    a7, a2, 3
    l16ui   a3, a6, 44
    add.n   a9, a7, a8
    bltu    a3, a8, .Lb_523afd
    blt     a3, a9, .Lb_523afd
    beqz.n  a8, .Lb_523aef
    l32i.n  a10, a6, 40
    movi.n  a3, 0
    add     a7, a7, a10
    .begin transform             # the assembler keeps the loop body aligned (adds NOP.N only when code moves)
    loopnez a8, .Lb_523aec
    .end transform
    add.n   a11, a2, a3
    add.n   a12, a7, a3
    l8ui    a12, a12, 0
    l8ui    a13, a11, 4
    l8ui    a11, a11, 68
    and     a12, a12, a13
    bne     a11, a12, .Lb_523af1
    addi.n  a3, a3, 1
    extui   a3, a3, 0, 8
.Lb_523aec:
    j       .Lb_523af1
.Lb_523aef:
    movi.n  a3, 0
.Lb_523af1:
    sub     a5, a8, a3
    movi.n  a4, 1
    movi.n  a2, 0
    moveqz  a2, a4, a5
    retw.n
.Lb_523afd:
    movi.n  a2, 0
    retw.n
    .size wow_filter_match, . - wow_filter_match

# ---- wow_rx_gate  (code 0x923b04, data view 0x523b04, 143 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o523b04, "ax", @progbits
    .balign 4
    .global wow_rx_gate
    .type wow_rx_gate, @function
wow_rx_gate:
    entry   a1, 32
    L32R    a6, lit_503b3c
    l32i.n  a9, a6, 0
    l32i.n  a8, a9, 12
    addi    a5, a9, 28
    addi.n  a8, a8, -1
    beqz    a8, .Lb_523b8f
    beqz    a2, .Lb_523b8f
    l32i.n  a10, a9, 8
    movi.n  a4, 0
    beqz    a10, .Lb_523b72
    movi.n  a2, 0
.Lb_523b22:
    movi    a12, 132
    mul16u  a12, a4, a12
    add.n   a12, a5, a12
    l8ui    a11, a12, 4
    beqz.n  a11, .Lb_523b67
    addi.n  a10, a12, 4
    mov.n   a11, a3
    call8   wow_filter_match
    mov.n   a2, a10
    beqz.n  a10, .Lb_523b67
    l32i.n  a14, a6, 0
    l8ui    a13, a14, 26
    addi.n  a13, a13, 1
    s8i     a13, a14, 26
    call8   wow_signal_host_wake
.Lb_523b47:
    bnez    a2, .Lb_523b8d
    l32i.n  a15, a6, 0
    l32i.n  a14, a15, 20
    addi.n  a14, a14, 1
    s8i     a14, a15, 20
    srli    a14, a14, 8
    s8i     a14, a15, 21
    srli    a14, a14, 8
    s8i     a14, a15, 22
    srli    a14, a14, 8
    s8i     a14, a15, 23
    retw.n
.Lb_523b67:
    addi.n  a4, a4, 1
    extui   a4, a4, 0, 8
    bnei    a4, 4, .Lb_523b22
    j       .Lb_523b47
.Lb_523b72:
    l32i.n  a8, a9, 20
    movi.n  a2, 0
    addi.n  a8, a8, 1
    s8i     a8, a9, 20
    srli    a8, a8, 8
    s8i     a8, a9, 21
    srli    a8, a8, 8
    s8i     a8, a9, 22
    srli    a8, a8, 8
    s8i     a8, a9, 23
.Lb_523b8d:
    retw.n
.Lb_523b8f:
    movi.n  a2, 1
    retw.n
    .size wow_rx_gate, . - wow_rx_gate

# ---- wow_read_dset_config  (code 0x923b94, data view 0x523b94, 86 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o523b94, "ax", @progbits
    .balign 4
    .global wow_read_dset_config
    .type wow_read_dset_config, @function
wow_read_dset_config:
    entry   a1, 0x130
    L32R    a2, lit_5031e8
    mov.n   a10, a1
    L32R    a11, lit_503b60
    movi    a12, 0x100
    call8   cmnos_memcpy
    movi    a10, 144
    addmi   a11, a1, 0x100
    l32i    a8, a2, 0x16c
    mov.n   a11, a11
    callx8  a8
    beqz.n  a10, .Lb_523bb9
.Lb_523bb5:
    movi.n  a2, -1
    retw.n
.Lb_523bb9:
    l32i    a8, a2, 0x174
    l32i    a10, a1, 0x100
    callx8  a8
    movi.n  a11, 0
    mov.n   a13, a1
    mov.n   a12, a10
    l32i    a8, a2, 0x170
    l32i    a10, a1, 0x100
    callx8  a8
    bnez    a10, .Lb_523bb5
    mov.n   a11, a1
    L32R    a10, lit_503b3c
    movi.n  a12, 4
    l32i.n  a10, a10, 0
    l32i    a8, a2, 192
    addi    a10, a10, 16
    callx8  a8
    movi.n  a2, 0
    retw.n
    .size wow_read_dset_config, . - wow_read_dset_config

# ---- wow_stats_get  (code 0x923bec, data view 0x523bec, 38 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o523bec, "ax", @progbits
    .balign 4
    .global wow_stats_get
    .type wow_stats_get, @function
wow_stats_get:
    entry   a1, 32
    bgeui   a3, 8, .Lb_523bf6
    movi.n  a2, 0
    retw.n
.Lb_523bf6:
    mov.n   a10, a2
    movi.n  a12, 8
    L32R    a11, lit_503b3c
    L32R    a8, lit_5031e8
    l32i.n  a11, a11, 0
    l32i    a8, a8, 192
    addi    a11, a11, 20
    callx8  a8
    call8   wow_stats_clear
    movi.n  a2, 8
    retw.n
    .size wow_stats_get, . - wow_stats_get

# ---- htc_held_msg_pop  (code 0x923c14, data view 0x523c14, 81 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o523c14, "ax", @progbits
    .balign 4
    .global htc_held_msg_pop
    .type htc_held_msg_pop, @function
htc_held_msg_pop:
    entry   a1, 32
    l32i.n  a6, a2, 8
    L32R    a7, lit_5032e0
    beqz.n  a6, .Lb_523c52
    mov.n   a4, a6
    beqz.n  a6, .Lb_523c3a
.Lb_523c22:
    l8ui    a5, a4, 10
    bbci    a5, 7, .Lb_523c4a
    l32i.n  a3, a4, 0
    extui   a5, a5, 0, 7
    s8i     a5, a4, 10
    s32i.n  a3, a2, 8
    movi.n  a5, 0
    bnez.n  a3, .Lb_523c38
    s32i.n  a5, a2, 12
.Lb_523c38:
    s32i.n  a5, a4, 0
.Lb_523c3a:
    bnez.n  a4, .Lb_523c46
.Lb_523c3c:
    memw
    addi.n  a8, a7, 1
    l32i.n  a8, a8, 0
    memw
.Lb_523c46:
    mov.n   a2, a6
    retw.n
.Lb_523c4a:
    l32i.n  a4, a4, 0
    bnez    a4, .Lb_523c22
    j       .Lb_523c3c
.Lb_523c52:
    l32i.n  a9, a2, 12
    movi.n  a2, 0
    beqz.n  a9, .Lb_523c63
    L32R    a10, lit_503b64
    memw
    l32i.n  a10, a10, 0
    memw
.Lb_523c63:
    retw.n
    .size htc_held_msg_pop, . - htc_held_msg_pop

# ---- htc_resume_recv  (code 0x923c68, data view 0x523c68, 95 bytes)  found by: pointer in data
#      module -; name confidence medium; callers=2; cmnos dispatch slot 0x204 (live dump)
    .section .text.o523c68, "ax", @progbits
    .balign 4
    .global htc_resume_recv
    .type htc_resume_recv, @function
htc_resume_recv:
    entry   a1, 32
    subx8   a3, a2, a2
    movi.n  a14, -1
    ssl     a2
    movi.n  a4, 1
    L32R    a5, lit_503b68
    sll     a4, a4
    l32i.n  a9, a5, 0
    xor     a14, a4, a14
    bnez.n  a9, .Lb_523c9f
    L32R    a9, lit_5031e8
    l32i    a9, a9, 0x20c
    l32i.n  a9, a9, 0
    s32i.n  a9, a5, 0
    bnez.n  a9, .Lb_523c9f
    L32R    a12, lit_5032e0
    L32R    a11, lit_5032e8
    L32R    a10, lit_503b6c
    memw
    l32i.n  a10, a10, 0
    memw
.Lb_523c9f:
    l32i    a13, a9, 0x270
    addx4   a3, a3, a9
    and     a13, a13, a14
    s32i    a13, a9, 0x270
.Lb_523cab:
    mov.n   a10, a3
    call8   htc_held_msg_pop
    mov.n   a11, a10
    beqz.n  a10, .Lb_523cc5
    l32i.n  a8, a3, 4
    l32i.n  a8, a8, 4
    mov.n   a10, a2
    callx8  a8
    l32i.n  a9, a5, 0
    l32i    a9, a9, 0x270
    bnone   a9, a4, .Lb_523cab
.Lb_523cc5:
    retw.n
    .size htc_resume_recv, . - htc_resume_recv

# ---- htc_install_resume_recv  (code 0x923cc8, data view 0x523cc8, 13 bytes)  found by: call
#      module -; name confidence low; callers=2; wrapper->htc_resume_recv
    .section .text.o523cc8, "ax", @progbits
    .balign 4
    .global htc_install_resume_recv
    .type htc_install_resume_recv, @function
htc_install_resume_recv:
    entry   a1, 32
    L32R    a3, lit_503b70
    L32R    a2, lit_503b74
    s32i.n  a2, a3, 4
    retw.n
    .size htc_install_resume_recv, . - htc_install_resume_recv

# ---- cmnos_timer_overdue_check  (code 0x923cd8, data view 0x523cd8, 59 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o523cd8, "ax", @progbits
    .balign 4
    .global cmnos_timer_overdue_check
    .type cmnos_timer_overdue_check, @function
cmnos_timer_overdue_check:
    entry   a1, 32
    movi.n  a2, 0
    L32R    a6, lit_503288
    L32R    a3, lit_503b78
    memw
    l32i.n  a3, a3, 0
    l32i    a4, a6, 0x25c
    beqz.n  a3, .Lb_523d11
    l32i.n  a5, a3, 4
    movi    a8, 0x147
    sub     a5, a5, a4
    add.n   a5, a5, a8
    bgei    a5, 1, .Lb_523d11
    memw
    movi.n  a11, 1
    s32i    a11, a6, 0x264
    L32R    a9, lit_503b7c
    memw
    l32i.n  a8, a9, 4
    l32i    a10, a6, 0x264
    addi.n  a8, a8, 1
    s32i.n  a8, a9, 4
.Lb_523d11:
    retw.n
    .size cmnos_timer_overdue_check, . - cmnos_timer_overdue_check

# ---- cmnos_timer_overdue_hook  (code 0x923d14, data view 0x523d14, 18 bytes)  found by: pointer in data
#      module -; name confidence medium; callers=2; cmnos dispatch slot 0x88 (live dump)
    .section .text.o523d14, "ax", @progbits
    .balign 4
    .global cmnos_timer_overdue_hook
    .type cmnos_timer_overdue_hook, @function
cmnos_timer_overdue_hook:
    entry   a1, 32
    call8   cmnos_timer_overdue_check
    L32R    a8, lit_503b7c
    l32i.n  a8, a8, 8
    callx8  a8
    mov.n   a2, a10
    retw.n
    .size cmnos_timer_overdue_hook, . - cmnos_timer_overdue_hook

# ---- cmnos_timer_dispatch_lf1  (code 0x923d28, data view 0x523d28, 141 bytes)  found by: pointer in data
#      module -; name confidence low; callers=3
    .section .text.o523d28, "ax", @progbits
    .balign 4
    .global cmnos_timer_dispatch_lf1
    .type cmnos_timer_dispatch_lf1, @function
cmnos_timer_dispatch_lf1:
    entry   a1, 32
    L32R    a4, lit_5031e8
    l32i    a8, a4, 124
    callx8  a8
    L32R    a5, lit_503b78
    L32R    a6, lit_503288
    memw
    movi.n  a11, -1
    L32R    a11, lit_503b80
    mov.n   a3, a10
    addi    a7, a11, -24
    l32i.n  a10, a11, 0
    l32i    a9, a6, 0x25c
    addi.n  a10, a10, 1
    s32i.n  a10, a11, 0
.Lb_523d50:
    l32i.n  a2, a5, 0
    beqz    a2, .Lb_523da9
    l32i.n  a10, a2, 4
    sub     a12, a10, a9
    bgei    a12, 1, .Lb_523da1
    l32i    a8, a4, 128
    movi.n  a9, -1
    l32i.n  a11, a2, 12
    s32i.n  a11, a7, 16
    s32i.n  a2, a7, 12
    l32i.n  a10, a2, 0
    s32i.n  a10, a5, 0
    mov.n   a10, a3
    s32i.n  a9, a2, 0
    callx8  a8
    mov.n   a10, a2
    l32i.n  a8, a2, 12
    l32i.n  a11, a2, 16
    callx8  a8
    l32i    a8, a4, 124
    callx8  a8
    l32i.n  a9, a2, 0
    mov.n   a3, a10
    bnei    a9, -1, .Lb_523d98
    l32i.n  a12, a2, 8
    beqz.n  a12, .Lb_523d98
    l32i.n  a10, a2, 4
    mov.n   a11, a2
    add.n   a10, a10, a12
    s32i.n  a10, a2, 4
    call8   cmnos_timer_insert
.Lb_523d98:
    memw
    l32i    a9, a6, 0x25c
    j       .Lb_523d50
.Lb_523da1:
    beqz.n  a2, .Lb_523da9
    or      a1, a1, a1
    call8   cmnos_timer_program_lf1
.Lb_523da9:
    l32i    a8, a4, 128
    mov.n   a10, a3
    callx8  a8
    movi.n  a2, 1
    retw.n
    .size cmnos_timer_dispatch_lf1, . - cmnos_timer_dispatch_lf1

# ---- cmnos_timer_wdt_rescue  (code 0x923db8, data view 0x523db8, 56 bytes)  found by: pointer in data
#      module -; name confidence low; callers=2
    .section .text.o523db8, "ax", @progbits
    .balign 4
    .global cmnos_timer_wdt_rescue
    .type cmnos_timer_wdt_rescue, @function
cmnos_timer_wdt_rescue:
    entry   a1, 32
    L32R    a10, lit_503b7c
    l32i.n  a9, a10, 20
    addi.n  a9, a9, 1
    s32i.n  a9, a10, 20
    movi.n  a4, 1
    L32R    a3, lit_503288
    memw
    s32i    a4, a3, 0x264
    memw
    l32i    a8, a3, 0x264
    call8   cmnos_wdt_kick
    memw
    s32i    a4, a3, 0x240
    movi.n  a11, 0
    memw
    s32i    a11, a3, 0x234
    movi.n  a2, 1
    memw
    l32i    a10, a3, 0x234
    retw.n
    .size cmnos_timer_wdt_rescue, . - cmnos_timer_wdt_rescue

# ---- cmnos_timer_set_compare_lf1  (code 0x923df0, data view 0x523df0, 34 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o523df0, "ax", @progbits
    .balign 4
    .global cmnos_timer_set_compare_lf1
    .type cmnos_timer_set_compare_lf1, @function
cmnos_timer_set_compare_lf1:
    entry   a1, 32
    L32R    a3, lit_503288
    memw
    s32i    a2, a3, 0x258
    movi.n  a4, 4
    memw
    l32i    a8, a3, 0x258
    memw
    s32i    a4, a3, 0x260
    memw
    l32i    a3, a3, 0x260
    retw.n
    .size cmnos_timer_set_compare_lf1, . - cmnos_timer_set_compare_lf1

# ---- cmnos_timer_program_lf1  (code 0x923e14, data view 0x523e14, 54 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o523e14, "ax", @progbits
    .balign 4
    .global cmnos_timer_program_lf1
    .type cmnos_timer_program_lf1, @function
cmnos_timer_program_lf1:
    entry   a1, 32
    mov.n   a10, a2
    call8   cmnos_timer_set_compare_lf1
    L32R    a10, lit_503288
    memw
    l32i    a9, a10, 0x25c
    movi.n  a11, 0
    sub     a9, a2, a9
    addi    a8, a9, -4
    bgei    a8, 1, .Lb_523e48
    bgei    a9, 1, .Lb_523e43
    memw
    movi.n  a13, 1
    s32i    a13, a10, 0x264
    memw
    l32i    a12, a10, 0x264
    retw.n
.Lb_523e43:
    addi.n  a10, a2, 8
    call8   cmnos_timer_set_compare_lf1
.Lb_523e48:
    retw.n
    .size cmnos_timer_program_lf1, . - cmnos_timer_program_lf1

# ---- cmnos_timer_lf1_init  (code 0x923eb8, data view 0x523eb8, 44 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o523eb8, "ax", @progbits
    .balign 4
    .global cmnos_timer_lf1_init
    .type cmnos_timer_lf1_init, @function
cmnos_timer_lf1_init:
    entry   a1, 32
    movi.n  a10, 19
    L32R    a8, lit_5031e8
    L32R    a11, lit_503b90
    l32i    a8, a8, 100
    movi.n  a12, 0
    callx8  a8
    memw
    L32R    a9, lit_503288
    movi.n  a10, 0
    s32i    a10, a9, 0x260
    memw
    s32i    a10, a9, 0x264
    memw
    l32i    a9, a9, 0x264
    retw.n
    .size cmnos_timer_lf1_init, . - cmnos_timer_lf1_init

# ---- cmnos_timer_service_install  (code 0x923f14, data view 0x523f14, 65 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o523f14, "ax", @progbits
    .balign 4
    .global cmnos_timer_service_install
    .type cmnos_timer_service_install, @function
cmnos_timer_service_install:
    entry   a1, 32
    L32R    a9, lit_503b94
    L32R    a11, lit_503b7c
    L32R    a2, lit_5031e8
    movi.n  a12, 1
    l32i    a8, a2, 100
    s32i.n  a12, a11, 0
    l32i    a10, a2, 136
    s32i    a9, a2, 136
    s32i.n  a10, a11, 8
    movi.n  a12, 0
    movi.n  a10, 18
    L32R    a11, lit_503b90
    callx8  a8
    L32R    a14, lit_503b98
    L32R    a13, lit_503b9c
    s32i.n  a13, a14, 52
    call8   cmnos_timer_lf1_init
    L32R    a8, lit_503ba4
    L32R    a15, lit_503ba8
    L32R    a9, lit_503ba0
    s32i    a9, a2, 76
    s32i    a15, a8, 0x180
    retw.n
    .size cmnos_timer_service_install, . - cmnos_timer_service_install

# ---- whal_beacon_timers_disable  (code 0x923f58, data view 0x523f58, 26 bytes)  found by: call
#      module -; name confidence low; callers=2
    .section .text.o523f58, "ax", @progbits
    .balign 4
    .global whal_beacon_timers_disable
    .type whal_beacon_timers_disable, @function
whal_beacon_timers_disable:
    entry   a1, 32
    movi    a4, -50
    L32R    a3, lit_503bac
    memw
    l32i    a2, a3, 64
    memw
    and     a2, a2, a4
    s32i    a2, a3, 64
    retw.n
    .size whal_beacon_timers_disable, . - whal_beacon_timers_disable
