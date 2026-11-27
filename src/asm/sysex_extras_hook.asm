; ============================================================
; sysex_extras_hook.asm — План A: extras через расширение 0x31
; MS-70CDR 2.10 (DialUp CFW). Стиль cl6x (.set, без макросов).
;
; ТОЧКА ВРЕЗКИ: CALLP на 0xC00AEED0 в Task_MIDI — вызов
; сток-исполнителя SysEx 0xC00AE6A4 на завершении сообщения (F7).
; Патч ОДНОГО слова: callp переадресовывается на хук (кодировка
; callp() из build_dialup4.py воспроизводит исходное слово
; 0x1FFEFC92 точно; disp от fetch-packet base — decode.c:
; o->imm = fp_addr + sv).
;
; Хук пишет extras ТОЛЬКО для 0x31 с param 11-19; иначе мимо.
; Затем хвостовым прыжком входит в сток-исполнитель 0xC00AE6A4:
; B3 (возврат в Task_MIDI) не тронут. ПРОЛОГ стока (0xC00E14C0,
; вызывается ПЕРВОЙ же инструкцией исполнителя) сохраняет
; callee-saved ПОСЛЕ хука — поэтому хуку НЕЛЬЗЯ трогать
; A10-A15, B10-B15, B2, B3 (их ещё не сохранили!).
; Рабочие регистры: A0-A8, B0.
;
; Регистры условия: только A0-A2 / B0-B2 ([A7] и т.п. — ошибка
; ассемблера "Illegal register for conditional").
;
; Формат (host -> педаль; 0x50 НЕ обязателен для extras):
;   F0 52 00 <MB> 31 <slot 0-5> <param 11-19> <lo7> <hi7> F7
;   MB = model byte из BIN/133 (0x58 на сборках MIDISTOMP/DialUp,
;        0x61 на стоковой 70CDR / в fw_dialup).
;   value = lo7 | (hi7<<7), 0..16383 -> extras 0.0..1.0.
;
; Память (mega_extras.h): арена = 0xC022D000 + 0xAC440*slot,
;   extras @ арена+0x1000: magic u32 @0 ("MEGA"), version u32 @4,
;   values[9] f32 @8, flags[9] u8 @44.
;   values[i] = арена + 0x1008 + 4*i,  flags[i] = арена + 0x102C + i.
;   magic/version пишем всегда при записи значения: иначе
;   MEGA_EXTRAS_INIT (magic != MEGA_MAGIC) затрёт values на 0.5.
;
; ЛАТЕНТНОСТИ (эмулятор моделирует E-stage точно; таблица
; opcode/tic6x-opcode-table.h): LD* пишет dst на E5, INTSP /
; MPYSP / MPY32 — на E4, ALU/MVK/MV — на E1. Зависимость
; читателя = E1 -> нужно 4 независимых такта после LD* и 3
; после INTSP/MPYSP/MPY32. MPY32 пишет ПАРУ dst:dst+1 — поэтому
; его dst нельзя совмещать с живым idx (A5)!
; ============================================================

CMD_ID_OFS     .set    208             ; B14+208: ID команды (16 = 0x31)
SLOT_OFS       .set    237             ; B14+237: slot   (50G: +245)
PARAM_OFS      .set    238             ; B14+238: param  (50G: +246)
VALUE_OFS      .set    240             ; B14+240: value, 14 бит (50G: +248)
EXEC_SYSEX     .set    0xC00AE6A4      ; сток-исполнитель (хвостовой вход)
ARENA0         .set    0xC022D000      ; арена слота 0
ARENA_STRIDE   .set    0xAC440         ; шаг арены (~705 КБ)
MAGIC_OFS      .set    0x1000          ; &extras внутри арены
VALS_OFS       .set    0x1008          ; &values[0]
FLAGS_OFS      .set    0x102C          ; &flags[0]
RECIP_16383    .set    0x38800200      ; 1.0f / 16383.0f
MEGA_MAGIC     .set    0x4D454741      ; "MEGA"

        .sect   ".text"
        .global extras_hook

        .align  32
extras_hook:
        ; ---- загрузки (результаты готовы через 4 независимых такта) ----
        LDW     .D2T1   *+B14(CMD_ID_OFS),A0    ; A0 = ID
        LDBU    .D2T1   *+B14(PARAM_OFS),A1     ; A1 = param
        LDBU    .D2T1   *+B14(SLOT_OFS),A4      ; A4 = slot
        LDHU    .D2T1   *+B14(VALUE_OFS),A5     ; A5 = value (14 бит)
        NOP     4                               ; A0/A1/A4/A5 готовы

        ; ---- A2 = (ID == 16) && (idx <= 8) && (slot <= 5) ----
        MVK     .S1     16,A2
        CMPEQ   .L1     A0,A2,A2               ; A2 = (ID == 16)
        MVK     .S1     11,A3
        SUB     .L1     A1,A3,A8               ; A8 = idx = param-11
                                               ; (param<11 -> огромный
                                               ;  unsigned -> отсев ниже)
        MVK     .S1     8,A3
        CMPGTU  .L1     A8,A3,A3               ; A3 = (idx > 8)
        XOR     .L1     A3,1,A3                ; A3 = (idx <= 8)
        AND     .L1     A2,A3,A2               ; A2 = ...
        MVK     .S1     5,A3
        CMPGTU  .L1     A4,A3,A3               ; A3 = (slot > 5)
        XOR     .L1     A3,1,A3                ; A3 = (slot <= 5)
        AND     .L1     A2,A3,A2               ; A2 = ok

        ; ---- value -> float (0..16383 -> 0..1), A5 готово с c8 ----
        INTSP   .L1     A5,A5                  ; A5 = (float)value @E4
        MVKL    .S1     RECIP_16383,A3
        MVKH    .S1     RECIP_16383,A3
        NOP     1                              ; INTSP: ещё 1 такт
        MPYSP   .M1     A5,A3,A5               ; A5 = norm @E4

        ; ---- A4 = ARENA0 + slot*ARENA_STRIDE (A4=slot ещё живо) ----
        MVKL    .S1     ARENA_STRIDE,A6
        MVKH    .S1     ARENA_STRIDE,A6
        MPY32   .M1     A4,A6,A6               ; A6:A7 = slot*stride @E4
                                               ; (A7 мусорный — парный
                                               ;  результат, idx в A8!)
        MVKL    .S1     ARENA0,A3
        MVKH    .S1     ARENA0,A3
        NOP     1                              ; MPY32: ещё 1 такт
        ADD     .L1     A3,A6,A4               ; A4 = база арены слота

        ; ---- magic + version (иначе MEGA_EXTRAS_INIT затрёт values) ----
        MV      .L1     A4,A6
        ADDK    .S1     MAGIC_OFS,A6           ; A6 = &extras
        MVKL    .S1     MEGA_MAGIC,A3
        MVKH    .S1     MEGA_MAGIC,A3
  [A2]  STW     .D1T1   A3,*A6(0)              ; magic = MEGA_MAGIC
        MVK     .S1     1,A3
  [A2]  STW     .D1T1   A3,*A6(4)              ; version = 1

        ; ---- values[idx] = norm (A5 готово) ----
        SHL     .S1     A8,2,A3                ; A3 = 4*idx
        ADD     .L1     A4,A3,A3               ; A3 = база + 4*idx
        ADDK    .S1     VALS_OFS,A3            ; A3 = &values[idx]
  [A2]  STW     .D1T1   A5,*A3(0)              ; values[idx] = norm

        ; ---- flags[idx] = 1 (адрес = база + idx, НЕ +4*idx!) ----
        ADD     .L1     A4,A8,A3               ; A3 = база + idx
        ADDK    .S1     FLAGS_OFS,A3           ; A3 = &flags[idx]
        MVK     .S1     1,A6
  [A2]  STB     .D1T1   A6,*A3(0)              ; flags[idx] = 1

        ; ---- хвост: сток-исполнитель (B3 = возврат не тронут) ----
        MVKL    .S2     EXEC_SYSEX,B0
        MVKH    .S2     EXEC_SYSEX,B0
        B       .S2     B0
        NOP     5
