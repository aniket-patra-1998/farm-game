"""The drawing kit behind the item pictures (tools/make_item_icons.py): shapes, colours and the sticker look.

The look is the one the owner picked from a sheet of three (2 Dec: the pictures made from the 3D models "are
awful"): flat colour with one crisp shade and one crisp light, a dark ink outline, a white sticker edge and a
small shadow under it, the HUD buttons' own look. Only what the game's SVG reader draws is used (no filters): the
white edge and the shadow are the same shapes drawn fat underneath.
"""
import math

INK = "#4a2c17"
LINE = 11.0      # the ink outline's width, of a drawing 512 across
RIM = 9.0        # the white edge outside it
DROP = 10.0      # how far down the shadow under the sticker shows
BOX = 512


def rgb(c):
    return tuple(int(c[i:i + 2], 16) for i in (1, 3, 5))


def mix(a, b, s):
    return "#%02x%02x%02x" % tuple(round(x + (y - x) * s) for x, y in zip(rgb(a), rgb(b)))


def shade(c, kept):
    return mix(c, "#000000", 1 - kept)


def tint(c, s):
    return mix(c, "#ffffff", s)


def ell(cx, cy, rx, ry, rot=0):
    a = math.radians(rot)
    dx, dy = rx * math.cos(a), rx * math.sin(a)
    return "M%.1f %.1f A%s %s %s 1 0 %.1f %.1f A%s %s %s 1 0 %.1f %.1f Z" % (
        cx - dx, cy - dy, rx, ry, rot, cx + dx, cy + dy, rx, ry, rot, cx - dx, cy - dy)


def circ(cx, cy, r):
    return ell(cx, cy, r, r)


def rrect(x0, y0, x1, y1, r=0):
    if r <= 0:
        return "M%s %s L%s %s L%s %s L%s %s Z" % (x0, y0, x1, y0, x1, y1, x0, y1)
    return ("M%s %s L%s %s Q%s %s %s %s L%s %s Q%s %s %s %s L%s %s Q%s %s %s %s L%s %s Q%s %s %s %s Z" % (
        x0 + r, y0, x1 - r, y0, x1, y0, x1, y0 + r, x1, y1 - r, x1, y1, x1 - r, y1, x0 + r, y1, x0, y1, x0, y1 - r,
        x0, y0 + r, x0, y0, x0 + r, y0))


def poly(*pts):
    return "M" + " L".join("%.1f %.1f" % (x, y) for x, y in pts) + " Z"


def leaf(cx, cy, tx, ty, w):
    """A leaf from its stalk (cx, cy) to its tip, `w` half its width."""
    dx, dy = tx - cx, ty - cy
    n = math.hypot(dx, dy) or 1.0
    nx, ny = -dy / n * w, dx / n * w
    mx, my = cx + dx * 0.45, cy + dy * 0.45
    return "M%.1f %.1f Q%.1f %.1f %.1f %.1f Q%.1f %.1f %.1f %.1f Z" % (
        cx + nx * 0.4, cy + ny * 0.4, mx + nx * 1.5, my + ny * 1.5, tx, ty, mx - nx * 1.5, my - ny * 1.5,
        cx - nx * 0.4, cy - ny * 0.4)


def star(cx, cy, big, small, n=5, turn=-90):
    pts = []
    for k in range(n * 2):
        a = math.radians(turn + 180.0 * k / n)
        r = big if k % 2 == 0 else small
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    return poly(*pts)


def petals(cx, cy, reach, r, n=5, turn=0.3):
    """Round petals in a ring (drawn as one shape by `Icon.part`)."""
    return [circ(cx + reach * math.cos(turn + 2 * math.pi * k / n), cy + reach * math.sin(turn + 2 * math.pi * k / n), r)
            for k in range(n)]


class _Placed:
    def __init__(self, icon, tf):
        self.icon = icon
        self.tf = tf

    def __enter__(self):
        self.marks = (len(self.icon.rim), len(self.icon.body))

    def __exit__(self, *_):
        for layer, mark in ((self.icon.rim, self.marks[0]), (self.icon.body, self.marks[1])):
            layer[mark:] = ['<g transform="%s">%s</g>' % (self.tf, "".join(layer[mark:]))]


def stone(c):
    """`c` as carved stone: the grey a colour that dark or that light becomes."""
    r, g, b = rgb(c)
    return mix("#6f7378", "#d6d9dc", (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255.0)


def flowery(c):
    """Whether `c` is a petal's colour: strong, and neither leaf green nor wood brown nor white."""
    import colorsys
    r, g, b = (x / 255.0 for x in rgb(c))
    h, sat, val = colorsys.rgb_to_hsv(r, g, b)
    hue = h * 360.0
    return sat > 0.3 and not 65 <= hue <= 170 and not (15 <= hue <= 45 and val < 0.62)


class Icon:
    """One picture being drawn: parts are laid on in order, back to front."""

    def __init__(self):
        self.defs = []
        self.rim = []
        self.body = []
        self.n = 0
        self.stack = []
        self.wash = None   # a colour -> colour rule laid over every part drawn (a statue: stone, by how light each part was)

    def _id(self):
        self.n += 1
        return "c%d" % self.n

    def at(self, x, y, s=1.0, rot=0.0):
        """`with p.at(x, y, s, rot):` what is drawn inside is drawn about (x, y), `s` times its size, turned."""
        return _Placed(self, "translate(%.1f %.1f) rotate(%.1f) scale(%.3f)" % (x, y, rot, s))

    def about(self, x, y, s):
        """`with p.about(x, y, s):` what is drawn inside is scaled by `s` with (x, y) held still."""
        return _Placed(self, "translate(%.1f %.1f) scale(%.3f) translate(%.1f %.1f)" % (x, y, s, -x, -y))

    def ball(self, x, y, r, c, line=0.8, shine=True):
        """A round thing: shaded low on its right, a shine high on its left."""
        self.part(circ(x, y, r), c, dark=[ell(x + r * 0.5, y + r * 0.55, r * 0.95, r * 0.85)],
                  gloss=[(x - r * 0.36, y - r * 0.38, r * 0.16, r * 0.27, 35)] if shine else (), line=line)

    def eyes(self, y, xs, r=13, white=True):
        """A pair of eyes at height y: a white with a dark pupil and a glint (or the pupil alone)."""
        for x in xs:
            if white:
                self.part(ell(x, y, r * 1.45, r * 1.8), "#ffffff", line=0.45)
            self.part(ell(x + (r * 0.12 if white else 0), y + r * 0.2, r * 0.95, r * 1.25), "#2b201d",
                      gloss=[(x - r * 0.25, y - r * 0.4, r * 0.34, r * 0.45, 0)], line=0)

    def part(self, ds, c, inside=(), dark=(), light=(), gloss=(), tf="", line=1.0, **_):
        """A shape (or several drawn as one) in colour `c`: `inside` are flat details (path, colour[, opacity]),
        `dark` and `light` its shade and lit patches, `gloss` shines (cx, cy, rx, ry, turn); all cut to the shape.
        `line` scales its outline (0: none)."""
        if isinstance(ds, str):
            ds = [ds]
        if self.wash:
            c = self.wash(c)
            inside = [(it[0], self.wash(it[1])) + tuple(it[2:]) for it in inside]
        w = LINE * line
        open_g = '<g transform="%s">' % tf if tf else "<g>"
        g = [open_g]
        self.rim.append(open_g + "".join(
            '<path d="%s" stroke-width="%.1f" stroke-linejoin="round"/>' % (
                d, (2 * w if len(ds) > 1 else w) + 2 * RIM) for d in ds) + "</g>")
        many = len(ds) > 1
        if many and w:
            for d in ds:
                g.append('<path d="%s" fill="%s" stroke="%s" stroke-width="%.1f" stroke-linejoin="round"/>' % (
                    d, INK, INK, 2 * w))
        for d in ds:
            g.append('<path d="%s" fill="%s"/>' % (d, c))
        if inside or dark or light or gloss:
            cid = self._id()
            self.defs.append('<clipPath id="%s">%s</clipPath>' % (cid, "".join('<path d="%s"/>' % d for d in ds)))
            g.append('<g clip-path="url(#%s)">' % cid)
            for it in inside:   # (path, colour[, opacity[, width: a stroke, not a fill]])
                if len(it) > 3:
                    g.append('<path d="%s" fill="none" stroke="%s" stroke-opacity="%s" stroke-width="%s" '
                             'stroke-linecap="round"/>' % (it[0], it[1], it[2], it[3]))
                    continue
                g.append('<path d="%s" fill="%s" fill-opacity="%s"/>' % (it[0], it[1], it[2] if len(it) > 2 else 1))
            for d in dark:
                g.append('<path d="%s" fill="%s" fill-opacity=".55"/>' % (d, shade(c, 0.62)))
            for d in light:
                g.append('<path d="%s" fill="%s" fill-opacity=".6"/>' % (d, tint(c, 0.4)))
            for cx, cy, rx, ry, rot in gloss:
                g.append('<path d="%s" fill="#ffffff" fill-opacity=".9"/>' % ell(cx, cy, rx, ry, rot))
            g.append("</g>")
        if not many and w:
            g.append('<path d="%s" fill="none" stroke="%s" stroke-width="%.1f" stroke-linejoin="round"/>' % (
                ds[0], INK, w))
        g.append("</g>")
        self.body.append("".join(g))

    def line(self, d, c, width, tf="", edge=True):
        """A stroke `width` wide; `edge`: with the ink outline round it (a stalk), not a mark on a shape."""
        if self.wash:
            c = self.wash(c)
        open_g = '<g transform="%s">' % tf if tf else "<g>"
        common = 'd="%s" fill="none" stroke-linecap="round" stroke-linejoin="round"' % d
        g = open_g
        if edge:
            self.rim.append('%s<path %s stroke-width="%.1f"/></g>' % (open_g, common, width + LINE * 1.6 + 2 * RIM))
            g += '<path %s stroke="%s" stroke-width="%.1f"/>' % (common, INK, width + LINE * 1.6)
        g += '<path %s stroke="%s" stroke-width="%.1f"/></g>' % (common, c, width)
        self.body.append(g)

    def svg(self, view=(0, 0, BOX, BOX), px=128):
        """The file's text. The white edge is the parts' own outlines drawn fat, and the shadow the same again a
        little lower (kept once and used twice)."""
        return ('<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="%d" '
                'height="%d" viewBox="%.0f %.0f %.0f %.0f"><defs>%s<g id="rim">%s</g></defs>'
                '<use xlink:href="#rim" y="%s" fill="#3a2414" stroke="#3a2414" opacity=".18"/>'
                '<use xlink:href="#rim" fill="#ffffff" stroke="#ffffff"/>%s</svg>\n' % (
                    px, px, view[0], view[1], view[2], view[3], "".join(self.defs), "".join(self.rim), DROP,
                    "".join(self.body)))
