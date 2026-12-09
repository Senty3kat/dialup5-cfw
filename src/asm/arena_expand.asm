; DU 5.90 optional hook: automatic ctx[3] arena expansion.
; Source descriptors stay stock during boot. The hook patches the working
; table once: every slot gets a contiguous native + region-3 share arena.
; The original Clock_getTicks call at 0xC00AB6E0 is preserved.

ARENA_SLOT      .set    0xFD
ARENA_BASE      .set    0xC022D000
ARENA_SPAN      .set    0xF0800

WORK_TABLE      .set    0xC00EE430
DESC_DATA       .set    0xC00F3640
VARS            .set    0xC00F3600
STATUS_FRAME    .set    0xC00F3700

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
   [A2]  B       .S1     flush_loop?
        NOP     5
        .endm

        .sect   ".text"
        .global arena_expand
        .align  32

arena_expand:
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
        STW     .D2T1   A4,*+B15(0)              ; timestamp

        ; ---- one-time working-table expansion ----
        MVKL    .S1     VARS,A0
        MVKH    .S1     VARS,A0
        LDW     .D1T1   *+A0(12),A1
        NOP     4
    [A1] B      .S1     no_patch
        NOP     5
        MVK     .S1     1,A1
        STW     .D1T1   A1,*+A0(12)

        MVKL    .S1     WORK_TABLE,A0
        MVKH    .S1     WORK_TABLE,A0
        MVKL    .S1     DESC_DATA,A1
        MVKH    .S1     DESC_DATA,A1
        MVK     .S1     18,A2
patch_loop:
        LDW     .D1T1   *A1,A3
        NOP     4
        STW     .D1T1   A3,*A0
        ADD     .L1     A1,4,A1
        ADD     .L1     A0,4,A0
        SUB     .L1     A2,1,A2
    [A2] B      .S1     patch_loop
        NOP     5

        ; ---- one-time cache maintenance + self-unhook ----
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

no_patch:
        ; ---- send every 500 ms ----
        MVKL    .S1     VARS,A0
        MVKH    .S1     VARS,A0
        LDW     .D1T1   *A0(0),A1
        LDW     .D1T1   *+A0(4),A2
        LDW     .D1T1   *+A0(8),A3
        NOP     4
        SUB     .L1     A4,A1,A5
        CMPLTU  .L1     A5,A2,A5
        MV      .S2X    A5,B2
   [B2] B       .S2     no_send
        NOP     5
        STW     .D1T1   A4,*A0(0)
        ADD     .L1     A3,1,A3
        STW     .D1T1   A3,*+A0(8)

        ; ---- USB_SEND(0, 0, 14, status_frame) ----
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

no_send:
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
arena_vars:
        .word   0                  ; last ms
        .word   500                ; period
        .word   0                  ; send counter
        .word   0                  ; patch applied flag
