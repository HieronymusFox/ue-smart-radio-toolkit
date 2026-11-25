/* wow_host_wake_pin_init.c - FIXED C for the stock function wow_host_wake_pin_init: configures the host wake GPIO as an output (fix F-152) */
/*
 * @replaces wow_host_wake_pin_init 0x523838
 * @fix F-152 a pin number of 18 or more (the AR6002 has GPIO_PIN0..17, vendor gpio_reg.h) takes the routine's own
 *            "pin not configured" return before any register access; stock wrote 0x800 to (pin * 4 + 40) | 0x14000
 *            (SDIO_PIN 0x14070 for pin 18, then CLK_REQ_PIN, SIGMA_DELTA, DEBUG_CONTROL ...) and enabled bit pin & 31
 * Trigger:    a configured pin of 18 or more (fixes\hints\wow_host_wake_pin_init.py)
 *
 * Stock:      0x523838 (code view 0x923838), 76 bytes, text/unassigned_520000.S
 * What:       ctx = *wow_ctx_ptr; when the pin is configured (bytes ctx+16 and ctx+17 both nonzero): pin = u16
 *             ctx+18; reg = (pin * 4 + 40) | 0x14000 (GPIO_PIN<n>, an OR, not an add); a read of reg
 *             (discarded), reg = 0x800, a read of reg (discarded); GPIO_ENABLE_W1TS (0x13e00 + 0x210) =
 *             1 << pin; a read of GPIO_ENABLE (0x13e00 + 0x20c), discarded.
 * Parameters: none.
 * Returns:    nothing.
 * Kind:       MMIO with MEMW (volatile).
 */
#include "fw.h"

void wow_host_wake_pin_init(void)
{
    u8 *ctx = *(u8 **)wow_ctx_ptr;
    u32 pin;
    volatile u32 *reg;

    u32 en = ctx[16], cfg;

    FW_ORDER();                 /* both bytes read, in this order (a pointer below 0x40000 makes each an event) */
    cfg = ctx[17];
    FW_OPAQUE(cfg);
    if (en == 0 || cfg == 0)
        return;
    pin = *(u16 *)(ctx + 18);
    if (pin >= 18)
        return;
    reg = (volatile u32 *)((pin * 4 + 40) | 0x14000);
    (void)*reg;
    *reg = 0x800;
    (void)*reg;
    FW_REG32(0x13e00 + 0x210) = 1u << (pin & 31);
    (void)FW_REG32(0x13e00 + 0x20c);
}
