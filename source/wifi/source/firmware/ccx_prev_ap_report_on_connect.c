/* ccx_prev_ap_report_on_connect.c - FIXED C for the stock function ccx_prev_ap_report_on_connect: sends the adjacent-AP report for the recorded previous AP once, then marks the record set (fixes F-071, F-216) */
/*
 * @replaces ccx_prev_ap_report_on_connect 0x52cb8c
 * @fix F-071 the report is sent only when the record holds a BSSID (ccx+0x2a2..0x2a7 not all zero); stock sent
 *            it whenever the word ccx+0x29c was set, which the first call of a connection sets before any
 *            disconnect has written the record (ccx_prev_ap_record), so the second call of that connection
 *            (ieee80211_new_state at RUN with auth mode 1, then wlan_crypto_key_install_done for the pairwise
 *            key or the static WEP key) reported BSSID 00:00:00:00:00:00, channel 0, age = the tick
 * @fix F-216 the record is consumed by the first call that finds a BSSID in it: the BSSID is zeroed after the
 *            report (or without one when ccx+0x29c is 0, the record forgotten by ccx_prev_ap_forget at a final
 *            disconnect, cm_disconnect_event / cm_disconnect_timeout). Stock left the BSSID (its only writer is
 *            ccx_prev_ap_record, at a disconnect) and the flag at 1, so every later call on the same connection
 *            (wlan_crypto_key_install_done at each pairwise rekey) reported the same previous AP again with a
 *            growing age, and a forgotten record was reported by the second call of the next connection.
 *            ccx_send_adjacent_ap_report copies the record into its frame before it returns
 *
 * Stock:      0x52cb8c (code view 0x92cb8c), 25 bytes, text/unassigned_52c000.S; the equivalent C is
 *             c\ccx_prev_ap_report_on_connect.c.
 * Trigger:    F-071: the stock call of ccx_send_adjacent_ap_report with an all-zero BSSID in the record; F-216:
 *             a record holding a BSSID at entry (fixes\hints\ccx_prev_ap_report_on_connect.py).
 * What:       when the record's BSSID (ccx+0x2a2, 6 bytes) is not all zero: ccx_send_adjacent_ap_report(dev,
 *             ccx+0x29c) if the word ccx+0x29c is set, then the BSSID = 0; the word ccx+0x29c = 1 in every case.
 * Parameters: dev - the device context; ccx - the CCX context.
 * Returns:    nothing.
 * Kind:       a test and a call.
 */
#include "fw.h"

void ccx_prev_ap_report_on_connect(u8 *dev, u8 *ccx)
{
    if ((*(u16 *)(ccx + 0x2a2) | *(u32 *)(ccx + 0x2a4)) != 0) {
        if (*(u32 *)(ccx + 0x29c) != 0)
            ccx_send_adjacent_ap_report(dev, ccx + 0x29c);
        *(u16 *)(ccx + 0x2a2) = 0;          /* F-216: reported once per record */
        *(u32 *)(ccx + 0x2a4) = 0;
    }
    *(u32 *)(ccx + 0x29c) = 1;
}
