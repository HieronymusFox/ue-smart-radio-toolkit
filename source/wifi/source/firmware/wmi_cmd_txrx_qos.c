/* wmi_cmd_txrx_qos.c - FIXED C for the stock function wmi_cmd_txrx_qos: the WMI command handler of the TXRX group (QoS, WMM, RTS, preamble) (fix F-021) */
/*
 * @replaces wmi_cmd_txrx_qos 0x51f200
 * @fix F-021 WMI_OPT_TX_FRAME (0x26), which this handler alone registers and does not implement, is ignored (returns as every handled case does); stock reached the default case's assertion, which stops the chip on this radio
 * Trigger:    cmd_id & 0xffff == 0x26 (fixes\hints\wmi_cmd_txrx_qos.py). Ids 0x10 and 0x30 never reach this handler:
 *             wmi_control_rx (ROM 0x8ecb14..0x8ecb4a) ends its search at the first matching descriptor, and the
 *             live list holds 0x10 (wmi_cmd_get_statistics) and 0x30 (wmi_cmd_rate_control) in earlier tables.
 *
 * Stock:      0x51f200 (code view 0x91f200), 184 bytes, text/wmi.S; jump table wmi_cmd_txrx_qos_jt (0x502740,
 *             53 cases, id - 5)
 * What:       wmi_cmd_params(id, payload, len) (the debug dump), then by command id, with wlan = the word at
 *             txrx+0x9b4: 5 txrx_wmm_create_pstream(wlan, payload); 6 txrx_wmm_delete_pstream_cmd(wlan, payload);
 *             0x23 txrx_wmm_set_access_params(wlan, payload); 0x27 txrx_wmm_set_voice_pkt_size(wlan, payload);
 *             0x28 txrx_wmm_set_max_sp_len(wlan, payload); 0x31 wlan_set_lpreamble(wlan, payload[0]);
 *             0x32 txrx_set_rts_threshold(u16 payload[0..1]); 0x38 txrx_wmm_set_enable(wlan, payload[0]);
 *             0x39 txrx_wmm_set_txop(wlan, payload[0]); any other id: the assertion (0x4e0a00/0x4e0a61).
 *             Of the 12 ids registered for this handler (wmi_txrx_cmd_descs), 0x10, 0x26 and 0x30 reach the
 *             assertion (FLAW, conv_conv12.md).
 * Parameters: ctx - not used; cmd_id - the command id (low 16 bits used: taken as 32 bits and narrowed here);
 *             payload - the command's bytes; len - passed to the dump only.
 * Returns:    nothing (the stock code leaves the narrowed id in a2).
 * Kind:       a switch (the stock code uses a jump table; gcc's form is its own); the assertion idiom.
 * Coverage:   at 500 trials stock 47 of 74 instructions run (the case ids come from the jump table, not from
 *             immediates the checker draws); `fn_equiv.py wmi_cmd_txrx_qos --trials 20000` runs stock 74 of 74 and
 *             C 93 of 93, EQUIVALENT [measured 2026-11-24].
 */
#include "fw.h"

void wmi_cmd_txrx_qos(void *ctx, u32 cmd_id_in, const u8 *payload, u32 len)
{
    u32 id = (u16)cmd_id_in;
    u8 *t;
    u32 b;

    (void)ctx;
    wmi_cmd_params(id, payload, len);
    switch (id) {
    case 0x05:
        txrx_wmm_create_pstream((u8 *)(*(u32 *)(*(u8 **)txrx_ctx_ptr + 0x9b4)), payload);
        break;
    case 0x06:
        txrx_wmm_delete_pstream_cmd((void *)(*(u32 *)(*(u8 **)txrx_ctx_ptr + 0x9b4)), payload);
        break;
    case 0x23:
        txrx_wmm_set_access_params((u8 *)(*(u32 *)(*(u8 **)txrx_ctx_ptr + 0x9b4)), payload);
        break;
    case 0x27:
        txrx_wmm_set_voice_pkt_size((u8 *)(*(u32 *)(*(u8 **)txrx_ctx_ptr + 0x9b4)), payload);
        break;
    case 0x28:
        txrx_wmm_set_max_sp_len((void *)(*(u32 *)(*(u8 **)txrx_ctx_ptr + 0x9b4)), payload);
        break;
    case 0x31:
        t = *(u8 **)txrx_ctx_ptr;
        b = payload[0];
        CONV12_ORDER();
        wlan_set_lpreamble((u8 *)(*(u32 *)(t + 0x9b4)), b);
        break;
    case 0x26:
        break;
    case 0x32:
        txrx_set_rts_threshold(*(const u16 *)payload);
        break;
    case 0x38:
        t = *(u8 **)txrx_ctx_ptr;
        b = payload[0];
        CONV12_ORDER();
        txrx_wmm_set_enable((u8 *)(*(u32 *)(t + 0x9b4)), b);
        break;
    case 0x39:
        t = *(u8 **)txrx_ctx_ptr;
        b = payload[0];
        CONV12_ORDER();
        txrx_wmm_set_txop((void *)(*(u32 *)(t + 0x9b4)), b);
        break;
    default:
        CONV12_ASSERT2("a10", 0x4e0a00, "a11", 0x4e0a61, 0);
        break;
    }
}
