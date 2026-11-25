/* co_cancel_op.c - FIXED C for the stock function co_cancel_op: cancels the active channel operation, tells the lock owner, and undoes a lingering off-channel state (fix F-100) */
/*
 * @replaces co_cancel_op 0x524f2c
 * @fix F-100 after the cancel callback, with no operation active, flags 0x04 (fake sleep announced) or 0x08 (data
 *            queues paused) still set: connected, co_return_to_home() (the stock return path: back to the home
 *            channel, fake sleep off, queues resumed); not connected, the same two steps of that path directly
 *            (pm_set_powermode(4, 6), txrx_resume_data_txq(15), each logged and cleared as the return path does).
 *            Stock cleared only 0x01, 0x02, 0x10 and relied on the client's end callback to return home, so a
 *            client that did not (a cancel while disconnected, a pre-empted lock owner between operations) left the
 *            data queues paused and the access point told the station sleeps
 *
 * Stock:      0x524f2c (code view 0x924f2c), 252 bytes, text/co.S; the equivalent C is c\co_cancel_op.c.
 * What:       reads the lock owner's cancel callback co_ctx+32 and wlan co_ctx+0. When an operation is active
 *             (co_ctx+4): logs CO_CANCEL_OP (tag 0xa80a0000) with (state & 1, state & 2) of the state word
 *             co_ctx+64; stops the dwell timer co_dwell_timer (cmnos slot 0x138); bit 0x1 (data queues
 *             draining): txrx_wait_for_txq_drain(wlan, 0, 1), logs (tag 0x680d0000, state << 16 | 0x100),
 *             clears it. Connected (cm_get_state_flags bit 0) and bit 0x2 (waiting for the null frame): asserts
 *             (ROM 0x4e1b31) unless co_ctx+72 is the home channel; pm_set_powermode(4, 6); logs (| 0x200);
 *             clears it. Bit 0x10 (changing): logs (| 0x1000), clears it, asserts (ROM 0x4e1bd1) unless
 *             co_ctx+68 is 1, co_ctx+68 = 0, pm_set_powermode(1, 6). Then co_op_end(16). Always: the cancel
 *             callback (co_ctx+36, 16) when set. Then the fix (above), only when co_ctx+4 reads 0 after the
 *             callbacks (co_op_end clears it; a callback that started a new operation keeps it, and the return
 *             path would assert then).
 * Trigger:    no operation active after the callbacks with flags 0x04 or 0x08 set (fixes\hints\co_cancel_op.py).
 * Parameters: none.
 * Returns:    nothing.
 */
#include "fw.h"


void co_cancel_op(void)
{
    u8 *c = co_ctx;
    void (*cancel_cb)() = *(void (**)())(c + 32);
    u32 active = *(u32 *)(c + 4);
    u32 wlan = *(u32 *)(c + 0);
    u32 fl, s;

    if (active != 0) {
        fl = *(u32 *)(c + 64);
        dbglog2(0xa80a0000, fl & 1, fl & 2);
        CMNOS_CALL(0x138)(co_dwell_timer);
        if (*(u32 *)(c + 64) & 1) {
            txrx_wait_for_txq_drain((u8 *)wlan, 0, 1);
            dbglog1(0x680d0000, (*(u32 *)(c + 64) << 16) | 0x100);
            *(u32 *)(c + 64) &= ~1u;
        }
        s = cm_get_state_flags();
        fl = *(u32 *)(c + 64);
        if ((s & 1) && (fl & 2)) {
            if (*(u32 *)(c + 72) != (u32)cm_get_home_channel())
                FW_ASSERT_TRAP(0x4e1b31);
            pm_set_powermode(4, 6);
            dbglog1(0x680d0000, (*(u32 *)(c + 64) << 16) | 0x200);
            fl = *(u32 *)(c + 64) & ~2u;
            *(u32 *)(c + 64) = fl;
        }
        if (fl & 16) {
            u32 v68;

            dbglog1(0x680d0000, (fl << 16) | 0x1000);
            v68 = *(u32 *)(c + 68);
            *(u32 *)(c + 64) &= ~16u;
            if (v68 != 1)
                FW_ASSERT_TRAP(0x4e1bd1);
            *(u32 *)(c + 68) = 0;
            pm_set_powermode(1, 6);
        }
        co_op_end(16);
    }
    if (cancel_cb)
        cancel_cb(*(u32 *)(c + 36), 16);
    /* F-100: undo what the cancel left, once no operation is active */
    if (*(u32 *)(c + 4) == 0 && (*(u32 *)(c + 64) & 0x0c) != 0) {
        if (cm_get_state_flags() & 1) {
            co_return_to_home();
        } else {
            if (*(u32 *)(c + 64) & 4) {
                pm_set_powermode(4, 6);
                dbglog1(0x680d0000, (*(u32 *)(c + 64) << 16) | 0x400);
                *(u32 *)(c + 64) &= ~4u;
            }
            if (*(u32 *)(c + 64) & 8) {
                txrx_resume_data_txq(15);
                dbglog1(0x680d0000, (*(u32 *)(c + 64) << 16) | 0x800);
                *(u32 *)(c + 64) &= ~8u;
            }
        }
    }
}
