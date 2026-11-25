/* ieee80211_update_bss_from_beacon.c - FIXED C for the stock function ieee80211_update_bss_from_beacon: takes what a beacon of our own BSS says into the BSS record and the peer node (fix F-128) */
/*
 * @replaces ieee80211_update_bss_from_beacon 0x519280
 * @fix F-128 the node wlan_ibss_node_setup returns is tested for NULL (all 16 node slots taken) before its index byte +132 is read; the stock read address 0x84 and asserted when that byte was 0
 * Trigger:    the stock read of address 0x84 (node NULL + 132), fixes\hints\ieee80211_update_bss_from_beacon.py trigger().
 *
 * Stock:      0x519280 (code view 0x919280), 508 bytes, text/unassigned_518000.S
 * What:       bss = *(wlan + 0x1004) (asserts, site 0x4e0a01, when NULL); sp = the parsed elements of the
 *             beacon (ieee80211_recv_beacon's 108-byte block).
 *             1. Time: when the profile (*(wlan + 0x1e0)) has +60 set and this is a beacon (not a probe
 *                response), and, with ad hoc power save on (pm_adhoc_ps_enabled), only when the beacon has
 *                an ATIM window (sp + 40 and the u16 sp + 68 both non-zero): copies the 8-byte time stamp
 *                (*(sp + 4)) to bss + 88, the TIM's DTIM period (tim[3]) to the u16 bss + 38, and calls
 *                wlan_beacon_timers_config(wlan, bss, sp); then, in IBSS mode (wlan + 0x18c == 0) with ad
 *                hoc power save on, the HAL routine +132 of the table in whal_table_ptr with 17.
 *             2. Capability (u16 sp + 44) against the one kept at bss + 26: in PHY modes 1 and 3 (wlan +
 *                0x190) a change of bit 10 (short slot) calls wlan_set_short_slot(wlan, cap & 0x400), and
 *                an ERP element (sp + 64 points at its value) is copied to bss[36]; in mode 0 a change of
 *                bit 8 sets bit 5 of bss[24] once and calls pm_set_my_beacon_policy(2, 1). The capability
 *                is stored at bss + 26 in every mode.
 *             3. A WMM parameter element (sp + 32, length >= 6, ie[6] == 1) is applied:
 *                ieee80211_parse_wmm_param(wlan, ie, 1, NULL).
 *             4. IBSS only (wlan + 0x18c == 0): pm_adhoc_beacon_notify(wlan); the peer ta is looked up
 *                (wlan_node_find(wlan, ta, 0)); when it is unknown and the port is open
 *                (txrx_bss_port_open), cmnos slot 0x26c(16) when ad hoc power save is on and the beacon has
 *                no ATIM window, then wlan_ibss_node_setup(wlan, ta) creates it (asserts, site 0x4e0e31,
 *                when its byte +132 is 0; the byte is read before the result is tested for NULL). A node
 *                not yet set up (+208 == 0) gets its rates (ieee80211_setup_rates(wlan, node + 12, sp[12],
 *                sp[16], 15)); unless step 1 ran, when the BSS's rate set (bss + 40) has more rates than
 *                the node's, the BSS's 16 bytes are copied over and ieee80211_fix_rate(wlan, node + 12, 15);
 *                rc_node_init_lowest_mgmt_rate(wlan, node); outside PHY mode 2, for a node with +216 set
 *                and wlan + 0x1324 clear, txrx_ibss_beacon_set_cw(wlan, 1); then +208 = 1. The node's +32
 *                gets the tick (cmnos slot 0x58).
 *             5. sp + 56: a power constraint element (id 32) -> wlan_power_constraint_from_ie(wlan, ie);
 *                else the Cisco DTPC element: ccx_parse_dtpc_ie(wlan, ie), and when that is not 0xffff,
 *                ccx_apply_dtpc_power(wlan, its low byte). sp + 52 (channel switch) ->
 *                cm_csa_process_ie(wlan, ie).
 * Parameters: wlan; sp - the parsed beacon (struct scan_params); is_probe_resp - non-zero for a probe
 *             response; ta - the transmitter address (frame + 10).
 * Returns:    nothing.
 * Kind:       the assertion idiom twice; many calls; structure updates.
 */
#include "fw.h"

void ieee80211_update_bss_from_beacon(u8 *wlan, u8 *sp, u32 is_probe_resp, u8 *ta)
{
    u8 *bss = *(u8 **)(wlan + 0x1004);
    u8 *node, *ie, *tim;
    u32 timed = 0;
    u32 mode, cap;

    if (!bss)
        CONV06_ASSERT(0x4e0a01);

    /* 1. time */
    if (*(u32 *)(*(u8 **)(wlan + 0x1e0) + 60) && !is_probe_resp) {
        if (pm_adhoc_ps_enabled(wlan)) {
            if (!*(u32 *)(sp + 40))
                goto cap;
            if (!*(u16 *)(sp + 68))
                goto cap;
        }
        cmnos_memcpy(bss + 88, *(u8 **)(sp + 4), 8);
        tim = *(u8 **)(sp + 48);
        if (tim)
            *(u16 *)(bss + 38) = tim[3];
        wlan_beacon_timers_config(wlan, bss, sp);
        timed = 1;
        if (*(u32 *)(wlan + 0x18c) == 0 && pm_adhoc_ps_enabled(wlan))
            (*(int (**)())(*(u8 **)whal_table_ptr + 132))(17);
    }

cap:
    /* 2. capability */
    mode = *(u32 *)(wlan + 0x190);
    if (mode == 1 || mode == 3) {
        cap = *(u16 *)(sp + 44);
        CONV06_ORDER();
        if ((*(u16 *)(bss + 26) ^ cap) & 0x400) {
            wlan_set_short_slot(wlan, cap & 0x400);
            cap = *(u16 *)(sp + 44);
        }
        ie = *(u8 **)(sp + 64);
        if (ie)
            bss[36] = ie[0];
    } else {
        cap = *(u16 *)(sp + 44);
        CONV06_ORDER();
        if (mode == 0 && ((*(u16 *)(bss + 26) ^ cap) & 0x100)) {
            u8 f = bss[24];

            if (!(f & 0x20)) {
                bss[24] = f | 0x20;
                pm_set_my_beacon_policy(2, 1);
                cap = *(u16 *)(sp + 44);
            }
        }
    }
    /* 3. WMM parameters (the stock reads sp + 32 before it stores the capability) */
    CONV06_ORDER();
    ie = *(u8 **)(sp + 32);
    CONV06_ORDER();
    *(u16 *)(bss + 26) = (u16)cap;
    CONV06_ORDER();
    if (ie && ie[1] >= 6 && ie[6] == 1)
        ieee80211_parse_wmm_param(wlan, ie, 1, 0);

    /* 4. the IBSS peer */
    if (*(u32 *)(wlan + 0x18c) == 0) {
        pm_adhoc_beacon_notify(wlan);
        node = (u8 *)wlan_node_find(wlan, ta, 0);
        if (!node && txrx_bss_port_open(wlan)) {
            if (pm_adhoc_ps_enabled(wlan)) {
                if (!*(u32 *)(sp + 40) || !*(u16 *)(sp + 68))
                    CMNOS_CALL(0x26c)(16);
            }
            node = (u8 *)wlan_ibss_node_setup(wlan, ta);
            if (node && !node[132])     /* F-128: NULL (no free slot) is tested before the index is read */
                CONV06_ASSERT(0x4e0e31);
        }
        if (node) {
            if (!node[208]) {
                u32 rates = *(u32 *)(sp + 12);      /* the stock reads sp + 12 before sp + 16 */

                CONV06_ORDER();
                ieee80211_setup_rates(wlan, node + 12, (const u8 *)rates, (const u8 *)(*(u32 *)(sp + 16)), 15);
                if (!timed) {
                    u8 *b = *(u8 **)(wlan + 0x1004);
                    u32 nrates;

                    CONV06_ORDER();
                    nrates = node[12];
                    CONV06_ORDER();
                    if (b[40] < nrates) {
                        cmnos_memcpy(node + 12, b + 40, 16);
                        ieee80211_fix_rate(wlan, node + 12, 15);
                    }
                }
                rc_node_init_lowest_mgmt_rate(wlan, node);
                if (*(u32 *)(wlan + 0x190) != 2 && *(u32 *)(node + 216) && !*(u32 *)(wlan + 0x1324))
                    txrx_ibss_beacon_set_cw(wlan, 1);
                node[208] = 1;
            }
            *(u32 *)(node + 32) = CMNOS_CALL(0x58)();
        }
    }

    /* 5. power constraint or DTPC; channel switch */
    ie = *(u8 **)(sp + 56);
    if (ie) {
        if (ie[0] == 32) {
            wlan_power_constraint_from_ie(wlan, ie);
        } else {
            u32 p = ccx_parse_dtpc_ie(wlan, ie);

            if (p != 0xffff)
                ccx_apply_dtpc_power(wlan, p & 0xff);
        }
    }
    ie = *(u8 **)(sp + 52);
    if (ie)
        cm_csa_process_ie(wlan, ie);
}
