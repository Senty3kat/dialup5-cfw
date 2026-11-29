# DialUp CFW 5.90

## Русский

Кастомная прошивка для Zoom MS-50G, MS-60B и MS-70CDR. Собирается из исходников репозитория на базе стокового updater 2.10; готовый установщик — в `firmware/`.

Версия в меню педали: `DU5.90`.

### Изменения относительно стока

| Хук | Эффект | Реализация |
|---|---|---|
| `dialup-version` | версия `DU5.90` | патч строки версии |
| `dialup-logo` | логотип `DIAL-UP 5.9` | графика в `BIN/133` |
| `dialup-nodsplimit` | снят лимит `DSP Full` | патч проверки стоимости |
| `dialup-oc408` | ядро 408 МГц, около +35% | патч частот и делителей |
| `dialup-cat6` | категории в стиле MS-50G | таблица и обработчик экрана |
| `dialup-fps` | перерисовка около 30 кадр/с | `FPS_TICKS=7` |
| `dialup-expr` | АЦП батареи в `B14[115]` | хук задачи ОС |
| `dialup-adcfast` | опрос АЦП 62,5 Гц | изменение счётчика цикла |
| `dialup-battfix` | индикатор батареи | фиксированное значение |
| `dialup-zdl60` | пул 64 КиБ, `0xC0198000..0xC01EFFFF` | таблицы размера и адресов |
| `dialup-fastanim` | быстрая анимация | меньшая задержка шагов |
| `dialup-arena-expand` | эффект запрашивает обычный `ctx[3]` и получает расширенную арену | одноразовый патч рабочей таблицы дескрипторов |

Полный список — [HOOKS.md](HOOKS.md). Текущее состояние проверок — [STATUS.md](STATUS.md). Правила сборки ZDL для DU 5.90 — [ZDL-RULES-DU590.md](docs/ZDL-RULES-DU590.md).

### Файлы

| Путь | Назначение |
|---|---|
| `firmware/dialup5-cfw.exe` | установщик — [скачать](https://github.com/Senty3kat/dialup5-cfw/raw/master/firmware/dialup5-cfw.exe) |
| `firmware/bin/` | четыре изменённых BIN-образа |

SHA256 установщика: `30C6509E3EAE7B3FFB3E445770F747C1060A798F0FA232022BAAA4EF6E73F33F`.

Готовый установщик также доступен в [релизе v5.90](https://github.com/Senty3kat/dialup5-cfw/releases/tag/v5.90). Релиз не пересобирался; актуальная сборка лежит в `firmware/`.

### Сборка

```powershell
$env:ZOOM_UPDATER_70CDR = 'C:\zoom\ZOOM MS-70CDR v2.10 Updater.exe'
$env:ZOOM_MS_MIDISTOMP = 'C:\zoom\ext\zoom-ms-midistomp'
$env:ZOOM_MS_MODDING = 'C:\zoom\ext\zoom-ms-modding'
python -I src\build_dialup4.py --no-bump --hooks=dialup-cat6,dialup-fps,dialup-expr,dialup-adcfast,dialup-battfix,dialup-zdl60,dialup-fastanim,dialup-arena-expand
```

### Проверка и откат

Проверено в эмуляторе на MS-70CDR 2.10: `halted=0`, `underruns=0`, `overruns=0`, EDMA errors=0. Для MS-60B и MS-50G поддержка заявлена, отдельное тестирование не проводилось.

Сборку стоит прогнать в [эмуляторе](https://github.com/Senty3kat/zoom-ms-emulator) до прошивки: это дешевле, чем восстанавливать педаль после неудачной прошивки. Для отката — UP+DOWN и стоковый updater.

### Источники и лицензия

Использованы наработки проектов:

- [repeat98/ZoomMultistompZDL](https://github.com/repeat98/ZoomMultistompZDL)
- [themanro/ZoomMultistompZDL](https://github.com/themanro/ZoomMultistompZDL)
- [matujuice/zoom-ms-midistomp](https://github.com/matujuice/zoom-ms-midistomp)

Исходники распространяются по GPL-3.0-or-later, см. [LICENSE](LICENSE).

## English

Custom firmware for Zoom MS-50G, MS-60B and MS-70CDR. Built from source on top of the stock 2.10 updater; the ready installer is in `firmware/`.

Version shown on the pedal: `DU5.90`.

### Changes

| Hook | Effect | Implementation |
|---|---|---|
| `dialup-version` | version `DU5.90` | version-string patch |
| `dialup-logo` | `DIAL-UP 5.9` logo | graphics in `BIN/133` |
| `dialup-nodsplimit` | removes the `DSP Full` limit | cost-check patch |
| `dialup-oc408` | 408 MHz core, about +35% | frequency and divider patch |
| `dialup-cat6` | MS-50G-style category screen | tile table and screen handler |
| `dialup-fps` | redraw at about 30 fps | `FPS_TICKS=7` |
| `dialup-expr` | battery ADC in `B14[115]` | OS task hook |
| `dialup-adcfast` | ADC polled at 62.5 Hz | loop counter change |
| `dialup-battfix` | battery indicator | fixed value |
| `dialup-zdl60` | 64 KiB pool, `0xC0198000..0xC01EFFFF` | size and address tables |
| `dialup-fastanim` | fast animation | shorter step delay |
| `dialup-arena-expand` | an effect requests ordinary `ctx[3]` and receives an expanded arena | one-time patch of the working descriptor table |

Full list: [HOOKS.md](HOOKS.md). Current test status: [STATUS.md](STATUS.md). ZDL build rules for DU 5.90: [ZDL-RULES-DU590.md](docs/ZDL-RULES-DU590.md).

### Files

| Path | Purpose |
|---|---|
| `firmware/dialup5-cfw.exe` | installer — [download](https://github.com/Senty3kat/dialup5-cfw/raw/master/firmware/dialup5-cfw.exe) |
| `firmware/bin/` | four modified BIN images |

Installer SHA256: `30C6509E3EAE7B3FFB3E445770F747C1060A798F0FA232022BAAA4EF6E73F33F`.

The installer is also attached to the [v5.90 release](https://github.com/Senty3kat/dialup5-cfw/releases/tag/v5.90). That release was not rebuilt; the current build is in `firmware/`.

### Build

```powershell
$env:ZOOM_UPDATER_70CDR = 'C:\zoom\ZOOM MS-70CDR v2.10 Updater.exe'
$env:ZOOM_MS_MIDISTOMP = 'C:\zoom\ext\zoom-ms-midistomp'
$env:ZOOM_MS_MODDING = 'C:\zoom\ext\zoom-ms-modding'
python -I src\build_dialup4.py --no-bump --hooks=dialup-cat6,dialup-fps,dialup-expr,dialup-adcfast,dialup-battfix,dialup-zdl60,dialup-fastanim,dialup-arena-expand
```

### Verification and rollback

Verified in the emulator on MS-70CDR 2.10: `halted=0`, `underruns=0`, `overruns=0`, EDMA errors=0. Support for MS-60B and MS-50G is declared, but separate testing was not performed.

Run the build in the [emulator](https://github.com/Senty3kat/zoom-ms-emulator) before flashing: it is cheaper than recovering a pedal after a bad flash. For rollback use UP+DOWN and the stock updater.

### Credits and license

The work uses results from these projects:

- [repeat98/ZoomMultistompZDL](https://github.com/repeat98/ZoomMultistompZDL)
- [themanro/ZoomMultistompZDL](https://github.com/themanro/ZoomMultistompZDL)
- [matujuice/zoom-ms-midistomp](https://github.com/matujuice/zoom-ms-midistomp)

Sources are GPL-3.0-or-later, see [LICENSE](LICENSE).
