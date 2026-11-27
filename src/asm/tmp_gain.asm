; マスターゲイン варианта A: загрузка коэффициента из памяти вместо констант
        .sect   ".text"
        .global mv_gain_asm

mv_gain_asm:
        MVKL    .S1     0x01C047E0,A3     ; адрес свободного PaRAM-слота (младшие 16 бит)
        MVKH    .S1     0x01C047E0,A3     ; (старшие 16 бит)
        LDW     .D1T1   *+A3(0),A8        ; загружаем коэффициент gain*base_q/100
        NOP   3
        B       .S2     B3
        NOP   5
