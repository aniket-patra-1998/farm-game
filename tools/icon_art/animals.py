"""The animals, each facing us: a big head, a small body, drawn from its kind and its own two colours."""
from .kit import circ, ell, leaf, mix, poly, rgb, rrect, shade, tint
from .plants import far

PINK = "#f6b7b3"
HORN = "#f1ddb0"
HOOF = "#5d4c45"
BILL = "#f2a33a"
MIRROR = "translate(512 0) scale(-1 1)"
SIDES = ("", MIRROR)
YOUNG_ENDS = ("calf", "lamb", "piglet", "foal", "duckling")


def _legs(p, c, hoof=HOOF, xs=(192, 276), top=398, wide=46):
    for x in xs:
        p.part(rrect(x, top, x + wide, 478, 18), c, inside=[(rrect(x - 4, 452, x + wide + 4, 486), hoof)])


def _other(c, a, by=0.62):
    """The accent if it shows against the coat, else a shade of the coat that does."""
    if a and far(a, c):
        return a
    return tint(c, 0.32) if sum(rgb(c)) < 300 else shade(c, by)


def _mouth(p, y, c, w=26):
    p.line("M%d %d Q256 %d %d %d" % (256 - w, y, y + 14, 256 + w, y), c, 5, edge=False)


def cow(p, c, a, young=False, horns="cow"):
    spot = _other(c, a)
    pink = PINK if sum(abs(x - y) for x, y in zip(rgb(PINK), rgb(c))) > 70 else tint(c, 0.55)
    with p.about(256, 478, 0.8 if young else 1.0):
        p.part(ell(256, 372, 130, 98), c, inside=[(ell(346, 348, 62, 50, 20), spot), (ell(156, 414, 48, 36, -10), spot)],
               dark=[ell(256, 462, 150, 56)])
        _legs(p, c)
    with p.at(0, 30 if young else 0):
        for tf in SIDES:
            p.part(ell(104, 172, 52, 30, -18), c, inside=[(ell(100, 174, 32, 15, -18), pink)], tf=tf)
            if horns == "cow" and not young:
                p.part("M186 126 C160 104 164 66 190 54 C194 82 206 100 224 110 Z", HORN, tf=tf)
            elif horns == "bull":
                p.part("M190 132 C120 120 96 60 130 26 C140 70 170 92 224 108 Z", HORN, tf=tf)
            elif horns == "long":
                p.part("M190 130 C110 130 40 90 20 30 C70 76 130 92 224 106 Z", HORN, tf=tf)
        p.part("M256 92 C334 92 376 148 376 210 C376 272 334 314 256 314 C178 314 136 272 136 210 "
               "C136 148 178 92 256 92 Z", c, inside=[(ell(322, 168, 62, 60, -12), spot)], dark=[ell(256, 330, 130, 50)],
               light=[ell(200, 136, 56, 30, -22)])
        p.part([circ(236, 100, 17), circ(258, 92, 20), circ(280, 102, 16)], spot, line=0.6)
        p.part(ell(256, 266, 88, 56), pink, inside=[(ell(224, 260, 10, 14, 10), shade(pink, 0.6)),
                                                    (ell(288, 260, 10, 14, -10), shade(pink, 0.6))],
               light=[ell(230, 236, 44, 16, -8)], line=0.8)
        _mouth(p, 292, shade(pink, 0.6))
        p.eyes(186, (204, 310), 15 if young else 13)
        if horns == "bull":
            p.line("M236 300 C236 336 276 336 276 300", "#f4b834", 7)
    if horns == "cow" and not young:
        p.part("M236 318 L276 318 C284 340 290 352 296 362 L216 362 C222 352 228 340 236 318 Z", "#f4b834",
               gloss=[(240, 338, 5, 12, 14)], line=0.75)
        p.part(circ(256, 366, 9), "#8a5a1e", line=0.5)


def sheep(p, c, a, young=False, horns=False):
    face = _other(c, a, 0.72)
    light_face = sum(rgb(face)) > 420
    with p.about(256, 478, 0.82 if young else 1.0):
        _legs(p, face, shade(face, 0.6), (204, 274), 410, 34)
        p.part([circ(x, y, r) for x, y, r in ((256, 372, 96), (170, 350, 60), (342, 350, 60), (180, 410, 58),
                                               (332, 410, 58), (256, 300, 64), (210, 318, 56), (302, 318, 56),
                                               (256, 430, 70))], c, dark=[ell(256, 470, 170, 60)],
               light=[circ(196, 318, 30), circ(160, 350, 22)])
    with p.at(0, 30 if young else 0):
        for tf in SIDES:
            p.part(ell(138, 208, 46, 25, -24), face, inside=[(ell(136, 210, 28, 12, -24), PINK)] if light_face else (),
                   tf=tf)
        p.part("M256 120 C320 120 350 170 350 216 C350 276 310 316 256 316 C202 316 162 276 162 216 "
               "C162 170 192 120 256 120 Z", face, dark=[ell(256, 330, 110, 40)], light=[ell(214, 170, 40, 22, -20)])
        p.part([circ(256, 126, 50), circ(206, 146, 40), circ(306, 146, 40), circ(232, 112, 36), circ(280, 112, 36)], c,
               light=[circ(232, 110, 18)])
        if horns:
            for tf in SIDES:
                p.part(circ(150, 196, 50), "#d9b877", inside=[("M150 196 m-26 0 a26 26 0 1 1 26 26 a14 14 0 1 1 -12 -20",
                                                               "#a8843e", 1, 8)], tf=tf)
        p.eyes(212, (214, 298), 13)
        p.part(ell(256, 262, 17, 11), PINK if not light_face else "#8a6a5a", line=0.5)
        _mouth(p, 282, PINK if not light_face else "#8a6a5a", 18)


def pig(p, c, a, young=False, tusks=False):
    snout = a if a and sum(abs(x - y) for x, y in zip(rgb(a), rgb(c))) > 40 else shade(c, 0.84)
    with p.about(256, 478, 0.8 if young else 1.0):
        p.line("M378 350 c44 -10 44 -56 12 -48 c-22 6 -10 32 10 22", snout, 10)
        p.part(ell(256, 376, 136, 100), c, dark=[ell(256, 464, 160, 56)])
        _legs(p, c, shade(snout, 0.7), (190, 276), 420, 46)
    with p.at(0, 30 if young else 0):
        for tf in SIDES:
            p.part("M148 156 C114 92 170 66 220 104 C198 128 178 150 160 176 Z", c,
                   inside=[("M160 140 C140 104 172 92 200 110 C186 124 174 138 166 152 Z", snout)], tf=tf)
        p.part(ell(256, 214, 126, 110), c, inside=[(ell(170, 250, 26, 18), "#f08a9a", 0.45), (ell(342, 250, 26, 18), "#f08a9a", 0.45)],
               dark=[ell(256, 330, 140, 50)], light=[ell(200, 140, 56, 28, -20)])
        if tusks:
            p.part([circ(232, 122, 20), circ(256, 112, 24), circ(280, 122, 20)], shade(c, 0.6), line=0.6)
            for tf in SIDES:
                p.part(poly((196, 270), (184, 228), (212, 256)), "#fff6e0", tf=tf, line=0.6)
        p.part(ell(256, 250, 62, 44), snout, inside=[(ell(236, 250, 9, 14), shade(snout, 0.55)),
                                                     (ell(276, 250, 9, 14), shade(snout, 0.55))],
               light=[ell(240, 226, 30, 10, -6)], line=0.8)
        _mouth(p, 300, shade(snout, 0.55))
        p.eyes(186, (202, 310), 14 if young else 12)


def goat(p, c, a, young=False):
    trim = _other(c, a, 0.7)
    with p.about(256, 478, 0.8 if young else 1.0):
        p.part(ell(256, 376, 120, 94), c, dark=[ell(256, 462, 140, 54)])
        _legs(p, c, shade(trim, 0.6))
    with p.at(0, 28 if young else 0):
        for tf in SIDES:
            if not young:
                p.part("M216 124 C204 70 172 46 136 52 C168 70 178 100 184 134 Z", "#bfab8c", tf=tf)
            p.part(ell(126, 198, 54, 23, 20), c, inside=[(ell(124, 200, 34, 11, 20), PINK)], tf=tf)
        p.part("M236 306 C240 350 250 368 256 378 C262 368 272 350 276 306 Z", trim, line=0.8)
        p.part("M256 108 C316 108 344 150 340 200 C336 262 306 320 256 320 C206 320 176 262 172 200 "
               "C168 150 196 108 256 108 Z", c, inside=[(ell(256, 290, 58, 46), tint(c, 0.5))],
               dark=[ell(330, 250, 40, 120)], light=[ell(214, 150, 40, 22, -20)])
        p.part([circ(240, 112, 16), circ(262, 104, 18), circ(280, 114, 14)], trim, line=0.6)
        p.part(ell(256, 268, 18, 12), shade(trim, 0.7), line=0.5)
        _mouth(p, 288, shade(trim, 0.7), 18)
        p.eyes(198, (212, 300), 13)


def horse(p, c, a, young=False, kind="horse"):
    mane = _other(c, a, 0.5)
    donkey = kind == "donkey"
    pale = "#efe8dc" if donkey else tint(c, 0.38)
    size = 0.8 if young else (0.9 if kind == "pony" else 1.0)
    with p.about(256, 478, size):
        p.part("M366 356 C420 344 446 400 424 456 C402 432 380 410 364 392 Z", mane)
        p.part(ell(256, 384, 124, 90), c, dark=[ell(256, 464, 150, 54)])
        _legs(p, c, shade(mane, 0.6))
    with p.at(0, (34 if young else 0) + (16 if kind == "pony" else 0)):
        tip = -20 if donkey else 28
        for tf in SIDES:
            p.part(leaf(214, 110, 186, tip, 24), c, inside=[(leaf(212, 104, 192, tip + 26, 9), PINK)], tf=tf)
        if not donkey:
            p.part([circ(184, 150, 30), circ(178, 200, 30), circ(184, 250, 28)], mane, line=0.8)
        p.part("M256 70 C306 70 330 110 328 160 C326 210 320 250 312 280 C304 320 284 336 256 336 "
               "C228 336 208 320 200 280 C192 250 186 210 184 160 C182 110 206 70 256 70 Z", c,
               inside=[(ell(256, 304, 74, 54), pale)] + ([("M246 90 C240 150 244 210 256 250 C268 210 272 150 266 90 Z",
                                                           "#ffffff", 0.9)] if kind in ("horse", "foal", "pony") else []),
               dark=[ell(330, 220, 36, 130)], light=[ell(216, 120, 30, 26, -20)])
        p.part([circ(256, 78, 32 if not donkey else 20), circ(232, 98, 24 if not donkey else 14),
                circ(280, 98, 24 if not donkey else 14)], mane, line=0.7)
        for x in (236, 276):
            p.part(ell(x, 300, 7, 11), shade(c, 0.4), line=0)
        _mouth(p, 320, shade(c, 0.45), 16)
        p.eyes(180, (220, 292), 14 if young else 12)


def camelid(p, c, a, fluffy=True):
    trim = _other(c, a, 0.7)
    _legs(p, c, trim, (202, 270), 404, 40)
    p.part([circ(x, y, r) for x, y, r in ((256, 384, 92), (174, 372, 56), (338, 372, 56), (190, 424, 52),
                                           (322, 424, 52), (256, 320, 64), (256, 262, 56), (256, 214, 52))], c,
           dark=[ell(256, 474, 160, 56)], light=[circ(214, 330, 26)])
    for tf in SIDES:
        p.part(leaf(224, 112, 198, 28 if fluffy else 10, 20), c, inside=[(leaf(222, 106, 204, 50, 7), PINK)], tf=tf)
    p.part(ell(256, 156, 80, 72), c, inside=[(ell(256, 186, 46, 36), tint(c, 0.5))], light=[ell(220, 124, 28, 16, -20)])
    if fluffy:
        p.part([circ(256, 94, 40), circ(220, 108, 30), circ(292, 108, 30), circ(186, 150, 24), circ(326, 150, 24)], c,
               light=[circ(244, 88, 16)])
    else:
        p.part([circ(256, 98, 28), circ(234, 108, 20), circ(278, 108, 20)], c)
    p.part(ell(256, 178, 13, 9), shade(trim, 0.8), line=0.5)
    _mouth(p, 196, shade(trim, 0.8), 14)
    p.eyes(146, (224, 288), 11)


def rabbit(p, c, a):
    pale = a if a and sum(rgb(a)) > sum(rgb(c)) else tint(c, 0.55)
    for x, r in ((214, -8), (298, 8)):
        p.part(ell(x, 104, 36, 98, r), c, inside=[(ell(x, 110, 16, 70, r), PINK)])
    p.ball(364, 420, 28, "#ffffff", shine=False)
    p.part(ell(256, 392, 112, 90), c, inside=[(ell(256, 420, 64, 60), pale)], dark=[ell(256, 476, 130, 40)])
    for x in (192, 320):
        p.part(ell(x, 468, 50, 24), pale, line=0.9)
    for x in (226, 286):
        p.part(ell(x, 396, 20, 28), c, line=0.8)
    p.part(ell(256, 252, 114, 98), c, inside=[(ell(256, 292, 54, 38), pale), (ell(176, 280, 22, 15), "#f08a9a", 0.4),
                                             (ell(336, 280, 22, 15), "#f08a9a", 0.4)],
           light=[ell(206, 196, 44, 24, -20)])
    for s in (-1, 1):
        for dy in (-8, 8):
            p.line("M%d %d l%d %d" % (256 + s * 60, 290, s * 56, dy), shade(c, 0.5), 3, edge=False)
    p.part(rrect(247, 298, 265, 316, 3), "#ffffff", line=0.4)
    p.part(poly((243, 270), (269, 270), (256, 285)), "#f08a9a", line=0.5)
    p.line("M256 285 L256 296 M256 296 q-14 12 -26 2 M256 296 q14 12 26 2", shade(c, 0.4), 4, edge=False)
    p.eyes(238, (208, 304), 13)


def _feet(p, c=BILL, y=478):
    for x in (222, 290):
        p.line("M%d %d L%d %d M%d %d L%d %d" % (x, y - 44, x, y, x - 20, y + 2, x + 20, y + 2), c, 9)


def chicken(p, c, a, kind="hen"):
    """A hen; a rooster (the breeding line's father: a tall arched tail, a five-point comb, two wattles); a chick (one
    round fluffball with a tuft and no comb)."""
    comb = a or "#e2453c"
    if kind == "chick":
        _feet(p)
        p.part([ell(256, 336, 138, 128), circ(256, 206, 86)], c, dark=[ell(300, 452, 150, 56)],
               light=[ell(204, 158, 40, 28, -20)],
               inside=[(ell(190, 240, 20, 13), "#f08a9a", 0.45), (ell(322, 240, 20, 13), "#f08a9a", 0.45)])
        p.part([circ(240, 118, 16), circ(258, 108, 19), circ(276, 120, 15)], c)
        p.part(ell(334, 356, 44, 34, -24), shade(c, 0.88), inside=[("M308 356 q16 14 32 2", shade(c, 0.66), 1, 5)],
               line=0.8)
        p.part(poly((240, 220), (272, 220), (256, 246)), BILL, light=[poly((244, 222), (262, 222), (254, 234))], line=0.8)
        p.eyes(196, (220, 292), 14)
        return
    _feet(p)
    if kind == "rooster":
        sheen = "#1f4a44"
        p.part([ell(404, 236, 30, 116, 28), ell(432, 286, 26, 100, 52), ell(436, 340, 22, 76, 74)], sheen,
               light=[ell(392, 170, 8, 40, 28)])
        p.part([ell(372, 300, 30, 74, 34), ell(398, 330, 26, 60, 50)], shade(c, 0.84))
        p.part([circ(214, 106, 20), circ(236, 86, 25), circ(260, 78, 27), circ(284, 88, 24), circ(304, 108, 19)], comb,
               light=[circ(252, 70, 9)])
    else:
        p.part([ell(372, 300, 30, 74, 34), ell(398, 330, 26, 60, 50), ell(404, 366, 22, 48, 70)], shade(c, 0.84))
        p.part([circ(232, 100, 22), circ(258, 88, 27), circ(284, 104, 22)], comb, light=[circ(250, 82, 9)])
    p.part([ell(256, 340, 130, 118), circ(256, 190, 86)], c, dark=[ell(300, 450, 150, 60)],
           light=[ell(206, 150, 40, 28, -20)],
           inside=[(ell(190, 232, 20, 13), "#f08a9a", 0.45), (ell(322, 232, 20, 13), "#f08a9a", 0.45)])
    p.part(ell(316, 352, 58, 46, -20), shade(c, 0.86), inside=[("M280 350 q20 20 40 4 M300 376 q20 16 40 0",
                                                                 shade(c, 0.66), 1, 5)], line=0.8)
    if kind == "rooster":
        for x in (244, 268):
            p.part(ell(x, 258, 13, 26), comb, line=0.7)
    else:
        p.part(ell(256, 252, 14, 22), comb, line=0.7)
    p.part(poly((236, 206), (276, 206), (256, 240)), BILL, light=[poly((240, 208), (262, 208), (252, 222))], line=0.8)
    p.eyes(184, (222, 290), 12)


def duck(p, c, a, young=False):
    bill = a or BILL
    with p.about(256, 480, 0.84 if young else 1.0):
        for x in (214, 298):
            p.part(ell(x, 474, 38, 15), bill, line=0.9)
        p.part(poly((366, 334), (424, 288), (398, 356)), c)
        p.part([ell(256, 364, 130, 104), circ(256, 190, 88)], c, dark=[ell(300, 460, 150, 56)],
               light=[ell(206, 150, 40, 28, -20)],
               inside=[(ell(184, 226, 20, 13), "#f08a9a", 0.4), (ell(328, 226, 20, 13), "#f08a9a", 0.4)])
        if young:
            p.part([circ(240, 104, 16), circ(258, 96, 18), circ(276, 106, 15)], c)
        p.part(ell(322, 372, 56, 42, -16), shade(c, 0.88), inside=[("M290 372 q20 18 40 2", shade(c, 0.68), 1, 5)],
               line=0.8)
        p.part(ell(256, 226, 58, 28), bill, inside=[(ell(244, 218, 4, 3), shade(bill, 0.6)), (ell(268, 218, 4, 3), shade(bill, 0.6)),
                                                     ("M204 228 q52 18 104 0", shade(bill, 0.7), 1, 5)],
               light=[ell(240, 212, 26, 6)], line=0.9)
        p.eyes(178, (220, 292), 14 if young else 12)


def goose(p, c, a):
    bill = a if a and far(a, c) else BILL
    for x in (214, 298):
        p.part(ell(x, 474, 38, 15), BILL, line=0.9)
    p.part(poly((362, 350), (420, 310), (394, 372)), c)
    p.part([ell(256, 384, 126, 90), rrect(220, 150, 292, 380, 36), circ(256, 140, 66)], c,
           dark=[ell(300, 460, 150, 50), rrect(276, 190, 300, 330)], light=[ell(222, 110, 30, 22, -20)])
    p.part(ell(322, 392, 56, 40, -16), shade(c, 0.88), inside=[("M290 392 q20 18 40 2", shade(c, 0.68), 1, 5)], line=0.8)
    p.part(ell(256, 168, 42, 22), bill, inside=[("M218 170 q38 14 76 0", shade(bill, 0.7), 1, 5)], line=0.9)
    p.eyes(128, (230, 282), 10)


def turkey(p, c, a, young=False):
    import math
    wattle = a or "#c0392b"
    fan = 0.72 if young else 1.0
    with p.about(256, 330, fan):
        angles = [math.radians(v) for v in range(188, 353, 20)]
        p.part([ell(256 + 124 * math.cos(v), 300 + 124 * math.sin(v), 118, 40, math.degrees(v)) for v in angles],
               shade(c, 0.78),
               inside=[(circ(256 + 214 * math.cos(v), 300 + 214 * math.sin(v), 24), "#f3e2c0") for v in angles] +
                      [(circ(256 + 160 * math.cos(v), 300 + 160 * math.sin(v), 22), mix(c, "#d98a2a", 0.5)) for v in angles])
    _feet(p)
    with p.about(256, 478, 0.86 if young else 1.0):
        p.part(ell(256, 372, 106, 96), c, dark=[ell(256, 462, 130, 50)], light=[ell(210, 320, 30, 20, -20)])
        for tf in SIDES:
            p.part(ell(166, 384, 40, 58, 10), shade(c, 0.84), inside=[("M150 370 q16 20 34 4", shade(c, 0.6), 1, 5)],
                   tf=tf, line=0.8)
        p.part([rrect(230, 214, 282, 320, 24), circ(256, 204, 50)], "#d98f8f", light=[ell(236, 180, 18, 12, -20)])
        p.part(poly((240, 212), (272, 212), (256, 240)), "#f2c24a", line=0.7)
        p.part(ell(268, 250, 11, 28, -10), wattle, line=0.7)
        p.eyes(194, (236, 276), 9)


def bee(p, c):
    dark = "#3a2a20"
    for tf in SIDES:
        p.part(ell(176, 190, 74, 96, -34), "#e3f3fc", light=[ell(160, 170, 30, 50, -34)], tf=tf)
    p.part(poly((256, 480), (238, 430), (274, 430)), dark)
    p.part(ell(256, 338, 120, 126), c, inside=[(rrect(110, 306, 402, 344), dark), (rrect(110, 380, 402, 418), dark)],
           dark=[ell(330, 420, 100, 100)], gloss=[(196, 270, 12, 22, 30)])
    for tf in SIDES:
        p.line("M226 122 q-16 -52 -52 -58", dark, 6, tf=tf)
        p.part(circ(170, 62, 12), dark, tf=tf, line=0)
    p.part(circ(256, 192, 88), c, inside=[(ell(190, 220, 20, 13), "#f08a9a", 0.5), (ell(322, 220, 20, 13), "#f08a9a", 0.5)],
           light=[ell(210, 150, 40, 24, -20)])
    p.eyes(186, (222, 290), 12)
    _mouth(p, 224, dark, 18)


def turtle(p, c, a):
    skin = mix(c, "#b8d66a", 0.55)
    tan = a or "#c8b070"
    for x in (176, 372):
        p.part(ell(x, 426, 46, 36), skin)
    p.part(poly((440, 380), (486, 396), (440, 412)), skin)
    p.part(ell(108, 318, 66, 58), skin, inside=[(ell(76, 340, 18, 12), "#f08a9a", 0.45)], light=[ell(90, 290, 26, 16, -20)])
    p.eyes(306, (94,), 12)
    p.line("M60 344 q20 14 40 4", shade(skin, 0.5), 5, edge=False)
    p.part("M140 404 C140 250 210 180 290 180 C380 180 450 250 450 404 Z", c,
           inside=[(circ(x, y, r), tan, 0.9) for x, y, r in ((294, 260, 44), (210, 330, 34), (380, 330, 34), (294, 360, 30),
                                                             (240, 230, 20), (350, 230, 20))],
           dark=[ell(420, 360, 70, 160)], gloss=[(210, 250, 12, 26, 40)])
    p.part(rrect(126, 388, 464, 424, 18), shade(c, 0.72), line=0.9)


def animal(p, it):
    fam, c, a, i = it["family"], it.get("color", "#cccccc"), it.get("accent"), it["id"]
    young = i.endswith(YOUNG_ENDS) or i.startswith("baby_") or it.get("young") is True
    if fam in ("cow", "ox"):
        cow(p, c, a, young, "bull" if i in ("bull", "ox") else ("long" if "longhorn" in i else "cow"))
    elif fam == "sheep":
        sheep(p, c, a, young, "ram" in i or "mouflon" in i)
    elif fam == "pig":
        pig(p, c, a, young, i == "boar")
    elif fam == "goat":
        goat(p, c, a, young)
    elif fam in ("horse", "donkey"):
        horse(p, c, a, young, "donkey" if fam == "donkey" else ("pony" if "pony" in i else ("stallion" if i == "stallion"
                                                                                           else "horse")))
    elif fam == "camelid":
        camelid(p, c, a, "alpaca" in i)
    elif fam == "rabbit":
        rabbit(p, c, a)
    elif fam == "chicken":
        chicken(p, c, a, "rooster" if i == "rooster" else ("chick" if i == "chick" else "hen"))
    elif fam == "duck":
        goose(p, c, a) if i == "swan" else duck(p, c, a, young)
    elif fam == "goose":
        goose(p, c, a)
    elif fam == "turkey":
        turkey(p, c, a, young)
    elif fam == "bee":
        bee(p, c)
    elif fam == "turtle":
        turtle(p, c, a)
    elif fam == "wild":   # (the Zoo's)
        from . import wild
        wild.animal(p, it)
    elif fam == "polar":   # (the Polar Lodge's)
        from . import polar
        polar.animal(p, it)
    elif fam == "savanna":   # (the Savanna Habitat's)
        from . import savanna
        savanna.animal(p, it)
    else:
        cow(p, c, a, young)
    if i.startswith("royal_"):   # (the castle's animals: a crown in the sticker's corner)
        from . import royal
        royal.crown(p, 414, 120, 40)
