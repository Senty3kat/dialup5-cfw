## Русский

| Хук | Что делает | Как реализовано |
|---|---|---|
| `dialup-version` | Версия `DU5.93` | Патч строки версии |
| `dialup-logo` | Новый логотип с надписью `DIAL-UP 5.9` | Графика в `BIN/133` |
| `dialup-nodsplimit` | Снято ограничение `DSP Full` | Патч проверки стоимости |
| `dialup-oc456` | Ядро 456 МГц, SDRAM 152 МГц, LCD SPI 45,6 МГц (`h0001`), ADC SPI1 38 МГц | Патч частот и делителей; SDRAM выше паспорта `-7`, частоты SPI подтверждены на железе |
| `dialup-sdram-timing` | CL2, tRFC7, tRAS6, tRC10, tRCD2, tRP2, tWR1, tRRD1, T_RAS_MAX10 | Значения в `oc_boot.asm` до входа в ОС |
| `dialup-cat6` | Экран категорий в стиле прошивки MS-50G | Таблица и обработчик экрана |
| `dialup-smart-ui` | Динамическая частота UI и пропуск холостой перерисовки | Код `0xC00F4800`; `LASTTS` в кэше, статус в C10 |
| `dialup-expr` | Экспрессия: АЦП в `B14[115]`, индикатор батареи AC, опрос 62,5 Гц | Объединённый хук задачи ОС (бывшие `dialup-adcfast` + `dialup-battfix`) |
| `dialup-zdl60` | Пул 64 КиБ, адреса `0xC0198000..0xC01EFFFF` | Таблицы размера и адресов |
| `dialup-fastanim` | Быстрая анимация | Меньшая задержка шагов |
| `dialup-arena-expand` | Эффект запрашивает обычный `ctx[3]` и получает расширенную арену | Одноразовый патч таблицы и возврат исходного `CALLP` |
| `dialup-arena-clear-final-cache` | Очистка арены слота при установке эффекта | Патч `0xC00D7B40`, очистка арены и сброс L1D/L2/L1P |
| `dialup-ui-data-mirror` | Шрифты, глифы, иконки и категории в некэшируемом зеркале | Данные и 17 записей `MVKH`, без трамплина |
| `dialup-tapchain` | Футсвич: Play → Tap Tempo → Tuner, выход из Tuner одиночным нажатием | Патчи `0xC00ACFC0`, `0xC00ACAB8`, `0xC00AC920`; `HOLD FOR = TEMPO` при открытом экране темпа |

## English

| Hook | What it does | How it is implemented |
|---|---|---|
| `dialup-version` | Version `DU5.93` | Version-string patch |
| `dialup-logo` | New logo with `DIAL-UP 5.9` | Graphics in `BIN/133` |
| `dialup-nodsplimit` | Removes the `DSP Full` limit | Cost-check patch |
| `dialup-oc456` | Core 456 MHz, 152 MHz SDRAM, 45.6 MHz LCD SPI (`h0001`), 38 MHz ADC SPI1 | Frequency and divider patch; SDRAM above `-7` spec, SPI clocks confirmed on hardware |
| `dialup-sdram-timing` | CL2, tRFC7, tRAS6, tRC10, tRCD2, tRP2, tWR1, tRRD1, T_RAS_MAX10 | Values in `oc_boot.asm` before OS entry |
| `dialup-cat6` | Category screen in MS-50G firmware style | Tile table and screen handler |
| `dialup-smart-ui` | Dynamic UI FPS and idle redraw skip | Audio and FPS code in C10 through minimal wrappers; `LASTTS` cached, status in C10 |
| `dialup-expr` | Expression: ADC in `B14[115]`, AC battery indicator, 62.5 Hz polling | Code in C10 through a wrapper, one-shot EDMA proof on channel 31; exact /255 scaling |
| `dialup-zdl60` | 64 KiB pool, addresses `0xC0198000..0xC01EFFFF` | Size and address tables |
| `dialup-fastanim` | Fast animation | Shorter step delay |
| `dialup-arena-expand` | An effect requests ordinary `ctx[3]` and receives an expanded arena | One-time table patch without L2 table, original `CALLP` restore |
| `dialup-arena-clear-final-cache` | Clears the slot arena when an effect is installed | Patch at `0xC00D7B40`, arena clearing and L1D/L2/L1P flush |
| `dialup-ui-data-mirror` | Fonts, glyphs, icons and category strings in the uncached mirror | Data and 17 `MVKH` writes, no trampoline |
| `dialup-tapchain` | Footswitch: Play -> Tap Tempo -> Tuner, single press exits Tuner | Patches at `0xC00ACFC0`, `0xC00ACAB8`, `0xC00AC920`; forces `HOLD FOR = TEMPO` while the tempo screen is open |

