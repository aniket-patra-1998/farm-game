#!/usr/bin/env python3
"""Draws the ground's two pictures (our own): art/textures/grass_tuft.png, a bunch of thin pointed blades (owner, 12 Dec: blades, not a lump) (its red is
how light each blade is, its alpha the cut-out: shaders/grass_tuft3d.gdshader), and art/textures/grass_grain.png,
a tiling grain of short blade marks and clover seen from above, laid over the painted lawn so it is crisp close
up (shaders/ground3d.gdshaderinc). Run: python3 tools/make_grass_art.py
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "art" / "textures"
SEED = 5
TUFT = 128
GRAIN = 256
TUFT_SEED = 12
TUFT_OVER = 4
TUFT_BLADES = 15     # thin blades in a bunch, each its own lean, length, bend and light
BLADE_WIDE = 0.03    # a blade's half-width at its foot, of the picture (it narrows to a point)
OLD_DRAWS = 9        # random numbers the old tuft drew before the grain: still drawn, so the grain stays as it was
MARKS = 1500     # blade marks in the grain
CLOVERS = 60


def tuft(r):
    s = TUFT * TUFT_OVER   # (drawn larger, then smoothed down: no stair-stepped edges)
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    blades = []
    for k in range(TUFT_BLADES):
        lean = (k / (TUFT_BLADES - 1) - 0.5) * 110 + r.uniform(-9, 9)
        blades.append((abs(lean), lean, r.uniform(0.55, 1.0) * (1.0 - abs(lean) / 260), r.uniform(-14, 14)))
    blades.sort(reverse=True)   # (the outer, lower ones first: the upright ones stand in front)
    for _, lean, ln, bend in blades:
        lay = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        d = ImageDraw.Draw(lay)
        a = math.radians(lean)
        length, wide = ln * s * 0.92, s * BLADE_WIDE
        foot = s / 2 + r.uniform(-s * 0.07, s * 0.07)
        left, right = [], []
        for i in range(17):
            t = i / 16
            w = wide * (1 - t) ** 0.8
            cx = foot + math.sin(a) * length * t + math.radians(bend) * length * t * t * 0.5
            cy = s - 2 - math.cos(a) * length * t
            left.append((cx - math.cos(a) * w, cy - math.sin(a) * w))
            right.append((cx + math.cos(a) * w, cy + math.sin(a) * w))
        v = int(255 * (0.7 + 0.3 * ln))
        d.polygon(left + right[::-1], fill=(v, v, v, 255))
        im.alpha_composite(lay)
    return im.resize((TUFT, TUFT), Image.LANCZOS)


def grain(r):
    s = GRAIN
    im = Image.new("L", (s, s), 128)
    d = ImageDraw.Draw(im)
    wraps = [(ox, oy) for ox in (-s, 0, s) for oy in (-s, 0, s)]
    for _ in range(MARKS):
        x, y, a, length = r.uniform(0, s), r.uniform(0, s), r.uniform(-0.9, 0.9) - 0.6, r.uniform(7, 15)
        v = int(128 + r.choice([-1, 1]) * r.uniform(18, 52))
        wide = r.choice([2, 2, 3])
        for ox, oy in wraps:
            d.line((x + ox, y + oy, x + ox + math.sin(a) * length, y + oy - math.cos(a) * length), fill=v, width=wide)
    for _ in range(CLOVERS):
        x, y, v = r.uniform(0, s), r.uniform(0, s), int(128 + r.uniform(30, 60))
        for ox, oy in wraps:
            for q in range(3):
                px, py = x + ox + math.cos(q * 2.09) * 3, y + oy + math.sin(q * 2.09) * 3
                d.ellipse((px - 2.5, py - 2.5, px + 2.5, py + 2.5), fill=v)
    return im.filter(ImageFilter.GaussianBlur(0.6))


def main():
    r = random.Random(SEED)
    OUT.mkdir(parents=True, exist_ok=True)
    tuft(random.Random(TUFT_SEED)).save(OUT / "grass_tuft.png")
    for _ in range(OLD_DRAWS):
        r.uniform(-4, 4)
    grain(r).save(OUT / "grass_grain.png")


if __name__ == "__main__":
    main()
