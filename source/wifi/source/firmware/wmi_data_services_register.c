/* wmi_data_services_register.c - FIXED C for the stock function wmi_data_services_register: fills and registers the four WMI data service records with HTC (fix F-191) */
/*
 * @replaces wmi_data_services_register 0x51b6c0
 * @fix F-191 update HTC data service trailer_limit (+22) from 0x208 (520) to 0x320 (800) on all four data
 *      endpoints (0x101..0x104) to match the resized RX buffers so HTC can continue piggybacking trailers
 *      when a tail RX buffer holds 521..788 bytes. Trigger: fixes\hints\wmi_data_services_register.py.
 *
 * Stock:      0x51b6c0 (code view 0x91b6c0), 108 bytes, text/unassigned_518000.S
 * What:       the four 24-byte records at wmi_data_service_records (0x5080c0) get +4 wmi_data_rx,
 *             +8 wmi_data_send_done, +12 wmi_data_service_connect, u16 +20 0x600, u16 +22 0x320 (stock 0x208); then each
 *             record in turn gets its service id (u16 +16: 0x101..0x104) and is registered with
 *             htc_register_service (cmnos 0x1f0). The stock code reaches the ids through wmi_data_service_records_service_id_m72 + 72 + 24*i
 *             and the records 1..3 through the labels wmi_data_service_records_1, wmi_data_service_records_2, wmi_data_service_records_3: the same addresses.
 * Parameters: none.
 * Returns:    nothing.
 * Kind:       a loop of stores (LOOPGTZ in the stock code); calls through the cmnos table.
 */
#include "fw.h"

void wmi_data_services_register(void)
{
    u8 *rec = wmi_data_service_records;
    int i;

    for (i = 0; i < 4; i++) {
        u8 *r = rec + 24 * i;
        *(void **)(r + 4) = (void *)wmi_data_rx;
        *(void **)(r + 8) = (void *)wmi_data_send_done;
        *(void **)(r + 12) = (void *)wmi_data_service_connect;
        *(u16 *)(r + 20) = 0x600;
        *(u16 *)(r + 22) = 0x320;
    }
    *(u16 *)(wmi_data_service_records_service_id_m72 + 72) = 0x101;
    CMNOS_CALL(0x1f0)(rec);
    *(u16 *)(wmi_data_service_records_service_id_m72 + 96) = 0x102;
    CMNOS_CALL(0x1f0)(wmi_data_service_records_1);
    *(u16 *)(wmi_data_service_records_service_id_m72 + 120) = 0x103;
    CMNOS_CALL(0x1f0)(wmi_data_service_records_2);
    *(u16 *)(wmi_data_service_records_service_id_m72 + 144) = 0x104;
    CMNOS_CALL(0x1f0)(wmi_data_service_records_3);
}
