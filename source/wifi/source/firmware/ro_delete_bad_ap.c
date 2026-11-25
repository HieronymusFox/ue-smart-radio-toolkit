/* ro_delete_bad_ap.c - FIXED C for the stock function ro_delete_bad_ap: clears one slot of the bad-AP list, or slots 2 and 3 (fix F-027) */
/*
 * @replaces ro_delete_bad_ap 0x52814c
 * @fix F-027 an index below -1 does nothing, as an index of 2 or more already did; stock cleared 6 bytes at
 *      ro+0x5a5 + 6*index, up to 768 bytes before the list (the host's byte is sign-extended by
 *      wmi_delete_bad_ap and not bounded there). Indexes -1, 0, 1 unchanged.
 *      Trigger: fixes\hints\ro_delete_bad_ap.py (the low byte of a2 below -1 as a signed byte).
 *
 * Stock:      0x52814c (code view 0x92814c), 77 bytes, text/unassigned_528000.S
 * What:       i = (s8)index; i >= 2 -> nothing; i == -1 -> memset(ro+0x5a5 + 6*k, 0, 6) for k = 2, 3; else
 *             memset(ro+0x5a5 + 6*i, 0, 6) (ro = ro_ctx). FLAW: no lower bound, a negative index other than
 *             -1 clears 6 bytes before the list.
 * Parameters: index - signed byte (taken as u32; the stock narrows it itself).
 * Returns:    nothing.
 * Kind:       calls through the cmnos table.
 */
#include "fw.h"

void ro_delete_bad_ap(u32 index)
{
    s32 i = (s8)index;

    if ((u32)(i + 1) >= 3)              /* only -1, 0 and 1 go on */
        return;
    if (i == -1) {
        for (i = 2; ; ) {
            cmnos_memset(ro_ctx + 0x5a5 + i * 6, 0, 6);
            i = (s8)(i + 1);
            if (i == 4)
                break;
        }
        return;
    }
    cmnos_memset(ro_ctx + 0x5a5 + i * 6, 0, 6);
}
