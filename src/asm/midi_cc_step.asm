; MIDI CC 80/81 patch step — MS-50G 3.10.

STOCK_CHANNEL_MSG	.set	0xC00AE0F8
CUR_PATCH	.set	332
PATCHES	.set	50
CC_PREV	.set	80

        .sect   ".text"
        .global step

        .align  32
step:
        MVK     .S1     CC_PREV,A0
        SUB     .L1     A6,A0,A1
        MVK     .S1     1,A0
        CMPGTU  .L1     A1,A0,A2
  [A2]  B       .S1     stock
        NOP     5
        SHRU    .S2     B6,6,B0
  [!B0] B       .S2     B3
        NOP     5
        LDW     .D2T1   *+B14(CUR_PATCH),A6
        ADD     .L1     A1,A1,A1
        ADD     .L1     -1,A1,A1
        MVK     .S1     PATCHES,A0
        MVK     .S1     0,A5
        NOP     1
        ADD     .L1     A6,A1,A6
        CMPLT   .L1     A6,A5,A2
  [A2]  ADD     .L1     A6,A0,A6
        CMPLT   .L1     A6,A0,A2
  [!A2] SUB     .L1     A6,A0,A6
        MVK     .L1     1,A4
        MVK     .L2     0,B6
stock:
        MVKL    .S2     STOCK_CHANNEL_MSG,B0
        MVKH    .S2     STOCK_CHANNEL_MSG,B0
        B       .S2     B0
        NOP     5
