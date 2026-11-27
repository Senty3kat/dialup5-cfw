; DialUp 4.0 (MS-70CDR 2.10 OS): SELECT CATEGORY / ADD EFFECT UNIT screen with the
; MS-50G layout, 5 categories + EXIT in two rows of three.
;
; The stock 70CDR draw (0xC00A9044) is entered through a branch patched over its first
; instruction; this function replaces it completely. Calls and coordinates are the
; 70CDR ones with the 50G tile and EXIT positions (EXIT box moved 21 px right).
; Data (strings, tables) lives at CAT_DATA, put there by the same patch.

CAT_DATA        .set    0xC00F1400
CAT_TABLE       .set    CAT_DATA + 0x00     ; tile -> first effect group: 1 3 4 6 8
TILE_X          .set    CAT_DATA + 0x20     ; cursor box x per tile (6 words)
TILE_Y          .set    CAT_DATA + 0x40     ; cursor box y per tile (6 words)
S_DYN           .set    CAT_DATA + 0x60
S_OD            .set    CAT_DATA + 0x70
S_AMP           .set    CAT_DATA + 0x80
S_MOD           .set    CAT_DATA + 0x90
S_DLY           .set    CAT_DATA + 0xA0

TITLE           .set    0xC00A7378          ; (text)
TILE            .set    0xC00A8B34          ; (text, x, y, 4)
BOX             .set    0xC00A0144          ; (0, x0, y0, x1, y1, 1)
TEXT            .set    0xC00A0818          ; (0, text, 5, x)
BITMAP          .set    0xC00A08B4          ; (0, 6, x, 21, 16, bitmap)
INVERT          .set    0xC009F334          ; (0, x0, y0, x1, y1)
T_SELECT        .set    0xC00E91C3          ; "SELECT CATEGORY"
T_ADD           .set    0xC00E91D3          ; "ADD EFFECT UNIT"
S_EXIT          .set    0xC00E90FC          ; "EXIT"
BMP_ARROW       .set    0xC00EC328          ; arrow next to EXIT

; call an absolute OS address; arguments already in A4 B4 A6 B6 A8 B8
CALLF   .macro  fn
        MVKL    .S2     fn, B0
        MVKH    .S2     fn, B0
        B       .S2     B0
        ADDKPC  .S2     rl?, B3, 4
rl?:
        .endm

ADDR    .macro  a, r
        MVKL    .S1     a, r
        MVKH    .S1     a, r
        .endm

TILEC   .macro  s, x, y
        ADDR    s, A4
        MVK     .S2     x, B4
        MVK     .S1     y, A6
        MVK     .S2     4, B6
        CALLF   TILE
        .endm

        .sect   ".text"
        .global cat_draw

cat_draw:
        STW     .D2T2   B3, *B15--[2]
        LDW     .D2T2   *+B14(352), B0      ; screen id (B14[88]); 33 = ADD EFFECT UNIT
        NOP     4
        MVK     .S2     33, B1
        CMPEQ   .L2     B0, B1, B0
        ADDR    T_SELECT, A4
  [B0]  MVKL    .S1     T_ADD, A4
  [B0]  MVKH    .S1     T_ADD, A4
        CALLF   TITLE

        TILEC   S_DYN, 3, 12
        TILEC   S_OD, 45, 12
        TILEC   S_AMP, 87, 12
        TILEC   S_MOD, 3, 38
        TILEC   S_DLY, 45, 38

        MVK     .S1     0, A4               ; EXIT tile frame
        MVK     .S2     87, B4
        MVK     .S1     38, A6
        MVK     .S2     124, B6
        MVK     .S1     60, A8
        MVK     .S2     1, B8
        CALLF   BOX
        MVK     .S1     0, A4               ; "EXIT"
        MVKL    .S2     S_EXIT, B4
        MVKH    .S2     S_EXIT, B4
        MVK     .S1     5, A6
        MVK     .S2     92, B6
        CALLF   TEXT
        MVK     .S1     0, A4               ; arrow
        MVK     .S2     6, B4
        MVK     .S1     90, A6
        MVK     .S2     21, B6
        MVK     .S1     16, A8
        MVKL    .S2     BMP_ARROW, B8
        MVKH    .S2     BMP_ARROW, B8
        CALLF   BITMAP
        MVK     .S1     0, A4               ; footswitch box
        MVK     .S2     113, B4
        MVK     .S1     49, A6
        MVK     .S2     120, B6
        MVK     .S1     58, A8
        MVK     .S2     1, B8
        CALLF   BOX

        LDW     .D2T2   *+B14(356), B5      ; cursor (B14[89])
        MVKL    .S2     TILE_X, B6
        MVKH    .S2     TILE_X, B6
        MVKL    .S2     TILE_Y, B7
        MVKH    .S2     TILE_Y, B7
        NOP     2
        LDW     .D2T2   *+B6[B5], B4        ; x0
        LDW     .D2T2   *+B7[B5], B1        ; y0
        NOP     4
        MV      .L1X    B1, A6
        ADD     .L2     B4, 0x0F, B6        ; x1 = x0 + 41
        ADDK    .S2     26, B6
        ADD     .L1X    B1, 0x0F, A8        ; y1 = y0 + 26
        ADDK    .S1     11, A8
        MVK     .S1     0, A4
        CALLF   INVERT

        LDW     .D2T2   *++B15[2], B3
        NOP     4
        B       .S2     B3
        NOP     5
