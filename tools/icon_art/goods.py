"""What is made, gathered and stored: recipes (each beside what it is made from), ingredients, parts, the young."""
import math

from .kit import circ, ell, leaf, mix, poly, rrect, shade, star, tint
from . import plants

CRUST = "#d9973f"
GLASS = "#cfeaf5"
GOLD = "#f4b834"
PAPER = "#f6e7c1"
STEEL = "#b7c0c7"
WOOD = "#b98552"


# ------------------------------------------------------------------ baked goods


def loaf(p, tone):
    crust = mix("#c9752b", tone, 0.12)
    p.part(ell(256, 414, 206, 52), WOOD, inside=[(ell(256, 404, 190, 42), "#cfa06c")], line=0.9)
    p.part("M112 396 L100 306 C66 290 72 224 128 208 C168 150 350 150 390 208 C446 224 452 290 418 306 L406 396 Z", crust,
           inside=[(rrect(60, 306, 460, 410), "#eab45c"),
                   ("M100 306 C180 322 340 322 418 306 L418 318 C340 334 180 334 100 318 Z", shade("#eab45c", 0.82))]
           + [(ell(x, y, 12, 40, 36), "#f8d993") for x, y in ((196, 236), (260, 224), (324, 236))],
           dark=[ell(452, 330, 62, 130), ell(256, 408, 200, 22)], light=[ell(200, 190, 96, 26, -12)],
           gloss=[(168, 196, 26, 8, -22)])


def cake(p, tone):
    p.part(ell(256, 420, 200, 44), "#e8eef2", inside=[(ell(256, 412, 180, 34), "#ffffff")], line=0.9)
    p.part(rrect(120, 220, 392, 410, 26), "#f1cf8e", inside=[(rrect(100, 300, 420, 326), tone), (rrect(100, 326, 420, 338), "#fff6e6")],
           dark=[rrect(330, 200, 420, 420)])
    p.part("M112 250 C112 196 400 196 400 250 C400 276 384 300 368 278 C352 256 336 300 314 300 C292 300 286 268 264 268 "
           "C242 268 240 310 214 304 C192 298 196 268 172 272 C150 276 150 300 132 290 C118 282 112 268 112 250 Z",
           "#fff6e6", dark=[ell(380, 270, 50, 60)], light=[ell(200, 222, 70, 12)])
    for x, r in ((196, 26), (256, 30), (316, 26)):
        p.ball(x, 204 - r * 0.3, r, tone, line=0.8)


def pie(p, tone):
    p.part("M96 330 L416 330 L384 420 C380 430 372 436 360 436 L152 436 C140 436 132 430 128 420 Z", "#b9c7d2",
           dark=[poly((330, 330), (416, 330), (384, 436), (330, 436))])
    lattice = [("M%d 150 l190 220" % x, shade(CRUST, 0.72), 1, 16) for x in (60, 130, 200, 270)]
    lattice += [("M%d 150 l-190 220" % x, shade(CRUST, 0.72), 1, 16) for x in (260, 330, 400, 470)]
    p.part("M84 330 C84 230 170 190 256 190 C342 190 428 230 428 330 Z", tone, inside=lattice, line=1.0)
    p.part(rrect(70, 316, 442, 348, 16), CRUST, inside=[(circ(x, 332, 9), shade(CRUST, 0.8)) for x in range(96, 440, 40)],
           light=[rrect(80, 318, 300, 326, 4)])
    for x in (206, 256, 306):
        p.line("M%d 160 q-14 -24 0 -44 q14 -20 0 -40" % x, "#d9e4ea", 9)


def muffin(p, tone):
    p.part("M150 300 L362 300 L336 456 L176 456 Z", "#e2573f",
           inside=[("M%d 290 L%d 470" % (x, 256 + (x - 256) * 0.78), "#b9402c", 1, 7) for x in range(170, 360, 28)],
           dark=[poly((310, 300), (362, 300), (336, 456), (300, 456))])
    p.part([circ(256, 220, 100), circ(170, 262, 60), circ(342, 262, 60)], CRUST, dark=[ell(340, 280, 80, 60)],
           light=[ell(210, 160, 50, 24, -20)],
           inside=[(circ(x, y, 13), tone) for x, y in ((210, 200), (280, 170), (310, 240), (236, 260), (170, 260), (336, 290))])


def tart(p, tone):
    p.part(ell(256, 330, 200, 110), CRUST, inside=[(circ(256 + 186 * math.cos(k * 0.45),
                                                       330 + 100 * math.sin(k * 0.45), 16),
                                                    shade(CRUST, 0.82)) for k in range(14)],
           dark=[ell(256, 420, 220, 50)])
    p.part(ell(256, 318, 156, 80), tone, inside=[(circ(x, y, 26), tint(tone, 0.3)) for x, y in (
        (180, 300), (256, 280), (332, 300), (216, 350), (296, 350))], dark=[ell(340, 360, 90, 50)],
           gloss=[(190, 280, 30, 7, -10)], line=0.8)


def cookies(p, tone):
    for x, y, s in ((330, 210, 0.85), (180, 260, 1.0), (290, 350, 1.05)):
        with p.at(x, y, s):
            p.part(ell(0, 14, 104, 96), shade(CRUST, 0.72), line=1.0)
            p.part(circ(0, 0, 100), "#e2b06a", inside=[(circ(dx, dy, 14), "#6a3f22") for dx, dy in (
                (-40, -30), (20, -50), (50, 10), (-10, 20), (-50, 40), (30, 56))], dark=[ell(40, 50, 90, 80)],
                   light=[ell(-36, -50, 40, 18, -24)])


def pizza(p, tone):
    p.part(ell(256, 300, 210, 150), CRUST, dark=[ell(256, 420, 230, 60)])
    p.part(ell(256, 292, 180, 124), "#d9483b", line=0)
    p.part(ell(256, 290, 166, 112), "#f6d77a", inside=[(circ(x, y, 22), "#d9483b") for x, y in (
        (170, 260), (256, 220), (340, 270), (220, 330), (310, 340))] + [(ell(x, y, 16, 8, r), "#5f9a3a") for x, y, r in (
            (210, 270, 30), (296, 270, -20), (260, 350, 10), (350, 310, 60), (160, 310, -40))], line=0)
    for d in ("M256 150 L256 440", "M70 300 L442 300"):
        p.line(d, shade(CRUST, 0.6), 5, edge=False)


# ------------------------------------------------------------------ spa goods


def perfume(p, tone):
    p.part(rrect(228, 110, 284, 170, 8), GOLD, light=[rrect(236, 114, 248, 166, 4)])
    p.part(rrect(206, 80, 306, 124, 14), GOLD, gloss=[(236, 96, 18, 6, 0)])
    p.part("M256 160 C340 160 390 220 390 310 C390 400 340 446 256 446 C172 446 122 400 122 310 C122 220 172 160 256 160 Z",
           GLASS, inside=[("M100 280 L412 280 L412 460 L100 460 Z", tint(tone, 0.25))], dark=[ell(380, 360, 60, 140)],
           gloss=[(180, 250, 13, 44, 20)])
    p.part(star(256, 350, 44, 20, 5), "#ffffff", line=0)


def cloth(p, tone):
    for k, y in enumerate((360, 290, 220)):
        c = tint(tone, 0.25 + 0.12 * k) if k != 1 else "#fff6e6"
        p.part(rrect(110, y, 402, y + 88, 30), c, inside=[(rrect(100, y + 30, 420, y + 44), tint(tone, 0.5) if k != 1 else tone)],
               dark=[rrect(340, y - 10, 420, y + 100)], light=[rrect(130, y + 8, 300, y + 18, 5)])


def sachet(p, tone):
    p.part("M190 170 C150 120 362 120 322 170 Z", tint(tone, 0.5), line=0.9)
    p.part("M190 176 C120 230 96 330 130 400 C160 456 352 456 382 400 C416 330 392 230 322 176 Z", tint(tone, 0.5),
           dark=[ell(380, 340, 60, 140)], light=[ell(180, 260, 30, 60, 20)])
    p.part(rrect(180, 160, 332, 190, 12), "#d9483b", line=0.8)
    p.part([leaf(256, 176, 190, 230, 15), leaf(256, 176, 322, 230, 15)], "#d9483b", line=0.8)
    with p.at(256, 330, 0.6):
        plants.flower_head(p, "round", tone)


def soap(p, tone):
    c = tint(tone, 0.55)
    p.part(rrect(96, 250, 416, 420, 44), c, inside=[(rrect(150, 296, 362, 374, 24), tint(tone, 0.72))],
           dark=[rrect(340, 240, 430, 430), rrect(90, 390, 430, 430)], gloss=[(160, 280, 40, 9, -6)])
    for x, y, r in ((150, 190, 44), (236, 140, 30), (320, 196, 54), (400, 130, 22)):
        p.part(circ(x, y, r), "#eaf7fd", gloss=[(x - r * 0.3, y - r * 0.35, r * 0.2, r * 0.3, 30)], line=0.7)


def lotion(p, tone):
    p.part(rrect(240, 70, 272, 180, 6), STEEL)
    p.part("M190 70 L290 70 L290 96 L230 96 L230 110 L190 110 Z", STEEL, line=0.9)
    p.part(rrect(206, 160, 306, 200, 10), "#ffffff")
    p.part(rrect(150, 196, 362, 456, 46), tint(tone, 0.45), inside=[(rrect(180, 280, 332, 390, 14), "#fff6e6")],
           dark=[rrect(310, 180, 380, 470)], gloss=[(186, 250, 9, 34, 0)])
    with p.at(256, 334, 0.4):
        plants.flower_head(p, "round", tone)


def candle(p, tone):
    p.part("M256 70 C300 130 300 170 256 190 C212 170 212 130 256 70 Z", "#f6a02a", inside=[(ell(256, 162, 20, 30), "#ffe07a")],
           line=0.8)
    p.line("M256 186 L256 226", "#3a2a20", 6, edge=False)
    p.part(rrect(140, 220, 372, 456, 30), tint(tone, 0.5), inside=[(rrect(120, 200, 392, 262), "#fff6e6")],
           dark=[rrect(320, 200, 392, 470)], gloss=[(176, 330, 10, 60, 0)])
    p.part(rrect(128, 380, 384, 420, 8), PAPER, line=0.7)


def pillow(p, tone):
    c = tint(tone, 0.6)
    p.part("M110 190 C200 160 312 160 402 190 C430 260 430 340 402 410 C312 440 200 440 110 410 C82 340 82 260 110 190 Z", c,
           inside=[(rrect(60, y, 460, y + 16), tint(tone, 0.25)) for y in (230, 290, 350)],
           dark=[ell(400, 380, 90, 110)], light=[ell(190, 220, 70, 22, -8)])
    for x, y in ((110, 190), (402, 190), (110, 410), (402, 410)):
        p.ball(x, y, 16, tone, line=0.7, shine=False)


def bath_set(p, tone):
    p.part("M96 300 L416 300 L384 440 L128 440 Z", WOOD, inside=[(rrect(90, 340, 420, 352), shade(WOOD, 0.8)),
                                                               (rrect(90, 390, 420, 402), shade(WOOD, 0.8))],
           dark=[poly((340, 300), (416, 300), (384, 440), (330, 440))])
    p.part(rrect(140, 170, 220, 310, 20), tint(tone, 0.45), gloss=[(160, 220, 7, 30, 0)])
    p.part(rrect(158, 140, 202, 176, 8), GOLD, line=0.8)
    p.part(rrect(240, 220, 372, 310, 20), "#fff6e6", inside=[(rrect(230, 250, 380, 270), tone)])
    p.part(circ(330, 190, 40), "#eaf7fd", gloss=[(318, 176, 8, 12, 30)], line=0.7)


# ------------------------------------------------------------------ drinks


def glass(p, tone):
    p.line("M300 60 L276 300", "#e2573f", 14)
    p.part(ell(380, 190, 60, 60), tint(tone, 0.2), inside=[(circ(380, 190, 40), tint(tone, 0.5))], line=0.9)
    p.part("M150 150 L362 150 L334 446 C332 456 324 462 314 462 L198 462 C188 462 180 456 178 446 Z", GLASS,
           inside=[("M130 220 L382 220 L382 480 L130 480 Z", tone), (ell(256, 220, 110, 14), tint(tone, 0.35))] +
                  [(circ(x, y, 9), tint(tone, 0.4)) for x, y in ((220, 300), (290, 350), (240, 400), (300, 270))],
           dark=[poly((310, 150), (362, 150), (334, 462), (296, 462))], gloss=[(186, 290, 8, 70, -4)])


def jug(p, tone):
    p.line("M360 220 C440 220 440 360 356 370", GLASS, 22)
    p.part("M150 130 L340 130 L370 110 L366 170 C366 220 380 260 380 340 C380 420 340 456 256 456 C172 456 132 420 132 340 "
           "C132 260 150 220 150 170 Z", GLASS,
           inside=[(rrect(100, 250, 420, 480), tone), (ell(256, 250, 130, 16), tint(tone, 0.35))],
           dark=[ell(380, 360, 60, 150)], gloss=[(176, 330, 10, 60, 0)])


def bottle(p, tone, glass_c=None):
    body = glass_c or shade(mix(tone, "#2f5a3a", 0.55), 0.8)
    p.part(rrect(232, 50, 280, 90, 6), "#c9a36a", line=0.9)
    p.part("M228 84 L284 84 L288 190 C340 220 350 250 350 300 L350 440 C350 452 342 460 330 460 L182 460 "
           "C170 460 162 452 162 440 L162 300 C162 250 172 220 224 190 Z", body,
           inside=[(rrect(162, 310, 350, 410), PAPER), (rrect(162, 296, 350, 310), tone), (rrect(162, 410, 350, 424), tone)],
           dark=[rrect(310, 80, 360, 470)], gloss=[(190, 260, 8, 30, 0), (244, 130, 6, 30, 0)])
    with p.at(256, 360, 0.3):
        p.ball(0, 0, 100, tone, line=0)


def sack(p, tone):
    c = "#dcbf8f"
    p.part("M190 150 C170 110 342 110 322 150 Z", c, line=0.9)
    p.part("M186 158 C110 200 90 330 110 410 C124 462 388 462 402 410 C422 330 402 200 326 158 Z", c,
           inside=[("M%d 150 L%d 470" % (x, x), shade(c, 0.86), 1, 5) for x in range(130, 400, 30)],
           dark=[ell(390, 340, 60, 150)], light=[ell(170, 250, 26, 60, 16)])
    p.part(rrect(176, 142, 336, 170, 10), "#8a5a34", line=0.8)
    p.ball(256, 320, 76, tint(tone, 0.25), line=0.9, shine=False)


RECIPES = {"loaf": loaf, "cake": cake, "pie": pie, "muffin": muffin, "tart": tart, "cookies": cookies, "pizza": pizza,
           "perfume": perfume, "cloth": cloth, "sachet": sachet, "soap": soap, "lotion": lotion, "candle": candle,
           "pillow": pillow, "glass": glass, "jug": jug, "bottle": bottle, "sack": sack}
BY_NAME = (("muffin", "muffin"), ("tart", "tart"), ("pie", "pie"), ("cobbler", "pie"), ("cake", "cake"),
           ("blondie", "cake"), ("cookie", "cookies"), ("snaps", "cookies"), ("pizza", "pizza"), ("bread", "loaf"),
           ("loaf", "loaf"), ("baked", "tart"), ("bath_set", "bath_set"), ("lotion", "lotion"), ("perfume", "perfume"),
           ("water", "perfume"), ("sachet", "sachet"), ("oil", "lotion"), ("rub", "lotion"), ("soap", "soap"),
           ("candle", "candle"), ("pillow", "pillow"), ("blanket", "cloth"), ("cloth", "cloth"), ("juice", "glass"),
           ("punch", "glass"), ("cooler", "glass"), ("lemonade", "jug"), ("cider", "jug"), ("mead", "jug"),
           ("sangria", "jug"), ("feast", "sack"), ("feed", "sack"), ("mix", "sack"), ("mash", "sack"), ("meal", "sack"),
           ("blend", "sack"), ("nectar", "sack"))
BY_MAKER = {"bakery": "cake", "spa": "lotion", "winery": "bottle", "feed_mill": "sack", "juice_press": "glass"}
RECIPES["bath_set"] = bath_set


def recipe(p, it, world):
    """What a building makes, with the first thing it is made from set in front of it."""
    made_of = [i for i in it.get("inputs", {}) if i in world.items]
    tone = world.items[made_of[0]].get("color", "#d9483b") if made_of else "#d9483b"
    shape = it.get("shape") or next((s for word, s in BY_NAME if word in it["id"]), BY_MAKER.get(it.get("building"), "sack"))
    if it.get("building") == "feed_mill":
        shape = "sack"
    with p.about(200, 230, 0.86 if made_of else 1.0):
        RECIPES.get(shape, sack)(p, tone)
    if made_of:
        world.inset(p, made_of[0], 392, 386, 190)


# ------------------------------------------------------------------ ingredients


def eggs(p, c):
    p.part([ell(256, 420, 190, 50)], "#d9b877", inside=[("M%d 380 l40 80" % x, "#b8963e", 1, 6) for x in range(60, 460, 40)],
           line=0.9)
    for x, y, r, col in ((180, 300, -12, c), (336, 304, 12, "#c99a6a"), (256, 280, 0, c)):
        p.part("M%d %d C%d %d %d %d %d %d C%d %d %d %d %d %d Z" % (x, y - 110, x + 70, y - 110, x + 84, y + 90, x, y + 90,
                                                                  x - 84, y + 90, x - 70, y - 110, x, y - 110), col,
               dark=[ell(x + 44, y + 40, 60, 100)], gloss=[(x - 28, y - 44, 10, 22, 20)], tf="rotate(%d %d %d)" % (r, x, y))


def pail(p, c):
    p.line("M130 220 C130 60 382 60 382 220", "#8a949c", 12)
    p.part("M116 210 L396 210 L364 446 C362 456 354 462 344 462 L168 462 C158 462 150 456 148 446 Z", STEEL,
           inside=[(rrect(100, 280, 420, 296), shade(STEEL, 0.82)), (rrect(100, 390, 420, 406), shade(STEEL, 0.82))],
           dark=[poly((330, 210), (396, 210), (364, 462), (316, 462))], gloss=[(168, 320, 9, 60, -4)])
    p.part(ell(256, 212, 140, 34), "#8a949c", inside=[(ell(256, 220, 124, 26), "#ffffff")], line=0.9)


def milk_bottle(p, c):
    p.part(rrect(214, 60, 298, 110, 10), "#e2573f", line=0.9)
    p.part("M220 104 L292 104 L296 170 C330 196 344 230 344 280 L344 440 C344 452 336 460 324 460 L188 460 "
           "C176 460 168 452 168 440 L168 280 C168 230 182 196 216 170 Z", GLASS,
           inside=[(rrect(150, 210, 360, 470), "#ffffff"), (rrect(168, 300, 344, 390), tint("#7fb7e0", 0.3))],
           dark=[rrect(310, 100, 360, 470)], gloss=[(194, 260, 8, 40, 0)])
    p.part(star(256, 345, 30, 13, 5), "#ffffff", line=0)


def wool(p, c):
    p.part([circ(x, y, r) for x, y, r in ((256, 270, 120), (150, 290, 80), (362, 290, 80), (200, 190, 80), (312, 190, 80),
                                           (210, 360, 80), (302, 360, 80))], c, dark=[ell(330, 400, 150, 70)],
           light=[circ(196, 180, 36), circ(140, 270, 26)],
           inside=[("M190 250 q30 30 60 0 M280 300 q30 30 60 0 M220 340 q26 26 52 0", shade(c, 0.76), 1, 6)])


def feather(p, c):
    for x, y, r, col in ((300, 256, 30, shade(c, 0.86)), (220, 266, -14, c)):
        with p.at(x, y, 1.0, r):
            p.part("M0 -210 C70 -150 84 -20 40 110 L0 150 L-40 110 C-84 -20 -70 -150 0 -210 Z", col,
                   inside=[("M0 -200 L0 150", shade(col, 0.6), 1, 7)] + [("M0 %d l%d -40" % (y2, s * 56), shade(col, 0.72), 1, 4)
                                                                         for y2 in range(-120, 120, 40) for s in (-1, 1)],
                   dark=[rrect(10, -220, 100, 160)])
            p.line("M0 150 L0 220", "#e8dcc0", 8)


def truffle(p, c):
    for x, y, s in ((330, 240, 0.8), (190, 280, 1.0), (300, 370, 0.9)):
        with p.at(x, y, s):
            p.part([circ(0, 0, 80), circ(-60, 20, 50), circ(56, -30, 54), circ(30, 56, 50), circ(-30, -56, 46)], c,
                   inside=[(circ(dx, dy, 8), tint(c, 0.3)) for dx, dy in ((-30, -20), (20, 10), (-10, 40), (50, -30), (-60, 30))],
                   dark=[ell(40, 60, 90, 60)])


def honey_jar(p, c):
    p.line("M330 40 L290 190", "#b98552", 14)
    p.part(rrect(160, 130, 352, 180, 12), GOLD, inside=[(rrect(150, 150, 362, 160), shade(GOLD, 0.8))])
    p.part("M170 176 L342 176 C380 200 392 240 392 300 L392 400 C392 440 366 460 330 460 L182 460 C146 460 120 440 120 400 "
           "L120 300 C120 240 132 200 170 176 Z", "#f2a51e", inside=[(rrect(160, 280, 352, 380, 16), PAPER)],
           dark=[rrect(340, 170, 400, 470)], gloss=[(156, 300, 9, 50, 0)])
    p.part(poly((256, 296), (284, 312), (284, 346), (256, 362), (228, 346), (228, 312)), GOLD, line=0.6)


FRUIT_OF = {"apples": "apple", "plums": "plum", "lemons": "lemon", "figs": "fig", "oranges": "orange", "peaches": "peach",
            "almonds": "almond", "chestnuts": "chestnut", "cherries": "cherry", "bananas": "banana"}
INGREDIENTS = {"eggs": eggs, "pail": pail, "milk_bottle": milk_bottle, "wool": wool, "feather": feather, "truffle": truffle,
               "jar": honey_jar}


def ingredient(p, it):
    c = it.get("color", "#d93b30")
    if it["id"].startswith("cut_"):
        kind = it["id"][4:].rstrip("s").replace("iri", "iris").replace("daisie", "daisy").replace("lilie", "lily")
        plants.bouquet(p, kind if kind in ("rose", "tulip", "daisy", "lily", "iris") else "round", c)
    elif it["id"] in FRUIT_OF or it.get("shape") in ("fruit", "nut", "berries", "banana"):
        plants.fruit_pair(p, FRUIT_OF.get(it["id"], (it.get("families") or ["apple"])[0]), c)
    else:
        INGREDIENTS.get(it.get("shape"), wool)(p, c)


# ------------------------------------------------------------------ parts (building materials)


def bricks(p):
    for x, y in ((120, 330), (270, 330), (196, 230), (196, 130)):
        p.part(rrect(x, y, x + 140, y + 92, 10), "#c5623f", inside=[(circ(x + 40, y + 46, 12), "#a04e33"),
                                                                     (circ(x + 100, y + 46, 12), "#a04e33")],
               dark=[rrect(x, y + 66, x + 140, y + 100)], light=[rrect(x + 10, y + 8, x + 110, y + 16, 4)])


def nails(p):
    for r in (-28, 32):
        with p.at(256, 266, 1.0, r):
            p.part(poly((-14, -150), (14, -150), (4, 200), (-4, 200)), STEEL, dark=[rrect(2, -160, 20, 210)])
            p.part(rrect(-50, -186, 50, -150, 10), STEEL, gloss=[(-20, -174, 16, 4, 0)])


def boards(p):
    for k, y in enumerate((340, 250, 160)):
        x = 80 + k * 14
        p.part(rrect(x, y, x + 340, y + 78, 8), tint(WOOD, 0.1 * k),
               inside=[("M%d %d q80 20 160 0 t160 0" % (x, y + 40), shade(WOOD, 0.8), 1, 5), (ell(x + 250, y + 30, 14, 9), shade(WOOD, 0.74))],
               dark=[rrect(x, y + 56, x + 340, y + 90)])
        p.part(rrect(x + 340, y, x + 366, y + 78, 6), "#e6c08a", line=0.9)


def harness(p):
    p.line("M256 110 C120 110 100 400 256 420 C412 400 392 110 256 110", "#8a5a34", 34)
    p.line("M256 110 C120 110 100 400 256 420 C412 400 392 110 256 110", "#b9784a", 10, edge=False)
    p.part(rrect(206, 84, 306, 140, 10), GOLD, inside=[(rrect(226, 100, 286, 124, 4), "#8a5a34")])
    p.ball(256, 420, 30, GOLD, line=0.9)


def horseshoe(p):
    p.part("M130 420 C80 200 150 90 256 90 C362 90 432 200 382 420 L318 420 C352 240 320 160 256 160 C192 160 160 240 194 420 Z",
           STEEL, inside=[(circ(x, y, 9), shade(STEEL, 0.5)) for x, y in ((150, 330), (150, 240), (196, 160), (316, 160),
                                                                      (362, 240), (362, 330))],
           dark=["M256 90 C362 90 432 200 382 420 L350 420 C400 200 340 120 256 110 Z"], gloss=[(170, 200, 8, 30, 30)])


def bottles(p):
    for x, s, c in ((330, 0.8, "#a9d9c0"), (200, 1.0, GLASS)):
        with p.at(x, 470, s):
            p.part("M-26 -390 L26 -390 L30 -280 C70 -250 84 -220 84 -170 L84 -20 C84 -8 76 0 64 0 L-64 0 C-76 0 -84 -8 -84 -20 "
                   "L-84 -170 C-84 -220 -70 -250 -30 -280 Z", c, dark=[rrect(46, -400, 100, 10)], gloss=[(-52, -150, 8, 50, 0)])
            p.part(rrect(-34, -410, 34, -380, 8), tint(c, 0.4), line=0.8)


def smoker(p):
    p.part(poly((120, 250), (60, 300), (60, 420), (120, 440)), "#8a5a34")
    p.part(poly((330, 150), (440, 96), (452, 130), (350, 200)), STEEL)
    p.part(rrect(120, 200, 340, 460, 24), STEEL, inside=[(rrect(110, 250, 350, 266), shade(STEEL, 0.8)),
                                                         (rrect(110, 400, 350, 416), shade(STEEL, 0.8))],
           dark=[rrect(290, 190, 350, 470)], gloss=[(160, 320, 9, 50, 0)])
    p.part("M130 200 C160 130 300 130 330 200 Z", shade(STEEL, 0.86))
    for x, y, r in ((440, 60, 30), (400, 30, 20)):
        p.part(circ(x, y, r), "#eef2f4", line=0.7)


def beeswax(p):
    for x, y in ((180, 330), (332, 330), (256, 200)):
        p.part(poly((x - 76, y), (x - 38, y - 66), (x + 38, y - 66), (x + 76, y), (x + 38, y + 66), (x - 38, y + 66)), "#f2c230",
               inside=[(poly((x - 44, y), (x - 22, y - 38), (x + 22, y - 38), (x + 44, y), (x + 22, y + 38), (x - 22, y + 38)),
                        "#e0a81c")], light=[rrect(x - 40, y - 60, x + 20, y - 50, 4)])


def gear(p):
    pts = []
    for k in range(8):
        for da, r in ((-0.2, 110), (-0.12, 150), (0.12, 150), (0.2, 110)):
            v = 2 * math.pi * k / 8 + da
            pts.append((220 + r * math.cos(v), 240 + r * math.sin(v)))
    p.part(poly(*pts), STEEL, dark=[ell(300, 330, 130, 110)], light=[ell(170, 170, 60, 30, -30)])
    p.part(circ(220, 240, 44), shade(STEEL, 0.6), line=0.8)
    with p.at(350, 370, 1.0, -40):
        p.part("M-130 -18 L60 -18 C60 -60 110 -70 130 -50 L96 -20 L96 20 L130 50 C110 70 60 60 60 18 L-130 18 Z", "#e2573f",
               dark=[rrect(-140, 4, 140, 80)])


def spool(p):
    p.part(rrect(150, 96, 362, 150, 14), WOOD)
    p.part(rrect(150, 380, 362, 434, 14), WOOD)
    p.part(rrect(176, 146, 336, 384, 20), "#7fb24a", inside=[("M170 %d l172 -40" % y, "#5f8f3c", 1, 6) for y in range(180, 420, 26)],
           dark=[rrect(300, 140, 340, 390)], gloss=[(200, 220, 7, 40, 0)])
    p.line("M336 330 C420 340 400 420 440 440", "#7fb24a", 10)


def edging(p):
    for k in range(4):
        x = 76 + k * 92
        p.part("M%d 440 L%d 260 C%d 190 %d 190 %d 260 L%d 440 Z" % (x, x, x, x + 84, x + 84, x + 84), "#c5623f",
               dark=[rrect(x + 56, 180, x + 90, 450)], light=[rrect(x + 10, 260, x + 20, 400, 5)])


def trellis(p):
    lat = [("M%d 80 l-300 340" % x, shade(WOOD, 0.8), 1, 16) for x in range(160, 760, 70)]
    lat += [("M%d 80 l300 340" % x, WOOD, 1, 16) for x in range(-240, 400, 70)]
    p.part(rrect(110, 90, 402, 440, 8), "#f3e2c0", inside=lat, line=0)
    p.part("M110 90 L402 90 L402 440 L110 440 Z M134 114 L134 416 L378 416 L378 114 Z", WOOD, line=0)
    p.part(rrect(110, 90, 402, 440, 8), "none")
    p.part(leaf(180, 400, 250, 300, 20), "#58a63a", line=0.8)
    p.part(leaf(300, 300, 240, 200, 20), "#58a63a", line=0.8)


def cut_stone(p):
    for x, y, c in ((120, 300, "#d9c08f"), (270, 300, "#e8cf9c"), (196, 180, "#e2c894")):
        p.part(rrect(x, y, x + 140, y + 116, 10), c, dark=[rrect(x + 96, y - 6, x + 150, y + 126)],
               light=[rrect(x + 14, y + 12, x + 80, y + 22, 5)])


def oak_beams(p):
    for k, y in enumerate((330, 240, 150)):
        x = 80 + 22 * (k % 2)
        p.part(rrect(x, y, x + 330, y + 76, 8), shade(WOOD, 1.0 - 0.07 * k),
               inside=[("M%d %d l300 0" % (x + 14, y + 26), shade(WOOD, 0.75), 1, 5), (circ(x + 330, y + 38, 26), tint(WOOD, 0.35))],
               dark=[rrect(x, y + 52, x + 330, y + 84)])


def royal_banners(p):
    p.line("M150 70 L150 460", "#8a5a34", 20)
    p.ball(150, 70, 22, GOLD, line=0.9)
    p.part("M160 100 L410 100 L410 400 L285 340 L160 400 Z", "#c9443a", dark=["M330 100 L410 100 L410 400 L330 362 Z"],
           inside=[(rrect(160, 120, 410, 144), GOLD), (circ(285, 230, 44), GOLD), (circ(285, 230, 24), "#c9443a")],
           light=[rrect(180, 160, 196, 320, 6)])


def brass_gears(p):
    brass = "#d9a83c"
    for cx, cy, r, teeth in ((210, 290, 120, 10), (370, 190, 78, 8)):
        pts = []
        for k in range(teeth):
            for da, rr in ((-0.5, r * 0.78), (-0.3, r), (0.3, r), (0.5, r * 0.78)):
                v = 2 * math.pi * (k + da / 2 + 0.5) / teeth
                pts.append((cx + rr * math.cos(v), cy + rr * math.sin(v)))
        p.part(poly(*pts), brass, dark=[ell(cx + r * 0.3, cy + r * 0.45, r * 0.9, r * 0.6)],
               light=[ell(cx - r * 0.35, cy - r * 0.45, r * 0.4, r * 0.18, -30)])
        p.part(circ(cx, cy, r * 0.3), shade(brass, 0.6), line=0.8)


MATERIALS = {"bricks": bricks, "nails": nails, "boards": boards, "harnesses": harness, "horseshoes": horseshoe,
             "bottles": bottles, "smokers": smoker, "beeswax": beeswax, "vehicle_parts": gear, "flower_ties": spool,
             "garden_edging": edging, "trellises": trellis, "cut_stone": cut_stone, "oak_beams": oak_beams,
             "royal_banners": royal_banners, "brass_gears": brass_gears, "blankets": lambda p: cloth(p, "#d9483b")}


# ------------------------------------------------------------------ the young (what they grow into is a surprise)


def young(p, it):
    c = it.get("color", "#c9a46a")
    rare = it["id"].startswith("rare_")
    if "seedling" in it["id"]:
        p.line("M256 300 L256 190", "#7a9a3a", 14)
        p.part(leaf(256, 220, 150, 130, 34), "#58a63a", line=0.9)
        p.part(leaf(256, 210, 362, 120, 34), "#58a63a", light=[leaf(264, 206, 340, 132, 9)], line=0.9)
        p.part("M140 300 L372 300 L346 450 C344 458 338 462 330 462 L182 462 C174 462 168 458 166 450 Z", GOLD if rare else "#c5623f",
               dark=[poly((320, 300), (372, 300), (346, 462), (310, 462))])
        p.part(rrect(124, 270, 388, 314, 12), GOLD if rare else "#c5623f", light=[rrect(140, 276, 300, 284, 4)])
        mark_at = (256, 392)
    elif "bulb" in it["id"]:
        p.part(leaf(256, 200, 256, 60, 26), "#58a63a", line=0.9)
        p.part("M256 150 C276 210 380 250 380 340 C380 420 320 460 256 460 C192 460 132 420 132 340 C132 250 236 210 256 150 Z",
               c, dark=[ell(350, 380, 80, 130)], gloss=[(190, 320, 10, 34, 14)])
        p.line("M220 462 l-10 22 M256 464 l0 26 M292 462 l10 22", "#e8dcc0", 5, edge=False)
        mark_at = (256, 350)
    else:
        col = GOLD if rare else tint(c, 0.45)
        p.part("M256 70 C346 70 400 200 400 310 C400 410 336 464 256 464 C176 464 112 410 112 310 C112 200 166 70 256 70 Z", col,
               inside=[(circ(x, y, r), tint(col, 0.5)) for x, y, r in ((180, 200, 26), (330, 250, 20), (200, 400, 22), (320, 400, 30))],
               dark=[ell(380, 360, 90, 180)], gloss=[(190, 180, 14, 40, 24)])
        mark_at = (256, 300)
    with p.at(mark_at[0], mark_at[1], 0.8):
        p.line("M-34 -40 C-34 -90 40 -90 40 -40 C40 -10 0 -6 0 26", "#ffffff", 22)
        p.ball(0, 66, 14, "#ffffff", line=1.6, shine=False)


def good(p, it, world):
    kind = it["kind"]
    if kind == "Recipe":
        recipe(p, it, world)
    elif kind == "Ingredient":
        ingredient(p, it)
    elif kind == "Material":
        MATERIALS.get(it["id"], boards)(p)
    else:
        young(p, it)
