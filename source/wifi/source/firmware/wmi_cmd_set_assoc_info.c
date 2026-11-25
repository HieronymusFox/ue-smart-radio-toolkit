/* wmi_cmd_set_assoc_info.c - FIXED C for the stock function wmi_cmd_set_assoc_info: stores an extra element for the association request, or the CCX version element (fix F-009) */
/*
 * @replaces wmi_cmd_set_assoc_info 0x5160b8
 * @fix F-009 a bufferSize above 240 (the slot is 241 bytes: the length byte and 240 data bytes,
 *      WMI_MAX_ASSOC_INFO_LEN) is dropped, nothing stored; stock stored it (s8i 0x5160db) and copied (callx8 0x5160e3) up to
 *      255 bytes, type 0 over the start of the type 1 slot (conn+0x225), type 1 over the probe-request element
 *      at conn+0x316
 * Trigger:    fixes\hints\wmi_cmd_set_assoc_info.py (the stock memcpy of more than 240 bytes)
 *
 * Stock:      0x5160b8 (code view 0x9160b8), 60 bytes, text/unassigned_514000.S
 * What:       ieType (cmd[0]) 0 or 1: p = conn + 0x134 + ieType * 241 (conn = the word at dev+0x1e0);
 *             p[0] = bufferSize (cmd[1]); memcpy(p + 1, cmd + 2, bufferSize). ieType 2: ccx_parse_version_ie
 *             (dev, cmd + 2). Any other type: nothing. No length check: bufferSize up to 255 is copied
 *             into a 241-byte slot (see the notes, FLAW).
 * Parameters: dev - the device context; cmd - the command {u8 ieType, u8 bufferSize, u8 data[]}.
 * Returns:    nothing.
 * Kind:       a store and a copy through the cmnos table (slot 0xc0).
 */
#include "fw.h"

void wmi_cmd_set_assoc_info(u8 *dev, const u8 *cmd)
{
    u32 type = cmd[0];

    if (type < 2) {
        u8 *conn = *(u8 **)(dev + 0x1e0);
        FW_ORDER();     /* dev + 0x1e0 is read before cmd[1], as the stock code */
        u32 len = cmd[1];
        if (len > 240)
            return;     /* F-009: longer than the 240 bytes of the slot (WMI_MAX_ASSOC_INFO_LEN) */
        u8 *p = conn + type * 241 + 0x134;
        p[0] = len;
        cmnos_memcpy(p + 1, cmd + 2, len);
        return;
    }
    if (type == 2)
        ccx_parse_version_ie(dev, cmd + 2);
}
