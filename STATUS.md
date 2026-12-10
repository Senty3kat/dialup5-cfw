## Русский

Версия `5.92`. Это эталонная сборка `DU5-mirror-edma`. Поддерживаются Zoom MS-60B, MS-50G и MS-70CDR. Эмуляторная проверка проводилась на MS-70CDR 2.10; отдельные проверки на MS-60B и MS-50G не проводились.

Разгон даёт около 35% производительности. Применяются только хуки из `HOOKS.md`.

Актуальная сборка включает `cat6 + smart-ui + expr + zdl60 + fastanim + arena-expand + ui-data-mirror`, финальные SDRAM-тайминги, зеркало кода и данных C10, разгон `456/152`. Проверка в эмуляторе пройдена: `halted=0`, `underruns=0`, `overruns=0`, EDMA errors=0. Работоспособность на железе подтверждена пользователем.

SHA256 актуального установщика: `9AA206EEBA705C25E03E4ABA9734B8ADAC766BD175D49F425F97D86FBA323882`.

Отдельный релиз и тег для 5.92 не создавались; актуальный установщик лежит в `firmware/dialup5-cfw.exe`.

## English

Version `5.92`. This is the reference `DU5-mirror-edma` build. Zoom MS-60B, MS-50G and MS-70CDR are supported. Emulator verification was performed on MS-70CDR 2.10; separate checks on MS-60B and MS-50G were not performed.

Overclocking gives about 35% more performance. Only the hooks listed in `HOOKS.md` are used.

The current build includes `cat6 + smart-ui + expr + zdl60 + fastanim + arena-expand + ui-data-mirror`, final SDRAM timings, C10 code/data mirror and `456/152` overclock. Emulator verification passed: `halted=0`, `underruns=0`, `overruns=0`, EDMA errors=0. Hardware operation was confirmed by the user.

Current installer SHA256: `9AA206EEBA705C25E03E4ABA9734B8ADAC766BD175D49F425F97D86FBA323882`.

No separate 5.92 release or tag was created; the current installer is in `firmware/dialup5-cfw.exe`.
