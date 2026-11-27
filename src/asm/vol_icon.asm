; vol_icon.asm — оверлей мастер-громкости через штатный draw-конвейер UI-task.
; Идея: системная иконка батареи рисуется из UI-task циклом 0xC00DC424..0xC00DC470.
; Он берёт адрес обработчика из таблицы 0xC00EE930 (6 слотов, все = 0xC00E0780),
; сравнивает с 0xC00E0784 ("нет иконки") и при的差异 вызывает 0xC00C8E6C + B.S2X.
; Подменяем слот 0 на vol_icon — он выполняется в том же UI-task контексте,
; где DRAW_BOX/DRAW_TEXT реально попадают на LCD (в отличие от таймерного хука).

MV_SHOW         .set    0xC00F2C44
MV_GAIN         .set    0xC00F2C40
MV_FMT_BUF      .set    0xC00F2C54
MV_FMT_ADDR     .set    0xC00F2C00

DRAW_BOX        .set    0xC00A0144          ; (0, x0, y0, x1, y1, 1) — как в cat6
DRAW_TEXT       .set    0xC009FCE0          ; (0, text, x, y)
SNPRINTF        .set    0xC00DDEE0

        .sect   ".text"
        .global vol_icon

; Вызывается как B.S2X A10 из 0xC00DC464 (B3 = адрес возврата 0xC00DC468).
; Сохраняем B3 и A4-A8 в кадр (240 байт свободны в UI-task стеке).
vol_icon:
        ADDK    .S2     -32,B15
        STW     .D2T2   B3,*+B15(28)
        STW     .D2T1   A4,*+B15(24)
        STW     .D2T1   A5,*+B15(20)
        STW     .D2T1   A6,*+B15(16)
        STW     .D2T1   A7,*+B15(12)
        STW     .D2T1   A8,*+B15(8)
        STW     .D2T1   A12,*+B15(4)        ; счётчик цикла иконок — DRAW портит его

        ; if (MV_SHOW == 0) return
        MVKL    .S1     MV_SHOW,A0
        MVKH    .S1     MV_SHOW,A0
        LDW     .D1T1   *A0,A1
        NOP     4
        CMPEQ   .L1     0,A1,A1
   [A1] B       .S1     vi_ret
        NOP     5

        ; Рамка: BOX(0, 20, 20, 108, 30, 1) — правильная сигнатура (cat6)
        MVK     .S1     0,A4
        MVK     .S2     20,B4
        MVK     .S1     20,A6
        MVK     .S2     108,B6
        MVK     .S1     30,A8
        MVK     .S2     1,B8
        MVKL    .S2     DRAW_BOX,B0
        MVKH    .S2     DRAW_BOX,B0
        B       .S2     B0
        ADDKPC  .S2     vi_box_ret,B3,4
vi_box_ret:

        ; Заполнение: BOX(0, 21, 21, 21+w, 29, 1), w = gain*86>>7
        MVKL    .S1     MV_GAIN,A0
        MVKH    .S1     MV_GAIN,A0
        LDW     .D1T1   *A0,A1
        NOP     4
        MVK     .S1     86,A2
        MPY     .M1     A1,A2,A3
        SHR     .S1     A3,7,A5              ; A5 = w
        MVK     .S1     21,A2               ; A2 = 21
        ADD     .L1     A5,A2,A5             ; A5 = x1
        MVK     .S1     0,A4
        MVK     .S2     21,B4
        MVK     .S1     21,A6
        MV      .L2X    A5,B6                ; x1 -> B6 (cross path)
        MVK     .S1     29,A8
        MVK     .S2     1,B8
        MVKL    .S2     DRAW_BOX,B0
        MVKH    .S2     DRAW_BOX,B0
        B       .S2     B0
        ADDKPC  .S2     vi_fill_ret,B3,4
vi_fill_ret:

        ; SNPRINTF(buf, 16, "VOL: %d", gain)
        MVKL    .S1     MV_FMT_BUF,A4
        MVKH    .S1     MV_FMT_BUF,A4
        MVK     .S1     16,A5
        MVKL    .S1     MV_FMT_ADDR,A6
        MVKH    .S1     MV_FMT_ADDR,A6
        MVKL    .S1     MV_GAIN,A7
        MVKH    .S1     MV_GAIN,A7
        LDW     .D1T1   *A7,A7
        NOP     4
        MVKL    .S2     SNPRINTF,B0
        MVKH    .S2     SNPRINTF,B0
        B       .S2     B0
        ADDKPC  .S2     vi_sn_ret,B3,4
vi_sn_ret:

        ; DRAW_TEXT(0, buf, 24, 24) — A4=0, B4=text, A6=x, B6=y
        MVK     .S1     0,A4
        MVKL    .S2     MV_FMT_BUF,B4
        MVKH    .S2     MV_FMT_BUF,B4
        MVK     .S1     24,A6
        MVK     .S2     24,B6
        MVKL    .S2     DRAW_TEXT,B0
        MVKH    .S2     DRAW_TEXT,B0
        B       .S2     B0
        ADDKPC  .S2     vi_txt_ret,B3,4
vi_txt_ret:

vi_ret:
        LDW     .D2T2   *+B15(28),B3
        LDW     .D2T1   *+B15(24),A4
        LDW     .D2T1   *+B15(20),A5
        LDW     .D2T1   *+B15(16),A6
        LDW     .D2T1   *+B15(12),A7
        LDW     .D2T1   *+B15(8),A8
        LDW     .D2T1   *+B15(4),A12
        B       .S2     B3
        ADDK    .S2     32,B15
        NOP     4
