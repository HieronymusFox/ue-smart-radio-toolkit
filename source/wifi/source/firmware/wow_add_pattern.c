/* wow_add_pattern.c - FIXED C for the stock function wow_add_pattern: stores a Wake-on-WLAN pattern filter in the first free slot (fix F-057) */
/*
 * @replaces wow_add_pattern 0x523978
 * @fix F-057 a pattern size cmd[1] above 64 (the room of the mask and pattern arrays) is refused: the count byte
 *            ctx+30 is put back and nothing more is written, as the full-table return leaves it; stock stored the
 *            size (0x5239b7) and copied up to 255 bytes into each 64-byte array (0x5239cc and 0x5239dd, the two cmnos
 *            memcpy calls), over the next slot and, for the last slot, past the 0x231-byte context
 * Trigger:    a stock memcpy of more than 64 bytes (fixes\hints\wow_add_pattern.py)
 *
 * Stock:      0x523978 (code view 0x923978), 106 bytes, text/wow.S
 * What:       ctx = *wow_ctx_ptr; n = byte ctx+30 (filters in use); byte ctx+28 (list in use) = 1; n == 4 ->
 *             nothing more. Else the first of the four 132-byte slots ctx+32+132*i whose valid byte is 0 (if
 *             none, the last slot with id 4); n + 1 to ctx+30; slot: +1 id = i, +2 size = cmd[1], +0 valid
 *             = 1, +3 offset = cmd[2]; memcpy(slot+68, cmd+3, cmd[1]) (the pattern), memcpy(slot+4,
 *             cmd+3+cmd[1], cmd[1]) (the mask), cmd[1] read again after the first copy.
 * Parameters: cmd - the WMI ADD_WOW_PATTERN body {u8 list_id; u8 size; u8 offset; pattern[size]; mask[size]}; unused_a3 - loaded by the callers, not read.
 * Returns:    nothing.
 * Kind:       a slot search (LOOPGTZ in the stock) and two copies through the cmnos table. The loads of cmd
 *             stay after the stores that precede them in the stock (the pointers may alias).
 *             FLAW: size is not bounded to 64, the room of each array; with all four slots in use but the
 *             count below 4 the last slot is overwritten and its id set to 4.
 */
#include "fw.h"

void wow_add_pattern(u8 *cmd, u32 unused_a3)
{
    u8 *ctx = *(u8 **)wow_ctx_ptr;
    u32 n = ctx[30];
    u32 i = 0;
    u8 *slot;
    u32 size, off;

    FW_ORDER();
    ctx[28] = 1;
    if (n == 4)
        return;
#pragma GCC unroll 1
    for (i = 0; i < 4; i++) {   /* none free: slot stays the last one, i = 4 */
        slot = ctx + 32 + i * 132;
        if (slot[0] == 0)
            break;
    }
    FW_ORDER();
    ctx[30] = (u8)(n + 1);
    FW_ORDER();
    slot[1] = (u8)i;
    FW_ORDER();
    size = cmd[1];
    if (size > 64) {
        ctx[30] = (u8)n;
        return;
    }
    slot[2] = (u8)size;
    FW_ORDER();
    off = cmd[2];
    slot[0] = 1;
    FW_ORDER();
    slot[3] = (u8)off;
    FW_ORDER();
    cmnos_memcpy(slot + 68, cmd + 3, size);
    size = cmd[1];
    cmnos_memcpy(slot + 4, cmd + size + 3, size);
}
