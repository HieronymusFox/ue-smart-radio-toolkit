/* wmi_get_wow_list.c - FIXED C for the stock function wmi_get_wow_list: WMI 0x44 GET_WOW_LIST, replies with one event per wake-on-wireless filter (fix F-133) */
/*
 * @replaces wmi_get_wow_list 0x51b9fc
 * @fix F-133 when an event buffer allocation fails, the function returns, and the assertion on that same condition is
 *      dropped (v10: with the hold word at 1 it stopped the chip before the fix); stock 0x51ba3c went on, loaded the payload pointer from NULL + 16, wrote and copied
 *      the filter record through it and sent the NULL buffer
 * @trigger 0x51ba2d..0x51ba39 the assertion path (no buffer)
 *
 * Stock:      0x51b9fc (code view 0x91b9fc), 145 bytes, text/unassigned_518000.S
 * What:       copies the 0x214-byte template wmi_wow_list_template to the stack, sets its count byte to 4,
 *             lets wow_get_list_fill(list, 4) fill it (count at +0, then 132-byte filter records from +4; 4 is
 *             the maximum number of filters, wow_get_list_fill's second parameter). Then, for
 *             i = 0 while i < count (at least once, the count read again after every send): takes an event
 *             buffer of class 3 and 136 bytes (cmnos slot 0x24c); asserts it is not NULL (the load from the
 *             unaligned address 0x4e25f1 between two MEMW; on NULL the stock code goes on, the fix returns); in
 *             the payload (the word at buffer + 16) writes bytes 3, 0 and 2 from the list's bytes 3, 0 and 2;
 *             when the count is not zero, byte 1 = i + 1 and the 132-byte record i follows at payload + 4
 *             (memcpy, slot 0xc0); sends the buffer (slot 0x250) with id 0x1018 WMI_GET_WOW_LIST_EVENTID,
 *             length 136. With a count of 0 one event still goes out (count 0, byte 1 not written).
 * Parameters: none.
 * Returns:    nothing.
 * Kind:       a stack copy of a template; a do-while with a u8 counter (MUL16U for the record offset);
 *             the event-reply pattern; the assert idiom.
 */
#include "fw.h"


void wmi_get_wow_list(void)
{
    u8 list[0x214];
    u8 i = 0;

    cmnos_memcpy(list, wmi_wow_list_template, 0x214);
    list[0] = 4;
    wow_get_list_fill(list, 4);
    do {
        u8 *buf = (u8 *)CMNOS_CALL(0x24c)(3, 136);
        u8 *ev;
        u8 c0, c2, c3, n;

        if (buf == 0)
            return;     /* F-133: no buffer, nothing to fill or send (stock asserted and went on through NULL + 16) */
        ev = *(u8 **)(buf + 16);
        c0 = list[0];
        c2 = list[2];
        c3 = list[3];
        CONV08_SEQ();
        ev[3] = c3;
        CONV08_SEQ();
        ev[0] = c0;
        CONV08_SEQ();
        n = list[0];
        CONV08_SEQ();
        ev[2] = c2;
        CONV08_SEQ();
        if (n != 0) {
            ev[1] = (u8)(i + 1);
            cmnos_memcpy(ev + 4, list + (u32)i * 132 + 4, 132);
        }
        CMNOS_CALL(0x250)(buf, 0x1018, 136);
        i++;
    } while (i < list[0]);
}
