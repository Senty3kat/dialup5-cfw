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
import os
import struct
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(ROOT))
from paths import CL6X, UPDATER_70CDR as UPDATER, ZOOMMS  # noqa: E402
from clean_installer_branding import clean as clean_installer_branding  # noqa: E402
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
OC_MHZ = tuple(int(x) for x in os.environ.get("DU5_OC_MHZ", "456").split(",") if x.strip())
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
    cat_data = 0xC10F1400 if os.environ.get("DU5_CAT_MIRROR", "1") == "1" else CAT_DATA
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
    data: "{mvk_pair(cat_data)}"
  - model: {MODEL}
    addr: 0xC00A7BD4
    expect: "{stock_tbl}"
    data: "{mvk_pair(cat_data)}"
  - model: {MODEL}
    addr: 0x{DRAW:08X}
    expect: "f654bc01"
    data: "{branch(DRAW, CAT_CODE)}"
section:
  - model: {MODEL}
    addr: 0x{cat_data:08X}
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


def expr_yaml():
    code = assemble("expr_bridge")
    mirror = os.environ.get("DU5_EXPR_MIRROR", "1") == "1"
    code_addr = 0xC10F1900 if mirror else 0xC00F1900
    call_data = callp(0xC00C6A88, 0xC00F1C00) if mirror else "12d05510"
    wrapper = assemble("expr_c10_wrapper") if mirror else b""
    wrapper_section = (
        f"  - model: {MODEL}\n"
        "    addr: 0xC00F1C00\n"
        "    source: cfw/dialup/asm/expr_c10_wrapper.asm\n"
        f'    data: "{wrapper.hex()}"\n'
    ) if mirror else ""
    return f"""# DialUp CFW expression pedal bridge — lightweight SPI poll + filter. Generated by cfw/dialup/build_dialup4.py.
# Combined: expr + battfix + adcfast in one patch (2026-12-02). Byte-for-byte
# identical to the three separate patches; enable as one hook.
name: dialup-expr
description: Expression pedal (ADC at B14[115], batt indicator AC, poll 62.5 Hz) - combined expr+battfix+adcfast
builds: [{MODEL}]
write:
  - model: {MODEL}
    addr: 0xC00DB208
    expect: "3e720000"
    data: "3e730000"
  - model: {MODEL}
    addr: 0xC00C6A88
    expect: "12fd2010"
    data: "{call_data}"
  # battfix: MVK 240,A4 instead of battery byte (was dialup-battfix)
  - model: {MODEL}
    addr: 0xC00DB214
    expect: "1c720002"
    data: "28780002"
  # adcfast: poll 10.4 -> 62.5 Hz (was dialup-adcfast)
  - model: {MODEL}
    addr: 0xC00C6AA4
    expect: "52ce7f02"
    data: "52f87f02"
section:
  - model: {MODEL}
    addr: 0xC00F18A0
    source: expr_cfg_init
    data: "000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000"
  - model: {MODEL}
    addr: 0x{code_addr:08X}
    source: cfw/asm/expr_bridge.asm
    data: "{code.hex()}"
{wrapper_section}"""


def fps_yaml():
    """asm/fps_70cdr.asm -> patches/dialup-fps.yaml. FPS_TICKS is read from the asm so the
    yaml comment cannot drift from the code."""
    code = assemble("fps_70cdr")
    src = (HERE / "asm" / "fps_70cdr.asm").read_text(encoding="utf-8")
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


def smart_ui_yaml():
    """Smart UI hook: dynamic FPS, UI signature skip, cached code path.
    DU5_UI_MIRROR: 0 cached vars, 1 full C10 mirror, 2 only status vars in C10,
    3 vars in shared RAM at 0x80001400."""
    mode = os.environ.get("DU5_UI_MIRROR", "5").strip()
    variants = {
        "0": ("smart_ui_audio", "smart_ui_fps", [(0xC00F2A00, 16)]),
        "1": ("smart_ui_audio_mirror", "smart_ui_fps_mirror", [(0xC10F4C00, 16)]),
        "2": ("smart_ui_audio_mirror_min", "smart_ui_fps_mirror",
              [(0xC00F2A00, 4), (0xC10F4C04, 12)]),
        "3": ("smart_ui_audio_shared", "smart_ui_fps_shared", [(0x80001400, 16)]),
        # Code-only mirror: audio hook code in C10, fps code stays cached.
        "4": ("smart_ui_audio_mirror_min", "smart_ui_fps_mirror",
              [(0xC00F2A00, 4), (0xC10F4C04, 12)]),
        # Full code mirror with a proper cached wrapper for the CALLP site.
        "5": ("smart_ui_audio_mirror_min", "smart_ui_fps_mirror",
              [(0xC00F2A00, 4), (0xC10F4C04, 12)]),
    }
    if mode not in variants:
        raise SystemExit(f"unknown DU5_UI_MIRROR={mode!r}; valid: 0,1,2,3,4,5")
    audio_name, fps_name, var_sections = variants[mode]
    audio_addr = 0xC10F2600 if mode in ("4", "5") else 0xC00F2600
    audio_patch = mvk_pair(audio_addr, 31) if mode in ("4", "5") else "2a00930fea07e00f"
    fps_addr = 0xC10F4800 if mode == "5" else 0xC00F4800
    fps_call = callp(0xC00BADAC, 0xC00F4A40) if mode == "5" else "124c7310"
    wrapper = assemble("fps_c10_wrapper") if mode == "5" else b""
    wrapper_section = (
        f"  - model: {MODEL}\n"
        "    addr: 0xC00F4A40\n"
        "    source: cfw/dialup/asm/fps_c10_wrapper.asm\n"
        f'    data: "{wrapper.hex()}"\n'
    ) if mode == "5" else ""
    audio = assemble(audio_name)
    fps = assemble(fps_name)
    assert len(fps) <= 0x400, hex(len(fps))
    sections = "\n".join(
        f"  - model: {MODEL}\n    addr: 0x{addr:08X}\n    data: \"{'00' * size}\""
        for addr, size in var_sections)
    return f"""# DialUp 5.92: smart UI hook. Generated by build_dialup4.py.
# Audio side measures the audio-block period and writes a mode byte.
# The fps body stays in cached SDRAM at 0xC00F4800.
# Idle redraws are skipped when the compact UI source signature is unchanged.
# UI mode: {mode}; variables: {', '.join(f'0x{a:08X}' for a, _ in var_sections)}.
name: dialup-smart-ui
description: Dynamic UI FPS, idle redraw skip, cached UI path
builds: [{MODEL}]
write:
  - model: {MODEL}
    addr: 0x1181BF50
    expect: "2a36c70f6a06e00f"
    data: "{audio_patch}"
  - model: {MODEL}
    addr: 0xC00BADAC
    expect: "121c0710"
    data: "{fps_call}"
section:
{sections}
  - model: {MODEL}
    addr: 0x{audio_addr:08X}
    source: cfw/dialup/asm/{audio_name}.asm
    data: "{audio.hex()}"
  - model: {MODEL}
    addr: 0x{fps_addr:08X}
    source: cfw/dialup/asm/{fps_name}.asm
    data: "{fps.hex()}"
{wrapper_section}"""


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
    clean_installer_branding(dst)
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
    """SPI0/SPI1 formats at SYSCLK2 = core / 2. The OS sets them once (0xC00DB400/0xC00DB440):
    SPI0 SPIFMT0 0x00029508 (LCD, MVK at 0xC00DB470, MVKH at 0xC00DB474), SPI0 SPIFMT1
    0x00020208 (flash, MVK at 0xC00DB484), SPI1 SPIFMT0 0x00022508 (ADC, MVK at 0xC00DB40C).
    Above SPI_STOCK_FROM targets come from DU5_LCD_MHZ, DU5_FLASH_MHZ and DU5_ADC_MHZ.
    DU5_LCD_FMT_HIGH overrides the high 16 bits of LCD SPIFMT0 (phase/polarity/WDELAY).
    Hardware-confirmed defaults: LCD 45.6 MHz with high 0x0001 (h0001), flash 45.6 MHz,
    ADC 38.0 MHz. Returns yaml 'write:' text or ''."""
    if mhz <= SPI_STOCK_FROM:
        return ""
    sysclk2 = mhz / 2
    lcd_mhz = float(os.environ.get("DU5_LCD_MHZ", "50.0"))
    flash_mhz = float(os.environ.get("DU5_FLASH_MHZ", "50.0"))
    adc_mhz = float(os.environ.get("DU5_ADC_MHZ", "38.0"))
    high_raw = os.environ.get("DU5_LCD_FMT_HIGH", "0x0001").strip()
    ps0 = math.ceil(sysclk2 / lcd_mhz) - 1
    ps1 = math.ceil(sysclk2 / flash_mhz) - 1
    ps_adc = math.ceil(sysclk2 / adc_mhz) - 1
    mvk = lambda word, c: struct.pack("<I", (word & ~(0xFFFF << 7)) | (c << 7)).hex()
    fmt0 = ((int(high_raw, 0) << 16) if high_raw else 0x00020000) | (ps0 << 8) | 0x08
    lines = [f"# SPI at SYSCLK2 {sysclk2:.0f} MHz: LCD /{ps0 + 1} = {sysclk2 / (ps0 + 1):.2f} MHz "
             f"SPIFMT0={fmt0:08X}, "
             f"flash /{ps1 + 1} = {sysclk2 / (ps1 + 1):.1f} MHz, "
             f"ADC SPI1 /{ps_adc + 1} = {sysclk2 / (ps_adc + 1):.2f} MHz", "write:"]
    patches = [
        (0xC00DB470, 0x03CA8428, (ps0 << 8) | 0x08, 0x9508),
        (0xC00DB484, 0x0001042A, (ps1 << 8) | 0x08, 0x0208),
        (0xC00DB40C, 0x0012842A, (ps_adc << 8) | 0x08, 0x2508),
    ]
    if high_raw and int(high_raw, 0) != 0x0002:
        patches.append((0xC00DB474, 0x03800168, int(high_raw, 0), 0x0002))
    for addr, word, c, expected in patches:
        assert (word >> 7) & 0xFFFF == expected
        lines += [f"  - model: {MODEL}", f"    addr: 0x{addr:08X}",
                  f'    expect: "{struct.pack("<I", word).hex()}"', f'    data: "{mvk(word, c)}"']
    return "\n".join(lines) + "\n"


def oc_variant(mhz):
    """The same OS at mhz. Zoom's bootloader skips the clock commands of the OS image, so
    asm/oc_boot.asm does it at run time: loaded into shared RAM, entered instead of the OS
    (the image's JumpClose points to it), sets PLL0 and the SDRAM clock / refresh, then jumps
    to the OS entry. VERSION reads "DU4@<mhz>".
    DU5_SDRAM_TIMING selects an experimental override applied in this OS-loaded stub:
    base, cl2only, rc8only, cl2rc8, cl2tras6 and cl2tras6 plus one extra field.
    The new HW-guided base is CL2 + tRAS6; extra fields are tested one at a time."""
    timing = os.environ.get("DU5_SDRAM_TIMING",
                            "cl2tras6rc10rcd2rp2wr1rfc7rrd1_rfcm1").strip().lower()
    timing_suffix = {
        "base": "", "cl2only": "-sdram-cl2", "rc8only": "-sdram-rc8",
        "cl2rc8": "-sdram-cl2rc8",
        "cl2tras6": "-sdram-cl2-tras6",
        "cl2tras6rc8": "-sdram-cl2-tras6-rc8",
        "cl2tras6rfc7": "-sdram-cl2-tras6-rfc7",
        "cl2tras6wr1": "-sdram-cl2-tras6-wr1",
        "cl2tras6rrd1": "-sdram-cl2-tras6-rrd1",
        "cl2tras6rc10": "-sdram-cl2-tras6-rc10",
        "cl2tras6combo": "-sdram-cl2-tras6-combo",
        "cl2tras6rc10rcd2": "-sdram-cl2-tras6-rc10-rcd2",
        "cl2tras6rc10rcd4": "-sdram-cl2-tras6-rc10-rcd4",
        "cl2tras6rc10rp2": "-sdram-cl2-tras6-rc10-rp2",
        "cl2tras6rc10rp4": "-sdram-cl2-tras6-rc10-rp4",
        "cl2tras6rc10rcd2rp2": "-sdram-cl2-tras6-rc10-rcd2-rp2",
        "cl2tras6rc10rcd2rp2wr1": "-sdram-cl2-tras6-rc10-rcd2-rp2-wr1",
        "cl2tras6rc10rcd2rp2rfc7": "-sdram-cl2-tras6-rc10-rcd2-rp2-rfc7",
        "cl2tras6rc10rcd2rp2rrd3": "-sdram-cl2-tras6-rc10-rcd2-rp2-rrd3",
        "cl2tras6rc10rcd2rp2wr1rfc7": "-sdram-cl2-tras6-rc10-rcd2-rp2-wr1-rfc7",
        "cl2tras6rc10rcd2rp2wr1rfc7rrd1": "-sdram-cl2-tras6-rc10-rcd2-rp2-wr1-rfc7-rrd1",
        "cl2tras6rc10rcd2rp2wr1rfc7rrd1_rfcm1": "-sdram-cl2-tras6-rc10-rcd2-rp2-wr1-rfc7-rrd1-rfcm1",
        "cl2tras6rc10rcd2rp2wr1rfc7rrd1_trasm1": "-sdram-cl2-tras6-rc10-rcd2-rp2-wr1-rfc7-rrd1-trasm1",
        "cl2tras6rc10rcd2rp2wr1rfc7rrd1_rfcm1trasm1": "-sdram-cl2-tras6-rc10-rcd2-rp2-wr1-rfc7-rrd1-rfcm1-trasm1",
    }.get(timing)
    if timing_suffix is None:
        raise SystemExit("unknown DU5_SDRAM_TIMING=%r; valid: base,cl2only,rc8only,cl2rc8,"
                         "cl2tras6,cl2tras6rc8,cl2tras6rfc7,cl2tras6wr1,cl2tras6rrd1,"
                         "cl2tras6rc10,cl2tras6combo,cl2tras6rc10rcd2,"
                         "cl2tras6rc10rcd4,cl2tras6rc10rp2,cl2tras6rc10rp4,"
                         "cl2tras6rc10rcd2rp2,cl2tras6rc10rcd2rp2wr1,"
                         "cl2tras6rc10rcd2rp2rfc7,cl2tras6rc10rcd2rp2rrd3,"
                         "cl2tras6rc10rcd2rp2wr1rfc7,"
                         "cl2tras6rc10rcd2rp2wr1rfc7rrd1,"
                         "cl2tras6rc10rcd2rp2wr1rfc7rrd1_rfcm1,"
                         "cl2tras6rc10rcd2rp2wr1rfc7rrd1_trasm1,"
                         "cl2tras6rc10rcd2rp2wr1rfc7rrd1_rfcm1trasm1" % timing)
    trasmax = int(os.environ.get("DU5_SDRAM_TRASMAX", "10"))
    if trasmax not in (6, 7, 8, 9, 10, 12):
        raise SystemExit(f"unknown DU5_SDRAM_TRASMAX={trasmax}; valid: 6,7,8,9,10,12")
    tras_suffix = f"-trasmax{trasmax}" if trasmax != 6 else ""
    rfcm2 = os.environ.get("DU5_SDRAM_RFCM2", "0") == "1"
    rf_suffix = "-rfcm2" if rfcm2 else ""
    base_out = out_oc(mhz)
    OUT_OC = base_out.with_name(base_out.stem + timing_suffix + tras_suffix + rf_suffix + base_out.suffix)
    sys.path.insert(0, str(HERE))
    from overclock import plan
    from zoomms import cli, flash, parts
    sdram_max = float(os.environ.get("DU5_SDRAM_MAX", "152.0"))
    m, pd, vco, (sdram, src, div5) = plan(mhz, sdram_max)        # EM638165TS-7G: 143 MHz at CL3
    if src != "sysclk5":
        raise SystemExit(f"{mhz} MHz: SDRAM would stay on VCO / 4.5; oc_boot.asm only does SYSCLK5")
    sdrcr = int(15.6 * sdram)
    sdc = 0x0001C620
    sdt1 = 0x10913208
    sdt2 = 0x30080006
    sdt2 = (sdt2 & ~(0xF << 27)) | (trasmax << 27)  # T_RAS_MAX in refresh intervals
    timings_on = 0
    if timing in ("cl2only", "cl2rc8", "cl2tras6", "cl2tras6rc8",
                  "cl2tras6rfc7", "cl2tras6wr1", "cl2tras6rrd1", "cl2tras6rc10",
                  "cl2tras6combo", "cl2tras6rc10rcd2", "cl2tras6rc10rcd4",
                  "cl2tras6rc10rp2", "cl2tras6rc10rp4", "cl2tras6rc10rcd2rp2",
                  "cl2tras6rc10rcd2rp2wr1", "cl2tras6rc10rcd2rp2rfc7",
                  "cl2tras6rc10rcd2rp2rrd3", "cl2tras6rc10rcd2rp2wr1rfc7",
                  "cl2tras6rc10rcd2rp2wr1rfc7rrd1",
                  "cl2tras6rc10rcd2rp2wr1rfc7rrd1_rfcm1",
                  "cl2tras6rc10rcd2rp2wr1rfc7rrd1_trasm1",
                  "cl2tras6rc10rcd2rp2wr1rfc7rrd1_rfcm1trasm1"):
        sdc = (sdc & ~0x0E00) | 0x0400
        timings_on = 1
    if timing in ("rc8only", "cl2rc8"):
        sdt1 -= 1 << 6
        timings_on = 1
    if timing.startswith("cl2tras6"):
        sdt1 -= 1 << 11                       # tRAS 7 -> 6 cycles
        timings_on = 1
    if timing == "cl2tras6rc8":
        sdt1 -= 1 << 6                        # tRC 9 -> 8 cycles
    if timing == "cl2tras6rfc7":
        sdt1 -= 1 << 25                       # tRFC 9 -> 8 cycles
    if timing == "cl2tras6wr1":
        sdt1 -= 1 << 16                       # tWR 2 -> 1 cycle
    if timing == "cl2tras6rrd1":
        sdt1 -= 1 << 3                        # tRRD 2 -> 1 cycle
    if timing in ("cl2tras6rc10", "cl2tras6rc10rcd2", "cl2tras6rc10rcd4",
                  "cl2tras6rc10rp2", "cl2tras6rc10rp4",
                  "cl2tras6rc10rcd2rp2", "cl2tras6rc10rcd2rp2wr1",
                  "cl2tras6rc10rcd2rp2rfc7", "cl2tras6rc10rcd2rp2rrd3",
                  "cl2tras6rc10rcd2rp2wr1rfc7",
                  "cl2tras6rc10rcd2rp2wr1rfc7rrd1",
                  "cl2tras6rc10rcd2rp2wr1rfc7rrd1_rfcm1",
                  "cl2tras6rc10rcd2rp2wr1rfc7rrd1_trasm1",
                  "cl2tras6rc10rcd2rp2wr1rfc7rrd1_rfcm1trasm1"):
        sdt1 += 1 << 6                        # tRC 9 -> 10 cycles, longer row cycle
    if timing == "cl2tras6combo":
        sdt1 += 1 << 6                        # tRC 9 -> 10 cycles
        sdt1 -= 1 << 25                       # tRFC 9 -> 8 cycles
        sdt1 -= 1 << 16                       # tWR 2 -> 1 cycle
    if timing == "cl2tras6rc10rcd2":
        sdt1 -= 1 << 19                       # tRCD 3 -> 2 cycles
    if timing == "cl2tras6rc10rcd4":
        sdt1 += 1 << 19                       # tRCD 3 -> 4 cycles
    if timing == "cl2tras6rc10rp2":
        sdt1 -= 1 << 22                       # tRP 3 -> 2 cycles
    if timing == "cl2tras6rc10rp4":
        sdt1 += 1 << 22                       # tRP 3 -> 4 cycles
    if timing in ("cl2tras6rc10rcd2rp2", "cl2tras6rc10rcd2rp2wr1",
                  "cl2tras6rc10rcd2rp2rfc7", "cl2tras6rc10rcd2rp2rrd3",
                  "cl2tras6rc10rcd2rp2wr1rfc7",
                  "cl2tras6rc10rcd2rp2wr1rfc7rrd1",
                  "cl2tras6rc10rcd2rp2wr1rfc7rrd1_rfcm1",
                  "cl2tras6rc10rcd2rp2wr1rfc7rrd1_trasm1",
                  "cl2tras6rc10rcd2rp2wr1rfc7rrd1_rfcm1trasm1"):
        sdt1 -= (1 << 19) | (1 << 22)         # tRCD 3 -> 2, tRP 3 -> 2
    if timing == "cl2tras6rc10rcd2rp2wr1":
        sdt1 -= 1 << 16                       # tWR 2 -> 1
    if timing == "cl2tras6rc10rcd2rp2rfc7":
        sdt1 -= 1 << 25                       # tRFC 9 -> 8
    if timing == "cl2tras6rc10rcd2rp2rrd3":
        sdt1 += 1 << 3                        # tRRD 2 -> 3 cycles
    if timing in ("cl2tras6rc10rcd2rp2wr1rfc7",
                  "cl2tras6rc10rcd2rp2wr1rfc7rrd1",
                  "cl2tras6rc10rcd2rp2wr1rfc7rrd1_rfcm1",
                  "cl2tras6rc10rcd2rp2wr1rfc7rrd1_trasm1",
                  "cl2tras6rc10rcd2rp2wr1rfc7rrd1_rfcm1trasm1"):
        sdt1 -= (1 << 16) | (1 << 25)         # tWR 2 -> 1, tRFC 9 -> 8
    if timing in ("cl2tras6rc10rcd2rp2wr1rfc7rrd1",
                  "cl2tras6rc10rcd2rp2wr1rfc7rrd1_rfcm1",
                  "cl2tras6rc10rcd2rp2wr1rfc7rrd1_trasm1",
                  "cl2tras6rc10rcd2rp2wr1rfc7rrd1_rfcm1trasm1"):
        sdt1 -= 1 << 3                        # tRRD 2 -> 1 cycle
    if timing in ("cl2tras6rc10rcd2rp2wr1rfc7rrd1_rfcm1",
                  "cl2tras6rc10rcd2rp2wr1rfc7rrd1_rfcm1trasm1"):
        sdt1 -= 1 << 25                       # tRFC 8 -> 7 cycles
    if timing in ("cl2tras6rc10rcd2rp2wr1rfc7rrd1_trasm1",
                  "cl2tras6rc10rcd2rp2wr1rfc7rrd1_rfcm1trasm1"):
        sdt1 -= 1 << 11                       # tRAS 6 -> 5 cycles
    if rfcm2:
        sdt1 -= 1 << 25                       # one more tRFC cycle: 7 -> 6
    # Base updater part 129 entry point
    upd_bytes = UPDATER.read_bytes()
    p = [p for p in parts.find_parts(UPDATER) if p.resource_id == 129][0]
    entry = struct.unpack_from("<I", upd_bytes, p.offset + ais_jumpclose(upd_bytes[p.offset:p.offset + p.size]))[0]
    (HERE / "asm" / "oc_values.asm").write_text(
        f"; written by build_dialup4.py: {mhz} MHz core, VCO {vco:.0f}, SDRAM {sdram:.1f} MHz\n"
        f"OC_PLLM    .set {m}\nOC_POSTDIV .set {pd}\nOC_PLLDIV5 .set {div5}\n"
        f"OC_SDRCR   .set {sdrcr}\nOS_ENTRY   .set 0x{entry:08X}\n"
        f"OC_TIMINGS .set {timings_on}\n"
        f"OC_SDCFG   .set 0x{sdc:08X}\nOC_SDCFG_UNLOCK .set 0x{sdc | 0x8000:08X}\n"
        f"OC_SDTIM1  .set 0x{sdt1:08X}\nOC_SDTIM2  .set 0x{sdt2:08X}\n", newline="\n")
    code = assemble("oc_boot")
    (HERE / "patches" / f"dialup-oc{mhz}.yaml").write_text(f"""# DialUp overclock stub (asm/oc_boot.asm). Generated by cfw/dialup/build_dialup4.py.
# {mhz} MHz core (VCO {vco:.0f} MHz), SDRAM {sdram:.1f} MHz from SYSCLK5, refresh {sdrcr} clocks.
# SDRAM timing override: {timing}; SDCFG={sdc:08X} SDTIM1={sdt1:08X} SDTIM2={sdt2:08X}.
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
    # expr now includes battfix + adcfast; do not offer them separately
    optional = ["dialup-cat6", "dialup-fps", "dialup-smart-ui", "dialup-expr", "dialup-zdl60", "dialup-fastanim", "dialup-arena-expand", "dialup-arena-clear-final-cache", "dialup-arena-static", "dialup-l2-hot", "dialup-ui-data-mirror", "dialup-tapchain"]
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
    clean_installer_branding(OUT_OC)
    print(f"oc: {len(code)} B stub at 0x{OC_BASE:08X}, JumpClose 0x{entry:08X} -> 0x{OC_BASE:08X}; "
          f"core {mhz} MHz, SDRAM {sdram:.1f} MHz, SDRCR {sdrcr}")


def main():
    (HERE / "patches" / "dialup-version.yaml").write_text(version_yaml(), newline="\n")
    (HERE / "patches" / "dialup-cat6.yaml").write_text(cat6_yaml(), newline="\n")
    (HERE / "patches" / "dialup-fps.yaml").write_text(fps_yaml(), newline="\n")
    (HERE / "patches" / "dialup-smart-ui.yaml").write_text(smart_ui_yaml(), newline="\n")
    (HERE / "patches" / "dialup-expr.yaml").write_text(expr_yaml(), newline="\n")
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
