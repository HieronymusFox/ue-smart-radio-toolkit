/* btcoex_null_complete_timer_cb.c - FIXED C for the stock function btcoex_null_complete_timer_cb: after a null-data frame completed, decides the next coexistence step for the active profile (fix F-172) */
/*
 * @replaces btcoex_null_complete_timer_cb 0x529b98
 * @fix F-172 the time left in the ACL WLAN slot (+156 + +172 - now) is compared signed with 4 (stock bgeui, unsigned): a callback that runs after the slot's end no longer reads the negative difference as a long time left and sends no PS-Poll into the Bluetooth slot
 * trigger: fixes\hints\btcoex_null_complete_timer_cb.py (the stock sends the PS-Poll of the ACL branch with the difference below 4 as a signed number)
 *
 * Stock:      0x529b98 (code view 0x929b98), 422 bytes, text/unassigned_528000.S
 * What:       clears bit 3 of btcoex context +216 (null frame pending). Then, by the first that holds:
 *             - bit 3 of +220: cleared; the hold count +0x21c drops by one (at 0: pm_set_powermode(1, 5), bit 8
 *               of +220 cleared, +0x110 written back to the register 0x3e00+0x2c4); +0x224 = 0; weights
 *               0xaaaaffff;
 *             - A2DP on (bit 2 of +216): +124 = +120; bit 5 of +100 -> btcoex_a2dp_release(); else bit 1 of +100
 *               -> btcoex_a2dp_window_step(); else weights 0xaaaaffff;
 *             - SCO on (bit 1 of +216): +80 = +84; bits 3 or 4 of +60 -> btcoex_sco_release(); else with +40
 *               non-zero: +12 = +16, bit 4 of +216 set, weights 0xaaaaff55 when +16 < 2 else 0xaaaaffff; with
 *               +40 zero: weights 0xaaaaff55 unless bit 9 of +60 is set, btcoex_sco_slot_check(1, &w) returns 0,
 *               bit 8 of +60 is clear and btcoex_send_pspoll(0, 1) returns 0: then +40 = 0, bit 8 of +60
 *               cleared, weights 0xffffff55;
 *             - ACL on (bit 10 of +216): +168 = +164; with bit 0 of +160 and +156 + +172 - now >= 4 (unsigned)
 *               and btcoex_send_pspoll(0, 1) returning 0, weights 0xaaaaff55, else 0xaaaaffff;
 *             - else: with the awake hold (bit 8 of +220) the hold count drops by one (at 0 as above);
 *               weights 0xaaaaffff.
 *             The weights go through the routine table (+184) with +200 and +204, then the registers
 *             0x13e22c = 0, 0x13e210 = 2.
 * Parameters: none.
 * Returns:    nothing.
 * Kind:       a timer callback; a state machine by profile.
 */
#include "fw.h"


void btcoex_null_complete_timer_cb(void)
{
    u8 *c = CONV23_BTC();
    u32 st = CONV23_LD(c, 220);
    u32 on = CONV23_LD(c, 216) & ~8u;
    u32 w;

    CONV23_ST(c, 216, on);
    if (st & 8) {
        u32 n = CONV23_LD(c, 0x21c);

        CONV23_ST(c, 220, st & ~8u);
        n--;
        CONV23_ST(c, 0x21c, n);
        if (n == 0) {
            pm_set_powermode(1, 5);
            c = CONV23_BTC();
            CONV23_ST(c, 220, CONV23_LD(c, 220) & ~0x100u);
            CONV23_WB(0x3e00 + 0x2c4, CONV23_LD(c, 0x110));
        }
        CONV23_ST(c, 0x224, 0);
        w = 0xaaaaffff;
    } else if (on & 4) {
        u32 v = CONV23_LD(c, 120);
        u32 f = CONV23_LD(c, 100);

        CONV23_ST(c, 124, v);
        if (f & 0x20) {
            btcoex_a2dp_release();
            return;
        }
        if (f & 2) {
            btcoex_a2dp_window_step();
            return;
        }
        w = 0xaaaaffff;
    } else if (on & 2) {
        u32 v = CONV23_LD(c, 84);
        u32 f60 = CONV23_LD(c, 60);

        CONV23_ST(c, 80, v);
        if (f60 & 0x18) {
            btcoex_sco_release();
            return;
        }
        if (CONV23_LD(c, 40) != 0) {
            u32 r = CONV23_LD(c, 16);

            CONV23_ST(c, 12, r);
            CONV23_ST(c, 216, on | 0x10);
            w = r < 2 ? 0xaaaaff55 : 0xaaaaffff;
        } else {
            u32 slot;

            slot = 0;
            w = 0xaaaaff55;
            if ((f60 & 0x200) && btcoex_sco_slot_check(1, (u8 *)&slot) == 0
                && !(CONV23_LD(CONV23_BTC(), 60) & 0x100) && btcoex_send_pspoll(0, 1) == 0) {
                u32 g;

                c = CONV23_BTC();
                g = CONV23_LD(c, 60);
                CONV23_ST(c, 40, 0);
                CONV23_ST(c, 60, g & ~0x100u);
                w = 0xffffff55;
            }
        }
    } else if (on & 0x400) {
        u32 now = CMNOS_CALL(0x58)(on);

        w = 0xaaaaffff;
        c = CONV23_BTC();
        {
            u32 v = CONV23_LD(c, 164);
            u32 f = CONV23_LD(c, 160);

            CONV23_ST(c, 168, v);
            if (f & 1) {
                u32 last = CONV23_LD(c, 172);
                u32 per = CONV23_LD(c, 156);

                if ((s32)(per + last - now) >= 4 && btcoex_send_pspoll(0, 1) == 0)   /* F-172: signed */
                    w = 0xaaaaff55;
            }
        }
    } else {
        if (st & 0x100) {
            u32 n = CONV23_LD(c, 0x21c) - 1;

            CONV23_ST(c, 0x21c, n);
            if (n == 0) {
                pm_set_powermode(1, 5);
                c = CONV23_BTC();
                CONV23_ST(c, 220, CONV23_LD(c, 220) & ~0x100u);
                CONV23_WB(0x3e00 + 0x2c4, CONV23_LD(c, 0x110));
            }
        }
        w = 0xaaaaffff;
    }
    c = CONV23_BTC();
    CONV23_WEIGHTS(c, w);
}
