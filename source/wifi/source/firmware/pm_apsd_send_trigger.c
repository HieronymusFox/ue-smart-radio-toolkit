/* pm_apsd_send_trigger.c - FIXED C for the stock function pm_apsd_send_trigger: opens a service period and sends the U-APSD trigger frame (fix F-221) */
/*
 * @replaces pm_apsd_send_trigger 0x5174c4
 * @fix F-221 when the trigger frame is not sent (txrx_send_null or txrx_send_pspoll answers non-zero: 2 = no
 *            small buffer, possible since the F-029 and F-202 fixes return NULL / 2 where stock stopped the
 *            chip; or a frame the transmit setup refused), the service period it has just opened is closed
 *            again with the module's own pm_apsd_sp_end(): state back to 1, the paused U-APSD queues resumed,
 *            the trigger timer armed for the next due time (the retry). Stock ignored the result: with no
 *            frame in flight no completion ever arms the service-period timer (pm_tx_complete_cb, flag
 *            0x400), so the period stayed open (pm_ctx+226 = 1) with its queues paused, and no later
 *            trigger was sent (pm_rx_data_ind, pm_tim_handler and pm_apsd_arm_trigger_timer all test +226)
 *            until a reconnect (pm_infra_conn_notify).
 *            trigger: fixes\hints\pm_apsd_send_trigger.py (the stock call of either sender answered non-zero)
 *
 * Stock:      0x5174c4 (code view 0x9174c4), 87 bytes, text/pm.S; the equivalent C is c\pm_apsd_send_trigger.c.
 * What:       asserts U-APSD is on (pm_ctx+220; the assertion load from 0x4e0d91, line 217);
 *             pm_apsd_sp_start(); when bit ac (low 5 bits, BBS) of the trigger-enabled mask pm_ctx+221 is clear,
 *             ac = the word pm_ctx+0x108 (the default AC); when the AC's interval pm_ctx+228+ac*4 is not -1,
 *             its next due time pm_ctx+244+ac*4 = pm_ctx+0x104 (the service-period start) + interval; then the
 *             trigger: txrx_send_pspoll (pm_ctx+225 set) or txrx_send_null, with (the word pm_ctx+0, the low
 *             byte of ac, 0x6400, 2). F-221: not sent -> pm_apsd_sp_end().
 * Parameters: ac - the access category.
 * Returns:    nothing.
 * Kind:       the assertion idiom; calls; a per-AC table.
 *             The assertion: the stock code also holds 0x4e0a00 in a11 and 0x4e0d00 in a10; the ROM's
 *             misaligned-load handler reads only the faulting address (rom1.md), so the C does not.
 */
#include "fw.h"

/* callees outside this worker's range, declared here: a C file of another worker takes its function
   out of fw_syms.h, and the assembly is what this build calls */

/* the firmware's assertion (functions/img6.md, "assert"): MEMW, a 32-bit load from the misaligned ROM
   address base+off (the misaligned-load exception, fatal on the chip), MEMW */
#define FW_ASSERT_LOAD(base, off) \
    do { u32 a_ = (base); __asm__ volatile("memw\n\tl32i.n %0, %0, " #off "\n\tmemw" : "+r"(a_) : : "memory"); } while (0)

void pm_apsd_send_trigger(u32 ac)
{
    u8 *pm = pm_ctx;
    u32 iv;
    int r;

    if (!pm[220])
        FW_ASSERT_LOAD(0x4e0d7d, 20);
    pm_apsd_sp_start();
    if (!((pm[221] >> (ac & 31)) & 1))
        ac = *(u32 *)(pm + 0x108);
    iv = *(u32 *)(pm + ac * 4 + 228);
    if (iv != 0xffffffffu)
        *(u32 *)(pm + ac * 4 + 244) = *(u32 *)(pm + 0x104) + iv;
    if (pm[225])
        r = txrx_send_pspoll((u8 *)(*(u32 *)pm), ac & 0xff, 0x6400, 2);
    else
        r = txrx_send_null((u8 *)(*(u32 *)pm), ac & 0xff, 0x6400, 2);
    /* F-221: no trigger frame in flight, so no completion will arm the service-period timer: the period is
       closed as that timer's callback closes one (pm_apsd_sp_timeout), which also arms the next trigger */
    if (r != 0)
        pm_apsd_sp_end();
}
