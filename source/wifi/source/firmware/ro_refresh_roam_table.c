/* ro_refresh_roam_table.c - FIXED C for the stock function ro_refresh_roam_table: starts probing the roam candidates one by one under the channel lock (fix F-167) */
/*
 * @replaces ro_refresh_roam_table 0x527740
 * @fix F-167 a refused lock (co_acquire_lock 13) clears the "refresh running" word ro_ctx+12 again before
 *      returning 13, as ro_refresh_roam_table_done leaves it; stock left +12 = 1 (s32i.n 0x927763 before the
 *      call), so ro_update_roam_candidate_cb went on acting on probe completions (next candidate, probe,
 *      ro_refresh_roam_table_done releasing a lock it does not hold and calling the stored callback). When the
 *      lock is refused another owner holds it, so no refresh runs (a refresh that held it was cancelled through
 *      its cancel callback, ro_refresh_roam_table_done, which clears +4, +8, +12). The callback and argument
 *      words +4/+8 stay as stored: only ro_refresh_roam_table_done reads them, and with +12 = 0 nothing reaches
 *      it before the next refresh stores them again.
 * @trigger 0x92776a..0x92776c
 *
 * Stock:      0x527740 (code view 0x927740), 122 bytes, text/ro.S
 * What:       dbglog2(0xac010000 RO_REFRESH_ROAM_TABLE, priority, cb); ro_ctx+4 = cb, +8 = arg, +12 = 1
 *             (refresh running); co_acquire_lock(priority, ro_refresh_roam_table_done, 0) fails -> 13.
 *             The busy word ro_ctx+0x5e8 (ro_ctx_refresh_awake_m508+0x1fc) already set hits the vendor's assertion
 *             (ROM 0x4e0c01) and the code goes on; busy = 1; pm_set_powermode(2, 8) (stay awake);
 *             scan parameter 0 (dc_get_param) bit 14 set (probing not allowed) -> done(0, 0) and 0;
 *             the next candidate (ro_next_refresh_candidate) none -> done(0, 0) and 0;
 *             else ro_update_roam_candidate(candidate, 0) and 24 (pending).
 * Parameters: priority - the lock priority; cb, arg - called by ro_refresh_roam_table_done at the end.
 * Returns:    0 finished, 13 lock busy, 24 pending.
 * Kind:       calls to image functions; the assertion idiom.
 */
#include "fw.h"


int ro_refresh_roam_table(u32 priority, void *cb, void *arg)
{
    u32 *busy = (u32 *)(ro_ctx_refresh_awake_m508 + 0x1fc);
    u32 param;
    u8 *c;

    dbglog2(0xac010000, priority, cb);
    *(void **)(ro_ctx + 4) = cb;
    FW_ORDER();
    *(void **)(ro_ctx + 8) = arg;
    FW_ORDER();
    *(u32 *)(ro_ctx + 12) = 1;
    if (co_acquire_lock(priority, ro_refresh_roam_table_done, 0) != 0) {
        *(u32 *)(ro_ctx + 12) = 0;
        return 13;
    }
    if (*busy != 0)
        FW_ASSERT_TRAP(0x4e0c01);
    *busy = 1;
    pm_set_powermode(2, 8);
    dc_get_param(0, &param);
    if (!(param & (1 << 14))) {
        c = ro_next_refresh_candidate();
        if (c != 0) {
            ro_update_roam_candidate(c, 0);
            return 24;
        }
    }
    ro_refresh_roam_table_done(0, 0);
    return 0;
}
