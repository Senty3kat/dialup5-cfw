#!/usr/bin/env python3
"""Boot logo for the Zoom MS 128x64 screen (BIN/133, first 1024 bytes).

Format (MIDISTOMP, flash.py): 8 pages x 128 columns, one byte = 8 vertical
pixels, bit 0 on top.

    python -I make_logo.py decode 133_data_133.bin stock.png
    python -I make_logo.py dialup  out_logo.bin out_logo.png
    python -I make_logo.py phone   out_logo.bin out_logo.png
    python -I make_logo.py phone4  out_logo.bin out_logo.png [TEXT]   (DialUp 4.x, art/phone4.txt)
Standard library only.
"""
import math
import struct
import sys
import zlib

W, H = 128, 64

# 5x7 font, rows top to bottom, 5 bits each (bit 4 = left column)
FONT = {
    "T": [0x1F, 0x04, 0x04, 0x04, 0x04, 0x04, 0x04],
    "E": [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x1F],
    "F": [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x10],
    "W": [0x11, 0x11, 0x11, 0x15, 0x15, 0x1B, 0x11],
    "D": [0x1E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x1E],
    "I": [0x0E, 0x04, 0x04, 0x04, 0x04, 0x04, 0x0E],
    "A": [0x0E, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
    "L": [0x10, 0x10, 0x10, 0x10, 0x10, 0x10, 0x1F],
    "U": [0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
    "P": [0x1E, 0x11, 0x11, 0x1E, 0x10, 0x10, 0x10],
    "M": [0x11, 0x1B, 0x15, 0x15, 0x11, 0x11, 0x11],
    "S": [0x0F, 0x10, 0x10, 0x0E, 0x01, 0x01, 0x1E],
    "6": [0x06, 0x08, 0x10, 0x1E, 0x11, 0x11, 0x0E],
    "0": [0x0E, 0x11, 0x13, 0x15, 0x19, 0x11, 0x0E],
    "O": [0x0E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
    "B": [0x1E, 0x11, 0x11, 0x1E, 0x11, 0x11, 0x1E],
    "-": [0x00, 0x00, 0x00, 0x1F, 0x00, 0x00, 0x00],
    ".": [0x00, 0x00, 0x00, 0x00, 0x00, 0x0C, 0x0C],
    "1": [0x04, 0x0C, 0x04, 0x04, 0x04, 0x04, 0x0E],
    "2": [0x0E, 0x11, 0x01, 0x02, 0x04, 0x08, 0x1F],
    "3": [0x1F, 0x02, 0x04, 0x02, 0x01, 0x11, 0x0E],
    "4": [0x02, 0x06, 0x0A, 0x12, 0x1F, 0x02, 0x02],
    "5": [0x1F, 0x10, 0x1E, 0x01, 0x01, 0x11, 0x0E],
    "7": [0x1F, 0x01, 0x02, 0x04, 0x08, 0x08, 0x08],
    "8": [0x0E, 0x11, 0x11, 0x0E, 0x11, 0x11, 0x0E],
    "9": [0x0E, 0x11, 0x11, 0x0F, 0x01, 0x02, 0x0C],
    "V": [0x11, 0x11, 0x11, 0x11, 0x11, 0x0A, 0x04],
    " ": [0] * 7,
}


def decode(b):
    px = [[0] * W for _ in range(H)]
    for page in range(8):
        for x in range(W):
            v = b[page * W + x]
            for bit in range(8):
                px[page * 8 + bit][x] = (v >> bit) & 1
    return px


def encode(px):
    out = bytearray(1024)
    for page in range(8):
        for x in range(W):
            v = 0
            for bit in range(8):
                v |= (px[page * 8 + bit][x] & 1) << bit
            out[page * W + x] = v
    return bytes(out)


def png(px, path, scale=4):
    rows = b""
    for y in range(H * scale):
        line = bytes(255 if px[y // scale][x // scale] else 0 for x in range(W * scale))
        rows += b"\0" + line

    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)

    data = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", W * scale, H * scale, 8, 0, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b""))
    open(path, "wb").write(data)


def text(px, s, x0, y0, sc):
    x = x0
    for ch in s:
        g = FONT[ch]
        for r, bits in enumerate(g):
            for c in range(5):
                if (bits >> (4 - c)) & 1:
                    for dy in range(sc):
                        for dx in range(sc):
                            px[y0 + r * sc + dy][x + c * sc + dx] = 1
        x += 6 * sc
    return x


def dialup():
    # Bottom rows stay empty like the stock logo: the OS prints the version there.
    px = [[0] * W for _ in range(H)]
    # "DIALUP" at scale 3 (6 chars * 18 px - 3 = 105 px wide, 21 px tall)
    w = 6 * 18 - 3
    text(px, "DIALUP", (W - w) // 2, 3, 3)
    # square wave under the title, like the Manchester signal of the probe
    y_hi, y_lo = 29, 35
    level = 1
    for x in range(12, W - 12):
        if (x - 12) % 6 == 0:
            for y in range(y_hi, y_lo + 1):
                px[y][x] = 1
            level ^= 1
        px[y_hi if level else y_lo][x] = 1
    return px


PHYS_H = 90          # square-pixel field; LCD rows are 1.4x tall
ASPECT = 1.4


def compress_90_to_64(phys):
    """Average PHYS_H rows down to H (LCD pixel aspect 1.4)."""
    out = [[0] * W for _ in range(H)]
    for y in range(H):
        a = y * PHYS_H / H
        b = (y + 1) * PHYS_H / H
        y0, y1 = int(a), max(int(a) + 1, int(b + 0.999))
        for x in range(W):
            acc = 0
            n = 0
            for yy in range(y0, min(y1, PHYS_H)):
                acc += phys[yy][x]
                n += 1
            out[y][x] = 1 if n and acc * 2 >= n else 0
    return out


def fill_rect(phys, x0, y0, x1, y1):
    for y in range(y0, y1):
        for x in range(x0, x1):
            if 0 <= y < PHYS_H and 0 <= x < W:
                phys[y][x] = 1


def fill_disk(phys, cx, cy, r):
    r2 = r * r
    for y in range(cy - r, cy + r + 1):
        for x in range(cx - r, cx + r + 1):
            if (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r2 and 0 <= y < PHYS_H and 0 <= x < W:
                phys[y][x] = 1


def clear_disk(phys, cx, cy, r):
    r2 = r * r
    for y in range(cy - r, cy + r + 1):
        for x in range(cx - r, cx + r + 1):
            if (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r2 and 0 <= y < PHYS_H and 0 <= x < W:
                phys[y][x] = 0


def sparkle(phys, cx, cy, r=3):
    for d in range(-r, r + 1):
        for yy, xx in ((cy + d, cx), (cy, cx + d)):
            if 0 <= yy < PHYS_H and 0 <= xx < W:
                phys[yy][xx] = 1
    for d in range(-1, 2):
        for yy, xx in ((cy + d, cx + d), (cy + d, cx - d)):
            if 0 <= yy < PHYS_H and 0 <= xx < W:
                phys[yy][xx] = 1


def phone():
    """Retro dial-up phone boot logo (ref: ChatGPT phone art).
    Drawn in the 128x90 physical field, then compressed to 128x64.
    Bottom stays empty: the OS prints the version there."""
    phys = [[0] * W for _ in range(PHYS_H)]

    def frame(x0, y0, x1, y1, t=2):
        fill_rect(phys, x0, y0, x1, y0 + t)
        fill_rect(phys, x0, y1 - t, x1, y1)
        fill_rect(phys, x0, y0, x0 + t, y1)
        fill_rect(phys, x1 - t, y0, x1, y1)

    # handset on top: two earpieces + thin bridge
    fill_rect(phys, 40, 14, 58, 26)      # left earpiece
    fill_rect(phys, 86, 14, 104, 26)     # right earpiece
    fill_rect(phys, 56, 18, 88, 24)      # bridge
    clear_disk(phys, 48, 20, 3)          # speaker hole
    clear_disk(phys, 96, 20, 3)

    # body outline (one trapezoid: wider at the bottom)
    frame(44, 30, 100, 46, 2)            # shoulder
    fill_rect(phys, 42, 46, 102, 50)     # widen
    fill_rect(phys, 38, 50, 106, 70)     # sides
    fill_rect(phys, 38, 68, 106, 70)     # close bottom of sides
    fill_rect(phys, 36, 70, 108, 76)     # base bar
    fill_rect(phys, 42, 76, 52, 80)      # feet
    fill_rect(phys, 92, 76, 102, 80)
    # open the belly so the dial can breathe
    clear_disk(phys, 72, 54, 16)

    # rotary dial: outer ring + face + hub + 10 finger holes
    cx, cy, r = 72, 54, 11
    fill_disk(phys, cx, cy, r)
    clear_disk(phys, cx, cy, r - 2)
    fill_disk(phys, cx, cy, 2)
    for i in range(10):
        ang = math.tau * i / 10 - 1.2
        hx = int(cx + 7.5 * math.cos(ang))
        hy = int(cy + 7.5 * math.sin(ang))
        clear_disk(phys, hx, hy, 1)
        fill_disk(phys, hx, hy, 0)  # keep a 1px hole (already clear)

    # cord: dashed line down the left side
    for y in range(30, 70, 6):
        fill_rect(phys, 26, y, 32, y + 3)

    # sparkles
    sparkle(phys, 18, 22, 3)
    sparkle(phys, 116, 32, 3)
    sparkle(phys, 112, 10, 2)
    sparkle(phys, 22, 78, 2)

    return compress_90_to_64(phys)


def phone4(label="DIAL-UP 5.9"):
    """DialUp 4.x boot logo: the isometric phone traced from art/dialup4_source.png
    (art/phone4.txt, one char per source pixel, classes 0 white .. 4 navy), widened
    1.4x because LCD rows are 1.4x tall, plus sparkles and a small label at the bottom.
    The OS prints its own version over rows ~47-63, so the CFW must switch that off."""
    import os
    art_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "art", "phone4.txt")
    art = [[int(c) for c in ln.strip()] for ln in open(art_path) if ln.strip() and not ln.startswith("#")]
    h, w = len(art), len(art[0])
    ws = int(round(w * ASPECT))
    px = [[0] * W for _ in range(H)]

    def put(x, y):
        if 0 <= x < W and 0 <= y < H:
            px[y][x] = 1

    ox, oy = (W - ws) // 2, 5
    for y in range(h):
        for x in range(ws):
            v = art[y][min(w - 1, int(x / ASPECT))]
            X, Y = x + ox, y + oy
            # blue and navy solid, light blue faces as sparse dots, pale and white empty
            if v >= 3 or (v == 2 and X % 2 == 0 and Y % 2 == 0):
                put(X, Y)

    def star(cx, cy, r):
        for d in range(-r, r + 1):
            put(cx, cy + d)
        rx = int(round(r * ASPECT))
        for d in range(-rx, rx + 1):
            put(cx + d, cy)
        px[cy][cx] = 0

    # big sparkle: long arms and a solid 5x3 centre
    for d in range(-4, 5):
        put(15, 10 + d)
    for d in range(-6, 7):
        put(15 + d, 10)
    for d in (-1, 0, 1):
        put(15 + d, 9)
        put(15 + d, 11)
    for x, y, r in ((26, 30, 2), (8, 44, 2), (112, 8, 2), (117, 30, 2), (103, 46, 1)):
        star(x, y, r)
    for x, y in ((6, 22), (30, 48), (122, 18), (96, 22)):
        put(x, y)
    text(px, label, (W - (len(label) * 6 - 1)) // 2, 56, 1)
    return px


def png_lcd(px, path, sx=5, sy=7):
    """Preview with the LCD's tall pixels (dark ink on a grey-green panel)."""
    rows = b""
    for y in range(H * sy):
        line = bytearray()
        for x in range(W * sx):
            line += bytes((24, 26, 25) if px[y // sy][x // sx] else (186, 202, 194))
        rows += b"\0" + bytes(line)

    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)

    data = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", W * sx, H * sy, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b""))
    open(path, "wb").write(data)


def test_logo():
    """Boot logo: TEST FW text + square wave.  No phone."""
    px = [[0] * W for _ in range(H)]
    # "TEST FW" at scale 3
    txt = "TEST FW"
    w = len(txt) * 18 - 3
    text(px, txt, (W - w) // 2, 3, 3)
    # square wave under the title
    y_hi, y_lo = 29, 35
    level = 1
    for x in range(12, W - 12):
        if (x - 12) % 6 == 0:
            for y in range(y_hi, y_lo + 1):
                px[y][x] = 1
            level ^= 1
        px[y_hi if level else y_lo][x] = 1
    # small dots frame
    for x in range(0, W, 8):
        px[0][x] = 1
        px[H - 1][x] = 1
    return px


if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "decode":
        png(decode(open(sys.argv[2], "rb").read()[:1024]), sys.argv[3])
    elif cmd == "dialup":
        px = dialup()
        open(sys.argv[2], "wb").write(encode(px))
        png(px, sys.argv[3])
        assert decode(encode(px)) == px
    elif cmd == "test":
        px = test_logo()
        open(sys.argv[2], "wb").write(encode(px))
        png(px, sys.argv[3])
        assert decode(encode(px)) == px
    elif cmd == "phone4":
        px = phone4(sys.argv[4] if len(sys.argv) > 4 else "DIAL-UP 5.9")
        open(sys.argv[2], "wb").write(encode(px))
        png(px, sys.argv[3])
        png_lcd(px, sys.argv[3].replace(".png", "_lcd.png"))
        assert decode(encode(px)) == px
    elif cmd == "phone":
        px = phone()
        open(sys.argv[2], "wb").write(encode(px))
        png(px, sys.argv[3])
        assert decode(encode(px)) == px
