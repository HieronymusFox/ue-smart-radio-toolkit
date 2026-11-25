/* ieee80211_recv_auth.c - FIXED C for the stock function ieee80211_recv_auth: an authentication frame received (dispatcher slot 0xb0) (fix F-183) */
/*
 * @replaces ieee80211_recv_auth 0x51a068
 * @fix F-183 a frame with a body under 6 bytes is counted (wlan+0x10ac, rx_elem_toosmall) and dropped
 *            (return 0) instead of returning -1, which ieee80211_recv_mgmt took as "leave" and passed on with
 *            a reason halfword nothing had written (stock 0x91a087 movi a2, -1 from 0x91a07a)
 * @trigger 0x91a07d
 *
 * Stock:      0x51a068 (code view 0x91a068), 149 bytes, text/unassigned_518000.S
 * What:       buf = *(chain + 16), frame = *(buf + 40), len = u16 at buf + 44, end = frame + len. A body
 *             shorter than 6 bytes ((s32)(len - 24) < 6) counts wlan + 0x10ac and returns -1. Reads the
 *             algorithm (frame + 24), sequence (+26) and status (+28); the status goes to *status_out
 *             (16 bits). A non-zero status counts wlan + 0x10c8; a node with bit 7 of its u16 flags at +36
 *             counts wlan + 0x10cc; an algorithm other than the profile's (the byte at *(wlan + 0x1e0) + 56)
 *             counts wlan + 0x10c4; each returns -1. Algorithm 1 (shared key) -> ieee80211_recv_auth_shared
 *             (wlan, node, frame, frame + 30, end, a4, a5, seq, status); else -> ieee80211_recv_auth_open
 *             (wlan, node, frame, a4, a5, seq, status). Returns what the handler returns.
 * Parameters: wlan; node; chain - the received buffer chain; a4, a5 - passed through; status_out - receives
 *             the frame's status code.
 * Returns:    -1 when refused, else the handler's result.
 * Kind:       counters; calls with stack arguments. The status passed on is always 0 (a non-zero one was
 *             refused here), so the status tests of both handlers never fire from this caller.
 */
#include "fw.h"

int ieee80211_recv_auth(u8 *wlan, u8 *node, u8 *chain, u32 a4, u32 a5, u16 *status_out)
{
    u8 *buf, *frame, *end;
    u8 *cnt = wlan + 0xec0;
    u32 len, alg, seq, status;

    buf = *(u8 **)(chain + 16);
    CONV06_ORDER();
    len = *(u16 *)(buf + 44);
    CONV06_ORDER();
    frame = *(u8 **)(buf + 40);
    CONV06_USE(frame);                   /* the stock reads it before the length test */
    CONV06_ORDER();
    end = frame + len;

    if ((s32)(len - 24) < 6) {
        *(u32 *)(cnt + 0x1ec) += 1;
        return 0;                       /* F-183: dropped, as a short frame; no leave */
    }
    seq = *(u16 *)(frame + 26);
    CONV06_ORDER();
    alg = *(u16 *)(frame + 24);
    CONV06_ORDER();
    status = *(u16 *)(frame + 28);
    *status_out = (u16)status;
    if (status) {
        *(u32 *)(cnt + 0x208) += 1;
        return -1;
    }
    if (*(u16 *)(node + 36) & 0x80) {
        *(u32 *)(cnt + 0x20c) += 1;
        return -1;
    }
    if (*(u8 *)(*(u8 **)(wlan + 0x1e0) + 56) != alg) {
        *(u32 *)(cnt + 0x204) += 1;
        return -1;
    }
    if (alg == 1)
        return ieee80211_recv_auth_shared(wlan, node, frame, frame + 30, end, a4, a5, seq, status);
    return ieee80211_recv_auth_open(wlan, node, frame, a4, a5, seq, status);
}
