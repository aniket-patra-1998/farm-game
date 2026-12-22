"""A bird's wings, spread (owner, 23 Dec: the flap "looks bad and stiff"): an arm and a hand of long feathers with short
ones lying over their roots, on both sides. Folded they are drawn in small inside the body, under the folded wing that
is seen; the moves unfold them and carry them through a beat, the hand bending at the wrist a little behind the arm."""
import numpy as np

# The four points of a beat the game goes round (WingBeat): the angles of the arm and of the hand over level (degrees),
# how far each is swept back, how long the wing is, and how wide its hand's feathers are spread.
BEAT = {"wing_flap": dict(arm=48, hand=70, sweep=(0.0, 0.1), long=0.98, wide=0.9),      # the top
        "wing_down": dict(arm=4, hand=32, sweep=(-0.12, -0.05), long=1.06, wide=1.0),   # half down: the tips bent up by the air
        "wing_low": dict(arm=-34, hand=-22, sweep=(-0.15, 0.05), long=0.98, wide=0.92),  # the bottom
        "wing_lift": dict(arm=24, hand=-30, sweep=(0.1, 0.75), long=0.74, wide=0.55)}    # half up: the wrist leads, the hand half shut
SPAN = 3.5               # a spread wing's length, of the folded one's half length
WRIST = 0.46             # where the hand begins, of the span
FOLD = (0.22, 0.17, 0.08)  # how small it is drawn in, along, across and through
PITCH = 0.12             # the hind edge hangs this much lower than the fore edge
PLAIN = [[0, 1, 2], [1, 3, 2], [2, 3, 6]]
DARK, LIGHT = 0.8, 1.1   # the long feathers' ends, and the short ones over them, against the wing's own colour


def _feathers():
    """[(hand?, root (out, back) of the span, angle back from straight out, length, half width, lift, tone)]"""
    out = []
    for i in range(5):                                    # the arm's long feathers, straight back
        u = i / 4.0; out.append((False, (0.04 + 0.40 * u, 0.05), np.radians(96 - 10 * u), 0.43 + 0.05 * u, 0.07, 0.0, DARK + 0.08))
    for i in range(7):                                    # the hand's, fanned from back to straight out
        u = i / 6.0; out.append((True, (0.47 + 0.10 * u, 0.045 - 0.03 * u), np.radians(84 - 72 * u), 0.47 + 0.07 * np.sin(np.pi * min(u * 1.2, 1)), 0.062, 0.004 * i, DARK))
    for i in range(5):                                    # short ones over the arm's roots
        u = i / 4.0; out.append((False, (0.03 + 0.41 * u, 0.0), np.radians(94 - 8 * u), 0.25, 0.066, 0.022, LIGHT))
    for i in range(4):                                    # ..and over the hand's
        u = i / 3.0; out.append((True, (0.47 + 0.09 * u, 0.0), np.radians(80 - 62 * u), 0.27, 0.056, 0.026, LIGHT - 0.04))
    return out


def _leaf(root, angle, long, half, lift):
    """One feather: narrow at its root, widest well along, a round end curved a little down (PLAIN: a pointed one, for
    those half hidden and the undersides). (points in out, back, up)"""
    d = np.array([np.cos(angle), np.sin(angle)]); n = np.array([-d[1], d[0]]); pts = []
    for along, wide, down in ((0.0, 0.55, 0.0), (0.0, -0.55, 0.0), (0.62, 1.0, 0.006), (0.62, -1.0, 0.006), (0.9, 0.66, 0.02), (0.9, -0.66, 0.02), (1.0, 0.0, 0.03)):
        p = np.array(root) + d * along * long + n * wide * half; pts.append([p[0], p[1], lift - down])
    return np.array(pts), [[0, 1, 2], [1, 3, 2], [2, 3, 4], [3, 5, 4], [4, 5, 6]]


def _frame(side, angle, sweep):
    """The spread wing's own axes in the model's: out, back and up."""
    a = np.radians(angle); out = np.array([side * np.cos(a), np.sin(a), -sweep]); out /= np.linalg.norm(out)
    back = np.array([0.0, -PITCH, -1.0]); up = np.cross(out, back) * side
    return out, back, up / np.linalg.norm(up)


def _map(at, out, back, up, frm):
    """The 4x4 that takes the wing's (out, back, up) from `frm` along it to the model, its `frm` at `at`."""
    M = np.eye(4); M[:3, 0], M[:3, 1], M[:3, 2] = out, back, up; M[:3, 3] = at - out * frm
    return M


def spread(a, W, rig, owner):
    """The model `a` and its weights with its wings' feathers added after everything else (from a["wings"] on), folded
    away; a["wing_moves"]: [(move, points, 4x4)] for each half of each wing through BEAT (export._part_moves)."""
    shapes = [s for s in a["shapes"] if s.get("part") == "wing" and s["kind"] == "ell"][:2]
    if rig["kind"] != "bird" or len(shapes) < 2:
        return a, W
    parts = np.array([s.get("part") or "" for s in a["shapes"]])[owner]; body = a["T"][:a["nbody"]]
    parts = np.concatenate([parts, np.full(len(a["V"]) - len(parts), "")])   # (only the skin's points have an owner)
    worn = np.nonzero((parts[body] == "wing").any(1))[0]
    if len(worn) < 4:
        return a, W
    where = a["V"][body[worn]].mean(1); cols = np.array([a["C"][t] for t in worn], float)
    V, N, T, C, moves, base = [], [], [], [], [], len(a["V"])
    for s in shapes:
        c, r = np.array(s["c"], float), np.array(s["r"], float); side = np.sign(c[0]); long = SPAN * r[2]
        root = np.array([c[0] * 0.86, c[1] + 0.35 * r[1], c[2] + 0.55 * r[2]])
        fold = _map(root, np.array([0, 0, -FOLD[0]]), np.array([0, -FOLD[1], 0]), np.array([-side * FOLD[2], 0, 0]), 0.0)
        near = worn[np.sign(where[:, 0]) == side]; at = where[np.sign(where[:, 0]) == side]; col = cols[np.sign(where[:, 0]) == side]
        if not len(near):
            return a, W
        halves = {False: [], True: []}
        for hand, foot, angle, length, half, lift, tone in _feathers():
            pts, tris = _leaf(foot, angle, length, half, lift); pts = pts * long
            # (its colour is the folded wing's where it would lie, so a bar, a galaxy or a rainbow goes on along it)
            u = foot[0] / 0.6; k = np.argmin(np.abs((c[2] + r[2] * (0.6 - 1.2 * u)) - at[:, 2]) + 0.4 * np.abs(at[:, 1] - c[1]))
            first = base + len(V)
            for under in ((False, True) if lift < 0.02 else (False,)):   # (seen from below too)
                n = np.array([0, 0, -1.0 if under else 1.0]); f0 = base + len(V)
                V += [(fold @ np.append(p - n * (0.0 if not under else 0.002 * long), 1))[:3] for p in pts]
                N += [fold[:3, :3] @ (n + np.array([0.0, 0.25, 0.0])) for _ in pts]
                tris = PLAIN if under or lift >= 0.02 else tris
                T += [[f0 + i for i in (t if not under else t[::-1])] for t in tris]
                C += [tuple(np.clip(col[k] * (tone if i < 2 else tone * 0.94), 0, 1)) for i in range(len(tris))]
            halves[hand] += list(range(first, base + len(V)))
        back_to = np.linalg.inv(fold)
        for name, b in BEAT.items():
            out, back, up = _frame(side, b["arm"], b["sweep"][0])
            moves.append((name, np.array(halves[False]), _map(root, out * b["long"], back, up, 0.0) @ back_to))
            wrist = root + out * b["long"] * WRIST * long
            out, back, up = _frame(side, b["hand"], b["sweep"][1])
            moves.append((name, np.array(halves[True]), _map(wrist, out * b["long"], back * b["wide"], up, WRIST * long) @ back_to))
    n = len(V); more = np.zeros((n, W.shape[1])); more[:, 0] = 1.0
    out = dict(a, V=np.vstack([a["V"], V]), vn=np.vstack([a["vn"], N]), T=np.vstack([a["T"], T]), C=list(a["C"]) + C,
               bake=np.vstack([a["bake"], np.ones((n, a["bake"].shape[1]))]), wings=base, wing_moves=moves)
    if "locks" in a:
        out["loose"] = np.concatenate([a["loose"], np.zeros(n)])
    return out, np.vstack([W, more])
