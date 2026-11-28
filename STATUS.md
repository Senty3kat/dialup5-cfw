## Русский

Версия `5.90`. Поддерживаются Zoom MS-60B, MS-50G и MS-70CDR. Эмуляторная проверка проводилась на MS-70CDR 2.10; отдельные проверки на MS-60B и MS-50G не проводились.

Разгон даёт около 35% производительности. Применяются только хуки из `HOOKS.md`.

Актуальная сборка включает `dialup-arena-expand`: эффект запрашивает обычный `ctx[3]`, а прошивка один раз патчит рабочую таблицу дескрипторов. Каждый слот получает `0xF0800` — родную арену `0xAC440` плюс `0x443C0` из region 3, около 5.58 с моно-сэмплов. Проверка в эмуляторе пройдена: `halted=0`, `underruns=0`, `overruns=0`, EDMA errors=0. Проверка на железе ожидается.

SHA256 актуального установщика: `30C6509E3EAE7B3FFB3E445770F747C1060A798F0FA232022BAAA4EF6E73F33F`.

История репозитория содержит несколько коммитов. Существующий тег и релиз `v5.90` не пересобирались и не изменялись этой правкой; актуальный установщик лежит в `firmware/dialup5-cfw.exe`.

## English

Version `5.90`. Zoom MS-60B, MS-50G and MS-70CDR are supported. Emulator verification was performed on MS-70CDR 2.10; separate checks on MS-60B and MS-50G were not performed.

Overclocking gives about 35% more performance. Only the hooks listed in `HOOKS.md` are used.

The current build includes `dialup-arena-expand`: an effect requests the ordinary `ctx[3]`, and the firmware patches the working descriptor table once. Every slot receives `0xF0800` — the native `0xAC440` arena plus `0x443C0` from region 3, about 5.58 s of mono sample memory. Emulator verification passed: `halted=0`, `underruns=0`, `overruns=0`, EDMA errors=0. Hardware A/B is still pending.

Current installer SHA256: `30C6509E3EAE7B3FFB3E445770F747C1060A798F0FA232022BAAA4EF6E73F33F`.

The repository history contains several commits. The existing `v5.90` tag and release were not rebuilt or changed by this update; the current installer is in `firmware/dialup5-cfw.exe`.
