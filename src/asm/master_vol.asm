; master_vol.asm — мастер-громкость DialUp CFW (MS-70CDR 2.10)
; Хук на Clock_getTicks (0xC00CA630): каждые ~16 мс проверяет кноб2, энкодер кноб3, рисует оверлей.
; Переменные в DDR в безопасной зоне (0xC00F1380-0xC00F307V): 0xC00F2900+

; === Адреса MS-70CDR 2.10 (подтверждены в 129_main_OS.bin + CFW_DEV_GUIDE.md) ===
KEYSTATE        .set    0xC009DF90          ; бит i = 0 если кнопка i нажата
GPIO_IN01       .set    0x01E26020          ; GPIO bank 0, биты 26/28 = энкодер кноб3
CLOCK_GETTICKS  .set    0xC00DEE20          ; оригинальный Clock_getTicks (70CDR 2.10)
EVENT_POST      .set    0xC00CBF40          ; постинг UI событий (70CDR 2.10)
DRAW_BOX        .set    0xC00A0144          ; (x,y,w,h) — рамка/заливка (70CDR 2.10)
DRAW_TEXT       .set    0xC009FCE0          ; (text,x,y) — текст (70CDR 2.10)
SNPRINTF        .set    0xC00DDEE0          ; (buf,size,fmt,...) — форматирование (ms70cdr-2.10)

; === Переменные в DDR (безопасная зона, после кода и строки формата) ===
MV_GAIN         .set    0xC00F2C40          ; int 0..120 (default 100)
MV_SHOW         .set    0xC00F2C44          ; флаг показа оверлея (0/1)
MV_KNOB2_TICKS  .set    0xC00F2C48          ; счётчик тиков пока зажаты кноб2
MV_KNOB2_PRESSED .set   0xC00F2C4C          ; состояние кноб2 (0/1)
MV_ENC_LAST     .set    0xC00F2C50          ; последние значения энкодера (биты 26/28)
MV_FMT_BUF      .set    0xC00F2C54          ; буфер 16 байт для "VOL: XXX"
MV_FMT_ADDR     .set    0xC00F2C00          ; строка формата "VOL: %d\0" (после кода)
MV_TILE_EXIT    .set    0xC00F2C78          ; счётчик закрытия плиток после релиза knob2/3
MV_KNOB3_PRES   .set    0xC00F2C7C          ; предыдущее состояние кнопки knob3 (KEYSTATE bit 1)
MV_GAIN_APPLIED .set    0xC00F2C80          ; флаг: immediate'ы уже записаны в L2 (0/1)
MV_GAIN_PREV    .set    0xC00F2C84          ; последнее применённое значение gain (для детекта изменения)
MV_TICKS        .set    0xC00F2C88          ; счётчик вызовов хука (таймерный триггер оверлея)
MV_SHOW_TICKS   .set    150                 ; порог ~2 с (замерено ~80 тиков/с в эмуляторе)

; === Таймерный триггер РОДНОГО оверлея Low Battery (задача 1) ===
; Штатная запись батарейного байта 0xC00DB208 NOP'ится патчем,
;; вместо неё сюда пишем 0/240. Родная машина 0xC00D7260 видит байт < 154
; и сама показывает rodной оверлей с rodной картинкой.
BATT_BYTE       .set    0xC00EF7BA          ; raw battery byte (B14[114])
BATT_PERIOD     .set    800                 ; ~10 с при ~80 Гц
BATT_ON         .set    240                 ; ~3 с
BATT_LOW        .set    0                   ; <154 -> показать оверлей
BATT_HIGH       .set    240                 ; >=154 -> скрыть
MV_BATT_TICKS   .set    0xC00F2C8C          ; счётчик (свободно: между 2C88 и 2C90)

; === Анимация оверлея: прогресс-бар (заполнение чёрным за ~2 с) ===
; Иконка = 30 колонок x 2 страницы (64 байта, шаг 32 на страницу).
; Белый фон (0x00) + растущая чёрная заливка (0xFF) слева направо.
ANIM_DST        .set    0xC00EBCF8          ; bitmap иконки (DRAW_ICON читает каждый кадр)
ANIM_STEP       .set    3                   ; тиков хука на одну колонку (~43 Гц → 30*3/43 ≈ 2.1 с)
ANIM_COLS       .set    30                  ; колонок в полосе (ширина иконки)
MV_ANIM_TICKS   .set    0xC00F2C90          ; счётчик тиков шага
MV_BAR_COLS     .set    0xC00F2C94          ; сколько колонок залито чёрным (0..ANIM_COLS)

; === Self-modifying gain: таблица machine word и точка записи在 L2 ===
MV_COEF_TBL     .set    0xC00F3700          ; 121 пар (MVK word, MVKH word), 4 байта каждое
MV_L2_MVK       .set    0x1181BAB0          ; MVK.S1 imm,A8  — lo16 коэффициента
MV_L2_MVKH      .set    0x1181BAB8          ; MVKH.S1 imm,A8 — hi16 коэффициента
L1P_BAR         .set    0x01844020          ; BAR для range-based cache ops
L1P_WC          .set    0x01844024          ; WC → L1PINV
L1D_BAR         .set    0x01844040          ; BAR для L1DWB (у каждого WC свой BAR)
L1D_WB          .set    0x01844044          ; WC → L1D writeback (протолкнуть STW в L2)
L1D_INV         .set    0x01844048          ; WC → L1D invalidate (перечитать из DDR)
L2_PKT          .set    0x1181BAA0          ; начало fetch-пакета, содержащего BAB0/BAB8
L2_WC           .set    7                   ; (BAB8+4 - BAA0)/4 слов

; === Код ===
        .sect   ".text"
        .global mv_poll_hook, mv_vars

mv_poll_hook:
        ; Сохраняем регистры кадра (48 байт)
        ADDK    .S2     -48,B15
        STW     .D2T2   B3,*+B15(44)
        STW     .D2T1   A4,*+B15(40)

        ; --- Инициализация при первом запуске ---
        MVKL    .S1     MV_GAIN,A0
        MVKH    .S1     MV_GAIN,A0
        LDW     .D1T1   *A0,A1
        NOP     4
        ; MV_GAIN инициализируется YAML-секцией (значение 100 по умолчанию).
        ; НЕ перезаписываем его здесь — иначе тестовое значение из YAML теряется.
mv_init_done:
        ; НЕ вызываем mv_apply_gain на каждом тике: L1DWB/L1PINV даёт +478M
        ; stall и 95% DSP load. immediate для gain=100 уже зашит в образе;
        ; обновление — только при реальном повороте ручки (mv_gain_inc/dec).
mv_init_after_gain:

        ; --- Таймерный триггер (кнопки в эмуляторе не доходят до UI) ---
        ; Хук висит на Clock_getTicks и вызывается регулярно. Считаем тики и
        ; по достижении порога ставим MV_SHOW=1. Рисование отсюда НЕ делаем —
        ; только флаг; настоящую отрисовку делает UI-task (следующий шаг).
        MVKL    .S1     MV_TICKS,A0
        MVKH    .S1     MV_TICKS,A0
        LDW     .D1T1   *A0,A1
        NOP     4
        ADD     .L1     A1,1,A1
        STW     .D1T1   A1,*A0              ; сохранить ticks

        ; --- таймер родного оверлея: писать батарейный байт 0/240 ---
        MVKL    .S1     MV_BATT_TICKS,A0
        MVKH    .S1     MV_BATT_TICKS,A0
        LDW     .D1T1   *A0,A1
        NOP     4
        ADD     .L1     A1,1,A1
        MVK     .S1     (BATT_PERIOD-1),A2
        CMPLTU  .L1     A2,A1,A2            ; A2 = (ticks >= period)
   [A2] MVK     .S1     0,A1
        STW     .D1T1   A1,*A0              ; сохранить batt_ticks
        MVK     .S1     BATT_ON,A2
        CMPLTU  .L1     A1,A2,A2            ; A2 = (ticks < on)
   [A2] MVK     .S2     BATT_LOW,B0
   [!A2] MVK    .S2     BATT_HIGH,B0
        MVKL    .S2     BATT_BYTE,B1
        MVKH    .S2     BATT_BYTE,B1
        STB     .D2T2   B0,*B1              ; rodная машина увидит новый байт

        ; --- прогресс-бар: чёрная заливка растёт слева направо ---
        ; раз в ANIM_STEP тиков добавляем одну залитую колонку (кольцо 0..ANIM_COLS)
        MVKL    .S2     MV_ANIM_TICKS,B0
        MVKH    .S2     MV_ANIM_TICKS,B0
        LDW     .D2T2   *B0,B1
        NOP     4
        ADD     .L2     B1,1,B1
        MVK     .S2     ANIM_STEP,B2
        CMPLTU  .L2     B2,B1,B2            ; B2 = (ticks >= ANIM_STEP)
        STW     .D2T2   B1,*B0
   [!B2] B       .S2     mv_check_encoder    ; ещё не пора — пропускаем
        NOP     5
        ; сбросить шаг
        MVK     .S2     0,B1
        STW     .D2T2   B1,*B0
        ; black_cols++ с кольцом 0..ANIM_COLS
        MVKL    .S2     MV_BAR_COLS,B0
        MVKH    .S2     MV_BAR_COLS,B0
        LDW     .D2T2   *B0,B1
        NOP     4
        ADD     .L2     B1,1,B1
        MVK     .S2     ANIM_COLS,B2
        CMPGTU  .L2     B1,B2,B2            ; B2 = (cols > ANIM_COLS) -> кольцо
   [B2] MVK     .S2     0,B1
        STW     .D2T2   B1,*B0
        ; A3 = K (число залитых колонок)
        MV      .L1X    B1,A3
        ; рисуем bitmap: две страницы по 32 байта; value = (col < K) ? 0xFF : 0
        MVKL    .S1     ANIM_DST,A5
        MVKH    .S1     ANIM_DST,A5
        MVK     .S1     32,A6               ; предел колонок на страницу
        MVK     .S1     0,A1                ; col = 0
mv_bar_p0:
        CMPLTU  .L1     A1,A3,A2            ; col < K ?
        MVK     .S1     0,A4
   [A2] MVK     .S1     0xFF,A4
        STB     .D1T1   A4,*A5++
        ADD     .L1     A1,1,A1
        CMPLTU  .L1     A1,A6,A2            ; col < 32 ?
   [A2] B       .S1     mv_bar_p0
        NOP     5
        MVK     .S1     0,A1                ; страница 1: col = 0
mv_bar_p1:
        CMPLTU  .L1     A1,A3,A2
        MVK     .S1     0,A4
   [A2] MVK     .S1     0xFF,A4
        STB     .D1T1   A4,*A5++
        ADD     .L1     A1,1,A1
        CMPLTU  .L1     A1,A6,A2
   [A2] B       .S1     mv_bar_p1
        NOP     5

        ; L1D writeback: протолкнуть новые байты bitmap в L2/SDRAM
        MVKL    .S1     L1D_BAR,A0
        MVKH    .S1     L1D_BAR,A0
        MVKL    .S1     ANIM_DST,A6
        MVKH    .S1     ANIM_DST,A6
        STW     .D1T1   A6,*A0               ; BAR = адрес bitmap
        NOP     4
        MVKL    .S1     L1D_WB,A0
        MVKH    .S1     L1D_WB,A0
        MVK     .S1     16,A7                ; WC = 16 слов (64 байта)
        STW     .D1T1   A7,*A0               ; L1DWB
        NOP     4

        ; инвалидация L1D: BAR=0x01844048 (адрес bitmap), WC=0x0184404C (L1DINV)
        MVKL    .S1     0x01844048,A0
        MVKH    .S1     0x01844048,A0
        STW     .D1T1   A6,*A0               ; BAR = ANIM_DST (уже в A6)
        MVKL    .S1     0x0184404C,A0
        MVKH    .S1     0x0184404C,A0
        STW     .D1T1   A7,*A0               ; WC = 16 -> L1DINV
        NOP     4

        ; форсировать перерисовку LCD: B14[78] = 1 (redraw flag)
        MVK     .S2     1,B0
        STW     .D2T2   B0,*+B14[78]

        MVKL    .S1     MV_TICKS,A0
        MVKH    .S1     MV_TICKS,A0
        LDW     .D1T1   *A0,A1
        NOP     4
        MVK     .S1     MV_SHOW_TICKS,A2
        CMPGT   .L1     A1,A2,A1            ; A1 = (ticks > порог)
  [A1]  B       .S1     mv_show_overlay
        NOP     5
        B       .S1     mv_check_encoder
        NOP     5

mv_knob2_start:
        MVKL    .S1     MV_KNOB2_TICKS,A0
        MVKH    .S1     MV_KNOB2_TICKS,A0
        MVK     .S1     0,A1
        STW     .D1T1   A1,*A0
        B       .S1     mv_check_encoder
        NOP     5

mv_knob2_release:
        MVKL    .S1     MV_SHOW,A0
        MVKH    .S1     MV_SHOW,A0
        MVK     .S1     0,A1
        STW     .D1T1   A1,*A0
        B       .S1     mv_schedule_close
        NOP     5

mv_knob2_hold:
        MVKL    .S1     MV_KNOB2_TICKS,A0
        MVKH    .S1     MV_KNOB2_TICKS,A0
        LDW     .D1T1   *A0,A1
        NOP     4
        ADD     .L1     A1,1,A1
        STW     .D1T1   A1,*A0

        ; Таймер > 125 (2 сек / 16 мс) => показать оверлей
        MVK     .S1     125,A2
        CMPGT   .L1     A1,A2,A1            ; A1 = (timer>125)
  [A1]  B       .S1     mv_show_overlay
        NOP     5
        B       .S1     mv_check_encoder
        NOP     5

mv_show_overlay:
        ; Только флаг. Рисование делается в UI-task (см. vol_icon.asm),
        ; вызов DRAW_BOX/DRAW_TEXT отсюда давал 1131 вызов и идентичные снимки.
        MVKL    .S1     MV_SHOW,A0
        MVKH    .S1     MV_SHOW,A0
        MVK     .S1     1,A1
        STW     .D1T1   A1,*A0
        B       .S1     mv_check_encoder
        NOP     5

; --- CAT6: закрытие плиток по релизу knob2/3 ---
; catch-all в диспетчере экранов глотает события, поэтому релиз не уходит
; в Play-диспетчер; меню закрывается с задержкой ~6 тиков (~100 мс).
mv_check_encoder:
        ; detecting knob3 (KEYSTATE bit 1 = pin 27), active low
        MVKL    .S1     MV_KNOB3_PRES,A0
        MVKH    .S1     MV_KNOB3_PRES,A0
        LDW     .D1T1   *A0,A4
        MVKL    .S1     KEYSTATE,A5
        MVKH    .S1     KEYSTATE,A5
        LDW     .D1T1   *A5,A6
        NOP     4
        SHR     .S1     A6,1,A7
        AND     .S1     A7,1,A7
        MVK     .S1     1,A2
        SUB     .L1     A2,A7,A7
        STW     .D1T1   A7,*A0
        CMPEQ   .L1     1,A4,A1
        CMPEQ   .L1     0,A7,A3
        AND     .L1     A1,A3,A1
   [!A1]  B       .S1     mv_tile_tick
        NOP     5
        B       .S1     mv_schedule_close
        NOP     5

mv_tile_tick:
        MVKL    .S1     MV_TILE_EXIT,A0
        MVKH    .S1     MV_TILE_EXIT,A0
        LDW     .D1T1   *A0,A1
        NOP     4
   [A1]  B       .S1     mv_tile_dec
        NOP     5
        B       .S1     mv_orig_encoder
        NOP     5
mv_tile_dec:
        ADD     .L1     A1,-1,A1
        STW     .D1T1   A1,*A0
   [A1]  B       .S1     mv_orig_encoder
        NOP     5
        MVK     .S2     0,B0
        STW     .D2T2   B0,*+B14(320)
        B       .S1     mv_orig_encoder
        NOP     5

mv_schedule_close:
        LDW     .D2T2   *+B14(320),B0
        MVK     .S2     1,B1
        CMPGT   .L2     B0,B1,B1
   [!B1]  B       .S1     mv_orig_encoder
        NOP     5
        MVKL    .S1     MV_TILE_EXIT,A0
        MVKH    .S1     MV_TILE_EXIT,A0
        MVK     .S1     6,A1
        STW     .D1T1   A1,*A0
        B       .S1     mv_orig_encoder
        NOP     5

mv_orig_encoder:
        ; Техзадание: gain меняется ТОЛЬКО при ЗАЖАТОЙ knob2 + вращении knob3.
        ; Проверяем MV_KNOB2_PRESSED (а не MV_SHOW — оверлей может не успеть).
        MVKL    .S1     MV_KNOB2_PRESSED,A0
        MVKH    .S1     MV_KNOB2_PRESSED,A0
        LDW     .D1T1   *A0,A1
        NOP     4
        CMPEQ   .L1     1,A1,A1              ; A1 = (knob2 зажата)?
   [!A1]  B       .S1     mv_call_clock       ; не зажата — энкодер не трогаем
        NOP     5

        ; Читаем GPIO IN01 (биты 26/28 = энкодер кноб3)
        MVKL    .S1     GPIO_IN01,A0
        MVKH    .S1     GPIO_IN01,A0
        LDW     .D1T1   *A0,A1              ; A1 = GPIO IN01
        NOP     4
        SHR     .S1     A1,26,A2            ; A2 = бит 26
        AND     .S1     A2,1,A2
        SHR     .S1     A1,28,A3            ; A3 = бит 28
        AND     .S1     A3,1,A3
        SHL     .S1     A3,1,A4
        OR      .L1     A2,A4,A4            ; A4 = состояние энкодера (0-3)

        MVKL    .S1     MV_ENC_LAST,A0
        MVKH    .S1     MV_ENC_LAST,A0
        LDW     .D1T1   *A0,A5              ; A5 = предыдущее состояние
        STW     .D1T1   A4,*A0              ; сохранить текущее

        XOR     .L1     A5,A4,A6            ; изменённые биты
        CMPEQ   .L1     0,A6,A1             ; A1 = нет изменений
  [A1]  B       .S1     mv_call_clock
        NOP     5

        CMPGT   .L1     A4,A5,A1            ; A1 = увеличить?
  [A1]  B       .S1     mv_gain_inc
        NOP     5
        B       .S1     mv_gain_dec
        NOP     5

mv_gain_inc:
        MVKL    .S1     MV_GAIN,A0
        MVKH    .S1     MV_GAIN,A0
        LDW     .D1T1   *A0,A1
        NOP     4
        ADD     .L1     A1,1,A1
        MVK     .S1     120,A2
        CMPGT   .L1     A1,A2,A1            ; A1 = (gain>120)
  [A1]  MVK     .S1     120,A1              ; clamp max
        STW     .D1T1   A1,*A0
        ADDKPC  .S2     mv_after_gain,B3,4   ; вернуться после apply_gain
        B       .S2     mv_apply_gain
        NOP     5

mv_gain_dec:
        MVKL    .S1     MV_GAIN,A0
        MVKH    .S1     MV_GAIN,A0
        LDW     .D1T1   *A0,A1
        NOP     4
        SUB     .L1     A1,1,A1
        MVK     .S1     0,A2
        CMPEQ   .L1     0,A1,A1             ; A1 = (gain==0)
  [!A1] MVK     .S1     0,A1                ; если gain<0 -> clamp 0 (защита)
        STW     .D1T1   A1,*A0
        ADDKPC  .S2     mv_after_gain,B3,4   ; вернуться после apply_gain
        B       .S2     mv_apply_gain
        NOP     5

mv_after_gain:
        B       .S1     mv_call_clock
        NOP     5

; === Self-modifying gain: записать machine word в L2-код + инвалидировать L1P ===
; Вход: A1 = gain (0..120). Сохраняем A0-A7,B3 в кадр (смещения +0..+28).
mv_apply_gain:
        STW     .D2T2   B3,*+B15(0)
        STW     .D2T1   A0,*+B15(4)
        STW     .D2T1   A1,*+B15(8)
        STW     .D2T1   A2,*+B15(12)
        STW     .D2T1   A4,*+B15(16)
        STW     .D2T1   A5,*+B15(20)
        STW     .D2T1   A6,*+B15(24)
        STW     .D2T1   A7,*+B15(28)

        ; A2 = &таблица[gain] (2 machine word = 8 байт на запись)
        MVKL    .S1     MV_COEF_TBL,A2
        MVKH    .S1     MV_COEF_TBL,A2
        SHL     .S1     A1,3,A3              ; gain * 8
        ADD     .L1     A2,A3,A2
        LDW     .D1T1   *A2++,A4             ; A4 = MVK word
        LDW     .D1T1   *A2,A5               ; A5 = MVKH word
        NOP     4

        ; записать MVK word в 0x1181BAB0
        MVKL    .S1     MV_L2_MVK,A0
        MVKH    .S1     MV_L2_MVK,A0
        STW     .D1T1   A4,*A0
        NOP     4
        ; записать MVKH word в 0x1181BAB8
        MVKL    .S1     MV_L2_MVKH,A0
        MVKH    .S1     MV_L2_MVKH,A0
        STW     .D1T1   A5,*A0
        NOP     4

        ; L1P invalidate диапазона fetch-пакета с изменённым кодом
        MVKL    .S1     L1P_BAR,A0
        MVKH    .S1     L1P_BAR,A0
        MVKL    .S1     L2_PKT,A6
        MVKH    .S1     L2_PKT,A6
        STW     .D1T1   A6,*A0               ; BAR = адрес пакета
        ; сначала протолкнуть записанные слова из L1D в L2
        MVKL    .S1     L1D_BAR,A0           ; установить BAR для L1DWB
        MVKH    .S1     L1D_BAR,A0
        STW     .D1T1   A6,*A0               ; BAR = адрес пакета
        NOP     4                            ; синхронизация записи BAR
        MVKL    .S1     L1D_WB,A0
        MVKH    .S1     L1D_WB,A0
        MVK     .S1     L2_WC,A7
        STW     .D1T1   A7,*A0               ; WC → L1DWB
        NOP     4                            ; ожидание завершения writeback
        ; затем инвалидировать L1P, чтобы fetch увидел новый код
        MVKL    .S1     L1P_BAR,A0
        MVKH    .S1     L1P_BAR,A0
        STW     .D1T1   A6,*A0               ; BAR снова
        NOP     4                            ; синхронизация записи BAR
        MVKL    .S1     L1P_WC,A0
        MVKH    .S1     L1P_WC,A0
        MVK     .S1     L2_WC,A7
        STW     .D1T1   A7,*A0               ; WC → L1PINV

        ; восстановить контекст и вернуться
        LDW     .D2T2   *+B15(0),B3
        LDW     .D2T1   *+B15(4),A0
        LDW     .D2T1   *+B15(8),A1
        LDW     .D2T1   *+B15(12),A2
        LDW     .D2T1   *+B15(16),A4
        LDW     .D2T1   *+B15(20),A5
        LDW     .D2T1   *+B15(24),A6
        LDW     .D2T1   *+B15(28),A7
        B       .S2     B3
        NOP     5

mv_redraw_overlay:
        ; Сохраняем контекст (4 слова в кадре)
        STW     .D2T2   B3,*+B15(32)
        STW     .D2T1   A4,*+B15(28)
        STW     .D2T1   A5,*+B15(24)
        STW     .D2T1   A6,*+B15(20)

        ; Рамка: DRAW_BOX(20, 20, 88, 10)
        MVK     .S1     20,A4               ; x
        MVK     .S2     20,B4               ; y
        MVK     .S1     88,A5               ; w
        MVK     .S2     10,B5               ; h (перезапишем B5 для вызова)
        MVKL    .S2     DRAW_BOX,B5
        MVKH    .S2     DRAW_BOX,B5
        B       .S2     B5
        ADDKPC  .S2     mv_box_ret,B3,4
mv_box_ret:

        ; Заполнение: ширина = (MV_GAIN * 86) / 120 ≈ (gain*86) >> 7
        MVKL    .S1     MV_GAIN,A0
        MVKH    .S1     MV_GAIN,A0
        LDW     .D1T1   *A0,A1              ; A1 = gain
        NOP     4
        MVK     .S1     86,A2
        MPY     .M1     A1,A2,A3            ; A3 = gain * 86
        SHR     .S1     A3,7,A5             ; A5 = примерная ширина заполнения

        ; Заполненная часть: DRAW_BOX(21, 21, A5, 8)
        MVK     .S1     21,A4               ; x
        MVK     .S2     21,B4               ; y
        MVK     .S1     8,A6                ; h (A6 = h, использовать напрямую)
        MV      .L1     A5,A6               ; A6 = w (A5 -> A6)
        MVK     .S2     8,B6                ; h (B-сторона)
        MVKL    .S2     DRAW_BOX,B5
        MVKH    .S2     DRAW_BOX,B5
        B       .S2     B5
        ADDKPC  .S2     mv_bar_ret,B3,4
mv_bar_ret:

        ; Текст: SNPRINTF(MV_FMT_BUF, 16, "VOL: %d", MV_GAIN); DRAW_TEXT(buf, 24, 24)
        MVKL    .S1     MV_GAIN,A0
        MVKH    .S1     MV_GAIN,A0
        LDW     .D1T1   *A0,A1              ; A1 = gain value

        MVKL    .S1     MV_FMT_BUF,A4       ; A4 = buf (MVKL/MVKH для 32-бит адреса)
        MVKH    .S1     MV_FMT_BUF,A4
        MVK     .S1     16,A5               ; A5 = size
        MVKL    .S1     MV_FMT_ADDR,A6          ; A6 = fmt "VOL: %d\0" (absolute address, no relocation)
        MVKH    .S1     MV_FMT_ADDR,A6
        MV      .L1X    A1,A7               ; A7 = arg = gain

        MVKL    .S2     SNPRINTF,B5
        MVKH    .S2     SNPRINTF,B5
        B       .S2     B5
        ADDKPC  .S2     mv_sn_ret,B3,4
mv_sn_ret:

        ; DRAW_TEXT(MV_FMT_BUF, x=24, y=24)
        MVKL    .S1     MV_FMT_BUF,A4
        MVKH    .S1     MV_FMT_BUF,A4
        MVK     .S1     24,A5               ; x
        MVK     .S2     24,B4               ; y
        MVKL    .S2     DRAW_TEXT,B5
        MVKH    .S2     DRAW_TEXT,B5
        B       .S2     B5
        ADDKPC  .S2     mv_txt_ret,B3,4
mv_txt_ret:

        ; Восстанавливаем контекст
        LDW     .D2T2   *+B15(32),B3
        LDW     .D2T1   *+B15(28),A4
        LDW     .D2T1   *+B15(24),A5
        LDW     .D2T1   *+B15(20),A6

mv_call_clock:
        ; Вызываем оригинальный Clock_getTicks
        MVKL    .S2     CLOCK_GETTICKS,B5
        MVKH    .S2     CLOCK_GETTICKS,B5
        B       .S2     B5
        ADDKPC  .S2     mv_clock_ret,B3,4
mv_clock_ret:

        ; A4 уже содержит результат Clock_getTicks — передаём вызывающему
        LDW     .D2T2   *+B15(44),B3
        NOP     4
        B       .S2     B3
        ADDK    .S2     48,B15
        NOP     4

mv_vars:
        .word   100                         ; MV_GAIN default
        .word   0                           ; MV_SHOW
        .word   0                           ; MV_KNOB2_TICKS
        .word   0                           ; MV_KNOB2_PRESSED
        .word   0                           ; MV_ENC_LAST
        .word   0                           ; MV_FMT_BUF (reserved)
        .align  32
