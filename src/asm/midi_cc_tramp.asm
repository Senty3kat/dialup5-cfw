; Trampoline at 0xC00AF408 -> cc_handler 0xC00F2E00.
        .sect   ".text"
        .global trampoline
        .align  32
trampoline:
        MVKL    .S2     0xC00F2E00,B0
        MVKH    .S2     0xC00F2E00,B0
        B       .S2     B0
        NOP     5
