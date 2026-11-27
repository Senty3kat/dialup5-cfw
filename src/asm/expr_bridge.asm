; expr_bridge.asm — Hook expression pedal to Zoom OS parameter engine (MS-70CDR 2.10)
; Installed at 0xC00F1900, called every UI tick from 0xC00C6A88 (62.5 Hz with adcfast).
;
; PURPOSE: lightweight bridge — just runs the SPI ADC poll, applies
; exponential smoothing from EXPR_CFG, and writes the filtered byte into
; B14[115] = 0xC00EF7BB. Everything else (curve, FX_SET_PARAM, semaphores)
; is handled inside ExprPedal.ZDL's audio callback which reads B14[115].
; Keeping this function minimal prevents blocking the UI task at 62.5 Hz.

BATT_POLL       .set    0xC00D7268      ; original OS battery/ADC task (cheap: called every UI tick)
EXPR_CFG        .set    0xC00F18A0      ; ExprConfig struct written by ExprPedal.ZDL
; EXPR_CFG layout (see effects/exprpedal/expr.c):
;   +0:  active (0/1)
;   +4:  slot
;   +8:  param
;   +12: min
;   +16: max
;   +20: curve
;   +24: smooth  (0..20)
;   +28: last_val
;   +32: filter_acc (16.16 fixed-point)

        .sect   ".text"
        .global expr_bridge

        .align  32
expr_bridge:
        ; --- prologue ---
        ADDK    .S2     -32, B15
        STW     .D2T2   B3, *+B15(28)
        STW     .D2T1   A10, *+B15(24)
        STW     .D2T1   A11, *+B15(20)
        STW     .D2T1   A12, *+B15(16)
        STW     .D2T2   B0, *+B15(12)
        STW     .D2T2   B4, *+B15(8)

        ; 1. Run the original OS battery/ADC task (it writes the raw byte).
        ;    Calling 0xC00D7268 directly is cheap; 0xC00DB140 did a full
        ;    synchronous SPI transfer (~6-7 ms) and starved the UI task.
        MVKL    .S2     BATT_POLL, B0
        MVKH    .S2     BATT_POLL, B0
        B       .S2     B0
        ADDKPC  .S2     bp_ret, B3, 4
bp_ret:

        ; 2. Check EXPR_CFG.active — if ZDL not loaded or bypassed, done.
        MVKL    .S1     EXPR_CFG, A10
        MVKH    .S1     EXPR_CFG, A10
        LDW     .D1T1   *+A10(0), A0        ; active
        NOP     4
        CMPEQ   .L1     A0, 1, A0
  [!A0] B       .S1     done
        NOP     5

        ; 3. Read raw ADC byte from B14[115] (0..255) written by the STB patch.
        LDBU    .D2T1   *+B14[115], A11     ; A11 = raw 0..255

        ; 4. Exponential filter stored in EXPR_CFG.filter_acc (16.16 fixed-point).
        ;    acc += (raw<<8 - acc) >> (smooth/4 + 1)
        ;    filtered byte = acc >> 8  (stored back to B14[115])
        LDW     .D1T1   *+A10(32), A12      ; filter_acc
        LDW     .D1T2   *+A10(24), B0       ; smooth (0..20)
        NOP     3
        SHL     .S1     A11, 8, A0          ; raw << 8  (target in 16.16)
        SUB     .L1     A0, A12, A0         ; delta = target - acc
        SHRU    .S2     B0, 2, B0           ; smooth >> 2
        ADDK    .S2     1, B0               ; shift = smooth/4 + 1
        MV      .L1X    B0, A1
        SHR     .S1     A0, A1, A0          ; delta >> shift
        ADD     .L1     A12, A0, A12        ; acc += delta
        STW     .D1T1   A12, *+A10(32)      ; save acc
        SHRU    .S1     A12, 8, A11         ; filtered byte (0..255)

        ; 5. Write filtered byte back to B14[115] only when it actually changed.
        ;    EXPR_CFG+36 keeps the last written byte; avoids a UI refresh per tick.
        LDW     .D1T1   *+A10(36), A0       ; last written byte
        CMPEQ   .L1     A0, A11, A0         ; same as new filtered byte?
   [A0] B       .S1     done                ; no change - skip the store
        NOP     5
        STW     .D1T1   A11, *+A10(36)      ; remember new byte
        STB     .D2T1   A11, *+B14[115]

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
