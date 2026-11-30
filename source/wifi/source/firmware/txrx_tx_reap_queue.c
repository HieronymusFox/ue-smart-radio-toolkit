/* txrx_tx_reap_queue.c - FIXED C for the stock function txrx_tx_reap_queue: takes the finished frames off one hardware transmit queue, re-queues a failed frame that has software retries left, and completes the others (fix F-188) */
/*
 * @replaces txrx_tx_reap_queue 0x520f5c
 * @fix F-188 a mask with none of bits 0..4 returns 0 instead of going on with the record pointer 0; the two
 *            assertions on that same condition are dropped (v10: with the hold word at 1 they stopped the chip
 *            before the fix). The assertion for a set bit whose queue is not set up is another condition and
 *            is left. The 1,001-read poll is kept: it is bounded and its give-up (24) is now retried (F-099)
 * @trigger 0x920fa3..0x920fbe
 *
 * The equivalent C is c\txrx_tx_reap_queue.c; the text below is its description.
 * Stock:      0x520f5c (code view 0x920f5c), 546 bytes, text/txrx.S
 * What:       q = the queue record (24 bytes each from ctx+248) of the highest of bits 0..4 set in queue_bit;
 *             the assertion 0x4e8f7d + 84 for a bit whose queue is not set up (mask word ctx+244), and the
 *             assertions 0x4e9011 and 0x4e9051 when no bit is set. In IBSS (wlan+0x18c == 0) with a beacon
 *             queue (ctx+0x6d0) whose hardware queue (ctx+0x6cc) is this record's: byte ctx+0x6d4 = 1,
 *             pm_adhoc_beacon_notify(wlan), return 0. Then for each buffer from the record's head (word +8;
 *             an empty list clears word +4 and ends): cmnos slot 56 (W, 56) (W = the buffer's header, word
 *             +16); node = W+68 when its word +8 is not 0; status = hal+0x17c(W, wlan, the node's rate
 *             record or 0, 0, bit 3 of W+64, &airtime). With that bit: the airtime is added to ctx+0x8b0 +
 *             4 * (byte W+60) and rc_note_last_rate(byte W+49). Status 15 (not done): end. When the
 *             descriptor links on (W word 0 != 0) and the hardware still points at it (hal+0x168(the
 *             record's queue) == W) it is polled until it moves on; after 1,001 reads return 24. In IBSS
 *             with a node: pm_adhoc_peer_tx_done(wlan, node, buf, the frame was sent (byte W+48 == 0)) for a
 *             node with byte +132 set, else pm_adhoc_group_tx_done(wlan, node, buf). The buffer leaves the
 *             list (head = next, the tail pointer +12 reset when empty, count +16 -= 1). A failed frame
 *             (byte W+48 != 0) with software retries left (byte W+61) and bit 1 or 11 in W+64 is sent again:
 *             retries -= 1, hal+0x178(W, the length u16 W+74, 1, 1, W), the descriptor's first 8 bytes
 *             rebuilt (0, 0, 0, 0 and the data pointer W+76, byte by byte), bit 12 of W+64 cleared,
 *             txrx_txq_link_and_start(wlan, buf, q). Any other: txrx_tx_complete_stats(wlan, W, W + 56) and
 *             txrx_tx_buf_release(wlan, buf, -1 for failed or 0).
 * Parameters: wlan; queue_bit - a mask, bit n = hardware queue n.
 * Returns:    0, or 24 when a descriptor stayed the hardware's current one for 1,001 reads.
 * Kind:       loops; the assertion idiom; calls through the HAL table. hal+0x168 is called with a10 only;
 *             a11..a15 hold what the stock code left there (the call before's leavings, the status, 15,
 *             W's word 0, the poll count) and the C passes the same. The stock frame's six words are one
 *             array at the same offsets, because a routine drawn for a HAL slot may read stack arguments,
 *             which are those words.
 * Unreached:  0x921079..0x92107b the return of 24 after 1,001 polls: it needs the HAL's current-descriptor routine to return this buffer's descriptor 1,002 times in a row, which no draw does; the C counterpart (the poll count above 1,000) is read, not executed.
 *             0x92116b the jump to that return, for the same reason.
 */
#include "fw.h"

int txrx_tx_reap_queue(u8 *wlan, u32 queue_bit)
{
    /* fr: an image of the stock frame sp+0..sp+23, the only stack object: +0 the airtime hal+0x17c writes,
       +4 q+8 (the list's own tail address), +8 the result, +12 the poll count, +16 the data-frame flag,
       +20 the status; +24..+39 never written (zero, as in the stock frame) */
    u32 fr[10];
    u8 *ctx = (u8 *)FIXB_RD32(txrx_ctx_ptr);
    u8 *q = 0, *rec = ctx + 248;
    u8 *buf, *W, *node, *R, *next, *bq;
    u32 i, bit, st, w0, cnt, retries, w64, w76, len, status;

    fr[2] = 0;
    for (i = 0; i != 5; i++) {
        bit = 1u << (i & 31);
        if (queue_bit & bit) {
            u32 m = FIXB_RD32(ctx + 244);

            q = rec;
            if ((m & bit) == 0)
                FW_ASSERT_TRAP(0x004e8f7d + 84);
        }
        rec += 24;
    }
    if (q == 0)
        return 0;       /* F-188: stock asserted twice (0x4e9011, 0x4e9051) and went on with the record pointer 0 */
    if (FIXB_RD32(wlan + 0x18c) == 0) {
        bq = ctx + 0x650;
        if (FIXB_RD32(bq + 128) != 0) {
            u32 hq = FIXB_RD32(bq + 124);

            if (FIXB_RD32(q) == hq) {
                FIXB_WR8(bq + 132, 1);
                pm_adhoc_beacon_notify(wlan);
                return 0;
            }
        }
    }
    fr[1] = (u32)(q + 8);
    for (;;) {
        register u32 r11 __asm__("a11");
        register u32 r12 __asm__("a12");
        register u32 r13 __asm__("a13");
        register u32 r14 __asm__("a14");
        register u32 r15 __asm__("a15");

        buf = (u8 *)FIXB_RD32(q + 8);
        if (buf == 0) {
            FIXB_WR32(q + 4, 0);
            return fr[2];
        }
        W = (u8 *)FIXB_RD32(buf + 16);
        CMNOS_CALL(56)(W, 56);
        node = (u8 *)FIXB_RD32(W + 68);
        if (node != 0 && FIXB_RD32(node + 8) == 0)
            node = 0;
        R = node != 0 ? node + 40 : 0;
        fr[4] = (FIXB_RD32(W + 64) >> 3) & 1;
        fr[0] = 0;
        fr[5] = (u32)FIXB_HAL(0x17c)(W, wlan, R, 0, fr[4], &fr[0]);
        FIXB_REFRESH(r11);
        FIXB_REFRESH(r12);
        if (fr[4] != 0) {
            u32 ac = FIXB_RD8(W + 60);
            u8 *t = (u8 *)FIXB_RD32(txrx_ctx_ptr) + 4 * ac + 0x650;
            u32 airtime = fr[0];

            FIXB_WR32(t + 0x260, FIXB_RD32(t + 0x260) + airtime);
            rc_note_last_rate(FIXB_RD8(W + 49), airtime, 0x650);
            FIXB_REFRESH(r11);
            FIXB_REFRESH(r12);
        }
        st = fr[5];
        if (st == 15)
            return fr[2];
        w0 = FIXB_RD32(W);
        if (w0 != 0) {
            int (*current)() = FIXB_HAL(0x168);     /* the stock reads the routine's word before the queue's */
            u32 cur;

            FW_ORDER();
            cur = (u32)current(FIXB_RD32(q), r11, r12, st, 15, w0);
            if (cur == (u32)W) {
                FIXB_REFRESH(r11);
                FIXB_REFRESH(r12);
                FIXB_REFRESH(r13);
                FIXB_REFRESH(r14);
                FIXB_REFRESH(r15);
                fr[3] = 0;
                for (;;) {
                    current = FIXB_HAL(0x168);
                    FW_ORDER();
                    cur = (u32)current(FIXB_RD32(q), r11, r12, r13, r14, r15);
                    if (cur != (u32)W)
                        break;
                    FIXB_REFRESH(r12);
                    FIXB_REFRESH(r13);
                    FIXB_REFRESH(r14);
                    FIXB_REFRESH(r15);
                    cnt = fr[3] + 1;
                    fr[3] = cnt;
                    r11 = cnt;
                    if (cnt > 0x3e8) {
                        fr[2] = 24;
                        return fr[2];
                    }
                }
            }
        }
        if (FIXB_RD32(wlan + 0x18c) == 0 && node != 0) {
            if (FIXB_RD8(node + 132) != 0) {
                u32 failed = FIXB_RD8(W + 48);

                pm_adhoc_peer_tx_done(wlan, node, buf, failed == 0 ? 1 : 0, 1, failed);
            } else {
                pm_adhoc_group_tx_done(wlan, node, buf);
            }
        }
        cnt = FIXB_RD32(q + 16);
        next = (u8 *)FIXB_RD32((u8 *)FIXB_RD32(q + 8) + 20);
        FIXB_WR32(q + 8, next);
        if (next == 0)
            FIXB_WR32(q + 12, fr[1]);
        FIXB_WR32(q + 16, cnt - 1);
        status = FIXB_RD8(W + 48) != 0 ? (u32)-1 : 0;
        if (status != 0) {
            retries = FIXB_RD8(W + 61);
            w64 = FIXB_RD32(W + 64);
            if (retries != 0 && (w64 & 0x802) != 0) {
                int (*requeue)();

                if (FIXB_RD32(W) == 0)
                    FIXB_WR32(q + 4, 0);
                len = FIXB_RD16(W + 74);
                FIXB_WR8(W + 61, retries - 1);
                requeue = FIXB_HAL(0x178);
                FW_ORDER();
                requeue(W, len, 1, 1, W, retries);
                w64 = FIXB_RD32(W + 64);
                w76 = FIXB_RD32(W + 76);
                FIXB_WR8(W + 3, 0);
                FIXB_WR8(W + 2, 0);
                FIXB_WR8(W + 4, w76);
                FIXB_WR8(W + 0, 0);
                FIXB_WR8(W + 1, 0);
                FIXB_WR8(W + 5, w76 >> 8);
                FIXB_WR8(W + 6, w76 >> 16);
                FIXB_WR8(W + 7, w76 >> 24);
                FIXB_WR32(W + 64, w64 & 0xffffefff);
                txrx_txq_link_and_start(wlan, buf, q);
                continue;
            }
        }
        txrx_tx_complete_stats(wlan, W, W + 56);
        txrx_tx_buf_release(wlan, buf, status);
    }
}
