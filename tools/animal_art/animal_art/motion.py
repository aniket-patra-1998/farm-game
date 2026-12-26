"""The game's own animation maths (scripts/world3d/animal_3d.gd, AnimalArt, AnimalBehaviour), played on the new models.
Axes here: forward +z, up +y."""
import numpy as np
import math


STRIDE, STANCE, LIFT, SWAY = 0.7, 0.62, 0.3, 0.045          # the game's own numbers


# How each family walks (owner, 22 Dec: the ducks' waddle was liked, "can we make unique animations for others?"): one
# row of numbers a family, all in the eight walk frames of its file, so a walk of its own costs the game nothing.
#   phase: which feet go together; reach, lift: how far and high a foot goes, of the leg; rise: the body's bounce twice a
#   cycle, of the leg; roll, twist, nod: the body's sway over each side, turn to the stepping foot and rock from end
#   to end (radians); bob: the head's nod at each step and sway: its swing from side to side (radians); wag: the
#   tail's swing, up: the tail held up (radians); hold: the head carried higher (of the body's height).
WALK4 = {"hind_far": 0.5, "fore_far": 0.75, "hind_near": 0.0, "fore_near": 0.25}   # a walk: one foot after another
TROT = {"hind_far": 0.5, "fore_far": 0.0, "hind_near": 0.0, "fore_near": 0.5}      # corners together
PACE = {"hind_far": 0.5, "fore_far": 0.58, "hind_near": 0.0, "fore_near": 0.08}    # a side together, as camels go
GAITS = {
    # a heavy roll from side to side, the head nodding low at each step, the tail swinging
    "cow": dict(phase=WALK4, reach=0.72, lift=0.24, rise=0.05, roll=0.15, twist=0.06, nod=0.05, bob=0.26, sway=0.12, wag=0.7),
    # a proud trot: knees high, head and tail up
    "horse": dict(phase=TROT, reach=1.0, lift=0.75, rise=0.24, roll=0.02, twist=0.0, nod=0.06, bob=0.14, sway=0.0, wag=0.3, up=0.7, hold=0.22),
    # short stubborn steps, the big head pumping up and down
    "donkey": dict(phase=WALK4, reach=0.55, lift=0.40, rise=0.08, roll=0.06, twist=0.10, nod=0.09, bob=0.42, sway=0.0, wag=0.4),
    # bouncy, woolly, on short quick legs
    "sheep": dict(phase=TROT, reach=0.62, lift=0.45, rise=0.17, roll=0.05, twist=0.06, nod=0.05, bob=0.10, sway=0.0, wag=0.6),
    # neat and light on its feet, a foot at a time, its back level and its head carried steady (it sprang along with
    # its whole body thrown up at every step: owner, 23 Dec, "very cartoonish"; its leaps are its dash and its trick)
    "goat": dict(phase=WALK4, reach=0.86, lift=0.44, rise=0.05, roll=0.035, twist=0.045, nod=0.022, bob=0.10, sway=0.0, wag=0.45, up=0.45, hold=0.08),
    # a calf, lamb, piglet or foal: a quick light trot on springy legs, head and tail up, nothing swinging about
    "young": dict(phase=TROT, reach=0.88, lift=0.58, rise=0.15, roll=0.025, twist=0.05, nod=0.03, bob=0.07, sway=0.0, wag=0.8, up=0.5, hold=0.10),
    # trots with its rump swinging one way and its snout the other
    "pig": dict(phase=TROT, reach=0.66, lift=0.42, rise=0.14, roll=0.13, twist=0.15, nod=0.03, bob=0.0, sway=0.10, wag=1.0),
    # both legs of a side together, as camels go: it rocks like a boat, the long neck swaying over it
    "camelid": dict(phase=PACE, reach=0.85, lift=0.40, rise=0.08, roll=0.20, twist=0.04, nod=0.03, bob=0.10, sway=0.42, wag=0.3, hold=0.10),
    # a light trot, its whole back end wagging
    "dog": dict(phase=TROT, reach=0.95, lift=0.50, rise=0.22, roll=0.03, twist=0.15, nod=0.05, bob=0.08, sway=0.08, wag=1.2, up=0.2),
    # -- the forest's --
    # a prowl: long low steps, the shoulders rolling under a head carried low and quite still, the tail swinging slowly
    # (flex: how far the hindquarters swing against the fore, radians; blade: how far each shoulder rises over the foot it
    #  stands on, of the leg; wave: how far the tail's middle and end swing after its root; droop: how far a lifted paw folds)
    "cat": dict(phase=WALK4, reach=1.02, lift=0.3, rise=0.03, roll=0.05, twist=0.09, nod=0.02, bob=0.05, sway=0.0, wag=0.4, hold=-0.2, flex=0.17, blade=0.1, wave=0.5, droop=1.0),
    # he walks like a king: the same long step, his head up, the mane rolling with him
    "lion": dict(phase=WALK4, reach=0.94, lift=0.28, rise=0.04, roll=0.07, twist=0.07, nod=0.03, bob=0.1, sway=0.05, wag=0.35, hold=0.04, flex=0.14, blade=0.09, wave=0.45, droop=0.9),
    # a quick light trot on neat feet, its brush floating out level behind
    "fox": dict(phase=TROT, reach=0.95, lift=0.5, rise=0.14, roll=0.02, twist=0.05, nod=0.03, bob=0.04, sway=0.0, wag=0.3, up=0.35, hold=-0.05, flex=0.1, blade=0.04, wave=0.3, droop=1.1),
    # a long easy lope that could go all day, its head level with its back
    "wolf": dict(phase=TROT, reach=1.05, lift=0.38, rise=0.12, roll=0.03, twist=0.04, nod=0.03, bob=0.06, sway=0.0, wag=0.2, up=0.15, hold=-0.18, flex=0.09, blade=0.06, wave=0.22, droop=1.0),
    # a light springing trot, corners together, each foot flicked up and set down softly, head and tail up
    "deer": dict(phase=TROT, reach=1.0, lift=0.62, rise=0.2, roll=0.015, twist=0.02, nod=0.035, bob=0.07, sway=0.0, wag=0.3, up=0.5, hold=0.12, flex=0.05, blade=0.03, wave=0.1),
    # long unhurried strides on long legs, its back level, the heavy head nodding a little at each
    "moose": dict(phase=WALK4, reach=0.7, lift=0.32, rise=0.03, roll=0.03, twist=0.03, nod=0.015, bob=0.12, sway=0.0, wag=0.25, flex=0.06, blade=0.07, wave=0.1),
    # a heavy plod, a foot at a time, flat on its big paws, its shoulders rolling and its low head swaying slowly
    "elephant": dict(phase=WALK4, reach=0.62, lift=0.17, rise=0.02, roll=0.04, twist=0.025, nod=0.02, bob=0.05, sway=0.05, wag=0.35, flex=0.03, blade=0.05, wave=0.1),
    # a side together, slow and long, the neck rocking with it
    "giraffe": dict(phase=PACE, reach=0.54, lift=0.2, rise=0.025, roll=0.02, twist=0.015, nod=0.03, bob=0.07, sway=0.0, wag=0.35, flex=0.03, blade=0.05, wave=0.1),
    "zebra": dict(phase=TROT, reach=0.85, lift=0.5, rise=0.13, roll=0.015, twist=0.02, nod=0.04, bob=0.1, sway=0.0, wag=0.5, flex=0.04, blade=0.03, wave=0.1),
    # heavy and short in the leg
    "hippo": dict(phase=WALK4, reach=0.66, lift=0.24, rise=0.03, roll=0.05, twist=0.04, nod=0.02, bob=0.06, sway=0.04, wag=0.6, flex=0.05, blade=0.05, wave=0.0),
    "bear": dict(phase=WALK4, reach=0.76, lift=0.24, rise=0.03, roll=0.07, twist=0.06, nod=0.02, bob=0.07, sway=0.12, wag=0.0, hold=-0.06, flex=0.13, blade=0.12, wave=0.0, droop=0.7),
    # a hunched bustle, its ringed tail swishing
    "raccoon": dict(phase=PACE, reach=0.7, lift=0.4, rise=0.1, roll=0.09, twist=0.1, nod=0.06, bob=0.06, sway=0.08, wag=0.5, hold=-0.05, flex=0.16, blade=0.05, wave=0.45, droop=0.8),
    # tiny shuffling steps on feet set right under it: the sway is all in its body (WADDLE_ROLL)
    # long slow steps, the foot drawn up high out of the water
    "wader": dict(reach=0.42, lift=0.42, rise=0.02, roll=0.02, twist=0.02, nod=0.05, bob=0.0, thrust=0.35, wag=0.1),
    "penguin": dict(reach=0.5, lift=0.34, rise=0.08, bob=0.0, thrust=0.1, wag=0.2),
    # a strut: high feet, the head held still and thrust forward at each step
    "chicken": dict(reach=0.95, lift=0.95, rise=0.16, roll=0.09, twist=0.10, nod=0.14, bob=0.0, thrust=0.85, wag=0.2),
    # a slow swagger, its great fan swinging
    "turkey": dict(reach=0.75, lift=0.75, rise=0.10, roll=0.22, twist=0.18, nod=0.08, bob=0.0, thrust=0.6, wag=0.35),
}
QUAD_PHASE = {"hind_far": 0.5, "fore_far": 0.75, "hind_near": 0.0, "fore_near": 0.25}


BIRD_PHASE = {"far": 0.0, "near": 0.5}


GRAZE_PITCH = 0.9        # how far the head tips down to graze or peck (the game's 1.2 less its resting tilt)


NOSE_CLEAR = 0.1         # the muzzle stops this far above the grass


GRAZE_DIP = 0.07         # how far a four-legged animal's body tips forward while its head is down


WADDLE_ROLL = 0.27       # a duck's or goose's roll over each foot as it walks (radians; owner, 17 Dec: "goofy, swaying")
WADDLE_TWIST = 0.09      # ..its body turning a little toward the stepping foot
WADDLE_WAG = 0.4         # ..and its tail wagging against the roll
PECK_TIP = 0.42          # how far a bird's whole body tips forward to peck (the game uses 0.12; more suits a short neck)


# A hopper's going, a rabbit's (owner, 26 Dec: it had a cow's walk, lifted up and down, "stiff and heavy"). One hop a
# cycle: both hind feet push off together, it stretches out, comes down on its front feet, and its hind feet swing
# through past them into a crouch, its back rounded, for the next. Each row: how far through the hop, its nose down
# (radians), its length, its height (of its leg), its front feet from where they stand (forward, up), its hind feet the
# same (in its leg's lengths), its ears (radians, back is less than 0). In the air until HOP_AIR (the game's
# AnimalBehaviour.HOP_AIR, which lifts it: the move `hop`); from there its feet hold the ground as it goes over them,
# HOP_STRIDE leg's lengths a hop.
HOP_AIR = 0.62
HOP_STRIDE = 2.6
HOP = [
    (0.00, -0.20, 1.08, 0.08, 0.04, 0.38, -0.70, 0.00, -0.25),   # (pushing off)
    (0.12, -0.24, 1.14, 0.06, 0.35, 0.50, -0.90, 0.30, -0.55),   # (stretched out)
    (0.31, -0.02, 1.08, 0.02, 0.75, 0.45, -0.60, 0.48, -0.45),   # (at the top)
    (0.48, 0.16, 0.98, 0.00, 0.90, 0.18, -0.05, 0.45, -0.20),     # (reaching for the ground)
    (0.62, 0.20, 0.89, -0.14, 0.75, 0.00, 0.30, 0.00, 0.12),     # (down, its hind feet through)
    (0.80, 0.02, 0.86, -0.30, 0.28, 0.00, -0.17, 0.00, 0.10),    # (crouched, its back round)
]
HOP_HEAD = 0.75          # how much of its body's tipping its head does not follow
HOP_RISE, HOP_FEET = 0.95, 0.85   # at the top of a hop its body is this far up, and its feet (its leg's lengths)


def hop_at(u):
    """HOP's row at `u` of the hop, eased between (a cycle: the last runs into the first)."""
    from scipy.interpolate import PchipInterpolator
    rows = np.array(HOP); n = len(rows); around = np.vstack([rows[-2:] - np.eye(1, rows.shape[1]), rows, rows[:2] + np.eye(1, rows.shape[1])])
    return PchipInterpolator(around[:, 0], around[:, 1:])(u % 1.0)


def sstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def foot_offset(u, reach, lift):
    if u < STANCE:
        return (0.5 - u / STANCE) * reach, 0.0
    s = (u - STANCE) / (1 - STANCE)
    return (-0.5 + sstep(0, 1, s)) * reach, math.sin(math.pi * s) * lift


def joint(hip, foot, a, b, bend):
    """Two-bone limb in the side view (forward, up). bend +1: joint behind (hock), -1: in front (knee)."""
    d = foot - hip; L = np.linalg.norm(d); dist = min(max(L, 1e-3), a + b - 1e-3); u = d / max(L, 1e-9)
    along = (a * a - b * b + dist * dist) / (2 * dist); out = math.sqrt(max(0.0, a * a - along * along))
    perp = np.array([u[1], -u[0]])              # for a leg pointing down, this points backward
    return hip + u * along + perp * out * bend


def T4(t):
    M = np.eye(4); M[:3, 3] = t; return M


def R4(R):
    M = np.eye(4); M[:3, :3] = R; return M


def rot(axis, ang):
    axis = np.array(axis, float); axis /= np.linalg.norm(axis); x, y, z = axis; c, s = math.cos(ang), math.sin(ang); C = 1 - c
    return np.array([[c + x * x * C, x * y * C - z * s, x * z * C + y * s], [y * x * C + z * s, c + y * y * C, y * z * C - x * s],
                     [z * x * C - y * s, z * y * C + x * s, c + z * z * C]])


def seg(a0, b0, a1, b1):
    """The move that carries a part lying from a0 to b0 so that it lies from a1 to b1 (turning it, and stretching it
    along its length if the ends are further apart: what the game does to its leg and neck bars)."""
    a0, b0, a1, b1 = (np.array(v, float) for v in (a0, b0, a1, b1))
    d0, d1 = b0 - a0, b1 - a1; l0, l1 = np.linalg.norm(d0), np.linalg.norm(d1); u0, u1 = d0 / l0, d1 / l1
    ax = np.cross(u0, u1); sn = np.linalg.norm(ax); R = np.eye(3) if sn < 1e-9 else rot(ax, math.atan2(sn, u0 @ u1))
    S = np.eye(3) + (l1 / l0 - 1) * np.outer(u0, u0)
    return T4(a1) @ R4(R @ S) @ T4(-a0)


# ---------------------------------------------------------------- asleep, each family its own way
# How each family sleeps (docs/ANIMAL_SLEEP.md has the sources): waterfowl stand or float with the head turned back
# and the bill in the back feathers, one leg drawn up; fowl squat on the roost with the head tucked the same way;
# cattle, sheep, goats and dogs lie on the chest with their legs folded under and the head curled to rest; llamas
# and alpacas sit folded ("kush") with the neck laid out in front; horses and donkeys doze on their feet, head and
# neck low, a hind leg resting on its toe; pigs lie flat on a side; rabbits sit as a loaf; a turtle draws in.
LIE_DROP = 0.9           # how far a lying animal's belly comes down, of its height off the ground
CURL = dict(lie=(0.55, 0.3, 0.2), kush=(0.0, 0.12, 0.0), loaf=(0.0, 0.2, 0.0))   # the head's turn, tip and tilt
TUCK = dict(tuck=(2.55, 0.35), roost=(2.3, 0.3))            # a bird's head turned back, and tipped onto its back
DOZE = dict(neck=0.62, tip=0.2, lean=0.05, toe=(0.07, 0.1))  # a horse on its feet: neck down, hip let go, a toe rested
SIDE_ROLL = 1.38         # a pig flat on its side (radians about its length)
EARS_BACK = dict(loaf=1.2)                                  # a rabbit's ears laid along its back
DRAWN_IN = 0.8           # how far a turtle's head comes in, of the shell's half length


TAIL_TRAILS = 0.25                   # how far a sleeper's hanging tail swings back (radians)


PAWS_SINK = 0.2    # how far a lying hunter's belly gives into the ground, of its depth


def asleep(rig, awake=False):
    """The pose `rig`'s animal sleeps in, or (`awake`) rests in by day: down on its belly with its legs folded, its
    head up and looking about, the same for every family (a horse too, which sleeps standing). One 4x4 move per
    bone (as pose), for its family's way (rig["sleep"])."""
    style = rig.get("sleep", "lie")
    if awake and style in ("stand", "kush", "shell"):
        style = "lie"
    c = np.array(rig["body"], float); rx, ry, rz = rig["r"]; I = np.eye(4)
    chest, piv, nose = (np.array(rig[q], float) for q in ("chest", "head", "nose"))
    root = np.array(rig["tail"][0], float)
    if rig.get("shell"):                                  # a turtle: head and legs drawn in under the shell
        head_at = piv + np.array([0.0, -0.10 * ry, -0.32 * rz])
        M = [I, seg(chest, piv, chest, head_at), T4(head_at - piv), I]
        for l in rig["legs"]:
            F = np.array(l["foot"], float); S = T4(np.array([-F[0], 0.0, c[2] - F[2]]) * 0.4); M += [S, S]
        return M
    leg = max(l["hip"][1] for l in rig["legs"]); belly = max(c[1] - ry, 0.0); hl = np.linalg.norm(nose - piv)
    nlen = np.linalg.norm(piv - chest)

    def legs(B, foot_at, bend=None):
        """Each leg from its hip to where `foot_at` puts its foot (None: the leg lies as the body does)."""
        Bi = np.linalg.inv(B); out = []
        for l in rig["legs"]:
            H, K, F = (np.array(l[q], float) for q in ("hip", "knee", "foot"))
            hg = (B @ np.append(H, 1))[:3]; fw = foot_at(l, hg, F)
            if fw is None:
                out += [B, B]; continue
            foot = (Bi @ np.append(fw, 1))[:3]; a_, b_ = np.linalg.norm(K - H), np.linalg.norm(F - K)
            way = bend if bend is not None else (-1.0 if l["fore"] else 1.0)
            j = joint(np.array([H[2], H[1]]), np.array([foot[2], foot[1]]), a_, b_, way)
            knee = np.array([H[0], j[1], j[0]])
            out += [B @ seg(H, K, H, knee), B @ seg(K, F, knee, foot)]
        return out

    def head(B, at, yaw=0.0, tip=0.0, tilt=0.0):
        """The neck from the chest to `at` (the body's own space), the head turned there."""
        R = rot((0, 1, 0), yaw) @ rot((1, 0, 0), tip) @ rot((0, 0, 1), tilt)
        return [B @ seg(chest, piv, chest, at), B @ T4(at) @ R4(R) @ T4(-piv)]

    if style == "stand":                                  # a horse dozes on its feet (as before)
        B = T4(c + np.array([0, -0.015 * leg, 0])) @ R4(rot((0, 0, 1), DOZE["lean"])) @ T4(-c)
        at = chest + rot((1, 0, 0), DOZE["neck"]) @ (piv - chest)
        up, fwd = DOZE["toe"]
        feet = lambda l, hg, F: np.array([hg[0], F[1] + (up * leg if l["name"] == "hind_near" else 0.0),
                                          hg[2] + (F[2] - l["hip"][2]) + (fwd * leg if l["name"] == "hind_near" else 0.0)])
        return [B] + head(B, at, 0.0, DOZE["tip"]) + [B] + legs(B, feet)
    # (owner, 22 Dec: "very bad and not logical") everyone else settles straight down on its belly, facing the way it stood, nothing twisted: the
    # moves are added up in the game, which only holds for small turns.
    bird = rig["kind"] == "bird"
    if style == "paws":                                   # (a hunter sinks right into the grass: held at its belly it hung in the air)
        belly = (belly + PAWS_SINK * ry) / 0.96
    B = T4([0, -belly * (0.9 if bird else 0.96), 0]); neck = piv - chest
    if bird:                                              # a round ball of feathers: head sunk in, bill on the breast
        at = piv + np.array([0.0, -0.5 * neck[1] - 0.12 * ry, -0.35 * max(neck[2], 0.0) - 0.05 * rz]); tip = 0.3
    elif style == "kush":                                 # a llama nods: its neck still up, a little forward
        at = chest + rot((1, 0, 0), 0.5) @ (neck * 0.82); tip = 0.3
    elif style == "loaf":                                 # a rabbit: a loaf, its head drawn in
        at = piv + np.array([0.0, -0.3 * ry, -0.12 * rz]); tip = 0.12
    elif style == "paws":                                 # a hunter: its chin down on its paws
        at = np.array([0.0, max(0.5 * hl + belly * 0.96 + 0.02, piv[1] - 1.0 * ry), piv[2] + 0.06 * rz]); tip = 0.06
    elif style == "lie":                                  # cattle, sheep, goats, dogs: the head up and nodding
        at = chest + rot((1, 0, 0), 0.42) @ (neck * 0.94); tip = 0.34
    else:                                                 # a pig: chin down on the ground
        low = 0.5 * hl + 0.02 + belly * 0.96
        at = np.array([0.0, max(low, piv[1] - 1.1 * ry), piv[2] - 0.1 * max(neck[2], 0.0)]); tip = 0.1

    if awake:                                             # (its head as it holds it standing, a little lower)
        at = chest + rot((1, 0, 0), 0.12) @ (neck * (0.8 if bird else 0.97)); tip = 0.04

    def folded():
        out = []
        for l in rig["legs"]:
            H, K, F = (np.array(l[q], float) for q in ("hip", "knee", "foot")); L = np.linalg.norm(F - H)
            side = np.sign(H[0]) if abs(H[0]) > 1e-6 else 1.0
            floor = F[1] + belly * 0.96                      # the grass, in the body's own space
            if bird or style == "loaf":                      # drawn up out of sight
                k1 = H + np.array([0, -0.12 * L, 0.05 * L]); f1 = k1 + np.array([0, -0.08 * L, 0.1 * L])
            elif style == "paws" and l["fore"]:              # a hunter: forearms flat on the grass, paws out in front
                k1 = np.array([H[0], floor + 0.12 * L, H[2] - 0.02 * L]); f1 = np.array([H[0], floor + 0.05 * L, H[2] + 0.46 * L])
            elif style == "paws":                            # ..its hock down beside its rump, the hind paw forward along it
                k1 = np.array([H[0] + side * 0.10 * L, floor + 0.18 * L, H[2] - 0.04 * L]); f1 = np.array([H[0] + side * 0.14 * L, floor + 0.05 * L, H[2] + 0.42 * L])
            elif l["fore"] and awake:                        # its knee on the grass, the hoof tucked back under it
                k1 = np.array([H[0], floor + 0.09 * L, H[2] + 0.36 * L]); f1 = np.array([H[0] * 0.8, floor + 0.08 * L, H[2] + 0.02 * L])
            elif l["fore"]:                                  # out in front, side by side
                k1 = np.array([H[0], floor + 0.10 * L, H[2] + 0.30 * L]); f1 = np.array([H[0] * 0.9, floor + 0.02 * L, H[2] + (0.72 if style == "side" else 0.40) * L])
            elif style == "side":                            # a pig flops: hind feet out behind
                k1 = np.array([H[0], floor + 0.10 * L, H[2] - 0.22 * L]); f1 = np.array([H[0] * 1.05, floor + 0.04 * L, H[2] - 0.62 * L])
            else:                                            # folded beside its belly, the hoof forward
                k1 = np.array([H[0] + side * 0.05 * L, floor + 0.14 * L, H[2] + 0.10 * L])
                f1 = np.array([H[0] + side * 0.12 * L, floor + 0.02 * L, H[2] + 0.42 * L])
            low = seg(K, F, k1, f1); wrist = _ankle(rig, l)
            if style == "paws" and wrist is not None:        # (its shin ends at the wrist, as high as its flat paw is thick)
                low = seg(K, wrist, k1 + [0, 0.1 * L, 0], np.array([f1[0], floor + wrist[1], f1[2]]))
            out += [B @ seg(H, K, H, k1), B @ low]
        return out
    out = [B] + head(B, at, 0.0, tip) + [B] + folded()
    if style == "loaf":                                   # hardly any neck: aimed at the head it would flip over, so it slides
        out[1] = B @ T4((at - piv) * 0.5)
    if rig.get("tail_low") is not None and rig["tail_low"] < belly:      # a hanging tail trails out behind on the grass, not into it
        # (gathered up so its tip just touches, and a little back: swung out far enough to clear, it stood in the air)
        high = max(root[1] - belly * 0.96, 0.0) / max(root[1] - rig["tail_low"], 1e-6)
        trails = 0.0 if style == "paws" else TAIL_TRAILS      # (a hunter's already reaches back: it only comes down with it)
        short = np.diag([1.0, min(high / np.cos(trails), 1.0), 1.0, 1.0])
        out[3] = B @ T4(root) @ R4(rot((1, 0, 0), trails)) @ short @ T4(-root)
    return out


SIT_DROP, SIT_TILT = 0.45, 0.44      # the game's (Animal3D): a sat animal's body drops this share of its leg and tips back


def sat(rig):
    """The legs of a pig sat down, against its body: the game drops and tips the whole animal back itself
    (Animal3D SIT_DROP, SIT_TILT), so here the forelegs stand upright under it and the hind ones fold forward."""
    leg = max(l["hip"][1] for l in rig["legs"])
    G = T4([0, -SIT_DROP * leg, 0]) @ R4(rot((1, 0, 0), -SIT_TILT)); Gi = np.linalg.inv(G); I = np.eye(4)
    out = [I, I, I, I]
    for l in rig["legs"]:
        H, K, F = (np.array(l[q], float) for q in ("hip", "knee", "foot"))
        hg = (G @ np.append(H, 1))[:3]
        fw = np.array([hg[0], F[1], hg[2] + (0.05 if l["fore"] else 1.15) * leg])
        foot = (Gi @ np.append(fw, 1))[:3]; a_, b_ = np.linalg.norm(K - H), np.linalg.norm(F - K)
        j = joint(np.array([H[2], H[1]]), np.array([foot[2], foot[1]]), a_, b_, -1.0 if l["fore"] else 1.0)
        knee = np.array([H[0], j[1], j[0]]); out += [seg(H, K, H, knee), seg(K, F, knee, foot)]
    return out


# ---------------------------------------------------------------- the legs of a trick
# What an animal's legs do in its trick (the game's AnimalTrick; owner, 22 Dec: "the limbs stay as is and don't bend,
# so it looks weird"): each is one move any trick blends in. Where a leg goes is said by the ways its upper and lower
# part point (y up, z forward), so it keeps its length.
LIMBS = ("crouch", "fore", "hind", "kick", "reared", "bucked")
PAW_TOES = 0.3                       # how much of the shin's turn a paw takes as it walks (lying it is flat)
CROUCH = 0.34                        # how far the body comes down in a crouch, of its leg, the feet where they were
CURLED = ((-0.45, 0.89), (-0.72, -0.69))      # a foreleg curled up: the knee forward, the hoof back under it
TUCKED = ((-0.80, -0.35), (-0.40, 0.92))      # a hind leg drawn up: the hock back, the hoof forward under the belly
KICKED = ((-0.30, -0.95), (0.05, -1.0))       # a hind leg kicked out straight behind
REARED, BUCKED = 0.8, 0.62           # radians the game's Animal3D tips the body for `reared` and `bucked` in full


def _ankle(rig, leg):
    """Where leg `leg` of `rig` ends and its paw begins (None: it has no paw of its own)."""
    return next((ankle for k, _idx, ankle in rig.get("paws") or [] if rig["legs"][k] is leg), None)


def paws(rig, M, p):
    """[(a paw's points, the 4x4 they are turned by before their shin moves them)], so a paw stays flat on the ground however
    its shin leans (it was the shin's own end, and a lying or stretching cat showed a bare stump: owner, 24 Dec)."""
    flat = any(p.get(q, 0.0) > 0 for q in ("rest", "sleep", "crouch")); out = []
    if any(p.get(q, 0.0) > 0 for q in ("fore", "hind", "kick", "hop")):
        return out                                       # (off the ground: it hangs as its shin does)
    for k, idx, ankle in rig.get("paws") or []:
        L = M[5 + 2 * k]; v = L[:3, :3] @ np.array([0.0, -1.0, 0.0]); turn = math.atan2(-v[2], -v[1])
        to = (L @ np.append(ankle, 1))[:3]
        if flat:
            to[1] = ankle[1]
        way = GAITS.get(rig.get("gait"), {}); u = (p.get("gait", 0.0) + way.get("phase", QUAD_PHASE)[rig["legs"][k]["name"]]) % 1.0; s = max(0.0, (u - STANCE) / (1 - STANCE))
        fold = way.get("droop", 0.0) * p.get("stride", 0.0) * math.sin(math.pi * s ** 0.7)      # (lifted, it folds back at the wrist)
        out.append((idx, np.linalg.inv(L) @ T4(to) @ R4(rot((1, 0, 0), 0.0 if flat else PAW_TOES * turn + fold)) @ T4(-ankle)))
    return out


def limbs(rig, move):
    """One 4x4 move per bone (as pose) for `move`, one of LIMBS, against the animal as it stands."""
    leg = max(l["hip"][1] for l in rig["legs"]); I = np.eye(4); bird = rig["kind"] == "bird"
    chest, piv = (np.array(rig[q], float) for q in ("chest", "head"))
    B = T4([0, -CROUCH * leg, 0]) if move == "crouch" else I
    Bi = np.linalg.inv(B); out = [B, B, B, B]
    for l in rig["legs"]:
        H, K, F = (np.array(l[q], float) for q in ("hip", "knee", "foot")); fore = l["fore"] and not bird
        a_, b_ = np.linalg.norm(K - H), np.linalg.norm(F - K)
        if move == "crouch":                             # the body lower, the feet where they were
            foot = (Bi @ np.append(F, 1))[:3]
            j = joint(np.array([H[2], H[1]]), np.array([foot[2], foot[1]]), a_, b_, -1.0 if l["fore"] else 1.0)
            knee = np.array([H[0], j[1], j[0]]); out += [B @ seg(H, K, H, knee), B @ seg(K, F, knee, foot)]
            continue
        ways = {"fore": CURLED if fore else None, "hind": None if fore else TUCKED, "kick": None if fore else KICKED}.get(move)
        turn = {"reared": 0.0 if fore else REARED, "bucked": -BUCKED if fore else 0.0}.get(move, 0.0)
        if ways:
            up, low = (np.array([0.0, w[0], w[1]]) / math.hypot(*w) for w in ways)
            knee = H + a_ * up; foot = knee + b_ * low
            out += [seg(H, K, H, knee), seg(K, F, knee, foot)]
        elif turn:                                       # the body tips about these hips: the leg stays upright under it
            R = T4(H) @ R4(rot((1, 0, 0), turn)) @ T4(-H); out += [R, R]
        else:
            out += [I, I]
    return out


# ---------------------------------------------------------------- the pose (the game's maths)
FLEX_LATE = 0.6          # radians of the walk the hindquarters' swing comes after the forequarters'
WAVE_LATE = 1.1          # ..and each part of the tail after the one before it
WILD_LOOK = 0.62         # how far a wild animal turns its head to look (radians), its neck going with it


def hindquarters(rig, p, way):
    """How a wild animal's hindquarters are turned against its forequarters as it walks: a 4x4 about its spine."""
    g, st = p.get("gait", 0.0), p.get("stride", 0.0); w = way.get("flex", 0.0) * st
    if not rig.get("flex") or not w:
        return np.eye(4)
    a = g * math.tau - FLEX_LATE; at = rig["flex"]["spine"]
    return T4(at) @ R4(rot((0, 1, 0), -w * math.cos(a)) @ rot((0, 0, 1), -0.5 * w * math.sin(a)) @ rot((1, 0, 0), 0.16 * w * math.sin(2 * a))) @ T4(-at)


# The ice's animals that lie on their bellies (seals, the walrus): how each hitches itself along (owner, 25 Dec). No legs
# to plant: the chest heaves up and forward, then the back end is drawn up after it. rear: how far the front comes up;
# hump: how far the back end does (radians); surge: how far ahead of an even pace the heave carries it (of its half length).
BELLY = {"seal": dict(rear=0.2, hump=0.16, surge=0.1), "seal pup": dict(rear=0.24, hump=0.2, surge=0.12),
         "walrus": dict(rear=0.13, hump=0.09, surge=0.08)}


# A flipper (a penguin's, a seal's, the walrus's) turns about its shoulder (owner, 25 Dec: the ice's animals moved "very
# primitive"): how far it is held out as it walks and how far it swings (radians), and whether it pushes (sweeps fore and aft).
FLIPPERS = {"penguin": dict(out=0.42, swing=0.16), "penguin chick": dict(out=0.5, swing=0.24), "seal": dict(out=0.1, swing=0.42, push=True),
            "seal pup": dict(out=0.12, swing=0.5, push=True), "walrus": dict(out=0.08, swing=0.3, push=True)}
FLIPPER_BEAT = {"wing_flap": 1.25, "wing_down": 0.85, "wing_low": 0.2, "wing_lift": 0.75}     # (a penguin shaking them: its angle at each of WingBeat's moves)


def flipper(way, side, p):
    """The turn of the flipper on `side` (-1, 1) in pose `p`: (axis, radians), or None as it stands."""
    st = p.get("stride", 0.0)
    if not st:
        return None
    s = math.sin(p.get("gait", 0.0) * math.tau)
    if way.get("push"):
        return (0, 1, 0), side * way["swing"] * s * st
    return (0, 0, 1), side * (way["out"] + way["swing"] * s * side) * st


def crawl(rig, p):
    """One move per bone (body, neck, head, tail) for an animal on its belly: hitching along, looking about, head down."""
    way, c = rig["belly"], np.array(rig["body"], float); rz = rig["r"][2]; g, st = p.get("gait", 0.0) * math.tau, p.get("stride", 0.0)
    lies = max(p.get("sleep", 0.0), 0.5 * p.get("rest", 0.0)); down = min(1.0, float(sstep(0, 1, p.get("head", 0.0))) + lies)
    heave, draw = max(0.0, math.sin(g)) * st, max(0.0, -math.sin(g)) * st; breath = 1 + p.get("breath", 0.0) * 0.02
    back, fore = np.array([0.0, 0.0, c[2] - 0.7 * rz]), np.array([0.0, 0.0, c[2] + 0.75 * rz])
    about = lambda at, a: T4(at) @ R4(rot((1, 0, 0), a)) @ T4(-at)
    B = T4([0.0, 0.0, way["surge"] * rz * math.sin(g) * st]) @ about(back, -way["rear"] * heave) @ about(fore, way["hump"] * draw) @ np.diag([breath, breath, 1.0, 1.0])
    chest, piv = np.array(rig["chest"], float), np.array(rig["head"], float); look = p.get("look", 0.0)
    ang = 0.6 * way["rear"] * heave - 0.7 * way["hump"] * draw + 0.42 * down; at = piv + np.array([0.12 * rz * look * 0.5, -0.24 * piv[1] * down, 0.05 * rz * down])
    root = np.array(rig["tail"][0], float)
    return [B, B @ seg(chest, piv, chest, at), B @ T4(at) @ R4(rot((0, 1, 0), look * 0.62) @ rot((1, 0, 0), ang)) @ T4(-piv),
            B @ T4(root) @ R4(rot((1, 0, 0), 0.5 * way["rear"] * heave + 0.9 * way["hump"] * draw) @ rot((0, 1, 0), p.get("tail", 0.0) * 0.5)) @ T4(-root)]


# how much of a bird's way down to the ground the head of one without a neck goes
BOWS = {"penguin": 0.36, "owl": 0.2, "elephant": 0.26}      # (an elephant reaches the water with its trunk)


def pose(rig, p):
    """One 4x4 move per bone (_pose), and for a wild animal its extra ones after them (rig._flexed): its hindquarters, the
    middle and the end of its tail, each swinging after the one before."""
    if rig.get("belly"):
        return crawl(rig, p)
    if rig.get("bows") and p.get("head", 0.0) > 0:         # (a penguin or an owl has no neck to peck the ground with)
        p = dict(p, head=rig["bows"] * p["head"])
    M = _pose(rig, p); f = rig.get("flex")
    if not f:
        return M
    way = GAITS.get(rig.get("gait"), {}); walking = not any(p.get(q, 0.0) > 0 for q in ("rest", "sleep", "sit") + LIMBS)
    g, st = p.get("gait", 0.0), p.get("stride", 0.0) if walking else 0.0; M = list(M) + [M[0] @ hindquarters(rig, p, way) if walking else M[0]]; T = M[3]
    for k, at in enumerate(f["tail"]):
        turn = -way.get("wave", 0.0) * st * math.sin(g * math.tau - WAVE_LATE * (k + 1)) + (p.get("tail", 0.0) * (0.3 + 0.25 * k) if walking else 0.0)
        T = T @ T4(at) @ R4(rot((0, 1, 0), turn)) @ T4(-at); M.append(T)
    return M


def _pose(rig, p):
    """p: gait, stride, head, look, jaw, breath, tail (as the game's AnimalPose), and `sleep` (0 awake to 1 asleep:
    the family's sleeping pose, blended in as the game's blend shape is). Returns one 4x4 move per bone."""
    if p.get("sit", 0.0) > 0.0:
        return sat(rig)
    if p.get("rest", 0.0) > 0.0:
        return asleep(rig, True)
    for move in LIMBS:
        if p.get(move, 0.0) > 0.0:
            return limbs(rig, move)
    s = p.get("sleep", 0.0)
    if s > 0.0 and (rig["legs"] or rig.get("shell")):
        awake = pose(rig, {k: v for k, v in p.items() if k != "sleep"})
        return [(1.0 - s) * a + s * b for a, b in zip(awake, asleep(rig))]
    c = np.array(rig["body"], float); rx, ry, rz = rig["r"]; bird = rig["kind"] == "bird"
    leg = max([l["hip"][1] for l in rig["legs"]] or [1.0])
    g, st = p.get("gait", 0.0), p.get("stride", 0.0); down = float(sstep(0, 1, p.get("head", 0.0)))
    # "natural": the same head-down, played with weight. The neck swings round its base in an arc and leads; the head
    # tips after it; the front of the body dips to follow; all of it from a sprung value that eases in and settles.
    nat = p.get("natural", False); e_head = down
    if nat:
        hs = p.get("head_s", p.get("head", 0.0)); over = max(0.0, hs - 1.0) * 0.6
        down = float(sstep(0, 1, min(hs * 1.2, 1.0))) + over
        e_head = float(sstep(0, 1, max(0.0, (hs - 0.18) / 0.82))) + over
    if rig.get("shell"):
        # the game's turtle (_pose_turtle): the shell stays level, the four stubs slide to and fro in diagonal pairs,
        # the head comes out as it walks or looks about, dips a little, and turns
        rz = rig["r"][2]; piv, chest = np.array(rig["head"], float), np.array(rig["chest"], float); I = np.eye(4)
        out = min(1.0, 0.55 + 0.45 * max(st, abs(p.get("look", 0.0))))
        head_at = piv + np.array([0.0, -p.get("head", 0.0) * 0.25, 0.35 * rz * (out - 0.55)])
        M = [I, seg(chest, piv, chest, head_at), T4(head_at) @ R4(rot((0, 1, 0), p.get("look", 0.0) * 0.5)) @ T4(-piv)]
        root = np.array(rig["tail"][0], float)
        M.append(T4(root) @ R4(rot((0, 1, 0), p.get("tail", 0.0) * 0.6)) @ T4(-root))
        for l in rig["legs"]:
            ph = 0.0 if l["name"] in ("fore_near", "hind_far") else 0.5
            S = T4([0.0, 0.0, math.sin((g + ph) * math.tau) * 0.25 * st]); M += [S, S]
        return M
    if not rig["legs"]:                                   # a bee: it only hovers (its wings are moved in skin())
        return [T4([0, math.sin(p.get("time", 0.0) * 3.3) * 0.13, 0])] * 4
    hop = p.get("hop", 0.0)
    bounds = hop_at(g) if rig.get("hop") and st > 0 else None
    way = GAITS.get(rig.get("gait"), {})                    # its family's own walk ({}: the plain one)
    if bird:
        rise = abs(math.sin(g * math.tau)) * leg * way.get("rise", 0.08) * st
        roll = math.sin(g * math.tau) * (WADDLE_ROLL if rig.get("waddle") else way.get("roll", 0.0)) * st
        pitch = PECK_TIP * (down if nat else p.get("head", 0.0))
    else:
        # (a trotter is thrown up as each pair of feet pushes off: twice a cycle; a walker rolls along)
        beat = math.sin(g * math.tau - 0.6) ** 2 if way.get("phase") is TROT else math.sin(g * math.tau * 2) ** 2
        # (a big bounce is mostly down, on bent knees: up, with its feet on the ground, its legs would stretch)
        rise = (beat - (0.65 if way.get("rise", 0.0) > 0.15 else 0.0)) * leg * way.get("rise", 0.06) * st + p.get("breath", 0.0) * ry * 0.01
        roll = math.sin(g * math.tau) * way.get("roll", SWAY) * st; pitch = 0.0
        if nat:                                           # the forequarters dip as the head goes down
            pitch = GRAZE_DIP * down; rise -= 0.03 * ry * down
    br = 1 + p.get("breath", 0.0) * 0.012
    rise += hop * leg * (HOP_RISE if rig.get("hop") else 0.55)
    long = 1.0
    if bounds is not None:                                # (a hopper: HOP, and nothing of the walk)
        pitch = bounds[0] * st; long = 1 + (bounds[1] - 1) * st; rise = bounds[2] * leg * st + hop * leg * HOP_RISE; roll = 0.0
    twist = math.cos(g * math.tau) * (WADDLE_TWIST if bird and rig.get("waddle") else way.get("twist", 0.0)) * st
    pitch += math.sin(g * math.tau * 2) * way.get("nod", 0.0) * st
    B = T4(c + np.array([0, rise, 0])) @ R4(rot((0, 1, 0), twist) @ rot((0, 0, 1), roll) @ rot((1, 0, 0), pitch)
                                            @ np.diag([br / math.sqrt(long), br / math.sqrt(long), long])) @ T4(-c)
    Bi = np.linalg.inv(B); M = [B]
    # neck and head: up and looking about, or down to graze / peck with the muzzle just clear of the grass
    chest, piv, nose = (np.array(rig[q], float) for q in ("chest", "head", "nose"))
    thrust = _thrust(g) * way.get("thrust", 0.24) * st if bird else 0.0
    up_at = piv + np.array([0, p.get("look", 0.0) * ry * 0.1 * (1 - down), -thrust])
    up_at = up_at + np.array([math.sin(g * math.tau) * way.get("sway", 0.0) * ry, way.get("hold", 0.0) * ry, 0.0]) * st * (1 - down)
    ang = math.sin(g * math.tau * 2 + 0.8) * way.get("bob", 0.0) * st * (1 - down) + GRAZE_PITCH * e_head + (0.05 * p.get("jaw", 0.0) * min(down, 1.0) if nat else 0.0)
    if bounds is not None:
        ang = GRAZE_PITCH * e_head - bounds[0] * HOP_HEAD * st
    Rh = rot((1, 0, 0), ang)                                              # about the side axis: nose goes down
    nv = Rh @ (nose - piv); nlen = np.linalg.norm(piv - chest)
    graze_world = np.array([0.0, NOSE_CLEAR - (GRAZE_PITCH and (rot((1, 0, 0), GRAZE_PITCH) @ (nose - piv))[1]), chest[2] + min(nlen * 0.8, 1.0 * rz)])
    graze_at = (Bi @ np.append(graze_world, 1))[:3]
    if nat:
        v0, v1 = up_at - chest, graze_at - chest; a0, a1 = math.atan2(v0[1], v0[2]), math.atan2(v1[1], v1[2])
        a_ = a0 + (a1 - a0) * down; L_ = np.linalg.norm(v0) + (np.linalg.norm(v1) - np.linalg.norm(v0)) * down
        head_at = chest + L_ * np.array([0.0, math.sin(a_), math.cos(a_)]) + np.array([0, p.get("jaw", 0.0) * 0.035, 0])
    else:
        head_at = up_at + (graze_at - up_at) * down + np.array([0, p.get("jaw", 0.0) * 0.035, 0])
    yaw = p.get("look", 0.0) * (WILD_LOOK if rig.get("flex") else 0.35) * (1 - min(down, 1.0) * 0.7)
    if rig.get("flex"):                                   # (its neck goes with it)
        head_at = head_at + np.array([p.get("look", 0.0) * 0.22 * nlen * (1 - min(down, 1.0)), 0.0, 0.0])
    if nat and not bird:                                  # grazing, the head drifts from side to side as it crops
        yaw += 0.13 * math.sin(p.get("time", 0.0) * 2.3) * min(down, 1.0)
    M.append(B @ seg(chest, piv, chest, head_at))
    M.append(B @ T4(head_at) @ R4(rot((0, 1, 0), yaw) @ Rh) @ T4(-piv))
    root = np.array(rig["tail"][0], float)
    wag = -math.sin(g * math.tau) * (WADDLE_WAG if bird and rig.get("waddle") else way.get("wag", 0.0)) * st   # (side to side)
    lifted = way.get("up", 0.0) * st                        # (and held up)
    Bh = B @ hindquarters(rig, p, way)
    M.append(Bh @ T4(root) @ R4(rot((0, 1, 0), wag) @ rot((1, 0, 0), lifted) @ rot((0, 0, 1), p.get("tail", 0.0) * 0.8)) @ T4(-root))
    # legs: the feet stay planted on the ground whatever the body does above them
    reach, lift = way.get("reach", 0.9 if bird else STRIDE) * leg, way.get("lift", 0.45 if bird else LIFT) * leg
    for l in rig["legs"]:
        H, K, F = (np.array(l[q], float) for q in ("hip", "knee", "foot"))
        ph = (BIRD_PHASE if bird else way.get("phase", QUAD_PHASE))[l["name"]]
        fwd, up = foot_offset((g + ph) % 1.0, reach, lift); fwd *= st; up *= st
        Bl = B if l["fore"] or bird else Bh; Bli = Bi if Bl is B else np.linalg.inv(Bh); H1 = H.copy()
        if l["fore"] and way.get("blade"):               # its shoulder rises over the foot it stands on, sinks as that foot swings
            H1[1] += way["blade"] * leg * st * math.cos(math.tau * ((g + ph) % 1.0 - STANCE / 2))
        if bounds is not None:
            fwd, up = (bounds[3:5] if l["fore"] else bounds[5:7]) * leg * st
        hg = (Bl @ np.append(H, 1))[:3]
        foot_w = np.array([hg[0], F[1] + up + hop * leg * (HOP_FEET if rig.get("hop") else 0.4),
                           (F[2] if bounds is not None else hg[2] + (F[2] - H[2])) + fwd])
        if rig.get("shuffles"):                          # (a penguin's: no leg shows, only a foot kept flat)
            S = T4(foot_w - F); M += [Bl, S]; continue
        foot = (Bli @ np.append(foot_w, 1))[:3]
        a_, b_ = np.linalg.norm(K - H), np.linalg.norm(F - K)
        j = joint(np.array([H1[2], H1[1]]), np.array([foot[2], foot[1]]), a_, b_, -1.0 if l["fore"] else 1.0)
        knee = np.array([H[0], j[1], j[0]])
        M.append(Bl @ seg(H, K, H1, knee)); M.append(Bl @ seg(K, F, knee, foot))
    return M


def _thrust(g):
    """A bird's head as it walks (-0.5 to 0.5): held still in the world while the body goes by under it, then thrust
    forward quickly, twice a cycle."""
    u = (g * 2) % 1.0
    return 0.5 - u / 0.7 if u < 0.7 else -0.5 + sstep(0.7, 1.0, u)


def deform(a, W, M, p=None, rig=None):
    V = a["V"]
    p = p or {}
    if p.get("blink", 0.0) > 0:           # a blink: each eye's drawing closes to a line across its middle
        V = V.copy()
        for s, e, c, up in a["eyes"]:
            V[s:e] -= np.outer((V[s:e] - c) @ up, up) * 0.93 * p["blink"]
    if rig is not None and rig.get("paws"):
        V = V.copy()
        for idx, A in paws(rig, M, p):
            V[idx] = V[idx] @ A[:3, :3].T + A[:3, 3]
    if rig is not None and p.get("sleep", 0.0) > 0 and rig.get("ears") and rig.get("sleep") in EARS_BACK:
        V = V.copy(); R = rot((1, 0, 0), -EARS_BACK[rig["sleep"]] * p["sleep"])   # asleep, its ears lie back
        for idx, at in rig["ears"]:
            V[idx] = (V[idx] - at) @ R.T + at
    if rig is not None and rig.get("hop") and p.get("stride", 0.0) > 0:      # hopping, they fly back and swing forward
        V = V.copy(); R = rot((1, 0, 0), hop_at(p.get("gait", 0.0))[7] * p["stride"])
        for idx, at in rig["ears"]:
            V[idx] = (V[idx] - at) @ R.T + at
    if rig is not None and rig.get("wings"):
        V = V.copy(); ang = 0.2 + math.sin(p.get("time", 0.0) * 60.0) * 0.32
        for idx, piv, sx in rig["wings"]:
            V[idx] = (V[idx] - piv) @ rot((0, 0, 1), sx * ang).T + piv
    Vh = np.c_[V, np.ones(len(V))]; out = np.zeros_like(V); N = np.zeros_like(a["vn"])
    for i, Mi in enumerate(M):
        w = W[:, i:i + 1]
        if not w.any():
            continue
        out += w * (Vh @ Mi.T)[:, :3]; N += w * (a["vn"] @ Mi[:3, :3].T)
    ln = np.linalg.norm(N, axis=1, keepdims=True)
    return out, N / np.maximum(ln, 1e-9)


# ---------------------------------------------------------------- the little film: walk, stop, graze, look up
def script(t, rig):
    """The game's pose values over time for a short show: walk (or hop, or hover), stand and look with a blink, head
    down to graze or peck, head up."""
    bird = rig["kind"] == "bird"
    p = dict(time=t, breath=math.sin(t * 1.6), tail=0.0, look=0.0, jaw=0.0, head=0.0, gait=0.0, stride=0.0, blink=0.0, hop=0.0)
    cyc = 0.62 if bird else 1.15                     # seconds per walk cycle
    if t < 2.6:
        on = float(sstep(0, 0.35, t) * (1 - sstep(2.25, 2.6, t)))
        if rig.get("hop"):
            p["hop"] = max(0.0, math.sin(t / 0.55 * math.tau)) * on; p["stride"] = 0.5 * on; p["gait"] = (t / 0.55) % 1.0
        else:
            p["stride"] = on; p["gait"] = (t / cyc) % 1.0
    elif t < 3.2:
        p["look"] = math.sin((t - 2.6) / 0.6 * math.pi) * 0.8
        p["blink"] = 1.0 if 2.8 <= t < 2.97 else 0.0
    else:
        u = t - 3.2
        if bird:                                     # three quick pecks
            p["head"] = max(0.0, math.sin(u / 0.75 * math.pi)) ** 0.7 if u < 2.25 else 0.0
        else:                                        # down, chew, up
            p["head"] = float(sstep(0, 0.7, u) * (1 - sstep(2.1, 2.7, u)))
            p["jaw"] = math.sin(u * 11) if 0.7 < u < 2.1 else 0.0
    p["tail"] = math.sin(t * 2.4) * 0.35 * (1 if not bird else 0.4)
    return p


class Driver:
    """Feeds the head-down value as the game does (AnimalBehaviour: it moves straight to its target, 3.2 a second
    going down and 5 coming up; birds peck 2.6 times a second), and also through a spring of the kind the game's
    AnimalMotion already uses for its other body motion, so it eases in, overshoots a little and settles."""
    def __init__(self, bird):
        self.bird = bird; self.h = 0.0; self.x = 0.0; self.v = 0.0; self.t = 0.0

    def step(self, t, grazing):
        while self.t < t - 1e-9:
            dt = min(1 / 120.0, t - self.t); self.t += dt
            if grazing(self.t):
                to = (1.0 if math.sin(self.t * 2.6 * math.tau) > 0.35 else 0.15) if self.bird else 1.0
            else:
                to = 0.0
            rate = 3.2 if to > self.h else 5.0
            self.h += max(-rate * dt, min(rate * dt, to - self.h))
            f, z = (4.5, 0.55) if self.bird else (1.35, 0.72)
            w = math.tau * f; self.v += (w * w * (self.h - self.x) - 2 * z * w * self.v) * dt; self.x += self.v * dt
        return self.h, self.x
