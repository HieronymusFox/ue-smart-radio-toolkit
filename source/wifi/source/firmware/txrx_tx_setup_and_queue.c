/* txrx_tx_setup_and_queue.c - FIXED C for the stock function txrx_tx_setup_and_queue: prepares one frame for the hardware (wake, encryption, tries and rate, protection, the descriptor) and links it to its transmit queue (fix F-032, F-185, F-187) */
/*
 * @replaces txrx_tx_setup_and_queue 0x52077c
 * @fix F-032 a frame with flag 0x40 clears option 0x80 (AND 0xffffff7f, as the IBSS branch does); stock OR-ed the
 *            constant in (0x5209b0/0x5209b3) and set every other option bit, RTS and CTS-to-self together
 * @trigger 0x5209a9..0x5209bb
 * @fix F-185 the frame is refused (-1, the function's own encapsulation-failure return) in place of the encryption
 *            assertion 0x4e717d + 4 (no node or no BSS; dropped, v10), and an IBSS unicast frame with no node is refused
 *            before its halfword +210 is read; stock went on and read node+133, node+136 or bss+96 of a null
 *            pointer, or node+210 (0x520b98)
 * @trigger 0x520831..0x52083f
 * @fix F-187 the frame is refused (-1) in place of each of the other three assertions (dropped, v10): 0x4e757d + 20
 *            (no rate table and no tries), 0x4e7861 (ac above 4 or its queue not set up) and 0x4e787d + 52 (queue
 *            0 not set up); stock went on with a null rate table or a queue record read past the five queue
 *            words
 * @trigger 0x520904..0x520912 0x520988..0x520993 0x520b69..0x520b74
 *          (and fixes\hints\txrx_tx_setup_and_queue.py: the IBSS read of node+210 with node 0)
 *
 * Stock:      0x52077c (code view 0x92077c), 1067 bytes, text/txrx.S
 * What:       W = the buffer's header (buf word +16), node = W word +68, group = W word +64 & 0x8000; a QoS
 *             peer is a node with bit 1 in its halfword +36.
 *             1. hal+196() (its result is kept), hal+200(1), hal+40(): the last result >> 10 goes to halfword
 *                W+58 (a time stamp in TU).
 *             2. The frame length = halfword W+74 minus the pad of the 802.11 header (ieee80211_hdr_len_table
 *                by the type and subtype of the first header byte at W word +76, & 3).
 *             3. Bit 4 of W+64 (encrypt): the assertion 0x4e717d + 4 without a node or a current BSS
 *                (wlan+0x1004); the key index is the BSS's byte +96 for a group frame (the sixth argument
 *                then 16) or the node's byte +133 (the sixth argument W byte +60);
 *                wlan_crypto_encap(wlan, node, W, node word +136, wlan word +0x220, that argument,
 *                txrx+152): 0 returns -1, else the result is added to the length. Not encrypted: the key
 *                index is -1.
 *             4. Short preamble: only when wlan byte +0x1340 is 0, there is a node, and the BSS has bit 5
 *                in its halfword +26 and not bit 2 in its byte +36.
 *             5. rc_tries_and_options(wlan, buf, &tries, R, &options, group) with options = 1 and R = node+40
 *                or 0; rc_select_rate(wlan, buf, short preamble, R, &code, &table, &index, group, &mask);
 *                the assertion 0x4e757d + 20 when both the table and the tries are 0.
 *             6. The queue. IBSS (wlan+0x18c == 0): a frame with bit 0 of W+64 goes to the queue record
 *                txrx+0x380; when its type byte W+57 is 4 the tries are 1, option 0x80 is cleared and bit 7
 *                of W+64 set, and bit 5 too inside the ATIM window with power save on. With bit 2 or 3 of
 *                W+64: power save off -> record +0x384 (index 1); on -> record +0x380 for a group frame or
 *                +0x380 + 4 * (node halfword +210 >> 2 & 7). Otherwise (station): ac = W byte +60; for a
 *                peer without QoS and ac != 4 the record +0x380 (assertion 0x4e787d + 52 when queue 0 is
 *                not set up), else +0x380 + 4 * ac (assertion 0x4e7861 when ac > 4 or its queue is not set
 *                up). Bit 6 of W+64: record +0x38c, tries 5, options |= 0xffffff7f.
 *             7. RTS: when the threshold (halfword txrx+0x9a4) is not 0 and below the length + 4, option 4
 *                and the protection rate = byte +62 of the rate table. Word +36 of the descriptor call =
 *                (halfword txrx+0x69c + 6 * index != 0 and byte txrx+0x948 == 1), cleared when the BSS has
 *                bit 1 in byte +36 and wlan+0x190 is not 3. In that same case, when the chosen rate's word
 *                +52 (56-byte records) is 1 and options 2 and 4 are clear: option 8 and the protection rate
 *                = rc_protection_rate_code(table) (CTS-to-self). Without option 2 and with neither bit 1 nor
 *                bit 11 in W+64: option 0x200.
 *             8. hal+0x174(W, length + 4, halfword W+74, byte W+57, 50, code, tries, key index, 0, options,
 *                short preamble, R byte +42 or 0, table, protection rate, mask, the word of 7); the
 *                descriptor's first 8 bytes rebuilt (0, 0, 0, 0 and the data pointer W+76, byte by byte);
 *                txrx_txq_link_and_start(wlan, buf, the queue record); hal+200(the result of hal+196);
 *                txrx_tx_count_queued(wlan, buf, group, length + 4, QoS peer).
 * Parameters: wlan; buf - the transmit buffer.
 * Returns:    0, or -1 when the encapsulation failed (the frame is not queued).
 * Kind:       long, branching; four assertions that do not stop; calls through the HAL table. The routines
 *             at hal+196, +200 and +40 are called with registers the stock code did not set (a12..a15 as
 *             the function was entered or as the node test left them, then what the call before left) and
 *             the C passes the same. The locals are one array at the stock frame's offsets (sp+48..sp+127;
 *             the ten outgoing argument words are sp+0..sp+39 in both), because the rate routines get
 *             addresses inside it.
 *             FIXED (F-032): bit 6 of W+64 now clears option 0x80 (stock OR-ed 0xffffff7f in).
 *             FIXED (F-185, F-187): after each of the four assertions, and for an IBSS unicast frame with no
 *             node, the frame is refused with -1 as at an encapsulation failure (like that return, it leaves
 *             the power mode set by hal+200(1)).
 */
#include "fw.h"


#define L(off)      fr[((off) - 48) / 4]            /* the stock frame word sp+off */
#define LB(off)     (((u8 *)fr)[(off) - 48])        /* the stock frame byte sp+off */
/* the address of a low-RAM word loaded anew at each use, as the stock code does (its L32R): given the address
   as a C constant, gcc keeps it in a register that outlives the calls and spills the buffer and the node into
   frame words the stock frame does not have. The assembler makes the literal */
#define LOWRAM(sym) ({ u8 **low_t_; __asm__ volatile("movi\t%0, " #sym : "=r"(low_t_)); FW_ORDER(); *low_t_; })
#define TXRX()      LOWRAM(txrx_ctx_ptr)
#define HAL(off)    (*(int (**)())(LOWRAM(whal_table_ptr) + (off)))

int txrx_tx_setup_and_queue(u8 *wlan, u8 *buf)
{
    /* fr: the stock frame's locals sp+48..sp+127 at the same offsets: +48 the tries (byte), +52 the options,
       +56 the rate table, +60 the rate code (byte), +61 the rate index (byte), +62 the mask (halfword), +64
       W+64 & 0x802, +68 txrx+152, +72 the key index byte, +76 txrx+0x8c8, +80 the result of hal+196, +84 the
       byte R+42, +88 the key index, +92 the word of step 7, +96 wlan+0xe08, +100 the protection rate, +104 the
       length, +108 short preamble, +112 QoS peer, +116 R; +120..+127 never written */
    u32 fr[20];
    register u32 r11 __asm__("a11");
    register u32 r12 __asm__("a12");
    register u32 r13 __asm__("a13");
    register u32 r14 __asm__("a14");
    register u32 r15 __asm__("a15");
    u8 *W, *node, *q = 0, *ctx, *bss, *rt;
    u32 grp, r, w64, opts, len5, x;
#define idx r12     /* the queue index lives in a12, as in the stock code, between the calls that leave a12 stale:
                       as a variable of its own gcc keeps its 0 in a register that outlives the calls and spills
                       the node into a frame word the stock frame does not have */

    LASTA_REFRESH(r12);                 /* a12..a15 as the function was entered */
    LASTA_REFRESH(r13);
    LASTA_REFRESH(r14);
    LASTA_REFRESH(r15);
    W = (u8 *)LASTA_RD32(buf + 16);
    L(100) = 0;
    L(112) = 0;
    L(52) = 0;
    LB(48) = 0;
    node = (u8 *)LASTA_RD32(W + 68);
    L(56) = 0;
    if (node != 0) {
        r12 = LASTA_RD16(node + 36);
        if (r12 & 2) {
            r13 = 1;
            L(112) = 1;
        }
    }
    grp = LASTA_RD32(W + 64) & 0x8000;
    {
        int (*wake)() = HAL(196);

        FW_ORDER();
        L(68) = (u32)(TXRX() + 152);
        r = wake(152, 0, r12, r13, r14, r15);
    }
    LASTA_REFRESH(r11);
    LASTA_REFRESH(r12);
    LASTA_REFRESH(r13);
    LASTA_REFRESH(r14);
    LASTA_REFRESH(r15);
    L(80) = r;
    r = HAL(200)(1, r11, r12, r13, r14, r15);
    LASTA_REFRESH(r11);
    LASTA_REFRESH(r12);
    LASTA_REFRESH(r13);
    LASTA_REFRESH(r14);
    LASTA_REFRESH(r15);
    r = HAL(40)(r, r11, r12, r13, r14, r15);
    {
        u32 l74 = LASTA_RD16(W + 74);
        u8 *hdr;
        u32 fc0, pad;

        w64 = LASTA_RD32(W + 64);
        hdr = (u8 *)LASTA_RD32(W + 76);
        LASTA_WR16(W + 58, r >> 10);
        fc0 = LASTA_RD8(hdr);
        L(116) = node != 0 ? (u32)(node + 40) : 0;
        pad = ieee80211_hdr_len_table[((fc0 >> 2) & 3) * 16 + ((fc0 >> 4) & 15)] & 3;
        L(104) = l74 - pad;
    }
    if ((w64 >> 4) & 1) {
        u32 ok = 0, keyix, sixth, a, b;

        if (node != 0)
            ok = LASTA_RD32(wlan + 0xe08 + 0x1fc) != 0;
        if (!ok) {
            /* the vendor's assertion 0x004e717d + 4 stood here: dropped (v10) */
            return -1;                  /* F-185 */
        }
        if (grp != 0) {
            bss = (u8 *)LASTA_RD32(wlan + 0xe08 + 0x1fc);
            sixth = 16;
            keyix = LASTA_RD8(bss + 96);
        } else {
            sixth = LASTA_RD8(W + 60);
            keyix = LASTA_RD8(node + 133);
        }
        L(72) = keyix;
        a = LASTA_RD32(node + 136);
        b = LASTA_RD32(wlan + 0x220);
        L(88) = (u32)(s32)(s8)L(72);
        r = wlan_crypto_encap(wlan, node, W, (void *)a, b, sixth, (void *)L(68));
        if (r == 0)
            return -1;
        L(104) = L(104) + r;
    } else {
        L(88) = (u32)-1;
    }
    if (LASTA_RD8(wlan + 0x1340) == 0) {
        u32 sp = 0;

        L(96) = (u32)(wlan + 0xe08);
        if (node != 0) {
            bss = (u8 *)LASTA_RD32(wlan + 0xe08 + 0x1fc);
            if (bss != 0 && (LASTA_RD16(bss + 26) & 0x20) != 0 && (LASTA_RD8(bss + 36) & 4) == 0)
                sp = 1;
        }
        L(108) = sp;
    } else {
        L(108) = 0;
        L(96) = (u32)(wlan + 0xe08);
    }
    L(52) = 1;
    rc_tries_and_options(wlan, buf, &LB(48), (u8 *)L(116), &L(52), grp);
    rc_select_rate(wlan, buf, L(108), (u8 *)L(116), &LB(60), (u8 **)&L(56), &LB(61), grp, (u16 *)&LB(62));
    rt = (u8 *)L(56);
    {
        u32 ok = 1;

        if (rt == 0)
            ok = LB(48) != 0;
        if (!ok) {
            /* the vendor's assertion 0x004e757d + 20 stood here: dropped (v10) */
            return -1;                  /* F-187 */
        }
    }
    x = LASTA_RD32(wlan + 0x18c);
    w64 = LASTA_RD32(W + 64);
    if (x == 0) {
        if (w64 & 1) {
            if (LASTA_RD8(W + 57) == 4) {
                LB(48) = 1;
                L(52) = L(52) & ~0x80u;
                LASTA_WR32(W + 64, LASTA_RD32(W + 64) | 0x80);
                if (pm_adhoc_ps_enabled(wlan) == 0) {
                    w64 = LASTA_RD32(W + 64);
                } else {
                    r = pm_adhoc_in_atim_window(wlan);
                    w64 = LASTA_RD32(W + 64);
                    if (r != 0) {
                        w64 |= 32;
                        LASTA_WR32(W + 64, w64);
                    }
                }
            }
            q = (u8 *)LASTA_RD32(TXRX() + 0x380);
        }
        if ((w64 & 12) == 0) {
            idx = 0;
            ctx = TXRX();
        } else {
            r = pm_adhoc_ps_enabled(wlan);
            ctx = TXRX();
            if (r == 0) {
                idx = 1;
                q = (u8 *)LASTA_RD32(ctx + 0x384);
            } else if (grp == 0) {
                if (node == 0)
                    return -1;          /* F-185 */
                idx = (LASTA_RD16(node + 210) >> 2) & 7;
                q = (u8 *)LASTA_RD32(ctx + 4 * idx + 0x380);
            } else {
                idx = 0;
                q = (u8 *)LASTA_RD32(ctx + 0x380);
            }
            w64 = LASTA_RD32(W + 64);
        }
        rt = (u8 *)L(56);
    } else {
        u32 ac = LASTA_RD8(W + 60);

        if (L(112) == 0 && ac != 4) {
            ctx = TXRX();
            idx = 0;
            if ((LASTA_RD32(ctx + 244) & 1) == 0) {
                /* the vendor's assertion 0x004e787d + 52 stood here: dropped (v10) */
                return -1;              /* F-187 */
            }
            q = (u8 *)LASTA_RD32(ctx + 0x380);
        } else {
            u32 ok = 0;

            ctx = TXRX();
            if (ac < 5 && (LASTA_RD32(ctx + 244) & (1u << ac)) != 0)
                ok = 1;
            if (!ok) {
                /* the vendor's assertion 0x004e7861 stood here: dropped (v10) */
                return -1;              /* F-187 */
            }
            q = (u8 *)LASTA_RD32(ctx + 4 * ac + 0x380);
            idx = ac;
        }
    }
    opts = L(52);
    len5 = L(104);
    {
        u8 *rts = ctx + 0x8c8;
        u32 thr;

        if (w64 & 0x40) {
            idx = 0;
            q = (u8 *)LASTA_RD32(ctx + 0x38c);
            opts &= 0xffffff7f;         /* F-032: stock "opts |= 0xffffff7f" */
            L(52) = opts;
            LB(48) = 5;
            w64 = LASTA_RD32(W + 64);
        }
        L(76) = (u32)rts;
        len5 = (len5 + 4) & 0xffff;
        thr = LASTA_RD16(rts + 220);
        L(64) = w64 & 0x802;
        if (thr != 0 && thr < len5) {
            opts |= 4;
            L(52) = opts;
            L(100) = LASTA_RD8(rt + 62);
        }
    }
    {
        u32 nz = LASTA_RD16(ctx + 6 * idx + 0x69c);
        u32 f92 = 0;

        bss = (u8 *)LASTA_RD32((u8 *)L(96) + 0x1fc);
        if (nz != 0 && LASTA_RD8((u8 *)L(76) + 128) == 1)
            f92 = 1;
        L(92) = f92;
    }
    if (bss != 0) {
        if ((LASTA_RD8(bss + 36) & 2) != 0 && LASTA_RD32(wlan + 0x190) != 3)
            L(92) = 0;
        if ((LASTA_RD8(bss + 36) & 2) != 0 && LASTA_RD32(wlan + 0x190) != 3) {
            u32 ri = LB(61);

            if (LASTA_RD32(rt + 56 * ri + 52) == 1 && (opts & 2) == 0 && (opts & 4) == 0) {
                opts |= 8;
                L(52) = opts;
                L(100) = rc_protection_rate_code(rt);
                opts = L(52);
            }
        }
    }
    if ((opts & 2) == 0 && L(64) == 0) {
        opts |= 0x200;
        L(52) = opts;
    }
    {
        u8 *R = (u8 *)L(116);

        L(84) = R != 0 ? LASTA_RD8(R + 42) : 0;
    }
    {
        u32 l74 = LASTA_RD16(W + 74);
        u32 b57 = LASTA_RD8(W + 57);
        int (*setup)() = HAL(0x174);

        FW_ORDER();
        setup(W, len5, l74, b57, 50, LB(60), LB(48), L(88), 0, L(52), L(108), L(84), L(56), L(100) & 0xffff,
              *(u16 *)&LB(62), L(92));
    }
    {
        u32 w76 = LASTA_RD32(W + 76);

        LASTA_WR8(W + 1, 0);
        LASTA_WR8(W + 0, 0);
        LASTA_WR8(W + 4, w76);
        LASTA_WR8(W + 2, 0);
        LASTA_WR8(W + 3, 0);
        LASTA_WR8(W + 5, w76 >> 8);
        LASTA_WR8(W + 6, w76 >> 16);
        LASTA_WR8(W + 7, w76 >> 24);
    }
    txrx_txq_link_and_start(wlan, buf, q);
    LASTA_REFRESH(r11);
    LASTA_REFRESH(r12);
    LASTA_REFRESH(r13);
    LASTA_REFRESH(r14);
    LASTA_REFRESH(r15);
    HAL(200)(L(80), r11, r12, r13, r14, r15);
    txrx_tx_count_queued(wlan, buf, grp, len5, L(112));
    return 0;
}
