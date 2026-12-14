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
- Хуки: `cat6`, `smart-ui`, `expr`, `zdl60`, `fastanim`, `arena-expand`, `ui-data-mirror`. L2-таблица из `arena-expand` удалена.

### Файлы

- `firmware/dialup5-cfw.exe` — установщик.
- `firmware/DialUp-CFW-5.93-oc456-ms70cdr-2.10.exe` — тот же установщик с именем по версии.
- SHA256: `3F0D974D447800552AF3E34D6CF04302A094F28C135D5122EE4469C50975C4E4`.

### Проверка

Эмулятор, 10 с: `halted=0`, `lcd_failed=0`, `underruns=0`, `overruns=0`. Дампы: LCD/flash `01C41050: 00010408 00020408`, ADC `01E12050: 00020508`, SDRAM `B0000008: 0001C420 00000943 0C482A40 50080006`.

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
- Hooks: `cat6`, `smart-ui`, `expr`, `zdl60`, `fastanim`, `arena-expand`, `ui-data-mirror`. The L2 table was removed from `arena-expand`.

### Files

- `firmware/dialup5-cfw.exe` — installer.
- `firmware/DialUp-CFW-5.93-oc456-ms70cdr-2.10.exe` — the same installer with a versioned name.
- SHA256: `3F0D974D447800552AF3E34D6CF04302A094F28C135D5122EE4469C50975C4E4`.

### Verification

Emulator, 10 s: `halted=0`, `lcd_failed=0`, `underruns=0`, `overruns=0`. Dumps: LCD/flash `01C41050: 00010408 00020408`, ADC `01E12050: 00020508`, SDRAM `B0000008: 0001C420 00000943 0C482A40 50080006`.

### Rollback

The stock updater and the normal DU5 5.92 firmware remain the rollback path. `BIN/136` bootloader was not changed.
