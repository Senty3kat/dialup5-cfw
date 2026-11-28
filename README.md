# DialUp CFW 5.90

Кастомная прошивка для Zoom MS-50G, MS-60B и MS-70CDR. Собирается из исходников репозитория на базе стокового updater 2.10; готовый установщик — в `firmware/`.

Версия в меню педали: `DU5.90`.

## Изменения относительно стока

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
| `dialup-zdl60` | пул 64 КиБ, `0xC0700000..0xC075FFFF`; большие эффекты нельзя использовать в 6-м слоте | таблицы размера и адресов |
| `dialup-fastanim` | быстрая анимация | меньшая задержка шагов |

Полный список — [HOOKS.md](HOOKS.md). Текущее состояние проверок — [STATUS.md](STATUS.md).

## Файлы

| Путь | Назначение |
|---|---|
| `firmware/dialup5-cfw.exe` | установщик — [скачать](https://github.com/Senty3kat/dialup5-cfw/raw/master/firmware/dialup5-cfw.exe) |
| `firmware/bin/` | четыре изменённых BIN-образа |

Готовый установщик также доступен в [релизе v5.90](https://github.com/Senty3kat/dialup5-cfw/releases/tag/v5.90).

## Сборка

```powershell
$env:ZOOM_UPDATER_70CDR = 'C:\zoom\ZOOM MS-70CDR v2.10 Updater.exe'
$env:ZOOM_MS_MIDISTOMP = 'C:\zoom\ext\zoom-ms-midistomp'
$env:ZOOM_MS_MODDING = 'C:\zoom\ext\zoom-ms-modding'
python -I src\build_dialup4.py --no-bump --hooks=dialup-cat6,dialup-fps,dialup-expr,dialup-adcfast,dialup-battfix,dialup-zdl60,dialup-fastanim
```

Файл `src\version.txt` задаёт версию; `--no-bump` сохраняет `5.90`.

## Проверка и откат

Проверено на MS-60B и MS-70CDR. Для MS-50G поддержка заявлена, тестирование не проводилось.

Сборку стоит прогнать в [эмуляторе](https://github.com/Senty3kat/zoom-ms-emulator) до прошивки: это дешевле, чем восстанавливать педаль после неудачной прошивки. Для отката — UP+DOWN и стоковый updater.

## Источники и лицензия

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
| `dialup-zdl60` | 64 KiB pool, `0xC0700000..0xC075FFFF`; large effects cannot be used in slot 6 | size and address tables |
| `dialup-fastanim` | fast animation | shorter step delay |

Full list: [HOOKS.md](HOOKS.md). Current test status: [STATUS.md](STATUS.md).

### Files

| Path | Purpose |
|---|---|
| `firmware/dialup5-cfw.exe` | installer — [download](https://github.com/Senty3kat/dialup5-cfw/raw/master/firmware/dialup5-cfw.exe) |
| `firmware/bin/` | four modified BIN images |

The installer is also attached to the [v5.90 release](https://github.com/Senty3kat/dialup5-cfw/releases/tag/v5.90).

### Build

```powershell
$env:ZOOM_UPDATER_70CDR = 'C:\zoom\ZOOM MS-70CDR v2.10 Updater.exe'
$env:ZOOM_MS_MIDISTOMP = 'C:\zoom\ext\zoom-ms-midistomp'
$env:ZOOM_MS_MODDING = 'C:\zoom\ext\zoom-ms-modding'
python -I src\build_dialup4.py --no-bump --hooks=dialup-cat6,dialup-fps,dialup-expr,dialup-adcfast,dialup-battfix,dialup-zdl60,dialup-fastanim
```

`src\version.txt` sets the version; `--no-bump` keeps `5.90`.

### Testing and rollback

Tested on MS-60B and MS-70CDR. MS-50G is listed as supported but has not been tested.

Run the build in the [emulator](https://github.com/Senty3kat/zoom-ms-emulator) before flashing. To roll back: UP+DOWN and the stock updater.

### Credits and license

Based on work from:

- [repeat98/ZoomMultistompZDL](https://github.com/repeat98/ZoomMultistompZDL)
- [themanro/ZoomMultistompZDL](https://github.com/themanro/ZoomMultistompZDL)
- [matujuice/zoom-ms-midistomp](https://github.com/matujuice/zoom-ms-midistomp)

Sources are licensed GPL-3.0-or-later, see [LICENSE](LICENSE).

## Экосистема / Related projects

Другие проекты по Zoom MS:
- [zoom-ms-emulator](https://github.com/Senty3kat/zoom-ms-emulator) — эмулятор C674x: прошивка, интерфейс, звук и MIDI на ПК
- [zdl-pseudo](https://github.com/Senty3kat/zdl-pseudo) — декодер ZDL в псевдокод для анализа эффектов
- [Vocowder-ZDL-MS70CDR](https://github.com/Senty3kat/Vocowder-ZDL-MS70CDR) — вокодер для MS-70CDR в формате ZDL
- [zoom-ms-doom-cfw](https://github.com/Senty3kat/zoom-ms-doom-cfw) — Doom на педали Zoom MultiStomp
- [sForm-ZDL-MS70CDR](https://github.com/Senty3kat/sForm-ZDL-MS70CDR) — LFO, дрон и синтезатор для MS-70CDR
- [XDuck-ZDL-MS70CDR](https://github.com/Senty3kat/XDuck-ZDL-MS70CDR) — дак-эффект и гейт для MS-70CDR
