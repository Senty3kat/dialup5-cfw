; Combined UI hook, audio side: classify the audio-block period from TSCL
; and publish a dynamic UI mode for the fps hook. The original context
; calculation at 0x1181BF50 is restored exactly.

        .sect   ".text"
        .global smart_ui_audio

LASTTS      .set    0xC00F2A00      ; last TSCL at slot 0
UIMODE      .set    0xC10F4C04      ; mode byte read by the fps hook
CTX_BASE    .set    0x11F03000
CTX_STEP    .set    212

smart_ui_audio:
        ADDK    .S2     -32,B15
        STW     .D2T2   B0,*+B15(0)
        STW     .D2T2   B3,*+B15(4)
        STW     .D2T2   B5,*+B15(8)
        STW     .D2T1   A5,*+B15(12)
        STW     .D2T1   A0,*+B15(16)
        STW     .D2T1   A1,*+B15(20)
        STW     .D2T1   A6,*+B15(24)
        STW     .D2T1   A7,*+B15(28)

        MV      .L1     A4,A5              ; slot 0..5
        CMPLTU  .L2     A5,1,B1
   [!B1] B       .S2     do_ctx              ; not a block boundary
        NOP     5

        MVC     .S2     TSCL,B1
        MVKL    .S2     LASTTS,B0
        MVKH    .S2     LASTTS,B0
        LDW     .D2T2   *B0,B2
        NOP     4
        SUB     .L2     B1,B2,B2           ; period since last boundary
        STW     .D2T2   B1,*B0

        ; Modes: 0 = 43 ms, 1 = 86 ms, 2 = 129 ms, 3 = 344 ms.
        MVK     .S2     3,B6
        MVKL    .S2     85000,B0
        MVKH    .S2     85000,B0
        CMPGTU  .L2     B2,B0,B0
   [!B0] B       .S2     chk76
        NOP     5
        B       .S2     write_mode
        NOP     5
chk76:
        MVK     .S2     2,B6
        MVKL    .S2     76000,B0
        MVKH    .S2     76000,B0
        CMPGTU  .L2     B2,B0,B0
   [!B0] B       .S2     chk68
        NOP     5
        B       .S2     write_mode
        NOP     5
chk68:
        MVK     .S2     1,B6
        MVKL    .S2     68000,B0
        MVKH    .S2     68000,B0
        CMPGTU  .L2     B2,B0,B0
   [!B0] MVK    .S2     0,B6

write_mode:
        MVKL    .S2     UIMODE,B0
        MVKH    .S2     UIMODE,B0
        STB     .D2T2   B6,*B0

do_ctx:
        MVK     .S1     CTX_STEP,A0
        MPYLI   .M1     A0,A5,A7:A6
        MVKL    .S2     CTX_BASE,B0
        MVKH    .S2     CTX_BASE,B0
        NOP     2
        ADD     .L1X    A6,B0,A4
        LDW     .D2T2   *+B15(0),B0
        LDW     .D2T2   *+B15(4),B3
        LDW     .D2T2   *+B15(8),B5
        LDW     .D2T1   *+B15(12),A5
        LDW     .D2T1   *+B15(16),A0
        LDW     .D2T1   *+B15(20),A1
        LDW     .D2T1   *+B15(24),A6
        LDW     .D2T1   *+B15(28),A7
        NOP     4
        ADDK    .S2     32,B15
        BNOP    .S2     B3,5
