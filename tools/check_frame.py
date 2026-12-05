#!/usr/bin/env python3
"""Checks that a raw `adb exec-out screencap` frame shows a rendered 3D scene.

A failed shader leaves the screen black or one flat colour behind the UI. This
samples the left 60 % of the frame, which holds sky, scenery and road.
"""
import struct
import sys


def main(path: str) -> int:
    data = open(path, "rb").read()
    width, height = struct.unpack_from("<II", data, 0)
    offset = len(data) - width * height * 4  # header is 12 or 16 bytes
    if offset not in (12, 16):
        print(f"unexpected screenshot format: {width}x{height}, {len(data)} bytes")
        return 1

    def pixel(fx: float, fy: float) -> tuple:
        start = offset + (int(fy * (height - 1)) * width + int(fx * (width - 1))) * 4
        return tuple(data[start:start + 3])

    samples = [pixel(0.02 + 0.58 * x / 79, 0.15 + 0.5 * y / 59) for y in range(60) for x in range(80)]
    colours = len({(r >> 3, g >> 3, b >> 3) for r, g, b in samples})
    brightness = sum(sum(p) for p in samples) / (3 * len(samples))
    sky = pixel(0.3, 0.2)
    road = pixel(0.3, 0.62)
    contrast = sum(abs(a - b) for a, b in zip(sky, road))
    print(f"{width}x{height} colours={colours} brightness={brightness:.0f} sky={sky} ground={road}")
    if width <= height:
        print("the game is not in landscape")
        return 1
    if colours < 40 or not 25 < brightness < 235 or contrast < 25:
        print("the 3D scene does not look rendered")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
