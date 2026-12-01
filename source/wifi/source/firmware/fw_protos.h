/* fw_protos.h - Typed prototypes of the AR6002 chip-firmware functions (firmware 2.1.2.62): the ROM division helpers and every RAM function, one line each, with the function's address. For reference when reading the C files in this folder. */
#ifndef FW_PROTOS_H
#define FW_PROTOS_H

/* ---- ROM helpers */
int32_t lib_divsi3(int32_t a, int32_t b);                                     /* ROM 0x4eead4 */
int32_t lib_modsi3(int32_t a, int32_t b);                                     /* ROM 0x4eeb34 */
uint32_t lib_udivsi3(uint32_t a, uint32_t b);                                 /* ROM 0x4eeb74 */
uint32_t lib_umodsi3(uint32_t a, uint32_t b);                                 /* ROM 0x4eebbc */

/* ---- the 796 functions converted to C (c/<name>.c), in stock address order; parameters narrower
   than 32 bits are declared u32/s32 and narrowed in the function (C_GUIDE.md, "Narrow parameters") */
void wlan_app_start(void);                                                      /* 0x515000 */
void wlan_first_search_done_cb(u8 *dev);                                        /* 0x51506c */
void wlan_htc_ready_cb(void);                                                   /* 0x51509c */
void wlan_main_init(void);                                                      /* 0x5150e8 */
int wlan_isr_cause200_assert(void *dev);                                        /* 0x515338 */
int wlan_isr_mib(void *dev);                                                    /* 0x515350 */
u32 wlan_crypto_hdr_space(u8 *dev, const u8 *wh);                               /* 0x515370 */
void wlan_crypto_init(u8 *dev);                                                 /* 0x51539c */
int wlan_crypto_encap(u8 *dev, void *node, void *txdesc, void *key, u32 cipher, u32 tid, void *txrx_152); /* 0x515414 */
int wlan_crypto_decap(u8 *dev, void *a1, void *a2, u32 keyidx_in, u32 a4_in, void *a5); /* 0x515454 */
u16 wlan_crypto_tkip_mic_check(u8 *dev, void *a1, void *a2, u32 keyidx_in, void *a4, void *a5); /* 0x5154a8 */
int wlan_get_crypto_type(int hal_cipher);                                       /* 0x5154d8 */
void wlan_crypto_leave_cleanup(u8 *dev, u32 unused_a3, void *unused_a4);        /* 0x515504 */
void wlan_wep_static_key_clear(u8 *dev);                                        /* 0x51553c */
int wlan_wep_static_key_is_set(u8 *dev);                                        /* 0x51555c */
void wlan_wep_static_key_apply(u8 *dev, u8 *node);                              /* 0x515574 */
void wlan_wep_static_key_store(u8 *dev, const u8 *hal_key, u32 keyidx_in);      /* 0x5155bc */
void wlan_crypto_set_bssid(u8 *dev, const u8 *bssid);                           /* 0x515614 */
void wlan_crypto_key_install_done(u8 *dev, u8 *node, int status);               /* 0x515630 */
int wlan_install_group_key(u8 *dev, const u8 *hal_key, u32 keyidx);             /* 0x515674 */
int wlan_install_pairwise_key(u8 *dev, u8 *node, const u8 *hal_key, int use_mac, u32 keyidx); /* 0x5156d0 */
void wlan_key_slot_delete(u8 *dev, u32 keyidx_in);                              /* 0x51570c */
void wlan_node_key_delete(u8 *dev, u8 *node);                                   /* 0x515734 */
void wlan_keys_delete_all(u8 *dev, u8 *node);                                   /* 0x515770 */
void wlan_group_key_add(u8 *dev, const u8 *hal_key, const u8 *rsc, u32 keyidx, u32 key_op_ctrl); /* 0x515798 */
void wlan_pairwise_key_add(u8 *dev, u8 *node, const u8 *hal_key, int use_mac, const u8 *rsc, u32 keyidx, u32 key_op_ctrl); /* 0x515808 */
void wlan_pmkid_cache_init(u8 *dev);                                            /* 0x5158a4 */
int wlan_pmkid_write_ie(u8 *dev, u8 *bss, u8 *out);                             /* 0x5158bc */
int wlan_pmkid_lookup(u8 *dev, const u8 *bssid);                                /* 0x5158f4 */
void wlan_pmkid_set(u8 *dev, const u8 *bssid, const u8 *pmkid);                 /* 0x515910 */
void wmi_cmd_add_cipher_key(u8 *dev, const u8 *cmd);                            /* 0x5159ec */
void wmi_cmd_set_tkip_countermeasures(u8 *dev, const u8 *cmd);                  /* 0x515b1c */
void wlan_tkip_mic_failure(u8 *dev, const u8 *wh);                              /* 0x515b94 */
void wlan_rx_decrypt_error(u8 *dev, const u8 *wh, void *a2, void *a3, u8 *st);  /* 0x515bc4 */
void wmi_cmd_delete_cipher_key(u8 *dev, const u8 *cmd);                         /* 0x515c40 */
void wmi_cmd_add_krk(u8 *dev, const u8 *krk);                                   /* 0x515c48 */
void wmi_cmd_delete_krk(u8 *dev);                                               /* 0x515c54 */
void wmi_cmd_set_akmp_params(u8 *dev, const u32 *cmd);                          /* 0x515c60 */
void wmi_cmd_set_pmkid_list(u8 *dev, const u8 *cmd);                            /* 0x515c7c */
int wlan_pmkid_count(u8 *dev, u8 *bss);                                         /* 0x515c94 */
void wlan_pmkid_get_list(u8 *dev, u8 *out);                                     /* 0x515cc4 */
int txrx_park_eapol_msg4(u8 *dev, u8 *buf);                                     /* 0x515ce4 */
void wlan_rates_mark_default_basic(u8 *rs, u32 phymode);                        /* 0x515d54 */
void wlan_rates_sort(u8 *dev, u8 *rs);                                          /* 0x515da0 */
void wlan_build_own_rateset(u8 *dev, u8 *rs, u32 ignore_bss);                   /* 0x515de0 */
int wlan_isr_gen_timer(u8 *dev);                                                /* 0x515f1c */
void wlan_conn_init(u8 *dev);                                                   /* 0x515f58 */
void wmi_cmd_set_listen_int(u8 *dev, const u16 *cmd);                           /* 0x515fcc */
void wmi_cmd_set_beacon_int(u8 *dev, const u16 *cmd);                           /* 0x516054 */
void wmi_cmd_set_bmiss_time(u8 *dev, const u16 *cmd);                           /* 0x516064 */
void wlan_bmiss_rearm_timers(u8 *dev, u8 *bss);                                 /* 0x51609c */
void wmi_cmd_set_assoc_info(u8 *dev, const u8 *cmd);                            /* 0x5160b8 */
void wmi_cmd_set_appie(u8 *dev, const u8 *cmd);                                 /* 0x5160f4 */
void wmi_cmd_set_wsc_status(u8 *dev, u32 status);                               /* 0x516140 */
void wlan_join_bss(u8 *dev, u8 *bss, u8 *profile, u32 reassoc, const u8 *prev_bssid, u32 do_auth); /* 0x51614c */
void wlan_ibss_create(u8 *dev, u8 *bss, u8 *profile);                           /* 0x516360 */
void wlan_bss_set_current(u8 *dev, u8 *bss, u8 *profile);                       /* 0x516464 */
int wlan_bcn_resync_request(u8 *dev);                                           /* 0x5164b0 */
void wlan_home_channel_resync(u8 *dev, u8 *bss, u32 resync);                    /* 0x5164cc */
void wlan_bcn_resync_clear(u8 *dev);                                            /* 0x516530 */
void wlan_disconnect(u8 *dev, u32 reason, u32 arg);                             /* 0x516548 */
int wlan_profile_clear_wep(u8 *dev, u32 unused_a3, void *unused_a4);            /* 0x5165c0 */
int wlan_lost_link_unused(u8 *dev);                                             /* 0x5165cc */
void wlan_assert_unused(void);                                                  /* 0x5165ec */
void wlan_mgmt_timeout_cb(void *timer, u8 *dev);                                /* 0x516604 */
void ieee80211_sta_leave(u8 *dev, u8 *node, u32 reason, u8 *frame, u32 delete_keys, u32 proto_reason); /* 0x51664c */
void wlan_leave_cleanup(u8 *dev, u8 *node);                                     /* 0x516738 */
void wlan_release_conn_awake(u8 *dev, u8 *node);                                /* 0x516754 */
void wlan_set_dtim_policy(u8 *dev, u32 policy);                                 /* 0x516768 */
void wlan_beacon_timers_config(u8 *dev, u8 *bss, u8 *bcn);                      /* 0x5167ac */
int ieee80211_new_state(u8 *dev, u8 *node, u32 state, u32 arg);                 /* 0x516a94 */
int ieee80211_new_state_dispatch(u8 *dev, u8 *node, u32 state, u32 arg);        /* 0x516c24 */
int ieee80211_newstate_init(u8 *dev, u8 *node, u32 ostate, u32 arg);            /* 0x516c70 */
int ieee80211_newstate_auth(u8 *dev, u8 *node, u32 ostate);                     /* 0x516cfc */
int ieee80211_newstate_assoc(u8 *dev, u8 *node, u32 ostate);                    /* 0x516d38 */
int ieee80211_newstate_run(u8 *dev, u8 *node, u32 ostate);                      /* 0x516d98 */
void ieee80211_sta_goodbye(u8 *dev, u8 *node, u32 reason);                      /* 0x516db0 */
void wlan_ibss_peer_age_timeout(void *timer, u8 *dev);                          /* 0x516e48 */
u8 *wlan_ibss_node_setup(u8 *dev, const u8 *bssid);                             /* 0x516ec0 */
void wlan_ibss_peer_free(u8 *dev, u8 *node, u32 idx);                           /* 0x516f80 */
void wlan_node_reset(u8 *dev, u8 *node);                                        /* 0x516fd0 */
int ieee80211_fix_rate(u8 *dev, u8 *rs, u32 flags);                             /* 0x516ff0 */
void ieee80211_setup_rates(u8 *dev, u8 *rs, const u8 *rates_ie, const u8 *xrates_ie, u32 flags); /* 0x517140 */
int wlan_rates_cck_protection(u8 *dev, u8 *rate_table);                         /* 0x5171a8 */
void wlan_ibss_random_bssid(u8 *dev, u8 *bssid);                                /* 0x517240 */
void wlan_keepalive_timeout(void *timer, u8 *dev);                              /* 0x517288 */
void wlan_keepalive_set(u8 *dev, u32 interval_s);                               /* 0x5172e8 */
u32 wlan_keepalive_get(u8 *dev);                                                /* 0x517314 */
u32 wlan_ibss_no_peers(void *wlan);                                             /* 0x517334 */
void pm_set_state(u32 state);                                                   /* 0x517350 */
void pm_apsd_sp_end(void);                                                      /* 0x517424 */
void pm_apsd_sp_start(void);                                                    /* 0x517464 */
void pm_apsd_send_trigger(u32 ac);                                              /* 0x5174c4 */
void pm_pspoll_done(void);                                                      /* 0x51751c */
void pm_stop_idle_timer(void);                                                  /* 0x517548 */
void pm_cancel_ps_states(void);                                                 /* 0x517570 */
void pm_apsd_restart(void);                                                     /* 0x5175a4 */
void pm_finish_transition(u32 resume);                                          /* 0x5175d8 */
void pm_start_sleep(void);                                                      /* 0x517600 */
void pm_wakeup(u32 send_null, u32 start_idle_timer);                            /* 0x517664 */
void pm_send_pspoll(u32 flags_in);                                              /* 0x5176f0 */
void pm_infra_conn_notify(u32 connected);                                       /* 0x517730 */
void pm_infra_enable(u32 on);                                                   /* 0x517804 */
void pm_apsd_sp_timeout(void *arg);                                             /* 0x51784c */
void pm_pspoll_timeout(void *arg);                                              /* 0x517860 */
void pm_idle_timeout(void *arg);                                                /* 0x517874 */
void pm_apsd_trigger_timeout(void *arg);                                        /* 0x5178e4 */
void pm_apsd_arm_trigger_timer(void);                                           /* 0x5178f8 */
int pm_tim_handler(void *wlan);                                                 /* 0x517984 */
void pm_update_apsd_state(void);                                                /* 0x5179f0 */
void pm_apsd_enable(u32 on, u32 ac, s32 interval);                              /* 0x517b10 */
int pm_apsd_any_enabled(void);                                                  /* 0x517bb8 */
void pm_tx_data_ind(u8 *buf);                                                   /* 0x517bcc */
void pm_tx_trigger_queued(u8 *buf);                                             /* 0x517cec */
void pm_tx_complete_cb(void *wlan, u8 *buf, u32 status);                        /* 0x517d1c */
void pm_txq_drained_cb(void *dev);                                              /* 0x517e08 */
void pm_bmiss_notify(void *dev);                                                /* 0x517e6c */
void pm_my_beacon_notify(u32 not_for_search);                                   /* 0x517e9c */
void pm_set_my_beacon_policy(u32 policy, u32 apply);                            /* 0x517ec8 */
void pm_set_all_beacon_policy(u32 policy);                                      /* 0x517fa0 */
void pm_rx_data_ind(u32 ac, u32 eosp, u32 more_data, u32 is_null, u32 length);  /* 0x518020 */
void pm_adhoc_sleep_if_idle(void *wlan);                                        /* 0x518158 */
void pm_adhoc_peer_set_active(void *wlan, u8 *node);                            /* 0x518188 */
void pm_adhoc_peer_clear_active(void *wlan, u8 *node);                          /* 0x5181b4 */
void pm_adhoc_release_peer_queues(u8 *wlan);                                    /* 0x5181f0 */
void pm_adhoc_group_tx_done(u8 *wlan, u8 *node, void *buf);                     /* 0x518228 */
void pm_adhoc_peer_tx_done(u8 *wlan, u8 *node, void *buf, u32 status, u32 unused_a6, u32 failed); /* 0x51825c */
void pm_adhoc_beacon_notify(u8 *wlan);                                          /* 0x518300 */
void pm_adhoc_tx_data_ind(u8 *wlan, u8 *node, u8 *desc, u8 *peer, u32 hold);    /* 0x518358 */
void pm_adhoc_peer_rx_done(u8 *wlan, u8 *node);                                 /* 0x5183cc */
void pm_adhoc_rx_data_ind(u8 *wlan, u8 *node, u32 more_data, u32 is_group);     /* 0x51840c */
void pm_adhoc_atim_tx_done(u8 *wlan, u32 status, u8 *node);                     /* 0x5184b0 */
int pm_adhoc_recv_atim(u8 *wlan, u8 *node, u32 is_group);                       /* 0x518510 */
void pm_adhoc_set_pm_caps(u8 *wlan, const u8 *cmd);                             /* 0x518574 */
void pm_adhoc_get_param(void *dst, void *unused, u32 which);                    /* 0x5185b8 */
void pm_adhoc_atim_retry_timeout(void *arg, u8 *node);                          /* 0x5185f4 */
void pm_adhoc_atim_wait_timeout(void *arg, u8 *node);                           /* 0x518660 */
int pm_adhoc_in_atim_window(void *wlan);                                        /* 0x5186ac */
int pm_adhoc_ps_enabled(void *dev);                                             /* 0x5186d8 */
u16 pm_adhoc_get_atim_window(void *wlan);                                       /* 0x5186f0 */
void pm_adhoc_set_atim_window(u8 *wlan, u32 window);                            /* 0x5186fc */
void pm_adhoc_peer_init(u8 *wlan, u8 *node);                                    /* 0x518720 */
void pm_adhoc_peer_cleanup(u8 *wlan, u8 *node);                                 /* 0x51874c */
void pm_adhoc_atim_window_timeout(void *arg, u8 *wlan);                         /* 0x518780 */
int pm_adhoc_atim_window_start_intr(u8 *wlan);                                  /* 0x518834 */
int pm_adhoc_beacon_period_intr(u8 *wlan);                                      /* 0x518884 */
void pm_adhoc_conn_notify(u32 connected);                                       /* 0x5189cc */
void pm_adhoc_enable(u32 on);                                                   /* 0x518a70 */
void pm_adhoc_init(u8 *wlan);                                                   /* 0x518a84 */
int pm_beacon_count_changed(void);                                              /* 0x518ac4 */
void pm_set_params(const u32 *p);                                               /* 0x518aec */
int pm_is_ps_announced(void);                                                   /* 0x518bd8 */
void pm_chan_op_req(u32 on);                                                    /* 0x518bfc */
void pm_check_search_opportunity(void);                                         /* 0x518c60 */
int pm_get_null_fail_stat(void *dst, u32 room);                                 /* 0x518ca8 */
void pm_conn_notify(u32 connected, u32 net_type, u32 arg3, u32 arg4, u32 beacon_interval); /* 0x518cd4 */
int pm_get_chip_state(void);                                                    /* 0x518d14 */
int pm_set_powermode(u32 mode, u32 module);                                     /* 0x518d20 */
int pm_enable(u32 on);                                                          /* 0x51906c */
void pm_init(u8 *wlan);                                                         /* 0x51910c */
void pm_set_txpower_limit(u32 limit, u32 source);                               /* 0x5191f0 */
int ieee80211_is_atheros_ie(const u8 *ie);                                      /* 0x519228 */
void *wlan_bss_tstamp_ptr(u8 *wlan);                                            /* 0x519270 */
void ieee80211_update_bss_from_beacon(u8 *wlan, u8 *sp, u32 is_probe_resp, u8 *ta); /* 0x519280 */
void ieee80211_report_vendor_080046_probe_resp(u8 *wlan, u8 *chain, u32 snr);            /* 0x51947c */
int ieee80211_recv_beacon(u8 *wlan, u8 *chain, u32 signal, u32 time, u32 is_probe_resp); /* 0x51952c */
int ieee80211_wpa_cipher_type(const u8 *suite, u8 *wep_key_len);                /* 0x519918 */
int ieee80211_wpa_akm_type(u8 *wlan, const u8 *suite);                          /* 0x51997c */
int ieee80211_cipher_match(u32 want_type, u32 want_len, u32 got_type, u32 got_len); /* 0x5199c8 */
int ieee80211_wpa_ie_match_profile(u8 *wlan, const u8 *profile, void *unused, const u8 *sp, u32 skip_group); /* 0x5199e8 */
int ieee80211_rsn_cipher_type(const u8 *suite, u8 *wep_key_len);                /* 0x519b00 */
int ieee80211_rsn_akm_type(u8 *wlan, const u8 *suite);                          /* 0x519b64 */
int ieee80211_rsn_ie_match_profile(u8 *wlan, const u8 *profile, void *unused, const u8 *sp, u32 skip_group); /* 0x519bb0 */
int ieee80211_rsn_ie_preauth(u8 *wlan, void *unused, const u8 *sp);             /* 0x519cac */
int ieee80211_ie_group_cipher(u8 *wlan, const u8 *ie, u32 len, u8 *wep_key_len, int *cipher); /* 0x519d0c */
int ieee80211_input_mgmt(u8 *wlan, u8 **chain, u8 *node, u32 subtype, u32 a5, u32 a6); /* 0x519d84 */
int ieee80211_recv_auth_open(u8 *wlan, u8 *node, const u8 *frame, u32 a4, u32 a5, u32 seq, u32 status_in); /* 0x519db8 */
int ieee80211_recv_auth_shared(u8 *wlan, u8 *node, const u8 *frame, const u8 *ies, const u8 *end, u32 a7, u32 a8, u32 seq_in, u32 status_in); /* 0x519e10 */
u32 ieee80211_parse_wmm_param(u8 *wlan, const u8 *ie, u32 apply, void *out);    /* 0x519eb4 */
u32 ieee80211_parse_wmm_info(u8 *wlan, const u8 *ie);                           /* 0x519f38 */
int ieee80211_recv_probe_req(u8 *wlan, u8 *node, u8 *chain, u32 a5, u32 a6);    /* 0x519f50 */
int ieee80211_recv_auth(u8 *wlan, u8 *node, u8 *chain, u32 a4, u32 a5, u16 *status_out); /* 0x51a068 */
void wlan_set_short_slot(u8 *wlan, u32 short_slot);                             /* 0x51a100 */
int ieee80211_recv_assoc_resp(u8 *wlan, u8 *node, u8 *chain, u32 is_reassoc, u16 *status_out); /* 0x51a11c */
int ieee80211_recv_deauth(u8 *wlan, u8 *node, u8 *chain, u16 *reason_out);      /* 0x51a3c8 */
int ieee80211_recv_disassoc(u8 *wlan, u8 *node, u8 *chain, u16 *reason_out);    /* 0x51a420 */
int ieee80211_recv_action_wmm(u8 *wlan, u8 *node, u8 *body);                    /* 0x51a480 */
int ieee80211_recv_action_spectrum(u8 *wlan, u8 *body, u8 *chain, u32 snr);     /* 0x51a4f0 */
int ath_mlme_recv_action_frame(u8 *wlan, u8 *node, u8 *chain, u32 snr);         /* 0x51a58c */
int ieee80211_recv_mgmt(u8 *wlan, u8 *chain, u8 *node, s32 subtype, u32 a5, u32 a6); /* 0x51a5d0 */
int ieee80211_recv_mgmt_stub(u8 *wlan, u8 *chain, u8 *node, u32 subtype, u32 a5, u32 a6); /* 0x51a79c */
u8 *wlan_node_find(u8 *wlan, const u8 *mac, u32 unused_a4);                     /* 0x51a7b4 */
void wlan_intr_register(u8 *wlan, u32 cause_mask, void *handler);               /* 0x51a7e8 */
int wlan_intr_dispatch(u8 *wlan);                                               /* 0x51a800 */
u32 wlan_intr_is_pending(u32 mask);                                             /* 0x51a880 */
u8 *ieee80211_add_wmm_info_ie(u8 *frm, const u8 *cfg, u8 *qosinfo_out);         /* 0x51a894 */
int mgmt_send_probe_req(u8 *wlan, u8 *da, u8 *bssid, u8 *ssid_lv, u32 flags, u32 clients); /* 0x51a944 */
void mgmt_probe_add_header_and_send(u8 *wlan, u8 *buf, u8 *da, u8 *bssid, u32 subtype); /* 0x51aa28 */
int ieee80211_send_mgmt(u8 *wlan, u8 *node, u32 subtype, u32 *arg);             /* 0x51ab88 */
int mgmt_add_header_and_send(u8 *wlan, const u8 *node_mac, u8 *buf, u32 subtype); /* 0x51b128 */
int mgmt_tx_finish(u8 *wlan, u8 *node, u8 *buf);                                /* 0x51b1f4 */
void wmi_data_opt_frame(u8 *wlan, u8 *msg);                                     /* 0x51b294 */
int txrx_send_pspoll(u8 *wlan, u32 ac, u32 flags, u32 clients);                 /* 0x51b394 */
int txrx_send_null(u8 *wlan, u32 ac, u32 flags, u32 clients);                   /* 0x51b484 */
int wmi_data_service_connect(u8 *svc, u32 endpoint);                            /* 0x51b654 */
void wmi_data_services_register(void);                                          /* 0x51b6c0 */
u8 *wmi_attach(u8 *wlan);                                                       /* 0x51b72c */
void wmi_gpio_attach(void *arg);                                                /* 0x51b7dc */
void wmi_cmd_params_get_word(const u8 *buf, u32 len, u32 *offset, u32 *word);   /* 0x51b7f8 */
void wmi_cmd_params(u32 cmd_id, const u8 *buf, u32 len);                        /* 0x51b860 */
void wmi_cmd_extension(void *ctx, u32 cmd_id, u32 *buf, u32 len);               /* 0x51b8b4 */
u32 wmi_get_wmi_protocol_version(void);                                         /* 0x51b9c8 */
u32 wmi_get_htc_protocol_version(void);                                         /* 0x51b9d8 */
void wmi_publish_host_app_area(u8 *obj);                                        /* 0x51b9e4 */
void wmi_get_wow_list(void);                                                    /* 0x51b9fc */
void wmi_cmd_connect(void **wmi_ctx, const u8 *cmd, u32 len);                   /* 0x51ba90 */
void wmi_in_sync(u8 *wmi_ctx_p);                                                /* 0x51baa4 */
void wmi_cmd_synchronize(void *ctx, u32 cmd_id, const u8 *sync_cmd);            /* 0x51bb1c */
void wmi_cmd_snr_threshold(void **wmi_ctx, const u8 *cmd);                      /* 0x51bb50 */
void wmi_cmd_rssi_threshold(void **wmi_ctx, const u8 *cmd);                     /* 0x51bb5c */
void wmi_get_channel_list(void **wmi_ctx_p);                                    /* 0x51bb68 */
int wmi_event_backlog_low(void);                                                /* 0x51bbb4 */
void wmi_data_return_buffers(u8 *chain, u32 endpoint);                          /* 0x51bbcc */
void wmi_data_rx(u32 endpoint, u8 *chain);                                      /* 0x51bc04 */
void wmi_data_send_done(u32 endpoint, void *chain);                             /* 0x51bcb4 */
void wmi_set_power_mode(void *wmi_ctx_p, const u8 *power_mode_cmd);             /* 0x51bcc4 */
void wmi_set_powersave_timers(const u16 *timers_cmd);                           /* 0x51bd28 */
void wmi_set_power_params(const u16 *power_params_cmd);                         /* 0x51bd58 */
void wmi_free_data_rx_chain(void *chain);                                       /* 0x51bd84 */
void wmi_cmd_get_statistics(void *ctx, u32 cmd_id, const void *buf_in, u32 len); /* 0x51bda8 */
void wmi_get_roam_table(void **wmi_ctx_p);                                      /* 0x51bde8 */
void wmi_data_ep2_send_done(void *chain);                                       /* 0x51be3c */
int wmi_is_dbglog_buffer(const void *p);                                        /* 0x51be50 */
void wmi_gpio_intr_cb(u32 intr_mask);                                           /* 0x51be68 */
void wmi_gpio_init(void);                                                       /* 0x51be80 */
void wmi_cmd_error_report(void *ctx, u32 cmd_id, const u32 *bitmask_cmd);       /* 0x51be9c */
int wmi_event_send_filter(void *wmi_ctx_p, u32 event_id, const u16 *payload);   /* 0x51bea8 */
void wmi_cmd_main(void *ctx, u32 cmd_id, const u8 *buf, u32 len);               /* 0x51bedc */
void wmi_cmd_timing(void *ctx, u32 cmd_id, const u8 *buf, u32 len);             /* 0x51c120 */
void wmi_cmd_power(void *ctx, u32 cmd_id, const u8 *buf, u32 len);              /* 0x51c1bc */
void wmi_cmd_cipher_key(void *ctx, u32 cmd_id, const u8 *buf, u32 len);         /* 0x51c218 */
void wmi_get_pmkid_list(void **wmi_ctx_p);                                      /* 0x51c2b8 */
void wmi_cmd_bt(void *ctx, u32 cmd_id, const u8 *buf, u32 len);                 /* 0x51c320 */
void wmi_cmd_host_sleep_wow(void *ctx, u32 cmd_id, const u8 *buf, u32 len);     /* 0x51c364 */
void wmi_cmd_register_handlers(void);                                           /* 0x51c3c0 */
void wmi_data_service_ptr_set(u8 **table, s32 index, s32 service);              /* 0x51c418 */
void wmi_scan_complete_cb(void *wlan, s32 status);                              /* 0x51c42c */
void wmi_disconnect(u8 *wlan);                                                  /* 0x51c440 */
void wmi_cmd_start_scan(void **wmi_ctx, const u8 *cmd, u32 len);                /* 0x51c460 */
void wmi_start_scan(void *wlan, const u8 *cmd);                                 /* 0x51c46c */
void wmi_set_scan_params(void *wlan, const u8 *cmd);                            /* 0x51c504 */
void wmi_set_disc_timeout(void *wlan, const u8 *cmd);                           /* 0x51c684 */
void wmi_set_bss_filter(void *wlan, const u8 *cmd);                             /* 0x51c69c */
void wmi_clr_rssi_snr(void *wlan);                                              /* 0x51c6b8 */
void wmi_channel_change_cb(u8 *op);                                             /* 0x51c6c8 */
void wmi_set_channel_params(u8 *wlan, const u8 *cmd, u32 len);                  /* 0x51c6e0 */
void wmi_set_probed_ssid(void *wlan, const u8 *cmd);                            /* 0x51c744 */
void wmi_set_pmkid(void *wlan, const u8 *cmd);                                  /* 0x51c764 */
void wmi_add_bad_ap(void *wlan, const u8 *cmd);                                 /* 0x51c784 */
void wmi_delete_bad_ap(void *wlan, const u8 *cmd);                              /* 0x51c798 */
void wmi_reconnect(u8 *wlan, const u8 *cmd);                                    /* 0x51c7ac */
void wmi_set_roam_ctrl(void *wlan, const u8 *cmd);                              /* 0x51c814 */
void wmi_set_opt_mode(u8 *wlan, const u8 *cmd);                                 /* 0x51c900 */
void wmi_set_auth_mode(void *wlan, const u8 *cmd);                              /* 0x51c998 */
void wmi_set_reassoc_mode(void *wlan, const u8 *cmd);                           /* 0x51c9ac */
void wmi_set_keepalive(void *wlan, const u8 *cmd);                              /* 0x51c9c0 */
void wmi_set_whalparam(u8 *wlan, const u8 *cmd, u32 len);                       /* 0x51c9d0 */
void wmi_connect(u8 *wlan, const u8 *cmd);                                      /* 0x51c9f0 */
void wmi_set_snr_threshold_params(void *wlan, const u8 *cmd);                   /* 0x51cbd8 */
void wmi_set_rssi_threshold_params(void *wlan, const u8 *cmd);                  /* 0x51cc10 */
int wmi_max_channels(void *wlan);                                               /* 0x51cc48 */
void wmi_fill_channel_list(void *wlan, u8 *reply);                              /* 0x51cc50 */
u8 wmi_get_tx_power(void *wlan);                                                /* 0x51cc60 */
void wmi_fill_roam_table(void *wlan, u8 *roam_tbl);                             /* 0x51cc78 */
int wmi_get_keepalive(void *wlan);                                              /* 0x51cd0c */
void wmi_install_cmnos_slots(void **slots);                                     /* 0x51cd18 */
void wmi_abort_scan(void *wlan);                                                /* 0x51cd4c */
void wmi_cmd_target_event_report(void *ctx, u32 cmd_id, const u8 *cmd);         /* 0x51cd54 */
void wmi_pyxis_config(void *wlan, const u8 *cmd);                               /* 0x51cd64 */
void wmi_pyxis_operation(void *wlan, const u8 *cmd);                            /* 0x51cd70 */
u16 mgmt_build_wpa_ie(u8 *wlan, const u8 *sel, u8 *ie);                         /* 0x51cd7c */
u16 mgmt_build_rsn_ie(u8 *wlan, u8 *bss, const u8 *sel, u32 caps, u8 *ie);      /* 0x51cec0 */
u16 mgmt_build_security_ie(u8 *wlan, void *bss, const u8 *profile, u8 *ie);     /* 0x51d034 */
u8 ieee80211_hook_hdr_len(const u8 *frame);                                     /* 0x51d0f0 */
u32 ieee80211_hook_hdr_space(u8 *wlan, const u8 *frame);                        /* 0x51d10c */
void ieee80211_install_hdrlen_hooks(void);                                      /* 0x51d138 */
int ieee80211_input(u8 *wlan, u8 *chain, u32 rssi, u32 tstamp, u8 *txrx);       /* 0x51d14c */
u8 *ieee80211_defrag(u8 *wlan, u8 *node, u8 *chain, u8 *old_out, u32 *drop);    /* 0x51d810 */
u16 ieee80211_decap(u8 *wlan, u8 *chain);                                       /* 0x51d940 */
s32 txrx_encap_and_send(u8 *wlan, u8 *buf);                                     /* 0x51da7c */
int txrx_bss_port_open(u8 *wlan);                                               /* 0x51dd04 */
int txrx_port_open(u8 *node, int is_eapol);                                     /* 0x51dd18 */
void wmi_cmd_rate_control(void *ctx, u32 cmd_id_in, const u8 *buf, u32 len);    /* 0x51dd38 */
void rc_init(u8 *wlan);                                                         /* 0x51ddb0 */
void rc_cache_mode_rates(u8 *wlan, s32 mode);                                   /* 0x51de24 */
void rc_set_mode(u8 *wlan, s32 mode);                                           /* 0x51de78 */
s16 rc_get_fixed_rate(void *dev);                                               /* 0x51dec4 */
void *rc_get_table(void *dev);                                                  /* 0x51ded4 */
s8 rc_get_last_rate_index(void);                                                /* 0x51dee0 */
u16 rc_get_fixrates_mask(void);                                                 /* 0x51df08 */
void rc_set_fixed_rate(const u8 *cmd);                                          /* 0x51df1c */
void rc_set_fixrates_mask(const u16 *mask);                                     /* 0x51df50 */
void rc_set_protection_rate(void *wlan, u32 rate_index);                        /* 0x51df68 */
void rc_retry_err_notify(void *wlan, u32 retries);                              /* 0x51df78 */
void rc_note_last_rate(u32 rate_code, u32 airtime, u32 unused_a4);              /* 0x51df94 */
void rc_set_retry_limits(const u8 *cmd);                                        /* 0x51dfa8 */
void rc_default_retry_limits(void);                                             /* 0x51dff0 */
u8 rc_protection_rate_code(const u8 *table);                                    /* 0x51e01c */
void rc_clear_valid_mask(u8 *R);                                                /* 0x51e048 */
void rc_set_valid_rate_bit(u8 *R, u32 index_in, int set);                       /* 0x51e054 */
int rc_next_rate_up(void *wlan, const u8 *table, u8 *R, u32 index, u8 *next, int use_host_mask); /* 0x51e090 */
void rc_set_mgmt_rate(void *wlan, u8 *R, int lowest_supported);                 /* 0x51e108 */
void rc_tries_and_options(u8 *wlan, u8 *buf, u8 *tries, u8 *R, u32 *options, int group); /* 0x51e15c */
void rc_select_rate(u8 *wlan, u8 *buf, int short_preamble, u8 *R, u8 *code, u8 **table_out, u8 *index, int group, u16 *mask); /* 0x51e1e0 */
void rc_node_init_fixed_mgmt_rate(void *wlan, u8 *node);                        /* 0x51e2c4 */
void rc_node_init_lowest_mgmt_rate(void *wlan, u8 *node);                       /* 0x51e2e0 */
void rc_node_init(u8 *wlan, u8 *node);                                          /* 0x51e2fc */
int rc_find_rate(void *wlan, u8 *R, u32 frame_len, u32 group);                  /* 0x51e4c0 */
void rc_lq_threshold_check(u8 *wlan, u32 index, u8 *R);                         /* 0x51e6dc */
void rc_tx_update(u8 *wlan, u8 *R, s32 kind, u32 rate_code, u32 retries_in, u32 ack_rssi, u32 unused, u32 is_data); /* 0x51e824 */
void rc_set_lq_thresholds(const u8 *cmd);                                       /* 0x51ec1c */
u32 rc_get_lq_value(u8 *wlan);                                                  /* 0x51ec44 */
u32 rc_get_host_rate_mask(void);                                                /* 0x51ec50 */
void rc_set_host_rate_mask(u32 mask);                                           /* 0x51ec68 */
u8 rc_code_to_index(u32 code);                                                  /* 0x51ec80 */
u8 *rc_get_rate_table(void);                                                    /* 0x51ec94 */
void cm_csa_init(u8 *wlan);                                                     /* 0x51eca0 */
u32 wlan_power_constraint_from_ie(u8 *wlan, const u8 *ie);                      /* 0x51eccc */
void wlan_apply_power_constraint(u8 *wlan, u32 constraint);                     /* 0x51ece0 */
void cm_csa_process_ie(u8 *wlan, const u8 *ie);                                 /* 0x51ecf4 */
void cm_csa_switch_channel(u8 *wlan, const u8 *bssid, u32 channel_in);          /* 0x51ed7c */
void cm_csa_timer_cb(void *timer, u8 *wlan);                                    /* 0x51ee84 */
void cm_csa_cancel(u8 *wlan);                                                   /* 0x51eeb4 */
void mgmt_send_tpc_report(u8 *wlan, u32 token);                                 /* 0x51eeec */
void mgmt_send_tpc_request(u8 *wlan);                                           /* 0x51ef34 */
u8 *mgmt_add_erp_ie(void *wlan, u8 *p);                                         /* 0x51ef5c */
u8 *mgmt_build_beacon_body(u8 *wlan, u8 *bss, u32 probe_resp);                  /* 0x51ef74 */
void *cserv_init_contexts(void *wlan);                                          /* 0x51f100 */
s32 wlan_chan_to_freq(s32 channel);                                             /* 0x51f128 */
s32 wlan_freq_to_chan(const u8 *chan);                                          /* 0x51f15c */
u32 txrx_delay_bin(u32 delay);                                                  /* 0x51f1dc */
void wmi_cmd_txrx_qos(void *ctx, u32 cmd_id_in, const u8 *payload, u32 len);    /* 0x51f200 */
void txrx_init(u8 *wlan);                                                       /* 0x51f2b8 */
void txrx_recv_start(void *wlan_in);                                            /* 0x51f38c */
int txrx_data_from_host(u8 *wlan, u32 endpoint, u8 *buf, u32 up);               /* 0x51f420 */
void txrx_free_htc_rxchain(void *wlan, u8 *chain);                              /* 0x51f530 */
int txrx_hw_txq_all_empty(u32 ac_mask);                                         /* 0x51f544 */
int txrx_data_holdq_all_empty(u32 ac_mask);                                     /* 0x51f58c */
void *txrx_get_rm_buffer(void);                                                 /* 0x51f5d8 */
void *txrx_get_tx_buf(void *wlan, u32 flags, u32 clients, int small);           /* 0x51f638 */
void txrx_build_pool(void *wlan);                                               /* 0x51f720 */
int txrx_rxbuf_init(void *wlan, u8 *desc);                                      /* 0x51f874 */
int txrx_rx_overrun(void *wlan);                                                /* 0x51f908 */
int txrx_recv_handler(void *wlan);                                              /* 0x51f938 */
int txrx_rx_account(void *wlan, const u8 *hwdesc);                              /* 0x51fb50 */
void txrx_free_rxchain(void *wlan, u8 *chain);                                  /* 0x51fc34 */
void txrx_rxbuf_return(void *wlan, u8 *desc);                                   /* 0x51fc78 */
int txrx_deliver_to_host(void *wlan, void *node, u8 *chain, u32 up, u32 rssi);  /* 0x51fd70 */
void txrx_holdq_init(void *wlan);                                               /* 0x51fec0 */
u8 *txrx_hw_txq_setup(void *wlan, int type, int priority, int ac);              /* 0x51ff24 */
void txrx_hw_txq_release(void *wlan, u8 *rec);                                  /* 0x520004 */
void txrx_fifth_queue_setup(void *wlan, int enable);                            /* 0x520048 */
int txrx_ac_txq_create(void *wlan, int ac, int priority);                       /* 0x5200ac */
int txrx_register_drain_cb(void *cb, u32 client_mask);                          /* 0x5200e8 */
int txrx_register_txcomplete_cb(void *cb, u32 client_mask);                     /* 0x520114 */
void txrx_pause_data_txq(u32 mask_in);                                          /* 0x520154 */
s32 txrx_wait_for_txq_drain(u8 *wlan, u32 timeout, u32 client);                 /* 0x5201d8 */
s32 txrx_wait_for_txq_sfq_drain(void *cb);                                      /* 0x520290 */
void txrx_data_holdq_enqueue(u32 ac_in, u8 *buf);                               /* 0x5202cc */
s32 txrx_data_holdq_flush(u32 ac_in);                                           /* 0x520320 */
s32 txrx_resume_data_txq(u32 mask_in);                                          /* 0x5203b4 */
void txrx_drain_timeout(void *timer, void *wlan);                               /* 0x52047c */
void txrx_indicate_q_drained(void);                                             /* 0x5204bc */
void txrx_hw_holdq_enqueue(u32 ac_in, u8 *buf);                                 /* 0x52052c */
s32 txrx_hw_holdq_flush(u32 ac_in);                                             /* 0x52057c */
void txrx_pause_hw_txq(u32 mask_in);                                            /* 0x5205f8 */
s32 txrx_resume_hw_txq(u32 mask_in);                                            /* 0x52067c */
s32 txrx_send_frame(u8 *wlan, u8 *buf);                                         /* 0x520744 */
int txrx_tx_setup_and_queue(u8 *wlan, u8 *buf);                                 /* 0x52077c */
void txrx_txq_link_and_start(u8 *wlan, u8 *buf, u8 *q);                         /* 0x520ba8 */
void txrx_tx_count_queued(void *wlan, u8 *buf, s32 group, u32 len, s32 qos_peer); /* 0x520cac */
u8 *txrx_ac_stats_ptr(s32 ac);                                                  /* 0x520e2c */
void txrx_tx_buf_release(void *wlan, u8 *buf, s32 status);                      /* 0x520e44 */
int txrx_tx_reap_queue(u8 *wlan, u32 queue_bit);                                /* 0x520f5c */
void txrx_tx_complete_stats(void *wlan, u8 *w, u8 *rec);                        /* 0x521180 */
s32 txrx_tx_done_handler(void *wlan);                                           /* 0x5212a8 */
void txrx_flush_txqs(void *wlan, u32 mask);                                     /* 0x521348 */
void txrx_drainq(void *wlan, u8 *q);                                            /* 0x5213a4 */
void txrx_recv_stop(u8 *wlan);                                                  /* 0x5213dc */
void txrx_recv_restart(u8 *wlan);                                               /* 0x521418 */
void txrx_change_channel(u8 *wlan, u8 *chan, u32 flags);                        /* 0x52145c */
void txrx_fill_target_stats(u8 *wlan, u8 *ev);                                  /* 0x5214e4 */
u32 txrx_copy_and_clear_stats(void *wlan, u8 *dst, u32 len);                    /* 0x5215f4 */
void txrx_host_buf_return(u8 *desc, u32 ep);                                    /* 0x5216b0 */
s32 txrx_register_rx_snap_hook(void *wlan, u32 *hook);                          /* 0x521730 */
void *txrx_get_rx_snap_hook(void *wlan);                                        /* 0x521764 */
void txrx_set_rts_threshold(u32 threshold);                                     /* 0x521774 */
void wlan_set_lpreamble(u8 *wlan, u32 status);                                  /* 0x521784 */
s32 txrx_bss_qbss_admission_ok(void *wlan, void *profile, u8 *bss, u32 flags);  /* 0x521790 */
s32 txrx_admission_capacity_ok(void *wlan, void *profile, u32 avail, u32 flags); /* 0x5217b8 */
s32 txrx_is_busy(void);                                                         /* 0x5217d8 */
void txrx_mcast_filter_clear(u32 unused_a2);                                    /* 0x5217f8 */
s32 txrx_mcast_match(const u8 *group_addr);                                     /* 0x521814 */
s32 txrx_mcast_filter_add(const u8 *mac);                                       /* 0x52184c */
s32 txrx_mcast_filter_del(const u8 *mac);                                       /* 0x52188c */
s32 txrx_send_atim(u8 *wlan, u8 *node);                                         /* 0x5218d4 */
s32 txrx_send_atim_group(u8 *wlan);                                             /* 0x5219c8 */
s32 txrx_start_be_queue(void *wlan);                                            /* 0x521aa8 */
s32 txrx_ibss_group_pslist_pending(void *wlan);                                 /* 0x521ac4 */
s32 txrx_ibss_peer_pslist_pending(void *wlan, u8 *node);                        /* 0x521ad8 */
s32 txrx_pslist_to_txq(void *wlan, u8 *ps, u8 *rec, u8 *node, s32 keep_more_data); /* 0x521b14 */
s32 txrx_ibss_flush_bcast_list(u8 *wlan);                                       /* 0x521bd8 */
s32 txrx_ibss_flush_group_pslist(u8 *wlan);                                     /* 0x521c10 */
void txrx_ibss_queue_evict_peer(void *wlan, u32 q, s32 stop_peer);              /* 0x521c48 */
s32 txrx_ibss_send_to_awake_peers(u8 *wlan);                                    /* 0x521c78 */
s32 txrx_ibss_peer_frame_done(void *wlan, u8 *node, void *frame);               /* 0x521d10 */
s32 txrx_ibss_peer_assign_queue(void *wlan, void *frame, u8 *node);             /* 0x521d28 */
s32 txrx_ibss_peer_tx_admit(void *wlan, void *frame, u8 *node);                 /* 0x521dcc */
void txrx_ibss_peer_clear_direct(void *wlan, u8 *node);                         /* 0x521e84 */
s32 txrx_ibss_beacon_stop(u8 *wlan);                                            /* 0x521eb0 */
void txrx_ibss_beacon_kick(void *wlan);                                         /* 0x521f0c */
void txrx_ibss_requeue_at_atim(void *wlan);                                     /* 0x521f6c */
s32 txrx_send_null_ibss(u8 *wlan, u8 *node, u8 **out_frame);                    /* 0x522150 */
u32 txrx_beacon_queue_create(void *wlan);                                       /* 0x52222c */
void txrx_ibss_beacon_setup(u8 *wlan, u8 *rate_node, u8 *frame, u32 timer_a, u32 timer_b); /* 0x5222a0 */
void txrx_ibss_beacon_teardown(void *wlan);                                     /* 0x522480 */
void txrx_pslist_discard(void *wlan, u32 index);                                /* 0x5224ec */
void txrx_ibss_beacon_set_cw(u8 *wlan, u32 enable);                             /* 0x522524 */
void txrx_drain_all_but_beacon(void *wlan);                                     /* 0x52259c */
void txrx_opt_frame_init(void *wlan);                                           /* 0x5225cc */
u8 *txrx_opt_frame_get(void);                                                   /* 0x5225f4 */
void txrx_opt_frame_vo_params(void *wlan);                                      /* 0x522604 */
int txrx_opt_frame_on_beacon(void *wlan, u32 channel, void *body);              /* 0x522628 */
void txrx_opt_frame_stop(u8 *wlan, u8 *host_buf, u32 release_pm);               /* 0x52266c */
void txrx_opt_frame_timer(void *timer, void *wlan);                             /* 0x5226ec */
void txrx_opt_frame_done(void *wlan, u8 *frame, u32 status);                    /* 0x522724 */
void txrx_wmm_init(u8 *wlan);                                                   /* 0x522764 */
void txrx_tspec_inactivity_reset(void *wlan);                                   /* 0x522830 */
void txrx_wmm_apply_default_params(void *wlan);                                 /* 0x522870 */
void txrx_wmm_default_params_init(void *wlan);                                  /* 0x522888 */
void txrx_wmm_set_access_params(u8 *wlan, const u8 *cmd);                       /* 0x522954 */
void txrx_wmm_set_voice_pkt_size(u8 *wlan, const u8 *cmd);                      /* 0x52299c */
void txrx_wmm_set_max_sp_len(void *wlan, const u8 *cmd);                        /* 0x5229ac */
void txrx_wmm_apply_params(u8 *wlan, const u8 *params, u32 force);              /* 0x5229c0 */
u8 *txrx_uapsd_state_get(void *wlan);                                           /* 0x522a50 */
void txrx_pstream_timeout_event_send(void *unused, u32 traffic_class);          /* 0x522a60 */
void txrx_tspec_inactivity_timer_cb(void *timer, u8 *rec);                      /* 0x522a98 */
void txrx_addts_timeout_cb(void *timer, u8 *rec);                               /* 0x522af0 */
void txrx_medium_time_reset_cb(void *timer, void *wlan);                        /* 0x522b30 */
void txrx_wmm_create_pstream(u8 *wlan, const u8 *cmd);                          /* 0x522b4c */
void txrx_wmm_delete_pstream_cmd(void *wlan, const u8 *cmd);                    /* 0x522e44 */
void txrx_wmm_delete_pstream(u8 *wlan, u32 tx_queue, u32 rx_queue, u32 direction, u32 traffic_class, u32 tsid_in); /* 0x522e60 */
void txrx_ac_admission_downgrade(u8 *frame);                                    /* 0x52324c */
void txrx_ac_set_contention(u8 *wlan, u32 ac_in);                               /* 0x5232e4 */
void txrx_wmm_set_ac_params(void *wlan, const u8 *rec, u32 ac);                 /* 0x5233a8 */
u8 *txrx_tspec_get(void *wlan, u32 ac_in);                                      /* 0x523400 */
void txrx_tspec_build(void *wlan, u8 *cmd, u8 *out);                            /* 0x52342c */
u32 txrx_wmm_ac_acm(void *wlan, u32 ac_in);                                     /* 0x523510 */
void txrx_tspec_medium_time_update(void *wlan);                                 /* 0x52353c */
void txrx_wmm_addts_resp(u8 *wlan, u8 *ie, u32 status);                         /* 0x5235c0 */
void txrx_wmm_set_enable(u8 *wlan, u32 enable);                                 /* 0x5236ac */
void txrx_wmm_set_txop(void *wlan, u32 txop);                                   /* 0x5236c0 */
u8 *txrx_uapsd_ac_flags_get(void);                                              /* 0x5236d0 */
void wow_signal_host_wake(void);                                                /* 0x5236e0 */
int wow_event_filter(u32 event_id);                                             /* 0x5236e8 */
void wow_empty_stub(void);                                                      /* 0x52372c */
void wow_stats_clear(void);                                                     /* 0x523734 */
int wow_init(u32 wlan);                                                         /* 0x523750 */
void wow_host_wake_pin_init(void);                                              /* 0x523838 */
void wow_host_wake_pin_assert(void);                                            /* 0x523884 */
void wow_host_wake_pin_release(void);                                           /* 0x5238c0 */
void wow_set_mode(u8 *cmd);                                                     /* 0x52390c */
void wow_set_host_sleep_mode(u8 *cmd);                                          /* 0x523930 */
void wow_add_pattern(u8 *cmd, u32 unused_a3);                                   /* 0x523978 */
void wow_del_pattern(u8 *cmd);                                                  /* 0x5239e4 */
void wow_get_list_fill(u8 *reply, s32 max_filters);                             /* 0x523a2c */
int wow_filter_match(u8 *flt, u8 **chain);                                      /* 0x523ab0 */
int wow_rx_gate(void *node, u8 **chain);                                        /* 0x523b04 */
int wow_read_dset_config(void);                                                 /* 0x523b94 */
int wow_stats_get(u8 *out, u32 len);                                            /* 0x523bec */
u8 *htc_held_msg_pop(u8 *ep);                                                   /* 0x523c14 */
void htc_resume_recv(u32 ep);                                                   /* 0x523c68 */
void htc_install_resume_recv(void);                                             /* 0x523cc8 */
int cmnos_timer_overdue_check(void);                                            /* 0x523cd8 */
int cmnos_timer_overdue_hook(void);                                             /* 0x523d14 */
int cmnos_timer_dispatch_lf1(void);                                             /* 0x523d28 */
int cmnos_timer_wdt_rescue(void);                                               /* 0x523db8 */
void cmnos_timer_set_compare_lf1(u32 count);                                    /* 0x523df0 */
void cmnos_timer_program_lf1(u32 expiry);                                       /* 0x523e14 */
void timer_arm(u8 *timer, u32 ms, int periodic);                                /* 0x523e4c */
void cmnos_timer_lf1_init(void);                                                /* 0x523eb8 */
void delay_us(u32 us);                                                          /* 0x523ee4 */
void cmnos_timer_service_install(void);                                         /* 0x523f14 */
void whal_beacon_timers_disable(void);                                          /* 0x523f58 */
void whal_bmiss_setup_ram(u32 a, u32 b, u32 sleep_beacon);                      /* 0x523f74 */
u32 whal_int_enable_wrap(u32 causes);                                           /* 0x523f94 */
u32 whal_int_disable_wrap(u32 causes);                                          /* 0x523fdc */
int whal_intr_get_pending_ram(u32 *causes);                                     /* 0x524038 */
void whal_intr_restore_ram(u32 flags);                                          /* 0x52420c */
void whal_tx_power_adjust(void);                                                /* 0x524238 */
void whal_mode_regs_ram(void *hal, const u8 *chan_rec, int full);               /* 0x524280 */
void whal_txq_reinit_ram(u32 flags);                                            /* 0x52439c */
void whal_beacon_reset_ram(u32 flags);                                          /* 0x5243b8 */
void whal_mib_intr_ram(void);                                                   /* 0x5243e8 */
void whal_set_tx_power_ram(const u8 *chan_rec, int limit, u16 *max_out);        /* 0x524424 */
int whal_get_noise_floor_const(void);                                           /* 0x524494 */
int whal_set_power_mode_wrap(int mode);                                         /* 0x52449c */
void whal_install_ram_slots(u8 *hal_table, u32 flags);                          /* 0x5244d0 */
void whal_board_data_fixup(const u8 *chan_rec, u16 *pwr_rec);                   /* 0x5245a0 */
u8 *txrx_alloc_mgmt_buf(int pool, int len);                                     /* 0x5245e4 */
void wmi_evt_bigbuf_release(void *buf);                                         /* 0x5246b0 */
void wmi_send_connect_event(const u8 *hdr, const void *beacon_ie, const void *assoc_req, const void *assoc_resp); /* 0x5246bc */
void wmi_send_ready_event(const u8 *mac, u32 phy_capability);                   /* 0x5247f4 */
void wmi_event_overrides_init(void);                                            /* 0x524850 */
u8 *co_attach(void *dst);                                                       /* 0x524890 */
void co_init(void *dev);                                                        /* 0x5248b8 */
int co_acquire_lock(u32 priority, void *cancel_cb, void *arg);                  /* 0x5248f0 */
void co_release_lock(void);                                                     /* 0x524928 */
int co_start_op(const void *chan_rec, u32 dwell_ms, void *start_cb, void *end_cb, void *arg); /* 0x524960 */
void co_drain_tx_complete_cb(void *dev);                                        /* 0x524aa4 */
void co_change_channel(void);                                                   /* 0x524bb8 */
void co_change_channel_cb(u32 status);                                          /* 0x524cd4 */
void co_return_to_home(void);                                                   /* 0x524dd8 */
void co_finish_op_timeout(void *arg);                                           /* 0x524ed0 */
void co_end_op_if_active(void);                                                 /* 0x524ee4 */
void co_op_end(u32 status);                                                     /* 0x524ef8 */
void co_cancel_op(void);                                                        /* 0x524f2c */
u8 *co_get_cur_channel(void);                                                   /* 0x525028 */
u32 co_is_changing(void);                                                       /* 0x525034 */
void *co_param_ptr(u32 id, u32 *len_out);                                       /* 0x525044 */
void co_set_param(u32 id, const void *src);                                     /* 0x525058 */
void co_cancel_if_prio1(void);                                                  /* 0x525074 */
u8 *dc_attach(void *dst);                                                       /* 0x525088 */
void dc_init(u8 *dev);                                                          /* 0x5250b0 */
void dc_dfs_hold_timeout(void *arg);                                            /* 0x5251cc */
void dc_dfs_hold_start(void);                                                   /* 0x525210 */
void dc_step_timeout(void *arg);                                                /* 0x52528c */
u32 dc_search_opportunity(void);                                                /* 0x5252d4 */
u32 dc_start_search(u32 flags, u32 prio, void *done_cb, void *arg);             /* 0x525314 */
void dc_cancel_search_cb(void *arg, u32 status);                                /* 0x5253b0 */
void dc_stop_search(void);                                                      /* 0x5253c8 */
void dc_end_search(u32 status);                                                 /* 0x5253dc */
void dc_min_chdwell_timeout(void *arg);                                         /* 0x525474 */
void dc_chan_list_append(u32 freq);                                             /* 0x525488 */
u32 dc_freq_to_chan_index(u32 freq);                                            /* 0x5254a4 */
u8 *dc_freq_to_chan_record(u32 freq);                                           /* 0x5254dc */
void dc_chan_list_clear(void);                                                  /* 0x525500 */
void dc_chan_list_build_default(void);                                          /* 0x525520 */
void dc_next_channel(u32 first);                                                /* 0x525594 */
u32 dc_pick_channel(void);                                                      /* 0x525608 */
void dc_start_dwell(u32 chan_index);                                            /* 0x5256c0 */
void dc_scan_chan_start(const u8 *chan, u32 status);                            /* 0x525750 */
void dc_scan_chan_finish(const u8 *chan, u32 status);                           /* 0x525854 */
void dc_set_probed_ssid(u32 index, const u8 *ssid, u32 len, u32 flag);          /* 0x5259a0 */
void dc_clear_probed_ssid(u32 index);                                           /* 0x525a00 */
s32 dc_send_next_ssid_probe(void);                                              /* 0x525a38 */
void dc_ssid_probe_cb(void *arg, u8 *buf, u32 status);                          /* 0x525af4 */
void dc_set_scan_params(u32 min_act_ms, u32 max_act_ms, u32 pas_ms, u32 probes); /* 0x525b44 */
void dc_chan_class_clear(u32 class_bits);                                       /* 0x525b78 */
s32 dc_bss_match_profile(u8 *rxhdr, const u8 *info, u32 unused);                /* 0x525bcc */
u32 dc_bss_basic_rates_supported(const u8 *info);                               /* 0x525d10 */
u32 dc_ssid_is_hidden(const u8 *len_byte, const u8 *ssid, u32 len);             /* 0x525db4 */
int dc_beacon_rx(u8 *rxbuf, u32 is_probe_resp, u32 snr, u32 unused, u8 *info);  /* 0x525df0 */
void dc_set_beacon_update(u32 on, u32 count, void *cb);                         /* 0x5262ec */
void dc_beacon_update_timeout(void *arg);                                       /* 0x526374 */
u32 dc_beacon_update_pending(u32 unused_a2);                                    /* 0x526380 */
void dc_beacon_update_complete(u32 status);                                     /* 0x52638c */
void dc_end_search_beacon_update_comp_cb(void *arg, u32 status);                /* 0x526418 */
s32 dc_report_bssinfo(u8 *rxbuf, const u8 *info, u32 frame_type, u32 snr_in, u8 *bss, u32 probed_match, u32 profile_match); /* 0x52642c */
void dc_bss_record_init(u8 *bss, const u8 *info, const u8 *wh);                 /* 0x5265f4 */
void dc_bss_record_update(u8 *bss, const u8 *info, const u8 *wh, u32 profile_match); /* 0x526668 */
void dc_country_ie_note(const u8 *country_ie, u32 weight);                      /* 0x5267e0 */
void dc_country_ie_vote(const u8 *country_ie, u32 weight);                      /* 0x526800 */
void dc_country_apply_after_search(void);                                       /* 0x52686c */
void dc_country_votes_reset(void);                                              /* 0x5268bc */
void dc_set_reg_domain(u32 reg_code, u32 phy_mode);                             /* 0x5268dc */
void dc_copy_supported_channels_ie(u8 *dst);                                    /* 0x526c14 */
s32 dc_country_ie_max_power(const u8 *country_ie, u32 chan_num);                /* 0x526c2c */
void dc_set_channel_params(u32 phy_mode, const u16 *freqs, u32 count);          /* 0x526c60 */
u32 dc_get_channel_list(u16 *out, u32 max);                                     /* 0x526dc8 */
void dc_send_neighbor_report(void);                                             /* 0x526df4 */
u8 *dc_pick_start_channel(u32 how);                                             /* 0x526ed8 */
int dc_goto_ibss_channel(void *cb);                                             /* 0x526f80 */
void *dc_param_ptr(u32 id, u32 *len_out);                                       /* 0x527000 */
void dc_set_param(u32 id, const void *src);                                     /* 0x527070 */
u32 dc_get_param(u32 id, void *dst);                                            /* 0x52708c */
u16 dc_get_tx_power_limit(s32 reduction);                                       /* 0x5270ac */
u32 dc_is_dwelling(void);                                                       /* 0x5270f4 */
void ro_bmiss_clear(void);                                                      /* 0x527104 */
int ro_bmiss_handler(void *dev);                                                /* 0x527124 */
int ro_rssi_int_400(void *arg);                                                 /* 0x5271dc */
int ro_rssi_int_2000(void *arg);                                                /* 0x5271fc */
void ro_high_signal_quality_event(u32 metric, u32 value);                       /* 0x52721c */
void ro_sq_auto_thresholds(void);                                               /* 0x527280 */
void ro_sq_set_threshold(u32 metric, u32 low_in, u32 high_in);                  /* 0x5272ac */
void ro_low_signal_quality_event(u32 metric, u32 value);                        /* 0x527358 */
void ro_sq_beacon_tick(void);                                                   /* 0x5273b0 */
void ro_sq_set_params(u32 metric, u32 interval, u32 weight_in);                 /* 0x5273f0 */
void ro_sq_disable_threshold(void);                                             /* 0x5274b4 */
void ro_sq_enable_threshold(u32 unused_a2);                                     /* 0x5274fc */
void ro_sq_check(u32 value);                                                    /* 0x527544 */
u8 *ro_get_stats(void);                                                         /* 0x5275d4 */
void ro_clear_stats(void);                                                      /* 0x5275f8 */
u8 *ro_ctx_alloc(void *dev);                                                    /* 0x527610 */
void ro_init(void *dev);                                                        /* 0x527638 */
int ro_refresh_roam_table(u32 priority, void *cb, void *arg);                   /* 0x527740 */
u8 *ro_next_refresh_candidate(void);                                            /* 0x5277bc */
void ro_update_roam_candidate(u8 *bss, u32 status);                             /* 0x527818 */
void ro_update_roam_candidate_cb(void *arg, u8 *txbuf, u32 status);             /* 0x5278d0 */
void ro_update_roam_candidate_finish(void *arg, u32 status);                    /* 0x527940 */
void ro_refresh_roam_table_done(void *arg, u32 status);                         /* 0x52795c */
void ro_periodic_search_cb(void *arg, u32 status);                              /* 0x5279b8 */
void ro_periodic_search_timeout(void);                                          /* 0x527a38 */
void ro_set_search_interval(u32 set, u32 min_s, u32 max_s);                     /* 0x527a78 */
void ro_set_search_set(u32 set, u32 flags, u32 control, u32 ratio, u32 prio);   /* 0x527ae4 */
void ro_set_periodic_search_mode(u32 set, u32 op);                              /* 0x527b08 */
u32 ro_next_search_interval(u8 *s);                                             /* 0x527bd0 */
void ro_update_probe_count(u8 *bss, u32 value, u32 mode);                       /* 0x527c10 */
void ro_update_rssi(u8 *bss, u32 rssi, u32 smooth);                             /* 0x527c30 */
void ro_update_connection_state_metric(u8 *bss, u32 value, u32 mode);           /* 0x527cb8 */
u32 ro_bss_score(u8 *bss);                                                      /* 0x527d54 */
u8 *ro_select_best(void);                                                       /* 0x527db4 */
void ro_set_host_bias(u8 *bss, u32 bias);                                       /* 0x527e18 */
u8 *ro_find_bss(const u8 *bssid);                                               /* 0x527e34 */
u8 *ro_alloc_bss(const u8 *addr);                                               /* 0x527e80 */
void ro_add_bss_to_roam_table(u8 *bss);                                         /* 0x527f1c */
u32 ro_remove_bss(u8 *bss);                                                     /* 0x527fa8 */
void ro_clear_roam_table(void);                                                 /* 0x528050 */
u32 ro_get_roam_table(u32 *out);                                                /* 0x528088 */
s32 ro_add_bad_ap(s32 index, const u8 *bssid);                                  /* 0x5280b4 */
void ro_delete_bad_ap(u32 index);                                               /* 0x52814c */
u32 ro_is_bss_excluded(const u8 *bssid);                                        /* 0x52819c */
void ro_send_aplist_event(u32 version, u32 count, const void *list);            /* 0x5281d4 */
void *ro_param_ptr(u32 id, u32 *len);                                           /* 0x5281e8 */
void ro_set_param(u32 id, const void *src);                                     /* 0x528210 */
u32 ro_get_param(u32 id, void *dst);                                            /* 0x52822c */
u8 *cm_ctx_alloc(void *dev);                                                    /* 0x52824c */
void cm_init(u8 *dev);                                                          /* 0x528274 */
void cm_start_connect(u8 *profile, u32 channel_mhz);                            /* 0x5282ec */
void cm_initiate_handoff(u32 search_flags);                                     /* 0x528358 */
void cm_initiate_handoff_cb(void *arg, u32 status);                             /* 0x5283b4 */
void cm_continue_scan_cb(void *arg, u32 status);                                /* 0x5283cc */
u32 cm_select_and_connect(void);                                                /* 0x5283f0 */
void cm_start_ibss_cb(u8 *channel, u32 status);                                 /* 0x5284b0 */
int cm_connect_request(u8 *bss);                                                /* 0x528524 */
void cm_connect_request_cb(u8 *bss, u32 status);                                /* 0x5285b8 */
void cm_connect_event(u8 *bss, u32 listen_interval, u32 beacon_interval, const u8 *assoc_resp, u32 assoc_resp_len); /* 0x5286e8 */
void cm_connected_beacons_cb(void *arg, u32 status);                            /* 0x528858 */
void cm_stay_beacons_cb(void *arg, u32 status);                                 /* 0x528880 */
void cm_save_assoc_req_info(void *dev, const u8 *body, s32 len, u32 subtype);   /* 0x528894 */
void cm_reconnect_cmd(void *profile, u32 channel_mhz);                          /* 0x5288d0 */
void cm_reconnect(void);                                                        /* 0x528904 */
void cm_disconnect(u32 arg);                                                    /* 0x528988 */
void cm_disconnect_event(u8 *bss, u32 reason, u32 assoc_resp_len, const u8 *assoc_info, u32 protocol_reason); /* 0x528a34 */
void cm_disconnect_timeout(void);                                               /* 0x528c98 */
void cm_handshake_complete(void);                                               /* 0x528cf0 */
void cm_set_handoff_triggers(u32 mask, u32 on);                                 /* 0x528d48 */
void cm_handoff_source(u8 *bss, u32 source);                                    /* 0x528db8 */
void cm_handoff_timeout(void);                                                  /* 0x528e0c */
u8 *cm_get_stats(void);                                                         /* 0x528e70 */
void cm_clear_stats(void);                                                      /* 0x528e78 */
void *cm_param_ptr(u32 id, u32 *len);                                           /* 0x528e90 */
u8 cm_get_state_flags(void);                                                    /* 0x528ecc */
u8 *cm_get_cur_bss(void);                                                       /* 0x528ef0 */
void *cm_get_home_channel(void);                                                /* 0x528efc */
void cm_set_param(u32 id, const void *src);                                     /* 0x528f10 */
u32 cm_get_param(u32 id, void *dst);                                            /* 0x528f2c */
void cm_set_target_event_report(u32 evt_config);                                /* 0x528f4c */
int btcoex_sco_lftimer3_reload(void);                                           /* 0x528f58 */
int btcoex_gpio_isr(void);                                                      /* 0x528fb8 */
void btcoex_sco_null_timer_cb(void);                                            /* 0x52943c */
void btcoex_gpio_event_cb(u32 pins);                                            /* 0x529498 */
void btcoex_antenna_2g(u32 freq);                                               /* 0x5294c8 */
void btcoex_antenna_5g(u32 freq);                                               /* 0x529544 */
void btcoex_set_default_weights(void);                                          /* 0x529594 */
int btcoex_channel_check(u32 freq);                                             /* 0x5295f4 */
void btcoex_sco_during_a2dp_cb(void);                                           /* 0x529638 */
void btcoex_limit_rates(u32 on);                                                /* 0x529688 */
void btcoex_acl_detect_timer_cb(void);                                          /* 0x5296b4 */
void btcoex_acl_try_on_cb(void);                                                /* 0x529704 */
void btcoex_acl_bt_slot_cb(void);                                               /* 0x529710 */
void btcoex_acl_wlan_slot_cb(void);                                             /* 0x529788 */
void btcoex_acl_coex_on(void);                                                  /* 0x529808 */
void btcoex_acl_coex_set(u32 op, u32 notify);                                   /* 0x52988c */
void btcoex_a2dp_rx_timer_cb(void);                                             /* 0x529ac8 */
void btcoex_acl_rx_timer_cb(void);                                              /* 0x529adc */
void btcoex_hold_timeout_cb(void);                                              /* 0x529b2c */
void btcoex_hold_cancel(void);                                                  /* 0x529b44 */
void btcoex_clear_bmiss_state(void);                                            /* 0x529b70 */
void btcoex_null_complete_timer_cb(void);                                       /* 0x529b98 */
void btcoex_protect_timeout_cb(void);                                           /* 0x529d40 */
void btcoex_beacon_period_timer_cb(void);                                       /* 0x529d80 */
int btcoex_a2dp_lftimer2_isr(void);                                             /* 0x529f18 */
void btcoex_sco_stop_lftimer3(void);                                            /* 0x529f88 */
void btcoex_sco_release(void);                                                  /* 0x529fd4 */
void btcoex_sco_protect_start(void);                                            /* 0x52a084 */
void btcoex_set_wlan_window_weights(void);                                      /* 0x52a170 */
int btcoex_sco_lftimer3_isr(void);                                              /* 0x52a1b0 */
void btcoex_sco_compute_timing(s32 a, s32 b);                                   /* 0x52a28c */
void btcoex_sco_coex_on(void);                                                  /* 0x52a300 */
void btcoex_bt_scan_coex(u8 *dev, u32 op);                                      /* 0x52a39c */
void btcoex_sco_coex(u8 *dev, u32 op);                                          /* 0x52a568 */
void btcoex_a2dp_window_timer_cb(void);                                         /* 0x52a7f4 */
void btcoex_a2dp_window_step(void);                                             /* 0x52a82c */
void btcoex_a2dp_coex_on(void);                                                 /* 0x52a8e0 */
void btcoex_a2dp_coex(u8 *dev, u32 op);                                         /* 0x52a98c */
void btcoex_a2dp_release(void);                                                 /* 0x52ab88 */
void btcoex_a2dp_window_restart(void);                                          /* 0x52ac4c */
int btcoex_send_pspoll(u32 no_pm, u32 ps_announced);                            /* 0x52acb4 */
void btcoex_pspoll_timeout_cb(void);                                            /* 0x52ad54 */
int btcoex_sco_slot_check(u32 mode, u8 *count_out);                             /* 0x52ad8c */
void btcoex_ps_null_done(u32 unused_a2, void *buf, u32 status);                 /* 0x52ae64 */
void btcoex_wmm_ts_change(u32 tsid, u32 added);                                 /* 0x52aef4 */
void btcoex_tx_frame_hook(u8 *txbuf);                                           /* 0x52af9c */
void btcoex_channel_change_hook(u32 phase, u32 freq);                           /* 0x52b06c */
int btcoex_is_busy(void);                                                       /* 0x52b0fc */
int btcoex_bmiss_gate(u32 final);                                               /* 0x52b118 */
int btcoex_tim_gate(void);                                                      /* 0x52b270 */
void btcoex_pm_awake_hook(void);                                                /* 0x52b2b0 */
void btcoex_pm_sleep_hook(void);                                                /* 0x52b310 */
int btcoex_scan_gate(void);                                                     /* 0x52b378 */
void btcoex_tx_complete_cb(u8 *dev, u8 *txbuf, u32 status);                     /* 0x52b394 */
void btcoex_set_rx_overrun(u32 on);                                             /* 0x52b5a4 */
void btcoex_rx_data_ind(u32 more, u32 flag2, u32 rate, u32 len);                /* 0x52b5c4 */
void btcoex_wlan_state(u32 state);                                              /* 0x52ba38 */
void btcoex_bt_state(u32 state);                                                /* 0x52bc68 */
void btcoex_ibss_txq_event(u8 *dev, u32 event);                                 /* 0x52bdbc */
int btcoex_set_bt_status(u8 *dev, u8 *cmd);                                     /* 0x52be24 */
int btcoex_set_bt_params(u8 *dev, u8 *cmd);                                     /* 0x52bf08 */
void btcoex_init(u8 *dev);                                                      /* 0x52c0dc */
int ccx_rm_beacon_meas_active(u8 *dev);                                         /* 0x52c2b8 */
void ccx_rm_record_beacon(u8 *dev, u8 *rxbuf, u8 *bcn, u32 rssi);               /* 0x52c2c8 */
void ccx_rm_beacon_meas_start(u8 *dev, u8 *rm, u8 *req);                        /* 0x52c3e4 */
void ccx_rm_beacon_meas_stop(u8 *dev, u8 *rm, void *req, u32 abort);            /* 0x52c420 */
int ccx_rm_build_beacon_report(u8 *dev, u8 *rm, u8 *req, u8 **cursor);          /* 0x52c434 */
void ccx_init(u8 *dev);                                                         /* 0x52c6cc */
int ccx_version_ie_len(u8 *dev);                                                /* 0x52c704 */
u16 ccx_assoc_ie_len(u8 *dev, int cckm);                                        /* 0x52c70c */
void ccx_write_cisco_vendor_ie_hdr(u8 *p, int total_len, u32 oui_type);         /* 0x52c730 */
int ccx_match_cisco_vendor_ie(const u8 *ie, int total_len, u32 oui_type);       /* 0x52c758 */
u8 *ccx_write_version_ie(u8 *dev, u8 *p);                                       /* 0x52c794 */
u8 *ccx_write_rm_cap_ie(u8 *dev, u8 *p);                                        /* 0x52c7b0 */
u8 *ccx_write_assoc_ies(u8 *dev, const u8 *sta, const u8 *bssid, u8 *p, const u8 *rsn_ie, int cckm); /* 0x52c7cc */
void ccx_note_prev_ap(u8 *dev, const u8 *bssid, u32 channel, int flag);         /* 0x52c7fc */
void ccx_on_connected(u8 *dev, int unused);                                     /* 0x52c814 */
void ccx_prev_ap_clear_entry(u8 *dev, int unused);                              /* 0x52c828 */
int ccx_iapp_rx(u8 *dev, void *node, u8 **rxdesc, int decap_status);            /* 0x52c83c */
int ccx_parse_version_ie(u8 *dev, const u8 *ie);                                /* 0x52c898 */
u8 *ccx_write_aironet_ie(u8 *dev, u8 *p);                                       /* 0x52c8bc */
void ccx_krk_init(u8 *dev, u8 *ccx);                                            /* 0x52c8f4 */
int ccx_cckm_ie_len(u8 *dev, u8 *ccx, int cckm);                                /* 0x52c900 */
u8 *ccx_write_cckm_ie(u8 *dev, const u8 *sta, const u8 *bssid, u8 *p, const u8 *rsn_ie, u8 *ccx, int cckm); /* 0x52c914 */
int ccx_wpa_akm_is_cckm(u8 *dev, const u8 *suite);                              /* 0x52c988 */
int ccx_rsn_akm_is_cckm(u8 *dev, const u8 *suite);                              /* 0x52c9b8 */
int ccx_write_cckm_akm_suite(u8 *dev, u32 *p);                                  /* 0x52c9e8 */
void ccx_add_krk(u8 *dev, const u8 *krk16);                                     /* 0x52c9f4 */
void ccx_delete_krk(u8 *dev);                                                   /* 0x52ca18 */
void ccx_cckm_compute_mic(u8 *dev, const u8 *sta, const u8 *bssid, const u8 *rsn_ie, u8 *krk_rn, u8 *cckm_ie); /* 0x52ca34 */
void ccx_prev_ap_init(u8 *dev, u8 *ccx);                                        /* 0x52cab4 */
void ccx_iapp_parse_ap_list(u8 *dev, const u8 *elems, u32 len_in);              /* 0x52cac0 */
void ccx_prev_ap_record(u8 *dev, u8 *ccx, const u8 *bssid, u32 channel, int flag); /* 0x52cb54 */
void ccx_prev_ap_clear(u8 *dev, u8 *ccx);                                       /* 0x52cb80 */
void ccx_prev_ap_report_on_connect(u8 *dev, u8 *ccx);                           /* 0x52cb8c */
int ccx_send_adjacent_ap_report(u8 *dev, u8 *prev);                             /* 0x52cba8 */
void ccx_prev_ap_forget(u8 *dev, void *prev);                                   /* 0x52cca0 */
void ccx_rm_init(u8 *dev, u8 *ccx);                                             /* 0x52ccb0 */
void ccx_rm_set_idle(u32 *state);                                               /* 0x52cce4 */
int ccx_rm_in_progress(u8 *dev);                                                /* 0x52ccf0 */
int ccx_rm_rx_request(u8 *dev, u8 *node, u8 *rxinfo);                           /* 0x52cd04 */
int ccx_rm_accept_request(u8 *dev, u8 *rm, u32 kind, u8 *rxinfo, u32 body_len); /* 0x52cdf4 */
void ccx_rm_timer_cb(u32 unused, u8 *dev);                                      /* 0x52ce90 */
void ccx_rm_start_batch(u8 *dev, u8 *rm);                                       /* 0x52cec8 */
void ccx_rm_offchan_start_cb(u8 *dev);                                          /* 0x52cff4 */
void ccx_rm_offchan_done_cb(u8 *dev, u32 aborted);                              /* 0x52d008 */
void ccx_rm_measure_done(u8 *dev, u8 *rm, u32 abort);                           /* 0x52d028 */
int ccx_rm_send_refusal(u8 *dev, u8 *req);                                      /* 0x52d0e0 */
void ccx_rm_element_done(u8 *dev, u8 *rm, u8 *req, u32 abort);                  /* 0x52d1bc */
void ccx_rm_element_start(u8 *dev, u8 *rm, u8 *req);                            /* 0x52d1e4 */
int ccx_rm_send_report(u8 *dev, u8 *req);                                       /* 0x52d200 */
u8 *ccx_rm_write_report_elem_hdr(u8 *dev, u8 *req, u8 **cursor, u32 body_len);  /* 0x52d28c */
u8 *ccx_copy_ie(u8 *dev, u8 **cursor, u8 *ie, u8 *len_out);                     /* 0x52d2e4 */
u32 ccx_parse_dtpc_ie(u8 *dev, u8 *ie);                                         /* 0x52d308 */
void ccx_apply_dtpc_power(u8 *dev, u32 dbm);                                    /* 0x52d34c */
u32 ccx_tsid_to_ac(u8 *dev, u32 tsid_in);                                       /* 0x52d358 */
u32 ccx_ac_tsid(u8 *dev, u32 ac);                                               /* 0x52d38c */
void ccx_tsm_init(u8 *dev, u8 *ccx);                                            /* 0x52d3a8 */
void ccx_tsm_set_idle(u32 *state);                                              /* 0x52d3dc */
int ccx_tsm_ie_update(u8 *dev, u32 unused, u8 *ie, u32 remove);                 /* 0x52d3e8 */
void ccx_tsm_timer_cb(u32 unused, u8 *dev);                                     /* 0x52d434 */
void ccx_tsm_stop(u8 *dev, u8 *tsm);                                            /* 0x52d474 */
void ccx_tsm_start(u8 *dev, u8 *tsm);                                           /* 0x52d498 */
int ccx_tsm_send_report(u8 *dev, u8 *tsm);                                      /* 0x52d4d8 */
u8 *ccx_tsm_write_report_elem_hdr(u8 *dev, u32 token, u32 mode, u32 type, u8 **cursor, u32 total_len); /* 0x52d62c */
int ccx_iapp_finish_and_send(u8 *dev, u32 body_len, u8 *txbuf, u8 *dest, u8 *iapp_len); /* 0x52d660 */
u8 *ccx_iapp_alloc_frame(u8 *dev, u8 *dest, u32 type, u32 subtype, u8 **iapp_len_out); /* 0x52d69c */
void word_clear(u32 *slot);                                                     /* 0x52d7a8 */

#endif
