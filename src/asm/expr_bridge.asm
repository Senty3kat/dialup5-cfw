; expr_bridge.asm — combined expression-pedal hook (MS-70CDR 2.10)
; Installed at 0xC00F1900, called every UI tick from 0xC00C6A88 (62.5 Hz with adcfast).
;
; PURPOSE: poll the expression pedal ADC (original battfix + adcfast behaviour in
; one hook), write the filtered byte to B14[115], and apply it to the target
; effect parameter selected by ExprPedal.ZDL. The firmware call is made here,
; in the UI task (same context as the stock SysEx 0x31 handler) — calling it
; from the ZDL audio callback crashes the pedal.
;
; EXPR_CFG (0xC00F18A0, written by ExprPedal.ZDL):
;   +0 active, +4 slot (0..5), +8 OS param (2..10), +12 min, +16 max,
;   +20 curve, +24 smooth, +28 pedal byte 0..255.
;   +32 throttle counter and +36 last applied byte are owned by this hook.
; On change: FX_PARAM_DESC(slot,param)[12]=max -> SEM_PEND(try) ->
; FX_SET_PARAM(slot,param,pedal*max>>8,0,1) -> SEM_POST -> UI_REFRESH ->
; EVENT_POST(0x40). Throttled to 1 of 8 ticks (~8 Hz).

BATT_POLL       .set    0xC00D7268      ; original OS battery/ADC task (cheap, every UI tick)
EXPR_ENTRY      .set    0xC00F18A0      ; active + arena base, written by ExprPedal.ZDL
EDMA_FLAG_OFS   .set    40              ; spare word in EXPR_CFG

; One-time EDMA3 proof: copy 1024 bytes from the mirrored font table to
; an uncached scratch buffer. No interrupt, no chaining.
PARAM31         .set    0x01C043E0
EDMA_ESR        .set    0x01C01010
EDMA_OPT        .set    0x00000000
EDMA_SRC        .set    0xC10E87D8
EDMA_ABCNT      .set    0x00010400
EDMA_DST        .set    0xC10F4000
EDMA_LINK       .set    0xFFFF0000

FX_SET_PARAM    .set    0xC00BB600
FX_PARAM_DESC   .set    0xC00B056C
SEM_PEND        .set    0xC00C7EE0
SEM_POST        .set    0xC00D6B00
UI_REFRESH      .set    0xC00ACD84
EVENT_POST      .set    0xC00CBF40
SEM_HANDLE_OFS  .set    764
UI_EVENT_OFS    .set    656
THROTTLE_OFS    .set    32              ; EXPR_ENTRY+32 = call throttle counter
LAST_OFS        .set    36              ; EXPR_ENTRY+36 = last applied byte

        .sect   ".text"
        .global expr_bridge

        .align  32
expr_bridge:
        ; --- prologue (32 bytes) ---
        ADDK    .S2     -32, B15
        STW     .D2T2   B3, *+B15(28)
        STW     .D2T1   A10, *+B15(24)
        STW     .D2T1   A11, *+B15(20)
        STW     .D2T1   A12, *+B15(16)
        STW     .D2T2   B0, *+B15(12)
        STW     .D2T2   B4, *+B15(8)

        ; 0. One-time EDMA channel 31 proof transfer.
        MVKL    .S1     EXPR_ENTRY,A10
        MVKH    .S1     EXPR_ENTRY,A10
        LDW     .D1T1   *+A10(EDMA_FLAG_OFS),A0
        NOP     4
        CMPEQ   .L1     0,A0,A0
   [!A0] B      .S1     skip_edma
        NOP     5
        MVK     .S1     1,A0
        STW     .D1T1   A0,*+A10(EDMA_FLAG_OFS)

        MVKL    .S1     PARAM31,A0
        MVKH    .S1     PARAM31,A0

        MVKL    .S1     EDMA_OPT,A2
        MVKH    .S1     EDMA_OPT,A2
        STW     .D1T1   A2,*+A0(0)

        MVKL    .S1     EDMA_SRC,A2
        MVKH    .S1     EDMA_SRC,A2
        STW     .D1T1   A2,*+A0(4)

        MVKL    .S1     EDMA_ABCNT,A2
        MVKH    .S1     EDMA_ABCNT,A2
        STW     .D1T1   A2,*+A0(8)

        MVKL    .S1     EDMA_DST,A2
        MVKH    .S1     EDMA_DST,A2
        STW     .D1T1   A2,*+A0(12)

        MVK     .S1     0,A2
        STW     .D1T1   A2,*+A0(16)

        MVKL    .S1     EDMA_LINK,A2
        MVKH    .S1     EDMA_LINK,A2
        STW     .D1T1   A2,*+A0(20)

        MVK     .S1     0,A2
        STW     .D1T1   A2,*+A0(24)
        MVK     .S1     1,A2
        STW     .D1T1   A2,*+A0(28)

        MVKL    .S1     EDMA_ESR,A0
        MVKH    .S1     EDMA_ESR,A0
        MVKL    .S1     0x80000000,A2
        MVKH    .S1     0x80000000,A2
        STW     .D1T1   A2,*A0

skip_edma:
        ; 1. Run the original OS battery/ADC task (writes the raw byte).
        MVKL    .S2     BATT_POLL, B0
        MVKH    .S2     BATT_POLL, B0
        B       .S2     B0
        ADDKPC  .S2     bp_ret, B3, 4
bp_ret:

        ; 2. Check EXPR_ENTRY.active — if ZDL not loaded or bypassed, done.
        MVKL    .S1     EXPR_ENTRY, A10
        MVKH    .S1     EXPR_ENTRY, A10
        LDW     .D1T1   *+A10(0), A0
        NOP     4
        CMPEQ   .L1     A0, 1, A0
   [!A0] B       .S1     done
        NOP     5

        ; 3. Throttle: 1 of 8 ticks. Counter at EXPR_ENTRY+32 (owned by hook).
        LDW     .D1T2   *+A10(32), B0
        ADDK    .S2     1, B0
        STW     .D1T2   B0, *+A10(32)
        AND     .L2     7, B0, B0
   [!B0] B       .S2     done
        NOP     5

        ; 4. Pedal byte at EXPR_ENTRY+28, last applied at +36.
        LDW     .D1T2   *+A10(28), B7        ; pedal byte 0..255
        LDW     .D1T2   *+A10(36), B8        ; last applied
        NOP     4
        CMPEQ   .L2     B7, B8, B0
   [ B0] B       .S2     done
        NOP     5
        STW     .D1T2   B7, *+A10(36)        ; commit

        ; 5. descriptor max = FX_PARAM_DESC(slot, param+1)[12]
        LDW     .D1T1   *+A10(4), A4         ; slot
        LDW     .D1T2   *+A10(8), B4         ; OS param 3..11 (direct, no +1)
        MVKL    .S2     FX_PARAM_DESC, B5
        MVKH    .S2     FX_PARAM_DESC, B5
        B       .S2     B5
        ADDKPC  .S2     pd_tmp, B3, 4
pd_tmp:
        LDW     .D1T1   *+A4(12), A0         ; max
        NOP     4
        MPY32U  .M1     B7, A0, A1:A0        ; x = pedal * max
        NOP     3
        ADDK    .S1     127, A0              ; round to nearest for /255
        MVKL    .S1     0x101011, A5         ; ceil(2^28 / 255)
        MVKH    .S1     0x101011, A5
        NOP     2
        MPY32U  .M1     A0, A5, A1:A0        ; x * recip (Q28)
        NOP     3
        SHL     .S1     A1, 4, A6            ; high word << 4
        SHRU    .S1     A0, 28, A7           ; low word >> 28
        OR      .L1     A6, A7, A6           ; value = (x * R) >> 28 = x / 255
        MV      .L1     A6, A9
        MV      .L1     A9, A4               ; slot for desc restored below

        LDW     .D2T1   *+B14(SEM_HANDLE_OFS), A4
        MVK     .L2     0, B4                ; try-wait
        MVKL    .S2     SEM_PEND, B5
        MVKH    .S2     SEM_PEND, B5
        B       .S2     B5
        ADDKPC  .S2     sp_tmp, B3, 4
sp_tmp:
        LDW     .D1T1   *+A10(4), A4         ; slot
        LDW     .D1T2   *+A10(8), B4         ; OS param 3..11, direct
        MV      .L1     A9, A6               ; value
        MVK     .L2     0, B6
        MVK     .L1     1, A8
        MVKL    .S2     FX_SET_PARAM, B5
        MVKH    .S2     FX_SET_PARAM, B5
        B       .S2     B5
        ADDKPC  .S2     fs_tmp, B3, 4
fs_tmp:
        LDW     .D2T1   *+B14(SEM_HANDLE_OFS), A4
        MVKL    .S2     SEM_POST, B5
        MVKH    .S2     SEM_POST, B5
        B       .S2     B5
        ADDKPC  .S2     post_tmp, B3, 4
post_tmp:
        MVKL    .S2     UI_REFRESH, B5
        MVKH    .S2     UI_REFRESH, B5
        B       .S2     B5
        ADDKPC  .S2     ur_tmp, B3, 4
ur_tmp:
        LDW     .D2T1   *+B14(UI_EVENT_OFS), A4
        MVK     .S2     64, B4
        MVKL    .S2     EVENT_POST, B5
        MVKH    .S2     EVENT_POST, B5
        B       .S2     B5
        ADDKPC  .S2     ep_tmp, B3, 4
ep_tmp:
        NOP     4

done:
        ; --- epilogue ---
        LDW     .D2T2   *+B15(28), B3
        LDW     .D2T1   *+B15(24), A10
        LDW     .D2T1   *+B15(20), A11
        LDW     .D2T1   *+B15(16), A12
        LDW     .D2T2   *+B15(12), B0
        LDW     .D2T2   *+B15(8), B4
        ADDK    .S2     32, B15
        NOP     4
        B       .S2     B3
        NOP     5

        .align  32
