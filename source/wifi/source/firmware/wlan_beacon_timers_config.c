/* wlan_beacon_timers_config.c - FIXED C for the stock function wlan_beacon_timers_config: programs the MAC's beacon timers from the BSS's beacon interval and time stamp: the sleep and beacon-miss timers of a station, or the beacon of an IBSS (fix F-038) */
/*
 * @replaces wlan_beacon_timers_config 0x5167ac
 * @fix F-038 without a beacon the 64-bit TSF is read twice through the HAL's routine at +44 (ROM whal_get_tsf64,
 *            0x4e703c, reads the upper word 0x28050 once before the lower 0x2804c); when the two upper words
 *            differ a carry fell between the reads and the second reading is used (stock: one reading, 2^32 us
 *            = 2^22 TU low when the carry falls between its two register reads, and the timers are set from
 *            it). ROM code, no override route (hal+0x02c is the ROM default in the live table at 0x501950):
 *            fixed at this image-side caller.
 * @trigger 0x9167ce
 *
 * Stock:      0x5167ac (code view 0x9167ac), 742 bytes, text/unassigned_514000.S
 * What:       interval = u16 bss+32 (the assertion 0x4e3e7d + 100 for 0). The time in TU (1,024 us) = the
 *             64-bit TSF >> 10: from hal+44() without a beacon, else from the beacon's time stamp bytes
 *             bss+89..93. q = time / interval (lib_udivsi3); interval_us = interval << 10.
 *             IBSS (dev+0x18c != 1): the next beacon time = interval_us * (q + 2); the beacon's ATIM window
 *             (u16 bcn+68, when not 0) goes to pm_adhoc_set_atim_window; mgmt_build_beacon_body(dev, bss, 0)
 *             builds the body (none: return); 24 bytes of header are put in front (the assertion 0x4e4a7d +
 *             68; frame control 0x80, the broadcast address, the own address dev+0x1d4, the BSSID bss+148,
 *             sequence 0) and txrx_ibss_beacon_setup(dev, bss, buf, next beacon time, interval_us).
 *             Station: next = interval_us * (q + 1); the DTIM period = u16 bss+38 (0: return), replaced by
 *             the beacon's TIM element (bcn+48: byte 3 the period when not 0, byte 2 the count); the count
 *             of beacons to the next DTIM = count - 1, or period - 1 when the count is 0. The listen
 *             interval in beacons = u16 conn+42, or (u16 conn+40 - 1) / interval + 1. With the policy u16
 *             conn+0x46e == 3 the station wakes for DTIMs only: sleep = period * interval_us; else it
 *             wakes every listen interval: sleep = listen * interval_us and the count is taken modulo the
 *             listen interval. The 40-byte record for the hardware (cleared by memset): +0 next, +4 next +
 *             count * interval_us, +8 interval_us, +12 period * interval_us, +20 sleep, +24 u16 dev+0x1348
 *             or 10, +28 10. The beacon-miss count = u16 conn+52, or (u16 conn+50 - 1) / interval + 1; the
 *             miss time = interval * that count. With the word conn+64 set (cleared here) both are scaled to
 *             40 %, else to 60 %, and in the 60 % case a miss time not above the sleep time (in TU) becomes
 *             interval + that sleep time; +36 = the larger of the interval and the miss time, u16 +16 = the
 *             count (at least 3), u16 +18 = (count - 1) / (the DTIM period or the listen interval) + 1 (at
 *             least 3). cmnos slot 116 (9); hal+68(record); hal+132(0x8000); cmnos slot 120 (9).
 *             Both ways it ends with wlan_bcn_resync_clear(dev).
 * Parameters: dev - the wlan context; bss - the BSS record; bcn - the parsed beacon or 0.
 * Returns:    nothing.
 * Kind:       arithmetic with the ROM's division helpers; a 64-bit result from the HAL; a stack record
 *             passed to the HAL; the assertion idiom. hal+44 is called with a10 = the address of the HAL
 *             pointer and a11..a15 as they were on entry, hal+68 and hal+132 with a11..a15 as the call
 *             before left them; the C passes the same.
 */
#include "fw.h"

typedef unsigned long long u64;

void wlan_beacon_timers_config(u8 *dev, u8 *bss, u8 *bcn)
{
    FIXB_STALE("a11", r11);
    FIXB_STALE("a12", r12);
    FIXB_STALE("a13", r13);
    FIXB_STALE("a14", r14);
    FIXB_STALE("a15", r15);
    u8 *conn0 = (u8 *)FIXB_RD32(dev + 0x1e0);
    u32 bint = FIXB_RD16(bss + 32);
    u32 tu, bi_us, q, tbtt;
    u32 rec[10];

    if (bint == 0) {
        r12 = 0x004e3e00;
        FW_ASSERT_TRAP(0x004e3e7d + 100);
    }
    if (bcn == 0) {
        u64 tsf = ((u64 (*)())FIXB_HAL(44))(whal_table_ptr, r11, r12, r13, r14, r15);
        u64 t2 = ((u64 (*)())FIXB_HAL(44))();

        if ((u32)(t2 >> 32) != (u32)(tsf >> 32))
            tsf = t2;           /* F-038: a carry fell between the first reading's two register reads */

        bint = FIXB_RD16(bss + 32);
        tu = (u32)(tsf >> 10);
    } else {
        u32 lo, hi;

        lo = FIXB_RD8(bss + 90) << 16;
        lo |= FIXB_RD8(bss + 89) << 8;
        lo |= FIXB_RD8(bss + 91) << 24;
        hi = FIXB_RD8(bss + 93) << 8;
        hi |= FIXB_RD8(bss + 92);
        tu = (hi << 22) | (lo >> 10);
    }
    bi_us = bint << 10;
    q = lib_udivsi3(tu, bint);
    if (FIXB_RD32(dev + 0x18c) != 1) {
        u8 *buf, *hdr, *data;
        u32 p, len;

        tbtt = bi_us * (q + 2);
        if (bcn != 0) {
            u32 atim = FIXB_RD16(bcn + 68);

            if (atim != 0)
                pm_adhoc_set_atim_window(dev, atim);
        }
        buf = mgmt_build_beacon_body(dev, bss, 0);
        if (buf == 0)
            return;
        hdr = (u8 *)FIXB_RD32(buf + 16);
        p = FIXB_RD32(hdr + 76) - 24;
        if (p < (u32)(hdr + 80))
            FW_ASSERT_TRAP(0x004e4a7d + 68);
        FIXB_WR8(hdr + 76, p);
        len = FIXB_RD16(hdr + 74);
        FIXB_WR8(hdr + 77, p >> 8);
        FIXB_WR8(hdr + 78, p >> 16);
        len += 24;
        FIXB_WR8(hdr + 79, p >> 24);
        FIXB_WR8(hdr + 74, len);
        FIXB_WR8(hdr + 75, len >> 8);
        data = (u8 *)FIXB_RD32(hdr + 76);
        FIXB_WR16(data + 2, 0);
        FIXB_WR8(data + 1, 0);
        FIXB_WR8(data + 0, 128);
        cmnos_memcpy(data + 4, wlan_bcast_mac, 6);
        cmnos_memcpy(data + 10, dev + 0x1d4, 6);
        cmnos_memcpy(data + 16, bss + 148, 6);
        FIXB_WR16(data + 22, 0);
        txrx_ibss_beacon_setup(dev, bss, buf, tbtt, bi_us);
    } else {
        u32 period, listen, policy, dtim_us, sleep, per60, cnt, v, bm, tmo, t, s;
        s32 count;
        u8 *conn, *conn2;
        int (*enter)();

        period = FIXB_RD16(bss + 38);
        tbtt = bi_us * (q + 1);
        if (period == 0)
            return;
        count = 0;
        period &= 0xff;
        if (bcn != 0) {
            u8 *tim = (u8 *)FIXB_RD32(bcn + 48);

            if (tim != 0) {
                u32 tp = FIXB_RD8(tim + 3);

                count = (s32)FIXB_RD8(tim + 2);
                if (tp != 0)
                    period = tp;
            }
        }
        conn = (u8 *)FIXB_RD32(dev + 0x1e0);
        count = count - 1;
        if (count & 0x8000)
            count = (s16)(period - 1);
        else
            count = (s16)count;
        listen = FIXB_RD16(conn + 42);
        if (listen == 0)
            listen = (lib_divsi3(FIXB_RD16(conn + 40) - 1, bint) + 1) & 0xffff;
        dtim_us = period * bi_us;
        policy = FIXB_RD16(conn0 + 0x400 + 110);
        if (policy == 3) {
            sleep = dtim_us;
            per60 = period;
            cnt = (u32)count;
        } else {
            per60 = listen;
            if ((s32)listen >= count + 1) {
                cnt = (u32)count;
            } else {
                cnt = lib_modsi3(count + 1, listen) & 0xffff;
                if (cnt == 0)
                    cnt = listen;
                cnt = cnt - 1;
            }
            sleep = listen * bi_us;
            cnt &= 0xffff;
        }
        cmnos_memset(rec, 0, 40);
        v = FIXB_RD16(dev + 0x1300 + 72);
        rec[2] = bi_us;
        rec[0] = tbtt;
        rec[3] = dtim_us;
        rec[1] = tbtt + cnt * bi_us;
        rec[6] = v != 0 ? v : 10;
        conn2 = (u8 *)FIXB_RD32(dev + 0x1e0);
        rec[7] = 10;
        bm = FIXB_RD16(conn2 + 52);
        rec[5] = sleep;
        if (bm != 0) {
            bint = FIXB_RD16(bss + 32);
        } else {
            bint = FIXB_RD16(bss + 32);
            bm = (lib_divsi3(FIXB_RD16(conn2 + 50) - 1, bint) + 1) & 0xffff;
        }
        tmo = bint * bm;
        if (FIXB_RD32(conn2 + 64) != 0) {
            FIXB_WR32(conn2 + 64, 0);
            bm = lib_divsi3((bm * 5) << 3, 100) & 0xffff;
            t = lib_udivsi3((tmo * 5) << 3, 100);
        } else {
            bm = lib_divsi3(bm * 60, 100) & 0xffff;
            t = lib_udivsi3(tmo * 60, 100);
            s = sleep >> 10;
            if (s >= t)
                t = bint + s;
        }
        rec[9] = t > bint ? t : bint;
        v = lib_divsi3(bm - 1, per60);
        enter = CMNOS_CALL(116);
        *(u16 *)((u8 *)rec + 16) = (u16)(bm > 3 ? bm : 3);
        v = (v + 1) & 0xffff;
        *(u16 *)((u8 *)rec + 18) = (u16)(v > 3 ? v : 3);
        enter(9);
        FIXB_REFRESH(r11);
        FIXB_REFRESH(r12);
        FIXB_REFRESH(r13);
        FIXB_REFRESH(r14);
        FIXB_REFRESH(r15);
        FIXB_HAL(68)(rec, r11, r12, r13, r14, r15);
        FIXB_REFRESH(r11);
        FIXB_REFRESH(r12);
        FIXB_REFRESH(r13);
        FIXB_REFRESH(r14);
        FIXB_REFRESH(r15);
        FIXB_HAL(132)(0x8000, r11, r12, r13, r14, r15);
        CMNOS_CALL(120)(9);
    }
    wlan_bcn_resync_clear(dev);
}
