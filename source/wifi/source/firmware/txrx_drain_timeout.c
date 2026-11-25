/* txrx_drain_timeout.c - FIXED C for the stock function txrx_drain_timeout: the drain timer's callback, flushes what is still queued on every queue and reports the drain (fix F-031) */
/*
 * @replaces txrx_drain_timeout 0x52047c
 * @fix F-031 the flush mask is 1 << i (stock 1 >> i flushed queue 0 only; queues 1..4 got mask 0)
 *
 * Stock:      0x52047c (code view 0x92047c), 62 bytes, text/txrx.S; the equivalent C is c\txrx_drain_timeout.c.
 * What:       logs 0x100f0000 (WAIT_FORTXQ_DRAIN_TIMEOUT); for the queues i = 0..4 whose hardware-pending
 *             count (txrx + 0xf8 + 0x18*i + 4) is not zero calls txrx_flush_txqs(wlan, 1 << i); then
 *             txrx_indicate_q_drained().
 * Trigger:    a queue 1..4 with a pending count: the stock call txrx_flush_txqs(wlan, 0) (the fix hint's
 *             trigger(), fixes\hints\txrx_drain_timeout.py).
 * Parameters: timer - unused; wlan - the timer's argument.
 * Returns:    nothing.
 */
#include "fw.h"

void txrx_drain_timeout(void *timer, void *wlan)
{
    u8 i = 0;

    (void)timer;
    dbglog0(0x100f0000);
    do {
        if (*(u32 *)(CONV13_TXRX() + i * 24 + 252) != 0)
            txrx_flush_txqs(wlan, (u8)(1 << i));
        i++;
    } while (i != 5);
    txrx_indicate_q_drained();
}
