"""The castle's set (data/catalog/decorations.json, the Royal family; scripts/world3d/royal_decor.gd draws them on the
farm): each sticker in the castle's honey stone, crimson cloth and a line of gold, with a small crown."""
from .kit import circ, ell, poly, rrect, shade, tint

HONEY = "#d8c598"
CRIMSON = "#a81e36"
GOLD = "#f0bb3c"
ROOF = "#b4452f"
PEARL = "#fff6dc"
LEAF = "#3c8a2e"
DARK_WOOD = "#8a5a34"
WATER = "#6cc3e0"


def crown(p, x, y, w):
    """A small crown standing on (x, y), `w` half as wide."""
    p.part("M%d %d L%d %d L%d %d L%d %d L%d %d L%d %d L%d %d Z" % (x - w, y, x - w, y - w * 0.75, x - w * 0.5, y - w * 0.3, x,
           y - w, x + w * 0.5, y - w * 0.3, x + w, y - w * 0.75, x + w, y), GOLD, line=0.8)
    for dx, up in ((-w, 0.75), (0, 1.0), (w, 0.75)):
        p.ball(x + dx, y - w * up - w * 0.12, max(4, w * 0.17), PEARL, line=0.5, shine=False)
    p.part(rrect(x - w, y - w * 0.12, x + w, y + w * 0.22, 3), GOLD, inside=[(circ(x, y + w * 0.05, w * 0.1), CRIMSON)], line=0.7)


def _courses(x0, y0, x1, y1, rows, c):
    """The joints of a coursed wall, as a part's inside lines."""
    out = []
    h = (y1 - y0) / rows
    for r in range(1, rows):
        out.append(("M%d %d L%d %d" % (x0, y0 + r * h, x1, y0 + r * h), shade(c, 0.72), 1, 4))
    for r in range(rows):
        step = (x1 - x0) / 3.0
        for k in range(1, 3 + r % 2):
            x = x0 + k * step - (step / 2 if r % 2 else 0)
            out.append(("M%d %d L%d %d" % (x, y0 + r * h, x, y0 + (r + 1) * h), shade(c, 0.72), 1, 4))
    return out


def banner_post(p, c):
    p.part(rrect(196, 420, 316, 464, 6), shade(HONEY, 0.8))
    p.part(rrect(212, 372, 300, 424, 4), HONEY, inside=_courses(212, 372, 300, 424, 2, HONEY))
    p.part(rrect(248, 70, 264, 376, 5), DARK_WOOD)
    p.part(rrect(170, 96, 342, 110, 6), GOLD, line=0.7)
    p.part("M186 110 L326 110 L326 330 L256 290 L186 330 Z", CRIMSON, inside=[(rrect(186, 140, 326, 156), GOLD), (rrect(186, 250, 326, 264), GOLD)],
           dark=[poly((296, 110), (326, 110), (326, 330), (296, 314))])
    crown(p, 256, 226, 30)
    p.ball(256, 62, 20, GOLD, line=0.7)


def castle_wall(p, c):
    p.part(rrect(40, 420, 472, 462, 6), shade(HONEY, 0.78))
    p.part(rrect(56, 200, 456, 424, 4), HONEY, inside=_courses(56, 200, 456, 424, 4, HONEY), dark=[rrect(400, 200, 460, 424)])
    for x in (56, 196, 336):
        p.part(rrect(x, 130, x + 120, 206, 4), tint(HONEY, 0.12), line=0.9)
    p.part("M206 226 L306 226 L306 380 L256 350 L206 380 Z", CRIMSON, inside=[(rrect(206, 246, 306, 258), GOLD)])
    crown(p, 256, 322, 22)
    for x in (120, 392):
        p.part(rrect(x - 8, 260, x + 8, 350, 6), "#4a3d33", line=0.6)


def wall_tower(p, c):
    p.part(ell(256, 440, 150, 30), shade(HONEY, 0.78))
    p.part(rrect(146, 210, 366, 440, 10), HONEY, inside=_courses(146, 210, 366, 440, 4, HONEY), dark=[rrect(316, 210, 370, 440)])
    for x in (132, 222, 312):
        p.part(rrect(x, 170, x + 68, 222, 4), tint(HONEY, 0.12), line=0.9)
    p.part(poly((120, 178), (392, 178), (256, 30)), ROOF, dark=[poly((300, 178), (392, 178), (256, 30))])
    p.ball(256, 30, 14, GOLD, line=0.7)
    p.part(rrect(246, 280, 266, 370, 8), "#4a3d33", line=0.6)


def throne(p, c):
    p.part(rrect(60, 410, 452, 464, 8), shade(HONEY, 0.8), inside=_courses(60, 410, 452, 464, 1, shade(HONEY, 0.8)))
    p.part(rrect(110, 364, 402, 414, 6), HONEY, inside=_courses(110, 364, 402, 414, 1, HONEY))
    p.part("M170 370 L170 150 C170 60 342 60 342 150 L342 370 Z", "#efe2c4", dark=[rrect(306, 120, 346, 370)])
    p.part("M196 300 L196 160 C196 100 316 100 316 160 L316 300 Z", CRIMSON, light=[ell(226, 170, 10, 40)])
    p.part(rrect(160, 290, 352, 340, 14), CRIMSON, dark=[rrect(160, 322, 352, 342)])
    for x in (140, 336):
        p.part(rrect(x, 250, x + 36, 372, 8), "#efe2c4")
        p.ball(x + 18, 244, 20, GOLD, line=0.7)
    p.part(rrect(206, 414, 306, 466, 2), CRIMSON, line=0.6)
    crown(p, 256, 84, 34)


def carriage(p, c):
    for x, r in ((150, 84), (378, 62)):
        y = 462 - r
        p.part(circ(x, y, r), shade(CRIMSON, 0.6), inside=[(circ(x, y, r * 0.78), "#f4ecd8")], line=0.9)
        for k in range(8):
            import math
            a = math.pi * k / 4.0
            p.line("M%d %d L%d %d" % (x, y, x + math.cos(a) * r * 0.74, y + math.sin(a) * r * 0.74), GOLD, 7, edge=False)
        p.ball(x, y, r * 0.2, GOLD, line=0.6, shine=False)
    p.part("M96 250 C96 210 116 196 150 196 L350 196 C384 196 404 210 404 250 C404 330 350 372 250 372 C150 372 96 330 96 250 Z", CRIMSON,
           inside=[(rrect(96, 262, 404, 278), GOLD)], dark=["M404 250 C404 330 350 372 250 372 C330 350 360 300 360 250 Z"], light=[ell(150, 226, 26, 10, -20)])
    p.part("M110 200 C120 130 380 130 390 200 Z", shade(CRIMSON, 0.72), line=0.9)
    p.part(rrect(100, 190, 400, 206, 6), GOLD, line=0.7)
    for x0, x1 in ((126, 196), (214, 286), (304, 374)):
        p.part("M%d 256 L%d 232 C%d 208 %d 208 %d 232 L%d 256 Z" % (x0, x0, x0, x1, x1, x1), "#3b5876", line=0.8,
               light=[ell((x0 + x1) / 2 - 10, 232, 8, 12, -20)])
    p.ball(250, 318, 20, GOLD, line=0.7)
    crown(p, 250, 142, 30)
    p.line("M404 300 L486 330", DARK_WOOD, 10)


def golden_fountain(p, c):
    p.part(ell(256, 424, 206, 44), HONEY, inside=[(ell(256, 414, 180, 30), WATER)])
    p.line("M62 418 C62 470 450 470 450 418", GOLD, 7, edge=False)
    p.part(rrect(234, 270, 278, 420, 8), HONEY, dark=[rrect(260, 270, 280, 420)])
    p.part(ell(256, 272, 124, 30), HONEY, inside=[(ell(256, 266, 104, 20), WATER)], line=0.9)
    p.line("M134 276 C150 300 362 300 378 276", GOLD, 6, edge=False)
    p.part(rrect(244, 170, 268, 262, 6), HONEY)
    p.part(ell(256, 176, 72, 20), HONEY, inside=[(ell(256, 172, 58, 12), WATER)], line=0.9)
    for d in ("M200 180 C190 220 170 240 160 262", "M312 180 C322 220 342 240 352 262", "M256 96 L256 160"):
        p.line(d, "#bfe6f3", 8)
    crown(p, 256, 110, 26)


def royal_arch(p, c):
    for x in (128, 384):
        p.part(rrect(x - 56, 420, x + 56, 462, 6), shade(HONEY, 0.8))
        p.part(rrect(x - 42, 230, x + 42, 424, 4), HONEY, inside=_courses(x - 42, 230, x + 42, 424, 4, HONEY), dark=[rrect(x + 14, 230, x + 46, 424)])
    p.part("M80 240 C80 40 432 40 432 240 L346 240 C346 150 166 150 166 240 Z", HONEY,
           inside=[(d, shade(HONEY, 0.72), 1, 4) for d in ("M120 150 l44 40", "M180 96 l28 50", "M332 96 l-28 50", "M392 150 l-44 40")],
           dark=["M432 240 L346 240 C346 200 320 170 290 160 C380 120 420 180 432 240 Z"])
    p.ball(256, 112, 34, CRIMSON, line=0.8, shine=False)
    crown(p, 256, 76, 30)
    for x in (40, 472):
        p.ball(x, 410, 50, LEAF, shine=False)


def royal_lamp(p, c):
    p.part(rrect(220, 430, 292, 462, 8), "#2c2f36")
    p.part(rrect(244, 200, 268, 440, 6), "#3a3d46", inside=[(rrect(240, 330, 272, 344, 3), GOLD)])
    p.part(poly((206, 200), (306, 200), (290, 110), (222, 110)), "#ffe07a", inside=[("M256 110 L256 200", "#3a3d46", 1, 6)], light=[ell(240, 156, 12, 30)])
    p.part(poly((200, 116), (312, 116), (256, 70)), "#3a3d46")
    p.part(rrect(196, 194, 316, 214, 6), "#3a3d46", line=0.8)
    p.part("M300 236 L360 236 L360 320 L330 300 L300 320 Z", CRIMSON, line=0.8)
    crown(p, 256, 70, 22)


def royal_topiary(p, c):
    p.part("M196 392 L316 392 L300 464 L212 464 Z", HONEY, inside=[(rrect(200, 410, 312, 422), GOLD)], dark=[poly((290, 392), (316, 392), (300, 464), (280, 464))])
    p.part(rrect(184, 374, 328, 400, 8), tint(HONEY, 0.12))
    p.line("M256 380 L256 120", DARK_WOOD, 12)
    for y, r in ((300, 80), (190, 58), (112, 40)):
        p.ball(256, y, r, LEAF, shine=False)
    crown(p, 256, 70, 24)


DECORATIONS = {"royal_banner_post": banner_post, "castle_wall": castle_wall, "castle_wall_tower": wall_tower, "royal_throne": throne,
               "royal_carriage": carriage, "golden_fountain": golden_fountain, "royal_arch": royal_arch, "royal_lamp_post": royal_lamp,
               "royal_topiary": royal_topiary}
