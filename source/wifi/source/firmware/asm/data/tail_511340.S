# tail_511340.S - the end label of the cleared area; the zeros from here to 0x515000 are the linker's gap fill (section .fwdata)
# type: extern uint8_t fw_bss_end[]; /* 0x511340: a symbol with no data of its own (tail_511340.S holds only the label); end of the cleared bss and start of the heap that runs to 0x515000 */
fw_bss_end:
