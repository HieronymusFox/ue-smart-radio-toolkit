/* btcoex_set_bt_status.c - FIXED C for the stock function btcoex_set_bt_status: WMI_SET_BT_STATUS; records the Bluetooth stream and its status and maps them to a BT state (fix F-177) */
/*
 * @replaces btcoex_set_bt_status 0x52be24
 * @fix F-177 a host command with stream type 0 and status 1..4 is refused with -1 before it is recorded (the function's own refusal of types 5 and above), instead of being stored in ctx+0 and ctx+2 and running the vendor's assertion (a chip stop on this radio; with the hold word clear the record then named a stream that never started, and other streams' starts were refused)
 * @trigger 0x92be99..0x92beaf 0x92bec1..0x92bec9 (the stock's two assertion paths for stream type 0)
 *
 * Stock:      0x52be24 (code view 0x92be24), 228 bytes, text/btcoex.S
 * What:       printf("stream =%d, status = %d\n", cmd[0], cmd[1]). A stream type of 5 or more: -1. When the
 *             stream differs from the current one (byte ctx+0), the antenna is not SWITCH (ctx+0x100 != 3) and
 *             the current status (byte ctx+2) is 1 or 3 (started, resumed), a new status 1 or 3 is refused:
 *             printf("can't start/resume stream of type %d when another stream of type %d is already
 *             running.\n", new, current), -1. Otherwise ctx+0 = stream, ctx+2 = status, and: status 1/3 ->
 *             stream 1 or 4 (SCO, eSCO): btcoex_bt_state(3); 3 (scan): btcoex_bt_state(1); 2 (A2DP):
 *             printf("A2DP ON "), btcoex_bt_state(5); else the vendor's assertion at 0x4eb631. Status 2/4 ->
 *             stream 1 or 4: btcoex_bt_state(4); 3: btcoex_bt_state(2); 2: btcoex_bt_state(6); else printf(
 *             "Undefined streaType %x, BT_STREAM_A2DP = %x \n", stream, 2) and the assertion at 0x4eb771. 0.
 * Parameters: dev - the wlan device context (not read); cmd - the command: byte 0 stream type, byte 1 status.
 * Returns:    0, or -1 for a refused command.
 * Kind:       a WMI command handler; printf; calls; the assertion idiom.
 */
#include "fw.h"

int btcoex_set_bt_status(u8 *dev, u8 *cmd)
{
    u32 t, st;
    u8 *ctx;

    (void)dev;
    {
        u32 s0 = cmd[0];
        int (*pf)();

        FW_ORDER();
        pf = CMNOS_CALL(0x104);
        FW_ORDER();
        pf(str_stream_status, s0, cmd[1]);
    }
    t = cmd[0];
    if (t >= 5)
        return -1;
    ctx = CONV24_BTC();
    {
        u32 cur = ctx[0];

        FW_ORDER();
        if (t != cur && CONV24_W(ctx, 0x100) != 3) {
            u32 s;

            FW_ORDER();
            s = ctx[2];
            FW_ORDER();
            if (s == 1 || s == 3) {
                st = cmd[1];
                if (st == 1 || st == 3) {
                    cmnos_printf(str_cant_start_stream, t, cur);
                    return -1;
                }
                goto store;
            }
        }
    }
    FW_ORDER();
    st = cmd[1];
store:
    if (t == 0 && st - 1 < 4)
        return -1;              /* F-177: stream type 0 refused, as 5 and above are */
    ctx[0] = (u8)t;
    FW_ORDER();
    CONV24_BTC()[2] = (u8)st;
    if (st == 1 || st == 3) {
        if (t == 1 || t == 4)
            btcoex_bt_state(3);
        else if (t == 3)
            btcoex_bt_state(1);
        else if (t == 2) {
            cmnos_printf(str_a2dp_on);
            btcoex_bt_state(5);
        } else
            FW_ASSERT_TRAP(0x4eb631);
    } else if (st == 2 || st == 4) {
        if (t == 1 || t == 4)
            btcoex_bt_state(4);
        else if (t == 3)
            btcoex_bt_state(2);
        else if (t == 2)
            btcoex_bt_state(6);
        else {
            cmnos_printf(str_undefined_stream_type, t, 2);
            FW_ASSERT_TRAP(0x4eb771);
        }
    }
    return 0;
}
