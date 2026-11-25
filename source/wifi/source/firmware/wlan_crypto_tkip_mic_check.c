/* wlan_crypto_tkip_mic_check.c - FIXED C for the stock function wlan_crypto_tkip_mic_check: checks the TKIP Michael MIC of a received frame when the key slot holds a TKIP key (fix F-001) */
/*
 * @replaces wlan_crypto_tkip_mic_check 0x5154a8
 * @fix F-001 a group TKIP frame (key index 0..3) with node+36 bit 8 and the More Fragments bit set gives 0, the
 *      result the only caller ieee80211_input already drops on; stock passed it to ROM crypto_tkip_mic 0x4ed344,
 *      which for those two bits (0x4ed35e..0x4ed36d) computes the Michael MIC over the frame with argument 4,
 *      the pairwise receive key crypto+0x680 (mov.n a10, a5 0x4ed389; call 0x4ed4f0), so a valid group MIC
 *      failed, was counted and reported as a MIC failure (0x4ed4b0..0x4ed4d9; two in 60 s start TKIP
 *      countermeasures). A group frame with More Fragments is an incomplete MSDU (ieee80211_input reassembles
 *      unicast frames only), and no group Michael key is kept (wlan_group_key_add stores none), so it is
 *      dropped without a report. Other frames unchanged. Trigger: fixes\hints\wlan_crypto_tkip_mic_check.py
 *      (the stock calls the ROM check with a key index below 4).
 *
 * Stock:      0x5154a8 (code view 0x9154a8), 46 bytes, text/unassigned_514000.S
 * What:       crypto = the word at dev+0x1ec; when the cipher word (+44) of key slot keyidx (0x118-byte records
 *             at crypto + 40, so crypto + keyidx*0x118 + 44) is 3 (TKIP), calls the ROM routine crypto_tkip_mic
 *             (0x4ed344) with (dev, a1, a2, crypto + 0x680, a4, a5) and gives the low 16 bits of its result;
 *             otherwise gives 1.
 * Parameters: dev - the device context; a1, a2, a4, a5 - passed through; keyidx - the key slot (low 16
 *             bits used; taken as 32 bits and narrowed here, C_GUIDE.md "Narrow parameters").
 * Returns:    the check result (16 bits).
 * Kind:       a direct call to a ROM routine with six arguments; MUL16U.
 */
#include "fw.h"

u16 wlan_crypto_tkip_mic_check(u8 *dev, void *a1, void *a2, u32 keyidx_in, void *a4, void *a5)
{
    u16 keyidx = (u16)keyidx_in;
    u8 *crypto = *(u8 **)(dev + 0x1ec);

    if (*(u32 *)(crypto + keyidx * 0x118 + 44) != 3)
        return 1;
    if (keyidx < 4) {
        /* F-001: a group key (index 0..3 from the IV) where the ROM would check the reassembled-frame MIC with
           the pairwise key: node halfword +36 bit 8 and the frame's More Fragments bit, read as the ROM does */
        u8 *wh = *(u8 **)(*(u8 **)(*(u8 **)a2 + 16) + 40);

        if ((*(u16 *)((u8 *)a1 + 36) & 0x100) && (wh[1] & 4))
            return 0;
    }
    return crypto_tkip_mic(dev, a1, a2, crypto + 0x680, a4, a5);
}
