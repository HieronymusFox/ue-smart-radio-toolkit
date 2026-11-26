/* ro_alloc_bss.c - FIXED C for the stock function ro_alloc_bss: takes a free BSS record or evicts the lowest-scored one that is not the current BSS (fix F-169) */
/*
 * @replaces ro_alloc_bss 0x527e80
 * @fix F-169 the first record that is not the current BSS is taken even when its score is 0xffffffff, so a
 *      record is always found (8 records, at most one current); stock started from min = 0xffffffff with an
 *      unsigned "below" test (bgeu 0x927f05), so when every other record scored 0xffffffff (a signed score of
 *      -1: RSSI byte -1 under the default scoring, or a negative bias) the record stayed NULL and
 *      ro_remove_bss(NULL), the byte store at address 24 and NULL to every caller followed (dc_beacon_rx and
 *      cm_start_ibss_cb assert on it, dc_goto_ibss_channel stores it, F-168). Whenever stock found a record the
 *      choice is the same (the first record scoring below 0xffffffff is taken by both, later ones only when
 *      strictly lower). Trigger: fixes\hints\ro_alloc_bss.py (the stock call ro_remove_bss(0)).
 *
 * Stock:      0x527e80 (code view 0x927e80), 156 bytes, text/ro.S
 * What:       The 8 records of 160 bytes at ro_bss_records: the first whose BSSID (record+148, 6 bytes) is all zero
 *             is taken; failing that, the record with the lowest ro_bss_score (unsigned compare, starting
 *             from 0xffffffff) among those that are not cm_get_cur_bss(). ro_remove_bss(record) (takes it out
 *             of the roam table and clears it). When addr is non-NULL and not all zero and
 *             wlan_pmkid_lookup(dev, addr) is non-zero (dev = word ro_ctx), word record+20 = 1. Byte
 *             record+24 = 1 (in use).
 *             FLAW: when no record qualifies (every score 0xffffffff, or the only candidates are current),
 *             the record stays NULL: ro_remove_bss(NULL) and the byte store at address 24 follow.
 * Parameters: addr - a BSSID or NULL.
 * Returns:    the record (NULL in the flaw's case).
 * Kind:       a loop with calls. The six bytes of addr are loaded in the stock order (two, test, two, test,
 *             one, one): with a drawn pointer below 0x40000 each load is an MMIO event.
 */
#include "fw.h"

u8 *ro_alloc_bss(const u8 *addr)
{
    u8 *dev = *(u8 **)ro_ctx;
    u32 min = 0xffffffff;
    u8 *rec = 0;
    u8 *r;

    for (r = ro_bss_records; ; ) {
        u8 *b = r + 148;

        if (b[0] == 0 && b[1] == 0 && b[2] == 0 && b[3] == 0 && b[4] == 0 && b[5] == 0) {
            rec = r;
            break;
        }
        if ((u8 *)cm_get_cur_bss() != r) {
            u32 sc = ro_bss_score(r);

            if (sc < min || rec == 0) {
                rec = r;
                min = sc;
            }
        }
        r += 160;
        if (r == ro_bss_records + 0x500)
            break;
    }
    ro_remove_bss(rec);
    if (addr != 0) {
        u32 x0, x1, x2, x3, x4, x5;
        int any;

        x0 = addr[0];
        x1 = addr[1];
        FW_OPAQUE(x0);
        FW_OPAQUE(x1);
        any = x0 != 0 || x1 != 0;
        if (!any) {
            FW_ORDER();
            x2 = addr[2];
            x3 = addr[3];
            FW_OPAQUE(x2);
            FW_OPAQUE(x3);
            any = x2 != 0 || x3 != 0;
            if (!any) {
                FW_ORDER();
                x4 = addr[4];
                FW_OPAQUE(x4);
                any = x4 != 0;
                if (!any) {
                    FW_ORDER();
                    x5 = addr[5];
                    FW_OPAQUE(x5);
                    any = x5 != 0;
                }
            }
        }
        if (any && wlan_pmkid_lookup(dev, addr) != 0)
            *(u32 *)(rec + 20) = 1;
    }
    rec[24] = 1;
    return rec;
}
