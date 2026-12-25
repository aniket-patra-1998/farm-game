"""Every animal by name: each family's breeds, their babies (one rule per family), and the game's own names."""
from .families.bird import BIRDS, bird_t
from .families.camelid import CAMELIDS, camelid
from .families.cow import COWS, cow
from .families.dog import DOGS, dog
from .families.goat import GOATS, goat_t
from .families.horse import HORSES, horse
from .families.pig import PIGS, pig
from .families.sheep import SHEEP, sheep
from .families.small import bee, gopher, rabbit, turtle
from .families.savanna import SAVANNA, lit
from .families.polar import POLAR
from .families.wild import WILD


from . import limited
from .paint import repaint, star_dots

MADE = {"rabbit": (rabbit, 0.29), "turtle": (turtle, 0.34), "bee": (bee, 0.2),
        }


for _n, _b in BIRDS.items():
    MADE[_n] = ((lambda bb=_b: bird_t(bb)), _b["rel"])


def young(b, legs=0.66, body=0.76, muzzle=0.68, skull=1.13, tail=0.6, rel=0.6, **more):
    """The baby of any breed, by one rule per family: smaller, with a shorter rounder body, a big head with a short
    muzzle, big eyes and a short tail; how long its legs are is the family's (a puppy's are short, a foal's long).
    Everything else (ears, coat, fur) is the breed's own."""
    y = dict(b); rx, ry, rz = b["body"]; mw, mh, ml = b["muzzle"]
    y.update(body=(rx * 0.97, ry * 0.97, rz * body), legs=b["legs"] * legs, leg_r=b["leg_r"] * 1.12,
             skull=tuple(v * skull for v in b["skull"]), muzzle=(mw * 1.02, mh * 1.02, ml * muzzle), neck=b["neck"] * 1.05,
             tail_len=tail, eye=1.22, rel=b["rel"] * rel)
    for k, f in more.items():
        y[k] = b[k] * f
    return y


for _n, _b in DOGS.items():
    MADE[_n] = ((lambda bb=_b: dog(bb)), _b["rel"])
    _y = young(_b)
    MADE[_n + " pup"] = ((lambda bb=_y: dog(bb)), _y["rel"])


def _cria(b):
    return young(b, legs=0.9, body=0.76, muzzle=0.8, skull=1.1, tail=0.9, rel=0.58, neck_len=0.72)


for _n, _b in CAMELIDS.items():
    MADE[_n] = ((lambda bb=_b: camelid(bb)), _b["rel"])
    _y = _cria(_b)
    MADE["baby " + _n] = ((lambda bb=_y: camelid(bb)), _y["rel"])


def _kid(b):
    y = young(b, legs=0.9, body=0.74, muzzle=0.8, skull=1.1, tail=0.9, rel=0.55)
    y.update(horns=0.0, beard=0.0)
    return y


for _n, _b in GOATS.items():
    MADE[_n] = ((lambda bb=_b: goat_t(bb)), _b["rel"])
    _y = _kid(_b)
    MADE["kid of " + _n] = ((lambda bb=_y: goat_t(bb)), _y["rel"])


def _lamb(b):
    y = young(b, legs=0.92, body=0.74, muzzle=0.8, skull=1.1, tail=0.8, rel=0.55)
    y.update(horns=False, wool=b["wool"] * 0.85)
    return y


for _n, _b in SHEEP.items():
    MADE[_n] = ((lambda bb=_b: sheep(bb)), _b["rel"])
    _y = _lamb(_b)
    MADE["lamb of " + _n] = ((lambda bb=_y: sheep(bb)), _y["rel"])


_y = young(SHEEP["sheep"], legs=0.92, body=0.74, muzzle=0.8, skull=1.1, tail=0.8, rel=0.55)


_y.update(horns=False, wool=0.85, coat="fbf6ec", face="d9cfc0", legs_col="d9cfc0")


MADE["lamb"] = ((lambda bb=_y: sheep(bb)), _y["rel"])


def _piglet(b):
    y = young(b, legs=0.82, body=0.76, muzzle=0.78, skull=1.12, tail=0.8, rel=0.5)
    y.update(seed=8)
    return y


for _n, _b in PIGS.items():
    MADE[_n] = ((lambda bb=_b: pig(bb)), _b["rel"])
    _y = _piglet(_b)
    MADE[_n.replace(" pig", "") + " piglet"] = ((lambda bb=_y: pig(bb)), _y["rel"])


_y = young(PIGS["pink pig"], legs=0.82, body=0.76, muzzle=0.78, skull=1.12, tail=0.8, rel=0.5)


_y.update(coat="f9c8ca", coat2="e79aa0")


MADE["piglet"] = ((lambda bb=_y: pig(bb)), _y["rel"])


def _calf(b):
    y = young(b, legs=0.86, body=0.72, muzzle=0.82, skull=1.1, tail=0.7, rel=0.6)
    y.update(horns="none", udder=False, hump=0.0, seed=b.get("seed", 1) + 3)
    return y


for _n, _b in COWS.items():
    MADE[_n] = ((lambda bb=_b: cow(bb)), _b["rel"])
    if _n not in ("bull", "ox"):
        _y = _calf(_b)
        MADE[_n.replace(" cow", "") + " calf"] = ((lambda bb=_y: cow(bb)), _y["rel"])


def _foal(b):
    y = young(b, legs=0.9, body=0.7, muzzle=0.78, skull=1.08, tail=0.55, rel=0.62, mane=0.45)
    y.update(seed=5, young=True)   # (young: a foal keeps the lightest phone mesh, families/horse.py)
    return y


for _n, _b in HORSES.items():
    MADE[_n] = ((lambda bb=_b: horse(bb)), _b["rel"])
    if _n != "donkey":
        _y = _foal(_b)
        MADE[_n + " foal"] = ((lambda bb=_y: horse(bb)), _y["rel"])


SAVANNA = {_n: (_fn, lit(_b)) for _n, (_fn, _b) in SAVANNA.items()}
for _n, (_fn, _b) in {**WILD, **POLAR, **SAVANNA}.items():
    MADE[_n] = ((lambda bb=_b, fn=_fn: fn(bb)), _b["rel"])


# limited coats (limited.py): each a row of its family, made as the family makes its breeds and then painted, with its
# baby by the family's rule
def _made(fn, row):
    """A limited animal's maker: the family's template on its row, then the pattern and tufts the row asks for."""
    def make():
        shapes, hard, face = fn(row)
        if (row.get("paint") or {}).get("dots"):
            face = dict(face, spots=list(face.get("spots", ())) + star_dots(shapes[0], row["paint"]))
        return repaint(shapes, row), hard, face
    return make


LIMITED = {}   # a limited animal's name -> its row (the export reads its touch and its coat from it)
for _rows, _fn, _baby, _word in ((limited.COWS, cow, _calf, "calf"), (limited.HORSES, horse, _foal, "foal"), (limited.PIGS, pig, _piglet, "piglet"),
                                 (limited.SHEEP, sheep, _lamb, "lamb"), (limited.GOATS, goat_t, _kid, "kid"),
                                 (limited.CAMELIDS, camelid, _cria, "cria"), (limited.BIRDS, bird_t, None, "")):
    for _n, _b in _rows.items():
        MADE[_n] = (_made(_fn, _b), _b["rel"])
        LIMITED[_n] = _b
        if _baby:
            _y = _baby(_b)
            MADE[limited.baby_name(_n, _word)] = (_made(_fn, _y), _y["rel"])
            LIMITED[limited.baby_name(_n, _word)] = _y
# The gophers found while farming (data/finds.json; each name is its kind's id there): one template, a coat a kind.
GOPHERS = {
    "plain gopher": dict(coat="a58660", pale="e9d6b4"),
    "brown gopher": dict(coat="7b5233", pale="d9bf98"),
    "spotted gopher": dict(coat="b8946a", pale="f1e4c8", paint=dict(kind="dots", c2="f1e4c8", seed=4, n=30)),
    "striped gopher": dict(coat="8a6540", pale="e6d2ae", paint=dict(kind="stripes", c2="4d3320", f=7.0)),
    "golden gopher": dict(coat="f5c63a", pale="fff0b8", paint=dict(kind="dip", c2="c98a1c")),
}
for _n, _b in GOPHERS.items():
    MADE[_n] = (_made((lambda row: gopher(row["coat"], row["pale"])), _b), 0.22)
for _n, _b in limited.RABBITS.items():
    MADE[_n] = (_made((lambda row: rabbit(row["coat"], row["pale"])), _b), 0.29)
    LIMITED[_n] = _b


for _n, _b in {**limited.WILDS, **limited.POLARS, **limited.SAVANNAS}.items():
    MADE[_n] = (_made({**WILD, **POLAR, **SAVANNA}[_b["plain"]][0], _b), _b["rel"])
    LIMITED[_n] = _b


# the game's own names for animals built under a longer name here
for _a, _n in (("cow", "dairy cow"), ("calf", "dairy calf"), ("pig", "pink pig"), ("foal", "horse foal"), ("gray foal", "gray horse foal"),
               ("stallion", "white stallion")):
    if _n in MADE:
        MADE[_a] = MADE[_n]


# The animals that breed (the game's BreedingSystem, docs/BREEDING.md): each line's mother, father and young. Their
# files carry where each point is on the coat, so the game's shader can draw any coat on them
# (export._coat_points; shaders/coat_pattern.gdshaderinc).
COATED = ("sheep", "ram", "lamb", "pig", "boar", "piglet", "chicken", "rooster", "chick", "horse", "stallion", "foal")


def row_of(name):
    """The row an animal is made from (its family's settings: coat, points, wing...)."""
    if name in LIMITED:
        return LIMITED[name]
    made = MADE[name][0]
    return (made.__defaults__ or [{}])[0]


# ---------------------------------------------------------------- what the game has, and what is parked
GAME = {
    "cow": ["cow", "brown cow", "pink cow", "jersey cow", "longhorn", "hereford cow", "gelbvieh cow", "galician blond cow", "red cow",
            "belted cow", "bull", "calf", "brown calf", "pink calf", "jersey calf", "longhorn calf", "hereford calf", "gelbvieh calf",
            "galician blond calf", "red calf", "belted calf"],
    "ox": ["ox"],
    "horse": ["horse", "pony", "stallion", "gray horse", "black pony", "mustang", "foal", "gray foal", "mustang foal"],
    "donkey": ["donkey"],
    "pig": ["pig", "berkshire pig", "tamworth pig", "spotted pig", "kunekune pig", "boar", "saddleback pig", "piglet"],
    "sheep": ["sheep", "ram", "black sheep", "mouflon sheep", "lamb"],
    "goat": ["goat", "boer goat", "arapawa goat"],
    "camelid": ["llama", "alpaca"],
    "dog": ["indie dog", "brown dog", "spotted dog", "black lab", "golden retriever"],
    "chicken": ["chicken", "brown chicken", "red chicken", "grey chicken", "black chicken", "golden chicken", "cornish chicken",
                "rooster", "chick"],
    "turkey": ["turkey", "wild turkey", "baby turkey"],
    "duck": ["duck", "belted duck", "swan", "ugly duckling", "duckling"],
    "goose": ["goose"],
    "songbird": ["sparrow", "robin", "bluebird", "cardinal", "goldfinch", "blackbird", "hummingbird"],   # (the farm's wild birds)
    "rabbit": ["rabbit"],
    "gopher": ["plain gopher", "brown gopher", "spotted gopher", "striped gopher", "golden gopher"],
    "turtle": ["turtle"],
    "bee": ["bee"],
    "wild": ["fox", "wolf", "stag", "doe", "spotted stag", "spotted doe", "fawn", "moose", "raccoon", "barn owl", "tiger", "lion", "lioness",
             "leopard", "black panther", "brown bear", "squirrel"],   # (the Zoo's)
    "polar": ["penguin", "penguin chick", "arctic fox", "snowy owl", "seal", "seal pup", "reindeer", "walrus", "polar bear", "polar cub"],   # (the Polar Lodge's)
    "savanna": ["elephant", "giraffe", "zebra", "hippo", "ring tailed lemur", "meerkat", "flamingo", "flamingo one"],   # (the Savanna Habitat's)
}
for _k, _names in limited.GAME.items():
    GAME[_k] = GAME[_k] + _names
_IN_GAME = {n for names in GAME.values() for n in names} | {"dairy cow", "dairy calf", "pink pig", "pink piglet", "horse foal", "gray horse foal",
                                                            "white stallion"}
PARKED = sorted(n for n in MADE if n not in _IN_GAME)      # built, but not in the game: optional additions


# How each family sleeps (motion.asleep; the sources are in docs/ANIMAL_SLEEP.md).
SLEEP = {"cow": "lie", "ox": "lie", "sheep": "lie", "goat": "lie", "dog": "lie", "camelid": "kush", "horse": "stand",
         "donkey": "stand", "pig": "side", "rabbit": "loaf", "gopher": "loaf", "chicken": "roost", "turkey": "roost", "duck": "tuck",
         "goose": "tuck", "songbird": "roost", "turtle": "shell"}


GAIT = {"cow": "cow", "ox": "cow", "horse": "horse", "donkey": "donkey", "sheep": "sheep", "goat": "goat", "pig": "pig",
        "camelid": "camelid", "dog": "dog", "chicken": "chicken", "turkey": "turkey"}   # motion.GAITS; the rest walk plainly


WILD_GAIT = {"lion": "lion", "fox": "fox", "wolf": "wolf", "moose": "moose", "brown bear": "bear", "raccoon": "raccoon", "fawn": "young",
             "polar bear": "bear", "polar cub": "young", "arctic fox": "fox", "reindeer": "deer",
             "elephant": "elephant", "giraffe": "giraffe", "zebra": "zebra", "hippo": "hippo", "ring tailed lemur": "cat",
             **dict.fromkeys(("tiger", "lioness", "leopard", "black panther"), "cat"),
             **dict.fromkeys(("stag", "doe", "spotted stag", "spotted doe"), "deer")}
WILD_GAIT.update({_n: WILD_GAIT[_b["plain"]] for _n, _b in {**limited.WILDS, **limited.POLARS, **limited.SAVANNAS}.items() if _b["plain"] in WILD_GAIT})



WADERS = ("flamingo",)      # birds on long bare legs (rig.weights, motion.GAITS)


def gait_of(name):
    """The walk `name` has of its own (a row of motion.GAITS), or None; the four-legged young all trot alike."""
    if name in WILD_GAIT:
        return WILD_GAIT[name]
    if "penguin" in name:
        return "penguin"
    if limited.plain_of(name) in WADERS:
        return "wader"
    if any(word in name for word in ("calf", "piglet", "lamb", "foal")):
        return "young"
    return next((GAIT.get(family) for family, names in GAME.items() if name in names), None)


def sleep_of(name, rig):
    """The way `name` sleeps: its family's, or (a parked extra in no family) the way its build sleeps."""
    if name in WILD_GAIT and WILD_GAIT[name] in ("cat", "lion", "fox", "wolf", "bear", "raccoon"):
        return "paws"
    for family, names in GAME.items():
        if name in names and family in SLEEP:
            return SLEEP[family]
    for word, family in (("pig", "pig"), ("horse", "horse"), ("pony", "horse"), ("foal", "horse"), ("llama", "camelid"),
                         ("alpaca", "camelid"), ("cria", "camelid"), ("duck", "duck"), ("goose", "goose"), ("swan", "duck"),
                         ("rabbit", "rabbit")):
        if word in name:
            return SLEEP[family]
    return "roost" if rig["kind"] == "bird" else "lie"

