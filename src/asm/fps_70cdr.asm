; DialUp 5.9 (MS-70CDR 2.10 OS): the effect screen redraws itself about 30 times a second.
;
; The UI task waits for its events forever (Event_pend(ui, 0, 0x79FF, -1) at 0xC00BADAC)
; and redraws the play screen only on an event (knob, key, on/off, 0x40 from an effect),
; so pictures an effect changes from its audio callback show up late or never. The call
; is patched to come here: on the play screen (B14+320 = 0) the wait gets a timeout of
; FPS_TICKS clock ticks (1 ms), and a timeout returns event 0x40 (redraw) instead of 0.
; Every other screen keeps the stock endless wait. Events arriving earlier are returned
; at once, as before.

EVENT_PEND      .set    0xC00BE680          ; (event, andMask, orMask, timeout) -> events
FPS_TICKS       .set    7                   ; about 30 frames/s in the emulator
EV_REDRAW       .set    0x40

        .text
        .global fps_pend
fps_pend:
        STW     .D2T2   B3,*B15--(16)
        LDW     .D2T2   *+B14(320),B0       ; screen id, 0 = play
        NOP     4
        STW     .D2T2   B0,*+B15(8)
  [!B0] MVK     .S2     FPS_TICKS,B6        ; play screen: wait at most FPS_TICKS
        MVKL    .S2     EVENT_PEND,B1
        MVKH    .S2     EVENT_PEND,B1
        B       .S2     B1
        ADDKPC  .S2     ret,B3,4
ret:
        STW     .D2T1   A4,*+B15(4)         ; events (Event_pend result): A4 is clobbered below
        ; РџСЂРѕРІРµСЂРєР° С‚СЂРёРіРіРµСЂРѕРІ РјРѕСЂРіР°РЅРёСЏ LED / LCD Backlight РІ Shared RAM 0x80000300
        MVKL    .S1     0x80000300,A0
        MVKH    .S1     0x80000300,A0
        LDBU    .D1T1   *A0,A2              ; A2 = LED_BLINK
        LDBU    .D1T1   *+A0(1),A3          ; A3 = LCD_BLINK
        NOP     4

        ; РћР±СЂР°Р±РѕС‚РєР° LED_BLINK
  [!A2] B       .S1     check_lcd
        NOP     5
        SUB     .L1     A2,1,A2
        STB     .D1T1   A2,*A0
        AND     .L1     A2,1,A4             ; С‡РµСЂРµРґРѕРІР°РЅРёРµ 0/1
        MVKL    .S2     0xC00CD3B4,B1
        MVKH    .S2     0xC00CD3B4,B1
        B       .S2     B1
        ADDKPC  .S2     check_lcd,B3,4
check_lcd:
        MVKL    .S1     0x80000300,A0
        MVKH    .S1     0x80000300,A0
        LDBU    .D1T1   *+A0(1),A1
        NOP     4
  [!A1] B       .S1     eval_screen
        NOP     5
        SUB     .L1     A1,1,A1
        STB     .D1T1   A1,*+A0(1)
        AND     .L1     A1,1,A4             ; С‡РµСЂРµРґРѕРІР°РЅРёРµ 0/1
        MVKL    .S2     0xC00CD3E0,B1
        MVKH    .S2     0xC00CD3E0,B1
        B       .S2     B1
        ADDKPC  .S2     eval_screen,B3,4
eval_screen:
        LDW     .D2T2   *+B15(8),B0         ; screen id
        LDW     .D2T1   *+B15(4),A4         ; events (Event_pend result)
        NOP     4
        MV      .L1     A4,A1
  [B0]  B       .S1     done                ; other screens: the result as it is
        NOP     5
  [!A1] MVK     .S1     EV_REDRAW,A4        ; play screen, timed out: redraw
done:
        LDW     .D2T2   *++B15(16),B3
        NOP     4
        B       .S2     B3
        NOP     5
