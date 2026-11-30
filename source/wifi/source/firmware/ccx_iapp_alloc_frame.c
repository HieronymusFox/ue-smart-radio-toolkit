/* ccx_iapp_alloc_frame.c - FIXED C for the stock function ccx_iapp_alloc_frame: takes a buffer and writes the 802.3, SNAP and IAPP headers of a Cisco IAPP frame (fix F-182) */
/*
 * @replaces ccx_iapp_alloc_frame 0x52d69c
 * @fix F-182 with dest == 0 (no destination node) the function returns 0, its own no-buffer result, before a buffer is taken (stock asserted, 0x4e0621, and went on to copy 6 bytes from address 0 and send to node 0); that assertion is dropped (v10: it guarded this very condition and with the hold word at 1 stopped the chip before the fix); the headroom assertion is another condition and is left: it cannot fire (txrx_get_rm_buffer always leaves 22 bytes)
 * @trigger 0x52d6cb..0x52d6d3
 *
 * Stock:      0x52d69c (code view 0x92d69c), 267 bytes, text/unassigned_52c000.S; the equivalent C is
 *             c\ccx_iapp_alloc_frame.c. Trigger: the assertion block 0x52d6cb..0x52d6d3 (dest == 0).
 * What:       the SNAP header AA AA 03 00 40 96 00 00 is built on the stack; dest == 0 -> the vendor's
 *             assertion (0x4e0621) and on; buf = txrx_get_rm_buffer(); none -> returns 0. desc = word buf+16:
 *             word desc+68 = dest; memcpy(desc+102, dest, 6), memcpy(desc+108, dev+0x1d4, 6) (802.3 destination
 *             and source); data = word desc+76; bytes desc+115, desc+114 = 0; start = data - 14 below desc+80
 *             -> the assertion (0x4e0751: no headroom) and on; desc+76..79 = start and desc+74..75 (u16 length)
 *             += 14, byte by byte in the stock order (the length is read between the two low stores of the
 *             pointer); memcpy(data, SNAP, 8); length += 8; *iapp_len_out = data + 8 (the IAPP length field,
 *             filled by ccx_iapp_finish_and_send); data[10] = type, data[11] = subtype; memcpy(data+12, dest,
 *             6), memcpy(data+18, dev+0x1d4, 6); length += 16.
 * Parameters: dev; dest - the destination MAC address; type, subtype - the IAPP type and subtype;
 *             iapp_len_out - receives the address of the IAPP length field.
 * Returns:    the buffer, or 0.
 * Kind:       a stack object passed to memcpy; byte stores; the assertion idiom.
 */
#include "fw.h"


u8 *ccx_iapp_alloc_frame(u8 *dev, u8 *dest, u32 type, u32 subtype, u8 **iapp_len_out)
{
    u8 snap[8];
    u8 *buf, *desc, *data, *start;
    u32 h;

    snap[0] = 170;
    snap[1] = 170;
    snap[2] = 3;
    snap[4] = 64;
    snap[5] = 150;
    snap[3] = 0;
    snap[6] = 0;
    snap[7] = 0;
    if (dest == 0)
        return 0;               /* F-182: no destination node, no frame (no assertion, v10) */
    buf = (u8 *)txrx_get_rm_buffer();
    if (buf == 0)
        return 0;
    desc = *(u8 **)(buf + 16);
    FW_ORDER();
    *(u8 **)(desc + 68) = dest;
    cmnos_memcpy(desc + 102, dest, 6);
    cmnos_memcpy(desc + 108, dev + 0x1d4, 6);
    data = *(u8 **)(desc + 76);
    FW_ORDER();
    desc[115] = 0;
    FW_ORDER();
    desc[114] = 0;
    FW_ORDER();
    start = data - 14;
    if (start < desc + 80)
        FW_ASSERT_TRAP(0x4e0751);
    desc[76] = (u32)start;
    FW_ORDER();
    h = *(u16 *)(desc + 74);
    FW_ORDER();
    desc[77] = (u32)start >> 8;
    FW_ORDER();
    h += 14;
    desc[74] = h;
    FW_ORDER();
    desc[78] = (u32)start >> 16;
    FW_ORDER();
    desc[79] = (u32)start >> 24;
    FW_ORDER();
    desc[75] = h >> 8;
    cmnos_memcpy(data, snap, 8);
    h = *(u16 *)(desc + 74) + 8;
    FW_ORDER();
    desc[74] = h;
    FW_ORDER();
    desc[75] = h >> 8;
    FW_ORDER();
    *iapp_len_out = data + 8;
    FW_ORDER();
    data[10] = type;
    FW_ORDER();
    data[11] = subtype;
    cmnos_memcpy(data + 12, dest, 6);
    cmnos_memcpy(data + 18, dev + 0x1d4, 6);
    h = *(u16 *)(desc + 74) + 16;
    FW_ORDER();
    desc[74] = h;
    FW_ORDER();
    desc[75] = h >> 8;
    return buf;
}
