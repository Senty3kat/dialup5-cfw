## Русский

Версия `5.93`. Это эталонная сборка `DU5-mirror-edma`: те же хуки, что и в проверенной базе 5.91, плюс динамический UI и пропуск холостой перерисовки. Поддерживаются Zoom MS-50G, MS-60B и MS-70CDR. Проверка сборки проводилась в эмуляторе на MS-70CDR 2.10; работоспособность на железе подтверждена пользователем.

| Файл | Описание |
|---|---|
| `dialup5-cfw.exe` | Актуальный установщик |
| `DialUp-CFW-5.93-oc456-ms70cdr-2.10.exe` | Тот же установщик с именем по версии |
| `bin/` | Четыре изменённых BIN-образа |

SHA256: `E74482B10BC92BEF92F991E2C4E9453073CDC384FA1E244498651575AE7A2305`.

Сборка включает `cat6 + smart-ui + expr + zdl60 + fastanim + arena-expand + arena-clear-final-cache + ui-data-mirror + tapchain`, финальные SDRAM-тайминги, зеркало кода и данных C10, разгон `456/152` и частоты SPI: LCD 45,6 МГц с `h0001`, флеш 45,6 МГц, ADC 38 МГц. `arena-expand` использует одноразовый патч без L2-таблицы и возврат исходного `CALLP`; `arena-clear-final-cache` очищает арену при установке эффекта; `tapchain` включает цепочку футсвича Play → Tap Tempo → Tuner.

## English

Version `5.93`. This is the reference `DU5-mirror-edma` build: the same hooks as the verified 5.91 base plus dynamic UI FPS and idle redraw skip. Zoom MS-50G, MS-60B and MS-70CDR are supported. The build was verified in the emulator on MS-70CDR 2.10; hardware operation was confirmed by the user.

| File | Description |
|---|---|
| `dialup5-cfw.exe` | Current installer |
| `DialUp-CFW-5.93-oc456-ms70cdr-2.10.exe` | Same installer, named by version |
| `bin/` | Four modified BIN images |

SHA256: `E74482B10BC92BEF92F991E2C4E9453073CDC384FA1E244498651575AE7A2305`.

The build includes `cat6 + smart-ui + expr + zdl60 + fastanim + arena-expand + arena-clear-final-cache + ui-data-mirror + tapchain`, final SDRAM timings, C10 code/data mirror and `456/152` overclock. `arena-expand` uses a one-time patch with original `CALLP` restore; `arena-clear-final-cache` clears the arena when an effect is installed; `tapchain` enables the Play -> Tap Tempo -> Tuner footswitch chain.
