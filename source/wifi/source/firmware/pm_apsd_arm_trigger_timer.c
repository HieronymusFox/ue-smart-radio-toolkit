/* pm_apsd_arm_trigger_timer.c - FIXED C for the stock function pm_apsd_arm_trigger_timer (fix F-119): arms the U-APSD trigger timer for the earliest due trigger */
/*
 * @replaces pm_apsd_arm_trigger_timer 0x5178f8
 * @fix F-119 the earliest due time is chosen by the signed difference of two due times ((s32)(due - min) < 0,
 *            wrap-safe, as the delay below already is), -1 still meaning none; stock compared them unsigned,
 *            so after the millisecond tick's wrap a wrapped (small) due time sorted before an earlier one
 *            not yet wrapped and the timer was armed for the wrong class
 *            (trigger: fixes\hints\pm_apsd_arm_trigger_timer.py, two due times other than -1 that differ by
 *            2^31 or more, so that the unsigned and the wrap-safe order disagree, with the loop reached)
 *
 * Stock:      0x5178f8 (code view 0x9178f8), 138 bytes, text/pm.S
 * What:       does nothing when AWAKE (pm[4] == 2), when the hold count pm[0x4c] (s8) is not zero, the
 *             beacon-miss hold pm[0x126] is set, pm[0x15c] (s8, set by pm_cancel_ps_states) is not zero, or a
 *             service period is open (pm[0xe2]). Otherwise finds the smallest due time of the 4 access
 *             classes pm[0xf4 + 4i] (unsigned; -1 = none), storing each new minimum's index at pm[0x10c]
 *             (strictly smaller: the first of equal times wins); cancels the trigger timer pm_ctx_apsd_trigger_timer if armed
 *             (pm[0xb4]); and when a time was found: now (cmnos 0x58), pm[0xb5] = 0, pm[0xb4] = 1, arms
 *             pm_ctx_apsd_trigger_timer one-shot (cmnos 0x134, 0) for max(due - now, 0) ms (signed).
 * Parameters: none.
 * Returns:    nothing.
 * Kind:       a loop over the 4 access classes; timer cancel and arm.
 */
#include "fw.h"

void pm_apsd_arm_trigger_timer(void)
{
    u8 *pm = pm_ctx;
    u8 *p = pm_ctx_apsd_sp_timer;
    u32 min = 0xffffffff;
    s32 d;
    u32 i;

    if (*(u32 *)(pm + 4) == 2)
        return;
    if ((s8)pm[76] != 0)
        return;
    if (p[158] != 0)
        return;
    if ((s8)p[212] != 0 || p[90] != 0)
        return;
    for (i = 0; i < 4; i++) {
        u32 due = *(u32 *)(pm + 244 + 4 * i);
        if (due != 0xffffffff && (min == 0xffffffff || (s32)(due - min) < 0)) {
            min = due;
            *(u32 *)(p + 132) = i;
        }
    }
    if (p[44] != 0) {
        CMNOS_CALL(0x138)(pm_ctx_apsd_trigger_timer);
        p[44] = 0;
    }
    if (min == 0xffffffff)
        return;
    d = (s32)(min - (u32)CMNOS_CALL(88)());
    p[45] = 0;
    __asm__ volatile("" ::: "memory");      /* two byte stores as the stock code (gcc would merge them) */
    p[44] = 1;
    CMNOS_CALL(0x134)(pm_ctx_apsd_trigger_timer, d > 0 ? d : 0, 0);
}
