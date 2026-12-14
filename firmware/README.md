## Русский

Версия `5.92`. Это эталонная сборка `DU5-mirror-edma`: те же хуки, что и в проверенной базе 5.91, плюс динамический UI и пропуск холостой перерисовки. Поддерживаются Zoom MS-50G, MS-60B и MS-70CDR. Проверка сборки проводилась в эмуляторе на MS-70CDR 2.10; работоспособность на железе подтверждена пользователем.

| Файл | Описание |
|---|---|
| `dialup5-cfw.exe` | Актуальный установщик |
| `DialUp-CFW-5.92-oc456-ms70cdr-2.10.exe` | Тот же установщик с именем по версии |
| `bin/` | Четыре изменённых BIN-образа |

SHA256: `34556013B713FF124DA9067DE4205993154B5135853D6443CD8E8916554D4F1A`.

Сборка включает `cat6 + smart-ui + expr + zdl60 + fastanim + arena-expand + ui-data-mirror`, финальные SDRAM-тайминги, зеркало кода и данных C10, разгон `456/152` и частоты SPI: LCD 45,6 МГц с `h0001`, флеш 45,6 МГц, ADC 38 МГц. `arena-expand` использует одноразовый патч без L2-таблицы и возврат исходного `CALLP`.

## English

Version `5.92`. This is the reference `DU5-mirror-edma` build: the same hooks as the verified 5.91 base plus dynamic UI FPS and idle redraw skip. Zoom MS-50G, MS-60B and MS-70CDR are supported. The build was verified in the emulator on MS-70CDR 2.10; hardware operation was confirmed by the user.

| File | Description |
|---|---|
| `dialup5-cfw.exe` | Current installer |
| `DialUp-CFW-5.92-oc456-ms70cdr-2.10.exe` | Same installer, named by version |
| `bin/` | Four modified BIN images |

SHA256: `34556013B713FF124DA9067DE4205993154B5135853D6443CD8E8916554D4F1A`.

The build includes `cat6 + smart-ui + expr + zdl60 + fastanim + arena-expand + ui-data-mirror`, final SDRAM timings, C10 code/data mirror and `456/152` overclock. `arena-expand` uses a one-time patch with original `CALLP` restore.
