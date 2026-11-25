/* txrx_park_eapol_msg4.c - FIXED C for the stock function txrx_park_eapol_msg4: holds back the host's EAPOL-Key message 4 of the 4-way handshake (fix F-110, F-111) */
/*
 * @replaces txrx_park_eapol_msg4 0x515ce4
 * @fix F-110 an older parked buffer goes back with the endpoint byte of its own descriptor ((old+16)->+56), as
 *      wlan_crypto_leave_cleanup and the hold-queue flushes return a buffer; stock passed desc[56] of the new buffer
 * @trigger 0x515d3b
 * @fix F-111 a frame shorter than 121 bytes (the header's length, u16 desc+74, set by txrx_data_from_host, which
 *      checks only >= 14) is not parked: the tests read up to frame +120 (key data length), so a shorter frame
 *      was classified as message 4 on stale buffer bytes and held back; it now goes on as any other frame
 * Trigger:    F-111: fixes\hints\txrx_park_eapol_msg4.py (the stock run parks, returns 28, a frame shorter than 121)
 *
 * Stock:      0x515ce4 (code view 0x915ce4), 110 bytes, text/txrx.S
 * What:       only when the word at dev+0x21c is 2 or 3 (the authentication modes the naming pass calls 2, 3:
 *             WPA-PSK/WPA2-PSK [inferred]). desc = the word at buf+16, frame = the word at desc+76. Parks the
 *             frame when it is an EAPOL-Key frame of an 802.11 data header: ethertype u16 at +20 == 0x8e88
 *             (bytes 88 8e), packet type +23 == 3 (Key), descriptor +26 == 254 (WPA), key information (big
 *             endian +27,+28) with bit 3 (pairwise) set and bit 10 (secure) clear, key data length (big
 *             endian +119,+120) 0: that is message 4 (message 2 carries the RSN element as key data, message 3
 *             is sent by the AP) [inferred from 802.11i]. An older parked buffer (the word at
 *             crypto+0x694, crypto = the word at dev+0x1ec) goes back first by txrx_host_buf_return(old,
 *             desc[56]); then crypto+0x694 = buf (crypto re-read) and returns 28. Otherwise returns 0.
 * Parameters: dev - the device context; buf - the host's transmit buffer.
 * Returns:    28 when parked (the caller txrx_data_from_host then stops), else 0.
 * Kind:       frame classification by byte tests.
 * Coverage:   fn_equiv.py's random draws never hold an EAPOL frame, so they stop at the ethertype test:
 *             stock 12 of 39 instructions (500 trials; 13 of 39 at 20,000). Not executed by them: everything
 *             from the packet-type test (stock 0x915d01 bnei a13, 3) to the end - the descriptor, key
 *             information and key data length tests, the return of an older parked buffer, the store and
 *             return 28. A supplementary run of the same checker with an EAPOL-Key frame planted in RAM
 *             (2,000 trials) executed stock 39 of 39 and C 44 of 44,
 *             EQUIVALENT, and rejected a variant testing bit 11 instead of bit 10, which the standard run
 *             passed (notes conv_conv02.md).
 */
#include "fw.h"

int txrx_park_eapol_msg4(u8 *dev, u8 *buf)
{
    u8 *desc, *f, *old;
    u32 et, pt, ki, kdl;

    /* CONV02_ORDER keeps the reads in the stock order (the checker sees reads below 0x40000) */
    if (*(u32 *)(dev + 0x21c) - 2 >= 2)
        return 0;
    desc = *(u8 **)(buf + 16);
    CONV02_ORDER();
    f = *(u8 **)(desc + 76);
    CONV02_ORDER();
    et = *(u16 *)(f + 20);
    CONV02_ORDER();
    pt = f[23];
    CONV02_ORDER();
    if (et != 0x8e88 || pt != 3 || f[26] != 254)
        return 0;
    ki = f[27];
    CONV02_ORDER();
    ki = ki << 8 | f[28];
    if (!(ki & 8))
        return 0;
    kdl = f[119];
    CONV02_ORDER();
    kdl = (u16)(kdl << 8 | f[120]);
    if (kdl != 0)
        return 0;
    if (ki & 0x400)
        return 0;
    if (*(u16 *)(desc + 74) < 121)
        return 0;       /* F-111: shorter than an EAPOL-Key frame (key data length at +119..+120): not message 4 */
    old =*(u8 **)(*(u8 **)(dev + 0x1ec) + 0x694);
    if (old)
        txrx_host_buf_return(old, (*(u8 **)(old + 16))[56]);
    *(u8 **)(*(u8 **)(dev + 0x1ec) + 0x694) = buf;
    return 28;
}
