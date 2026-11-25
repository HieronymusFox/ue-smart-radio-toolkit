/* ccx_rm_send_refusal.c - FIXED C for the stock function ccx_rm_send_refusal: sends the requester a report that refuses one measurement element (fix F-181) */
/*
 * @replaces ccx_rm_send_refusal 0x52d0e0
 * @fix F-181 no free buffer (ccx_iapp_alloc_frame 0) returns -1 (not sent, the function's own failure value) before the buffer is used; stock read word 16 through NULL
 *
 * Stock:      0x52d0e0 (code view 0x92d0e0), 217 bytes, text/unassigned_52c000.S; the equivalent C is c\ccx_rm_send_refusal.c.
 * Trigger:    the stock read of word 16 through a NULL frame (fixes\hints\ccx_rm_send_refusal.py).
 * What:       rm = word dev+0x131c + 28; node = wlan_node_find(dev, rm+244 (the requester's MAC), 0); frame =
 *             ccx_iapp_alloc_frame(dev, node, 50, 129, &iapp_len) (IAPP 0x32/0x81, report); desc = word
 *             frame+16 (no NULL test of frame), off = u16 desc+74, cur = word desc+76 + off; cur == 0 -> -1.
 *             Writes the dialog token (u16 rm+36) to cur[0..1], length desc+74 = off + 2 (high byte first);
 *             then the report element: cur[4] = 4, cur[5] = 0, cur[2] = 39, cur[3] = 0, cur[6..7] = token
 *             u16 req+4, cur[9] = type req[7], the mode byte cur[8] = 4 (refused: the stock builds it in a
 *             stack byte with bit operations whose result is always 4, and copies it with memcpy), cur[10] =
 *             req[8], cur[11] = req[9], cur[12..13] = u16 req+10; length += 12; then
 *             ccx_iapp_finish_and_send(dev, 8, frame, node, iapp_len).
 * Parameters: dev; req - the request element refused.
 * Returns:    ccx_iapp_finish_and_send's result, or -1.
 * Kind:       calls to image functions; byte stores in the stock order; a stack byte passed to memcpy.
 */
#include "fw.h"


int ccx_rm_send_refusal(u8 *dev, u8 *req)
{
    u8 *rm = *(u8 **)(dev + 0x131c) + 28;
    u8 *node = (u8 *)wlan_node_find(dev, rm + 244, 0);
    u8 *iapp_len;
    u8 mode;
    u8 *frame, *desc, *cur;
    u32 off, t;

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
    t = *(u16 *)(rm + 36);
    FW_ORDER();
    cur[0] = t;
    FW_ORDER();
    cur[1] = t >> 8;
    FW_ORDER();
    desc[75] = (off + 2) >> 8;
    FW_ORDER();
    desc[74] = off + 2;
    FW_ORDER();
    mode = 4;
    cur[4] = 4;
    FW_ORDER();
    cur[5] = 0;
    FW_ORDER();
    cur[2] = 39;
    FW_ORDER();
    cur[3] = 0;
    FW_ORDER();
    t = *(u16 *)(req + 4);
    FW_ORDER();
    cur[6] = t;
    FW_ORDER();
    cur[7] = t >> 8;
    FW_ORDER();
    cur[9] = req[7];
    FW_ORDER();
    cmnos_memcpy(cur + 8, &mode, 1);
    cur[10] = req[8];
    FW_ORDER();
    cur[11] = req[9];
    FW_ORDER();
    t = *(u16 *)(req + 10);
    FW_ORDER();
    cur[12] = t;
    FW_ORDER();
    cur[13] = t >> 8;
    FW_ORDER();
    t = *(u16 *)(desc + 74) + 12;
    FW_ORDER();
    desc[74] = t;
    FW_ORDER();
    desc[75] = t >> 8;
    FW_ORDER();
    return ccx_iapp_finish_and_send(dev, 8, frame, node, iapp_len);
}
