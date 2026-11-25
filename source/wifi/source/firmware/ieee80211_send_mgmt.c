/* ieee80211_send_mgmt.c - FIXED C for the stock function ieee80211_send_mgmt: builds the body of an authentication, (re)association request, disassociation, deauthentication or action frame in a transmit buffer and sends it (fix F-195) */
/*
 * @replaces ieee80211_send_mgmt 0x51ab88
 * @fix F-195 a category-0 (spectrum management) action frame is sent with its element: length 3 + 2 + the
 *            element's length byte, at most the 7 bytes written (stock 0x91abdd/0x91b0bc: 3, so the TPC Report
 *            element 35/2/power/margin behind the token was never sent)
 * @trigger 0x91b080
 *
 * Stock:      0x51ab88 (code view 0x91ab88), 1440 bytes, text/mgmt.S
 * What:       By subtype (the frame control's subtype byte):
 *             0xb0 authentication: arg word 0 = sequence (low half) and status (high half, signed), word 1 =
 *               the challenge text for sequence 3 (asserted non-zero). Body: algorithm (connection byte +56),
 *               sequence, status; with status 0 and a challenge the element 16 of 128 bytes (halfword 0x8010,
 *               then the text). Sequence 3 is sent encrypted (buffer flag 16), 136 bytes, response timer
 *               3,000 ms; else 6 bytes, 1,500 ms.
 *             0x00 / 0x20 (re)association request: the length is summed first (the connection's stored
 *               elements, the CCX elements when the BSS byte +37 is set, two optional 241-byte records, 46
 *               more on a channel whose flags have bits 0..1 clear), then the body is written: capability
 *               (ESS 1 or IBSS 2 by wlan word +0x18c; privacy 16 unless wlan word +0x220 is 1; short slot
 *               0x400 and short preamble 32 from the BSS's capability at +26; spectrum management 0x100 on
 *               such a channel), listen interval (connection halfword +42, or computed from +40 and the
 *               BSS's beacon interval; also stored at wlan +0x134a), for 0x20 the current AP's address, the
 *               SSID, rates and extended rates (cmnos slots 0x2e4, 0x2dc, 0x2e0), power capability and
 *               supported channels (slots 0x2d4, 0x2d8) on such a channel, the connection's own elements, the
 *               WMM information element and the TSPECs of the admitted streams, the CCX elements, the stored
 *               element at connection +0x366 and the two records (each cleared after use). The length is
 *               asserted not to exceed the estimate, written to the descriptor, and the body saved for the
 *               host (cm_save_assoc_req_info). Response timer 1,500 ms.
 *             0xa0 / 0xc0 disassociation / deauthentication: the reason (arg word 0) as a halfword; the
 *               header's destination record is 0 (mgmt_add_header_and_send then uses the BSS).
 *             0xd0 action: arg word 0's low byte is the category. 17 (WMM): category, action, token, 0 and
 *               the TSPEC element of the stream arg word 0 >> 24 (slot 0x2e8), the stream's byte +4 set to
 *               153 when its word +0 is set. 0 (spectrum management): category, action, token, then 4 bytes
 *               from arg word 1; the length is written as 3 (FLAW: the 4 bytes are not counted). Any other
 *               category: "Unknown category code %d in ACTION frame", and the buffer is still sent with the
 *               length 100 it was given.
 *             Any other subtype: "%s: called with NULL abf exitting for type %x", returns 14.
 *             With a response time the timer node +164 is set up (cmnos slot 0x140 with
 *             wlan_mgmt_timeout_cb and wlan) and armed (slot 0x134); then mgmt_add_header_and_send.
 * Parameters: wlan - the wlan context; node - the peer's record; subtype; arg - the words described above.
 * Returns:    mgmt_add_header_and_send's result; 2 when no transmit buffer; 14 for an unknown subtype.
 * Kind:       loads and stores through the drawn pointers (wlan, the connection, the BSS, the buffer, its
 *             descriptor, the body) in the stock number and order; calls through the cmnos table; a
 *             44-byte stack buffer for the supported-channels element; four vendor assertions.
 */
#include "fw.h"


#define RD32 LASTB_RD32
#define RD16 LASTB_RD16
#define RD8  LASTB_RD8
#define WR16 LASTB_WR16
#define WR8  LASTB_WR8

int ieee80211_send_mgmt(u8 *wlan, u8 *node, u32 subtype, u32 *arg)
{
    u8 *cm0, *cm, *bss, *buf, *desc, *frm, *q, *p, *hdr_node, *ts, *uf, *e365;
    u32 arg0, rate, flags, timeout, len, cap, is5, li, i, n, x, nt, mode, us;
    int (*cb)();
    u32 chbuf[11];

    cm0 = (u8 *)RD32(wlan + 0x1e0);
    bss = (u8 *)RD32(wlan + 0x1004);
    hdr_node = node;
    buf = 0;
    cb = 0;
    flags = 0;
    timeout = 0;
    arg0 = RD32(arg);
    rc_get_table(wlan);
    rate = RD16((u8 *)rc_get_table(wlan) + 56);
    if (subtype == 0xb0)
        goto auth;
    if (subtype == 0 || subtype == 0x20)
        goto assoc;
    if (subtype == 0xa0 || subtype == 0xc0)
        goto deauth;
    if (subtype != 0xd0)
        goto L51ac48;

    /* ---- 0xd0: action */
    buf = (u8 *)txrx_get_tx_buf(wlan, 1, 0, 0);
    if (buf == 0)
        return 2;
    desc = (u8 *)RD32(buf + 16);
    WR8(desc + 75, 0);
    WR8(desc + 74, 100);
    frm = (u8 *)RD32(desc + 76);
    x = arg0 & 0xff;
    if (x == 17) {
        WR8(frm, arg0);
        WR8(frm + 1, arg0 >> 8);
        WR8(frm + 2, arg0 >> 16);
        WR8(frm + 3, 0);
        ts = (u8 *)txrx_tspec_get(wlan, arg0 >> 24);
        q = (u8 *)CMNOS_CALL(0x2e8)(frm + 4, ts, rate);
        if (RD32(ts) != 0)
            WR8(ts + 4, 153);
        n = RD16(desc + 74);
        len = (u32)(q - frm);
        if ((s32)n < (s32)len)
            FW_ASSERT_TRAP(0x004e2200 + 0x300 + 17);
        WR8(desc + 74, len);
        WR8(desc + 75, len >> 8);
    } else if (x == 0) {
        WR8(frm, arg0);
        WR8(frm + 2, arg0 >> 16);
        WR8(frm + 1, arg0 >> 8);
        cmnos_memcpy(frm + 3, RD32((u8 *)arg + 4), 4);
        len = RD8(frm + 4) + 5;         /* F-195: category, action, token and the element (id, length, body) */
        if (len > 7)
            len = 7;                    /* no more than the 4 element bytes copied */
        if (RD16(desc + 74) < len)
            FW_ASSERT_TRAP(0x004e2200 + 0x300 + 125 + 68);
        WR8(desc + 74, len);
        WR8(desc + 75, 0);
    } else {
        cmnos_printf(str_unknown_action_category, x);
    }
L51ac48:
    goto L51acf1;

    /* ---- 0xb0: authentication */
auth:
    {
        u32 seq, alg;
        s32 status;

        timeout = 0x5dc;
        x = RD32(arg);
        len = 6;
        status = (s32)x >> 16;
        seq = x & 0xffff;
        if (seq == 3) {
            if (RD32((u8 *)arg + 4) == 0)
                FW_ASSERT_TRAP(0x004e1271);
            len = 136;
            flags = 16;
            timeout = 0xbb8;
        }
        buf = (u8 *)txrx_get_tx_buf(wlan, (flags | 1) & 0xff, 0, 0);
        if (buf == 0)
            return 2;
        desc = (u8 *)RD32(buf + 16);
        cm = (u8 *)RD32(wlan + 0x1e0);
        WR8(desc + 74, len);
        WR8(desc + 75, len >> 8);
        frm = (u8 *)RD32(desc + 76);
        alg = RD8(cm + 56);
        WR16(frm, alg);
        WR16(frm + 2, seq);
        WR16(frm + 4, status);
        if (status == 0) {
            u8 *text = (u8 *)RD32((u8 *)arg + 4);

            if (text != 0) {
                WR16(frm + 6, 0x8010);
                cmnos_memcpy(frm + 8, text, 128);
            }
        }
        cb = (int (*)())wlan_mgmt_timeout_cb;
        goto L51acf1;
    }

    /* ---- 0xa0, 0xc0: disassociation, deauthentication */
deauth:
    buf = (u8 *)txrx_get_tx_buf(wlan, 1, 0, 0);
    if (buf == 0)
        return 2;
    desc = (u8 *)RD32(buf + 16);
    hdr_node = 0;
    WR8(desc + 74, 2);
    frm = (u8 *)RD32(desc + 76);
    WR8(desc + 75, 0);
    WR16(frm, arg0);
    goto L51acf1;

    /* ---- 0x00, 0x20: association and reassociation request */
assoc:
    cm = (u8 *)RD32(wlan + 0x1e0);
    e365 = cm0 + 0x2e5;
    n = RD16(cm + 82);
    len = RD8(e365 + 128);
    p = cm + 0x134;
    len += n;
    x = RD8(bss + 37);
    len += 0x144;
    if (x != 0)
        len += ccx_assoc_ie_len(wlan, subtype == 0x20);
    for (i = 0; i < 2; i++)
        len += RD8(p + i * 241);
    {
        u8 *ch = (u8 *)RD32(bss + 8);

        is5 = (RD16(ch + 4) & 3) == 0;
    }
    if (is5)
        len += 46;
    buf = (u8 *)txrx_get_tx_buf(wlan, 1, 0, 0);
    if (buf == 0)
        return 2;
    mode = RD32(wlan + 0x220);
    x = RD32(wlan + 0x18c);
    cap = x != 0 ? 1 : 2;
    desc = (u8 *)RD32(buf + 16);
    WR8(desc + 74, len);
    WR8(desc + 75, len >> 8);
    nt = RD32(wlan + 0x190);
    frm = (u8 *)RD32(desc + 76);
    if (mode != 1)
        cap |= 16;
    if (nt == 1 || nt == 3) {
        if (RD16(bss + 26) & 0x400)
            cap |= 0x400;
    }
    if (nt == 1 || nt == 3 || nt == 2) {
        if (node != 0 && bss != 0) {
            x = RD16(bss + 26);
            if ((x & 0x20) && RD8(wlan + 0x12c2 + 126) == 0)
                cap |= 32;
        }
    }
    cm = (u8 *)RD32(wlan + 0x1e0);
    if (is5)
        cap |= 0x100;
    WR16(frm, cap);
    li = RD16(cm + 42);
    if (li == 0) {
        s32 a = RD16(cm + 40);
        s32 b = RD16(bss + 32);

        li = lib_divsi3(a - 1, b) + 1;
    }
    WR16(wlan + 0x12c2 + 136, li);
    WR16(frm + 2, li);
    q = frm + 4;
    if (subtype == 0x20) {
        cmnos_memcpy(q, (u8 *)RD32(wlan + 0x1e0) + 76, 6);
        q += 6;
    }
    q = (u8 *)CMNOS_CALL(0x2e4)(q, wlan + 0x1f1, RD8(wlan + 0x1f0));
    q = (u8 *)CMNOS_CALL(0x2dc)(q, node + 12);
    q = (u8 *)CMNOS_CALL(0x2e0)(q, node + 12);
    if (is5) {
        x = dc_get_tx_power_limit(RD16(bss + 34));
        q = (u8 *)CMNOS_CALL(0x2d4)(q, x & 0xff);
        dc_copy_supported_channels_ie((u8 *)chbuf);
        q = (u8 *)CMNOS_CALL(0x2d8)(q, chbuf);
    }
    cm = (u8 *)RD32(wlan + 0x1e0);
    n = RD16(cm + 82);
    if (n != 0) {
        cmnos_memcpy(q, cm + 84, n);
        q += RD16((u8 *)RD32(wlan + 0x1e0) + 82);
    }
    uf = (u8 *)txrx_uapsd_ac_flags_get();
    WR8(uf, 0);
    if (RD8(wlan + 0x12c2 + 127) != 0 && RD32(bss + 132) != 0) {
        if (RD32(bss + 136) != 0)
            us = (u32)txrx_uapsd_state_get(wlan);
        else
            us = 0;
        q = (u8 *)ieee80211_add_wmm_info_ie(q, (const u8 *)us, uf);
        if (((int (*)())btcoex_scan_gate)(q) != 2) {
            for (i = 0; i != 4; i = (i + 1) & 0xff) {
                if (RD8(bss + 6 * i + 58) != 0) {
                    ts = (u8 *)txrx_tspec_get(wlan, i);
                    q = (u8 *)CMNOS_CALL(0x2e8)(q, ts, rate);
                    if (RD32(ts) != 0)
                        WR8(ts + 4, 153);
                }
            }
        }
    }
    if (RD8(bss + 37) != 0)
        q = (u8 *)ccx_write_assoc_ies(wlan, wlan + 0x1d4, bss + 148, q, (u8 *)RD32(wlan + 0x1e0) + 84,
                                      subtype == 0x20);
    n = RD8(e365 + 128);
    if (n != 0) {
        cmnos_memcpy(q, cm0 + 0x366, n);
        q += RD8(e365 + 128);
    }
    for (i = 0; i != 2; i++) {
        n = RD8(p);
        if (n != 0) {
            cmnos_memcpy(q, p + 1, n);
            n = RD8(p);
            WR8(p, 0);
            q += n;
        }
        p += 241;
    }
    n = RD16(desc + 74);
    len = (u32)(q - frm);
    if ((s32)n < (s32)len)
        FW_ASSERT_TRAP(0x004e1f51);
    WR8(desc + 75, len >> 8);
    WR8(desc + 74, len);
    cm_save_assoc_req_info(bss, frm, len, subtype);
    timeout = 0x5dc;
    cb = (int (*)())wlan_mgmt_timeout_cb;

L51acf1:
    if (buf == 0) {
        cmnos_printf(str_send_mgmt_null_abf, str_ieee80211_send_mgmt, subtype);
        return 14;
    }
    if (timeout != 0) {
        u8 *t = node + 164;

        CMNOS_CALL(0x140)(t, cb, wlan);
        CMNOS_CALL(0x134)(t, timeout, 0);
    }
    return mgmt_add_header_and_send(wlan, hdr_node, buf, subtype);
}
