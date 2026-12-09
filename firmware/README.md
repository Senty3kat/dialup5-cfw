## Русский

Версия `5.92`. Это эталонная сборка `DU5-smart-ui-cached`: те же хуки, что и в проверенной базе 5.91, плюс динамический UI и пропуск холостой перерисовки. Поддерживаются Zoom MS-50G, MS-60B и MS-70CDR. Проверка сборки проводилась в эмуляторе на MS-70CDR 2.10; проверка на железе ожидается.

| Файл | Описание |
|---|---|
| `dialup5-cfw.exe` | Актуальный установщик |
| `DialUp-CFW-5.92-oc456-ms70cdr-2.10.exe` | Тот же установщик с именем по версии |
| `bin/` | Четыре изменённых BIN-образа |

SHA256: `9C7E7F6B891DCB30555B26908017CE71A2648375FD06A00B5DF3C8054236A202`.

Сборка включает `cat6 + smart-ui + expr + zdl60 + fastanim + arena-expand`, финальные SDRAM-тайминги, `mirror-min` и разгон `456/152`. `arena-expand` использует одноразовый патч с возвратом исходного `CALLP`.

## English

Version `5.92`. This is the reference `DU5-smart-ui-cached` build: the same hooks as the verified 5.91 base plus dynamic UI FPS and idle redraw skip. Zoom MS-50G, MS-60B and MS-70CDR are supported. The build was verified in the emulator on MS-70CDR 2.10; hardware A/B is still pending.

| File | Description |
|---|---|
| `dialup5-cfw.exe` | Current installer |
| `DialUp-CFW-5.92-oc456-ms70cdr-2.10.exe` | Same installer, named by version |
| `bin/` | Four modified BIN images |

SHA256: `9C7E7F6B891DCB30555B26908017CE71A2648375FD06A00B5DF3C8054236A202`.

The build includes `cat6 + smart-ui + expr + zdl60 + fastanim + arena-expand`, final SDRAM timings, `mirror-min` and `456/152` overclock. `arena-expand` uses a one-time patch with original `CALLP` restore.
