/* txrx_ibss_peer_assign_queue.c - FIXED C for the stock function txrx_ibss_peer_assign_queue: gives an IBSS peer a hardware queue of its own for a frame (fix F-054) */
/*
 * @replaces txrx_ibss_peer_assign_queue 0x521d28
 * @fix F-054 the search tests the owner word of the queue it examines (txrx+0x6d8+4*cand); stock read the
 *            owner of the previous value of q (4 at first: txrx+0x6e8, past the owners), so it stopped on
 *            the first queue with an empty list even when that queue had an owner and a later empty queue
 *            had none, and then took the queue from its owner (txrx_ibss_queue_evict_peer)
 * @trigger 0x521d58..0x521d5d
 *
 * Stock:      0x521d28 (code view 0x921d28), 161 bytes, text/unassigned_520000.S
 * What:       fl = node halfword +210 (read first); q = its bits 2..4; when the owner word txrx+0x6d8+4q is
 *             already node, it is kept. Otherwise the queues 1..3 are searched: a queue whose record
 *             (word txrx+0x380+4c) has an empty list (word +8 == 0) becomes q when the owner word of the
 *             PREVIOUS value of q (4 at first, i.e. txrx+0x6e8, past the three owners) is 0 (the search stops)
 *             or not (the search goes on, but q stays that queue: FLAW, the owner of the chosen queue is never
 *             tested). No queue (q still 4): node+210 = (fl & ~0x100) | 0x800,
 *             pm_adhoc_peer_clear_active(wlan, node), returns 0. Else txrx_ibss_queue_evict_peer(wlan, q, 1)
 *             takes it from its owner. Then (both ways): owner word = node, node word +164 = frame, node+210
 *             bits 2..4 = q, cmnos slot 0x138(node+188) (cancels the node's timer), returns 1.
 * Parameters: wlan - passed through; frame - the frame in flight; node - the peer.
 * Returns:    1 when the peer has a queue, else 0.
 * Kind:       a search loop; calls; field updates in the stock order.
 */
#include "fw.h"


s32 txrx_ibss_peer_assign_queue(void *wlan, void *frame, u8 *node)
{
    u32 fl = *(u16 *)(node + 210);
    u8 *ctx, *slot;
    u32 q;

    FW_ORDER();
    ctx = CONV14_TXRX();
    q = (fl >> 2) & 7;
    slot = ctx + q * 4 + 0x6d8;
    if (*(u8 **)slot != node) {
        u32 cand = 1;
        int i;

        q = 4;
        for (i = 0; i < 3; i++) {
            u8 *rec = *(u8 **)(ctx + 4 + i * 4 + 0x380);

            if (*(u32 *)(rec + 8) == 0) {
                u32 o = *(u32 *)(ctx + cand * 4 + 0x6d8);     /* F-054: stock "q * 4" (the previous q) */

                q = cand;
                if (o == 0)
                    break;
            }
            cand++;
        }
        if (q >= 4) {
            *(u16 *)(node + 210) = (u16)((fl & 0xfffffeff) | 0x800);
            pm_adhoc_peer_clear_active(wlan, node);
            return 0;
        }
        txrx_ibss_queue_evict_peer(wlan, q, 1);
        slot = CONV14_TXRX() + q * 4 + 0x6d8;
    }
    *(u8 **)slot = node;
    FW_ORDER();
    *(void **)(node + 164) = frame;
    FW_ORDER();
    fl = *(u16 *)(node + 210);
    FW_ORDER();
    *(u16 *)(node + 210) = (u16)((fl & 0xffffffe3) | (q & 7) << 2);
    FW_ORDER();
    CMNOS_CALL(0x138)(node + 188);
    return 1;
}
