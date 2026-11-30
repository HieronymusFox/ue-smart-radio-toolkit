/* dc_bss_record_update.c - FIXED C for the stock function dc_bss_record_update: refreshes a BSS record from a received beacon or probe response (fixes F-161, F-222) */
/*
 * @replaces dc_bss_record_update 0x526668
 * @fix F-161 an RSN or WPA element longer than the 32-byte field bss+98 (length byte + 2 > 32) is not copied and
 *            takes the function's own no-element path (bss[97] = 0, stock 0x9267d9..0x92677c), with no
 *            assertion; stock asserted (0x92675e RSN, 0x926738 WPA: a chip stop on this radio, hold word
 *            0x501094 = 1) and then copied length + 2 bytes (up to 257) over bss+98.., past the field into
 *            wmm_present +0x84 .. and the next record of ro_bss_records. An element that fits is stored as before.
 * @trigger 0x92675e 0x926738
 * @fix F-222 the caller marks a frame that was cut to its first receive buffer with bit 1 of profile_match
 *            (fixes\dc_beacon_rx.c; stock passes only 0 or 1, and tests the argument against 0). A cut frame may
 *            lack the elements behind the cut, so it refreshes only what it carries: the WMM words bss+132 and
 *            bss+136 are stored only when the frame has the WMM element (stock: cleared by every frame without
 *            it, so the next association request went out without WMM); the no-ERP flag (bss[24] bit 4, read by
 *            wlan_build_own_rateset) is recomputed only when the frame has the ERP element; with match, the
 *            pre-authentication word bss+144 is stored only when the frame has the RSN element, and the stored
 *            RSN/WPA element (bss[97], bss+98) is replaced by one the frame carries but not cleared when the
 *            frame has none. Tick, interval, capability, channel, timestamp, ERP byte, WMM parameters and
 *            country are stored as before. Bit 1 clear: the stock function with F-161. The trigger (bit 1 set)
 *            is in fixes\hints\dc_bss_record_update.py.
 *
 * Stock:      0x526668 (code view 0x926668), 374 bytes, text/unassigned_524000.S
 * What:       bss+28 = the tick (cmnos 0x58); halfwords bss+32 = the beacon interval (info+46), bss+26 = the
 *             capability (info+44); bss+8 = co_get_cur_channel(); bss+132 = (info+32 set: WMM parameter IE),
 *             bss+136 = (info+36 set); memcpy(bss+88, the timestamp *(info+4), 8); bss[24] bit 4 cleared, then
 *             bss[36] = the DS channel byte (*(info+64)) or, without it, bit 4 set when the channel's band
 *             (flags +4 & 3 of bss+8) is not 0; WMM IE: memcpy(bss+56, info+80, 26). With profile_match:
 *             bss+144 = ieee80211_rsn_ie_preauth(dev, wh, info); RSN IE (info+28) with auth mode dev+0x21c 4, 7
 *             or 5, else WPA IE (info+24) with mode 2, 6 or 3: copied whole (length + 2, above 32 asserts
 *             0x4e78b1 / 0x4e7931 and copies anyway: FLAW) to bss+98 and its length to bss[97]; neither: bss[97]
 *             = 0. A Country IE (info+20) of length 7 or more: cmnos 0x214 (country string -> code, into
 *             bss+140). For the current BSS (cm_get_cur_bss), when bit 8 of the capability differs from the
 *             halfword bss+26 and the current channel's band is 0: asserts (0x4e7ae1) if dc_ctx+0x3cc is set,
 *             sets it and pm_set_my_beacon_policy(2, 1). bss+26 was just set from the same capability, so that
 *             test is never true unless the stores in between overwrite one of the two (FLAW, conv_conv19.md).
 * Parameters: bss - the record; info - the parsed beacon (bcn_info); wh - the 802.11 header; profile_match -
 *             the result of dc_bss_match_profile.
 * Returns:    nothing.
 * Kind:       stores and copies through the cmnos table; the assertion idiom. (The checker's draws reach the
 *             protection-change branch only where a later copy overwrites info+44 or bss+26.)
 */
#include "fw.h"


void dc_bss_record_update(u8 *bss, const u8 *info, const u8 *wh, u32 profile_match)
{
    u8 *dev = *(u8 **)dc_ctx;
    u32 t, cap, b;
    const u8 *p;
    u32 cut = profile_match & 2;        /* F-222: the frame was cut to its first buffer */

    profile_match &= ~2u;
    t = CMNOS_CALL(0x58)();
    *(u16 *)(bss + 32) = *(u16 *)(info + 46);
    FW_ORDER();
    cap = *(u16 *)(info + 44);
    *(u32 *)(bss + 28) = t;
    FW_ORDER();
    *(u16 *)(bss + 26) = cap;
    *(u32 *)(bss + 8) = (u32)co_get_cur_channel();
    FW_ORDER();
    {
        u32 w32 = *(u32 *)(info + 32);
        u32 w36;

        FW_ORDER();
        w36 = *(u32 *)(info + 36);
        if (!(cut != 0 && w32 == 0)) {  /* F-222: a cut frame without the WMM element keeps both words */
            *(u32 *)(bss + 132) = w32 != 0;
            FW_ORDER();
            *(u32 *)(bss + 136) = w36 != 0;
            FW_ORDER();
        }
    }
    cmnos_memcpy(bss + 88, *(u8 **)(info + 4), 8);
    if (cut != 0 && *(const u8 **)(info + 64) == 0)
        goto erp_kept;                  /* F-222: a cut frame without the ERP element keeps the no-ERP flag */
    b = bss[24] & 0xef;
    bss[24] = b;
    FW_ORDER();
    p = *(const u8 **)(info + 64);
    if (p != 0) {
        bss[36] = p[0];
    } else if (*(u16 *)(*(u8 **)(bss + 8) + 4) & 3) {
        bss[24] = b | 16;
    }
erp_kept:
    FW_ORDER();
    if (*(u32 *)(info + 32) != 0)
        cmnos_memcpy(bss + 56, info + 80, 26);
    if (profile_match != 0) {
        u32 pre = ieee80211_rsn_ie_preauth(dev, (void *)wh, info);
        const u8 *ie = *(const u8 **)(info + 28);
        u32 am, len;

        FW_ORDER();
        if (!(cut != 0 && ie == 0))     /* F-222: a cut frame without the RSN element keeps the word */
            *(u32 *)(bss + 144) = pre;
        FW_ORDER();
        am = *(u32 *)(dev + 0x21c);
        if (ie != 0 && (am == 4 || am == 7 || am == 5)) {
            len = ie[1] + 2;
            if (len > 32)
                goto no_ie;     /* F-161 */
            cmnos_memcpy(bss + 98, ie, len);
            bss[97] = (*(const u8 **)(info + 28))[1] + 2;
        } else {
            ie = *(const u8 **)(info + 24);
            if (ie != 0 && (am == 2 || am == 6 || am == 3)) {
                len = ie[1] + 2;
                if (len > 32)
                    goto no_ie; /* F-161 */
                cmnos_memcpy(bss + 98, ie, len);
                bss[97] = (*(const u8 **)(info + 24))[1] + 2;
            } else {
no_ie:
                if (cut == 0)           /* F-222: a cut frame without the element keeps the stored one */
                    bss[97] = 0;
            }
        }
        FW_ORDER();
    }
    p = *(const u8 **)(info + 20);
    if (p != 0 && p[1] >= 7)
        CMNOS_CALL(0x214)(p + 2, bss + 140);
    if ((u8 *)cm_get_cur_bss() == bss) {
        u32 x = *(u16 *)(info + 44);
        u32 y;

        FW_ORDER();
        y = *(u16 *)(bss + 26);
        if ((x ^ y) & 0x100) {
            u8 *ch = (u8 *)co_get_cur_channel();

            if ((*(u16 *)(ch + 4) & 3) == 0) {
                if (*(u32 *)(dc_ctx + 0x3cc) != 0)
                    FW_ASSERT_TRAP(0x4e7ae1);
                *(u32 *)(dc_ctx + 0x3cc) = 1;
                pm_set_my_beacon_policy(2, 1);
            }
        }
    }
}
