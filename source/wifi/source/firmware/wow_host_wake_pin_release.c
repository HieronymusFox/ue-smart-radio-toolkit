/* wow_host_wake_pin_release.c - FIXED C for the stock function wow_host_wake_pin_release: drops the host wake GPIO and lets the chip sleep again (fix F-152) */
/*
 * @replaces wow_host_wake_pin_release 0x5238c0
 * @fix F-152 a pin number of 18 or more (the AR6002 has GPIO_PIN0..17, vendor gpio_reg.h) takes the routine's own
 *            "pin not configured" return before any register access; stock cleared GPIO_OUT bit pin & 31 (a wrong
 *            GPIO for pins 32 and up)
 * Trigger:    a configured pin of 18 or more (fixes\hints\wow_host_wake_pin_release.py)
 *
 * Stock:      0x5238c0 (code view 0x9238c0), 74 bytes, text/wow.S
 * What:       ctx = *wow_ctx_ptr; when the pin is configured (bytes ctx+16 and ctx+17 both nonzero): pin = u16
 *             ctx+18; GPIO_OUT_W1TC (0x13e00 + 0x208) = 1 << pin; a read of GPIO_OUT (0x13e00 + 0x200),
 *             discarded; then cmnos slot 0xfc(1 when bit 3 of the word 0x17e00 + 0x2c0 (LOCAL_SCRATCH) is
 *             clear, else 0).
 * Parameters: none.
 * Returns:    nothing.
 * Kind:       MMIO with MEMW (volatile) and a call through the cmnos table.
 */
#include "fw.h"

void wow_host_wake_pin_release(void)
{
    u8 *ctx = *(u8 **)wow_ctx_ptr;
    u32 pin, scratch;

    u32 en = ctx[16], cfg;

    FW_ORDER();                 /* both bytes read, in this order (a pointer below 0x40000 makes each an event) */
    cfg = ctx[17];
    FW_OPAQUE(cfg);
    if (en == 0 || cfg == 0)
        return;
    pin = *(u16 *)(ctx + 18);
    if (pin >= 18)
        return;
    FW_REG32(0x13e00 + 0x208) = 1u << (pin & 31);
    (void)FW_REG32(0x13e00 + 0x200);
    scratch = FW_REG32(0x17e00 + 0x2c0);
    CMNOS_CALL(0xfc)((scratch & 8) == 0 ? 1 : 0);
}
