/* txrx_is_busy.c - FIXED C for the stock function txrx_is_busy: the power-save idle test of the transmit queues and the receive ring (fix F-191) */
/*
 * @replaces txrx_is_busy 0x5217d8
 * @fix F-191 match the 14-slot RX ring idle threshold (> 13 instead of > 20; stock bgeu a8, a9, 0x9217f6 at
 *      0x9217f0) so power-save sleep works when all 14 RX buffers are free on the ring.
 *      Trigger: fixes\hints\txrx_is_busy.py (txq empty and free RX buffer count in 14..20).
 *
 * Stock:      0x5217d8 (code view 0x9217d8), 32 bytes, text/txrxrx.S
 * What:       txrx_hw_txq_all_empty(15) == 0 -> 1; else 0 when the free receive buffer count (byte txrx+0x3a9)
 *             is above 13 (stock 20), 1 otherwise.
 * Parameters: none.
 * Returns:    1 or 0.
 * Kind:       a test with one call.
 */
#include "fw.h"


s32 txrx_is_busy(void)
{
    if (txrx_hw_txq_all_empty(15) == 0)
        return 1;
    return CONV14_TXRX()[0x3a9] > 13 ? 0 : 1;
}
