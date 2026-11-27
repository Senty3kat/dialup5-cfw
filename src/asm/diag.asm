; diag.asm -- DialUp diagnostic screen (ms50g-3.10). ONLY READS registers.
; Replaces VERSION screen draw: callp at 0xC00A9434 -> diag_draw.
; Loaded at DIAG_BASE = 0xC00F2200 (after ui_hooks at 0xC00F2000).
;
; Lines (hex, 8 digits each):
;   DU DIAG
;   C <tscl_delta>
;   P <pllm> <prediv> <postdiv> <plldiv1>   -- one line, 4 words
;   S <sdrcr> <cfgchip3>
;   EXIT softkey on the middle knob
;
; No SNPRINTF, no divide, no relocations in .text:
;   - hex digits come from hex_tab at a fixed offset (build_ui patches HEX_TAB)
;   - all OS calls use absolute addresses
;   - intra-section branches use ADDKPC (resolved by the assembler)

DIAG_BASE       .set    0xC00F2200
HEX_TAB         .set    DIAG_BASE + 0x200   ; "0123456789ABCDEF" placed by .align 32 / padding

TITLE           .set    0xC00A7378
TEXT            .set    0xC00A0040
SOFTKEY         .set    0xC009F8F0
S_EXIT          .set    0xC00E9584

TIMER0_TIM12    .set    0x01C20010
CPU_TSCL        .set    0xFFFFFF08
PLL0_PLLM       .set    0x01C11110
PLL0_PREDIV     .set    0x01C11114
PLL0_PLLDIV1    .set    0x01C11118
PLL0_POSTDIV    .set    0x01C11128
EMIFB_SDRCR     .set    0xB000000C
CFGCHIP3        .set    0x01C14188

        .sect   ".text"
        .global diag_draw

        .align  32
diag_draw:
        ADDK    .S2     -64,B15
        STW     .D2T2   B3,*+B15(56)
        STW     .D2T1   A4,*+B15(60)

        ; ---- title "DU DIAG" built as bytes on the stack (no reloc)
        ; buffer at B15+0 (16 bytes)
        MVK     .L1     68,A1               ; 'D'
        STB     .D2T1   A1,*+B15(0)
        MVK     .L1     85,A1               ; 'U'
        STB     .D2T1   A1,*+B15(1)
        MVK     .L1     32,A1
        STB     .D2T1   A1,*+B15(2)
        MVK     .L1     68,A1               ; 'D'
        STB     .D2T1   A1,*+B15(3)
        MVK     .L1     73,A1               ; 'I'
        STB     .D2T1   A1,*+B15(4)
        MVK     .L1     65,A1               ; 'A'
        STB     .D2T1   A1,*+B15(5)
        MVK     .L1     71,A1               ; 'G'
        STB     .D2T1   A1,*+B15(6)
        MVK     .L1     0,A1
        STB     .D2T1   A1,*+B15(7)
        MVK     .L1     0,A4
        MV      .L2X    B15,B4              ; text = B15+0
        MVK     .S1     6,A6
        MVK     .S2     4,B6                ; y
        MVKL    .S2     TITLE,B0
        MVKH    .S2     TITLE,B0
        B       .S2     B0
        ADDKPC  .S2     t1,B3,4
t1:

        ; ---- measure TSCL over 24000 TIMER0 ticks
        MVKL    .S1     TIMER0_TIM12,A0
        MVKH    .S1     TIMER0_TIM12,A0
        LDW     .D1T1   *A0,A1
        MVKL    .S2     CPU_TSCL,B4
        MVKH    .S2     CPU_TSCL,B4
        LDW     .D2T2   *B4,B5
        NOP     4
w1:     LDW     .D1T1   *A0,A2
        NOP     4
        SUB     .L1     A2,A1,A3
        CMPLTU  .L1     A3,24000,A4
  [A4]  B       .S1     w1
        NOP     5
        LDW     .D2T2   *B4,B6
        NOP     4
        SUB     .L2     B6,B5,B7            ; delta = MHz-equivalent

        ; ---- load all registers into stack slots 8..28
        MVKL    .S1     PLL0_PLLM,A0
        MVKH    .S1     PLL0_PLLM,A0
        LDW     .D1T1   *A0,A1
        MVKL    .S1     PLL0_PREDIV,A0
        MVKH    .S1     PLL0_PREDIV,A0
        LDW     .D1T1   *A0,A2
        MVKL    .S1     PLL0_POSTDIV,A0
        MVKH    .S1     PLL0_POSTDIV,A0
        LDW     .D1T1   *A0,A3
        MVKL    .S1     PLL0_PLLDIV1,A0
        MVKH    .S1     PLL0_PLLDIV1,A0
        LDW     .D1T1   *A0,A4
        MVKL    .S1     EMIFB_SDRCR,A0
        MVKH    .S1     EMIFB_SDRCR,A0
        LDW     .D1T1   *A0,A5
        MVKL    .S1     CFGCHIP3,A0
        MVKH    .S1     CFGCHIP3,A0
        LDW     .D1T1   *A0,A6
        NOP     3
        STW     .D2T2   B7,*+B15(8)         ; tscl delta
        STW     .D2T1   A1,*+B15(12)        ; pllm
        STW     .D2T1   A2,*+B15(16)        ; prediv
        STW     .D2T1   A3,*+B15(20)        ; postdiv
        STW     .D2T1   A4,*+B15(24)        ; plldiv1
        STW     .D2T1   A5,*+B15(28)        ; sdrcr
        STW     .D2T1   A6,*+B15(32)        ; cfgchip3  (and start of line buf)

        ; ============================================================
        ; hex line printer: draws "L " + N words as hex at y=B6
        ; B8 = pointer to words, B9 = word count, A6 = y, B6 saved y
        ; uses B15+32 as the text buffer (32 bytes)
        ; ============================================================

        ; line "C " + tscl
        MVK     .L1     67,A1               ; 'C'
        STB     .D2T1   A1,*+B15(40)
        MVK     .L1     32,A1
        STB     .D2T1   A1,*+B15(41)
        ADDAW   .D2     B15,2,B8            ; &tscl (B15+8)
        MVK     .S2     1,B9
        MVK     .S1     16,A6               ; y
        B       .S1     hexline
        NOP     5

        ; line "P " + 4 words
        ; (falls through only via branches)

; ---- hexline: write B9 words at *B8 as hex into buf "L " already set at +40
;       then TEXT(0, buf, 6, A6). Destroys A0-A5, B0-B5, B10-B11.
hexline:
        MVK     .S2     2,B10              ; write index
hword:
        LDW     .D2T2   *B8++,B4
        MVK     .S2     8,B11
hnib:
        SHR     .S2     B4,28,B0
        AND     .L2     15,B0
        MVKL    .S1     HEX_TAB,A0
        MVKH    .S1     HEX_TAB,A0
        ADD     .L1X    A0,B0,A0
        LDB     .D1T1   *A0,A1
        NOP     3
        ; store at B15+40+B10
        ADDAW   .D2     B15,10,B1           ; B15+40
        ADD     .D2     B1,B10,B1
        STB     .D2T1   A1,*B1
        ADD     .L2     B10,1,B10
        SHL     .S2     B4,4,B4
        SUB     .L2     B11,1,B11
        CMPLTU  .L2     B11,1,B0
  [!B0] B       .S1     hnib
        NOP     5
        ; space after word
        MVK     .L1     32,A1
        ADDAW   .D2     B15,10,B1
        ADD     .D2     B1,B10,B1
        STB     .D2T1   A1,*B1
        ADD     .L2     B10,1,B10
        SUB     .L2     B9,1,B9
        CMPLTU  .L2     B9,1,B0
  [!B0] B       .S1     hword
        NOP     5
        ; NUL
        MVK     .L1     0,A1
        ADDAW   .D2     B15,10,B1
        ADD     .D2     B1,B10,B1
        STB     .D2T1   A1,*B1
        ; TEXT(0, buf, 6, y=A6)
        MVK     .L1     0,A4
        ADDAW   .D2     B15,10,B4           ; buf
        MVK     .S1     6,A5                ; x -- TEXT wants A6=x
        ; A6 already y? TEXT(0, text, x, y): A4=0, B4=text, A6=x, B6=y
        ; restore: we used A6 for y. Keep A6=x=6, B6=y.
        MVK     .S1     6,A6
        MVKL    .S2     TEXT,B0
        MVKH    .S2     TEXT,B0
        B       .S2     B0
        ADDKPC  .S2     hexret,B3,4
hexret:
        B       .S2     B3                  ; return to caller of hexline
        NOP     5

; ---- main continues after first hexline call; we need a different structure.
; The 'B hexline' above does not set B3 for return. Fix: use CALLP-style.

        .align  32
