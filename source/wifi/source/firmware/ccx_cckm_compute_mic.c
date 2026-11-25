/* ccx_cckm_compute_mic.c - FIXED C for the stock function ccx_cckm_compute_mic: computes the CCKM reassociation MIC into the CCKM element (fix F-069) */
/*
 * @replaces ccx_cckm_compute_mic 0x52ca34
 * @fix F-069 the element size, the timestamp and rekey-number offsets and the hashed length are kept as full numbers (stock cut each to 8 bits: an RSN element with a length byte above 229 gave a wrong MIC)
 *
 * Stock:      0x52ca34 (code view 0x92ca34), 128 bytes, text/unassigned_52c000.S; the equivalent C is
 *             c\ccx_cckm_compute_mic.c.
 * What:       n = rsn_ie[1] + 2 (the RSN element's whole size, at most 257); in a 512-byte frame buffer:
 *             sta (6), bssid (6), the RSN element (n), the timestamp cckm_ie+6 (8, at n+12), the rekey number
 *             cckm_ie+14 (4, at n+20), each with memcpy (cmnos slot 0xc0); then the keyed hash of cmnos slot
 *             0x340 (hmac_md5: buf, n+24, the 16-byte KRK at krk_rn+8, 16, a digest buffer); the digest's
 *             first 8 bytes to cckm_ie+18 (the MIC). Everything ends below buf+281.
 * Trigger:    rsn_ie[1] >= 230 (the first length at which the stock (n+24) & 0xff wraps):
 *             fixes\hints\ccx_cckm_compute_mic.py.
 * Parameters: dev - the device context (not read); sta, bssid - 6-byte addresses; rsn_ie - the RSN element;
 *             krk_rn - ccx+4 (the rekey number, the KRK 8 bytes after it); cckm_ie - the element being written.
 * Returns:    nothing.
 */
#include "fw.h"

void ccx_cckm_compute_mic(u8 *dev, const u8 *sta, const u8 *bssid, const u8 *rsn_ie, u8 *krk_rn, u8 *cckm_ie)
{
    u8 buf[0x200];
    u8 dig[32];
    u32 n = rsn_ie[1] + 2;

    (void)dev;
    cmnos_memcpy(buf, sta, 6);
    cmnos_memcpy(buf + 6, bssid, 6);
    cmnos_memcpy(buf + 12, rsn_ie, n);
    cmnos_memcpy(buf + n + 12, cckm_ie + 6, 8);
    cmnos_memcpy(buf + n + 20, cckm_ie + 14, 4);
    CMNOS_CALL(0x340)(buf, n + 24, krk_rn + 8, 16, dig);
    cmnos_memcpy(cckm_ie + 18, dig, 8);
}
