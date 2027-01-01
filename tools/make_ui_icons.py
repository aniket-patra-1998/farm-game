#!/usr/bin/env python3
"""The interface's icons as smooth vector files (our own look): art/icons/ui/<kind>.svg, read by UiSvg and drawn
crisp at any size. Each icon is a few shapes, each lit from above and rimmed in a darker shade of its own
colour, on a soft shadow, with glossy highlights (no ink line, no sticker edge). Run: python3 tools/make_ui_icons.py"""
import colorsys, math, os, re

INK = "#3b2414"
OUT = os.path.join(os.path.dirname(__file__), "..", "art", "icons", "ui")
EDGE, LINE = 11.0, 4.5
FIT, FIT_GROW = 112.0, 1.3   # one visual size for the set: the longest side drawn, of 128; the most one grows (view)


def shade(hexc, k):
    r, g, b = (int(hexc[i:i + 2], 16) / 255 for i in (1, 3, 5))
    h, l, s = colorsys.rgb_to_hls(r, g, b)
    l = max(0, min(1, l + k))
    r, g, b = colorsys.hls_to_rgb(h, l, min(1, s * (1.05 if k > 0 else 1)))
    return "#%02x%02x%02x" % (round(r * 255), round(g * 255), round(b * 255))


def star(cx, cy, R, r, n=5, turn=-90):
    pts = []
    for k in range(n * 2):
        a = math.radians(turn + 180 * k / n)
        rr = R if k % 2 == 0 else r
        pts.append("%.1f %.1f" % (cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    return "M" + " L".join(pts) + " Z"


def gear(cx, cy, R, r, n=8):
    pts = []
    for k in range(n):
        a0 = 2 * math.pi * k / n
        for da, rad in ((-0.2, r), (-0.12, R), (0.12, R), (0.2, r)):
            a = a0 + da
            pts.append("%.1f %.1f" % (cx + math.cos(a) * rad, cy + math.sin(a) * rad))
    return "M" + " L".join(pts) + " Z"


# A part: (shape element, attributes, colour) — colour None: a highlight (white, see-through, no outline);
# ("line", d, width, colour): a thick stroke with an outline.
def P(tag, col, **a):
    return (tag, a, col)


def L(d, w, col):
    return ("line", {"d": d, "w": w}, col)


def HI(tag, op=0.5, **a):
    return (tag, a, None, op)


# A flat mark on a shape, with no outline of its own: something struck into a coin, a stone's facet, a shaded
# side. `ring` > 0 draws only its line, that wide.
def F(tag, col, op=1.0, ring=0.0, **a):
    return (tag, a, None, op, col, ring)


def ring_pts(cx, cy, r, n, turn=0.0):
    return [(cx + math.cos(math.radians(turn + 360.0 * k / n)) * r, cy + math.sin(math.radians(turn + 360.0 * k / n)) * r)
            for k in range(n)]


def poly(pts):
    return "M" + " L".join("%.1f %.1f" % p for p in pts) + " Z"


# The coin and the gem are drawn as the item pictures are (owner, 3 Dec: the flat face-on pair looked out of
# place beside them; his pick 3 of three): a thinner line, a lit and a shaded side. The coin carries the app
# icon's barn, its door lit, inside a beaded rim; the gem is a round-cut stone seen from above, each facet its own
# blue by where the light (upper left) falls.
THIN = {"coin": 3.8, "gem": 3.8}   # these icons' ink line (the set's is LINE)
GOLD, GOLD_DEEP, GOLD_DARK, GOLD_LIT = "#f8c33a", "#e09c18", "#b97a10", "#ffe590"
GEM_TONES = ["#1b7fb0", "#2aa3d6", "#55c6ee", "#bdeefc", "#bdeefc", "#55c6ee", "#2aa3d6", "#1b7fb0"]   # round the stone
GEM_TABLE, GEM_BODY = "#e6f9ff", "#55c6ee"


def coin_parts():
    parts = [P("circle", GOLD, cx=64, cy=64, r=46),
             F("path", GOLD_DEEP, 0.5, d="M64 20.2 A43.8 43.8 0 0 1 64 107.8 A62 54 0 0 0 64 20.2 Z"),
             F("circle", GOLD_DEEP, ring=2.6, cx=64, cy=64, r=34)]
    parts += [F("circle", GOLD_DEEP, cx="%.1f" % x, cy="%.1f" % y, r=2.1) for x, y in ring_pts(64, 64, 40.5, 18)]
    parts += [F("path", GOLD_DARK, d="M44 86 L44 62 L50 50 L64 42 L78 50 L84 62 L84 86 Z"),
              F("path", GOLD_LIT, d="M57 86 L57 68 Q64 62 71 68 L71 86 Z"),
              F("rect", GOLD_LIT, x=60, y=50, width=8, height=7, rx=1.5),
              F("path", "#ffffff", 0.75, ring=5.0, d="M27 52 C32 36 46 26 60 24")]
    return parts


def gem_parts():
    out, table = ring_pts(64, 66, 47, 8, 22.5), ring_pts(64, 66, 27, 8, 22.5)
    parts = [P("path", GEM_BODY, d=poly(out))]
    for k in range(8):
        j = (k + 1) % 8
        parts.append(F("path", GEM_TONES[k], d=poly([out[k], out[j], table[j], table[k]])))
    parts.append(F("path", GEM_TABLE, d=poly(table)))
    lines = " ".join("M%.1f %.1f L%.1f %.1f" % (out[k] + table[k]) for k in range(8)) + " " + poly(table)
    parts += [F("path", INK, ring=2.3, d=lines), F("path", INK, ring=THIN["gem"], d=poly(out)),
              HI("path", 0.85, d="M52 52 L66 50 L60 62 L50 64 Z")]
    return parts


ICONS = {
    "arrow": [P("path", "#ffffff", d="M38 16 L38 100 L58 82 L72 112 L88 105 L74 76 L100 76 Z"),
              HI("path", 0.0, d="")],
    "hoe": [P("rect", "#c98d4a", x=-6, y=-50, width=12, height=100, rx=6, transform="translate(56 70) rotate(40)"),
            P("path", "#c3ccd4", d="M84 22 L106 22 L112 58 L82 58 Z"),
            HI("path", 0.55, d="M88 27 L94 27 L92 52 L87 52 Z")],
    "seeds": [P("path", "#e8c98c", d="M40 44 C44 24 84 24 88 44 Z"),
              P("path", "#f1d9a4", d="M38 52 C30 70 28 96 36 106 C46 116 82 116 92 106 C100 96 98 70 90 52 Z"),
              P("rect", "#e0503d", x=42, y=42, width=44, height=13, rx=6.5),
              P("path", "#5cb85c", d="M64 98 C52 96 44 86 46 74 C58 76 64 86 64 98 Z"),
              P("path", "#6cc85c", d="M64 98 C64 84 72 74 84 72 C86 84 78 96 64 98 Z"),
              HI("ellipse", 0.5, cx=52, cy=66, rx=7, ry=12)],
    "basket": [L("M30 66 C30 18 98 18 98 66", 7, "#b8773a"),
               P("circle", "#8fd05a", cx=64, cy=48, r=15),
               P("circle", "#e5483b", cx=46, cy=58, r=16),
               P("circle", "#f5a43a", cx=82, cy=56, r=16),
               P("path", "#d39a52", d="M24 66 L104 66 L96 108 C95 112 92 114 88 114 L40 114 C36 114 33 112 32 108 Z"),
               P("rect", "#b8773a", x=18, y=60, width=92, height=13, rx=6.5),
               HI("ellipse", 0.6, cx=41, cy=51, rx=5, ry=4), HI("ellipse", 0.6, cx=77, cy=49, rx=5, ry=4),
               HI("path", 0.25, d="M34 84 L94 84 L93 89 L35 89 Z"), HI("path", 0.25, d="M37 99 L91 99 L90 104 L38 104 Z")],
    "fertilizer": [P("path", "#7cb342", d="M34 40 L94 40 L100 108 C100 112 97 114 93 114 L35 114 C31 114 28 112 28 108 Z"),
                   P("rect", "#5e9a2e", x=30, y=28, width=68, height=16, rx=5),
                   P("circle", "#fff3dd", cx=64, cy=78, r=19),
                   P("path", "#5cb85c", d="M64 90 C54 88 50 80 52 70 C61 72 65 80 64 90 Z"),
                   P("path", "#6cc85c", d="M64 90 C64 79 70 72 78 70 C80 80 74 88 64 90 Z"),
                   HI("path", 0.4, d="M40 48 L46 48 L42 104 L36 104 Z")],
    "barn": [P("path", "#e04a36", d="M24 64 L64 36 L104 64 L104 112 L24 112 Z"),
             P("path", "#8a4b3a", d="M14 68 L64 26 L114 68 L106 76 L64 42 L22 76 Z"),
             P("rect", "#fff3dd", x=44, y=76, width=40, height=36, rx=3),
             L("M48 80 L80 108 M80 80 L48 108", 3.5, "#e04a36"),
             P("rect", "#fff3dd", x=56, y=50, width=16, height=14, rx=3),
             HI("path", 0.35, d="M30 70 L36 66 L36 106 L30 106 Z")],
    "tag": [P("path", "#f7c234", d="M22 56 L58 20 C60 18 62 17 65 17 L104 17 C108 17 111 20 111 24 L111 63 C111 66 110 68 108 70 L72 106 C67 111 61 111 56 106 L22 72 C17 67 17 61 22 56 Z"),
            P("circle", "#fff3dd", cx=92, cy=36, r=8),
            P("circle", "#e8a417", cx=62, cy=64, r=14),
            HI("path", 0.45, d="M30 58 L60 28 L66 31 L35 62 Z")],
    "market": [P("rect", "#b8773a", x=24, y=40, width=9, height=40, rx=3), P("rect", "#b8773a", x=95, y=40, width=9, height=40, rx=3)]
              + [P("path", "#e5483b" if i % 2 == 0 else "#fff3dd",
                   d="M%d 24 L%d 24 L%d 46 C%d 56 %d 56 %d 46 Z" % (14 + 20 * i, 34 + 20 * i, 34 + 20 * i, 32 + 20 * i, 16 + 20 * i, 14 + 20 * i))
                 for i in range(5)]
              + [P("rect", "#d39a52", x=20, y=72, width=88, height=40, rx=7),
                 P("circle", "#e5483b", cx=44, cy=68, r=10), P("circle", "#f6c23a", cx=64, cy=66, r=10),
                 P("circle", "#8fd05a", cx=84, cy=68, r=10),
                 HI("path", 0.3, d="M26 90 L102 90 L102 95 L26 95 Z")],
    "album": [P("rect", "#3d7dd8", x=28, y=16, width=74, height=96, rx=9),
              P("rect", "#2c5fae", x=28, y=16, width=16, height=96, rx=7),
              P("path", "#e5483b", d="M80 104 L80 122 L87 115 L94 122 L94 104 Z"),
              P("path", "#f6c23a", d=star(73, 62, 20, 9)),
              HI("path", 0.35, d="M50 22 L96 22 L96 28 L50 28 Z")],
    "ribbon": [P("path", "#3d7dd8", d="M50 66 L32 114 L46 108 L54 120 L66 72 Z"),
               P("path", "#2c5fae", d="M78 66 L96 114 L82 108 L74 120 L62 72 Z"),
               P("path", "#f6c23a", d=star(64, 50, 40, 33, 14)),
               P("circle", "#fbe08a", cx=64, cy=50, r=22),
               P("path", "#e8a417", d=star(64, 50, 13, 6)),
               HI("ellipse", 0.5, cx=55, cy=40, rx=8, ry=5)],
    "neighbours": [P("path", "#3aa6b9", d="M56 114 C56 84 110 84 110 114 Z"),
                   P("circle", "#f2c09a", cx=83, cy=58, r=17),
                   P("path", "#7a4a2a", d="M66 56 C66 34 100 34 100 56 C92 48 74 48 66 56 Z"),
                   P("path", "#6cbf4a", d="M18 116 C18 82 82 82 82 116 Z"),
                   P("circle", "#f5c8a2", cx=50, cy=62, r=20),
                   P("path", "#5a3418", d="M30 60 C30 34 70 34 70 60 C60 50 40 50 30 60 Z"),
                   HI("ellipse", 0.4, cx=40, cy=96, rx=8, ry=5)],
    # The inbox: a cream envelope shut with a red wax seal stamped with a gold star (the owner's pick, 17 Nov).
    "inbox": [P("path", "#f4ead2", d="M14 38 L114 38 L114 104 C114 108 111 110 107 110 L21 110 C17 110 14 108 14 104 Z"),
              P("path", "#e6d6b0", d="M14 104 L56 70 L72 70 L114 104 L114 106 C114 109 111 110 107 110 L21 110 "
                                     "C17 110 14 109 14 106 Z"),
              P("path", "#fbf4e2", d="M14 40 L64 82 L114 40 L114 38 L14 38 Z"),
              P("circle", "#d9452f", cx=64, cy=80, r=15),
              P("path", "#f6c23a", d=star(64, 80, 8, 3.5)),
              HI("ellipse", 0.5, cx=58, cy=74, rx=4, ry=3)],
    "gear": [P("path", "#a7b3bf", d=gear(64, 64, 50, 38)),
             P("circle", "#d8dee4", cx=64, cy=64, r=22),
             P("circle", "#5b6772", cx=64, cy=64, r=10),
             HI("ellipse", 0.45, cx=50, cy=40, rx=10, ry=5)],
    "ready": [P("path", "#ff9ccc", d="M24 32 L104 32 L64 104 Z"),
              HI("path", 0.5, d="M36 38 L60 38 L44 62 Z")],
    # More land (the expansion tag on the farm's edge, HudExpandTag): a plot of grass seen as the farm is, its
    # soil showing, and four gold arrows pushing out from its corners.
    "land": [P("path", "#f8c33a", d=poly([(64, 4), (78, 24), (50, 24)])),
             P("path", "#f8c33a", d=poly([(64, 124), (50, 104), (78, 104)])),
             P("path", "#f8c33a", d=poly([(4, 64), (26, 52), (26, 76)])),
             P("path", "#f8c33a", d=poly([(124, 64), (102, 76), (102, 52)])),
             P("path", "#7cc04a", d=poly([(64, 30), (110, 64), (64, 98), (18, 64)])),
             F("path", "#a0683a", d=poly([(64, 48), (88, 64), (64, 80), (40, 64)])),
             HI("ellipse", 0.5, cx=52, cy=48, rx=10, ry=4)],
    # A wooden wall clock (the owner's pick A, 12 Dec): a turned wooden rim, a gold ring, a cream face and two
    # brown hands at four o'clock; what something waits for ("Ready in 12h").
    "clock": [P("circle", "#9a5b2c", cx=64, cy=64, r=56),
              P("circle", "#e3b347", cx=64, cy=64, r=44),
              P("circle", "#fbf1d6", cx=64, cy=64, r=39),
              L("M64 66 L64 36", 9, "#7a4626"),
              L("M64 66 L86 78", 9, "#7a4626"),
              P("circle", "#7a4626", cx=64, cy=66, r=6),
              HI("ellipse", 0.45, cx=46, cy=38, rx=16, ry=9)],
    "fit": [L("M80 80 L108 108", 12, "#b8773a"),
            P("circle", "#cdeefc", cx=54, cy=54, r=32),
            L("M42 42 L66 42 L66 66 L42 66 Z", 4, "#3d7dd8"),   # (a frame in the lens, as the drawn one: not a minus)
            HI("ellipse", 0.6, cx=44, cy=40, rx=9, ry=6)],
    "search": [L("M78 78 L108 108", 12, "#b8773a"),
               P("circle", "#e8f6fd", cx=54, cy=54, r=32),
               HI("ellipse", 0.7, cx=44, cy=42, rx=9, ry=6)],
    # The helpers' supplies: a chunky red wheelbarrow in side view (one fat wheel, a short handle and leg) carrying
    # the seeds' own sack, built like the basket so it sits in the set.
    "helpers": [L("M96 74 L120 90", 9, "#b8773a"), L("M90 88 L94 112", 8, "#5b6772"),
                P("path", "#e8c98c", d="M44 22 C48 4 76 4 80 22 Z"),
                P("path", "#f1d9a4", d="M30 56 C26 32 38 20 62 20 C86 20 98 32 94 56 Z"),
                P("rect", "#e0503d", x=40, y=16, width=44, height=12, rx=6),
                P("path", "#5cb85c", d="M62 50 C53 48 48 41 50 33 C58 35 62 42 62 50 Z"),
                P("path", "#6cc85c", d="M62 50 C62 41 67 35 75 33 C77 41 71 48 62 50 Z"),
                P("path", "#e5483b", d="M10 52 L114 52 L104 86 C103 90 100 92 96 92 L36 92 C30 92 26 89 24 85 Z"),
                P("rect", "#c43a2c", x=4, y=46, width=114, height=13, rx=6.5),
                P("circle", "#5b6772", cx=36, cy=100, r=18),
                P("circle", "#c3ccd4", cx=36, cy=100, r=6),
                HI("ellipse", 0.5, cx=46, cy=32, rx=5, ry=8),
                HI("path", 0.3, d="M22 66 L104 66 L103 71 L24 71 Z")],
    "farmhand": [L("M34 54 C34 12 94 12 94 54", 5, "#5b6772"),
                 P("path", "#c3ccd4", d="M30 50 L98 50 L88 108 C87 112 84 114 80 114 L48 114 C44 114 41 112 40 108 Z"),
                 P("ellipse", "#e4e9ee", cx=64, cy=50, rx=34, ry=9),
                 P("ellipse", "#ffffff", cx=64, cy=51, rx=27, ry=5),
                 HI("path", 0.5, d="M40 62 L47 62 L50 104 L45 104 Z")],
    "arborist": [P("rect", "#c98d4a", x=-6, y=-50, width=12, height=100, rx=6, transform="translate(70 70) rotate(-35)"),
                 P("path", "#c3ccd4", d="M-6 -54 L14 -54 L14 -30 L-6 -30 L-10 -26 C-34 -22 -42 -40 -36 -60 C-26 -54 -16 -56 -6 -54 Z",
                   transform="translate(70 70) rotate(-35)"),
                 HI("path", 0.5, d="M-30 -52 C-22 -48 -14 -48 -8 -48 L-8 -44 C-18 -44 -26 -44 -32 -47 Z", transform="translate(70 70) rotate(-35)")],
    "gardener": [L("M52 56 C52 26 86 26 86 56", 6, "#3d8a48"),
                 P("path", "#4fae5c", d="M46 74 L16 46 L22 40 L54 66 Z"),
                 P("ellipse", "#3d8a48", cx=17, cy=41, rx=9, ry=11, transform="rotate(-45 17 41)"),
                 P("path", "#5cc06a", d="M40 54 L94 54 L90 108 C89 112 86 114 82 114 L52 114 C48 114 45 112 44 108 Z"),
                 HI("path", 0.45, d="M48 60 L55 60 L56 104 L51 104 Z")],
    "unwither": [P("rect", "#c98d4a", x=50, y=14, width=28, height=16, rx=5),
                 P("rect", "#d6f1fa", x=54, y=28, width=20, height=24, rx=3),
                 P("circle", "#d6f1fa", cx=64, cy=80, r=34),
                 P("path", "#5cc06a", d="M32 82 L96 82 A32 32 0 0 1 32 82 Z"),
                 P("path", "#2f8f3c", d="M64 104 C56 102 52 96 54 88 C61 90 65 96 64 104 Z"),
                 HI("ellipse", 0.65, cx=50, cy=66, rx=7, ry=11)],
    "fuel": [P("rect", "#c43a2c", x=42, y=18, width=34, height=20, rx=7),
             P("rect", "#3b2414", x=50, y=24, width=18, height=8, rx=4),
             P("rect", "#f6c23a", x=82, y=12, width=12, height=24, rx=3, transform="rotate(30 88 24)"),
             P("rect", "#e5483b", x=28, y=32, width=72, height=82, rx=11),
             L("M40 46 L88 100 M88 46 L40 100", 4, "#c43a2c"),
             HI("path", 0.4, d="M34 42 L40 42 L40 104 L34 104 Z")],
    "calendar": [P("rect", "#fbf4e2", x=18, y=26, width=92, height=88, rx=12),
                 P("path", "#e5483b", d="M18 38 C18 31 23 26 30 26 L98 26 C105 26 110 31 110 38 L110 50 L18 50 Z"),
                 P("rect", "#8a5a2e", x=36, y=14, width=10, height=24, rx=5),
                 P("rect", "#8a5a2e", x=82, y=14, width=10, height=24, rx=5),
                 P("rect", "#e6d6b0", x=30, y=60, width=16, height=14, rx=3),
                 P("rect", "#e6d6b0", x=56, y=60, width=16, height=14, rx=3),
                 P("rect", "#e6d6b0", x=82, y=60, width=16, height=14, rx=3),
                 P("rect", "#e6d6b0", x=30, y=84, width=16, height=14, rx=3),
                 P("rect", "#e6d6b0", x=56, y=84, width=16, height=14, rx=3),
                 L("M80 90 L88 100 L104 80", 7, "#4fb043"),
                 HI("path", 0.45, d="M26 32 L34 32 L34 44 L26 44 Z")],
    "star": [P("path", "#f6c23a", d=star(64, 68, 58, 28)),
             HI("path", 0.45, d=star(58, 58, 22, 10))],
    "ad": [P("rect", "#3b3f4a", x=18, y=50, width=92, height=62, rx=8),   # (watch an ad: a clapperboard, owner's pick A)
           P("path", "#3b3f4a", d="M18 30 L104 16 L108 40 L22 54 Z"),
           F("path", "#ffffff", 1.0, d="M30 30 L44 28 L52 48 L38 50 Z"),
           F("path", "#ffffff", 1.0, d="M58 25 L72 23 L80 43 L66 45 Z"),
           F("path", "#ffffff", 1.0, d="M86 21 L100 19 L104 37 L94 39 Z"),
           P("path", "#f6c23a", d="M54 66 L82 81 L54 96 Z")],
    "crown": [P("path", "#f6c23a", d="M18 46 L42 74 L64 30 L86 74 L110 46 L100 98 L28 98 Z"),
              P("rect", "#e8a417", x=24, y=94, width=80, height=18, rx=6),
              P("circle", "#e5483b", cx=64, cy=76, r=9), P("circle", "#3d7dd8", cx=42, cy=84, r=6),
              P("circle", "#3d7dd8", cx=86, cy=84, r=6),
              P("circle", "#fbe08a", cx=18, cy=44, r=7), P("circle", "#fbe08a", cx=64, cy=26, r=8),
              P("circle", "#fbe08a", cx=110, cy=44, r=7),
              HI("path", 0.4, d="M30 98 L98 98 L97 102 L31 102 Z"), HI("ellipse", 0.55, cx=61, cy=73, rx=3, ry=2.5)],
    "ticket": [P("path", "#f6c23a", d="M14 40 L114 40 L114 56 C106 56 102 60 102 64 C102 68 106 72 114 72 L114 88 "
                                       "L14 88 L14 72 C22 72 26 68 26 64 C26 60 22 56 14 56 Z", transform="rotate(-14 64 64)"),
               F("path", "#b8771a", 0.7, ring=2.5, d="M84 44 L84 84", transform="rotate(-14 64 64)"),
               P("path", "#e5483b", d=star(52, 64, 16, 7), transform="rotate(-14 64 64)"),
               HI("path", 0.35, d="M20 45 L108 45 L108 50 L20 50 Z", transform="rotate(-14 64 64)")],
    "golden_egg": [P("path", GOLD, d="M64 14 C88 14 104 50 104 76 C104 101 86 116 64 116 C42 116 24 101 24 76 C24 50 40 14 64 14 Z"),
                   F("path", GOLD_DEEP, 0.5, d="M82 23 C96 37 104 58 104 76 C104 101 86 116 64 116 C56 116 48 114 42 110 "
                     "C72 112 96 84 82 23 Z"),
                   F("path", GOLD_LIT, 0.9, d="M40 72 C39 54 46 36 57 28 C52 42 48 56 48 72 C48 80 41 80 40 72 Z"),
                   F("circle", "#ffffff", 0.85, cx=62, cy=26, r=4)],
    "coin": coin_parts(),
    "gem": gem_parts(),
}
ICONS["arrow"] = [ICONS["arrow"][0], HI("path", 0.0, d="M44 30 L44 44 L54 40 Z")]

# Orders (owner's pick from a sheet, 5 Dec): the menu's crate of produce, the delivery points' wax seal, the
# delivery rank's rosette.
_WOOD, _WOOD_D, _WOOD_L = "#c98a4a", "#a86a32", "#e0a862"
ICONS["crate"] = [P("circle", "#e5483b", cx=46, cy=44, r=15), P("circle", "#8fd05a", cx=66, cy=36, r=14),
                  P("circle", "#f5a43a", cx=84, cy=46, r=15), P("rect", _WOOD, x=20, y=54, width=88, height=58, rx=6),
                  F("rect", _WOOD_D, 0.5, x=26, y=72, width=76, height=5), F("rect", _WOOD_D, 0.5, x=26, y=92, width=76, height=5),
                  P("rect", _WOOD_L, x=16, y=50, width=96, height=12, rx=5),
                  HI("ellipse", 0.6, cx=41, cy=38, rx=5, ry=4), HI("ellipse", 0.6, cx=79, cy=40, rx=5, ry=4)]
ICONS["seal"] = [P("circle", "#d9443a", cx=64, cy=66, r=44), F("circle", "#b02e26", 0.6, ring=4, cx=64, cy=66, r=32),
                 P("path", "#f8c33a", d=star(64, 66, 22, 10)), HI("ellipse", 0.45, cx=46, cy=44, rx=12, ry=7)]
ICONS["rosette"] = [P("path", "#3d78c9", d="M44 76 L32 118 L50 108 L60 120 L64 82 Z"),
                    P("path", "#3d78c9", d="M84 76 L96 118 L78 108 L68 120 L64 82 Z"),
                    P("circle", "#f8c33a", cx=64, cy=56, r=42), P("circle", "#fbe08a", cx=64, cy=56, r=29),
                    HI("ellipse", 0.45, cx=48, cy=36, rx=12, ry=7)]



def _arc_pts(x0, y0, rx, ry, phi, large, sweep, x1, y1, steps=24):
    """Points along an SVG arc (the spec's endpoint to centre conversion)."""
    if rx == 0 or ry == 0:
        return [(x1, y1)]
    c, s = math.cos(math.radians(phi)), math.sin(math.radians(phi))
    dx, dy = (x0 - x1) / 2, (y0 - y1) / 2
    xp, yp = c * dx + s * dy, -s * dx + c * dy
    rx, ry = abs(rx), abs(ry)
    lam = xp * xp / (rx * rx) + yp * yp / (ry * ry)
    if lam > 1:
        rx, ry = rx * math.sqrt(lam), ry * math.sqrt(lam)
    num = rx * rx * ry * ry - rx * rx * yp * yp - ry * ry * xp * xp
    k = math.sqrt(max(0.0, num / (rx * rx * yp * yp + ry * ry * xp * xp)))
    if large == sweep:
        k = -k
    cxp, cyp = k * rx * yp / ry, -k * ry * xp / rx
    cx, cy = c * cxp - s * cyp + (x0 + x1) / 2, s * cxp + c * cyp + (y0 + y1) / 2
    a0 = math.atan2((yp - cyp) / ry, (xp - cxp) / rx)
    a1 = math.atan2((-yp - cyp) / ry, (-xp - cxp) / rx)
    da = a1 - a0
    if sweep and da < 0:
        da += 2 * math.pi
    elif not sweep and da > 0:
        da -= 2 * math.pi
    return [(cx + c * rx * math.cos(a0 + da * t / steps) - s * ry * math.sin(a0 + da * t / steps),
             cy + s * rx * math.cos(a0 + da * t / steps) + c * ry * math.sin(a0 + da * t / steps))
            for t in range(steps + 1)]


def outline(tag, a):
    """A shape's outline as points in its own coordinates (curves followed, not their control points)."""
    if tag in ("circle", "ellipse"):
        rx, ry = (a["r"], a["r"]) if tag == "circle" else (a["rx"], a["ry"])
        return [(a["cx"] + rx * math.cos(t * math.pi / 12), a["cy"] + ry * math.sin(t * math.pi / 12)) for t in range(24)]
    if tag == "rect":
        x, y, w, h = a["x"], a["y"], a["width"], a["height"]
        return [(x, y), (x + w, y), (x + w, y + h), (x, y + h)]
    toks = re.findall(r"[MLCAZ]|-?[0-9.]+", a["d"])
    pts, cmd, cur, start, i = [], "M", (0.0, 0.0), (0.0, 0.0), 0
    while i < len(toks):
        if toks[i] in "MLCAZ":
            cmd = toks[i]
            i += 1
            if cmd == "Z":
                cur = start
                continue
        n = {"M": 2, "L": 2, "C": 6, "A": 7}[cmd]
        v = [float(t) for t in toks[i:i + n]]
        i += n
        if cmd == "C":
            q = [cur, (v[0], v[1]), (v[2], v[3]), (v[4], v[5])]
            pts += [tuple((1 - t) ** 3 * q[0][k] + 3 * (1 - t) ** 2 * t * q[1][k] + 3 * (1 - t) * t * t * q[2][k]
                          + t ** 3 * q[3][k] for k in (0, 1)) for t in (j / 24 for j in range(25))]
        elif cmd == "A":
            pts += _arc_pts(cur[0], cur[1], v[0], v[1], v[2], int(v[3]), int(v[4]), v[5], v[6])
        cur = (v[-2], v[-1])
        pts.append(cur)
        if cmd == "M":
            start = cur
            cmd = "L"   # (more pairs after an M are lines)
    return pts


def extent(tag, a):
    """A shape's top and bottom in its own coordinates."""
    ys = [p[1] for p in outline(tag, a)]
    return min(ys), max(ys)


def placed(pts, transform):
    """Points moved by an SVG transform of translate() and rotate() steps (applied right to left, as SVG does)."""
    for step, args in reversed(re.findall(r"(translate|rotate)\(([^)]*)\)", transform or "")):
        v = [float(t) for t in args.replace(",", " ").split()]
        if step == "translate":
            pts = [(x + v[0], y + (v[1] if len(v) > 1 else 0.0)) for x, y in pts]
            continue
        c, s = math.cos(math.radians(v[0])), math.sin(math.radians(v[0]))
        ox, oy = (v[1], v[2]) if len(v) > 2 else (0.0, 0.0)
        pts = [(ox + c * (x - ox) - s * (y - oy), oy + s * (x - ox) + c * (y - oy)) for x, y in pts]
    return pts


def bounds(parts, line=LINE):
    """The drawn icon's box on the canvas, its rim included: (left, top, right, bottom)."""
    xs, ys = [], []
    for part in parts:
        tag, a, col = part[0], part[1], part[2]
        if col is None:   # (a highlight lies on a shape)
            continue
        if tag == "line":
            pts, pad = outline("path", a), (a["w"] + RIM_W) / 2
        else:
            pts, pad = placed(outline(tag, a), a.get("transform")), RIM_W / 2
        xs += [x - pad for x, _ in pts] + [x + pad for x, _ in pts]
        ys += [y - pad for _, y in pts] + [y + pad for _, y in pts]
    return min(xs), min(ys), max(xs), max(ys)


def view(parts, line=LINE):
    """The canvas window an icon is drawn through: one visual size for the set. An icon drawn smaller than FIT
    (its longest side, of the 128 canvas) is enlarged to it, up to FIT_GROW, and centred, so a thin cursor or a
    small sack sits as large as the barn and the coin beside it in the tool bar; larger ones are left as drawn."""
    left, top, right, bottom = bounds(parts, line)
    longest = max(right - left, bottom - top)
    if longest >= FIT:
        return "0 0 128 128"
    side = 128 * longest / min(FIT, longest * FIT_GROW)
    cx, cy = (left + right) / 2, (top + bottom) / 2
    return "%.1f %.1f %.1f %.1f" % (cx - side / 2, cy - side / 2, side, side)


# The lit gradient spans the shape's own height, in its coordinates (userSpaceOnUse): Godot's SVG renderer
# measures a curved path by its end points only, so a bounding-box gradient on a shape whose ends sit level (a
# body's dome, a bowl) had no height and drew nothing. Light from above: bright top, deep foot.
def grad(gid, col, top, bottom):
    return ('<linearGradient id="%s" gradientUnits="userSpaceOnUse" x1="0" y1="%.1f" x2="0" y2="%.1f">'
            '<stop offset="0" stop-color="%s"/><stop offset="0.5" stop-color="%s"/><stop offset="1" stop-color="%s"/>'
            '</linearGradient>') % (gid, top, bottom, shade(col, LIT), col, shade(col, -DEEP))


def attrs(a):
    return " ".join('%s="%s"' % (k.replace("_", "-"), v) for k, v in a.items())


# The set's look (the owner's pick, "soft lit"): no ink line and no sticker edge; each shape lit from above and
# rimmed in a darker shade of its own colour, the whole icon set on a soft shadow down and right, a gloss on top.
LIT, DEEP, RIM, RIM_W = 0.30, 0.26, 0.40, 3.0
SHADOW, SHADOW_AT = 0.22, (2.5, 5.0)
GLOSS = '<ellipse cx="48" cy="34" rx="28" ry="11" fill="#ffffff" fill-opacity="0.16" transform="rotate(-24 48 34)"/>'


def build(parts, line=LINE):
    defs, shadow, body = [], [], []
    for n, part in enumerate(parts):
        tag, a, col = part[0], part[1], part[2]
        if col is None:   # a highlight, or a flat mark (F)
            fill, ring = (part[4], part[5]) if len(part) > 4 else ("#ffffff", 0.0)
            op = part[3] * (0.55 if fill == INK else 1.0)
            if ring > 0.0:
                body.append('<%s %s fill="none" stroke="%s" stroke-width="%s" stroke-opacity="%s" stroke-linecap="round" '
                            'stroke-linejoin="round"/>' % (tag, attrs(a), fill, ring, op))
            elif a.get("d", "x"):
                body.append('<%s %s fill="%s" fill-opacity="%s"/>' % (tag, attrs(a), fill, op))
            continue
        if tag == "line":
            w = a["w"]
            if w < 1:   # facet lines: a thin darker shade
                body.append('<path d="%s" fill="none" stroke="%s" stroke-width="2.5" stroke-linecap="round" '
                            'stroke-opacity="0.6"/>' % (a["d"], shade(col, -RIM)))
                continue
            common = 'd="%s" fill="none" stroke-linecap="round" stroke-linejoin="round"' % a["d"]
            shadow.append('<path %s stroke="#000000" stroke-width="%.1f"/>' % (common, w + RIM_W))
            body.append('<path %s stroke="%s" stroke-width="%.1f"/>' % (common, shade(col, -RIM), w + RIM_W))
            body.append('<path %s stroke="%s" stroke-width="%.1f"/>' % (common, shade(col, LIT * 0.5), w - 1.0))
            continue
        gid = "g%d" % n
        defs.append(grad(gid, col, *extent(tag, a)))
        shadow.append('<%s %s fill="#000000" stroke="#000000" stroke-width="%.1f" stroke-linejoin="round"/>' % (tag, attrs(a), RIM_W + 2))
        body.append('<%s %s fill="url(#%s)" stroke="%s" stroke-width="%.1f" stroke-linejoin="round"/>' % (tag, attrs(a), gid, shade(col, -RIM), RIM_W))
    under = '<g transform="translate(%.1f %.1f)" opacity="%s">%s</g>' % (SHADOW_AT[0], SHADOW_AT[1], SHADOW, "".join(shadow))
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="%s" width="128" height="128">'
            '<defs>%s</defs>%s%s%s</svg>\n') % (view(parts, line), "".join(defs), under, "".join(body), GLOSS)


# Upgrade and repair (owner's picks B and B from a sheet, 23 Dec: they had no file and were drawn roughly in code): a
# house with an arrow rising by it, and a gear that has lost a tooth with a spanner on it (over a worn thing on the
# farm too: shaders/rust3d.gdshader).
def up_arrow(cx, top, w, h, stem):
    hw, sh, neck, foot = w / 2, stem / 2, top + w * 0.51, top + h
    return ("M%g %g L%g %g Q%g %g %g %g L%g %g L%g %g Q%g %g %g %g L%g %g Q%g %g %g %g L%g %g L%g %g Q%g %g %g %g Z" % (
        cx, top, cx + hw - 3, neck - 6, cx + hw + 3, neck + 3, cx + hw - 6, neck + 3, cx + sh, neck + 3,
        cx + sh, foot - 7, cx + sh, foot, cx + sh - 7, foot, cx - sh + 7, foot, cx - sh, foot, cx - sh, foot - 7,
        cx - sh, neck + 3, cx - hw + 6, neck + 3, cx - hw - 3, neck + 3, cx - hw + 3, neck - 6))


def upgrade_parts():
    t = "translate(54 74) scale(1.05)"
    return [P("path", "#fff0cf", d="M-34 -4 L34 -4 L34 42 L-34 42 Z", transform=t),
            P("path", "#e0503d", d="M0 -44 L48 0 C50 4 47 8 42 7 L0 -26 L-42 7 C-47 8 -50 4 -48 0 Z", transform=t),
            P("path", _WOOD, d="M-11 42 L-11 16 Q0 6 11 16 L11 42 Z", transform=t),
            HI("path", 0.45, d="M-3 -36 L-36 -5 L-31 -4 L2 -34 Z", transform=t),
            P("path", "#5cc23c", d=up_arrow(93, 24, 50, 84, 24)),
            HI("path", 0.55, d="M92 33 L78 46 L85 46 L92 42 Z")]


def broken_gear(cx, cy, big, small):
    """A gear's outline with one tooth gone and a jagged bite where it was, and that tooth lying loose beside it."""
    def at(a, r, x=cx, y=cy):
        return (x + math.cos(a) * r, y + math.sin(a) * r)
    gone, pts = -math.pi / 2 + math.pi / 8, []
    for k in range(1, 8):
        a = gone + math.pi * k / 4
        pts += [at(a - 0.2, small), at(a - 0.12, big), at(a + 0.12, big), at(a + 0.2, small)]
    pts += [at(gone - 0.42, small), at(gone - 0.25, small * 0.7), at(gone, small * 0.84), at(gone + 0.2, small * 0.62),
            at(gone + 0.42, small)]
    x, y = cx + 16, cy - 10
    loose = [at(gone - 0.3, small, x, y), at(gone - 0.12, big, x, y), at(gone + 0.12, big, x, y), at(gone + 0.3, small, x, y),
             at(gone + 0.12, small * 0.7, x, y), at(gone, small * 0.84, x, y), at(gone - 0.2, small * 0.68, x, y)]
    return poly(pts), poly(loose)


def repair_parts():
    whole, loose = broken_gear(56, 60, 46, 34)
    t = "translate(82 82) rotate(-40) scale(0.86)"
    spanner = ("M-9 -12 C-24 -18 -26 -42 -12 -50 L-12 -34 L0 -27 L12 -34 L12 -50 C26 -42 24 -18 9 -12 "
               "L8 34 C16 40 14 56 0 56 C-14 56 -16 40 -8 34 Z")
    return [P("path", "#aab6c1", d=whole), P("circle", "#eef1f4", cx=56, cy=60, r=13), P("path", "#aab6c1", d=loose),
            P("path", "#e0503d", d=spanner, transform=t), F("circle", "#5b6772", cx=0, cy=44, r=5.5, transform=t),
            HI("path", 0.55, d="M-4 -10 L0 -10 L0 30 L-4 30 Z", transform=t)]


ICONS["up"], ICONS["repair"] = upgrade_parts(), repair_parts()


def main():
    os.makedirs(OUT, exist_ok=True)
    for kind, parts in ICONS.items():
        with open(os.path.join(OUT, kind + ".svg"), "w") as f:
            f.write(build(parts, THIN.get(kind, LINE)))
        with open(os.path.join(OUT, kind + ".svg.import"), "w") as f:
            f.write('[remap]\n\nimporter="keep"\n')   # (read as the file itself, drawn at the size it is shown)
    print("%d icons" % len(ICONS))


if __name__ == "__main__":
    main()
