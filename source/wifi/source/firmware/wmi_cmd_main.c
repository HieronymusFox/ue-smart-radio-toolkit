/* wmi_cmd_main.c - FIXED C for the stock function wmi_cmd_main: the dispatcher of the main WMI commands (29 ids) to their handlers (fix F-015, F-019) */
/*
 * @replaces wmi_cmd_main 0x51bedc
 * @fix F-015 START_SCAN (id 7) is dropped when the command is shorter than wmi_start_scan reads: len < 18 (the
 *      fields up to numChannels at +17) or len < 18 + 2 * numChannels (the channel list); the descriptor gives it
 *      minimum length 0 (data_505000.S) and stock 0x51bf1c..0x51bf26 passed any length to wmi_cmd_start_scan, which
 *      drops it (0x51c460) and wmi_start_scan reads stale bytes and up to 510 bytes of channels past the message
 * @fix F-019 SET_PMKID (id 0x1a) is dropped when the command is shorter than wmi_set_pmkid reads: len < 7 (bssid and
 *      enable), or len < 23 with enable == 1 (the 16-byte PMKID); minimum length 0 in the descriptor, and stock
 *      called wmi_set_pmkid(wlan, buf) without the length
 *      (Both drops are silent, as wmi_cmd_connect drops a connect with an SSID length over 32: 0x51ba98 bltu.)
 * Trigger:    fixes\hints\wmi_cmd_main.py (a stock call of wmi_cmd_start_scan or wmi_set_pmkid with a length
 *             shorter than the handler reads)
 *
 * Stock:      0x51bedc (code view 0x91bedc), 577 bytes, text/wmi.S
 * What:       narrows the command id to 16 bits, logs the command through wmi_cmd_params(id, buf, len),
 *             then calls the handler of the id (the stock code is a binary search of compares):
 *             0x01 wmi_cmd_connect(wmi_ctx, buf, len)     0x02 wmi_reconnect(wlan, buf)
 *             0x03 wmi_disconnect(wlan)                   0x07 wmi_cmd_start_scan(wmi_ctx, buf, len)
 *             0x08 wmi_set_scan_params(wlan, buf)         0x09 wmi_set_bss_filter(wlan, buf)
 *             0x0a wmi_set_probed_ssid(wlan, buf)         0x0d wmi_set_disc_timeout(wlan, buf)
 *             0x0e wmi_get_channel_list(wmi_ctx)          0x11 wmi_set_channel_params(wlan, buf, (u16)len)
 *             0x1a wmi_set_pmkid(wlan, buf)               0x1b pm_set_txpower_limit(buf[0], 0)
 *             0x1c wmi_get_tx_power(wlan), then cmnos slot 0x2cc with its result
 *             0x1e wmi_add_bad_ap(wlan, buf)              0x1f wmi_delete_bad_ap(wlan, buf)
 *             0x21 wmi_cmd_rssi_threshold(wmi_ctx, buf)   0x25 wmi_set_opt_mode(wlan, buf)
 *             0x29 wmi_set_roam_ctrl(wlan, buf)           0x2a wmi_get_roam_table(wmi_ctx)
 *             0x2f wmi_cmd_snr_threshold(wmi_ctx, buf)    0x33 wmi_clr_rssi_snr(wlan)
 *             0x36 wmi_set_auth_mode(wlan, buf)           0x37 wmi_set_reassoc_mode(wlan, buf)
 *             0x3d wmi_set_keepalive(wlan, buf)
 *             0x3e wmi_get_keepalive(wlan), then cmnos slot 0x2c8 with its result
 *             0xf002 wmi_set_whalparam(wlan, buf, (u16)len)   0xf007 wmi_abort_scan(wlan)
 *             0xf009 wmi_pyxis_config(wlan, buf)              0xf00a wmi_pyxis_operation(wlan, buf)
 *             any other id: the assert (the load from the unaligned address 0x4e50c1 between two MEMW;
 *             the dead loads of 0x4e4e00, 0x4e5000 are not reproduced).
 *             wlan is the first word of wmi_ctx, read after wmi_cmd_params; the ctx parameter is unused.
 * Parameters: ctx - the descriptor context (unused); cmd_id - the id (low 16 bits used); buf, len - the
 *             command body and its length.
 * Returns:    nothing.
 * Kind:       a sparse switch (the stock: a compare tree; gcc's form is its own).
 * Unreached:  0x91c060 the jump to the assert in the compare tree's node for 30: the node is entered only with an id from 28 to 30 (below 31 and above 27 by the tests before it), and the jump is what is left for an id above 30.
 */
#include "fw.h"

/* no jump table: gcc's table for ids 1..62 would take 248 bytes of the C area; the compare tree takes none */
__attribute__((optimize("no-jump-tables")))
void wmi_cmd_main(void *ctx, u32 cmd_id, const u8 *buf, u32 len)
{
    u16 id = (u16)cmd_id;
    void **w = (void **)wmi_ctx;
    void *wlan;

    (void)ctx;
    wmi_cmd_params(id, buf, len);
    wlan = *w;   /* the stock code reads it in each case; nothing writes it between (a fixed RAM word) */
    switch (id) {
    case 0x01: wmi_cmd_connect(w, buf, len); break;
    case 0x02: wmi_reconnect(wlan, buf); break;
    case 0x03: wmi_disconnect(wlan); break;
    case 0x07:
        if (len < 18 || len < 18 + 2 * (u32)buf[17])
            break;      /* F-015: shorter than WMI_START_SCAN_CMD with its channel list */
        wmi_cmd_start_scan(w, buf, len);
        break;
    case 0x08: wmi_set_scan_params(wlan, buf); break;
    case 0x09: wmi_set_bss_filter(wlan, buf); break;
    case 0x0a: wmi_set_probed_ssid(wlan, buf); break;
    case 0x0d: wmi_set_disc_timeout(wlan, buf); break;
    case 0x0e: wmi_get_channel_list(w); break;
    case 0x11: wmi_set_channel_params(wlan, buf, (u16)len); break;
    case 0x1a:
        if (len < 7 || (len < 23 && buf[6] == 1))
            break;      /* F-019: shorter than WMI_SET_PMKID_CMD (bssid, enable, and the PMKID when enabled) */
        wmi_set_pmkid(wlan, buf);
        break;
    case 0x1b: pm_set_txpower_limit(buf[0], 0); break;
    case 0x1c: CMNOS_CALL(0x2cc)(wmi_get_tx_power(wlan)); break;
    case 0x1e: wmi_add_bad_ap(wlan, buf); break;
    case 0x1f: wmi_delete_bad_ap(wlan, buf); break;
    case 0x21: wmi_cmd_rssi_threshold(w, buf); break;
    case 0x25: wmi_set_opt_mode(wlan, buf); break;
    case 0x29: wmi_set_roam_ctrl(wlan, buf); break;
    case 0x2a: wmi_get_roam_table(w); break;
    case 0x2f: wmi_cmd_snr_threshold(w, buf); break;
    case 0x33: wmi_clr_rssi_snr(wlan); break;
    case 0x36: wmi_set_auth_mode(wlan, buf); break;
    case 0x37: wmi_set_reassoc_mode(wlan, buf); break;
    case 0x3d: wmi_set_keepalive(wlan, buf); break;
    case 0x3e: CMNOS_CALL(0x2c8)(wmi_get_keepalive(wlan)); break;
    case 0xf002: wmi_set_whalparam(wlan, buf, (u16)len); break;
    case 0xf007: wmi_abort_scan(wlan); break;
    case 0xf009: wmi_pyxis_config(wlan, buf); break;
    case 0xf00a: wmi_pyxis_operation(wlan, buf); break;
    default:
        CONV08_ASSERT_FAULT(0x4e50c1);
        break;
    }
}
