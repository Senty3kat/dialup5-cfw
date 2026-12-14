## Русский

Версия `5.92`. Это эталонная сборка `DU5-mirror-edma`. Поддерживаются Zoom MS-60B, MS-50G и MS-70CDR. Эмуляторная проверка проводилась на MS-70CDR 2.10; отдельные проверки на MS-60B и MS-50G не проводились.

Разгон даёт около 35% производительности. Применяются только хуки из `HOOKS.md`.

Актуальная сборка включает `cat6 + smart-ui + expr + zdl60 + fastanim + arena-expand + ui-data-mirror`, финальные SDRAM-тайминги, зеркало кода и данных C10, разгон `456/152`, SPI LCD 45,6 МГц с `h0001`, SPI флеш 45,6 МГц и SPI1 ADC 38 МГц. `arena-expand` работает без L2-таблицы. Проверка в эмуляторе пройдена: `halted=0`, `underruns=0`, `overruns=0`, EDMA errors=0. Работоспособность на железе подтверждена пользователем.

SHA256 актуального установщика: `34556013B713FF124DA9067DE4205993154B5135853D6443CD8E8916554D4F1A`.

Отдельный релиз и тег для 5.92 не создавались; актуальный установщик лежит в `firmware/dialup5-cfw.exe`.

## English

Version `5.92`. This is the reference `DU5-mirror-edma` build. Zoom MS-60B, MS-50G and MS-70CDR are supported. Emulator verification was performed on MS-70CDR 2.10; separate checks on MS-60B and MS-50G were not performed.

Overclocking gives about 35% more performance. Only the hooks listed in `HOOKS.md` are used.

The current build includes `cat6 + smart-ui + expr + zdl60 + fastanim + arena-expand + ui-data-mirror`, final SDRAM timings, C10 code/data mirror, `456/152` overclock, 45.6 MHz LCD SPI with `h0001`, 45.6 MHz flash SPI and 38 MHz ADC SPI1. `arena-expand` runs without the L2 table. Emulator verification passed: `halted=0`, `underruns=0`, `overruns=0`, EDMA errors=0. Hardware operation was confirmed by the user.

Current installer SHA256: `34556013B713FF124DA9067DE4205993154B5135853D6443CD8E8916554D4F1A`.

No separate 5.92 release or tag was created; the current installer is in `firmware/dialup5-cfw.exe`.
