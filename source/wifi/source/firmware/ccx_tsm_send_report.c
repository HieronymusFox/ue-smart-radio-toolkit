/* ccx_tsm_send_report.c - FIXED C for the stock function ccx_tsm_send_report: sends the AP a traffic stream metrics report and clears the statistics (fix F-067, F-068, F-180, F-181) */
/*
 * @replaces ccx_tsm_send_report 0x52d4d8
 * @fix F-067 a TSID that names no admitted stream (ccx_tsid_to_ac 255) sends no report and touches no statistics; returns -1 (not sent)
 * @fix F-068 the roam count byte is the change since the last report, word stats+0 - the baseline byte acs[20] (stock subtracted m[20], just cleared)
 * @fix F-180 the delay divisor is the u16 difference (u16 acs+16 - u16 acs+10) modulo 2^16 (stock: modulo 2^32)
 * @fix F-181 no free buffer (ccx_iapp_alloc_frame 0) returns -1 (not sent) before the buffer is used
 *
 * Stock:      0x52d4d8 (code view 0x92d4d8), 338 bytes, text/unassigned_52c000.S; the equivalent C is
 *             c\ccx_tsm_send_report.c.
 * What:       stats = cm_get_stats() (the roam statistics); ac = ccx_tsid_to_ac(dev, tsm[78]): 255 -> -1;
 *             acs = txrx_ac_stats_ptr(ac) (the stream's 24-byte statistics); frame = ccx_iapp_alloc_frame(dev,
 *             dev+0x244 (the BSSID), 50, 129, &iapp_len): 0 -> -1; memset(iapp_len+4, 0, 6) (the IAPP
 *             destination); desc = word frame+16, off = u16 desc+74, cur = word desc+76 + off; cur[1] = cur[0]
 *             = 0 (dialog token 0); cursor = cur+2; length += 34; m = ccx_tsm_write_report_elem_hdr(dev, 0, 0,
 *             6, &cursor, 32) - 24; memset(m, 0, 24); m[0..9] = the five u16 words acs+0..8 (little-endian
 *             bytes); the average delay u32 acs+12 / (u16)(u16 acs+16 - u16 acs+10) to m[12..15] when both are
 *             nonzero; m[10..11] = u16 acs+10, m[16..17] = u16 acs+16; when the byte acs[20] < word stats+0:
 *             m[18..19] = word stats+16 and m[20] = word stats+0 - acs[20]; else m[18..20] = 0. memset(acs, 0,
 *             24); then acs[18..19] = word stats+16 and acs[20] = word stats+0 (the baseline for the next
 *             interval); ccx_iapp_finish_and_send(dev, 32, frame, dev+0x244, iapp_len).
 * Trigger:    fixes\hints\ccx_tsm_send_report.py: the stock calls txrx_ac_stats_ptr(255) (F-067); reads word 16
 *             through a NULL frame (F-181); divides by a difference above 0xffff (F-180); takes the roam
 *             branch (0x52d5d9) with a nonzero baseline byte acs[20] (F-068).
 * Parameters: dev; tsm - the TSM record (ccx+0x2ac). Callers also pass 0x200 in a third register that the
 *             function never reads.
 * Returns:    ccx_iapp_finish_and_send's result, or -1.
 */
#include "fw.h"


int ccx_tsm_send_report(u8 *dev, u8 *tsm)
{
    u8 *stats, *acs, *dest, *iapp_len, *cursor, *frame, *desc, *cur, *m;
    u32 off, t, a10w, a11w, a12w, a13w, s0, c, v20, ac;

    stats = (u8 *)cm_get_stats();
    ac = ccx_tsid_to_ac(dev, tsm[78]);
    if (ac == 255)
        return -1;
    acs = (u8 *)txrx_ac_stats_ptr(ac);
    dest = dev + 0x244;
    frame = ccx_iapp_alloc_frame(dev, dest, 50, 129, &iapp_len);
    if (frame == 0)
        return -1;
    cmnos_memset(iapp_len + 4, 0, 6);
    desc = *(u8 **)(frame + 16);
    FW_ORDER();
    off = *(u16 *)(desc + 74);
    FW_ORDER();
    cur = *(u8 **)(desc + 76) + off;
    FW_ORDER();
    cur[1] = 0;
    FW_ORDER();
    cur[0] = 0;
    FW_ORDER();
    off += 34;
    cursor = cur + 2;
    desc[74] = off;
    FW_ORDER();
    desc[75] = off >> 8;
    FW_ORDER();
    m = ccx_tsm_write_report_elem_hdr(dev, 0, 0, 6, &cursor, 32) - 24;
    FW_OPAQUE(m);           /* m + k with k >= 0: no negative offsets from the returned pointer */
    cmnos_memset(m, 0, 24);
    {
        u8 *p = m, *a = acs;

        do {                /* m[0..9] = the five u16 words acs+0..8, low byte first, in the stock order */
            t = *(u16 *)a;
            FW_ORDER();
            p[0] = t;
            FW_ORDER();
            p[1] = t >> 8;
            FW_ORDER();
            p += 2;
            a += 2;
        } while (p != m + 10);
    }
    a12w = *(u16 *)(acs + 10);
    FW_ORDER();
    a11w = *(u16 *)(acs + 16);
    FW_ORDER();
    a10w = *(u32 *)(acs + 12);
    FW_ORDER();
    a11w = (u16)(a11w - a12w);
    if (a10w != 0 && a11w != 0) {
        u32 q = lib_udivsi3(a10w, a11w);

        a12w = *(u16 *)(acs + 10);
        FW_ORDER();
        m[12] = q;
        FW_ORDER();
        m[13] = q >> 8;
        FW_ORDER();
        m[14] = q >> 16;
        FW_ORDER();
        m[15] = q >> 24;
        FW_ORDER();
    }
    a13w = *(u16 *)(acs + 16);
    FW_ORDER();
    s0 = *(u32 *)stats;
    FW_ORDER();
    c = acs[20];
    FW_ORDER();
    m[10] = a12w;
    FW_ORDER();
    m[16] = a13w;
    FW_ORDER();
    m[11] = a12w >> 8;
    FW_ORDER();
    m[17] = a13w >> 8;
    FW_ORDER();
    if (c < s0) {
        u32 s16;

        s16 = *(u32 *)(stats + 16);
        FW_ORDER();
        m[18] = s16;
        FW_ORDER();
        v20 = s0 - c;
        m[19] = s16 >> 8;
        FW_ORDER();
    } else {
        m[19] = 0;
        FW_ORDER();
        m[18] = 0;
        FW_ORDER();
        v20 = 0;
    }
    m[20] = v20;
    cmnos_memset(acs, 0, 24);
    s0 = *(u32 *)stats;
    FW_ORDER();
    t = *(u32 *)(stats + 16);
    FW_ORDER();
    acs[18] = t;
    FW_ORDER();
    acs[20] = s0;
    FW_ORDER();
    acs[19] = t >> 8;
    FW_ORDER();
    return ccx_iapp_finish_and_send(dev, 32, frame, dest, iapp_len);
}
