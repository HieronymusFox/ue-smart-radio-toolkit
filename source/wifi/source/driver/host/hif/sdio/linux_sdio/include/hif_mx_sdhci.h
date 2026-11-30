/*
 * hif_mx_sdhci.h (0266): a private copy of the SqueezeOS kernel's struct sdhci_host (drivers/mmc/host/mx_sdhci.h of
 * 2.6.26.8-rt16; the patched kernel's interrupt-count fix leaves this structure as it is) so that hif.c reads the SD
 * controller's private fields by name (offsetof) instead of by bare numbers.
 *
 * Every member type is the kernel's own (spinlock_t, tasklet_struct, work_struct, timer_list come from the kernel tree the
 * module is built against, with its .config), so the copy has the kernel's layout as long as the field list is the same.
 * hif_mx_sdhci_layout_check() fails the build (BUILD_BUG_ON) if any offset differs from the value read in the
 * disassembly of sdhci_enable_sdio_irq in both kernel trees and by sdhcpeek on the radio (2026-11-27 to 2026-11-30):
 * a kernel configuration that changes the layout (CONFIG_LEDS_CLASS, a lock debugging option, a non-RT spinlock_t)
 * stops the build loudly instead of building a module that misreads. struct mxc_mmc_platform_data is the kernel's own
 * definition (asm/arch/mmc.h), checked the same way.
 *
 * What still ties the driver to this kernel build: the field list itself (a kernel whose mx_sdhci.h adds, removes or
 * reorders members is not seen at build time; the run-time checks in hif.c, .mmc back-pointer, .irq range, .ioaddr an
 * I/O mapping, .plat_data in direct-mapped memory, are what remain then), and that mmc_priv(host) of an SDIO host is an
 * mx_sdhci host at all (hif.c checks the back-pointer before any other read). Only read; never written.
 */
#ifndef _HIF_MX_SDHCI_H_
#define _HIF_MX_SDHCI_H_

#include <linux/kernel.h>
#include <linux/stddef.h>
#include <linux/spinlock.h>
#include <linux/interrupt.h>
#include <linux/workqueue.h>
#include <linux/timer.h>
#include <linux/mmc/host.h>
#ifdef CONFIG_LEDS_CLASS
#include <linux/leds.h>
#endif
#include <asm/arch/mmc.h>       /* struct mxc_mmc_platform_data (include/asm-arm/arch-mxc/mmc.h) */

struct sdhci_chip;
struct regulator;
struct mmc_request;
struct mmc_command;
struct mmc_data;
struct scatterlist;
struct resource;
struct clk;

/* mx_sdhci.h struct sdhci_host, member for member (the #defines for flags left out) */
struct hif_mx_sdhci_host {
	struct sdhci_chip *chip;
	struct mmc_host *mmc;	/* MMC structure */

#ifdef CONFIG_LEDS_CLASS
	struct led_classdev led;	/* LED control */
#endif

	spinlock_t lock;	/* Mutex */

	int flags;		/* Host attributes */

	unsigned int max_clk;	/* Max possible freq (MHz) */
	unsigned int min_clk;	/* Min possible freq (MHz) */
	unsigned int timeout_clk;	/* Timeout freq (KHz) */

	unsigned int clock;	/* Current clock (MHz) */
	unsigned short power;	/* Current voltage */
	struct regulator *regulator_mmc;	/*! Regulator */

	struct mmc_request *mrq;	/* Current request */
	struct mmc_command *cmd;	/* Current command */
	struct mmc_data *data;	/* Current data request */
	unsigned int data_early:1;	/* Data finished before cmd */

	unsigned int id;	/* Id for SD/MMC block */
	int mode;		/* SD/MMC mode */
	int dma;		/* DMA channel number. */
	unsigned int dma_size;	/* Number of Bytes in DMA */
	unsigned int dma_len;	/* Length of the s-g list */
	unsigned int dma_dir;	/* DMA transfer direction */

	struct scatterlist *cur_sg;	/* We're working on this */
	int num_sg;		/* Entries left */
	int offset;		/* Offset into current sg */
	int remain;		/* Bytes left in current */

	struct resource *res;	/* IO map memory */
	int irq;		/* Device IRQ */
	int detect_irq;		/* Card Detect IRQ number. */
	int sdio_enable;	/* sdio interrupt enable number. */
	struct clk *clk;	/* Clock id */
	int bar;		/* PCI BAR index */
	unsigned long addr;	/* Bus address */
	void __iomem *ioaddr;	/* Mapped address */

	struct tasklet_struct card_tasklet;	/* Tasklet structures */
	struct tasklet_struct finish_tasklet;
	struct work_struct cd_wq;	/* card detection work queue */
	/* Platform specific data */
	struct mxc_mmc_platform_data *plat_data;

	struct timer_list timer;	/* Timer for timeouts */
};

/* the offsets measured on this kernel (both trees, disassembly of sdhci_enable_sdio_irq; sdhcpeek on the radio) */
#define HIF_MX_SDHCI_PRIV_AT        640     /* mmc_priv(host) - host: struct mmc_host.private */
#define HIF_MX_SDHCI_MMC_AT         4
#define HIF_MX_SDHCI_IRQ_AT         120
#define HIF_MX_SDHCI_SDIO_ENABLE_AT 128
#define HIF_MX_SDHCI_CLK_AT         132
#define HIF_MX_SDHCI_IOADDR_AT      144
#define HIF_MX_SDHCI_PLAT_DATA_AT   216
#define HIF_MX_SDHCI_CLK_FLG_AT     20      /* in struct mxc_mmc_platform_data */

/* the end of plat_data->clk_flg: hif.c checks that this byte range is direct-mapped memory before reading it */
#define HIF_MX_SDHCI_CLK_FLG_END \
	(offsetof(struct mxc_mmc_platform_data, clk_flg) + sizeof(((struct mxc_mmc_platform_data *)0)->clk_flg))

/* compile-time only: generates no code */
static inline void hif_mx_sdhci_layout_check(void)
{
	BUILD_BUG_ON(offsetof(struct mmc_host, private) != HIF_MX_SDHCI_PRIV_AT);
	BUILD_BUG_ON(offsetof(struct hif_mx_sdhci_host, mmc) != HIF_MX_SDHCI_MMC_AT);
	BUILD_BUG_ON(offsetof(struct hif_mx_sdhci_host, irq) != HIF_MX_SDHCI_IRQ_AT);
	BUILD_BUG_ON(offsetof(struct hif_mx_sdhci_host, sdio_enable) != HIF_MX_SDHCI_SDIO_ENABLE_AT);
	BUILD_BUG_ON(offsetof(struct hif_mx_sdhci_host, clk) != HIF_MX_SDHCI_CLK_AT);
	BUILD_BUG_ON(offsetof(struct hif_mx_sdhci_host, ioaddr) != HIF_MX_SDHCI_IOADDR_AT);
	BUILD_BUG_ON(offsetof(struct hif_mx_sdhci_host, plat_data) != HIF_MX_SDHCI_PLAT_DATA_AT);
	BUILD_BUG_ON(offsetof(struct mxc_mmc_platform_data, clk_flg) != HIF_MX_SDHCI_CLK_FLG_AT);
	BUILD_BUG_ON(sizeof(((struct hif_mx_sdhci_host *)0)->sdio_enable) != sizeof(int));
	BUILD_BUG_ON(sizeof(((struct mxc_mmc_platform_data *)0)->clk_flg) != sizeof(int));
}

#endif /* _HIF_MX_SDHCI_H_ */
