/* ccx_send_adjacent_ap_report.c - FIXED C for the stock function ccx_send_adjacent_ap_report: sends the IAPP adjacent-AP report (type 0x30) about the access point left before (fix F-070) */
/*
 * @replaces ccx_send_adjacent_ap_report 0x52cba8
 * @fix F-070 the age (p[50] its high byte, p[51] its low byte) comes from one reading of the tick (cmnos slot
 *            0x58); stock read the tick twice (callx8 at 0x52cc45 and 0x52cc4d) and took the high byte from the
 *            first reading and the low byte from the second, so the two bytes can belong to different times
 * @trigger 0x52cc4d
 *
 * Stock:      0x52cba8 (code view 0x92cba8), 248 bytes, text/unassigned_52c000.S; the equivalent C is
 *             c\ccx_send_adjacent_ap_report.c.
 * Trigger:    the stock's second reading of the tick (0x52cc4d): every run that reaches it holds two readings.
 * What:       f = ccx_iapp_alloc_frame(dev, dev+0x244 (the BSSID), 48, 0, &iapp) (iapp: a stack word the
 *             callee sets to the IAPP header); NULL -> 2. b = the word f+16; p = the word b+76 + the halfword
 *             b+74. Element 0x009b length 0x30: p[3] = 48, p[2] = 0, p[0] = 0, p[1] = 155; memcpy(p+4, a
 *             stack word holding 0x00964000, 4) (OUI 00 40 96 00); memcpy(p+8, prev+6, 6) (the previous
 *             BSSID); p[14], p[15] = prev[5], prev[4] (the channel, big-endian from the halfword prev+4);
 *             s = the byte dev+0x1f0 (SSID length), p[16] = 0, p[17] = s; memcpy(p+18, dev+0x1f1, s); the
 *             tick (cmnos slot 0x58) read once, t: p[50] = byte 1 of (t - the word prev+12), p[51] = byte 0 of
 *             it; the halfword b+74 += 52, written as two bytes; iapp[0] = 0, iapp[1] = 68 (IAPP length 0x44);
 *             r = txrx_encap_and_send(dev, f): 0 -> 0; else txrx_tx_buf_release(dev, f, 0) and -1.
 * Parameters: dev - the device context; prev - the previous-AP record (ccx+0x29c: +4 channel, +6 BSSID,
 *             +12 the tick when it was left).
 * Returns:    0 sent, 2 no frame, -1 send failed.
 * Kind:       calls; ROM routines through the indirection table; byte stores.
 */
#include "fw.h"



int ccx_send_adjacent_ap_report(u8 *dev, u8 *prev)
{
    u8 *iapp;
    u32 oui;
    u8 *f, *b, *p;
    u32 c, s, t, x, h;
    int (*fn)();

    f = (u8 *)ccx_iapp_alloc_frame(dev, dev + 0x244, 48, 0, &iapp);
    if (f == 0)
        return 2;
    b = *(u8 **)(f + 16);
    p = *(u8 **)(b + 76);
    FW_ORDER();             /* the stock reads the data pointer before the offset */
    p += *(u16 *)(b + 74);
    fn = CMNOS_CALL(0xc0);
    FW_ORDER();
    p[3] = 48;
    FW_ORDER();
    p[2] = 0;
    FW_ORDER();
    p[0] = 0;
    FW_ORDER();
    p[1] = 155;
    FW_ORDER();
    oui = 0x00964000;
    fn(p + 4, &oui, 4);
    cmnos_memcpy(p + 8, prev + 6, 6);
    c = *(u16 *)(prev + 4);
    fn = CMNOS_CALL(0xc0);
    FW_ORDER();
    c = (c >> 8) | (c & 0xff) << 8;
    p[14] = c;
    FW_ORDER();
    p[15] = c >> 8;
    FW_ORDER();
    s = dev[0x1f0];
    FW_ORDER();
    p[16] = s << 8;
    FW_ORDER();
    p[17] = s;
    FW_ORDER();
    fn(p + 18, dev + 0x1f1, s);
    t = CMNOS_CALL(0x58)();
    x = *(u32 *)(prev + 12);
    t -= x;                 /* F-070: both bytes of the age from the one reading */
    p[50] = t >> 8;
    FW_ORDER();
    p[51] = t;
    FW_ORDER();
    h = *(u16 *)(b + 74) + 52;
    b[74] = h;
    FW_ORDER();
    b[75] = h >> 8;
    FW_ORDER();
    iapp[0] = 0;
    FW_ORDER();
    iapp[1] = 68;
    if (txrx_encap_and_send(dev, f) == 0)
        return 0;
    txrx_tx_buf_release(dev, f, 0);
    return -1;
}
