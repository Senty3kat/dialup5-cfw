## Русский

Версия `5.92`. Это эталонная сборка `DU5-smart-ui-cached`: те же хуки, что и в проверенной базе 5.91, плюс динамический UI и пропуск холостой перерисовки. Поддерживаются Zoom MS-50G, MS-60B и MS-70CDR. Проверка сборки проводилась в эмуляторе на MS-70CDR 2.10; проверка на железе ожидается.

| Файл | Описание |
|---|---|
| `dialup5-cfw.exe` | Актуальный установщик |
| `DialUp-CFW-5.92-oc408-ms70cdr-2.10.exe` | Тот же установщик с именем по версии |
| `bin/` | Четыре изменённых BIN-образа |

SHA256: `6BA084B99E1D9F4E2E080050E9BEA874F23D1773110E943A56CF0D09F194AC58`.

Сборка включает `cat6 + smart-ui + expr + zdl60 + fastanim + arena-expand` и базовые `version/logo/nodsplimit/oc408`. Тайминговые и зеркальные эксперименты в неё не входят.

## English

Version `5.92`. This is the reference `DU5-smart-ui-cached` build: the same hooks as the verified 5.91 base plus dynamic UI FPS and idle redraw skip. Zoom MS-50G, MS-60B and MS-70CDR are supported. The build was verified in the emulator on MS-70CDR 2.10; hardware A/B is still pending.

| File | Description |
|---|---|
| `dialup5-cfw.exe` | Current installer |
| `DialUp-CFW-5.92-oc408-ms70cdr-2.10.exe` | Same installer, named by version |
| `bin/` | Four modified BIN images |

SHA256: `6BA084B99E1D9F4E2E080050E9BEA874F23D1773110E943A56CF0D09F194AC58`.

The build includes `cat6 + smart-ui + expr + zdl60 + fastanim + arena-expand` and the base `version/logo/nodsplimit/oc408` hooks. Timing and memory-mirror experiments are not included.
