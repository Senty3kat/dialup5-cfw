; usb_dump.asm — send ALL hardware registers as USB-MIDI SysEx (DUv0.17 format).
; F0 52 00 58 7F 7E TT SS A[5] B[5] F7   (20 bytes = 5 USB-MIDI events)
; No relocations: all addresses via MVKL/MVKH, table at fixed RTAB.
; Call USB_SEND(0, 0, 20, buf) per message.

USB_SEND        .set    0xC00DF3E0
VARS            .set    0xC00F2100
CLOCK_GETTICKS  .set    0xC00DF360
RTAB            .set    0xC00F35A0          ; register-pair table (written by patch)

        .sect   ".text"
        .global poll_hook, ui_vars

        .align  32
poll_hook:
        ADDK    .S2     -64,B15
        STW     .D2T2   B3,*+B15(60)
        MVKL    .S2     CLOCK_GETTICKS,B5
        MVKH    .S2     CLOCK_GETTICKS,B5
        B       .S2     B5
        ADDKPC  .S2     u1,B3,4
u1:
        STW     .D2T1   A4,*+B15(56)
        MVKL    .S1     VARS,A0
        MVKH    .S1     VARS,A0
        LDW     .D1T1   *A0,A1
        LDW     .D1T2   *+A0(4),B1
        NOP     4
        SUB     .L1     A4,A1,A2
        CMPEQ   .L2     B1,0,B0
  [B0]  BNOP    u_end,5
        CMPGTU  .L1X    A2,B1,A0
  [!A0] BNOP    u_end,5
        STW     .D1T1   A4,*A0

        ; tt_index cycling 0..15
        LDW     .D1T2   *+A0(8),B2
        NOP     4
        ADD     .L2     B2,1,B7
        STW     .D1T2   B7,*+A0(8)
        MVK     .S2     15,B4
        CMPGT   .L2     B2,B4,B0
  [B0]  MVK     .S2     0,B2

        ; table: 12 bytes/entry at RTAB
        MVKL    .S1     RTAB,A3
        MVKH    .S1     RTAB,A3
        MVK     .S1     12,A10
        MPY32   .M1     B2,A10,A10
        ADD     .L1     A3,A10,A3
        LDBU    .D1T1   *+A3(0),A5
        LDW     .D1T1   *+A3(4),A6
        LDW     .D1T1   *+A3(8),A7
        NOP     4
        LDW     .D1T1   *A6,A8
        LDW     .D1T1   *A7,A9
        NOP     4

        ; 20-byte SysEx on stack
        MVK     .S2     0x04,B0
        STB     .D2T2   B0,*+B15(0)
        MVK     .S2     0xF0,B0
        STB     .D2T2   B0,*+B15(1)
        MVK     .S2     0x52,B0
        STB     .D2T2   B0,*+B15(2)
        MVK     .S2     0x00,B0
        STB     .D2T2   B0,*+B15(3)
        MVK     .S2     0x04,B0
        STB     .D2T2   B0,*+B15(4)
        MVK     .S2     0x58,B0
        STB     .D2T2   B0,*+B15(5)
        MVK     .S2     0x7F,B0
        STB     .D2T2   B0,*+B15(6)
        MVK     .S2     0x7E,B0
        STB     .D2T2   B0,*+B15(7)
        MVK     .S2     0x04,B0
        STB     .D2T2   B0,*+B15(8)
        EXTU    .S1     A5,24,24,A2
        STB     .D2T1   A2,*+B15(9)
        EXTU    .S2     B2,24,24,B0
        STB     .D2T2   B0,*+B15(10)
        EXTU    .S1     A8,24,24,A2
        STB     .D2T1   A2,*+B15(11)
        MVK     .S2     0x04,B0
        STB     .D2T2   B0,*+B15(12)
        SHR     .S1     A8,7,A2
        EXTU    .S1     A2,24,24,A2
        STB     .D2T1   A2,*+B15(13)
        SHR     .S1     A8,14,A2
        EXTU    .S1     A2,24,24,A2
        STB     .D2T1   A2,*+B15(14)
        SHR     .S1     A8,21,A2
        EXTU    .S1     A2,24,24,A2
        STB     .D2T1   A2,*+B15(15)
        MVK     .S2     0x05,B0
        STB     .D2T2   B0,*+B15(16)
        SHR     .S1     A8,28,A2
        EXTU    .S1     A2,27,27,A2
        STB     .D2T1   A2,*+B15(17)
        EXTU    .S1     A9,24,24,A2
        STB     .D2T1   A2,*+B15(18)
        MVK     .S1     0xF7,A2
        STB     .D2T1   A2,*+B15(19)

        MVK     .L1     0,A4
        MVK     .L2     0,B4
        MVK     .S1     20,A6
        ADDAW   .D2     B15,0,B6
        MVKL    .S2     USB_SEND,B5
        MVKH    .S2     USB_SEND,B5
        B       .S2     B5
        ADDKPC  .S2     u2,B3,4
u2:
u_end:
        LDW     .D2T1   *+B15(56),A4
        LDW     .D2T2   *+B15(60),B3
        NOP     4
        B       .S2     B3
        ADDK    .S2     64,B15
        NOP     4

        .align  32
ui_vars:
        .word   0           ; last ms
        .word   500         ; period ms
        .word   0           ; tt_index
        .align  32

; register-pair table at RTAB (16 entries x 12 bytes) — written by patch
; TT(byte), pad(3), addrA(word), addrB(word)
