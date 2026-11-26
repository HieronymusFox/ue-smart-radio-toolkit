/* ro_update_roam_candidate.c - FIXED C for the stock function ro_update_roam_candidate: probes one roam candidate, going to its channel first when needed (fix F-215) */
/*
 * @replaces ro_update_roam_candidate 0x527818
 * @fix F-215 when no probe goes out on the candidate's channel (scan parameter 0 bit 14, probing not allowed, or
 *            mgmt_send_probe_req finding no buffer), no transmit completion (client 8) will advance the roam-table
 *            refresh; the refresh is ended with the stock's own ending ro_refresh_roam_table_done(0, 0) (what
 *            ro_refresh_roam_table does for bit 14), only while the refresh runs (ro_ctx+12 == 1, the test of
 *            ro_update_roam_candidate_cb) and outside a channel change (co_ctx+68 == 0 and no operation set up,
 *            co_ctx+4 == 0: the ending's co_return_to_home would otherwise start an operation and assert,
 *            0x4e0821 / 0x4e1511). Inside co_change_channel's start callback (co_ctx+68 == 1) it returns as the
 *            stock does: the refresh is then ended by the lock's cancel (no stock path ends it from there).
 *            Stock returned on both and the refresh held the lock (priority 3), the busy word, the stay-awake
 *            reference and the off-home channel until a priority-3 lock request cancelled it
 *            trigger: fixes\hints\ro_update_roam_candidate.py (the stock run reads scan parameter 0 and sends no
 *            probe, or mgmt_send_probe_req returns non-zero)
 *
 * Stock:      0x527818 (code view 0x927818), 183 bytes, text/ro.S
 * What:       dev = ro_ctx word 0; a NULL bss hits the vendor's assertion (ROM 0x4e0f01) and the code goes on;
 *             dbglog1(0x6c020000 RO_UPDATE_ROAM_CANDIDATE, status); status 16 -> nothing more;
 *             ro_update_probe_count(bss, -1, 1); when the current channel (co_get_cur_channel) is not the
 *             BSS's (bss+8): co_start_op(channel, 0, ro_update_roam_candidate, ro_update_roam_candidate, bss),
 *             a non-zero result hitting the assertion (ROM 0x4e10c1); else, on its channel: a channel whose
 *             flags (+4) lack 0x110 or have 0x800 hits the assertion (ROM 0x4e10e1); scan parameter 0 bit 14
 *             (probing not allowed) -> nothing; else mgmt_send_probe_req(dev, bss, bss+148 (the BSSID),
 *             dev[0x1f0] ? dev+0x1f0 (the SSID) : NULL, 0, 8 (the transmit-complete client)).
 * Parameters: bss - the roam-table record; status - the channel operation's status (16: cancelled).
 * Returns:    nothing.
 * Kind:       calls to image functions; the assertion idiom; the function is also co_start_op's callback.
 */
#include "fw.h"

/* the vendor's assertion at base + off, from one base register as the stock code has it (one literal) */
#define RO_ASSERT_AT(base, off) do {                                                            \
        u32 ra_ = (base);                                                                       \
        __asm__ volatile("memw\n\tl32i\t%0, %0, " #off "\n\tmemw" : "+r"(ra_) : : "memory");   \
    } while (0)


void ro_update_roam_candidate(u8 *bss, u32 status)
{
    u8 *ro;
    u8 *dev;
    u8 *ch, *cur;
    u32 param, f;

    if (bss == 0)
        FW_ASSERT_TRAP(0x4e0f01);
    dbglog1(0x6c020000, status);
    if (status == 16)
        return;
    ro = ro_ctx;                /* the stock reads the device word at entry: a fixed RAM word, no event */
    FW_OPAQUE(ro);
    dev = *(u8 **)ro;
    ro_update_probe_count(bss, -1, 1);
    FW_OPAQUE(bss);
    cur = (u8 *)co_get_cur_channel();
    FW_ORDER();                 /* the stock reads the BSS's channel after the call */
    ch = *(u8 **)(bss + 8);
    if (cur != ch) {
        if (co_start_op(ch, 0, ro_update_roam_candidate, ro_update_roam_candidate, bss) != 0)
            RO_ASSERT_AT(0x4e0e00 + 0x200 + 125, 68);
        return;
    }
    f = *(u16 *)(ch + 4);
    if (!((f & 0x110) == 0x110 && !(f & 0x800)))
        RO_ASSERT_AT(0x4e0e00 + 0x200 + 125, 100);
    dc_get_param(0, &param);
    if (!(param & (1 << 14))
        && mgmt_send_probe_req(dev, bss, bss + 148, dev[0x1f0] ? dev + 0x1f0 : 0, 0, 8) == 0)
        return;
    /* F-215: no probe, so no completion: end the refresh where its ending may start an operation */
    if (*(u32 *)(ro + 12) == 1 && *(u32 *)(co_ctx + 68) == 0 && *(u32 *)(co_ctx + 4) == 0)
        ro_refresh_roam_table_done(0, 0);
}
