/* wlan_rates_cck_protection.c - FIXED C for the stock function wlan_rates_cck_protection (fix F-200): finds the highest basic rate of the current BSS that is one of the default basic rates and returns its index in the rate table */
/*
 * @replaces wlan_rates_cck_protection 0x5171a8
 * @fix F-200 the walk starts at the last rate, k = count - 1 (stock k = count read rs[1 + count], one byte past
 *            the set); an empty set (count 0) gives 0 without reading rs[1]
 * @trigger 0x5171d0 0x5171df
 *            (the first walk step and the look-up read: stock reaches either only with count > 0, whose first
 *            step reads rs[1 + count], or with count 0 and n > 0, which reads rs[1] of an empty set)
 *
 * Stock:      0x5171a8 (code view 0x9171a8), 149 bytes, text/unassigned_514000.S
 * What:       rs = the current BSS's rate set (dev+0x1004 -> +40: count byte, then the rates). Starting at
 *             index k = count (one past the last rate, see FLAW in the notes) it walks down to the first entry
 *             rs[1 + k] with the basic bit 0x80 (at most k steps), then looks that rate (bit 7 cleared) up among
 *             the n = wlan_bcast_mac[32] default basic rates at wlan_bcast_mac + 33; found: stop; not found:
 *             go on from k - 1, until k is 0. Not found at all: 0. Found: the index of the first entry of the
 *             rate table (entries of 56 bytes, the rate code at +64, bit 7 cleared, entries 0 .. *(s32 *)table)
 *             whose rate is that rate; when no entry matches, the entry count as a byte; a negative count gives 0.
 * Parameters: dev - the wlan context; rate_table - the rate table of the phy mode (word 0 = last index).
 * Returns:    a rate-table index (0..255), not a flag.
 * Kind:       three counted loops (LOOPNEZ, LOOPNEZ, LOOPGTZ); loads only, no call, no store.
 */
#include "fw.h"

int wlan_rates_cck_protection(u8 *dev, u8 *rate_table)
{
    u32 n = wlan_bcast_mac[32];
    u8 *bss = (u8 *)FIXB_RD32(dev + 0x1004);
    u8 *rs = bss + 40;
    u32 k = FIXB_RD8(rs);
    u32 r, j, c;
    s32 last;

    if (k == 0)
        return 0;               /* F-200: no rate in the set */
    k--;                        /* F-200: the last rate is rs[1 + count - 1] */
    for (;;) {
        while (k != 0 && !(FIXB_RD8(rs + 1 + k) & 0x80))
            k--;
        if (n != 0) {
            r = FIXB_RD8(rs + 1 + k) & ~0x80u;
            for (j = 0; j < n; j++)
                if (r == wlan_bcast_mac[33 + j])
                    goto found;
        }
        if (k == 0)
            return 0;
        k--;
    }
found:
    last = (s32)FIXB_RD32(rate_table);
    if (last < 0)
        return 0;
    r = FIXB_RD8(rs + 1 + k) & ~0x80u;
    j = 0;
    for (c = (u32)last + 1; (s32)c > 0; c--) {
        if (r == (FIXB_RD8(rate_table + j * 56 + 64) & ~0x80u))
            return (int)j;
        j = (j + 1) & 0xff;
    }
    return (int)j;
}
