"""Remove Zoom branding from the final Windows updater executable.

The installer is built from the official updater; even after replacing its
firmware resources, the PE wrapper still contains Zoom icons, version strings
and window titles. This module patches those in place, keeping all resource
sizes and string lengths unchanged.
"""
from pathlib import Path
import struct

import pefile

# Same byte length replacements, so no PE offsets move.
ASCII_REPLACEMENTS = [
    (b"ZOOM MS-70CDR v2.10 Updater", b"DU5X CFW Updater           "),
    (b"ZOOM MS Series", b"DU5X MS Series"),
    (b"ZOOM Corporation", b"DU5X Corporation"),
    (b"Zoom Corporation", b"DU5X Corporation"),
    (b"ZOOM EFFECT DLL SYSTEM VER", b"DU5X EFFECT DLL SYSTEM VER"),
]
UTF16_REPLACEMENTS = [
    ("ZOOM Corporation".encode("utf-16le"), "DU5X Corporation".encode("utf-16le")),
    ("(C) ZOOM Corporation.  All rights reserved.".encode("utf-16le"),
     "(C) DU5X Corporation.  All rights reserved.".encode("utf-16le")),
]


def replace_equal(data: bytearray, old: bytes, new: bytes):
    if len(old) != len(new):
        raise ValueError(f"length mismatch: {old!r} -> {new!r}")
    pos = 0
    count = 0
    while True:
        i = data.find(old, pos)
        if i < 0:
            break
        data[i:i + len(new)] = new
        pos = i + len(new)
        count += 1
    return count


def neutral_icon(resource: bytes) -> bytes:
    """Return a neutral icon resource of exactly the same size."""
    if len(resource) < 40:
        return resource
    header = bytes(resource[:40])
    bi_size, width, height, planes, bitcount = struct.unpack_from("<IiiHH", header, 0)
    if bi_size != 40 or width <= 0 or height <= 0 or bitcount not in (1, 4, 8, 24, 32):
        return resource
    h = height // 2
    if h <= 0:
        return resource

    if bitcount <= 8:
        clr_used, = struct.unpack_from("<I", header, 32)
        colors = clr_used or (1 << bitcount)
        palette = bytes([0x40, 0x40, 0x40, 0]) * colors
        xor_row = ((width * bitcount + 31) // 32) * 4
        xor = bytes(xor_row * h)
    else:
        palette = b""
        xor_row = ((width * bitcount + 31) // 32) * 4
        xor = bytearray(xor_row * h)
        if bitcount == 24:
            for row in range(h):
                base = row * xor_row
                for x in range(width):
                    p = base + x * 3
                    xor[p] = 0x40
                    xor[p + 1] = 0x40
                    xor[p + 2] = 0x40
        else:
            for row in range(h):
                base = row * xor_row
                for x in range(width):
                    p = base + x * 4
                    xor[p] = 0x40
                    xor[p + 1] = 0x40
                    xor[p + 2] = 0x40
                    xor[p + 3] = 0xFF
        xor = bytes(xor)

    and_row = ((width + 31) // 32) * 4
    mask = bytes(and_row * h)
    out = header + palette + xor + mask
    if len(out) > len(resource):
        return resource
    return out + bytes(len(resource) - len(out))


def clean(path: Path):
    data = bytearray(path.read_bytes())
    stats = {}
    for old, new in ASCII_REPLACEMENTS:
        stats[old.decode("ascii", "replace")] = replace_equal(data, old, new)
    for old, new in UTF16_REPLACEMENTS:
        stats[old.decode("utf-16le", "replace")] = replace_equal(data, old, new)

    pe = pefile.PE(data=data, fast_load=True)
    pe.parse_data_directories(directories=[pefile.DIRECTORY_ENTRY["IMAGE_DIRECTORY_ENTRY_RESOURCE"]])
    icons = 0
    for entry in pe.DIRECTORY_ENTRY_RESOURCE.entries:
        if entry.id != 3 or not hasattr(entry, "directory"):  # RT_ICON
            continue
        for name_entry in entry.directory.entries:
            for lang_entry in name_entry.directory.entries:
                rva = lang_entry.data.struct.OffsetToData
                size = lang_entry.data.struct.Size
                off = pe.get_offset_from_rva(rva)
                old = bytes(data[off:off + size])
                new = neutral_icon(old)
                if new != old:
                    data[off:off + size] = new
                    icons += 1
    path.write_bytes(data)
    return stats, icons


if __name__ == "__main__":
    import sys
    p = Path(sys.argv[1])
    stats, icons = clean(p)
    print(f"cleaned {p}: icons={icons}")
    for k, v in stats.items():
        if v:
            print(f"  {v}x {k}")
