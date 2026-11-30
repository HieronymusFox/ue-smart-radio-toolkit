/* pm_chan_op_req.c - FIXED C for the stock function pm_chan_op_req: counts the channel operations (scans) in progress and holds the beacon policy for them (fix F-121) */
/*
 * @replaces pm_chan_op_req 0x518bfc
 * @fix F-121 an "off" with the count at 0 leaves the count at 0 instead of wrapping to 255 and is no longer asserted (v10: the vendor's assertion 0x4ea431 guarded this very condition and came first, so with the hold word at 1 the chip stopped before the fix); the log and the search check follow as on every path
 * @trigger 0x518c25..0x518c33 (the stock assertion path: an "off" with the count pm+0xe3 at 0)
 *
 * Stock:      0x518bfc (code view 0x918bfc), 97 bytes, text/pm.S
 * What:       the 8-bit count pm+0xe3 of channel operations. on != 0: the first one calls
 *             pm_set_my_beacon_policy(2, 1); the count goes up by one (wraps at 8 bits). on == 0: asserts the
 *             count is not 0 (badvaddr 0x4ea431); the count goes down by one (8 bits, so 0 becomes 255 when the
 *             assert returns); at 0 pm_set_my_beacon_policy(1, 1). Then dbglog2 0x8c090000 (PM_CHAN_OP_REQ, on,
 *             the count read back) and, when not connected (pm+0x4e == 0), pm_check_search_opportunity().
 * Parameters: on - non-zero at the start of a channel operation, 0 at its end.
 * Returns:    nothing.
 * Kind:       a reference count; an assert (MEMW, misaligned ROM load, MEMW; the stock code also loads
 *             0x4ea200 into a15 and 0x4ea400 into a14, which only the register dump would show); calls.
 * Unexecuted: the checker reaches stock 34 of 37 instructions (500, 5,000 and 20,000 trials alike): the call
 *             pm_set_my_beacon_policy(1, 1) at 0x918c3b..0x918c3f runs only when the count pm+0xe3 is exactly 1
 *             at an "off" request, and the checker's memory draws (live snapshot, image, zero, per-word mixes of
 *             them) never put a 1 in that byte. The C path is the same test on the same 8-bit value.
 */
#include "fw.h"

/* callees outside this range, declared as fw_syms.h declares an image function (another worker's C file for
   one of them takes it out of fw_syms.h; its typed prototype is in that worker's header) */

/* the assert idiom: MEMW, a 32-bit load from the misaligned ROM address, MEMW; in asm, because gcc splits a
   misaligned volatile load into four byte loads */
#define FW_ASSERT_AT(badvaddr) \
    do { u32 _bad = (badvaddr); \
         __asm__ __volatile__("memw\n\tl32i %0, %0, 0\n\tmemw" : "+r"(_bad) : : "memory"); } while (0)

void pm_chan_op_req(u32 on)
{
    u8 c = pm_ctx[227];

    if (on) {
        if (!c) {
            pm_set_my_beacon_policy(2, 1);
            c = pm_ctx[227];
        }
        c = c + 1;
        pm_ctx[227] = c;
    } else {
        if (!c) {
            /* F-121: an unmatched "off" leaves the count at 0 (the stock asserted, 0x4ea431, and stored 255) */
        } else {
            u8 n = c - 1;
            pm_ctx[227] = n;
            if (!n)
                pm_set_my_beacon_policy(1, 1);
        }
        c = pm_ctx[227];
    }
    dbglog2(0x8c090000, on, c);
    if (!pm_ctx[78])
        pm_check_search_opportunity();
}
