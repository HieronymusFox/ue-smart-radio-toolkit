/* txrx_send_pspoll.c - FIXED C for the stock function txrx_send_pspoll: builds and sends a PS-Poll control frame to the access point (fix F-202) */
/*
 * @replaces txrx_send_pspoll 0x51b394
 * @fix F-202 no small buffer free (txrx_get_tx_buf returns NULL): return 2, as txrx_send_null does, instead of
 *            building the frame through address 0 (stock 0x91b3ca reads the NULL buffer's word +16)
 *            trigger: fixes\hints\txrx_send_pspoll.py (the stock read of 0x10)
 *
 * Stock:      0x51b394 (code view 0x91b394), 238 bytes, text/txrx.S
 * What:       Only when the node record wlan+0x244 exists (its address is not 0) and its state word
 *             wlan+0x24c is 4 (associated): buf = txrx_get_tx_buf(wlan, 2, clients & 0xff, 1) (a small buffer),
 *             logged with dbglog (0x90050000, the buffer's header, 0x341); no test of the buffer for 0. In the
 *             header: byte +60 = ac, word +68 = the node, word +64 |= flags, byte +63 |= clients; the data
 *             pointer (+76) moves 16 bytes down (the assertion 0x4e347d + 36 when that passes the header's
 *             end, +80) and the length (+74) grows by 16, both stored byte by byte. The 16 bytes: 0xa4 0x10
 *             (PS-Poll, power management bit), the association id (u16 wlan+0x2e4) as the duration field, the
 *             BSSID (bss+148, bss = wlan+0x1004) at +4 and the station's own address (wlan+0x1d4) at +10.
 *             Byte +57 = 2, then txrx_send_frame(wlan, buf).
 * Parameters: wlan; ac - access category (stored as a byte); flags - or-ed into header word +64; clients -
 *             client mask (8 bits).
 * Returns:    txrx_send_frame's result, or 0 when not associated.
 * Kind:       byte stores in the stock order; memcpy through the cmnos table; the assertion idiom.
 */
#include "fw.h"

int txrx_send_pspoll(u8 *wlan, u32 ac, u32 flags, u32 clients)
{
    u8 *bss = (u8 *)FIXB_RD32(wlan + 0x1004);
    u8 *buf, *hdr, *data;
    u32 cl, w64, w76, b63, len, aid;
    int (*copy)();

    if ((u32)wlan + 0x244 == 0)
        return 0;
    if (*(u32 *)(wlan + 0x24c) != 4)
        return 0;
    cl = clients & 0xff;
    buf = (u8 *)txrx_get_tx_buf(wlan, 2, cl, 1);
    if (buf == 0)
        return 2;               /* F-202: no small buffer free */
    dbglog2(0x90050000, *(u32 *)(buf + 16), 0x341);
    hdr = (u8 *)FIXB_RD32(buf + 16);
    FIXB_WR8(hdr + 60, ac);
    FIXB_WR32(hdr + 68, wlan + 0x244);
    w64 = FIXB_RD32(hdr + 64);
    w76 = FIXB_RD32(hdr + 76);
    b63 = FIXB_RD8(hdr + 63);
    w76 -= 16;
    FIXB_WR32(hdr + 64, w64 | flags);
    FIXB_WR8(hdr + 63, b63 | cl);
    if (w76 < (u32)(hdr + 80))
        FW_ASSERT_TRAP(0x004e347d + 36);
    FIXB_WR8(hdr + 76, w76);
    len = FIXB_RD16(hdr + 74);
    FIXB_WR8(hdr + 77, w76 >> 8);
    len += 16;
    FIXB_WR8(hdr + 78, w76 >> 16);
    FIXB_WR8(hdr + 74, len);
    FIXB_WR8(hdr + 75, len >> 8);
    FIXB_WR8(hdr + 79, w76 >> 24);
    data = (u8 *)FIXB_RD32(hdr + 76);
    FIXB_WR8(data + 0, 164);
    FIXB_WR8(data + 1, 16);
    copy = CMNOS_CALL(0x0c0);
    FW_ORDER();
    FIXB_WR16(data + 2, 0);
    copy(data + 10, wlan + 0x1d4, 6);
    copy = CMNOS_CALL(0x0c0);
    FW_ORDER();
    aid = FIXB_RD16(wlan + 0x200 + 228);
    FIXB_WR16(data + 2, aid);
    copy(data + 4, bss + 148, 6);
    FIXB_WR8(hdr + 57, 2);
    return txrx_send_frame(wlan, buf);
}
