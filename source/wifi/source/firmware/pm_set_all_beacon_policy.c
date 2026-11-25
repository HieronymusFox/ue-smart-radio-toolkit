/* pm_set_all_beacon_policy.c - FIXED C for the stock function pm_set_all_beacon_policy (fix F-118): counts the requests to receive every beacon and sets or clears the receive filter's beacon bit */
/*
 * @replaces pm_set_all_beacon_policy 0x517fa0
 * @fix F-118 a release with the count at 0 (a release without its request) is dropped: the count stays 0,
 *            the filter is not touched, the debug log records it (count 0); stock stored -1 (0x517feb s8i),
 *            so the next request found the count not 0 and did not set filter bit 0x10 (a scan or a CCX
 *            measurement then gets no foreign beacons). The unmatched release comes from
 *            dc_beacon_update_complete choosing the counter from the profile as it is at the release, not
 *            as it was at the request (results\w17.tsv F-118). Trigger: fixes\hints\pm_set_all_beacon_policy.py.
 *
 * Stock:      0x517fa0 (code view 0x917fa0), 126 bytes, text/pm.S
 * What:       a reference count of "receive all beacons" at pm[0x125] (s8, pm_ctx_all_beacon_policy_count_m128 + 128). policy 2: when
 *             the count is 0, sets bit 0x10 of the receive filter (hal table at whal_table_ptr: +240 reads it,
 *             +236 writes it); count + 1. Any other policy: count - 1, and when it reaches 0 clears bit 0x10.
 *             Logs tag 0x8c0b0000 (PM_SET_ALL_BEACON_POLICY) with policy and the new count (dbglog, two
 *             words).
 * Parameters: policy - 2 to add a request, anything else to drop one.
 * Returns:    nothing.
 * Kind:       reference count; indirect calls through the hal table in RAM; the debug log.
 * Coverage:   at the default 500 trials the 8 stock instructions that clear bit 0x10 (count dropping from 1
 *             to 0 with a policy other than 2) are not reached. With --trials 5000 (seed 20261124):
 *             EQUIVALENT, stock 46 of 46 [measured 2026-11-24].
 */
#include "fw.h"

#define HAL_CALL(off) (*(int (**)())(*(u8 **)whal_table_ptr + (off)))

void pm_set_all_beacon_policy(u32 policy)
{
    u8 *p = pm_ctx_all_beacon_policy_count_m128;
    s8 c = (s8)p[128];

    if (policy == 2) {
        if (c == 0) {
            u32 f = HAL_CALL(240)();
            HAL_CALL(236)(f | 0x10);
            c = (s8)p[128];
        }
        p[128] = (u8)(c + 1);
        c = (s8)(c + 1);
    } else {
        c = (s8)(c - 1);
        if (c == -1) {          /* F-118: a release without its request is dropped */
            c = 0;
            goto log;
        }
        p[128] = (u8)c;
        if (c == 0) {
            u32 f = HAL_CALL(240)();
            HAL_CALL(236)(f & 0xffffffef);
        }
        c = (s8)p[128];
    }
log:
    dbglog2(0x8c0b0000, policy, (s32)c);
}
