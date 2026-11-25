/* btcoex_bt_scan_coex.c - FIXED C for the stock function btcoex_bt_scan_coex: BT inquiry or page scan started (op 2) or ended (other ops) (fix F-060) */
/*
 * @replaces btcoex_bt_scan_coex 0x52a39c
 * @fix F-060 the scan's awake reference (+0x21c) is taken only when bit 0 of +220 (scan coexistence on) was clear at entry, and given back only when it was set: a scan end with no scan start (BT state 1 recorded while WLAN was disconnected, then btcoex_wlan_state(1); a second disconnect) no longer wraps the count to 0xffffffff or drops another profile's reference, and a second start (status 1, then 3) no longer takes a reference that no end gives back
 * trigger: fixes\hints\btcoex_bt_scan_coex.py (bit 0 of the context's +220 at entry: set for a start, clear for an end)
 *
 * Stock:      0x52a39c (code view 0x92a39c), 457 bytes, text/unassigned_528000.S
 * What:       op 2 (scan start): sets bit 0 of btcoex context +220; ACL on (bit 10 of +216) ->
 *             btcoex_acl_coex_set(3, 0); btcoex_hold_cancel(); btcoex_clear_bmiss_state(); the registers
 *             0x3e00+0x280, +0x284, +0x270, +0x274 = 0 (each read back); clears bit 10 of +220; takes the awake
 *             hold (+0x21c up by one; from 0: pm_set_powermode(2, 5), bit 8 of +220, the register 0x3e00+0x2c4
 *             saved at +0x110 and written back with bit 0). Unless bit 0 of +216 is already set: sets it and,
 *             when pm_set_powermode(3, 5) returns 24, sets bit 9 of +220, the weights 0xffffff55, the registers
 *             0x13e22c = 0, 0x13e210 = 2, and prints "I w\n".
 *             Other op (scan end): clears bits 0 and 9 of +220; bit 0 of +216 set -> cleared and
 *             pm_set_powermode(4, 5); the hold count drops by one (at 0: pm_set_powermode(1, 5), bit 8 cleared,
 *             +0x110 written back to 0x3e00+0x2c4); unless bit 3 of +216 or +212: the weights 0xaaaaffff and
 *             the registers; the timer at +0x1e4 cancelled and set for 20000 ms, one shot; bit 1 (hold) of +220
 *             set.
 * Parameters: dev - not read; op - 2 for start.
 * Returns:    nothing.
 * Kind:       state; registers; timers; calls.
 */
#include "fw.h"


void btcoex_bt_scan_coex(u8 *dev, u32 op)
{
    u8 *c = CONV23_BTC();
    u32 st = CONV23_LD(c, 220);
    u32 held = st & 1;          /* F-060: this scan holds its awake reference */
    u32 on, n;

    (void)dev;
    if (op == 2) {
        on = CONV23_LD(c, 216);
        CONV23_ST(c, 220, st | 1);
        if (on & 0x400)
            btcoex_acl_coex_set(3, 0);
        btcoex_hold_cancel();
        btcoex_clear_bmiss_state();
        CONV23_WB(0x3e00 + 0x280, 0);
        CONV23_WB(0x3e00 + 0x284, 0);
        CONV23_WB(0x3e00 + 0x270, 0);
        CONV23_WB(0x3e00 + 0x274, 0);
        c = CONV23_BTC();
        st = CONV23_LD(c, 220);
        n = CONV23_LD(c, 0x21c);
        CONV23_ST(c, 220, st & ~0x400u);
        if (n == 0 && !held) {
            u32 v;

            pm_set_powermode(2, 5);
            c = CONV23_BTC();
            CONV23_ST(c, 220, CONV23_LD(c, 220) | 0x100);
            v = FW_REG32(0x3e00 + 0x2c4);
            CONV23_ST(c, 0x110, v);
            FW_REG32(0x3e00 + 0x2c4) = v | 1;
            CONV23_MEMW();
            n = CONV23_LD(c, 0x21c);
            CONV23_RAWRD(0x3e00, 0x2c4);
        }
        on = CONV23_LD(c, 216);
        CONV23_ST(c, 0x21c, n + 1 - held);     /* F-060: held, the count stays */
        if (on & 1)
            return;
        CONV23_ST(c, 216, on | 1);
        if (pm_set_powermode(3, 5) != 24)
            return;
        {
            u8 *base;
            u32 a, b, f;
            int (*fn)();

            c = CONV23_BTC();
            base = CONV23_RTBASE();
            a = CONV23_LD(c, 200);
            b = CONV23_LD(c, 204);
            f = CONV23_LD(c, 220);
            fn = CONV23_SLOT184(base);
            /* the stock reads the arguments and the routine before the store */
            CONV23_ST(c, 220, f | 0x200);
            fn(a, 0xffffff55, b);
            CONV23_REGS_AFTER_WEIGHTS();
            cmnos_printf(str_i_w);
        }
        return;
    }
    on = CONV23_LD(c, 216);
    CONV23_ST(c, 220, st & ~1u & ~0x200u);
    if (on & 1) {
        CONV23_ST(c, 216, on & ~1u);
        pm_set_powermode(4, 5);
        c = CONV23_BTC();
    }
    n = CONV23_LD(c, 0x21c) - held;        /* F-060: not held, the count stays */
    CONV23_ST(c, 0x21c, n);
    if (n == 0 && held) {
        pm_set_powermode(1, 5);
        c = CONV23_BTC();
        CONV23_ST(c, 220, CONV23_LD(c, 220) & ~0x100u);
        CONV23_WB(0x3e00 + 0x2c4, CONV23_LD(c, 0x110));
    }
    on = CONV23_LD(c, 216);
    n = CONV23_LD(c, 212);
    if (!(on & 8) && n == 0) {
        CONV23_WEIGHTS_B(c, 0xaaaaffff);
        c = CONV23_BTC();
    }
    CMNOS_CALL(0x138)(c + 0x1e4);
    c = CONV23_BTC();
    CMNOS_CALL(0x134)(c + 0x1e4, 20000, 0);
    c = CONV23_BTC();
    CONV23_ST(c, 220, CONV23_LD(c, 220) | 2);
}
