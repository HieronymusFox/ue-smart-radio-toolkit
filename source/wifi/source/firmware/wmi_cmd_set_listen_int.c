/* wmi_cmd_set_listen_int.c - FIXED C for the stock function wmi_cmd_set_listen_int: stores the requested listen interval (time and beacons) and the one in effect (fix F-109) */
/*
 * @replaces wmi_cmd_set_listen_int 0x515fcc
 * @fix F-109 the limit BI * listen-beacons and the request BI * listenBeacons are computed in 32 bits (stock mul16u
 *      then extui 0, 16 cut a product above 65535, e.g. 100 TU x 1000 = 100000 to 34464). Trigger:
 *      fixes\hints\wmi_cmd_set_listen_int.py (a product above 65535 on a path that computes it).
 *
 * Stock:      0x515fcc (code view 0x915fcc), 135 bytes, text/unassigned_514000.S
 * What:       limit = 0, or when the word at dev+0x1188+56 is set, (u16)(BI * the u16 at dev+0x134a), BI
 *             being the u16 at +32 of the word at dev+0xee4+0x120 (the beacon interval of the BSS).
 *             listenInterval (cmd[0]) not 0: conn+44 = it; when connected (the word at dev+0xee4+0x2dc,
 *             read before that store) and it is <= limit, conn+40 = it too and the change flag is set.
 *             listenBeacons (cmd[1]) not 0: conn+46 = it; when connected and (u16)(BI * it) <= limit,
 *             conn+42 = it and the flag is set. Flag set and infrastructure (dev+0x18c == 1):
 *             wlan_bcn_resync_request(dev). conn is the word at dev+0x1e0, read in each block.
 * Parameters: dev - the device context; cmd - the command {u16 listenInterval, u16 numBeacons}.
 * Returns:    nothing.
 * Kind:       guarded stores, MUL16U.
 */
#include "fw.h"

void wmi_cmd_set_listen_int(u8 *dev, const u16 *cmd)
{
    u8 *d = dev + 0x1188;
    u8 *e = dev + 0xee4;
    u32 li = cmd[0];
    u32 lb;
    u32 limit;
    u32 changed = 0;

    /* CONV02_ORDER keeps the reads in the stock order (the checker sees reads below 0x40000) */
    CONV02_ORDER();
    if (*(u32 *)(d + 56) == 0) {
        limit = 0;
    } else {
        u8 *bp = *(u8 **)(e + 0x120);
        u32 mult;
        CONV02_ORDER();
        mult = *(u16 *)(d + 0x1c2);
        CONV02_ORDER();
        limit = *(u16 *)(bp + 32) * mult;                  /* F-109: 32 bits */
    }

    if (li) {
        u8 *conn = *(u8 **)(dev + 0x1e0);
        u32 connected;
        CONV02_ORDER();
        connected = *(u32 *)(e + 0x2dc);
        CONV02_ORDER();
        *(u16 *)(conn + 44) = li;
        if (connected && li <= limit) {
            *(u16 *)(conn + 40) = li;
            changed = 1;
        }
    }
    lb = cmd[1];
    if (lb) {
        u8 *conn = *(u8 **)(dev + 0x1e0);
        u32 connected;
        CONV02_ORDER();
        connected = *(u32 *)(e + 0x2dc);
        CONV02_ORDER();
        *(u16 *)(conn + 46) = lb;
        if (connected) {
            u32 t = *(u16 *)(*(u8 **)(e + 0x120) + 32) * lb;   /* F-109: 32 bits */
            if (t <= limit) {
                *(u16 *)(conn + 42) = lb;
                changed = 1;
            }
        }
    }
    if (changed && *(u32 *)(dev + 0x18c) == 1)
        wlan_bcn_resync_request(dev);
}
