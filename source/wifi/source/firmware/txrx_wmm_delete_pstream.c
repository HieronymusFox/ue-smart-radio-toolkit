/* txrx_wmm_delete_pstream.c - FIXED C for the stock function txrx_wmm_delete_pstream: removes a traffic stream: undoes its U-APSD counts, sends DELTS when it was admitted, clears its TSPEC and its bit in the stream mask (fix F-028, F-149, F-208) */
/*
 * @replaces txrx_wmm_delete_pstream 0x522e60
 * @fix F-028 the all-categories restore loop (E+41 == 2) calls txrx_tspec_get, pm_apsd_enable and btcoex_wmm_ts_change for category 3-i, the category whose QoS-info flag bit i (U+16) it tested and whose 2-bit fields at shift 2*(3-i) it raised (stock called them for category i)
 * @fix F-149 a category that another open stream still holds (one with voice-PS 2, or one with voice-PS 1 in that category; read from the stream masks R+32 and bytes E+41 of the four categories) is neither counted down nor disabled (pm_apsd_enable(0, ..), btcoex_wmm_ts_change(.., 0)) when this stream is deleted (stock: create raises a category only from 0 but delete always lowers it, so deleting one stream turned off U-APSD another stream had set)
 * @trigger 0x9230ef..0x92315b
 * @fix F-208 a traffic class of 4 or more or a tsid of 16 or more (the host's WMI_DELETE_PSTREAM bytes 3 and 4,
 *      passed unbounded by txrx_wmm_delete_pstream_cmd, the only caller) returns at once: there is no such stream;
 *      stock indexed R = txrx+0x3ac+172*ac past the four category records and E = R+8*tsid past the 16 streams
 *      (a tsid of 32..47 passes the mask test, the shift taken mod 32), read the mask there, asserted or went on,
 *      and cleared a bit at R+32 out of range
 *
 * (F-208's trigger: trigger(run) in fixes\hints\txrx_wmm_delete_pstream.py, the class or tsid out of range.)
 * The byte E+41 called "direction" below is the command's voicePSCapability (WMI_CREATE_PSTREAM_CMD byte 60:
 * 0 DISABLE_FOR_THIS_AC, 1 ENABLE_FOR_THIS_AC, 2 ENABLE_FOR_ALL_AC); U+16 is the QoS info byte of the
 * association request (ieee80211_add_wmm_info_ie: bit k = AC 3-k, from the field at shift 2*(3-k)).
 * Trigger:    the stock run raises a category's counts in the all-categories restore loop (0x9230ef..0x92315b).
 *
 * Stock:      0x522e60 (code view 0x922e60), 1004 bytes, text/unassigned_520000.S
 * What:       ac = traffic_class & 0xff, tsid = tsid & 0xff; R = txrx+0x3ac+172*ac; an 8-byte action header on
 *             the stack is zeroed; the stream's bit (1 << tsid) must be set in the u16 R+32 (else asserts
 *             0x4e2c7d + 84); E = R+8*tsid, its direction byte E+41. The U-APSD block U = txrx+0x70c holds
 *             two 2-bit counts per category (U+5 trigger, U+4 delivery, field 2*ac) and a count byte U+12.
 *             Direction 2 (both): for each category i 0..3 whose U+5 field is nonzero: U+12 - 1 (0 asserts
 *             0x4e2d21), U+5 field - 1, U+4 field - 1; then pm_apsd_enable(0, i, 0) and
 *             btcoex_wmm_ts_change(i, 0) for every i; reconnect = U-APSD on (word U+0) and some U+5 field 0.
 *             Direction 1: the same for ac alone (0 asserts 0x4e2e11), reconnect = U-APSD on and the field
 *             now 0, then the two calls for ac. Direction 0: none of this. With WMM on (byte wlan+0x1341):
 *             S = txrx_tspec_get(wlan, ac). A category without admission (txrx_wmm_ac_acm == 0): S zeroed
 *             (cmnos memset, 64) and S+0 = 0, and cm_reconnect() when connected (word wlan+0x11c0) and
 *             reconnect. Otherwise, when S is in use (word S+0): with status byte S+4 0 or 153 the DELTS goes
 *             out (header word 0x211 | ac << 24: category 17, action 2; ieee80211_send_mgmt(wlan, wlan+0x244,
 *             0xd0, header)) and cmnos slot 0x270(ac, 2, 48, 0) (the CAC indication "deleted");
 *             txrx_tspec_medium_time_update(wlan); S zeroed and S+0 = 0; then, for direction 2, each category
 *             i whose flag bit i (byte U+16) is set and whose field at shift 2*(3-i) in U+5 is 0 gets
 *             U+12 + 1 and both fields + 1 at that shift, and pm_apsd_enable(1, i, S_i+0 ? S_i+12 : -1)
 *             (S_i = txrx_tspec_get(wlan, i)), btcoex_wmm_ts_change(i, 1); for direction 1, when flag bit
 *             3-ac is set and the field at 2*ac is 0, the same with pm_apsd_enable(1, ac, -1) (FLAW: the
 *             two restore paths use different field positions, see the notes). Finally the stream's bit is
 *             cleared in R+32.
 * Parameters: wlan - the wlan context; tx_queue, rx_queue, direction - not read (the stock reads the
 *             direction recorded in E+41); traffic_class, tsid - the low 8 bits.
 * Returns:    nothing.
 * Kind:       shift-and-mask updates of 2-bit fields (shift counts mod 32 as the hardware takes them); a stack
 *             header passed to a call; the assertion idiom.
 * Unreached:  0x922f08..0x922f18 0x922fc1..0x922fcb the assertions that the field just found nonzero is nonzero (a field of two bits read as nonzero is 1 to 3; the C leaves these two dead tests out).
 */
#include "fw.h"


/* the cmnos table's base loaded anew at each call, as the stock code does (its own L32R of the table's
   address; the assembler makes the literal): given the address as a C constant, gcc keeps it in one of the six
   registers that outlive a call and spills R above the frame array, where the stock frame has no such word */
#define PS_SLOT(off)    ({ u8 *ps_t_; __asm__ volatile("movi\t%0, cmnos_api_table" : "=r"(ps_t_)); \
                           *(int (**)())(ps_t_ + (off)); })

#define FIELD(v, m, sh)  (((v) & (m)) >> (sh))
#define PUT(c, v, m, sh) ((((c) & 0xff) << (sh)) | ((v) & ~(m)))

void txrx_wmm_delete_pstream(u8 *wlan, u32 tx_queue, u32 rx_queue, u32 direction, u32 traffic_class,
                             u32 tsid_in)
{
    u32 tsid = (u8)tsid_in;
    u32 ac = (u8)traffic_class;
    /* fr: the stock frame sp+0..sp+23 at the same offsets (a frame of 64 bytes as the stock's): +0 the 8-byte
       action header, +8 e, +12 the reconnect flag, +16 the stream's bit, +20 R, each stored and read back where
       the stock code does: R, e and the context are drawn pointers that can lie in or just below this frame
       (trial 2511 of the check had R+32 on the frame word that holds R), and then the function reads its own
       saved words through them */
    u32 fr[6];
    u32 bit, dir, keep;
    u8 *r, *e, *s, *t;

    (void)tx_queue;
    (void)rx_queue;
    (void)direction;
    if (ac >= 4 || tsid >= 16)
        return;         /* F-208: no such stream: the host's class or tsid is outside the 4 x 16 streams */
    fr[3] = 0;
    r = CONV15_TXRX() + ac * 172 + 0x3ac;
    fr[5] = (u32)r;
    FW_ORDER();
    PS_SLOT(0xbc)(fr, 0, 8);
    r = (u8 *)fr[5];
    e = r + tsid * 8;
    bit = 1u << (tsid & 31);
    FW_ORDER();
    if ((bit & *(u16 *)(r + 32)) == 0)
        FW_ASSERT_TRAP(0x4e2c7d + 84);
    fr[2] = (u32)e;
    FW_ORDER();
    dir = e[41];
    FW_ORDER();
    fr[4] = bit;
    FW_ORDER();
    /* F-149: keep bit j = another open stream (any but this one) holds U-APSD on category j: one with
       voice-PS 2 (all categories) in any category, or one with voice-PS 1 in category j itself */
    keep = 0;
    if (dir != 0) {
        u8 *rc = CONV15_TXRX() + 0x3ac;
        u32 c;

        for (c = 0; c < 4; c++, rc += 172) {
            u32 msk = *(u16 *)(rc + 32);
            u8 *p = rc + 41;

            if (c == ac)
                msk &= ~bit;            /* not the stream being deleted */
            for (; msk != 0; msk >>= 1, p += 8) {
                if (msk & 1) {
                    if (*p == 2)
                        keep = 15;
                    else if (*p == 1)
                        keep |= 1u << c;
                }
            }
        }
    }
    if (dir == 2) {
        u32 i, n;

        for (i = 0, n = 4; n != 0; n--, i = (i + 1) & 0xff) {
            u32 sh = (i * 2) & 31;
            u32 m = 3u << sh;
            u32 c, cnt, v;

            if ((keep >> i) & 1)
                continue;               /* F-149: another stream still holds it: no count down, no disable */
            t = CONV15_TXRX();
            c = FIELD(t[0x711], m, sh);
            if (c != 0) {
                FW_ORDER();
                cnt = t[0x718];
                if (cnt == 0)
                    FW_ASSERT_TRAP(0x4e2d21);
                t[0x718] = (u8)(cnt - 1);
                FW_ORDER();
                t = CONV15_TXRX();
                FW_ORDER();
                t[0x711] = (u8)PUT(c - 1, t[0x711], m, sh);
                FW_ORDER();
                t = CONV15_TXRX();
                FW_ORDER();
                v = t[0x710];
                t[0x710] = (u8)PUT(FIELD(v, m, sh) - 1, v, m, sh);
                FW_ORDER();
            }
            pm_apsd_enable(0, i, 0);
            btcoex_wmm_ts_change(i, 0);
        }
        t = CONV15_TXRX();
        {
            u32 on = *(u32 *)(t + 0x70c);

            FW_ORDER();
            bit = fr[4];
            if (on != 0) {
                u32 u5;

                FW_ORDER();
                u5 = t[0x711];
                if (((u5 >> 2) & 3) == 0 || (u5 & 3) == 0 || ((u5 >> 4) & 3) == 0 || ((u5 >> 6) & 3) == 0) {
                    fr[3] = 1;
                    FW_ORDER();
                }
            }
        }
    } else if (dir != 0 && !(ac < 4 && ((keep >> ac) & 1))) {     /* F-149: kept when another stream holds it */
        u32 sh = (ac * 2) & 31;
        u32 m = 3u << sh;
        u32 c, cnt, v;

        t = CONV15_TXRX();
        c = FIELD(t[0x711], m, sh);
        if (c != 0) {
            FW_ORDER();
            cnt = t[0x718];
            if (cnt == 0)
                FW_ASSERT_TRAP(0x4e2e11);
            t[0x718] = (u8)(cnt - 1);
            FW_ORDER();
            t = CONV15_TXRX();
            FW_ORDER();
            t[0x711] = (u8)PUT(c - 1, t[0x711], m, sh);
            FW_ORDER();
            t = CONV15_TXRX();
            FW_ORDER();
            v = t[0x710];
            t[0x710] = (u8)PUT(FIELD(v, m, sh) - 1, v, m, sh);
            FW_ORDER();
            t = CONV15_TXRX();
        }
        FW_ORDER();
        if (*(u32 *)(t + 0x70c) != 0) {
            FW_ORDER();
            if (FIELD(t[0x711], m, sh) == 0) {
                fr[3] = 1;
                FW_ORDER();
            }
        }
        pm_apsd_enable(0, ac, 0);
        btcoex_wmm_ts_change(ac, 0);
    }
    if (wlan[0x1341] != 0) {
        s = txrx_tspec_get(wlan, ac);
        if (txrx_wmm_ac_acm(wlan, ac) == 0) {
            u32 conn, zero;

            PS_SLOT(0xbc)(s, 0, 64);
            /* a new 0 as the stock code makes it: gcc would keep the call result (0 here) in the frame over
               the call, above the array */
            __asm__ volatile("movi\t%0, 0" : "=r"(zero));
            *(u32 *)s = zero;
            FW_ORDER();
            conn = *(u32 *)(wlan + 0x11c0);
            if (conn != 0 && fr[3] != 0)
                cm_reconnect();
        } else {
            u32 w0, st;

            w0 = *(u32 *)s;
            FW_ORDER();
            st = s[4];
            FW_OPAQUE(st);
            if (w0 != 0) {
                if (st == 0 || st == 153) {
                    fr[0] = (ac << 24) | 0x211;
                    ieee80211_send_mgmt(wlan, wlan + 0x244, 208, fr);
                    PS_SLOT(0x270)(ac, 2, 48, 0);
                }
                txrx_tspec_medium_time_update(wlan);
                PS_SLOT(0xbc)(s, 0, 64);
                e = (u8 *)fr[2];
                FW_ORDER();
                *(u32 *)s = 0;
                FW_ORDER();
                dir = e[41];
                if (dir == 2) {
                    u32 i, n;

                    for (i = 0, n = 4; n != 0; n--, i = (i + 1) & 0xff) {
                        u32 flags, u5, sh, m, c, cnt, v;
                        u8 *si;
                        s32 arg;

                        t = CONV15_TXRX();
                        flags = t[0x71c];
                        FW_ORDER();
                        u5 = t[0x711];
                        FW_OPAQUE(u5);  /* the stock reads it before the flag test */
                        if ((flags & (1u << (i & 31))) == 0)
                            continue;
                        sh = ((3 - i) * 2) & 31;
                        m = 3u << sh;
                        c = FIELD(u5, m, sh);
                        if (c != 0)
                            continue;
                        FW_ORDER();
                        cnt = t[0x718];
                        t[0x718] = (u8)(cnt + 1);
                        FW_ORDER();
                        t = CONV15_TXRX();
                        FW_ORDER();
                        t[0x711] = (u8)PUT(c + 1, t[0x711], m, sh);
                        FW_ORDER();
                        t = CONV15_TXRX();
                        FW_ORDER();
                        v = t[0x710];
                        t[0x710] = (u8)PUT(FIELD(v, m, sh) + 1, v, m, sh);
                        FW_ORDER();
                        si = txrx_tspec_get(wlan, 3 - i);                   /* F-028: category 3-i */
                        arg = *(u32 *)si == 0 ? -1 : *(s32 *)(si + 12);
                        pm_apsd_enable(1, 3 - i, arg);
                        btcoex_wmm_ts_change(3 - i, 1);
                    }
                } else if (dir != 0) {
                    t = CONV15_TXRX();
                    if (t[0x71c] & (1u << ((3 - ac) & 31))) {
                        u32 sh = (ac * 2) & 31;
                        u32 m = 3u << sh;
                        u32 c, cnt, v;

                        FW_ORDER();
                        c = FIELD(t[0x711], m, sh);
                        if (c == 0) {
                            FW_ORDER();
                            cnt = t[0x718];
                            t[0x718] = (u8)(cnt + 1);
                            FW_ORDER();
                            t = CONV15_TXRX();
                            FW_ORDER();
                            t[0x711] = (u8)PUT(c + 1, t[0x711], m, sh);
                            FW_ORDER();
                            t = CONV15_TXRX();
                            FW_ORDER();
                            v = t[0x710];
                            t[0x710] = (u8)PUT(FIELD(v, m, sh) + 1, v, m, sh);
                            FW_ORDER();
                            pm_apsd_enable(1, ac, -1);
                            btcoex_wmm_ts_change(ac, 1);
                        }
                    }
                }
            }
        }
    }
    *(u16 *)(r + 32) = *(u16 *)(r + 32) & ~bit;
}
