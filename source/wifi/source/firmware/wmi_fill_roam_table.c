/* wmi_fill_roam_table.c - FIXED C for the stock function wmi_fill_roam_table: fills a WMI_TARGET_ROAM_TBL reply from the roaming module's table, at most MAX_ROAM_TBL_CAND (5) entries (fix F-014) */
/*
 * @replaces wmi_fill_roam_table 0x51cc78
 * @fix F-014 the reply carries at most 5 entries (MAX_ROAM_TBL_CAND of wmi.h, the numEntries its only caller
 *      wmi_get_roam_table writes before the call at 0x51be1d and the 84 = 4 + 5 * 16 bytes it allocates); stock
 *      reported the whole roam table, up to 8 entries, 132 bytes, past the requested and cleared 84 bytes
 *      (the reserved byte of entries 6..8 went out uncleared)
 * Trigger:    a roam table of more than 5 entries: the stock loop runs a sixth time (more than 5 calls of
 *             ro_bss_score; fixes\hints\wmi_fill_roam_table.py).
 *
 * Stock:      0x51cc78 (code view 0x91cc78), 145 bytes, text/unassigned_51c000.S
 * What:       n = ro_get_roam_table(list) (up to 8 BSS pointers into a local array); numEntries (u16 at +2) =
 *             n, at most 5, written as two bytes; when its low 16 bits are not 0, for each entry i (while i < the
 *             u16 at +2, read again each time): the 16-byte WMI_BSS_ROAM_INFO at roam_tbl + 4 + 16*i gets the
 *             bssid (+4..+9, cmnos memcpy of 6 bytes from bss+0x94), rssi, rssidt, last_rssi, util, bias
 *             (+10..+14, the bytes bss+0x0c..0x10), then roam_util (+0..+3, ro_bss_score(bss), as four bytes).
 *             The roam table holds at most 8 entries (one per record of ro_bss_records; F-134 in
 *             fixes\results\w5.tsv), the 8 words of the local array.
 * Parameters: wlan - unused; roam_tbl - the reply being built.
 * Returns:    nothing.
 * Kind:       a local array filled by a callee; a loop; byte stores (the reply is not aligned).
 */
#include "fw.h"

void wmi_fill_roam_table(void *wlan, u8 *roam_tbl)
{
    u32 list[8];
    u32 n, i, score;
    u8 *e, *bss;

    (void)wlan;
    n = ro_get_roam_table(list);
    if ((u16)n > 5)
        n = 5;
    roam_tbl[2] = (u8)n;
    roam_tbl[3] = (u8)(n >> 8);
    if ((u16)n == 0)
        return;
    i = 0;
    e = roam_tbl;
    do {
        bss = (u8 *)list[i];
        cmnos_memcpy(e + 8, bss + 148, 6);
        e[14] = bss[12];
        e[15] = bss[13];
        e[16] = bss[14];
        e[17] = bss[15];
        e[18] = bss[16];
        score = ro_bss_score(bss);
        e[4] = (u8)score;
        e[5] = (u8)(score >> 8);
        e[6] = (u8)(score >> 16);
        e[7] = (u8)(score >> 24);
        e += 16;
        i++;
    } while (i < *(u16 *)(roam_tbl + 2));
}
