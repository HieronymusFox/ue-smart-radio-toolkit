/* dc_country_ie_max_power.c - FIXED C for the stock function dc_country_ie_max_power: the maximum transmit power a Country IE gives a channel (fix F-101) */
/*
 * @replaces dc_country_ie_max_power 0x526c2c
 * @fix F-101 each pass of the search tests the next triplet (ie+5, ie+8, ie+11, ...); stock read the first
 *            triplet on every pass (l8ui a7, a2, 5 / a4, a2, 6 / a2, a2, 7 at 0x926c40, 0x926c46, 0x926c4e with
 *            a2 never advanced), so a channel listed in a second or later triplet got 0 (no limit). The pass
 *            count (length - 3 per pass, stop below 3) is the stock's and equals the number of triplets.
 *            Trigger: fixes\hints\dc_country_ie_max_power.py (a second pass: length >= 9 and the channel not
 *            in the first triplet).
 *
 * Stock:      0x526c2c (code view 0x926c2c), 49 bytes, text/unassigned_524000.S
 * What:       ie = country_ie, or the stored IE dc_country_ie when NULL. n = the length byte ie[1]; below 6 ->
 *             0. Then, n -= 3 at each pass until n < 3 (-> 0): when first <= chan_num < first + count of the
 *             pass's triplet, returns its power as a signed byte.
 * Parameters: country_ie - a Country IE or NULL; chan_num - the channel number (the stock compares the whole
 *             register, not narrowed).
 * Returns:    the power in dBm (sign-extended byte), or 0.
 * Kind:       a search loop over the IE's length.
 */
#include "fw.h"

s32 dc_country_ie_max_power(const u8 *country_ie, u32 chan_num)
{
    const u8 *ie = country_ie;
    u32 n;

    if (ie == 0)
        ie = dc_country_ie;
    n = ie[1];
    if (n < 6)
        return 0;
    /* first <= chan_num < first + count, as one unsigned compare (first + count is at most 510: no wrap) */
    for (; (n -= 3) >= 3; ie += 3)
        if (chan_num - ie[5] < ie[6])
            return (s8)ie[7];
    return 0;
}
