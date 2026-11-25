/* ieee80211_recv_auth_shared.c - FIXED C for the stock function ieee80211_recv_auth_shared: a shared-key authentication frame from the AP (fix F-126) */
/*
 * @replaces ieee80211_recv_auth_shared 0x519e10
 * @fix F-126 a sequence-4 frame moves the node to state 3 only while its authentication is pending (state word node+8 == 2, the test ieee80211_recv_auth_open makes); in any other state the frame is ignored with 0, the open handler's own path
 * @trigger 0x519e68 (the stock sequence-4 path: the timer cancel, then ieee80211_new_state(wlan, node, 3, 0))
 *
 * Stock:      0x519e10 (code view 0x919e10), 163 bytes, text/unassigned_518000.S
 * What:       clears an 8-byte argument block (cmnos memset) first, whatever follows. Then only in station mode
 *             (wlan + 0x18c == 1): a non-zero status counts wlan + 0x10c8 and returns -1. When ies + 1 < end
 *             and the first element runs past end ((s32)(end - ies) < ies[1] + 2) the frame is refused.
 *             challenge = ies when ies[0] is 16 (challenge text), else NULL. Sequence 2: the challenge must be
 *             there with length 128; the node's timer (node + 0xa4) is cancelled (cmnos 0x138) and the third
 *             frame is sent: ieee80211_send_mgmt(wlan, node, 0xb0, {seq + 1, challenge + 2}). Sequence 4: the
 *             timer is cancelled and the node moves to state 3 (ieee80211_new_state(wlan, node, 3, 0)). Any
 *             other sequence, a missing or wrong-sized challenge, or an overrunning element: counts
 *             wlan + 0x10fc and returns -1. Returns 0 otherwise (also in any mode other than station).
 * Parameters: wlan; node; frame - unused; ies - the first element after the fixed fields; end - the frame's
 *             end; a7, a8 - unused (a8 is the first stack argument); seq, status - the transaction sequence
 *             and status (stack arguments 2 and 3; their low 16 bits are used).
 * Returns:    0, or -1 when the frame is refused.
 * Kind:       cmnos memset and the timer slot; a local argument block passed by address. Called only from
 *             ieee80211_recv_auth, which has already refused a non-zero status, so that test never fires
 *             there. The node state is not checked here (FLAW: an unsolicited sequence-4 frame in station
 *             mode moves any node to state 3; ieee80211_recv_auth_open checks for state 2).
 */
#include "fw.h"

int ieee80211_recv_auth_shared(u8 *wlan, u8 *node, const u8 *frame, const u8 *ies, const u8 *end,
                               u32 a7, u32 a8, u32 seq_in, u32 status_in)
{
    u32 arg[2];
    u32 mode;
    u16 seq, status;
    const u8 *challenge;

    (void)frame; (void)a7; (void)a8;
    cmnos_memset(arg, 0, 8);
    mode = *(u32 *)(wlan + 0x18c);
    if (mode == 0 || mode != 1)
        return 0;
    status = (u16)status_in;
    if (status) {
        *(u32 *)(wlan + 0xee4 + 0x1e4) += 1;
        return -1;
    }
    if (ies + 1 < end) {
        if ((s32)(end - ies) < (s32)(ies[1] + 2))
            goto refuse;
    }
    seq = (u16)seq_in;
    challenge = ies[0] == 16 ? ies : 0;
    if (seq == 2) {
        if (!challenge || challenge[1] != 128)
            goto refuse;
        arg[0] = seq + 1;
        arg[1] = (u32)(challenge + 2);
    } else if (seq != 4) {
        goto refuse;
    } else if (*(u32 *)(node + 8) != 2) {   /* F-126: no shared-key exchange pending for this node */
        return 0;
    }
    /* one timer cancel for both sequences (keeps the function near its stock size) */
    CMNOS_CALL(0x138)(node + 164);
    if (seq == 2)
        ieee80211_send_mgmt(wlan, node, 176, arg);
    else
        ieee80211_new_state(wlan, node, 3, 0);
    return 0;

refuse:
    *(u32 *)(wlan + 0xee4 + 0x218) += 1;
    return -1;
}
