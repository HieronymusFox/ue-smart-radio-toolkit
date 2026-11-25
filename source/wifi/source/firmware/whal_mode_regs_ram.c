/* whal_mode_regs_ram.c - FIXED C for the stock function whal_mode_regs_ram: the RAM replacement of hal slot 0x06c, the ROM mode-register routine then the board data's transmit gain, power tables and band bits (fix F-041) */
/*
 * @replaces whal_mode_regs_ram 0x524280
 * @fix F-041 the running sum written into bits 12..18 of the 22 power-table registers 0x2a300..0x2a354 is held at
 *            127, the field's largest value; stock masked sum << 12 with 0x7f000, so a sum above 127 was written
 *            as sum - 128 (the table falls back near 0 and stops rising from that entry on)
 * Trigger:    a running sum above 127 while the table is written (fixes\hints\whal_mode_regs_ram.py)
 *
 * Stock:      0x524280 (code view 0x924280), 284 bytes, text/whal.S
 * What:       is2g = chan_rec+3 (the band) is 1, 2 or 3; bd = the board-data band record: word 0 of word
 *             +0x19c of the HAL context (whal_ram_ctx+0), + 172 + 64 * is2g. The ROM routine saved at
 *             whal_ram_ctx+4 (hal, chan_rec, full). bd+41 non-zero: 0x2a274 bits 19..24 = bd+41 (init tx gain).
 *             full != 0: 0x1c04c bits 0..1 = bd+40 bits 0..1; when whal_ram_ctx+56 bit 3 is set, the 22 words
 *             0x2a300, 0x2a304, .. 0x2a354 get in bits 12..18 a running sum that starts at bd+42 and adds
 *             the low then the high nibble of each of the 11 bytes bd+43..bd+53 (the power table); when
 *             whal_ram_ctx+56 bit 4 is clear, 0x2a208 bit 13 is cleared. Last, is2g and bd+38 zero: 0x299dc
 *             bit 4 is set.
 * Parameters: hal - passed through; chan_rec - the channel record; full - non-zero for the full set.
 * Returns:    nothing.
 * Kind:       an indirect call through the saved pointer; MMIO read-modify-write in a loop.
 */
#include "fw.h"

void whal_mode_regs_ram(void *hal, const u8 *chan_rec, int full)
{
    u8 band = chan_rec[3];
    u32 is2g = (band == 1 || band == 3 || band == 2);
    u8 *bd = **(u8 ***)(*(u8 **)whal_ram_ctx + 0x19c) + is2g * 64 + 172;
    u8 g;

    (*(int (**)())(whal_ram_ctx + 4))(hal, chan_rec, full);
    g = bd[41];
    if (g != 0) {
        FW_REG32(0x2a200 + 116) = (FW_REG32(0x2a200 + 116) & 0xfe07ffff) | (((u32)g << 19) & 0x01f80000);
    }
    if (full != 0) {
        u32 fl, sum;

        {
            u32 b40, v;

            /* the stock code: MEMW, the board byte, the register read with no MEMW of its own, MEMW,
               the write (the board record may lie in the register space in a draw: its read is an event) */
            __asm__ volatile("memw" : : : "memory");
            b40 = bd[40] & 3;
            FW_ORDER();
            v = *(u32 *)(0x1be00 + 0x24c);
            FW_ORDER();
            FW_REG32(0x1be00 + 0x24c) = (v & ~3u) | b40;
        }
        FW_ORDER();
        fl = *(u32 *)(whal_ram_ctx + 56);
        sum = bd[42];               /* read whether or not the table is written, as the stock does */
        FW_ORDER();
        if (fl & 8) {
            int i;

            for (i = 0; i < 11; i++) {
                volatile u32 *r1 = (volatile u32 *)(0x2a300 + 8 * i);
                volatile u32 *r2 = (volatile u32 *)(0x2a304 + 8 * i);
                u32 v;

                FW_ORDER();
                sum += bd[43 + i] & 0xf;
                v = *r1;
                *r1 = (v & 0xfff80fff) | ((sum > 127 ? 127 : sum) << 12);
                FW_ORDER();
                sum += (bd[43 + i] >> 4) & 0xf;
                v = *r2;
                *r2 = (v & 0xfff80fff) | ((sum > 127 ? 127 : sum) << 12);
            }
            FW_ORDER();
            fl = *(u32 *)(whal_ram_ctx + 56);
        }
        if (!(fl & 0x10))
            FW_REG32(0x2a200 + 8) = FW_REG32(0x2a200 + 8) & 0xffffdfff;
    }
    FW_ORDER();
    if (is2g && bd[38] == 0)
        FW_REG32(0x29600 + 0x3dc) = FW_REG32(0x29600 + 0x3dc) | 16;
}
