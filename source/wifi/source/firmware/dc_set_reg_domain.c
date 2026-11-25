/* dc_set_reg_domain.c - FIXED C for the stock function dc_set_reg_domain: applies a regulatory domain (country) to the channel table, the Supported Channels IE and the transmit power limits (fix F-158) */
/*
 * @replaces dc_set_reg_domain 0x5268dc
 * @fix F-158 the rebuild stops at 64 channels, the records the table holds (tbl+8..tbl+0x187, 6 bytes each,
 *            the count word at tbl+0x188); stock stored every channel the iterator gave, the 65th over the
 *            count word, and dc_chan_list_build_default then wrote one list byte per channel past dc_ctx+187.
 *            A guard: the ROM's regulatory database (DataSet 2, ROM 0x4f3280) gives at most 62 channels for any
 *            domain or country (35 of table 2 and 27 of table 3, both from band record 0x01ff, domain 0x000)
 *
 * Trigger:    fixes\hints\dc_set_reg_domain.py: the stock run stores a 65th record (a 2-byte write at tbl+0x188).
 *
 * Stock:      0x5268dc (code view 0x9268dc), 821 bytes, text/unassigned_524000.S
 * What:       reg_code 0: rebuild; reg_code = cmnos 0x220 (the regulatory code, two halfword out-parameters),
 *             stored at dev+0x11c8, and dc_supported_channels_ie cleared (memset 42). Otherwise the flags of
 *             every listed channel (dc_ctx[124 + i], i < dc_ctx[188]) keep only their top 7 bits (& 0xfe00).
 *             A code other than the current one (dc_ctx_reg_code_m136+136) is set by cmnos 0x21c(code) and forces the
 *             rebuild. The current code is re-read (cmnos 0x220) into dc_ctx_reg_code_m136+136 and must equal the code
 *             (assert 0x4e83b1); printf "Reg Code: 0x%x\n"; the country string (cmnos 0x218 into a 3-byte
 *             buffer) printed "Country: %s\n" when found; WHAL +100(code, &b, &a) and cmnos 0x228 with its result.
 *             Then for each channel cmnos 0x224 returns (freq u16, flags byte, power byte) until it returns
 *             non-zero:
 *             - rebuild: the next table record gets the frequency (+8) and flags (+12), counted; a flags bit 7
 *               opens a new (first channel, count 1) pair in the Supported Channels IE (length byte
 *               dc_ctx_reg_code_m136[158] += 2, pair (length/2 - 1) at dc_ctx_supp_chan_pairs_m127 + 127; more than 20 pairs: the length is
 *               put back and pairs stop); other channels add 1 to the open pair's count;
 *             - else the table's record for the frequency (dc_freq_to_chan_index; NULL asserts 0x4e8731, another
 *               frequency 0x4e8741) gets the flags ORed in.
 *             The record's power byte (+2 of the channel) = the power; band 0: flag 0x40 set clears 0x20 (FLAW:
 *             tests one bit, clears another), phy mode 2 or 4 disables (0x200); band 1..3: mode 1 disables,
 *             modes 2/3 -> mode byte (+3) 1 (2 for band 2), 4 -> 2, 5 -> 3 (2 for band 2), others assert
 *             (0x4e8a31). Neither 0x200 nor 0x400: 0x100 (usable) set. When the word dc_ctx_reg_code_m136+128 equals the
 *             code: cmnos 0x234(code) must be non-zero (assert 0x4e8ad1) and a non-zero Country IE limit
 *             dc_country_ie_max_power(dc_country_ie, channel number) below the power byte (signed) replaces
 *             it. After the last channel: rebuild -> the table count (tbl+0x188) and dc_chan_list_build_default();
 *             cmnos 0x238(code) non-zero -> dc_ctx_reg_code_m136+92 = 1; cmnos 0x2a8(code).
 * Parameters: reg_code - the regulatory code, 0 for the default; phy_mode - WMI_PHY_MODE 1..5 (whole register).
 * Returns:    nothing.
 * Kind:       a loop over the regulatory service's channel iterator; stack out-parameters; printf; the
 *             assertion idiom.
 * Unreached:  0x9269d0..0x9269e0 the assertion on a flags byte above 255: the value is a byte load, never true
 * Unreached:  0x926a85..0x926a93 the assertion on a NULL channel record: the table pointer plus six times the drawn index must wrap to exactly minus eight
 * Unreached:  0x926b2c..0x926b41 the test and assertion that the band is 2 (phy mode 5): this path is only reached with band 2
 * Unreached:  0x926b68..0x926b7e the test and assertion that the band is 2 (phy modes 2 and 3): this path is only reached with band 2
 */
#include "fw.h"


void dc_set_reg_domain(u32 reg_code, u32 phy_mode)
{
    u8 *dev = *(u8 **)dc_ctx;
    u32 rdw;
    u8 *rd = (u8 *)&rdw;
    u8 cc[4];
    u32 chw;
    u8 *chp = (u8 *)&chw;
    int rebuild;
    u32 count = 0, off = (u32)-6, off2 = 0, ovf = 0;

    if (reg_code == 0) {
        rebuild = 1;
        reg_code = CMNOS_CALL(0x220)(rd, rd + 2);
        *(u32 *)(dev + 0x11c8) = reg_code;
        cmnos_memset(dc_supported_channels_ie, 0, 42);
    } else {
        u8 *tbl = *(u8 **)(cserv_ctx_table + 16);
        s32 n = dc_ctx[188];
        s32 i;

        rebuild = 0;
        for (i = 0; i < n; i++) {
            u8 *rec = tbl + dc_ctx[124 + i] * 6;

            *(u16 *)(rec + 12) &= 0xfe00;
        }
    }
    if (*(u32 *)(dc_ctx_reg_code_m136 + 136) != reg_code) {
        CMNOS_CALL(0x21c)(reg_code);
        rebuild = 1;
    }
    {
        u32 r = CMNOS_CALL(0x220)(rd, rd + 2);

        *(u32 *)(dc_ctx_reg_code_m136 + 136) = r;
        if (r != reg_code)
            FW_ASSERT_TRAP(0x4e83b1);
        cmnos_printf(str_reg_code, r);
    }
    cmnos_memset(cc, 0, 3);
    if (CMNOS_CALL(0x218)(*(u32 *)(dc_ctx_reg_code_m136 + 136), cc) == 0)
        cmnos_printf(str_country, cc);
    {
        register u32 r11 __asm__("a11");
        register u32 r12 __asm__("a12");
        u32 code = *(u32 *)(dc_ctx_reg_code_m136 + 136);
        int (*f)() = *(int (**)())(*(u8 **)whal_table_ptr + 100);
        u32 r = f(code, rd + 2, rd);

        __asm__ volatile("" : "=r"(r11));
        __asm__ volatile("" : "=r"(r12));
        CMNOS_CALL(0x228)(r, r11, r12);
    }
    for (;;) {
        u8 *ch;
        u32 freq, fl, x, band;

        if (CMNOS_CALL(0x224)(chp) != 0)
            break;
        freq = *(u16 *)chp;
        if (rebuild) {
            u8 *tbl;

            if (count == 64)            /* F-158: the table holds 64 records */
                break;
            off += 6;
            tbl = *(u8 **)(cserv_ctx_table + 16);
            *(u16 *)(tbl + off + 8) = freq;
            FW_ORDER();
            fl = chp[2];
            *(u16 *)(tbl + off + 12) = fl;
            FW_ORDER();
            count++;
            ch = tbl + off2 + 8;
            off2 += 6;
            if (fl & 0x80) {
                u32 k = (u8)(dc_ctx_reg_code_m136[158] + 2);
                u32 idx;

                dc_ctx_reg_code_m136[158] = k;
                FW_ORDER();
                idx = (u8)((k >> 1) - 1);
                if (idx > 19) {
                    dc_ctx_reg_code_m136[158] = k - 2;
                    ovf = 1;
                } else {
                    u32 cn = wlan_freq_to_chan(ch);

                    dc_ctx_supp_chan_pairs_m127[2 * idx + 127] = cn;
                    FW_ORDER();
                    dc_ctx_supp_chan_pairs_m127[2 * idx + 128] = 1;
                }
            } else if (!ovf) {
                u32 idx = (u8)((dc_ctx_reg_code_m136[158] >> 1) - 1);

                dc_ctx_supp_chan_pairs_m127[2 * idx + 128] += 1;
            }
        } else {
            u32 idx = dc_freq_to_chan_index(freq);
            u8 *rec = *(u8 **)(cserv_ctx_table + 16) + idx * 6;
            u32 v;

            ch = rec + 8;
            if ((u32)rec == 0xfffffff8u)
                FW_ASSERT_TRAP(0x4e8731);
            if (*(u16 *)(rec + 8) != *(u16 *)chp)
                FW_ASSERT_TRAP(0x4e8741);
            v = *(u16 *)(rec + 12);
            FW_ORDER();
            *(u16 *)(rec + 12) = v | chp[2];
        }
        FW_ORDER();
        {
            u32 pw = chp[3];

            x = *(u16 *)(ch + 4);
            FW_ORDER();
            ch[2] = pw;
            FW_ORDER();
        }
        band = x & 3;
        if (band == 0) {
            if (x & 0x40) {
                x &= 0xffdf;
                *(u16 *)(ch + 4) = x;
                FW_ORDER();
            }
            if (phy_mode == 2 || phy_mode == 4) {
                x |= 0x200;
                *(u16 *)(ch + 4) = x;
            }
        } else if (phy_mode == 1) {
            x |= 0x200;
            *(u16 *)(ch + 4) = x;
        } else if (phy_mode == 3 || phy_mode == 2) {
            ch[3] = band == 2 ? 2 : 1;
            FW_ORDER();
            x = *(u16 *)(ch + 4);
        } else if (phy_mode == 4) {
            ch[3] = 2;
            FW_ORDER();
            x = *(u16 *)(ch + 4);
        } else if (phy_mode == 5) {
            ch[3] = band == 2 ? 2 : 3;
            FW_ORDER();
            x = *(u16 *)(ch + 4);
        } else {
            FW_ASSERT_TRAP(0x4e8a31);
        }
        FW_ORDER();
        if (((x >> 9) & 3) == 0)
            *(u16 *)(ch + 4) = x | 0x100;
        FW_ORDER();
        if (*(u32 *)(dc_ctx_reg_code_m136 + 128) == reg_code) {
            s32 p;

            if (CMNOS_CALL(0x234)(reg_code) == 0)
                FW_ASSERT_TRAP(0x4e8ad1);
            p = dc_country_ie_max_power(dc_country_ie, wlan_freq_to_chan(ch));
            if (p != 0 && p < (s8)ch[2])
                ch[2] = (u8)p;
        }
    }
    if (rebuild) {
        *(u32 *)(*(u8 **)(cserv_ctx_table + 16) + 0x188) = count;
        dc_chan_list_build_default();
    }
    if (CMNOS_CALL(0x238)(*(u32 *)(dc_ctx_reg_code_m136 + 136)) != 0)
        *(u32 *)(dc_ctx_reg_code_m136 + 92) = 1;
    CMNOS_CALL(0x2a8)(*(u32 *)(dc_ctx_reg_code_m136 + 136));
}
