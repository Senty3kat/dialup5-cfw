; DU5 hook: clear one effect slot arena when the OS installs a new effect.
; Installed at 0xC00D7B40 instead of the original MVKH.S1 0xC00E0000,A5.
; Returns to 0xC00D7B44; stock NOP 2 and compressed STW at 0xC00D7B46 remain.
; On entry: A4 = slot, A0 = new audio function, A5 low16 = 0xE930.
; The hook finishes A5, clears that slot's ctx[3] arena, performs cache maintenance,
; then returns to the stock NOP/STW.

ARENA_TABLE     .set    0xC00EE430
L1DWBINV        .set    0x01845044
L2WBINV         .set    0x01845004
L1PINV          .set    0x01845028

        .sect   ".text"
        .global arena_clear
        .align  32

arena_clear:
        ADDK    .S2     -128,B15
        STW     .D2T2   B3,*+B15(124)
        STW     .D2T2   B0,*+B15(120)
        STW     .D2T2   B1,*+B15(116)
        STW     .D2T2   B2,*+B15(112)
        STW     .D2T2   B4,*+B15(108)
        STW     .D2T2   B5,*+B15(104)
        STW     .D2T2   B6,*+B15(100)
        STW     .D2T2   B7,*+B15(96)
        STW     .D2T2   B8,*+B15(92)
        STW     .D2T2   B9,*+B15(88)
        STW     .D2T2   B10,*+B15(84)
        STW     .D2T2   B11,*+B15(80)
        STW     .D2T1   A6,*+B15(76)
        STW     .D2T1   A7,*+B15(72)
        STW     .D2T1   A8,*+B15(68)
        STW     .D2T1   A9,*+B15(64)
        STW     .D2T1   A10,*+B15(60)
        STW     .D2T1   A11,*+B15(56)
        STW     .D2T1   A12,*+B15(52)

        ; finish the original address: A5 = 0xC00EE930 (low half already loaded)
        MVKH    .S1     0xC00E0000,A5

        ; offset = slot * 12 = (slot << 2) + (slot << 3)
        MV      .L2X   A4,B6
        MVK     .S2     2,B7
        MVK     .S2     3,B8
        SHL     .S2     B6,B7,B6
        SHL     .S2     B6,B8,B7
        ADD     .L2     B6,B7,B6

        MVKL    .S2     ARENA_TABLE,B0
        MVKH    .S2     ARENA_TABLE,B0
        ADD     .L2     B0,B6,B0
        LDW     .D2T2   *B0++,B2              ; base
        LDW     .D2T2   *B0,B4                ; end

        ; slot 3 needs a larger clear span to avoid the emulator crash
        MVK     .L2     3,B10
        CMPEQ   .L2X    B10,A4,B0
      [!B0] B   .S2     skip_limit
        NOP     5
        MVK     .S2     1,B0
        SHL     .S2     B0,20,B0                ; B0 = 0x100000
        ADD     .L2     B2,B0,B4                ; end = base + 0x100000
skip_limit:
        NOP     4
        CMPLTU  .L2     B2,B4,B0
      [!B0] B   .S2     clear_done
        NOP     5

        MVK     .L2     0,B9                  ; zero word
        MV      .L2     B2,B5                 ; write pointer
clear_loop:
        CMPLTU  .L2     B5,B4,B0
      [!B0] B   .S2     clear_done
        NOP     5
        STW     .D2T2   B9,*B5++
        B       .S2     clear_loop
        NOP     5

clear_done:
        ; cache maintenance: write-back/invalidate data, invalidate I-code
        MVKL    .S2     L1DWBINV,B10
        MVKH    .S2     L1DWBINV,B10
        MVK     .L2     1,B11
        STW     .D2T2   B11,*B10
        NOP     4
flush_d1:
        LDW     .D2T2   *B10,B11
        NOP     4
        AND     .L2     B11,1,B1
       [B1] B   .S2     flush_d1
        NOP     5

        MVKL    .S2     L2WBINV,B10
        MVKH    .S2     L2WBINV,B10
        MVK     .L2     1,B11
        STW     .D2T2   B11,*B10
        NOP     4
flush_l2:
        LDW     .D2T2   *B10,B11
        NOP     4
        AND     .L2     B11,1,B1
       [B1] B   .S2     flush_l2
        NOP     5

        MVKL    .S2     L1PINV,B10
        MVKH    .S2     L1PINV,B10
        MVK     .L2     1,B11
        STW     .D2T2   B11,*B10
        NOP     4
flush_p1:
        LDW     .D2T2   *B10,B11
        NOP     4
        AND     .L2     B11,1,B1
       [B1] B   .S2     flush_p1
        NOP     5

        ; restore callee-clobbered registers used by this hook
        LDW     .D2T2   *+B15(120),B0
        LDW     .D2T2   *+B15(116),B1
        LDW     .D2T2   *+B15(112),B2
        LDW     .D2T2   *+B15(108),B4
        LDW     .D2T2   *+B15(104),B5
        LDW     .D2T2   *+B15(100),B6
        LDW     .D2T2   *+B15(96),B7
        LDW     .D2T2   *+B15(92),B8
        LDW     .D2T2   *+B15(88),B9
        LDW     .D2T2   *+B15(84),B10
        LDW     .D2T2   *+B15(80),B11
        LDW     .D2T1   *+B15(76),A6
        LDW     .D2T1   *+B15(72),A7
        LDW     .D2T1   *+B15(68),A8
        LDW     .D2T1   *+B15(64),A9
        LDW     .D2T1   *+B15(60),A10
        LDW     .D2T1   *+B15(56),A11
        LDW     .D2T1   *+B15(52),A12
        LDW     .D2T2   *+B15(124),B3
        NOP     4
        B       .S2     B3
        ADDK    .S2     128,B15
        NOP     4
