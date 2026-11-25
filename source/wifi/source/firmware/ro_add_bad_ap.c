/* ro_add_bad_ap.c - FIXED C for the stock function ro_add_bad_ap: stores a BSSID in the bad-AP list and drops that BSS from the roam table or disconnects from it (fix F-026) */
/*
 * @replaces ro_add_bad_ap 0x5280b4
 * @fix F-026 an index below -1 is refused with 5, the stock's own answer for a bad index; stock checked only
 *      index >= 2 and copied the host's 6 bytes to ro+0x5a5 + 6*index, up to 768 bytes before the list (the
 *      host's byte is sign-extended by wmi_add_bad_ap and not bounded there). Indexes -1, 0, 1 unchanged.
 *      Trigger: fixes\hints\ro_add_bad_ap.py (a2 below -1 as a signed word).
 *
 * Stock:      0x5280b4 (code view 0x9280b4), 149 bytes, text/unassigned_528000.S
 * What:       The list: four 6-byte slots at ro+0x5a5 (ro = ro_ctx). index >= 2 (signed, the full word) ->
 *             5. index -1: the first all-zero slot of 2 and 3 (memcmp against a zeroed 6-byte stack buffer)
 *             gets the BSSID (memcpy), else -1; nothing else. Any other index: memcpy into slot index (no
 *             lower bound: FLAW, a negative index other than -1 writes before the list), then
 *             b = ro_find_bss(bssid): the current BSS -> wlan_disconnect(word ro, 3, 1), any other ->
 *             ro_remove_bss(b); returns 0.
 * Parameters: index - the slot, or -1 for "any free of 2 and 3" (the full register: the stock does not narrow
 *             it, unlike ro_delete_bad_ap); bssid - 6 bytes.
 * Returns:    0, 5 (bad index) or -1 (no free slot).
 * Kind:       calls through the cmnos table, a stack buffer.
 */
#include "fw.h"

s32 ro_add_bad_ap(s32 index, const u8 *bssid)
{
    u8 *ro = ro_ctx;
    u8 *b;

    if ((u32)(index + 1) >= 3)          /* only -1, 0 and 1 go on */
        return 5;
    if (index == -1) {
        u32 zero[2];
        s32 i;

        cmnos_memset(zero, 0, 6);
        for (i = 2; ; ) {
            if (CMNOS_CALL(0xc8)(ro + 0x5a5 + i * 6, zero, 6) == 0)
                break;
            i = (s8)(i + 1);
            if (i == 4)
                break;
        }
        if (i >= 4)
            return -1;
        cmnos_memcpy(ro + 0x5a5 + i * 6, bssid, 6);
        return 0;
    }
    cmnos_memcpy(ro + 0x5a5 + index * 6, bssid, 6);
    b = ro_find_bss(bssid);
    if (b != 0) {
        if ((u8 *)cm_get_cur_bss() == b)
            wlan_disconnect((u8 *)(*(u32 *)ro), 3, 1);
        else
            ro_remove_bss(b);
    }
    return 0;
}
