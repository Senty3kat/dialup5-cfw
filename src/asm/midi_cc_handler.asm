; MIDI CC handler — MIDISTOMP port, MS-50G 3.10. cl6x style (.set, no macros).
; CC 14-73: n=1..6 slot n-1; k=0 on/off, k=1..9 knob param=k+1.

STEP	.set	0xC00F2F80
FX_PARAM_DESC	.set	0xC00B07AC
FX_SET_PARAM	.set	0xC00BAEE0
SEM_PEND	.set	0xC00C7C60
SEM_POST	.set	0xC00D70C0
UI_REFRESH	.set	0xC00ACEA4
EVENT_POST	.set	0xC00CC680
SEM_HANDLE_OFS	.set	784
UI_EVENT_OFS	.set	676
RECIP_127	.set	33818641

        .sect   ".text"
        .global cc_handler

        .align  32
cc_handler:
        MVK     .S1     14,A0
        SUB     .L1     A6,A0,A1
        MVK     .S1     59,A0
        CMPGTU  .L1     A1,A0,A2
  [!A2] B       .S1     ours
        NOP     5
        MVKL    .S2     STEP,B0
        MVKH    .S2     STEP,B0
        B       .S2     B0
        NOP     5

ours:
        ADDK    .S2     -32,B15
        STW     .D2T2   B3,*+B15(8)
        STW     .D2T1   A10,*+B15(12)
        STW     .D2T1   A11,*+B15(16)
        STW     .D2T1   A12,*+B15(20)
        STW     .D2T1   A13,*+B15(24)
        MV      .L1X    B6,A13
        ADD     .L1     10,A1,A10
        MVK     .S1     205,A0
        MPY     .M1     A10,A0,A11
        NOP     3
        SHRU    .S1     A11,11,A11
        MVK     .S1     10,A0
        MPY     .M1     A11,A0,A0
        NOP     3
        SUB     .L1     A10,A0,A12
        ADD     .L1     -1,A11,A11
        MV      .L1     A12,A2
  [A2]  B       .S1     knob
        NOP     5
        MVK     .L1     0,A10
        SHRU    .S1     A13,6,A13
        B       .S1     apply
        NOP     5

knob:
        ADD     .L1     1,A12,A10
        MV      .L1     A11,A4
        MV      .L2X    A10,B4
        MVKL    .S2     FX_PARAM_DESC,B5
        MVKH    .S2     FX_PARAM_DESC,B5
        B       .S2     B5
        ADDKPC  .S2     pd1,B3,4
pd1:
        LDW     .D1T1   *+A4(12),A0
        NOP     4
        MPY32   .M1     A13,A0,A1
        NOP     3
        ADDK    .S1     63,A1
        MVKL    .S1     RECIP_127,A0
        MVKH    .S1     RECIP_127,A0
        MPY32U  .M1     A1,A0,A3:A2
        NOP     3
        MV      .L1     A3,A13

apply:
        LDW     .D2T1   *+B14(SEM_HANDLE_OFS),A4
        MVK     .L2     -1,B4
        MVKL    .S2     SEM_PEND,B5
        MVKH    .S2     SEM_PEND,B5
        B       .S2     B5
        ADDKPC  .S2     sp1,B3,4
sp1:
        MV      .L1     A11,A4
        MV      .L2X    A10,B4
        MV      .L1     A13,A6
        MVK     .L2     0,B6
        MVK     .L1     1,A8
        MVKL    .S2     FX_SET_PARAM,B5
        MVKH    .S2     FX_SET_PARAM,B5
        B       .S2     B5
        ADDKPC  .S2     fs1,B3,4
fs1:
        LDW     .D2T1   *+B14(SEM_HANDLE_OFS),A4
        MVKL    .S2     SEM_POST,B5
        MVKH    .S2     SEM_POST,B5
        B       .S2     B5
        ADDKPC  .S2     sp2,B3,4
sp2:
        MVKL    .S2     UI_REFRESH,B5
        MVKH    .S2     UI_REFRESH,B5
        B       .S2     B5
        ADDKPC  .S2     ur1,B3,4
ur1:
        LDW     .D2T1   *+B14(UI_EVENT_OFS),A4
        MVK     .S2     64,B4
        MVKL    .S2     EVENT_POST,B5
        MVKH    .S2     EVENT_POST,B5
        B       .S2     B5
        ADDKPC  .S2     ep1,B3,4
ep1:
        LDW     .D2T2   *+B15(8),B3
        LDW     .D2T1   *+B15(12),A10
        LDW     .D2T1   *+B15(16),A11
        LDW     .D2T1   *+B15(20),A12
        LDW     .D2T1   *+B15(24),A13
        ADDK    .S2     32,B15
        B       .S2     B3
        NOP     5
