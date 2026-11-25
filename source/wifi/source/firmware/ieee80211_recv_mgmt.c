/* ieee80211_recv_mgmt.c - FIXED C for the stock function ieee80211_recv_mgmt: filters a received management frame and dispatches it to its handler by subtype (fix F-212) */
/*
 * @replaces ieee80211_recv_mgmt 0x51a5d0
 * @fix F-212 an action frame whose handler answers 10 (the buffer was taken: ieee80211_recv_action_spectrum after
 *            dc_report_bssinfo sent the frame to the host, fixed in its own file) returns 10 up the chain
 *            (ieee80211_recv_mgmt_stub, ieee80211_input_mgmt, ieee80211_input) as the beacon path does, so
 *            txrx_recv_handler keeps its hands off the chain; stock answered 0 for every action frame
 *            trigger: fixes\hints\ieee80211_recv_mgmt.py (the stock call of ath_mlme_recv_action_frame answered 10)
 *
 * Stock:      0x51a5d0 (code view 0x91a5d0), 457 bytes, text/unassigned_518000.S
 * What:       In station mode (wlan+0x18c == 1) a frame other than a beacon (0x80), probe response (0x50) or
 *             probe request (0x40) is ignored when the node is NULL, its state (node+8) is 0, or its state is
 *             4 and the current channel (co_get_cur_channel) is not the home channel (cm_get_home_channel):
 *             counter wlan+0x1094 +1, return 0. Else by subtype (compared signed):
 *             0x90 ATIM -> pm_adhoc_recv_atim(wlan, node, bit 0 of byte 4 of the frame (buf+40)), return 0;
 *             0x40 -> return ieee80211_recv_probe_req(wlan, node, chain, a5, a6);
 *             0x80 / 0x50 -> return ieee80211_recv_beacon(wlan, chain, a5, a6, 0 / 1);
 *             0xc0 deauth, 0xa0 disassoc (reason to a local), 0xd0 action (ath_mlme_recv_action_frame) ->
 *             their result; 0x10 / 0x30 assoc / reassoc response -> (*(wlan+0x1e0))+72 = chain, then
 *             ieee80211_recv_assoc_resp(wlan, node, chain, subtype == 0x30, &reason) != 0 -> 2;
 *             0xb0 auth -> ieee80211_recv_auth(wlan, node, chain, a5, a6, &reason) != 0 -> 2;
 *             any other -> counter wlan+0x10ec +1, return 0.
 *             A result of 2 means leave: ieee80211_sta_leave(wlan, node, why, frame, 1, reason) with
 *             (5, 0) for auth, (6, chain) for assoc/reassoc response, (4, 0) for deauth/disassoc, and
 *             (4, chain) with reason 0 for an action frame. These paths return 0.
 * Parameters: wlan; chain - the receive descriptor; node - the sender's node or NULL; subtype - frame control
 *             byte 0 & 0xf0; a5, a6 - passed to the probe request, beacon, auth and action handlers (a5).
 * Returns:    the probe-request or beacon handler's result, else 0.
 * Kind:       a filter and a dispatch (the stock code is a binary search on the subtype).
 */
#include "fw.h"

/* callees of other ranges: declared as fw_syms.h does (it omits any function with a C file in c/) */

int ieee80211_recv_mgmt(u8 *wlan, u8 *chain, u8 *node, s32 subtype, u32 a5, u32 a6)
{
    u8 *buf = *(u8 **)(chain + 16);
    u16 reason;
    int res;

    CONV07_KEEP(buf);
    if (subtype != 80 && subtype != 128 && subtype != 64 && *(u32 *)(wlan + 0x18c) == 1) {
        u32 state;
        if (node == 0)
            goto ignore;
        state = *(u32 *)(node + 8);
        if (state == 0)
            goto ignore;
        if (state == 4) {
            u32 cur = (u32)co_get_cur_channel();
            if (cur != (u32)cm_get_home_channel())
                goto ignore;
        }
    }
    switch (subtype) {
    case 144:
        pm_adhoc_recv_atim(wlan, node, (*(u8 **)(buf + 40))[4] & 1);
        return 0;
    case 64:
        return ieee80211_recv_probe_req(wlan, node, chain, a5, a6);
    case 128:
        return ieee80211_recv_beacon(wlan, chain, a5, a6, 0);
    case 80:
        return ieee80211_recv_beacon(wlan, chain, a5, a6, 1);
    case 192:
        res = ieee80211_recv_deauth(wlan, node, chain, &reason);
        break;
    case 160:
        res = ieee80211_recv_disassoc(wlan, node, chain, &reason);
        break;
    case 16:
    case 48:
        *(u8 **)(*(u8 **)(wlan + 0x1e0) + 72) = chain;
        res = ieee80211_recv_assoc_resp(wlan, node, chain, subtype == 48, &reason) ? 2 : 0;
        break;
    case 176:
        res = ieee80211_recv_auth(wlan, node, chain, a5, a6, &reason) ? 2 : 0;
        break;
    case 208:
        res = ath_mlme_recv_action_frame(wlan, node, chain, a5);
        if (res == 10)
            return 10;          /* F-212: the buffer was taken (sent to the host) */
        break;
    default:
        *(u32 *)(wlan + 0x10ec) += 1;
        return 0;
    }
    if (res == 2) {
        if (subtype == 176)
            ieee80211_sta_leave(wlan, node, 5, 0, 1, reason);
        else if (subtype == 16 || subtype == 48)
            ieee80211_sta_leave(wlan, node, 6, chain, 1, reason);
        else if (subtype == 192 || subtype == 160)
            ieee80211_sta_leave(wlan, node, 4, 0, 1, reason);
        else
            ieee80211_sta_leave(wlan, node, 4, chain, 1, 0);
    }
    return 0;

ignore:
    *(u32 *)(wlan + 0x1094) += 1;
    return 0;
}
