/* cm_csa_switch_channel.c - FIXED C for the stock function cm_csa_switch_channel: carries out an announced channel switch (fix F-005, F-139, F-141) */
/*
 * @replaces cm_csa_switch_channel 0x51ed7c
 * @fix F-005 a switch that is abandoned (no current BSS, or the current BSS is not the one that announced the switch) releases the module-9 awake reference cm_csa_process_ie took (pm_set_powermode(1, 9)); stock returned holding it
 * @fix F-139 the channel index for DC parameter 4 is looked up by the new channel's frequency (dc_freq_to_chan_index(freq)); stock passed the channel number, which never matches a record's frequency, so the hint was always 255
 * @fix F-141 the two vendor assertions (the current BSS without a channel record; the new channel not in the regulatory table) abandon the switch by the function's own early return, releasing the awake reference; stock stopped the chip (hold word 1) or went on through a NULL record
 * @trigger 0x91edb4..0x91edbc 0x91eddc..0x91ede7
 * @trigger 0x91ee40..0x91ee42
 *   (F-141: the two assertion paths; F-139: the follow path's index lookup; F-005: the stock run that makes no
 *    pm_set_powermode call, fixes\hints\cm_csa_switch_channel.py)
 *
 * Stock:      0x51ed7c (code view 0x91ed7c), 264 bytes, text/unassigned_51c000.S; the equivalent C is
 *             c\cm_csa_switch_channel.c.
 * What:       bss = cm_get_cur_bss(), freq = wlan_chan_to_freq(channel). The switch is abandoned (release of the
 *             awake reference, return) when there is no BSS, its BSSID (bss + 148) differs from bssid, its
 *             channel record (bss+8) is NULL, or dc_freq_to_chan_record(freq) is NULL. Otherwise as stock:
 *             clears bits 0x1010 of the old record's flags when bits 0..1 are 0 and bit 6 is set; bss+8 = the
 *             new record when it has flag 0x100; pm_set_powermode(1, 9); dc_get_param(3, &p8);
 *             cm_get_param(2, &p32); wlan_disconnect(wlan, 11, 1). Bit 3 of p8 clear: wlan_profile_clear_wep,
 *             ro_clear_roam_table, the profile zeroed, btcoex_wlan_state(1). Bit 3 set ("follow"): with flag
 *             0x100 and bit 0 of p32: co_cancel_op(), cm_connect_request(bss); else dc_set_param(4,
 *             &dc_freq_to_chan_index(freq)), dc_chan_list_build_default(), then cm_reconnect() or
 *             cm_handoff_source(bss, 0x400).
 * Trigger:    see the @trigger lines above.
 * Parameters: wlan - the device context; bssid - the announcing BSSID; channel - the new channel (narrowed
 *             to 8 bits).
 * Returns:    nothing.
 */
#include "fw.h"

void cm_csa_switch_channel(u8 *wlan, const u8 *bssid, u32 channel_in)
{
    u8 channel = (u8)channel_in;
    struct { u8 p8; u8 pad[3]; u32 p32; u8 idx; } loc;
    u8 *bss, *crec, *rec;
    u32 freq;
    u16 f;

    bss = (u8 *)cm_get_cur_bss();
    freq = wlan_chan_to_freq(channel);
    loc.p8 = 0;
    loc.p32 = 0;
    if (bss == 0)
        goto abandon;
    if (CMNOS_CALL(0xc8)(bss + 148, bssid, 6) != 0)
        goto abandon;
    crec = *(u8 **)(bss + 8);
    if (crec == 0)
        goto abandon;
    f = *(u16 *)(crec + 4);
    if ((f & 3) == 0 && (f & 0x40))
        *(u16 *)(crec + 4) = f & 0xefef;
    rec = (u8 *)dc_freq_to_chan_record(freq);
    if (rec == 0) {
        if ((f & 3) == 0 && (f & 0x40))
            *(u16 *)(crec + 4) = f;
        goto abandon;
    }
    if (*(u16 *)(rec + 4) & 0x100)
        *(u8 **)(bss + 8) = rec;
    pm_set_powermode(1, 9);
    dc_get_param(3, &loc.p8);
    cm_get_param(2, &loc.p32);
    wlan_disconnect(wlan, 11, 1);
    if (!(loc.p8 & 8)) {
        wlan_profile_clear_wep(wlan, 0, wlan + 0x1f0);
        ro_clear_roam_table();
        cmnos_memset(wlan + 0x1f0, 0, 80);
        btcoex_wlan_state(1);
        return;
    }
    f = *(u16 *)(rec + 4);
    if ((f & 0x100) && (loc.p32 & 1)) {
        co_cancel_op();
        cm_connect_request(bss);
        return;
    }
    loc.idx = dc_freq_to_chan_index(freq);
    dc_set_param(4, &loc.idx);
    dc_chan_list_build_default();
    f = *(u16 *)(rec + 4);
    if (!(f & 0x100) || ((f & 3) == 0 && (f & 0x40))) {
        cm_reconnect();
        return;
    }
    cm_handoff_source(bss, 0x400);
    return;
abandon:
    pm_set_powermode(1, 9);
}
