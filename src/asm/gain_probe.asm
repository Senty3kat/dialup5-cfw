        .sect   ".text"
        .global gain_probe
gain_probe:
        MVK     .S1     0x1234,A8
        NOP     4
        NOP
