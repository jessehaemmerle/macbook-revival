#!/usr/bin/env python3
"""Generate the Revival wallpapers (soft mesh gradients) at 2560×1600.

usage: tools/wallpaper.py OUTDIR
Deterministic: the same seed gives the same image, so builds are reproducible.
"""
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

W, H = 2560, 1600

# name: (background, [(color, cx, cy, r)], grain)
DESIGNS = {
    "aurora-dark": ("#0E1022", [("#3B5BDB", .18, .30, .55), ("#7C3AED", .78, .22, .50), ("#DB2777", .70, .85, .45),
                                ("#0EA5E9", .30, .90, .40), ("#1E1B4B", .50, .55, .35)], 6),
    "aurora-light": ("#EEF1FF", [("#9DB4FF", .15, .25, .55), ("#E9C6FF", .80, .20, .50), ("#FFC2DD", .72, .88, .45),
                                 ("#B8E6FF", .25, .88, .40), ("#F6F0FF", .50, .50, .30)], 4),
    "dunes": ("#1A0F0A", [("#F97316", .25, .75, .60), ("#FBBF24", .75, .85, .45), ("#9F1239", .80, .20, .55),
                          ("#7C2D12", .20, .15, .45)], 6),
    "lagoon": ("#04161A", [("#14B8A6", .20, .70, .55), ("#0EA5E9", .80, .30, .55), ("#22C55E", .65, .90, .40),
                           ("#0F172A", .40, .20, .40)], 6),
    "graphite": ("#16171C", [("#3F4352", .25, .30, .60), ("#5B8CFF", .85, .80, .30), ("#2A2D38", .70, .25, .50)], 5),
}


def render(name, bg, blobs, grain, seed=1):
    rnd = random.Random(f"{name}-{seed}")
    small = Image.new("RGB", (W // 4, H // 4), bg)
    for color, cx, cy, r in blobs:
        rgb = tuple(int(color[i:i + 2], 16) for i in (1, 3, 5))
        layer = Image.new("RGBA", small.size, rgb + (0,))   # transparent *in that color*: no dark halos
        d = ImageDraw.Draw(layer)
        rx, ry = r * small.width, r * small.width * rnd.uniform(0.6, 0.9)
        x, y = cx * small.width, cy * small.height
        d.ellipse([x - rx, y - ry, x + rx, y + ry], fill=color + "D0")
        layer = layer.filter(ImageFilter.GaussianBlur(small.width * 0.12))
        small = Image.alpha_composite(small.convert("RGBA"), layer).convert("RGB")
    img = small.resize((W, H), Image.BICUBIC).filter(ImageFilter.GaussianBlur(6))
    # fine film grain against banding
    noise = Image.effect_noise((W, H), grain).convert("L")
    img = Image.blend(img, Image.merge("RGB", (noise, noise, noise)), 0.035)
    return img


def main():
    out = Path(sys.argv[1] if len(sys.argv) > 1 else "out/wallpapers")
    out.mkdir(parents=True, exist_ok=True)
    for name, (bg, blobs, grain) in DESIGNS.items():
        render(name, bg, blobs, grain).save(out / f"{name}.png", optimize=True)
        print(out / f"{name}.png")


if __name__ == "__main__":
    main()
