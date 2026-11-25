/* rc_set_retry_limits.c - FIXED C for the stock function rc_set_retry_limits: WMI_SET_RETRY_LIMITS (0x24) (fix F-020) */
/*
 * @replaces rc_set_retry_limits 0x51dfa8
 * @fix F-020 a data frame type (2) with a traffic class above 3 stores no count, as the stock code does for an unknown frame type; stock wrote the count to rc+0x0e+class, up to 255 bytes past the four class slots (class 4 overwrote rc+0x12, the notify flag, before it was set)
 * Trigger:    cmd[0] == 2 and cmd[1] > 3 (fixes\hints\rc_set_retry_limits.py).
 *
 * Stock:      0x51dfa8 (code view 0x91dfa8), 72 bytes, text/rc.S
 * What:       cmd = {frameType, trafficClass, maxRetries, enableNotify}. The try count is maxRetries + 1, or,
 *             when maxRetries is 0, 1 for frame type 1 (control) and 15 otherwise. Frame type 0 -> rc+0x0c,
 *             1 -> rc+0x0d, 2 -> rc+0x0e + trafficClass; any other type stores no count. Then rc+0x12 =
 *             enableNotify.
 * Parameters: cmd - the command's payload.
 * Returns:    nothing.
 * Kind:       byte stores into the rate-control context.
 */
#include "fw.h"

void rc_set_retry_limits(const u8 *cmd)
{
    u8 retries = cmd[2];
    u8 type = cmd[0];
    u8 tries;

    if (retries == 0)
        tries = type == 1 ? 1 : 15;
    else
        tries = retries + 1;
    if (type == 0)
        (*(u8 **)rc_ctx_ptr)[12] = tries;
    else if (type == 1)
        (*(u8 **)rc_ctx_ptr)[13] = tries;
    else if (type == 2 && cmd[1] <= 3)
        (*(u8 **)rc_ctx_ptr)[cmd[1] + 14] = tries;
    (*(u8 **)rc_ctx_ptr)[18] = cmd[3];
}
