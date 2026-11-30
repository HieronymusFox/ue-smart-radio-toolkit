/*------------------------------------------------------------------------------ */
/* <copyright file="hif_internal.h" company="Atheros"> */
/*    Copyright (c) 2004-2007 Atheros Corporation.  All rights reserved. */
/*  */
/* This program is free software; you can redistribute it and/or modify */
/* it under the terms of the GNU General Public License version 2 as */
/* published by the Free Software Foundation; */
/* */
/* Software distributed under the License is distributed on an "AS */
/* IS" basis, WITHOUT WARRANTY OF ANY KIND, either express or */
/* implied. See the License for the specific language governing */
/* rights and limitations under the License. */
/* */
/* */
/*------------------------------------------------------------------------------ */
/*============================================================================== */
/* internal header file for hif layer */
/* */
/* Author(s): ="Atheros" */
/*============================================================================== */
#include "a_config.h"
#include "athdefs.h"
#include "a_types.h"
#include "a_osapi.h"
#include "hif.h"

#define MANUFACTURER_ID_AR6001_BASE        0x100
#define MANUFACTURER_ID_AR6002_BASE        0x200
#define MANUFACTURER_ID_AR6003_BASE        0x300
#define FUNCTION_CLASS                     0x0
#define MANUFACTURER_CODE                  0x271

#if LINUX_VERSION_CODE < KERNEL_VERSION(2, 6, 27)
#include <asm/semaphore.h>
#else
#include <linux/semaphore.h>
#endif

#define BUS_REQUEST_MAX_NUM                64

#define SDIO_CLOCK_FREQUENCY_DEFAULT       25000000
#define SDWLAN_ENABLE_DISABLE_TIMEOUT      20
#define FLAGS_CARD_ENAB                    0x02
#define FLAGS_CARD_IRQ_UNMSK               0x04

#define HIF_MBOX_BLOCK_SIZE                128
#define HIF_MBOX_BASE_ADDR                 0x800
#define HIF_MBOX_WIDTH                     0x800
#define HIF_MBOX0_BLOCK_SIZE               1
#define HIF_MBOX1_BLOCK_SIZE               HIF_MBOX_BLOCK_SIZE
#define HIF_MBOX2_BLOCK_SIZE               HIF_MBOX_BLOCK_SIZE
#define HIF_MBOX3_BLOCK_SIZE               HIF_MBOX_BLOCK_SIZE

/* correction 0221: both macros parenthesized, the argument too */
#define HIF_MBOX_START_ADDR(mbox)                        \
    (HIF_MBOX_BASE_ADDR + (mbox) * HIF_MBOX_WIDTH)

#define HIF_MBOX_END_ADDR(mbox)	                         \
    (HIF_MBOX_START_ADDR(mbox) + HIF_MBOX_WIDTH - 1)

typedef struct bus_request {
    struct bus_request *next;       /* link list of available requests */
    struct bus_request *inusenext;  /* link list of in use requests */
    struct compat_semaphore sem_req;
    A_UINT32 address;               /* request data */
    A_UCHAR *buffer;
    A_UINT32 length;
    A_UINT32 request;
    void *context;
    A_STATUS status;
} BUS_REQUEST;

struct hif_device {
    struct sdio_func *func;
    spinlock_t asynclock;
    struct task_struct* async_task;             /* task to handle async commands */
    struct compat_semaphore sem_async;                 /* wake up for async task */
    int    async_shutdown;                      /* stop the async task */
    struct completion async_completion;          /* thread completion */
    BUS_REQUEST   *asyncreq;                    /* request for async tasklet */
    BUS_REQUEST   *asyncreq_tail;               /* last queued request; valid while asyncreq is not NULL */
    BUS_REQUEST *taskreq;                       /*  async tasklet data */
    spinlock_t lock;
    BUS_REQUEST *s_busRequestFreeQueue;         /* free list */
    BUS_REQUEST busRequest[BUS_REQUEST_MAX_NUM]; /* available bus requests */
    void     *claimedContext;
    HTC_CALLBACKS htcCallbacks;
    A_UINT8     *dma_buffer;
	A_BOOL   is_suspend;
    atomic_t   irqHandling;                     /* 1 while hifIRQHandler runs the DSR (HIFMaskInterrupt waits) */
    struct mutex dsr_mutex;                     /* one run of the DSR at a time: the card interrupt's or the fallback's */
    struct delayed_work irqpoll_work;           /* the fallback for a card interrupt that did not arrive */
    unsigned long irq_count;                    /* card interrupts handled */
    unsigned long irqpoll_seen;                 /* irq_count at the fallback's last run */
    atomic_t   irq_claimed;                     /* 1 between HIFUnMaskInterrupt and HIFMaskInterrupt (0265: atomic_t) */
    struct task_struct *poll_task;              /* fallback worker running DSR on this device */
    int        poll_streak;                     /* fallback runs in a row that recovered frames */
    atomic_t   pollRunning;                     /* 1 while the fallback may be in the DSR (HIFMaskInterrupt waits) */
    int        func_disabled;                   /* 0221: the SDIO function was disabled (hifDisableFunc) */
    int        async_closed;                    /* 0223: the async thread has left; nothing more is queued (asynclock) */
};

#define HIF_DMA_BUFFER_SIZE (32 * 1024)
#define CMD53_FIXED_ADDRESS 1
#define CMD53_INCR_ADDRESS  2
