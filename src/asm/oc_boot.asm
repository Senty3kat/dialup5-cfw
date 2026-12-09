; DialUp CFW overclock: runs once, before the OS (MS-70CDR 2.10 OS on the MS-60B / MS-70CDR).
;
; Zoom's bootloader loads the OS image itself and only knows SectionLoad, SectionFill and
; JumpClose; the OS image's own PLL / EMIFB commands are skipped, so the clocks are still the
; ones the boot ROM set for the bootloader (core 300 MHz, SDRAM 133.3 MHz = VCO 600 / 4.5).
; build_dialup4.py loads this code into shared RAM (on chip, unused by the OS) and points the
; image's JumpClose here. It runs with the OS already in SDRAM, so SDRAM keeps refreshing:
;   1. refresh every 80 SDRAM clocks: often enough at any clock down to the 5.3 MHz of bypass
;   2. PLL0 to bypass (core and SDRAM on the 24 MHz crystal), SDRAM clock source -> SYSCLK5
;   3. PLL0 reset, new PLLM / POSTDIV / PLLDIV5, release, wait for lock, PLL0 on
;   4. refresh period for the new SDRAM clock (15.6 us), jump to the OS entry
; Nothing here touches flash. If it hangs, the bootloader still starts at stock clocks:
; up + down at power-on and any updater bring the pedal back.
; Values: oc_values.asm, written by build_dialup4.py (OC_PLLM, OC_POSTDIV, OC_PLLDIV5,
; OC_SDRCR, OS_ENTRY).

        .include "oc_values.asm"

PLLCTL  .set    0x01C11100
PLLM    .set    0x01C11110
POSTDIV .set    0x01C11128
PLLCMD  .set    0x01C11138
PLLSTAT .set    0x01C1113C
PLLDIV5 .set    0x01C11164
KICK0R  .set    0x01C14038
KICK1R  .set    0x01C1403C
CFGCHIP3 .set   0x01C14188
SDCFG   .set    0xB0000008
SDTIM1  .set    0xB0000010
SDTIM2  .set    0xB0000014
SDRCR   .set    0xB000000C

ADDR    .macro  reg, addr
        MVKL    .S1     addr, reg
        MVKH    .S1     addr, reg
        .endm

WAIT    .macro  n                               ; about 6 cycles per turn
        MVKL    .S1     n, A1
        MVKH    .S1     n, A1
loop?:
  [A1]  B       .S1     loop?
        SUB     .L1     A1, 1, A1
        NOP     4
        .endm

        .sect   ".text"
        .global oc_entry
oc_entry:
        DINT

        ADDR    A4, SDRCR                       ; 1. refresh every 80 clocks
        LDW     .D1T1   *A4, A5
        NOP     4
        MVKL    .S1     0xFFFF0000, A6
        MVKH    .S1     0xFFFF0000, A6
        AND     .L1     A5, A6, A5
        MVK     .S1     80, A6
        OR      .L1     A5, A6, A5
        STW     .D1T1   A5, *A4

        ADDR    A4, PLLCTL                      ; 2. bypass: PLLENSRC = 0, then PLLEN = 0
        LDW     .D1T1   *A4, A5
        NOP     4
        CLR     .S1     A5, 5, 5, A5
        STW     .D1T1   A5, *A4
        CLR     .S1     A5, 0, 0, A5
        STW     .D1T1   A5, *A4
        WAIT    64                              ; >= 4 OSCIN cycles

        ADDR    A6, KICK0R                      ; SDRAM clock from SYSCLK5 (CFGCHIP3 bit 0 = 0)
        ADDR    A7, 0x83E70B13
        STW     .D1T1   A7, *A6
        ADDR    A6, KICK1R
        ADDR    A7, 0x95A4F1E0
        STW     .D1T1   A7, *A6
        ADDR    A6, CFGCHIP3
        LDW     .D1T1   *A6, A7
        NOP     4
        CLR     .S1     A7, 0, 0, A7
        STW     .D1T1   A7, *A6

        CLR     .S1     A5, 3, 3, A5            ; 3. PLLRST = 0: reset asserted
        STW     .D1T1   A5, *A4
        ADDR    A6, PLLM
        MVK     .S1     OC_PLLM, A7
        STW     .D1T1   A7, *A6
        ADDR    A6, POSTDIV
        MVKL    .S1     0x8000 | OC_POSTDIV, A7
        MVKH    .S1     0x8000 | OC_POSTDIV, A7
        STW     .D1T1   A7, *A6
        ADDR    A8, PLLSTAT
gowait1:
        LDW     .D1T1   *A8, A0                 ; GOSTAT must be 0 before GOSET
        NOP     4
        AND     .L1     A0, 1, A0
  [A0]  B       .S1     gowait1
        NOP     5
        ADDR    A6, PLLDIV5
        MVKL    .S1     0x8000 | OC_PLLDIV5, A7
        MVKH    .S1     0x8000 | OC_PLLDIV5, A7
        STW     .D1T1   A7, *A6
        ADDR    A6, PLLCMD
        MVK     .S1     1, A7                   ; GOSET
        STW     .D1T1   A7, *A6
gowait2:
        LDW     .D1T1   *A8, A0
        NOP     4
        AND     .L1     A0, 1, A0
  [A0]  B       .S1     gowait2
        NOP     5
        WAIT    1000                            ; reset time: >= 128 OSCIN cycles
        SET     .S1     A5, 3, 3, A5            ; PLLRST = 1: reset released
        STW     .D1T1   A5, *A4
        WAIT    12000                           ; lock: ~3 ms on the crystal, PLL wants ~0.1 ms
        SET     .S1     A5, 0, 0, A5            ; PLLEN = 1: core and SDRAM on the new clocks
        STW     .D1T1   A5, *A4

        ; Optional SDRAM timing override. It runs from Shared RAM after PLL lock and
        ; before the OS entry, so the Zoom bootloader (BIN/136) stays untouched and
        ; a stock updater can always restore the original firmware. The lower two
        ; bytes of SDCFG trigger one SDRAM initialization; SDRAM data is retained.
        .if     OC_TIMINGS
        ADDR    A4, SDCFG
        ADDR    A5, OC_SDCFG_UNLOCK
        STW     .D1T1   A5, *A4                 ; TIMUNLOCK = 1, desired CL
        WAIT    10000
        ADDR    A4, SDTIM1
        ADDR    A5, OC_SDTIM1
        STW     .D1T1   A5, *A4
        ADDR    A4, SDTIM2
        ADDR    A5, OC_SDTIM2
        STW     .D1T1   A5, *A4
        ADDR    A4, SDCFG
        ADDR    A5, OC_SDCFG
        STW     .D1T1   A5, *A4                 ; TIMUNLOCK = 0, final configuration
        WAIT    2000
        .endif

        ADDR    A4, SDRCR                       ; 4. refresh 15.6 us at the new SDRAM clock
        LDW     .D1T1   *A4, A5
        NOP     4
        MVKL    .S1     0xFFFF0000, A6
        MVKH    .S1     0xFFFF0000, A6
        AND     .L1     A5, A6, A5
        MVKL    .S1     OC_SDRCR, A6
        MVKH    .S1     OC_SDRCR, A6
        OR      .L1     A5, A6, A5
        STW     .D1T1   A5, *A4

        ; Clear custom CFW scratch registers in Shared RAM (0x80000300..0x8000037F)
        MVKL    .S1     0x80000300, A4
        MVKH    .S1     0x80000300, A4
        MVK     .S1     0, A5
        MVK     .S1     32, A1
cloop?:
        STW     .D1T1   A5, *A4++
  [A1]  B       .S1     cloop?
        SUB     .L1     A1, 1, A1
        NOP     4

        MVKL    .S2     OS_ENTRY, B0
        MVKH    .S2     OS_ENTRY, B0
        B       .S2     B0
        NOP     5
