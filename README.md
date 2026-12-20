# DialUp CFW 5.93

## Русский

Кастомная прошивка для Zoom MS-50G, MS-60B и MS-70CDR. Собирается из исходников репозитория на базе стокового updater 2.10; готовый установщик — в `firmware/`.

Версия в меню педали: `DU5.93`. Это эталонная сборка `DU5-mirror-edma`: динамический UI и пропуск холостой перерисовки при том же наборе хуков, что и в базовой прошивке.

### Изменения относительно стока

| Хук | Эффект | Реализация |
|---|---|---|
| `dialup-version` | версия `DU5.93` | патч строки версии |
| `dialup-logo` | логотип `DIAL-UP 5.9` | графика в `BIN/133` |
| `dialup-nodsplimit` | снят лимит `DSP Full` | патч проверки стоимости |
| `dialup-oc456` | ядро 456 МГц, SDRAM 152 МГц, LCD SPI 45,6 МГц (`h0001`), ADC SPI1 38 МГц | патч частот и делителей; SDRAM выше паспорта `-7`, частоты SPI подтверждены на железе |
| `dialup-sdram-timing` | CL2, tRFC7, tRAS6, tRC10, tRCD2, tRP2, tWR1, tRRD1, tRAS_MAX10 | значения в `oc_boot.asm`, применяются до входа в ОС |
| `dialup-cat6` | категории в стиле MS-50G | таблица и обработчик экрана |
| `dialup-smart-ui` | динамическая частота UI и пропуск холостой перерисовки | код `0xC00F4800`; `LASTTS` в кэше, статус в C10 |
| `dialup-expr` | АЦП батареи в `B14[115]` | хук задачи ОС |
| `dialup-zdl60` | пул 64 КиБ, `0xC0198000..0xC01EFFFF` | таблицы размера и адресов |
| `dialup-fastanim` | быстрая анимация | меньшая задержка шагов |
| `dialup-arena-expand` | эффект запрашивает обычный `ctx[3]` и получает расширенную арену | одноразовый патч таблицы и возврат исходного `CALLP` |
| `dialup-arena-clear-final-cache` | очистка арены слота при установке эффекта | патч `0xC00D7B40`, очистка арены и сброс L1D/L2/L1P |
| `dialup-ui-data-mirror` | шрифты, глифы, иконки и категории в некэшируемом зеркале | данные и 17 записей `MVKH`, без трамплина |
| `dialup-tapchain` | футсвич: Play → Tap Tempo → Tuner, выход из Tuner одиночным нажатием | патчи `0xC00ACFC0`, `0xC00ACAB8`, `0xC00AC920`; `HOLD FOR` принудительно `TEMPO` при открытом экране темпа |

Полный список — [HOOKS.md](HOOKS.md). Текущее состояние проверок — [STATUS.md](STATUS.md). Правила сборки ZDL для DU 5.93 — [ZDL-RULES-DU590.md](docs/ZDL-RULES-DU590.md).

Сравнение DU5 5.93 со стоком по ёмкости и ресурсу эффектов — [DU5_593_RESOURCE_COMPARE.md](docs/DU5_593_RESOURCE_COMPARE.md). Числа нагрузки получены в эмуляторе `c6xboot`; пороги срыва звука и работоспособность эффектов сверены с железными прогонами.

### Файлы

| Путь | Назначение |
|---|---|
| `firmware/dialup5-cfw.exe` | установщик — [скачать](https://github.com/Senty3kat/dialup5-cfw/raw/master/firmware/dialup5-cfw.exe) |
| `firmware/bin/` | четыре изменённых BIN-образа |

SHA256 установщика: `FE273DD428A6D0068BB91C1CAE007848697D2992785BC30A2073009BCA917C15`.

Готовый установщик 5.93 лежит в `firmware/` и доступен по прямой ссылке выше. Создан отдельный релиз `v5.93`; состав и проверки описаны в [RELEASE-5.93.md](RELEASE-5.93.md).

### Сборка

```powershell
$env:ZOOM_UPDATER_70CDR = 'C:\zoom\ZOOM MS-70CDR v2.10 Updater.exe'
$env:ZOOM_MS_MIDISTOMP = 'C:\zoom\ext\zoom-ms-midistomp'
$env:ZOOM_MS_MODDING = 'C:\zoom\ext\zoom-ms-modding'
python -I src\build_dialup4.py --no-bump --hooks=dialup-cat6,dialup-smart-ui,dialup-expr,dialup-zdl60,dialup-fastanim,dialup-arena-expand,dialup-arena-clear-final-cache,dialup-ui-data-mirror,dialup-tapchain
```

### Проверка и откат

Проверено в эмуляторе на MS-70CDR 2.10: `halted=0`, `underruns=0`, `overruns=0`, EDMA errors=0. Работоспособность на железе подтверждена пользователем. Для MS-60B и MS-50G поддержка заявлена, отдельное тестирование не проводилось.

Сборку стоит прогнать в [эмуляторе](https://github.com/Senty3kat/zoom-ms-emulator) до прошивки: это дешевле, чем восстанавливать педаль после неудачной прошивки. Для отката — UP+DOWN и стоковый updater.

### Источники и лицензия

Использованы наработки проектов:

- [repeat98/ZoomMultistompZDL](https://github.com/repeat98/ZoomMultistompZDL)
- [themanro/ZoomMultistompZDL](https://github.com/themanro/ZoomMultistompZDL)
- [matujuice/zoom-ms-midistomp](https://github.com/matujuice/zoom-ms-midistomp)

Исходники распространяются по GPL-3.0-or-later, см. [LICENSE](LICENSE).

## English

Custom firmware for Zoom MS-50G, MS-60B and MS-70CDR. Built from source on top of the stock 2.10 updater; the ready installer is in `firmware/`.

Version shown on the pedal: `DU5.93`. This is the reference `DU5-mirror-edma` build: dynamic UI FPS and idle redraw skip with the same hook set as the base firmware.

### Changes

| Hook | Effect | Implementation |
|---|---|---|
| `dialup-version` | version `DU5.93` | version-string patch |
| `dialup-logo` | `DIAL-UP 5.9` logo | graphics in `BIN/133` |
| `dialup-nodsplimit` | removes the `DSP Full` limit | cost-check patch |
| `dialup-oc456` | 456 MHz core, 152 MHz SDRAM, 45.6 MHz LCD SPI (`h0001`), 38 MHz ADC SPI1 | frequency and divider patch; SDRAM above `-7` spec, SPI clocks confirmed on hardware |
| `dialup-sdram-timing` | CL2, tRFC7, tRAS6, tRC10, tRCD2, tRP2, tWR1, tRRD1, T_RAS_MAX10 | values in `oc_boot.asm`, applied before the OS entry |
| `dialup-cat6` | MS-50G-style category screen | tile table and screen handler |
| `dialup-smart-ui` | dynamic UI FPS and idle redraw skip | code at `0xC00F4800`; `LASTTS` cached, status in C10 |
| `dialup-expr` | expression ADC in `B14[115]` | code in C10 through a minimal wrapper, one-shot EDMA proof on channel 31 |
| `dialup-zdl60` | 64 KiB pool, `0xC0198000..0xC01EFFFF` | size and address tables |
| `dialup-fastanim` | fast animation | shorter step delay |
| `dialup-arena-expand` | an effect requests ordinary `ctx[3]` and receives an expanded arena | one-time table patch without L2 table, original `CALLP` restore |
| `dialup-arena-clear-final-cache` | clears the slot arena when an effect is installed | patch at `0xC00D7B40`, arena clearing and L1D/L2/L1P flush |
| `dialup-ui-data-mirror` | fonts, glyphs, icons and category strings in the uncached mirror | data and 17 `MVKH` writes, no trampoline |
| `dialup-tapchain` | footswitch: Play -> Tap Tempo -> Tuner, single press exits Tuner | patches at `0xC00ACFC0`, `0xC00ACAB8`, `0xC00AC920`; forces `HOLD FOR = TEMPO` while the tempo screen is open |

Full list: [HOOKS.md](HOOKS.md). Current test status: [STATUS.md](STATUS.md). ZDL build rules for DU 5.93: [ZDL-RULES-DU590.md](docs/ZDL-RULES-DU590.md).

Resource and effect-capacity comparison against stock: [DU5_593_RESOURCE_COMPARE.md](docs/DU5_593_RESOURCE_COMPARE.md). Performance numbers come from the `c6xboot` emulator; audible thresholds and effect compatibility were cross-checked on hardware.

### Files

| Path | Purpose |
|---|---|
| `firmware/dialup5-cfw.exe` | installer — [download](https://github.com/Senty3kat/dialup5-cfw/raw/master/firmware/dialup5-cfw.exe) |
| `firmware/bin/` | four modified BIN images |

Installer SHA256: `FE273DD428A6D0068BB91C1CAE007848697D2992785BC30A2073009BCA917C15`.

The 5.93 installer is in `firmware/` and available through the direct link above. The separate `v5.93` release was created; details are in [RELEASE-5.93.md](RELEASE-5.93.md).

### Build

```powershell
$env:ZOOM_UPDATER_70CDR = 'C:\zoom\ZOOM MS-70CDR v2.10 Updater.exe'
$env:ZOOM_MS_MIDISTOMP = 'C:\zoom\ext\zoom-ms-midistomp'
$env:ZOOM_MS_MODDING = 'C:\zoom\ext\zoom-ms-modding'
python -I src\build_dialup4.py --no-bump --hooks=dialup-cat6,dialup-smart-ui,dialup-expr,dialup-zdl60,dialup-fastanim,dialup-arena-expand,dialup-arena-clear-final-cache,dialup-ui-data-mirror,dialup-tapchain
```

### Verification and rollback

Verified in the emulator on MS-70CDR 2.10: `halted=0`, `underruns=0`, `overruns=0`, EDMA errors=0. Hardware operation was confirmed by the user. Support for MS-60B and MS-50G is declared, but separate testing was not performed.

Run the build in the [emulator](https://github.com/Senty3kat/zoom-ms-emulator) before flashing: it is cheaper than recovering a pedal after a bad flash. For rollback use UP+DOWN and the stock updater.

### Credits and license

The work uses results from these projects:

- [repeat98/ZoomMultistompZDL](https://github.com/repeat98/ZoomMultistompZDL)
- [themanro/ZoomMultistompZDL](https://github.com/themanro/ZoomMultistompZDL)
- [matujuice/zoom-ms-midistomp](https://github.com/matujuice/zoom-ms-midistomp)

Sources are GPL-3.0-or-later, see [LICENSE](LICENSE).
