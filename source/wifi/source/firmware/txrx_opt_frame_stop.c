/* txrx_opt_frame_stop.c - FIXED C for the stock function txrx_opt_frame_stop: ends the optional-frame exchange and restores the default WMM parameters (fix F-055) */
/*
 * @replaces txrx_opt_frame_stop 0x52266c
 * @fix F-055 the second txrx_host_buf_return returns F, the exchange's own message (record word 0, set by wmi_data_opt_frame's type 3 and not returned by wmi_data_rx), whose descriptor it has just cleared (stock returned host_buf a second time: the stop message twice, or NULL, and F never)
 * @trigger 0x9226b8..0x9226c4
 * Trigger:    the state byte set: the stock's second return (0x5226b8..0x5226c4, a10 = a3 at 0x5226ba).
 *
 * Stock:      0x52266c (code view 0x92266c), 127 bytes, text/txrx.S
 * What:       R = txrx+0x6ec. A host buffer given is returned first (txrx_host_buf_return(host_buf, the word
 *             txrx_ac_htc_endpoint)). When the state byte R+4 is set: txrx_flush_txqs(wlan, 31 in BSS mode
 *             (word wlan+0x18c == 1), else 15); F = word R+0; state = 0, R+0 = 0; F NULL asserts
 *             (0x4e057d + 52); F's descriptor (word F+16) +68 = 0 and +64 = 0; txrx_host_buf_return(host_buf,
 *             endpoint) again, NULL or not (FLAW, see the notes); txrx_wmm_apply_params(wlan, txrx+0x6b0, 1);
 *             pm_set_all_beacon_policy(1) when bit 1 of cm_get_state_flags() is set; pm_set_powermode(1, 10)
 *             when release_pm.
 * Parameters: wlan - the wlan context; host_buf - a host buffer to return, or NULL; release_pm - nonzero ends
 *             the stay-awake vote.
 * Returns:    nothing.
 * Kind:       calls; the assertion idiom.
 */
#include "fw.h"

void txrx_opt_frame_stop(u8 *wlan, u8 *host_buf, u32 release_pm)
{
    u8 *r = CONV15_TXRX() + 0x6ec;
    u8 *f, *d;

    if (host_buf != 0)
        txrx_host_buf_return(host_buf, *(u32 *)txrx_ac_htc_endpoint);
    if (r[4] == 0)
        return;
    txrx_flush_txqs(wlan, *(u32 *)(wlan + 0x18c) == 1 ? 31 : 15);
    f = *(u8 **)r;
    FW_ORDER();
    r[4] = 0;
    FW_ORDER();
    *(u32 *)r = 0;
    FW_ORDER();
    if (f == 0)
        FW_ASSERT_TRAP(0x4e057d + 52);
    FW_OPAQUE(f);
    d = *(u8 **)(f + 16);
    FW_ORDER();
    *(u32 *)(d + 68) = 0;
    FW_ORDER();
    *(u32 *)(d + 64) = 0;
    FW_ORDER();
    txrx_host_buf_return(f, *(u32 *)txrx_ac_htc_endpoint);     /* F-055: the exchange's own message */
    txrx_wmm_apply_params(wlan, CONV15_TXRX() + 0x6b0, 1);
    if (cm_get_state_flags() & 2)
        pm_set_all_beacon_policy(1);
    if (release_pm != 0)
        pm_set_powermode(1, 10);
}
