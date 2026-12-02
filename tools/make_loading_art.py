#!/usr/bin/env python3
"""The pictures behind the loading cover (LoadingScene, data/loading_screens.json): the app icon's own farm
(tools/make_app_icon.py: the barn with its light on), drawn wide for a phone held sideways with more farm to
either side (a grove, hay bales, a silo, a farmhouse with a lit window), at three hours: dusk (the icon's own
colours), dawn and night. Dawn and night are the dusk drawing with its colours exchanged (SWAPS), so the three
stay one farm. The owner picked this from a sheet of three (2 Dec) and asked for all three, one shown at random.

What moves is left out of the pictures and drawn by the game over them: the windmill's sails (sails.png, white,
tinted to each picture's dark), the birds, the stars that twinkle, the fireflies and the mist.

    art/loading/dusk.png, dawn.png, night.png    the pictures (data `picture`: their size in the drawing's units)
    art/loading/sails.png                        the sails alone, about their hub

    python3 tools/make_loading_art.py            (needs rsvg-convert)
"""
import os
import random
import subprocess
import tempfile

import make_app_icon as icon

LEFT = -icon.FAR                      # the drawing's units the picture starts at (data `picture.left`)
WIDE = icon.SIZE + 2 * icon.FAR       # and how wide and tall it is: wide enough for the longest phones
TALL = icon.SIZE
SAILS = 344                           # sails.png: its side, twice the sails' reach (data `sails.reach`) in units
SHEEP_X, PIG_X = -200, 1235           # the two near animals stand clear of the words in the middle
SIDE_STARS = 16                       # dusk's first stars beyond the icon's own, out to both sides
NIGHT_STARS = 120                     # a night sky's
SEED = 4
# A scene's colours for the dusk drawing's: sky (top to horizon), cloud, sun and its halo, hills, field, furrows,
# everything dark, the lit edges and the sunflowers' petals. (The barn's own light is never exchanged.)
DAWN = {"#2a1f63": "#6f86c9", "#a5407e": "#f0a3b4", "#ff8552": "#ffc9a0", "#ffd07a": "#fff0c4",
        "#ff9a7a": "#ffd0c8", "#fff3c0": "#fffbe6", "#8f3d76": "#c98aa8", "#6a2c66": "#9d6a98",
        "#3d225c": "#5a4380", "#1e1236": "#33264e", "#4a2c6c": "#6a528e", icon.DARK: "#2c1e48",
        icon.NEAR: "#221538", icon.RIM: "#ffe2b0", 'fill="#fff" opacity="0.8"': 'fill="#fff" opacity="0.18"'}
NIGHT = {"#2a1f63": "#070b24", "#a5407e": "#131c4a", "#ff8552": "#22346c", "#ffd07a": "#345288",
         "#ff9a7a": "#5a78b8", "#fff3c0": "#f2f6ff", "#ffe9a0": "#cfe0ff", "#ffcf70": "#9fc0ff",
         "#8f3d76": "#1c2858", "#6a2c66": "#151f48", "#3d225c": "#141c40", "#1e1236": "#090e24",
         "#4a2c6c": "#1e2a58", icon.DARK: "#0a0e22", icon.NEAR: "#060914", icon.RIM: "#a9c8ff",
         icon.PETAL: "#b08a3c"}
SCENES = {"dusk": ({}, SIDE_STARS), "dawn": (DAWN, 0), "night": (NIGHT, NIGHT_STARS)}


def stars(count, sides_only):
    """More stars than the icon's: over the whole sky, or (dusk) only out to the sides of the icon's own."""
    rng = random.Random(SEED)
    out = []
    while len(out) < count:
        x, y = rng.randint(LEFT, LEFT + WIDE), rng.randint(10, 300 if sides_only else 560)
        if sides_only and 0 <= x <= icon.SIZE:
            continue
        out.append('<circle cx="%d" cy="%d" r="%.1f" fill="#fff" opacity="0.8"/>' % (x, y, rng.choice((2, 2.5, 3, 4))))
    return "".join(out)


def far_sides():
    """What lies behind, out to the sides: more of the evening's cloud and of the field's furrows."""
    clouds = ('<g filter="url(#haze)" fill="#ff9a7a" opacity="0.55"><ellipse cx="-330" cy="390" rx="190" ry="14"/>'
              '<ellipse cx="1370" cy="410" rx="180" ry="13"/></g>')
    furrows = "".join('<path d="M%d 1100 Q%d 930 470 %d" fill="none" stroke="#4a2c6c" stroke-width="7"/>' % (
        x, (x + 470) // 2 + bend, icon.GROUND + 2) for x, bend in ((-760, -70), (-500, -56), (1500, 60), (1760, 76)))
    return [clouds, furrows]


def near_sides():
    """What stands to the sides: a grove and hay bales to the left, a silo and a farmhouse with a lit window
    to the right, and sunflowers in the wide picture's own near corners."""
    ground = icon.GROUND + 4
    tree = ('<rect x="978" y="600" width="26" height="240"/><circle cx="990" cy="520" r="90"/>'
            '<circle cx="922" cy="575" r="66"/><circle cx="1050" cy="570" r="66"/><circle cx="992" cy="452" r="64"/>'
            '<circle cx="934" cy="500" r="58"/>')
    grove = ('<g transform="translate(-1150 126) scale(0.85)">%s</g>'
             '<g transform="translate(-900 250) scale(0.7)">%s</g>' % (tree, tree))
    bales = ('<rect x="-150" y="792" width="84" height="48" rx="20"/>'
             '<rect x="-78" y="800" width="70" height="40" rx="17"/>')
    house = ('<path d="M1180 %d L1180 690 L1262 630 L1344 690 L1344 %d Z"/>'
             '<rect x="1296" y="628" width="20" height="46"/>' % (ground, ground))
    silo = '<path d="M1090 %d L1090 640 Q1118 600 1146 640 L1146 %d Z"/>' % (ground, ground)
    window = ('<circle cx="1262" cy="750" r="46" fill="#ffd86a" opacity="0.4" filter="url(#glow)"/>'
              '<rect x="1244" y="730" width="36" height="40" fill="#ffd86a"/>'
              '<path d="M1262 730 L1262 770 M1244 750 L1280 750" stroke="%s" stroke-width="4"/>' % icon.DARK)
    flowers = "".join(icon.sunflower(*one) for one in (
        (-340, 930, 54), (-258, 996, 36), (-520, 950, 46), (1360, 925, 54), (1284, 992, 36), (1540, 955, 46)))
    return [icon.dark(grove + bales + house + silo), window, flowers]


def picture(swaps, more_stars):
    behind = icon.behind()
    layers = (behind[:1] + [stars(more_stars, not swaps)] + behind[1:] + far_sides()
              + icon.in_front(False, SHEEP_X, PIG_X) + near_sides())
    svg = ('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="%d 0 %d %d"><defs>%s</defs>%s'
           '</svg>' % (WIDE, TALL, LEFT, WIDE, TALL, icon.DEFS, "".join(layers)))
    for ours, theirs in swaps.items():
        svg = svg.replace(ours, theirs)
    return svg


def write(svg, path, width, height):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with tempfile.NamedTemporaryFile("w", suffix=".svg", delete=False) as f:
        f.write(svg)
    subprocess.run(["rsvg-convert", "-w", str(width), "-h", str(height), f.name, "-o", path], check=True)
    os.unlink(f.name)


def main():
    out = os.path.join(icon.ROOT, "art", "loading")
    for name, (swaps, more_stars) in SCENES.items():
        write(picture(swaps, more_stars), os.path.join(out, name + ".png"), WIDE, TALL)
    half = SAILS // 2
    write('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="%d %d %d %d"><g fill="#fff">%s'
          '</g></svg>' % (SAILS, SAILS, -half, -half, SAILS, SAILS, icon.sails()),
          os.path.join(out, "sails.png"), SAILS, SAILS)
    print("wrote the loading pictures")


if __name__ == "__main__":
    main()
