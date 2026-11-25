/* wmi_set_power_mode.c - FIXED C for the stock function wmi_set_power_mode: WMI 0x12 SET_POWER_MODE, switches between max performance and power save (fix F-013) */
/*
 * @replaces wmi_set_power_mode 0x51bcc4
 * @fix F-013 a mode byte other than REC_POWER (1) and MAX_PERF_POWER (2) is ignored, as a repeated mode is; stock
 *      (bnei a10, 2 at 0x51bcde) ran the REC branch for it and wrote wmi_saved_system_sleep to SYSTEM_SLEEP
 *      (0x51bd0e..0x51bd13: 0, the bss value, when MAX_PERF was never selected) and cached the invalid mode
 * Trigger:    the stock run stores a mode other than 1 or 2 into wmi_power_mode (fixes\hints\wmi_set_power_mode.py).
 *
 * Stock:      0x51bcc4 (code view 0x91bcc4), 100 bytes, text/wmi.S
 * What:       nothing when the mode byte equals wmi_power_mode, or is neither 1 nor 2. Mode 2 (max
 *             performance): dbglog 0x041a0000; saves the register SYSTEM_SLEEP (0x40c4 = block 0x3e00 + 0x2c4) to
 *             wmi_saved_system_sleep, writes it back with bit 0 set (sleep disabled), reads it back, then
 *             pm_enable(0). Mode 1: dbglog 0x041b0000; writes the saved value back to the register,
 *             reads it back, pm_enable(1). Then wmi_power_mode = the mode byte (read again).
 * Parameters: wmi_ctx - the WMI context (unused); power_mode_cmd - the command body (byte 0: the mode).
 * Returns:    nothing.
 * Kind:       memory-mapped register access (volatile: MEMW before each access, as the stock code).
 */
#include "fw.h"

void wmi_set_power_mode(void *wmi_ctx_p, const u8 *power_mode_cmd)
{
    u8 mode = power_mode_cmd[0];

    (void)wmi_ctx_p;
    if (*(u32 *)wmi_power_mode == mode)
        return;
    if (mode == 2) {
        u32 v;
        dbglog0(0x041a0000);
        v = FW_REG32(0x3e00 + 0x2c4);
        *(u32 *)wmi_saved_system_sleep = v;
        FW_REG32(0x3e00 + 0x2c4) = v | 1;
        (void)FW_REG32(0x3e00 + 0x2c4);
        pm_enable(0);
    } else if (mode == 1) {
        dbglog0(0x041b0000);
        FW_REG32(0x3e00 + 0x2c4) = *(u32 *)wmi_saved_system_sleep;
        (void)FW_REG32(0x3e00 + 0x2c4);
        pm_enable(1);
    } else {
        return;
    }
    *(u32 *)wmi_power_mode = power_mode_cmd[0];
}
