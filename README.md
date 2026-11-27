# DialUp CFW 5.90

## Русский

Кастомная прошивка для Zoom MS-60B, MS-50G и MS-70CDR.

Версия: `5.90`.

### Отличия от стока

| Хук | Что делает | Как реализовано |
|---|---|---|
| `dialup-version` | Версия `DU5.90` | Патч строки версии |
| `dialup-logo` | Новый логотип с надписью `DIAL-UP 5.9` | Графика в `BIN/133` |
| `dialup-nodsplimit` | Снято ограничение `DSP Full` | Патч проверки стоимости |
| `dialup-oc408` | Ядро 408 МГц, прирост около 35% | Патч частот и делителей |
| `dialup-cat6` | Экран категорий в стиле прошивки MS-50G | Таблица и обработчик экрана |
| `dialup-fps` | Перерисовка около 30 кадров в секунду | `FPS_TICKS=7` |
| `dialup-expr` | Значение АЦП батареи в `B14[115]` | Хук задачи ОС |
| `dialup-adcfast` | Опрос АЦП 62,5 Гц | Изменение счётчика цикла |
| `dialup-battfix` | Индикатор батареи | Фиксированное значение |
| `dialup-zdl60` | Пул 64 КиБ, адреса `0xC0198000..0xC01EFFFF` | Таблицы размера и адресов |
| `dialup-fastanim` | Быстрая анимация | Меньшая задержка шагов |

### Файлы

| Путь | Описание |
|---|---|
| `firmware/dialup5-cfw.exe` | Установщик |

[Скачать установщик](https://github.com/Senty3kat/dialup5-cfw/raw/master/firmware/dialup5-cfw.exe)

Изменённые `BIN`-файлы находятся в `firmware/bin/`.

### Сборка

```powershell
$env:ZOOM_UPDATER_70CDR = 'C:\zoom\ZOOM MS-70CDR v2.10 Updater.exe'
$env:ZOOM_MS_MIDISTOMP = 'C:\zoom\ext\zoom-ms-midistomp'
$env:ZOOM_MS_MODDING = 'C:\zoom\ext\zoom-ms-modding'
python -I src\build_dialup4.py --no-bump --hooks=dialup-cat6,dialup-fps,dialup-expr,dialup-adcfast,dialup-battfix,dialup-zdl60,dialup-fastanim
```

### Благодарности

Значительная часть инструментов и решений заимствована из этих проектов:

- [repeat98/ZoomMultistompZDL](https://github.com/repeat98/ZoomMultistompZDL)
- [themanro/ZoomMultistompZDL](https://github.com/themanro/ZoomMultistompZDL)
- [matujuice/zoom-ms-midistomp](https://github.com/matujuice/zoom-ms-midistomp)

### Безопасность и лицензия

Не прошивайте непроверенную сборку. Откат: UP+DOWN и стоковый updater.
Исходники распространяются по GPL-3.0-or-later, см. `LICENSE`.

## English

Custom firmware for Zoom MS-60B, MS-50G and MS-70CDR.

Version: `5.90`.

### Differences from stock

| Hook | What it does | How it is implemented |
|---|---|---|
| `dialup-version` | Version `DU5.90` | Version-string patch |
| `dialup-logo` | New logo with `DIAL-UP 5.9` | Graphics in `BIN/133` |
| `dialup-nodsplimit` | Removes the `DSP Full` limit | Cost-check patch |
| `dialup-oc408` | Core 408 MHz, about 35% faster | Frequency and divider patch |
| `dialup-cat6` | Category screen in MS-50G firmware style | Tile table and screen handler |
| `dialup-fps` | Redraw at about 30 frames per second | `FPS_TICKS=7` |
| `dialup-expr` | Battery ADC value in `B14[115]` | OS task hook |
| `dialup-adcfast` | ADC polled at 62.5 Hz | Loop counter change |
| `dialup-battfix` | Battery indicator | Fixed value |
| `dialup-zdl60` | 64 KiB pool, addresses `0xC0198000..0xC01EFFFF` | Size and address tables |
| `dialup-fastanim` | Fast animation | Shorter step delay |

### Files

| Path | Description |
|---|---|
| `firmware/dialup5-cfw.exe` | Installer |

[Download installer](https://github.com/Senty3kat/dialup5-cfw/raw/master/firmware/dialup5-cfw.exe)

The modified `BIN` files are in `firmware/bin/`.

### Build

```powershell
$env:ZOOM_UPDATER_70CDR = 'C:\zoom\ZOOM MS-70CDR v2.10 Updater.exe'
$env:ZOOM_MS_MIDISTOMP = 'C:\zoom\ext\zoom-ms-midistomp'
$env:ZOOM_MS_MODDING = 'C:\zoom\ext\zoom-ms-modding'
python -I src\build_dialup4.py --no-bump --hooks=dialup-cat6,dialup-fps,dialup-expr,dialup-adcfast,dialup-battfix,dialup-zdl60,dialup-fastanim
```

### Credits

Much of the tooling and many solutions were taken from these projects:

- [repeat98/ZoomMultistompZDL](https://github.com/repeat98/ZoomMultistompZDL)
- [themanro/ZoomMultistompZDL](https://github.com/themanro/ZoomMultistompZDL)
- [matujuice/zoom-ms-midistomp](https://github.com/matujuice/zoom-ms-midistomp)

### Safety and license

Do not flash an unverified build. Rollback: UP+DOWN and the stock updater.
Sources are GPL-3.0-or-later, see `LICENSE`.
