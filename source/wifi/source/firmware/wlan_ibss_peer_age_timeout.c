/* wlan_ibss_peer_age_timeout.c - FIXED C for the stock function wlan_ibss_peer_age_timeout (fix F-053): frees silent IBSS peers and sets the beacon contention window */
/*
 * @replaces wlan_ibss_peer_age_timeout 0x516e48
 * @fix F-053 a peer is aged out when the ticks elapsed since its last receive, now - last (unsigned, wrap-safe),
 *            exceed 300,000; stock compared last + 300000 < now, which frees a live peer whose last receive
 *            lies within 300,000 ticks before the tick's wrap and keeps a silent one once now has wrapped
 *            (trigger: fixes\hints\wlan_ibss_peer_age_timeout.py, an in-use node with last + 300000 past
 *            0xffffffff or now below last)
 *
 * Stock:      0x516e48 (code view 0x916e48), 117 bytes, text/unassigned_514000.S
 * What:       now = the tick (cmnos slot 0x58); for the peer slots i = 1..15 (node = dev + 0x244 + i*220):
 *             when the node is in use (state word node+8 != 0) and its last-receive tick (node+0x20) plus
 *             300,000 is below now, wlan_ibss_peer_free(dev, node, i); otherwise, when the word node+0xd8
 *             is not zero, notes that such a peer exists. Then, with the word at dev+0x1324: no such peer and
 *             the word 1 -> txrx_ibss_beacon_set_cw(dev, 0); such a peer and the word 0 ->
 *             txrx_ibss_beacon_set_cw(dev, 1).
 * Parameters: timer - the timer (unused); dev - the device context.
 * Returns:    nothing.
 * Kind:       timer callback; a loop over the node table.
 */
#include "fw.h"

/* callees outside this worker's range, declared here: a C file of another worker takes its function
   out of fw_syms.h, and the assembly is what this build calls */

void wlan_ibss_peer_age_timeout(void *timer, u8 *dev)
{
    u32 now = CMNOS_CALL(0x58)();
    u32 found = 0;
    u8 i;
    u8 *x;

    (void)timer;
    for (i = 1; i != 16; i++) {
        u8 *n = dev + i * 220;

        if (*(u32 *)(n + 0x24c) && now - *(u32 *)(n + 0x264) > 300000)
            wlan_ibss_peer_free(dev, n + 0x244, i);
        else if (*(u32 *)(n + 0x31c))
            found = 1;
    }
    x = dev + 0x1128;
    if (!found) {
        if (*(u32 *)(x + 0x1fc) == 1)
            txrx_ibss_beacon_set_cw(dev, 0);
        return;
    }
    if (*(u32 *)(x + 0x1fc) == 0)
        txrx_ibss_beacon_set_cw(dev, 1);
}
