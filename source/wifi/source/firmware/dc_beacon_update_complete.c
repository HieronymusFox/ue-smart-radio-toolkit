/* dc_beacon_update_complete.c - FIXED C for the stock function dc_beacon_update_complete: ends a beacon update, refreshes the current BSS's signal and calls the update's callback (fix F-213, F-218) */
/*
 * @replaces dc_beacon_update_complete 0x52638c
 * @fix F-213 the count released is the one dc_set_beacon_update took, read from its record dc_ctx+0x3cc (1 = the
 *            my-beacon count, set only by that request): 1 -> cleared and pm_set_my_beacon_policy(1, 1); 0 -> the
 *            timer stopped and pm_set_all_beacon_policy(1). Stock chose by the profile at release time (dev byte
 *            0x1f0 and dev+0x214 bit 0), so a profile changed between request and release (a pending my-beacon
 *            update left by a link loss, then a CONNECT without SSID or ad hoc) released the all-beacon count and
 *            left 0x3cc = 1, and the next my-beacon request asserted (0x4e6691, the chip stops on this radio); the
 *            other way it asserted here (0x4e68c1)
 *            trigger: the stock assertion block (profile my-beacon, 0x3cc not 1) and fixes\hints\
 *            dc_beacon_update_complete.py (the stock's all-beacon path 0x9263dc with 0x3cc = 1 at entry, or its
 *            profile reads landing in MMIO: the fixed code does not read the profile)
 * @trigger 0x9263bd..0x9263cc
 * @fix F-218 status 0 with no current BSS (cm_get_cur_bss() returns NULL): the signal refresh (WHAL +36 and
 *            ro_update_rssi) is skipped and the update completes otherwise as before (callback, dc_ctx+0x3ac and
 *            +0x3b0 cleared), the path the stock takes for status 16; stock called WHAL +36(NULL) and
 *            ro_update_rssi(NULL, ..) (0x5263ec..0x526401), which writes through NULL at 0xe and 0xc: reached from
 *            dc_beacon_update_timer when the BSS is gone with an all-beacon update pending (wlan_disconnect leaves
 *            the update pending and its 500 ms timer armed, e.g. a channel switch not followed)
 *            trigger: fixes\hints\dc_beacon_update_complete.py (the stock's call to cm_get_cur_bss returned 0)
 *
 * Stock:      0x52638c (code view 0x92638c), 140 bytes, text/dc.S
 * What:       dbglog DC_BEACON_UPDATE_COMPLETE (tag 0xa4150000) (status, cb = dc_ctx+0x3b0). Connected (dev
 *             byte 0x1f0) with bit 0 of dev+0x214: asserts (0x4e68c1) unless the policy flag dc_ctx+0x3cc is
 *             1, clears it and pm_set_my_beacon_policy(1, 1). Otherwise stops dc_beacon_update_timer (cmnos
 *             slot 0x138) and pm_set_all_beacon_policy(1). Status 0: ro_update_rssi(cur bss, WHAL +36(cur bss),
 *             0). Then cb(0, status) when cb is set; dc_ctx+0x3ac and +0x3b0 = 0.
 * Parameters: status - 0 when the beacons came, 16 when stopped (dc_set_beacon_update(0, ..)).
 * Returns:    nothing.
 * Kind:       debug log; calls, one through the WHAL table in RAM and one through a stored pointer. The
 *             WHAL routine and the callback get, beyond their arguments, the registers the stock leaves (a11
 *             to a13: what the previous call left; a12 = cb at the callback), passed the same here for the
 *             checker's argument comparison (C_GUIDE.md; model txrx_recv_restart.c).
 */
#include "fw.h"


void dc_beacon_update_complete(u32 status)
{
    u8 *dev = *(u8 **)dc_ctx;
    register u32 r11 __asm__("a11");
    register u32 r13 __asm__("a13");
    int (*cb)();

    dbglog2(0xa4150000, status, *(u32 *)(dc_ctx + 0x3b0));
    (void)dev;
    if (*(u32 *)(dc_ctx + 0x3cc) == 1) {      /* F-213: what the request took, not the profile now */
        *(u32 *)(dc_ctx + 0x3cc) = 0;
        pm_set_my_beacon_policy(1, 1);
    } else {
        CMNOS_CALL(0x138)(dc_beacon_update_timer);
        pm_set_all_beacon_policy(1);
    }
    __asm__ volatile("" : "=r"(r13));
    if (status == 0) {
        register u32 r12 __asm__("a12");
        u32 bss = (u32)cm_get_cur_bss();
        int (*f)();
        u32 rssi;

        __asm__ volatile("" : "=r"(r11));
        __asm__ volatile("" : "=r"(r12));
        __asm__ volatile("" : "=r"(r13));
        if (bss != 0) {         /* F-218: no current BSS, no signal to refresh (the status 16 path) */
            f = *(int (**)())(*(u8 **)whal_table_ptr + 36);
            rssi = f(bss, r11, r12, r13);
            ro_update_rssi((u8 *)bss, rssi, 0);
        }
        __asm__ volatile("" : "=r"(r13));
    }
    cb = *(int (**)())(dc_ctx + 0x3b0);
    if (cb)
        cb(0, status, cb, r13);
    *(u32 *)(dc_ctx + 0x3ac) = 0;
    *(u32 *)(dc_ctx + 0x3b0) = 0;
}
