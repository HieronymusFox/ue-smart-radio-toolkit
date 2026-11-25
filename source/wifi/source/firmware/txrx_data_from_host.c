/* txrx_data_from_host.c - FIXED C for the stock function txrx_data_from_host: takes one data frame from the host, finds its node and access category, and sends it or parks it on a hold queue (fix F-022) */
/*
 * @replaces txrx_data_from_host 0x51f420
 * @fix F-022 user priority 3 maps to best effort (category 0), as the image's own table wmm_up_to_ac {0,1,1,0,2,2,3,3} (0x502820) and the host's up_to_ac do; stock sent it as video (2)
 * Trigger:    up & 7 == 3 (fixes\hints\txrx_data_from_host.py).
 *
 * Stock:      0x51f420 (code view 0x91f420), 271 bytes, text/txrx.S
 * What:       hdr = the buffer's header (word buf+16): word +68 = 0, byte +56 = endpoint, word +64 = 0. The
 *             count of host buffers out (byte ctx+0x3a8) -= 1, the assertion 0x4e137d + 20 when it was 0.
 *             The header's data pointer (+76) and length (+74) are set from the buffer (word buf+4, u16
 *             buf+8), byte by byte. The frame is dropped (txrx_host_buf_return(buf, endpoint)) when it is
 *             shorter than 14 bytes, when wlan+0x11c0 is 0 (not connected), or when no node is found: in
 *             station mode (wlan+0x18c == 1) the node is the access point's record wlan+0x244, otherwise
 *             wlan_node_find(wlan, da, 0), da = the frame's destination or, for a group address, the own
 *             address wlan+0x1d4. Then +68 = node, byte +62 = user priority (3 bits), byte +60 = the access
 *             category (priority 0 -> 0; 1, 2 -> 1; 3, 4, 5 -> 2; 6, 7 -> 3), txrx_ac_admission_downgrade(hdr
 *             + 56), and txrx_park_eapol_msg4(wlan, buf): 28 = parked, done. Outside station mode:
 *             txrx_encap_and_send(wlan, buf), a non-zero result drops the frame. In station mode: when the
 *             category's bit is set in the paused mask (word ctx+0x960), or the hold queues of that category
 *             are not empty, txrx_data_holdq_enqueue(ac, buf); else send as above.
 * Parameters: wlan; endpoint - stored as a byte and handed back with a dropped buffer; buf - the host buffer;
 *             up - user priority (3 bits used).
 * Returns:    0.
 * Kind:       byte stores in the stock order; the assertion idiom; calls.
 */
#include "fw.h"

int txrx_data_from_host(u8 *wlan, u32 endpoint, u8 *buf, u32 up)
{
    u8 *hdr = (u8 *)FIXB_RD32(buf + 16);
    u8 *cnt, *node, *da;
    u32 n, len, p, pri, ac, bit;

    FIXB_WR32(hdr + 68, 0);
    FIXB_WR8(hdr + 56, endpoint);
    cnt = *(u8 **)txrx_ctx_ptr + 0x328;
    FW_ORDER();
    FIXB_WR32(hdr + 64, 0);
    n = FIXB_RD8(cnt + 128);
    if (n == 0)
        FW_ASSERT_TRAP(0x004e137d + 20);
    FIXB_WR8(cnt + 128, n - 1);
    len = FIXB_RD16(buf + 8);
    p = FIXB_RD32(buf + 4);
    da = (u8 *)p;
    FIXB_WR8(hdr + 76, p);
    FIXB_WR8(hdr + 74, len);
    FIXB_WR8(hdr + 77, p >> 8);
    FIXB_WR8(hdr + 75, len >> 8);
    FIXB_WR8(hdr + 78, p >> 16);
    FIXB_WR8(hdr + 79, p >> 24);
    if (FIXB_RD16(hdr + 74) <= 13)
        goto drop;
    if (FIXB_RD32(wlan + 0x1100 + 192) == 0)
        goto drop;
    if (FIXB_RD32(wlan + 0x18c) == 1) {
        node = wlan + 0x244;
        FW_OPAQUE(node);
    } else {
        if (FIXB_RD8(da) & 1)
            da = wlan + 0x1d4;
        node = (u8 *)wlan_node_find(wlan, da, 0);
    }
    if (node == 0)
        goto drop;
    FIXB_WR32(hdr + 68, node);
    pri = up & 7;
    FIXB_WR8(hdr + 62, pri);
    if (pri == 0 || pri == 3)
        ac = 0;
    else if (pri < 3)
        ac = 1;
    else if (pri < 6)
        ac = 2;
    else
        ac = 3;
    FIXB_WR8(hdr + 60, ac);
    txrx_ac_admission_downgrade(hdr + 56);
    if (txrx_park_eapol_msg4(wlan, buf) == 28)
        return 0;
    if (*(u32 *)(wlan + 0x18c) == 1) {
        ac = FIXB_RD8(hdr + 60);
        bit = 1u << (ac & 31);
        if ((bit & FIXB_RD32(*(u8 **)txrx_ctx_ptr + 0x900 + 96)) == 0) {
            if (txrx_data_holdq_all_empty(bit & 0xff) != 0)
                goto send;
            ac = FIXB_RD8(hdr + 60);
        }
        txrx_data_holdq_enqueue(ac, buf);
        return 0;
    }
send:
    if (txrx_encap_and_send(wlan, buf) == 0)
        return 0;
drop:
    if (buf != 0)
        txrx_host_buf_return(buf, endpoint);
    return 0;
}
