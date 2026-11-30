/* wmi_get_roam_table.c - FIXED C for the stock function wmi_get_roam_table: WMI 0x2a GET_ROAM_TBL, replies with the roam table event (fix F-133) */
/*
 * @replaces wmi_get_roam_table 0x51bde8
 * @fix F-133 when the event buffer allocation fails, the function returns, and the assertion on that same condition is
 *      dropped (v10: with the hold word at 1 it stopped the chip before the fix); stock 0x51be0d went on, loaded the payload pointer from NULL + 16, wrote bytes 2 and
 *      3 through it, filled the roam table through it and sent the NULL buffer
 * @trigger 0x51bdfc..0x51be0a the assertion path (no buffer)
 *
 * Stock:      0x51bde8 (code view 0x91bde8), 82 bytes, text/unassigned_518000.S
 * What:       takes an event buffer of class 3 and 84 bytes (cmnos slot 0x24c); asserts it is not NULL
 *             (the load from the unaligned address 0x4e4311 between two MEMW; the dead loads of 0x4e4300
 *             and 0x4e4200 are not reproduced; on NULL the stock code goes on, the fix returns); in the payload
 *             (the word at buffer + 16) writes byte 2 = 5, byte 3 = 0 (the roam mode halfword);
 *             wmi_fill_roam_table(wlan, payload); sends the buffer (slot 0x250) with id 0x100f
 *             WMI_REPORT_ROAM_TBL_EVENTID and length 16 * n + 4, n the halfword at payload + 2 after the fill,
 *             or 20 when n is 0.
 * Parameters: wmi_ctx - the WMI context (first word: the wlan context).
 * Returns:    nothing.
 * Kind:       the event-reply pattern; the assert idiom; MOVNEZ.
 */
#include "fw.h"

void wmi_get_roam_table(void **wmi_ctx_p)
{
    u8 *buf = (u8 *)CMNOS_CALL(0x24c)(3, 84);
    void *wlan;
    u8 *ev;
    u16 n;

    if (buf == 0)
        return;     /* F-133: no buffer, nothing to fill or send (stock asserted and went on through NULL + 16) */
    wlan = *wmi_ctx_p;
    CONV08_SEQ();
    ev = *(u8 **)(buf + 16);
    CONV08_SEQ();
    ev[2] = 5;
    CONV08_SEQ();
    ev[3] = 0;
    wmi_fill_roam_table(wlan, ev);
    n = *(u16 *)(ev + 2);
    CMNOS_CALL(0x250)(buf, 0x100f, n ? n * 16 + 4 : 20);
}
