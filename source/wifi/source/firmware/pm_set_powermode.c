/* pm_set_powermode.c - FIXED C for the stock function pm_set_powermode: the power manager's reference counting: a module takes or releases the chip's awake state, or switches the "fake sleep" (the station tells the access point it sleeps while it stays awake) on or off (fix F-221) */
/*
 * @replaces pm_set_powermode 0x518d20
 * @fix F-221 mode 3 (fake sleep on): pm+84 = 24 ("the null frame is pending": the caller waits for its
 *            completion) only when txrx_send_null answered 0. Not sent (non-zero: 2 = no small buffer,
 *            possible since the F-029 fix returns NULL where stock stopped the chip; or a frame the
 *            transmit setup refused): pm+84 = 0, the function's own result for "no frame pending", so the
 *            caller goes on at once (co_drain_tx_complete_cb changes the channel; the Bluetooth
 *            coexistence callers skip their wait). Stock stored 24 whatever the result (0x919000 call8,
 *            0x919003 movi.n a11, 24): with no frame in flight nothing ends that wait, as the only code
 *            that takes pm+84 off 24 is the null frame's completion (pm_tx_complete_cb) and no timer runs
 *            before co_change_channel arms the dwell timer; the channel operation then held its lock
 *            until a cancel. The mode 4 null frame (0x918fbe, fake sleep off) is left as it is: nothing
 *            waits for it.
 *            trigger: fixes\hints\pm_set_powermode.py (the stock call txrx_send_null(dev, 4, 0x2000, 2)
 *            answered with a non-zero result)
 *
 * Stock:      0x518d20 (code view 0x918d20), 843 bytes, text/pm.S; the equivalent C is c\pm_set_powermode.c.
 * What:       pm = pm_ctx. Byte pm+64 (s8) counts the awake references, bytes pm+65+module (s8) count them
 *             per module; word pm+8 is the state last set; byte pm+78 says power save is on.
 *             mode 2 (take): the first reference sets pm+8 = 2 and wakes the chip: hal+200(1), or with power
 *             save on hal+200(2 when word pm+4 is 3, else 1) and, when connected (pm+16 == 1), hal+236(hal+
 *             240() | 0x200); btcoex_pm_awake_hook(). Both counts += 1.
 *             mode 1 (release): both counts -= 1; the last reference sets pm+8 = 1 and lets the chip sleep:
 *             with power save on hal+200(4), before it when connected hal+236(hal+240() & ~0x200) unless
 *             byte pm+292 is set, and hal+24(a 20-byte record) whose word 4 goes to pm+204; without power
 *             save hal+200(3); btcoex_pm_sleep_hook(). A negative count (total or the module's) logs the
 *             ten module counts (dbglog 0x8c060000, i, count) and asserts (0x4eb061).
 *             mode 3 (fake sleep on; only with power save on): the module's bit must be clear in the word
 *             pm+0x12c (the assertion 0x4eb241). Not connected: pm+8 = 3, pm+84 = 0, hal+200(2),
 *             btcoex_pm_awake_hook(). Connected and nobody has it on yet (s8 pm+76 == 0): pm_wakeup(0, 1) when
 *             word pm+12 is 3 or 4; pm+8 = 3; in state pm+4 == 2 and pm+12 != 4 a null frame with the power
 *             bit (txrx_send_null(dev, 4, 0x2000, 2)) and pm+84 = 24 (F-221: 0 when the frame was not
 *             sent), else hal+128(0x4180) and pm+84 = 0;
 *             hal+200(2); btcoex_pm_awake_hook(); pm_cancel_ps_states(). Then the bit is set, pm+76 += 1,
 *             and the result is the word pm+84.
 *             mode 4 (fake sleep off): the bit must be set (the assertion 0x4eb57d + 36); it is cleared,
 *             pm+76 -= 1; at 0: pm+84 = 0, and with awake references hal+200(1), btcoex_pm_awake_hook()
 *             and pm+8 = 2, without them hal+200(4), btcoex_pm_sleep_hook() and pm+8 = 1; connected: in state
 *             pm+4 == 2 a null frame without the power bit (txrx_send_null(dev, 4, 0, 0)), else
 *             hal+132(0x4180); pm_apsd_restart().
 *             Any other mode returns -1. Every call ends with dbglog 0x8c040000 (the two counts pm+76 and
 *             pm+64, old state << 16 | mode << 8 | module), and mode 1 without power save calls
 *             pm_check_search_opportunity().
 * Parameters: mode - 1 release, 2 take, 3 fake sleep on, 4 fake sleep off; module - the caller's number.
 * Returns:    0; the word pm+84 for mode 3; -1 for an unknown mode.
 * Kind:       counters; calls through the HAL table. The HAL routines are called with a10 only; a11..a15
 *             hold what the stock code left there (the routine's own address, counts, entry values, what
 *             the call before left), and the C passes the same (the checker draws table entries that are
 *             routines reading those registers).
 */
#include "fw.h"

#define REFRESH5() do { FIXB_REFRESH(r11); FIXB_REFRESH(r12); FIXB_REFRESH(r13); FIXB_REFRESH(r14); \
                        FIXB_REFRESH(r15); } while (0)
#define S8(p)      ((s32)(s8)FIXB_RD8(p))

int pm_set_powermode(u32 mode, u32 module)
{
    FIXB_STALE("a10", r10);
    FIXB_STALE("a13", r13);
    FIXB_STALE("a14", r14);
    FIXB_STALE("a15", r15);
    register u32 r11 __asm__("a11");
    register u32 r12 __asm__("a12");
    u8 *pm = pm_ctx;
    u32 old = FIXB_RD32(pm + 8);
    int ret = 0;
    s32 refs, mc;
    u32 bit, m12c, r, st;
    u8 *mp, *hal;
    int (*f)();
    u32 rec[5];
    u32 i;

    if (mode == 1) {
        refs = S8(pm + 64) - 1;
        mp = pm + module;
        FIXB_WR8(pm + 64, refs);
        mc = S8(mp + 65) - 1;
        FIXB_WR8(mp + 65, mc);
        r13 = (u32)refs;
        r11 = (u32)mc;
        r12 = (u32)pm;
        refs = S8(pm + 64);
        if (refs == 0) {
            u32 ps = FIXB_RD8(pm + 78);

            FIXB_WR32(pm + 8, 1);
            r14 = ps;
            if (ps != 0) {
                u32 conn = FIXB_RD32(pm + 16);

                r15 = conn;
                if (conn == 1) {
                    if (S8(pm + 52 + 240) == 0) {
                        r = (u32)FIXB_HAL(240)(r10, r11, r12, r13, r14, r15);
                        REFRESH5();
                        FIXB_HAL(236)(r & 0xfffffdff, r11, r12, r13, r14, r15);
                        REFRESH5();
                    }
                    FIXB_HAL(24)(rec, r11, r12, r13, r14, r15);
                    REFRESH5();
                    FIXB_WR32(pm + 52 + 152, rec[4]);
                }
                FIXB_HAL(200)(4, r11, r12, r13, r14, r15);
            } else {
                FIXB_HAL(200)(3, r11, r12, r13, r14, r15);
            }
            btcoex_pm_sleep_hook();
            refs = S8(pm + 64);
        }
        if (refs < 0 || (FIXB_RD8(mp + 65) & 0x80) != 0) {
            for (i = 0; i != 10; i++)
                dbglog2(0x8c060000, i, S8(pm + 65 + i));
            FW_ASSERT_TRAP(0x004eb061);
        }
    } else if (mode == 2) {
        refs = S8(pm + 64);
        if (refs == 0) {
            u32 ps;

            FIXB_WR32(pm + 8, 2);
            hal = (u8 *)FIXB_RD32(whal_table_ptr);
            ps = FIXB_RD8(pm + 78);
            f = *(int (**)())(hal + 200);
            FW_ORDER();
            if (ps != 0) {
                st = FIXB_RD32(pm + 4);
                r = (u32)f(st == 3 ? 2 : 1, f, 2, st - 3, r14, r15);
                REFRESH5();
                if (FIXB_RD32(pm + 16) == 1) {
                    r = (u32)FIXB_HAL(240)(r, r11, r12, r13, 1, r15);
                    REFRESH5();
                    FIXB_HAL(236)(r | 0x200, r11, r12, r13, r14, r15);
                }
            } else {
                f(1, f, pm, r13, r14, r15);
            }
            btcoex_pm_awake_hook();
            refs = S8(pm + 64);
        }
        FIXB_WR8(pm + 64, refs + 1);
        mp = pm + module;
        mc = S8(mp + 65);
        FIXB_WR8(mp + 65, mc + 1);
    } else if (mode == 3) {
        u32 ps = FIXB_RD8(pm + 78);

        m12c = FIXB_RD32(pm + 0x12c);
        if (ps != 0) {
            bit = 1u << (module & 31);
            if (m12c & bit) {
                r15 = 0x004eb241;
                __asm__ volatile("memw\n\tl32i\t%0, %0, 0\n\tmemw" : "+r"(r15) : : "memory");
            }
            if (FIXB_RD32(pm + 16) != 1) {
                hal = (u8 *)FIXB_RD32(whal_table_ptr);
                FIXB_WR32(pm + 8, 3);
                FIXB_WR32(pm + 84, 0);
                f = *(int (**)())(hal + 200);
                FW_ORDER();
                f(2, m12c, pm, ps, bit, r15);
                btcoex_pm_awake_hook();
                ret = (int)FIXB_RD32(pm + 84);
                refs = S8(pm + 76);
                m12c = FIXB_RD32(pm + 0x12c);
                FIXB_WR32(pm + 0x12c, bit | m12c);
                FIXB_WR8(pm + 76, refs + 1);
            } else {
                refs = S8(pm + 76);
                if (refs == 0) {
                    u32 s12 = FIXB_RD32(pm + 12);
                    u32 v84;

                    r11 = 1;
                    r13 = s12 - 4;
                    r12 = (u32)pm;
                    if (s12 - 3 < 2) {
                        pm_wakeup(0, 1);
                        FIXB_REFRESH(r11);
                        FIXB_REFRESH(r13);
                        FIXB_REFRESH(r15);
                        r12 = (u32)pm;
                    }
                    st = FIXB_RD32(pm + 4);
                    FIXB_WR32(pm + 8, 3);
                    if (st == 2 && s12 != 4) {
                        /* F-221: wait for the null frame (24) only when it went out; not sent: no frame in
                           flight, nothing to wait for (the result is tested at once, so that nothing more
                           than the stock code keeps is live across the registers read below) */
                        if (txrx_send_null(*(u8 **)pm, 4, 0x2000, 2) == 0) {
                            REFRESH5();
                            v84 = 24;
                        } else {
                            REFRESH5();
                            v84 = 0;
                        }
                    } else {
                        FIXB_HAL(128)(0x4180, r11, r12, r13, st, r15);
                        REFRESH5();
                        v84 = 0;
                    }
                    f = FIXB_HAL(200);
                    FW_ORDER();
                    FIXB_WR32(pm + 84, v84);
                    f(2, v84, r12, r13, r14, r15);
                    btcoex_pm_awake_hook();
                    pm_cancel_ps_states();
                    refs = S8(pm + 76);
                    m12c = FIXB_RD32(pm + 0x12c);
                }
                ret = (int)FIXB_RD32(pm + 84);
                FIXB_WR8(pm + 76, refs + 1);
                FIXB_WR32(pm + 0x12c, bit | m12c);
            }
        }
    } else if (mode == 4) {
        u32 ps = FIXB_RD8(pm + 78);

        m12c = FIXB_RD32(pm + 0x12c);
        if (ps != 0) {
            u32 state = 1;

            bit = 1u << (module & 31);
            if ((bit & m12c) == 0)
                FW_ASSERT_TRAP(0x004eb57d + 36);
            refs = S8(pm + 76);
            m12c &= ~bit;
            FIXB_WR32(pm + 0x12c, m12c);
            refs = (s8)(refs - 1);
            FIXB_WR8(pm + 76, refs);
            if (refs == 0) {
                s32 awake;

                FIXB_WR32(pm + 84, 0);
                hal = (u8 *)FIXB_RD32(whal_table_ptr);
                awake = S8(pm + 64);
                f = *(int (**)())(hal + 200);
                FW_ORDER();
                if (awake != 0) {
                    f(1, f, pm, m12c, -1, awake);
                    btcoex_pm_awake_hook();
                    state = 2;
                } else {
                    f(4, f, pm, m12c, -1, awake);
                    btcoex_pm_sleep_hook();
                }
                FIXB_REFRESH(r11);
                FIXB_REFRESH(r15);
                r = FIXB_RD32(pm + 16);
                FIXB_WR32(pm + 8, state);
                if (r == 1) {
                    st = FIXB_RD32(pm + 4);
                    if (st == 2)
                        txrx_send_null(*(u8 **)pm, 4, 0, 0);
                    else
                        FIXB_HAL(132)(0x4180, r11, 0, pm, st - 2, r15);
                    pm_apsd_restart();
                }
            }
        }
    } else {
        ret = -1;
    }
    {
        s32 fake = S8(pm + 52 + 24);
        int (*log2)() = CMNOS_CALL(0x1b0);
        s32 awake;

        FW_ORDER();
        awake = S8(pm + 52 + 12);
        log2(0x8c040000, (u32)fake | ((u32)awake << 16), module | (old << 16) | (mode << 8));
    }
    if (mode == 1 && FIXB_RD8(pm + 52 + 26) == 0)
        pm_check_search_opportunity();
    return ret;
}
