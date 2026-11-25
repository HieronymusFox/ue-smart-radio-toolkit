/* dc_get_tx_power_limit.c - FIXED C for the stock function dc_get_tx_power_limit: the transmit power allowed on the current channel, less a reduction, capped by the hardware's current maximum (fix F-042) */
/*
 * @replaces dc_get_tx_power_limit 0x5270ac
 * @fix F-042 a reduction larger than the channel's limit gives 0 (the lowest limit the callers can pass on);
 *      stock took the difference modulo 16 bits (sub; extui 0x9270e4..0x9270e7), so a negative difference became
 *      0xfff6.. and the unsigned minimum (minu 0x9270ea) returned the hardware's full maximum. Differences of 0
 *      and above unchanged. Trigger: fixes\hints\dc_get_tx_power_limit.py (limit - reduction below 0).
 *
 * Stock:      0x5270ac (code view 0x9270ac), 70 bytes, text/unassigned_524000.S
 * What:       limit = the signed byte +2 of the current channel record (co_get_cur_channel()), or, when the
 *             country IE is in use (dc_ctx+0x32c), dc_country_ie_max_power(0, wlan_freq_to_chan(channel));
 *             cur = HAL table slot 0x140 (0); d = limit - reduction, 0 when negative (the fix), then 16 bits;
 *             returns min(cur, d) & 0xffff.
 * Parameters: reduction - the power reduction (full 32 bits subtracted; the callers pass the Power
 *             Constraint byte bss[34]).
 * Returns:    the limit, 16 bits.
 * Kind:       calls to image functions; a call through the HAL table in RAM.
 */
#include "fw.h"


u16 dc_get_tx_power_limit(s32 reduction)
{
    u32 limit, cur, d;

    if (*(u32 *)(dc_ctx + 0x32c) == 0) {
        u8 *ch = (u8 *)co_get_cur_channel();

        limit = (u32)(s32)(s8)ch[2];
    } else {
        limit = dc_country_ie_max_power(0, wlan_freq_to_chan(co_get_cur_channel()));
    }
    cur = (*(int (**)())(*(u8 **)whal_table_ptr + 0x140))(0);
    {
        s32 sd = (s32)(limit - (u32)reduction);

        d = (u32)(sd > 0 ? sd : 0) & 0xffff;
    }
    return (u16)(cur < d ? cur : d);
}
