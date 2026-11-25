/* wmi_set_channel_params.c - FIXED C for the stock function wmi_set_channel_params: WMI SET_CHANNEL_PARAMS, installs the channel list and mode, then moves to a channel or scans (fix F-016) */
/*
 * @replaces wmi_set_channel_params 0x51c6e0
 * @fix F-016 the refusal while connected reports ILLEGAL_STATE (2), the code wmi_connect uses for the same state;
 *      stock movi.n a11, 1 at 0x51c6f4 sent INVALID_PARAM; and a refused command no longer empties the channel
 *      list: stock call8 dc_chan_list_clear (0x51c6e3) ran before the connected test (0x51c6e6, 0x51c6e9). The
 *      clear is skipped when the connected bit is set, read from the byte cm_get_state_flags returns as bit 0
 *      (cm_disconnect_timer_m44 + 128), so the calls keep the stock order on every path where it is clear
 * @trigger 0x51c6ec..0x51c6f9 the refusal path (connected)
 * Trigger:    the list part: fixes\hints\wmi_set_channel_params.py (the connected bit set at entry)
 *
 * Stock:      0x51c6e0 (code view 0x91c6e0), 98 bytes, text/unassigned_51c000.S
 * What:       command {u8 reserved, u8 scanParam, u8 phyMode, u8 numChannels, u16 channelList[]}.
 *             dc_chan_list_clear(); when connected (cm_get_state_flags bit 0): cmnos slot 0x288 (CMDERROR)
 *             (0x11, 1) and return. Else dc_set_channel_params(phyMode, list, numChannels); when the opt mode
 *             word wlan+0x1058 is 1, or the opt frame's byte +4 (txrx_opt_frame_get) is not 0:
 *             dc_goto_ibss_channel(wmi_channel_change_cb). Else, when scanParam: dc_get_param(0, &tmp) (tmp is
 *             not used afterwards) and dc_start_search(0xf, 1, wmi_scan_complete_cb, wlan).
 * Parameters: wlan - the WLAN context; cmd - the WMI_CHANNEL_PARAMS_CMD payload; len - loaded by the callers, not read.
 * Returns:    nothing.
 * Kind:       calls; function addresses passed as callbacks; a local passed by address.
 */
#include "fw.h"

void wmi_set_channel_params(u8 *wlan, const u8 *cmd, u32 len)
{
    u32 tmp, phymode, num;

    if (!(cm_disconnect_timer_m44[128] & 1))   /* F-016: connected (cm_get_state_flags' bit 0): keep the list */
        dc_chan_list_clear();
    if (cm_get_state_flags() & 1) {
        CMNOS_CALL(0x288)(17, 2);
        return;
    }
    phymode = cmd[2];
    CONV09_SEQ();
    num = cmd[3];
    dc_set_channel_params(phymode, (const u16 *)(cmd + 4), num);
    if (*(u32 *)(wlan + 0x1058) == 1) {
        dc_goto_ibss_channel(wmi_channel_change_cb);
        return;
    }
    if (((u8 *)txrx_opt_frame_get())[4] != 0) {
        dc_goto_ibss_channel(wmi_channel_change_cb);
        return;
    }
    if (cmd[1] == 0)
        return;
    dc_get_param(0, &tmp);
    dc_start_search(15, 1, wmi_scan_complete_cb, wlan);
}
