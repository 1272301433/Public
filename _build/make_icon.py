# -*- coding: utf-8 -*-
"""生成 iOS App 图标 1024x1024 PNG（琥珀底 + 深色等号），纯标准库，无需 PIL。"""
import os
import struct
import zlib

SIZE = 1024
SS = 2            # 超采样倍数
BG = (224, 160, 60)
FG = (24, 23, 20)

SCALE = SIZE / 180.0
BAR_W = 96 * SCALE
BAR_H = 22 * SCALE
LEFT = (SIZE - BAR_W) / 2.0
RIGHT = LEFT + BAR_W
TOP1 = 60 * SCALE
TOP2 = 98 * SCALE
R = BAR_H / 2.0


def in_round_rect(x, y, x0, y0, x1, y1, r):
    if x < x0 or x > x1 or y < y0 or y > y1:
        return False
    cx = min(max(x, x0 + r), x1 - r)
    cy = min(max(y, y0 + r), y1 - r)
    return (x - cx) ** 2 + (y - cy) ** 2 <= r * r


def build():
    out = bytearray()
    step = 1.0 / SS
    for py in range(SIZE):
        out.append(0)
        fy0 = py
        for px in range(SIZE):
            hits = 0
            for sy in range(SS):
                fy = fy0 + (sy + 0.5) * step
                for sx in range(SS):
                    fx = px + (sx + 0.5) * step
                    if (in_round_rect(fx, fy, LEFT, TOP1, RIGHT, TOP1 + BAR_H, R) or
                            in_round_rect(fx, fy, LEFT, TOP2, RIGHT, TOP2 + BAR_H, R)):
                        hits += 1
            a = hits / float(SS * SS)
            out += bytes((int(BG[0] * (1 - a) + FG[0] * a),
                          int(BG[1] * (1 - a) + FG[1] * a),
                          int(BG[2] * (1 - a) + FG[2] * a),
                          255))
    return bytes(out)


def chunk(tag, data):
    return (struct.pack(">I", len(data)) + tag + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF))


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    target = os.path.join(os.path.dirname(here),
                          "iCalc", "Resources", "Assets.xcassets",
                          "AppIcon.appiconset")
    os.makedirs(target, exist_ok=True)
    raw = build()
    png = (b"\x89PNG\r\n\x1a\n"
           + chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 6, 0, 0, 0))
           + chunk(b"IDAT", zlib.compress(raw, 9))
           + chunk(b"IEND", b""))
    path = os.path.join(target, "icon1024.png")
    with open(path, "wb") as f:
        f.write(png)
    print("ok", path, len(png), "bytes")


if __name__ == "__main__":
    main()