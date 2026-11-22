/* busybox_udhcp_get_option.S: the replacement udhcp_get_option for the firmware's busybox (1.18.5), with the option length checks of CVE-2018-20679 and CVE-2019-5747; build_patches.py assembles it and writes its code over the stock function */
/*
 * uint8_t *udhcp_get_option(struct dhcp_packet *packet, int code), Thumb code for the ARM926EJ-S.
 * r0 = packet, r1 = code. Returns a pointer to the option's data, or 0.
 *
 * The packet's options field starts at 0xf0 and is 388 bytes long (308 plus the 80 bytes of slack this busybox was
 * configured with); the file field is at 0x6c (128 bytes), the sname field at 0x2c (64 bytes). Option 0x34 (overload)
 * says whether the file and sname fields hold more options; they are scanned after the options field, file first.
 *
 * Every option's length is checked against the bytes left before it is read or skipped. A found option of length 0
 * gives 0. The options read as 4-byte values (1 subnet mask, 0x33 lease time, 0x36 server id) give 0 unless their
 * length is 4. A malformed field calls bb_error_msg("bad packet, malformed option field") and gives 0.
 *
 * r4 holds the overload bits (1 = file, 2 = sname) and the fields already scanned (0x10 = file, 0x20 = sname);
 * r2 is the number of bytes left in the field being scanned, r3 the current byte.
 *
 * The literal "msg" is the address of the message string in the stock busybox. The two half-words at call_err are a
 * placeholder: build_patches.py replaces them with a BL to bb_error_msg once the code's final address is known, and
 * reads the placeholder's offset from the last word (call_err_offset), which it then drops.
 */
.syntax unified
.arch armv5te
.thumb
.text
start:
    push {r4, r5, r6, r7, lr}
    adds r7, r0, #0
    movs r4, #0
    adds r3, r0, #0
    adds r3, #0xf0
    movs r2, #0xc2
    lsls r2, r2, #1
loop:
    cmp r2, #0
    ble bad
    ldrb r5, [r3]
    cmp r5, #0
    bne notpad
    adds r3, #1
    subs r2, #1
    b loop
notpad:
    cmp r5, #0xff
    beq end
    cmp r2, #2
    blt bad
    ldrb r6, [r3, #1]
    subs r2, #2
    subs r2, r2, r6
    bmi bad
    cmp r5, r1
    beq found
    cmp r5, #0x34
    bne next
    ldrb r0, [r3, #2]
    lsls r0, r0, #30
    lsrs r0, r0, #30
    orrs r4, r0
next:
    adds r3, #2
    adds r3, r3, r6
    b loop
end:
    movs r0, #0x11
    ands r0, r4
    cmp r0, #1
    bne sname
    adds r4, #0x10
    adds r3, r7, #0
    adds r3, #0x6c
    movs r2, #0x80
    b loop
sname:
    movs r0, #0x22
    ands r0, r4
    cmp r0, #2
    bne none
    adds r4, #0x20
    adds r3, r7, #0
    adds r3, #0x2c
    movs r2, #0x40
    b loop
bad:
    ldr r0, msg
call_err:
    .hword 0xf000, 0xf800
none:
    movs r0, #0
    pop {r4, r5, r6, r7, pc}
found:
    cmp r6, #0
    beq none
    cmp r5, #1
    beq four
    cmp r5, #0x33
    beq four
    cmp r5, #0x36
    bne ok
four:
    cmp r6, #4
    bne none
ok:
    adds r0, r3, #2
    pop {r4, r5, r6, r7, pc}
    .balign 4
msg:
    .word 0x6b384
call_err_offset:
    .word call_err - start
