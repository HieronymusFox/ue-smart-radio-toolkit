/* rc_set_host_rate_mask.c - FIXED C for the stock function rc_set_host_rate_mask: stores the rate mask the host set (fix F-080) */
/*
 * @replaces rc_set_host_rate_mask 0x51ec68
 * @fix F-080 the host's 12-rate mask is shifted down by 4 into the rate table's index space in phy modes 0
 *            and 3, the two modes whose rate table is the 8 OFDM rates (ROM 0x4f0a44 for both) and in which
 *            rc_node_init and rc_set_fixed_rate shift by 4; stock shifted only in mode 0 (0x51ec78 moveqz on
 *            wlan+0x190), so in mode 3 a host-space mask was stored as a table-space one.
 *            Trigger: fixes\hints\rc_set_host_rate_mask.py (the mode word is 3).
 *
 * Stock:      0x51ec68 (code view 0x91ec68), 24 bytes, text/rc.S
 * What:       the half-word rc+0x16 = mask >> 4 when the word at wlan+0x190 is 0 (wlan = the word at
 *             rc+0x18), else mask (its low 16 bits). FIXED (F-080): mask >> 4 also in mode 3.
 * Parameters: mask - the host's rate mask (32 bits: the stock code shifts the whole register).
 * Returns:    nothing.
 * Kind:       loads, a conditional move, one store.
 */
#include "fw.h"

void rc_set_host_rate_mask(u32 mask)
{
    u8 *rc = *(u8 **)rc_ctx_ptr;
    u8 *wlan = *(u8 **)(rc + 24);
    u32 mode = *(u32 *)(wlan + 0x190);

    u32 s = mask >> 4;

    __asm__("moveqz\t%0, %1, %2" : "+r"(mask) : "r"(s), "r"(mode));
    __asm__("moveqz\t%0, %1, %2" : "+r"(mask) : "r"(s), "r"(mode - 3));   /* F-080: stock "mode == 0" only */
    *(u16 *)(rc + 22) = mask;
}
