; Faster effect scrolling with wrap. MS-50G 3.10 port of MIDISTOMP scroll.
; Left/right RELEASE (events 73/75) call stock slide step(dir).
; frame_sleep: slide's sleep(100) -> our V_FRAME ms (8 / 5 wrap / 30 bounce).
; wrap(dir): stock bump -> slide back across chain, then bump with 30 ms.
;
; DDR 0xC00F2800 (after DialUp ui_hooks).

STOCK_STEP      .set    0xC00C4C64
STOCK_SLEEP     .set    0xC00CF000
STOCK_BUMP      .set    0xC00C4DCC
CURSOR          .set    0xC009C064
FRAME_MS        .set    8
WRAP_MS         .set    5
BOUNCE_MS       .set    30
MAX_STEPS       .set    6

        .sect   ".text"
        .global frame_sleep, wrap

        .align  32
frame_sleep:
        MVKL    .S1     v_frame,A3
        MVKH    .S1     v_frame,A3
        LDW     .D1T1   *A3,A4
        MVKL    .S2     STOCK_SLEEP,B0
        MVKH    .S2     STOCK_SLEEP,B0
        B       .S2     B0
        NOP     5

        .align  32
wrap:
        ADDK    .S2     -16,B15
        STW     .D2T2   B3,*+B15(4)
        STW     .D2T1   A10,*+B15(8)
        STW     .D2T1   A11,*+B15(12)
        NEG     .L1     A4,A10
        MVK     .S1     MAX_STEPS,A11
        MVKL    .S1     v_frame,A3
        MVKH    .S1     v_frame,A3
        MVK     .S1     WRAP_MS,A0
        STW     .D1T1   A0,*A3
wrap_loop:
        MVKL    .S1     CURSOR,A3
        MVKH    .S1     CURSOR,A3
        LDB     .D1T1   *A3,A5
        LDW     .D1T1   *+A3(4),A6
        NOP     4
        MVK     .S1     6,A7
        SUB     .L1     A7,A6,A6
        MVK     .S1     5,A7
        CMPLT   .L1     0,A10,A1
  [!A1] MV      .L1     A7,A6
        CMPEQ   .L1     A5,A6,A2
        CMPEQ   .L1     0,A11,A0
        OR      .L1     A0,A2,A2
  [A2]  B       .S1     wrap_done
        NOP     5
        MV      .L1     A10,A4
        MVKL    .S2     STOCK_STEP,B0
        MVKH    .S2     STOCK_STEP,B0
        B       .S2     B0
        ADDKPC  .S2     ws1,B3,4
ws1:
        ADD     .L1     -1,A11,A11
        B       .S1     wrap_loop
        NOP     5
wrap_done:
        MVKL    .S1     v_frame,A3
        MVKH    .S1     v_frame,A3
        MVK     .S1     BOUNCE_MS,A0
        STW     .D1T1   A0,*A3
        MV      .L1     A10,A4
        MVKL    .S2     STOCK_BUMP,B0
        MVKH    .S2     STOCK_BUMP,B0
        B       .S2     B0
        ADDKPC  .S2     wb1,B3,4
wb1:
        MVKL    .S1     v_frame,A3
        MVKH    .S1     v_frame,A3
        MVK     .S1     FRAME_MS,A0
        STW     .D1T1   A0,*A3
        LDW     .D2T2   *+B15(4),B3
        LDW     .D2T1   *+B15(8),A10
        LDW     .D2T1   *+B15(12),A11
        NOP     4
        ADDK    .S2     16,B15
        B       .S2     B3
        NOP     5

        .align  32
v_frame:
        .word   FRAME_MS
