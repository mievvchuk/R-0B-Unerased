"""Іконка гри: голова R-0B на темній плашці.

Запуск:  python tools/make_icon.py
Створює  icon.png (256x256, іконка вікна) та icon.ico (16-256 px, іконка exe) у корені проєкту.
Піксель-арт 16x16 збільшується без згладжування, тож у кожному розмірі лишається чітким.
"""
import os
import struct
import zlib

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")

PAL = {
    "k": "#1b1b2a",  # контур
    "g": "#8b9bb4",  # сірий метал
    "l": "#c0cbdc",  # світлий метал
    "d": "#5a6988",  # темний метал
    "b": "#262b44",  # плашка
    "B": "#3a4466",  # світліший край плашки
    "e": "#2ce8f5",  # очі
    "y": "#feae34",  # вогник антени
}

# Голова R-0B — ті самі пікселі, що й у спрайті (tools/make_assets.py, ROBOT_BASE, рядки 0-9),
# поставлена на закруглену плашку 16x16.
ICON = [
    ".kkkkkkkkkkkkkk.",
    "kbbbbbbbbbbbbbbk",
    "kbbbbbbbbbybbbbk",
    "kbbbbbbbbbkbbbbk",
    "kbbkkkkkkkkkkbbk",
    "kbkllllllllllkbk",
    "kbklkkkkkkkkgkbk",
    "kbklkkeekeekgkbk",
    "kbklkkeekeekgkbk",
    "kbklkkkkkkkkgkbk",
    "kbkgggggggggdkbk",
    "kbbkkkkkkkkkkbbk",
    "kbbbkkddddkkbbbk",
    "kbkdlllllllldkbk",
    "kbkdggggggggdkbk",
    ".kkkkkkkkkkkkkk.",
]
assert len(ICON) == 16 and all(len(r) == 16 for r in ICON)


def rgba(ch):
    c = PAL.get(ch)
    if not c:
        return (0, 0, 0, 0)
    return (int(c[1:3], 16), int(c[3:5], 16), int(c[5:7], 16), 255)


def png(scale):
    """PNG-файл (байти) іконки, збільшеної у scale разів."""
    size = 16 * scale
    raw = b""
    for y in range(size):
        row = ICON[y // scale]
        raw += b"\x00" + b"".join(bytes(rgba(row[x // scale])) for x in range(size))

    def chunk(t, data):
        c = t + data
        return struct.pack(">I", len(data)) + c + struct.pack(">I", zlib.crc32(c) & 0xFFFFFFFF)

    return (b"\x89PNG\r\n\x1a\n"
            + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw, 9))
            + chunk(b"IEND", b""))


def ico(scales):
    """ICO з PNG усередині (так уміє Windows Vista і новіші)."""
    images = [png(s) for s in scales]
    head = struct.pack("<HHH", 0, 1, len(images))
    offset = 6 + 16 * len(images)
    entries = b""
    for s, data in zip(scales, images):
        size = 16 * s
        dim = 0 if size >= 256 else size   # 0 означає 256
        entries += struct.pack("<BBBBHHII", dim, dim, 0, 0, 1, 32, len(data), offset)
        offset += len(data)
    return head + entries + b"".join(images)


with open(os.path.join(ROOT, "icon.png"), "wb") as f:
    f.write(png(16))
with open(os.path.join(ROOT, "icon.ico"), "wb") as f:
    f.write(ico([1, 2, 3, 4, 8, 16]))
print("icon.png, icon.ico — готово")
