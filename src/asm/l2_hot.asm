; DU5 5.92 experimental hook: publish fixed L2 hot-state records for ZDL effects.
; ctx[3] and the six working arena descriptors are left untouched.
; The table is materialized by the YAML section below. This hook only makes
; the cache coherent, restores the original Clock_getTicks call and sends a
; one-time SysEx status frame.

TABLE           .set    0xC00F3A00
VARS            .set    0xC00F3C00
STATUS_FRAME    .set    0xC00F3C80

CLOCK_GETTICKS  .set    0xC00DEE20
USB_SEND        .set    0xC00DF3E0
HOOK_SITE       .set    0xC00AB6E0
ORIG_CALLP      .set    0x1066E812
L1DWBINV        .set    0x01845044
L2WBINV         .set    0x01845004
L1PINV          .set    0x01845028

FLUSH   .macro  reg
        STW     .D1T1   A2,*A0
        NOP     4
flush_loop?:
        LDW     .D1T1   *A0,A2
        NOP     4
        AND     .L1     A2,1,A2
   [A2] B       .S1     flush_loop?
        NOP     5
        .endm

        .sect   ".text"
        .global l2_hot
        .align  32

l2_hot:
        ADDK    .S2     -32,B15
        STW     .D2T2   B3,*+B15(28)
        STW     .D2T1   A4,*+B15(24)
        STW     .D2T1   A6,*+B15(20)
        STW     .D2T2   B4,*+B15(16)
        STW     .D2T2   B6,*+B15(12)
        STW     .D2T1   A0,*+B15(8)

        ; ---- original Clock_getTicks ----
        MVKL    .S2     CLOCK_GETTICKS,B5
        MVKH    .S2     CLOCK_GETTICKS,B5
        B       .S2     B5
        ADDKPC  .S2     clock_done,B3,4
clock_done:
        NOP     4
        STW     .D2T1   A4,*+B15(0)

        ; ---- one-time cache maintenance and self-unhook ----
        MVKL    .S1     VARS,A0
        MVKH    .S1     VARS,A0
        LDW     .D1T1   *+A0(12),A1
        NOP     4
    [A1] B      .S1     no_patch
        NOP     5
        MVK     .S1     1,A1
        STW     .D1T1   A1,*+A0(12)

        MVKL    .S1     L1DWBINV,A0
        MVKH    .S1     L1DWBINV,A0
        MVK     .S1     1,A2
        FLUSH   A2
        MVKL    .S1     L2WBINV,A0
        MVKH    .S1     L2WBINV,A0
        MVK     .S1     1,A2
        FLUSH   A2

        MVKL    .S1     HOOK_SITE,A0
        MVKH    .S1     HOOK_SITE,A0
        MVKL    .S1     ORIG_CALLP,A2
        MVKH    .S1     ORIG_CALLP,A2
        STW     .D1T1   A2,*A0

        MVKL    .S1     L1PINV,A0
        MVKH    .S1     L1PINV,A0
        MVK     .S1     1,A2
        FLUSH   A2

        ; ---- one-time SysEx status: F0 7D 92 01 4C 32 48 54 01 00 00 00 00 F7 ----
        MVK     .L1     0,A4
        MVK     .L2     0,B4
        MVK     .S1     14,A6
        MVKL    .S2     STATUS_FRAME,B6
        MVKH    .S2     STATUS_FRAME,B6
        MVKL    .S2     USB_SEND,B5
        MVKH    .S2     USB_SEND,B5
        B       .S2     B5
        ADDKPC  .S2     sent_done,B3,4
sent_done:
        NOP     4

no_patch:
        LDW     .D2T2   *+B15(28),B3
        LDW     .D2T1   *+B15(24),A4
        LDW     .D2T1   *+B15(20),A6
        LDW     .D2T2   *+B15(16),B4
        LDW     .D2T2   *+B15(12),B6
        LDW     .D2T1   *+B15(8),A0
        NOP     4
        B       .S2     B3
        ADDK    .S2     32,B15
        NOP     4

        .align  32
l2_hot_vars:
        .word   0
        .word   0
        .word   0
        .word   0
