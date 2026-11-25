/* wmi_cmd_extension.c - FIXED C for the stock function wmi_cmd_extension: the handler of WMI command 0x2e, the extended (WMIX) commands 0x2003 to 0x2009 (fix F-010) */
/*
 * @replaces wmi_cmd_extension 0x51b8b4
 * @fix F-010 a handled WMIX command shorter than its structure (wmix.h: 0x2003 20 bytes, 0x2005 12, 0x2006 8,
 *            0x2007 8, 0x2008 12, 0x2009 12, the id included) is dropped with the stock "packet too short" log
 *            (dbglog 0x04010000) instead of reading its words past the payload (stock tests only len >= 4,
 *            0x91b8bd); the pin limit 27 is right (GPIO_LAST_REGISTER_ID = GPIO_ID_PIN(17) = 27, gpio.h)
 *            trigger: fixes\hints\wmi_cmd_extension.py (the id and the length the stock run logged)
 *
 * Stock:      0x51b8b4 (code view 0x91b8b4), 275 bytes, text/wmi.S
 * What:       A command shorter than 4 bytes is logged (dbglog 0x04010000, packet too short) and dropped.
 *             Otherwise the extended id (word 0) is logged (0x442a0000, id), wmi_cmd_params(cmd_id, buf, len)
 *             records the command, and the id selects (stock jump table wmi_ext_jump_table):
 *             0x2003 cmnos slot 0x184 (words 1..4), then slot 0x280 (its result);
 *             0x2004 slot 0x188 (), then slot 0x284 (-1, its result);
 *             0x2005 pin = word 1, asserted 0..27 (0x4e1d7d + 52, + 68): slot 0x18c (pin, word 2), then slot
 *                    0x280 (its result);
 *             0x2006 pin = word 1, asserted 0..27 (0x4e1e7d + 20, + 36): slot 0x190 (pin), then slot 0x284
 *                    (pin, its result);
 *             0x2007 slot 0x19c (word 1);
 *             0x2008 slot 0x2c4 (buf + 4);
 *             0x2009 the 8 bytes at buf + 4 copied to the stack (memcpy), slot 0x1b8 (the copy);
 *             any other id: dbglog 0x44020000 (extended command not handled), id.
 * Parameters: ctx - unused; cmd_id - 16 bits; buf - the command's words; len - its length in bytes.
 * Returns:    nothing.
 * Kind:       a switch (the stock jump table stays in the data as dead words); the assertion idiom; calls
 *             through the cmnos table. Slot 0x188 is called with a10 = 0x4e1e00, the constant the stock code
 *             loaded before its jump; the C passes the same.
 */
#include "fw.h"

void wmi_cmd_extension(void *ctx, u32 cmd_id, u32 *buf, u32 len)
{
    u32 id16 = cmd_id & 0xffff;
    u32 id;
    s32 pin;
    int r;
    u8 copy[8];

    if (len < 4) {
        dbglog0(0x04010000);
        return;
    }
    id = buf[0];
    dbglog1(0x442a0000, id);
    wmi_cmd_params(id16, (const u8 *)buf, len);
    switch (id) {
    case 0x2003: {
        u32 a, b, c;

        if (len < 20)
            goto too_short;
        a = FIXB_RD32(&buf[1]);
        b = FIXB_RD32(&buf[2]);
        c = FIXB_RD32(&buf[3]);

        r = CMNOS_CALL(0x184)(a, b, c, buf[4]);
        CMNOS_CALL(0x280)(r);
        return;
    }
    case 0x2004:
        r = CMNOS_CALL(0x188)(0x004e1e00);
        CMNOS_CALL(0x284)(-1, r);
        return;
    case 0x2005:
        if (len < 12)
            goto too_short;
        pin = (s32)buf[1];
        if (pin < 0)
            FW_ASSERT_TRAP(0x004e1d7d + 52);
        if (pin > 27)
            FW_ASSERT_TRAP(0x004e1d7d + 68);
        r = CMNOS_CALL(0x18c)(pin, buf[2]);
        CMNOS_CALL(0x280)(r);
        return;
    case 0x2006:
        if (len < 8)
            goto too_short;
        pin = (s32)buf[1];
        if (pin < 0)
            FW_ASSERT_TRAP(0x004e1e7d + 20);
        if (pin > 27)
            FW_ASSERT_TRAP(0x004e1e7d + 36);
        r = CMNOS_CALL(0x190)(pin);
        CMNOS_CALL(0x284)(pin, r);
        return;
    case 0x2007:
        if (len < 8)
            goto too_short;
        CMNOS_CALL(0x19c)(buf[1]);
        return;
    case 0x2008:
        if (len < 12)
            goto too_short;
        CMNOS_CALL(0x2c4)(buf + 1);
        return;
    case 0x2009:
        if (len < 12)
            goto too_short;
        cmnos_memcpy(copy, buf + 1, 8);
        CMNOS_CALL(0x1b8)(copy);
        return;
    default:
        dbglog1(0x44020000, id);
        return;
    }
too_short:                      /* F-010: the stock's own drop of a short command */
    dbglog0(0x04010000);
}
