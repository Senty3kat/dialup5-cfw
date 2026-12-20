## Русский

Версия `5.93`. Это эталонная сборка `DU5-mirror-edma`. Поддерживаются Zoom MS-60B, MS-50G и MS-70CDR. Эмуляторная проверка проводилась на MS-70CDR 2.10; отдельные проверки на MS-60B и MS-50G не проводились.

Разгон даёт около 35% производительности. Применяются только хуки из `HOOKS.md`.

Актуальная сборка включает `cat6 + smart-ui + expr + zdl60 + fastanim + arena-expand + arena-clear-final-cache + ui-data-mirror + tapchain`, финальные SDRAM-тайминги, зеркало кода и данных C10, разгон `456/152`, SPI LCD 45,6 МГц с `h0001`, SPI флеш 45,6 МГц и SPI1 ADC 38 МГц. `arena-expand` работает без L2-таблицы. Проверка в эмуляторе пройдена: `halted=0`, `underruns=0`, `overruns=0`, EDMA errors=0, патч `C00D7B40: 1037D812`. Работоспособность на железе подтверждена пользователем, включая `arena-clear-final-cache`.

SHA256 актуального установщика: `FE273DD428A6D0068BB91C1CAE007848697D2992785BC30A2073009BCA917C15`.

Создан релиз `v5.93` с тегом; актуальный установщик лежит в `firmware/dialup5-cfw.exe`.

## English

Version `5.93`. This is the reference `DU5-mirror-edma` build. Zoom MS-60B, MS-50G and MS-70CDR are supported. Emulator verification was performed on MS-70CDR 2.10; separate checks on MS-60B and MS-50G were not performed.

Overclocking gives about 35% more performance. Only the hooks listed in `HOOKS.md` are used.

The current build includes `cat6 + smart-ui + expr + zdl60 + fastanim + arena-expand + arena-clear-final-cache + ui-data-mirror + tapchain`, final SDRAM timings, C10 code/data mirror, `456/152` overclock, 45.6 MHz LCD SPI with `h0001`, 45.6 MHz flash SPI and 38 MHz ADC SPI1. `arena-expand` runs without the L2 table. Emulator verification passed: `halted=0`, `underruns=0`, `overruns=0`, EDMA errors=0, patch `C00D7B40: 1037D812`. Hardware operation was confirmed by the user, including `arena-clear-final-cache`.

Current installer SHA256: `FE273DD428A6D0068BB91C1CAE007848697D2992785BC30A2073009BCA917C15`.

The `v5.93` release and tag were created; the current installer is in `firmware/dialup5-cfw.exe`.
