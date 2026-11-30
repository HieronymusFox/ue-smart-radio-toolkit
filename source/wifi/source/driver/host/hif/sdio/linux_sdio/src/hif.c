/*------------------------------------------------------------------------------ */
/* <copyright file="hif.c" company="Atheros"> */
/*    Copyright (c) 2004-2008 Atheros Corporation.  All rights reserved. */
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
/* HIF layer reference implementation for Linux Native MMC stack */
/* */
/* Author(s): ="Atheros" */
/*============================================================================== */
#include <linux/mmc/card.h>
#include <linux/mmc/mmc.h>
#include <linux/mmc/host.h>
#include <linux/mmc/sdio_func.h>
#include <linux/mmc/sdio_ids.h>
#include <linux/mmc/sdio.h>             /* 0234: SD_IO_RW_DIRECT, SDIO_CCCR_IENx */
#include <linux/kthread.h>
#include <linux/sched.h>
#include <linux/moduleparam.h>
#include <linux/mutex.h>
#include <linux/workqueue.h>
#include <linux/jiffies.h>
#include <asm/irq.h>                    /* 0240: NR_IRQS */
/* by default setup a bounce buffer for the data packets, if the underlying host controller driver
   does not use DMA you may be able to skip this step and save the memory allocation and transfer time */
#define HIF_USE_DMA_BOUNCE_BUFFER 1
#include "hif_internal.h"
#include "hif_mx_sdhci.h"     /* 0266 */

/* ATHENV */
#ifdef ANDROID_ENV
#ifdef CONFIG_HAS_WAKELOCK
#include <linux/wakelock.h>
extern struct wake_lock ar6k_init_wake_lock;
#endif
#endif
/* ATHENV */
#if LINUX_VERSION_CODE >= KERNEL_VERSION(2,6,27) && defined(CONFIG_PM)
#define dev_to_sdio_func(d)	container_of(d, struct sdio_func, dev)
#define to_sdio_driver(d)      container_of(d, struct sdio_driver, drv)
static int hifDeviceSuspend(struct device *dev);
static int hifDeviceResume(struct device *dev);
#endif /* CONFIG_PM */
static int hifDeviceInserted(struct sdio_func *func, const struct sdio_device_id *id);
static void hifDeviceRemoved(struct sdio_func *func);
static HIF_DEVICE *addHifDevice(struct sdio_func *func);
static HIF_DEVICE *getHifDevice(struct sdio_func *func);
static void delHifDevice(HIF_DEVICE * device);

/* Real-time priority of the "AR6K Async" thread, through which every SDIO transfer passes.
 * 1 = SCHED_FIFO priority 1, the class and level of the MMC core's SDIO interrupt thread
 * (ksdioirqd) that waits on this thread; 2..99 = that SCHED_FIFO priority; 0 = leave the
 * thread on ordinary scheduling (the behavior before this change).  Read once, when the
 * thread starts. */
static int asyncprio = 1;
module_param(asyncprio, int, 0444);
/* 1 = a synchronous request is carried out by the thread that makes it, holding the host;
 * 0 = it is queued to the "AR6K Async" thread and waited for (the behavior before this
 * change).  Asynchronous requests always go through the thread. */
static int syncdirect = 1;
module_param(syncdirect, int, 0444);
/* Fallback for a card interrupt that does not arrive: every irqpoll_ms milliseconds, if no
 * card interrupt was handled meanwhile, the service routine is run once from a work item.
 * 0 = no fallback (the behavior before this change).  Read when interrupts are unmasked.
 * 0249: default 100, the value the package's load script sets (it was 1000 here). */
static int irqpoll_ms = 100;
module_param(irqpoll_ms, int, 0444);
/* times the fallback ran the service routine, and packet-sized reads made during those runs
 * (frames that were waiting in the chip with no interrupt handled); read-only */
static unsigned int irqpoll_runs;
module_param(irqpoll_runs, uint, 0444);
static unsigned int irqpoll_recovered;
module_param(irqpoll_recovered, uint, 0444);
/* 0261: irqpoll_classify: 1 = each fallback run first reads the SD host's card-interrupt state (hifIrqSnapshot: the host
 * claimed, so no command or transfer runs), and a run that then recovers a frame is counted in one irqpoll_cls_*
 * counter by that state (hifIrqClassify gives the exact meaning of each); 0 = nothing is read or counted (the poll as
 * before). Read at each run. The counters count runs that recovered at least one frame (irqpoll_recovered counts the
 * frames); the first 20 such runs after load are also printed with the register values. Read only. */
static int irqpoll_classify = 0;
module_param(irqpoll_classify, int, 0644);
static unsigned int irqpoll_cls_late;
module_param(irqpoll_cls_late, uint, 0444);
static unsigned int irqpoll_cls_masked;
module_param(irqpoll_cls_masked, uint, 0444);
static unsigned int irqpoll_cls_lost;
module_param(irqpoll_cls_lost, uint, 0444);
static unsigned int irqpoll_cls_chip;
module_param(irqpoll_cls_chip, uint, 0444);
static unsigned int irqpoll_cls_unknown;
module_param(irqpoll_cls_unknown, uint, 0444);
static unsigned int irqpoll_cls_printed;
static void hifIrqPollWork(struct work_struct *work);
/* 0 = a transfer uses the caller's buffer when it lies in directly mapped kernel memory, which
 * is all this programmed-I/O host needs; 1 = always copy through the bounce buffer (the
 * behavior before this change; needed for a host that maps buffers for DMA). */
static int bounce = 0;
module_param(bounce, int, 0444);
/* 0222: 1 = an asynchronous request is back in the pool before its completion runs; 0 = after (as before) */
static int hif_free_first = 1;
module_param(hif_free_first, int, 0644);
/* 0223: 1 = requests still queued when the async thread stops are completed (A_ECANCELED), HIFMaskInterrupt waits
 * for the transmit queue to empty, HIFShutDownDevice stops the thread and disables the function; 0 = as before */
static int hif_shutdown_drain = 1;
module_param(hif_shutdown_drain, int, 0444);
/* 0234: 1 = the card's interrupt enables (CCCR IENx) are written to 0 before sdio_release_irq stops the MMC core's
 * SDIO interrupt thread, so no card interrupt can wake that thread during the stop; 0 = as before */
static int hif_ienx_first = 1;
module_param(hif_ienx_first, int, 0644);
/* 0240: mx_sdhci (this radio's SD host driver) counts its card-interrupt enables (sdhci_host.sdio_enable) and writes
 * the hardware only on 0 <-> 1. A card interrupt that wakes the MMC core's SDIO interrupt thread while the host is held
 * here at unload makes that thread leave on the abort without its re-enable, and its exit disables once more: the
 * count stays at -1, and every later load skips the hardware enable (measured on the radio 2026-11-27 19:43,
 * 99_dataset_interrupt_loss.md section 6).
 * hif_ienx_release: 1 = after 0234's IENx clear the host is given back until the interrupt thread has finished any run
 *   it was woken for (it then re-enables and sleeps), and only then is the IRQ released; 0 = 0234 as before
 * hif_count_repair: 1 = at load, a negative count left by an earlier unload is brought back to 0 (through the host's
 *   own enable call, which only counts at -1 -> 0) before the IRQ is claimed; 0 = not looked at
 * hif_irq_rearm: 1 = at run time, when the fallback poll recovered frames in 3 runs in a row with no card interrupt
 *   handled and the count reads 0, the card interrupt is enabled once; 0 = never
 *   0255: a count of 0 alone does not mean "hardware enable off, thread asleep": it is also exactly the state the
 *   host's ISR leaves when it has just disabled the card interrupt and woken the SDIO interrupt thread, which then waits
 *   for the host the poll holds (0240's "a re-arm at count 0 cannot double-count a pending run" was wrong). So 1 now
 *   also needs that thread asleep in its idle wait (TASK_INTERRUPTIBLE); 2 = as v13 (count 0 is enough)
 * hif_count_repaired, hif_irq_rearmed: how many times each acted (read only) */
static int hif_ienx_release = 1;
module_param(hif_ienx_release, int, 0644);
static int hif_count_repair = 1;
module_param(hif_count_repair, int, 0644);
static int hif_irq_rearm = 1;
module_param(hif_irq_rearm, int, 0644);
static unsigned int hif_count_repaired;
module_param(hif_count_repaired, uint, 0444);
static unsigned int hif_irq_rearmed;
module_param(hif_irq_rearmed, uint, 0444);
/* 0240: mx_sdhci's private host structure, this kernel only (2.6.26.8-rt16, squeezeos mx_sdhci.h, read 2026-11-27 and
 * measured on the radio by sdhcpeek): .mmc at +4, .irq at +120, .sdio_enable at +128. Returns the counter's address,
 * or NULL when the structure does not look like that one (then nothing is done). */
/* 0266: the fields by name from a private copy of mx_sdhci.h's struct sdhci_host (hif_mx_sdhci.h), whose offsets are
 * checked at build time against the numbers above (hif_mx_sdhci_layout_check); the run-time checks stay. */
static int *hifSdioEnableCount(struct mmc_host *host)
{
    struct hif_mx_sdhci_host *sh;
    int irq;

    hif_mx_sdhci_layout_check();        /* 0266: compile time only, no code */
    if ((host == NULL) || !(host->caps & MMC_CAP_SDIO_IRQ) ||
        (host->ops == NULL) || (host->ops->enable_sdio_irq == NULL)) {
        return NULL;
    }
    sh = (struct hif_mx_sdhci_host *)mmc_priv(host);
    if (sh->mmc != host) {
        return NULL;
    }
    irq = sh->irq;
    if ((irq <= 0) || (irq >= NR_IRQS)) {
        return NULL;
    }
    return &sh->sdio_enable;
}
/* 0255: the MMC core's SDIO interrupt thread (ksdiorqd) is asleep in its idle wait. It sets TASK_INTERRUPTIBLE before
 * its re-enable and schedule_timeout (drivers/mmc/core/sdio_irq.c 133-137); woken by the host's ISR it is TASK_RUNNING,
 * and while it waits for the host (__mmc_claim_host) or sleeps after an error (ssleep) it is TASK_UNINTERRUPTIBLE.
 * Not told apart: the thread blocked on the host's spinlock inside its own re-enable keeps TASK_INTERRUPTIBLE
 * (PREEMPT_RT, kernel/rtmutex.c rt_set_current_blocked_state); it has then handled the interrupt, so irq_count has
 * moved and the caller does not re-arm, unless that run found no function interrupt pending. Called with the host held
 * and sdio_irqs > 0: the thread exists and cannot be stopped meanwhile (sdio_release_irq, which stops it, needs the
 * host). A plain read of another task's state: a stale value can only make the caller skip a re-arm (tried again three
 * poll runs later) or act as v13 did. */
static int hifIrqThreadAsleep(struct mmc_host *host)
{
    struct task_struct *t = host->sdio_irq_thread;

    return (t != NULL) && !IS_ERR(t) && (t->state == TASK_INTERRUPTIBLE);
}
/* 0256: the patched kernel (kernel #2, sdio_p1_v3: kernel_patches 0002) makes mx_sdhci's card-interrupt enable count
 * idempotent (0/1): the count cannot go below 0, so 0240's three stock-kernel workarounds have nothing to do there.
 * hif_kernel_force: -1 = find out by a probe at the first interrupt unmask (default); 0 = treat the kernel as stock;
 *   1 = treat it as patched. Read once, at that unmask.
 * hif_kernel_fixed (read only): -1 = not known (the probe could not run; treated as stock), 0 = stock counting,
 *   1 = idempotent count. When 1: hif_count_repair and hif_irq_rearm act as 0, and HIFMaskInterrupt skips the
 *   hif_ienx_release tick wait (0234's single tick as before). When 0 or -1 everything is as before. */
static int hif_kernel_force = -1;
module_param(hif_kernel_force, int, 0444);
static int hif_kernel_fixed = -1;
module_param(hif_kernel_fixed, int, 0444);
/* 0256: mx_sdhci's register base and its clock flag, this kernel's layout only (disassembly of sdhci_enable_sdio_irq in
 * both kernel trees, 2026-11-30: priv = mmc + 640; .sdio_enable +128, .ioaddr +144, .plat_data +216;
 * plat_data->clk_flg +20). NULL unless hifSdioEnableCount recognises the structure (.mmc back-pointer, .irq in range),
 * .ioaddr is a page-aligned mapping above the direct-mapped memory (an I/O mapping) and .plat_data points into the
 * direct-mapped memory (the board's static data). Only read here; never written. */
static void __iomem *hifSdhciRegs(struct mmc_host *host, int **clk_flg)
{
    struct hif_mx_sdhci_host *sh;
    unsigned long io, pd;

    if (hifSdioEnableCount(host) == NULL) {
        return NULL;
    }
    /* 0266: by name (hif_mx_sdhci.h); the same checks as before */
    sh = (struct hif_mx_sdhci_host *)mmc_priv(host);
    io = (unsigned long)sh->ioaddr;
    pd = (unsigned long)sh->plat_data;
    if ((io == 0) || (io & ~PAGE_MASK) || (io < (unsigned long)high_memory) ||
        !virt_addr_valid(pd) || !virt_addr_valid(pd + HIF_MX_SDHCI_CLK_FLG_END)) {
        return NULL;
    }
    if (clk_flg != NULL) {
        *clk_flg = (int *)&((struct mxc_mmc_platform_data *)pd)->clk_flg;
    }
    return (void __iomem *)io;
}
/* 0256: decide hif_kernel_fixed, once. With the host held, before sdio_claim_irq (no interrupt thread: sdio_irqs == 0,
 * and with the count at 0 the hardware card-interrupt enable is off, so the ISR does not touch the count). Stock
 * mx_sdhci counts: enable(0) at 0 leaves -1 without writing the hardware (it writes only when the result is 0), and
 * enable(1) at -1 gives 0, again without a write. The patched one returns at once on enable(0) at 0. Read in the
 * disassembly of both kernel trees: neither probe call writes a register. A count already below 0 is stock (no probe).
 * The probe runs only when the whole layout is recognised (hifSdhciRegs); otherwise the kernel stays "not known". */
static void hifKernelProbe(struct mmc_host *host)
{
    int *count = hifSdioEnableCount(host);
    int was;

    if (hif_kernel_fixed >= 0) {
        return;
    }
    if ((hif_kernel_force == 0) || (hif_kernel_force == 1)) {
        hif_kernel_fixed = hif_kernel_force;
    } else if ((count == NULL) || (hifSdhciRegs(host, NULL) == NULL) || (host->sdio_irqs != 0)) {
        printk(KERN_WARNING "AR6000: SDIO host structure not recognised: the kernel is treated as stock\n");
        return;     /* stays -1: treated as stock; tried again at the next unmask */
    } else if (*count < 0) {
        hif_kernel_fixed = 0;
    } else if (*count == 0) {
        host->ops->enable_sdio_irq(host, 0);
        was = *count;
        if (was == 0) {
            hif_kernel_fixed = 1;
        } else {
            host->ops->enable_sdio_irq(host, 1);
            hif_kernel_fixed = 0;
            if (*count != 0) {
                printk(KERN_WARNING "AR6000: SDIO enable count probe: %d after disable, %d after enable\n", was, *count);
            }
        }
    } else {
        printk(KERN_WARNING "AR6000: SDIO enable count is %d with no interrupt claimed: the kernel is treated as stock\n",
               *count);
        return;
    }
    printk(KERN_INFO "AR6000: SDIO host enable count %s%s: count repair, re-arm and unload tick wait %s\n",
           hif_kernel_fixed ? "idempotent (patched kernel)" : "counting (stock kernel)",
           ((hif_kernel_force == 0) || (hif_kernel_force == 1)) ? ", forced by hif_kernel_force" : "",
           hif_kernel_fixed ? "off" : "as set");
}
#define HIF_NEEDS_BOUNCE(buf, len) \
    (bounce || !virt_addr_valid(buf) || !virt_addr_valid((A_UCHAR *)(buf) + (len) - 1))


/* ------ Static Variables ------ */
static const struct sdio_device_id ar6k_id_table[] = {
    {  SDIO_DEVICE(MANUFACTURER_CODE, (MANUFACTURER_ID_AR6002_BASE | 0x0))  },
    {  SDIO_DEVICE(MANUFACTURER_CODE, (MANUFACTURER_ID_AR6002_BASE | 0x1))  },
    {  SDIO_DEVICE(MANUFACTURER_CODE, (MANUFACTURER_ID_AR6003_BASE | 0x0))  },
    { /* null */                                         },
};
MODULE_DEVICE_TABLE(sdio, ar6k_id_table);

static struct sdio_driver ar6k_driver = {
	.name = "ar6k_wlan",
	.id_table = ar6k_id_table,
	.probe = hifDeviceInserted,
	.remove = hifDeviceRemoved,
        };

#if LINUX_VERSION_CODE >= KERNEL_VERSION(2,6,27) && defined(CONFIG_PM)
/* New suspend/resume based on linux-2.6.32
 * Need to patch linux-2.6.32 with mmc2.6.32_suspend.patch
 * Need to patch with msmsdcc2.6.29_suspend.patch for msm_sdcc host
     */
#if LINUX_VERSION_CODE >= KERNEL_VERSION(2,6,29)
static struct dev_pm_ops ar6k_device_pm_ops = {
#else
static struct pm_ops ar6k_device_pm_ops = {
#endif 
    .suspend = hifDeviceSuspend,
    .resume = hifDeviceResume,
};
#endif /* CONFIG_PM */

/* make sure we only unregister when registered. */
static int registered = 0;

OSDRV_CALLBACKS osdrvCallbacks;
/* correction 0221: onebitmode and busspeedlow (defined in ar6000_drv.c) are not used by this HIF: the MMC
 * core sets bus width and clock.  The dead extern declarations are gone; the parameters stay accepted. */
extern A_UINT32 debughif;

#ifdef DEBUG
#define ATH_DEBUG_ERROR 1
#define ATH_DEBUG_WARN  2
#define ATH_DEBUG_TRACE 3
#define _AR_DEBUG_PRINTX_ARG(arg...) arg
#define AR_DEBUG_PRINTF(lvl, args)\
    {if (lvl <= debughif)\
        A_PRINTF(KERN_ALERT _AR_DEBUG_PRINTX_ARG args);\
    }
#define AR_DEBUG_ASSERT(test) do {               \
    if (!(test)) {                               \
        AR_DEBUG_PRINTF(ATH_DEBUG_ERROR, ("Debug Assert Caught, File %s, Line: %d, Test:%s \n",__FILE__, __LINE__,#test));         \
    }                                            \
} while(0)
#else
#define AR_DEBUG_PRINTF(lvl, args)
#define AR_DEBUG_ASSERT(test)
#endif

static BUS_REQUEST *hifAllocateBusRequest(HIF_DEVICE *device);
static void hifFreeBusRequest(HIF_DEVICE *device, BUS_REQUEST *busrequest);
static void ResetAllCards(void);

/* ------ Functions ------ */
A_STATUS HIFInit(OSDRV_CALLBACKS *callbacks)
{
    int status;
    AR_DEBUG_ASSERT(callbacks != NULL);

    /* store the callback handlers */
    osdrvCallbacks = *callbacks;

    /* Register with bus driver core */
    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: HIFInit registering\n"));
#if LINUX_VERSION_CODE >= KERNEL_VERSION(2,6,27) && defined(CONFIG_PM)
    if (callbacks->deviceSuspendHandler && callbacks->deviceResumeHandler) {
        ar6k_driver.drv.pm = &ar6k_device_pm_ops;
    }
#endif /* CONFIG_PM */
    status = sdio_register_driver(&ar6k_driver);
    AR_DEBUG_ASSERT(status==0);

    if (status != 0) {
        return A_ERROR;
    }
    registered = 1;     /* correction 0221: only once the registration succeeded */

    return A_OK;

}

static A_STATUS
__HIFReadWrite(HIF_DEVICE *device,
             A_UINT32 address,
             A_UCHAR *buffer,
             A_UINT32 length,
             A_UINT32 request,
             void *context)
{
    A_UINT8 opcode;
    A_STATUS    status = A_OK;
    int     ret;
    A_UINT8 *tbuffer;
    /* correction 0220: a write's trailing pad that lies past the frame, and the frame's own bytes */
    A_UINT32 txPad = HIF_TX_PAD_GET(request);
    A_UINT32 txData = (txPad < length) ? (length - txPad) : 0;

    AR_DEBUG_ASSERT(device != NULL);
    AR_DEBUG_ASSERT(device->func != NULL);

    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: Device: 0x%p, buffer:0x%p\n", device, buffer));

    do {
        if (request & HIF_EXTENDED_IO) {
            /*AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: Command type: CMD53\n")); */
        } else {
            AR_DEBUG_PRINTF(ATH_DEBUG_ERROR,
                            ("AR6000: Invalid command type: 0x%08x\n", request));
            status = A_EINVAL;
            break;
        }

        if (request & HIF_BLOCK_BASIS) {
            /* round to whole block length size */
            length = (length / HIF_MBOX_BLOCK_SIZE) * HIF_MBOX_BLOCK_SIZE;
            AR_DEBUG_PRINTF(ATH_DEBUG_TRACE,
                            ("AR6000: Block mode (BlockLen: %d)\n",
                            length));
        } else if (request & HIF_BYTE_BASIS) {
            AR_DEBUG_PRINTF(ATH_DEBUG_TRACE,
                            ("AR6000: Byte mode (BlockLen: %d)\n",
                            length));
        } else {
            AR_DEBUG_PRINTF(ATH_DEBUG_ERROR,
                            ("AR6000: Invalid data mode: 0x%08x\n", request));
            status = A_EINVAL;
            break;
        }

#if 0
        /* useful for checking register accesses */
        if (length & 0x3) {
            A_PRINTF(KERN_ALERT"AR6000: HIF (%s) is not a multiple of 4 bytes, addr:0x%X, len:%d\n",
                                request & HIF_WRITE ? "write":"read", address, length);
        }
#endif

        if ((address >= HIF_MBOX_START_ADDR(0)) &&
            (address <= HIF_MBOX_END_ADDR(3)))
        {

            AR_DEBUG_ASSERT(length <= HIF_MBOX_WIDTH);

            /*
             * Mailbox write. Adjust the address so that the last byte
             * falls on the EOM address.
             */
            address += (HIF_MBOX_WIDTH - length);
        }

        if (request & HIF_FIXED_ADDRESS) {
            opcode = CMD53_FIXED_ADDRESS;
            AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: Address mode: Fixed 0x%X\n", address));
        } else if (request & HIF_INCREMENTAL_ADDRESS) {
            opcode = CMD53_INCR_ADDRESS;
            AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: Address mode: Incremental 0x%X\n", address));
        } else {
            AR_DEBUG_PRINTF(ATH_DEBUG_ERROR,
                            ("AR6000: Invalid address mode: 0x%08x\n", request));
            status = A_EINVAL;
            break;
        }

        if (request & HIF_WRITE) {
#if HIF_USE_DMA_BOUNCE_BUFFER
	  AR_DEBUG_ASSERT(device->dma_buffer != NULL);
	  AR_DEBUG_ASSERT(length <= HIF_DMA_BUFFER_SIZE);
	  if (txPad != 0) {
	      /* correction 0220: the last txPad bytes are not the caller's: send the frame from the bounce
	       * buffer (guarded by the host claim held here) followed by zeros, never read past it */
	      if ((txData == 0) || (length > HIF_DMA_BUFFER_SIZE)) {
	          status = A_EINVAL;
	          break;
	      }
	      if (txData > length) {
	          txData = length;
	      }
	      tbuffer = device->dma_buffer;
	      memcpy(tbuffer, buffer, txData);
	      memset(tbuffer + txData, 0, length - txData);
	  } else if (HIF_NEEDS_BOUNCE(buffer, length) && (length <= HIF_DMA_BUFFER_SIZE)) {
	      /* copy the write data to the dma buffer */
	      tbuffer = device->dma_buffer;
	      memcpy(tbuffer, buffer, length);
	  } else {
	      tbuffer = buffer;
	  }
#else
	  tbuffer = buffer;
#endif
            if (opcode == CMD53_FIXED_ADDRESS) {
                ret = sdio_writesb(device->func, address, tbuffer, length);
                AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: writesb ret=%d address: 0x%X, len: %d, 0x%X\n",
						  ret, address, length, *(int *)tbuffer));
            } else {
                ret = sdio_memcpy_toio(device->func, address, tbuffer, length);
                AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: writeio ret=%d address: 0x%X, len: %d, 0x%X\n",
						  ret, address, length, *(int *)tbuffer));
            }
        } else if (request & HIF_READ) {
#if HIF_USE_DMA_BOUNCE_BUFFER
	  AR_DEBUG_ASSERT(device->dma_buffer != NULL);
	  AR_DEBUG_ASSERT(length <= HIF_DMA_BUFFER_SIZE);
	  if (HIF_NEEDS_BOUNCE(buffer, length) && (length <= HIF_DMA_BUFFER_SIZE)) {
	      tbuffer = device->dma_buffer;
	  } else {
	      tbuffer = buffer;
	  }
#else
	  tbuffer = buffer;
#endif
            if (opcode == CMD53_FIXED_ADDRESS) {
                ret = sdio_readsb(device->func, tbuffer, address, length);
                AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: readsb ret=%d address: 0x%X, len: %d, 0x%X\n",
						  ret, address, length, *(int *)tbuffer));
            } else {
                ret = sdio_memcpy_fromio(device->func, tbuffer, address, length);
                AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: readio ret=%d address: 0x%X, len: %d, 0x%X\n",
						  ret, address, length, *(int *)tbuffer));
            }
#if HIF_USE_DMA_BOUNCE_BUFFER
	  /* copy the read data from the dma buffer, when it went there.  Correction 0221: after a
	   * failed read the bounce buffer holds an earlier transfer's bytes: the caller gets zeros */
	  if (ret != 0) {
	      memset(buffer, 0, length);
	  } else if (tbuffer != buffer) {
	      memcpy(buffer, tbuffer, length);
	  }
#endif
        } else {
            AR_DEBUG_PRINTF(ATH_DEBUG_ERROR,
                            ("AR6000: Invalid direction: 0x%08x\n", request));
            status = A_EINVAL;
            break;
        }

        if (ret) {
            status = A_ERROR;
        }
    } while (FALSE);

    return status;
}

/* queue a read/write request */
A_STATUS
HIFReadWrite(HIF_DEVICE *device,
             A_UINT32 address,
             A_UCHAR *buffer,
             A_UINT32 length,
             A_UINT32 request,
             void *context)
{
    A_STATUS    status = A_OK;
    unsigned long flags;
    BUS_REQUEST *busrequest;

    AR_DEBUG_ASSERT(device != NULL);
    AR_DEBUG_ASSERT(device->func != NULL);

    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: Device: %p\n", device));

    /* a packet-sized read made while the fallback runs the DSR: a frame was waiting */
    if ((device->poll_task == current) && (request & HIF_READ) && (length >= HIF_MBOX_BLOCK_SIZE)) {
        irqpoll_recovered++;
    }

    do {
        if (syncdirect && (request & HIF_SYNCHRONOUS)) {
            /* the caller can sleep (it waited on a semaphore here before): do the transfer
             * in its own context.  The host claim serializes it with the async thread and
             * guards the bounce buffer. */
            sdio_claim_host(device->func);
            status = __HIFReadWrite(device, address, buffer, length,
                                    request & ~HIF_SYNCHRONOUS, NULL);
            sdio_release_host(device->func);
            break;
        }
        if ((request & HIF_ASYNCHRONOUS) || (request & HIF_SYNCHRONOUS)){
            /* serialize all requests through the async thread */
            AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: Execution mode: %s\n", (request & HIF_ASYNCHRONOUS)?"Async":"Synch"));
            busrequest = hifAllocateBusRequest(device);
            if (busrequest == NULL) {
               AR_DEBUG_PRINTF(ATH_DEBUG_ERROR, ("AR6000: no async bus requests available\n"));
                return A_ERROR;
            }
            spin_lock_irqsave(&device->asynclock, flags);
            if (device->async_closed) {
                /* correction 0223: the async thread has left: nobody would ever serve this request */
                spin_unlock_irqrestore(&device->asynclock, flags);
                hifFreeBusRequest(device, busrequest);
                return A_ECANCELED;
            }
            busrequest->address = address;
            busrequest->buffer = buffer;
            busrequest->length = length;
            busrequest->request = request;
            busrequest->context = context;
            /* add to async list */
            busrequest->inusenext = NULL;
            if (device->asyncreq == NULL) {
                device->asyncreq = busrequest;
            } else {
                /* the end of the queue is kept: no walk under the lock */
                device->asyncreq_tail->inusenext = busrequest;
            }
            device->asyncreq_tail = busrequest;
            spin_unlock_irqrestore(&device->asynclock, flags);
            if (request & HIF_SYNCHRONOUS) {
                AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: queued sync req: 0x%X\n", (unsigned int)busrequest));

                /* wait for completion */
                up(&device->sem_async);
                if (down_interruptible(&busrequest->sem_req) != 0) {
                    /* interrupted, exit */
                    return A_ERROR;
                } else {
                    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: sync return freeing 0x%X: 0x%X\n",
						      (unsigned int)busrequest, busrequest->status));
                    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: freeing req: 0x%X\n", (unsigned int)busrequest));   /* 0221 */
                    status = busrequest->status;   /* read it before the request is reused */
                    hifFreeBusRequest(device, busrequest);
                    return status;
                }
            } else {
                AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: queued async req: 0x%X\n", (unsigned int)busrequest));
                up(&device->sem_async);
                return A_PENDING;
            }
        } else {
            AR_DEBUG_PRINTF(ATH_DEBUG_ERROR,
                            ("AR6000: Invalid execution mode: 0x%08x\n", (unsigned int)request));
            status = A_EINVAL;
            break;
        }
    } while(0);

    return status;
}
/* correction 0223 (C4): complete every request still queued as the async thread leaves.  Runs in that thread
 * with no lock held across a completion; walks at most BUS_REQUEST_MAX_NUM requests. */
static void hifCancelQueued(HIF_DEVICE *device)
{
    BUS_REQUEST *list;
    BUS_REQUEST *request;
    unsigned long flags;
    int n = 0;

    spin_lock_irqsave(&device->asynclock, flags);
    device->async_closed = 1;           /* HIFReadWrite queues nothing more */
    list = device->asyncreq;
    device->asyncreq = NULL;
    spin_unlock_irqrestore(&device->asynclock, flags);

    while ((list != NULL) && (n++ < BUS_REQUEST_MAX_NUM)) {
        request = list;
        list = request->inusenext;
        if (request->request & HIF_ASYNCHRONOUS) {
            void *context = request->context;

            hifFreeBusRequest(device, request);
            if (device->htcCallbacks.rwCompletionHandler != NULL) {     /* HTC still attached */
                device->htcCallbacks.rwCompletionHandler(context, A_ECANCELED);
            }
        } else {
            request->status = A_ECANCELED;      /* the waiter reads it and frees the request */
            up(&request->sem_req);
        }
    }
}

/* thread to serialize all requests, both sync and async */
static int async_task(void *param)
 {
    HIF_DEVICE *device;
    BUS_REQUEST *request;
    A_STATUS status;
    unsigned long flags;

    device = (HIF_DEVICE *)param;
    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: async task\n"));
    if (asyncprio > 0) {
        struct sched_param sp;

        sp.sched_priority = (asyncprio < MAX_USER_RT_PRIO) ? asyncprio : (MAX_USER_RT_PRIO - 1);
        if (sched_setscheduler(current, SCHED_FIFO, &sp) != 0) {
            printk(KERN_WARNING "AR6000: async task: SCHED_FIFO priority %d not set\n",
                   sp.sched_priority);
        }
    }
    set_current_state(TASK_INTERRUPTIBLE);
    while(!device->async_shutdown) {
        /* wait for work */
        if (down_interruptible(&device->sem_async) != 0) {
            if (hif_shutdown_drain && !device->async_shutdown) {
                /* correction 0223: a signal is no reason to abandon the queue: drop it, wait on */
                flush_signals(current);
                continue;
            }
            /* interrupted, exit */
            AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: async task interrupted\n"));
            break;
        }
        if (device->async_shutdown) {
            AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: async task stopping\n"));
            break;
        }
        if (device->asyncreq == NULL) {
            /* a wakeup for a request an earlier pass already served: nothing to claim the host for */
            continue;
        }
        /* we want to hold the host over multiple cmds if possible, but holding the host blocks card interrupts */
        sdio_claim_host(device->func);
        spin_lock_irqsave(&device->asynclock, flags);
        /* pull the request to work on */
        while (device->asyncreq != NULL) {
            request = device->asyncreq;
            if (request->inusenext != NULL) {
                device->asyncreq = request->inusenext;
            } else {
                device->asyncreq = NULL;
            }
            spin_unlock_irqrestore(&device->asynclock, flags);
            /* call HIFReadWrite in sync mode to do the work */
            AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: async_task processing req: 0x%X\n", (unsigned int)request));
            status = __HIFReadWrite(device, request->address, request->buffer,
                                  request->length, request->request & ~HIF_SYNCHRONOUS, NULL);
            if (request->request & HIF_ASYNCHRONOUS) {
                AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: async_task completion routine req: 0x%X\n", (unsigned int)request));
                if (hif_free_first) {
                    /* correction 0222: the completion may queue the next transfer: let it find this
                     * request free; nothing reads the request after it is freed */
                    void *context = request->context;

                    hifFreeBusRequest(device, request);
                    request = NULL;
                    device->htcCallbacks.rwCompletionHandler(context, status);
                } else {
                    device->htcCallbacks.rwCompletionHandler(request->context, status);
                }
                AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: async_task freeing req: 0x%X\n", (unsigned int)request));
                if (request != NULL) {      /* 0222: freed above already */
                    hifFreeBusRequest(device, request);
                }
            } else {
                AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: async_task upping req: 0x%X\n", (unsigned int)request));
                request->status = status;
                up(&request->sem_req);
            }
            spin_lock_irqsave(&device->asynclock, flags);
        }
        spin_unlock_irqrestore(&device->asynclock, flags);
        sdio_release_host(device->func);
    }

    if (hif_shutdown_drain) {
        hifCancelQueued(device);        /* correction 0223 */
    }
    complete_and_exit(&device->async_completion, 0);
    return 0;
 }

/* correction 0221: stop the "AR6K Async" thread and wait for it to leave; nothing when it is not running.
 * Sleeps: called from the probe, removal and HIFShutDownDevice, all process context. */
static void hifStopAsyncTask(HIF_DEVICE *device)
{
    if ((device->async_task == NULL) || IS_ERR(device->async_task)) {
        return;
    }
    init_completion(&device->async_completion);
    device->async_shutdown = 1;
    up(&device->sem_async);
    wait_for_completion(&device->async_completion);
    device->async_task = NULL;
}

/* correction 0221: disable the SDIO function, once (claims the host, may sleep) */
static void hifDisableFunc(HIF_DEVICE *device)
{
    if (device->func_disabled) {
        return;
    }
    sdio_claim_host(device->func);
    (void)sdio_disable_func(device->func);
    sdio_release_host(device->func);
    device->func_disabled = 1;
}

A_STATUS
HIFConfigureDevice(HIF_DEVICE *device, HIF_DEVICE_CONFIG_OPCODE opcode,
                   void *config, A_UINT32 configLen)
{
    A_UINT32 count;

    switch(opcode) {
        case HIF_DEVICE_GET_MBOX_BLOCK_SIZE:
            ((A_UINT32 *)config)[0] = HIF_MBOX0_BLOCK_SIZE;
            ((A_UINT32 *)config)[1] = HIF_MBOX1_BLOCK_SIZE;
            ((A_UINT32 *)config)[2] = HIF_MBOX2_BLOCK_SIZE;
            ((A_UINT32 *)config)[3] = HIF_MBOX3_BLOCK_SIZE;
            break;

        case HIF_DEVICE_GET_MBOX_ADDR:
            for (count = 0; count < 4; count ++) {
                ((A_UINT32 *)config)[count] = HIF_MBOX_START_ADDR(count);
            }
            break;
        case HIF_DEVICE_GET_IRQ_PROC_MODE:
            *((HIF_DEVICE_IRQ_PROCESSING_MODE *)config) = HIF_DEVICE_IRQ_SYNC_ONLY;
            break;
        case HIF_DEVICE_GET_OS_DEVICE:
                /* pass back a pointer to the SDIO function's "dev" struct */
            ((HIF_DEVICE_OS_DEVICE_INFO *)config)->pOSDevice = &device->func->dev;
            break; 
        default:
            AR_DEBUG_PRINTF(ATH_DEBUG_WARN,
                            ("AR6000: Unsupported configuration opcode: %d\n", opcode));
            return A_ERROR;
    }

    return A_OK;
}

void
HIFShutDownDevice(HIF_DEVICE *device)
{
    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: +HIFShutDownDevice\n"));
    if (device != NULL) {
        AR_DEBUG_ASSERT(device->func != NULL);
        if (hif_shutdown_drain) {
            /* correction 0223 (C6): the OS device is gone (ar6000_destroy, process context): stop the
             * thread, completing what is queued, and disable the function now, not at module unload */
            hifStopAsyncTask(device);
            hifDisableFunc(device);
        }
    } else {
            /* since we are unloading the driver anyways, reset all cards in case the SDIO card
             * is externally powered and we are unloading the SDIO stack.  This avoids the problem when
             * the SDIO stack is reloaded and attempts are made to re-enumerate a card that is already
             * enumerated */
        AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: HIFShutDownDevice, resetting\n"));
        ResetAllCards();

        /* Unregister with bus driver core */
        if (registered) {
            registered = 0;
            AR_DEBUG_PRINTF(ATH_DEBUG_TRACE,
                            ("AR6000: Unregistering with the bus driver\n"));
            sdio_unregister_driver(&ar6k_driver);
            AR_DEBUG_PRINTF(ATH_DEBUG_TRACE,
                            ("AR6000: Unregistered\n"));
        }
    }
    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: -HIFShutDownDevice\n"));
}

static void
hifIRQHandler(struct sdio_func *func)
{
    A_STATUS status;
    HIF_DEVICE *device;
    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: +hifIRQHandler\n"));

    device = getHifDevice(func);
    device->irq_count++;        /* the fallback runs only when this has not moved */
    /* tell HIFMaskInterrupt the DSR runs with the host released: the IRQ must not be released now */
    atomic_set(&device->irqHandling, 1);
    /* release the host during ints so we can pick it back up when we process cmds */
    sdio_release_host(device->func);
    mutex_lock(&device->dsr_mutex);     /* not while the fallback is in the DSR */
    /* correction 0221: HIFDetachHTC zeroes the callbacks: never call through NULL */
    if (device->htcCallbacks.dsrHandler != NULL) {
        status = device->htcCallbacks.dsrHandler(device->htcCallbacks.context);
    } else {
        status = A_ECANCELED;
    }
    mutex_unlock(&device->dsr_mutex);
    sdio_claim_host(device->func);
    atomic_set(&device->irqHandling, 0);
    AR_DEBUG_ASSERT(status == A_OK || status == A_ECANCELED);
    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: -hifIRQHandler\n"));
}

/* 0261: mx_sdhci registers and bits read by hifIrqSnapshot (drivers/mmc/host/mx_sdhci.h of both kernel trees; the
 * patched kernel's sdhci_enable_sdio_irq tests the same DAT1 bit). The data port (0x20) is never read. */
#define HIF_SDHCI_PRESENT_STATE     0x24
#define HIF_SDHCI_DAT1_LEVEL        0x02000000      /* PRESENT_STATE: DAT1 line level (1 = high) */
#define HIF_SDHCI_INT_STATUS        0x30
#define HIF_SDHCI_SIGNAL_ENABLE     0x38
#define HIF_SDHCI_INT_CARD_INT      0x00000100      /* INT_STATUS: latched; SIGNAL_ENABLE: raised to the CPU */

struct hifIrqSnap {
    int valid;              /* the three registers and the count were read */
    int irq_moved;          /* hifIRQHandler counted an interrupt after the poll's own test of irq_count */
    int thread_idle;        /* the MMC core's SDIO interrupt thread was in its idle wait (hifIrqThreadAsleep) */
    int count;              /* mx_sdhci's card-interrupt enable count (sdio_enable) */
    u32 present, status, signal;
};

/* 0261: the host's card-interrupt state, read with the host claimed (the claim is given back before the service routine
 * runs). The registers are read only when hifSdhciRegs recognises this kernel's mx_sdhci layout and its clock flag
 * (plat_data->clk_flg) is set: the register clock is on, the condition mx_sdhci itself relies on for the reads its
 * enable_sdio_irq and ISR make (the clock is turned off only at suspend and remove). Reads only: nothing is written. */
static void hifIrqSnapshot(HIF_DEVICE *device, struct hifIrqSnap *s)
{
    struct mmc_host *host;
    unsigned char __iomem *regs;
    int *clk_flg = NULL;
    int *count;

    s->valid = 0;
    s->thread_idle = 0;
    sdio_claim_host(device->func);
    host = device->func->card->host;
    s->irq_moved = (device->irq_count != device->irqpoll_seen);
    regs = (unsigned char __iomem *)hifSdhciRegs(host, &clk_flg);
    count = hifSdioEnableCount(host);
    if ((regs != NULL) && (count != NULL) && (clk_flg != NULL) && (*clk_flg != 0)) {
        s->count = *count;
        s->present = readl(regs + HIF_SDHCI_PRESENT_STATE);
        s->status = readl(regs + HIF_SDHCI_INT_STATUS);
        s->signal = readl(regs + HIF_SDHCI_SIGNAL_ENABLE);
        s->thread_idle = (host->sdio_irqs > 0) && hifIrqThreadAsleep(host);
        s->valid = 1;
    }
    sdio_release_host(device->func);
}

/* 0261: count a fallback run that recovered frames by the state hifIrqSnapshot read before it, in this order:
 * late:    the card interrupt was on its way: hifIRQHandler had already counted an interrupt (it waits for the poll's
 *          service routine); or INT_STATUS had it latched with SIGNAL_ENABLE on (the host was raising it to the CPU,
 *          its ISR had not run); or latched with SIGNAL_ENABLE off and the SDIO interrupt thread out of its idle wait
 *          (the ISR had taken it, disabled it and woken the thread, which had not yet run). A delay, not a loss.
 * unknown: no register snapshot (layout not recognised, or the clock flag off).
 * masked:  latched, SIGNAL_ENABLE off, the SDIO interrupt thread in its idle wait: held at the host with nobody to
 *          deliver it until the next enable (on the stock kernel: an enable count left below its balance).
 * lost:    not latched, DAT1 low: the card asks for service and the host has nothing latched.
 * chip:    not latched, DAT1 high: nothing pending at the host level at the snapshot; the service routine found a frame
 *          anyway (the chip had not raised its interrupt, or raised it after the snapshot).
 * Limits: the state is read before the service routine runs, not at the moment the frame arrived; DAT1 carries the
 * interrupt only outside transfers (none runs with the host claimed), and PRESENT_STATE is read while CLOCK_CONTROL's
 * PER/IPG enables may be off (an enable count of 0 clears them; mx_sdhci's own enable path reads PRESENT_STATE in that
 * state too), so whether the level is current then is not known; the thread state is a plain read of another task's
 * state (as 0255). Not inlined: the caller's snapshot is filled only when irqpoll_classify was 1, and inlined, gcc 4
 * could not see that this is the only case in which it is read (a "may be used uninitialized" warning per field). */
static noinline void hifIrqClassify(const struct hifIrqSnap *s, unsigned int frames)
{
    const char *cls;

    if (s->irq_moved) {
        irqpoll_cls_late++;
        cls = "late (interrupt handler already entered)";
    } else if (!s->valid) {
        irqpoll_cls_unknown++;
        cls = "unknown (no register snapshot)";
    } else if (s->status & HIF_SDHCI_INT_CARD_INT) {
        if (s->signal & HIF_SDHCI_INT_CARD_INT) {
            irqpoll_cls_late++;
            cls = "late (latched, signalled)";
        } else if (!s->thread_idle) {
            irqpoll_cls_late++;
            cls = "late (latched, taken by the ISR, thread woken)";
        } else {
            irqpoll_cls_masked++;
            cls = "masked (latched, not signalled, thread idle)";
        }
    } else if (!(s->present & HIF_SDHCI_DAT1_LEVEL)) {
        irqpoll_cls_lost++;
        cls = "lost (DAT1 low, nothing latched)";
    } else {
        irqpoll_cls_chip++;
        cls = "chip (DAT1 high, nothing latched)";
    }
    if (irqpoll_cls_printed < 20) {
        irqpoll_cls_printed++;
        if (s->valid) {
            printk(KERN_INFO "AR6000: poll recovered %u frame(s): %s; enable count %d, present state 0x%08x, "
                   "interrupt status 0x%08x, signal enable 0x%08x\n", frames, cls, s->count, s->present, s->status,
                   s->signal);
        } else {
            printk(KERN_INFO "AR6000: poll recovered %u frame(s): %s\n", frames, cls);
        }
    }
}

/* The fallback for a card interrupt that did not arrive (see irqpoll_ms).  Runs in the shared
 * work queue's thread, where sleeping is allowed, as the DSR requires. */
/* 0265: irq_claimed is an atomic_t and every access goes through atomic_read / atomic_set: each read is a fresh load
 * (a plain int let the compiler reuse the first test's load for the test after pollRunning is set). The handshake with
 * HIFMaskInterrupt is the store-then-load pair on both sides: here pollRunning = 1, smp_mb(), read irq_claimed; there
 * irq_claimed = 0, smp_mb(), then the cancel and the pollRunning wait. With the barriers at least one side sees the
 * other's store on any CPU count. On this one-CPU kernel (no CONFIG_SMP) smp_mb() is barrier(), a compiler barrier with
 * no instruction, and atomic_read / atomic_set are a plain load / store (ARM). */
static void hifIrqPollWork(struct work_struct *work)
{
    HIF_DEVICE *device = container_of(work, HIF_DEVICE, irqpoll_work.work);

    if (!atomic_read(&device->irq_claimed) || (irqpoll_ms <= 0)) {
        return;     /* interrupts are masked or the device is going: do not run, do not re-arm */
    }
    if (device->irq_count == device->irqpoll_seen) {
        unsigned int recovered_before = irqpoll_recovered;     /* 0240 */

        /* no card interrupt since the last run: look for ourselves */
        atomic_set(&device->pollRunning, 1);
        smp_mb();   /* 0265: pollRunning visible before irq_claimed is read again (HIFMaskInterrupt does the mirror) */
        if (atomic_read(&device->irq_claimed) && mutex_trylock(&device->dsr_mutex)) {
            int classify = irqpoll_classify;        /* 0261: read once per run */
            struct hifIrqSnap snap;

            if (classify) {
                hifIrqSnapshot(device, &snap);      /* host claimed and given back; dsr_mutex held */
            }
            irqpoll_runs++;
            device->poll_task = current;
            if (device->htcCallbacks.dsrHandler != NULL) {     /* 0221: detached HTC */
                (void)device->htcCallbacks.dsrHandler(device->htcCallbacks.context);
            }
            device->poll_task = NULL;
            mutex_unlock(&device->dsr_mutex);
            if (classify && (irqpoll_recovered != recovered_before)) {
                hifIrqClassify(&snap, irqpoll_recovered - recovered_before);
            }
        }
        /* 0240: frames waited and no card interrupt came, three runs in a row: if the host's count reads 0 with the
         * IRQ claimed, the hardware enable is off and the interrupt thread asleep (an unbalanced count): enable once */
        device->poll_streak = (irqpoll_recovered != recovered_before) ? (device->poll_streak + 1) : 0;
        if (hif_irq_rearm && (hif_kernel_fixed != 1) && (device->poll_streak >= 3) && atomic_read(&device->irq_claimed)) {
            device->poll_streak = 0;
            sdio_claim_host(device->func);
            if (atomic_read(&device->irq_claimed) && mutex_trylock(&device->dsr_mutex)) {
                struct mmc_host *host = device->func->card->host;
                int *count = hifSdioEnableCount(host);

                /* 0255: and (hif_irq_rearm 1) the interrupt thread asleep in its idle wait: count 0 with the thread
                 * woken (running, or waiting for the host held here) is the ISR's own state, not an imbalance */
                if ((count != NULL) && (*count == 0) && (host->sdio_irqs > 0) && (device->irq_count == device->irqpoll_seen) &&
                    ((hif_irq_rearm == 2) || hifIrqThreadAsleep(host))) {
                    host->ops->enable_sdio_irq(host, 1);
                    hif_irq_rearmed++;
                    printk(KERN_WARNING "AR6000: card interrupt re-armed (enable count was 0 with the IRQ claimed; now %d)\n",
                           *count);
                }
                mutex_unlock(&device->dsr_mutex);
            }
            sdio_release_host(device->func);
        }
        atomic_set(&device->pollRunning, 0);
    } else {
        device->poll_streak = 0;
    }
    device->irqpoll_seen = device->irq_count;
    if (atomic_read(&device->irq_claimed)) {
        schedule_delayed_work(&device->irqpoll_work, msecs_to_jiffies(irqpoll_ms));
    }
}

/* handle HTC startup via thread*/
static int startup_task(void *param)
{
    HIF_DEVICE *device;

    device = (HIF_DEVICE *)param;
    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: call HTC from startup_task\n"));
/* ATHENV */
#ifdef ANDROID_ENV
#ifdef CONFIG_HAS_WAKELOCK
    wake_lock(&ar6k_init_wake_lock);
#endif
#endif
/* ATHENV */
        /* start  up inform DRV layer */
    if ((osdrvCallbacks.deviceInsertedHandler(osdrvCallbacks.context,device)) != A_OK) {
        AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: Device rejected\n"));
    }
/* ATHENV */
#ifdef ANDROID_ENV
#ifdef CONFIG_HAS_WAKELOCK
    wake_unlock(&ar6k_init_wake_lock);
#endif
#endif
/* ATHENV */
    return 0;
}

#if LINUX_VERSION_CODE >= KERNEL_VERSION(2,6,27) && defined(CONFIG_PM)
/* handle HTC startup via thread*/
static int resume_task(void *param)
{
    HIF_DEVICE *device;
    device = (HIF_DEVICE *)param;
    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: call HTC from resume_task\n"));
/* ATHENV */
#ifdef ANDROID_ENV
#ifdef CONFIG_HAS_WAKELOCK
    wake_lock(&ar6k_init_wake_lock);
#endif
#endif
/* ATHENV */
        /* start  up inform DRV layer */
    if (osdrvCallbacks.deviceResumeHandler(device->claimedContext) != A_OK) {
        AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: Device rejected\n"));
    }

/* ATHENV */
#ifdef ANDROID_ENV
#ifdef CONFIG_HAS_WAKELOCK
    wake_unlock(&ar6k_init_wake_lock);
#endif
#endif
/* ATHENV */
    return 0;
}
#endif /* CONFIG_PM */

static int hifDeviceInserted(struct sdio_func *func, const struct sdio_device_id *id)
{
    int ret;
    HIF_DEVICE * device;
    int count;
    struct task_struct* startup_task_struct;

    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE,
		    ("AR6000: hifDeviceInserted, Function: 0x%X, Vendor ID: 0x%X, Device ID: 0x%X, block size: 0x%X/0x%X\n",
		     func->num, func->vendor, func->device, func->max_blksize, func->cur_blksize));

    device = addHifDevice(func);
    if (device == NULL) {
        /* correction 0221: an allocation failed; nothing else was done yet */
        return -ENOMEM;
    }

    spin_lock_init(&device->lock);

    spin_lock_init(&device->asynclock);

        /* enable the SDIO function */
    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: claim\n"));
    sdio_claim_host(func);
    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: enable\n"));

#if LINUX_VERSION_CODE >= KERNEL_VERSION(2,6,27)
    /* give us some time to enable, in ms */
    func->enable_timeout = 100;
#endif

    ret = sdio_enable_func(func);
    if (ret) {

#if LINUX_VERSION_CODE >= KERNEL_VERSION(2,6,27)
        AR_DEBUG_PRINTF(ATH_DEBUG_ERROR, ("AR6000: %s(), Unable to enable AR6K: 0x%X, timeout: %d\n",
					  __FUNCTION__, ret, func->enable_timeout));
#else

        AR_DEBUG_PRINTF(ATH_DEBUG_ERROR, ("AR6000: %s(), Unable to enable AR6K: 0x%X\n",
					  __FUNCTION__, ret));
#endif
        sdio_release_host(func);
        device->func_disabled = 1;  /* 0221: never enabled */
        delHifDevice(device);       /* 0221: the device and its buffer were leaked here */
        return ret;
    }
    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: set block size 0x%X\n", HIF_MBOX_BLOCK_SIZE));
    ret = sdio_set_block_size(func, HIF_MBOX_BLOCK_SIZE);
    sdio_release_host(func);
    if (ret) {
        AR_DEBUG_PRINTF(ATH_DEBUG_ERROR, ("AR6000: %s(), Unable to set block size 0x%x  AR6K: 0x%X\n",
					  __FUNCTION__, HIF_MBOX_BLOCK_SIZE, ret));
        /* the host was released after sdio_set_block_size above: no second release */
        hifDisableFunc(device);     /* 0221: undo the enable and free the device */
        delHifDevice(device);
        return ret;
    }
    /* Initialize the bus requests to be used later */
    A_MEMZERO(device->busRequest, sizeof(device->busRequest));
    for (count = 0; count < BUS_REQUEST_MAX_NUM; count ++) {
        sema_init(&device->busRequest[count].sem_req, 0);
        hifFreeBusRequest(device, &device->busRequest[count]);
    }

    /* create async I/O thread */
    device->async_shutdown = 0;
    device->async_task = kthread_create(async_task,
                                       (void *)device,
                                       "AR6K Async");
    if (IS_ERR(device->async_task)) {
        AR_DEBUG_PRINTF(ATH_DEBUG_ERROR, ("AR6000: %s(), to create async task\n", __FUNCTION__));
        /* the host was released after sdio_set_block_size: no second release */
        device->async_task = NULL;  /* 0221: no thread; undo the enable and free the device */
        hifDisableFunc(device);
        delHifDevice(device);
        return A_ERROR;
    }
    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: start async task\n"));
    sema_init(&device->sem_async, 0);
    wake_up_process(device->async_task );

    /* create startup thread */
    startup_task_struct = kthread_create(startup_task,
                                  (void *)device,
                                  "AR6K startup");
    if (IS_ERR(startup_task_struct)) {
        AR_DEBUG_PRINTF(ATH_DEBUG_ERROR, ("AR6000: %s(), to create startup task\n", __FUNCTION__));
        /* the host was released after sdio_set_block_size: no second release */
        hifStopAsyncTask(device);   /* 0221: the async thread was left running here */
        hifDisableFunc(device);
        delHifDevice(device);
        return A_ERROR;
    }
    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: start startup task\n"));
    wake_up_process(startup_task_struct);

    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: return %d\n", ret));
    return ret;
}


void
HIFAckInterrupt(HIF_DEVICE *device)
{
    AR_DEBUG_ASSERT(device != NULL);

    /* Acknowledge our function IRQ */
}

void
HIFUnMaskInterrupt(HIF_DEVICE *device)
{
    int ret;;

    AR_DEBUG_ASSERT(device != NULL);
    AR_DEBUG_ASSERT(device->func != NULL);

    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: HIFUnMaskInterrupt\n"));

    /* Register the IRQ Handler */
    sdio_claim_host(device->func);
    hifKernelProbe(device->func->card->host);      /* 0256 */
    if (hif_count_repair && (hif_kernel_fixed != 1)) {
        /* 0240: an earlier unload may have left the host's count below 0 (the card interrupt would then never be
         * enabled in the hardware). No interrupt thread exists yet; the host's own enable call only counts at
         * -1 -> 0, so the hardware is not touched here. */
        struct mmc_host *host = device->func->card->host;
        int *count = hifSdioEnableCount(host);
        int was, n = 0;

        if ((count != NULL) && (host->sdio_irqs == 0) && (*count < 0)) {
            was = *count;
            while ((*count < 0) && (n++ < 8)) {
                host->ops->enable_sdio_irq(host, 1);
            }
            hif_count_repaired++;
            printk(KERN_WARNING "AR6000: SDIO interrupt enable count was %d at load, now %d\n", was, *count);
        }
    }
    ret = sdio_claim_irq(device->func, hifIRQHandler);
    sdio_release_host(device->func);
    AR_DEBUG_ASSERT(ret == 0);
    /* start the fallback for a card interrupt that does not arrive */
    device->irqpoll_seen = device->irq_count;
    device->poll_streak = 0;
    device->poll_task = NULL;
    atomic_set(&device->irq_claimed, 1);
    if (irqpoll_ms > 0) {
        schedule_delayed_work(&device->irqpoll_work, msecs_to_jiffies(irqpoll_ms));
    }
}

/* 0250: hif_mask_wait_dsr: 1 = HIFMaskInterrupt releases the IRQ only once no DSR runs with the host released, however
 * long that takes (a line every 2 s); 0 = as v13: it goes on after 2 s, and sdio_release_irq's kthread_stop can then
 * wait for ever on an interrupt thread that waits for the host held here (hifIRQHandler's re-claim) */
static int hif_mask_wait_dsr = 1;
module_param(hif_mask_wait_dsr, int, 0644);

/* 0250: with the host held, wait until no DSR runs with the host released. hifIRQHandler sets irqHandling before it
 * gives the host back and clears it only after it has the host again, so irqHandling == 0 read with the host held means
 * the SDIO interrupt thread is not in that window, and sdio_release_irq (kthread_stop) cannot wait on it. pollRunning
 * is 0 here (the poll work is cancelled first). The host is given back a tick at a time; a line every 2 s. */
static void hifMaskWaitDsr(HIF_DEVICE *device, unsigned long start)
{
    unsigned long next_log = jiffies + 2 * HZ;

    while (hif_mask_wait_dsr &&
           (atomic_read(&device->irqHandling) || atomic_read(&device->pollRunning))) {
        if (!time_before(jiffies, next_log)) {
            printk(KERN_WARNING "AR6000: HIFMaskInterrupt: an interrupt service routine still runs after %lu s; "
                   "the IRQ is released only after it\n", (jiffies - start) / HZ);
            next_log = jiffies + 2 * HZ;
        }
        sdio_release_host(device->func);
        set_current_state(TASK_UNINTERRUPTIBLE);
        schedule_timeout(1);
        sdio_claim_host(device->func);
    }
}

void HIFMaskInterrupt(HIF_DEVICE *device)
{
    unsigned long deadline;     /* end of the wait for a running DSR, below */
    unsigned long start = jiffies;      /* 0250: for the "still runs" line */
    int ret;;

    AR_DEBUG_ASSERT(device != NULL);
    AR_DEBUG_ASSERT(device->func != NULL);

    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: HIFMaskInterrupt\n"));

    /* the fallback stops running the DSR and stops re-arming itself */
    atomic_set(&device->irq_claimed, 0);
    smp_mb();   /* 0265: the store before the reads below and the work's next read (see hifIrqPollWork) */
    /* 0250: and it is stopped for good before the host is claimed: a pending run is removed and a running one waited
     * for (it may need the host, not held yet, and takes dsr_mutex only by trylock); it cannot queue itself again
     * (cancel_delayed_work_sync holds its pending bit, and irq_claimed is 0). Before, it was cancelled only in
     * hifDeviceRemoved, after HTCDestroy had freed what its DSR uses. No work item calls HTCStop, so this never runs
     * in the shared work queue's own thread. */
    cancel_delayed_work_sync(&device->irqpoll_work);
    /* Mask our function IRQ */
    sdio_claim_host(device->func);
    /* wait for a running DSR (the interrupt's or the fallback's) to finish before releasing the
     * IRQ: give the host back and sleep a jiffy at a time; at most about 2 s, so a call from
     * inside the DSR cannot hang here */
    deadline = jiffies + 2 * HZ;
    while ((atomic_read(&device->irqHandling) || atomic_read(&device->pollRunning) ||
            /* correction 0223: HTCStop takes this return as "all pending HIF I/O has completed";
             * with the host held here the async thread is not mid-transfer, so wait for its queue */
            (hif_shutdown_drain && (device->asyncreq != NULL))) &&
           time_before(jiffies, deadline)) {
        sdio_release_host(device->func);
        set_current_state(TASK_UNINTERRUPTIBLE);
        schedule_timeout(1);
        sdio_claim_host(device->func);
    }
    if (atomic_read(&device->irqHandling)) {
        AR_DEBUG_PRINTF(ATH_DEBUG_ERROR, ("AR6000: HIFMaskInterrupt: DSR still running after 2 s\n"));
    }
    hifMaskWaitDsr(device, start);      /* 0250: the transmit drain above stays bounded at 2 s, a running DSR does not */
    if (hif_ienx_first) {
        /* correction 0234: sdio_release_irq (2.6.26) sets the SDIO interrupt thread's abort flag and calls kthread_stop
         * before it clears CCCR IENx; a card interrupt in between wakes the thread, which leaves on the abort before
         * kthread_stop names it, and kthread_stop then waits for ever (kernel/kthread.c: measured on the radio
         * 2026-11-26, rmmod in kthread_stop). So the card's interrupt enables are cleared first, with the same CMD52
         * write sdio_release_irq makes (mmc_io_rw_direct is not exported; mmc_wait_for_cmd is), the host still held;
         * then one tick for an interrupt already signalled to reach the thread, which then waits for the host we hold
         * and is only woken again by kthread_stop. The chip's own interrupt enables are not touched (0233, which
         * cleared them, brought lockups). sdio_release_irq clears IENx again, as before. */
        struct mmc_command cmd;

        memset(&cmd, 0, sizeof(cmd));
        cmd.opcode = SD_IO_RW_DIRECT;
        cmd.arg = 0x80000000 | (0 << 28) | (SDIO_CCCR_IENx << 9) | 0x00;   /* write, function 0, IENx, value 0 */
        cmd.flags = MMC_RSP_SPI_R5 | MMC_RSP_R5 | MMC_CMD_AC;
        if (mmc_wait_for_cmd(device->func->card->host, &cmd, 0) != 0) {
            AR_DEBUG_PRINTF(ATH_DEBUG_ERROR, ("AR6000: HIFMaskInterrupt: IENx not cleared\n"));
        }
        if (hif_ienx_release && (hif_kernel_fixed != 1)) {     /* 0256: not needed when the count cannot go below 0 */
            /* correction 0240: the card can no longer signal; give the host back for a tick at a time so an interrupt
             * thread woken before the clear claims it, runs (hifIRQHandler sets irqHandling while its DSR runs) and
             * re-enables before it sleeps; were it still waiting for the host at sdio_release_irq, it would leave on
             * the abort and the host's enable count would end at -1. At least one tick, at most to the 2 s deadline. */
            deadline = jiffies + 2 * HZ;
            do {
                sdio_release_host(device->func);
                set_current_state(TASK_UNINTERRUPTIBLE);
                schedule_timeout(1);
                sdio_claim_host(device->func);
            } while ((atomic_read(&device->irqHandling) || atomic_read(&device->pollRunning)) &&
                     time_before(jiffies, deadline));
            hifMaskWaitDsr(device, start);  /* 0250: no IRQ release while a DSR still runs */
        } else {
            /* 0234's one tick, the host held throughout (0256: also on the patched kernel). hifMaskWaitDsr above saw no
             * DSR with the host held, so the interrupt thread cannot be inside hifIRQHandler: at sdio_release_irq it is
             * asleep or waiting in the abortable host claim; on the patched kernel its exit's disable cannot take the
             * count below 0 (on the stock kernel it can: that is what hif_ienx_release is for) */
            set_current_state(TASK_UNINTERRUPTIBLE);
            schedule_timeout(1);
        }
    }
    ret = sdio_release_irq(device->func);
    sdio_release_host(device->func);
    AR_DEBUG_ASSERT(ret == 0);
}

static BUS_REQUEST *hifAllocateBusRequest(HIF_DEVICE *device)
{
    BUS_REQUEST *busrequest;
    unsigned long flag;

    /* Acquire lock */
    spin_lock_irqsave(&device->lock, flag);

    /* Remove first in list */
    if((busrequest = device->s_busRequestFreeQueue) != NULL)
    {
        device->s_busRequestFreeQueue = busrequest->next;
    }

    /* Release lock */
    spin_unlock_irqrestore(&device->lock, flag);
    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: hifAllocateBusRequest: 0x%p\n", busrequest));
    return busrequest;
}

static void
hifFreeBusRequest(HIF_DEVICE *device, BUS_REQUEST *busrequest)
{
    unsigned long flag;

    AR_DEBUG_ASSERT(busrequest != NULL);
    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: hifFreeBusRequest: 0x%p\n", busrequest));
    /* Acquire lock */
    spin_lock_irqsave(&device->lock, flag);


    /* Insert first in list */
    busrequest->next = device->s_busRequestFreeQueue;
    busrequest->inusenext = NULL;
    device->s_busRequestFreeQueue = busrequest;

    /* Release lock */
    spin_unlock_irqrestore(&device->lock, flag);
}

static void hifDeviceRemoved(struct sdio_func *func)
{
    A_STATUS status = A_OK;
    HIF_DEVICE *device;
    int ret;
    AR_DEBUG_ASSERT(func != NULL);

    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: +hifDeviceRemoved\n"));
    device = getHifDevice(func);
    if (device->claimedContext != NULL) {
        status = osdrvCallbacks.deviceRemovedHandler(device->claimedContext, device);
    }
    if (device->is_suspend) {
        device->is_suspend = FALSE;
        return; 
    }
    /* the fallback must be gone before the device is freed (it stops re-arming when
     * irq_claimed is 0; this also waits for a run in progress) */
    atomic_set(&device->irq_claimed, 0);
    smp_mb();   /* 0265 */
    cancel_delayed_work_sync(&device->irqpoll_work);
    if (hif_shutdown_drain) {
        /* correction 0223: each only if HIFShutDownDevice has not done it (a stopped thread is NULL) */
        hifStopAsyncTask(device);
        hifDisableFunc(device);
    } else {
    if (!IS_ERR(device->async_task)) {
        init_completion(&device->async_completion);
        device->async_shutdown = 1;
        up(&device->sem_async);
        wait_for_completion(&device->async_completion);
        device->async_task = NULL;
    }
    /* Disable the card */
    sdio_claim_host(device->func);
    ret = sdio_disable_func(device->func);
    sdio_release_host(device->func);
    }
    delHifDevice(device);
    AR_DEBUG_ASSERT(status == A_OK);
    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: -hifDeviceRemoved\n"));
}

#if LINUX_VERSION_CODE >= KERNEL_VERSION(2,6,27) && defined(CONFIG_PM)
static int hifDeviceSuspend(struct device *dev)
{
	struct sdio_func *func = dev_to_sdio_func(dev);
    A_STATUS status = A_OK;
    HIF_DEVICE *device;   
    device = getHifDevice(func);
    if (device && device->claimedContext && osdrvCallbacks.deviceSuspendHandler) {
        status = osdrvCallbacks.deviceSuspendHandler(device->claimedContext);
    }
    if (status == A_OK) {
        /* Waiting for all pending request */
        if (!IS_ERR(device->async_task)) {
            init_completion(&device->async_completion);
            device->async_shutdown = 1;
            up(&device->sem_async);
            wait_for_completion(&device->async_completion);
            device->async_task = NULL;
        }
        /* Disable the card */
        sdio_claim_host(device->func);
        status = sdio_disable_func(device->func);
        sdio_release_host(device->func);
        device->is_suspend = TRUE;
    }
    return A_SUCCESS(status) ? 0 : status;
}

static int hifDeviceResume(struct device *dev)
{
    struct task_struct* resume_task_struct;
	struct sdio_func *func = dev_to_sdio_func(dev);
    A_STATUS ret = A_OK;
    HIF_DEVICE *device;   
    device = getHifDevice(func);

    if (device->is_suspend) {
       /* enable the SDIO function */
        sdio_claim_host(func);
#if LINUX_VERSION_CODE >= KERNEL_VERSION(2,6,27)
        /* give us some time to enable, in ms */
        func->enable_timeout = 100;
#endif
        ret = sdio_enable_func(func);
        if (ret) {
            AR_DEBUG_PRINTF(ATH_DEBUG_ERROR, ("AR6000: %s(), Unable to enable AR6K: 0x%X\n",
					  __FUNCTION__, ret));
            sdio_release_host(func);
            return ret;
    }
        ret = sdio_set_block_size(func, HIF_MBOX_BLOCK_SIZE);
        sdio_release_host(func);
        if (ret) {
            AR_DEBUG_PRINTF(ATH_DEBUG_ERROR, ("AR6000: %s(), Unable to set block size 0x%x  AR6K: 0x%X\n",
					  __FUNCTION__, HIF_MBOX_BLOCK_SIZE, ret));
            return ret;
        }
        device->is_suspend = FALSE;
        /* create async I/O thread */
        if (!device->async_task) {
            device->async_shutdown = 0;
            device->async_task = kthread_create(async_task,
                                           (void *)device,
                                           "AR6K Async");
            if (IS_ERR(device->async_task)) {
                AR_DEBUG_PRINTF(ATH_DEBUG_ERROR, ("AR6000: %s(), to create async task\n", __FUNCTION__));
                sdio_release_host(func);
                return A_ERROR;
            }
            AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: start async task\n"));
            wake_up_process(device->async_task );    
        }
}

    /* create resume thread */
    resume_task_struct = kthread_create(resume_task,
                                  (void *)device,
                                  "AR6K resume");
    if (IS_ERR(resume_task_struct)) {
        AR_DEBUG_PRINTF(ATH_DEBUG_ERROR, ("AR6000: %s(), to create resume task\n", __FUNCTION__));
        sdio_release_host(func);
        return A_ERROR;
    }
    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: start resume task\n"));
    wake_up_process(resume_task_struct);
    return A_SUCCESS(ret) ? 0 : ret;
}
#endif /* CONFIG_PM */

static HIF_DEVICE *
addHifDevice(struct sdio_func *func)
{
    HIF_DEVICE *hifdevice;
    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: addHifDevice\n"));
    AR_DEBUG_ASSERT(func != NULL);
    hifdevice = (HIF_DEVICE *)kzalloc(sizeof(HIF_DEVICE), GFP_KERNEL);
    AR_DEBUG_ASSERT(hifdevice != NULL);
    if (hifdevice == NULL) {
        return NULL;            /* correction 0221: the assertion is compiled out */
    }
#if HIF_USE_DMA_BOUNCE_BUFFER
    hifdevice->dma_buffer = kmalloc(HIF_DMA_BUFFER_SIZE, GFP_KERNEL);
    AR_DEBUG_ASSERT(hifdevice->dma_buffer != NULL);
    if (hifdevice->dma_buffer == NULL) {
        kfree(hifdevice);       /* correction 0221 */
        return NULL;
    }
#endif
    hifdevice->func = func;
    mutex_init(&hifdevice->dsr_mutex);
    INIT_DELAYED_WORK(&hifdevice->irqpoll_work, hifIrqPollWork);
    sdio_set_drvdata(func, hifdevice);
    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: addHifDevice; 0x%p\n", hifdevice));
    return hifdevice;
}

static HIF_DEVICE *
getHifDevice(struct sdio_func *func)
{
    AR_DEBUG_ASSERT(func != NULL);
    return (HIF_DEVICE *)sdio_get_drvdata(func);
}

static void
delHifDevice(HIF_DEVICE * device)
{
    AR_DEBUG_ASSERT(device!= NULL);
    AR_DEBUG_PRINTF(ATH_DEBUG_TRACE, ("AR6000: delHifDevice; 0x%p\n", device));
    /* correction 0221: the function must not keep pointing at the freed device */
    sdio_set_drvdata(device->func, NULL);
    if (device->dma_buffer != NULL) {
        kfree(device->dma_buffer);
    }
    kfree(device);
}

static void ResetAllCards(void)
{
}

void HIFClaimDevice(HIF_DEVICE  *device, void *context)
{
    device->claimedContext = context;
}

void HIFReleaseDevice(HIF_DEVICE  *device)
{
    device->claimedContext = NULL;
}

A_STATUS HIFAttachHTC(HIF_DEVICE *device, HTC_CALLBACKS *callbacks)
{
    if (device->htcCallbacks.context != NULL) {
            /* already in use! */
        return A_ERROR;
    }
    device->htcCallbacks = *callbacks;
    return A_OK;
}

void HIFDetachHTC(HIF_DEVICE *device)
{
    A_MEMZERO(&device->htcCallbacks,sizeof(device->htcCallbacks));
}




