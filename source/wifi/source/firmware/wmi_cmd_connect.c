/* wmi_cmd_connect.c - FIXED C for the stock function wmi_cmd_connect: WMI 0x01 CONNECT, passed to wmi_connect when the SSID length is valid, refused with a CMDERROR event otherwise (fix F-011) */
/*
 * @replaces wmi_cmd_connect 0x51ba90
 * @fix F-011 an SSID length over 32 is answered with CMDERROR(CONNECT 1, INVALID_PARAM 1) (cmnos slot 0x288, the
 *      event wmi_connect itself sends for a refused connect parameter); stock 0x51ba98 dropped the command silently
 * Trigger:    SSID length byte +7 above 32: the stock run makes no call (fixes\hints\wmi_cmd_connect.py).
 *
 * Stock:      0x51ba90 (code view 0x91ba90), 20 bytes, text/unassigned_518000.S
 * What:       when the SSID length byte of the connect command (+7) is at most 32, calls
 *             wmi_connect(*wmi_ctx, cmd); otherwise sends CMDERROR(1, 1) (the stock sent nothing).
 * Parameters: wmi_ctx - the WMI context (its first word is the wlan context); cmd - the command body;
 *             len - the body length (unused).
 * Returns:    nothing.
 * Kind:       a guard and a call.
 */
#include "fw.h"

void wmi_cmd_connect(void **wmi_ctx, const u8 *cmd, u32 len)
{
    (void)len;
    if (cmd[7] <= 32)
        wmi_connect(*wmi_ctx, cmd);
    else
        CMNOS_CALL(0x288)(1, 1);
}
