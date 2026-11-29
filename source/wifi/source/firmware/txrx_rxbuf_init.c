/* txrx_rxbuf_init.c - FIXED C for the stock function txrx_rxbuf_init: prepares one receive buffer's hardware descriptor and links it at the tail of the MAC receive ring (fix F-191) */
/*
 * @replaces txrx_rxbuf_init 0x51f874
 * @fix F-191 program hardware RX descriptor payload length 0x320 (800 bytes) instead of 0x208 (520 bytes) to
 *      match the resized 14 x 0x350 RX ring buffers. Trigger: fixes\hints\txrx_rxbuf_init.py (every call sets the new length).
 *
 * Stock:      0x51f874 (code view 0x91f874), 145 bytes, text/txrxrx.S
 * What:       memset(desc, 0, 16) (cmnos 0xbc); hw = word desc+16 (the 48-byte MAC descriptor, data after it):
 *             clears bytes 0, 1, 2, 44, 45, 3, then writes the data pointer hw+48 little-endian into both
 *             bytes 4..7 and bytes 40..43 (the stock byte order kept: 4, 40, 5, 41, 6, 42, 43, 7); cmnos slot 0x38
 *             (hw+48, 44); hal+0xe0 (hw, 0x320, 0) (sets up the descriptor for 800 bytes; stock 0x208); cmnos slot 0x30
 *             (hw, 40); the previous tail (word txrx+228), when not NULL and not hw itself, gets hw in its link
 *             word +0, then cmnos slot 0x30 (tail, 4); txrx+228 = hw. Slots 0x30 and 0x38 take (address,
 *             length) and are most likely the cache write-back and invalidate [inferred].
 * Parameters: wlan - not used; desc - the 24-byte buffer descriptor.
 * Returns:    0.
 * Kind:       byte stores in a fixed order (compiler barriers, no instruction); cmnos and HAL calls.
 */
#include "fw.h"

int txrx_rxbuf_init(void *wlan, u8 *desc)
{
    u8 *hw, *tail;
    u32 v;
    int (*f)();

    (void)wlan;
    cmnos_memset(desc, 0, 16);
    hw = *(u8 **)(desc + 16);
    v = (u32)(hw + 48);
    hw[0] = 0;
    hw[1] = 0;
    hw[2] = 0;
    hw[44] = 0;
    hw[45] = 0;
    hw[3] = 0;
    CONV12_ORDER();
    hw[4] = (u8)v;
    CONV12_ORDER();
    hw[40] = (u8)v;
    CONV12_ORDER();
    hw[5] = (u8)(v >> 8);
    CONV12_ORDER();
    hw[41] = (u8)(v >> 8);
    CONV12_ORDER();
    hw[6] = (u8)(v >> 16);
    CONV12_ORDER();
    hw[42] = (u8)(v >> 16);
    CONV12_ORDER();
    hw[43] = (u8)(v >> 24);
    CONV12_ORDER();
    hw[7] = (u8)(v >> 24);
    CMNOS_CALL(0x38)(v, 44);
    f = *(int (**)())(*(u8 **)whal_table_ptr + 224);
    f(hw, 0x320, 0);
    CMNOS_CALL(0x30)(hw, 40);
    tail = *(u8 **)(*(u8 **)txrx_ctx_ptr + 228);
    if (tail != 0 && tail != hw)
        *(u8 **)tail = hw;
    CMNOS_CALL(0x30)(tail, 4);
    *(u8 **)(*(u8 **)txrx_ctx_ptr + 228) = hw;
    return 0;
}
