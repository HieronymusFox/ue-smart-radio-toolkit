/* ieee80211_recv_assoc_resp.c - FIXED C (fix F-201) for the stock function ieee80211_recv_assoc_resp: handles an association or reassociation response: status, association id, rates, the WMM parameter and TSPEC elements, the CCX traffic-stream-metrics element, and moves the node to the RUN state */
/*
 * @replaces ieee80211_recv_assoc_resp 0x51a11c
 * @fix F-201 a WMM TSPEC element after the fourth is ignored: the pointer array on the stack has 4 entries (the 16
 *      bytes copied from wmm_tspec_ptrs_init) and the stock stored tspec[n] with n counting to 255 unchecked,
 *      over the function's other stack words
 * Trigger:    fixes\hints\ieee80211_recv_assoc_resp.py (a response whose element walk meets 5 or more TSPECs)
 *
 * Stock:      0x51a11c (code view 0x91a11c), 684 bytes, text/unassigned_518000.S
 * What:       A stack array of 4 TSPEC element pointers is filled from wmm_tspec_ptrs_init (the ROM memcpy,
 *             called directly). Not a station (wlan+0x18c != 1) or the node not in state 3 (word node+8):
 *             the node's timer (node+164) is cancelled (cmnos slot 0x138), the counter wlan+0x1094 += 1,
 *             return 0. Errors return -1 after cancelling the timer, each with its counter: a frame shorter
 *             than 30 bytes (wlan+0x10ac); a status (u16 frame+26, also stored in *status_out) other than 0,
 *             or an association id (u16 frame+28, 14 bits) above 2007, which also clears *status_out
 *             (wlan+0x10c8); no rates element (wlan+0x10a4); a rates element longer than 15 (wlan+0x10a8);
 *             no rate left after ieee80211_setup_rates(wlan, node + 12, rates, extended rates, 15)
 *             (wlan+0x10dc). The assertion 0x4e3f51 for no current BSS (wlan+0x1004). The elements from
 *             frame+30: 1 rates, 50 extended rates, 221 with OUI 00 50 f2 type 2: subtype 1 the WMM parameter
 *             element, subtype 2 a TSPEC (appended to the array); 221 with 00 40 96 07: the CCX element.
 *             Then: the BSS's capability (u16 bss+26) = the frame's (u16 frame+24), the node's association
 *             id (u16 node+160); with a WMM parameter element the node's flag 2 (u16 node+36) is set and
 *             ieee80211_parse_wmm_param(wlan, element, 1, 0); when that returns not 0 the U-APSD state's
 *             word 0 = 1 and the node's flag 0x800 is set; without the element flag 2 is cleared. For each
 *             of the 4 TSPEC slots: with an element txrx_wmm_addts_resp(wlan, element, 0), else the slot's
 *             record (txrx_tspec_get(wlan, i)) leaves the pending state (byte +4: 153 -> 0) when it is in
 *             use. ccx_tsm_ie_update(wlan, node, element, 0) with a CCX element; in phy modes 1 and 3
 *             wlan_set_short_slot(wlan, capability & 0x400); capability bit 4 sets the node's flag 32; the
 *             timer is cancelled and ieee80211_new_state(wlan, node, 4, 0).
 * Parameters: wlan; node; chain - the received frame (word +16 the buffer header: +40 the data pointer, u16
 *             +44 the length); is_reassoc - not read; status_out - receives the status code.
 * Returns:    0, or -1 for a response that was counted as an error.
 * Kind:       an element walk, byte loads in the stock order; counters; the assertion idiom.
 */
#include "fw.h"

#define BUMP(off) do { u32 c_ = FIXB_RD32(w + (off)); FIXB_WR32(w + (off), c_ + 1); } while (0)

int ieee80211_recv_assoc_resp(u8 *wlan, u8 *node, u8 *chain, u32 is_reassoc, u16 *status_out)
{
    u8 *tspec[4];
    u8 *w = wlan + 0xe74;
    u8 *hdr = (u8 *)FIXB_RD32(chain + 16);
    u8 *bss = (u8 *)FIXB_RD32(w + 0x190);
    u8 *frame, *end, *p, *tsm = 0, *rates = 0, *xrates = 0, *wmm = 0;
    u32 len, capinfo, status, aid, n = 0, id, elen, hit, oui, t, i, flags;
    int result = 0;

    (cmnos_memcpy)(tspec, wmm_tspec_ptrs_init, 16);
    frame = (u8 *)FIXB_RD32(hdr + 40);
    len = FIXB_RD16(hdr + 44);
    end = frame + len;
    if (FIXB_RD32(wlan + 0x18c) != 1 || FIXB_RD32(node + 8) != 3) {
        CMNOS_CALL(0x138)(node + 164);
        BUMP(0x220);
        goto out;
    }
    if ((s32)(len - 24) < 6) {
        BUMP(0x238);
        result = -1;
        goto out;
    }
    capinfo = FIXB_RD16(frame + 24);
    status = FIXB_RD16(frame + 26);
    FIXB_WR16(status_out, status);
    if (status != 0)
        goto bad_status;
    if (bss == 0)
        FW_ASSERT_TRAP(0x004e3f51);
    aid = FIXB_RD16(frame + 28);
    if ((aid & 0x3fff) > 0x7d7) {
        FIXB_WR16(status_out, 0);
        goto bad_status;
    }
    p = frame + 30;
    while (p < end) {
        id = FIXB_RD8(p + 0);
        elen = FIXB_RD8(p + 1);
        if (id == 1) {
            rates = p;
            elen = FIXB_RD8(p + 1);
        } else if (id == 50) {
            xrates = p;
            elen = FIXB_RD8(p + 1);
        } else if (id == 221) {
            hit = 0;
            if (elen >= 4) {
                oui = FIXB_RD8(p + 5) << 24;
                oui |= FIXB_RD8(p + 4) << 16;
                t = FIXB_RD8(p + 3) << 8;
                t |= FIXB_RD8(p + 2);
                if ((oui | t) == 0x02f25000)
                    hit = 1;
            }
            if (hit) {
                if (elen >= 6 && FIXB_RD8(p + 6) == 1) {
                    wmm = p;
                } else if (elen >= 6 && FIXB_RD8(p + 6) == 2 && n < 4) {   /* F-201: 4 entries */
                    tspec[n] = p;
                    n = (n + 1) & 0xff;
                }
            }
            hit = 0;
            if (elen >= 5) {
                oui = FIXB_RD8(p + 4) << 16;
                oui |= FIXB_RD8(p + 5) << 24;
                t = FIXB_RD8(p + 3) << 8;
                t |= FIXB_RD8(p + 2);
                if ((oui | t) == 0x07964000)
                    hit = 1;
            }
            if (hit)
                tsm = p;
        }
        p = p + elen + 2;
    }
    if (rates == 0) {
        BUMP(0x230);
        result = -1;
        goto out;
    }
    if (FIXB_RD8(rates + 1) >= 16) {
        BUMP(0x234);
        result = -1;
        goto out;
    }
    ieee80211_setup_rates(wlan, node + 12, rates, xrates, 15);
    if (FIXB_RD8(node + 12) == 0) {
        BUMP(0x268);
        result = -1;
        goto out;
    }
    FIXB_WR16(bss + 26, capinfo);
    FIXB_WR16(node + 160, aid);
    flags = FIXB_RD16(node + 36);
    if (wmm != 0) {
        FIXB_WR16(node + 36, flags | 2);
        if (ieee80211_parse_wmm_param(wlan, wmm, 1, 0) != 0) {
            u8 *u = (u8 *)txrx_uapsd_state_get(wlan);

            flags = FIXB_RD16(node + 36);
            FIXB_WR32(u, 1);
            FIXB_WR16(node + 36, flags | 0x800);
        }
    } else {
        FIXB_WR16(node + 36, flags & 0xfffd);
    }
    for (i = 0; i != 4; i++) {
        if (tspec[i] != 0) {
            txrx_wmm_addts_resp(wlan, tspec[i], 0);
        } else {
            u8 *ts = (u8 *)txrx_tspec_get(wlan, i);

            if (FIXB_RD32(ts) != 0 && FIXB_RD8(ts + 4) == 153)
                FIXB_WR8(ts + 4, 0);
        }
    }
    if (tsm != 0)
        ccx_tsm_ie_update(wlan, (u32)node, tsm, 0);
    t = FIXB_RD32(wlan + 0x190);
    if (t == 1 || t == 3)
        wlan_set_short_slot(wlan, capinfo & 0x400);
    if (capinfo & 0x10) {
        flags = FIXB_RD16(node + 36);
        FIXB_WR16(node + 36, flags | 32);
    }
    CMNOS_CALL(0x138)(node + 164);
    ieee80211_new_state(wlan, node, 4, 0);
    return 0;
bad_status:
    BUMP(0x254);
    result = -1;
out:
    if (result != 0)
        CMNOS_CALL(0x138)(node + 164);
    return result;
}
