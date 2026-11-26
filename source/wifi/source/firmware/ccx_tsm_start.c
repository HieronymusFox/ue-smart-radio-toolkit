/* ccx_tsm_start.c - FIXED C for the stock function ccx_tsm_start: starts the traffic stream metrics for the stream of the TSM element (fix F-067) */
/*
 * @replaces ccx_tsm_start 0x52d498
 * @fix F-067 the statistics block is cleared only for an access class 0..3 (a TSID that names an admitted stream); stock cleared 24 bytes at txrx+0x8c0+255*24 for ccx_tsid_to_ac's 255 (no such stream)
 *
 * Stock:      0x52d498 (code view 0x92d498), 63 bytes, text/unassigned_52c000.S; the equivalent C is
 *             c\ccx_tsm_start.c.
 * What:       ac = ccx_tsid_to_ac(dev, tsm[78]) (the element's TSID; 0..3, or 255 for none); state tsm+0 = 2;
 *             cmnos slot 0x134 (timer arm)(tsm+4, (u16 tsm+80 << 10) / 1000, 0); when ac < 4:
 *             memset(txrx_ac_stats_ptr(ac), 0, 24) (the access class's statistics). The interval word is read
 *             before the TSID byte. The metrics still start for an unknown TSID: each report looks the stream
 *             up again (ccx_tsm_send_report).
 * Trigger:    ccx_tsid_to_ac returning a value above 3 (on the chip only 255): the stock call txrx_ac_stats_ptr
 *             with it (fixes\hints\ccx_tsm_start.py).
 * Parameters: dev; tsm - the TSM record (ccx+0x2ac).
 * Returns:    nothing.
 */
#include "fw.h"


void ccx_tsm_start(u8 *dev, u8 *tsm)
{
    u32 ivl = *(u16 *)(tsm + 80) << 10;
    u32 ac;

    FW_ORDER();
    ac = ccx_tsid_to_ac(dev, tsm[78]);
    *(u32 *)tsm = 2;
    CMNOS_CALL(0x134)(tsm + 4, lib_udivsi3(ivl, 1000), 0);
    if (ac < 4)
        cmnos_memset((u8 *)txrx_ac_stats_ptr(ac), 0, 24);
}
