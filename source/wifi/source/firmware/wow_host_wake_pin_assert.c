/* wow_host_wake_pin_assert.c - FIXED C for the stock function wow_host_wake_pin_assert: keeps the chip awake and raises the host wake GPIO (fix F-152) */
/*
 * @replaces wow_host_wake_pin_assert 0x523884
 * @fix F-152 a pin number of 18 or more (the AR6002 has GPIO_PIN0..17, vendor gpio_reg.h) takes the routine's own
 *            "pin not configured" return before the call and the register write; stock set GPIO_OUT_W1TS bit
 *            pin & 31 (a wrong GPIO for pins 32 and up)
 * Trigger:    a configured pin of 18 or more (fixes\hints\wow_host_wake_pin_assert.py)
 *
 * Stock:      0x523884 (code view 0x923884), 57 bytes, text/unassigned_520000.S
 * What:       ctx = *wow_ctx_ptr; when the pin is configured (bytes ctx+16 and ctx+17 both nonzero): pin = u16
 *             ctx+18; cmnos slot 0xfc(0) (keeps the chip awake); GPIO_OUT_W1TS (0x13e00 + 0x204) = 1 << pin;
 *             a read of GPIO_OUT (0x13e00 + 0x200), discarded.
 * Parameters: none.
 * Returns:    nothing.
 * Kind:       MMIO with MEMW (volatile) and a call through the cmnos table. The shift uses the low 5 bits
 *             of the pin number, as SSL does.
 */
#include "fw.h"

void wow_host_wake_pin_assert(void)
{
    u8 *ctx = *(u8 **)wow_ctx_ptr;
    u32 pin;

    u32 en = ctx[16], cfg;

    FW_ORDER();                 /* both bytes read, in this order (a pointer below 0x40000 makes each an event) */
    cfg = ctx[17];
    FW_OPAQUE(cfg);
    if (en == 0 || cfg == 0)
        return;
    pin = *(u16 *)(ctx + 18);
    if (pin >= 18)
        return;
    CMNOS_CALL(0xfc)(0);
    FW_REG32(0x13e00 + 0x204) = 1u << (pin & 31);
    (void)FW_REG32(0x13e00 + 0x200);
}
