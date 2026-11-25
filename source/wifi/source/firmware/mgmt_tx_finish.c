/* mgmt_tx_finish.c - FIXED C for the stock function mgmt_tx_finish: sets the queue, power-management bit and time stamp of a management frame and sends it (fix F-038) */
/*
 * @replaces mgmt_tx_finish 0x51b1f4
 * @fix F-038 the probe response's 64-bit TSF is read twice through the HAL's routine at +44 (ROM whal_get_tsf64,
 *            0x4e703c, reads the upper word 0x28050 once before the lower 0x2804c); when the two upper words
 *            differ a carry fell between the reads and the second reading is used (stock: one reading, 2^32 us
 *            low when the carry falls between its two register reads). ROM code, no override route (hal+0x02c
 *            is the ROM default in the live table at 0x501950): fixed at this image-side caller.
 * @trigger 0x91b23d
 *
 * Stock:      0x51b1f4 (code view 0x91b1f4), 159 bytes, text/mgmt.S
 * What:       W = the buffer's descriptor (buf+16): W[60] = 3 (voice queue), W+68 = node; hdr = W+76.
 *             hdr[1] (frame control flags) loses 0x10 (power management). In station mode (wlan+0x18c == 1)
 *             a probe request (subtype 0x40) or an action frame (0xd0) gets the bit back when
 *             pm_is_ps_announced(). A probe response (0x50) gets the 64-bit TSF of the HAL's routine at +44
 *             of the table in whal_table_ptr, plus 100, at hdr+24 (low word) and hdr+28 (high word, plus the
 *             carry). W[57] (frame kind) = 3 for a beacon (0x80), 4 for a probe response, else 0. hdr[4] bit 0
 *             (group address) -> W+64 |= 0x8000. txrx_send_frame(wlan, buf): 0 -> return 0; else the buffer
 *             (when not NULL) is released (txrx_tx_buf_release(wlan, buf, 0)), return -1.
 * Parameters: wlan; node - the destination node (may be NULL); buf - the frame's buffer.
 * Returns:    0 sent, -1 not.
 * Kind:       header bits; a 64-bit return value from a call through the HAL table.
 * Checker:    at 500 trials the carry of the TSF + 100 (1 instruction) was not drawn; at 5,000 trials every
 *             stock instruction ran (stock 61 of 61, EQUIVALENT).
 */
#include "fw.h"

int mgmt_tx_finish(u8 *wlan, u8 *node, u8 *buf)
{
    u8 *w = *(u8 **)(buf + 16);
    u8 *hdr;
    u32 st, b1, kind = 3;

    w[60] = 3;
    CONV07_ORDER();
    hdr = *(u8 **)(w + 76);
    CONV07_KEEP(hdr);
    *(u8 **)(w + 68) = node;
    CONV07_ORDER();
    b1 = hdr[1];
    CONV07_KEEP(b1);
    st = hdr[0] & 0xf0;
    CONV07_KEEP(st);
    hdr[1] = b1 & 0xef;
    CONV07_ORDER();
    if (*(u32 *)(wlan + 0x18c) == 1 && (st == 0x40 || st == 0xd0)) {
        if (pm_is_ps_announced())
            hdr[1] = hdr[1] | 0x10;
    }
    if (st == 0x50) {
        uint64_t (*get)() = (uint64_t (*)())*(void **)(*(u8 **)whal_table_ptr + 44);
        uint64_t tsf = get();
        uint64_t t2 = get();
        u32 lo, hi;

        if ((u32)(t2 >> 32) != (u32)(tsf >> 32))
            tsf = t2;           /* F-038: a carry fell between the first reading's two register reads */
        lo = (u32)tsf;
        hi = (u32)(tsf >> 32);
        u32 t = lo + 100;
        *(u32 *)(hdr + 24) = t;
        if (t < lo)
            hi++;
        *(u32 *)(hdr + 28) = hi;
    }
    if (st != 0x80)
        kind = st == 0x50 ? 4 : 0;
    w[57] = kind;
    CONV07_ORDER();
    if (hdr[4] & 1)
        *(u32 *)(w + 64) |= 0x8000;
    if (txrx_send_frame(wlan, buf) == 0)
        return 0;
    CONV07_OPAQUE(buf);     /* keep the NULL test after the dereference, as the stock code */
    if (buf)
        txrx_tx_buf_release(wlan, buf, 0);
    return -1;
}
