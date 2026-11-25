/* dc_chan_list_append.c - FIXED C for the stock function dc_chan_list_append: appends a frequency's channel index to the search order list (fix F-024) */
/*
 * @replaces dc_chan_list_append 0x525488
 * @fix F-024 an append to a full list (count byte dc_ctx+188 already 64, the size of the order list
 *            dc_ctx+124..+187) is dropped; stock stored count + 1 and wrote the index at dc_ctx+124+count with no
 *            bound, so the 65th append overwrote the count itself and later ones the position byte +189 and the
 *            dwell words after it. wmi_start_scan appends numChannels (a host byte, up to 255) channels and no
 *            WMI layer bounds it (wmi_cmd_main -> wmi_cmd_start_scan 0x51c460 -> wmi_start_scan).
 *            Trigger: fixes\hints\dc_chan_list_append.py (the count byte 64 or more at entry).
 *
 * Stock:      0x525488 (code view 0x925488), 26 bytes, text/unassigned_524000.S
 * What:       n = the list's count byte dc_ctx+188; the count becomes n + 1 (stored first); then the byte
 *             dc_ctx+124+n = dc_freq_to_chan_index(freq).
 * Parameters: freq - the frequency in MHz (passed through unnarrowed).
 * Returns:    nothing.
 * Kind:       list append.
 */
#include "fw.h"

void dc_chan_list_append(u32 freq)
{
    u8 *d = dc_ctx;
    u32 n = d[188];

    if (n >= 64)
        return;
    d[188] = (u8)(n + 1);
    d[124 + n] = (u8)dc_freq_to_chan_index(freq);
}
