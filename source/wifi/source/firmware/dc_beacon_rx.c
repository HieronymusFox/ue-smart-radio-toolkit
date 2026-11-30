/* dc_beacon_rx.c - FIXED C for the stock function dc_beacon_rx (fixes F-038, F-222): the discovery module's sink for every parsed beacon and probe response: keeps the BSS table, serves the connected BSS, reports the frame to the host */
/*
 * @replaces dc_beacon_rx 0x525df0
 * @fix F-038 the IBSS merge test's local 64-bit TSF is read twice through the HAL's routine at +44 (ROM
 *            whal_get_tsf64, 0x4e703c, reads the upper word 0x28050 once before the lower 0x2804c); when the two
 *            upper words differ a carry fell between the reads and the second reading is used (stock: one
 *            reading, 2^32 us low when the carry falls between its two register reads, so a beacon behind the
 *            local TSF could pass as ahead of it and trigger the merge). ROM code, no override route (hal+0x02c
 *            is the ROM default in the live table at 0x501950): fixed at this image-side caller, as in
 *            fixes\mgmt_tx_finish.c.
 * @trigger 0x9261c8
 * @fix F-222 a beacon or probe response the receive path cut to its first buffer (fixes\ieee80211_input.c: the
 *            first buffer's length, descriptor halfword +44, is then 800) may lack the elements behind the cut,
 *            so a profile test that fails on it proves nothing. When dc_bss_match_profile answers 0 for such a
 *            frame and the BSS has a record, the record is refreshed as the stock code refreshes a record whose
 *            SSID changed (signal, the metrics, dc_bss_record_update with match 0) instead of being removed or,
 *            for the BSS of the connection, disconnected (wlan_disconnect(dev, 12, 1)); and every refresh of a
 *            record by a cut frame says so to dc_bss_record_update (bit 1 of its fourth argument), which then
 *            keeps what the frame does not carry (fixes\dc_bss_record_update.c). Unchanged: a BSS on the
 *            excluded list (ro_is_bss_excluded) loses its record as before; a cut frame makes a new record only
 *            when it matches; a whole frame un-matches as before. A whole frame of exactly 800 bytes counts as
 *            cut. Without this fix a WPA profile whose WPA element, or a WPS registration whose WPS element,
 *            lies past byte 800 of the access point's beacon was thrown off by the first cut beacon after each
 *            join. The stock run's part of the rule (a record found at the match, 0x926086) and the cut test
 *            are in fixes\hints\dc_beacon_rx.py.
 *
 * Stock:      0x525df0 (code view 0x925df0), 1276 bytes, text/dc.S
 * What:       1. The frame must be of the current channel: with a channel number in the parsed frame (info
 *                halfword +0, from the DS element) that differs from wlan_freq_to_chan(current channel) the
 *                frame is dropped (-1). A frame without one gets the current channel's number written there.
 *             2. A running CCX beacon measurement gets the frame (ccx_rm_record_beacon). Two debug log
 *                records: DC_RECEIVED_ANY_BEACON with the last four bytes of address 3 and with the frame's
 *                64-bit timestamp. The Country element goes to dc_country_ie_note with the signal's low byte.
 *             3. Is the frame of interest to the BSS table: the profile has an SSID (dev byte +0x1f0) and the
 *                frame's SSID element equals it (cmnos slot 200, a memcmp), or the profile's BSSID (flag dev
 *                +0x230, address dev +0x234) equals address 3, or the BSSID is already in the table
 *                (ro_find_bss). A profile BSSID that is set and differs ends the table work.
 *             4. match = dc_bss_match_profile and not ro_is_bss_excluded. A record that exists is refreshed
 *                when match or when its SSID no longer equals the profile's (rssi, the metrics, a channel
 *                change noted, dc_bss_record_update); with no record and match one is made (ro_alloc_bss,
 *                the channel's flag 8 at dc_ctx+60+index, dc_bss_record_init, _update,
 *                ro_add_bss_to_roam_table) when the profile is infrastructure (dev word +0x214 bit 0) or the
 *                station is not connected (cm_get_state_flags bit 0 clear); in an ad-hoc network (bit 1) that
 *                is connected, a beacon whose timestamp is not behind the local TSF (WHAL +44, 64 bits) and,
 *                with ad-hoc power save, carries an ATIM window, makes the station drop its own BSS record
 *                (ro_remove_bss(cm_get_cur_bss())) and take this one (the IBSS merge). No match and no SSID
 *                change for an existing record: the record is removed, or, when it is the BSS of the
 *                connection (dev word +0x1004) and the station is connected or connecting (flags & 9),
 *                wlan_disconnect(dev, 12, 1).
 *             5. A beacon of the connected BSS (infrastructure profile, cm_get_cur_bss() equals the record):
 *                the beacon-update countdown dc_ctx+0x3ac (at 0: dc_beacon_update_complete(0), ro_sq_check of
 *                WHAL +36()), ro_sq_beacon_tick, ro_bmiss_clear, dc_set_param(5, &zero), pm_my_beacon_notify,
 *                debug log DC_RECEIVED_MY_BEACON, and wlan_disconnect(dev, 4, 1) when the record's channel
 *                differs from the current one. With bit 10 of the word dc_ctx+52 (as read at entry): dc_ctx
 *                word +216 |= 4.
 *             6. Always, for a frame that passed 1: with dc_ctx word +216 bit 1 the minimum-dwell timer is
 *                cancelled (cmnos slot 0x138); the current channel's flags (halfword +4) are updated: a frame
 *                with the element at info +52 clears bits 4 and 12 on a channel with bits 0..1 clear and bit
 *                6 set, a frame without it, while dwelling (dc_ctx +216 bit 0), sets bit 4 (unless bits 4 and
 *                8 are set and bit 11 clear) and, on such a channel, bit 12. The 17 probed-SSID entries (33
 *                bytes each from dc_ctx+220: length, SSID) are compared with the frame's SSID element: a hit
 *                sets probed, for a probe response the entry's bit in dc_ctx word +0x324, and the channel's
 *                flag 4. Then dc_report_bssinfo(rxbuf, info, 2 for a probe response else 1, signal byte,
 *                record, probed, match): 28 (sent) gives 10, anything else -1.
 * Parameters: rxbuf - the received buffer (descriptor at +16, the frame at descriptor +40); is_probe_resp;
 *             snr - the signal (whole word to ccx and ro_update_rssi, its low byte elsewhere); unused - a5,
 *             overwritten before any use; info - the parsed frame (ieee80211_recv_beacon's record).
 * Returns:    10 the frame went to the host (the buffer is kept), -1 otherwise.
 * Kind:       a long decision tree, written with the stock labels as gotos; loads through the drawn pointers
 *             (rxbuf, the descriptor, the frame, info, dev, the channel, the record) in the stock number and
 *             order; the stock frame kept as one array; two calls through the WHAL table that receive the
 *             registers the call before left.
 */
#include "fw.h"


typedef unsigned long long u64;

#define RD32 LASTB_RD32
#define RD16 LASTB_RD16
#define RD8  LASTB_RD8

/* the stock frame's words (fr[k] is sp + FR0 + 4k; gcc puts the array at sp+16, after its 16 bytes for
   outgoing arguments, so the C frame's words lie where the stock frame's do) */
#define FR0      16
#define FW_(o)   fr[((o) - FR0) / 4]
#define F_BTS    (&FW_(16))     /* sp+16: the beacon's timestamp, two words */
#define F_ZERO   FW_(24)        /* sp+24: dc_set_param's value */
#define F_RXBUF  FW_(28)        /* sp+28 */
#define F_TSFHI  FW_(32)        /* sp+32: the local TSF, high word */
#define F_TSFLO  FW_(36)        /* sp+36 */
#define F_SNR8   FW_(40)        /* sp+40: the signal's low byte */
#define F_F52    FW_(44)        /* sp+44: dc_ctx word +52 as read at entry */
#define F_CREATE FW_(48)        /* sp+48: make a record */
#define F_BSS    FW_(52)        /* sp+52: the record given to dc_report_bssinfo */
#define F_CHG    FW_(56)        /* sp+56: the record's channel differs from the current one */
#define F_PMATCH FW_(60)        /* sp+60: the match given to dc_report_bssinfo */
#define F_MATCH  FW_(64)        /* sp+64 */
#define F_NB     FW_(68)        /* sp+68: the new record */
#define F_SNR    FW_(72)        /* sp+72 */
#define F_PROBED FW_(76)        /* sp+76 */
#define F_ISPR   FW_(80)        /* sp+80 */
#define F_FOUND  FW_(84)        /* sp+84: the record found */
#define F_BSSID  FW_(88)        /* sp+88: address 3 of the frame */

int dc_beacon_rx(u8 *rxbuf, u32 is_probe_resp, u32 snr, u32 unused, u8 *info)
{
    /* fr: an image of the stock frame sp+16..sp+91, the only stack object. Two of its parts are passed to
       callees (the timestamp copy at sp+16, dc_set_param's word at sp+24) and the checker compares what lies
       written behind such a pointer; a routine drawn for a WHAL slot may read stack arguments. So every word
       the stock code keeps in its frame is kept at the same offset and written at the same point. */
    u32 fr[(92 - FR0) / 4];
    u8 *desc, *dev, *wh, *chan, *ie, *e;
    u32 n, len, changed, i, x, y;
    u32 miss, cut;              /* F-222 */
    int fl;

    (void)unused;
    F_RXBUF = (u32)rxbuf;
    F_SNR = snr;
    F_ISPR = is_probe_resp;
    F_PMATCH = 0;
    F_PROBED = 0;
    desc = (u8 *)RD32(rxbuf + 16);
    dev = *(u8 **)dc_ctx;
    F_F52 = *(u32 *)(dc_ctx + 52);
    wh = (u8 *)RD32(desc + 40);
    chan = (u8 *)co_get_cur_channel();
    F_CHG = 0;
    if (RD16(info) != 0) {
        u32 c = wlan_freq_to_chan(chan);

        if (RD16(info) != c)
            return -1;
    }
    F_BSS = 0;
    if (ccx_rm_beacon_meas_active(dev) == 1)
        ccx_rm_record_beacon(dev, (u8 *)F_RXBUF, info, F_SNR);
    {
        u32 b0 = RD8(wh + 18);
        u32 b3 = RD8(wh + 21);
        u32 b2 = RD8(wh + 20);
        u32 b1 = RD8(wh + 19);

        dbglog1(0x640f0000, b0 | b1 << 8 | b2 << 16 | b3 << 24);
    }
    {
        u8 *ts = (u8 *)RD32(info + 4);
        u32 t7 = RD8(ts + 7);
        u32 t6 = RD8(ts + 6);
        u32 t5 = RD8(ts + 5);
        u32 t4 = RD8(ts + 4);
        u32 t3 = RD8(ts + 3);
        u32 t2 = RD8(ts + 2);
        u32 t1 = RD8(ts + 1);
        u32 t0 = RD8(ts + 0);

        dbglog2(0xa40f0000, t4 | t5 << 8 | t6 << 16 | t7 << 24, t0 | t1 << 8 | t2 << 16 | t3 << 24);
    }
    if (RD16(info) == 0) {
        *(u16 *)info = (u16)wlan_freq_to_chan(chan);
        FW_ORDER();
    }
    F_SNR8 = F_SNR & 0xff;
    dc_country_ie_note((const u8 *)RD32(info + 20), F_SNR8);
    n = RD8(dev + 0x1f0);
    if (n == 0)
        goto L525e5a;
    ie = (u8 *)RD32(info + 8);
    if (ie == 0)
        goto L525e5a;
    len = RD8(ie + 1);
    if (n == len && CMNOS_CALL(200)(dev + 0x1f1, ie + 2, len) == 0) {
        F_BSSID = (u32)(wh + 16);
        goto L525ffc;
    }
    F_BSSID = (u32)(wh + 16);
    if (RD32(dev + 0x230) != 0 && CMNOS_CALL(200)(wh + 16, dev + 0x234, 6) == 0)
        goto L525ffc;
    x = (u32)ro_find_bss((const u8 *)F_BSSID);
    F_BSS = x;
    if (x == 0)
        goto L525e5a;
L525ffc:
    if (RD32(dev + 0x230) != 0 && CMNOS_CALL(200)(F_BSSID, dev + 0x234, 6) != 0)
        goto L525e5a;
    x = dc_bss_match_profile(wh, info, F_ISPR);
    miss = x == 0;              /* F-222: the profile test itself said no (not the excluded list) */
    if (x != 0 && ro_is_bss_excluded((const u8 *)F_BSSID) == 0)
        F_MATCH = 1;
    else
        F_MATCH = 0;
    F_PMATCH = F_MATCH;
    x = (u32)ro_find_bss((const u8 *)F_BSSID);
    F_FOUND = x;
    F_BSS = x;
    changed = 0;
    cut = 0;
    if (x != 0) {
        ie = (u8 *)RD32(info + 8);
        n = RD8(dev + 0x1f0);
        len = RD8(ie + 1);
        if (n != len || CMNOS_CALL(200)(dev + 0x1f1, ie + 2, len) != 0)
            changed = 1;
        /* F-222: the frame was cut to its first buffer (800 bytes): read only here, for a record that
           exists, so that a frame of a BSS without a record takes the stock path untouched */
        if (RD16(RD32(F_RXBUF + 16) + 44) == 0x320)
            cut = 2;
    }
    /* F-222: a cut frame that fails the profile test does not un-match its record: it refreshes it below,
       as a frame whose SSID changed does, with match 0 */
    if (F_MATCH != 1 && changed == 0 && !(cut != 0 && miss != 0))
        goto L52629c;
    if (F_FOUND != 0) {
        ro_update_rssi((u8 *)F_FOUND, F_SNR, 2);
        ro_update_connection_state_metric((u8 *)F_FOUND, 6, 1);
        ro_update_probe_count((u8 *)F_FOUND, 5, 0);
        e = (u8 *)RD32(F_FOUND + 8);
        y = RD16(chan);
        x = RD16(e);
        F_CHG = x != y;
        dc_bss_record_update((u8 *)F_FOUND, info, wh, F_MATCH | cut);  /* F-222: bit 1 = a cut frame */
        goto L526115;
    }
    n = RD8(dev + 0x1f0);
    F_CREATE = 0;
    if (n != 0 && (RD32(dev + 0x214) & 1)) {
        F_CREATE = 1;
    } else {
        fl = cm_get_state_flags();
        n = RD8(dev + 0x1f0);
        if (!(fl & 1))
            F_CREATE = 1;
    }
    if (n != 0 && (RD32(dev + 0x214) & 2) && ((fl = cm_get_state_flags()) & 1)) {
        u64 tsf;
        u8 *ts;

        {
            LASTB_STALE("a11", r11);
            LASTB_STALE("a12", r12);
            LASTB_STALE("a13", r13);
            LASTB_STALE("a14", r14);
            LASTB_STALE("a15", r15);

            tsf = ((u64 (*)())LASTB_HAL(44))(fl, r11, r12, r13, r14, r15);
        }
        {
            u64 t2 = ((u64 (*)())LASTB_HAL(44))();

            if ((u32)(t2 >> 32) != (u32)(tsf >> 32))
                tsf = t2;       /* F-038: a carry fell between the first reading's two register reads */
        }
        F_TSFLO = (u32)tsf;
        F_TSFHI = (u32)(tsf >> 32);
        ts = (u8 *)RD32(info + 4);
        cmnos_memcpy(F_BTS, ts, 8);
        if (!(F_BTS[1] < F_TSFHI) && (F_TSFHI != F_BTS[1] || !(F_BTS[0] < F_TSFLO))) {
            if (pm_adhoc_ps_enabled(dev) != 0) {
                if (RD32(info + 40) == 0)
                    goto L526221;
                if (RD16(info + 68) == 0)
                    goto L526221;
            }
            F_CREATE = 1;
            if (*(u32 *)(dc_ctx + 0x3ac) != 0)
                dc_set_beacon_update(0, 0, 0);
            ro_remove_bss(cm_get_cur_bss());
        }
    }
L526221:
    if (F_CREATE == 0)
        goto L526115;
    x = (u32)ro_alloc_bss((const u8 *)F_BSSID);
    F_NB = x;
    F_BSS = x;
    if (x == 0)
        FW_ASSERT_TRAP(0x004e587d + 68);
    i = dc_freq_to_chan_index(RD16(chan));
    dc_ctx[i + 60] |= 8;
    FW_ORDER();
    ro_update_rssi((u8 *)F_NB, F_SNR, 2);
    ro_update_connection_state_metric((u8 *)F_NB, 10, 0);
    ro_update_probe_count((u8 *)F_NB, 5, 0);
    dc_bss_record_init((u8 *)F_NB, info, wh);
    dc_bss_record_update((u8 *)F_NB, info, wh, F_MATCH);
    ro_add_bss_to_roam_table((u8 *)F_NB);
L526115:
    if (RD8(dev + 0x1f0) != 0 && (RD32(dev + 0x214) & 1) && (u32)cm_get_cur_bss() == F_BSS) {
        if (*(u32 *)(dc_ctx + 0x3ac) != 0) {
            cmnos_printf(str_hash_mark);
            x = *(u32 *)(dc_ctx + 0x3ac) - 1;
            *(u32 *)(dc_ctx + 0x3ac) = x;
            FW_ORDER();
            if (x == 0) {
                u32 r;

                dc_beacon_update_complete(0);
                r = cmnos_printf(str_newline);
                {
                    LASTB_STALE("a11", r11);
                    LASTB_STALE("a12", r12);
                    LASTB_STALE("a13", r13);
                    LASTB_STALE("a14", r14);
                    LASTB_STALE("a15", r15);

                    r = LASTB_HAL(36)(r, r11, r12, r13, r14, r15);
                }
                ro_sq_check(r);
            }
        }
        ro_sq_beacon_tick();
        ro_bmiss_clear();
        F_ZERO = 0;
        dc_set_param(5, &F_ZERO);
        pm_my_beacon_notify(F_ISPR);
        dbglog0(0x24100000);
        if (F_CHG != 0)
            wlan_disconnect(dev, 4, 1);
    }
    if (F_F52 & 0x400) {
        *(u32 *)(dc_ctx + 216) |= 4;
        FW_ORDER();
    }
    goto L525e5a;
L52629c:
    if (F_FOUND == 0)
        goto L525e5a;
    n = RD8(dev + 0x1f0);
    if (n == 0)
        goto L525e5a;
    if (RD32(dev + 0x214) & 2) {
        if (pm_adhoc_ps_enabled(dev) == 0)
            goto L5262c4;
        n = RD8(dev + 0x1f0);
    }
    if (n == 0)
        goto L525e5a;
    if (!(RD32(dev + 0x214) & 1))
        goto L525e5a;
L5262c4:
    fl = cm_get_state_flags();
    if ((fl & 9) != 0 && RD32(dev + 0x1004) == F_FOUND)
        wlan_disconnect(dev, 12, 1);
    else
        ro_remove_bss((u8 *)F_FOUND);
L525e5a:
    if (*(u32 *)(dc_ctx + 216) & 2)
        CMNOS_CALL(0x138)(dc_min_dwell_timer);
    if (RD32(info + 52) == 0) {
        if (*(u32 *)(dc_ctx + 216) & 1) {
            x = RD16(chan + 4);
            y = x;
            if ((x & 0x110) != 0x110 || (x & 0x800)) {
                y = x | 16;
                *(u16 *)(chan + 4) = (u16)y;
                FW_ORDER();
            }
            if ((y & 3) == 0 && (y & 0x40)) {
                *(u16 *)(chan + 4) = (u16)(y | 0x1000);
                FW_ORDER();
            }
        }
    } else {
        x = RD16(chan + 4);
        if ((x & 3) == 0 && (x & 0x40)) {
            *(u16 *)(chan + 4) = (u16)(x & 0xefef);
            FW_ORDER();
        }
    }
    e = dc_ctx;
    i = 0;
    do {
        len = e[220];
        if (len != 0) {
            ie = (u8 *)RD32(info + 8);
            if (ie != 0 && RD8(ie + 1) == len && CMNOS_CALL(200)(e + 221, ie + 2, len) == 0) {
                F_PROBED = 1;
                if (F_ISPR != 0) {
                    *(u32 *)(dc_ctx + 0x324) |= 1u << i;
                    FW_ORDER();
                }
                break;
            }
        }
        i++;
        e += 33;
    } while (e != dc_ctx + 561);
    rxbuf = (u8 *)F_RXBUF;
    if (F_PROBED != 0) {
        i = dc_freq_to_chan_index(RD16(chan));
        dc_ctx[i + 60] |= 4;
        FW_ORDER();
    }
    if (dc_report_bssinfo(rxbuf, info, F_ISPR != 0 ? 2 : 1, F_SNR8, (u8 *)F_BSS, F_PROBED, F_PMATCH) == 28)
        return 10;
    return -1;
}
