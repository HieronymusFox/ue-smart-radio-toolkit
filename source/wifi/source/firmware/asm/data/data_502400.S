# data_502400.S - initialized data from the load address 0x502400: tables, jump tables, the strings, the start-up copy/clear descriptor (section .fwdata)
# type: const uint8_t wlan_bcast_mac[6]
wlan_bcast_mac:
    .byte 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
# type: const struct wlan_rateset wlan_default_basic_rates[4]; /* 0x40 bytes; struct wlan_rateset { uint8_t count; uint8_t rate[15]; } indexed by phy mode */
wlan_default_basic_rates:
    .byte 0x03, 0x0c, 0x18, 0x30, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    .byte 0x04, 0x02, 0x04, 0x0b, 0x16, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    .byte 0x04, 0x02, 0x04, 0x0b, 0x16, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    .byte 0x03, 0x0c, 0x18, 0x30, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
# type: const void *wmm_tspec_ptrs_init[4]; /* all 0 */
wmm_tspec_ptrs_init:
    .space 16
# type: const uint8_t wmm_oui[4] = {0x00,0x50,0xf2,0x02};
wmm_oui:
    .byte 0x00, 0x50, 0xf2, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
# type: const int32_t wmi_ext_jump_table[7]
wmi_ext_jump_table:
    .word .Lb_51b90b - wmi_cmd_extension    # case 0
    .word .Lb_51b9b5 - wmi_cmd_extension    # case 1
    .word .Lb_51b97d - wmi_cmd_extension    # case 2
    .word .Lb_51b94b - wmi_cmd_extension    # case 3
    .word .Lb_51b941 - wmi_cmd_extension    # case 4
    .word .Lb_51b937 - wmi_cmd_extension    # case 5
    .word .Lb_51b921 - wmi_cmd_extension    # case 6
    .byte 0x00, 0x00, 0x00, 0x00
# type: const uint8_t wmi_wow_list_template[0x220]; /* all zero; 0x214 bytes are copied, 12 bytes of alignment follow to 0x5026b0 */
wmi_wow_list_template:
    .space 544
# type: const uint8_t wpa_ie_oui_type[4]
wpa_ie_oui_type:
    .byte 0x00, 0x50, 0xf2, 0x01
# type: const uint8_t wpa_suite_wep104[4]
wpa_suite_wep104:
    .byte 0x00, 0x50, 0xf2, 0x05, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
# type: const uint8_t wpa_cipher_suites[8][4]; /* 32 bytes, indexed by the cipher type; [0] WEP-40 00:50:f2:01, [1] TKIP 00:50:f2:02 (wpa_cipher_suites_tkip), [3] CCMP 00:50:f2:04 (wpa_cipher_suites_ccmp), [5] none/use-group 00:50:f2:00, [2] [4] [6] [7] zero */
wpa_cipher_suites:
    .byte 0x00, 0x50, 0xf2, 0x01
# type: const uint8_t wpa_cipher_suites_tkip[4]; /* wpa_cipher_suites + 4 = wpa_cipher_suites[1] = 00:50:f2:02 */
wpa_cipher_suites_tkip:
    .byte 0x00, 0x50, 0xf2, 0x02, 0x00, 0x00, 0x00, 0x00
# type: const uint8_t wpa_cipher_suites_ccmp[4]; /* wpa_cipher_suites + 12 = wpa_cipher_suites[3] = 00:50:f2:04 */
wpa_cipher_suites_ccmp:
    .byte 0x00, 0x50, 0xf2, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x50, 0xf2, 0x00, 0x00, 0x00, 0x00, 0x00
    .byte 0x00, 0x00, 0x00, 0x00
# type: const uint8_t wpa_akm_suites[2][4]; /* 8 bytes: [0] 802.1X 00:50:f2:01, [1] PSK 00:50:f2:02 (wpa_akm_suites_psk); 8 zero bytes of alignment follow to 0x5026f0 */
wpa_akm_suites:
    .byte 0x00, 0x50, 0xf2, 0x01
# type: const uint8_t wpa_akm_suites_psk[4]; /* wpa_akm_suites + 4 = wpa_akm_suites[1] = 00:50:f2:02 */
wpa_akm_suites_psk:
    .byte 0x00, 0x50, 0xf2, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
# type: const uint8_t rsn_cipher_suites[9][4]; /* 36 bytes: [0] WEP-40 00:0f:ac:01, [1] TKIP 00:0f:ac:02 (rsn_cipher_suites_tkip), [2] 00:0f:ac:03, [3] CCMP 00:0f:ac:04 (rsn_cipher_suites_ccmp), [5] use-group 00:0f:ac:00, [8] WEP-104 00:0f:ac:05 (rsn_cipher_suites_wep104), [4] [6] [7] zero */
rsn_cipher_suites:
    .byte 0x00, 0x0f, 0xac, 0x01
# type: const uint8_t rsn_cipher_suites_tkip[4]; /* rsn_cipher_suites + 4 = rsn_cipher_suites[1] = 00:0f:ac:02; [2] (00:0f:ac:03) follows */
rsn_cipher_suites_tkip:
    .byte 0x00, 0x0f, 0xac, 0x02, 0x00, 0x0f, 0xac, 0x03
# type: const uint8_t rsn_cipher_suites_ccmp[4]; /* rsn_cipher_suites + 12 = rsn_cipher_suites[3] = 00:0f:ac:04 */
rsn_cipher_suites_ccmp:
    .byte 0x00, 0x0f, 0xac, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x0f, 0xac, 0x00, 0x00, 0x00, 0x00, 0x00
    .byte 0x00, 0x00, 0x00, 0x00
# type: const uint8_t rsn_cipher_suites_wep104[4]; /* rsn_cipher_suites + 32 = rsn_cipher_suites[8] = 00:0f:ac:05 */
rsn_cipher_suites_wep104:
    .byte 0x00, 0x0f, 0xac, 0x05
# type: const uint8_t rsn_akm_suites[2][4]; /* 8 bytes: [0] 802.1X 00:0f:ac:01, [1] PSK 00:0f:ac:02 (rsn_akm_suites_psk); 4 zero bytes of alignment to 0x502720 */
rsn_akm_suites:
    .byte 0x00, 0x0f, 0xac, 0x01
# type: const uint8_t rsn_akm_suites_psk[4]; /* rsn_akm_suites + 4 = rsn_akm_suites[1] = 00:0f:ac:02 */
rsn_akm_suites_psk:
    .byte 0x00, 0x0f, 0xac, 0x02, 0x00, 0x00, 0x00, 0x00
# type: const uint8_t ieee80211_broadcast_addr[8]
ieee80211_broadcast_addr:
    .byte 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0x00, 0x00
# type: const uint8_t ieee80211_zero_addr[8]
ieee80211_zero_addr:
    .space 8
# type: const uint8_t llc_snap_rfc1042[8]
llc_snap_rfc1042:
    .byte 0xaa, 0xaa, 0x03, 0x00, 0x00, 0x00, 0x00, 0x00
# type: const uint8_t llc_snap_bridge_tunnel[8]
llc_snap_bridge_tunnel:
    .byte 0xaa, 0xaa, 0x03, 0x00, 0x00, 0xf8, 0x00, 0x00
# type: const int32_t wmi_cmd_txrx_qos_jt[53]; /* 212 bytes + 4 zero bytes of alignment (0x502740..0x502818); entry = target - wmi_cmd_txrx_qos, case = command id - 5 */
wmi_cmd_txrx_qos_jt:
    .word .Lb_51f23d - wmi_cmd_txrx_qos    # case 0
    .word .Lb_51f2aa - wmi_cmd_txrx_qos    # case 1
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 2
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 3
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 4
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 5
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 6
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 7
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 8
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 9
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 10
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 11
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 12
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 13
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 14
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 15
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 16
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 17
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 18
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 19
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 20
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 21
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 22
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 23
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 24
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 25
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 26
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 27
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 28
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 29
    .word .Lb_51f29c - wmi_cmd_txrx_qos    # case 30
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 31
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 32
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 33
    .word .Lb_51f28e - wmi_cmd_txrx_qos    # case 34
    .word .Lb_51f280 - wmi_cmd_txrx_qos    # case 35
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 36
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 37
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 38
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 39
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 40
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 41
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 42
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 43
    .word .Lb_51f271 - wmi_cmd_txrx_qos    # case 44
    .word .Lb_51f269 - wmi_cmd_txrx_qos    # case 45
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 46
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 47
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 48
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 49
    .word .Lb_51f22d - wmi_cmd_txrx_qos    # case 50
    .word .Lb_51f25a - wmi_cmd_txrx_qos    # case 51
    .word .Lb_51f24b - wmi_cmd_txrx_qos    # case 52
    .byte 0x00, 0x00, 0x00, 0x00
# type: const uint8_t txrx_bcast_addr[8]
txrx_bcast_addr:
    .byte 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0x00, 0x00
# type: const uint8_t wmm_up_to_ac[8] = {0,1,1,0,2,2,3,3};
wmm_up_to_ac:
    .byte 0x00, 0x01, 0x01, 0x00, 0x02, 0x02, 0x03, 0x03, 0x00, 0x01, 0x05, 0x06, 0x00, 0x00, 0x00, 0x00
# type: const uint8_t wow_dset_zero_buf[256]
wow_dset_zero_buf:
    .space 256
# type: const uint8_t wlan_bcast_addr[6] = {0xff x 6}
wlan_bcast_addr:
    .byte 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
# type: const uint32_t dc_bss_filter_jt[7]
dc_bss_filter_jt:
    .word .Lb_5265ad - dc_report_bssinfo    # case 0
    .word .Lb_5265e9 - dc_report_bssinfo    # case 1
    .word .Lb_5265e1 - dc_report_bssinfo    # case 2
    .word .Lb_5265db - dc_report_bssinfo    # case 3
    .word .Lb_5265c6 - dc_report_bssinfo    # case 4
    .word .Lb_5265b2 - dc_report_bssinfo    # case 5
    .word .Lb_52647c - dc_report_bssinfo    # case 6
    .byte 0x00, 0x00, 0x00, 0x00
# type: const uint32_t dc_param_jt[11]
dc_param_jt:
    .word .Lb_527037 - dc_param_ptr    # case 0
    .word .Lb_527026 - dc_param_ptr    # case 1
    .word .Lb_527066 - dc_param_ptr    # case 2
    .word .Lb_52702e - dc_param_ptr    # case 3
    .word .Lb_52705e - dc_param_ptr    # case 4
    .word .Lb_527058 - dc_param_ptr    # case 5
    .word .Lb_527052 - dc_param_ptr    # case 6
    .word .Lb_52704c - dc_param_ptr    # case 7
    .word .Lb_527046 - dc_param_ptr    # case 8
    .word .Lb_527040 - dc_param_ptr    # case 9
    .word .Lb_52703a - dc_param_ptr    # case 10
    .byte 0x00, 0x00, 0x00, 0x00
# type: const uint8_t wlan_broadcast_addr[6]
wlan_broadcast_addr:
    .byte 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0x00, 0x00
# type: const uint8_t ccx_phy_type_by_mode[8]; /* [0..3] = 4, 6, 5, 6 indexed by phy mode & 3; [4] = 3 and [5..7] = 0 are not read */
ccx_phy_type_by_mode:
    .byte 0x04, 0x06, 0x05, 0x06, 0x03, 0x00, 0x00, 0x00
# type: const uint8_t ccx_cisco_oui[4] = {0x00, 0x40, 0x96, 0x00}
ccx_cisco_oui:
    .byte 0x00, 0x40, 0x96, 0x00
# type: const char str_a_init_failed[18]; /* "A_INIT() FAILED.\n" */
str_a_init_failed:
    .asciz "A_INIT() FAILED.\n"
    .byte 0x00, 0x00
# type: const char str_installing_htc[33]; /* "Installing HTC 2.0 (HDR SZ:%d) \n" */
str_installing_htc:
    .asciz "Installing HTC 2.0 (HDR SZ:%d) \n"
    .byte 0x00, 0x00, 0x00
# type: const char str_begin_wlan_version[33]; /* "Begin WLAN version 0x%x - %s-%s\n" */
str_begin_wlan_version:
    .asciz "Begin WLAN version 0x%x - %s-%s\n"
    .byte 0x00, 0x00, 0x00
# type: const char str_build_date[12]; /* "Jun 30 2009" */
str_build_date:
    .asciz "Jun 30 2009"
# type: const char str_build_time[9]; /* "13:32:20" */
str_build_time:
    .asciz "13:32:20"
    .byte 0x00, 0x00, 0x00
# type: const char str_wreg_next_channel_failed[30]; /* "wreg_get_next_channel failed\n" */
str_wreg_next_channel_failed:
    .asciz "wreg_get_next_channel failed\n"
    .byte 0x00, 0x00
# type: const char str_unable_reset_hw[41]; /* "unable to reset hardware; hal status %u\n" */
str_unable_reset_hw:
    .asciz "unable to reset hardware; hal status %u\n"
    .byte 0x00, 0x00, 0x00
# type: const char str_unknown_cipher_passed[29]; /* "%s:Unknown cipher %d passed\n" */
str_unknown_cipher_passed:
    .asciz "%s:Unknown cipher %d passed\n"
    .byte 0x00, 0x00, 0x00
# type: const char str_wlan_get_crypto_type[21]; /* "wlan_get_crypto_type" */
str_wlan_get_crypto_type:
    .asciz "wlan_get_crypto_type"
    .byte 0x00, 0x00, 0x00
# type: const char str_error_install_key_index[41]; /* "%s: Error in installing key at index %d\n" */
str_error_install_key_index:
    .asciz "%s: Error in installing key at index %d\n"
    .byte 0x00, 0x00, 0x00
# type: const char str_wlan_install_group_key[23]; /* "wlan_install_group_key" */
str_wlan_install_group_key:
    .asciz "wlan_install_group_key"
    .byte 0x00
# type: const char str_rt_is_null[12]; /* "rt is NULL\n" */
str_rt_is_null:
    .asciz "rt is NULL\n"
# type: const char str_discard_erp_bad_len[] = "Discarding ERP Element - Bad Len\n";
str_discard_erp_bad_len:
    .asciz "Discarding ERP Element - Bad Len\n"
    .byte 0x00, 0x00
# type: const char str_recv_vendor_080046_probe_resp[];
str_recv_vendor_080046_probe_resp:
    .asciz "Receive Sony Probe response \n"
    .byte 0x00, 0x00
# type: const char str_unknown_tspec_action[] = "Received UNKNOWN action frame in ACTION_CATEGORY_CODE_TSPEC\n";
str_unknown_tspec_action:
    .asciz "Received UNKNOWN action frame in ACTION_CATEGORY_CODE_TSPEC\n"
    .byte 0x00, 0x00, 0x00
# type: const char str_malformed_tpc_req[] = "Malformed TPC request frame\n";
str_malformed_tpc_req:
    .asciz "Malformed TPC request frame\n"
    .byte 0x00, 0x00, 0x00
# type: const char str_recv_tpc_report[] = "Received TPC report frame\n";
str_recv_tpc_report:
    .asciz "Received TPC report frame\n"
    .byte 0x00
# type: const char str_unknown_spectrum_action[]; /* "Received unknown action frame in ACTION_CATEGORY_C..." */
str_unknown_spectrum_action:
    .asciz "Received unknown action frame in ACTION_CATEGORY_CODE_SPECMGMT\n"
# type: const char str_recv_action_category[] = "%s: Recv ACTION_CATEGORY_CODE %x\n";
str_recv_action_category:
    .asciz "%s: Recv ACTION_CATEGORY_CODE %x\n"
    .byte 0x00, 0x00
# type: const char str_ath_mlme_recv_action_frame[] = "ath_mlme_recv_action_frame";
str_ath_mlme_recv_action_frame:
    .asciz "ath_mlme_recv_action_frame"
    .byte 0x00
# type: const char str_unknown_action_category[42]; /* "Unknown category code %d in ACTION frame\n" */
str_unknown_action_category:
    .asciz "Unknown category code %d in ACTION frame\n"
    .byte 0x00, 0x00
# type: const char str_send_mgmt_null_abf[47]; /* "%s: called with NULL abf exitting for type %x\n" */
str_send_mgmt_null_abf:
    .asciz "%s: called with NULL abf exitting for type %x\n"
    .byte 0x00
# type: const char str_ieee80211_send_mgmt[20]; /* "ieee80211_send_mgmt" */
str_ieee80211_send_mgmt:
    .asciz "ieee80211_send_mgmt"
# type: const char str_set_appie_datalen[49]; /* "dataLen %d sizeof WMI_SET_APPIE_CMD %d ielen %d\n" */
str_set_appie_datalen:
    .asciz "dataLen %d sizeof WMI_SET_APPIE_CMD %d ielen %d\n"
    .byte 0x00, 0x00, 0x00
# type: const char str_cmd_option_not_supported[43]; /* "Command option not supported in 2.0: 0x%p\n" */
str_cmd_option_not_supported:
    .asciz "Command option not supported in 2.0: 0x%p\n"
    .byte 0x00
# type: const char str_cannot_alloc_rm_buffer[31]; /* "%s cannot allocate RM buffer \n" */
str_cannot_alloc_rm_buffer:
    .asciz "%s cannot allocate RM buffer \n"
    .byte 0x00
# type: const char str_txrx_get_rm_buffer[17]; /* "TXRX_GetRmBuffer" */
str_txrx_get_rm_buffer:
    .asciz "TXRX_GetRmBuffer"
    .byte 0x00, 0x00, 0x00
# type: const char str_out_of_sm_buffers[19]; /* "Out of Sm Buffers\n" */
str_out_of_sm_buffers:
    .asciz "Out of Sm Buffers\n"
    .byte 0x00
# type: const char str_atim_group_mark[]
str_atim_group_mark:
    .asciz "@"
    .byte 0x00, 0x00
# type: const char str_tspec_timer_arm[]
str_tspec_timer_arm:
    .asciz "Arming the periodic T-Spec timer for medium time...\n"
    .byte 0x00, 0x00, 0x00
# type: const char str_tspec_timer_disarm[]
str_tspec_timer_disarm:
    .asciz "Disarming the TSPEC medium time timer...\n"
    .byte 0x00, 0x00
# type: const char str_tspec_medium_changed[]
str_tspec_medium_changed:
    .asciz "Medium time changed. Periodic T-SPEC timer still ON.\ncurrent mediumTime %d new mediumTime %d\n"
    .byte 0x00, 0x00
# type: const char str_addts_up_ac[]
str_addts_up_ac:
    .asciz "up %d ac %d\n"
    .byte 0x00, 0x00, 0x00
# type: const char str_addts_medium_status[]
str_addts_medium_status:
    .asciz "mediumTime %d, status code %d\n"
    .byte 0x00
# type: const char str_wow_init_done[]
str_wow_init_done:
    .asciz "%s done ... host mode is %s\n"
    .byte 0x00, 0x00, 0x00
# type: const char str_wow_init[]
str_wow_init:
    .asciz "wow_init"
    .byte 0x00, 0x00, 0x00
# type: const char str_wow_awake[]
str_wow_awake:
    .asciz "awake"
    .byte 0x00, 0x00
# type: const char str_wow_asleep[]
str_wow_asleep:
    .asciz "asleep"
    .byte 0x00
# type: const char str_dot_mark[2]; /* "." */
str_dot_mark:
    .asciz "."
    .byte 0x00, 0x00
# type: const char str_hash_mark[2]; /* "#" */
str_hash_mark:
    .asciz "#"
    .byte 0x00, 0x00
# type: const char str_reg_code[16]; /* "Reg Code: 0x%x\n" */
str_reg_code:
    .asciz "Reg Code: 0x%x\n"
# type: const char str_country[13]; /* "Country: %s\n" */
str_country:
    .asciz "Country: %s\n"
    .byte 0x00, 0x00, 0x00
# type: const char str_bogus_disconnect[22]; /* "%s: Bogus disconnect\n" */
str_bogus_disconnect:
    .asciz "%s: Bogus disconnect\n"
    .byte 0x00, 0x00
# type: const char str_cm_disconnect_event[21]; /* "_cm_disconnect_event" */
str_cm_disconnect_event:
    .asciz "_cm_disconnect_event"
    .byte 0x00, 0x00, 0x00
# type: const char str_fmt_s_d_d[11]; /* "%s: %d %d\n" */
str_fmt_s_d_d:
    .asciz "%s: %d %d\n"
    .byte 0x00
# type: const char str_handling_sco_during_a2dp[26]; /* "handling sco during a2dp\n" */
str_handling_sco_during_a2dp:
    .asciz "handling sco during a2dp\n"
    .byte 0x00, 0x00
# type: const char str_sco_during_a2dp_fl_edge[25]; /* "sco during a2dp fl edge\n" */
str_sco_during_a2dp_fl_edge:
    .asciz "sco during a2dp fl edge\n"
    .byte 0x00, 0x00, 0x00
# type: const char str_no_more_bt_acl[16]; /* "no more bt-acl\n" */
str_no_more_bt_acl:
    .asciz "no more bt-acl\n"
# type: const char str_acl_coex_on[13]; /* "acl coex on\n" */
str_acl_coex_on:
    .asciz "acl coex on\n"
    .byte 0x00, 0x00, 0x00
# type: const char str_acl_w_n[9]; /* "acl W N\n" */
str_acl_w_n:
    .asciz "acl W N\n"
    .byte 0x00, 0x00, 0x00
# type: const char str_acl_coex_off[14]; /* "acl coex off\n" */
str_acl_coex_off:
    .asciz "acl coex off\n"
    .byte 0x00, 0x00
# type: const char str_its_2ev3_pkt[15]; /* "Its 2-EV3 pkt\n" */
str_its_2ev3_pkt:
    .asciz "Its 2-EV3 pkt\n"
    .byte 0x00
# type: const char str_sco_coex_on[14]; /* "Sco coex on \n" */
str_sco_coex_on:
    .asciz "Sco coex on \n"
    .byte 0x00, 0x00
# type: const char str_i_w[5]; /* "I w\n" */
str_i_w:
    .asciz "I w\n"
    .byte 0x00, 0x00, 0x00
# type: const char str_sco_off[9]; /* "SCO OFF\n" */
str_sco_off:
    .asciz "SCO OFF\n"
    .byte 0x00, 0x00, 0x00
# type: const char str_a2dp_coex_on[14]; /* "a2dp coex on\n" */
str_a2dp_coex_on:
    .asciz "a2dp coex on\n"
    .byte 0x00, 0x00
# type: const char str_a2dp_coex_off[15]; /* "a2dp coex off\n" */
str_a2dp_coex_off:
    .asciz "a2dp coex off\n"
    .byte 0x00
# type: const char str_coex_recon[12]; /* "Coex recon\n" */
str_coex_recon:
    .asciz "Coex recon\n"
# type: const char str_lowrate_reconnect[22]; /* "lowRate-reconnect %d\n" */
str_lowrate_reconnect:
    .asciz "lowRate-reconnect %d\n"
    .byte 0x00, 0x00
# type: const char str_a2dp_off[10]; /* "A2DP OFF\n" */
str_a2dp_off:
    .asciz "A2DP OFF\n"
    .byte 0x00, 0x00
# type: const char str_stream_status[25]; /* "stream =%d, status = %d\n" */
str_stream_status:
    .asciz "stream =%d, status = %d\n"
    .byte 0x00, 0x00, 0x00
# type: const char str_cant_start_stream[89]; /* "can't start/resume stream of type %d when another stream of type %d is already running.\n" */
str_cant_start_stream:
    .asciz "can't start/resume stream of type %d when another stream of type %d is already running.\n"
    .byte 0x00, 0x00, 0x00
# type: const char str_a2dp_on[10]; /* "A2DP ON \n": 8 bytes of text here, then the byte at 0x503054 (str_newline, "\n") and its NUL */
str_a2dp_on:
    .ascii "A2DP ON "
# type: const char str_newline[2]; /* "\n"; the tail of str_a2dp_on (str_a2dp_on + 8) */
str_newline:
    .asciz "\n"
    .byte 0x00, 0x00
# type: const char str_undefined_stream_type[46]; /* "Undefined streaType %x, BT_STREAM_A2DP = %x \n" */
str_undefined_stream_type:
    .asciz "Undefined streaType %x, BT_STREAM_A2DP = %x \n"
    .byte 0x00, 0x00
# type: const char str_sco_cycles_cnt[55]; /* "numScoCyclesCnt %d, dataResp = %d, stompScoRules = %d\n" */
str_sco_cycles_cnt:
    .asciz "numScoCyclesCnt %d, dataResp = %d, stompScoRules = %d\n"
    .byte 0x00
# type: const char str_stomp_duty_latency[30]; /* "stompDuty = %d, latency = %d\n" */
str_stomp_duty_latency:
    .asciz "stompDuty = %d, latency = %d\n"
    .byte 0x00, 0x00
# type: const char str_undefined_pspoll_latency[40]; /* "Undefined for PspollLatencyFraction %d\n" */
str_undefined_pspoll_latency:
    .asciz "Undefined for PspollLatencyFraction %d\n"
# type: const char str_sco_slots_idle_slots[47]; /* "ScoSlots %d, IdleSlots %d, lat mul %d, div %d\n" */
str_sco_slots_idle_slots:
    .asciz "ScoSlots %d, IdleSlots %d, lat mul %d, div %d\n"
    .byte 0x00
# type: const char str_fmt_s_newline[4]; /* "%s\n" */
str_fmt_s_newline:
    .asciz "%s\n"
# type: const char str_single_ant_switch[18]; /* "SINGLE_ANT_SWITCH" */
str_single_ant_switch:
    .asciz "SINGLE_ANT_SWITCH"
    .byte 0x00, 0x00
# type: const char str_dual_ant[9]; /* "DUAL_ANT" */
str_dual_ant:
    .asciz "DUAL_ANT"
    .byte 0x00, 0x00, 0x00
# type: const char str_colocated_bt[17]; /* "Colocated BT %s\n" */
str_colocated_bt:
    .asciz "Colocated BT %s\n"
    .byte 0x00, 0x00, 0x00
# type: const char str_bt_csr[4]; /* "CSR" */
str_bt_csr:
    .asciz "CSR"
# type: const char str_bt_qcom[5]; /* "QCOM" */
str_bt_qcom:
    .asciz "QCOM"
    .byte 0x00, 0x00, 0x00
# type: const char str_a2dp_param_limit[62]; /* "a2dp param-limit %d, burstCnt %d, dataResp = %d, btRole = %d\n" */
str_a2dp_param_limit:
    .asciz "a2dp param-limit %d, burstCnt %d, dataResp = %d, btRole = %d\n"
    .byte 0x00, 0x00
# type: const char str_bt_param_11a_separate_ant[27]; /* "BT_PARAM_11A_SEPARATE_ANT\n" */
str_bt_param_11a_separate_ant:
    .asciz "BT_PARAM_11A_SEPARATE_ANT\n"
    .byte 0x00
    .word fw_data_start_marker
    .word fw_data_start_marker
    .word wmi_htc_protocol_version
    .word fw_bss_end
