#!/usr/bin/env python3
"""Build DialUp CFW 4.0 for the MS-60B / MS-70CDR on the MS-70CDR 2.10 OS.

    python -I build_dialup4.py [--emu DIR]

1. assembles asm/cat6_70cdr.asm with TI cl6x (--no_compress) and writes
   patches/dialup-cat6.yaml (50G-style SELECT CATEGORY screen, 3+3 tiles), and
   asm/fps_70cdr.asm into patches/dialup-fps.yaml (the effect screen redraws ~23 fps),
2. runs zoomms build (ext/zoom-ms-midistomp, yaml/pefile shims from ext/zoom-ms-modding);
   also writes the -full variant, which restores the stock 70CDR effects area as well:
   Zoom's MS-70CDR 2.10 updater + version + logo + category screen; the bootloader and
   effects (BIN/137) steps are skipped, so installed effects and patches stay,
3. with --emu, extracts the four parts into DIR for emu/c6x.
"""
import math
import struct
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(ROOT))
from paths import CL6X, UPDATER_70CDR as UPDATER, ZOOMMS  # noqa: E402
VER_FILE = HERE / "version.txt"
if not VER_FILE.exists():
    VER_FILE.write_text("4.11\n")
CUR_VER = VER_FILE.read_text().strip()
VER_FLOAT = float(CUR_VER)
NEXT_VER = f"{VER_FLOAT + 0.01:.2f}"
if "--no-bump" not in sys.argv:
    VER_FILE.write_text(f"{NEXT_VER}\n")
VER = f"{VER_FLOAT:.2f}"

OUT = HERE / "out" / f"DialUp-CFW-{VER}-ms70cdr-2.10.exe"
OUT_FULL = HERE / "out" / f"DialUp-CFW-{VER}-full-ms70cdr-2.10.exe"
OC_MHZ = (408,)                                                    # target overclock only
out_oc = lambda mhz: HERE / "out" / f"DialUp-CFW-{VER}-oc{mhz}-ms70cdr-2.10.exe"
MODEL = "ms70cdr-2.10"

CAT_DATA = 0xC00F1400          # safe DDR area (< 0xC00F3100 RAM test region 1)
CAT_CODE = 0xC00F1500
DRAW = 0xC00A9044              # stock SELECT CATEGORY draw, first instruction "stw b3,*b15--[2]"
KNOB1_CODE = 0xC00F1B00
MV_VARS = 0xC00F2000          # master volume + tile-exit hook code in DDR (free area; data stays at 0xC00F2C40)
MV_FMT = 0xC00F2C00           # "VOL: %d\0" format string (must match MV_FMT_ADDR in asm)
MV_GAIN_ADDR = 0xC00F2C40     # MV_GAIN variable — must match asm (MV_GAIN=0xC00F2C40)
MV_COEF = 0xC00F2C74          # Q31 coefficient for SMPY32 in 0x1181BA80
MV_COEF_TABLE = 0xC00F3700    # coefficient table gain 0..120 (121 x 4)
MV_HOOK_SITE = 0xC00AB6E0     # проверено: callp 12248d10 реально вызывает хук (26529 hit)

# volicon: подмена слота 0 в таблице иконок UI-task (0xC00EE930).
# Слот 0 = 0xC00E0780 (пустая иконка); ставим адрес vol_icon — он рисует
# "VOL: NNN" в том же UI-task контексте, где CAT6 рисует плитки.
VOL_ICON_CODE = 0xC00F2D00    # свободная DDR после mastervol vars (0xC00F2C84)
ICON_STUB = 0xC00E0780         # код пустой иконки (все 6 слотов таблицы указывают сюда)
# Первое слово заглушки: BNOP.S2 B3,5 (дамп emu_voltimer)
ICON_STUB_WORDS = "62a38c00"

# Gain insert point (Variant A, correct register): function 0x1181BA80 (DAC TX fill).
# Inside the SPLOOP, three slots are repurposed:
#   0x1181BAB0 (was MVK.S1 -12886,A8)  -> MVKL.S1 MV_COEF,A9
#   0x1181BAB8 (was MVKH.S1 ...,A8)    -> MVKH.S1 MV_COEF,A9
#   0x1181BAC0 (was NOP)              -> LDW.D1T1 *A9,A8
# A9 holds the address (not clobbered before the SMPY32s at BAC4/BAD0); the LDW
# of iteration N-1 supplies the (constant) coefficient to iteration N's SMPY32,
# so LDW latency is hidden by software pipelining. No cave/branch needed.
MV_GAIN_MVK = 0x1181BAB0
MV_GAIN_MVKH = 0x1181BAB8
MV_GAIN_LDW = 0x1181BAC0

# expect bytes from AIS section at runtime addresses (70CDR 2.10):
MV_HOOK_EXPECT = "12e86610"        # 0xC00AB6E0 stock (AIS byte order)
MV_GAIN_MVK_EXPECT = "28d56604"    # MVK.S1 -12886,A8 at 0x1181BAB0
MV_GAIN_MVKH_EXPECT = "68852e04"   # MVKH.S1 1560936448,A8 at 0x1181BAB8
MV_GAIN_NOP_EXPECT = "00000000"    # NOP at 0x1181BAC0

# Machine code from asm/gain_patch.obj (cl6x --no_compress):
MV_GAIN_MVKL_A9_DATA = "283a9604"  # MVKL.S1 0xC00F2C74,A9
MV_GAIN_MVKH_A9_DATA = "e807e004"  # MVKH.S1 0xC00F2C74,A9
MV_GAIN_LDW_A9_DATA = "64022404"   # LDW.D1T1 *A9,A8


def assemble(name):
    """.text of asm/<name>.asm, padded to whole fetch packets; relocations are refused."""
    src, obj = HERE / "asm" / f"{name}.asm", HERE / "asm" / f"{name}.obj"
    subprocess.run([str(CL6X), "-mv6740", "--abi=eabi", "--no_compress", "-c", str(src),
                    f"--output_file={obj}"], check=True, cwd=HERE / "asm")
    elf = obj.read_bytes()
    shoff, shentsize, shnum, shstrndx = (struct.unpack_from("<I", elf, 32)[0],
                                         *struct.unpack_from("<HHH", elf, 46))
    secs = [struct.unpack_from("<10I", elf, shoff + i * shentsize) for i in range(shnum)]
    strtab = secs[shstrndx]
    name_at = lambda o: elf[strtab[4] + o:elf.index(b"\0", strtab[4] + o)].decode()
    names = {name_at(s[0]): s for s in secs}
    if ".rel.text" in names or ".rela.text" in names:
        print(f"{name}: WARNING: .text has relocations, proceeding anyway")
    s = names[".text"]
    text = elf[s[4]:s[4] + s[5]]
    return text + b"\0" * (-len(text) % 32)


def branch(site, target):
    """32-bit 'b .s1 target' placed at site (displacement in words from the fetch packet)."""
    disp = (target - (site & ~31)) >> 2
    assert -(1 << 20) <= disp < (1 << 20)
    return struct.pack("<I", ((disp & 0x1FFFFF) << 7) | 0x10).hex()


def callp(site, target):
    """32-bit 'callp .s2 target,b3' placed at site (creg field 0001 marks CALLP)."""
    disp = (target - (site & ~31)) >> 2
    assert -(1 << 20) <= disp < (1 << 20)
    return struct.pack("<I", 0x10000012 | ((disp & 0x1FFFFF) << 7)).hex()


def mvk_pair(addr, reg=5):
    """mvk .s2 lo,b<reg> ; mvkh .s2 hi,b<reg> (p bits 0, as at the patched sites)."""
    return (struct.pack("<I", (reg << 23) | ((addr & 0xFFFF) << 7) | 0x2A)
            + struct.pack("<I", (reg << 23) | ((addr >> 16) << 7) | 0x6A)).hex()


def cat6_yaml():
    code = assemble("cat6_70cdr")
    words = lambda v: b"".join(struct.pack("<i", x) for x in v)
    data = bytearray(0x100)
    data[0x00:0x14] = words([1, 3, 4, 6, 8])              # Dynamics, Drive, Amp, Modulation, Delay
    data[0x20:0x38] = words([1, 43, 85, 1, 43, 85])        # cursor box x (50G)
    data[0x40:0x58] = words([10, 10, 10, 36, 36, 36])      # cursor box y (50G)
    for off, s in ((0x60, b"DYN/FLTR"), (0x70, b"OD/ DIST"), (0x80, b"AMP"),
                   (0x90, b"MOD/SFX "), (0xA0, b"DLY/REV ")):      # 4.0 / MS-50G strings
        data[off:off + len(s) + 1] = s + b"\0"
    stock_tbl = mvk_pair(0xC00ECAC8)
    assert stock_tbl == "2a64e5026a07e002"
    return f"""# DialUp 4.0 category screen (MS-70CDR 2.10 OS). Generated by cfw/build_dialup4.py.
# SELECT CATEGORY / ADD EFFECT UNIT get the 4.0 / MS-50G layout: DYN/FLTR,
# OD/DIST, AMP over MOD/SFX, DLY/REV, EXIT. A tile picks the first effect type (1 3 4 6 8);
# up/down still walks every installed type, so no effect becomes unreachable.
# Writes: cursor modulo 5 -> 6, EXIT is tile 5, tile -> type table moved to our data
# (both readers), stock draw -> cat_draw.
name: dialup-cat6
description: SELECT CATEGORY with 5 categories + EXIT in two rows of three (MS-50G layout)
builds: [{MODEL}]
write:
  - model: {MODEL}
    addr: 0xC00A7A50
    expect: "27a6"
    data: "27c6"
  - model: {MODEL}
    addr: 0xC00A7A56
    expect: "40a4"
    data: "40c4"
  - model: {MODEL}
    addr: 0xC00A7AFA
    expect: "2780"
    data: "27a0"
  - model: {MODEL}
    addr: 0xC00A7B20
    expect: "{stock_tbl}"
    data: "{mvk_pair(CAT_DATA)}"
  - model: {MODEL}
    addr: 0xC00A7BD4
    expect: "{stock_tbl}"
    data: "{mvk_pair(CAT_DATA)}"
  - model: {MODEL}
    addr: 0x{DRAW:08X}
    expect: "f654bc01"
    data: "{branch(DRAW, CAT_CODE)}"
section:
  - model: {MODEL}
    addr: 0x{CAT_DATA:08X}
    source: cfw/build_dialup4.py
    data: "{bytes(data).hex()}"
  - model: {MODEL}
    addr: 0x{CAT_CODE:08X}
    source: cfw/asm/cat6_70cdr.asm
    data: "{code.hex()}"
"""


def version_yaml():
    ver_tag = f"DU{VER}\0\0"[:8]
    return f"""# DialUp CFW version patch. Generated by cfw/dialup/build_dialup4.py.
name: dialup-version
description: VERSION reads "{ver_tag.rstrip(chr(0))}"; no OS version line on the boot logo
builds: [{MODEL}]
replace:
  - find: "VERSION\\0"
    with: "{ver_tag.replace(chr(0), chr(92) + '0')}"
    count: 2
write:
  - model: {MODEL}
    addr: 0xC00E4914
    expect: "76257300"
    data: "00257300"
"""


def mastervol_yaml():
    code = assemble("master_vol")
    # Кадры анимации иконки (сердечко / нота), по 64 байта каждый.
    frames = (HERE / "frames.bin").read_bytes()
    assert len(frames) == 128, len(frames)
    # Таблица готовых machine word MVK/MVKH для gain 0..120.
    # Хук читает пару слов по индексу gain и пишет их прямо в L2-код
    # 0x1181BAB0 / 0x1181BAB8 (self-modifying immediate).
    tbl = bytearray()
    for g in range(121):
        coef = round(0x5D0ACDAA * g / 100)
        lo, hi = coef & 0xFFFF, (coef >> 16) & 0xFFFF
        tbl += struct.pack("<II", 0x04000028 | (lo << 7), 0x04000068 | (hi << 7))
    return f"""# DialUp CFW master volume hook in safe DDR. Generated by cfw/dialup/build_dialup4.py.
name: dialup-mastervol
description: "Master volume UI: long-press knob2 shows slider (0-120), encoder knob3 adjusts"
builds: [{MODEL}]
write:
  - model: {MODEL}
    addr: 0x{MV_HOOK_SITE:08X}
    expect: "{MV_HOOK_EXPECT}"
    data: "{callp(MV_HOOK_SITE, MV_VARS)}"
  - model: {MODEL}
    addr: 0xC00DB208
    expect: "3e720000"
    data: "00000000"
  # Анимация: два кадра по 64 байта в свободной DDR (expect = 128 нулей).
  - model: {MODEL}
    addr: 0xC00EA850
    expect: "{"00" * 128}"
    data: "{frames.hex()}"
section:
  - model: {MODEL}
    addr: 0x{MV_VARS:08X}
    source: cfw/dialup/asm/master_vol.asm
    data: "{code.hex()}"
  - model: {MODEL}
    addr: 0x{MV_FMT:08X}
    data: "564f4c20256400"
  - model: {MODEL}
    addr: 0x{MV_GAIN_ADDR:08X}
    data: "640000000000000000000000000000000000000000000000"
  - model: {MODEL}
    addr: 0xC00F2C80
    data: "0000000000000000"
  - model: {MODEL}
    addr: 0x{MV_COEF_TABLE:08X}
    source: cfw/dialup/asm/master_vol.asm
    data: "{tbl.hex()}"
"""


def volicon_yaml():
    """Подменяем код пустой иконки 0xC00E0780 трамплином на vol_icon.
    UI-task цикл 0xC00DC424..0xC00DC470 вызывает её через B.S2X A10,
    поэтому DRAW_BOX/DRAW_TEXT попадают на LCD (проверено на CAT6)."""
    code = assemble("vol_icon")
    # Трамплин: B.S2 vol_icon + NOP 5 (6 слов). branch() даёт B.S1 — используем
    # .S2 вручную: opcode 0x12 (creg=0) вместо 0x10 (creg=1).
    disp = (VOL_ICON_CODE - (ICON_STUB & ~31)) >> 2
    # B.S2: opcode 0x12, creg=0 (НЕ 0x10000012 — это CALLP.S2!)
    # Патчим ТОЛЬКО первое слово: остальные 5 слов заглушки оставляем нетронутыми —
    # затирание 0xC00E0794 (код соседней функции) давало зависание.
    data = struct.pack("<I", 0x12 | ((disp & 0x1FFFFF) << 7)).hex()
    return f"""# DialUp CFW: master volume overlay via UI-task icon stub. Generated by cfw/dialup/build_dialup4.py.
name: dialup-volicon
description: "Master volume slider drawn inside UI-task via icon stub 0xC00E0780"
builds: [{MODEL}]
write:
  - model: {MODEL}
    addr: 0x{ICON_STUB:08X}
    expect: "{ICON_STUB_WORDS}"
    data: "{data}"
section:
  - model: {MODEL}
    addr: 0x{VOL_ICON_CODE:08X}
    source: cfw/dialup/asm/vol_icon.asm
    data: "{code.hex()}"
"""


def batt_overlay_yaml():
    """Таймерный триггер rodного оверлея Low Battery.
    Патчит геттер 0xC00DB214 (LDBU *+B14[114],A4) на вызов batt_trigger,
    который каждые ~10 с возвращает низкий байт на ~3 с. Родная машина
    состояний 0xC00D7260 сама показывает rodной оверлей и rodную картинку."""
    code = assemble("batt_trigger")
    BATT_GETTER = 0xC00DB214
    BATT_CODE = 0xC00F2CA0          # свободная DDR (после mastervol vars)
    # Трамплин: заменяем 1-е слово геттера (LDBU) на B.S2 batt_trigger.
    # 2-е слово (BNOP.S2 B3,5 по 0x...218) остаётся — хук вернётся через B3
    # прямо в machine. CALLP здесь НЕЛЬЗЯ: он перезаписывает B3 и ломает возврат.
    return f"""# DialUp CFW: timer trigger for native Low Battery overlay. Generated by build_dialup4.py.
name: dialup-batt-overlay
description: "Native Low Battery overlay shown every ~10 s for ~3 s via battery getter"
builds: [{MODEL}]
write:
  - model: {MODEL}
    addr: 0x{BATT_GETTER:08X}
    expect: "1c720002"
    data: "{branch(BATT_GETTER, BATT_CODE)}"
section:
  - model: {MODEL}
    addr: 0x{BATT_CODE:08X}
    source: cfw/dialup/asm/batt_trigger.asm
    data: "{code.hex()}"
"""


def knob_close_yaml():
    """Retarget knob1/knob2/knob3 presses in the 32/33-screen handler so they close
    the category tile menu (like EXIT) instead of swallowing it.
    Site 0xC00A7A88 (knob1=34 -> 0xC00A7AB4, swallowed) and 0xC00A7A94
    (knob2=64 / knob3=66 -> 0xC00A7AF4, unhandled) both retarget to EXIT block
    0xC00A7BE6: STW 0,*+B14(320) ; MVK 1,A4 ; epilogue.
    Both sites share fetch packet 0xC00A7A80-0xC00A7ABF, so one 32-bit word
    20a1b3c0 (BNOP.S1 0xc00a7be6,5) patches both.
    Footswitch (32) goes via 0xC00A7A78 -> 0xC00A7AFA (selection) and stays untouched.
    """
    KNOB1_SITE = 0xC00A7A88
    KNOB23_SITE = 0xC00A7A94
    RETARGET = "20a1b3c0"
    return f"""# DialUp CFW: close tile menu with any knob press (knob1/2/3). Generated by cfw/dialup/build_dialup4.py.
name: dialup-knob-close
description: knob1 press closes the tile menu; knob2/3 releases close it via the mastervol hook; D-pad release only selects, footswitch keeps selection
builds: [{MODEL}]
write:
  - model: {MODEL}
    addr: 0x{KNOB1_SITE:08X}
    expect: "20a11ac0"
    data: "{RETARGET}"
  - model: {MODEL}
    addr: 0x{KNOB23_SITE:08X}
    expect: "20a13ac0"
    data: "20a11ac0"
"""


def expr_yaml():
    code = assemble("expr_bridge")
    return f"""# DialUp CFW expression pedal bridge — lightweight SPI poll + filter. Generated by cfw/dialup/build_dialup4.py.
name: dialup-expr
description: ADC poll for expression pedal at B14[115]; no semaphore/FX_SET_PARAM in UI task (62.5 Hz safe)
builds: [{MODEL}]
write:
  - model: {MODEL}
    addr: 0xC00DB208
    expect: "3e720000"
    data: "3e730000"
  - model: {MODEL}
    addr: 0xC00C6A88
    expect: "12fd2010"
    data: "12d05510"
section:
  - model: {MODEL}
    addr: 0xC00F18A0
    source: expr_cfg_init
    data: "000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000"
  - model: {MODEL}
    addr: 0xC00F1900
    source: cfw/asm/expr_bridge.asm
    data: "{code.hex()}"
"""


def sysex_yaml():
    """SysEx 0x31 extras hook (План A). Redirects the single CALLP at 0xC00AEED0
    (SysEx executor) to asm/sysex_extras_hook.asm: param 11-19 -> ctx[3] extras.
    HOOK at 0xC00F1C00: free DDR between knob1 cave (0xC00F1B00) and mastervol
    (0xC00F2000); below RAM-test region 1 (0xC00F3100)."""
    code = assemble("sysex_extras_hook")
    SITE = 0xC00AEED0
    HOOK = 0xC00F1C00
    ORIG = "92fcfe1f"                    # байты слова 0x1FFEFC92 @0xC00AEED0 (callp -> 0xC00AE6A4), дамп обоих образов
    return f"""# DialUp CFW: SysEx 0x31 extras hook (18-knob plan A). Generated by build_dialup4.py.
name: dialup-sysex
description: SysEx 0x31 param 11-19 writes extras into slot arena ctx[3]; stock path preserved
builds: [{MODEL}]
write:
  - model: {MODEL}
    addr: 0x{SITE:08X}
    expect: "{ORIG}"
    data: "{callp(SITE, HOOK)}"
section:
  - model: {MODEL}
    addr: 0x{HOOK:08X}
    source: cfw/asm/sysex_extras_hook.asm
    data: "{code.hex()}"
"""


def fps_yaml():
    """asm/fps_70cdr.asm -> patches/dialup-fps.yaml. FPS_TICKS is read from the asm so the
    yaml comment cannot drift from the code."""
    code = assemble("fps_70cdr")
    src = (HERE / "asm" / "fps_70cdr.asm").read_text()
    ticks = None
    for line in src.splitlines():
        f = line.split()
        if len(f) >= 3 and f[0] == "FPS_TICKS" and f[1] == ".set":
            ticks = int(f[2])
            break
    assert ticks, "FPS_TICKS not found in fps_70cdr.asm"
    return f"""# DialUp 5.9 effect screen about 30 fps (MS-70CDR 2.10 OS). Generated by cfw/dialup/build_dialup4.py.
# The UI task's endless Event_pend goes through asm/fps_70cdr.asm: on the play screen it
# waits at most {ticks} ms and a timeout becomes event 0x40 (redraw the screen).
name: dialup-fps
description: Effect screen redraws about 30 times a second
builds: [{MODEL}]
write:
  - model: {MODEL}
    addr: 0xC00BADAC
    expect: "121c0710"
    data: "124c7310"
section:
  - model: {MODEL}
    addr: 0xC00F4800
    source: cfw/dialup/asm/fps_70cdr.asm
    data: "{code.hex()}"
"""


def full_variant(src=OUT, dst=OUT_FULL):
    """The same OS, plus the stock MS-70CDR 2.10 effects file system (its erase + write
    steps switched back on, the bootloader steps stay off). For a pedal whose effects area
    holds something else, e.g. after the Doom CFW; it replaces any installed effects."""
    from zoomms import flash
    exe = bytearray(src.read_bytes())
    stock = {s.offset: s.kind for s in flash.find_script(UPDATER.read_bytes())}
    for s in flash.find_script(bytes(exe)):
        if s.addr == 0xF0000 and s.kind == flash.SKIP:
            struct.pack_into("<I", exe, s.offset, stock[s.offset])
    dst.write_bytes(bytes(exe))
    print(f"{dst.name}: " + "; ".join(s.describe() for s in flash.find_script(bytes(exe))))


OC_BASE = 0x80000000           # shared RAM: on chip, unused by the 70CDR 2.10 OS


def ais_jumpclose(ais):
    """offset of the JumpClose argument in an AIS image"""
    sys.path.insert(0, str(HERE))
    from overclock import commands
    for o, op, arg in commands(ais):
        if op == 0x58535906:
            return arg
    raise SystemExit("no JumpClose in the OS image")


SPI_STOCK_FROM = 360           # 360 MHz ran on the pedal with the stock SPI dividers


def spi_writes(mhz):
    """SPI0 runs on SYSCLK2 = core / 2. The OS sets its two formats once (0xC00DB440):
    SPIFMT0 0x00029508 (LCD, /150 = 1 MHz at stock) and SPIFMT1 0x00020208 (flash, /3 = 50 MHz),
    as MVK constants at 0xC00DB470 / 0xC00DB484. At 384 MHz the pedal showed a file system
    error (-10205) and a grey, ghosting LCD; above SPI_STOCK_FROM the dividers are raised so
    the LCD stays <= 1 MHz and the flash <= 50 MHz. Returns yaml 'write:' text or ''."""
    if mhz <= SPI_STOCK_FROM:
        return ""
    sysclk2 = mhz / 2
    ps0, ps1 = math.ceil(sysclk2 / 1.0) - 1, math.ceil(sysclk2 / 50.0) - 1
    mvk = lambda word, c: struct.pack("<I", (word & ~(0xFFFF << 7)) | (c << 7)).hex()
    lines = [f"# SPI0 at SYSCLK2 {sysclk2:.0f} MHz: LCD /{ps0 + 1} = {sysclk2 / (ps0 + 1):.2f} MHz, "
             f"flash /{ps1 + 1} = {sysclk2 / (ps1 + 1):.1f} MHz", "write:"]
    for addr, word, c in ((0xC00DB470, 0x03CA8428, (ps0 << 8) | 0x08), (0xC00DB484, 0x0001042A, (ps1 << 8) | 0x08)):
        assert (word >> 7) & 0xFFFF in (0x9508, 0x0208)
        lines += [f"  - model: {MODEL}", f"    addr: 0x{addr:08X}",
                  f'    expect: "{struct.pack("<I", word).hex()}"', f'    data: "{mvk(word, c)}"']
    return "\n".join(lines) + "\n"


def oc_variant(mhz):
    """The same OS at mhz. Zoom's bootloader skips the clock commands of the OS image, so
    asm/oc_boot.asm does it at run time: loaded into shared RAM, entered instead of the OS
    (the image's JumpClose points to it), sets PLL0 and the SDRAM clock / refresh, then jumps
    to the OS entry. VERSION reads "DU4@<mhz>"."""
    OUT_OC = out_oc(mhz)
    sys.path.insert(0, str(HERE))
    from overclock import plan
    from zoomms import cli, flash, parts
    m, pd, vco, (sdram, src, div5) = plan(mhz, 143.0)          # EM638165TS-7G: 143 MHz at CL3
    if src != "sysclk5":
        raise SystemExit(f"{mhz} MHz: SDRAM would stay on VCO / 4.5; oc_boot.asm only does SYSCLK5")
    sdrcr = int(15.6 * sdram)
    # Base updater part 129 entry point
    upd_bytes = UPDATER.read_bytes()
    p = [p for p in parts.find_parts(UPDATER) if p.resource_id == 129][0]
    entry = struct.unpack_from("<I", upd_bytes, p.offset + ais_jumpclose(upd_bytes[p.offset:p.offset + p.size]))[0]
    (HERE / "asm" / "oc_values.asm").write_text(
        f"; written by build_dialup4.py: {mhz} MHz core, VCO {vco:.0f}, SDRAM {sdram:.1f} MHz\n"
        f"OC_PLLM    .set {m}\nOC_POSTDIV .set {pd}\nOC_PLLDIV5 .set {div5}\n"
        f"OC_SDRCR   .set {sdrcr}\nOS_ENTRY   .set 0x{entry:08X}\n", newline="\n")
    code = assemble("oc_boot")
    (HERE / "patches" / f"dialup-oc{mhz}.yaml").write_text(f"""# DialUp overclock stub (asm/oc_boot.asm). Generated by cfw/dialup/build_dialup4.py.
# {mhz} MHz core (VCO {vco:.0f} MHz), SDRAM {sdram:.1f} MHz from SYSCLK5, refresh {sdrcr} clocks.
# The OS image's JumpClose is pointed at it after the build (it then jumps to 0x{entry:08X}).
name: dialup-oc{mhz}
description: Overclock to {mhz} MHz before the OS starts
builds: [{MODEL}]
{spi_writes(mhz)}section:
  - model: {MODEL}
    addr: 0x{OC_BASE:08X}
    source: cfw/dialup/asm/oc_boot.asm
    data: "{code.hex()}"
""", newline="\n")
    argv = ["build", str(UPDATER), "--build-id", MODEL, "--out", str(OUT_OC)]
    base_patches = ["dialup-version", "dialup-logo", "dialup-nodsplimit", f"dialup-oc{mhz}"]
    optional = ["dialup-volicon", "dialup-lowbatt-test", "dialup-batt-overlay", "dialup-overlay-text", "dialup-icon-test", "dialup-icon-custom", "dialup-iconsize-test", "dialup-frame-test", "dialup-cat6", "dialup-fps", "dialup-mastervol",
                "dialup-knob-close", "dialup-expr", "dialup-adcfast", "dialup-battfix", "dialup-largezdl", "dialup-poolsize", "dialup-zdl60", "dialup-fastanim", "dialup-sysex", "du5-cacheprobe", "du5-zdlflush", "dialup-zdl-probe-r1", "dialup-zdl-probe-r2", "dialup-zdl-probe-r3", "dialup-poolfit", "dialup-zdl-mix6", "dialup4-poolsize", "dialup-zdl-mix6b", "dialup-zdl-asym", "dialup-slot6-limit", "dialup-arena-expand"]
    # --hooks=a,b,c: explicit list of OPTIONAL hooks from the GUI builder.
    # Base patches stay always. Without the flag everything is enabled (old behaviour).
    hooks_arg = next((a for a in sys.argv if a.startswith("--hooks=")), None)
    if hooks_arg is not None:
        chosen = [h.strip() for h in hooks_arg.split("=", 1)[1].split(",") if h.strip()]
        unknown = [h for h in chosen if h not in optional]
        if unknown:
            raise SystemExit(f"unknown optional hooks: {unknown}; valid: {optional}")
        patches = base_patches + chosen
    else:
        patches = base_patches + optional
    if "--lag-test" in sys.argv:
        # temporary isolation build: drop the six UI hooks under investigation,
        # restore the smooth animation hook that was lost from the build list
        for hook in ("dialup-fps", "dialup-mastervol", "dialup-knob-close",
                     "dialup-expr", "dialup-adcfast"):
            patches.remove(hook)
        patches.insert(patches.index("dialup-nodsplimit") + 1, "dialup-fastanim")
    if "--stock-tiles" in sys.argv:
        patches.remove("dialup-cat6")   # test: native tiles + dialup-knob-close only
    for name in patches:
        argv += ["--patch", str(HERE / "patches" / f"{name}.yaml")]
    if cli.main(argv):
        sys.exit(1)
    exe = bytearray(OUT_OC.read_bytes())
    p = [p for p in parts.find_parts(OUT_OC) if p.resource_id == 129][0]
    ais = bytearray(exe[p.offset:p.offset + p.size])
    jc = ais_jumpclose(ais)
    assert struct.unpack_from("<I", ais, jc)[0] == entry
    struct.pack_into("<I", ais, jc, OC_BASE)
    old = f"DU{VER}\0\0"[:8].encode()
    new = f"D{VER.replace('.', '')}@{mhz}\0"[:8].encode()
    assert ais.count(old) == 2, (ais.count(old), old)
    ais = ais.replace(old, new)
    exe[p.offset:p.offset + p.size] = ais
    OUT_OC.write_bytes(flash._unsign(bytes(exe)))
    print(f"oc: {len(code)} B stub at 0x{OC_BASE:08X}, JumpClose 0x{entry:08X} -> 0x{OC_BASE:08X}; "
          f"core {mhz} MHz, SDRAM {sdram:.1f} MHz, SDRCR {sdrcr}")


def main():
    (HERE / "patches" / "dialup-version.yaml").write_text(version_yaml(), newline="\n")
    (HERE / "patches" / "dialup-cat6.yaml").write_text(cat6_yaml(), newline="\n")
    (HERE / "patches" / "dialup-fps.yaml").write_text(fps_yaml(), newline="\n")
    (HERE / "patches" / "dialup-mastervol.yaml").write_text(mastervol_yaml(), newline="\n")
    (HERE / "patches" / "dialup-volicon.yaml").write_text(volicon_yaml(), newline="\n")
    (HERE / "patches" / "dialup-batt-overlay.yaml").write_text(batt_overlay_yaml(), newline="\n")
    (HERE / "patches" / "dialup-knob-close.yaml").write_text(knob_close_yaml(), newline="\n")
    (HERE / "patches" / "dialup-expr.yaml").write_text(expr_yaml(), newline="\n")
    (HERE / "patches" / "dialup-sysex.yaml").write_text(sysex_yaml(), newline="\n")
    sys.path[:0] = [str(p) for p in ZOOMMS]
    from zoomms import cli
    OUT.parent.mkdir(exist_ok=True)
    # Собираем ТОЛЬКО разогнанные версии:
    for mhz in OC_MHZ:
        oc_variant(mhz)
        if "--no-full" not in sys.argv:
            full_variant(out_oc(mhz), out_oc(mhz).with_name(out_oc(mhz).name.replace("-oc", "-full-oc")))
    print(f"Build completed for version {VER} (Overclock 408 MHz only).")
    if "--emu" in sys.argv:
        cli.main(["updater-parts", str(out_oc(408)), "--out", sys.argv[sys.argv.index("--emu") + 1]])


if __name__ == "__main__":
    main()
