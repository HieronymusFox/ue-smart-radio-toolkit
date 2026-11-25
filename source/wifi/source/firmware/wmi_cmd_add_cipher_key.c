/* wmi_cmd_add_cipher_key.c - FIXED C for the stock function wmi_cmd_add_cipher_key: the WMI ADD_CIPHER_KEY command (group, static WEP and pairwise keys) (fix F-006, F-007) */
/*
 * @replaces wmi_cmd_add_cipher_key 0x5159ec
 * @fix F-006 a keyLength above 32 (WMI_MAX_KEY_LEN) is refused with the command's own error event, slot 0x288 (22, 2),
 *      before the copy (stock copied up to 255 bytes into the 32-byte key area of its 96-byte frame); this also
 *      bounds the length wlan_wep_static_key_store copies into its 34-byte area (F-103)
 * @fix F-007 a keyType other than 2, 3, 4 is refused the same way (stock left the cipher word as the stack held it)
 *      Trigger: fixes\hints\wmi_cmd_add_cipher_key.py, trigger(): the stock run reaches the copy (0x515a42) with
 *      keyType not 2/3/4 or keyLength > 32.
 *
 * Stock:      0x5159ec (code view 0x9159ec), 302 bytes, text/unassigned_514000.S
 * What:       cmd is WMI_ADD_CIPHER_KEY_CMD {u8 keyIndex @0; u8 keyType @1; u8 keyUsage @2; u8 keyLength
 *             @3; u8 keyRSC[8] @4; u8 key[32] @12; u8 key_op_ctrl @44}.
 *             keyType other than 2 (WEP) is refused while not connected (the word at dev + 0x11c0 is 0) or
 *             when the word at dev + 0x220 or dev + 0x228 is 1: cmnos slot 0x288 (22, 2), the command-error
 *             event for command 0x16. keyIndex >= 4 asserts (the misaligned-load idiom, load 0x4e2ac1).
 *             A HAL key is built in a local {u32 cipher; u16 length; u8 key[32]; u8 = 1; u8 = 0}: keyType 4
 *             (AES) -> cipher 2, 3 (TKIP) -> 4, 2 (WEP) -> 0, any other keyType leaves the cipher word as
 *             the stack held it (FLAW, see the notes); the key bytes by cmnos memcpy (keyLength bytes).
 *             keyUsage bit 0 (group): with bit 1 (transmit, a static WEP key) wlan_wep_static_key_store and
 *             wlan_wep_static_key_apply(dev, dev + 0x244) first; then wlan_group_key_add(dev, key, keyRSC,
 *             keyIndex, key_op_ctrl).
 *             Pairwise: refused while not connected (slot 0x288 (22, 2)); a parked frame (the word at crypto
 *             + 0x694; crypto = the word at dev + 0x1ec) is sent with txrx_encap_and_send(dev, buf) and the
 *             word cleared; wlan_pairwise_key_add(dev, dev + 0x244, key, 1, keyRSC, keyIndex,
 *             key_op_ctrl); the 16-bit flags at dev + 0x268 lose bit 8; for TKIP the receive MIC key (key
 *             bytes 24..31) goes to crypto + 0x680 and bit 8 is set.
 * Parameters: dev - the device context; cmd - the WMI command.
 * Returns:    nothing.
 * Kind:       a local structure passed by address; cmnos calls; a 7-argument call (one on the stack).
 */
#include "fw.h"

void wmi_cmd_add_cipher_key(u8 *dev, const u8 *cmd)
{
    u32 hk[10];
    u8 *key = (u8 *)hk;
    u8 ctrl = cmd[44];
    u8 type;
    u32 cipher, len;
    u8 *crypto;
    u8 *buf;

    CONV01_ORDER();     /* key_op_ctrl is read before keyType, as the stock code */
    type = cmd[1];
    if (type != 2) {
        u32 s220, s228;

        if (*(u32 *)(dev + 0x11c0) == 0)
            goto refused;
        s220 = *(u32 *)(dev + 0x220);
        s228 = *(u32 *)(dev + 0x228);   /* both read before the tests, as the stock code */
        CONV01_ORDER();
        if (s220 == 1 || s228 == 1)
            goto refused;
    }
    if (cmd[0] >= 4)
        CONV01_ASSERT_AT(0x4e2ac1);
    if (type == 4)
        cipher = 2;
    else if (type == 3)
        cipher = 4;
    else if (type == 2)
        cipher = 0;
    else
        goto refused;                   /* F-007 */
    len = cmd[3];
    if (len > 32)
        goto refused;                   /* F-006 */
    hk[0] = cipher;
    *(u16 *)(key + 4) = len;
    key[38] = 1;
    key[39] = 0;
    cmnos_memcpy(key + 6, cmd + 12, len);

    if (cmd[2] & 1) {
        if (cmd[2] & 2) {
            wlan_wep_static_key_store(dev, key, cmd[0]);
            wlan_wep_static_key_apply(dev, dev + 0x244);
        }
        wlan_group_key_add(dev, key, cmd + 4, cmd[0], ctrl);
        return;
    }
    if (*(u32 *)(dev + 0x11c0) == 0) {
        CMNOS_CALL(0x288)(22, 2);
        return;
    }
    buf = *(u8 **)(*(u8 **)(dev + 0x1ec) + 0x694);
    if (buf) {
        txrx_encap_and_send(dev, buf);
        *(u32 *)(*(u8 **)(dev + 0x1ec) + 0x694) = 0;
    }
    wlan_pairwise_key_add(dev, dev + 0x244, key, 1, cmd + 4, cmd[0], ctrl);
    *(u16 *)(dev + 0x268) &= 0xfeff;
    if (type == 3) {
        crypto = *(u8 **)(dev + 0x1ec);
        cmnos_memcpy(crypto + 0x680, key + 30, 8);
        *(u16 *)(dev + 0x268) |= 0x100;
    }
    return;

refused:
    CMNOS_CALL(0x288)(22, 2);
}
