# bss_5053c0.S - the zero area the start-up routine clears (0x5053c0..0x511340), labels where the code points (section .fwdata)
# type: uint32_t wmi_htc_protocol_version
wmi_htc_protocol_version:
    .byte 0x00, 0x00, 0x00, 0x00
# type: struct wlan_dev wlan_dev; /* 0x135c bytes, 0x5053c4..0x50671f: the device (WLAN) context, the dev or wlan argument of most routines */
wlan_dev:
    .space 468
# type: uint8_t wlan_dev_mac_addr[6]; /* wlan_dev+0x1d4: the station's own MAC address */
wlan_dev_mac_addr:
    .space 3576
# type: uint8_t wlan_dev_regdomain_m508[]; /* = (uint8_t *)&wlan_dev + 0xfcc: a base address the compiler used to reach dev+0x11c8; no field of its own (it lies inside wlan_node_table[15]) */
wlan_dev_regdomain_m508:
    .space 252
# type: uint8_t wlan_dev_board_opts_m252[]; /* = (uint8_t *)&wlan_dev + 0x10c8: a base address the compiler used to reach dev+0x11c4 and dev+0x11c8 */
wlan_dev_board_opts_m252:
    .space 252
# type: uint32_t wlan_dev_board_opts; /* wlan_dev+0x11c4: board option word from whal_init; bits 0..7 kept, bits 8..15 handed to cmnos 0x23c at boot */
wlan_dev_board_opts:
    .space 408
# type: u32 txrx_ac_htc_endpoint[4]
txrx_ac_htc_endpoint:
    .space 16
# type: uint32_t wmi_data_class_of_ep[22]
wmi_data_class_of_ep:
    .space 88
# type: struct wlan_crypto wlan_crypto_ctx
wlan_crypto_ctx:
    .space 1688
# type: struct wlan_conn wlan_conn_ctx
wlan_conn_ctx:
    .space 880
# type: uint8_t wlan_conn_ctx_dtim_policy_m254[]; /* = (uint8_t *)&wlan_conn_ctx + 0x370: a base address the compiler used to reach conn+0x46e; no field of its own */
wlan_conn_ctx_dtim_policy_m254:
    .space 232
# type: cmnos_timer_t wlan_keepalive_timer
wlan_keepalive_timer:
    .space 24
# type: struct pm_ctx pm_ctx; /* 0x160 bytes */
pm_ctx:
    .space 24
# type: uint32_t pm_ctx_atim_wait_ms; /* pm_ctx+0x18: IBSS ATIM wait time, ms (20; retry + 10 when set) */
pm_ctx_atim_wait_ms:
    .byte 0x00, 0x00, 0x00, 0x00
# type: uint32_t pm_ctx_atim_retry_ms; /* pm_ctx+0x1c: IBSS ATIM retry time, ms (10) */
pm_ctx_atim_retry_ms:
    .space 12
# type: cmnos_timer_t pm_adhoc_window_timer; /* pm+0x28, 0x14 bytes */
pm_adhoc_window_timer:
    .space 11
# type: uint8_t pm_ctx_my_beacon_policy_count_m241[]; /* = (uint8_t *)&pm_ctx + 0x33: a base address (inside pm_adhoc_window_timer); no field of its own */
pm_ctx_my_beacon_policy_count_m241:
    .byte 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
# type: uint8_t pm_ctx_bmiss_hold_m236[]; /* = (uint8_t *)&pm_ctx + 0x3a: a base address (inside pm_adhoc_window_timer); no field of its own */
pm_ctx_bmiss_hold_m236:
    .byte 0x00, 0x00
# type: uint8_t pm_ctx_bmiss_hold_m234[]; /* = (uint8_t *)&pm_ctx + 0x3c: used only as a base address; the byte here is pm_ctx.ibss_ps_enabled, reached through pm_ctx+60 */
pm_ctx_bmiss_hold_m234:
    .byte 0x00
# type: uint8_t pm_ctx_ibss_ttl; /* pm_ctx+0x3d: IBSS power-save TTL (5) */
pm_ctx_ibss_ttl:
    .space 27
# type: cmnos_timer_t pm_ctx_pspoll_timer; /* pm_ctx+0x58, 0x14 bytes, then u8 armed +0x6c, u8 repeat +0x6d: PS-poll response timer */
pm_ctx_pspoll_timer:
    .space 24
# type: cmnos_timer_t pm_ctx_idle_timer; /* pm_ctx+0x70, 0x14 bytes, then u8 armed +0x84, u8 repeat +0x85: idle timer */
pm_ctx_idle_timer:
    .space 24
# type: cmnos_timer_t pm_ctx_apsd_sp_timer; /* pm_ctx+0x88, 0x14 bytes, then u8 armed +0x9c, u8 repeat +0x9d: U-APSD service-period timer */
pm_ctx_apsd_sp_timer:
    .space 8
# type: uint8_t pm_ctx_pspoll_left_m52[]; /* = (uint8_t *)&pm_ctx + 0x90: a base address (inside pm_ctx_apsd_sp_timer); no field of its own */
pm_ctx_pspoll_left_m52:
    .space 8
# type: uint8_t pm_ctx_idle_period_ticks_m152[]; /* = (uint8_t *)&pm_ctx + 0x98: a base address (inside pm_ctx_apsd_sp_timer); no field of its own */
pm_ctx_idle_period_ticks_m152:
    .space 8
# type: cmnos_timer_t pm_ctx_apsd_trigger_timer; /* pm_ctx+0xa0, 0x14 bytes, then u8 armed +0xb4, u8 repeat +0xb5: U-APSD trigger-interval timer */
pm_ctx_apsd_trigger_timer:
    .byte 0x00, 0x00, 0x00, 0x00, 0x00
# type: uint8_t pm_ctx_all_beacon_policy_count_m128[]; /* = (uint8_t *)&pm_ctx + 0xa5: a base address (inside pm_ctx_apsd_trigger_timer); no field of its own */
pm_ctx_all_beacon_policy_count_m128:
    .space 28
# type: uint8_t pm_ctx_bmiss_hold_m101[]; /* = (uint8_t *)&pm_ctx + 0xc1: a base address (inside pm_ctx.pspoll_budget); no field of its own */
pm_ctx_bmiss_hold_m101:
    .space 23
# type: uint32_t pm_ctx_null_fail_count; /* pm_ctx+0xd8: null frames that failed, cleared when read */
pm_ctx_null_fail_count:
    .space 136
# type: uint32_t wlan_intr_causes[2]; /* [0] this pass, [1] carried over */
wlan_intr_causes:
    .space 16
# type: int (*wlan_intr_handlers[16])(void *wlan);
wlan_intr_handlers:
    .space 64
# type: uint32_t wmi_error_report_mask
wmi_error_report_mask:
    .byte 0x00, 0x00, 0x00, 0x00
# type: struct wmi_ctx { void *wlan; uint8_t sync_rx_map; uint8_t sync_expected_map; uint16_t pad; uint32_t sync_pending; uint32_t ready; } wmi_ctx; /* 0x10 bytes */
wmi_ctx:
    .space 12
# type: uint32_t wmi_ctx_ready; /* wmi_ctx+0x0c: 1 once the target has told the host it is ready; the ROM's WMI event senders send nothing while it is 0 */
wmi_ctx_ready:
    .space 47
# type: struct host_app_area_s { uint32_t wmi_protocol_ver; } wmi_host_app_area; /* the label is 0x50747f; every use rounds it down to 16: storage at 0x507470 */
wmi_host_app_area:
    .space 33
# type: uint8_t wmi_dbglog_buffers[2][0x60c]
wmi_dbglog_buffers:
    .space 31
# type: uint8_t wmi_dbglog_buffers_p31[]; /* = (uint8_t *)wmi_dbglog_buffers + 0x1f: buffer 0 plus 31, rounded down to 16 gives the log buffer 0x5074b0; no field of its own */
wmi_dbglog_buffers_p31:
    .space 1548
# type: uint8_t wmi_dbglog_buffers_1_p31[]; /* = (uint8_t *)wmi_dbglog_buffers[1] + 0x1f: rounded down to 16 gives the log buffer 0x507ac0; no field of its own */
wmi_dbglog_buffers_1_p31:
    .space 1469
# type: uint8_t wmi_data_service_records_service_id_m72[]; /* = (uint8_t *)wmi_dbglog_buffers + 0xbe8 = wmi_data_service_records - 0x38: a base address the compiler used for the service ids; no field of its own */
wmi_data_service_records_service_id_m72:
    .space 48
# type: uint8_t wmi_dbglog_buffers_end[8]; /* = wmi_dbglog_buffers + 0xc18, one past the two buffers; used only as the end bound; its 8 bytes are not read or written by the image */
wmi_dbglog_buffers_end:
    .space 8
# type: struct htc_service_record wmi_data_service_records[4]
wmi_data_service_records:
    .space 23
# type: uint8_t wmi_dbglog_buffers_end_p31[]; /* = (uint8_t *)wmi_data_service_records + 0x17 = wmi_dbglog_buffers_p31 + 2 * 0x60c: the end value of wmi_attach's buffer loop; no field of its own */
wmi_dbglog_buffers_end_p31:
    .byte 0x00
# type: struct htc_service_record wmi_data_service_records_1; /* = &wmi_data_service_records[1], service 0x102 */
wmi_data_service_records_1:
    .space 24
# type: struct htc_service_record wmi_data_service_records_2; /* = &wmi_data_service_records[2], service 0x103 */
wmi_data_service_records_2:
    .space 24
# type: struct htc_service_record wmi_data_service_records_3; /* = &wmi_data_service_records[3], service 0x104 */
wmi_data_service_records_3:
    .space 24
# type: uint32_t wmi_saved_system_sleep
wmi_saved_system_sleep:
    .byte 0x00, 0x00, 0x00, 0x00
# type: rc_ctx_t *rc_ctx_ptr /* -> 0x1c-byte rc_ctx_t, live 0x512b90 */
rc_ctx_ptr:
    .byte 0x00, 0x00, 0x00, 0x00
# type: cm_csa_t cm_csa_state /* 0x20 bytes */
cm_csa_state:
    .space 12
# type: timer_t cm_csa_timer /* = cm_csa_state + 0xc, 20 bytes */
cm_csa_timer:
    .space 20
# type: void *cserv_ctx_table[6] /* co, dc, ro, cm, wlan, - */
cserv_ctx_table:
    .space 24
# type: txrx_ctx_t *txrx_ctx_ptr /* -> 0x9b8-byte context, live 0x512bb0 */
txrx_ctx_ptr:
    .space 48
# type: txrx_buf_desc_t txrx_buf_desc[48] /* 24 bytes each */
txrx_buf_desc:
    .space 1167
# type: u8 txrx_host_buf_arena[10][0x67c] /* at 0x508610 (literal 0x50861f & ~0xf) */
txrx_host_buf_arena:
    .space 4096
    .space 4096
    .space 4096
    .space 4096
    .space 240
# type: u8 txrx_rx_ring_bufs[21][0x238] /* at 0x50c700 */
txrx_rx_ring_bufs:
    .space 4096
    .space 4096
    .space 3760
# type: u8 txrx_mgmt_bufs[5][0x148] /* at 0x50f5b0 */
txrx_mgmt_bufs:
    .space 1664
# type: u8 txrx_small_bufs[11][0x78] /* at 0x50fc30 */
txrx_small_bufs:
    .space 1344
# type: uint8_t txrx_rm_buf[]; /* label 0x51017f = storage 0x510170 + 15; storage 0x510170..0x5103f3 (644 bytes), used as a 16-aligned buffer at 0x510170: descriptor length 0x224, data at +0x5e */
txrx_rm_buf:
    .space 629
# type: void *wow_ctx_ptr
wow_ctx_ptr:
    .byte 0x00, 0x00, 0x00, 0x00
# type: void *htc_ctx_cache
htc_ctx_cache:
    .byte 0x00, 0x00, 0x00, 0x00
# type: struct { uint32_t installed; uint32_t overdue_kicks; void *saved_slot88; void *running_obj; void *running_cb; uint32_t wdt_rescues; } cmnos_timer_ram_state
cmnos_timer_ram_state:
    .space 24
# type: uint32_t cmnos_timer_dispatch_count
cmnos_timer_dispatch_count:
    .byte 0x00, 0x00, 0x00, 0x00
# type: struct whal_ram_ctx whal_ram_ctx; /* 68 bytes: the HAL context pointer, the 12 saved ROM slot routines, power fields */
whal_ram_ctx:
    .space 68
# type: struct { void *pool_desc; uint8_t *bigbuf; uint32_t bigbuf_busy; }
wmi_evt_buf_state:
    .space 12
# type: struct co_ctx co_ctx; /* 76 bytes (0x4c), cleared by co_attach */
co_ctx:
    .byte 0x00, 0x00, 0x00, 0x00
# type: struct co_op co_ctx_op; /* co_ctx+0x04, 20 bytes: the current channel operation {chan, dwell_ms, arg, start_cb, end_cb}; chan 0 = none */
co_ctx_op:
    .space 36
# type: struct cmnos_timer co_dwell_timer; /* co_ctx+0x28, 20 bytes */
co_dwell_timer:
    .space 20
# type: uint32_t co_ctx_drain_timeout; /* co_ctx+0x3c: ms to wait for the transmit queues to drain before a channel change; CO parameter 0 */
co_ctx_drain_timeout:
    .space 16
# type: struct dc_ctx dc_ctx; /* 0x3f4 bytes (0x5104b4..0x5108a7), cleared by dc_attach */
dc_ctx:
    .space 12
# type: struct cmnos_timer dc_min_dwell_timer; /* dc_ctx+0x0c, 20 bytes */
dc_min_dwell_timer:
    .space 20
# type: struct cmnos_timer dc_step_timer; /* dc_ctx+0x20, 20 bytes */
dc_step_timer:
    .space 92
# type: uint8_t dc_ctx_chan_order[64]; /* dc_ctx+0x7c: the search's channel order, indexes into the regulatory channel table, 255 = empty; followed by u8 count +0xbc and u8 next +0xbd */
dc_ctx_chan_order:
    .space 84
# type: uint32_t dc_ctx_step_period; /* dc_ctx+0xd0: ms between search steps (dc_step_timer period); DC parameter 7 */
dc_ctx_step_period:
    .space 12
# type: struct dc_probed_ssid dc_ctx_probed_ssids[17]; /* dc_ctx+0xdc, 33 bytes each {u8 len; u8 ssid[32]} (WMI_PROBED_SSID_CMD table) */
dc_ctx_probed_ssids:
    .byte 0x00
# type: uint8_t dc_ctx_probed_ssid0_text[32]; /* dc_ctx+0xdd = dc_ctx_probed_ssids[0].ssid; the walk pointer of dc_beacon_rx's SSID compare */
dc_ctx_probed_ssid0_text:
    .space 340
# type: uint8_t dc_ctx_ssid_walk_end[]; /* dc_ctx+0x231 = (uint8_t *)&dc_ctx + 17*33: an end address, not a field; it falls on dc_ctx_probed_ssids[10].ssid[10] */
dc_ctx_ssid_walk_end:
    .space 92
# type: uint8_t dc_ctx_ssid_kind_m128[]; /* dc_ctx+0x28d, a base: [128 + i] is the kind byte of probed SSID i (dc_ctx+0x30d+i: 0 disabled, 1 specific, 2 any) */
dc_ctx_ssid_kind_m128:
    .byte 0x00, 0x00, 0x00
# type: uint8_t dc_ctx_probe_next_m144[]; /* dc_ctx+0x290, a base: +144 is the u32 next-probe index (dc_ctx+0x320), +148 the u32 seen mask (+0x324), [125 + i] the kind byte of SSID i (+0x30d+i) */
dc_ctx_probe_next_m144:
    .space 15
# type: uint8_t dc_ctx_probes_per_ssid_m128[]; /* dc_ctx+0x29f, a base: [128] is the u8 probes per SSID per channel (dc_ctx+0x31f) */
dc_ctx_probes_per_ssid_m128:
    .byte 0x00
# type: uint8_t dc_ctx_chan_repeats_m126[]; /* dc_ctx+0x2a0, a base: [126] u8 dwells done on the current channel (+0x31e), [127] u8 probes per SSID (+0x31f), +132 u32 seen mask (+0x324), +136 u32 wanted mask (+0x328) */
dc_ctx_chan_repeats_m126:
    .space 48
# type: uint8_t dc_ctx_reg_code_m136[]; /* dc_ctx+0x2d0, a base: +136 u32 regulatory code (+0x358), +128 u32 leading voted code (+0x350), +92 u32 country learning (+0x32c), [158] u8 Supported Channels element length (+0x36e) */
dc_ctx_reg_code_m136:
    .space 20
# type: uint8_t dc_ctx_ssid_mask_m68[]; /* dc_ctx+0x2e4, a base: +68 u32 wanted mask (+0x328), [59] u8 probes per SSID (+0x31f), [196] u8 channel hint (+0x3a8) */
dc_ctx_ssid_mask_m68:
    .space 12
# type: uint8_t dc_ctx_supp_chan_pairs_m127[]; /* dc_ctx+0x2f0, a base: [127 + 2k] first channel and [128 + 2k] count of pair k of the Supported Channels element (dc_supported_channels_ie+2) */
dc_ctx_supp_chan_pairs_m127:
    .space 56
# type: uint8_t dc_ctx_chan_hint_m128[]; /* dc_ctx+0x328, a base: [128] is dc_ctx_chan_hint (+0x3a8). The word at its own address is the wanted-SSID mask, reached only through dc_ctx+0x328 */
dc_ctx_chan_hint_m128:
    .byte 0x00, 0x00, 0x00, 0x00
# type: uint32_t dc_ctx_country_learn; /* dc_ctx+0x32c: 1 = learn the regulatory domain from heard country elements during the next search; DC parameter 9 */
dc_ctx_country_learn:
    .space 44
# type: uint32_t dc_ctx_reg_code; /* dc_ctx+0x358: the regulatory code in force; DC parameter 8. The label is also the base of the profile filter byte [128] (+0x3d8) */
dc_ctx_reg_code:
    .byte 0x00, 0x00, 0x00, 0x00
# type: uint8_t dc_country_ie[17] (dc_ctx+0x35c)
dc_country_ie:
    .space 17
# type: uint8_t dc_supported_channels_ie[42] (dc_ctx+0x36d)
dc_supported_channels_ie:
    .space 47
# type: uint32_t dc_ctx_bss_filter; /* dc_ctx+0x39c: WMI_BSS_FILTER 0..6 (which beacons are reported to the host); DC parameter 1 */
dc_ctx_bss_filter:
    .byte 0x00, 0x00, 0x00, 0x00
# type: uint32_t dc_ctx_ie_mask; /* dc_ctx+0x3a0: the ieMask of WMI_SET_BSS_FILTER; DC parameter 10 */
dc_ctx_ie_mask:
    .space 8
# type: uint8_t dc_ctx_chan_hint; /* dc_ctx+0x3a8: index of the hinted channel in the regulatory channel table, 255 = none; DC parameter 4 (length 1) */
dc_ctx_chan_hint:
    .space 12
# type: struct cmnos_timer dc_beacon_update_timer; /* dc_ctx+0x3b4, 20 bytes */
dc_beacon_update_timer:
    .space 20
# type: uint32_t dc_ctx_beacon_resync; /* dc_ctx+0x3c8: 1 = the home channel's beacon timing must be re-acquired (off home on another band, or beacons missed); 0 once an own beacon is heard; DC parameter 5 */
dc_ctx_beacon_resync:
    .space 8
# type: uint32_t dc_ctx_default_search_flags; /* dc_ctx+0x3d0: DC parameter 0, default search flags: 0x2000 skip the connected BSS, 0x4000 passive only */
dc_ctx_default_search_flags:
    .byte 0x00, 0x00, 0x00, 0x00
# type: uint32_t dc_ctx_report_policy; /* dc_ctx+0x3d4: DC parameter 2, bit 0 = report every received BSS to the host while dwelling */
dc_ctx_report_policy:
    .byte 0x00, 0x00, 0x00, 0x00
# type: uint8_t dc_ctx_profile_filter; /* dc_ctx+0x3d8: DC parameter 3 (1 byte): bit 0 passed to the WPA/RSN profile match, bit 1 accept any BSS, bit 2 skip the WMM admission check, bit 3 follow a channel switch; 3 bytes after it untouched */
dc_ctx_profile_filter:
    .byte 0x00, 0x00, 0x00, 0x00
# type: struct cmnos_timer dc_dfs_hold_timer; /* dc_ctx+0x3dc, 0x14 bytes */
dc_dfs_hold_timer:
    .space 20
# type: uint32_t dc_ctx_max_dfs_active_ms; /* dc_ctx+0x3f0: DC parameter 6, ms on a radar channel before the hold timer fires, 2000 by default, -1 = never; last word of dc_ctx (0x3f4 bytes) */
dc_ctx_max_dfs_active_ms:
    .byte 0x00, 0x00, 0x00, 0x00
# type: uint32_t ro_sq_beacon_policy_held; /* 1 while the signal-quality sampling holds pm_set_my_beacon_policy(2, 1); 0x5108ac..0x5108af after it untouched */
ro_sq_beacon_policy_held:
    .space 8
# type: struct ro_ctx ro_ctx; /* 0x600 bytes */
ro_ctx:
    .byte 0x00, 0x00, 0x00, 0x00
# type: int (*ro_ctx_refresh_cb)(); /* ro_ctx+4: callback of the roam-table refresh */
ro_ctx_refresh_cb:
    .byte 0x00, 0x00, 0x00, 0x00
# type: void *ro_ctx_refresh_arg; /* ro_ctx+8: argument of the refresh callback */
ro_ctx_refresh_arg:
    .space 32
# type: uint32_t ro_ctx_score_ctrl; /* ro_ctx+0x28: RO parameter 0, scoring control bits (31 at init) */
ro_ctx_score_ctrl:
    .byte 0x00, 0x00, 0x00, 0x00
# type: uint32_t ro_ctx_sq_ctrl; /* ro_ctx+0x2c: RO parameter 1, signal-quality control: bit 0 thresholds follow the average, bit 3 per-slot enable needed (5 at init) */
ro_ctx_sq_ctrl:
    .space 14
# type: uint16_t ro_search_set0_max_ms; /* ro_ctx+0x3a = ro_search_sets[0].max_ms: RO parameter 2 (2 bytes), longest interval of the not-connected periodic search, 0 = off */
ro_search_set0_max_ms:
    .space 46
# type: struct cmnos_timer ro_periodic_search_timer; /* ro_ctx+0x68, 0x14 bytes */
ro_periodic_search_timer:
    .space 24
# type: struct ro_bss ro_bss_records[8]; /* ro_ctx+0x80, 0xa0 each, to 0x510e2f */
ro_bss_records:
    .space 384
# type: extern uint8_t ro_ctx_roam_count_m928[]; /* = &ro_ctx.roam_count - 928 (inside ro_bss_records[2]) */
ro_ctx_roam_count_m928:
    .space 384
# type: extern uint8_t ro_roam_table_m512[]; /* = ro_roam_table - 512 */
ro_roam_table_m512:
    .byte 0x00, 0x00, 0x00, 0x00
# type: extern uint8_t ro_roam_table_m508[]; /* = ro_roam_table - 508 */
ro_roam_table_m508:
    .space 32
# type: extern uint8_t ro_ctx_roam_count_m508[]; /* = &ro_ctx.roam_count - 508 */
ro_ctx_roam_count_m508:
    .space 32
# type: extern uint8_t ro_ctx_bmiss_pending_m508[]; /* = &ro_ctx.bmiss_pending - 508 */
ro_ctx_bmiss_pending_m508:
    .space 12
# type: extern uint8_t ro_ctx_sq_enabled_m508[]; /* = &ro_ctx.sq_enabled - 508 */
ro_ctx_sq_enabled_m508:
    .space 8
# type: extern uint8_t ro_sq_slot0_interval_m508[]; /* = &ro_sq_slots[0].interval - 508 */
ro_sq_slot0_interval_m508:
    .byte 0x00, 0x00, 0x00, 0x00
# type: extern uint8_t ro_sq_slot0_interval_m504[]; /* = &ro_sq_slots[0].interval - 504 */
ro_sq_slot0_interval_m504:
    .space 16
# type: extern uint8_t ro_ctx_refresh_awake_m508[]; /* = &ro_ctx.refresh_awake - 508 */
ro_ctx_refresh_awake_m508:
    .byte 0x00, 0x00, 0x00, 0x00
# type: extern uint8_t ro_stats_bmiss_count_m508[]; /* = &ro_stats.bmiss_count - 508 */
ro_stats_bmiss_count_m508:
    .byte 0x00, 0x00, 0x00, 0x00
# type: extern uint8_t ro_stats_sq_int_400_count_m508[]; /* = &ro_stats.sq_int_400_count - 508 */
ro_stats_sq_int_400_count_m508:
    .byte 0x00, 0x00, 0x00, 0x00
# type: extern uint8_t ro_stats_sq_int_2000_count_m508[]; /* = &ro_stats.sq_int_2000_count - 508 */
ro_stats_sq_int_2000_count_m508:
    .space 218
# type: extern uint8_t ro_sq_slot0_high_m254[]; /* = &ro_sq_slots[0].high - 254 */
ro_sq_slot0_high_m254:
    .space 82
# type: extern uint8_t ro_ctx_roam_count_m124[]; /* = &ro_ctx.roam_count - 124 */
ro_ctx_roam_count_m124:
    .space 55
# type: extern uint8_t ro_sq_slot0_interval_m121[]; /* = &ro_sq_slots[0].interval - 121 */
ro_sq_slot0_interval_m121:
    .byte 0x00
# type: extern uint8_t ro_sq_slot0_high_m116[]; /* = &ro_sq_slots[0].high - 116 */
ro_sq_slot0_high_m116:
    .space 29
# type: extern uint8_t ro_stats_avg_rssi_m127[]; /* = &ro_stats.avg_rssi - 127 */
ro_stats_avg_rssi_m127:
    .byte 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
# type: struct ro_bss *ro_roam_table[8]; /* ro_ctx+0x580; followed by ro_ctx.roam_count (u32, +0x5a0) and ro_ctx.refresh_index (s8, +0x5a4) */
ro_roam_table:
    .space 80
# type: struct ro_sq_slot ro_sq_slots[2]; /* ro_ctx+0x5d0, 0xc each */
ro_sq_slots:
    .space 28
# type: struct ro_stats ro_stats; /* ro_ctx+0x5ec, 0x10 bytes, returned to the host */
ro_stats:
    .space 20
# type: struct cm_ctx cm_ctx; /* 0x170 bytes */
cm_ctx:
    .byte 0x00, 0x00, 0x00, 0x00
# type: uint8_t cm_ctx_auth_mode; /* cm_ctx+4: CM parameter 0 (1 byte), WMI_SET_AUTH_MODE: 0 RECONN_DO_AUTH, 1 RECONN_NOT_AUTH */
cm_ctx_auth_mode:
    .byte 0x00
# type: uint8_t cm_ctx_reassoc_mode; /* cm_ctx+5: CM parameter 1 (1 byte), WMI_SET_REASSOC_MODE: 0 REASSOC_DO_DISASSOC, 1 DONOT */
cm_ctx_reassoc_mode:
    .byte 0x00, 0x00
# type: uint8_t cm_assoc_req_info_data[255]; /* cm_assoc_req_info+1 = cm_ctx+7: capability (2), listen interval (2), then the IEs */
cm_assoc_req_info_data:
    .byte 0x00, 0x00, 0x00, 0x00
# type: uint8_t cm_assoc_req_info_ies[251]; /* cm_assoc_req_info+5 = cm_ctx+0xb: the request IEs */
cm_assoc_req_info_ies:
    .space 169
# type: extern uint8_t cm_ctx_disc_timeout_m84[]; /* = &cm_ctx.disc_timeout - 84 = cm_ctx+0xb4 */
cm_ctx_disc_timeout_m84:
    .byte 0x00, 0x00, 0x00, 0x00
# type: extern uint8_t cm_ctx_disc_timeout_m80[]; /* = &cm_ctx.disc_timeout - 80 = cm_ctx+0xb8 */
cm_ctx_disc_timeout_m80:
    .space 8
# type: extern uint8_t cm_ctx_flags_m96[]; /* = &cm_ctx.flags - 96 = cm_ctx+0xc0 */
cm_ctx_flags_m96:
    .space 32
# type: extern uint8_t cm_disconnect_timer_m44[]; /* = cm_disconnect_timer - 44 = cm_ctx+0xe0 */
cm_disconnect_timer_m44:
    .space 40
# type: uint32_t cm_ctx_disc_timeout; /* cm_ctx+0x108: CM parameter 4, disconnect timeout in ms (10000 at init), 0 = report at once */
cm_ctx_disc_timeout:
    .byte 0x00, 0x00, 0x00, 0x00
# type: struct cmnos_timer cm_disconnect_timer; /* cm_ctx+0x10c, 0x14 bytes; also the connect timer */
cm_disconnect_timer:
    .space 20
# type: uint32_t cm_ctx_flags; /* cm_ctx+0x120: CM parameter 2: bit 0 no connect scan / not connected search (scanCtrlFlags bit 0 clear), bit 1 CONNECT_ASSOC_POLICY_USER (connect control 0x01), bit 2 CONNECT_SEND_REASSOC (0x02, only with 0x01) */
cm_ctx_flags:
    .byte 0x00, 0x00, 0x00, 0x00
# type: uint32_t cm_ctx_handoff_triggers; /* cm_ctx+0x124: CM parameter 3, handoff triggers enabled (0x1de2 at init); cm_ctx+0x128 armed, +0x12c last source follow */
cm_ctx_handoff_triggers:
    .space 12
# type: struct cmnos_timer cm_handoff_timer; /* cm_ctx+0x130, 0x14 bytes */
cm_handoff_timer:
    .space 20
# type: uint8_t cm_last_bssid[6]; /* cm_ctx+0x144; 0x510ffa..0x510ffb after it untouched */
cm_last_bssid:
    .space 8
# type: struct cm_stats cm_stats; /* cm_ctx+0x14c, 0x14 bytes, returned to the host */
cm_stats:
    .space 36
# type: btcoex_ctx_t *btcoex_ctx_ptr; /* -> 0x5136f0, 0x228 bytes */
btcoex_ctx_ptr:
    .byte 0x00, 0x00, 0x00, 0x00
# type: struct ccx_ctx ccx_ctx; /* 0x31c bytes to the end of the cleared data 0x511340 (+0x122, +0x130, +0x2c4, +0x2ee, +0x316 not read or written) */
ccx_ctx:
    .space 796
