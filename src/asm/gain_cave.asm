; Вариант B (финальный): пещера L2 грузит адрес MV_COEF в A9 до входа в SPLOOP.
; A9 вне SPLOOP — обычный регистр; внутри SPLOOP он перезаписывается (MVK 13816,A9),
; поэтому safely использовать как временный. LDW *A9,A8 внутри SPLOOP пишет в rotating A8.
        .sect   ".text"
        .global gain_cave
gain_cave:
        MVK     .S1     16420,A3           ; A3 = 0x01C04024 (старшие биты от delay slot MVKH)
        MVKL    .S1     0xC00F2C74,A9      ; адрес MV_COEF
        MVKH    .S1     0xC00F2C74,A9
        NOP
        NOP
        NOP
