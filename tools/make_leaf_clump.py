#!/usr/bin/env python3
"""Draws art/textures/leaf_clump.png: the cut-out clump of leaves a tree's crown is covered in (TreeModel._sprayed,
shaders/crown3d.gdshader). Our own drawing: three rings of pointed leaves, the back ones darker. Its red is how
light each leaf is (the crown's colour comes from the tree), its alpha the cut-out. Run: python3 tools/make_leaf_clump.py
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

SIZE = 512        # (owner, 15 Dec: the leaves looked low-res at 256; drawn at DRAW_SCALE times and scaled down)
DRAW_SCALE = 2
W = SIZE * DRAW_SCALE
SEED = 7
OUT = Path(__file__).resolve().parent.parent / "art" / "textures" / "leaf_clump.png"
# (leaves, how far out they start, length, half width, how light) for each ring, back to front, of SIZE
RINGS = [(11, 0.078, 0.41, 0.128, 0.72), (9, 0.042, 0.375, 0.122, 0.86), (6, 0.011, 0.305, 0.111, 1.0)]
VEIN = 0.82   # a leaf's midrib, of its own lightness


def leaf(im, cx, cy, ang, length, wide, tone):
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    edge = [(i / 24 * length, math.sin(i / 24 * math.pi) ** 0.8 * wide * (1 - 0.25 * i / 24)) for i in range(25)]
    pts = edge + [(x, -y) for x, y in reversed(edge)]
    ca, sa = math.cos(ang), math.sin(ang)
    v = int(255 * tone)
    d.polygon([(cx + x * ca - y * sa, cy + x * sa + y * ca) for x, y in pts], fill=(v, v, v, 255))
    rib = int(v * VEIN)
    d.line([(cx, cy), (cx + length * ca * 0.9, cy + length * sa * 0.9)], fill=(rib, rib, rib, 255), width=max(2, W // 128))
    im.alpha_composite(lay)


def main():
    rng = random.Random(SEED)
    im = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    for count, out, length, wide, tone in RINGS:
        for k in range(count):
            a = 2 * math.pi * (k + rng.random() * 0.5) / count
            leaf(im, W / 2 + math.cos(a) * out * W, W / 2 + math.sin(a) * out * W, a,
                 length * W * rng.uniform(0.85, 1.1), wide * W, tone * rng.uniform(0.93, 1.0))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    im.resize((SIZE, SIZE), Image.LANCZOS).save(OUT)   # (drawn big and scaled down: clean, crisp edges)


if __name__ == "__main__":
    main()
