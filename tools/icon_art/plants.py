"""What grows: fruit, flowers, crops as their harvest, trees and blooms (see kit.py for the look)."""
import math

from .kit import circ, ell, leaf, mix, poly, rgb, rrect, shade, star, tint

GREEN = "#58a63a"
STEM = "#7a9a3a"
BARK = "#99653a"
TIE = "#d9483b"
LEAF_TINT = ("#8c9a52", 0.1)   # data/tree_shapes.json `leaf_tone`: every leaf leans a little to one warm green


def far(a, b):
    """Whether two colours are far enough apart to tell at a glance."""
    return sum(abs(x - y) for x, y in zip(rgb(a), rgb(b))) > 150


# ------------------------------------------------------------------ fruit (drawn about the origin, ~100 across)


def _stalk(p, leafy=True):
    p.line("M0 -84 q2 -28 22 -42", "#7a5230", 11)
    if leafy:
        p.part(leaf(16, -116, 96, -150, 22), GREEN, light=[leaf(20, -120, 80, -146, 8)], line=0.8)


def _round(p, c, r=100, leafy=True):
    _stalk(p, leafy)
    p.ball(0, 6, r, c, line=1.0)


def _apple(p, c):
    p.line("M0 -70 q2 -30 22 -46", "#7a5230", 11)
    p.part("M0 -74 C40 -110 110 -78 106 -6 C102 64 52 108 0 98 C-52 108 -102 64 -106 -6 C-110 -78 -40 -110 0 -74 Z", c,
           dark=[ell(60, 60, 96, 86)], gloss=[(-52, -30, 15, 28, 28)])
    p.part(leaf(16, -106, 98, -140, 22), GREEN, line=0.8)


def _citrus(p, c):
    p.ball(0, 6, 100, c, line=1.0)
    for x, y in ((-30, 40), (20, 60), (50, 10), (-10, -20), (40, -50), (-60, 0)):
        p.part(circ(x, y, 4), shade(c, 0.82), line=0)
    p.part(star(0, -88, 22, 9, 5), GREEN, line=0.6)
    p.part(leaf(8, -92, 92, -132, 20), GREEN, line=0.8)


def _lemon(p, c):
    p.part("M-112 12 C-96 -66 30 -104 92 -50 C116 -52 136 -30 126 -6 C116 70 -24 106 -88 50 C-112 52 -126 32 -112 12 Z",
           c, dark=[ell(40, 70, 110, 60, -18)], gloss=[(-44, -32, 14, 28, 62)])
    p.part(leaf(-96, -10, -140, -86, 20), GREEN, line=0.8)


def _stone(p, c, blush=None):
    _stalk(p)
    p.part(circ(0, 6, 100), c, inside=[(ell(-40, 50, 70, 60), blush, 0.7)] if blush else (),
           dark=[ell(52, 62, 96, 86)], gloss=[(-44, -36, 15, 26, 35)])
    p.line("M-4 -90 C-40 -40 -36 50 4 100", shade(c, 0.7), 7, edge=False)


def _cherry(p, c):
    p.line("M-52 30 C-40 -40 -10 -90 20 -118 C30 -70 50 -10 58 44", "#7a5230", 9)
    p.ball(-52, 44, 58, c)
    p.ball(58, 56, 58, c)
    p.part(leaf(22, -116, 108, -128, 22), GREEN, line=0.8)


def _fig(p, c):
    p.line("M0 -100 q-2 -22 10 -36", "#6a8a3a", 12)
    p.part("M0 -112 C20 -70 98 -30 98 34 C98 86 52 110 0 110 C-52 110 -98 86 -98 34 C-98 -30 -20 -70 0 -112 Z", c,
           inside=[(ell(0, -70, 50, 50), "#8fae4a", 0.55)], dark=[ell(56, 70, 92, 80)], gloss=[(-44, 10, 13, 28, 20)])


def _mango(p, c):
    p.line("M40 -92 q4 -22 22 -32", "#7a5230", 10)
    p.part("M-98 32 C-106 -50 -30 -110 46 -98 C106 -88 118 -20 94 42 C72 98 -10 112 -60 90 C-86 80 -96 60 -98 32 Z", c,
           inside=[(ell(-30, 60, 84, 56, -20), "#e2553a", 0.6)], dark=[ell(70, 70, 80, 70)],
           gloss=[(-40, -40, 14, 30, 50)])
    p.part(leaf(56, -110, 132, -120, 18), GREEN, line=0.8)


def _pomegranate(p, c):
    p.part(poly((-24, -78), (-34, -128), (-12, -104), (0, -134), (12, -104), (34, -128), (24, -78)), shade(c, 0.82))
    p.ball(0, 10, 98, c, line=1.0)


def _olive(p, c):
    p.line("M-90 -96 C-30 -90 30 -70 70 -40", "#7a5230", 9)
    p.part(leaf(-60, -92, -10, -150, 18), "#7f9a5a", line=0.8)
    p.part(leaf(10, -76, 96, -122, 18), "#7f9a5a", line=0.8)
    for x, y, r in ((-44, 30, -18), (52, 20, 22)):
        p.part(ell(x, y, 46, 64, r), c, dark=[ell(x + 26, y + 34, 44, 50, r)], gloss=[(x - 16, y - 24, 8, 18, r + 20)])


def _banana(p, c):
    one = "M-112 -44 C-72 56 40 86 112 28 L122 44 C40 124 -92 96 -130 -34 Z"
    for a in (20, 2, -16):
        p.part(one, c, dark=["M-104 0 C-40 96 70 96 122 44 L122 60 L-130 60 Z"], tf="rotate(%d -120 -40)" % a)
    p.part(rrect(-140, -58, -104, -24, 8), "#7a5230", tf="rotate(8 -120 -40)", line=0.8)


def _coconut(p, c):
    p.ball(0, 6, 102, c, line=1.0, shine=False)
    for d in ("M-70 -40 q30 30 20 90", "M-10 -80 q30 60 10 150", "M50 -64 q20 50 -4 120"):
        p.line(d, shade(c, 0.72), 5, edge=False)
    for x, y in ((-36, -36), (10, -50), (-8, -10)):
        p.part(ell(x, y, 12, 15), shade(c, 0.45), line=0)


def _almond(p, c):
    p.part("M0 -114 C62 -62 82 22 52 78 C30 112 -30 112 -52 78 C-82 22 -62 -62 0 -114 Z", c, dark=[ell(50, 50, 60, 100)])
    for d in ("M-20 -50 q-14 60 2 120", "M12 -70 q14 70 -2 150", "M-40 0 q-4 40 10 70"):
        p.line(d, shade(c, 0.74), 5, edge=False)


def _chestnut(p, c):
    p.part("M0 -98 C70 -84 112 -12 98 50 C88 96 -88 96 -98 50 C-112 -12 -70 -84 0 -98 Z", c,
           inside=[(ell(0, 84, 96, 34), "#e0c493")], dark=[ell(70, 30, 60, 90)], gloss=[(-44, -30, 12, 26, 30)])
    p.part(poly((-8, -94), (0, -124), (8, -94)), shade(c, 0.6), line=0.6)


def _pear(p, c):
    p.line("M0 -104 q2 -24 18 -36", "#7a5230", 10)
    p.part("M0 -112 C34 -112 44 -74 52 -34 C62 6 100 26 100 70 C100 112 56 128 0 128 C-56 128 -100 112 -100 70 "
           "C-100 26 -62 6 -52 -34 C-44 -74 -34 -112 0 -112 Z", c, dark=[ell(60, 80, 80, 90)],
           gloss=[(-36, 20, 13, 30, 12)])


def _starfruit(p, c):
    p.part(star(0, 0, 116, 62, 5), c, light=[star(0, 0, 60, 30, 5)])


def _cluster(p, c):
    for x, y in ((-50, -30), (40, -44), (-10, 40), (70, 36)):
        p.part(ell(x, y, 34, 50, 20), c, dark=[ell(x + 18, y + 26, 30, 40, 20)], gloss=[(x - 10, y - 18, 6, 14, 30)],
               line=0.8)


def _persimmon(p, c):
    p.ball(0, 10, 100, c, line=1.0)
    p.part([leaf(0, -84, 70 * math.cos(a), -84 + 34 * math.sin(a), 16) for a in (0.3, 1.2, 2.0, 2.9, 4.0, 5.4)],
           "#6f9a3a", line=0.7)


FRUITS = {"apple": _apple, "orange": _citrus, "mandarin": _citrus, "grapefruit": _citrus, "lime": _citrus,
          "lemon": _lemon, "plum": _stone, "apricot": _stone, "peach": lambda p, c: _stone(p, c, "#e8574a"),
          "cherry": _cherry, "fig": _fig, "mango": _mango, "pomegranate": _pomegranate, "olive": _olive,
          "banana": _banana, "coconut": _coconut, "almond": _almond, "pecan": _almond, "pistachio": _almond,
          "cashew": _almond, "chestnut": _chestnut, "walnut": _chestnut, "hazelnut": _chestnut, "avocado": _pear,
          "asian_pear": _pear, "guava": _pear, "starfruit": _starfruit, "date": _cluster, "tamarind": _cluster,
          "persimmon": _persimmon, "jackfruit": _coconut}


def fruit(p, family, c):
    """One fruit of a tree family about the origin."""
    FRUITS.get(family, _round)(p, c)


def fruit_pair(p, family, c):
    """An orchard's harvest as an ingredient: one fruit up front, another behind it."""
    if family in ("cherry", "banana", "olive", "date", "tamarind"):
        with p.at(256, 270, 1.75):
            fruit(p, family, c)
        return
    with p.at(350, 216, 1.05, 16):
        fruit(p, family, c)
    with p.at(214, 292, 1.5):
        fruit(p, family, c)


# ------------------------------------------------------------------ flowers (a head about the origin, ~100 across)


def flower_head(p, kind, c, heart="#f6c531"):
    if kind == "rose":
        p.part([circ(70 * math.cos(a), 70 * math.sin(a), 52) for a in (0.2, 1.45, 2.7, 3.95, 5.2)], shade(c, 0.86))
        p.part(circ(0, 0, 74), c, light=[ell(-20, -24, 40, 30, -20)])
        for d in ("M-40 4 C-40 -44 36 -50 42 -6", "M-18 14 C-22 -18 16 -24 22 0 C24 22 -4 26 -4 8"):
            p.line(d, shade(c, 0.62), 7, edge=False)
    elif kind == "tulip":
        p.part("M-78 -30 C-78 60 -40 104 0 104 C40 104 78 60 78 -30 L44 6 L0 -96 L-44 6 Z", c,
               dark=["M20 -60 L78 -30 C78 60 40 104 0 104 C30 60 34 0 20 -60 Z"], gloss=[(-40, 30, 10, 30, 8)])
    elif kind == "lily":
        p.part([leaf(0, 0, 112 * math.cos(a), 112 * math.sin(a), 30) for a in [math.pi / 3 * k + 0.5 for k in range(6)]],
               c, light=[circ(0, 0, 44)])
        for a in (0.9, 2.2, 3.6, 5.0):
            p.line("M0 0 L%.0f %.0f" % (46 * math.cos(a), 46 * math.sin(a)), "#d98a2a", 5, edge=False)
            p.part(circ(50 * math.cos(a), 50 * math.sin(a), 8), "#b5651d", line=0)
    elif kind == "iris":
        p.part([leaf(0, 10, x, y, 34) for x, y in ((-96, 70), (96, 70), (0, 118))], shade(c, 0.86),
               inside=[(ell(0, 60, 16, 40), heart)])
        p.part([leaf(0, 0, x, y, 30) for x, y in ((-64, -84), (64, -84), (0, -116))], c, light=[ell(0, -60, 18, 40)])
    elif kind == "sunflower":
        n = 16
        p.part([leaf(0, 0, 116 * math.cos(2 * math.pi * k / n), 116 * math.sin(2 * math.pi * k / n), 20)
                for k in range(n)], c, light=[circ(0, 0, 80)])
        p.part(circ(0, 0, 54), "#7a4a22", inside=[(circ(22 * math.cos(k * 1.3), 22 * math.sin(k * 1.3), 6), "#5a3414")
                                                    for k in range(5)] + [(circ(-14, -16, 20), "#96602e", 0.7)])
    elif kind == "daisy":
        n = 12
        p.part([ell(74 * math.cos(2 * math.pi * k / n), 74 * math.sin(2 * math.pi * k / n), 40, 17, 360.0 * k / n)
                for k in range(n)], c)
        p.ball(0, 0, 36, heart, line=0.8)
    else:
        p.part([circ(62 * math.cos(a), 62 * math.sin(a), 46) for a in (0.3, 1.56, 2.82, 4.07, 5.33)], c,
               light=[circ(-30, -36, 34)])
        p.ball(0, 0, 30, heart, line=0.7)


FLOWER_KINDS = {"sunflowers": "sunflower", "red_tulips": "tulip", "lilies": "lily", "iris": "iris",
                "orange_daisies": "daisy", "white_roses": "rose", "pink_roses": "rose", "daffodils": "lily",
                "purple_poppies": "round", "morning_glory": "round", "columbine": "round", "forget_me_nots": "round"}


def stem_flower(p, kind, c, heart, x, top, foot, lean=0.0, size=0.62, leaves=True):
    """A flower on its stem from (x, foot) up to its head at `top`."""
    hx = x + lean
    p.line("M%.0f %.0f Q%.0f %.0f %.0f %.0f" % (x, foot, x, (top + foot) / 2, hx, top), STEM, 13)
    if leaves:
        mid = (top + foot) / 2 + 30
        p.part(leaf(x, mid + 30, x - 70, mid - 30, 20), GREEN, line=0.8)
        p.part(leaf(x, mid, x + 70, mid - 56, 20), GREEN, line=0.8)
    with p.at(hx, top, size, lean * 0.2):
        flower_head(p, kind, c, heart)


def bloom(p, kind, c, heart, full):
    """A bloom garden's flower: one bloom, or a full bunch of three."""
    if not full:
        stem_flower(p, kind, c, heart, 256, 170, 470, 0, 1.25)
        return
    stem_flower(p, kind, c, heart, 236, 190, 470, -90, 0.86, False)
    stem_flower(p, kind, c, heart, 276, 190, 470, 90, 0.86, False)
    stem_flower(p, kind, c, heart, 256, 130, 470, 0, 1.0)


def bouquet(p, kind, c, heart="#f6c531", wrap="#f3e2c0"):
    """Cut flowers: three heads over a paper wrap tied with a ribbon."""
    for x, y, s in ((170, 170, 0.66), (342, 170, 0.66)):
        p.line("M256 380 L%d %d" % (x, y), STEM, 12)
    p.line("M256 380 L256 120", STEM, 12)
    p.part(leaf(240, 300, 120, 250, 24), GREEN, line=0.8)
    p.part(leaf(272, 300, 392, 250, 24), GREEN, line=0.8)
    p.part(poly((150, 250), (362, 250), (290, 470), (222, 470)), wrap, dark=[poly((256, 250), (362, 250), (290, 470), (256, 470))])
    for x, y, s in ((170, 170, 0.66), (342, 170, 0.66), (256, 122, 0.8)):
        with p.at(x, y, s):
            flower_head(p, kind, c, heart)
    p.part(rrect(214, 384, 298, 412, 10), TIE, line=0.8)
    p.part([leaf(256, 398, 196, 440, 14), leaf(256, 398, 316, 440, 14)], TIE, line=0.8)


# ------------------------------------------------------------------ crops, as their harvest


def _berry(p, c):
    body = ("M0 -132 C60 -172 164 -132 158 -38 C152 52 70 136 6 166 C-60 136 -146 52 -156 -38 "
            "C-162 -132 -60 -172 0 -132 Z")
    seeds = []
    for j, y in enumerate(range(-64, 140, 44)):
        half = 150 - (y + 64) * 0.62
        x = -half + (22 if j % 2 else 0) + 26
        while x < half - 16:
            seeds.append((ell(x, y, 6.5, 10, x * 0.14), "#ffe9a3"))
            x += 50
    p.part(body, c, inside=seeds, dark=["M158 -38 C152 52 70 136 6 166 C48 120 100 30 100 -104 C136 -110 162 -78 158 -38 Z"],
           light=[ell(-80, -64, 44, 62, 18)], gloss=[(-90, -74, 14, 30, 22)])
    p.part([leaf(0, -122, x, y, 17) for x, y in ((82, -104), (60, -64), (6, -50), (-52, -62), (-84, -102), (-52, -150),
                                                (50, -152))], GREEN, light=[ell(-36, -130, 40, 20, -20)])
    p.line("M0 -124 C-2 -150 6 -172 26 -186", STEM, 13)


def strawberries(p, c):
    with p.at(372, 214, 0.6, 24):
        _berry(p, c)
    with p.at(212, 308):
        _berry(p, c)


def _drupe(p, c):
    rows = ((-64, (-48, 0, 48)), (-22, (-72, -24, 24, 72)), (22, (-58, -10, 38)), (62, (-36, 12)), (98, (-6,)))
    balls = [circ(x, y, 30) for y, xs in rows for x in xs]
    p.part(balls, c, light=[circ(x - 8, y - 8, 9) for y, xs in rows for x in xs], dark=[ell(60, 60, 70, 110)])
    p.part([leaf(0, -84, 60 * math.cos(a), -84 + 30 * math.sin(a) - 8, 13) for a in (0.2, 1.0, 2.1, 3.0, 4.2, 5.3)],
           GREEN, line=0.7)
    p.line("M0 -90 q4 -24 20 -34", STEM, 10)


def drupes(p, c):
    with p.at(350, 230, 1.0, 22):
        _drupe(p, c)
    with p.at(200, 290, 1.45, -8):
        _drupe(p, c)
    p.part(leaf(300, 360, 430, 420, 30), GREEN, light=[leaf(310, 366, 410, 410, 8)], line=0.8)


def trio(p, c, crown=False, leafy=True):
    """Three round berries (blueberries with their little crowns)."""
    if leafy:
        p.part(leaf(256, 180, 130, 110, 34), GREEN, line=0.8)
        p.part(leaf(256, 180, 390, 110, 34), GREEN, light=[leaf(266, 176, 370, 120, 9)], line=0.8)
    for x, y, r in ((330, 250, 78), (180, 262, 84), (262, 356, 92)):
        p.ball(x, y, r, c, line=1.0)
        if crown:
            p.part(star(x + r * 0.2, y - r * 0.3, r * 0.3, r * 0.14, 5), shade(c, 0.6), line=0)


def bunch(p, c):
    """Grapes: a bunch narrowing to its tip, on its stalk with a leaf."""
    p.line("M256 150 q-4 -40 20 -64", "#7a5230", 13)
    p.part(leaf(262, 130, 400, 96, 44), GREEN, light=[leaf(272, 128, 380, 104, 10)], line=0.9)
    for row, n in enumerate((4, 3, 4, 3, 2, 1)):
        for k in range(n):
            x = 256 + (k - (n - 1) / 2) * 70
            p.ball(x, 176 + row * 56, 42, c)


def beans(p, c):
    """Coffee: roasted beans."""
    for x, y, r, s in ((340, 200, 30, 0.85), (176, 250, -24, 1.0), (300, 350, 12, 1.1)):
        with p.at(x, y, s, r):
            p.part(ell(0, 0, 70, 96), c, dark=[ell(40, 40, 60, 90)], gloss=[(-34, -44, 9, 22, 20)])
            p.line("M0 -84 C-30 -30 30 30 0 84", shade(c, 0.55), 9, edge=False)


def seed_packet(p, c):
    p.part(rrect(140, 96, 372, 430, 16), "#f6e7c1", inside=[(rrect(120, 80, 392, 150), "#e2cf9c"),
                                                              (rrect(120, 350, 392, 440), c)],
           dark=[rrect(330, 80, 392, 440)])
    p.line("M256 320 L256 230", STEM, 12)
    p.part(leaf(256, 250, 186, 186, 26), GREEN, line=0.8)
    p.part(leaf(256, 240, 330, 172, 26), GREEN, light=[leaf(262, 236, 316, 184, 8)], line=0.8)
    for x, y, r in ((170, 456, 20), (230, 470, -10), (300, 462, 30), (352, 452, 0)):
        p.part(ell(x, y, 16, 10, r), "#8a5a2a", line=0.6)


def sheaf(p, c, tie=TIE, heavy=1.0):
    """Wheat and its like: three ears fanned from one tie."""
    for a in (-24, 24, 0):
        with p.at(256, 470, 1.0, a):
            p.line("M0 0 L0 -250", shade(c, 0.84), 11)
            grains = [ell(s * 20 * heavy, -250 - k * 30, 14 * heavy, 26, s * 24) for k in range(5) for s in (-1, 1)]
            grains.append(ell(0, -400, 14 * heavy, 28))
            for k in range(5):
                for s in (-1, 1):
                    p.line("M%d %d l%d -44" % (s * 30, -262 - k * 30, s * 22), shade(c, 0.78), 4, edge=False)
            p.part(grains, c, light=[ell(-20 * heavy, -250 - k * 30, 5, 14, -24) for k in range(5)], line=0.8)
    p.part(rrect(222, 372, 290, 404, 10), tie, line=0.8)


def pods(p, c, peas=None):
    """Bean pods; `peas`: open, showing a row of peas."""
    for x, y, r, s in ((300, 200, -28, 0.9), (220, 300, 12, 1.1)):
        with p.at(x, y, s, r):
            p.part("M-150 0 C-120 -52 120 -52 150 0 C120 52 -120 52 -150 0 Z", c,
                   light=[ell(x2, -6, 34, 26) for x2 in (-80, -6, 70)] if not peas else (),
                   dark=["M-150 0 C-120 52 120 52 150 0 C120 24 -120 24 -150 0 Z"])
            if peas:
                p.part("M-124 0 C-100 -30 100 -30 124 0 C100 30 -100 30 -124 0 Z", shade(c, 0.6), line=0)
                for x2 in (-78, -26, 26, 78):
                    p.ball(x2, 0, 25, peas, line=0.6)
            p.line("M-150 0 q-22 -10 -30 -30", STEM, 9)


def peanuts(p, c):
    for x, y, r, s in ((316, 210, 30, 0.9), (206, 300, -20, 1.1)):
        with p.at(x, y, s, r):
            p.part([circ(-52, 0, 62), circ(54, 0, 56), ell(0, 0, 50, 40)], c, dark=[ell(20, 50, 130, 40)],
                   light=[ell(-60, -30, 30, 16, -20)])
            for d in ("M-90 -20 q40 20 0 50", "M-50 -50 q40 50 0 100", "M-10 -30 q20 30 0 60", "M40 -44 q36 44 0 88"):
                p.line(d, shade(c, 0.72), 4, edge=False)
    p.part(ell(352, 372, 42, 28, -20), "#b5532e", gloss=[(340, 362, 8, 5, -20)], line=0.8)


def gourd(p, c, lobes=5, stem="#6f8f3c", vine=True):
    """A pumpkin and its ribbed kin."""
    p.part("M240 150 C236 110 262 90 292 100 L296 124 C278 126 274 140 278 158 Z", stem, line=0.8)
    span = 150.0
    ds = [ell(256 + (k - (lobes - 1) / 2) * (span * 2 / lobes), 290, span * 1.5 / lobes, 124 - abs(k - (lobes - 1) / 2) * 6)
          for k in range(lobes)]
    p.part(ds, c, dark=[ell(400, 380, 110, 120)], gloss=[(176, 240, 13, 34, 14)])
    for k in range(1, lobes):
        x = 256 + (k - lobes / 2) * (span * 2 / lobes)
        bend = (x - 256) * 0.25
        p.line("M%.0f 176 Q%.0f 290 %.0f 404" % (x, x + bend, x), shade(c, 0.72), 6, edge=False)
    if vine:
        p.line("M290 108 C340 80 372 110 350 136 C336 152 318 138 330 126", stem, 8)


def butternut(p, c):
    with p.at(256, 256, 1.0, 28):
        p.part("M-20 -200 C30 -200 44 -150 44 -90 C44 -40 110 0 110 80 C110 150 60 190 0 190 C-60 190 -110 150 -110 80 "
               "C-110 0 -44 -40 -44 -90 C-44 -150 -50 -200 -20 -200 Z", c, dark=[ell(80, 60, 80, 220)],
               gloss=[(-44, 60, 14, 50, 0)])
        p.part(rrect(-34, -234, 14, -194, 10), "#8a6a3a", line=0.8)


def long_gourd(p, c):
    """Zucchini and cucumbers."""
    for x, y, r, s in ((300, 220, -30, 0.92), (220, 310, -18, 1.08)):
        with p.at(x, y, s, r):
            p.part(rrect(-170, -44, 170, 44, 44), c, inside=[(circ(x2, y2, 5), tint(c, 0.3)) for x2, y2 in (
                (-110, -10), (-60, 14), (-10, -16), (50, 10), (100, -12))], dark=[rrect(-180, 10, 180, 60)],
                   gloss=[(-70, -22, 60, 7, 0)])
            p.part(rrect(160, -16, 196, 16, 8), "#8a9a4a", line=0.8)


def watermelon(p, c):
    p.part(ell(210, 250, 150, 170, -30), "#4f9a3f",
           inside=[("M%d 40 q-70 200 0 420 l26 0 q-70 -220 0 -420 Z" % x, "#2f6e2f") for x in (90, 160, 230, 300)],
           dark=[ell(300, 340, 120, 160, -30)], gloss=[(140, 170, 14, 40, -30)])
    p.part("M150 300 L470 300 C470 400 400 468 310 468 C220 468 150 400 150 300 Z", "#3f8a3a",
           inside=[("M172 300 L448 300 C448 388 388 446 310 446 C232 446 172 388 172 300 Z", "#f3f0d8"),
                   ("M188 300 L432 300 C432 378 380 430 310 430 C240 430 188 378 188 300 Z", c)])
    for x, y in ((250, 340), (310, 370), (370, 340), (280, 396), (344, 400)):
        p.part(ell(x, y, 7, 11, (x - 310) * 0.3), "#2b201d", line=0)


def leafy(p, c, tie=TIE):
    """Spinach and its like: a tied bunch of leaves."""
    for a, n in ((-50, 150), (50, 150), (-25, 200), (25, 200), (0, 230)):
        with p.at(256, 440, 1.0, a):
            p.line("M0 0 L0 %d" % -(n - 60), tint(c, 0.35), 12)
            p.part(leaf(0, -70, 0, -n - 70, 58), c, dark=[leaf(20, -70, 30, -n - 60, 30)], line=0.9)
            p.line("M0 -90 L0 %d" % -(n + 20), tint(c, 0.35), 5, edge=False)
    p.part(rrect(220, 384, 292, 416, 10), tie, line=0.8)


def head(p, c):
    """Cabbage and its like: a round head in its outer leaves."""
    p.part([leaf(256, 420, x, y, 70) for x, y in ((90, 250), (422, 250), (150, 140), (362, 140))], shade(c, 0.8))
    p.ball(256, 280, 140, c, line=1.0, shine=False)
    for d in ("M256 150 C200 220 200 340 256 410", "M256 150 C320 220 316 340 256 410", "M170 200 q90 30 170 0"):
        p.line(d, tint(c, 0.4), 6, edge=False)


def carrots(p, c, tops=GREEN):
    for a in (-30, 30, 0):
        with p.at(256, 180, 1.0, a):
            p.part([leaf(0, 0, x, -150, 20) for x in (-50, 0, 50)], tops, line=0.8)
            p.part("M-40 0 C-14 -20 14 -20 40 0 C36 110 16 220 0 270 C-16 220 -36 110 -40 0 Z", c,
                   dark=["M10 -20 L40 0 C36 110 16 220 0 270 Z"], gloss=[(-16, 60, 6, 40, 0)])
            for y in (50, 110, 170):
                p.line("M-26 %d q14 6 24 0" % y, shade(c, 0.74), 4, edge=False)


def potatoes(p, c):
    for x, y, r, s in ((330, 220, 20, 0.8), (190, 250, -16, 1.0), (280, 350, 8, 1.1)):
        with p.at(x, y, s, r):
            p.part("M-100 0 C-104 -60 -40 -84 20 -74 C80 -66 110 -30 104 14 C98 62 40 82 -20 76 C-70 72 -98 44 -100 0 Z",
                   c, inside=[(ell(x2, y2, 9, 5, 20), shade(c, 0.66)) for x2, y2 in ((-50, -20), (10, -40), (50, 10),
                                                                                      (-10, 30))],
                   dark=[ell(40, 60, 110, 50)], light=[ell(-40, -44, 40, 16, -10)])


def onions(p, c):
    for x, y, s in ((340, 250, 0.8), (210, 290, 1.1)):
        with p.at(x, y, s):
            p.part([leaf(0, -100, dx, -220, 14) for dx in (-30, 0, 30)], "#8fae4a", line=0.8)
            p.part("M0 -130 C20 -90 120 -60 120 20 C120 90 60 120 0 120 C-60 120 -120 90 -120 20 C-120 -60 -20 -90 0 -130 Z",
                   c, dark=[ell(70, 50, 80, 110)], gloss=[(-50, 0, 12, 34, 14)])
            for d in ("M0 -110 C-50 -40 -50 60 0 116", "M0 -110 C50 -40 50 60 0 116"):
                p.line(d, shade(c, 0.76), 5, edge=False)
            p.line("M-14 122 l-6 22 M0 122 l0 26 M14 122 l6 22", "#e8dcc0", 4, edge=False)


def round_veg(p, c, calyx=GREEN):
    """Tomatoes: two, each under its green star."""
    for x, y, s in ((352, 230, 0.78), (214, 290, 1.15)):
        with p.at(x, y, s):
            p.ball(0, 8, 118, c, line=1.0)
            p.part([leaf(0, -96, 70 * math.cos(a), -96 + 40 * math.sin(a), 15) for a in (0.2, 1.1, 2.0, 2.9, 4.2, 5.3)],
                   calyx, line=0.7)
            p.line("M0 -100 q2 -24 16 -32", STEM, 11)


def eggplant(p, c):
    with p.at(256, 266, 1.0, 34):
        p.part("M0 -150 C50 -150 60 -90 70 -30 C84 30 120 70 110 140 C100 200 50 226 0 226 C-50 226 -100 200 -110 140 "
               "C-120 70 -84 30 -70 -30 C-60 -90 -50 -150 0 -150 Z", c, dark=[ell(90, 80, 80, 240)],
               gloss=[(-56, 70, 14, 60, 4)])
        p.part([leaf(0, -160, x, y, 22) for x, y in ((-70, -86), (0, -66), (70, -86))] + [circ(0, -160, 36)], GREEN,
               line=0.9)
        p.part(rrect(-16, -236, 16, -180, 10), "#6f8f3c", line=0.8)


def bell_pepper(p, c):
    p.part("M236 130 C236 96 262 84 286 96 L286 120 C272 122 270 134 272 150 Z", "#5f8f3c", line=0.8)
    p.part([ell(170, 290, 76, 140), ell(256, 300, 80, 150), ell(342, 290, 76, 140)], c, dark=[ell(400, 380, 100, 150)],
           gloss=[(150, 230, 13, 44, 6)])
    for x in (212, 300):
        p.line("M%d 180 q-8 110 0 240" % x, shade(c, 0.72), 6, edge=False)


def chili(p, c):
    for x, y, r, s in ((290, 230, 150, 0.9), (236, 300, 20, 1.1)):
        with p.at(x, y, s, r):
            p.part("M-150 -40 C-60 -84 60 -70 150 30 C60 10 -50 6 -130 30 C-166 32 -176 -24 -150 -40 Z", c,
                   dark=["M-130 30 C-50 6 60 10 150 30 C60 -20 -50 -20 -150 6 Z"], gloss=[(-70, -40, 44, 7, -6)])
            p.part("M-150 -44 C-180 -40 -182 20 -134 32 L-190 20 L-196 -24 Z", "#5f8f3c", line=0.8)
            p.line("M-186 -4 q-26 -6 -36 -28", "#5f8f3c", 10)


def corn(p, c):
    with p.at(256, 256, 1.0, 26):
        p.part("M0 -210 C56 -190 70 -60 70 40 C70 120 40 180 0 196 C-40 180 -70 120 -70 40 C-70 -60 -56 -190 0 -210 Z", c,
               dark=[ell(60, 0, 40, 230)], gloss=[(-34, -90, 9, 50, 0)])
        for x in (-40, -14, 14, 40):
            p.line("M%d -160 L%d 150" % (x, x), shade(c, 0.78), 4, edge=False)
        for y in range(-150, 160, 34):
            p.line("M-62 %d q62 14 124 0" % y, shade(c, 0.78), 4, edge=False)
        p.part(leaf(0, 216, -150, -80, 46), "#7fb24a", dark=[leaf(-10, 200, -130, -60, 16)])
        p.part(leaf(0, 216, 150, -80, 46), "#7fb24a", dark=[leaf(10, 200, 130, -60, 16)])
        p.part(leaf(0, 230, 0, 60, 60), "#93c35a", line=0.9)


def canes(p, c):
    """Sugarcane and bamboo: jointed stalks with their leaves."""
    for x, a in ((176, -14), (336, 14), (256, 0)):
        with p.at(x, 460, 1.0, a):
            p.part([leaf(0, -330, dx, -440, 16) for dx in (-70, 70)], GREEN, line=0.8)
            p.part(rrect(-30, -350, 30, 0, 14), c, inside=[(rrect(-40, y, 40, y + 12), shade(c, 0.66)) for y in (-270, -180, -90)],
                   dark=[rrect(6, -360, 40, 10)], gloss=[(-14, -310, 5, 26, 0)])


def spikes(p, c, tie=TIE):
    """Lavender and its like: stems of small flowers, tied."""
    for a in (-22, 22, 0):
        with p.at(256, 470, 1.0, a):
            p.line("M0 0 L0 -250", STEM, 10)
            p.part(leaf(0, -150, -60, -230, 12), GREEN, line=0.7)
            p.part([circ(s * 16, -250 - k * 26, 20 - k * 1.2) for k in range(6) for s in (-1, 1)] + [circ(0, -410, 16)], c,
                   light=[circ(-18, -250 - k * 26, 7) for k in range(6)], line=0.8)
    p.part(rrect(224, 384, 288, 414, 10), tie, line=0.8)


def spears(p, c):
    """Asparagus: a tied bundle of spears."""
    for x, h in ((176, 300), (336, 300), (216, 340), (296, 340), (256, 370)):
        p.part("M%d 460 L%d %d C%d %d %d %d %d %d L%d 460 Z" % (x - 22, x - 22, 460 - h + 40, x - 22, 460 - h, x + 22,
                                                             460 - h, x + 22, 460 - h + 40, x + 22), c,
               dark=[rrect(x + 4, 100, x + 30, 470)])
        for y in (460 - h + 50, 460 - h + 100):
            p.part(poly((x - 12, y), (x, y - 24), (x + 12, y)), shade(c, 0.74), line=0)
    p.part(rrect(140, 360, 372, 396, 10), "#b98ad0", line=0.8)


def cotton(p, c):
    p.line("M256 470 L256 300 M256 380 L170 280 M256 350 L346 250", "#7a5230", 12)
    for x, y, s in ((170, 240, 0.9), (346, 210, 0.9), (256, 190, 1.15)):
        with p.at(x, y, s):
            p.part(star(0, 30, 96, 40, 5, 90), "#8a5a34", line=0.8)
            p.part([circ(-44, -20, 46), circ(44, -20, 46), circ(0, -56, 46), circ(-26, 30, 44), circ(26, 30, 44)], c,
                   dark=[ell(40, 50, 70, 50)], light=[circ(-30, -44, 22)])


def pineapple(p, c):
    p.part([leaf(256, 220, x, y, 26) for x, y in ((150, 110), (362, 110), (196, 50), (316, 50), (256, 20))], GREEN,
           light=[leaf(256, 200, 256, 50, 8)])
    hatch = [("M%d 170 l200 330" % (56 + k * 60), shade(c, 0.7), 1, 5) for k in range(-5, 6)]
    hatch += [("M%d 170 l-200 330" % (456 + k * 60), shade(c, 0.7), 1, 5) for k in range(-5, 6)]
    p.part(ell(256, 330, 116, 150), c, inside=hatch, dark=[ell(340, 380, 90, 150)], gloss=[(196, 250, 12, 34, 14)])


def broccoli(p, c):
    p.part("M216 300 L296 300 L286 460 L226 460 Z", tint(c, 0.35), dark=[rrect(262, 290, 300, 470)])
    p.part([circ(256, 170, 80), circ(160, 220, 66), circ(352, 220, 66), circ(200, 280, 56), circ(312, 280, 56),
            circ(206, 130, 56), circ(306, 130, 56)], c, dark=[ell(330, 300, 120, 70)],
           light=[circ(200, 130, 30), circ(150, 210, 22), circ(270, 160, 22)])


def sunflower(p, c):
    stem_flower(p, "sunflower", c, "#7a4a22", 256, 200, 480, 0, 1.5)


def flowers(p, kind, c, heart="#f6c531"):
    """A field flower's harvest: three stems."""
    stem_flower(p, kind, c, heart, 226, 210, 470, -80, 0.72, False)
    stem_flower(p, kind, c, heart, 286, 210, 470, 80, 0.72, False)
    stem_flower(p, kind, c, heart, 256, 140, 470, 0, 0.86)


CROPS = {
    "strawberries": strawberries, "starter_seeds": seed_packet, "raspberries": drupes, "blackberries": drupes,
    "blueberries": lambda p, c: trio(p, c, True), "cranberries": trio, "elderberries": bunch, "grapes": bunch,
    "white_grapes": bunch, "coffee": beans, "soybeans": pods, "chickpea": lambda p, c: pods(p, c, tint(c, 0.3)),
    "peas": lambda p, c: pods(p, "#5f9a3a", c), "purple_pod_peas": lambda p, c: pods(p, c, "#8fbf4a"),
    "peanuts": peanuts, "potatoes": potatoes, "onions": onions, "ginger": potatoes, "squash": butternut,
    "acorn_squash": lambda p, c: gourd(p, c, 7), "zucchini": long_gourd, "cucumber": long_gourd,
    "watermelon": watermelon, "yellow_melon": lambda p, c: gourd(p, c, 3, vine=False),
    "square_melon": lambda p, c: gourd(p, c, 3, vine=False), "eggplant": eggplant, "bell_peppers": bell_pepper,
    "peppers": chili, "ghost_chili": chili, "corn": corn, "posole_corn": corn, "pineapples": pineapple,
    "asparagus": spears, "cabbage": head, "broccoli": broccoli, "rhubarb": canes, "artichokes": head, "sunflowers": sunflower,
}
SHAPES = {"berry": trio, "grain": sheaf, "stalk": canes, "spike": spikes, "root": carrots, "fruit": round_veg,
          "gourd": gourd, "leafy": leafy, "fluff": cotton}


def crop(p, it):
    c = it.get("color", GREEN)
    if it["id"] in CROPS:
        CROPS[it["id"]](p, c)
    elif it.get("shape") == "flower":
        flowers(p, FLOWER_KINDS.get(it["id"], "round"), c)
    else:
        SHAPES.get(it.get("shape"), trio)(p, c)


# ------------------------------------------------------------------ trees

LOBES = {
    "round": ((256, 190, 118), (160, 226, 82), (352, 226, 82), (200, 124, 78), (312, 124, 78), (256, 262, 92)),
    "dense": ((256, 196, 128), (166, 214, 72), (346, 214, 72), (256, 118, 86), (204, 272, 74), (308, 272, 74)),
    "oval": ((256, 180, 104), (256, 84, 76), (184, 214, 74), (328, 214, 74), (256, 268, 86), (206, 128, 64),
             (306, 128, 64)),
    "spreading": ((256, 200, 98), (140, 216, 76), (372, 216, 76), (196, 150, 74), (316, 150, 74), (256, 250, 84),
                  (86, 240, 50), (426, 240, 50)),
}
SPOTS = ((178, 196), (252, 150), (328, 198), (228, 254), (304, 266))
VARIETIES = {"galaxy": ("#3d3f96", ("#6a4fc0", "#2a2c70")), "rainbow": ("#58b84a", ("#f2c230", "#e8574a", "#4a9ad9")),
             "golden": ("#e9b930", ("#f6d766", "#cf9a1c")), "sunset": ("#f08a4a", ("#f6b84a", "#e8607a")),
             "cotton_candy": ("#f7b3d2", ("#a9d4f5", "#fbd0e4"))}


def leaf_tone(c):
    return mix(c, LEAF_TINT[0], LEAF_TINT[1])


def _trunk(p):
    p.part(ell(256, 456, 112, 22), "#74ba48", line=0.7)
    p.part("M226 290 C230 352 218 410 184 454 L328 454 C294 410 282 352 286 290 Z", BARK,
           dark=["M262 290 L286 290 C282 352 294 410 328 454 L276 454 C262 410 258 350 262 290 Z"],
           light=[ell(226, 380, 12, 60, 8)])


def crown_tree(p, form, leaf_c, fruit_c=None, family="", patches=()):
    """A leafy tree: its crown a few round masses drawn as one, fruit showing in it."""
    lobes = LOBES.get(form, LOBES["round"])
    _trunk(p)
    inside = [(ell(190, 112, 60, 40, -18), tint(leaf_c, 0.2)), (ell(318, 118, 48, 30, 14), tint(leaf_c, 0.14)),
              (ell(150, 214, 44, 30, -24), tint(leaf_c, 0.12))]
    for k, col in enumerate(patches):
        x, y, r = lobes[(k * 2 + 1) % len(lobes)]
        inside.append((circ(x, y, r * 0.9), col, 0.85))
    p.part([circ(x, y, r) for x, y, r in lobes], leaf_c, inside=inside, dark=[ell(280, 348, 200, 74), ell(440, 250, 60, 120)],
           light=[ell(190, 118, 96, 60, -20)])
    for d in ("M124 250 q22 24 50 8", "M300 96 q22 20 46 4", "M330 286 q24 18 50 -2", "M196 300 q20 16 42 2"):
        p.line(d, shade(leaf_c, 0.74), 5, edge=False)
    if fruit_c is None:
        return
    if not far(fruit_c, leaf_c):
        fruit_c = tint(fruit_c, 0.45) if sum(rgb(leaf_c)) < 400 else shade(fruit_c, 0.6)
    for x, y in SPOTS:
        if family == "cherry":
            p.line("M%d %d l10 -26 l12 26" % (x - 10, y), "#6b4a2a", 4, edge=False)
            p.ball(x - 12, y + 6, 15, fruit_c, line=0.5)
            p.ball(x + 14, y + 6, 15, fruit_c, line=0.5)
        else:
            p.line("M%d %d q4 -12 12 -16" % (x, y - 20), "#6b4a2a", 4, edge=False)
            p.ball(x, y, 25, fruit_c, line=0.6)


def palm(p, leaf_c, fruit_c, family="coconut"):
    p.part(ell(262, 458, 100, 20), "#74ba48", line=0.7)
    p.part("M232 456 C226 360 240 270 264 196 L300 204 C284 280 278 360 292 456 Z", "#b08a56",
           inside=[(rrect(200, y, 330, y + 9), "#8a6a3e") for y in (250, 300, 350, 400)],
           dark=["M270 196 L300 204 C284 280 278 360 292 456 L270 456 Z"])
    for x, y in ((96, 196), (430, 190), (120, 96), (410, 84), (60, 280), (470, 280), (256, 50)):
        p.part(leaf(282, 196, x, y, 30), leaf_c, light=[leaf(282, 196, x, y, 7)], line=0.9)
    spots = ((258, 214), (304, 218), (280, 246)) if family != "date" else ((250, 230), (310, 232), (280, 262), (280, 216))
    for x, y in spots:
        p.ball(x, y, 26 if family != "date" else 18, fruit_c, line=0.6)


def banana_plant(p, leaf_c, fruit_c):
    p.part(ell(256, 458, 100, 20), "#74ba48", line=0.7)
    p.part("M226 456 C230 380 236 300 244 230 L276 230 C282 300 288 380 292 456 Z", "#9ab45a",
           dark=["M262 230 L276 230 C282 300 288 380 292 456 L268 456 Z"])
    for x, y, w in ((80, 220, 44), (440, 210, 44), (130, 70, 48), (390, 60, 48), (256, 20, 50)):
        p.part(leaf(258, 250, x, y, w), leaf_c, dark=[leaf(262, 250, x + 10, y + 10, w * 0.4)], line=0.9)
        p.line("M258 250 L%d %d" % ((x + 258) // 2, (y + 250) // 2), tint(leaf_c, 0.4), 5, edge=False)
    with p.at(330, 318, 0.42, 60):
        _banana(p, fruit_c)


def weeping(p, leaf_c):
    _trunk(p)
    strands = [rrect(x - 22, 200, x + 22, 200 + h, 22) for x, h in ((100, 190), (150, 230), (206, 170), (306, 170),
                                                                   (362, 230), (412, 190))]
    p.part([circ(256, 180, 130), circ(150, 210, 90), circ(362, 210, 90)] + strands, leaf_c,
           inside=[(ell(200, 110, 70, 40, -16), tint(leaf_c, 0.2))], dark=[ell(420, 300, 80, 200)],
           light=[ell(190, 120, 96, 56, -20)])
    for x in (126, 178, 334, 388):
        p.line("M%d 250 l0 110" % x, shade(leaf_c, 0.74), 5, edge=False)


def pine(p, leaf_c):
    p.part(ell(256, 458, 100, 20), "#74ba48", line=0.7)
    p.part(rrect(232, 380, 280, 456, 6), BARK, dark=[rrect(260, 370, 290, 460)])
    for k, (y, w, h) in enumerate(((270, 170, 150), (180, 136, 140), (96, 100, 130))):
        c = tint(leaf_c, 0.08 * k)
        d = "M256 %d L%d %d q-%d 26 -%d 0 q-%d 26 -%d 0 q-%d 26 -%d 0 q-%d 26 -%d 0 Z" % (
            y - h + 40, 256 + w, y + 130, w // 4, w // 2, w // 4, w // 2, w // 4, w // 2, w // 4, w // 2)
        p.part(d, c, dark=[poly((256, y - h + 40), (256 + w, y + 130), (256 + w * 0.3, y + 150))],
               light=[poly((256, y - h + 60), (256 - w * 0.6, y + 110), (256 - w * 0.3, y + 110))])


def tree(p, family, fruit_c, shape, variety=None):
    form = shape.get("form", "round")
    leaf_c = leaf_tone(shape.get("leaf", "#5cbf3a"))
    patches = ()
    if variety in VARIETIES:
        leaf_c, patches = VARIETIES[variety]
    if form == "palm":
        palm(p, leaf_c, fruit_c, family)
    elif form == "banana":
        banana_plant(p, leaf_c, fruit_c)
    elif form == "weeping":
        weeping(p, leaf_c)
    else:
        crown_tree(p, "round" if form == "bushy" else form, leaf_c, fruit_c, family, patches)
        if variety == "galaxy":
            for x, y in ((200, 110), (330, 150), (150, 230), (290, 220)):
                p.part(star(x, y, 13, 5, 4), "#ffe9a8", line=0)
