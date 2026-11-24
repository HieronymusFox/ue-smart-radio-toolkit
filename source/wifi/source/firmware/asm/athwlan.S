# athwlan.S - top-level source of the AR6002 firmware image 2.1.2.62: the macros, then .fwdata, then every function (one assembly unit, see BUILDING.md)

    .include "fwsrc.inc"

    .section .fwdata, "aw", @progbits
__fwdata_start:
    .include "data/data_502400.S"
    .include "data/literals_5031e8.S"
    .include "data/data_5041f4.S"
    .include "data/data_505000.S"
    .include "data/bss_5053c0.S"
    .include "data/tail_511340.S"
__fwdata_end:

    .include "text/btcoex.S"
    .include "text/cm.S"
    .include "text/cmnos.S"
    .include "text/co.S"
    .include "text/dc.S"
    .include "text/mgmt.S"
    .include "text/pm.S"
    .include "text/rc.S"
    .include "text/ro.S"
    .include "text/txrx.S"
    .include "text/txrxmg.S"
    .include "text/txrxrx.S"
    .include "text/unassigned_514000.S"
    .include "text/unassigned_518000.S"
    .include "text/unassigned_51c000.S"
    .include "text/unassigned_520000.S"
    .include "text/unassigned_524000.S"
    .include "text/unassigned_528000.S"
    .include "text/unassigned_52c000.S"
    .include "text/whal.S"
    .include "text/wlan.S"
    .include "text/wmi.S"
    .include "text/wow.S"
