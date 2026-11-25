/* btcoex_protect_timeout_cb.c - FIXED C for the stock function btcoex_protect_timeout_cb: releases SCO or A2DP protection when the protection timer fires (fix F-062) */
/*
 * @replaces btcoex_protect_timeout_cb 0x529d40
 * @fix F-062 with ACL coexistence on at the timeout the routine returns after the SCO and A2DP releases instead of running the vendor's assertion (a chip stop on this radio): ACL keeps its own slot timers, as the stock code past the assertion does
 * @trigger 0x529d70..0x529d7b (the stock assertion: ACL on, bit 10 of +216)
 *
 * Stock:      0x529d40 (code view 0x929d40), 64 bytes, text/unassigned_528000.S
 * What:       with the awake hold (bit 8 of btcoex context +220): SCO on (bit 1 of +216) -> btcoex_sco_release();
 *             A2DP on (bit 2 of +216) -> btcoex_a2dp_release(); then ACL on (bit 10 of +216) is the vendor's
 *             assertion (trap at 0x4e3a01).
 * Parameters: none.
 * Returns:    nothing.
 * Kind:       a timer callback.
 */
#include "fw.h"


void btcoex_protect_timeout_cb(void)
{
    u8 *c = CONV23_BTC();
    u32 st = CONV23_W(c, 220);
    u32 on = CONV23_W(c, 216);

    if ((st & 0x100) && (on & 2)) {
        btcoex_sco_release();
        c = CONV23_BTC();
        on = CONV23_W(c, 216);
    }
    if ((on & 4) && (CONV23_W(c, 220) & 0x100)) {
        btcoex_a2dp_release();
        on = CONV23_W(CONV23_BTC(), 216);
    }
    /* F-062: no assertion for ACL on (stock FW_ASSERT_TRAP(0x4e3a01) when bit 10 of +216 is set) */
    FW_OPAQUE(on);      /* the stock's reads of +216 stay (an MMIO read when the context pointer is low) */
}
