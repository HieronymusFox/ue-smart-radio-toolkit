/* ieee80211_recv_action_spectrum.c - FIXED C for the stock function ieee80211_recv_action_spectrum: handles a received spectrum-management (category 0) action frame (fix F-212) */
/*
 * @replaces ieee80211_recv_action_spectrum 0x51a4f0
 * @fix F-212 a channel-switch frame that dc_report_bssinfo sent to the host (28: the receive buffer now belongs to
 *            the WMI event, freed by its completion wmi_free_data_rx_chain) returns 10, "buffers taken", as
 *            dc_beacon_rx turns the same 28 into 10; stock returned 0, so txrx_recv_handler gave the chain back to
 *            the receive ring while the host event still held it (the buffer returned twice, read by the event's
 *            DMA after the MAC may have refilled it). Needs the F-212 change in ieee80211_recv_mgmt to pass the 10 up.
 *            trigger: fixes\hints\ieee80211_recv_action_spectrum.py (the stock call of dc_report_bssinfo answered 28)
 *
 * Stock:      0x51a4f0 (code view 0x91a4f0), 154 bytes, text/unassigned_518000.S
 * What:       clears 108 bytes of a local BSS-info record (memset, cmnos 0xbc); bss = the word at wlan+0x1004.
 *             The frame is the word at +40 of the receive buffer chain+16; action = frame[24]:
 *             2 (TPC request) -> element id frame[26] must be 34 (TPC request element), then
 *             mgmt_send_tpc_report(wlan, frame[25] = dialog token), else printf("Malformed TPC request
 *             frame\n"); 3 (TPC report) -> printf("Received TPC report frame\n") only; 4 (channel switch) ->
 *             record+52 (the IE pointer) = frame+27, the 6 bytes at frame+16 (BSSID) copied to +112 of the
 *             record (memcpy, cmnos 0xc0), dc_report_bssinfo(chain, &record, 3, snr, bss, 1, 1), then
 *             cm_csa_process_ie(wlan, record+52 read back);
 *             FLAW (possible): the memset clears 108 bytes but the record reaches at least +118 (the BSSID
 *             at +112), so bytes 108..111 and past 117 hold stale stack data when dc_report_bssinfo reads
 *             the record (whether it reads them is not established here).
 *             any other -> printf("Received unknown action frame in ACTION_CATEGORY_C...").
 * Parameters: wlan; body - unused (the caller's frame+25; this function re-reads the frame from chain);
 *             chain - the receive descriptor; snr - the low 8 bits are used.
 * Returns:    0; 10 when a channel-switch frame went to the host (fixed, F-212).
 * Kind:       a switch with calls; a local record passed by address; a call with a 7th argument on the stack.
 * Checker:    4 stock instructions not executed at 500 or 5,000 trials: the mgmt_send_tpc_report call (action 2
 *             with element id 34 at frame[26]: two given bytes behind two drawn pointers, which no draw
 *             produced). The path is the C line `else mgmt_send_tpc_report(wlan, frame[25])`, read against
 *             the assembly (l8ui a11, a13, 25; call8), not exercised.
 */
#include "fw.h"

int ieee80211_recv_action_spectrum(u8 *wlan, u8 *body, u8 *chain, u32 snr)
{
    u8 rec[120];
    u8 *buf, *bss, *frame;
    u32 action;
    int r = 0;

    (void)body;
    buf = *(u8 **)(chain + 16);
    CONV07_KEEP(buf);
    bss = *(u8 **)(wlan + 0x1004);
    cmnos_memset(rec, 0, 108);
    frame = *(u8 **)(buf + 40);
    action = frame[24];
    if (action == 2) {
        if (frame[26] != 34)
            cmnos_printf(str_malformed_tpc_req);
        else
            mgmt_send_tpc_report(wlan, frame[25]);
    } else if (action == 3) {
        cmnos_printf(str_recv_tpc_report);
    } else if (action == 4) {
        *(u8 **)(rec + 52) = frame + 27;
        cmnos_memcpy(rec + 112, frame + 16, 6);
        if (dc_report_bssinfo(chain, rec, 3, (u8)snr, bss, 1, 1) == 28)
            r = 10;             /* F-212: the buffer went to the host event */
        cm_csa_process_ie(wlan, *(u8 **)(rec + 52));
    } else {
        cmnos_printf(str_unknown_spectrum_action);
    }
    return r;
}
