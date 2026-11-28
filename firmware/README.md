## Русский

Версия `5.90`. Поддерживаются Zoom MS-60B, MS-50G и MS-70CDR. Проверка сборки проводилась в эмуляторе на MS-70CDR 2.10; проверка на железе ожидается.

| Файл | Описание |
|---|---|
| `dialup5-cfw.exe` | Актуальный установщик |
| `bin/` | Четыре изменённых BIN-образа |

SHA256: `30C6509E3EAE7B3FFB3E445770F747C1060A798F0FA232022BAAA4EF6E73F33F`.

Сборка включает `dialup-arena-expand`: эффект запрашивает обычный `ctx[3]`, а прошивка выделяет `0xF0800` на слот — родную арену и равную долю region 3. Это около 5.58 с моно-сэмплов на слот.

## English

Version `5.90`. Zoom MS-60B, MS-50G and MS-70CDR are supported. The build was verified in the emulator on MS-70CDR 2.10; hardware A/B is still pending.

| File | Description |
|---|---|
| `dialup5-cfw.exe` | Current installer |
| `bin/` | Four modified BIN images |

SHA256: `30C6509E3EAE7B3FFB3E445770F747C1060A798F0FA232022BAAA4EF6E73F33F`.

The build includes `dialup-arena-expand`: an effect requests the ordinary `ctx[3]`, while the firmware allocates `0xF0800` per slot — the native arena plus an equal region-3 share. That is about 5.58 s of mono sample memory per slot.
