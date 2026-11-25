/* wlan_ibss_random_bssid.c - FIXED C for the stock function wlan_ibss_random_bssid (fix F-114): a random locally administered BSSID for a new IBSS */
/*
 * @replaces wlan_ibss_random_bssid 0x517240
 * @fix F-114 bytes 4 and 5 take the tick's bytes 0 and 1 (t[i & 3]) instead of the two stack bytes after the
 *            4-byte tick, which the stock code never wrote
 * @trigger 0x517240
 *            (every call: the stock loop reads the stack bytes 4 and 5 on every run)
 *
 * Stock:      0x517240 (code view 0x917240), 72 bytes, text/unassigned_514000.S
 * What:       reads the tick counter (cmnos slot 0x58) into a stack word; bssid[i] = byte i of that stack
 *             area XOR the own MAC address byte dev[0x1d4 + i], for i = 0..5; then bssid[0] = (bssid[0] & 0xfc)
 *             | 2 (unicast, locally administered).
 *             FLAW: the tick is 4 bytes but six are read: bytes 4 and 5 are whatever lies on the stack
 *             after it (kept: the C reads an 8-byte stack area whose second word it never writes).
 * Parameters: dev - the device context; bssid - receives 6 bytes.
 * Returns:    nothing.
 * Kind:       a byte loop over a stack object.
 */
#include "fw.h"

void wlan_ibss_random_bssid(u8 *dev, u8 *bssid)
{
    u32 tick[1];
    u8 *t = (u8 *)tick;
    u8 i;

    tick[0] = CMNOS_CALL(0x58)();
    for (i = 0; i < 6; i++)
        bssid[i] = t[i & 3] ^ dev[0x154 + 128 + i];
    bssid[0] = (bssid[0] & 0xfc) | 2;
}
