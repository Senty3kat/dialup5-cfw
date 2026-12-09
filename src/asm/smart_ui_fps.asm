; DialUp 5.90: часть общего хука dialup-smart-ui.
; Заменяет фиксированный FPS на режим из 0x80000302 и пропускает
; холостую перерисовку, если подпись источников экрана не изменилась.
; Подпись не поиск кадра по SPI, а компактный контроль данных UI.

        .sect   ".text"
        .global smart_ui_fps

EVENT_PEND      .set    0xC00BE680
EV_REDRAW       .set    0x40
UIMODE          .set    0xC00F2A04
UIHASH          .set    0xC00F2A08
SAVEDB3         .set    0xC00F2A0C
BLINKFLAGS      .set    0x80000300
PATCH_DATA      .set    0xC009BF58
SLOT_TABLE      .set    0xC00EE748
KEYSTATE        .set    0xC009DF90
KNOBPG          .set    0xC009D398

smart_ui_fps:
        ADDK    .S2     -48,B15
        STW     .D2T2   B3,*+B15(0)
        STW     .D2T1   A4,*+B15(4)
        STW     .D2T2   B0,*+B15(8)
        STW     .D2T2   B1,*+B15(12)
        STW     .D2T1   A3,*+B15(16)
        STW     .D2T1   A6,*+B15(20)
        STW     .D2T1   A7,*+B15(24)
        STW     .D2T2   B4,*+B15(28)
        STW     .D2T2   B5,*+B15(32)
        MVKL    .S2     SAVEDB3,B4
        MVKH    .S2     SAVEDB3,B4
        STW     .D2T2   B3,*B4

        LDW     .D2T2   *+B14(320),B0
        NOP     4
        STW     .D2T2   B0,*+B15(36)

        ; Во время моргания оставляем быстрый тик, чтобы счётчики шли.
        MVK     .S2     43,B6
        MVKL    .S2     BLINKFLAGS,B4
        MVKH    .S2     BLINKFLAGS,B4
        LDBU    .D2T2   *B4,B0
        LDBU    .D2T2   *+B4(1),B1
        NOP     4
        OR      .L2     B0,B1,B0
       [B0]    B       .S2     call_pend
        NOP     5

        MVKL    .S2     UIMODE,B4
        MVKH    .S2     UIMODE,B4
        LDBU    .D2T2   *B4,B0
        NOP     4
        CMPEQ   .L2     1,B0,B1
       [!B1]   B       .S2     chk_mode2
        NOP     5
        MVK     .S2     86,B6
        B       .S2     call_pend
        NOP     5
chk_mode2:
        CMPEQ   .L2     2,B0,B1
       [!B1]   B       .S2     chk_mode3
        NOP     5
        MVK     .S2     129,B6
        B       .S2     call_pend
        NOP     5
chk_mode3:
        CMPEQ   .L2     3,B0,B1
       [!B1]   B       .S2     call_pend
        NOP     5
        MVK     .S2     344,B6

call_pend:
        MVKL    .S2     EVENT_PEND,B5
        MVKH    .S2     EVENT_PEND,B5
        B       .S2     B5
        ADDKPC  .S2     ui_ret,B3,4
ui_ret:
        STW     .D2T1   A4,*+B15(40)

        ; Сервис моргания из старого fps_pend.
        MVKL    .S1     BLINKFLAGS,A0
        MVKH    .S1     BLINKFLAGS,A0
        LDBU    .D1T1   *A0,A2
        LDBU    .D1T1   *+A0(1),A3
        NOP     4
       [!A2]   B       .S1     ui_check_lcd
        NOP     5
        SUB     .L1     A2,1,A2
        STB     .D1T1   A2,*A0
        AND     .L1     A2,1,A4
        MVKL    .S2     0xC00CD3B4,B1
        MVKH    .S2     0xC00CD3B4,B1
        B       .S2     B1
        ADDKPC  .S2     ui_check_lcd,B3,4
ui_check_lcd:
        MVKL    .S1     BLINKFLAGS,A0
        MVKH    .S1     BLINKFLAGS,A0
        LDBU    .D1T1   *+A0(1),A1
        NOP     4
       [!A1]   B       .S1     ui_eval
        NOP     5
        SUB     .L1     A1,1,A1
        STB     .D1T1   A1,*+A0(1)
        AND     .L1     A1,1,A4
        MVKL    .S2     0xC00CD3E0,B1
        MVKH    .S2     0xC00CD3E0,B1
        B       .S2     B1
        ADDKPC  .S2     ui_eval,B3,4
ui_eval:
        LDW     .D2T2   *+B15(36),B0
        LDW     .D2T1   *+B15(40),A4
        NOP     4
        MV      .L1     A4,A1
       [B0]    B       .S2     ui_done
        NOP     5
        MV      .L2X    A4,B0
       [B0]    B       .S2     ui_done
        NOP     5

        ; Таймаут без событий: сравнить подпись источников экрана.
        MVK     .S1     1,A6
        MVKL    .S1     PATCH_DATA,A4
        MVKH    .S1     PATCH_DATA,A4
        MVK     .S1     66,A5
        CALLP   .S2     hash_range,B3
        MVKL    .S1     SLOT_TABLE,A4
        MVKH    .S1     SLOT_TABLE,A4
        MVK     .S1     20,A5
        CALLP   .S2     hash_range,B3
        MVKL    .S1     KEYSTATE,A4
        MVKH    .S1     KEYSTATE,A4
        MVK     .S1     1,A5
        CALLP   .S2     hash_range,B3
        MVKL    .S1     KNOBPG,A4
        MVKH    .S1     KNOBPG,A4
        MVK     .S1     1,A5
        CALLP   .S2     hash_range,B3
        MV      .L1X    B14,A4
        ADDK    .S1     320,A4
        MVK     .S1     8,A5
        CALLP   .S2     hash_range,B3

        MVKL    .S2     UIHASH,B4
        MVKH    .S2     UIHASH,B4
        LDW     .D2T2   *B4,B1
        NOP     4
        CMPEQ   .L1X    A6,B1,A0
        STW     .D2T1   A6,*B4
       [A0]    MVK     .S1     0,A4
       [!A0]   MVK     .S1     EV_REDRAW,A4

ui_done:
        MVKL    .S2     SAVEDB3,B4
        MVKH    .S2     SAVEDB3,B4
        LDW     .D2T2   *B4,B3
        LDW     .D2T2   *+B15(8),B0
        LDW     .D2T2   *+B15(12),B1
        LDW     .D2T1   *+B15(16),A3
        LDW     .D2T1   *+B15(20),A6
        LDW     .D2T1   *+B15(24),A7
        LDW     .D2T2   *+B15(28),B4
        LDW     .D2T2   *+B15(32),B5
        NOP     4
        ADDK    .S2     48,B15
        BNOP    .S2     B3,5
; A4 = начало, A5 = число слов, A6 = подпись на входе и выходе.
hash_range:
        MV      .L2X    A5,B0
hloop:
        LDW     .D1T1   *A4++,A7
        NOP     4
        SHL     .S1     A6,4,A5
        NOP     1
        ADD     .L1     A5,A6,A6
        ADD     .L1     A6,A7,A6
        SUB     .L2     B0,1,B0
        [B0]    B       .S2     hloop
        NOP     5
        BNOP    .S2     B3,5

