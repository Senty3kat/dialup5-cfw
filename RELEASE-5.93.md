# DU5 5.93

Дата: 2026-12-14. Это релиз со всеми накопленными изменениями по таймингам SDRAM и SPI. Отдельный тег `v5.93` и релиз на GitHub создаются по прямой команде пользователя.

## Русский

Версия на педали: `DU5.93`. Поддерживаются Zoom MS-50G, MS-60B и MS-70CDR; эмуляторная проверка проводилась на MS-70CDR 2.10.

### Что вошло

- Разгон: ядро 456 МГц, SDRAM 152 МГц. Bootloader не изменялся.
- Финальные тайминги SDRAM: CL2, tRFC7, tRAS6, tRC10, tRCD2, tRP2, tWR1, tRRD1, tRAS_MAX10.
- SPI0 LCD: 45,6 МГц, старшие биты `SPIFMT0 = 0x0001` (`h0001`, PHASE=1, POLARITY=0). На железе подтверждено, что 57 и 76 МГц не работают ни с одной фазой.
- SPI0 flash: 45,6 МГц.
- SPI1 ADC экспрессии: 38 МГц. Подтверждено на железе; ADC081S021 имеет гарантию только до 4 МГц, поэтому это осознанный риск на конкретном экземпляре.
- Опрос экспрессии: 62,5 Гц; применение параметра: 1 из 8 тиков, около 7,8 Гц, только при изменении байта педали.
- Хуки: `cat6`, `smart-ui`, `expr`, `zdl60`, `fastanim`, `arena-expand`, `arena-clear-final-cache`, `ui-data-mirror`, `tapchain`. L2-таблица из `arena-expand` удалена. Обновление 2026-12-16: добавлен `arena-clear-final-cache` для устранения грязной арены. Обновление 2026-12-20: добавлен `tapchain`; долгое нажатие футсвича открывает Tap Tempo, повторное долгое нажатие открывает Tuner, одиночное нажатие возвращает в Play. Исправление 2026-12-20: на MS-70CDR короткие нажатия в экране Tap Tempo теперь считаются тапами; `HOLD FOR` принудительно равняется `TEMPO` в точках press/release. Исправление 2026-12-20: из Windows-установщика удалены иконки и все тексты `ZOOM`/`Zoom`, включая заголовок окна и version info.
- Сравнение со стоком по ёмкости и ресурсу эффектов: [DU5_593_RESOURCE_COMPARE.md](docs/DU5_593_RESOURCE_COMPARE.md). Числа нагрузки получены в эмуляторе, пороги срыва звука и работоспособность эффектов проверены на железе.

### Файлы

- `firmware/dialup5-cfw.exe` — установщик.
- `firmware/DialUp-CFW-5.93-oc456-ms70cdr-2.10.exe` — тот же установщик с именем по версии.
- SHA256: `FE273DD428A6D0068BB91C1CAE007848697D2992785BC30A2073009BCA917C15`.

### Проверка

Эмулятор, 10 с: `halted=0`, `lcd_failed=0`, `underruns=0`, `overruns=0`. Дампы: LCD/flash `01C41050: 00010408 00020408`, ADC `01E12050: 00020508`, SDRAM `B0000008: 0001C420 00000943 0C482A40 50080006`, патч `arena-clear` `C00D7B40: 1037D812`.

### Откат

Stock updater и обычная прошивка DU5 5.92 остаются рабочим путём отката. Bootloader `BIN/136` не трогался.

## English

Version shown on the pedal: `DU5.93`. Supported devices: Zoom MS-50G, MS-60B and MS-70CDR; emulator verification was done on MS-70CDR 2.10.

### Included

- Overclock: 456 MHz core, 152 MHz SDRAM. The bootloader is unchanged.
- Final SDRAM timings: CL2, tRFC7, tRAS6, tRC10, tRCD2, tRP2, tWR1, tRRD1, tRAS_MAX10.
- SPI0 LCD: 45.6 MHz with high `SPIFMT0 = 0x0001` (`h0001`, PHASE=1, POLARITY=0). Hardware tests showed that 57 and 76 MHz fail with every phase combination.
- SPI0 flash: 45.6 MHz.
- SPI1 expression ADC: 38 MHz, confirmed on hardware. ADC081S021 is only rated up to 4 MHz, so this is a deliberate risk accepted for this particular pedal.
- Expression polling: 62.5 Hz; parameter application: 1 of 8 ticks, about 7.8 Hz, only when the pedal byte changes.
- Hooks: `cat6`, `smart-ui`, `expr`, `zdl60`, `fastanim`, `arena-expand`, `arena-clear-final-cache`, `ui-data-mirror`, `tapchain`. The L2 table was removed from `arena-expand`. Update 2026-12-16: `arena-clear-final-cache` was added to clear stale arena data. Update 2026-12-20: `tapchain` was added; a long footswitch press opens Tap Tempo, a second long press opens Tuner, and a single press returns to Play. Fix 2026-12-20: on MS-70CDR short presses in the Tap Tempo screen are now counted as taps; `HOLD FOR` is forced to `TEMPO` at the press/release sites. Fix 2026-12-20: the Windows updater no longer contains Zoom icons or `ZOOM`/`Zoom` text, including its window title and version info.
- Resource and effect-capacity comparison against stock: [DU5_593_RESOURCE_COMPARE.md](docs/DU5_593_RESOURCE_COMPARE.md). Performance numbers come from the emulator; audible thresholds and effect compatibility were cross-checked on hardware.

### Files

- `firmware/dialup5-cfw.exe` — installer.
- `firmware/DialUp-CFW-5.93-oc456-ms70cdr-2.10.exe` — the same installer with a versioned name.
- SHA256: `FE273DD428A6D0068BB91C1CAE007848697D2992785BC30A2073009BCA917C15`.

### Verification

Emulator, 10 s: `halted=0`, `lcd_failed=0`, `underruns=0`, `overruns=0`. Dumps: LCD/flash `01C41050: 00010408 00020408`, ADC `01E12050: 00020508`, SDRAM `B0000008: 0001C420 00000943 0C482A40 50080006`, `arena-clear` patch `C00D7B40: 1037D812`.

### Rollback

The stock updater and the normal DU5 5.92 firmware remain the rollback path. `BIN/136` bootloader was not changed.
