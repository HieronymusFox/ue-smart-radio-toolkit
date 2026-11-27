/* ccx_rm_record_beacon.c - FIXED C for the stock function ccx_rm_record_beacon: records the serving AP's beacon into one of the four CCX beacon-measurement slots (fix F-064, F-207, F-217) */
/*
 * @replaces ccx_rm_record_beacon 0x52c2c8
 * @fix F-064 when the slot of BSSID byte 5 & 3 is in use (its time stamp +0x131 not all zero) by another
 *            BSSID, the beacon goes to the slot that already holds its BSSID, else to the first free slot, and
 *            only with neither to that slot as before; stock always took the slot of the two low bits, so an
 *            AP whose BSSID shares them with an AP heard earlier replaced it while other slots stayed free
 * @fix F-207 the length byte of each element kept in the slot is cut to the bytes kept: SSID 32 (+0x13e), TIM 4
 *            (+0x160), rates 8 (+0x166), Cisco 00 40 96 01 element 6 (+0x170); stock kept the received length
 *            byte with 34, 6, 10 and 8 bytes of the element, and ccx_copy_ie later copies length + 2 bytes from
 *            the slot into the RM buffer: past the slot on the read side and past the buffer on the write side
 * @fix F-217 the TIM element is copied only when the parsed beacon has one (its pointer bcn+48 set); for a
 *            beacon without one the slot's 6 TIM bytes +0x15f..+0x164 are zero (the element absent, kept as 0 as
 *            the slot keeps its other optional fields, +0x16f and +0x177); stock copied 6 bytes from address 0
 *            (stock +0xd3, the cmnos memcpy with source 0)
 *
 * Stock:      0x52c2c8 (code view 0x92c2c8), 281 bytes, text/unassigned_52c000.S; the equivalent C is
 *             c\ccx_rm_record_beacon.c.
 * Trigger:    fixes\hints\ccx_rm_record_beacon.py: F-064, the stock's slot in use by another BSSID at entry;
 *             F-207, a length byte the stock left above its cut; F-217, the stock's TIM copy from source 0.
 * What:       hdr = the 802.11 header (word +40 of the descriptor at rxbuf+16); node = dev+0x1004 (the serving
 *             node); rm = (word dev+0x131c) + 0x1c. Only when node byte +24 has bit 0. The slot (rm + 86 * k, k
 *             as F-064 above, from BSSID byte 5 & 3 (hdr+21)) gets: +0x12d..+0x130 the local TSF's low word (WHAL
 *             +0x2c(); only a10 is kept), little-endian; +0x131 8 bytes from the pointer bcn+4 (the beacon
 *             timestamp); +0x139/+0x13a the halfword bcn+46, +0x13b/+0x13c the halfword bcn+44 (beacon interval
 *             and capability); +0x13d 34 bytes from the pointer bcn+8 (the SSID element); +0x127 the BSSID
 *             (hdr+16, 6 bytes); +0x126 the RSSI; +0x125 the PHY type ccx_phy_type_by_mode[halfword (node+8)+4 &
 *             3]; +0x165 10 bytes from bcn+12 (the rates element); +0x15f 6 bytes from bcn+48 (TIM); a channel
 *             element at +0x177: halfword bcn+0 not 0 -> bytes 3, 2, lo, hi, else +0x177 = 0; +0x16f 8 bytes from
 *             the pointer bcn+76 when it is set, else +0x16f = 0. Each element's length byte cut as F-207 above.
 *             (Copies by cmnos memcpy, slot 0xc0.)
 * Parameters: dev - the wlan device context; rxbuf - the received buffer; bcn - the parsed beacon (pointers and
 *             fields of its elements); rssi - the frame's RSSI (its low byte is stored).
 * Returns:    nothing.
 * Kind:       byte stores; memcpy through the cmnos table; an indirect call through the WHAL table.
 */
#include "fw.h"

/* F-207: the element's length byte at s cut to max */
#define RB_CUT(s, max)  do { if ((s)[0] > (max)) (s)[0] = (max); } while (0)

void ccx_rm_record_beacon(u8 *dev, u8 *rxbuf, u8 *bcn, u32 rssi)
{
    u8 *hdr, *node, *rm, *slot;
    u32 idx, tsf, w;

    hdr = *(u8 **)(rxbuf + 16);
    FW_ORDER();
    hdr = *(u8 **)(hdr + 40);
    FW_ORDER();
    node = *(u8 **)(dev + 0xf94 + 112);
    FW_ORDER();
    rm = *(u8 **)(dev + 0xf94 + 0x388) + 28;
    FW_ORDER();
    if (!(node[24] & 1))
        return;
    idx = hdr[21] & 3;
    FW_ORDER();
    /* the TSF read comes before the F-064 slot search, as the stock code has it right after the BSSID byte.
       The WHAL routine (whal_get_tsf64, ROM 0x4e703c, uint64_t (void): rom2.md) takes no argument; the stock
       makes the call with the routine in a8 (l32i.n a8, a8, 44; callx8 a8 at 0x52c2f5) and a10..a15 as the
       caller left them. A plain C call lets gcc load the routine into a10, which the emulator compares as an
       argument when a drawn WHAL table resolves +44 to a routine that takes one: the call is written here as
       the stock's, the routine in a8 and a10 not written before it */
    {
        register u32 r10 __asm__("a10");
        register int (*hal44)() __asm__("a8") = CONV24_HAL(44);

        __asm__ volatile("callx8\t%1" : "=r"(r10), "+r"(hal44) : : "a9", "a11", "a12", "a13", "a14", "a15",
                         "memory");
        tsf = r10;
    }
    slot = rm + idx * 86;
    {
        /* F-064: candidates the stock slot (j = -1), then slots 0..3: the stock slot when free or holding
           this BSSID; else a slot holding this BSSID; else the first free one; else the stock slot */
        u8 *f = 0, *s;
        s32 j;

        for (j = -1; j < 4; j++) {
            u32 k, o = 0;

            s = j < 0 ? slot : rm + j * 86;
            for (k = 0; k < 8; k++)
                o |= s[0x131 + k];
            if (o == 0) {
                if (j < 0) {
                    f = s;
                    break;
                }
                if (f == 0)
                    f = s;
                continue;
            }
            for (k = 0; k < 6; k++)
                if (s[0x127 + k] != hdr[16 + k])
                    break;
            if (k == 6) {
                f = s;
                break;
            }
        }
        if (f != 0)
            slot = f;
    }
    FW_ORDER();
    w = CONV24_W(bcn, 4);
    FW_ORDER();
    slot[0x12d] = (u8)tsf;
    FW_ORDER();
    slot[0x12e] = (u8)(tsf >> 8);
    FW_ORDER();
    slot[0x12f] = (u8)(tsf >> 16);
    FW_ORDER();
    slot[0x130] = (u8)(tsf >> 24);
    FW_ORDER();
    cmnos_memcpy(slot + 0x131, w, 8);
    {
        u32 h;

        w = CONV24_W(bcn, 8);
        FW_ORDER();
        h = *(u16 *)(bcn + 46);
        FW_ORDER();
        slot[0x139] = (u8)h;
        FW_ORDER();
        slot[0x13a] = (u8)(h >> 8);
        FW_ORDER();
        h = *(u16 *)(bcn + 44);
        FW_ORDER();
        slot[0x13b] = (u8)h;
        FW_ORDER();
        slot[0x13c] = (u8)(h >> 8);
        FW_ORDER();
        cmnos_memcpy(slot + 0x13d, w, 34);
        RB_CUT(slot + 0x13e, 32);
        FW_ORDER();
    }
    cmnos_memcpy(slot + 0x127, hdr + 16, 6);
    slot[0x126] = (u8)rssi;
    FW_ORDER();
    {
        u8 *m = *(u8 **)(node + 8);
        u32 ph;

        FW_ORDER();
        ph = ccx_phy_type_by_mode[*(u16 *)(m + 4) & 3];
        slot[0x125] = (u8)ph;
        FW_ORDER();
    }
    cmnos_memcpy(slot + 0x165, CONV24_W(bcn, 12), 10);
    RB_CUT(slot + 0x166, 8);
    FW_ORDER();
    w = CONV24_W(bcn, 48);
    if (w != 0) {
        cmnos_memcpy(slot + 0x15f, w, 6);
        RB_CUT(slot + 0x160, 4);
    } else {
        /* F-217: no TIM element in this beacon: the field kept as absent (zero), not 6 bytes from address 0 */
        slot[0x15f] = 0;
        slot[0x160] = 0;
        slot[0x161] = 0;
        slot[0x162] = 0;
        slot[0x163] = 0;
        slot[0x164] = 0;
    }
    FW_ORDER();
    {
        u32 ie = *(u16 *)(bcn + 0);

        if (ie == 0) {
            slot[0x177] = 0;
        } else {
            slot[0x179] = (u8)ie;
            FW_ORDER();
            slot[0x177] = 3;
            FW_ORDER();
            slot[0x17a] = (u8)(ie >> 8);
            FW_ORDER();
            slot[0x178] = 2;
        }
    }
    FW_ORDER();
    w = CONV24_W(bcn, 76);
    if (w != 0) {
        cmnos_memcpy(slot + 0x16f, w, 8);
        RB_CUT(slot + 0x170, 6);
        return;
    }
    slot[0x16f] = 0;
}
