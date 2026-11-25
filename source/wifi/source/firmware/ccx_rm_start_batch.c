/* ccx_rm_start_batch.c - FIXED C for the stock function ccx_rm_start_batch: starts the next batch of parallel measurement elements of a request (fix F-066, F-179) */
/*
 * @replaces ccx_rm_start_batch 0x52cec8
 * @fix F-066 a channel-load (1), noise-histogram (2) or frame (4) element with a duration is refused
 *            (ccx_rm_send_refusal, the path the stock takes for scan mode 2) and skipped, as nothing in the
 *            image measures those types (ccx_rm_element_start starts only type 3); stock accepted it, could
 *            leave the channel for it (co_start_op, up to 250 TU), and later answered with the dialog token only
 * @fix F-179 an off-channel element that is not the batch's first ends the batch without the early return:
 *            the batch's shortest duration goes to rm+24 and the timer rm+4 is armed for the elements already
 *            started (the stock's own end of a batch); stock returned at once (the a2 = 1 return taken at
 *            0x52cf00 after 0x52cf84), so the started elements had no timer and the request stayed in state 2
 *
 * Stock:      0x52cec8 (code view 0x92cec8), 300 bytes, text/unassigned_52c000.S; the equivalent C is
 *             c\ccx_rm_start_batch.c.
 * Trigger:    fixes\hints\ccx_rm_start_batch.py: F-066, a type 1, 2 or 4 element that reaches the channel test
 *             (co_get_cur_channel, 0x52cf54); F-179, 0x52cf84 executed with no co_start_op call (the bne at
 *             0x52cf65 taken: an off-channel element that is not the first).
 * What:       p = word rm+56 (the batch's first element), end = rm + 68 + word rm+64 (the elements' end).
 *             For each element while next = p + u16 p+2 + 4 <= end and nothing stopped the batch: an element
 *             other than the first joins the batch only with its parallel bit (p[6] bit 0), else the batch
 *             stops there. Type p[7] 1..4 with a duration (u16 p+10): scan mode p[9] == 2 or a type other than
 *             3 -> ccx_rm_send_refusal(dev, p) and the element is skipped; on the current channel
 *             (wlan_freq_to_chan(co_get_cur_channel()) == p[8]) -> the shortest duration is kept (signed
 *             compare), ccx_rm_element_start(dev, rm, p); off channel: only the batch's first element, with
 *             a duration of at most 250, starts co_start_op(dc_freq_to_chan_record(wlan_chan_to_freq(p[8])),
 *             duration, ccx_rm_offchan_start_cb, ccx_rm_offchan_done_cb, dev) and the function returns (the
 *             callback runs the batch again on that channel); longer: skipped; an off-channel element that is
 *             not the first ends the batch. Type 6 runs (its bit is set, no work). Other types and zero
 *             durations are skipped. A skipped first element moves both cursors (rm+56, rm+60) past it; a
 *             skipped later one ends the batch. A running element sets rm+60 = next and bit i of rm+32 (i
 *             counts running elements). At the end: rm+24 = the shortest duration; a running bit -> slot
 *             0x134 (timer arm)(rm+4, shortest, 0); none and the batch not stopped -> ccx_rm_set_idle(rm).
 * Parameters: dev; rm - the measurement record (ccx+28).
 * Returns:    nothing.
 * Kind:       a loop over the request elements; calls to image functions; a ROM timer routine.
 */
#include "fw.h"


void ccx_rm_start_batch(u8 *dev, u8 *rm)
{
    u8 *p, *end, *next;
    u32 stop = 0, skip = 0, offchan = 0, bit = 0;
    s32 shortest = 0;

    p = *(u8 **)(rm + 56);
    FW_ORDER();
    end = rm + *(u32 *)(rm + 64) + 68;
    FW_ORDER();
    for (;;) {
        u32 type, dur;

        next = p + *(u16 *)(p + 2) + 4;
        FW_ORDER();
        if (end < next || stop != 0)
            break;
        if (*(u8 **)(rm + 56) != p) {
            FW_ORDER();
            if ((p[6] & 1) == 0) {
                stop = 1;
                break;
            }
        }
        FW_ORDER();
        type = p[7];
        FW_ORDER();
        dur = *(u16 *)(p + 10);
        FW_ORDER();
        if (type >= 1 && type <= 4) {
            if (dur == 0) {
                skip = 1;
            } else if (p[9] == 2 || type != 3) {        /* F-066: types 1, 2 and 4 are refused */
                ccx_rm_send_refusal(dev, p);
                next = p + *(u16 *)(p + 2) + 4;
                FW_ORDER();
                skip = 1;
            } else {
                u32 ch = wlan_freq_to_chan(co_get_cur_channel());
                u32 want = p[8];

                FW_ORDER();
                if (ch == want) {
                    s32 d = *(u16 *)(p + 10);

                    FW_ORDER();
                    if (shortest == 0 || d < shortest)
                        shortest = d;
                    ccx_rm_element_start(dev, rm, p);
                    next = p + *(u16 *)(p + 2) + 4;
                    FW_ORDER();
                } else {
                    if (*(u8 **)(rm + 56) == p) {
                        FW_ORDER();
                        if (*(u16 *)(p + 10) > 250) {
                            FW_ORDER();
                            next = p + *(u16 *)(p + 2) + 4;
                            FW_ORDER();
                            skip = 1;
                            goto tail;
                        }
                        co_start_op(dc_freq_to_chan_record(wlan_chan_to_freq(want)), *(u16 *)(p + 10),
                                    ccx_rm_offchan_start_cb, ccx_rm_offchan_done_cb, dev);
                        offchan = 1;    /* F-179: the early return only after co_start_op */
                    }
                    FW_ORDER();
                    next = p + *(u16 *)(p + 2) + 4;
                    FW_ORDER();
                    stop = 1;
                }
            }
        } else if (type != 6) {
            skip = 1;
        }
tail:
        if (skip == 1) {
            if (*(u8 **)(rm + 56) == p) {
                FW_ORDER();
                *(u8 **)(rm + 56) = next;
                FW_ORDER();
                *(u8 **)(rm + 60) = next;
                FW_ORDER();
                p = next;
                skip = 0;
            } else {
                FW_ORDER();
                p = *(u8 **)(rm + 60);
                FW_ORDER();
                stop = 1;
            }
        } else if (stop == 0) {
            *(u8 **)(rm + 60) = next;
            FW_ORDER();
            *(u32 *)(rm + 32) |= 1u << bit;
            FW_ORDER();
            bit++;
            p = next;
        } else {
            p = *(u8 **)(rm + 60);
            FW_ORDER();
        }
    }
    if (offchan == 1)
        return;
    {
        u32 bm = *(u32 *)(rm + 32);

        FW_ORDER();
        *(s32 *)(rm + 24) = shortest;
        FW_ORDER();
        if (bm != 0) {
            CMNOS_CALL(0x134)(rm + 4, shortest, 0);
            return;
        }
        if (stop == 0)
            ccx_rm_set_idle((u32 *)rm);
    }
}
