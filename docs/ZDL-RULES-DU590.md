# ZDL build rules for DialUp CFW 5.90

Документ описывает только сборку безопасных аудиоэффектов ZDL для DU 5.90. Он не описывает конкретные эффекты и не содержит примеров кода.

This document covers only the build of safe ZDL audio effects for DU 5.90. It does not describe specific effects and contains no code examples.

## Русский

### 1. Область применения

- Основная цель: MS-70CDR 2.10 с DU 5.90.
- MS-50G и MS-60B используют тот же формат ZDL, но каждая сборка требует отдельной проверки на железе.
- DU 5.90 меняет границы по размеру ZDL, пулу кода, арене сэмплов, частоте UI и доступности дополнительного АЦП. Стоковые правила 70CDR 2.10 нельзя считать полными.

### 2. Идентичность эффекта

| Поле | Правило |
|---|---|
| `effect_name` | до 12 ASCII-символов в дескрипторе |
| Имя файла | до 8 символов; первые 8 символов должны быть уникальны |
| `fxid` | 16 бит в заголовке; использовать диапазон сообщества 400–999; не использовать сток 0–384 |
| Проверка `fxid` | проверять реестр сообщества и все локальные коллекции; помнить, что патч педали хранит только 10 бит |
| Конфликт ID | эффект идентифицируется парой `gid + fxid`; дубликаты недопустимы |
| `fxid_version` | ровно 4 байта, например `1.00`; загрузчик фактически не сверяет строку версии, но формат обязателен |
| `gid` | обязан соответствовать категории и префиксу аудиофункции |
| `SONAME` | строго `ZDL_<GID>_<Name>.out`; несовпадение ломает загрузку |
| `flags_byte` | обычно `0x01` |
| `dsp_cost` | обязательное честное ненулевое значение; `0` убирает эффект из интерфейса |
| Ручек | не более 9 |
| `Dll_<Name>` | должен объявлять `2 + len(params)` |
| `effectTypeImageInfo` | ровно 212 байт |
| `KNOB_INFO` | 24 байта, стандартные значения `{20, 15, 11, 0, 2, 0}` |
| `pedal_flags` | `0x04` — конец таблицы, `0x10` — назначаемый на педаль, `0x28` — темпо-синхронизация |

### 3. Компилятор и линкер

- Тулчейн: TI C6000 CGT 8.5.0 LTS.
- Базовые флаги: `--c99 --opt_level=2 --abi=eabi --mem_model:data=far`.
- `--mem_model:data=far` обязателен.
- `--fp_mode=strict` использовать для точного переноса существующей математики.
- Не использовать `--opt_for_space=3` и `--opt_for_speed`, если после разборки появляются `__c6xabi_push_rts`, `__c6xabi_pop_rts` или другие внешние helper-ы.
- ELF: `ET_DYN`, little-endian, C6740, EABI, `long` 32 бита.
- Сегменты: `.text`/`.audio`, `.const`, `.fardata`, `.dynamic`.
- Для `.fardata` обязательно `memsz == filesz`.
- Запрещены `.bss`, `.usect`, common-символы и `malloc`.
- Аудиофункция должна быть в `.audio` через `#pragma CODE_SECTION`.

### 4. Допустимые и недопустимые релокации

Допустимые:

- `ABS32`;
- `ABS_L16`;
- `ABS_H16`;
- `PCR_S21`.

Недопустимые:

- `SBR`, `SBR_GOT`;
- `DSBT`;
- TLS;
- исключения и C++;
- code-to-data релокации.

Запрещены косинусные таблицы и статические таблицы, которые превращаются в релокации на данные. Константы задавать литералами, а таблицы вычислять в арене с ленивой инициализацией.

### 5. ABI аудиофункции

- Блок: 8 сэмплов левого канала и 8 сэмплов правого канала.
- Формат: `LLLLLLLL RRRRRRRR`, float32, 44.1 кГц.
- `ctx[1]` — таблица параметров; `params[0..4]` зарезервированы системой.
- `ctx[4]` — сухой вход.
- `ctx[5]` — буфер эффекта.
- `ctx[6]` — выходной аккумулятор: писать только сложением, `Output += Effect`.
- `ctx[11]` и `ctx[12]` — magic shuttle; сохранять без изменений.
- `ctx[3][0]`, `ctx[3][1]`, `ctx[3][2]` — base, end and span арены эффекта.
- Состояние эффекта хранить только в арене `ctx[3]`.
- Перед использованием арены проверять границы `base/end/span`.
- Большие буферы очищать порциями, не всей ареной за один вызов.

Запрещены:

- `static`;
- `double` и `long long`;
- `sinf`, `powf`, `logf`;
- деление и `%` без проверенного helper-а;
- `switch` и `.switch:*`;
- косвенные ветвления, кроме возврата `B B3`.

### 6. Расширенные границы DU 5.90

#### 6.1. Размер ZDL

- Базовый потолок сообщества: 32126 байт файла и 29576 байт кода+данных.
- DU 5.90 с `dialup-zdl60` использует слот пула `0x10000` на эффект.
- Пул ZDL: `0xC0198000..0xC01EFFFF`, шесть баз `0xC0198000`, `0xC01A8000`, `0xC01B8000`, `0xC01C8000`, `0xC01D8000`, `0xC01E8000`.
- Запрещено выходить за границы своего слота пула.
- Не смешивать пул кода ZDL и арену сэмплов `ctx[3]`.
- Больший слот DU 5.90 не отменяет обязанность проверять размер, релокации и DSP-стоимость.

#### 6.2. Арена `ctx[3]`

- Стоковая арена: `0xAC440`, около 4.0 с моно при 44.1 кГц.
- С `dialup-arena-expand`: `0xF0800` на слот, около 5.58 с моно при 44.1 кГц.
- Эффект обязан читать `ctx[3][0..2]` и не хардкодить абсолютный адрес арены.
- Увеличение арены не увеличивает максимальный размер файла ZDL.
- Для любого буфера, большего стокового, требуется проверка на железе во всех слотах.

#### 6.3. DSP и частота UI

- DU 5.90 использует разгон ядра до 408 МГц, около +35% к стоку.
- Бюджет `54422` такта относится к 300 МГц; под 408 МГц его нужно пересчитывать или измерять заново.
- Проверять пиковую стоимость вызова, а не только среднюю.
- UI обновляется около 30 раз в секунду; работу отрисовки нужно делить так, чтобы один вызов не добавлял большой всплеск циклов.
- `dialup-nodsplimit` снимает аппаратный контроль стоимости, поэтому `dsp_cost` обязан быть честным.

#### 6.4. Дополнительный АЦП

- DU 5.90 предоставляет дополнительный канал АЦП через хуки прошивки.
- Использовать его значение только как контрольный сигнал.
- Не обращаться напрямую к SPI или регистрам АЦП из аудиофункции.
- Значение АЦП нужно фильтровать или усреднять; опрос считать низкочастотным управлением, а не аудиопотоком.

### 7. Проверки перед прошивкой

1. Проверить `fxid`, `gid`, `SONAME`, уникальность имени и версию.
2. Проверить размер файла и размер кода+данных.
3. Проверить `.rela.dyn`, стек и отсутствие внешних `__c6xabi_*`.
4. Проверить дизассемблер: отсутствие `.switch:*` и косвенных ветвлений.
5. Прогнать ПК-тест математики.
6. Прогнать сравнение ZDL с ПК-версией.
7. Прогнать `c6xzdl` с `l1cold`; при необходимости с калибровкой задержек кэша и другим text base.
8. Помнить: эмулятор не доказывает готовность прошивки к реальным вызовам `ctx[]`.
9. Проверить на железе: загрузку, bypass, все шесть слотов, смену пресетов и перезагрузку.
10. Для новых хуков и расширенной арены требуется отдельный hardware A/B.

## English

### 1. Scope

- Primary target: MS-70CDR 2.10 with DU 5.90.
- MS-50G and MS-60B use the same ZDL format, but each build requires separate hardware verification.
- DU 5.90 changes the limits for ZDL size, code pool, sample arena, UI rate and extra ADC access. Stock 70CDR 2.10 rules are not complete for it.

### 2. Effect identity

| Field | Rule |
|---|---|
| `effect_name` | up to 12 ASCII characters in the descriptor |
| File name | up to 8 characters; the first 8 characters must be unique |
| `fxid` | 16-bit header field; use the community range 400–999; do not use stock 0–384 |
| `fxid` check | check the community registry and all local collections; the patch stores only 10 bits |
| ID conflict | an effect is identified by `gid + fxid`; duplicates are forbidden |
| `fxid_version` | exactly 4 bytes, for example `1.00`; the loader does not really check the string, but the format is mandatory |
| `gid` | must match the category and the audio function prefix |
| `SONAME` | strictly `ZDL_<GID>_<Name>.out`; a mismatch breaks loading |
| `flags_byte` | usually `0x01` |
| `dsp_cost` | mandatory honest non-zero value; `0` removes the effect from the interface |
| Controls | at most 9 |
| `Dll_<Name>` | must declare `2 + len(params)` |
| `effectTypeImageInfo` | exactly 212 bytes |
| `KNOB_INFO` | 24 bytes, standard values `{20, 15, 11, 0, 2, 0}` |
| `pedal_flags` | `0x04` end of table, `0x10` assignable on pedal, `0x28` tempo sync |

### 3. Compiler and linker

- Toolchain: TI C6000 CGT 8.5.0 LTS.
- Base flags: `--c99 --opt_level=2 --abi=eabi --mem_model:data=far`.
- `--mem_model:data=far` is mandatory.
- Use `--fp_mode=strict` for an exact port of existing math.
- Do not use `--opt_for_space=3` or `--opt_for_speed` if disassembly shows `__c6xabi_push_rts`, `__c6xabi_pop_rts` or other external helpers.
- ELF: `ET_DYN`, little-endian, C6740, EABI, 32-bit `long`.
- Segments: `.text`/`.audio`, `.const`, `.fardata`, `.dynamic`.
- `.fardata` must have `memsz == filesz`.
- Forbidden: `.bss`, `.usect`, common symbols and `malloc`.
- The audio function must be in `.audio` via `#pragma CODE_SECTION`.

### 4. Allowed and forbidden relocations

Allowed:

- `ABS32`;
- `ABS_L16`;
- `ABS_H16`;
- `PCR_S21`.

Forbidden:

- `SBR`, `SBR_GOT`;
- `DSBT`;
- TLS;
- exceptions and C++;
- code-to-data relocations.

Do not use static tables or cosine tables that become data relocations. Define constants as literals and compute tables in the arena with lazy initialization.

### 5. Audio ABI

- Block: 8 samples of the left channel and 8 samples of the right channel.
- Format: `LLLLLLLL RRRRRRRR`, float32, 44.1 kHz.
- `ctx[1]` is the parameter table; `params[0..4]` are reserved by the system.
- `ctx[4]` is the dry input.
- `ctx[5]` is the effect buffer.
- `ctx[6]` is the output accumulator: only add into it, `Output += Effect`.
- `ctx[11]` and `ctx[12]` are the magic shuttle; keep them unchanged.
- `ctx[3][0]`, `ctx[3][1]`, `ctx[3][2]` are the arena base, end and span.
- Keep effect state only in the `ctx[3]` arena.
- Check `base/end/span` before using the arena.
- Clear large buffers in chunks, not all at once in one call.

Forbidden:

- `static`;
- `double` and `long long`;
- `sinf`, `powf`, `logf`;
- division and `%` without a checked helper;
- `switch` and `.switch:*`;
- indirect branches except the `B B3` return.

### 6. Expanded DU 5.90 boundaries

#### 6.1. ZDL size

- Community base ceiling: 32126 bytes of file and 29576 bytes of code+data.
- DU 5.90 with `dialup-zdl60` uses a `0x10000` code-pool slot per effect.
- ZDL pool: `0xC0198000..0xC01EFFFF`, six bases `0xC0198000`, `0xC01A8000`, `0xC01B8000`, `0xC01C8000`, `0xC01D8000`, `0xC01E8000`.
- Never write outside the assigned pool slot.
- Do not mix the ZDL code pool with the `ctx[3]` sample arena.
- A larger DU 5.90 slot does not remove the need to check size, relocations and DSP cost.

#### 6.2. `ctx[3]` arena

- Stock arena: `0xAC440`, about 4.0 s of mono audio at 44.1 kHz.
- With `dialup-arena-expand`: `0xF0800` per slot, about 5.58 s of mono audio at 44.1 kHz.
- Effects must read `ctx[3][0..2]` and must not hardcode an absolute arena address.
- A larger arena does not increase the maximum ZDL file size.
- Any buffer larger than stock requires hardware verification in all six slots.

#### 6.3. DSP and UI rate

- DU 5.90 overclocks the core to 408 MHz, about +35% over stock.
- The `54422`-cycle budget refers to 300 MHz; recalculate or measure again for 408 MHz.
- Check peak cost, not only the average.
- The UI redraws about 30 times per second; split rendering work so that one call does not add a large cycle spike.
- `dialup-nodsplimit` removes the firmware cost gate, so `dsp_cost` must be honest.

#### 6.4. Extra ADC

- DU 5.90 exposes an additional ADC channel through firmware hooks.
- Use its value only as a control signal.
- Do not access SPI or ADC registers directly from the audio function.
- Filter or average the value; treat it as low-rate control, not audio.

### 7. Checks before flashing

1. Check `fxid`, `gid`, `SONAME`, name uniqueness and version.
2. Check file size and code+data size.
3. Check `.rela.dyn`, stack use and absence of external `__c6xabi_*`.
4. Check disassembly: no `.switch:*` and no indirect branches.
5. Run the PC math test.
6. Compare the built ZDL with the PC version.
7. Run `c6xzdl` with `l1cold`; use cache calibration and another text base when needed.
8. Remember: the emulator does not prove that the firmware is ready for real `ctx[]` calls.
9. Verify on hardware: loading, bypass, all six slots, preset changes and reboot.
10. New hooks and expanded arenas require a separate hardware A/B.

## Источники / Sources

Правила сообщества проверены по публичным репозиториям, ветка `main`:

- [themanro/ZoomMultistompZDL — README.md](https://github.com/themanro/ZoomMultistompZDL/blob/main/README.md)
- [themanro/ZoomMultistompZDL — build/ABI.md](https://github.com/themanro/ZoomMultistompZDL/blob/main/build/ABI.md)
- [themanro/ZoomMultistompZDL — build/linker.py](https://github.com/themanro/ZoomMultistompZDL/blob/main/build/linker.py)
- [themanro/ZoomMultistompZDL — docs/SAFE-DSP-RULES.md](https://github.com/themanro/ZoomMultistompZDL/blob/main/docs/SAFE-DSP-RULES.md)
- [themanro/ZoomMultistompZDL — docs/LOADER-SAFETY.md](https://github.com/themanro/ZoomMultistompZDL/blob/main/docs/LOADER-SAFETY.md)
- [themanro/ZoomMultistompZDL — docs/EMULATOR-TESTING.md](https://github.com/themanro/ZoomMultistompZDL/blob/main/docs/EMULATOR-TESTING.md)
- [repeat98/ZoomMultistompZDL — docs/FXID-REGISTRY.md](https://github.com/repeat98/ZoomMultistompZDL/blob/main/docs/FXID-REGISTRY.md)

Community rules were checked from these public repositories on `main`. DU 5.90 boundaries come from the local DialUp CFW hooks and verified emulator dumps.
