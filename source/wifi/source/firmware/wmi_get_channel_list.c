/* wmi_get_channel_list.c - FIXED C for the stock function wmi_get_channel_list: WMI 0x0e GET_CHANNEL_LIST, replies with the channel list event (fix F-012) */
/*
 * @replaces wmi_get_channel_list 0x51bb68
 * @fix F-012 the reply is sent as 2 + 2 * numChannels bytes (the reply's real size; stock 0x51bba8..0x51bbab sent
 *      2 * numChannels + 4, two bytes past the reply and past the 2n + 2 bytes asked of the allocator); with no
 *      channel 4 bytes as before (sizeof(WMI_CHANNEL_LIST_REPLY), the host's minimum in wmi_channelList_reply_rx)
 * @fix F-133 when the event buffer allocation fails, the function returns, and the assertion on that same condition is
 *      dropped (v10: with the hold word at 1 it stopped the chip before the fix); stock 0x51bb95 went on, loaded the payload pointer from NULL + 16 and filled and
 *      sent through it
 * @trigger 0x51bb84..0x51bb92 the assertion path (no buffer)
 * Trigger:    F-012: numChannels != 0: the stock wmi_event_send call with a length other than 4 (fixes\hints\wmi_get_channel_list.py).
 *
 * Stock:      0x51bb68 (code view 0x91bb68), 74 bytes, text/unassigned_518000.S
 * What:       n = wmi_max_channels(wlan); takes an event buffer of class 3 and 2n + 2 bytes (cmnos slot
 *             0x24c); asserts it is not NULL (the load from the unaligned address 0x4e3431 between two
 *             MEMW; the dead loads of 0x4e3400 and 0x4e3200 for the crash dump are not reproduced, and on
 *             NULL the code goes on, as the stock does); wmi_fill_channel_list(wlan, payload), the payload
 *             being the word at buffer + 16; sends the buffer (slot 0x250) with id 0x000e and length
 *             2 * payload[1] + 4.
 * Parameters: wmi_ctx - the WMI context (first word: the wlan context, read again after the allocation).
 * Returns:    nothing.
 * Kind:       the event-reply pattern (allocate, fill, send); the assert idiom.
 */
#include "fw.h"

void wmi_get_channel_list(void **wmi_ctx_p)
{
    u32 n = wmi_max_channels(*wmi_ctx_p);
    u8 *buf = (u8 *)CMNOS_CALL(0x24c)(3, n * 2 + 2);
    void *wlan;
    u8 *ev;

    if (buf == 0)
        return;     /* F-133: no buffer, nothing to fill or send (stock asserted and went on through NULL + 16) */
    wlan = *wmi_ctx_p;
    CONV08_SEQ();
    ev = *(u8 **)(buf + 16);
    wmi_fill_channel_list(wlan, ev);
    CMNOS_CALL(0x250)(buf, 14, ev[1] ? ev[1] * 2 + 2 : 4);
}
