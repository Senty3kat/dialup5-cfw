; DialUp CFW UI — poll + full SysEx dump (Wireshark) + boot-left reset.
; DISPLAY RATE = stock BATTERY TYPE renamed.
;
; Hook: Task_SwitchNrmlSpdRead's callp Clock_getTicks (0xC00CA630).
; MIDI_SEND 0xC00AD850(A4=buf, B4=len). Gated: T0 + 20 redraws + 10 s.
;
; Dump envelope (20 B), ALL data bytes 7-bit (0x00-0x7F):
;   F0 52 00 58 7F 7E TT SS  a0..a4  b0..b4  3C F7
;   TT type, SS seq, a/b = two 32-bit words as 5x7-bit chunks.
; Each 500 ms send types 0..11 (init dump for emulator).
;
;   0 ticks, seq-counter
;   1 KMASK 0xC009DED0, KEYSTATE 0xC009DF90
;   2 IN01 0x01E26020, IN23 0x01E26048
;   3 params[0], params[1]   (patch words, slot under cursor)
;   4 params[2], params[3]
;   5 slot-under-cursor, CUR_PATCH B14+332
;   6 PLLM 0x01C11110, PREDIV 0x01C11114
;   7 PLLCTL 0x01C11100, POSTDIV 0x01C11128
;   8 MDCTL0 0x01C10A00, MDCTL4 0x01C10A10
;   9 TSCL, Timer64P1 TIM12 0x01C21010
;  10 SYSCFG 0x01C14000, CFGCHIP3 0x01C14124
;  11 GPIO OUT23 0x01E26038, DIR23 0x01E26044
;  12 params[4], params[5]   (page1 knob1/2)
;  13 params[6], params[7]   (page1 knob3 / page2 knob1)
;  14 params[8], params[9]   (page2 knob2/3)
;
; Params (MIDISTOMP model, MS-50G 3.10 addresses):
;   cursor = *(int8*)0xC009C064              (5 = effect 1)
;   slot   = *(int32*)(0xC00EEEB0 + 24*cursor)
;   patch  = 0xC009BF58 + 44*slot            (11 words, word 0 = on/off)
;   zdl    = *(int32*)(0x11F03000 + 212*slot + 4)   ctx[1] floats (not dumped)

BASE            .set    0xC00F2000
VARS            .set    0xC00F28C0          ; build asserts

CLOCK_GETTICKS  .set    0xC00DF360
MIDI_SEND       .set    0xC00AD850
EVENT_POST      .set    0xC00CC680
FACT_RESET      .set    0xC00B9D44
REC51_SAVE      .set    0xC00B86D0
KEYSTATE        .set    0xC009DF90
GET_BATT        .set    0xC00B9CA4
KMASK           .set    0xC009DED0
KNOBPG          .set    0xC009D398
IN01            .set    0x01E26020
IN23            .set    0x01E26048
CURSOR          .set    0xC009C064          ; signed byte, view 0
CURSOR_SLOT     .set    0xC00EEEB0          ; word[24*cursor] -> slot (50G)
SLOT_STATE      .set    0x11F03000          ; 212 B/slot, +4 = zdl ctx[1]
PATCH_DATA      .set    0xC009BF58          ; 44 B/slot, 11 words
STATE31         .set    0xC009C1A0          ; 44 B/slot; B4=2 knob1, B4=3 knob2
ADC_BASE        .set    0x01E10000          ; OMAP-L138 / C6748 GPADC
FB              .set    0x11816800          ; LCD framebuffer 1024 B
SCREEN          .set    0xC00EFE2C          ; screen id (B14+364)
FX_PARAM_DESC   .set    0xC00B07AC          ; (slot, param) -> desc, max at +12

        .sect   ".text"
        .global poll_hook, ui_vars

        .align  32
poll_hook:
        ADDK    .S2     -48,B15
        STW     .D2T2   B3,*+B15(44)
        STW     .D2T1   A4,*+B15(40)

        ; ---- once per boot: LEFT held -> factory reset
        MVKL    .S1     VARS,A0
        MVKH    .S1     VARS,A0
        LDW     .D1T1   *+A0(8),A1
        NOP     4
        CMPEQ   .L1     0,A1,A2
  [!A2] B       .S1     skip_boot
        NOP     5
        MVK     .S1     1,A1
        STW     .D1T1   A1,*+A0(8)
        MVKL    .S1     KEYSTATE,A0
        MVKH    .S1     KEYSTATE,A0
        LDW     .D1T1   *A0,A1
        NOP     4
        SHR     .S1     A1,4,A2
        AND     .S1     A2,1,A2
        MVK     .S1     1,A3
        SUB     .L1     A3,A2,A2
        CMPEQ   .L1     1,A2,A0
  [!A0] B       .S1     skip_boot
        NOP     5
        MVK     .S1     0,A4
        MVKL    .S2     FACT_RESET,B5
        MVKH    .S2     FACT_RESET,B5
        B       .S2     B5
        ADDKPC  .S2     br1,B3,4
br1:
        MVK     .S1     0,A4
        MVKL    .S2     REC51_SAVE,B5
        MVKH    .S2     REC51_SAVE,B5
        B       .S2     B5
        ADDKPC  .S2     br2,B3,4
br2:
skip_boot:
        ; ---- DISPLAY RATE -> REFRESH_MS
        MVKL    .S2     GET_BATT,B5
        MVKH    .S2     GET_BATT,B5
        B       .S2     B5
        ADDKPC  .S2     bg1,B3,4
bg1:
        CMPEQ   .L1     0,A4,A0
  [A0]  MVK     .S1     100,A1
  [!A0] MVK     .S1     50,A1
        MVKL    .S1     VARS,A0
        MVKH    .S1     VARS,A0
        STW     .D1T1   A1,*+A0(4)

        ; ---- Clock_getTicks + redraw
        MVKL    .S2     CLOCK_GETTICKS,B5
        MVKH    .S2     CLOCK_GETTICKS,B5
        B       .S2     B5
        ADDKPC  .S2     pt1,B3,4
pt1:
        STW     .D2T1   A4,*+B15(8)
        MVKL    .S1     VARS,A0
        MVKH    .S1     VARS,A0
        LDW     .D1T1   *A0,A1
        LDW     .D1T2   *+A0(4),B1
        MV      .L2X    A0,B4
        NOP     2
        SUB     .L1     A4,A1,A2
        CMPEQ   .L2     B1,0,B0
  [B0]  B       .S1     try_sysex
        NOP     5
        CMPGTU  .L1X    A2,B1,A0
  [!A0] B       .S1     try_sysex
        NOP     5
        STW     .D2T1   A4,*B4
        LDW     .D2T1   *+B14(676),A4
        MVK     .S2     0x40,B4
        MVKL    .S2     EVENT_POST,B5
        MVKH    .S2     EVENT_POST,B5
        B       .S2     B5
        ADDKPC  .S2     pe1,B3,4
pe1:
        LDW     .D2T1   *+B15(8),A4
        MVKL    .S1     VARS,A0
        MVKH    .S1     VARS,A0
        LDW     .D1T1   *+A0(32),A1
        NOP     4
        ADD     .L1     A1,1,A1
        STW     .D1T1   A1,*+A0(32)

        ; ---- gate: redraws>=20, now-T0>=10000, period 500
try_sysex:
        MVKL    .S1     VARS,A0
        MVKH    .S1     VARS,A0
        LDW     .D1T1   *+A0(32),A1
        NOP     4
        MVK     .S1     20,A2
        CMPGT   .L1     A1,A2,A0
  [!A0] B       .S1     ph_end
        NOP     5
        MVKL    .S1     VARS,A0
        MVKH    .S1     VARS,A0
        LDW     .D1T1   *+A0(28),A1
        NOP     4
        SUB     .L1     A4,A1,A2
        MVK     .S1     10000,A1
        CMPGT   .L1     A2,A1,A0
  [!A0] B       .S1     ph_end
        NOP     5
        MVKL    .S1     VARS,A0
        MVKH    .S1     VARS,A0
        LDW     .D1T1   *+A0(16),A1
        MVK     .S2     500,B1
        MV      .L2X    A0,B4
        NOP     2
        SUB     .L1     A4,A1,A2
        CMPGTU  .L1X    A2,B1,A0
  [!A0] B       .S1     ph_end
        NOP     5
        STW     .D2T1   A4,*+B4(16)
        LDW     .D2T1   *+B4(12),A1         ; seq
        NOP     4
        ADD     .L1     A1,1,A1
        STW     .D2T1   A1,*+B4(12)

        ; ===== type 0: ticks, seq =====
        MVK     .S1     0,A0                ; type
        LDW     .D2T1   *+B15(8),A1         ; a = ticks
        LDW     .D2T2   *+B4(12),B0         ; b = seq
        B       .S1     dump_one
        ADDKPC  .S2     d0,B3,4
d0:

        ; ===== type 1: KMASK, KEYSTATE =====
        MVK     .S1     1,A0
        MVKL    .S2     KMASK,B5
        MVKH    .S2     KMASK,B5
        LDW     .D2T1   *B5,A1
        MVKL    .S2     KEYSTATE,B5
        MVKH    .S2     KEYSTATE,B5
        LDW     .D2T2   *B5,B0
        B       .S1     dump_one
        ADDKPC  .S2     d1,B3,4
d1:

        ; ===== type 2: IN01, IN23 =====
        MVK     .S1     2,A0
        MVKL    .S2     IN01,B5
        MVKH    .S2     IN01,B5
        LDW     .D2T1   *B5,A1
        MVKL    .S2     IN23,B5
        MVKH    .S2     IN23,B5
        LDW     .D2T2   *B5,B0
        B       .S1     dump_one
        ADDKPC  .S2     d2,B3,4
d2:

        ; ===== resolve slot under cursor (view 0), stash patch base + zdl ptr =====
        ; cursor = *(int8*)CURSOR                 (0xC009C064, signed)
        ; slot   = *(int32*)(CURSOR_SLOT + 24*cursor + 4*view)  view=0
        ; patch  = PATCH_DATA + 44*slot
        ; zdl    = *(SLOT_STATE + 212*slot + 4)
        ; 24*x = (x<<4)+(x<<3);  44*x = (x<<5)+(x<<3)+(x<<2);  212*x = (x<<7)+(x<<6)+(x<<4)+(x<<2)
        MVKL    .S1     CURSOR,A0
        MVKH    .S1     CURSOR,A0
        LDB     .D1T1   *A0,A1              ; A1 = cursor
        NOP     4
        ; clamp cursor to 0..23 (table index)
        MVK     .S1     23,A2
        CMPGT   .L1     A1,A2,A2
  [A2]  MVK     .S1     23,A1
        CMPGT   .L1     0,A1,A2
  [A2]  MVK     .S1     0,A1
        SHL     .S1     A1,4,A2             ; 16*cursor
        SHL     .S1     A1,3,A3             ; 8*cursor
        ADD     .L1     A2,A3,A2            ; 24*cursor
        MVKL    .S1     CURSOR_SLOT,A0
        MVKH    .S1     CURSOR_SLOT,A0
        ADD     .L1     A0,A2,A0
        LDW     .D1T1   *A0,A3              ; A3 = slot
        NOP     4
        ; clamp slot to 0..5
        MVK     .S1     5,A2
        CMPGT   .L1     A3,A2,A2
  [A2]  MVK     .S1     5,A3
        CMPGT   .L1     0,A3,A2
  [A2]  MVK     .S1     0,A3
        MVKL    .S1     VARS,A0
        MVKH    .S1     VARS,A0
        STW     .D1T1   A1,*+A0(36)         ; VARS+36 = cursor
        STW     .D1T1   A3,*+A0(40)         ; VARS+40 = slot
        ; patch = PATCH_DATA + 44*slot
        SHL     .S1     A3,5,A2             ; 32*slot
        SHL     .S1     A3,3,A1             ; 8*slot
        ADD     .L1     A2,A1,A2            ; 40*slot
        SHL     .S1     A3,2,A1             ; 4*slot
        ADD     .L1     A2,A1,A2            ; 44*slot
        MVKL    .S1     PATCH_DATA,A0
        MVKH    .S1     PATCH_DATA,A0
        ADD     .L1     A0,A2,A1            ; patch base
        MVKL    .S1     VARS,A0
        MVKH    .S1     VARS,A0
        STW     .D1T1   A1,*+A0(44)         ; VARS+44 = patch base
        ; zdl = *(SLOT_STATE + 212*slot + 4)
        SHL     .S1     A3,7,A2             ; 128*slot
        SHL     .S1     A3,6,A1             ; 64*slot
        ADD     .L1     A2,A1,A2            ; 192*slot
        SHL     .S1     A3,4,A1             ; 16*slot
        ADD     .L1     A2,A1,A2            ; 208*slot
        SHL     .S1     A3,2,A1             ; 4*slot
        ADD     .L1     A2,A1,A2            ; 212*slot
        MVKL    .S1     SLOT_STATE,A0
        MVKH    .S1     SLOT_STATE,A0
        ADD     .L1     A0,A2,A0
        LDW     .D1T1   *+A0(4),A1          ; zdl ctx[1]
        NOP     4
        MVKL    .S1     VARS,A0
        MVKH    .S1     VARS,A0
        STW     .D1T1   A1,*+A0(48)         ; VARS+48 = zdl ptr
        ; state31 row = STATE31 + 44*slot
        LDW     .D1T1   *+A0(40),A3         ; slot
        NOP     4
        SHL     .S1     A3,5,A2
        SHL     .S1     A3,3,A1
        ADD     .L1     A2,A1,A2
        SHL     .S1     A3,2,A1
        ADD     .L1     A2,A1,A2            ; 44*slot
        MVKL    .S1     STATE31,A0
        MVKH    .S1     STATE31,A0
        ADD     .L1     A0,A2,A1
        MVKL    .S1     VARS,A0
        MVKH    .S1     VARS,A0
        STW     .D1T1   A1,*+A0(52)         ; VARS+52 = state31 row

        ; ===== type 3: zdl[0], zdl[1] (floats, slot under cursor) =====
        MVK     .S1     3,A0
        MVKL    .S1     VARS,A2
        MVKH    .S1     VARS,A2
        LDW     .D1T1   *+A2(48),A2         ; zdl ptr
        NOP     4
        LDW     .D1T1   *A2,A1              ; word 0 (on/off)
        LDW     .D1T2   *+A2[1],B0          ; word 1
        B       .S1     dump_one
        ADDKPC  .S2     d3,B3,4
d3:

        ; ===== type 4: zdl[2], zdl[3] =====
        MVK     .S1     4,A0
        MVKL    .S1     VARS,A2
        MVKH    .S1     VARS,A2
        LDW     .D1T1   *+A2(48),A2
        NOP     4
        LDW     .D1T1   *+A2[2],A1
        LDW     .D1T2   *+A2[3],B0
        B       .S1     dump_one
        ADDKPC  .S2     d4,B3,4
d4:

        ; ===== type 5: screen id, cursor =====
        MVK     .S1     5,A0
        MVKL    .S2     SCREEN,B5
        MVKH    .S2     SCREEN,B5
        LDW     .D2T1   *B5,A1
        MVKL    .S1     VARS,A2
        MVKH    .S1     VARS,A2
        LDW     .D1T2   *+A2(36),B0         ; cursor
        B       .S1     dump_one
        ADDKPC  .S2     d5,B3,4
d5:

        ; ===== type 6: PLL0.PLLM, PLL0.PREDIV =====
        MVK     .S1     6,A0
        MVKL    .S2     0x01C11110,B5
        MVKH    .S2     0x01C11110,B5
        LDW     .D2T1   *B5,A1
        MVKL    .S2     0x01C11114,B5
        MVKH    .S2     0x01C11114,B5
        LDW     .D2T2   *B5,B0
        B       .S1     dump_one
        ADDKPC  .S2     d6,B3,4
d6:

        ; ===== type 7: PLL0.PLLCTL, PLL0.POSTDIV =====
        MVK     .S1     7,A0
        MVKL    .S2     0x01C11100,B5
        MVKH    .S2     0x01C11100,B5
        LDW     .D2T1   *B5,A1
        MVKL    .S2     0x01C11128,B5
        MVKH    .S2     0x01C11128,B5
        LDW     .D2T2   *B5,B0
        B       .S1     dump_one
        ADDKPC  .S2     d7,B3,4
d7:

        ; ===== type 8: PSC MDCTL0 (EDMA), MDCTL4 (SPI0) =====
        MVK     .S1     8,A0
        MVKL    .S2     0x01C10A00,B5
        MVKH    .S2     0x01C10A00,B5
        LDW     .D2T1   *B5,A1
        MVKL    .S2     0x01C10A10,B5
        MVKH    .S2     0x01C10A10,B5
        LDW     .D2T2   *B5,B0
        B       .S1     dump_one
        ADDKPC  .S2     d8,B3,4
d8:

        ; ===== type 9: TSCL, Timer64P1 TIM12 =====
        MVK     .S1     9,A0
        MVC     .S2     TSCL,B0
        MV      .L1X    B0,A1
        MVK     .L2     0,B0
        MVKL    .S2     0x01C21010,B5
        MVKH    .S2     0x01C21010,B5
        LDW     .D2T2   *B5,B0
        B       .S1     dump_one
        ADDKPC  .S2     d9,B3,4
d9:

        ; ===== type 10: SYSCFG 0x01C14000, CFGCHIP3 0x01C14124 =====
        MVK     .S1     10,A0
        MVKL    .S2     0x01C14000,B5
        MVKH    .S2     0x01C14000,B5
        LDW     .D2T1   *B5,A1
        MVKL    .S2     0x01C14124,B5
        MVKH    .S2     0x01C14124,B5
        LDW     .D2T2   *B5,B0
        B       .S1     dump_one
        ADDKPC  .S2     d10,B3,4
d10:

        ; ===== type 11: GPIO OUT23 0x01E26038, DIR23 0x01E26044 =====
        MVK     .S1     11,A0
        MVKL    .S2     0x01E26038,B5
        MVKH    .S2     0x01E26038,B5
        LDW     .D2T1   *B5,A1
        MVKL    .S2     0x01E26044,B5
        MVKH    .S2     0x01E26044,B5
        LDW     .D2T2   *B5,B0
        B       .S1     dump_one
        ADDKPC  .S2     d11,B3,4
d11:

        ; ===== type 12: state31 knob1, knob2 raw (B4=2, B4=3) =====
        MVK     .S1     12,A0
        MVKL    .S1     VARS,A2
        MVKH    .S1     VARS,A2
        LDW     .D1T1   *+A2(52),A2         ; state31 row
        NOP     4
        LDW     .D1T1   *+A2[2],A1          ; B4=2 knob1 raw
        LDW     .D1T2   *+A2[3],B0          ; B4=3 knob2 raw
        B       .S1     dump_one
        ADDKPC  .S2     d12,B3,4
d12:

        ; ===== type 13: FX_PARAM_DESC max: param 2 (knob1), param 3 (knob2) =====
        ; their ABI: param 0=on/off, knob k -> param k+1  (knob1=param2)
        MVK     .S1     13,A0
        MVKL    .S1     VARS,A2
        MVKH    .S1     VARS,A2
        LDW     .D1T1   *+A2(40),A4         ; slot
        MVK     .L2     2,B4               ; param = knob1
        MVKL    .S2     FX_PARAM_DESC,B5
        MVKH    .S2     FX_PARAM_DESC,B5
        B       .S2     B5
        ADDKPC  .S2     pd5,B3,4
pd5:
        LDW     .D1T1   *+A4(12),A1         ; max for param 2
        MVKL    .S1     VARS,A2
        MVKH    .S1     VARS,A2
        LDW     .D1T1   *+A2(40),A4         ; slot
        MVK     .L2     3,B4               ; param = knob2
        MVKL    .S2     FX_PARAM_DESC,B5
        MVKH    .S2     FX_PARAM_DESC,B5
        NOP     2
        B       .S2     B5
        ADDKPC  .S2     pd6,B3,4
pd6:
        LDW     .D1T1   *+A4(12),A3         ; max for param 3
        MV      .L2X    A3,B0
        MVK     .S1     13,A0
        B       .S1     dump_one
        ADDKPC  .S2     d13,B3,4
d13:

        ; ===== type 14: zdl[5], zdl[6] (Speed, Level floats) =====
        MVK     .S1     14,A0
        MVKL    .S1     VARS,A2
        MVKH    .S1     VARS,A2
        LDW     .D1T1   *+A2(48),A2
        NOP     4
        LDW     .D1T1   *+A2[5],A1
        LDW     .D1T2   *+A2[6],B0
        B       .S1     dump_one
        ADDKPC  .S2     d14,B3,4
d14:

        ; ===== type 15: fb_index, fb word 0 =====
        MVK     .S1     15,A0
        MVKL    .S1     VARS,A2
        MVKH    .S1     VARS,A2
        LDW     .D1T1   *+A2(56),A1         ; fb index
        NOP     4
        SHL     .S1     A1,2,A3
        MVKL    .S1     FB,A2
        MVKH    .S1     FB,A2
        ADD     .L1     A2,A3,A2
        LDW     .D1T2   *A2,B0              ; fb[idx]
        B       .S1     dump_one
        ADDKPC  .S2     d15,B3,4
d15:
        ; ===== type 16: fb_index+1, fb word 1 =====
        MVK     .S1     16,A0
        MVKL    .S1     VARS,A2
        MVKH    .S1     VARS,A2
        LDW     .D1T1   *+A2(56),A1         ; fb index
        NOP     4
        ADD     .L1     A1,1,A1
        SHL     .S1     A1,2,A3
        MVKL    .S1     FB,A2
        MVKH    .S1     FB,A2
        ADD     .L1     A2,A3,A2
        LDW     .D1T2   *A2,B0
        B       .S1     dump_one
        ADDKPC  .S2     d16,B3,4
d16:

        ; ===== type 17: fb word +2 =====
        MVK     .S1     17,A0
        MVKL    .S1     VARS,A2
        MVKH    .S1     VARS,A2
        LDW     .D1T1   *+A2(56),A1
        NOP     4
        ADD     .L1     A1,2,A1
        SHL     .S1     A1,2,A3
        MVKL    .S1     FB,A2
        MVKH    .S1     FB,A2
        ADD     .L1     A2,A3,A2
        LDW     .D1T2   *A2,B0
        B       .S1     dump_one
        ADDKPC  .S2     d17,B3,4
d17:
        ; ===== type 18: fb word +3 =====
        MVK     .S1     18,A0
        MVKL    .S1     VARS,A2
        MVKH    .S1     VARS,A2
        LDW     .D1T1   *+A2(56),A1
        NOP     4
        ADD     .L1     A1,3,A1
        SHL     .S1     A1,2,A3
        MVKL    .S1     FB,A2
        MVKH    .S1     FB,A2
        ADD     .L1     A2,A3,A2
        LDW     .D1T2   *A2,B0
        B       .S1     dump_one
        ADDKPC  .S2     d18,B3,4
d18:
        ; ===== type 19: fb word +4 =====
        MVK     .S1     19,A0
        MVKL    .S1     VARS,A2
        MVKH    .S1     VARS,A2
        LDW     .D1T1   *+A2(56),A1
        NOP     4
        ADD     .L1     A1,4,A1
        SHL     .S1     A1,2,A3
        MVKL    .S1     FB,A2
        MVKH    .S1     FB,A2
        ADD     .L1     A2,A3,A2
        LDW     .D1T2   *A2,B0
        B       .S1     dump_one
        ADDKPC  .S2     d19,B3,4
d19:
        ; ===== type 20: fb word +5 =====
        MVK     .S1     20,A0
        MVKL    .S1     VARS,A2
        MVKH    .S1     VARS,A2
        LDW     .D1T1   *+A2(56),A1
        NOP     4
        ADD     .L1     A1,5,A1
        SHL     .S1     A1,2,A3
        MVKL    .S1     FB,A2
        MVKH    .S1     FB,A2
        ADD     .L1     A2,A3,A2
        LDW     .D1T2   *A2,B0
        B       .S1     dump_one
        ADDKPC  .S2     d20,B3,4
d20:


        ; fb_index += 8 (wrap 256 words)
        MVKL    .S1     VARS,A0
        MVKH    .S1     VARS,A0
        LDW     .D1T1   *+A0(56),A1
        NOP     4
        ADD     .L1     A1,6,A1
        MVK     .S1     256,A2
        CMPGT   .L1     A1,A2,A2
  [A2]  MVK     .S1     0,A1
        STW     .D1T1   A1,*+A0(56)


        ; ===== ADC regs (battery candidate) =====
        ; TT=21 ADCPCR, ADCINPC
        MVK     .S1     21,A0
        MVKL    .S2     0x01E10004,B5
        MVKH    .S2     0x01E10004,B5
        LDW     .D2T1   *B5,A1
        MVKL    .S2     0x01E10008,B5
        MVKH    .S2     0x01E10008,B5
        LDW     .D2T2   *B5,B0
        NOP     3
        B       .S1     dump_one
        ADDKPC  .S2     d21,B3,4
d21:
        ; TT=22 ADCR0, ADCR1
        MVK     .S1     22,A0
        MVKL    .S2     0x01E10034,B5
        MVKH    .S2     0x01E10034,B5
        LDW     .D2T1   *B5,A1
        MVKL    .S2     0x01E10038,B5
        MVKH    .S2     0x01E10038,B5
        LDW     .D2T2   *B5,B0
        NOP     3
        B       .S1     dump_one
        ADDKPC  .S2     d22,B3,4
d22:
        ; TT=23 ADCR2, ADCR3
        MVK     .S1     23,A0
        MVKL    .S2     0x01E1003C,B5
        MVKH    .S2     0x01E1003C,B5
        LDW     .D2T1   *B5,A1
        MVKL    .S2     0x01E10040,B5
        MVKH    .S2     0x01E10040,B5
        LDW     .D2T2   *B5,B0
        NOP     3
        B       .S1     dump_one
        ADDKPC  .S2     d23,B3,4
d23:
        ; TT=24 ADCR4, ADCR5
        MVK     .S1     24,A0
        MVKL    .S2     0x01E10044,B5
        MVKH    .S2     0x01E10044,B5
        LDW     .D2T1   *B5,A1
        MVKL    .S2     0x01E10048,B5
        MVKH    .S2     0x01E10048,B5
        LDW     .D2T2   *B5,B0
        NOP     3
        B       .S1     dump_one
        ADDKPC  .S2     d24,B3,4
d24:
        ; TT=25 ADCR6, ADCR7
        MVK     .S1     25,A0
        MVKL    .S2     0x01E1004C,B5
        MVKH    .S2     0x01E1004C,B5
        LDW     .D2T1   *B5,A1
        MVKL    .S2     0x01E10050,B5
        MVKH    .S2     0x01E10050,B5
        LDW     .D2T2   *B5,B0
        NOP     3
        B       .S1     dump_one
        ADDKPC  .S2     d25,B3,4
d25:

        ; ===== type 26: GET_BATT() level, IN23 =====
        MVK     .S1     26,A0
        MVKL    .S2     0xC00B9CA4,B5
        MVKH    .S2     0xC00B9CA4,B5
        B       .S2     B5
        ADDKPC  .S2     gb1,B3,4
gb1:
        MV      .L1X    A4,A1              ; battery 0..4
        NOP     3
        MVKL    .S2     0x01E26048,B5
        MVKH    .S2     0x01E26048,B5
        LDW     .D2T2   *B5,B0
        NOP     3
        B       .S1     dump_one
        ADDKPC  .S2     d26,B3,4
d26:

        B       .S1     ph_end
        NOP     5

        ; ---- dump_one: A0=type, A1=wordA, B0=wordB
        ; 20-byte buf at B15+16. Caller B3 saved at B15+12 (free slot).
        .align  32
dump_one:
        STW     .D2T2   B3,*+B15(12)
        ADDAW   .D2     B15,4,B6            ; B6 = B15+16
        MVK     .S1     127,A3
        ; hdr
        MVK     .S1     0xF0,A2
        STB     .D2T1   A2,*B6++
        MVK     .S1     0x52,A2
        STB     .D2T1   A2,*B6++
        MVK     .S1     0x00,A2
        STB     .D2T1   A2,*B6++
        MVK     .S1     0x58,A2
        STB     .D2T1   A2,*B6++
        MVK     .S1     0x7F,A2
        STB     .D2T1   A2,*B6++
        MVK     .S1     0x7E,A2
        STB     .D2T1   A2,*B6++
        AND     .L1     A0,A3,A2            ; type
        STB     .D2T1   A2,*B6++
        ; SS = seq (low 7)
        MVKL    .S1     VARS,A4
        MVKH    .S1     VARS,A4
        LDW     .D1T1   *+A4(12),A2
        NOP     4
        AND     .L1     A2,A3,A2
        STB     .D2T1   A2,*B6++
        ; word A as 5x7-bit
        AND     .L1     A1,A3,A2
        STB     .D2T1   A2,*B6++
        SHR     .S1     A1,7,A2
        AND     .L1     A2,A3,A2
        STB     .D2T1   A2,*B6++
        SHR     .S1     A1,14,A2
        AND     .L1     A2,A3,A2
        STB     .D2T1   A2,*B6++
        SHR     .S1     A1,21,A2
        AND     .L1     A2,A3,A2
        STB     .D2T1   A2,*B6++
        SHR     .S1     A1,28,A2
        AND     .L1     A2,A3,A2
        STB     .D2T1   A2,*B6++
        ; word B as 5x7-bit
        MV      .L1X    B0,A1
        AND     .L1     A1,A3,A2
        STB     .D2T1   A2,*B6++
        SHR     .S1     A1,7,A2
        AND     .L1     A2,A3,A2
        STB     .D2T1   A2,*B6++
        SHR     .S1     A1,14,A2
        AND     .L1     A2,A3,A2
        STB     .D2T1   A2,*B6++
        SHR     .S1     A1,21,A2
        AND     .L1     A2,A3,A2
        STB     .D2T1   A2,*B6++
        SHR     .S1     A1,28,A2
        AND     .L1     A2,A3,A2
        STB     .D2T1   A2,*B6++
        ; tail
        MVK     .S1     0x3C,A2
        STB     .D2T1   A2,*B6++
        MVK     .S1     0xF7,A2
        STB     .D2T1   A2,*B6++
        ; MIDI_SEND(buf=B15+16, len=20)
        ADDAW   .D2     B15,4,B6
        MV      .L1X    B6,A4
        MVK     .S2     20,B4
        MVKL    .S2     MIDI_SEND,B5
        MVKH    .S2     MIDI_SEND,B5
        B       .S2     B5
        ADDKPC  .S2     dump_ret,B3,4
dump_ret:
        LDW     .D2T2   *+B15(12),B3
        NOP     4
        BNOP    .S2     B3,5                ; return to caller (d0..d5)

ph_end:
        LDW     .D2T1   *+B15(8),A4         ; return ticks
        LDW     .D2T2   *+B15(44),B3
        NOP     4
        B       .S2     B3
        ADDK    .S2     48,B15
        NOP     4

        .align  32
        .global left_prev
left_prev:
        LDW     .D2T2   *+B14(332),B1
        MVKL    .S1     0xC009D398,A2
        MVKH    .S1     0xC009D398,A2
        SHL     .S2     B1,2,B0
        ADD     .L1X    A2,B0,A4
        LDW     .D1T1   *A4,A0
        NOP     4
        ADD     .L1     A0,1,A0
        STW     .D1T1   A0,*A4
        MVKL    .S2     0xC00AC208,B5
        MVKH    .S2     0xC00AC208,B5
        B       .S2     B5
        ADDKPC  .S2     lp_stk,B3,4
lp_stk:
        MVKL    .S2     0xC00AD168,B0
        MVKH    .S2     0xC00AD168,B0
        B       .S2     B0
        NOP     5

        .align  32
        .global left_rel
left_rel:
        MVKL    .S2     0xC00AD144,B0
        MVKH    .S2     0xC00AD144,B0
        B       .S2     B0
        NOP     5

        .align  32
        .global ui_vars
ui_vars:
        .word   0               ; +0  last redraw
        .word   100             ; +4  refresh ms
        .word   0               ; +8  boot flag
        .word   0               ; +12 seq
        .word   0               ; +16 last dump
        .word   500             ; +20 period
        .word   0               ; +24 T0 valid
        .word   0               ; +28 T0
        .word   0               ; +32 redraw count
        .word   0               ; +36 cursor
        .word   0               ; +40 slot under cursor
        .word   0               ; +44 patch base (PATCH_DATA+44*slot)
        .word   0               ; +48 zdl ctx[1] params pointer
        .word   0               ; +52 state31 row (STATE31+44*slot)
        .word   0               ; +56 fb word index
        .align  32
