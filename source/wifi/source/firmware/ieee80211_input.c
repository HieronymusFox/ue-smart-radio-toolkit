/* ieee80211_input.c - FIXED C for the stock function ieee80211_input: the 802.11 receive input: checks a received frame, drops duplicates, hands management frames on, and takes a data frame through decryption, reassembly, the conversion to 802.3 and delivery (fix F-191, F-192, F-220, F-223, F-224) */
/*
 * @replaces ieee80211_input 0x51d14c
 * @fix F-191 raise the single-buffer management frame cap from 500 (0x1f4) to 780 (0x30c) bytes inside the
 *      resized 800-byte RX ring buffers and enforce it uniformly on all management subtypes including probes
 *      (stock exempted probe frames via F_PROBE == 0 at 0x91d46f..0x91d471), preventing multi-buffer
 *      >800-byte probe responses from leaking trailing RX buffers (observation R-2). Trigger: 0x91d46f.
 *      Long beacons: a beacon (0x80) or probe response (0x50) longer than 780 bytes is not
 *      dropped: the buffers of its chain after the first go back to the receive ring here
 *      (txrx_free_rxchain on a record of the second to the last buffer; stock passed a long probe response on
 *      and never returned them), the chain record becomes the first buffer alone (head, previous and last =
 *      the first buffer, length = that buffer own length, descriptor halfword +44, from which the receive
 *      handler has already taken the FCS), and the frame goes on to ieee80211_input_mgmt, whose callees parse
 *      and report the first buffer only. Every other management subtype over 780 bytes is dropped.
 *      Trigger: fixes\hints\ieee80211_input.py (the stock run passed 0x91d46f AND the two builds
 *      can differ: 501..780 not a probe; over 780 a beacon, a probe request, or a probe response whose chain
 *      has more than one buffer).
 * @fix F-192 the key id of a protected group frame is read at +27 of the frame (IV byte 3 behind the 24-byte
 *      header) when a QoS header was cut to 24 bytes (0x91d3da..0x91d436); stock read header length + 3 from
 *      the moved frame start (add.n; l8ui 0x91d5e2..0x91d5e4), 2 bytes too far (4 with the 4-byte pad flag), so
 *      a group key id came from the packet number. Non-QoS frames unchanged. Trigger: fixes\hints\ieee80211_input.py.
 * @fix F-223 a received unicast QoS frame of user priority 3 is reported to pm_rx_data_ind as access class 0
 *      (best effort), as the image's own table wmm_up_to_ac {0,1,1,0,2,2,3,3} and the transmit side (F-022)
 *      map it; stock gave class 2 (video) for priorities 3, 4 and 5 (the call at 0x91d75e). Trigger:
 *      fixes\hints\ieee80211_input.py (that call for a frame whose TID is 3).
 * @fix F-224 while the sender's port byte (record +140) is 1, "EAPOL only" (from the association of a WPA or
 *      WPA2 network until wlan_crypto_key_install_done: the 4-way handshake), only an EAPOL frame (88 8e)
 *      passes; any other data frame is dropped after ieee80211_decap, before the SNAP hook and the host.
 *      Stock gave txrx_port_open the ethertype itself as its "is EAPOL" argument (0x91d213), non-zero for
 *      every frame with an ethertype, so in state 1 every data frame was delivered; the transmit side passes
 *      ethertype == 88 8e (txrx_encap_and_send). Trigger: fixes\hints\ieee80211_input.py.
 * @fix F-220 a data frame without the Protected bit from a sender whose key is installed (record flag 0x40,
 *      halfword +36: set by wlan_crypto_key_install_done for a pairwise key and for a static WEP key, cleared
 *      by wlan_node_key_delete and wlan_node_reset; never set in an open network) is dropped after
 *      ieee80211_decap and counted in wlan +0x1088 (the "received unencrypted with privacy on" word of the
 *      net80211 statistics block this block follows, between +0x1084 and +0x1094; no stock code touches it),
 *      unless it is an EAPOL frame (ethertype 88 8e) whose address 1 is not a group address (the 802.1X
 *      exemption of mainstream drivers: a rekey or reauthentication message 1 may arrive in plaintext). Null
 *      frames carry no body and end before the test, as before. Stock delivered every such frame to the host
 *      and to the SNAP hook once the port was open (0x91d67e..0x91d224: no test of the Protected bit after
 *      the decryption block), so a frame forged with the access point address reached the IP stack.
 *      Trigger: fixes\hints\ieee80211_input.py (the stock run reached the ieee80211_decap call 0x91d67e without
 *      either wlan_crypto_decap call, 0x91d53c / 0x91d5f9, for a frame that is not null, from a sender with
 *      the flag, other than a non-QoS unicast EAPOL frame).
 *
 * Stock:      0x51d14c (code view 0x91d14c), 1729 bytes, text/txrxrx.S
 * What:       1. The first buffer's descriptor (chain word 0, +16): shorter than 16 bytes -> counter wlan
 *                +0x106c, -1. The frame is made readable (cmnos slot 56 on descriptor word +4: 44 bytes, and
 *                for a frame that is not data the whole length, descriptor halfword +28).
 *             2. The sender's record: wlan_node_find on address 2 (address 1 for a control frame other than
 *                PS-Poll); an all-zero address gives no record. Protocol version not 0 -> counter +0x1068.
 *             3. Unless a scan dwell is on (dc_is_dwelling), the frame is a probe request or response, or a
 *                CCX measurement runs (ccx_rm_in_progress): the BSSID must be ours. Infrastructure (wlan word
 *                +0x18c == 1): address 2 against the BSS's address (+148), else counter +0x1070. Ad hoc (0):
 *                a data frame's BSSID (address 1 when the direction bits are set, else address 3, which
 *                needs 24 bytes) must be the BSS's or broadcast; a data frame of our IBSS from an unknown
 *                sender gets a record (txrx_bss_port_open, wlan_ibss_node_setup) and every such frame stamps
 *                the record's word +32 with the time (cmnos slot 88). Any other mode: -1.
 *             4. A group address other than broadcast must pass txrx_mcast_match.
 *             5. Duplicates (not for control frames): the last sequence-control halfword is kept per record
 *                (+212, +214 for group frames) in ad hoc mode, else per TID at wlan +0x1008 + 2*tid (tid 16
 *                for non-QoS and group frames); a frame with the Retry bit and the same value counts at txrx
 *                +144 and wlan +0x1074 and is dropped.
 *             6. Control frames: counter +0x1098, -1. Management frames: direction bits set -> counter
 *                +0x1078; shorter than 24 -> +0x106c; a chain longer than 500 bytes only for probe frames;
 *                then ieee80211_input_mgmt(wlan, chain, record, subtype, rssi, tstamp).
 *             7. Data frames: need a record (else +0x1070) and the header length of ieee80211_hdr_len_table
 *                (rounded up to 4 with wlan word +0x1050 bit 19; else +0x106c). A QoS header is removed: the
 *                EOSP bit kept, the first 24 bytes moved up (cmnos slot 196), the descriptor's data pointer
 *                and length and the chain's length adjusted, the subtype's QoS bit cleared in the frame.
 *                Direction: infrastructure takes from-DS only (and drops its own group frames echoed by the
 *                AP: address 3 equal to wlan +0x1d4, counter +0x107c), ad hoc takes direction 0 only; else
 *                counter +0x1078. A protected frame needs the record's flag 0x40 (halfword +36; else counter
 *                +0x1084) and goes to wlan_crypto_decap with the record's key index (byte +133) or, for a
 *                group frame, the key id of the IV and TID 16; result 10 calls wlan_rx_decrypt_error; any
 *                failure -1; the Protected bit is cleared. A unicast frame goes through ieee80211_defrag (8 =
 *                kept as a fragment; a replaced chain is freed; counter txrx +124). Then the accounting:
 *                ad hoc pm_adhoc_rx_data_ind; infrastructure the frame and byte counters at txrx +100/+104
 *                (unicast), +108/+112 (multicast), +116/+120 (broadcast), and for unicast pm_rx_data_ind(ac,
 *                eosp, more data, null frame, length), the record's time stamp, the rate index of the frame
 *                (rc_code_to_index of descriptor byte +36, kept at txrx +148; not for a null frame) and
 *                btcoex_rx_data_ind. A decrypted frame passes wlan_crypto_tkip_mic_check, then
 *                ieee80211_decap gives the ethertype; null frames end here (-1). A registered SNAP hook
 *                (txrx_get_rx_snap_hook: mask +12 against the record's flags, 8 bytes at +4 against the
 *                frame's bytes 14..21) gets the frame first: -1 or 28 from it ends the frame. Last:
 *                txrx_port_open(record, ethertype) and txrx_deliver_to_host(wlan, record, chain, up, rssi).
 * Parameters: wlan - the wlan context; chain - the received chain (head +0, length +12); rssi; tstamp;
 *             txrx - the receive statistics block (counters as unaligned words, written byte by byte).
 * Returns:    txrx_deliver_to_host's or ieee80211_input_mgmt's result (10 = kept by the host path), 8 = kept
 *             as a fragment, -1 = dropped (the caller frees the chain).
 * Kind:       a long decision tree, written with the stock labels as gotos; loads and stores through the
 *             drawn pointers in the stock number and order; the stock frame kept as one array; one call
 *             through a registered hook that receives a15 as the call before left it.
 * Unreached:  0x91d7ee..0x91d7f0 the choice of address 1 for a control frame where a record is made for an unknown ad hoc sender: that branch is entered only for data frames, so the type test before it always skips these two instructions.
 */
#include "fw.h"

/* wlan_crypto_tkip_mic_check is typed in fw_protos.h (u16); it is called through an untyped pointer so that
   the whole result register is tested, as the stock code does */

#define RD32 LASTB_RD32
#define RD16 LASTB_RD16
#define RD8  LASTB_RD8
#define WR32 LASTB_WR32
#define WR16 LASTB_WR16
#define WR8  LASTB_WR8

/* the stock frame's words (fr[k] is sp + 4k) */
#define FW_(o)    fr[(o) / 4]
#define F_DROP    FW_(0)        /* sp+0: ieee80211_defrag's drop flag */
#define F_OLD     (&FW_(4))     /* sp+4..17: a chain record (14 bytes from txrx_rxchain_zero) for the chain defrag replaces */
#define F_HDRLEN  FW_(20)       /* sp+20 */
#define F_RSSI    FW_(24)       /* sp+24 */
#define F_TSTAMP  FW_(28)       /* sp+28 */
#define F_ADDR    FW_(32)       /* sp+32: the BSSID field of an ad hoc frame */
#define F_LEN     FW_(36)       /* sp+36: the frame's length for the counters */
#define F_NULL    FW_(40)       /* sp+40: subtype & 0x40 (a null frame) */
#define F_NODE    FW_(44)       /* sp+44: wlan_node_find's result */
#define F_SUB     FW_(48)       /* sp+48: frame control byte 0 & 0xf0 */
#define F_MORE    FW_(52)       /* sp+52: the More Data bit */
#define F_PROBE   FW_(56)       /* sp+56: a probe request or response */
#define F_KEY     FW_(60)       /* sp+60: the key index of a decrypted frame, or -1 */
#define F_EOSP    FW_(64)       /* sp+64 */
#define F_DIR     FW_(68)       /* sp+68: frame control byte 1 & 3 */
#define F_UP      FW_(72)       /* sp+72: the TID */
#define F_TYPE    FW_(76)       /* sp+76: frame control byte 0 & 0x0c */
#define F_TXRX    FW_(80)       /* sp+80 */
#define F_BSS     FW_(84)       /* sp+84 */

/* a counter of the wlan context */
#define COUNT(p)  do { u32 count_v = RD32(p) + 1; WR32((p), count_v); } while (0)
/* a counter of the statistics block: read as a word, written byte by byte */
#define COUNT8(t, o) do {                                                                           \
        u32 c8_v = RD32((t) + (o)) + 1;                                                             \
        WR8((t) + (o), c8_v); WR8((t) + (o) + 1, c8_v >> 8);                                        \
        WR8((t) + (o) + 2, c8_v >> 16); WR8((t) + (o) + 3, c8_v >> 24);                             \
    } while (0)
/* the frame counter at o and the byte counter at o+4, in the stock's interleaved order */
#define COUNT2(t, o, n) do {                                                                        \
        u32 c2_x = RD32((t) + (o));                                                                 \
        u32 c2_y = RD32((t) + (o) + 4);                                                             \
        c2_x += 1; c2_y += (n);                                                                     \
        WR8((t) + (o) + 4, c2_y); WR8((t) + (o), c2_x);                                             \
        WR8((t) + (o) + 1, c2_x >> 8); WR8((t) + (o) + 5, c2_y >> 8);                               \
        WR8((t) + (o) + 6, c2_y >> 16); WR8((t) + (o) + 2, c2_x >> 16);                             \
        WR8((t) + (o) + 3, c2_x >> 24); WR8((t) + (o) + 7, c2_y >> 24);                             \
    } while (0)

int ieee80211_input(u8 *wlan, u8 *chain, u32 rssi, u32 tstamp, u8 *txrx)
{
    /* fr: an image of the stock frame sp+0..sp+87, the only stack object: its words +0 and +4 are passed to
       ieee80211_defrag and txrx_free_rxchain, and the hook called through a drawn pointer may read stack
       arguments, so every word the stock code keeps in its frame is kept at the same offset */
    u32 fr[22];
    u8 *buf, *desc, *bss, *wh, *addr, *node, *hook, *a, *t, *slot;
    u32 len, fc0, fc1, x, y, seq, idx, hdrlen, r, etype, k, up, ac, isnull, rate;
    int dec;

    F_TSTAMP = tstamp;
    F_RSSI = rssi;
    buf = (u8 *)RD32(chain);
    F_EOSP = 0;
    bss = (u8 *)RD32(wlan + 0x1004);
    desc = (u8 *)RD32(buf + 16);
    FW_(8) = *(u32 *)(txrx_rxchain_zero + 4);
    FW_(12) = *(u32 *)(txrx_rxchain_zero + 8);
    *(u16 *)&FW_(16) = *(u16 *)(txrx_rxchain_zero + 12);
    FW_(4) = *(u32 *)txrx_rxchain_zero;
    len = RD16(desc + 44);
    F_DROP = 0;
    if (len < 16)
        goto L51d201;
    x = RD32(desc + 4);
    F_BSS = (u32)bss;
    F_UP = 0;
    F_TXRX = (u32)txrx;
    CMNOS_CALL(56)(x, 44);
    wh = (u8 *)RD32(desc + 40);
    fc0 = RD8(wh);
    if ((fc0 & 12) != 8) {
        x = RD32(desc + 4);
        CMNOS_CALL(56)(x, RD16(desc + 28));
        fc0 = RD8(wh);
    }
    if ((fc0 & 12) == 4 && (fc0 & 240) != 160)
        addr = wh + 4;
    else
        addr = wh + 10;
    F_NODE = (u32)wlan_node_find(wlan, addr, 0);
    r = CMNOS_CALL(200)(addr, ieee80211_zero_addr, 6);
    wh = (u8 *)RD32(desc + 40);
    node = (u8 *)F_NODE;
    fc0 = RD8(wh);
    if (r == 0)
        node = 0;
    if (fc0 & 3) {
        COUNT(wlan + 0x1068);
        return -1;
    }
    fc1 = RD8(wh + 1);
    F_PROBE = 0;
    F_SUB = fc0 & 240;
    F_TYPE = fc0 & 12;
    F_DIR = fc1 & 3;
    if ((fc0 & 12) == 0 && ((fc0 & 240) == 80 || (fc0 & 240) == 64))
        F_PROBE = 1;
    F_MORE = (fc1 >> 5) & 1;
    if (dc_is_dwelling() != 0)
        goto L51d2dc;
    if (F_PROBE != 0)
        goto L51d2dc;
    r = ccx_rm_in_progress(wlan);
    bss = (u8 *)F_BSS;
    if (r != 0)
        goto L51d2dc;
    x = RD32(wlan + 0x18c);
    if (x == 1) {
        if (bss != 0 && CMNOS_CALL(200)(wh + 10, bss + 148, 6) != 0)
            goto L51d4c8;
        goto L51d2dc;
    }
    if (x != 0)
        return -1;
    if (F_DIR != 0 || F_TYPE == 4) {
        a = wh + 4;
    } else {
        if (!(23 < RD16(desc + 44)))
            goto L51d201;
        a = wh + 16;
    }
    if (F_TYPE != 8)
        goto L51d2dc;
    F_ADDR = (u32)a;
    if (bss != 0 && CMNOS_CALL(200)(a, bss + 148, 6) != 0
        && CMNOS_CALL(200)(F_ADDR, ieee80211_broadcast_addr, 6) != 0)
        goto L51d4c8;
    if (node == 0) {
        if (txrx_bss_port_open(wlan) == 0)
            return -1;
        node = (u8 *)wlan_ibss_node_setup(wlan, F_TYPE == 4 ? wh + 4 : wh + 10);
        if (node == 0)
            return -1;
    }
    r = CMNOS_CALL(88)();
    WR32(node + 32, r);
L51d2dc:
    x = RD8(wh + 4);
    if ((x & 1) && x != 255) {
        if (txrx_mcast_match(wh + 4) == 0)
            return -1;
    }
    if (!(F_TYPE & 4)) {
        x = RD8(wh + 4);
        seq = RD16(wh + 22);
        idx = 16;
        if (!(x & 1)) {
            if ((RD8(wh) & 140) == 136) {
                idx = RD8(wh + 24) & 15;
                F_UP = idx;
            }
        }
        if (RD32(wlan + 0x18c) == 0 && node != 0)
            slot = node + 2 * (x & 1) + 212;
        else
            slot = wlan + 2 * idx + 0xf0a + 254;
        fc1 = RD8(wh + 1);
        if ((fc1 & 8) && RD16(slot) == seq) {
            t = (u8 *)F_TXRX;
            COUNT8(t, 144);
            COUNT(wlan + 0x1074);
            return -1;
        }
        WR16(slot, seq);
    }
    x = F_TYPE;
    if (x == 8)
        goto data;
    if (x != 0) {
        if (x == 4)
            COUNT(wlan + 0x1098);
        return -1;
    }

    /* ---- management */
    if (F_DIR != 0)
        goto L51d44a;
    if (!(23 < RD16(desc + 44)))
        goto L51d201;
    /* F-191: whole frames up to 780 bytes (20 B headroom in the 800 B RX buffer), every management subtype.
       A longer beacon or probe response is cut to its first buffer, not dropped: the rest of the chain
       goes back to the ring (F_OLD is free on this path: the record of the second to the last buffer), the
       chain record becomes the first buffer alone, as the receive handler builds it for a one-buffer frame */
    if (RD16(chain + 12) > 0x30c) {
        if (F_SUB != 0x80 && F_SUB != 0x50)
            return -1;
        x = RD32(chain + 8);
        if (x != (u32)buf) {
            FW_(4) = RD32(buf + 20);
            FW_(12) = x;
            txrx_free_rxchain(wlan, (u8 *)F_OLD);
            *(u16 *)(chain + 12) = *(u16 *)(desc + 44);
            *(u8 **)(chain + 4) = buf;
            *(u8 **)(chain + 8) = buf;
        }
    }
    return ieee80211_input_mgmt(wlan, (u8 **)chain, node, F_SUB, F_RSSI, F_TSTAMP);

    /* ---- data */
data:
    if (node == 0)
        goto L51d4c8;
    x = RD32(wlan + 0x1050);
    fc0 = RD8(wh);
    hdrlen = ieee80211_hdr_len_table[((fc0 >> 2) & 3) * 16 + (fc0 >> 4)];
    if (x & 0x80000)
        hdrlen = (hdrlen + 3) & ~3u;
    if (RD16(desc + 44) < hdrlen)
        goto L51d201;
    F_HDRLEN = hdrlen;
    if (F_SUB & 0x80) {
        u8 *p = (u8 *)RD32(desc + 40);
        u32 d;

        F_EOSP = (RD8(wh + 24) >> 4) & 1;
        CMNOS_CALL(196)(p + F_HDRLEN - 24, p, 24);
        x = RD16(desc + 44);
        p = (u8 *)RD32(desc + 40);
        d = F_HDRLEN - 24;
        p = p + F_HDRLEN - 24;
        x = x - d;
        WR8(desc + 44, x);
        WR8(desc + 41, (u32)p >> 8);
        WR8(desc + 45, x >> 8);
        y = RD16(chain + 12);
        WR8(desc + 40, (u32)p);
        WR8(desc + 42, (u32)p >> 16);
        WR8(desc + 43, (u32)p >> 24);
        WR16(chain + 12, y - d);
        x = RD8(p);
        WR8(p, x & 0x7f);
        wh = p;
    }
    x = RD32(wlan + 0x18c);
    if (x == 1) {
        if (F_DIR != 2)
            goto L51d44a;
        if ((RD8(wh + 4) & 1) && CMNOS_CALL(200)(wh + 16, wlan + 0x1d4, 6) == 0) {
            COUNT(wlan + 0x107c);
            return -1;
        }
    } else {
        if (x != 0)
            return -1;
        if (F_DIR != 0)
            goto L51d44a;
    }
    F_KEY = (u32)-1;
    fc1 = RD8(wh + 1);
    if (fc1 & 0x40) {
        if (!(RD16(node + 36) & 0x40)) {
            COUNT(wlan + 0x1084);
            return -1;
        }
        t = (u8 *)F_TXRX + 152;
        if (!(RD8(wh + 4) & 1)) {
            k = RD8(node + 133);
            F_KEY = (u32)(s32)(s8)k;
            dec = wlan_crypto_decap(wlan, node, chain, k, F_UP, t);
        } else {
            /* F-192: a QoS header was cut to 24 bytes above, so the IV follows at +24 */
            k = RD8(wh + ((F_SUB & 0x80) ? 24 : F_HDRLEN) + 3) >> 6;
            F_KEY = k;
            dec = wlan_crypto_decap(wlan, node, chain, k, 16, t);
        }
        if (dec == 10)
            wlan_rx_decrypt_error(wlan, (const u8 *)RD32(desc + 40), (void *)k, (void *)32, (u8 *)(F_TXRX + 92));
        if (dec != 0)
            return -1;
        wh = (u8 *)RD32(desc + 40);
        x = RD8(wh + 1);
        WR8(wh + 1, x & 191);
    }
    if (!(RD8(wh + 4) & 1)) {
        chain = (u8 *)ieee80211_defrag(wlan, node, chain, (u8 *)F_OLD, &F_DROP);
        if (FW_(4) != 0)
            txrx_free_rxchain(wlan, (u8 *)F_OLD);
        if (chain == 0)
            return 8;
        if (F_DROP != 0)
            return -1;
        t = (u8 *)F_TXRX;
        COUNT8(t, 124);
    }
    x = RD32(wlan + 0x18c);
    if (x != 1) {
        if (x != 0)
            return -1;
        pm_adhoc_rx_data_ind(wlan, node, F_MORE, RD8(wh + 4) & 1);
    } else {
        u8 *b = (u8 *)RD32(chain);

        x = RD8(wh + 4);
        b = (u8 *)RD32(b + 16);
        len = RD16(b + 44);
        if (x & 1) {
            t = (u8 *)F_TXRX;
            if (x != 255)
                COUNT2(t, 108, len);
            else
                COUNT2(t, 116, len);
        } else {
            up = F_UP;
            ac = (up == 0 || up == 3) ? 0 : up < 3 ? 1 : up < 6 ? 2 : 3;     /* F-223: 3 is best effort */
            F_LEN = len;
            isnull = F_SUB & 64;
            F_NULL = isnull;
            isnull = isnull != 0;
            pm_rx_data_ind(ac, F_EOSP, F_MORE, isnull, len);
            t = (u8 *)F_TXRX;
            COUNT2(t, 100, F_LEN);
            r = CMNOS_CALL(88)();
            WR32(node + 32, r);
            if (F_NULL == 0) {
                /* the stock caller stores all four bytes of a10 (its callee's l8ui leaves the top three 0) */
                rate = ((u32 (*)())rc_code_to_index)(RD8(desc + 36));
                t = (u8 *)F_TXRX;
                WR8(t + 150, rate >> 16);
                WR8(t + 149, rate >> 8);
                WR8(t + 148, rate);
                WR8(t + 151, rate >> 24);
            } else {
                rate = RD32((u8 *)F_TXRX + 148);
            }
            btcoex_rx_data_ind(F_MORE, isnull, rate, F_LEN);
        }
    }
    k = F_KEY;
    if (k != (u32)-1) {
        if (((int (*)())wlan_crypto_tkip_mic_check)(wlan, node, chain, k & 0xff, F_UP, (u8 *)F_TXRX + 152) == 0)
            return -1;
    }
    etype = ieee80211_decap(wlan, chain);
    if (F_SUB & 64)
        return -1;
    /* F-220: the sender has its key (record flag 0x40) and this frame came without the Protected bit: only an
       EAPOL frame (ethertype 88 8e, as stored) addressed to this station alone passes; anything else is counted
       (wlan +0x1088, the statistics block's "unencrypted" word) and dropped before the SNAP hook and the host */
    if (!(fc1 & 0x40) && (RD16(node + 36) & 0x40) && (etype != 0x8e88 || (RD8(wh + 4) & 1))) {
        COUNT(wlan + 0x1088);
        return -1;
    }
    /* F-224: port state 1 is "EAPOL only" (associated, the key not yet installed): nothing else passes */
    if (RD8(node + 140) == 1 && etype != 0x8e88)
        return -1;
    hook = (u8 *)txrx_get_rx_snap_hook(wlan);
    if (hook == 0)
        goto deliver;
    x = RD16(hook + 12);
    y = RD16(node + 36);
    if (!(y & x))
        goto deliver;
    if (!(21 < RD16(desc + 44)))
        goto deliver;
    if (RD32(hook) == 0)
        FW_ASSERT_TRAP(0x004e2361);
    r = CMNOS_CALL(200)(RD32(desc + 40) + 14, hook + 4, 8);
    {
        LASTB_STALE("a15", r15);

        if (r == 0) {
            int (*fn)() = (int (*)())RD32(hook);

            r = fn(wlan, node, chain, etype, F_UP, r15);
            if (r == (u32)-1 || r == 28)
                return -1;
        }
    }
deliver:
    if (txrx_port_open(node, etype) == 0)
        return -1;
    return txrx_deliver_to_host(wlan, node, chain, F_UP, F_RSSI);

L51d44a:
    COUNT(wlan + 0x1078);
    return -1;
L51d4c8:
    COUNT(wlan + 0x1070);
    return -1;
L51d201:
    COUNT(wlan + 0x106c);
    return -1;
}
