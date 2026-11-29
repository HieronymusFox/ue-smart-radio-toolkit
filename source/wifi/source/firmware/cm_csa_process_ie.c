/* cm_csa_process_ie.c - FIXED C for the stock function cm_csa_process_ie: takes a Channel Switch Announcement element and arms the switch (fix F-005, F-140) */
/*
 * @replaces cm_csa_process_ie 0x51ecf4
 * @fix F-140 with no current BSS (word wlan+0x1004 = 0) the element is dropped before anything is written or taken; stock copied the "BSSID" from address 0x94 (0 + 148) into the switch record
 * @fix F-005 the element is dropped, by the same return as a malformed one, when there is no current BSS or it names channel 0; stock took the module-9 awake reference and then armed no timer (no BSS), or recorded a switch that its own pending test (rec[1] != 0) cannot see, so the next element took a second reference without cancelling the first (channel 0): either way a reference nobody released
 *
 * Stock:      0x51ecf4 (code view 0x91ecf4), 134 bytes, text/unassigned_51c000.S; the equivalent C is
 *             c\cm_csa_process_ie.c.
 * What:       as stock, after one more test: an element of length 3 is taken only when there is a current BSS
 *             and its channel byte ie[3] is not 0. Then: a pending switch (rec[1] != 0) is cancelled
 *             (cm_csa_cancel); rec[1] = new channel, rec[0] = mode, rec[2] = count, the BSSID (bss + 148) to
 *             rec + 3; pm_set_powermode(2, 9); dc_get_param(3, &p); with the BSS re-read and not NULL the timer
 *             at rec + 12 is armed (cmnos slot 0x134) for the beacon interval + 5 (bit 3 of p) or count x the
 *             beacon interval.
 * Trigger:    an element of length 3 with no current BSS (stock: cmnos_memcpy from 0x94) or with channel 0
 *             (stock: the first write, rec[1], stores 0): fixes\hints\cm_csa_process_ie.py.
 * Parameters: wlan - the device context; ie - the element.
 * Returns:    nothing.
 */
#include "fw.h"

void cm_csa_process_ie(u8 *wlan, const u8 *ie)
{
    u8 *w = wlan + 0xf90;
    u8 *cur = *(u8 **)(w + 116);
    u8 *bssid = cur + 148;
    u8 *rec;
    u32 p;
    u8 mode, chan, count, pending;
    u8 *bss;
    int (*arm)();

    CONV11_ORDER();
    rec = *(u8 **)(w + 0x388);
    *(u8 *)&p = 0;
    if (ie[1] != 3)
        return;
    mode = ie[2];
    CONV11_ORDER();
    chan = ie[3];
    CONV11_ORDER();
    pending = rec[1];
    CONV11_ORDER();
    count = ie[4];
    if (cur == 0 || chan == 0)
        return;
    if (pending)
        cm_csa_cancel(wlan);
    rec[1] = chan;
    CONV11_ORDER();
    rec[0] = mode;
    CONV11_ORDER();
    rec[2] = count;
    cmnos_memcpy(rec + 3, bssid, 6);
    pm_set_powermode(2, 9);
    dc_get_param(3, &p);
    bss = *(u8 **)(w + 116);
    arm = CMNOS_CALL(0x134);
    if (bss == 0)
        return;
    if (*(u8 *)&p & 8)
        arm(rec + 12, *(u16 *)(bss + 32) + 5, 0);
    else
        arm(rec + 12, rec[2] * *(u16 *)(bss + 32), 0);
}
