/* txrx_tspec_medium_time_update.c - FIXED C for the stock function txrx_tspec_medium_time_update: sums the admitted medium time and arms or disarms the periodic T-Spec timer (fix F-151) */
/*
 * @replaces txrx_tspec_medium_time_update 0x52353c
 * @fix F-151 with no admitted medium time (sum 0) and none before (txrx+0x798 0) nothing is printed (stock printed "Medium time changed. Periodic T-SPEC timer still ON. current 0 new 0" though no timer runs)
 *
 * Stock:      0x52353c (code view 0x92353c), 132 bytes, text/unassigned_520000.S; the equivalent C is
 *             c\txrx_tspec_medium_time_update.c.
 * What:       sum = the medium time (word +60) of each of the four TSPEC records txrx_tspec_get(wlan, ac)
 *             that is set (word +0) and admitted (status byte +4 == 0). cur = word txrx+0x798 (txrx =
 *             *txrx_ctx_ptr). sum set, cur 0: printf("Arming ..."), cmnos slot 0x134(txrx+0x89c, 1000, 1)
 *             (a periodic 1,000 ms timer). sum 0, cur set: printf("Disarming ..."), slot 0x138(txrx+0x89c).
 *             Both set: printf("Medium time changed ... current %d new %d", cur, sum). Both 0: no print.
 *             Then txrx+0x798 = sum.
 * Trigger:    sum 0 and cur 0: the stock run executes 0x5235a7 (sum 0) and then 0x523593 (the "still ON"
 *             print); fixes\hints\txrx_tspec_medium_time_update.py.
 * Parameters: wlan - the wlan context.
 * Returns:    nothing.
 */
#include "fw.h"


void txrx_tspec_medium_time_update(void *wlan)
{
    u32 sum = 0, ac = 0, cur;
    u8 *t;

    do {
        u8 *rec = txrx_tspec_get(wlan, ac);

        ac = (u8)(ac + 1);
        if (*(u32 *)rec != 0 && rec[4] == 0)
            sum += *(u32 *)(rec + 60);
    } while (ac != 4);
    t = *(u8 **)txrx_ctx_ptr;               /* read once (stock reads it again after each call; no callee here changes it) */
    cur = *(u32 *)(t + 0x798);
    if (sum == 0) {
        if (cur != 0) {
            cmnos_printf(str_tspec_timer_disarm);
            CMNOS_CALL(0x138)(t + 0x89c);
        }
    } else if (cur == 0) {
        cmnos_printf(str_tspec_timer_arm);
        CMNOS_CALL(0x134)(t + 0x89c, 1000, 1);
    } else {
        cmnos_printf(str_tspec_medium_changed, cur, sum);
    }
    *(u32 *)(t + 0x798) = sum;
}
