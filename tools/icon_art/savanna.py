"""The savanna's animals (the Savanna Habitat's), facing us as the wild ones do (wild.py), in as few round shapes as their models."""
from .kit import circ, ell, leaf, poly, rrect, shade, tint
from .wild import SIDES, TYPES, _body, _legs, mark

INK = "#26282f"
TUSK = "#fbf0d8"


def elephant(p, c, pale):
    _body(p, c, tint(c, 0.12), (), 142, 100)
    _legs(p, shade(c, 0.92), shade(c, 0.8), (164, 284), 398, 64)
    for tf in SIDES:
        p.part(ell(118, 196, 92, 108, -8), c, inside=[(ell(124, 200, 62, 78, -8), pale)], tf=tf)
    p.part("M256 74 C334 74 372 132 366 196 C362 250 322 282 300 296 C296 350 300 384 318 404 C332 420 312 444 288 432 C250 412 218 372 212 296 "
           "C190 282 150 250 146 196 C140 132 178 74 256 74 Z", c, light=[ell(214, 112, 46, 20, -18)], dark=[ell(350, 250, 26, 120)])
    for tf in SIDES:
        p.part("M196 286 C184 312 178 332 160 344 C186 354 212 330 218 298 Z", TUSK, line=0.7, tf=tf)
    p.line("M232 330 Q256 340 282 330 M238 362 Q260 372 288 360", shade(c, 0.72), 6, edge=False)
    p.eyes(206, (196, 316), 16)


def hippo(p, c, pale):
    _body(p, c, tint(c, 0.12), (), 150, 100)
    _legs(p, shade(c, 0.92), shade(c, 0.75), (164, 284), 404, 64)
    for tf in SIDES:
        p.part(ell(168, 96, 30, 34, -20), c, inside=[(ell(168, 100, 16, 20, -20), pale)], tf=tf)
    p.part("M256 78 C324 78 356 126 352 184 C400 214 408 292 358 326 C322 350 190 350 154 326 C104 292 112 214 160 184 C156 126 188 78 256 78 Z", c,
           inside=[(ell(256, 278, 118, 62), pale, 0.8)], light=[ell(214, 112, 44, 18, -16)], dark=[ell(376, 280, 30, 90)])
    p.part([ell(206, 236, 13, 10), ell(306, 236, 13, 10)], shade(c, 0.45), line=0.4)
    p.line("M176 296 Q256 334 336 296", shade(c, 0.5), 7, edge=False)
    p.eyes(168, (200, 312), 15)


def giraffe(p, c, pale, patch):
    marks = [(poly(*q), patch) for q in (((150, 356), (184, 340), (200, 372), (174, 396), (146, 386)), ((362, 356), (328, 340), (312, 372), (338, 396), (366, 386)),
                                         ((218, 402), (256, 388), (292, 402), (280, 432), (230, 432)))]
    with p.about(256, 478, 0.9):
        _body(p, c, tint(c, 0.15), marks, 112, 88)
        _legs(p, c, shade(patch, 0.6), (200, 274), 396, 38)
    neck = [(poly((x - 20, y), (x + 4, y - 18), (x + 22, y + 4), (x + 6, y + 26), (x - 16, y + 20)), patch) for x, y in ((224, 268), (292, 286), (232, 326), (288, 344))]
    p.part("M214 220 L298 220 L318 380 L194 380 Z", c, inside=neck)
    for tf in SIDES:
        p.line("M226 112 L214 52", c, 16, tf=tf)
        p.part(circ(212, 46, 15), patch, line=0.7, tf=tf)
        p.part(leaf(190, 146, 92, 116, 26), c, inside=[(leaf(176, 142, 104, 122, 12), pale)], tf=tf)
    p.part("M256 88 C316 88 340 132 334 180 C330 216 314 232 308 254 C302 280 280 292 256 292 C232 292 210 280 204 254 C198 232 182 216 178 180 "
           "C172 132 196 88 256 88 Z", c, inside=[(ell(256, 268, 62, 44), pale)], light=[ell(224, 122, 34, 16, -16)], dark=[ell(332, 210, 22, 100)])
    p.part([ell(236, 254, 7, 6), ell(276, 254, 7, 6)], shade(patch, 0.6), line=0.3)
    p.line("M232 274 Q256 288 280 274", shade(patch, 0.6), 5, edge=False)
    p.eyes(184, (210, 302), 17)


def zebra(p, c, ink):
    band = lambda d, w=16: (d, ink, 1, w)
    with p.about(256, 478, 0.94):
        _body(p, c, c, [band("M150 330 Q190 372 160 430"), band("M362 330 Q322 372 352 430"), band("M206 300 Q222 350 206 390", 14), band("M306 300 Q290 350 306 390", 14)], 116, 92)
        _legs(p, c, ink, (198, 274), 398, 42)
    p.part("M232 44 C246 28 266 28 280 44 L286 128 L226 128 Z", ink)
    for tf in SIDES:
        p.part("M196 116 C172 92 164 62 174 40 C202 48 224 72 228 104 Z", c, inside=[("M198 104 C182 88 178 72 182 58 C198 66 210 82 214 100 Z", ink)], tf=tf)
    p.part("M256 88 C318 88 342 134 334 184 C328 226 308 250 302 284 C296 316 278 330 256 330 C234 330 216 316 210 284 C204 250 184 226 178 184 "
           "C170 134 194 88 256 88 Z", c, inside=[(ell(256, 316, 70, 46), ink), band("M256 96 L256 178", 14), band("M222 100 Q232 140 236 176", 12), band("M290 100 Q280 140 276 176", 12),
                                                  band("M172 222 Q200 226 214 238", 13), band("M340 222 Q312 226 298 238", 13)],
           light=[ell(218, 124, 24, 14, -16)], dark=[ell(338, 220, 20, 110)])
    p.part([ell(238, 304, 7, 6), ell(274, 304, 7, 6)], tint(ink, 0.45), line=0.3)
    p.eyes(202, (208, 304), 16)


def lemur(p, c, pale, dark):
    p.part("M330 440 C420 446 470 380 452 300 C440 240 400 214 372 226 C352 236 362 262 382 268 C412 282 412 356 340 386 Z", pale,
           inside=[(d, dark, 1, 22) for d in ("M360 380 L388 452", "M396 344 L454 398", "M410 300 L470 312", "M392 262 L430 222")])
    _body(p, c, pale, (), 108, 94)
    _legs(p, c, dark, (194, 276), 402, 42)
    for tf in SIDES:
        p.part(ell(160, 124, 42, 50, -28), pale, inside=[(ell(166, 132, 24, 30, -28), shade(pale, 0.86))], tf=tf)
    p.part("M256 84 C330 84 368 140 356 200 C346 254 304 290 256 296 C208 290 166 254 156 200 C144 140 182 84 256 84 Z", pale,
           inside=[("M140 60 L372 60 L356 134 Q256 96 156 134 Z", c), (ell(204, 194, 40, 46, 14), dark), (ell(308, 194, 40, 46, -14), dark), (ell(256, 272, 34, 26), dark)],
           dark=[ell(356, 230, 22, 90)])
    p.eyes(194, (206, 306), 20)


def meerkat(p, c, pale, dark):
    for tf in SIDES:
        p.part(ell(206, 470, 42, 16), shade(c, 0.8), line=0.8, tf=tf)
    p.part("M256 214 C316 214 340 288 346 372 C350 440 316 470 256 470 C196 470 162 440 166 372 C172 288 196 214 256 214 Z", c,
           inside=[(ell(256, 372, 58, 104), pale)], dark=[ell(256, 478, 110, 34)])
    for tf in SIDES:
        p.part("M184 296 C172 336 188 372 226 384 C240 378 238 360 224 352 C212 338 210 316 212 298 Z", shade(c, 0.92), line=0.8, tf=tf)
        p.part(ell(150, 158, 26, 32), dark, tf=tf)
    p.part("M256 60 C330 60 368 116 358 170 C350 212 312 232 296 254 C284 272 228 272 216 254 C200 232 162 212 154 170 C144 116 182 60 256 60 Z", c,
           inside=[(ell(256, 250, 62, 50), pale), (ell(206, 172, 38, 32, 24), dark), (ell(306, 172, 38, 32, -24), dark)], light=[ell(218, 92, 40, 16, -16)],
           dark=[ell(360, 190, 22, 80)])
    p.part(ell(256, 228, 18, 13), INK, gloss=[(250, 223, 5, 3, -10)], line=0.4)
    p.line("M240 252 Q256 262 272 252", shade(c, 0.4), 5, edge=False)
    p.eyes(172, (208, 304), 15)


def flamingo(p, c, dark, pale):
    p.line("M284 372 L284 476", dark, 15)
    p.line("M306 366 L342 414 L292 424", dark, 13)
    p.part(ell(278, 480, 36, 11), dark, line=0.7)
    p.part("M150 330 C150 268 214 238 292 246 C360 252 420 288 446 342 C402 356 400 392 316 396 C222 400 150 384 150 330 Z", c,
           inside=[("M250 296 C320 276 390 306 440 344 C390 352 372 384 306 376 C262 370 236 330 250 296 Z", dark, 0.85)], light=[ell(224, 274, 46, 16, -10)])
    p.line("M186 326 C112 300 116 226 172 196 C220 170 226 130 196 104", c, 46)
    p.part(circ(188, 100, 46), c, light=[ell(174, 76, 20, 10, -16)])
    p.part("M150 84 C112 84 88 106 90 142 C94 160 112 158 118 142 C124 128 142 124 156 122 Z", "#f8ead8", inside=[(ell(96, 146, 30, 26), INK)], line=0.8)
    p.eyes(94, (186,), 14)


def animal(p, it):
    c, accent, i = it["color"], it["accent"], it["id"]
    kind = it.get("variety")
    pale, dark = accent, accent
    if kind:   # (drawn as its plain animal, in its type's colours, with the type's own mark)
        i = i[len(kind) + 1:]
        pale, dark = TYPES[kind][0], TYPES[kind][1]
    if i == "elephant":
        elephant(p, c, pale)
    elif i == "hippo":
        hippo(p, c, pale)
    elif i == "giraffe":
        giraffe(p, c, pale if kind else "#f7dca0", dark)
    elif i == "zebra":
        zebra(p, c, dark)
    elif i == "meerkat":
        meerkat(p, c, pale, dark if kind else "#4a3426")
    elif i == "flamingo":
        flamingo(p, c, dark, pale)
    else:
        lemur(p, c, pale if kind else "#f6f2ea", dark)
    mark(p, kind)
