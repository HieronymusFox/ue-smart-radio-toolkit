/* txrx_get_tx_buf.c - FIXED C for the stock function txrx_get_tx_buf: takes a transmit buffer from the management or the small free list and prepares its working buffer (fix F-029) */
/*
 * @replaces txrx_get_tx_buf 0x51f638
 * @fix F-029 an empty small list (after the reap) prints "Out of Sm Buffers" and returns NULL, as the management
 *            list does; stock asserted (on this radio, hold word 1, the chip stops), and past the assertion read the
 *            link at address 0x14 and set the count byte to 255
 * @trigger 0x91f674
 *
 * Stock:      0x51f638 (code view 0x91f638), 231 bytes, text/txrx.S; the equivalent C is c\txrx_get_tx_buf.c.
 * What:       small == 0: the management list (head txrx+180, tail pointer +184, count byte +188); an empty list
 *             gives NULL at once. small != 0: the small list (head +192, tail pointer +196, count byte +200); when
 *             fewer than 2 are left it first reaps all five transmit queues (txrx_tx_reap_queue(wlan, 1 << i),
 *             i = 0..4); when the list is still empty it prints "Out of Sm Buffers" and returns NULL (the fix).
 *             The callers on this radio's paths check for NULL: txrx_send_null returns 2 (its "no buffer" result),
 *             ieee80211_send_mgmt and mgmt_send_probe_req return 2, mgmt_build_beacon_body returns 0;
 *             txrx_send_pspoll did not (F-202, fixed in its own file); the IBSS/ATIM senders assert on NULL
 *             themselves (as stock did for every caller).
 *             Unlinking: head = buf+20 (the link); an emptied list gets its tail pointer back to &head; the count
 *             byte -= 1. Asserts flags & 1 (management) or flags & 0x806 (small) (0x4e2231 / 0x4e227d off 20).
 *             Then the working buffer W (word buf+16): bytes +74, +75 = 0, word +68 = 0, word +64 = flags, the
 *             unaligned word +76 = W+116 (written byte 76, then +63 = clients, then 77, 78, 79).
 * Trigger:    the stock instruction after the empty test, 0x91f674 (the start of the printf and assertion path).
 * Parameters: wlan - passed to the reaper; flags - the frame flags (W+64); clients - the client byte (W+63);
 *             small - non-zero for the small list.
 * Returns:    the buffer descriptor, or NULL.
 */
#include "fw.h"

void *txrx_get_tx_buf(void *wlan, u32 flags, u32 clients, int small)
{
    u8 *ctx = *(u8 **)txrx_ctx_ptr;
    u8 *buf, *next, *w;
    u32 v, i;

    if (small) {
        if (ctx[200] < 2) {
            for (i = 0; i != 5; i = (u8)(i + 1))
                txrx_tx_reap_queue(wlan, 1u << i);
            ctx = *(u8 **)txrx_ctx_ptr;
        }
        buf = *(u8 **)(ctx + 192);
        if (buf == 0) {
            cmnos_printf(str_out_of_sm_buffers);
            return 0;
        }
        next = *(u8 **)(buf + 20);
        *(u8 **)(ctx + 192) = next;
        if (next == 0)
            *(u8 **)(ctx + 196) = ctx + 192;
        CONV12_ORDER();
        ctx[200] = ctx[200] - 1;
        if ((flags & 0x806) == 0)
            CONV12_ASSERT2("a6", 0x4e2200, "a9", 0x4e2231, 0);
    } else {
        buf = *(u8 **)(ctx + 180);
        if (buf == 0)
            return 0;
        next = *(u8 **)(buf + 20);
        *(u8 **)(ctx + 180) = next;
        if (next == 0)
            *(u8 **)(ctx + 184) = ctx + 180;
        CONV12_ORDER();
        ctx[188] = ctx[188] - 1;
        if ((flags & 1) == 0)
            CONV12_ASSERT2("a6", 0x4e2200, "a14", 0x4e227d, 20);
    }
    w = *(u8 **)(buf + 16);
    v = (u32)(w + 116);
    w[74] = 0;
    w[75] = 0;
    *(u32 *)(w + 68) = 0;
    *(u32 *)(w + 64) = flags;
    CONV12_ORDER();
    w[76] = (u8)v;
    CONV12_ORDER();
    w[63] = (u8)clients;
    CONV12_ORDER();
    w[77] = (u8)(v >> 8);
    CONV12_ORDER();
    w[78] = (u8)(v >> 16);
    CONV12_ORDER();
    w[79] = (u8)(v >> 24);
    return buf;
}
