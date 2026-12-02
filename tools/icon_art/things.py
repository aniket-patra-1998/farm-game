"""The collections' small things (data/collections.json `look`: [shape, colour, accent]), one drawing a shape."""
import math

from .kit import circ, ell, leaf, poly, rrect, shade, star, tint
from . import plants

STEEL = "#b7c0c7"
WOOD = "#a8743f"
PAPER = "#f6e7c1"
GOLD = "#f4b834"
DARK = "#3a2a20"
GREEN = "#58a63a"


def apple(p, c, a):
    with p.at(256, 276, 1.9):
        plants.fruit(p, "apple", c)
    p.part(star(390, 130, 46, 20, 4), "#ffffff", line=0.6)


def badge(p, c, a):
    p.part([circ(256 + 150 * math.cos(k * math.pi / 6), 256 + 150 * math.sin(k * math.pi / 6), 46) for k in range(12)], shade(c, 0.86))
    p.part(circ(256, 256, 150), c, inside=[(circ(256, 256, 118), tint(c, 0.3))], dark=[ell(340, 340, 150, 120)],
           gloss=[(180, 170, 14, 36, 40)])
    p.part(star(256, 256, 84, 36, 5), a, light=[star(256, 250, 40, 17, 5)], line=0.8)


def ball(p, c, a):
    wraps = [("M%d 60 q-120 200 0 400" % x, shade(c, 0.74), 1, 7) for x in range(150, 420, 44)]
    wraps += [("M60 %d q200 -90 400 0" % y, shade(c, 0.8), 1, 7) for y in range(180, 400, 50)]
    p.part(circ(256, 256, 170), c, inside=wraps, dark=[ell(350, 350, 160, 130)], gloss=[(176, 166, 16, 40, 40)])
    p.line("M400 340 C470 360 440 430 480 450", c, 12)


def basket(p, c, a):
    p.line("M150 250 C150 60 362 60 362 250", shade(c, 0.8), 16)
    for x, y, r in ((190, 232, 44), (256, 214, 50), (322, 232, 44)):
        p.ball(x, y, r, a)
    weave = [("M80 %d L432 %d" % (y, y), shade(c, 0.76), 1, 7) for y in range(290, 440, 36)]
    weave += [("M%d 240 L%d 450" % (x, 256 + (x - 256) * 0.8), shade(c, 0.76), 1, 7) for x in range(130, 400, 40)]
    p.part("M96 250 L416 250 L380 430 C378 440 370 446 360 446 L152 446 C142 446 134 440 132 430 Z", c, inside=weave,
           dark=[poly((340, 250), (416, 250), (380, 446), (330, 446))])
    p.part(rrect(84, 236, 428, 272, 14), tint(c, 0.16), line=0.9)


def bell(p, c, a):
    p.part(rrect(206, 70, 306, 140, 18), a, inside=[(rrect(232, 92, 280, 124, 8), shade(a, 0.5))])
    p.part("M190 130 L322 130 C332 250 372 330 410 396 L102 396 C140 330 180 250 190 130 Z", c,
           dark=[poly((290, 130), (322, 130), (410, 396), (320, 396))], gloss=[(196, 250, 12, 60, 12)])
    p.part(rrect(90, 380, 422, 420, 14), shade(c, 0.86), line=0.9)
    p.ball(256, 440, 26, shade(c, 0.6), shine=False)


def bird(p, c, a):
    p.line("M236 400 L230 462 M286 400 L292 462", "#b9784a", 9)
    p.part(poly((360, 300), (470, 250), (460, 320), (380, 350)), shade(c, 0.8))
    p.part([circ(256, 286, 130), circ(190, 190, 84)], c, inside=[(ell(220, 330, 96, 80), a)], dark=[ell(340, 380, 130, 80)],
           light=[ell(170, 150, 36, 22, -20)])
    p.part(ell(310, 290, 74, 50, 24), shade(c, 0.82), inside=[("M270 280 q30 24 64 6 M290 310 q24 16 50 4", shade(c, 0.6), 1, 6)], line=0.8)
    p.part(poly((120, 180), (62, 200), (122, 216)), GOLD, line=0.8)
    p.eyes(176, (168,), 13)


def boll(p, c, a):
    p.line("M256 480 L256 330", "#7a5230", 14)
    p.part(star(256, 310, 190, 80, 5, 90), a, line=0.9)
    p.part([circ(170, 210, 86), circ(342, 210, 86), circ(256, 140, 90), circ(206, 300, 82), circ(306, 300, 82)], c,
           dark=[ell(330, 330, 130, 90)], light=[circ(200, 150, 40)])


def book(p, c, a):
    p.part(rrect(110, 80, 410, 440, 16), shade(c, 0.7))
    p.part(rrect(126, 96, 414, 426, 8), "#fff6e0", inside=[("M130 %d L420 %d" % (y, y), "#d9c9a0", 1, 4) for y in range(110, 430, 16)], line=0.6)
    p.part(rrect(96, 70, 392, 420, 16), c, inside=[(rrect(96, 70, 136, 420), shade(c, 0.78))], dark=[rrect(340, 60, 400, 430)],
           light=[rrect(150, 86, 330, 96, 5)])
    p.part(rrect(176, 150, 352, 250, 10), tint(c, 0.3), line=0.6)
    p.part(star(264, 200, 34, 15, 5), a, line=0.5)
    p.part(poly((300, 410), (340, 410), (340, 480), (320, 462), (300, 480)), a, line=0.8)


def bow(p, c, a):
    for tf in ("", "translate(512 0) scale(-1 1)"):
        p.part("M256 300 L170 470 L224 440 L250 480 L286 320 Z", shade(c, 0.86), tf=tf)
        p.part("M256 240 C180 120 60 130 70 250 C76 340 190 330 256 260 Z", c, inside=[("M100 240 q70 -40 140 10", shade(c, 0.72), 1, 7)],
               dark=[ell(150, 310, 100, 40)], gloss=[(130, 190, 12, 30, 60)], tf=tf)
    p.part(rrect(214, 206, 298, 300, 24), a if a != c else tint(c, 0.25), gloss=[(240, 236, 7, 16, 0)])


def bowl(p, c, a):
    for x, y, r in ((180, 236, 40), (256, 214, 46), (330, 236, 40), (220, 250, 36), (296, 252, 36)):
        p.ball(x, y, r, a, line=0.7)
    p.part("M70 250 L442 250 C442 370 370 440 256 440 C142 440 70 370 70 250 Z", c, dark=[ell(380, 380, 110, 120)],
           gloss=[(140, 310, 14, 40, 20)])
    p.part(rrect(58, 232, 454, 270, 18), tint(c, 0.2), line=0.9)
    p.part(rrect(196, 430, 316, 456, 10), shade(c, 0.8), line=0.9)


def box(p, c, a):
    p.part(rrect(90, 220, 422, 440, 14), c, inside=[("M90 300 L422 300 M90 370 L422 370", shade(c, 0.78), 1, 6)],
           dark=[rrect(350, 210, 430, 450)])
    p.part(rrect(76, 150, 436, 240, 16), tint(c, 0.12), inside=[("M76 196 L436 196", shade(c, 0.78), 1, 6)], light=[rrect(96, 160, 330, 170, 5)])
    for x in (130, 350):
        p.part(rrect(x, 150, x + 32, 440, 4), shade(c, 0.66), line=0.7)
    p.part(rrect(226, 210, 286, 280, 10), a, inside=[(circ(256, 246, 10), DARK)], line=0.8)


def brush(p, c, a):
    p.part([rrect(x, 290, x + 30, 430, 10) for x in range(96, 400, 34)], a, dark=[rrect(80, 390, 440, 440)])
    p.part(rrect(76, 170, 436, 300, 50), c, inside=[("M110 236 q150 20 300 0", shade(c, 0.78), 1, 6)], dark=[rrect(60, 260, 450, 310)],
           gloss=[(170, 200, 60, 9, 0)])


def bug(p, c, a):
    for tf in ("", "translate(512 0) scale(-1 1)"):
        p.line("M226 130 q-16 -50 -56 -60", DARK, 8, tf=tf)
    p.ball(256, 170, 76, DARK, shine=False)
    p.part(ell(256, 300, 160, 150), c, inside=[(circ(x, y, r), a) for x, y, r in ((170, 250, 30), (342, 250, 30), (190, 350, 26), (322, 350, 26),
                                                                                (256, 410, 22))] + [("M256 150 L256 450", a, 1, 8)],
           dark=[ell(360, 380, 120, 110)], gloss=[(170, 220, 14, 36, 30)])
    p.eyes(160, (232, 280), 9)


def bulb(p, c, a):
    p.part(leaf(256, 170, 256, 30, 30), a, line=0.9)
    p.part("M256 110 C280 190 400 240 400 340 C400 420 330 460 256 460 C182 460 112 420 112 340 C112 240 232 190 256 110 Z", c,
           inside=[("M256 120 C200 240 200 380 256 456 M256 120 C312 240 312 380 256 456", shade(c, 0.76), 1, 6)],
           dark=[ell(360, 380, 90, 130)], gloss=[(180, 310, 12, 36, 14)])
    p.line("M216 462 l-12 24 M256 464 l0 28 M296 462 l12 24", "#e8dcc0", 6, edge=False)


def button(p, c, a):
    p.part(circ(256, 256, 180), c, inside=[(circ(256, 256, 130), tint(c, 0.22))], dark=[ell(350, 360, 170, 130)],
           gloss=[(160, 150, 16, 44, 40)])
    for x, y in ((216, 216), (296, 216), (216, 296), (296, 296)):
        p.part(circ(x, y, 22), DARK, line=0)
    p.line("M216 216 L296 296 M296 216 L216 296", a, 9, edge=False)


def can(p, c, a):
    p.line("M330 230 C440 150 470 250 380 330", c, 20)
    p.part(poly((150, 300), (60, 190), (90, 170), (190, 260)), c)
    p.part(ell(60, 170, 44, 24, 40), shade(c, 0.8), inside=[(circ(x, y, 5), DARK) for x, y in ((46, 160), (64, 172), (74, 186), (50, 180))], line=0.8)
    p.part(rrect(140, 210, 372, 440, 24), c, inside=[(rrect(130, 300, 380, 330), a)], dark=[rrect(310, 200, 380, 450)],
           gloss=[(176, 330, 10, 50, 0)])
    p.part(ell(256, 212, 116, 26), shade(c, 0.74), line=0.9)


def cane(p, c, a):
    d = "M196 460 L196 200 C196 60 400 60 400 200 L400 250 L330 250 L330 200 C330 150 266 150 266 200 L266 460 Z"
    stripes = [(poly((120, y), (460, y - 120), (460, y - 76), (120, y + 44)), a) for y in range(120, 620, 90)]
    p.part(d, c, inside=stripes, dark=[rrect(240, 190, 270, 470)], gloss=[(216, 330, 6, 60, 0)])


def card(p, c, a):
    p.part(rrect(110, 70, 402, 442, 14), c, inside=[("M150 %d L362 %d" % (y, y), shade(c, 0.8), 1, 6) for y in (330, 364, 398)],
           dark=[rrect(350, 60, 410, 450)], tf="rotate(-6 256 256)")
    with p.at(250, 196, 0.72, -6):
        plants.flower_head(p, "round", a)


def charm(p, c, a):
    p.line("M256 60 L256 150", STEEL, 10)
    p.part(circ(256, 70, 30), STEEL, inside=[(circ(256, 70, 14), "#ffffff")], line=0.8)
    p.part(star(256, 300, 170, 76, 5), c, light=[star(256, 290, 80, 36, 5)], dark=[ell(350, 400, 120, 100)], gloss=[(190, 230, 10, 24, 40)])
    p.ball(256, 300, 36, a)


def clip(p, c, a):
    with p.at(256, 256, 1.0, -30):
        p.part(rrect(-190, -70, 190, -10, 20), c, dark=[rrect(-200, -36, 200, 0)], gloss=[(-90, -52, 60, 6, 0)])
        p.part(rrect(-190, 10, 190, 70, 20), shade(c, 0.9), dark=[rrect(-200, 44, 200, 80)])
        p.part(circ(40, 0, 44), a, inside=[(circ(40, 0, 20), shade(a, 0.5))], line=0.8)
        p.line("M40 -44 L130 -90 M40 44 L130 90", a, 12)


def clover(p, c, a):
    p.line("M256 280 C270 380 300 430 340 470", shade(c, 0.8), 14)
    hearts = []
    for k in range(4):
        v = math.pi / 4 + k * math.pi / 2
        cx, cy = 256 + 100 * math.cos(v), 240 + 100 * math.sin(v)
        px, py = -math.sin(v) * 46, math.cos(v) * 46
        hearts += [circ(cx + px, cy + py, 66), circ(cx - px, cy - py, 66)]
    p.part(hearts + [circ(256, 240, 60)], c, light=[circ(160, 150, 30), circ(350, 150, 26)], dark=[ell(360, 360, 110, 90)],
           inside=[("M256 240 L%d %d" % (256 + 150 * math.cos(math.pi / 4 + k * math.pi / 2), 240 + 150 * math.sin(math.pi / 4 + k * math.pi / 2)),
                    tint(c, 0.35), 1, 6) for k in range(4)])
    if a != c:
        p.part(star(380, 120, 40, 17, 4), "#ffffff", line=0.5)


def crate(p, c, a):
    for x, r in ((176, 62), (270, 70), (350, 58)):
        p.ball(x, 220, r, a)
    p.part(rrect(76, 230, 436, 440, 12), c, inside=[("M76 300 L436 300 M76 370 L436 370", shade(c, 0.72), 1, 8)],
           dark=[rrect(370, 220, 446, 450)], light=[rrect(96, 240, 330, 250, 4)])
    for x in (96, 384):
        p.part(rrect(x, 220, x + 34, 450, 4), shade(c, 0.8), line=0.7)


def crock(p, c, a):
    p.part(rrect(210, 80, 302, 130, 16), shade(c, 0.76), line=0.9)
    p.part(rrect(140, 116, 372, 166, 16), tint(c, 0.14), light=[rrect(160, 124, 300, 132, 4)])
    p.part("M150 160 L362 160 C400 220 410 330 372 440 L140 440 C102 330 112 220 150 160 Z", c, inside=[(rrect(90, 250, 430, 300), a)],
           dark=[ell(390, 320, 60, 160)], gloss=[(160, 330, 12, 50, 6)])


def crown(p, c, a):
    p.part([leaf(256, 420, x, y, 34) for x, y in ((90, 220), (422, 220), (150, 100), (362, 100), (256, 40))], c,
           light=[leaf(256, 400, 256, 80, 10)], dark=[leaf(300, 420, 410, 230, 14)])
    p.part(ell(256, 430, 130, 46), a, inside=[("M150 420 l40 40 M210 400 l40 60 M270 400 l40 60 M330 410 l30 46", shade(a, 0.7), 1, 6)])


def cube(p, c, a):
    p.part(poly((256, 90), (420, 180), (256, 270), (92, 180)), tint(c, 0.25))
    p.part(poly((92, 180), (256, 270), (256, 450), (92, 360)), c)
    p.part(poly((256, 270), (420, 180), (420, 360), (256, 450)), shade(c, 0.82) if a == c else a)
    p.part(star(180, 150, 30, 12, 4), "#ffffff", line=0)
    p.line("M130 260 l60 34 M150 320 l40 22", tint(c, 0.5), 7, edge=False)


def cushion(p, c, a):
    p.part(rrect(70, 150, 442, 380, 60), c, inside=[(rrect(60, 240, 452, 290), a)], dark=[rrect(60, 330, 452, 390), rrect(380, 140, 452, 390)],
           light=[rrect(110, 166, 330, 180, 7)])
    p.part(rrect(206, 176, 306, 216, 20), shade(c, 0.5), line=0.8)


def daisies(p, c, a):
    p.line("M70 300 C150 200 360 420 450 250", GREEN, 12)
    for x, y, s in ((120, 260, 0.62), (256, 320, 0.74), (396, 286, 0.62)):
        with p.at(x, y, s):
            plants.flower_head(p, "daisy", c, a)


def dipper(p, c, a):
    with p.at(256, 256, 1.0, 40):
        p.part(rrect(-18, -230, 18, 60, 14), c, dark=[rrect(2, -240, 24, 70)])
        p.part([ell(0, y, 78 - abs(y - 130) * 0.5, 22) for y in (70, 110, 150, 190)], c, inside=[(rrect(-90, y, 90, y + 8), shade(c, 0.66)) for y in (86, 126, 166)],
               dark=[rrect(30, 40, 100, 220)])
    p.part("M330 330 C350 380 320 430 340 470 C360 430 380 400 372 340 Z", a, gloss=[(346, 380, 4, 16, 0)], line=0.8)


def doll(p, c, a):
    for tf in ("", "translate(512 0) scale(-1 1)"):
        p.part(poly((200, 220), (90, 270), (100, 310), (210, 270)), c, tf=tf)
    p.part(poly((190, 210), (322, 210), (410, 460), (102, 460)), c, inside=[("M%d 220 L%d 460" % (x, 256 + (x - 256) * 2.2), shade(c, 0.76), 1, 6) for x in range(216, 300, 20)],
           dark=[poly((290, 210), (322, 210), (410, 460), (320, 460))])
    p.ball(256, 140, 78, tint(c, 0.2), shine=False)
    p.part(rrect(196, 200, 316, 232, 12), a, line=0.8)
    p.eyes(136, (232, 280), 8, white=False)


def drill(p, c, a):
    p.line("M330 230 L470 150", WOOD, 14)
    p.part(poly((110, 150), (360, 150), (320, 300), (150, 300)), c, dark=[poly((300, 150), (360, 150), (320, 300), (280, 300))],
           light=[rrect(130, 160, 300, 170, 4)])
    p.ball(236, 370, 96, DARK, shine=False)
    p.part(circ(236, 370, 50), a, inside=[(circ(236, 370, 16), DARK)], line=0.7)


def flail(p, c, a):
    p.part(rrect(80, 110, 120, 460, 12), c, dark=[rrect(100, 100, 126, 470)], tf="rotate(-10 100 290)")
    p.part(rrect(300, 70, 344, 330, 12), shade(c, 0.86), dark=[rrect(324, 60, 350, 340)], tf="rotate(40 322 200)")
    p.line("M150 110 C200 60 220 70 240 100", a, 12)


def flower(p, c, a):
    plants.stem_flower(p, "round", c, a, 256, 190, 480, 0, 1.35)


def glove(p, c, a):
    p.part([rrect(140, 150, 196, 330, 28), rrect(204, 96, 262, 330, 28), rrect(270, 110, 328, 330, 28), rrect(336, 160, 388, 330, 26),
            rrect(140, 250, 388, 420, 40)], c, dark=[rrect(330, 90, 400, 430)], light=[rrect(150, 170, 164, 300, 7)])
    p.part("M96 300 C60 250 110 210 150 260 L170 330 Z", c)
    p.part(rrect(130, 400, 398, 470, 18), a, inside=[("M130 436 L398 436", shade(a, 0.76), 1, 6)])


def grater(p, c, a):
    p.part(rrect(214, 40, 298, 130, 20), a, inside=[(rrect(236, 62, 276, 108, 10), shade(a, 0.5))])
    p.part(poly((150, 120), (362, 120), (392, 460), (120, 460)), c, inside=[(ell(x + (y % 80) * 0.3, y, 13, 8), shade(c, 0.5))
                                                                         for y in range(180, 440, 44) for x in range(170, 360, 48)],
           dark=[poly((320, 120), (362, 120), (392, 460), (330, 460))], gloss=[(160, 250, 8, 80, 4)])


def hat(p, c, a):
    p.part(ell(256, 340, 220, 76), c, inside=[("M50 340 q206 70 412 0", shade(c, 0.76), 1, 7)], dark=[ell(330, 380, 200, 50)])
    p.part("M130 330 C130 150 382 150 382 330 C330 356 182 356 130 330 Z", tint(c, 0.12), inside=[("M150 %d q106 30 212 0" % y, shade(c, 0.8), 1, 5) for y in (220, 256)],
           dark=[ell(370, 280, 60, 110)], light=[ell(200, 220, 40, 30, -30)])
    p.part("M130 300 C180 326 332 326 382 300 L382 336 C332 362 180 362 130 336 Z", a, line=0.8)


def hook(p, c, a):
    p.part(rrect(226, 250, 286, 470, 20), a, inside=[("M226 320 L286 320 M226 390 L286 390", shade(a, 0.7), 1, 6)], dark=[rrect(262, 240, 292, 480)])
    p.part("M236 270 L236 170 C236 30 440 40 430 190 L380 190 C384 100 280 96 280 170 L280 270 Z", c,
           dark=["M330 60 C400 60 436 120 430 190 L400 190 C404 120 370 90 330 90 Z"], gloss=[(252, 190, 5, 40, 0)])


def horseshoe(p, c, a):
    p.part("M130 430 C80 210 150 80 256 80 C362 80 432 210 382 430 L316 430 C352 240 320 156 256 156 C192 156 160 240 196 430 Z", c,
           inside=[(circ(x, y, 10), a if a != c else shade(c, 0.5)) for x, y in ((150, 340), (150, 240), (198, 150), (314, 150), (362, 240), (362, 340))],
           dark=["M256 80 C362 80 432 210 382 430 L350 430 C400 200 340 116 256 106 Z"], gloss=[(170, 200, 8, 34, 30)])


def jar(p, c, a):
    p.part(rrect(160, 70, 352, 140, 14), a, inside=[(rrect(150, 104, 362, 116), shade(a, 0.76))], light=[rrect(176, 78, 300, 86, 4)])
    p.part("M176 134 L336 134 C380 160 396 200 396 260 L396 400 C396 440 370 460 330 460 L182 460 C142 460 116 440 116 400 "
           "L116 260 C116 200 132 160 176 134 Z", "#d6eef6", inside=[(rrect(100, 210, 412, 470), c), (rrect(166, 270, 346, 370, 14), PAPER)],
           dark=[rrect(340, 130, 404, 470)], gloss=[(150, 300, 9, 60, 0)])


def jug(p, c, a):
    p.line("M330 190 C430 190 430 300 350 310", c, 22)
    p.part(rrect(226, 40, 286, 100, 8), "#c9a36a", line=0.9)
    p.part("M220 90 L292 90 L296 160 C370 190 400 250 400 330 C400 420 340 460 256 460 C172 460 112 420 112 330 C112 250 142 190 216 160 Z", c,
           inside=[(rrect(90, 300, 420, 350), a)], dark=[ell(380, 360, 70, 150)], gloss=[(160, 300, 12, 50, 10)])


def key(p, c, a):
    with p.at(256, 256, 1.0, -40):
        p.part("M-30 -60 L30 -60 L30 190 L90 190 L90 230 L30 230 L30 250 L70 250 L70 290 L-30 290 Z", c, dark=[rrect(4, -70, 40, 300)])
        p.part("M0 -250 C80 -250 110 -190 110 -150 C110 -90 60 -50 0 -50 C-60 -50 -110 -90 -110 -150 C-110 -190 -80 -250 0 -250 Z "
               "M0 -196 C-36 -196 -54 -172 -54 -150 C-54 -122 -30 -104 0 -104 C30 -104 54 -122 54 -150 C54 -172 36 -196 0 -196 Z", c, line=0)
        p.part(circ(0, -150, 108), "none")
        p.part(circ(0, -150, 52), "none", line=0.8)
    if a != c:
        p.ball(150, 150, 20, a, line=0.7)


def knife(p, c, a):
    with p.at(256, 256, 1.0, -45):
        p.part("M-40 -250 C30 -200 44 -60 40 30 L-40 30 Z", STEEL, dark=["M-40 -250 L-10 -220 L-10 30 L-40 30 Z"], gloss=[(16, -100, 6, 70, 4)])
        p.part(rrect(-52, 20, 52, 50, 8), shade(c, 0.6), line=0.8)
        p.part(rrect(-40, 44, 40, 250, 22), c, inside=[(circ(0, y, 9), a if a != c else GOLD) for y in (90, 150, 210)], dark=[rrect(10, 40, 50, 260)])


def lantern(p, c, a):
    p.line("M196 110 C196 20 316 20 316 110", c, 12)
    p.part(rrect(176, 100, 336, 150, 12), c, light=[rrect(190, 108, 300, 116, 4)])
    p.part(rrect(160, 146, 352, 400, 20), "#fdf1c0", inside=[("M256 220 C290 270 290 320 256 350 C222 320 222 270 256 220 Z", a),
                                                              (ell(256, 320, 16, 24), "#fff3b0")],
           dark=[rrect(310, 140, 360, 410)], line=0.9)
    for x in (160, 340):
        p.part(rrect(x - 6, 146, x + 18, 400, 6), c, line=0.7)
    p.part(rrect(140, 390, 372, 450, 14), c, dark=[rrect(140, 426, 372, 456)])


def map_(p, c, a):
    p.part(poly((70, 130), (190, 90), (322, 130), (442, 90), (442, 390), (322, 430), (190, 390), (70, 430)), c,
           inside=[(poly((190, 90), (322, 130), (322, 430), (190, 390)), shade(c, 0.9)),
                   ("M110 350 C160 250 230 330 270 240 S360 200 400 150", a, 1, 9)],
           dark=[poly((322, 130), (442, 90), (442, 390), (322, 430))])
    p.part(star(398, 152, 30, 12, 4, 45), a, line=0.5)
    p.ball(110, 350, 14, a, line=0.5)


def mortar(p, c, a):
    p.part(rrect(300, 40, 350, 260, 24), a, dark=[rrect(326, 30, 356, 270)], tf="rotate(28 325 150)")
    p.part("M80 230 L432 230 C432 360 370 420 256 420 C142 420 80 360 80 230 Z", c, dark=[ell(380, 360, 100, 110)], gloss=[(150, 290, 13, 40, 20)])
    p.part(rrect(66, 210, 446, 250, 18), tint(c, 0.2), line=0.9)
    p.part(rrect(176, 410, 336, 450, 12), shade(c, 0.8), line=0.9)


def net(p, c, a):
    p.line("M210 290 L70 470", c, 18)
    mesh = [("M%d 40 L%d 360" % (x, x), shade(a, 0.7), 1, 4) for x in range(200, 460, 34)]
    mesh += [("M180 %d L460 %d" % (y, y), shade(a, 0.7), 1, 4) for y in range(90, 340, 34)]
    p.part("M190 170 C190 20 450 20 450 170 C450 300 380 330 320 330 C250 330 190 290 190 170 Z", tint(a, 0.4), inside=mesh, dark=[ell(420, 260, 60, 100)])
    p.part("M190 170 C190 20 450 20 450 170 C450 300 380 330 320 330 C250 330 190 290 190 170 Z "
           "M214 170 C214 276 264 306 320 306 C374 306 426 280 426 170 C426 50 214 50 214 170 Z", c, line=0)


def onions(p, c, a):
    p.line("M256 40 L256 200", a, 22)
    p.line("M236 60 l40 30 M236 110 l40 30 M236 160 l40 30", shade(a, 0.7), 6, edge=False)
    for x, y, s in ((176, 250, 0.62), (336, 250, 0.62), (256, 350, 0.74)):
        with p.at(x, y, s):
            p.part("M0 -130 C20 -90 120 -60 120 20 C120 90 60 120 0 120 C-60 120 -120 90 -120 20 C-120 -60 -20 -90 0 -130 Z", c,
                   inside=[("M0 -110 C-50 -40 -50 60 0 116 M0 -110 C50 -40 50 60 0 116", shade(c, 0.76), 1, 7)], dark=[ell(70, 50, 80, 110)],
                   gloss=[(-50, 0, 12, 34, 14)])


def packet(p, c, a):
    p.part(rrect(130, 70, 382, 450, 16), c, inside=[(rrect(110, 60, 400, 126), shade(c, 0.84)), (rrect(110, 380, 400, 460), tint(c, 0.3))],
           dark=[rrect(330, 60, 400, 460)])
    with p.at(256, 250, 0.9):
        plants.flower_head(p, "round", a)


def pad(p, c, a):
    p.part("M256 256 L440 190 C470 300 400 420 256 420 C120 420 60 330 60 256 C60 160 150 96 256 96 C320 96 370 120 400 150 Z", c,
           inside=[("M256 256 L%d %d" % (256 + 190 * math.cos(v), 256 + 160 * math.sin(v)), tint(c, 0.3), 1, 6) for v in (1.0, 1.9, 2.8, 3.7, 4.6)],
           dark=[ell(300, 400, 180, 60)])
    with p.at(200, 220, 0.6):
        p.part([leaf(0, 0, 110 * math.cos(v), 110 * math.sin(v), 34) for v in [k * math.pi / 4 for k in range(8)]], a, light=[circ(0, 0, 50)])
        p.ball(0, 0, 28, GOLD, line=0.6)


def pail(p, c, a):
    p.line("M130 220 C130 50 382 50 382 220", shade(c, 0.6), 14)
    p.part("M116 210 L396 210 L364 446 C362 456 354 462 344 462 L168 462 C158 462 150 456 148 446 Z", c,
           inside=[(rrect(100, 280, 420, 298), shade(c, 0.82)), (rrect(100, 392, 420, 410), shade(c, 0.82))],
           dark=[poly((330, 210), (396, 210), (364, 462), (316, 462))], gloss=[(168, 330, 9, 60, -4)])
    p.part(ell(256, 212, 142, 36), shade(c, 0.74), inside=[(ell(256, 222, 124, 28), a)], line=0.9)


def peeler(p, c, a):
    p.part(rrect(226, 240, 286, 470, 26), c, dark=[rrect(262, 230, 292, 480)], gloss=[(242, 330, 5, 50, 0)])
    p.part("M150 60 L196 60 L196 210 C196 240 316 240 316 210 L316 60 L362 60 L362 220 C362 290 150 290 150 220 Z", STEEL,
           dark=["M316 60 L362 60 L362 220 C362 260 330 276 300 280 C316 260 316 240 316 210 Z"])
    p.part(rrect(186, 90, 326, 124, 6), a if a != c else "#e8eef2", line=0.8)


def picker(p, c, a):
    p.line("M256 480 L256 200", c, 18)
    p.part(rrect(160, 150, 352, 290, 30), a, inside=[("M160 200 L352 200 M160 244 L352 244 M210 150 L210 290 M256 150 L256 290 M302 150 L302 290",
                                                      shade(a, 0.7), 1, 5)], dark=[rrect(310, 140, 360, 300)])
    for x in (176, 216, 256, 296, 336):
        p.line("M%d 156 l0 -70 q0 -24 14 -30" % x, STEEL, 9)


def pot(p, c, a):
    p.ball(256, 96, 34, a)
    p.part("M110 170 C110 110 402 110 402 170 Z", tint(c, 0.14), light=[ell(200, 140, 50, 10)])
    for tf in ("", "translate(512 0) scale(-1 1)"):
        p.part(rrect(50, 220, 120, 270, 20), shade(c, 0.76), tf=tf)
    p.part(rrect(100, 170, 412, 430, 40), c, inside=[(rrect(90, 250, 422, 290), a)], dark=[rrect(340, 160, 422, 440)],
           gloss=[(146, 320, 11, 50, 0)])


def pouch(p, c, a):
    p.part("M186 170 C140 110 372 110 326 170 Z", c, line=0.9)
    p.part("M186 176 C116 230 92 330 126 400 C156 456 356 456 386 400 C420 330 396 230 326 176 Z", c, dark=[ell(380, 340, 60, 140)],
           light=[ell(180, 260, 28, 60, 20)], inside=[("M200 200 q20 100 0 220 M312 200 q-20 100 0 220", shade(c, 0.8), 1, 5)])
    p.part(rrect(176, 158, 336, 190, 12), a, line=0.8)
    p.line("M256 176 C200 220 190 250 200 280 M256 176 C312 220 322 250 312 280", a, 9)


def quilt(p, c, a):
    cells = []
    for r in range(3):
        for k in range(3):
            cells.append((rrect(90 + k * 112, 90 + r * 112, 198 + k * 112, 198 + r * 112), a if (r + k) % 2 else tint(c, 0.3)))
    stitch = [("M%d 90 L%d 422" % (x, x), "#ffffff", 0.9, 5) for x in (202, 314)] + [("M90 %d L422 %d" % (y, y), "#ffffff", 0.9, 5) for y in (202, 314)]
    p.part(rrect(76, 76, 436, 436, 24), c, inside=cells + stitch, dark=[rrect(370, 70, 440, 440)])
    for x, y in ((146, 146), (370, 146), (258, 258), (146, 370), (370, 370)):
        p.part(star(x, y, 22, 9, 4), "#ffffff", line=0)


def rattle(p, c, a):
    p.part(rrect(232, 300, 280, 480, 20), WOOD, dark=[rrect(260, 290, 286, 486)])
    p.part("M256 40 C290 40 300 80 300 110 C380 130 410 190 410 240 C410 310 340 350 256 350 C172 350 102 310 102 240 "
           "C102 190 132 130 212 110 C212 80 222 40 256 40 Z", c, dark=[ell(370, 290, 80, 90)], gloss=[(170, 210, 12, 34, 30)])
    for x, y in ((170, 250), (230, 290), (300, 280), (350, 230), (256, 220), (200, 180), (310, 180)):
        p.ball(x, y, 14, a, line=0.5, shine=False)


def ribbon(p, c, a):
    p.part(poly((196, 300), (150, 480), (206, 444), (240, 484), (270, 320)), shade(c, 0.84))
    p.part(poly((316, 300), (362, 480), (306, 444), (272, 484), (242, 320)), shade(c, 0.74))
    p.part([circ(256 + 136 * math.cos(k * math.pi / 7), 220 + 136 * math.sin(k * math.pi / 7), 40) for k in range(14)], c, dark=[ell(340, 320, 140, 80)])
    p.part(circ(256, 220, 112), tint(c, 0.2), gloss=[(196, 160, 12, 30, 40)], line=0.8)
    p.part(star(256, 220, 64, 28, 5), a if a != c else GOLD, line=0.7)


def ristra(p, c, a):
    p.line("M256 40 L256 150", a, 14)
    for x, y, r in ((200, 190, 24), (312, 190, -24), (170, 280, 34), (342, 280, -34), (220, 330, 12), (292, 330, -12), (256, 400, 0)):
        with p.at(x, y, 0.5, r):
            p.part("M-40 -150 C40 -150 60 -20 20 150 C-10 60 -60 -40 -40 -150 Z", c, dark=["M10 -140 C40 -100 50 0 20 150 C10 60 10 -60 10 -140 Z"],
                   gloss=[(-18, -80, 6, 30, 0)])
            p.part(rrect(-30, -180, 20, -140, 10), GREEN, line=0.7)
    p.part(rrect(220, 130, 292, 170, 14), a, line=0.8)


def rose(p, c, a):
    p.line("M256 250 C256 340 270 420 290 480", a, 14)
    for x, y, s in ((262, 320, -1), (272, 400, 1)):
        p.part(poly((x, y - 8), (x + s * 34, y), (x, y + 8)), a, line=0.6)
    p.part(leaf(264, 360, 370, 310, 26), a, line=0.8)
    with p.at(256, 170, 1.25):
        plants.flower_head(p, "rose", c)


def sack(p, c, a):
    p.part("M190 150 C170 110 342 110 322 150 Z", c, line=0.9)
    p.part("M186 158 C110 200 90 330 110 410 C124 462 388 462 402 410 C422 330 402 200 326 158 Z", c,
           inside=[("M%d 150 L%d 470" % (x, x), shade(c, 0.86), 1, 5) for x in range(130, 400, 30)], dark=[ell(390, 340, 60, 150)],
           light=[ell(170, 250, 26, 60, 16)])
    p.part(rrect(176, 142, 336, 170, 10), a, line=0.8)
    p.part(star(256, 330, 52, 23, 5), tint(a, 0.2), line=0.6)


def saw(p, c, a):
    p.part("M60 300 C160 190 300 150 440 190 L440 240 L410 226 L396 250 L372 232 L356 256 L332 240 L314 264 L290 250 L270 276 L246 264 "
           "L224 292 L200 282 L176 312 L150 304 L120 340 Z", STEEL, dark=["M60 300 C160 220 300 180 440 210 L440 190 C300 150 160 190 60 300 Z"])
    p.part("M40 270 C0 300 10 380 60 400 L150 360 C120 340 110 310 120 280 Z", c, inside=[(circ(80, 330, 12), a if a != c else GOLD)],
           dark=[ell(110, 380, 70, 30)])


def scale(p, c, a):
    p.part(ell(256, 150, 170, 40), a, inside=[(ell(256, 140, 150, 26), tint(a, 0.3))])
    p.part(rrect(236, 170, 276, 250, 6), shade(c, 0.6))
    p.part(rrect(110, 230, 402, 450, 30), c, dark=[rrect(340, 220, 410, 460)], light=[rrect(130, 240, 320, 250, 4)])
    p.part(circ(256, 340, 84), "#fff6e6", inside=[("M256 340 L300 290", "#d9483b", 1, 8)] + [(circ(256 + 66 * math.cos(v), 340 + 66 * math.sin(v), 5), DARK)
                                                                                           for v in [k * math.pi / 4 for k in range(8)]], line=0.8)
    p.ball(256, 340, 9, DARK, line=0, shine=False)


def scoop(p, c, a):
    with p.at(256, 256, 1.0, -35):
        p.part(rrect(-30, 60, 30, 250, 26), a, dark=[rrect(4, 50, 36, 260)])
        p.part("M-110 -220 L110 -220 L110 20 C110 70 -110 70 -110 20 Z", c, inside=[(ell(0, -220, 110, 34), shade(c, 0.6))],
               dark=[rrect(50, -230, 120, 70)], gloss=[(-70, -80, 9, 60, 0)])


def shears(p, c, a):
    for tf, col in (("rotate(-16 256 250)", STEEL), ("rotate(16 256 250)", tint(STEEL, 0.25))):
        p.part("M236 250 L226 60 C250 40 266 60 276 250 Z", col, tf=tf)
    for tf in ("rotate(16 256 250)", "rotate(-16 256 250)"):
        p.part("M226 250 L286 250 L296 440 C296 480 216 480 216 440 Z M240 380 L240 430 C240 450 272 450 272 430 L272 380 Z", c, tf=tf, line=0)
        p.part("M226 250 L286 250 L296 440 C296 480 216 480 216 440 Z", "none", tf=tf)
    p.ball(256, 256, 20, a if a != c else GOLD, line=0.8)


def sickle(p, c, a):
    p.part(rrect(110, 330, 170, 480, 22), a, inside=[("M110 380 L170 380 M110 430 L170 430", shade(a, 0.7), 1, 6)], dark=[rrect(144, 320, 176, 486)],
           tf="rotate(20 140 400)")
    p.part("M150 350 C60 120 300 0 450 110 C330 80 190 150 200 340 Z", c, dark=["M450 110 C330 80 190 150 200 340 L176 344 C150 150 300 60 450 110 Z"],
           gloss=[(170, 180, 6, 50, 30)])


def spindle(p, c, a):
    with p.at(256, 256, 1.0, 30):
        p.part(poly((-12, -240), (12, -240), (8, 240), (-8, 240)), a, dark=[rrect(0, -250, 20, 250)])
        p.part(ell(0, 0, 90, 150), c, inside=[("M-100 %d q100 40 200 0" % y, shade(c, 0.74), 1, 6) for y in range(-120, 130, 34)],
               dark=[ell(60, 20, 60, 150)], gloss=[(-44, -50, 10, 40, 0)])
        p.part(ell(0, 160, 70, 20), a, line=0.8)


def splat(p, c, a):
    blobs = [circ(256, 256, 130)] + [circ(256 + r * math.cos(v), 256 + r * math.sin(v), s) for v, r, s in (
        (0.3, 130, 50), (1.3, 150, 40), (2.2, 136, 56), (3.3, 150, 44), (4.2, 140, 52), (5.3, 150, 46))]
    p.part(blobs, c, dark=[ell(330, 340, 150, 110)], gloss=[(190, 180, 16, 40, 40)])
    for x, y, r in ((90, 120, 18), (440, 150, 14), (420, 420, 20), (80, 400, 12)):
        p.ball(x, y, r, c, line=0.6)
    if a != c:
        p.part(ell(290, 290, 40, 30), a, line=0)


def spool(p, c, a):
    p.part(rrect(140, 80, 372, 140, 16), a, light=[rrect(160, 88, 320, 96, 4)])
    p.part(rrect(140, 380, 372, 440, 16), a, dark=[rrect(140, 416, 372, 446)])
    p.part(rrect(170, 136, 342, 384, 22), c, inside=[("M164 %d l184 -40" % y, shade(c, 0.74), 1, 6) for y in range(170, 420, 26)],
           dark=[rrect(300, 130, 350, 390)], gloss=[(196, 220, 7, 40, 0)])
    p.line("M342 330 C430 340 410 420 450 440", c, 10)


def tag(p, c, a):
    p.line("M256 110 C200 40 320 20 290 96", a, 9)
    p.part(poly((176, 110), (336, 110), (386, 180), (386, 460), (126, 460), (126, 180)), c,
           inside=[("M170 %d L342 %d" % (y, y), shade(c, 0.7), 1, 8) for y in (270, 320, 370)], dark=[rrect(330, 100, 400, 470)])
    p.part(circ(256, 170, 24), "#ffffff", line=0.6)


def thimble(p, c, a):
    p.part("M156 430 L176 190 C180 90 332 90 336 190 L356 430 Z", c, inside=[(circ(x + (y // 44 % 2) * 20, y, 8), shade(c, 0.62))
                                                                           for y in range(160, 380, 44) for x in range(196, 330, 40)],
           dark=[poly((300, 100), (336, 190), (356, 430), (310, 430))], gloss=[(196, 250, 8, 60, 4)])
    p.part(rrect(136, 400, 376, 450, 18), a if a != c else shade(c, 0.8), light=[rrect(156, 408, 300, 416, 4)])


def tin(p, c, a):
    p.part(rrect(126, 150, 386, 460, 24), c, inside=[(rrect(160, 240, 352, 380, 14), PAPER)], dark=[rrect(330, 140, 396, 470)],
           gloss=[(156, 300, 9, 70, 0)])
    with p.at(256, 310, 0.34):
        p.part([leaf(0, 60, x, y, 40) for x, y in ((-110, -60), (110, -60), (0, -130))], GREEN, line=1.4)
    p.part(rrect(112, 100, 400, 176, 18), a, inside=[(rrect(100, 150, 412, 162), shade(a, 0.76))], light=[rrect(130, 110, 320, 118, 4)])
    p.ball(256, 92, 24, a)


def top(p, c, a):
    p.part(rrect(238, 40, 274, 150, 12), WOOD, dark=[rrect(258, 30, 280, 156)])
    p.part("M96 200 C96 150 416 150 416 200 C416 300 300 400 256 470 C212 400 96 300 96 200 Z", c,
           inside=[(rrect(60, 230, 460, 270), a), (rrect(60, 320, 460, 346), a)], dark=["M416 200 C416 300 300 400 256 470 C290 380 340 290 340 170 Z"],
           gloss=[(160, 210, 14, 30, 60)])
    p.part(ell(256, 190, 160, 40), tint(c, 0.2), line=0.9)


def tray(p, c, a):
    weave = [("M60 %d q196 60 392 0" % y, shade(c, 0.74), 1, 6) for y in range(300, 420, 30)]
    p.part("M50 270 L462 270 C440 380 370 420 256 420 C142 420 72 380 50 270 Z", c, inside=weave, dark=[ell(390, 370, 100, 80)])
    p.part(ell(256, 270, 206, 60), tint(c, 0.16), inside=[(ell(256, 276, 180, 44), shade(c, 0.7))] +
           [(circ(x, y, 22), a) for x, y in ((170, 270), (220, 290), (270, 266), (320, 290), (350, 264), (130, 280), (256, 300))], line=0.9)


def trowel(p, c, a):
    with p.at(256, 256, 1.0, 40):
        p.part(rrect(-26, 80, 26, 250, 24), a, dark=[rrect(4, 70, 32, 260)])
        p.part(rrect(-12, 10, 12, 100, 6), shade(c, 0.6))
        p.part("M0 -250 C80 -180 100 -60 80 30 L-80 30 C-100 -60 -80 -180 0 -250 Z", c, inside=[("M0 -230 L0 30", shade(c, 0.74), 1, 7)],
               dark=["M0 -250 C80 -180 100 -60 80 30 L30 30 C44 -70 30 -170 0 -250 Z"], gloss=[(-40, -80, 8, 50, 6)])


def tube(p, c, a):
    with p.at(256, 256, 1.0, -30):
        p.part(rrect(-220, -34, 200, 34, 14), c, inside=[(rrect(-120, -40, -90, 40), a), (rrect(90, -40, 120, 40), a)], dark=[rrect(-230, 6, 210, 44)],
               gloss=[(-20, -20, 90, 5, 0)])
        p.part(ell(200, 0, 16, 34), shade(c, 0.5), line=0.8)
        p.ball(270, 0, 22, "#7fbf4a", line=0.7)


def vase(p, c, a):
    p.line("M256 250 L256 120", GREEN, 12)
    with p.at(256, 100, 0.62):
        plants.flower_head(p, "round", a)
    p.part(leaf(256, 230, 180, 170, 18), GREEN, line=0.7)
    p.part("M206 190 L306 190 C300 250 380 300 380 370 C380 430 330 462 256 462 C182 462 132 430 132 370 C132 300 212 250 206 190 Z", tint(c, 0.3),
           inside=[(rrect(100, 340, 420, 480), c)], dark=[ell(360, 380, 60, 120)], gloss=[(176, 360, 10, 40, 10)])
    p.part(rrect(192, 176, 320, 204, 12), tint(c, 0.4), line=0.8)


def whisk(p, c, a):
    p.part([leaf(256, 300, x, 60, 18) for x in range(136, 400, 30)], a, dark=[leaf(300, 300, 380, 70, 30)])
    p.part(rrect(206, 280, 306, 320, 12), shade(c, 0.6), line=0.8)
    p.part(rrect(220, 310, 292, 470, 26), c, inside=[("M220 360 L292 360 M220 410 L292 410", shade(c, 0.74), 1, 6)], dark=[rrect(264, 300, 300, 476)])


SHAPES = {name: fn for name, fn in globals().items() if callable(fn) and not name.startswith("_") and name not in (
    "circ", "ell", "leaf", "poly", "rrect", "shade", "star", "tint", "thing")}
SHAPES["map"] = SHAPES.pop("map_")


def thing(p, look):
    """A collection item from its look ([shape, colour, accent])."""
    shape = look[0] if look else "jar"
    c = look[1] if len(look) > 1 else "#c89a5a"
    a = look[2] if len(look) > 2 else "#c0392b"
    SHAPES.get(shape, jar)(p, c, a)


def file_name(look):
    """The file a look is kept in (ThingIcon.drawn_path builds the same name)."""
    return "%s_%s_%s.svg" % (look[0], look[1].lstrip("#").lower(), look[2].lstrip("#").lower())
