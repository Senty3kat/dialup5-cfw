        .sect   ".text"
        .global gain_patch
gain_patch:
        MVKL    .S1     0xC00F2C74,A9      ; адрес MV_COEF в отдельный регистр
        MVKH    .S1     0xC00F2C74,A9
        LDW     .D1T1   *A9,A8             ; коэффициент в A8 (с опережением итерации)
        NOP
