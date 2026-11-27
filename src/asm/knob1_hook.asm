; DialUp CFW: Перехват нажатия левой крутилки (Knob 1 press / Event 34)
; Адрес хука: 0xC00AC938
; 0x80000304 - счетчик нажатий KNOB1_PRESS_COUNT (uint32)
; 0x80000308 - флаг события KNOB1_TRIGGER (uint32)
; 0x8000030C - режим KNOB1_MODE (0 = штатный + счетчик, 1 = чистый перехват)

        .text
        .global knob1_press
knob1_press:
        STW     .D2T2   B3,*B15--(16)
        STW     .D2T1   A0,*+B15(4)
        STW     .D2T1   A1,*+B15(8)
        STW     .D2T1   A2,*+B15(12)

        ; --- Еслиwei открыт НЕ Play-экран (B14[80]/MODE != 0), нажатие ручки
        ;     закрывает меню так, будто выбран EXIT: STW 0,*+B14(320); A10=1.
        ;     ВАЖНО (из разбора Opus): «текущий экран» = B14[80] (смещение 320),
        ;     а НЕ B14[88] (352). 0=Play, 1=Edit, >1=другие экраны/меню. ---
        LDW     .D2T2   *+B14(320),B0       ; MODE / screen id (B14[80])
        NOP     4
     [!B0] B     .S2     knob_normal         ; MODE == 0 (Play) -> обычное действие
        NOP     5
        MVK     .L2     0,B0
        STW     .D2T2   B0,*+B14(320)       ; MODE = 0 -> закрыть меню (как EXIT)
        MVK     .S1     1,A0
        MV      .L1     A0,A10              ; handled = 1
        B       .S2     knob_close_return
        NOP     5

knob_normal:
        ; 1. Инкремент счетчика нажатий и установка триггера
        MVKL    .S1     0x80000304,A0
        MVKH    .S1     0x80000304,A0
        LDW     .D1T1   *A0,A1
        NOP     4
        ADD     .L1     1,A1,A1
        STW     .D1T1   A1,*A0          ; KNOB1_PRESS_COUNT++

        MVK     .S1     1,A2
        STW     .D1T1   A2,*+A0(4)      ; KNOB1_TRIGGER = 1

        ; 2. Быстрое мигание светодиодом (2 такта = 32 мс) как тактильный отклик
        MVKL    .S1     0x80000300,A1
        MVKH    .S1     0x80000300,A1
        MVK     .S1     2,A2
        STB     .D1T1   A2,*A1          ; LED_BLINK = 2

        ; 3. Проверка режима перехвата
        LDW     .D1T1   *+A0(8),A2      ; A2 = KNOB1_MODE
        NOP     4
  [A2]  B       .S1     custom_exit     ; если mode == 1, чистый перехват

        ; mode == 0: восстанавливаем регистры и исполняем штатный код
        LDW     .D2T1   *+B15(12),A2
        LDW     .D2T1   *+B15(8),A1
        LDW     .D2T1   *+B15(4),A0
        LDW     .D2T2   *++B15(16),B3
        MVK     .L1     1,A0
        MV      .L1     A0,A10
        NOP     3
        B       .S2     B3
        NOP     5

custom_exit:
        LDW     .D2T1   *+B15(12),A2
        LDW     .D2T1   *+B15(8),A1
        LDW     .D2T1   *+B15(4),A0
        LDW     .D2T2   *++B15(16),B3
        MVK     .L1     0,A0
        MV      .L1     A0,A10
        NOP     3
        B       .S2     B3              ; возврат с подавлением штатного действия
        NOP     5

knob_close_return:
        ; восстановить регистры, НО сохранить A10=1 (handled) из ветки закрытия
        LDW     .D2T1   *+B15(12),A2
        LDW     .D2T1   *+B15(8),A1
        LDW     .D2T1   *+B15(4),A0
        LDW     .D2T2   *++B15(16),B3
        NOP     3
        B       .S2     B3
        NOP     5
