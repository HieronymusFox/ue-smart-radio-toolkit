/* txrx_mcast_filter_add.c - FIXED C for the stock function txrx_mcast_filter_add: puts an address in the first free entry of the multicast filter (fix F-147) */
/*
 * @replaces txrx_mcast_filter_add 0x52184c
 * @fix F-147 an address already in the filter (a valid entry, valid byte 1, holding the same 6 bytes) is not added a second time; returns 1 as for an add (stock took a second entry, so one delete left the address accepted, and duplicates used the slots another address needed)
 *
 * Stock:      0x52184c (code view 0x92184c), 61 bytes, text/unassigned_520000.S; the equivalent C is
 *             c\txrx_mcast_filter_add.c.
 * What:       count byte (txrx_ctx_ptr+4) == 4 -> 0; an entry with valid byte 1 that holds the address -> 1
 *             (the fix; compared byte by byte, no call); else the first of the four entries whose valid byte
 *             is 0 gets the address (cmnos memcpy, 6 bytes), valid = 1, count += 1, returns 1; none free -> 0.
 * Trigger:    the count is not 4 and a valid entry holds the address before the call
 *             (fixes\hints\txrx_mcast_filter_add.py, from the run's starting memory); the hint also counts
 *             a drawn address pointer below 0x40000, where the model records the fix's reads of the address
 *             as MMIO reads (the WMI command buffer is RAM on the chip).
 * Parameters: mac - the 6-byte address.
 * Returns:    1 when added or already present, 0 when full.
 */
#include "fw.h"

s32 txrx_mcast_filter_add(const u8 *mac)
{
    u8 *base = txrx_ctx_ptr;
    u8 *e = base + 4;
    u8 *f = 0;
    int k;

    if (base[4] == 4)
        return 0;
    do {
        if (e[1] == 1) {                            /* F-147: already present? */
            for (k = 0; k < 6 && e[2 + k] == mac[k]; k++)
                ;
            if (k == 6)
                return 1;
        } else if (e[1] == 0 && f == 0) {
            f = e;                                  /* the first free entry, as stock chose */
        }
        e += 7;
    } while (e != base + 32);
    if (f == 0)
        return 0;
    cmnos_memcpy(f + 2, mac, 6);
    f[1] = 1;
    base[4] = base[4] + 1;
    return 1;
}
