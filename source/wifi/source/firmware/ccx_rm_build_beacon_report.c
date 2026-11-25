/* ccx_rm_build_beacon_report.c - FIXED C for the stock function ccx_rm_build_beacon_report: writes the CCX beacon reports (one per roam-table AP, or one per recorded beacon slot) at the report cursor (fix F-206) */
/*
 * @replaces ccx_rm_build_beacon_report 0x52c434
 * @fix F-206 scan mode 2 writes a roam-table entry only while the report stays within the 500 bytes the RM
 *            buffer has after the IAPP header and the dialog token (descriptor length 0x224 from W+94, body
 *            from W+142: ccx_iapp_alloc_frame's 38 header bytes from W+102 and ccx_rm_send_report's token);
 *            stock wrote every entry, L + 38 bytes each (L the profile SSID length): 8 entries with L >= 25
 *            passed the buffer's end at 0x5103f2 (L = 32 to 0x51042d, over wow_ctx_ptr .. whal_ram_ctx)
 *
 * Stock:      0x52c434 (code view 0x92c434), 662 bytes; the equivalent C is c\ccx_rm_build_beacon_report.c.
 * Trigger:    fixes\hints\ccx_rm_build_beacon_report.py: scan mode 2 and N entries written with
 *             N * (L + 38) > 500.
 *
 * What:       cur = *cursor (a frame word passed by address to the helpers); an 8-byte zero buffer.
 *             Scan mode 2 (req byte 9, beacon table): a 2-byte SSID element header (0, len = dev+0x1f0) and the
 *             profile SSID (dev+0x1f1) in the frame; for each of the n = ro_get_roam_table(table) nodes with bit 0
 *             of byte +24: p = ccx_rm_write_report_elem_hdr(dev, req, &cur, (len + 2 + 28) & 0xffff); p+2 = the
 *             node's BSSID (+148, 6 bytes); p[1] = node byte +12 (the record's average RSSI, ro_bss +0x0c: data_d.md); p+8..+11 = node word +28; p+12 = 8
 *             bytes from node+88 (timestamp); p+20/+21 = node halfword +32; p+22/+23 = node halfword +26; p[0] =
 *             ccx_phy_type_by_mode[halfword (node+8)+4 & 3]; p+24 = the SSID element; total += len + 36, cur +=
 *             len + 24.
 *             Other modes: for each of the four beacon slots of rm (86 bytes apart) whose timestamp (+0x131) is not
 *             all zero (cmnos 0xc8, a compare, against the zero buffer): cur+12 = the slot's first 24 bytes
 *             (+0x125); the cursor cur+36 is advanced by ccx_copy_ie over the slot's SSID (+0x13d), +0x15f and
 *             rates (+0x165) elements, the element at +0x177 when its type byte is 3 and the one at +0x16f when
 *             its type byte is 221; len = 24 + their lengths (& 0xff); ccx_rm_write_report_elem_hdr(dev, req,
 *             &cur, (len + 4) & 0xffff); total += len + 12, cur += len.
 *             Both: *cursor += total.
 * Parameters: dev - the wlan device context; rm - the CCX radio-measurement context; req - the measurement
 *             request; cursor - the report write cursor (advanced).
 * Returns:    the number of bytes written.
 * Kind:       report building; memset, memcpy and a compare through the cmnos table; calls with frame
 *             objects. The locals are one array that is the stock frame word for word (160 bytes, a frame of
 *             192 as the stock's), because the helpers get addresses inside it and the SSID copy has no bound.
 *             FLAW (kept): the roam loop runs to the count ro_get_roam_table returns with no bound of 8,
 *             the size of the frame's table; with a larger count it would take the words after the table
 *             (the stock code's spill slots, then the caller's frame) for node pointers. The real callee never
 *             returns more than 8 (its table holds 8). The check does not compare counts above 8: the hint
 *             file c/hints/ccx_rm_build_beacon_report.py (RET_MAX) takes every drawn return value of
 *             ro_get_roam_table modulo 9, since past the frame the two builds would read memory the checker
 *             does not model as the same.
 *             FLAW (kept): the SSID length byte dev+0x1f0 is copied unbounded into the 46 bytes before the table.
 */
#include "fw.h"


/* the cmnos table's base loaded anew at the call (as the stock code does inside the roam loop, where all six
   registers that outlive a call are taken): given the address as a C constant, gcc keeps it in one of those
   registers and spills a loop variable above the frame array, where the stock frame has no such word. The asm
   is the stock's own L32R of the table's address (the assembler makes the literal) */
#define CCX_SLOT(off)   ({ u8 *ccx_t_; __asm__ volatile("movi\t%0, cmnos_api_table" : "=r"(ccx_t_)); \
                           *(int (**)())(ccx_t_ + (off)); })

int ccx_rm_build_beacon_report(u8 *dev, u8 *rm, u8 *req, u8 **cursor)
{
    /* fr: the stock frame sp+0..sp+159 at the same offsets: +0 cur, +4 the copy cursor, +8 the zero buffer, +16
       the SSID element, +64 the roam table (8 words), +96 the length byte of ccx_copy_ie, and the words the
       stock code spills there and reads back: +100 rm, +104 the header length, +108 req, +112 cursor, +148 p,
       +152 dev; +116 the count of slots left in the other modes. (+120..+144, the stock code's seven slot
       pointers of those modes, are one register here: no frame object the helpers get reaches them.) */
    u32 fr[40];
    u8 *fb = (u8 *)fr;
    u32 total = 0;
    u32 mode;

    fr[25] = (u32)rm;
    fr[38] = (u32)dev;
    fr[28] = (u32)cursor;
    fr[0] = (u32)*cursor;
    fr[1] = 0;
    FW_ORDER();
    CCX_SLOT(0xbc)(fb + 8, 0, 8);
    mode = req[9];
    fr[27] = (u32)req;
    FW_ORDER();
    if (mode == 2) {
        u32 len, n;
        u32 *pp, *pe;

        fb[16] = 0;
        len = dev[0x1f0];
        fb[17] = (u8)len;
        FW_ORDER();
        CCX_SLOT(0xc0)(fb + 18, dev + 0x1f1, len);
        len = (len + 2) & 0xff;
        n = ro_get_roam_table(fr + 16);
        if (n == 0)
            goto done;
        pp = fr + 16;
        pe = pp + n;
        fr[26] = (len + 28) & 0xffff;
        FW_ORDER();
        do {
            u8 *node = (u8 *)*pp;

            FW_ORDER();
            if (node[24] & 1) {
                u8 *p;
                u32 x;

                {
                    /* F-206: the entry would pass the RM buffer's end. The sum is a temporary that dies at the
                       test (FW_OPAQUE keeps gcc from holding it, or len + 36, across the calls below: with a
                       seventh value live across a call gcc spilled two words above the stock's frame array) */
                    u32 t = len;

                    FW_OPAQUE(t);
                    if (total + t + 36 > 500)
                        goto done;
                }
                p = (u8 *)ccx_rm_write_report_elem_hdr(dev, (u8 *)fr[27], (u8 **)fr, fr[26]);
                fr[37] = (u32)p;
                FW_ORDER();
                CCX_SLOT(0xc0)(p + 2, node + 148, 6);
                p = (u8 *)fr[37];
                FW_ORDER();
                x = node[12];
                FW_ORDER();
                p[1] = (u8)x;
                FW_ORDER();
                x = LASTA_RD32(node + 28);
                p[8] = (u8)x;
                FW_ORDER();
                p[9] = (u8)(x >> 8);
                FW_ORDER();
                p[10] = (u8)(x >> 16);
                FW_ORDER();
                p[11] = (u8)(x >> 24);
                FW_ORDER();
                CCX_SLOT(0xc0)(p + 12, node + 88, 8);
                {
                    u8 *m = *(u8 **)(node + 8);

                    FW_ORDER();
                    p = (u8 *)fr[37];
                    FW_ORDER();
                    x = *(u16 *)(node + 32);
                    FW_ORDER();
                    p[20] = (u8)x;
                    FW_ORDER();
                    p[21] = (u8)(x >> 8);
                    FW_ORDER();
                    x = *(u16 *)(node + 26);
                    FW_ORDER();
                    p[22] = (u8)x;
                    FW_ORDER();
                    p[23] = (u8)(x >> 8);
                    FW_ORDER();
                    x = *(u16 *)(m + 4);
                    FW_ORDER();
                    x = ccx_phy_type_by_mode[x & 3];
                    FW_ORDER();
                    p[0] = (u8)x;
                    FW_ORDER();
                }
                fr[1] = (u32)(p + 24);
                FW_ORDER();
                CCX_SLOT(0xc0)(p + 24, fb + 16, len);
                total += len + 36;
                fr[0] = fr[0] + 24 + len;
                FW_ORDER();
            }
            pp++;
        } while (pp != pe);
        goto done;
    }
    {
        u8 *slot = (u8 *)fr[25];

        fr[29] = 4;                     /* the count of slots left, at its stock place */
        do {
            if (CMNOS_CALL(0xc8)(slot + 0x131, fb + 8, 8) != 0) {
                u32 len;
                u8 *r;

                cmnos_memcpy((u8 *)fr[0] + 12, slot + 0x125, 24);
                fr[1] = fr[0] + 36;
                FW_ORDER();
                r = (u8 *)ccx_copy_ie(dev, (u8 **)(fr + 1), slot + 0x13d, fb + 96);
                fr[1] = (u32)r;
                FW_ORDER();
                len = fb[96] + 24;
                FW_OPAQUE(len);         /* one running sum in a register, as the stock code keeps it */
                r = (u8 *)ccx_copy_ie(dev, (u8 **)(fr + 1), slot + 0x15f, fb + 96);
                fr[1] = (u32)r;
                FW_ORDER();
                len += fb[96];
                FW_OPAQUE(len);
                r = (u8 *)ccx_copy_ie(dev, (u8 **)(fr + 1), slot + 0x165, fb + 96);
                {
                    u32 t;

                    FW_ORDER();
                    t = slot[0x177];
                    len = (len + fb[96]) & 0xff;
                    fr[1] = (u32)r;
                    FW_ORDER();
                    if (t == 3) {
                        r = (u8 *)ccx_copy_ie(dev, (u8 **)(fr + 1), slot + 0x177, fb + 96);
                        len = (fb[96] + len) & 0xff;
                        fr[1] = (u32)r;
                        FW_ORDER();
                    }
                }
                FW_OPAQUE(slot);        /* no address shared with the test above (gcc would spill it) */
                if (slot[0x16f] == 221) {
                    r = (u8 *)ccx_copy_ie(dev, (u8 **)(fr + 1), slot + 0x16f, fb + 96);
                    fr[1] = (u32)r;
                    FW_ORDER();
                    len = (fb[96] + len) & 0xff;
                }
                ccx_rm_write_report_elem_hdr(dev, (u8 *)fr[27], (u8 **)fr, (len + 4) & 0xffff);
                total += len + 12;
                fr[0] = fr[0] + len;
                FW_ORDER();
            }
            slot += 86;
            fr[29] = fr[29] - 1;
        } while (fr[29] != 0);
    }
done:
    cursor = (u8 **)fr[28];
    FW_ORDER();
    *cursor = *cursor + total;
    return total;
}
