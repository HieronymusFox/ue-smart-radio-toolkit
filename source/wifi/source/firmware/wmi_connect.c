/* wmi_connect.c - FIXED C for the stock function wmi_connect: WMI CONNECT, stores the profile, applies the control flags and starts the connection (fix F-018) */
/*
 * @replaces wmi_connect 0x51c9f0
 * @fix F-018 with "no scan in connect" (CM parameter 2 bit 0) a channel that dc_freq_to_chan_record does not find
 *      (NULL) is refused with CMDERROR(1, 1), the refusal the stock gives a channel whose record lacks bit 8;
 *      stock read the u16 at NULL + 4 (l16ui a11, a10, 4 right after the call, 0x51cac6)
 * Trigger:    the stock read of the halfword at address 4 (fixes\hints\wmi_connect.py).
 *
 * Stock:      0x51c9f0 (code view 0x91c9f0), 486 bytes, text/wmi.S
 * What:       command {u8 networkType, dot11AuthMode, authMode, pairwiseCryptoType, pairwiseCryptoLen,
 *             groupCryptoType, groupCryptoLen, ssidLength (+0..+7), ssid[32] (+8), u16 channel (+40), bssid[6]
 *             (+42), u32 ctrl_flags (+48)}.
 *             proto = the word at wmi_host_app_area rounded down to 16 (the WMI protocol version). When
 *             connected (cm_get_state_flags bit 0): cmnos slot 0x288 CMDERROR(1, 2) and return. Profile at
 *             wlan+0x1f0: networkType -> word +0x214; ssidLength -> byte +0x1f0; ssid copied to +0x1f1 (cmnos
 *             memcpy, ssidLength bytes); dot11AuthMode, authMode, pairwiseCryptoType -> words +0x218, +0x21c,
 *             +0x220; pairwiseCryptoLen -> byte +0x224; groupCryptoType -> word +0x228; groupCryptoLen -> byte
 *             +0x22c; bssid not all zero -> copied to +0x234 and word +0x230 = 1, else +0x230 = 0.
 *             dc_set_probed_ssid(0, ssid, ssidLength, 1); CM parameter 2 (ctrl, local word, 0 first) and DC
 *             parameter 3 (dcf, local byte, 0 first) read. ctrl bit 0 (no scan in connect):
 *             r = dc_freq_to_chan_record(channel); when bit 8 of the u16 at r+4 is clear, CMDERROR(1, 1) and
 *             return (r is not checked for NULL: FLAW). ctrl_flags (read again from the command each time):
 *             bit 0 -> ctrl |= 2 and bit 1 -> ctrl bit 2 set/clear; bit 0 clear -> ctrl &= ~6. bit 2 -> dcf |= 1,
 *             word +0x23c = 1; clear -> dcf &= ~1, +0x23c &= ~1. bit 3 -> dcf bit 1; bit 4 -> dcf bit 2.
 *             ctrl_flags == 0xffff -> dcf = 0, ctrl = 0, +0x23c = 0. ctrl_flags == 0 -> dcf |= 8.
 *             ctrl_flags != 0xffff and bit 5 -> dcf |= 8; else bit 6 -> dcf &= ~8. CM parameter 2 = ctrl, DC
 *             parameter 3 = dcf (fresh locals). proto < 2 (unsigned): RO parameter 2 read (local, 0 first);
 *             when 0, ro_set_search_interval(0, 0, 0). cm_start_connect(profile, channel).
 * Parameters: wlan - the WLAN context; cmd - the WMI_CONNECT_CMD payload.
 * Returns:    nothing.
 * Kind:       stores into the profile; cmnos memcpy; locals passed by address; bit tests.
 * Coverage:   the 4 stock instructions 0x91cb7b..0x91cb81 (ro_set_search_interval(0, 0, 0)) are never run by
 *             the checker, at 500 or 5000 trials: they need RO parameter 2 to read back 0, and the checker
 *             answers ro_get_param's out-parameter with 4 hashed bytes, so 0 comes with odds of 2^-32. The C
 *             for them is the plain call above, its three constant arguments read from the assembly.
 */
#include "fw.h"

/* ctrl_flags, read again from the command wherever the stock code reads it again (CONV09_SEQ forces the load) */
#define CTRL_FLAGS() ({ CONV09_SEQ(); *(const u32 *)(cmd + 48); })

void wmi_connect(u8 *wlan, const u8 *cmd)
{
    /* the locals in the stock frame order (sp+0 .. sp+20), the last being the stock code's spill of the
       SSID pointer: the checker compares the frame bytes that follow a local passed by address */
    struct {
        u32 rparam;
        u8 dcf, pad[3];
        u32 ctrl, w_ctrl, w_dcf;
        const u8 *ssid;
    } l;
    u32 proto, f, v, len;
    u8 *r;

    l.ctrl = 0;
    l.dcf = 0;
    l.rparam = 0;
    proto = *(u32 *)((u32)wmi_host_app_area & ~0xfu);
    if (cm_get_state_flags() & 1) {
        CMNOS_CALL(0x288)(1, 2);
        return;
    }
    *(u32 *)(wlan + 0x214) = cmd[0];
    len = cmd[7];
    wlan[0x1f0] = len;
    l.ssid = cmd + 8;
    cmnos_memcpy(wlan + 0x1f1, l.ssid, len);
    *(u32 *)(wlan + 0x218) = cmd[1];
    *(u32 *)(wlan + 0x21c) = cmd[2];
    *(u32 *)(wlan + 0x220) = cmd[3];
    wlan[0x224] = cmd[4];
    *(u32 *)(wlan + 0x228) = cmd[5];
    wlan[0x22c] = cmd[6];
    if (cmd[42] || cmd[43] || cmd[44] || cmd[45] || cmd[46] || cmd[47]) {
        cmnos_memcpy(wlan + 0x234, cmd + 42, 6);
        *(u32 *)(wlan + 0x230) = 1;
    } else {
        *(u32 *)(wlan + 0x230) = 0;
    }
    dc_set_probed_ssid(0, l.ssid, cmd[7], 1);
    cm_get_param(2, &l.ctrl);
    dc_get_param(3, &l.dcf);
    if (l.ctrl & 1) {
        r = (u8 *)dc_freq_to_chan_record(*(const u16 *)(cmd + 40));
        if (r == 0 || !(*(u16 *)(r + 4) & 0x100)) {
            CMNOS_CALL(0x288)(1, 1);
            return;
        }
    }
    f = CTRL_FLAGS();
    if (f & 1) {
        l.ctrl |= 2;
        if (f & 2)
            l.ctrl |= 4;
        else
            l.ctrl &= ~4u;
    } else {
        l.ctrl &= ~6u;
    }
    if (f & 4) {
        l.dcf |= 1;
        v = 1;
    } else {
        l.dcf &= 0xfe;
        v = *(u32 *)(wlan + 0x23c) & ~1u;
    }
    *(u32 *)(wlan + 0x23c) = v;
    if (CTRL_FLAGS() & 8)
        l.dcf |= 2;
    else
        l.dcf &= 0xfd;
    if (CTRL_FLAGS() & 16)
        l.dcf |= 4;
    else
        l.dcf &= 0xfb;
    f = CTRL_FLAGS();
    if (f == 0xffff) {
        l.dcf = 0;
        l.ctrl = 0;
        *(u32 *)(wlan + 0x23c) = 0;
        f = CTRL_FLAGS();
    }
    if (f == 0) {
        l.dcf |= 8;
        f = CTRL_FLAGS();
    }
    if (f != 0xffff && (f & 32))
        l.dcf |= 8;
    else if (f & 64)
        l.dcf &= 0xf7;
    l.w_ctrl = l.ctrl;
    cm_set_param(2, &l.w_ctrl);
    l.w_dcf = l.dcf;
    dc_set_param(3, &l.w_dcf);
    if (proto < 2) {
        ro_get_param(2, &l.rparam);
        if (l.rparam == 0)
            ro_set_search_interval(0, 0, 0);
    }
    cm_start_connect(wlan + 0x1f0, *(const u16 *)(cmd + 40));
}
