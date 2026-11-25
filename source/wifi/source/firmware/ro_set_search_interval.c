/* ro_set_search_interval.c - FIXED C for the stock function ro_set_search_interval: sets the minimum and maximum periodic search interval of a set, in milliseconds (fix F-025) */
/*
 * @replaces ro_set_search_interval 0x527a78
 * @fix F-025 an interval above 65 s is stored as 65,535 ms, the longest the 16-bit field holds; stock stored the
 *      low 16 bits of s * 1000 (MUL16S), so 66 s became 464 ms and 120 s 54,464 ms (the host's scan periods
 *      reach it through wmi_set_scan_params). 0 to 65 s and the 0xffff "off" value unchanged.
 *      Trigger: fixes\hints\ro_set_search_interval.py (a non-zero min_s or max_s above 65, min_s not 0xffff).
 *
 * Stock:      0x527a78 (code view 0x927a78), 107 bytes, text/ro.S
 * What:       Defaults by set: set 0 -> min 1 s, max 60 s, and "restart" when bit 0 of cm_get_state_flags()
 *             is clear; set 1 -> min 60 s, max 60 s, "restart" when that bit is set; any other set -> 0, 0, no
 *             restart. s = ro_ctx + 28 * set. min_s == 0xffff (the full word): halfwords s+56 and s+58 = 0,
 *             and when "restart", ro_set_periodic_search_mode(0, 0): set 0 whatever
 *             the set (the stock passes a10, the register of the 0 just stored); harmless, because with op 0
 *             that function only cancels the active search and never reads its set argument. Otherwise a zero argument takes the
 *             default: halfword s+58 = max * 1000, s+56 = min * 1000 (MUL16S: the low 16 bits). Both ways the
 *             word s+64 (the current interval) = halfword s+56.
 * Parameters: set; min_s, max_s - seconds (full words: the 0xffff test and the zero tests see all 32 bits).
 * Returns:    nothing.
 * Kind:       leaf arithmetic, two calls.
 */
#include "fw.h"

void ro_set_search_interval(u32 set, u32 min_s, u32 max_s)
{
    u32 dmax, dmin, restart;
    u8 *s;

    if (set == 0) {
        u32 f = cm_get_state_flags();
        dmax = 60;
        dmin = 1;
        restart = (f & 1) == 0;
    } else if (set == 1) {
        u32 f = cm_get_state_flags();
        restart = f & 1;
        dmax = 60;
        dmin = 60;
    } else {
        restart = 0;
        dmin = 0;
        dmax = 0;
    }
    s = ro_ctx + set * 28;
    if (min_s == 0xffff) {
        *(u16 *)(s + 56) = 0;
        FW_ORDER();
        *(u16 *)(s + 58) = 0;
        FW_ORDER();
        if (restart)
            ro_set_periodic_search_mode(0, 0);  /* set 0 whatever the set, as the stock */
    } else {
        if (max_s != 0)
            dmax = max_s;
        if (min_s != 0)
            dmin = min_s;
        *(u16 *)(s + 58) = (u16)(dmax > 65 ? 0xffff : dmax * 1000);
        FW_ORDER();
        *(u16 *)(s + 56) = (u16)(dmin > 65 ? 0xffff : dmin * 1000);
        FW_ORDER();
    }
    *(u32 *)(s + 64) = *(u16 *)(s + 56);
}
