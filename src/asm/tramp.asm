; Far jump from DDR 0xC00C8050 (16 zero bytes after bnop b3,5 at 0xC00C804C,
; the last four words of a plain fetch packet) to poll_hook at 0xC00F2000.
        .sect   ".text"
        .global tramp
tramp:
        MVKL    .S2     0xC00F2000,B0
        MVKH    .S2     0xC00F2000,B0
        B       .S2     B0
        NOP     5
