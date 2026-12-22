"""Draws res/app.ico: an orange tile with a T and the text cursor after it. Every edge sits on a whole pixel.
Also docs/icon.png, large and without the ink edge, for places that cut pictures round."""
import os, struct, zlib

INK, ORANGE = (13, 13, 13, 255), (217, 119, 87, 255)

def png(size, framed=True):
    px = [[ORANGE] * size for _ in range(size)]
    def rect(x0, y0, x1, y1, c):
        for y in range(y0, y1):
            for x in range(x0, x1):
                px[y][x] = c
    edge = max(1, round(size / 32)) if framed else 0
    rect(0, 0, size, edge, INK); rect(0, size - edge, size, size, INK)
    rect(0, 0, edge, size, INK); rect(size - edge, 0, size, size, INK)
    top, low, thick = round(size * 0.27), size - round(size * 0.27), max(2, round(size * 0.14))
    left, wide = round(size * 0.18), round(size * 0.46)
    stem, caret, thin, over = left + (wide - thick) // 2, left + wide + max(1, round(size * 0.1)), max(1, round(size * 0.05)), max(1, round(size * 0.07))
    rect(left, top, left + wide, top + thick, INK); rect(stem, top, stem + thick, low, INK)
    rect(caret, top - over, caret + thin, low + over, INK)
    raw = b"".join(b"\0" + b"".join(bytes(p) for p in row) for row in px)
    chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")

sizes = [16, 20, 24, 32, 40, 48, 64, 256]
images = [png(s) for s in sizes]
out, offset = struct.pack("<HHH", 0, 1, len(sizes)), 6 + 16 * len(sizes)
for s, data in zip(sizes, images):
    out += struct.pack("<BBBBHHII", s % 256, s % 256, 0, 0, 1, 32, len(data), offset)
    offset += len(data)
here = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(here, "..", "docs", "icon.png"), "wb") as f:
    f.write(png(512, framed=False))
path = os.path.join(here, "..", "res", "app.ico")
with open(path, "wb") as f:
    f.write(out + b"".join(images))
print("wrote", os.path.normpath(path), len(out) + sum(map(len, images)), "bytes")
