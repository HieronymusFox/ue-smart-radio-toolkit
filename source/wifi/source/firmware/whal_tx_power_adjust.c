/* whal_tx_power_adjust.c - FIXED C for the stock function whal_tx_power_adjust: lowers the transmit gain field by the difference between the board's power and the hardware's (fix F-036) */
/*
 * @replaces whal_tx_power_adjust 0x524238
 * @fix F-036 the new 6-bit gain field (bits 4..9 of 0x2a26c) minus the difference is held to 0..63; stock
 *            subtracted diff * 16 from the masked field (0x524268 sub) and OR-ed the result into the kept bits
 *            (0x524272 or), so a difference above the field set bits 10..31 by the borrow, and a negative one
 *            (board power below the hardware's) carried into bit 10 and up
 * Trigger:    the stock result field - diff * 16 outside 0..0x3f0 (fixes\hints\whal_tx_power_adjust.py)
 *
 * Stock:      0x524238 (code view 0x924238), 71 bytes, text/whal.S
 * What:       diff = halfword whal_ram_ctx+60 (saved by whal_board_data_fixup) - the low byte of 0x29600 + 0x334
 *             (0x29934); whal_ram_ctx+64 = diff; 0x2a200 + 108 (0x2a26c): bits 4..9 = (bits 4..9) - diff * 16,
 *             the rest kept (the field is read twice; the subtraction is not masked, so a borrow reaches
 *             the bits above 9: FLAW candidate, see the notes).
 * Parameters: none.
 * Returns:    nothing.
 * Kind:       MMIO read-modify-write.
 */
#include "fw.h"

void whal_tx_power_adjust(void)
{
    u32 hw = FW_REG32(0x29600 + 0x334) & 0xff;
    u32 diff = *(u16 *)(whal_ram_ctx + 60) - hw;
    u32 f, rest;
    s32 v;

    *(u32 *)(whal_ram_ctx + 64) = diff;
    FW_ORDER();
    /* exact in 32 bits: the field is 0..0x3f0 and diff (a u16 minus a byte) -255..65535 */
    v = (s32)(FW_REG32(0x2a200 + 108) & 0x3f0) - (s32)(diff << 4);
    if (v < 0)
        v = 0;
    if (v > 0x3f0)
        v = 0x3f0;
    f = (u32)v;
    rest = FW_REG32(0x2a200 + 108) & 0xfffffc0f;
    FW_REG32(0x2a200 + 108) = f | rest;
}
