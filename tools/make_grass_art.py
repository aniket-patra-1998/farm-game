#!/usr/bin/env python3
"""Draws the ground's two pictures (our own): art/textures/grass_tuft.png, a soft tuft of blunt blades (its red is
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
# (lean in degrees, length, how light) for each blade of the tuft, the outer ones first
BLADES = [(-58, 0.62, 0.74), (58, 0.62, 0.74), (-40, 0.78, 0.8), (40, 0.78, 0.8), (-24, 0.9, 0.88), (24, 0.9, 0.88),
          (-9, 0.98, 0.95), (10, 1.0, 1.0), (0, 0.86, 0.92)]
MARKS = 1500     # blade marks in the grain
CLOVERS = 60


def tuft(r):
    s = TUFT
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    for ang, ln, tone in BLADES:
        lay = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        d = ImageDraw.Draw(lay)
        a = math.radians(ang + r.uniform(-4, 4))
        length, wide = ln * s * 0.86, s * 0.085
        left, right = [], []
        for i in range(17):
            t = i / 16
            w = wide * (0.55 + 0.6 * math.sin(t * math.pi) ** 0.7) * (1 - 0.35 * t)
            cx = s / 2 + math.sin(a) * length * t + math.sin(a) * 8 * t * t
            cy = s - 3 - math.cos(a) * length * t
            left.append((cx - math.cos(a) * w, cy - math.sin(a) * w))
            right.append((cx + math.cos(a) * w, cy + math.sin(a) * w))
        v = int(255 * tone)
        d.polygon(left + right[::-1], fill=(v, v, v, 255))
        tx, ty = s / 2 + math.sin(a) * length + math.sin(a) * 8, s - 3 - math.cos(a) * length
        d.ellipse((tx - wide * 0.62, ty - wide * 0.62, tx + wide * 0.62, ty + wide * 0.62), fill=(v, v, v, 255))
        im.alpha_composite(lay)
    return im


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
    tuft(r).save(OUT / "grass_tuft.png")
    grain(r).save(OUT / "grass_grain.png")


if __name__ == "__main__":
    main()
