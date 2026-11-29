/* txrx_build_pool.c - FIXED C for the stock function txrx_build_pool: clears the 48 buffer descriptors and hands them out: 14 to the receive ring list, 10 host buffers, 5 management buffers, 11 small buffers and the one RM buffer (fix F-191) */
/*
 * @replaces txrx_build_pool 0x51f720
 * @fix F-191 resize the MAC receive ring inside the existing 11,952-byte txrx_rx_ring_bufs arena from 21
 *      slots of 0x238 bytes (520-byte payload) to 14 slots of 0x350 bytes (800-byte payload, 16-byte aligned;
 *      11,872 <= 11,952 bytes) so 501..780-byte beacons fit in one RX buffer while keeping 7 full-MTU frames
 *      of streaming queue depth. Trigger: fixes\hints\txrx_build_pool.py (every call uses the new ring geometry).
 *
 * Stock:      0x51f720 (code view 0x91f720), 339 bytes, text/txrxrx.S
 * What:       memset(txrx_buf_desc, 0, 0x480) (48 descriptors of 24 bytes). ctx = the txrx context.
 *             Receive list (head ctx+204, tail pointer ctx+208): 21 descriptors (stock) / 14 (fixed), buffer
 *             (word +16) = the next 0x238 (stock) / 0x350 (fixed) bytes of txrx_rx_ring_bufs, the free count
 *             (byte ctx+0x3a9) += 1, appended (word +20 = 0).
 *             Host buffers: 10 descriptors, buffer = the next 0x67c bytes of txrx_host_buf_arena, u16 +8 =
 *             0x62c, each handed over with txrx_host_buf_return(desc, txrx_ac_htc_endpoint[0]).
 *             Management list (ctx+180/184, count byte ctx+188): 5 descriptors of 0x148 bytes of
 *             txrx_mgmt_bufs, each logged (dbglog 0x50010000, buffer). Small list (ctx+192/196, count byte
 *             ctx+200): 11 descriptors of 120 bytes of txrx_small_bufs, logged (0x50020000, buffer).
 *             The last descriptor is the RM buffer: ctx+0x9b0 = it, ctx+0x9a8 = 0, its word 0 = 0, u16 +8 =
 *             0x224, word +16 = txrx_rm_buf and word +4 = txrx_rm_buf + 94; cmnos slot 0x208 (31, ...) closes
 *             (the registration of HTC endpoint 31's buffer). The four arenas' addresses are rounded down to
 *             16 bytes as the stock code does (they are aligned already).
 * Parameters: wlan - passed by the caller, not read.
 * Returns:    nothing.
 * Kind:       counted loops (LOOPGTZ and branches); stores in the stock order; calls.
 */
#include "fw.h"

#define ALIGN16(sym) ((u8 *)(((u32)(sym) >> 4) << 4))

void txrx_build_pool(void *wlan)
{
    u8 *host = ALIGN16(txrx_host_buf_arena);
    u8 *ring = ALIGN16(txrx_rx_ring_bufs);
    u8 *small = ALIGN16(txrx_small_bufs);
    u8 *mgmt = ALIGN16(txrx_mgmt_bufs);
    u8 *desc = txrx_buf_desc;
    u8 *ctx, *tail, *rm;
    u32 n;
    int i;
    int (*reg)();

    cmnos_memset(desc, 0, 0x480);
    ctx = (u8 *)FIXB_RD32(txrx_ctx_ptr);
    FIXB_WR32(ctx + 204, 0);
    FIXB_WR32(ctx + 208, ctx + 204);
    for (i = 14; i > 0; i--) {
        FIXB_WR32(desc + 16, ring);
        n = FIXB_RD8(ctx + 0x329 + 128);
        FIXB_WR8(ctx + 0x329 + 128, n + 1);
        ctx = (u8 *)FIXB_RD32(txrx_ctx_ptr);
        ring += 0x350;
        tail = (u8 *)FIXB_RD32(ctx + 208);
        FIXB_WR32(desc + 20, 0);
        FIXB_WR32(tail, desc);
        FIXB_WR32(ctx + 208, desc + 20);
        desc += 24;
    }
    for (i = 0; i != 10; i++) {
        FIXB_WR32(desc + 16, host);
        FIXB_WR16(desc + 8, 0x62c);
        txrx_host_buf_return(desc, *(u32 *)txrx_ac_htc_endpoint);
        desc += 24;
        host += 0x67c;
    }
    ctx = (u8 *)FIXB_RD32(txrx_ctx_ptr);
    FIXB_WR32(ctx + 180, 0);
    FIXB_WR32(ctx + 184, ctx + 180);
    for (i = 0; i != 5; i++) {
        FIXB_WR32(desc + 16, mgmt);
        dbglog1(0x50010000, mgmt);
        ctx = (u8 *)FIXB_RD32(txrx_ctx_ptr);
        mgmt += 0x148;
        tail = (u8 *)FIXB_RD32(ctx + 184);
        FIXB_WR32(desc + 20, 0);
        FIXB_WR32(tail, desc);
        FIXB_WR32(ctx + 184, desc + 20);
        n = FIXB_RD8(ctx + 188);
        FIXB_WR8(ctx + 188, n + 1);
        desc += 24;
    }
    ctx = (u8 *)FIXB_RD32(txrx_ctx_ptr);
    FIXB_WR32(ctx + 192, 0);
    FIXB_WR32(ctx + 196, ctx + 192);
    for (i = 0; i != 11; i++) {
        FIXB_WR32(desc + 16, small);
        dbglog1(0x50020000, small);
        small += 120;
        ctx = (u8 *)FIXB_RD32(txrx_ctx_ptr);
        tail = (u8 *)FIXB_RD32(ctx + 196);
        FIXB_WR32(desc + 20, 0);
        FIXB_WR32(tail, desc);
        FIXB_WR32(ctx + 196, desc + 20);
        n = FIXB_RD8(ctx + 200);
        FIXB_WR8(ctx + 200, n + 1);
        desc += 24;
    }
    reg = CMNOS_CALL(0x208);
    FW_ORDER();
    ctx = (u8 *)FIXB_RD32(txrx_ctx_ptr) + 0x7b0;
    rm = ALIGN16(txrx_rm_buf);
    FIXB_WR32(ctx + 0x200, desc);
    FIXB_WR32(ctx + 0x1f8, 0);
    FIXB_WR32(desc, 0);
    FIXB_WR16(desc + 8, 0x224);
    FIXB_WR32(desc + 16, rm);
    FIXB_WR32(desc + 4, rm + 94);
    reg(31, rm + 94, 0x7b0);
}
