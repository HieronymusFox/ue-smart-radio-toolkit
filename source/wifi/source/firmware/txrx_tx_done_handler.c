/* txrx_tx_done_handler.c - FIXED C for the stock function txrx_tx_done_handler: the transmit-done interrupt handler, reaps every queue that has completions and marks a queue again when its reap must be retried (fix F-099) */
/*
 * @replaces txrx_tx_done_handler 0x5212a8
 * @fix F-099 a reap that returns 24 (the hardware still held a finished descriptor after 1,001 polls) sets the
 *            queue's done bit again in the interrupt shadow (u16 at shadow+4, the bits whal_intr_test_clear_queue
 *            tests and clears), so the dispatcher's second call (wlan_intr_dispatch keeps cause 2 pending, same fix)
 *            reaps that queue; stock had cleared the bit before the reap, so the retry found nothing to do.
 *            Bounded to one retry: not when the call is itself the retry (bit 2 of wlan_intr_causes[1] set)
 *
 * Stock:      0x5212a8 (code view 0x9212a8), 157 bytes, text/txrx.S; the equivalent C is c\txrx_tx_done_handler.c.
 * What:       for the queues i = 0..4 that exist (bit i of txrx+244): when WHAL +120(i) (test and clear the
 *             queue's done bit) is not 0, txrx_tx_reap_queue(wlan, 1 << i), a result of 24 kept as the return
 *             value and (the fix) the done bit set again: shadow = word +0x1a0 of the HAL context at
 *             whal_ram_ctx+0 (the shadow whal_intr_get_pending_ram fills), u16 shadow+4 |= 1 << i. While every
 *             queue seen so far has no frame pending in the hardware (record word +4 of txrx + 248 + 0x18*i),
 *             "all empty" stays set. When all are empty: btcoex_ibss_txq_event(wlan, 2); drain state txrx+0x974
 *             1 -> txrx_indicate_q_drained(); state 2 (read again) and the data hold queues empty -> state 0 and
 *             the callback txrx+0x988(wlan).
 * Trigger:    a reap returning 24, i.e. the stock function returning 24 (fixes\hints\txrx_tx_done_handler.py).
 * Parameters: wlan - the wlan context.
 * Returns:    24 when a reap reported a stall, else 0.
 */
#include "fw.h"

s32 txrx_tx_done_handler(void *wlan)
{
    s32 r = 0;
    u32 all_empty = 1;
    u32 i;

    for (i = 0; i != 5; i++) {
        u8 *ctx = CONV13_TXRX();
        u32 bit = 1u << i;

        if (*(u32 *)(ctx + 244) & bit) {
            u8 *q = ctx + i * 24 + 248;

            if (CONV13_HAL(120)(i)) {
                if (txrx_tx_reap_queue(wlan, bit) == 24) {
                    /* bounded: only on the first pass; on the dispatcher's retry pass
                       (cause 2 already kept pending in wlan_intr_causes[1]) a second give-up waits for the next
                       transmit interrupt as stock did. Unbounded, a queue the hardware keeps holding made an
                       immediate retry loop that took the link down on the chip (95_flaw_fixes.md section 3) */
                    if ((((u32 *)wlan_intr_causes)[1] & 2) == 0) {
                        u8 *s = *(u8 **)(*(u8 **)whal_ram_ctx + 0x1a0);

                        r = 24;
                        *(u16 *)(s + 4) = *(u16 *)(s + 4) | (u16)bit;
                    }
                }
            }
            if (all_empty && *(u32 *)(q + 4) != 0)
                all_empty = 0;
        }
    }
    if (all_empty) {
        u32 s;

        btcoex_ibss_txq_event(wlan, 2);
        s = *(u32 *)(CONV13_TXRX() + 0x780 + 0x1f4);
        if (s == 1) {
            txrx_indicate_q_drained();
            s = *(u32 *)(CONV13_TXRX() + 0x780 + 0x1f4);
        }
        if (s == 2 && txrx_data_holdq_all_empty(15)) {
            u8 *t = CONV13_TXRX() + 0x780;
            void (*cb)() = *(void (**)())(t + 0x208);

            FW_ORDER();         /* the stock reads the callback before it clears the state */
            *(u32 *)(t + 0x1f4) = 0;
            cb(wlan);
        }
    }
    return r;
}
