/* co_start_op.c - FIXED C for the stock function co_start_op: starts a channel operation (an off-channel dwell): records it, keeps the chip awake, pauses data and drains the transmit queues (fix F-155) */
/*
 * @replaces co_start_op 0x524960
 * @fix F-155 the CO_START_OP1 log (tag 0xa8030000) carries start_cb as its first word; stock moved start_cb to a9
 *            (0x524966 mov.n a9, a4) and the CALL0 get-PC idiom then overwrote a9 with a0 (0x524998 mov.n a9, a0)
 *            before the log took it (mov.n a11, a9), so the log carried the raw return register
 * @trigger 0x924998 (every start that is not refused as busy)
 *
 * Stock:      0x524960 (code view 0x924960), 321 bytes, text/co.S
 * What:       an operation already set up (word co_ctx+4): dbglog CO_START_OP2 (0x68040000)(co_ctx+16), returns
 *             13. Otherwise dbglog CO_START_OP1 (0xa8030000) with two words: the raw a0 at entry (the return
 *             address with the window-increment bits on top; the stock code means start_cb there but its
 *             register was reused for the CALL0 idiom, see the notes) and the caller's return address. Then
 *             co_ctx+8 = dwell_ms, +12 = arg, +20 = end_cb, +16 = start_cb, +4 = chan_rec; asserts co_ctx+68 was
 *             0 (0x4e0821) and sets it to 1; pm_set_powermode(2, 6) (stay awake); home = cm_get_home_channel();
 *             asserts the state word co_ctx+64 is 0 or has bit 2 (0x4e08a1); dbglog 0x680d0000 (state << 16 |
 *             0x101); state |= 1, dbglog (state << 16 | 0x1001); state |= 16. Connected (cm_get_state_flags()
 *             bit 0), on the home channel (co_ctx+72 == home) and not (connected and state bit 2): pause the
 *             data queues (txrx_pause_data_txq(15)), dbglog (state << 16 | 0x801), state |= 8, and
 *             txrx_wait_for_txq_drain(dev, co_ctx+60, 1): unless it answers 5 (pending; the drain callback
 *             follows) co_drain_tx_complete_cb(dev) at once. Otherwise txrx_wait_for_txq_drain(dev, 0, 1) and
 *             co_drain_tx_complete_cb(dev).
 * Parameters: chan_rec - the channel to visit; dwell_ms; start_cb, end_cb - called at the start and the end;
 *             arg - their argument.
 * Returns:    0, or 13 (busy).
 * Kind:       the debug log with the get-PC idiom (CALL0); the assertion idiom.
 */
#include "fw.h"


#define CO_STATE (*(u32 *)(co_ctx + 64))

int co_start_op(const void *chan_rec, u32 dwell_ms, void *start_cb, void *end_cb, void *arg)
{
    void *dev = *(void **)(co_ctx + 0);
    u32 busy, home, st;

    if (*(u32 *)(co_ctx + 4) != 0) {
        dbglog1(0x68040000, *(u32 *)(co_ctx + 16));
        return 13;
    }
    dbglog2(0xa8030000, (u32)start_cb, FW_RETURN_ADDRESS());
    *(u32 *)(co_ctx + 8) = dwell_ms;
    FW_ORDER();
    *(void **)(co_ctx + 12) = arg;
    FW_ORDER();
    busy = *(u32 *)(co_ctx + 68);
    FW_ORDER();
    *(void **)(co_ctx + 20) = end_cb;
    FW_ORDER();
    *(void **)(co_ctx + 16) = start_cb;
    FW_ORDER();
    *(const void **)(co_ctx + 4) = chan_rec;
    if (busy != 0)
        FW_ASSERT_TRAP(0x4e0821);
    *(u32 *)(co_ctx + 68) = 1;
    pm_set_powermode(2, 6);
    home = (u32)cm_get_home_channel();
    st = CO_STATE;
    if (st != 0 && !(st & 4))
        FW_ASSERT_TRAP(0x4e08a1);
    dbglog1(0x680d0000, (st << 16) | 0x101);
    st = CO_STATE | 1;
    CO_STATE = st;
    dbglog1(0x680d0000, (st << 16) | 0x1001);
    CO_STATE = CO_STATE | 16;
    if (!(cm_get_state_flags() & 1))
        goto drain_now;
    if (*(u32 *)(co_ctx + 72) != home)
        goto drain_now;
    if ((cm_get_state_flags() & 1) && (CO_STATE & 4))
        goto drain_now;
    txrx_pause_data_txq(15);
    dbglog1(0x680d0000, (CO_STATE << 16) | 0x801);
    {
        u32 t = *(u32 *)(co_ctx + 60);

        FW_ORDER();
        CO_STATE = CO_STATE | 8;
        if (txrx_wait_for_txq_drain(dev, t, 1) != 5)
            co_drain_tx_complete_cb(dev);
    }
    return 0;
drain_now:
    txrx_wait_for_txq_drain(dev, 0, 1);
    co_drain_tx_complete_cb(dev);
    return 0;
}
