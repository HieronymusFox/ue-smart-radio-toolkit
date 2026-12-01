/* fw.h - Shared types, ROM dispatch macros, compiler ordering barriers, and assertion helpers
 * used by the modified AR6002 chip-firmware C functions in this folder.
 */
#ifndef FW_H
#define FW_H

#include <stdint.h>

typedef uint8_t u8;
typedef uint16_t u16;
typedef uint32_t u32;
typedef int8_t s8;
typedef int16_t s16;
typedef int32_t s32;

#include "fw_protos.h"   /* the typed prototype of every firmware function */
#include "fw_syms.h"     /* every other function and data label of the firmware by name: written into the
                            build folder by tools/build_firmware.py at every build (BUILDING.md) */

/* CMNOS dispatch table at 0x500000: one function pointer per 4-byte slot */
#define CMNOS_SLOT(off)          (((void *const *)cmnos_api_table)[(off) / 4])
#define CMNOS_CALL(off)          ((int (*)())CMNOS_SLOT(off))
#define cmnos_memset(d, v, n)    CMNOS_CALL(0x0bc)((d), (v), (n))
#define cmnos_memcpy(d, s, n)    CMNOS_CALL(0x0c0)((d), (s), (n))
#define cmnos_printf(...)        CMNOS_CALL(0x104)(__VA_ARGS__)
#define dbglog0(tag)             CMNOS_CALL(0x1a8)(tag)
#define dbglog1(tag, a)          CMNOS_CALL(0x1ac)((tag), (a))
#define dbglog2(tag, a, b)       CMNOS_CALL(0x1b0)((tag), (a), (b))

/* Memory-mapped hardware registers (below 0x40000) */
#define FW_REG32(a)              (*(volatile u32 *)(a))

/* Compiler memory-ordering barriers (emit no instruction; preserve load/store order) */
#define FW_ORDER()               __asm__ volatile("" : : : "memory")
#define CONV02_ORDER()           __asm__ __volatile__("" ::: "memory")
#define CONV06_ORDER()           __asm__ __volatile__("" ::: "memory")
#define CONV11_ORDER()           __asm__ __volatile__("" ::: "memory")
#define CONV12_ORDER()           __asm__ volatile("" ::: "memory")

/* Keep values live or prevent compiler value propagation / load narrowing */
#define FW_OPAQUE(x)             __asm__ volatile("" : "+r"(x))
#define CONV06_USE(x)            __asm__ __volatile__("" :: "r"(x))
#define CONV07_KEEP(x)           __asm__ volatile("" :: "r"(x) : "memory")

/* TX/RX context pointer helper */
#define CONV13_TXRX()            (*(u8 **)txrx_ctx_ptr)

/* Firmware assertion traps (deliberate unaligned ROM read with MEMW barriers) */
#define FW_ASSERT_TRAP(addr) do {                                                                  \
        u32 fw_assert_a_ = (u32)(addr);                                                            \
        __asm__ volatile("memw\n\tl32i\t%0, %0, 0\n\tmemw" : "+r"(fw_assert_a_) : : "memory");    \
    } while (0)

#define CONV12_ASSERT2(rb, vb, rc, vc, off) do {                                                   \
        register u32 c12_b __asm__(rb) = (vb);                                                     \
        register u32 c12_c __asm__(rc) = (vc);                                                     \
        __asm__ volatile("memw\n\tl32i\t%0, %0, " #off "\n\tmemw"                                  \
                         : "+r"(c12_c) : "r"(c12_b) : "memory");                                   \
    } while (0)

/* Ordered load/store helpers matching the stock firmware instruction sequence */
#define FIXB_RD32(p)             ({ u32 fixb_v = *(u32 *)(p); FW_ORDER(); fixb_v; })
#define FIXB_RD16(p)             ({ u32 fixb_v = *(u16 *)(p); FW_ORDER(); fixb_v; })
#define FIXB_RD8(p)              ({ u32 fixb_v = *(u8 *)(p); FW_ORDER(); fixb_v; })
#define FIXB_WR32(p, v)          do { *(u32 *)(p) = (u32)(v); FW_ORDER(); } while (0)
#define FIXB_WR16(p, v)          do { *(u16 *)(p) = (u16)(v); FW_ORDER(); } while (0)
#define FIXB_WR8(p, v)           do { *(u8 *)(p) = (u8)(v); FW_ORDER(); } while (0)

/* Helpers used by the functions added in 2.2.1.375_hf. Names these macros use that are not defined in this file
 * (whal_table_ptr, btcoex_ctx_ptr, txrx_ctx_ptr, cmnos_api_table and the firmware functions called by name) are the
 * stock firmware image's own functions and data, at their addresses in that image. */

/* Caller's return address */
#define FW_RETURN_ADDRESS()      ((u32)__builtin_return_address(0))   /* the stock CALL0 idiom */

/* Further firmware assertion traps (deliberate faulting load with MEMW barriers) */
#define CONV01_ASSERT_AT(addr) do { \
        u32 a_ = (addr); \
        __asm__ ("" : "+r"(a_)); \
        (void)*(volatile u32 *)a_; \
        __asm__ volatile ("memw" ::: "memory"); \
    } while (0)
#define CONV06_ASSERT(badvaddr) \
    do { u32 _bad = (badvaddr); \
         __asm__ __volatile__("memw\n\tl32i\t%0, %0, 0\n\tmemw" : "+r"(_bad) :: "memory"); } while (0)
#define CONV08_ASSERT_FAULT(addr) \
    do { u32 t_; __asm__ volatile("memw\n\tl32i\t%0, %1, 0\n\tmemw" : "=r"(t_) : "r"((u32)(addr)) : "memory"); } while (0)
#define CONV13_ASSERT_LOAD(base, off) do {                                                     \
        u32 c13_b = (base);                                                                    \
        __asm__ __volatile__("memw\n\tl32i\t%0, %0, " #off "\n\tmemw" : "+r"(c13_b) :: "memory"); \
    } while (0)

/* Further compiler ordering barriers and value-keeping helpers */
#define CONV01_ORDER()  __asm__ volatile ("" ::: "memory")
#define CONV07_ORDER()  __asm__ volatile("" ::: "memory")
#define CONV07_OPAQUE(x) __asm__("" : "+r"(x))
#define CONV08_SEQ() __asm__ volatile("" ::: "memory")
#define CONV09_SEQ() __asm__ __volatile__("" ::: "memory")
#define CONV13_ORDER()           __asm__ __volatile__("" ::: "memory")
#define FIXB_STALE(reg, var)     register u32 var __asm__(reg); __asm__ volatile("" : "=r"(var))
#define FIXB_REFRESH(var)        __asm__ volatile("" : "=r"(var))
#define LASTA_REFRESH(var)       __asm__ volatile("" : "=r"(var))
#define LASTB_STALE(reg, var)    register u32 var __asm__(reg); __asm__ volatile("" : "=r"(var))

/* Context pointers and the hardware-abstraction (WHAL) function table */
#define CONV13_HAL(off)          (*(int (**)())(*(u8 **)whal_table_ptr + (off)))
#define CONV14_TXRX()            (*(u8 **)txrx_ctx_ptr)
#define CONV15_TXRX()            (*(u8 **)txrx_ctx_ptr)
#define FIXB_HAL(off)            (*(int (**)())(*(u8 **)whal_table_ptr + (off)))
#define LASTB_HAL(off)           (*(int (**)())(*(u8 **)whal_table_ptr + (off)))

/* Bluetooth coexistence context, its WHAL slot and its registers */
#define CONV23_BTC()          (*(u8 **)btcoex_ctx_ptr)
#define CONV23_W(c, off)      (*(u32 *)((c) + (off)))
#define CONV23_LD(p, off)     ({ u32 conv23_v_ = *(u32 *)((u8 *)(p) + (off)); FW_ORDER(); conv23_v_; })
#define CONV23_ST(p, off, v)  do { *(u32 *)((u8 *)(p) + (off)) = (v); FW_ORDER(); } while (0)
#define CONV23_RTBASE()       (*(u8 **)whal_table_ptr)
#define CONV23_SLOT184(b)     ((int (*)())CONV23_LD(b, 184))
#define CONV23_WB(addr, v)    do { FW_REG32(addr) = (v); (void)FW_REG32(addr); } while (0)
#define CONV23_MEMW()         __asm__ volatile("memw" : : : "memory")
#define CONV23_RAWRD(base, off) do {                                                        \
        u32 conv23_r_;                                                                      \
        __asm__ volatile("l32i\t%0, %1, %2" : "=r"(conv23_r_) : "r"(base), "i"(off) : "memory"); \
    } while (0)
#define CONV23_WEIGHTS_A(c, w)  do {                                                        \
        u8 *conv23_b_ = CONV23_RTBASE();                                                    \
        u32 conv23_a_ = CONV23_LD(c, 200);                                                  \
        int (*conv23_f_)() = CONV23_SLOT184(conv23_b_);                                     \
        u32 conv23_d_ = CONV23_LD(c, 204);                                                  \
        conv23_f_(conv23_a_, (u32)(w), conv23_d_);                                          \
        CONV23_REGS_AFTER_WEIGHTS();                                                        \
    } while (0)
#define CONV23_WEIGHTS_B(c, w)  do {                                                        \
        u8 *conv23_b_ = CONV23_RTBASE();                                                    \
        u32 conv23_a_ = CONV23_LD(c, 200);                                                  \
        u32 conv23_d_ = CONV23_LD(c, 204);                                                  \
        int (*conv23_f_)() = CONV23_SLOT184(conv23_b_);                                     \
        conv23_f_(conv23_a_, (u32)(w), conv23_d_);                                          \
        CONV23_REGS_AFTER_WEIGHTS();                                                        \
    } while (0)
#define CONV23_WEIGHTS(c, w)  CONV23_WEIGHTS_A(c, w)
#define CONV23_REGS_AFTER_WEIGHTS() do { CONV23_WB(0x13e00 + 0x22c, 0); CONV23_WB(0x13e00 + 0x210, 2); } while (0)
#define CONV24_BTC()       (*(u8 **)btcoex_ctx_ptr)
#define CONV24_W(p, off)   (*(u32 *)((u8 *)(p) + (off)))
#define CONV24_HALP()      (*(u8 **)whal_table_ptr)
#define CONV24_HAL(off)    (*(int (**)())(CONV24_HALP() + (off)))
#define CONV24_GPIO(off)   FW_REG32(0x13e00 + (off))

/* Further ordered load/store helpers matching the stock firmware instruction sequence */
#define LASTA_RD32(p)            ({ u32 lasta_v = *(u32 *)(p); FW_ORDER(); lasta_v; })
#define LASTA_RD16(p)            ({ u32 lasta_v = *(u16 *)(p); FW_ORDER(); lasta_v; })
#define LASTA_RD8(p)             ({ u32 lasta_v = *(u8 *)(p); FW_ORDER(); lasta_v; })
#define LASTA_WR32(p, v)         do { *(u32 *)(p) = (u32)(v); FW_ORDER(); } while (0)
#define LASTA_WR16(p, v)         do { *(u16 *)(p) = (u16)(v); FW_ORDER(); } while (0)
#define LASTA_WR8(p, v)          do { *(u8 *)(p) = (u8)(v); FW_ORDER(); } while (0)
#define LASTB_RD32(p)            ({ u32 lastb_v = *(u32 *)(p); FW_ORDER(); lastb_v; })
#define LASTB_RD16(p)            ({ u32 lastb_v = *(u16 *)(p); FW_ORDER(); lastb_v; })
#define LASTB_RD8(p)             ({ u32 lastb_v = *(u8 *)(p); FW_ORDER(); lastb_v; })
#define LASTB_WR32(p, v)         do { *(u32 *)(p) = (u32)(v); FW_ORDER(); } while (0)
#define LASTB_WR16(p, v)         do { *(u16 *)(p) = (u16)(v); FW_ORDER(); } while (0)
#define LASTB_WR8(p, v)          do { *(u8 *)(p) = (u8)(v); FW_ORDER(); } while (0)

#endif
