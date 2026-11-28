#!/usr/bin/env python3
"""Regenerates the launcher icons in assets/icons (requires Pillow)."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "icons"
FONT = str(ROOT / "assets" / "fonts" / "Vazirmatn-Bold.ttf")
SIZE = 1728  # 4x the adaptive icon size, downscaled for antialiasing


def background() -> Image.Image:
    image = Image.new("RGBA", (SIZE, SIZE))
    draw = ImageDraw.Draw(image)
    stops = [(0.0, (22, 36, 88)), (0.55, (190, 92, 82)), (0.68, (250, 160, 70)), (0.69, (30, 26, 40)), (1.0, (10, 12, 24))]
    for y in range(SIZE):
        t = y / (SIZE - 1)
        for (a, ca), (b, cb) in zip(stops, stops[1:]):
            if a <= t <= b:
                k = (t - a) / (b - a)
                draw.line([(0, y), (SIZE, y)], fill=tuple(int(ca[i] + (cb[i] - ca[i]) * k) for i in range(3)) + (255,))
                break
    horizon = int(SIZE * 0.69)
    draw.polygon([(SIZE * 0.46, horizon), (SIZE * 0.54, horizon), (SIZE * 0.86, SIZE), (SIZE * 0.14, SIZE)], fill=(44, 44, 54, 255))
    for i in range(4):
        top = horizon + (SIZE - horizon) * (i / 4) + 18
        bottom = top + 30 + i * 18
        draw.polygon([(SIZE * 0.5 - 6 - i * 5, top), (SIZE * 0.5 + 6 + i * 5, top),
                      (SIZE * 0.5 + 10 + i * 7, bottom), (SIZE * 0.5 - 10 - i * 7, bottom)], fill=(240, 232, 210, 255))
    return image


def foreground() -> Image.Image:
    image = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    c = SIZE / 2
    r = SIZE * 0.28
    box = [c - r, c - r, c + r, c + r]
    draw.ellipse(box, fill=(6, 12, 30, 235))
    draw.arc(box, 135, 405, fill=(46, 158, 255, 255), width=46)
    draw.arc(box, 350, 405, fill=(255, 62, 70, 255), width=46)
    draw.text((c, c - 25), "1900", font=ImageFont.truetype(FONT, 280), fill="white", anchor="mm")
    draw.text((c, c + 180), "KM", font=ImageFont.truetype(FONT, 140), fill=(255, 170, 66, 255), anchor="mm")
    return image


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    back, front = background(), foreground()
    back.resize((432, 432), Image.LANCZOS).save(OUT / "adaptive_background_432.png")
    front.resize((432, 432), Image.LANCZOS).save(OUT / "adaptive_foreground_432.png")
    full = Image.alpha_composite(back, front)
    crop = SIZE // 6
    full.crop((crop, crop, SIZE - crop, SIZE - crop)).resize((192, 192), Image.LANCZOS).save(OUT / "icon_192.png")


if __name__ == "__main__":
    main()
