/* dc_goto_ibss_channel.c - FIXED C for the stock function dc_goto_ibss_channel: moves to the channel an IBSS starts or runs on (fix F-168) */
/*
 * @replaces dc_goto_ibss_channel 0x526f80
 * @fix F-168 with a NULL BSS record the function returns -1 (its own "no channel"
 *      result; both callers in wmi_set_channel_params ignore it); stock went on, storing the channel at NULL+8
 *      (a register write at 0x8), then ro_update_connection_state_metric(NULL, ...) and co_start_op with a NULL
 *      record. The vendor's assertion on that same condition is dropped (v10: with the hold word 0x501094 at 1, as on
 *      this radio, it stopped the chip before the fix). Trigger:
 *      fixes\hints\dc_goto_ibss_channel.py (the stock write at address 8).
 *
 * Stock:      0x526f80 (code view 0x926f80), 125 bytes, text/unassigned_524000.S
 * What:       dev = the word dc_ctx+0; channel = dc_pick_start_channel(8) when not connected
 *             (cm_get_state_flags() bit 0 clear), else co_get_cur_channel(); none -> -1. The BSS record is
 *             cm+0x1cc (dev+0xe38+0x1cc); if it is set and already on this channel -> 0. If it is not set it
 *             is taken from cm+0x22c, or, that being 0 too, ro_alloc_bss(0) is stored in both. A record still
 *             NULL hits the vendor's assertion (ROM 0x4e9dd1) and the code goes on. record+8 = channel;
 *             ro_update_connection_state_metric(record, 10, 0); co_cancel_op(); co_start_op(channel, 0, cb,
 *             cb, the word cm+0x1cc read again); returns 0.
 * Parameters: cb - the completion callback given to co_start_op (as both of its callback arguments).
 * Returns:    0, or -1 when there is no channel.
 * Kind:       calls to image functions; the assertion idiom.
 */
#include "fw.h"


int dc_goto_ibss_channel(void *cb)
{
    u8 *dev = *(u8 **)dc_ctx;
    u8 *ch, *cm, *rec;

    if (!(cm_get_state_flags() & 1))
        ch = dc_pick_start_channel(8);
    else
        ch = (u8 *)co_get_cur_channel();
    if (ch == 0)
        return -1;
    cm = dev + 0xe38;
    rec = *(u8 **)(cm + 0x1cc);
    if (rec != 0) {
        if (*(u8 **)(rec + 8) == ch)
            return 0;
    } else {
        rec = *(u8 **)(cm + 0x22c);
        if (rec != 0) {
            *(u8 **)(cm + 0x1cc) = rec;
        } else {
            rec = (u8 *)ro_alloc_bss(0);
            *(u8 **)(cm + 0x22c) = rec;
            FW_ORDER();
            *(u8 **)(cm + 0x1cc) = rec;
        }
    }
    FW_OPAQUE(rec);
    if (rec == 0)
        return -1;              /* F-168: the stock's own "no channel" return (no assertion, v10) */
    FW_OPAQUE(rec);
    *(u8 **)(rec + 8) = ch;
    ro_update_connection_state_metric(rec, 10, 0);
    co_cancel_op();
    co_start_op(ch, 0, cb, cb, *(u8 **)(cm + 0x1cc));
    return 0;
}
