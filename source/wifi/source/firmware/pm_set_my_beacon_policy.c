/* pm_set_my_beacon_policy.c - FIXED C for the stock function pm_set_my_beacon_policy (fix F-117): counts the requests to receive our AP's every beacon and sets or clears the receive filter's bit 0x200 */
/*
 * @replaces pm_set_my_beacon_policy 0x517ec8
 * @fix F-117 a release with the count at 0 (a release without its request) is dropped: the count stays 0,
 *            the filter is not touched, the debug log records it (count 0); stock ran the vendor assertion
 *            (0x917f24..0x917f2a: stops the chip on this radio, hold word 0x501094 = 1) and, with the word
 *            clear, stored -1, so the next request skipped setting filter bit 0x200. The unmatched release
 *            comes from dc_beacon_update_complete choosing the counter from the profile as it is at the
 *            release, not as it was at the request (results\w17.tsv F-117).
 * @trigger 0x917f27
 *
 * Stock:      0x517ec8 (code view 0x917ec8), 215 bytes, text/pm.S
 * What:       a reference count at pm[0x124] (s8, pm_ctx_my_beacon_policy_count_m241 + 241). policy 2: when power save is enabled
 *             (pm[0x4e]), the mode pm[0x10] is 1, the count is 0 and apply is set, sets bit 0x200 of the
 *             receive filter (hal table at whal_table_ptr: +240 reads it, +236 writes it); count + 1. Any other
 *             policy: a compiled-out assertion that the count is not 0 (only MEMW, a load of the ROM word
 *             0x4e5d7d + 36, MEMW), count - 1, and when power save is enabled, the mode is 1, the count
 *             reached 0, apply is set and pm[0x40] (s8) is 0, clears bit 0x200. Logs tag 0x8c0a0000
 *             (PM_SET_MY_BEACON_POLICY) with policy | pm[0x126] << 8 and the count (dbglog, two words).
 * Parameters: policy - 2 to add a request, anything else to drop one; apply - nonzero: change the filter.
 * Returns:    nothing.
 * Kind:       reference count; indirect calls through the hal table in RAM; the assert remnant; the debug log.
 */
#include "fw.h"

#define HAL_CALL(off) (*(int (**)())(*(u8 **)whal_table_ptr + (off)))

void pm_set_my_beacon_policy(u32 policy, u32 apply)
{
    u8 *p = pm_ctx_my_beacon_policy_count_m241;
    u8 *pm = p - 51;                        /* pm_ctx, as the stock code computes it */
    s8 c;

    if (policy == 2) {
        if (p[27] != 0 && *(u32 *)(pm + 16) == 1 && (s8)p[241] == 0 && apply != 0) {
            u32 f = HAL_CALL(240)();
            HAL_CALL(236)(f | 0x200);
        }
        p[241] = (u8)((s8)p[241] + 1);
    } else {
        u8 en;
        c = (s8)p[241];
        if (c == 0)
            goto log;           /* F-117: a release without its request is dropped */
        en = pm[78];
        c = (s8)(c - 1);
        p[241] = (u8)c;
        if (en != 0 && *(u32 *)(pm + 16) == 1 && c == 0 && apply != 0 && (s8)p[13] == 0) {
            u32 f = HAL_CALL(240)();
            HAL_CALL(236)(f & 0xfffffdff);
        }
    }
log:
    dbglog2(0x8c0a0000, policy | ((u32)p[243] << 8), (s32)(s8)p[241]);
}
