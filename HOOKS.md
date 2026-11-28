## Русский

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
| `dialup-arena-expand` | Автоматическое расширение `ctx[3]` для всех шести слотов | Одноразовый патч рабочей таблицы дескрипторов |

`dialup-arena-expand`: эффект запрашивает обычный `ctx[3]`, а прошивка выделяет ему арену `0xF0800` — родные `0xAC440` плюс равная доля region 3 `0x443C0`. Это около 5.58 с моно-сэмплов на слот. Хук требует `dialup-zdl60`.

## English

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
| `dialup-arena-expand` | Automatic `ctx[3]` expansion for all six slots | One-time patch of the working descriptor table |

`dialup-arena-expand`: an effect requests the ordinary `ctx[3]`, while the firmware gives it a `0xF0800` arena — the native `0xAC440` plus an equal `0x443C0` region-3 share. That is about 5.58 s of mono sample memory per slot. The hook requires `dialup-zdl60`.
