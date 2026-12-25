"""The ice's animals (the Polar Lodge's), facing us as the wild ones do (wild.py), which lends the fox, the owl, the bear and
the deer their shapes."""
from .kit import circ, ell, poly, shade, tint
from .wild import SIDES, TYPES, bear, deer, fox, mark, owl

INK = "#26282f"


def penguin(p, c, pale):
    beak, feet = "#f08a2e", "#ee8a30"
    for tf in SIDES:
        p.part("M150 238 C104 286 96 366 124 408 C152 390 172 336 170 276 Z", shade(c, 0.9) if c != "#20232d" else "#2b2f3b", tf=tf)
        p.part(ell(206, 470, 44, 18), feet, line=0.8, tf=tf)
    p.part("M256 150 C340 150 374 250 370 350 C366 432 318 468 256 468 C194 468 146 432 142 350 C138 250 172 150 256 150 Z", c,
           inside=[("M256 214 C316 214 340 290 336 360 C332 428 300 456 256 456 C212 456 180 428 176 360 C172 290 196 214 256 214 Z", pale)],
           dark=[ell(256, 474, 130, 36)])
    p.part("M256 54 C336 54 376 112 372 178 C366 244 316 272 256 272 C196 272 146 244 140 178 C136 112 176 54 256 54 Z", c,
           light=[ell(204, 92, 44, 20, -20)])
    p.part("M256 150 C276 106 352 112 352 178 C350 232 306 258 256 258 C206 258 162 232 160 178 C160 112 236 106 256 150 Z", pale, line=0.7)
    p.part(poly((224, 206), (288, 206), (256, 250)), beak, line=0.8, light=[ell(246, 214, 14, 6)])
    p.eyes(182, (206, 306), 17)


def _whiskers(p, y, ink, far=70):
    p.line("M%d %d L%d %d M%d %d L%d %d M%d %d L%d %d M%d %d L%d %d" % (
        214, y, 214 - far, y - 14, 214, y + 14, 214 - far, y + 20, 298, y, 298 + far, y - 14, 298, y + 14, 298 + far, y + 20), ink, 5, edge=False)


def seal(p, c, pale, spots):
    fl = shade(c, 0.8)
    p.part("M330 440 C392 420 430 384 470 392 C478 412 452 430 430 436 C456 444 466 462 448 472 C410 478 366 474 326 466 Z", fl)
    for tf in SIDES:
        p.part("M176 392 C130 408 92 440 96 466 C132 478 184 468 214 446 Z", fl, tf=tf)
    p.part("M256 236 C350 236 384 330 376 400 C370 452 320 474 256 474 C192 474 142 452 136 400 C128 330 162 236 256 236 Z", c,
           inside=[(ell(256, 420, 84, 92), tint(pale, 0.2))] + ([(ell(x, y, 12, 9, 20), shade(c, 0.62)) for x, y in
                   ((160, 350), (172, 392), (154, 422), (352, 350), (342, 392), (360, 422))] if spots else []), dark=[ell(256, 482, 130, 34)])
    p.part("M256 84 C336 84 382 140 380 206 C376 272 322 306 256 306 C190 306 136 272 132 206 C130 140 176 84 256 84 Z", c,
           inside=[(circ(x, y, 8), shade(c, 0.62)) for x, y in ((214, 118), (246, 104), (288, 112))] if spots else [],
           dark=[ell(256, 326, 124, 38)], light=[ell(204, 124, 46, 22, -20)])
    p.part([ell(228, 252, 38, 30), ell(284, 252, 38, 30)], pale, line=0.6)
    p.part(ell(256, 226, 20, 13), INK, gloss=[(249, 221, 6, 3, -10)], line=0.4)
    _whiskers(p, 250, shade(INK, 1.0), 62)
    p.eyes(188, (200, 312), 21)


def walrus(p, c, pale):
    fl = shade(c, 0.74)
    for tf in SIDES:
        p.part("M150 372 C96 396 62 436 72 466 C116 480 176 466 206 440 Z", fl, tf=tf)
    p.part("M256 190 C376 190 420 306 410 390 C402 452 336 476 256 476 C176 476 110 452 102 390 C92 306 136 190 256 190 Z", c,
           inside=[("M150 300 C200 340 312 340 362 300 M136 344 C196 390 316 390 376 344", shade(c, 0.74), 1, 8)],
           dark=[ell(256, 486, 160, 40)])
    p.part("M256 72 C330 72 374 122 374 186 C374 250 322 292 256 292 C190 292 138 250 138 186 C138 122 182 72 256 72 Z", c,
           light=[ell(206, 112, 44, 20, -20)])
    for x, d in ((220, -8), (292, 8)):
        p.part("M%d 262 L%d 262 L%d 392 Q%d 408 %d 392 Z" % (x - 14, x + 14, x + d + 6, x + d, x + d - 6), "#f6ecd2", line=0.8)
    p.part([ell(214, 240, 58, 44), ell(298, 240, 58, 44)], pale, line=0.7,
           inside=[(circ(x, y, 4), shade(c, 0.6)) for x, y in ((186, 238), (206, 252), (226, 240), (286, 240), (306, 252), (326, 238))])
    p.part(ell(256, 206, 24, 14), INK, gloss=[(248, 201, 7, 3, -10)], line=0.4)
    p.eyes(160, (206, 306), 14)


def animal(p, it):
    c, pale, i = it["color"], it["accent"], it["id"]
    kind = it.get("variety")
    if kind:   # (drawn as its plain animal, in its type's colours, with the type's own mark)
        i = i[len(kind) + 1:]
        pale = TYPES[kind][0]
    if i == "penguin":
        penguin(p, c, pale)
    elif i == "seal":
        seal(p, c, pale, not kind)
    elif i == "walrus":
        walrus(p, c, pale)
    elif i == "polar_bear":
        bear(p, c, pale)
    elif i == "arctic_fox":
        fox(p, c, pale, (shade(c, 0.86), shade(c, 0.7)))
    elif i == "snowy_owl":
        owl(p, c if kind else "#dfe4e4", pale if kind else "#ffffff")
    else:
        deer(p, c, pale, "stag")
    mark(p, kind)
