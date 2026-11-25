/* ccx_iapp_parse_ap_list.c - FIXED C for the stock function ccx_iapp_parse_ap_list: collects the adjacent access points of an IAPP 0x30/0 frame and passes them to roaming (fix F-065, F-205) */
/*
 * @replaces ccx_iapp_parse_ap_list 0x52cac0
 * @fix F-065 a record is added only while fewer than 20 are held (the stack array's size); further elements 0x9b are skipped like other elements
 * @fix F-205 an element 0x9b shorter than 12 bytes (too short for its BSSID at +8 and channel at +14) is skipped like other elements
 *
 * Stock:      0x52cac0 (code view 0x92cac0), 147 bytes, text/unassigned_52c000.S; the equivalent C is
 *             c\ccx_iapp_parse_ap_list.c.
 * What:       len = the low 16 bits of len_in, signed. While len >= 1: the element's id and length are the
 *             big-endian halfwords at +0 and +2 (read with halfword loads); stop when len < length+4
 *             (unsigned compare); for id 155 (0x9b, the adjacent-AP element) of length 12 or more, while fewer
 *             than 20 records are held, the record n of an 8-byte array on the stack gets bytes 6, 7 =
 *             elems[15], elems[14] (the channel, written first) and the BSSID elems+8 (6 bytes, memcpy cmnos
 *             slot 0xc0), and n += 1; then elems += length+4 and len = (len - length - 4) as a signed 16-bit
 *             number. At the end, when n != 0, ro_send_aplist_event(1, n, the array).
 * Trigger:    a stock run that copies a record from an element 0x9b of length under 12 (F-205) or copies more
 *             than 20 records (F-065): fixes\hints\ccx_iapp_parse_ap_list.py.
 * Parameters: dev - the device context (not read); elems - the first element; len_in - the bytes of
 *             elements (16 bits signed; taken as 32 bits and narrowed here).
 * Returns:    nothing.
 */
#include "fw.h"


void ccx_iapp_parse_ap_list(u8 *dev, const u8 *elems, u32 len_in)
{
    u8 list[160];
    s32 len = (s16)len_in;
    u32 n = 0;

    (void)dev;
    while (len >= 1) {
        u32 w = *(const u16 *)(elems + 2);
        u32 w0, elen, id;

        FW_ORDER();         /* both halfwords are read before the length test, +2 first */
        w0 = *(const u16 *)elems;
        FW_ORDER();
        elen = ((w & 0xff) << 8 | (w >> 8)) & 0xffff;
        if ((u32)len < elen + 4)
            break;
        id = ((w0 & 0xff) << 8 | (w0 >> 8)) & 0xffff;
        if (id == 155 && elen >= 12 && n < 20) {
            u8 *rec = list + n * 8;
            u32 c = *(const u16 *)(elems + 14);

            c = (c >> 8) | (c & 0xff) << 8;
            rec[6] = c;
            rec[7] = c >> 8;
            cmnos_memcpy(rec, elems + 8, 6);
            n++;
        }
        len = (s16)(len - elen - 4);
        elems += elen + 4;
    }
    if (n != 0)
        ro_send_aplist_event(1, n, list);
}
