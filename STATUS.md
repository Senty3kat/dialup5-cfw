## Русский

Версия `5.92`. Это эталонная сборка `DU5-smart-ui-cached`. Поддерживаются Zoom MS-60B, MS-50G и MS-70CDR. Эмуляторная проверка проводилась на MS-70CDR 2.10; отдельные проверки на MS-60B и MS-50G не проводились.

Разгон даёт около 35% производительности. Применяются только хуки из `HOOKS.md`.

Актуальная сборка включает `cat6 + smart-ui + expr + zdl60 + fastanim + arena-expand`. Проверка в эмуляторе пройдена: `halted=0`, `underruns=0`, `overruns=0`, EDMA errors=0. Проверка на железе ожидается.

SHA256 актуального установщика: `6BA084B99E1D9F4E2E080050E9BEA874F23D1773110E943A56CF0D09F194AC58`.

Отдельный релиз и тег для 5.92 не создавались; актуальный установщик лежит в `firmware/dialup5-cfw.exe`.

## English

Version `5.92`. This is the reference `DU5-smart-ui-cached` build. Zoom MS-60B, MS-50G and MS-70CDR are supported. Emulator verification was performed on MS-70CDR 2.10; separate checks on MS-60B and MS-50G were not performed.

Overclocking gives about 35% more performance. Only the hooks listed in `HOOKS.md` are used.

The current build includes `cat6 + smart-ui + expr + zdl60 + fastanim + arena-expand`. Emulator verification passed: `halted=0`, `underruns=0`, `overruns=0`, EDMA errors=0. Hardware A/B is still pending.

Current installer SHA256: `6BA084B99E1D9F4E2E080050E9BEA874F23D1773110E943A56CF0D09F194AC58`.

No separate 5.92 release or tag was created; the current installer is in `firmware/dialup5-cfw.exe`.
