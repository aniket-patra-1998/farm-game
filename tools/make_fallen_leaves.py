#!/usr/bin/env python3
"""Draws art/textures/fallen_leaves.png: the four leaves that fall, lie and float (shaders/leaf3d.gdshader): a maple's, a
plain oval one, a slim one, an oak's, side by side in that order (Autumn.SHAPES). Our own drawing. Its red is how light
the leaf is there (one half in shade, its veins darker; its colour comes from its tree), its alpha the cut-out.
Needs cairocffi. Run: python3 tools/make_fallen_leaves.py
"""
import math
from pathlib import Path

import cairocffi as cairo

SIDE = 256
OUT = Path(__file__).resolve().parent.parent / "art" / "textures" / "fallen_leaves.png"
MAPLE = [(-90, 1.0), (-38, 0.92), (14, 0.72), (166, 0.72), (218, 0.92)]   # its lobes: (which way, how long)


def finish(c, veins, stalk=0.6):
    """Fills the leaf just outlined: its lit half, its shaded one, its veins and its stalk, from `stalk` down."""
    c.close_path()
    c.set_source_rgb(1, 1, 1)
    c.fill_preserve()
    c.save()
    c.clip()
    c.set_source_rgb(0.84, 0.84, 0.84)
    c.rectangle(0, -1.1, 1.2, 2.2)
    c.fill()
    c.set_source_rgb(0.72, 0.72, 0.72)
    c.set_line_width(0.06)
    c.move_to(0, -1)
    c.line_to(0, 1)
    c.stroke()
    if veins:
        c.set_line_width(0.035)
        for y in (-0.45, -0.1, 0.25):
            for side in (-1, 1):
                c.move_to(0, y + 0.2)
                c.line_to(side * 0.7, y - 0.25)
                c.stroke()
    c.restore()
    c.set_source_rgb(0.62, 0.62, 0.62)
    c.set_line_width(0.075)
    c.move_to(0, stalk)
    c.line_to(0.03, 1.02)
    c.stroke()


def maple(c):
    points = []
    for way, reach in sorted((w if w >= -90 else w + 360, r) for w, r in MAPLE):
        for off, share in ((-13, 0.62), (0, 1.0), (13, 0.62)):
            points.append((way + off, reach * share))
        points.append((way + 26, reach * 0.38))
    for i, (way, reach) in enumerate(points):
        at = (reach * math.cos(math.radians(way)), reach * math.sin(math.radians(way)))
        (c.line_to if i else c.move_to)(*at)
    finish(c, False, 0.15)


def pointed(c, wide):
    c.move_to(0, -1)
    c.curve_to(0.75 * wide, -0.45, 0.6 * wide, 0.45, 0, 0.75)
    c.curve_to(-0.6 * wide, 0.45, -0.75 * wide, -0.45, 0, -1)
    finish(c, True)


def oak(c):
    c.move_to(0, -0.9)
    c.curve_to(0.35, -0.95, 0.4, -0.6, 0.33, -0.5)
    c.curve_to(0.75, -0.5, 0.6, -0.05, 0.42, 0)
    c.curve_to(0.75, 0.1, 0.5, 0.45, 0, 0.75)
    c.curve_to(-0.5, 0.45, -0.75, 0.1, -0.42, 0)
    c.curve_to(-0.6, -0.05, -0.75, -0.5, -0.33, -0.5)
    c.curve_to(-0.4, -0.6, -0.35, -0.95, 0, -0.9)
    finish(c, True)


def main():
    leaves = [maple, lambda c: pointed(c, 1.0), lambda c: pointed(c, 0.57), oak]
    sheet = cairo.ImageSurface(cairo.FORMAT_ARGB32, SIDE * len(leaves), SIDE)
    c = cairo.Context(sheet)
    for i, draw in enumerate(leaves):
        c.identity_matrix()
        c.translate(SIDE * (i + 0.5), SIDE / 2)
        c.scale(SIDE / 2.15, SIDE / 2.15)
        draw(c)
    sheet.write_to_png(str(OUT))


if __name__ == "__main__":
    main()
