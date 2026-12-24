"""Draws the app icon (1024x1024 RGB, no alpha) with the standard library only."""
import struct, zlib
from pathlib import Path

N, S = 1024, 2
SKY, SAND, ROAD = (247, 226, 184), (214, 170, 105), (52, 56, 63)
EDGE, LANE, GREEN, WHITE, POLE = (245, 241, 230), (255, 196, 36), (0, 122, 77), (255, 255, 255), (105, 110, 116)
HORIZON = 560


def rounded(x, y, x0, y0, x1, y1, r):
    cx, cy = min(max(x, x0 + r), x1 - r), min(max(y, y0 + r), y1 - r)
    return (x - cx) ** 2 + (y - cy) ** 2 <= r * r


def arrow(x, y):
    head = 112 <= y <= 262 and abs(x - 512) <= (y - 112) * 0.98
    shaft = 250 <= y <= 372 and abs(x - 512) <= 50
    return head or shaft


def color(x, y):
    if rounded(x, y, 252, 70, 772, 420, 56):
        if arrow(x, y):
            return WHITE
        if rounded(x, y, 272, 90, 752, 400, 40) and not rounded(x, y, 290, 108, 734, 382, 26):
            return WHITE
        return GREEN
    if 494 <= x <= 530 and 420 <= y <= HORIZON:
        return POLE
    if y < HORIZON:
        return SKY
    t = (y - HORIZON) / (N - HORIZON)
    half = 46 + t * 430
    d = abs(x - 512)
    if d > half:
        return SAND
    if d > half * 0.90 and d < half * 0.95:
        return EDGE
    if d < 5 + t * 30 and (0.08 < t < 0.20 or 0.34 < t < 0.54 or 0.70 < t < 0.98):
        return LANE
    return ROAD


rows = bytearray()
for py in range(N):
    rows.append(0)
    for px in range(N):
        acc = [0, 0, 0]
        for i in range(S):
            for j in range(S):
                c = color(px + (i + 0.5) / S, py + (j + 0.5) / S)
                for k in range(3):
                    acc[k] += c[k]
        rows.extend(v // (S * S) for v in acc)


def chunk(tag, data):
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data))


png = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", N, N, 8, 2, 0, 0, 0))
       + chunk(b"IDAT", zlib.compress(bytes(rows), 9)) + chunk(b"IEND", b""))
Path(__file__).resolve().parent.parent.joinpath("Assets.xcassets/AppIcon.appiconset/icon.png").write_bytes(png)
