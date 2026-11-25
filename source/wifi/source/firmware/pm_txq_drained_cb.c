/* pm_txq_drained_cb.c - FIXED C for the stock function pm_txq_drained_cb: the data queues have drained; completes the pending power transition (fix F-097) */
/*
 * @replaces pm_txq_drained_cb 0x517e08
 * @fix F-097 when the null frame that announces sleep is not sent (txrx_send_null returns non-zero: no buffer,
 *            "return 2"), the transition is ended as pm_tx_complete_cb ends a failed null frame: pm[0xc] = 4,
 *            the drain wait cleared, pm_wakeup(0, 1) (stay awake); stock left pm[0xc] = 4 with no frame in
 *            flight, so no completion ever ended the transition
 *            (trigger: fixes\hints\pm_txq_drained_cb.py, the stock call txrx_send_null(dev, 3, 0x2000, 2)
 *            answered with a non-zero result)
 *
 * Stock:      0x517e08 (code view 0x917e08), 98 bytes, text/pm.S; the equivalent C is c\pm_txq_drained_cb.c.
 * What:       only while a drain wait is outstanding (pm[0x50]); ends by clearing pm[0x50]. With no
 *             transition pending (pm[0xc] == 0) nothing else. When the hold count pm[0x4c] (s8) is not
 *             zero: pm_finish_transition(1). Transition 3 (going to sleep): txrx_send_null(dev, 3, 0x2000, 2)
 *             (null frame with the power-management bit) and pm[0xc] = 4; F-097: not sent -> pm[0x50] = 0 and
 *             pm_wakeup(0, 1), the failed-null path of pm_tx_complete_cb. Any other: pm_finish_transition(1),
 *             and for 2 (wake announced by a null frame), when every hardware queue is empty
 *             (txrx_hw_txq_all_empty(15)), txrx_send_null(dev, 3, 0, 0).
 * Parameters: dev - passed by pm_start_sleep / pm_wakeup and the drain client table; not read.
 * Returns:    nothing.
 * Kind:       callback (drain client 2).
 */
#include "fw.h"


void pm_txq_drained_cb(void *dev)
{
    u8 *pm = pm_ctx;
    u32 tr = *(u32 *)(pm + 12);

    (void)dev;
    if (pm[80] == 0)
        return;
    if (tr != 0) {
        if ((s8)pm[76] != 0) {
            pm_finish_transition(1);
        } else if (tr == 3) {
            int r = txrx_send_null((u8 *)(*(u32 *)pm), 3, 0x2000, 2);

            *(u32 *)(pm + 12) = 4;
            if (r != 0) {
                /* F-097: no frame in flight, so no completion will end the transition: end it as a failed
                   null frame is ended (pm_tx_complete_cb), with the drain wait over so that pm_wakeup
                   starts its own */
                pm[80] = 0;
                pm_wakeup(0, 1);
                return;
            }
        } else {
            u32 was_wake = (tr == 2);
            pm_finish_transition(1);
            if (was_wake && txrx_hw_txq_all_empty(15) != 0)
                txrx_send_null((u8 *)(*(u32 *)pm), 3, 0, 0);
        }
    }
    pm[80] = 0;
}
