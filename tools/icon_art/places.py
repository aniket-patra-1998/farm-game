"""What stands on the farm: buildings (an animal's home with its animal beside it), decorations and vehicles."""
import math

from .kit import circ, ell, leaf, poly, rrect, shade, star, tint
from . import kit, plants, royal

WOOD = "#b98552"
DARK_WOOD = "#8a5a34"
STONE = "#b9b4a8"
GLASS = "#c2e8f4"
GOLD = "#f4b834"
GRASS = "#74ba48"
WATER = "#6cc3e0"
STEEL = "#b7c0c7"
WHITE = "#fff6e6"


# ------------------------------------------------------------------ pieces of a building


def walls(p, x0, y0, x1, y1, c, kind="boards"):
    marks = []
    if kind in ("boards", "planks"):
        marks = [("M%d %d L%d %d" % (x, y0, x, y1), shade(c, 0.84), 1, 4) for x in range(int(x0) + 34, int(x1), 34)]
    elif kind in ("logs", "metal", "brick"):
        marks = [("M%d %d L%d %d" % (x0, y, x1, y), shade(c, 0.84), 1, 5) for y in range(int(y0) + 30, int(y1), 30)]
    elif kind == "stone":
        marks = [(ell(x0 + 30 + (k * 97) % int(x1 - x0 - 50), y0 + 24 + (k * 61) % int(y1 - y0 - 40), 22, 13), shade(c, 0.84))
                 for k in range(9)]
    p.part(rrect(x0, y0, x1, y1, 10), c, inside=marks + [(rrect(x0 - 10, y1 - 26, x1 + 10, y1 + 10), shade(c, 0.78))],
           dark=[rrect(x0 - 10, y0 - 10, x1 + 10, y0 + 28)])


def roof(p, x0, x1, eave, peak, c, kind="gable", over=36):
    mid = (x0 + x1) / 2.0
    lo, hi = x0 - over, x1 + over
    rows = [(rrect(lo - 20, y, hi + 20, y + 7), shade(c, 0.82)) for y in range(int(peak) + 44, int(eave), 40)]
    if kind == "gambrel":
        knee = peak + (eave - peak) * 0.42
        d = poly((mid - (x1 - x0) * 0.2, peak), (mid + (x1 - x0) * 0.2, peak), (x1 + 4, knee), (hi, eave), (lo, eave), (x0 - 4, knee))
    elif kind == "shed":
        d = poly((lo, peak), (hi, peak + (eave - peak) * 0.55), (hi, eave), (lo, eave))
    elif kind == "barrel":
        d = "M%d %d C%d %d %d %d %d %d Z" % (lo, eave, lo, peak - 20, hi, peak - 20, hi, eave)
    elif kind == "hip":
        d = poly((mid - (x1 - x0) * 0.24, peak), (mid + (x1 - x0) * 0.24, peak), (hi, eave), (lo, eave))
    else:
        d = poly((mid, peak), (hi, eave), (lo, eave))
    p.part(d, c, inside=rows, light=[poly((lo, eave), (mid, peak), (mid - 30, peak), (lo - 30, eave))],
           dark=[poly((mid + (x1 - x0) * 0.1, peak - 30), (hi + 30, peak - 30), (hi + 30, eave + 10), (hi - (x1 - x0) * 0.24, eave + 10))])
    p.part(rrect(lo - 8, eave - 10, hi + 8, eave + 12, 9), shade(c, 0.8), line=0.8)


def door(p, x0, y0, x1, y1, c, kind="plain"):
    mid = (x0 + x1) / 2.0
    if kind == "barn":
        p.part(rrect(x0, y0, x1, y1, 4), c, inside=[("M%d %d L%d %d M%d %d L%d %d M%d %d L%d %d" % (
            x0, y0, x1, y1, x1, y0, x0, y1, mid, y0, mid, y1), WHITE, 1, 9)], line=0.8)
        p.part("M%d %d L%d %d L%d %d L%d %d Z M%d %d L%d %d L%d %d L%d %d Z" % (
            x0 - 8, y0 - 8, x1 + 8, y0 - 8, x1 + 8, y1, x0 - 8, y1, x0, y0, x0, y1, x1, y1, x1, y0), WHITE, line=0)
    elif kind == "arch":
        p.part("M%d %d L%d %d C%d %d %d %d %d %d L%d %d Z" % (x0, y1, x0, y0 + 40, x0, y0 - 10, x1, y0 - 10, x1, y0 + 40, x1, y1),
               c, inside=[("M%d %d L%d %d" % (mid, y0, mid, y1), shade(c, 0.78), 1, 5)], line=0.8)
        p.part(circ(x1 - 14, (y0 + y1) / 2 + 10, 6), GOLD, line=0.4)
    elif kind == "hole":
        p.part("M%d %d L%d %d C%d %d %d %d %d %d L%d %d Z" % (x0, y1, x0, y0 + 40, x0, y0 - 10, x1, y0 - 10, x1, y0 + 40, x1, y1),
               "#3a2a20", line=0.8)
    elif kind == "roller":
        p.part(rrect(x0, y0, x1, y1, 6), STEEL, inside=[("M%d %d L%d %d" % (x0, y, x1, y), shade(STEEL, 0.78), 1, 5)
                                                         for y in range(int(y0) + 22, int(y1), 22)], line=0.8)
    elif kind == "stable":
        p.part(rrect(x0, y0, x1, (y0 + y1) / 2 - 4, 4), "#3a2a20", line=0.8)
        p.part(rrect(x0, (y0 + y1) / 2, x1, y1, 4), c, inside=[("M%d %d L%d %d M%d %d L%d %d" % (
            x0, (y0 + y1) / 2, x1, y1, x1, (y0 + y1) / 2, x0, y1), WHITE, 1, 8)], line=0.8)
    else:
        p.part(rrect(x0, y0, x1, y1, 6), c, inside=[("M%d %d L%d %d" % (mid, y0, mid, y1), shade(c, 0.78), 1, 5)], line=0.8)
        p.part(circ(x1 - 14, (y0 + y1) / 2, 6), GOLD, line=0.4)


def window(p, x0, y0, x1, y1, frame=WHITE):
    p.part(rrect(x0, y0, x1, y1, 6), GLASS, inside=[(poly((x0, y0), (x0 + (x1 - x0) * 0.4, y0), (x0 + (x1 - x0) * 0.1, y1), (x0, y1)),
                                                     "#ffffff", 0.5),
                                                    ("M%d %d L%d %d M%d %d L%d %d" % ((x0 + x1) / 2, y0, (x0 + x1) / 2, y1, x0,
                                                                                     (y0 + y1) / 2, x1, (y0 + y1) / 2), frame, 1, 7)],
           line=0.8)


def hut(p, wall, roof_c, roof_kind="gable", wall_kind="boards", door_kind="plain", x0=84, x1=330, top=250, peak=96,
        door_c=DARK_WOOD, win=False, base=448):
    """A small farm building, left of centre so what lives in it can stand beside it."""
    walls(p, x0, top, x1, base, wall, wall_kind)
    mid = (x0 + x1) / 2
    dw = (x1 - x0) * (0.3 if door_kind != "roller" else 0.36)
    if win:
        window(p, x0 + 26, top + 50, x0 + 96, top + 116)
        door(p, x1 - 40 - dw * 1.3, base - 130, x1 - 40, base, door_c, door_kind)
    else:
        door(p, mid - dw, base - (150 if door_kind in ("barn", "roller", "stable") else 130), mid + dw, base, door_c, door_kind)
    roof(p, x0, x1, top, peak, roof_c, roof_kind)


def fence_run(p, x0, x1, y, c=WHITE, h=70):
    p.line("M%d %d L%d %d M%d %d L%d %d" % (x0, y - h * 0.3, x1, y - h * 0.3, x0, y - h * 0.7, x1, y - h * 0.7), c, 9)
    for x in range(int(x0), int(x1) + 1, int((x1 - x0) / max(1, round((x1 - x0) / 46)))):
        p.part(poly((x - 10, y), (x - 10, y - h), (x, y - h - 14), (x + 10, y - h), (x + 10, y)), c, line=0.7)


def pond(p, cx, cy, rx, ry):
    p.part(ell(cx, cy, rx + 22, ry + 18), "#c9b48a", inside=[(circ(cx + (rx + 8) * math.cos(k * 0.7), cy + (ry + 6) * math.sin(k * 0.7), 12),
                                                             STONE) for k in range(9)])
    p.part(ell(cx, cy, rx, ry), WATER, inside=[("M%d %d q30 -14 60 0" % (cx - rx * 0.5, cy - ry * 0.2), "#ffffff", 0.8, 6),
                                               ("M%d %d q24 -10 48 0" % (cx, cy + ry * 0.3), "#ffffff", 0.8, 6)],
           dark=[ell(cx + rx * 0.5, cy + ry * 0.7, rx, ry * 0.6)], line=0.8)


def sails(p, cx, cy, r, c=WHITE, hub=DARK_WOOD):
    for k in range(4):
        with p.at(cx, cy, 1.0, 45 + 90 * k):
            p.line("M0 0 L0 %d" % -r, hub, 9)
            p.part(rrect(6, -r, r * 0.34, -r * 0.3, 4), c, inside=[("M6 %d L%d %d" % (y, r * 0.34, y), shade(c, 0.8), 1, 4)
                                                                    for y in range(int(-r) + 20, int(-r * 0.3), 22)], line=0.8)
    p.ball(cx, cy, 16, hub, line=0.8, shine=False)


# ------------------------------------------------------------------ buildings

HOMES = {"chicken_coop": ("gable", "boards", "plain"), "cow_shed": ("gambrel", "boards", "barn"),
         "sheep_pen": ("hip", "stone", "plain"), "goat_pen": ("shed", "boards", "plain"),
         "horse_stable": ("gable", "boards", "stable"), "nursery_barn": ("gambrel", "boards", "barn"),
         "pig_pen": ("barrel", "boards", "hole"), "rabbit_hutch": ("shed", "boards", "hole"),
         "storage_shed": ("gable", "boards", "barn"), "juice_press": ("gable", "boards", "arch"),
         "spinning_mill": ("gable", "stone", "arch"), "winery": ("gable", "stone", "arch"), "spa": ("hip", "boards", "arch")}
BESIDE = {"winery": "grapes", "spa": "goat_milk_soap", "juice_press": "lemonade", "spinning_mill": "wool",
          "storage_shed": "boards", "garage": "tractor", "orchard": "apples", "bloom_garden": "rose_bloom",
          "greenhouse": "tomatoes", "silo": "wheat", "feed_mill": "animal_feed_sacks", "nursery_barn": "calf"}


def _barn(p, c, r):
    walls(p, 96, 250, 416, 452, c)
    door(p, 196, 300, 316, 452, c, "barn")
    roof(p, 96, 416, 250, 70, r, "gambrel")
    p.part(circ(256, 190, 30), WHITE, inside=[(circ(256, 190, 18), "#3a2a20")], line=0.8)


def _hive(p, c):
    p.part(rrect(150, 420, 362, 452, 8), DARK_WOOD)
    p.part([ell(256, 384, 130, 50), ell(256, 320, 116, 50), ell(256, 258, 96, 48), ell(256, 200, 68, 44), ell(256, 156, 34, 30)],
           c, inside=[("M110 %d q146 40 292 0" % y, shade(c, 0.72), 1, 6) for y in (190, 236, 290, 350, 404)],
           dark=[ell(370, 330, 70, 160)], gloss=[(190, 230, 10, 30, 30)])
    p.part(ell(256, 372, 30, 34), "#3a2a20", line=0.8)


def _greenhouse(p):
    p.part(poly((96, 250), (256, 120), (416, 250), (416, 450), (96, 450)), GLASS,
           inside=[("M%d 100 L%d 460" % (x, x), WHITE, 1, 9) for x in (176, 256, 336)] + [("M80 250 L432 250 M80 350 L432 350", WHITE, 1, 9),
                                                                                      (poly((96, 250), (200, 250), (130, 450), (96, 450)), "#ffffff", 0.4)],
           dark=[rrect(340, 240, 430, 460)])
    for x in (150, 220, 300, 370):
        p.part(leaf(x, 446, x - 10, 370, 18), "#58a63a", line=0.6)
    p.part(rrect(84, 436, 428, 460, 6), STONE, line=0.9)


def _tower(p, wall, roof_c, sail_c):
    p.part("M190 450 L206 200 L306 200 L322 450 Z", wall, inside=[(rrect(180, 420, 332, 460), shade(wall, 0.8))],
           dark=[poly((284, 200), (306, 200), (322, 450), (290, 450))])
    door(p, 232, 370, 280, 450, DARK_WOOD, "arch")
    window(p, 238, 270, 274, 310)
    p.part("M196 206 C196 110 316 110 316 206 Z", roof_c, light=[ell(230, 160, 20, 30, 20)])
    sails(p, 256, 180, 150, sail_c)


def _silo(p, c, r):
    p.part(rrect(170, 170, 342, 452, 10), c, inside=[("M160 %d L352 %d" % (y, y), shade(c, 0.82), 1, 6) for y in range(210, 450, 44)],
           dark=[rrect(296, 160, 352, 460)], gloss=[(198, 260, 8, 50, 0)])
    p.part("M160 176 C160 60 352 60 352 176 Z", r, light=[ell(210, 120, 24, 30, 30)])
    p.part(rrect(240, 380, 280, 452, 6), DARK_WOOD, line=0.8)


def _burrow(p):
    p.part(ell(256, 440, 200, 30), GRASS, line=0.8)
    p.part("M90 440 C90 220 422 220 422 440 Z", "#7fbf4f", dark=[ell(400, 420, 90, 150)], light=[ell(190, 300, 60, 30, -24)])
    p.part(circ(256, 380, 64), DARK_WOOD, line=0.9)
    p.part(circ(256, 380, 50), WOOD, inside=[("M256 330 L256 430 M226 336 L226 424 M286 336 L286 424", shade(WOOD, 0.76), 1, 5)],
           line=0.7)
    p.part(circ(288, 384, 7), GOLD, line=0.4)
    p.part(rrect(330, 240, 356, 300, 4), STEEL)
    for x, y, c in ((150, 330, "#ffffff"), (380, 340, "#ff9fb8"), (200, 290, "#f6c531")):
        p.part(circ(x, y, 13), c, line=0.5)


def _kennel(p, c, r):
    walls(p, 130, 260, 382, 450, c)
    door(p, 206, 320, 306, 450, "#3a2a20", "hole")
    roof(p, 130, 382, 260, 110, r)
    with p.at(256, 206, 0.9):
        p.part([circ(-34, -12, 13), circ(-34, 12, 13), circ(34, -12, 13), circ(34, 12, 13), rrect(-34, -9, 34, 9, 4)], WHITE, line=0.6)
    p.part("M360 420 L460 420 L446 460 L374 460 Z", "#e2573f", inside=[(ell(410, 424, 44, 9), "#6cc3e0")], line=0.8)


def _bakery(p, wall, roof_c):
    p.part(rrect(332, 84, 374, 176, 4), "#c5623f", inside=[(rrect(326, 118, 380, 124), "#a04e33"), (rrect(326, 146, 380, 152), "#a04e33")])
    p.part(rrect(324, 74, 382, 94, 5), "#8f4630")
    walls(p, 118, 232, 394, 448, wall, "plain")
    door(p, 298, 310, 364, 448, "#9c6337", "arch")
    p.part(rrect(144, 302, 272, 402, 10), GLASS,
           inside=[("M150 302 L196 302 L166 402 L144 402 Z", "#ffffff", 0.45), (ell(180, 388, 24, 14), "#d9973f"),
                   (ell(224, 384, 28, 16), "#c9772e"), (ell(254, 392, 17, 11), "#e7b566")], line=0.8)
    p.part(rrect(136, 398, 280, 414, 6), WOOD, line=0.7)
    edge = "M130 262 L286 262 L296 300" + "".join(" q-11 18 -22 0" for _ in range(8)) + " Z"
    p.part(edge, WHITE, inside=[(poly((150 + 44 * k, 250), (172 + 44 * k, 250), (166 + 44 * k, 330), (144 + 44 * k, 330)), "#e2483c")
                                for k in range(-1, 4)], line=0.8)
    roof(p, 118, 394, 246, 62, roof_c, over=46)
    p.part(circ(256, 172, 42), WHITE, line=0.7)
    p.part(ell(256, 174, 26, 16), "#d58a36", gloss=[(246, 168, 7, 3, -10)], line=0.5)


def _garage(p, c, r):
    walls(p, 80, 220, 340, 450, c, "metal")
    door(p, 120, 290, 300, 450, STEEL, "roller")
    roof(p, 80, 340, 226, 150, r, "shed", 26)


def _garden_shed(p, c, r):
    hut(p, c, r, "gable", "boards", "plain", 110, 340, 250, 100, r, True)
    p.line("M390 450 L400 220", DARK_WOOD, 10)
    p.part(poly((372, 220), (428, 220), (420, 160), (380, 160)), STEEL)
    p.line("M440 450 L446 250", DARK_WOOD, 10)
    for dx in (-18, 0, 18):
        p.line("M%d 250 l0 -40" % (446 + dx), STEEL, 6)


def _zoo(p, c, r, world):
    """The zoo house: its name over the door, a tiger looking out of one stall and a fox of the other, a tree each side."""
    green = shade(r, 0.62)
    for x, leaves in ((58, "#58a63a"), (454, "#d9a036")):
        p.part(rrect(x - 9, 330, x + 9, 452, 4), DARK_WOOD)
        p.part([circ(x, 280, 50), circ(x - 22, 320, 38), circ(x + 22, 320, 38)], leaves, light=[circ(x - 16, 262, 16)])
    walls(p, 104, 230, 408, 452, c)
    for x, who in ((112, "tiger"), (312, "fox")):
        p.part(rrect(x, 268, x + 88, 452, 4), "#5a3a26", line=0.9)
        world.inset(p, who, x + 44, 346, 104)
        p.part(rrect(x, 384, x + 88, 452, 4), DARK_WOOD, line=0.9,
               inside=[("M%d 388 L%d 448 M%d 388 L%d 448" % (x + 4, x + 84, x + 84, x + 4), WHITE, 1, 9)])
    roof(p, 104, 408, 262, 96, r, "gambrel")
    p.part(rrect(206, 236, 306, 452, 4), c)
    door(p, 220, 334, 292, 452, DARK_WOOD, "arch")
    p.part(poly((256, 158), (330, 244), (182, 244)), r, light=[poly((256, 158), (182, 244), (220, 244))])
    p.part(rrect(186, 236, 326, 304, 10), "#f8efd8", inside=[(rrect(186, 236, 326, 304), green, 1, 12)])
    p.line("M206 254 L234 254 L206 286 L234 286", "#6b3a1c", 10, edge=False)
    for x in (258, 294):
        p.line(circ(x, 270, 14), "#6b3a1c", 10, edge=False)


def _polar_lodge(p, c, r, world):
    """The lodge in the snow: a penguin and a seal in its two rooms, a lifebuoy over the door, a snowy pine each side."""
    snow = "#f4f9fd"
    for x, s in ((52, 1.0), (460, 0.86)):
        p.part(rrect(x - 8, 420, x + 8, 456, 4), DARK_WOOD)
        for k in range(3):
            y, w = 236 + k * 62, (34 + k * 13) * s
            p.part(poly((x, y - 58), (x + w, y + 34), (x - w, y + 34)), "#2f8f74",
                   inside=[(poly((x, y - 62), (x + w * 0.55, y - 8), (x - w * 0.55, y - 8)), snow)], line=0.9)
    walls(p, 104, 230, 408, 452, c)
    for x, who in ((112, "penguin"), (312, "seal")):
        p.part(rrect(x, 268, x + 88, 452, 4), "#5a3a26", line=0.9)
        world.inset(p, who, x + 44, 346, 104)
        p.part(rrect(x, 384, x + 88, 452, 4), DARK_WOOD, line=0.9,
               inside=[("M%d 388 L%d 448 M%d 388 L%d 448" % (x + 4, x + 84, x + 84, x + 4), WHITE, 1, 9)])
    roof(p, 104, 408, 262, 104, r)
    p.part(poly((150, 176), (362, 176), (394, 236), (118, 236)), snow, line=0.7)
    p.part(rrect(206, 236, 306, 452, 4), c)
    door(p, 220, 334, 292, 452, DARK_WOOD, "arch")
    p.part(poly((256, 150), (334, 250), (178, 250)), r)
    p.part(poly((256, 150), (334, 250), (300, 250), (256, 192), (212, 250), (178, 250)), snow, line=0.7)
    p.line(circ(256, 284, 24), WHITE, 15)
    p.line("M256 260 A24 24 0 0 1 280 284 M256 308 A24 24 0 0 1 232 284", "#d8402f", 13, edge=False)
    p.part(ell(256, 466, 214, 22), snow, line=0.8)


def _savanna_habitat(p, c, r, world):
    """The lodge under thatch, a giraffe and a zebra in its two rooms, an elephant in the lake before it."""
    gold = "#d6a044"
    p.part(rrect(396, 214, 418, 400, 6), DARK_WOOD)
    p.part([circ(388, 158, 56), circ(442, 176, 50), circ(412, 116, 48)], "#6f9a3c", light=[ell(384, 118, 34, 14, -14)])
    walls(p, 74, 236, 376, 400, c)
    for x, who in ((90, "giraffe"), (236, "zebra")):
        p.part(rrect(x, 256, x + 124, 400, 4), "#4a2a18", line=0.9)
        world.inset(p, who, x + 62, 316, 118)
        p.part(rrect(x, 352, x + 124, 400, 4), DARK_WOOD, line=0.9)
    p.part("M112 92 L338 92 L404 262 L46 262 Z", gold, inside=[("M%d 100 L%d 256" % (150 + k * 30, 104 + k * 48), shade(gold, 0.8), 1, 6) for k in range(7)],
           light=[poly((112, 92), (338, 92), (344, 112), (104, 112))])
    p.part(rrect(98, 78, 352, 104, 12), shade(gold, 0.84))
    p.part(ell(262, 426, 214, 62), "#d9b660", line=0.9)
    p.part(ell(250, 424, 172, 46), "#46bfe6", light=[ell(196, 406, 54, 8)])
    world.inset(p, "elephant", 262, 384, 150)


def building(p, it, world):
    i = it["id"]
    c, r = it.get("color", "#b5492f"), it.get("roof", "#8a3a2a")
    model = world.models.get(i, {})
    if "color" in model.get("roof", {}):
        r = model["roof"]["color"]
    wall = model.get("body", {}).get("color", model.get("color", c))
    if i == "barn":
        _barn(p, "#b5322a", "#6a5a54")
    elif i == "bakery":
        _bakery(p, "#f8e5c0", r)
    elif i == "beehive":
        with p.about(190, 300, 0.86):
            _hive(p, "#f2c230")
        world.inset(p, "bee", 400, 190, 150)
    elif i == "duck_pond":
        pond(p, 256, 340, 190, 96)
        p.part(leaf(120, 330, 96, 190, 12), "#58a63a", line=0.7)
        p.part(rrect(100, 170, 122, 230, 10), DARK_WOOD, line=0.7)
        world.inset(p, "duck", 280, 290, 180)
    elif i == "zoo":
        _zoo(p, wall, r, world)
    elif i == "polar_lodge":
        _polar_lodge(p, wall, r, world)
    elif i == "savanna_habitat":
        _savanna_habitat(p, wall, r, world)
    elif i == "greenhouse":
        _greenhouse(p)
    elif i in ("windmill", "feed_mill"):
        with p.about(210, 300, 0.92):
            _tower(p, "#efe6d2", r if i == "windmill" else "#e2673a", WHITE if i == "windmill" else "#e2483c")
        if i == "feed_mill":
            world.inset(p, BESIDE[i], 410, 400, 130)
    elif i == "silo":
        _silo(p, "#c9d2d8", r)
    elif i == "gopher_garden":
        _burrow(p)
    elif i == "dog_house":
        _kennel(p, wall, r)
    elif i == "garage":
        _garage(p, wall, r)
        world.inset(p, "tractor", 386, 392, 180)
    elif i == "garden_shed":
        _garden_shed(p, wall, r)
    elif i == "orchard":
        fence_run(p, 60, 452, 300)
        world.inset(p, "apple_tree", 256, 250, 330)
        fence_run(p, 60, 452, 462)
    elif i == "bloom_garden":
        fence_run(p, 60, 452, 310)
        for x, k in ((150, "rose"), (256, "sunflower"), (362, "tulip")):
            plants.stem_flower(p, k, {"rose": "#d6304a", "sunflower": "#f6c531", "tulip": "#f08a2a"}[k],
                               "#7a4a22" if k == "sunflower" else "#f6c531", x, 230, 440, 0, 0.7)
        fence_run(p, 60, 452, 468)
    else:
        kinds = HOMES.get(i, ("gable", "boards", "plain"))
        holds = [h for h in it.get("holds", []) if h in world.items]
        beside = BESIDE.get(i) or (holds[0] if holds else None)
        if i == "chicken_coop":
            p.line("M120 470 L120 380 M300 470 L300 380", DARK_WOOD, 12)
            with p.at(0, -50):
                hut(p, wall, r, *kinds, x0=90, x1=330, top=260, peak=110, base=420)
            p.part(poly((180, 470), (220, 470), (250, 372), (210, 372)), WOOD, inside=[("M190 440 l40 0 M200 410 l40 0", DARK_WOOD, 1, 6)])
        elif i in ("pig_pen", "rabbit_hutch"):
            hut(p, wall, r, *kinds, x0=70, x1=340, top=300, peak=190)
        else:
            hut(p, wall, r, *kinds)
        if i == "nursery_barn":
            p.part("M207 206 C180 176 150 216 207 250 C264 216 234 176 207 206 Z", "#f08a9a", line=0.7)
        if beside in world.items:
            world.inset(p, beside, 392, 372, 200)


# ------------------------------------------------------------------ decorations


def _tile(p, c, marks):
    p.part(poly((56, 270), (256, 390), (456, 270), (456, 304), (256, 424), (56, 304)), shade(c, 0.7))
    p.part(poly((256, 150), (456, 270), (256, 390), (56, 270)), c, inside=marks, light=[poly((256, 150), (300, 176), (110, 290), (66, 264))])


def dirt_path(p, c):
    _tile(p, c, [(ell(x, y, 26, 12), shade(c, 0.86)) for x, y in ((200, 250), (300, 300), (256, 200), (330, 240), (180, 300))] +
          [(circ(x, y, 7), "#9a948a") for x, y in ((240, 330), (360, 280), (150, 270), (280, 240))])


def brick_path(p, c):
    marks = [("M%d %d l200 120" % (56 + k * 50, 270 - k * 30), "#e6d4b8", 1, 6) for k in range(1, 4)]
    marks += [("M%d %d l200 -120" % (56 + k * 40, 270 + k * 24), "#e6d4b8", 1, 6) for k in range(1, 5)]
    _tile(p, c, marks)


def stone_path(p, c):
    _tile(p, "#c9b48a", [(ell(x, y, 50, 26, r), c) for x, y, r in ((200, 240, -20), (310, 250, 20), (256, 320, 0), (150, 280, 30),
                                                                   (360, 290, -30), (256, 190, 0))])


def fence(p, c, style):
    if style == "picket":
        fence_run(p, 70, 442, 440, c, 250)
        return
    tall = style == "tall"
    top = 130 if tall else 190
    if tall:
        for x in range(96, 420, 46):
            p.part(poly((x, 440), (x, top + 20), (x + 20, top), (x + 40, top + 20), (x + 40, 440)), tint(c, 0.12 * ((x // 46) % 2)), line=0.8)
        p.line("M80 250 L436 250 M80 370 L436 370", shade(c, 0.8), 14)
        return
    for y in (250, 340):
        p.part(rrect(70, y, 442, y + 34, 8), c, inside=[("M90 %d q80 12 160 0 t170 0" % (y + 17), shade(c, 0.78), 1, 4)])
    for x in (96, 376):
        p.part(rrect(x, top, x + 42, 446, 8), shade(c, 0.9), dark=[rrect(x + 26, top, x + 50, 450)])
        p.part(rrect(x - 6, top - 14, x + 48, top + 8, 6), c, line=0.8)


def gate(p, c):
    for x in (70, 400):
        p.part(rrect(x, 170, x + 42, 446, 8), shade(c, 0.86))
        p.ball(x + 21, 160, 22, c, shine=False)
    p.part("M124 250 L388 250 L388 430 L124 430 Z M150 276 L150 404 L362 404 L362 276 Z", c, line=0)
    p.part(rrect(124, 250, 388, 430, 6), "none")
    p.line("M150 404 L362 276", c, 22)
    p.part(rrect(150, 276, 362, 404, 2), "none", line=0.6)
    p.part(circ(366, 340, 10), GOLD, line=0.5)


def hedge(p, c):
    c = "#4d9b40"
    p.part([rrect(84, 240, 428, 436, 58), circ(132, 244, 54), circ(196, 222, 62), circ(262, 214, 66), circ(328, 222, 62),
            circ(388, 244, 54)], c,
           inside=[(ell(192, 196, 54, 30, -10), tint(c, 0.2)), (ell(330, 204, 46, 26, 8), tint(c, 0.15)), (ell(120, 300, 36, 50, 0), tint(c, 0.1))],
           dark=[ell(256, 452, 220, 66), ell(440, 330, 50, 120)], light=[ell(200, 188, 130, 50, -6)])
    for d in ("M120 330 q20 20 46 6", "M210 380 q22 18 48 2", "M300 320 q22 20 48 4", "M356 392 q16 14 36 2", "M226 280 q18 16 40 2"):
        p.line(d, shade(c, 0.74), 5, edge=False)
    for x, y, col in ((150, 270, "#ffffff"), (250, 330, "#ff9fb8"), (340, 270, "#ffffff"), (386, 350, "#ff9fb8"), (196, 232, "#ff9fb8")):
        p.part([circ(x + 11 * math.cos(v), y + 11 * math.sin(v), 8.5) for v in (0.3, 1.56, 2.82, 4.07, 5.33)], col, line=0.4)
        p.part(circ(x, y, 6), "#f6c531", line=0)


def stone_wall(p, c):
    c = "#b9b4a8"
    stones = [(rrect(x, y, x + w - 8, y + 52, 14), tint(c, 0.25) if (x + y) % 3 == 0 else shade(c, 0.86))
              for y, row in ((270, ((80, 110), (190, 130), (320, 112))), (330, ((80, 150), (230, 100), (330, 102))),
                             (390, ((80, 100), (180, 140), (320, 112)))) for x, w in row]
    p.part(rrect(70, 256, 442, 450, 16), shade(c, 0.74), inside=stones)
    p.part(rrect(58, 226, 454, 270, 14), tint(c, 0.2), light=[rrect(70, 232, 300, 240, 4)])


def hay_bale(p, c):
    p.part(rrect(84, 210, 428, 430, 30), c, inside=[("M%d 200 q-10 120 0 240" % x, shade(c, 0.8), 1, 5) for x in range(110, 420, 30)],
           dark=[rrect(60, 380, 440, 440), rrect(360, 200, 440, 440)], light=[rrect(100, 220, 330, 232, 5)])
    for x in (176, 336):
        p.part(rrect(x - 10, 204, x + 10, 436, 4), "#b5492f", line=0.7)
    p.line("M90 220 l-30 -16 M110 210 l-16 -30 M420 220 l28 -18", c, 6)


def haystack(p, c):
    p.part("M70 440 C80 300 180 110 256 110 C332 110 432 300 442 440 Z", c,
           inside=[("M%d %d q20 40 0 90" % (x, y), shade(c, 0.78), 1, 5) for x, y in ((180, 200), (256, 150), (330, 220), (140, 320),
                                                                                    (230, 300), (310, 330), (380, 340), (200, 380))],
           dark=[ell(420, 380, 100, 180)], light=[ell(190, 230, 30, 70, 24)])
    p.line("M380 450 L420 150", DARK_WOOD, 10)
    for dx in (-22, 0, 22):
        p.line("M%d 150 l4 -46" % (420 + dx), STEEL, 6)


def scarecrow(p, c):
    p.line("M256 470 L256 150 M110 240 L402 240", DARK_WOOD, 14)
    p.part(poly((176, 220), (336, 220), (350, 380), (162, 380)), "#3d78c9", inside=[(rrect(240, 220, 272, 380), "#d9483b")],
           dark=[poly((300, 220), (336, 220), (350, 380), (300, 380))])
    for tf in ("", "translate(512 0) scale(-1 1)"):
        p.part(poly((176, 220), (100, 220), (100, 262), (176, 268)), "#3d78c9", tf=tf)
        p.line("M100 240 l-34 -12 M100 244 l-36 6 M100 250 l-30 22", "#e3c46a", 6, tf=tf)
    p.ball(256, 170, 60, "#e8cf9a", shine=False)
    p.eyes(166, (236, 276), 8, white=False)
    p.line("M236 190 q20 14 40 0", "#3a2a20", 4, edge=False)
    p.part(poly((180, 124), (332, 124), (300, 110), (290, 50), (222, 50), (212, 110)), "#e3c46a", inside=[(rrect(200, 96, 312, 112), "#d9483b")])


def flamingo(p, c):
    p.line("M246 330 L240 470 M276 330 L290 400 L270 470", "#f2a0b0", 8)
    p.part(ell(266, 280, 100, 70, -10), c, inside=[(ell(300, 290, 60, 34, -20), shade(c, 0.86))], dark=[ell(300, 330, 100, 40)],
           light=[ell(220, 250, 40, 20, -20)])
    p.line("M190 260 C130 220 240 150 190 96", c, 26)
    p.ball(186, 84, 34, c, shine=False)
    p.part(poly((160, 76), (104, 96), (132, 112), (166, 100)), "#fff6e6", inside=[(poly((104, 96), (132, 112), (126, 96)), "#2b201d")],
           line=0.8)
    p.eyes(78, (184,), 7, white=False)


def bench(p, c):
    for x in (120, 360):
        p.part(rrect(x, 200, x + 30, 450, 6), shade(c, 0.74))
    for y in (190, 250):
        p.part(rrect(90, y, 422, y + 44, 10), c, light=[rrect(104, y + 6, 300, y + 14, 4)])
    p.part(rrect(76, 320, 436, 366, 12), c, dark=[rrect(76, 348, 436, 370)])


def birdhouse(p, c, r):
    p.part(rrect(238, 300, 274, 470, 6), DARK_WOOD)
    walls(p, 166, 160, 346, 320, c)
    p.part(circ(256, 230, 30), "#3a2a20", line=0.8)
    p.line("M256 280 l0 30", DARK_WOOD, 9)
    roof(p, 166, 346, 166, 60, r, over=30)
    with p.at(380, 150, 0.5):
        p.ball(0, 0, 60, "#6cb4e8", shine=False)
        p.part(poly((50, -10), (96, 4), (50, 16)), GOLD, line=0.8)
        p.eyes(-10, (20,), 12, white=False)


def well(p, c, r):
    p.line("M150 300 L150 130 M362 300 L362 130", DARK_WOOD, 16)
    p.line("M256 150 L256 250", "#e8dcc0", 6)
    p.part(poly((228, 250), (284, 250), (276, 300), (236, 300)), DARK_WOOD, line=0.8)
    roof(p, 150, 362, 150, 50, r or "#b5492f", over=40)
    p.part(rrect(120, 300, 392, 456, 20), STONE, inside=[(rrect(x, y, x + 62, y + 36, 10), shade(STONE, 0.84) if (x + y) % 3 else tint(STONE, 0.3))
                                                         for y in (316, 362, 408) for x in range(120 + (y % 60), 380, 72)],
           dark=[rrect(340, 290, 400, 460)])
    p.part(ell(256, 300, 140, 26), shade(STONE, 0.7), inside=[(ell(256, 304, 116, 16), "#3d6f8a")], line=0.9)


def lamp_post(p, c):
    p.part(rrect(220, 430, 292, 462, 8), "#3a3a44")
    p.part(rrect(244, 190, 268, 440, 6), "#4a4a56", gloss=[(250, 300, 3, 80, 0)])
    p.part(poly((206, 190), (306, 190), (290, 90), (222, 90)), "#ffe07a", inside=[("M256 90 L256 190", "#4a4a56", 1, 6)], light=[ell(240, 140, 12, 30)])
    p.part(poly((200, 96), (312, 96), (256, 40)), "#4a4a56")
    p.part(rrect(196, 184, 316, 204, 6), "#4a4a56", line=0.8)


def fountain(p, c):
    p.part(ell(256, 420, 200, 46), STONE, inside=[(ell(256, 410, 176, 34), WATER)])
    p.part(rrect(236, 250, 276, 420, 8), STONE, dark=[rrect(260, 250, 280, 420)])
    p.part(ell(256, 256, 110, 30), STONE, inside=[(ell(256, 250, 92, 20), WATER)], line=0.9)
    p.part(rrect(246, 160, 266, 250, 6), STONE)
    for d in ("M256 150 C230 110 180 150 176 240", "M256 150 C282 110 332 150 336 240", "M256 96 L256 160"):
        p.line(d, "#bfe6f3", 9)
    p.ball(256, 96, 14, "#bfe6f3", line=0.7)


def balloon(p, c):
    p.line("M206 340 L232 410 M306 340 L280 410", DARK_WOOD, 6)
    p.part("M256 40 C360 40 420 120 420 200 C420 280 340 320 310 344 L202 344 C172 320 92 280 92 200 C92 120 152 40 256 40 Z", c,
           inside=[("M256 30 C200 120 200 260 230 350 L282 350 C312 260 312 120 256 30 Z", "#f6c531"),
                   ("M150 60 C110 160 140 280 196 350 L160 350 C80 280 60 160 110 70 Z", "#f6c531"),
                   ("M362 60 C402 160 372 280 316 350 L352 350 C432 280 452 160 402 70 Z", "#f6c531")],
           dark=[ell(410, 240, 80, 180)], gloss=[(170, 130, 14, 40, 30)])
    p.part(rrect(222, 404, 290, 466, 10), WOOD, inside=[("M222 424 L290 424 M222 444 L290 444 M244 404 L244 466 M268 404 L268 466",
                                                         DARK_WOOD, 1, 4)])


def clock_tower(p, c, r):
    walls(p, 176, 150, 336, 456, c or "#d9c9a8", "stone")
    door(p, 228, 380, 284, 456, DARK_WOOD, "arch")
    p.part(circ(256, 230, 56), WHITE, inside=[("M256 230 L256 194 M256 230 L282 240", "#3a2a20", 1, 7)], line=0.9)
    roof(p, 176, 336, 156, 30, r or "#3d6f9a", over=24)


def castle(p, c):
    c = royal.HONEY   # (the castle as it is built now: honey stone, red cone roofs, a keep behind its wall)
    p.part(rrect(206, 110, 306, 300, 6), shade(c, 0.9), dark=[rrect(276, 110, 310, 300)])
    p.part(poly((192, 116), (320, 116), (256, 20)), royal.ROOF)
    for x in (80, 352):
        p.part(rrect(x, 150, x + 80, 456, 8), c, dark=[rrect(x + 54, 150, x + 90, 460)])
        p.part(poly((x - 12, 156), (x + 92, 156), (x + 40, 50)), royal.ROOF)
    walls(p, 150, 250, 362, 456, c, "stone")
    p.part("M150 256 L150 216 L182 216 L182 236 L214 236 L214 216 L298 216 L298 236 L330 236 L330 216 L362 216 L362 256 Z", c, line=1.0)
    door(p, 216, 340, 296, 456, DARK_WOOD, "arch")
    p.part(rrect(226, 250, 286, 330, 2), royal.CRIMSON, inside=[(rrect(226, 262, 286, 272), royal.GOLD)], line=0.7)


def mailbox(p, c):
    p.part(rrect(238, 280, 274, 470, 6), DARK_WOOD, dark=[rrect(260, 280, 280, 470)])
    p.part("M140 300 L140 220 C140 150 372 150 372 220 L372 300 Z", c or "#3d78c9", inside=[(ell(160, 240, 30, 70), shade(c or "#3d78c9", 0.8))],
           dark=[rrect(320, 150, 380, 310)], gloss=[(220, 190, 40, 7, 0)])
    p.line("M340 240 L340 150", "#d9483b", 9)
    p.part(rrect(340, 140, 400, 180, 4), "#d9483b", line=0.8)


def farm_stand(p, c):
    p.line("M110 230 L110 450 M402 230 L402 450", DARK_WOOD, 14)
    p.part(rrect(84, 330, 428, 456, 10), WOOD, inside=[("M84 370 L428 370 M84 414 L428 414", DARK_WOOD, 1, 5)], dark=[rrect(360, 330, 430, 460)])
    for x, col in ((150, "#e3342f"), (210, "#f18b25"), (270, "#58a63a"), (330, "#f6c531"), (380, "#8a4fb0")):
        p.ball(x, 316, 30, col, line=0.7)
    edge = "M70 150 L442 150 L456 240" + "".join(" q-16 22 -32.2 0" for _ in range(12)) + " Z"
    p.part(edge, WHITE, inside=[(poly((70 + 62 * k, 140), (101 + 62 * k, 140), (101 + 62 * k, 270), (70 + 62 * k, 270)), "#e2483c")
                                for k in range(0, 7)], dark=[rrect(60, 222, 460, 270)])


def farmhouse(p, c, r):
    p.part(rrect(326, 70, 366, 170, 4), "#c5623f")
    walls(p, 110, 220, 402, 456, c or "#f4e3c3", "planks")
    for x in (146, 300):
        window(p, x, 262, x + 66, 330)
    door(p, 224, 340, 288, 456, "#9c6337", "arch")
    p.part(rrect(96, 440, 416, 462, 6), STONE, line=0.8)
    roof(p, 110, 402, 232, 60, r or "#8c3b2b", over=44)
    window(p, 228, 130, 284, 186)


def log_cabin(p, c, r):
    p.part(rrect(330, 90, 368, 180, 4), STONE)
    walls(p, 100, 240, 412, 456, c or "#9a6a3c", "logs")
    window(p, 136, 290, 206, 360)
    door(p, 270, 320, 340, 456, DARK_WOOD)
    roof(p, 100, 412, 250, 90, r or "#3f6a3a", over=44)


def gnome(p, c, coat=None):
    p.part("M190 300 L322 300 L340 450 L172 450 Z", coat or "#3d78c9", dark=[poly((290, 300), (322, 300), (340, 450), (296, 450))])
    p.part(rrect(160, 430, 250, 466, 14), "#3a2a20")
    p.part(rrect(262, 430, 352, 466, 14), "#3a2a20")
    p.ball(256, 250, 70, "#f1c9a5", shine=False)
    p.part("M190 250 C180 380 332 380 322 250 C300 290 212 290 190 250 Z", WHITE, dark=[ell(300, 340, 40, 50)])
    p.ball(256, 262, 16, "#f0a08a", line=0.6)
    p.eyes(236, (230, 282), 8, white=False)
    p.part("M176 220 C200 120 240 60 280 30 C300 110 320 170 336 220 Z", c or "#d9483b", dark=["M280 30 C300 110 320 170 336 220 L290 220 Z"])


def wheelbarrow(p, c):
    p.line("M330 300 L450 250 M200 380 L120 450 M300 380 L340 450", DARK_WOOD, 12)
    p.ball(130, 400, 50, "#3a3a44", shine=False)
    p.part(circ(130, 400, 20), STEEL, line=0.6)
    p.part(poly((110, 230), (400, 230), (350, 370), (170, 370)), c or "#d9483b", dark=[poly((330, 230), (400, 230), (350, 370), (310, 370))],
           light=[rrect(130, 240, 300, 250, 4)])
    p.part([circ(180, 220, 40), circ(250, 200, 50), circ(320, 220, 40)], "#8a5a34", light=[circ(240, 190, 16)])


def trough(p, c):
    p.part(poly((70, 280), (442, 280), (410, 420), (102, 420)), c or WOOD, inside=[("M70 330 L442 330 M70 376 L442 376", DARK_WOOD, 1, 5)],
           dark=[poly((370, 280), (442, 280), (410, 420), (360, 420))])
    p.part(ell(256, 284, 180, 26), DARK_WOOD, inside=[(ell(256, 288, 160, 18), WATER)], line=0.9)
    for x in (120, 360):
        p.part(rrect(x, 410, x + 34, 456, 6), DARK_WOOD)


def bonfire(p, c):
    for r in (-24, 24):
        p.part(rrect(110, 400, 402, 440, 18), DARK_WOOD, tf="rotate(%d 256 420)" % r, inside=[(circ(120, 420, 12), "#e6c08a")])
    p.part("M256 80 C330 180 380 240 370 320 C362 390 310 420 256 420 C202 420 150 390 142 320 C134 250 190 220 200 150 "
           "C226 180 236 150 256 80 Z", "#f0782a", inside=[("M256 200 C300 260 320 300 314 340 C308 390 280 410 256 410 C232 410 204 390 198 340 "
                                                            "C194 300 230 270 256 200 Z", "#f6c531"), (ell(256, 370, 30, 40), "#fff3b0")])


def birdbath(p, c):
    p.part(rrect(206, 420, 306, 460, 10), STONE)
    p.part(rrect(238, 250, 274, 430, 8), STONE, dark=[rrect(260, 250, 280, 430)])
    p.part("M110 210 L402 210 C402 270 330 290 256 290 C182 290 110 270 110 210 Z", STONE, dark=[ell(380, 260, 80, 50)])
    p.part(ell(256, 210, 146, 30), tint(STONE, 0.2), inside=[(ell(256, 214, 126, 20), WATER)], line=0.9)
    with p.at(330, 160, 0.45):
        p.ball(0, 0, 60, "#e2573f", shine=False)
        p.part(poly((-50, -10), (-96, 4), (-50, 16)), GOLD, line=0.8)
        p.eyes(-10, (-20,), 12, white=False)


def picnic_table(p, c):
    c = c or WOOD
    p.line("M150 230 L110 450 M362 230 L402 450", DARK_WOOD, 16)
    p.part(rrect(60, 340, 452, 376, 8), c, dark=[rrect(60, 362, 452, 380)])
    p.part(rrect(90, 200, 422, 250, 10), c, inside=[("M90 225 L422 225", shade(c, 0.78), 1, 4)], light=[rrect(100, 206, 300, 214, 4)])
    p.part(poly((190, 200), (322, 200), (310, 160), (202, 160)), "#e2483c", inside=[(rrect(230, 150, 250, 210), WHITE), (rrect(270, 150, 290, 210), WHITE)],
           line=0.8)


def sundial(p, c):
    p.part(rrect(196, 420, 316, 460, 10), STONE)
    p.part(rrect(226, 260, 286, 430, 8), STONE, dark=[rrect(262, 260, 290, 430)])
    p.part(ell(256, 250, 150, 44), tint(STONE, 0.2), inside=[(ell(256, 246, 126, 32), "#e8dcc0")] +
           [("M256 246 L%d %d" % (256 + 120 * math.cos(v), 246 + 30 * math.sin(v)), shade(STONE, 0.6), 1, 4) for v in (3.4, 3.9, 4.4, 5.0, 5.5, 6.0)])
    p.part(poly((256, 250), (256, 150), (340, 250)), GOLD, line=0.8)


def arbor(p, c):
    c = c or WHITE
    p.line("M130 460 L130 200 C130 60 382 60 382 200 L382 460", c, 26)
    for y in (250, 320, 390):
        p.line("M118 %d l24 0 M370 %d l24 0" % (y, y), shade(c, 0.8), 8, edge=False)
    for x, y in ((130, 220), (160, 130), (256, 86), (352, 130), (382, 220), (130, 330), (382, 330)):
        p.part(leaf(x, y, x + 30, y - 34, 14), "#58a63a", line=0.6)
        p.part(circ(x - 6, y + 6, 15), "#ff9fb8", inside=[(circ(x - 6, y + 6, 6), "#f6c531")], line=0.5)


def bridge(p, c):
    c = c or WOOD
    p.part("M50 400 C140 260 372 260 462 400 L462 440 C372 320 140 320 50 440 Z", c,
           inside=[("M%d 250 L%d 450" % (x, x), shade(c, 0.76), 1, 5) for x in range(90, 440, 40)], dark=[ell(256, 440, 220, 60)])
    p.line("M70 330 C160 200 352 200 442 330", DARK_WOOD, 12)
    for x, y in ((70, 330), (160, 252), (256, 232), (352, 252), (442, 330)):
        p.line("M%d %d l0 70" % (x, y), DARK_WOOD, 12)


def gazebo(p, c, r):
    c = c or WHITE
    for x in (120, 256, 392):
        p.part(rrect(x - 12, 200, x + 12, 430, 4), c)
    p.part(rrect(96, 360, 416, 440, 8), c, inside=[("M%d 360 L%d 440" % (x, x), shade(c, 0.8), 1, 5) for x in range(120, 416, 30)])
    p.part(rrect(84, 430, 428, 460, 8), STONE, line=0.8)
    p.part(poly((256, 70), (440, 210), (72, 210)), r or "#3d8a8a", inside=[("M256 70 L190 210 M256 70 L322 210", shade(r or "#3d8a8a", 0.76), 1, 6)],
           light=[poly((256, 70), (72, 210), (130, 210))])
    p.ball(256, 60, 16, GOLD, line=0.7)


def sign(p, c):
    p.part(rrect(240, 250, 272, 470, 6), DARK_WOOD)
    p.part(rrect(110, 110, 402, 290, 16), WOOD, inside=[("M110 170 L402 170 M110 230 L402 230", shade(WOOD, 0.82), 1, 4)],
           dark=[rrect(340, 100, 410, 300)])
    p.part(star(256, 200, 70, 30, 5), GOLD, light=[star(256, 196, 34, 14, 5)], line=0.8)


def flower_bed(p, c, kinds=("rose", "daisy", "tulip")):
    cols = {"rose": "#e8574a", "daisy": "#ffffff", "tulip": "#f6a02a", "round": c}
    for x, k in zip((150, 256, 362), kinds):
        plants.stem_flower(p, k, cols.get(k, c), "#f6c531", x, 230, 420, 0, 0.72)
    p.part(rrect(70, 380, 442, 460, 20), "#8a5a34", inside=[(rrect(60, 380, 452, 400), "#6a4424")], dark=[rrect(370, 380, 452, 470)])


def perfect_bunch(p, c):
    plants.bouquet(p, "rose", c or "#e8574a", wrap="#f6d7e4")
    p.part(star(400, 120, 50, 22, 5), GOLD, light=[star(400, 116, 24, 10, 5)], line=0.8)


def small_pond(p, c):
    pond(p, 256, 310, 180, 100)
    p.part(ell(330, 330, 44, 22), "#5fa648", line=0.6)
    p.part(circ(340, 320, 13), "#ff9fb8", line=0.5)
    for x in (110, 136):
        p.line("M%d 300 L%d 170" % (x, x - 6), "#58a63a", 7)
        p.part(rrect(x - 16, 150, x + 4, 210, 10), DARK_WOOD, line=0.7)


def statue(p, it, world):
    """An animal's own picture carved in stone, standing on a tall plinth banded in gold."""
    dark = shade(STONE, 0.62)
    p.part(rrect(128, 436, 384, 474, 8), shade(STONE, 0.8))
    p.part(rrect(156, 300, 356, 440, 4), dark, inside=[("M156 %d l200 0" % y, shade(STONE, 0.95), 1, 4) for y in (346, 392)],
           dark=[rrect(312, 300, 360, 440)])
    for y in (300, 418):
        p.part(rrect(150, y, 362, y + 20, 4), GOLD, line=0.7)
    p.part(rrect(138, 272, 374, 304, 6), tint(STONE, 0.1))
    p.wash = kit.stone
    world.inset(p, it["animal"], 256, 150, 250)
    p.wash = None


def farm_arch(p, c, a):
    c = c or WOOD
    for x in (120, 392):
        p.part(rrect(x - 26, 430, x + 26, 462, 6), STONE)
        p.part(rrect(x - 17, 110, x + 17, 436, 5), c, dark=[rrect(x + 4, 110, x + 20, 436)])
    p.part(rrect(70, 84, 442, 124, 8), c, dark=[rrect(70, 108, 442, 126)], light=[rrect(84, 90, 380, 98, 3)])
    p.line("M196 124 L196 164 M316 124 L316 164", "#4a4a56", 5, edge=False)
    p.part(rrect(160, 160, 352, 250, 8), tint(c, 0.25), inside=[(circ(256, 205, 30), a or "#c0392b"), (star(256, 205, 18, 8, 5), GOLD)],
           dark=[rrect(320, 160, 356, 250)])
    for x in (150, 362):
        p.line("M%d 124 L%d 150" % (x, x), "#4a4a56", 4, edge=False)
        p.part(rrect(x - 13, 150, x + 13, 190, 6), "#3a3a44", inside=[(rrect(x - 8, 157, x + 8, 183, 3), "#ffd76a")], line=0.7)


def hedge_arch(p, c, a):
    c = c or "#3c8a2e"
    p.part("M84 462 L84 230 C84 40 428 40 428 230 L428 462 L340 462 L340 250 C340 150 172 150 172 250 L172 462 Z", c,
           dark=["M340 462 L340 250 C340 200 300 170 256 166 C330 150 380 200 380 462 Z", rrect(84, 420, 172, 470)],
           light=[ell(150, 170, 26, 60, -30)])
    for x, y in ((110, 300), (140, 150), (220, 92), (300, 96), (380, 160), (402, 300), (120, 400), (392, 400)):
        p.part(leaf(x, y, x + 26, y - 30, 12), tint(c, 0.25), line=0.5)
    for x, y in ((128, 230), (256, 78), (396, 240)):
        p.part(circ(x, y, 15), a or "#ff9fb8", inside=[(circ(x, y, 6), "#f6c531")], line=0.5)


def stone_arch(p, c, a):
    c = c or STONE
    for x in (128, 384):
        p.part(rrect(x - 56, 420, x + 56, 462, 6), shade(c, 0.85))
        p.part(rrect(x - 42, 230, x + 42, 424, 4), c, inside=[("M%d %d l84 0" % (x - 42, y), shade(c, 0.75), 1, 4) for y in (280, 330, 380)],
               dark=[rrect(x + 14, 230, x + 46, 424)])
    p.part("M80 240 C80 40 432 40 432 240 L346 240 C346 150 166 150 166 240 Z", c,
           inside=[(d, shade(c, 0.75), 1, 4) for d in ("M120 150 l44 40", "M180 96 l28 50", "M332 96 l-28 50", "M392 150 l-44 40")],
           dark=["M432 240 L346 240 C346 200 320 170 290 160 C380 120 420 180 432 240 Z"], light=[ell(170, 110, 40, 16, -35)])
    p.part(poly((228, 66), (284, 66), (274, 152), (238, 152)), tint(c, 0.25), line=0.8)
    for x, y in ((100, 400), (112, 340), (96, 290)):
        p.part(leaf(x, y, x + 24, y - 26, 11), a or "#58a63a", line=0.5)


def stone_urn(p, c, a):
    c = c or STONE
    p.part(rrect(190, 430, 322, 462, 6), shade(c, 0.85))
    p.part("M150 250 C150 360 220 380 232 400 L232 432 L280 432 L280 400 C292 380 362 360 362 250 Z", c,
           dark=["M362 250 C362 360 292 380 280 400 L280 432 L300 432 C330 380 380 330 362 250 Z"], light=[ell(196, 300, 14, 40, 14)])
    p.part(rrect(136, 226, 376, 258, 12), tint(c, 0.15))
    for x, y in ((170, 200), (230, 170), (300, 176), (346, 206), (256, 214)):
        p.part(leaf(x, y + 20, x + (x - 256) * 0.3, y - 30, 16), "#58a63a", line=0.6)
    for k, (x, y) in enumerate(((176, 180), (236, 140), (300, 150), (348, 190), (268, 196))):
        p.part(circ(x, y, 24), (a or "#ff6b8a") if k % 2 == 0 else "#fbd75a", inside=[(circ(x, y, 9), "#f6a531")], line=0.6)


def stone_pillar(p, c, a):
    c = c or STONE
    p.part(rrect(160, 420, 352, 462, 6), shade(c, 0.85))
    p.part(rrect(186, 190, 326, 424, 4), c, inside=[("M186 %d l140 0" % y, shade(c, 0.75), 1, 4) for y in (250, 310, 370)],
           dark=[rrect(286, 190, 330, 424)], light=[rrect(196, 200, 206, 410, 3)])
    p.part(rrect(166, 160, 346, 196, 6), tint(c, 0.15))
    p.ball(256, 112, 52, c)
    for x, y in ((176, 400), (190, 350), (168, 330)):
        p.part(leaf(x, y, x + 24, y - 26, 11), a or "#58a63a", line=0.5)


def topiary(p, c, spiral):
    c = c or "#3c8a2e"
    p.part("M190 370 L322 370 L304 462 L208 462 Z", "#b5613c", dark=[poly((290, 370), (322, 370), (304, 462), (280, 462))])
    p.part(rrect(178, 350, 334, 380, 8), "#c9744c")
    if spiral:
        p.part("M256 50 C300 160 340 280 350 350 L162 350 C172 280 212 160 256 50 Z", c, dark=["M256 50 C300 160 340 280 350 350 L300 350 C300 260 280 150 256 50 Z"],
               inside=[(d, tint(c, 0.3), 1, 14) for d in ("M176 320 C240 300 300 280 336 300", "M200 240 C240 222 290 210 318 226", "M222 160 C246 148 276 142 294 154")])
        return
    p.line("M256 350 L256 150", DARK_WOOD, 14)
    p.ball(256, 250, 82, c, shine=False)
    p.ball(256, 120, 58, c, shine=False)
    for x, y in ((216, 220), (290, 270), (240, 100), (280, 130)):
        p.part(leaf(x, y, x + 22, y - 24, 10), tint(c, 0.3), line=0.4)


def rain_barrel(p, c, a):
    c = c or WOOD
    p.part("M150 130 C120 240 120 350 150 450 L362 450 C392 350 392 240 362 130 Z", c,
           inside=[("M%d 130 q-14 160 0 320" % x, shade(c, 0.72), 1, 5) for x in (200, 256, 312)],
           dark=["M362 130 C392 240 392 350 362 450 L320 450 C344 350 344 240 320 130 Z"], light=[ell(176, 250, 10, 70)])
    for y in (176, 290, 404):
        p.part("M%d %d C200 %d 312 %d %d %d L%d %d C312 %d 200 %d %d %d Z" % (
            132 if y == 290 else 140, y, y + 16, y + 16, 380 if y == 290 else 372, y, 380 if y == 290 else 372, y + 22, y + 38, y + 38,
            132 if y == 290 else 140, y + 22), "#5a6066", line=0.7)
    p.part(ell(256, 130, 106, 26), tint(c, 0.2), inside=[(ell(256, 134, 88, 17), a or "#5fa8d3")], line=0.9)


def produce_crates(p, c, a):
    c = c or "#c79a5a"
    for x0, y0, load in ((60, 300, "#d9443a"), (262, 300, "#f2a23a"), (160, 150, "#6fae4a")):
        for k in range(4):
            p.ball(x0 + 34 + k * 40, y0 + 14 - (k % 2) * 12, 26, load, line=0.6, shine=k == 1)
        p.part(rrect(x0, y0 + 20, x0 + 190, y0 + 150, 6), c,
               inside=[("M%d %d l190 0" % (x0, y), shade(c, 0.7), 1, 5) for y in (y0 + 62, y0 + 106)], dark=[rrect(x0 + 150, y0 + 20, x0 + 194, y0 + 150)])
        for x in (x0 + 8, x0 + 164):
            p.part(rrect(x, y0 + 14, x + 18, y0 + 154, 3), shade(c, 0.8), line=0.6)


ACCENTED = {"farm_arch": farm_arch, "hedge_arch": hedge_arch, "stone_arch": stone_arch,
            "stone_urn": stone_urn, "stone_pillar": stone_pillar, "rain_barrel": rain_barrel, "produce_crates": produce_crates,
            "ball_topiary": lambda p, c, a: topiary(p, c, False), "spiral_topiary": lambda p, c, a: topiary(p, c, True)}
DECORATIONS = {
    "dirt_path": dirt_path, "brick_path": brick_path, "stone_path": stone_path, "wooden_gate": gate, "hedge": hedge,
    "stone_wall": stone_wall, "hay_bale": hay_bale, "haystack": haystack, "scarecrow": scarecrow, "pink_flamingo": flamingo,
    "bench": bench, "lamp_post": lamp_post, "fountain": fountain, "hot_air_balloon": balloon, "stone_castle": castle,
    "mailbox": mailbox, "farm_stand": farm_stand, "garden_gnome": gnome, "wheelbarrow": wheelbarrow, "water_trough": trough,
    "bonfire": bonfire, "birdbath": birdbath, "picnic_table": picnic_table, "sundial": sundial, "arbor": arbor,
    "wooden_bridge": bridge, "mastery_sign": sign, "flower_bed": flower_bed, "perfect_bunch": perfect_bunch,
    "small_pond": small_pond,
}
ROOFED = {"birdhouse": birdhouse, "water_well": well, "clock_tower": clock_tower, "farmhouse": farmhouse,
          "log_cabin": log_cabin, "gazebo": gazebo}
SHADE_TREES = {"oak_tree": ("round", "#4f9a3a"), "maple_tree": ("round", "#e2673a"), "willow_tree": ("weeping", "#7fb24a"),
               "pine_tree": ("pine", "#2f7a4a")}


# ------------------------------------------------------------------ the pack's looks (data/pack_looks.json)
# Each a variant of one of ours, drawn after its own shape so the Market never shows two of the same picture.


def stone_well(p, c, r):
    well(p, STONE, r or "#b5482f")
    p.line("M362 190 L404 190 L404 222", DARK_WOOD, 10)   # (its crank)
    p.part(poly((236, 232), (276, 232), (272, 262), (240, 262)), DARK_WOOD, line=0.8)


def pavilion(p, c, r):
    c = c or WHITE
    p.part(rrect(70, 410, 442, 452, 8), WOOD, inside=[("M%d 410 L%d 452" % (x, x), shade(WOOD, 0.8), 1, 4) for x in range(100, 442, 34)])
    for x in (104, 256, 408):
        p.part(rrect(x - 12, 200, x + 12, 416, 4), c)
    p.part(rrect(92, 330, 420, 350, 4), c, line=0.8)
    for x in range(124, 400, 22):
        if abs(x - 256) > 16:
            p.line("M%d 350 L%d 410" % (x, x), c, 6)
    p.part(rrect(150, 440, 362, 470, 6), STONE, line=0.8)
    roof(p, 104, 408, 214, 96, r or "#8a4a3a", kind="hip", over=40)


def porch_cottage(p, c, r):
    c = c or "#8a5a36"
    walls(p, 110, 220, 402, 400, c, "boards")
    for x in (110, 210, 302, 402):
        p.line("M%d 220 L%d 400" % (x, x), WHITE, 8)
    p.line("M110 300 L402 300", WHITE, 7)
    window(p, 140, 248, 190, 292)
    window(p, 322, 248, 372, 292)
    door(p, 228, 300, 284, 400, DARK_WOOD)
    roof(p, 110, 402, 230, 70, r or "#5a4a3c", over=40)
    p.part(rrect(60, 396, 452, 432, 6), WOOD, dark=[rrect(60, 420, 452, 436)])
    for x in range(70, 452, 38):
        p.line("M%d 360 L%d 400" % (x, x), WHITE, 6)
    p.line("M64 362 L200 362 M312 362 L448 362", WHITE, 7)
    p.part(rrect(210, 430, 302, 462, 6), WOOD, line=0.8)


def dormer_farmhouse(p, c, r):
    c = c or "#a3302a"
    r = r or "#4a3f3a"
    walls(p, 90, 230, 422, 420, c, "planks")
    for x in (90, 200, 312, 422):
        p.line("M%d 230 L%d 420" % (x, x), WHITE, 8)
    roof(p, 90, 422, 244, 70, r, over=40)
    for x in (150, 256, 362):
        p.part(poly((x - 34, 200), (x + 34, 200), (x, 150)), r, line=0.8)
        p.part(rrect(x - 26, 196, x + 26, 236, 4), c, inside=[(rrect(x - 16, 202, x + 16, 230, 3), GLASS)], line=0.8)
    p.part(poly((50, 330), (462, 330), (440, 300), (72, 300)), r, line=0.8)   # (the porch's roof)
    for x in (80, 190, 322, 432):
        p.part(rrect(x - 7, 330, x + 7, 430, 3), WHITE)
    window(p, 120, 350, 170, 400)
    window(p, 342, 350, 392, 400)
    door(p, 230, 344, 282, 430, DARK_WOOD)
    p.part(rrect(50, 424, 462, 456, 6), WOOD, dark=[rrect(50, 444, 462, 460)])


def _lantern_post(p, tall, thick, hook=False):
    iron = "#3a3a44"
    top = 470 - tall
    p.part(rrect(256 - thick * 1.8, 440, 256 + thick * 1.8, 466, 6), iron)
    p.part(rrect(256 - thick, top, 256 + thick, 446, 4), "#4a4a56", gloss=[(256 - thick / 2, top + 80, 2, 60, 0)])
    if hook:
        p.line("M256 %d L350 %d" % (top + 10, top + 10), iron, 10)
        p.line("M340 %d L340 %d" % (top + 10, top + 36), iron, 5)
        x, y = 340, top + 36
    else:
        x, y = 256, top - 64
    p.part(rrect(x - 30, y, x + 30, y + 64, 6), "#ffe07a", inside=[("M%d %d L%d %d" % (x, y, x, y + 64), iron, 1, 5)],
           light=[ell(x - 12, y + 30, 6, 20)])
    p.part(poly((x - 38, y + 4), (x + 38, y + 4), (x, y - 30)), iron)
    p.part(rrect(x - 34, y + 60, x + 34, y + 72, 4), iron, line=0.8)


def oak_barrel(p, c, a):
    c = c or "#8a5a34"
    p.part("M160 120 C126 240 126 350 160 460 L352 460 C386 350 386 240 352 120 Z", c,
           inside=[("M%d 120 q-12 170 0 340" % x, shade(c, 0.72), 1, 5) for x in (208, 256, 304)],
           dark=["M352 120 C386 240 386 350 352 460 L312 460 C336 350 336 240 312 120 Z"], light=[ell(184, 250, 10, 70)])
    for y in (160, 290, 420):
        p.part(rrect(136 if y == 290 else 148, y, 376 if y == 290 else 364, y + 22, 8), "#3a3a3e", line=0.7)
    p.part(ell(256, 120, 96, 22), tint(c, 0.15), inside=[(ell(256, 120, 78, 14), shade(c, 0.85))], line=0.9)


def green_drum(p, c, a):
    c = c or "#4f6b5a"
    p.part(rrect(150, 120, 362, 460, 12), c, dark=[rrect(320, 120, 362, 460)], light=[rrect(170, 140, 186, 440, 6)])
    for y in (150, 290, 420):
        p.part(rrect(144, y, 368, y + 16, 6), shade(c, 0.6), line=0.7)
    p.part(ell(256, 120, 106, 22), tint(c, 0.15), inside=[(circ(300, 118, 10), shade(c, 0.6))], line=0.9)


def _chair(p, seat_y, back, arms, wide=1.0):
    c = WOOD
    x0, x1 = 256 - 120 * wide, 256 + 120 * wide
    for x in (x0 + 16, x1 - 16):
        p.part(rrect(x - 12, seat_y, x + 12, 462, 4), DARK_WOOD)
    if back:
        for x in (x0 + 16, x1 - 16):
            p.part(rrect(x - 12, seat_y - back, x + 12, seat_y, 4), DARK_WOOD)
        p.part(rrect(x0 + 8, seat_y - back, x1 - 8, seat_y - back + 60, 8), c, light=[rrect(x0 + 20, seat_y - back + 8, x1 - 60, seat_y - back + 16, 3)])
        p.part(rrect(x0 + 8, seat_y - back + 90, x1 - 8, seat_y - back + 120, 6), c)
    if arms:
        for x in (x0, x1):
            p.part(rrect(x - 18, seat_y - 90, x + 18, seat_y - 66, 6), c, line=0.8)
    p.part(rrect(x0, seat_y, x1, seat_y + 40, 8), c, dark=[rrect(x0, seat_y + 26, x1, seat_y + 44)])
    p.line("M%d %d L%d %d" % (x0 + 20, 420, x1 - 20, 420), DARK_WOOD, 8)


PACK_LOOKS = {"pavilion": pavilion, "porch_cottage": porch_cottage, "dormer_farmhouse": dormer_farmhouse,
              "stone_well": stone_well}
PACK_ACCENTED = {"oak_barrel": oak_barrel, "green_drum": green_drum}
PACK_PLAIN = {"hook_lantern": lambda p, c: _lantern_post(p, 330, 12, hook=True),
              "lantern_post": lambda p, c: _lantern_post(p, 300, 14),
              "tall_lantern_post": lambda p, c: _lantern_post(p, 360, 11),
              "slim_lantern_post": lambda p, c: _lantern_post(p, 320, 8),
              "armchair": lambda p, c: _chair(p, 300, 190, True),
              "garden_chair": lambda p, c: _chair(p, 300, 230, False, 0.85),
              "high_stool": lambda p, c: _chair(p, 230, 110, False, 0.8),
              "stool": lambda p, c: _chair(p, 300, 0, False, 0.85),
              "little_stool": lambda p, c: _chair(p, 350, 0, False, 0.7)}


def decoration(p, it, world):
    i, c = it.get("like") or it["id"], it.get("color")   # (a colour or a finish of another: its drawing, this one's colour)
    if i in royal.DECORATIONS:
        royal.DECORATIONS[i](p, c)
        return
    if it.get("animal"):
        statue(p, it, world)
        return
    if it.get("like") and i == "flower_bed" and c:
        p.wash = lambda was: kit.mix(was, c, 0.8) if kit.flowery(was) else was   # (a bed of one colour)
    if i in PACK_LOOKS:
        PACK_LOOKS[i](p, None, None)   # (their own colours: the catalog's are the original's, for its stand-in)
        return
    if i in PACK_ACCENTED:
        PACK_ACCENTED[i](p, None, None)
        return
    if i in PACK_PLAIN:
        PACK_PLAIN[i](p, None)
        return
    if i in SHADE_TREES:
        form, leaf_c = SHADE_TREES[i]
        if form == "pine":
            plants.pine(p, leaf_c)
        elif form == "weeping":
            plants.weeping(p, leaf_c)
        else:
            plants.crown_tree(p, form, leaf_c)
    elif i in ROOFED:
        ROOFED[i](p, c, it.get("roof") or it.get("accent"))
    elif it.get("shape") == "fence" and i != "wooden_gate":
        fence(p, c or WOOD, "picket" if "picket" in i else ("tall" if "tall" in i else "rail"))
    elif i in ACCENTED:
        ACCENTED[i](p, c, it.get("accent"))
    elif i == "garden_gnome" and it.get("like"):
        gnome(p, c, it.get("accent"))   # (a gnome of another colour: its own hat and coat)
    elif i in DECORATIONS:
        DECORATIONS[i](p, c)
    else:
        sign(p, c)


# ------------------------------------------------------------------ vehicles


def _wheel(p, x, y, r, hub):
    p.ball(x, y, r, "#33333c", shine=False)
    p.part(circ(x, y, r * 0.5), hub, inside=[(circ(x, y, r * 0.18), "#33333c")], line=0.7)


def tractor(p, c, a, cab=True):
    p.part(rrect(396, 120, 414, 240, 6), "#4a4a56", line=0.8)
    p.part(rrect(210, 230, 450, 350, 22), c, inside=[("M400 250 L400 330 M420 250 L420 330", shade(c, 0.7), 1, 6)],
           dark=[rrect(200, 310, 460, 360)], light=[rrect(230, 240, 380, 250, 4)])
    if cab:
        p.part("M110 110 L262 110 L286 250 L110 250 Z", c, inside=[("M130 130 L246 130 L264 236 L130 236 Z", GLASS),
                                                                  ("M130 130 L176 130 L150 236 L130 236 Z", "#ffffff", 0.5)],
               dark=[poly((240, 110), (262, 110), (286, 250), (256, 250))])
        p.part(rrect(92, 88, 280, 120, 10), a if a and a != c else shade(c, 0.7), line=0.9)
    p.part(rrect(100, 250, 300, 340, 12), c, dark=[rrect(100, 310, 300, 350)])
    p.ball(440, 280, 16, "#ffe07a", line=0.7)
    _wheel(p, 172, 366, 100, "#f6c531")
    _wheel(p, 390, 410, 58, "#f6c531")


def vehicle(p, it):
    i, c, a = it["id"], it.get("color", "#c0392b"), it.get("accent")
    if i in ("harvester", "combine"):
        p.part(rrect(150, 150, 440, 360, 22), c, inside=[(rrect(170, 170, 290, 270, 8), GLASS), (poly((170, 170), (214, 170), (190, 270), (170, 270)), "#ffffff", 0.5)],
               dark=[rrect(140, 320, 450, 370), rrect(390, 140, 450, 370)])
        p.part(poly((300, 150), (420, 150), (470, 80), (440, 70)), c, line=0.9)
        p.part(rrect(30, 330, 190, 430, 14), a if a and a != c else "#f6c531",
               inside=[("M%d 330 L%d 430" % (x, x - 16), "#33333c", 1, 6) for x in range(50, 200, 26)], line=0.9)
        _wheel(p, 240, 400, 70, "#f6c531")
        _wheel(p, 400, 414, 52, "#f6c531")
        return
    if i == "seeder":
        with p.about(512, 478, 0.8):
            tractor(p, c, a)
        p.part(poly((20, 280), (150, 280), (130, 380), (40, 380)), a if a and a != c else "#f6c531", dark=[poly((110, 280), (150, 280), (130, 380), (100, 380))])
        _wheel(p, 86, 420, 44, STEEL)
        for x in (50, 86, 122):
            p.part(circ(x, 472, 6), "#8a5a2a", line=0)
        return
    tractor(p, c, a)


def place(p, it, world):
    if it["kind"] == "Building":
        building(p, it, world)
    elif it["kind"] == "Vehicle":
        vehicle(p, it)
    else:
        decoration(p, it, world)
