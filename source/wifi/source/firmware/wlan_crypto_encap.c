/* wlan_crypto_encap.c - FIXED C for the stock function wlan_crypto_encap: encrypts a frame with the cipher's encap routine (fix F-104) */
/*
 * @replaces wlan_crypto_encap 0x515414
 * @fix F-104 a cipher above 4 (the host's pairwiseCryptoType, stored unchecked by wmi_connect) gives 0, the
 *      failure the only caller txrx_tx_setup_and_queue already handles by dropping the frame; stock indexed past
 *      the 5-entry tables (crypto+0..+19 encap, +20..+39 decap), testing a slot word and calling a decap routine
 *      or address 0 as the encap routine. Ciphers 0..4 unchanged (encap and decap entries are set in pairs by
 *      wlan_crypto_init, so the stock decap test there is right). Trigger: fixes\hints\wlan_crypto_encap.py.
 *
 * Stock:      0x515414 (code view 0x915414), 63 bytes, text/unassigned_514000.S
 * What:       crypto = the word at dev + 0x1ec. Asserts (the misaligned-load idiom) crypto != NULL (load
 *             0x4e06b1) and the cipher's DECAP entry (crypto + 20 + cipher * 4) != NULL (load 0x4e06f1); then
 *             calls the cipher's encap entry (crypto + cipher * 4) with (wlan, node, txdesc, key, (u8)tid,
 *             txrx_152)
 *             and gives its result.
 * Parameters: dev - the device context (wlan); node, txdesc, key (node word +136), txrx_152 (txrx context
 *             +152, the 7th argument, on the stack) - passed through; cipher - the crypto type (2 WEP,
 *             3 TKIP, 4 AES); tid - 16 or the descriptor's byte +60; low 8 bits passed on; not read by
 *             the three routines installed (conv_corrections_settled.md, point 1).
 * Returns:    the encap routine's result.
 * Kind:       the assert idiom; an indirect call through a table in the data; a stack argument.
 */
#include "fw.h"

int wlan_crypto_encap(u8 *dev, void *node, void *txdesc, void *key, u32 cipher, u32 tid, void *txrx_152)
{
    u8 *crypto = *(u8 **)(dev + 0x1ec);
    u8 *ent = crypto + cipher * 4;

    if (!crypto)
        CONV01_ASSERT_AT(0x4e06b1);
    if (cipher > 4)
        return 0;                       /* F-104 */
    if (!*(u32 *)(ent + 20))
        CONV01_ASSERT_AT(0x4e06f1);
    return (*(int (**)())ent)(dev, node, txdesc, key, (u8)tid, txrx_152);
}
