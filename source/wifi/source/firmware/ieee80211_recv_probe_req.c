/* ieee80211_recv_probe_req.c - FIXED C for the stock function ieee80211_recv_probe_req: answers a probe request while beaconing in an IBSS (dispatcher slot 0x40) (fix F-184, F-219) */
/*
 * @replaces ieee80211_recv_probe_req 0x519f50
 * @fix F-184 the element walk stops at an element whose length byte or body lies past the frame's end, so
 *            no element is read, remembered (SSID, rates) or matched (the 08 00 46 vendor element) from the bytes
 *            after the frame (stock tests only ie < end, 0x919f70 and 0x919fd1)
 *            trigger: fixes\hints\ieee80211_recv_probe_req.py (the stock walk replayed on the run's memory)
 * @fix F-219 a probe request with the 08 00 46 vendor element (221, length >= 4, 08 00 46 01) is answered 0, not
 *            10: 10 tells txrx_recv_handler (c\txrx_recv_handler.c:155-158) that the receive buffer was taken,
 *            and nothing takes it here (ieee80211_recv_beacon reports such a probe RESPONSE to the host
 *            itself and then answers 0), so every such frame cost one buffer of the receive ring for good
 *            (stock movi.n a2, 10; retw.n at .Lb_519fbd; shown in the rig: free count 21 -> 20, stock and
 *            v8). The frame is still not answered and not counted, as before; with 0 the handler returns
 *            the buffer to the ring. Trigger: the same hint (a whole such element reached by the walk).
 *
 * Stock:      0x519f50 (code view 0x919f50), 277 bytes, text/unassigned_518000.S
 * What:       buf = *(chain + 16), len = u16 at buf + 44, frame = *(buf + 40); bss = *(wlan + 0x1004).
 *             A group source address (frame[10] bit 0) counts wlan + 0x1094 and returns 0. Walks the elements
 *             from frame + 24 to frame + len: remembers the last SSID (0) and Supported Rates (1) element;
 *             a vendor element (221) of length >= 4 with OUI 08 00 46, type 1 makes it return 10 at
 *             once. Then: in station mode (wlan + 0x18c == 1) or when not beaconing (wlan + 0x11c0 == 0)
 *             counts wlan + 0x1094; no rates element, or no SSID element, counts wlan + 0x10a4; a rates
 *             element of 16 bytes or more, or an SSID longer than 32, counts wlan + 0x10a8; a non-empty SSID
 *             that differs from ours (length byte wlan + 0x1f0, bytes from + 0x1f1; cmnos slot 200, a memcmp)
 *             counts wlan + 0x10c0; each returns 0. Otherwise builds a probe response body
 *             (mgmt_build_beacon_body(wlan, bss, 1)) and, when it got one, sends it to the requester:
 *             mgmt_probe_add_header_and_send(wlan, body, frame + 10, bss + 148, 0x50).
 * Parameters: wlan; node - unused (its register is reused for bss); chain - the received buffer chain;
 *             a5, a6 - what ieee80211_recv_mgmt passes as 4th and 5th argument (its own 5th and 6th); never
 *             read here (the stock code overwrites both registers before any use).
 * Returns:    0 (the stock answered 10 for an 08 00 46-tagged probe request: F-219).
 * Kind:       an element walk; counters; calls.
 */
#include "fw.h"

int ieee80211_recv_probe_req(u8 *wlan, u8 *node, u8 *chain, u32 a5, u32 a6)
{
    u8 *buf, *frame, *bss, *end, *ie, *body;
    const u8 *ssid = 0, *rates = 0;
    u8 *cnt = wlan + 0xee4;
    u32 len, id, elen;

    (void)node;
    (void)a5;
    (void)a6;
    buf = *(u8 **)(chain + 16);
    CONV06_ORDER();
    len = *(u16 *)(buf + 44);
    CONV06_ORDER();
    frame = *(u8 **)(buf + 40);
    CONV06_ORDER();
    bss = *(u8 **)(wlan + 0x1004);
    CONV06_ORDER();
    ie = frame + 24;
    end = frame + len;
    if (frame[10] & 1)
        goto bad_sa;
    while (ie < end) {
        id = ie[0];
        CONV06_ORDER();
        elen = ie[1];
        CONV06_ORDER();
        if (elen + 2 > (u32)(end - ie))
            break;                  /* F-184: the element (or its length byte) runs past the end */
        if (id == 0 || id == 1 || id == 50) {
            if (id == 0)
                ssid = ie;
            else if (id == 1)
                rates = ie;
            elen = ie[1];           /* the stock reads the length again on these three */
            CONV06_ORDER();
        } else if (id == 221) {
            if (elen >= 4) {
                u32 b4, b5, b3;

                b4 = ie[4];
                CONV06_ORDER();
                b5 = ie[5];
                CONV06_ORDER();
                b3 = ie[3];
                CONV06_ORDER();
                if ((ie[2] | (b3 << 8) | (b4 << 16) | (b5 << 24)) == 0x01460008)
                    return 0;       /* F-219: nobody takes the buffer, so it is not reported as taken */
                CONV06_ORDER();
            }
        }
        ie = ie + elen + 2;
    }
    if (*(u32 *)(wlan + 0x18c) == 1)
        goto bad_sa;
    CONV06_ORDER();
    if (*(u32 *)(cnt + 0x2dc) == 0)
        goto bad_sa;
    if (!rates)
        goto no_elem;
    if (rates[1] >= 16)
        goto too_long;
    if (!ssid)
        goto no_elem;
    elen = ssid[1];
    if (elen > 32)
        goto too_long;
    if (elen != 0) {
        if (wlan[0x140 + 176] != elen)
            goto other_ssid;
        if (CMNOS_CALL(200)(ssid + 2, wlan + 0x1f1, elen))
            goto other_ssid;
    }
    body = (u8 *)mgmt_build_beacon_body(wlan, bss, 1);
    if (body)
        mgmt_probe_add_header_and_send(wlan, body, frame + 10, bss + 148, 80);
    return 0;

bad_sa:
    *(u32 *)(cnt + 0x1b0) += 1;
    return 0;
too_long:
    *(u32 *)(cnt + 0x1c4) += 1;
    return 0;
other_ssid:
    *(u32 *)(cnt + 0x1dc) += 1;
    return 0;
no_elem:
    *(u32 *)(cnt + 0x1c0) += 1;
    return 0;
}
