/* txrx_hw_holdq_flush.c - FIXED C for the stock function txrx_hw_holdq_flush (fix F-056): sends the frames held in one hardware hold queue */
/*
 * @replaces txrx_hw_holdq_flush 0x52057c
 * @fix F-056 a frame that txrx_tx_setup_and_queue refuses goes back to the host (txrx_host_buf_return) only
 *            when it is a host data frame (flag 8 in W+64, set by txrx_encap_and_send, and not the RM buffer's
 *            flag 0x200, which txrx_encap_and_send also gives flag 8 when an IAPP frame goes out); any other
 *            frame (management, null, PS-Poll, the RM buffer, held here while its ac was paused) is released
 *            with txrx_tx_buf_release(wlan, buf, 0), as mgmt_tx_finish releases the same refusal on the
 *            direct path; txrx_tx_buf_release tests 0x200 before 8 in the same way (stock: every refused
 *            frame to txrx_host_buf_return, 0x5205e6..0x5205f0, which hands a management or small-pool cell
 *            or the RM buffer to HTC as a host receive buffer; F-082's weak arena test lets it through).
 *            Trigger: fixes\hints\txrx_hw_holdq_flush.py.
 *
 * Stock:      0x52057c (code view 0x92057c), 122 bytes, text/txrx.S
 * What:       wlan = txrx+0x9b4; asserts ac < 5 (assert load at 0x4e67d1); with the hold queue
 *             q = txrx + 0x308 + 0x18*ac: returns 2 when its head (+8) is empty; else pops each frame (head +8,
 *             tail pointer +12, link buf+20, depth +16 decremented), logs 0x90130000 (DEQUEUE_FROM_HW_SFQ)
 *             with ac and the depth, queues it with txrx_tx_setup_and_queue(wlan, buf) and on failure returns
 *             the buffer to the host (txrx_host_buf_return(buf, endpoint byte W+56)); returns 4 when emptied.
 *             Unlike txrx_data_holdq_flush it does not stop when the queue is paused again.
 * Parameters: ac_in - the access category (low 8 bits used).
 * Returns:    2 empty at entry, 4 emptied.
 * Kind:       a list loop.
 */
#include "fw.h"


s32 txrx_hw_holdq_flush(u32 ac_in)
{
    u32 ac = ac_in & 0xff;
    u8 *ctx = CONV13_TXRX();
    u8 *q = ctx + ac * 24 + 0x308;
    void *wlan = *(void **)(ctx + 0x900 + 180);

    if (ac >= 5)
        CONV13_ASSERT_LOAD(0x4e677d, 84);
    if (*(u32 *)(q + 8) == 0)
        return 2;
    for (;;) {
        u8 *b = *(u8 **)(q + 8);
        u8 *next;
        u32 depth;

        if (b == 0)
            return 4;
        next = *(u8 **)(b + 20);
        *(u8 **)(q + 8) = next;
        if (next == 0)
            *(u8 **)(q + 12) = q + 8;
        depth = *(u32 *)(q + 16) - 1;
        *(u32 *)(q + 16) = depth;
        dbglog2(0x90130000, ac, depth);
        if (txrx_tx_setup_and_queue(wlan, b)) {
            u8 *w = *(u8 **)(b + 16);

            if ((*(u32 *)(w + 64) & 0x208) == 8)
                txrx_host_buf_return(b, w[56]);
            else
                txrx_tx_buf_release(wlan, b, 0);    /* F-056: not a host frame */
        }
    }
}
