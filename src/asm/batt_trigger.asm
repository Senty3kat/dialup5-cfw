; batt_trigger.asm — таймерный триггер для РОДНОГО оверлея Low Battery.
; Подменяет геттер 0xC00DB214 (LDBU *+B14[114],A4) через B-трамплин.
; Возвращает A4 = низкий байт (<154) на BATT_ON вызовов каждые BATT_PERIOD,
; остальное время A4 = высокий байт (240). Родная машина 0xC00D7260 сама
; показывает и убирает родной оверлей с родной картинкой.
;
; НЕ трогаем стек (B15) и B14 — на ранней стадии загрузки они могут быть
; неинициализированы. B3 (return) сохраняем в фиксированную DDR-ячейку.

BATT_TICKS  .set    0xC00F2E00          ; счётчик вызовов геттера (свободная DDR, после кода)
BATT_SAVE_B3 .set   0xC00F2E04          ; сохранённый B3
BATT_PERIOD .set    104                 ; ~10 с при 10.4 Гц
BATT_ON     .set    31                  ; ~3 с
BATT_LOW    .set    0                   ; < 154 -> "батарея низкая"
BATT_HIGH   .set    240                 ; >= 154 -> "питание в норме"

        .sect   ".text"
        .global batt_trigger
batt_trigger:
        ; сохранить B3 в DDR (не в стек!)
        MVKL    .S2     BATT_SAVE_B3,B1
        MVKH    .S2     BATT_SAVE_B3,B1
        STW     .D2T2   B3,*B1

        MVKL    .S1     BATT_TICKS,A0
        MVKH    .S1     BATT_TICKS,A0
        LDW     .D1T1   *A0,A1
        NOP     4
        ADD     .L1     A1,1,A1

        MVK     .S1     (BATT_PERIOD-1),A2
        CMPLTU  .L1     A2,A1,A2
   [A2] MVK     .S1     0,A1
        STW     .D1T1   A1,*A0

        MVK     .S1     BATT_ON,A2
        CMPLTU  .L1     A1,A2,A2
   [A2] MVK     .S1     BATT_LOW,A4
   [!A2] MVK    .S1     BATT_HIGH,A4

        ; восстановить B3 и вернуться
        MVKL    .S2     BATT_SAVE_B3,B1
        MVKH    .S2     BATT_SAVE_B3,B1
        LDW     .D2T2   *B1,B3
        B       .S2     B3
        NOP     5
