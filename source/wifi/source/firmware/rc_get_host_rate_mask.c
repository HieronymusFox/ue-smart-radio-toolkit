/* rc_get_host_rate_mask.c - FIXED C for the stock function rc_get_host_rate_mask: the rate mask the host set (fix F-080) */
/*
 * @replaces rc_get_host_rate_mask 0x51ec50
 * @fix F-080 the stored mask (rc+0x16, in the rate table's index space) is shifted back to the host's 12-rate
 *            space in phy modes 0 and 3, the two modes whose rate table is the 8 OFDM rates (ROM 0x4f0a44 for
 *            both) and in which rc_node_init and rc_set_fixed_rate shift by 4; stock shifted only in mode 0
 *            (0x51ec60 moveqz on wlan+0x190), so in mode 3 btcoex_limit_rates's "m & ~7" (drop the three
 *            lowest CCK rates) dropped the OFDM rates 6, 9 and 12 Mbit/s instead.
 *            Trigger: fixes\hints\rc_get_host_rate_mask.py (the mode word is 3).
 *
 * Stock:      0x51ec50 (code view 0x91ec50), 24 bytes, text/rc.S
 * What:       m = the half-word at rc+0x16; returns m << 4 when the word at wlan+0x190 is 0 (wlan = the
 *             word at rc+0x18), else m. The shifted value is not narrowed: it can exceed 16 bits.
 *             FIXED (F-080): m << 4 also in mode 3.
 * Parameters: none.
 * Returns:    the mask (32 bits; merged.tsv says u16, which would narrow it).
 * Kind:       loads, a conditional move.
 */
#include "fw.h"

u32 rc_get_host_rate_mask(void)
{
    u8 *rc = *(u8 **)rc_ctx_ptr;
    u8 *wlan = *(u8 **)(rc + 24);
    u32 m, mode;

    CONV11_ORDER();
    m = *(u16 *)(rc + 22);
    mode = *(u32 *)(wlan + 0x190);

    {
        u32 s = m << 4;

        __asm__("moveqz\t%0, %1, %2" : "+r"(m) : "r"(s), "r"(mode));
        __asm__("moveqz\t%0, %1, %2" : "+r"(m) : "r"(s), "r"(mode - 3));  /* F-080: stock "mode == 0" only */
    }
    return m;
}
