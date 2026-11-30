/* btcoex_tx_complete_cb.c - FIXED C for the stock function btcoex_tx_complete_cb: a coexistence PS-poll completed; retries it, counts failures (reconnects after 30) and re-arms the coexistence timers (fix F-177) */
/*
 * @replaces btcoex_tx_complete_cb 0x52b394
 * @fix F-177 a completion with no coexistence PS-Poll pending (+212 at 0) leaves the count at 0 instead of wrapping to 0xffffffff (after which btcoex_send_pspoll refused every PS-Poll, +212 != 0, and nothing completed to bring it back) and is no longer asserted (v10: the vendor's assertion 0x4e8461 guarded this very condition and came first, so with the hold word at 1 the chip stopped before the fix)
 * @trigger 0x92b3a7..0x92b3b5 (the stock assertion: +212 at 0)
 *
 * Stock:      0x52b394 (code view 0x92b394), 528 bytes, text/btcoex.S
 * What:       asserts a PS-poll is in flight (ctx+0xd4 != 0: the vendor's assertion at 0x4e8461, and on);
 *             ctx+0xd4 -= 1; cancels the PS-poll timer ctx+0x1f8 (cmnos 0x138). "Restart T(ms)" below means:
 *             ctx+0xd8 |= 8, the timer ctx+0x11c cancelled (0x138) and armed for ms (0x134).
 *             PS-poll for WLAN (ctx+0xdc bit 3): status 0: ctx+0x224 = 0; unless ctx+0xdc has bit 0 without
 *             bit 1, btcoex_clear_bmiss_state() and wlan_bcn_resync_request(dev); restart T(10). Status 11:
 *             the timer ctx+0x11c cancelled and armed for 0 ms. Other status: retry count ctx+0x224 < 3: += 1
 *             and btcoex_send_pspoll(0, pm_is_ps_announced()); else restart T(10).
 *             Otherwise, with no SCO, A2DP or bit 10 in ctx+0xd8: restart T(10). With one: status not 0:
 *             failure count ctx+0xe0 += 1; above 29: it is reset, printf("Coex recon\n"), WHAL +0xb8(ctx+0xc8,
 *             0xaaaaffff, ctx+0xcc), GPIO 0x13e00+0x22c = 0 and +0x210 = 2 (read back), cm_reconnect(2); else
 *             SCO: ctx+0x3c &= ~0x100, T(2); A2DP: weights 0xffffff55, T(3); bit 10: T(2). Status 0: ctx+0xe0
 *             = 0; A2DP: T(ctx+0x7c); bit 10: weights 0xffffff55, T(ctx+0xa8); SCO: ms = ctx+0x50, and weights
 *             0xffffff55 when ctx+0x3c bit 3, else ctx+0x3c |= 0x100 and weights 0xffffff55 when the antenna is
 *             SWITCH (ctx+0x100 == 3) or ctx+0x3c bit 1, else btcoex_set_default_weights(). "Weights w" is
 *             WHAL +0xb8(ctx+0xc8, w, ctx+0xcc) and the GPIO pair; T(0) arms nothing.
 * Parameters: dev - the wlan device context; txbuf - the buffer (not read); status - the completion status.
 * Returns:    nothing.
 * Kind:       a transmit-complete callback; the assertion idiom; the cmnos timers and printf; calls; an
 *             indirect call through the WHAL table; GPIO registers.
 */
#include "fw.h"


void btcoex_tx_complete_cb(u8 *dev, u8 *txbuf, u32 status)
{
    u8 *ctx = CONV24_BTC();
    u32 n = CONV24_W(ctx, 212);
    u32 v, f, cnt, ms, w;
    int (*fn)();

    (void)txbuf;
    if (n != 0)
        n--;                    /* F-177: with no PS-Poll pending the count stays 0 (no assertion, v10) */
    CONV24_W(ctx, 212) = n;
    FW_ORDER();
    CMNOS_CALL(0x138)(ctx + 0x1f8);
    ctx = CONV24_BTC();
    v = CONV24_W(ctx, 220);
    if (v & 8) {
        if (status == 0) {
            CONV24_W(ctx, 0x224) = 0;
            if (!((v & 1) && !(v & 2))) {
                btcoex_clear_bmiss_state();
                wlan_bcn_resync_request(dev);
            }
        } else if (status == 11) {
            CMNOS_CALL(0x138)(ctx + 0x11c);
            CMNOS_CALL(0x134)(CONV24_BTC() + 0x11c, 0, 0);
            return;
        } else {
            u32 r = CONV24_W(ctx, 0x224);

            if (r < 3) {
                CONV24_W(ctx, 0x224) = r + 1;
                btcoex_send_pspoll(0, pm_is_ps_announced());
                return;
            }
        }
        ms = 10;
        goto restart;
    }
    f = CONV24_W(ctx, 216);
    FW_ORDER();
    cnt = CONV24_W(ctx, 224);
    FW_ORDER();
    if (!(f & 2) && !(f & 4) && !(f & 0x400)) {
        fn = CMNOS_CALL(0x138);
        CONV24_W(ctx, 216) = f | 8;
        FW_ORDER();
        fn(ctx + 0x11c);
        CMNOS_CALL(0x134)(CONV24_BTC() + 0x11c, 10, 0);
        return;
    }
    ms = 0;
    w = 0;
    if (status != 0) {
        cnt++;
        CONV24_W(ctx, 224) = cnt;
        if (cnt > 29) {
            u8 *c2;
            u32 a, b;

            fn = CMNOS_CALL(0x104);
            CONV24_W(ctx, 224) = 0;
            FW_ORDER();
            fn(str_coex_recon);
            c2 = CONV24_BTC();
            a = CONV24_W(c2, 200);
            FW_ORDER();
            fn = CONV24_HAL(184);
            FW_ORDER();
            b = CONV24_W(c2, 204);
            FW_ORDER();
            fn(a, 0xaaaaffff, b, ctx);
            CONV24_GPIO(0x22c) = 0;
            (void)CONV24_GPIO(0x22c);
            CONV24_GPIO(0x210) = 2;
            (void)CONV24_GPIO(0x210);
            ((void (*)())cm_reconnect)(2);
            return;
        }
        if (f & 2) {
            CONV24_W(ctx, 60) = CONV24_W(ctx, 60) & 0xfffffeff;
            ms = 2;
        } else if (f & 4) {
            ms = 3;
            w = 0xffffff55;
        } else if (f & 0x400) {
            ms = 2;
        }
    } else {
        CONV24_W(ctx, 224) = 0;
        FW_ORDER();
        if (f & 4) {
            ms = CONV24_W(ctx, 124);
        } else if (f & 0x400) {
            ms = CONV24_W(ctx, 168);
            w = 0xffffff55;
        } else if (f & 2) {
            u32 s60 = CONV24_W(ctx, 60);

            FW_ORDER();
            ms = CONV24_W(ctx, 80);
            FW_ORDER();
            if (s60 & 8) {
                w = 0xffffff55;
            } else {
                u32 ant = CONV24_W(ctx, 0x100);

                FW_ORDER();
                CONV24_W(ctx, 60) = s60 | 0x100;
                if (ant == 3 || (s60 & 2))
                    w = 0xffffff55;
                else
                    btcoex_set_default_weights();
            }
        }
    }
    if (w != 0) {
        u8 *c2 = CONV24_BTC();
        u32 a, b;

        a = CONV24_W(c2, 200);
        FW_ORDER();
        fn = CONV24_HAL(184);
        FW_ORDER();
        b = CONV24_W(c2, 204);
        FW_ORDER();
        fn(a, w, b, ctx);
        CONV24_GPIO(0x22c) = 0;
        (void)CONV24_GPIO(0x22c);
        CONV24_GPIO(0x210) = 2;
        (void)CONV24_GPIO(0x210);
    }
    if (ms == 0)
        return;
restart:
    fn = CMNOS_CALL(0x138);
    ctx = CONV24_BTC();
    CONV24_W(ctx, 216) = CONV24_W(ctx, 216) | 8;
    FW_ORDER();
    fn(ctx + 0x11c);
    CMNOS_CALL(0x134)(CONV24_BTC() + 0x11c, ms, 0);
}
