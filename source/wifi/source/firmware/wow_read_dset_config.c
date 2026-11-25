/* wow_read_dset_config.c - FIXED C for the stock function wow_read_dset_config: reads the Wake-on-WLAN pin configuration from DataSet 0x90 (fix F-058) */
/*
 * @replaces wow_read_dset_config 0x523b94
 * @fix F-058 the read of DataSet 0x90 is limited to the 256-byte stack buffer (only its first 4 bytes are used);
 *            stock passed the DataSet's own size (cmnos slot 0x174, 0x523bb9) unchanged as the length of the read
 *            into the buffer (slot 0x170, 0x523bc5 mov.n a12, a10), so a DataSet over 256 bytes wrote past the
 *            buffer over the frame
 * Trigger:    a stock read (slot 0x170) of more than 256 bytes (fixes\hints\wow_read_dset_config.py)
 *
 * Stock:      0x523b94 (code view 0x923b94), 86 bytes, text/unassigned_520000.S
 * What:       a 256-byte stack buffer is set from wow_dset_zero_buf (a direct call of the ROM's cmnos_memcpy);
 *             cmnos slot 0x16c(0x90, &handle) opens DataSet 0x90 (nonzero -> -1); slot 0x174(handle) gives its
 *             size; slot 0x170(handle, 0, size, buf) reads it (nonzero -> -1); then the first 4 bytes go to
 *             *wow_ctx_ptr + 16 (pin enabled, pin configured, u16 pin number) through slot 0xc0; 0.
 * Parameters: none.
 * Returns:    0, or -1 when the DataSet is missing or unreadable.
 * Kind:       calls through the cmnos table with stack objects.
 *             FLAW (suspected): the DataSet's size goes to the read as it is, not bounded to the 256-byte
 *             buffer (whether the ROM's read routine bounds it was not read).
 */
#include "fw.h"

int wow_read_dset_config(void)
{
    u8 buf[256];
    u32 handle;
    u32 size;

    (cmnos_memcpy)(buf, wow_dset_zero_buf, 0x100);     /* the ROM function itself, not the slot macro */
    if (CMNOS_CALL(0x16c)(0x90, &handle) != 0)
        return -1;
    size = CMNOS_CALL(0x174)(handle);
    if (size > 0x100)
        size = 0x100;
    if (CMNOS_CALL(0x170)(handle, 0, size, buf) != 0)
        return -1;
    cmnos_memcpy(*(u8 **)wow_ctx_ptr + 16, buf, 4);
    return 0;
}
