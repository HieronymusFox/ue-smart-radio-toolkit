/* txrx_copy_and_clear_stats.c - FIXED C for the stock function txrx_copy_and_clear_stats: copies the 176-byte transmit/receive statistics block out and clears it (fix F-143) */
/*
 * @replaces txrx_copy_and_clear_stats 0x5215f4
 * @fix F-143 the two rate words kept across the clear (+88, +148) are saved whole (four bytes each) and written
 *            back whole in the stock store order; stock saved one byte each (l8ui 0x52166b, 0x52166e) and wrote
 *            bytes 1..3 back as zero, so -1 came back as 255 and a rate above 255 lost its upper bytes
 *            Trigger: fixes\hints\txrx_copy_and_clear_stats.py (a kept word with a non-zero upper byte).
 *
 * Stock:      0x5215f4 (code view 0x9215f4), 185 bytes, text/txrx.S
 * What:       len <= 175 -> returns 0. When not connected (cm_get_state_flags() bit 0 clear) the two rate words
 *             at txrx+88 and txrx+148 are set to -1 byte by byte (stores in the order 88, 148, 89, 90, 91, 150,
 *             151, 149). WHAL +24(&mib) reads the MAC's MIB counters into a frame record; its word 2 goes to
 *             txrx+32..35 byte by byte (tx_rts_success_cnt). memcpy(dst, txrx, 176); the low bytes of the
 *             words +88 and +148 are kept; memset(txrx, 0, 176); the two words are written back from those
 *             bytes alone (byte 0 the kept byte, bytes 1..3 zero; order 88, 148, 89, 149, 150, 90, 91, 151).
 * Parameters: wlan - unused; dst - the destination (the statistics event + 12); len - its room.
 * Returns:    176, or 0 when len is too small.
 * Kind:       byte stores into a packed structure (unaligned u32 fields), cmnos memcpy and memset.
 *             FIXED (F-143): stock kept the rates across the clear as single bytes (l8ui), so a rate above 255
 *             or the -1 marker came back as 0..255; the fix keeps the four bytes of each.
 *             The MIB record is 12 words here; the stock frame has room for at most 48 bytes and the routine's
 *             own size is not read here.
 */
#include "fw.h"

#define SB(off, v) do { ctx[off] = (u8)(v); CONV13_ORDER(); } while (0)

u32 txrx_copy_and_clear_stats(void *wlan, u8 *dst, u32 len)
{
    u8 *ctx = CONV13_TXRX();
    u32 mib[12];
    u32 v;
    u32 a, b;

    (void)wlan;
    if (len <= 175)
        return 0;
    if (!(cm_get_state_flags() & 1)) {
        SB(88, 0xff);
        SB(148, 0xff);
        SB(89, 0xff);
        SB(90, 0xff);
        SB(91, 0xff);
        SB(150, 0xff);
        SB(151, 0xff);
        SB(149, 0xff);
    }
    CONV13_HAL(24)(mib);
    v = mib[2];
    SB(32, v);
    SB(33, v >> 8);
    SB(34, v >> 16);
    SB(35, v >> 24);
    cmnos_memcpy(dst, ctx, 176);
    /* F-143: the whole words (stock: one byte each, the upper bytes written back as 0). Word loads: the context
       is word-aligned (txrx_rx_account reads its counters +92.. with l32i) */
    a = *(u32 *)(ctx + 88);
    b = *(u32 *)(ctx + 148);
    cmnos_memset(ctx, 0, 176);
    SB(88, a);
    SB(148, b);
    SB(89, a >> 8);
    SB(149, b >> 8);
    SB(150, b >> 16);
    SB(90, a >> 16);
    SB(91, a >> 24);
    SB(151, b >> 24);
    return 176;
}
