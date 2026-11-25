/* ccx_rm_send_report.c - FIXED C for the stock function ccx_rm_send_report: sends the requester the report of one measurement element (fix F-181) */
/*
 * @replaces ccx_rm_send_report 0x52d200
 * @fix F-181 no free buffer (ccx_iapp_alloc_frame 0) returns -1 (not sent, the function's own failure value) before the buffer is used; stock read word 16 through NULL
 *
 * Stock:      0x52d200 (code view 0x92d200), 137 bytes, text/unassigned_52c000.S; the equivalent C is c\ccx_rm_send_report.c.
 * Trigger:    the stock read of word 16 through a NULL frame (fixes\hints\ccx_rm_send_report.py).
 * What:       rm = word dev+0x131c + 28; node = wlan_node_find(dev, rm+244, 0); frame =
 *             ccx_iapp_alloc_frame(dev, node, 50, 129, &iapp_len); desc = word frame+16, off = u16 desc+74,
 *             cur = word desc+76 + off; cur == 0 -> -1. Dialog token u16 rm+36 to cur[0..1], cursor = cur + 2
 *             (a stack word), length desc+74 = off + 2; type req[7] == 3 (beacon): n =
 *             ccx_rm_build_beacon_report(dev, rm, req, &cursor) and the length is re-read; other types n = 0
 *             (only the token is sent). Length += n; ccx_iapp_finish_and_send(dev, n, frame, node, iapp_len).
 *             The callers pass 0x100 in a third register that this function overwrites first.
 * Parameters: dev; req - the request element reported.
 * Returns:    ccx_iapp_finish_and_send's result, or -1.
 * Kind:       calls to image functions; stack objects passed by address.
 */
#include "fw.h"


int ccx_rm_send_report(u8 *dev, u8 *req)
{
    u8 *rm = *(u8 **)(dev + 0x131c) + 28;
    u8 *node = (u8 *)wlan_node_find(dev, rm + 244, 0);
    u8 *iapp_len, *cursor;
    u8 *frame, *desc, *cur;
    u32 off, t, n;

    frame = ccx_iapp_alloc_frame(dev, node, 50, 129, &iapp_len);
    if (frame == 0)
        return -1;
    desc = *(u8 **)(frame + 16);
    FW_ORDER();
    off = *(u16 *)(desc + 74);
    FW_ORDER();
    cur = *(u8 **)(desc + 76) + off;
    FW_ORDER();
    if (cur == 0)
        return -1;
    off += 2;
    t = *(u16 *)(rm + 36);
    FW_ORDER();
    cur[0] = t;
    FW_ORDER();
    cur[1] = t >> 8;
    FW_ORDER();
    cursor = cur + 2;
    desc[74] = off;
    FW_ORDER();
    desc[75] = off >> 8;
    FW_ORDER();
    n = 0;
    if (req[7] == 3) {
        n = ccx_rm_build_beacon_report(dev, rm, req, &cursor);
        off = *(u16 *)(desc + 74);
        FW_ORDER();
    }
    off += n;
    desc[74] = off;
    FW_ORDER();
    desc[75] = off >> 8;
    FW_ORDER();
    return ccx_iapp_finish_and_send(dev, n, frame, node, iapp_len);
}
