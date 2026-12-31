"""Anatomy the families share (9 Dec, learnt from the carved lion): a body reads as an animal when its muscles are
masses of their own, its joints show, its hair is locks and not a slab. Each helper returns shapes for a family's
list. `NEW` is off when ANIMAL_OLD is set, so a sheet can show the look before beside the look after."""
import os
import numpy as np
from .shapes import C, E, both


NEW = not os.environ.get("ANIMAL_OLD")


RES_FINE = 52     # cells along an animal with locks of hair (a horse): finer than shapes.RES, which the rest keep


MUSCLE_LIGHT = 1.07   # how much more light a muscle catches than the coat round it: a wash, never a border (skin.HARD)


LIGHT_HORSE = 40   # cells along a horse on a phone (owner, 10 Dec: only the horse family pays for its locks and joints)


def fine(res=None, light=None, **opt):
    """A family's options; `res` asks for a finer mesh than the rest (hair in locks needs it), `light` for more
    cells in the phone-weight mesh than the lightest that holds together."""
    if NEW and res:
        opt["res"] = res
    if NEW and light:
        opt["light"] = light
    return opt


def lit(col, coat, by=MUSCLE_LIGHT):
    """A muscle's colour: the coat a little lighter (a patterned coat keeps its pattern)."""
    coat = np.array(coat, float)
    by = 1 + (by - 1) * float(np.clip((0.95 - coat.mean()) / 0.5, 0.3, 1.0))   # (a pale coat has less room to lighten)
    return col if callable(col) else tuple(np.minimum(1, coat * by))


def _fetlock(lx, z, lr, legc, ank, foot):
    return (both(E, (lx, ank - 0.02, z - 0.03), (lr * 1.0, lr * 0.95, lr * 1.1), legc, k=0.06)
            + both(C, (lx, ank - 0.02, z), (lx, foot - 0.02, z + 0.05), lr * 0.72, lr * 0.82, legc, k=0.08))


def fore_leg(lx, top, mid, lz, lr, legc, foot=0.3, slim=0.78):
    """A front leg: a thick forearm, a knee that shows, a slim cannon, a fetlock and a pastern down to the hoof."""
    ank = foot + 0.22
    return (both(C, (lx, top, lz), (lx, mid, lz + 0.05), lr * 1.55, lr * 0.95, legc)
            + both(E, (lx, mid, lz + 0.08), (lr * 1.12, lr * 1.35, lr * 1.2), legc, k=0.07)
            + both(C, (lx, mid, lz + 0.05), (lx, ank, lz), lr * slim, lr * (slim - 0.08), legc, k=0.1)
            + _fetlock(lx, lz, lr, legc, ank, foot))


def hind_leg(lx, top, mid, lz, lr, legc, foot=0.3, back=0.26, rise=0.12, slim=0.84, toe=0.04):
    """A hind leg: a deep gaskin, a hock that angles back and shows, a slim cannon, a fetlock and a pastern."""
    ank = foot + 0.22; z = -lz - toe
    return (both(C, (lx, top, -lz), (lx, mid + rise, -lz - back), lr * 1.75, lr * 1.0, legc)
            + both(E, (lx, mid + rise + 0.03, -lz - back - 0.05), (lr * 1.05, lr * 1.35, lr * 1.2), legc, k=0.07)
            + both(C, (lx, mid + rise, -lz - back), (lx, ank, z - 0.02), lr * slim, lr * (slim - 0.14), legc, k=0.1)
            + _fetlock(lx, z, lr, legc, ank, foot))


def stick_leg(lx, top, z, lr, legc, foot, thick=1.35, slim=0.8, lean=0.03):
    """A short animal's leg: thick above, a knee that shows, slimmer below."""
    mid = foot + (top - foot) * 0.45
    return (both(C, (lx, top, z), (lx, mid, z + lean), lr * thick, lr * 0.98, legc)
            + both(E, (lx, mid, z + lean + 0.03), (lr * 1.1, lr * 1.2, lr * 1.15), legc, k=0.07)
            + both(C, (lx, mid, z + lean), (lx, foot, z), lr * slim, lr * slim, legc, k=0.1))


def muscles(rx, ry, rz, yb, lx, lz, lr, bodyc, coat):
    """The shoulder and the haunch as masses of their own, catching the light, and a breast between the forelegs."""
    c = lit(bodyc, coat)
    return (both(E, (rx * 0.66, yb + ry * 0.02, rz * 0.7), (rx * 0.5, ry * 0.8, 0.52), c, k=0.08)
            + both(E, (lx * 1.08, yb - ry * 0.1, -lz + 0.1), (lr * 2.1, ry * 0.86, 0.62), c, k=0.08)
            + [E((0, yb - ry * 0.12, rz * 0.97), (rx * 0.62, ry * 0.62, 0.36), bodyc, k=0.12)])


def dog_hind(lx, top, z, lr, col, foot):
    """A dog's hind leg: a thigh that runs forward to the stifle, back to a hock that shows, then straight down."""
    tall = top - foot
    # (a gentle angle, not a crouch: owner, 17 Dec, "the dogs' legs are bent and it looks bad")
    stifle = (lx, top - tall * 0.42, z + 0.06); hock = (lx, foot + tall * 0.3, z - 0.05)
    return (both(C, (lx, top, z - 0.04), stifle, lr * 1.75, lr * 1.2, col)
            + both(C, stifle, hock, lr * 1.15, lr * 0.82, col, k=0.12)
            + both(E, (lx, hock[1], hock[2] - 0.03), (lr * 0.95, lr * 1.1, lr * 1.05), col, k=0.06)
            + both(C, hock, (lx, foot, z + 0.03), lr * 0.8, lr * 0.78, col, k=0.1))


def topline(rx, ry, rz, yb, bodyc, hooks=0.3):
    """A big animal's back: a spine that shows, withers over the shoulders, the hooks of the hips and the pin bones."""
    return ([C((0, yb + ry * 0.99, -rz * 0.82), (0, yb + ry * 1.0, rz * 0.5), 0.15, 0.2, bodyc, k=0.12),
             E((0, yb + ry * 1.0, rz * 0.5), (rx * 0.42, 0.24, 0.42), bodyc, k=0.14)]
            + both(E, (rx * 0.66, yb + ry * 0.7, -rz * 0.5), (hooks, hooks * 0.8, hooks * 1.2), bodyc, k=0.07)
            + both(E, (rx * 0.32, yb + ry * 0.66, -rz * 0.93), (hooks * 0.66, hooks * 0.66, hooks * 0.72), bodyc, k=0.07))


def strands(root, ends, r0, r1, col, k=0.04):
    """Hair as locks: one tapered strand from `root` to each of `ends`, each kept its own."""
    return [C(root, e, r0, r1, col, k=k) for e in ends]


def toned(front, back, z0):
    """A colour for a face: `back` behind the depth `z0`, `front` before it (a muzzle's own colour stays on the muzzle)."""
    def f(P):
        a, b = (c(P) if callable(c) else np.array(c, float)[None, :] for c in (front, back))
        return np.where((P[:, 2] > z0)[:, None], a, b)
    return f


def run(a, b, ra, rb, col, n=4, k=0.14, rx=0.5):
    """A face's run from its brow `a` to its nose `b` ((y, z) each): one mass that narrows from half width and height
    `ra` to `rb`, so the nose grows out of the forehead instead of being stuck on it (owner, 31 Dec)."""
    out = []; a, b = np.array(a, float), np.array(b, float); step = np.linalg.norm(b - a) / max(1, n - 1)
    for i in range(n):
        f = i / (n - 1); p = a + (b - a) * f; w = ra[0] + (rb[0] - ra[0]) * f; h = ra[1] + (rb[1] - ra[1]) * f
        out.append(E((0, p[0], p[1]), (w, h, max(step * 0.95, h * 0.8)), col, head=True, rx=rx, k=k))
    return out
