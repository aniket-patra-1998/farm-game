"""The wild animals (the Zoo's), each facing us as the farm's animals do: a big head, a small body, its own coat and marks."""
from .kit import circ, ell, leaf, poly, rrect, shade, star, tint

PINK = "#f6b7b3"
NOSE = "#3a2a24"
ANTLER = "#d9bd8a"
CREAM = "#f6ecd8"
MIRROR = "translate(512 0) scale(-1 1)"
SIDES = ("", MIRROR)
DEER = ("doe", "stag", "fawn", "spotted_doe", "spotted_stag")


def _legs(p, c, hoof, xs=(192, 276), top=398, wide=46):
    for x in xs:
        p.part(rrect(x, top, x + wide, 478, 18), c, inside=[(rrect(x - 4, 450, x + wide + 4, 486), hoof)])


def _body(p, c, belly, marks=(), rx=124, ry=96):
    p.part(ell(256, 376, rx, ry), c, inside=[(ell(256, 414, rx * 0.56, ry * 0.8), belly)] + list(marks),
           dark=[ell(256, 466, rx + 20, 54)])


def _muzzle(p, y, pale, nose=NOSE, wide=52, tall=38, big=20):
    """The pale round of the mouth, its nose, and a small shut smile."""
    p.part([ell(256 - wide * 0.45, y, wide * 0.62, tall), ell(256 + wide * 0.45, y, wide * 0.62, tall)], pale, line=0.55)
    p.part("M%d %d Q256 %d %d %d Q%d %d 256 %d Q%d %d %d %d Z" % (
        256 - big, y - tall * 0.7, y - tall * 1.05, 256 + big, y - tall * 0.7, 256 + big, y - tall * 0.25, y - tall * 0.02,
        256 - big, y - tall * 0.25, 256 - big, y - tall * 0.7), nose, gloss=[(248, y - tall * 0.66, 6, 3, -10)], line=0.4)
    p.line("M256 %d L256 %d M%d %d Q%d %d 256 %d Q%d %d %d %d" % (
        y, y + tall * 0.3, 256 - wide * 0.4, y + tall * 0.34, 256 - wide * 0.2, y + tall * 0.62, y + tall * 0.3,
        256 + wide * 0.2, y + tall * 0.62, 256 + wide * 0.4, y + tall * 0.34), shade(nose, 0.9), 5, edge=False)


def deer(p, c, pale, kind):
    stag, young = "stag" in kind, kind == "fawn"
    spots = [(circ(x, y, 9), CREAM) for x, y in ((166, 340), (188, 376), (160, 398), (346, 340), (324, 376), (352, 398), (200, 326),
                                                 (312, 326))] if "spotted" in kind or young else []
    with p.about(256, 478, 0.8 if young else 0.94):
        _body(p, c, pale, spots, 112, 94)
        _legs(p, c, shade(c, 0.5), (200, 272), 400, 40)
    with p.at(0, 34 if young else (22 if stag else 10)):
        if stag:
            for tf in SIDES:
                for d in ("M214 122 C196 84 158 74 146 20", "M176 78 C158 76 138 70 124 52", "M202 98 C198 70 196 50 204 30"):
                    p.line(d, ANTLER, 15, tf=tf)
        for tf in SIDES:
            p.part(leaf(186, 156, 84, 118, 26), c, inside=[(leaf(172, 152, 104, 126, 13), PINK)], tf=tf)
        p.part("M256 98 C318 98 344 142 338 192 C334 236 312 262 304 292 C296 322 276 334 256 334 C236 334 216 322 208 292 "
               "C200 262 178 236 174 192 C168 142 194 98 256 98 Z", c,
               inside=[(ell(256, 306, 62, 48), pale), (ell(206, 196, 34, 42), pale, 0.75), (ell(306, 196, 34, 42), pale, 0.75)],
               dark=[ell(336, 230, 26, 120)], light=[ell(224, 134, 34, 20, -16)])
        p.part("M234 292 Q256 282 278 292 Q276 312 256 316 Q236 312 234 292 Z", NOSE, gloss=[(248, 296, 6, 3, -10)], line=0.4)
        p.line("M256 314 L256 320 M240 322 Q256 334 272 322", shade(c, 0.45), 5, edge=False)
        p.eyes(200, (208, 304), 16 if young else 14)


def moose(p, c, pale):
    _body(p, c, tint(c, 0.12), (), 132, 100)
    _legs(p, tint(c, 0.4), shade(c, 0.6), (190, 276), 400, 46)
    for tf in SIDES:
        p.part("M206 132 C170 132 150 120 132 112 C96 118 48 96 26 40 C44 58 58 62 66 62 C64 44 64 32 60 14 C76 40 90 50 100 52 "
               "C102 36 104 26 106 10 C120 44 140 62 150 80 C172 92 196 96 214 108 Z", ANTLER, tf=tf,
               dark=["M206 132 C150 130 60 110 30 50 L20 120 L200 160 Z"])
        p.part(leaf(190, 158, 104, 168, 22), c, inside=[(leaf(176, 160, 122, 167, 10), PINK)], tf=tf)
    p.part("M256 104 C304 104 326 136 322 180 C320 214 332 244 336 276 C340 322 304 346 256 346 C208 346 172 322 176 276 "
           "C180 244 192 214 190 180 C186 136 208 104 256 104 Z", c, inside=[(ell(256, 304, 84, 56), pale)],
           dark=[ell(338, 220, 30, 130)], light=[ell(224, 138, 30, 18, -16)])
    p.part("M240 344 C240 372 248 384 256 392 C264 384 272 372 272 344 Z", shade(c, 0.8), line=0.8)
    for x in (226, 286):
        p.part(ell(x, 288, 11, 14, 12 if x < 256 else -12), shade(c, 0.45), line=0)
    p.line("M222 322 Q256 338 290 322", shade(c, 0.5), 5, edge=False)
    p.eyes(186, (216, 296), 13)


def _dog_head(p, c, pale, ear, mask=None, lift=0):
    with p.at(0, lift):
        for tf in SIDES:
            p.part("M150 170 L%d %d L236 116 Z" % ear, c, inside=[("M168 156 L%d %d L216 124 Z" % (ear[0] + 12, ear[1] + 34),
                                                                    shade(c, 0.45))], tf=tf)
        cheeks = [("M130 214 C160 226 196 234 222 288 L256 330 L256 350 L110 350 Z", pale),
                  ("M382 214 C352 226 316 234 290 288 L256 330 L256 350 L402 350 Z", pale)]
        p.part("M256 100 C318 100 360 134 372 188 L396 238 L364 246 L370 276 L334 272 C312 306 284 322 256 322 "
               "C228 322 200 306 178 272 L142 276 L148 246 L116 238 L140 188 C152 134 194 100 256 100 Z", c,
               inside=cheeks + list(mask or ()), dark=[ell(256, 334, 120, 36)], light=[ell(216, 136, 44, 22, -18)])
        _muzzle(p, 276, pale, wide=46, tall=34, big=18)
        p.eyes(206, (206, 306), 13)


def fox(p, c, pale, legs=("#3f2c24", "#33231d")):
    p.part("M352 420 C440 428 486 366 462 290 C420 304 366 340 344 392 Z", c,
           inside=[("M486 366 C480 330 474 306 462 280 C440 290 424 300 414 312 C430 330 446 350 452 380 Z", pale)])
    _body(p, c, pale, (), 104, 90)
    _legs(p, *legs, (202, 270), 404, 40)
    _dog_head(p, c, pale, (128, 40))


def wolf(p, c, pale):
    p.part("M352 424 C424 430 462 384 452 320 C414 330 366 352 344 396 Z", c, inside=[(ell(452, 330, 34, 26), shade(c, 0.6))])
    _body(p, c, pale, (), 116, 94)
    _legs(p, tint(c, 0.25), shade(c, 0.6), (196, 274), 402, 44)
    brow = [("M256 96 L292 150 L268 236 L244 236 L220 150 Z", shade(c, 0.68)), (ell(206, 172, 24, 9, -14), pale),
            (ell(306, 172, 24, 9, 14), pale)]
    _dog_head(p, c, pale, (136, 44), brow)


def raccoon(p, c, pale):
    ring = shade(c, 0.45)
    p.part("M348 430 C440 440 484 386 470 306 C430 312 372 344 344 400 Z", c,
           inside=[("M%d %d L%d %d" % (x, 260, x + 26, 470), ring, 1, 20) for x in (380, 424, 464)])
    _body(p, c, tint(c, 0.4), (), 110, 92)
    _legs(p, shade(c, 0.6), shade(c, 0.4), (200, 270), 406, 42)
    for tf in SIDES:
        p.part(circ(160, 126, 36), c, inside=[(circ(162, 130, 20), pale)], tf=tf)
    p.part("M256 104 C326 104 372 146 380 204 L402 238 L368 254 C344 300 300 322 256 322 C212 322 168 300 144 254 L110 238 "
           "L132 204 C140 146 186 104 256 104 Z", c,
           inside=[("M112 240 C150 150 220 150 256 176 C292 150 362 150 400 240 L370 280 L256 300 L142 280 Z", pale),
                   ("M120 246 C150 184 214 176 246 204 C240 250 196 268 134 262 Z", "#2e2826"),
                   ("M392 246 C362 184 298 176 266 204 C272 250 316 268 378 262 Z", "#2e2826"),
                   ("M246 100 L266 100 L262 214 L250 214 Z", shade(c, 0.55))],
           dark=[ell(256, 336, 120, 34)], light=[ell(212, 130, 40, 18, -18)])
    _muzzle(p, 276, pale, wide=42, tall=32, big=17)
    p.eyes(218, (202, 310), 13)


def squirrel(p, c, pale):
    p.part("M330 440 C300 330 330 250 372 180 C400 130 470 130 480 190 C486 230 452 240 440 222 C470 330 440 430 372 462 Z", c,
           inside=[("M356 420 C344 330 372 260 410 190", tint(c, 0.35), 0.9, 30)], dark=[ell(470, 380, 60, 130)])
    p.part(ell(240, 384, 100, 92), c, inside=[(ell(230, 404, 58, 78), pale)], dark=[ell(250, 470, 120, 46)])
    for x in (186, 284):
        p.part(ell(x, 466, 44, 18), shade(c, 0.85))
    with p.at(-16, 30):
        for tf in SIDES:
            p.part(leaf(196, 130, 158, 40, 24), c, inside=[(leaf(194, 122, 164, 62, 10), PINK)], tf=tf)
        p.part("M256 104 C322 104 364 146 364 206 C364 264 318 306 256 306 C194 306 148 264 148 206 C148 146 190 104 256 104 Z", c,
               inside=[(ell(256, 274, 84, 48), pale)], dark=[ell(256, 326, 120, 36)], light=[ell(208, 140, 44, 24, -20)])
        _muzzle(p, 258, pale, wide=32, tall=24, big=13)
        p.eyes(206, (204, 308), 17)
    p.part("M208 356 C208 330 264 330 264 356 L256 392 C250 408 222 408 216 392 Z", "#a8672e", line=0.8)   # (its acorn)
    p.part("M198 358 C198 326 274 326 274 358 Z", "#6d4526", line=0.8)
    for x in (200, 272):
        p.part(ell(x, 376, 17, 13), c, line=0.8)


def bear(p, c, pale):
    _body(p, c, tint(c, 0.12), (), 140, 102)
    _legs(p, shade(c, 0.85), shade(c, 0.6), (174, 276), 402, 62)
    for tf in SIDES:
        p.part(circ(154, 122, 42), c, inside=[(circ(156, 126, 22), pale)], tf=tf)
    p.part("M256 90 C336 90 382 142 382 208 C382 272 332 322 256 322 C180 322 130 272 130 208 C130 142 176 90 256 90 Z", c,
           dark=[ell(256, 338, 134, 42)], light=[ell(200, 134, 54, 28, -22)])
    _muzzle(p, 258, pale, wide=64, tall=46, big=24)
    p.eyes(186, (200, 312), 13)


def cat(p, c, pale, kind, of_type=None):
    dark = of_type[1] if of_type else "#2e1c14"
    mane = (of_type[2] if of_type else "#7a3f1c") if kind == "lion" else None
    black = kind == "black_panther" and not of_type
    p.line("M366 420 C440 420 470 372 446 318", c, 24)
    p.part(circ(446, 312, 18), mane or (dark if kind == "tiger" else shade(c, 0.7)), line=0.8)
    marks, face = [], []
    if kind == "tiger":
        marks = [("M%d %d q%d 14 %d 44" % (x, y, d, d), dark, 1, 13) for x, y, d in ((146, 340, 30), (140, 380, 34), (366, 340, -30),
                                                                                  (372, 380, -34))]
        face = [("M256 92 L256 142 M224 98 L232 136 M288 98 L280 136", dark, 1, 12),
                ("M136 190 L176 202 M130 226 L170 230 M140 262 L174 254 M376 190 L336 202 M382 226 L342 230 M372 262 L338 254",
                 dark, 1, 12)]
    elif kind == "leopard":
        spots = ((150, 340), (176, 372), (152, 404), (362, 340), (336, 372), (360, 404))
        marks = [(circ(x, y, 11), dark, 1, 7) for x, y in spots]
        face = [(circ(x, y, 7), dark) for x, y in ((226, 116), (256, 106), (286, 116), (240, 140), (272, 140), (158, 200), (150, 234),
                                                   (354, 200), (362, 234), (190, 134), (322, 134))]
    belly = tint(c, 0.12) if black else pale
    _body(p, c, belly, marks, 122, 94)
    _legs(p, c, tint(c, 0.16) if black else pale, (186, 270), 402, 54)
    if mane:   # (locks all round, the darker ones behind)
        import math
        ring = [(256 + 150 * math.cos(k * math.pi / 8), 206 + 142 * math.sin(k * math.pi / 8)) for k in range(16)]
        p.part([circ(x, y, 46) for x, y in ring] + [circ(256, 206, 130)], mane, light=[circ(x, y, 18) for x, y in ring[9:13]])
    for tf in SIDES:
        p.part(circ(158, 122, 36), c, inside=[(circ(160, 126, 19), belly if not black else shade(c, 0.6))], tf=tf)
    p.part("M256 90 C328 90 380 136 382 204 C384 270 330 320 256 320 C182 320 128 270 130 204 C132 136 184 90 256 90 Z", c,
           inside=face + ([] if black else [(ell(204, 172, 30, 18, -10), pale), (ell(308, 172, 30, 18, 10), pale),
                                                              (ell(256, 312, 90, 36), pale)]),
           dark=[ell(256, 338, 130, 40)], light=[ell(204, 128, 46, 20, -20)])
    muzzle = tint(c, 0.22) if black else pale
    _muzzle(p, 260, muzzle, "#1c1615" if black else "#c06a5c", 58, 40, 20)
    for x in (204, 308):   # (a cat's eye: its colour, a dark slit's pupil)
        p.part(ell(x, 200, 23, 24), "#f2c033" if kind != "tiger" else "#e9c63a", line=0.7,
               inside=[(ell(x, 202, 10, 19), "#241814"), (circ(x - 6, 192, 6), "#ffffff")])


def owl(p, c, pale):
    for tf in SIDES:
        p.part("M150 250 C96 300 92 400 142 452 C176 420 190 360 186 280 Z", shade(c, 0.86),
               inside=[("M112 %d q30 18 60 0" % y, shade(c, 0.6), 1, 6) for y in (330, 366, 402)], tf=tf)
    p.part("M256 170 C346 170 376 270 366 360 C358 436 312 462 256 462 C200 462 154 436 146 360 C136 270 166 170 256 170 Z", pale,
           inside=[(circ(x, y, 7), shade(c, 0.9)) for x, y in ((220, 350), (256, 366), (292, 350), (236, 392), (276, 392), (206, 384),
                                                               (306, 384), (256, 420))], dark=[ell(256, 470, 130, 44)])
    for x in (216, 296):
        p.part([ell(x - 13, 466, 11, 15), ell(x + 13, 466, 11, 15)], "#e0a94c", line=0.8)
    p.part("M256 62 C346 62 392 122 384 198 C376 266 318 296 256 296 C194 296 136 266 128 198 C120 122 166 62 256 62 Z", c,
           light=[ell(206, 98, 44, 18, -20)])
    p.part("M256 130 C286 92 356 102 356 172 C356 236 300 268 256 284 C212 268 156 236 156 172 C156 102 226 92 256 130 Z", pale,
           line=0.8, dark=[ell(256, 296, 90, 26)])
    p.part(poly((242, 206), (270, 206), (256, 246)), "#e0a94c", line=0.7)
    p.eyes(182, (208, 304), 20, white=False)


# A special type's colours in its picture: [its pale parts, its dark marks, a lion's mane] (tools/animal_art limited.py
# WILD_TYPES, as they show on the farm)
TYPES = {"galaxy": ("#c9b8e8", "#8a5ad8", "#5a3aa8"), "rainbow": ("#fff6e0", "#7a4ac0", "#9ac8f0"), "golden": ("#fff0c0", "#a8661a", "#d9861c"),
         "sunset": ("#fbe6c8", "#8a3a6a", "#c0508a"), "cotton_candy": ("#fdf0f5", "#7ab8ec", "#9ad4f5")}


def animal(p, it):
    c, pale, i = it["color"], it["accent"], it["id"]
    kind = it.get("variety")
    if kind:   # (it is drawn as its plain animal, in its type's colours, with the type's own mark)
        i = i[len(kind) + 1:]
        pale = TYPES[kind][0]
    if i in DEER:
        deer(p, c, pale, i)
    elif i == "moose":
        moose(p, c, pale)
    elif i in ("fox", "wolf", "raccoon", "squirrel"):
        {"fox": fox, "wolf": wolf, "raccoon": raccoon, "squirrel": squirrel}[i](p, c, pale)
    elif i == "brown_bear":
        bear(p, c, pale)
    elif i == "barn_owl":
        owl(p, c, pale)
    else:
        cat(p, c, pale if kind else CREAM, i, TYPES.get(kind))
    mark(p, kind)


def mark(p, kind):
    """A special type's own mark in its picture, over whichever animal it is (a plain one has none)."""
    if kind == "galaxy":
        for x, y, r in ((180, 118, 13), (330, 150, 10), (146, 356, 12), (352, 392, 10), (300, 104, 8)):
            p.part(star(x, y, r * 1.5, r * 0.6), "#ffe9a8", line=0.35)
    elif kind == "rainbow":
        for r, hue in ((52, "#ff7a90"), (42, "#fbe56a"), (32, "#7cdc86"), (22, "#6ab4fa")):
            p.line("M%d 414 A%d %d 0 0 1 %d 414" % (256 - r, r, r, 256 + r), hue, 11, edge=False)
    elif kind == "golden":
        for x, y, r in ((150, 90, 20), (384, 330, 14)):
            p.part(star(x, y, r * 1.6, r * 0.45, 4), "#fffbe6", line=0.45)
