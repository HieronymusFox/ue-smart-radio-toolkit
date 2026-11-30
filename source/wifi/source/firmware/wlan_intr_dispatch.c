/* wlan_intr_dispatch.c - FIXED C for the stock function wlan_intr_dispatch: reads the WLAN interrupt causes and calls the handler of every set cause bit, keeping a cause pending when its handler asks to be called again (fix F-099) */
/*
 * @replaces wlan_intr_dispatch 0x51a800
 * @fix F-099 a handler's 24 ("call again") keeps its bit in wlan_intr_causes[1], so the next dispatch (the
 *            return value 2 has the interrupt service run it again) calls the handler again; stock set the bit and
 *            cleared it at once (the 13 test was not an else), so the work waited for the next hardware cause
 * @trigger 0x91a842
 *
 * Stock:      0x51a800 (code view 0x91a800), 126 bytes, text/wlan.S; the equivalent C is c\wlan_intr_dispatch.c.
 * What:       wlan_intr_causes[0] = 0; the routine at +136 of the function table in whal_table_ptr (the HAL's
 *             cause reader) fills wlan_intr_causes[0]; causes = [0] | [1] (the bits kept pending), stored in
 *             [0]. None -> return 1. Else for bit n = 0, 1, ... while any cause is left: when bit n is set
 *             and wlan_intr_handlers[n] is not NULL, r = handler(wlan): r == 24 -> [1] |= bit, result 2;
 *             else r == 13 -> result 0; else [1] &= ~bit; then causes = [0] reloaded. Every step clears bit n of
 *             causes and stores them in [0].
 *             The one handler that returns 24 is txrx_tx_done_handler (a reap that gave up after 1,001 polls);
 *             its fixed version marks the queue again so that the second call reaps it (same fix, F-099).
 * Trigger:    a handler returning 24: the stock instruction 0x91a842 (l32i of wlan_intr_causes[1] on that path).
 * Parameters: wlan - passed to each handler.
 * Returns:    1 when no cause was set; else 1, 2 (a handler returned 24) or 0 (a handler returned 13),
 *             the last such handler deciding.
 */
#include "fw.h"

int wlan_intr_dispatch(u8 *wlan)
{
    u32 *causes = (u32 *)wlan_intr_causes;
    int (**handler)() = (int (**)())wlan_intr_handlers;
    u8 *hal = *(u8 **)whal_table_ptr;
    u32 bit = 1, c, notbit;
    int ret = 1;

    causes[0] = 0;
    (*(int (**)())(hal + 136))(causes);
    c = causes[0] | causes[1];
    causes[0] = c;
    if (c == 0)
        return 1;
    do {
        notbit = bit ^ 0xffffffffu;
        if (bit & c) {
            if (*handler) {
                int r = (*handler)(wlan);
                if (r == 24) {
                    causes[1] |= bit;
                    ret = 2;
                } else if (r == 13) {
                    ret = 0;
                } else {
                    causes[1] &= notbit;
                }
            }
            c = causes[0];
        }
        bit <<= 1;
        handler++;
        c &= notbit;
        causes[0] = c;
    } while (c);
    return ret;
}
