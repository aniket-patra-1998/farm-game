#!/usr/bin/env python3
"""The item pictures (ItemIcons): every catalog item drawn as a small vector picture, art/icons/items/<id>.svg.

The look is the "bold sticker" the owner picked from a sheet of three (2 Dec, tools/icon_art/kit.py): the HUD
buttons' own look, drawn by the game's SVG reader at the size shown (UiSvg), so a picture is crisp on any screen.
What is drawn comes from the catalog: an item's kind, its family or `shape`, and its own colours, so a new
variant gets its picture by itself; the kinds a template cannot tell apart are drawn by name.

    python3 tools/make_item_icons.py                  every picture (needs rsvg-convert, to frame each one)
    python3 tools/make_item_icons.py --only cow,hedge
    python3 tools/make_item_icons.py --sheet /tmp/sheet.png [--kind Crop,Tree] [--v1]   a sheet to look over
                                                      (--kind Thing: the collections' things)

The collections' small things (ThingIcon) are drawn here too, art/icons/things/<shape>_<colour>_<accent>.svg, a file
for each look in data/collections.json (tools/icon_art/things.py).
"""
import glob
import io
import json
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from icon_art import animals, goods, kit, places, plants, things  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "art", "icons", "items")
THINGS = os.path.join(ROOT, "art", "icons", "things")   # the collections' small things, a file a look (ThingIcon)
THING = "thing:"     # an id with this in front is a collection item (in a sheet)
PROBE = 4            # drawing units to one pixel when a picture is measured for its frame
PROBE_PAD = 60       # how far outside the drawing's own box the measuring looks
MARGIN = 0.03        # clear room round a picture, of its side


def catalog():
    """Every item by id: its own fields over its family's defaults, with `kind` (the catalog class) and `family`."""
    items = {}
    for path in sorted(glob.glob(os.path.join(ROOT, "data", "catalog", "*.json"))):
        data = json.load(open(path))
        if not data.get("class"):
            continue
        for fam in data.get("families", []):
            for v in fam.get("variants", []):
                it = dict(data.get("defaults", {}))
                it.update(fam.get("defaults", {}))
                it.update(v)
                it["kind"] = data["class"]
                it["family"] = fam["id"]
                items[it["id"]] = it
    return items


class World:
    """What a drawing may ask about: the catalog, the trees' shapes, and another item's picture set inside it."""

    def __init__(self):
        self.items = catalog()
        self.trees = json.load(open(os.path.join(ROOT, "data", "tree_shapes.json")))["families"]
        self.models = json.load(open(os.path.join(ROOT, "data", "building_models.json")))["buildings"]
        self.things = {i["id"]: i["look"] for c in json.load(open(os.path.join(ROOT, "data", "collections.json")))["collections"]
                       for i in c["items"]}
        self._boxes = {}

    def draw(self, p, item_id):
        if item_id.startswith(THING):
            things.thing(p, self.things[item_id[len(THING):]])
            return
        it = self.items[item_id]
        kind = it["kind"]
        if kind == "Crop":
            plants.crop(p, it)
        elif kind == "Tree":
            plants.tree(p, it["family"], it.get("color", "#d93b30"), self.trees.get(it["family"], {}), it.get("variety"))
        elif kind == "Bloom":
            name = it["family"].replace("_bloom", "")
            plants.bloom(p, name, it.get("color", "#d6304a"), it.get("accent", "#f2c94c"), "single_of" in it)
        elif kind == "Animal":
            animals.animal(p, it)
        elif kind in ("Building", "Decoration", "Vehicle"):
            places.place(p, it, self)
        else:
            goods.good(p, it, self)

    def box(self, item_id):
        """The drawn bounds of an item's picture (x0, y0, x1, y1), measured once."""
        if item_id not in self._boxes:
            p = kit.Icon()
            self.draw(p, item_id)
            self._boxes[item_id] = bounds(p)
        return self._boxes[item_id]

    def inset(self, p, item_id, cx, cy, size):
        """Item `item_id`'s whole picture drawn inside another, its longer side `size`, centred on (cx, cy)."""
        x0, y0, x1, y1 = self.box(item_id)
        s = size / max(x1 - x0, y1 - y0)
        with p.at(cx - (x0 + x1) / 2 * s, cy - (y0 + y1) / 2 * s, s):
            self.draw(p, item_id)


def bounds(p):
    from PIL import Image
    side = kit.BOX + 2 * PROBE_PAD
    svg = p.svg(view=(-PROBE_PAD, -PROBE_PAD, side, side), px=side // PROBE)
    png = subprocess.run(["rsvg-convert"], input=svg.encode(), capture_output=True, check=True).stdout
    box = Image.open(io.BytesIO(png)).convert("RGBA").getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox()
    if box is None:
        return (0, 0, kit.BOX, kit.BOX)
    return tuple(v * PROBE - PROBE_PAD for v in box)


def picture(world, item_id):
    """The finished file's text: the drawing framed square round what was drawn."""
    p = kit.Icon()
    world.draw(p, item_id)
    x0, y0, x1, y1 = bounds(p)
    side = max(x1 - x0, y1 - y0) * (1 + 2 * MARGIN)
    return p.svg(view=((x0 + x1) / 2 - side / 2, (y0 + y1) / 2 - side / 2, side, side))


def sheet(world, ids, path, cell=132, across=12):
    from PIL import Image, ImageDraw, ImageFont
    font = ImageFont.truetype(os.path.join(os.path.dirname(__file__), "..", "fonts", "BarnSans.ttf"), 11)
    rows = (len(ids) + across - 1) // across
    im = Image.new("RGB", (across * cell, rows * (cell + 16)), "#ffffff")
    d = ImageDraw.Draw(im)
    for n, item_id in enumerate(ids):
        x, y = (n % across) * cell, (n // across) * (cell + 16)
        try:
            svg = picture(world, item_id)
            png = subprocess.run(["rsvg-convert", "-w", str(cell - 12)], input=svg.encode(), capture_output=True,
                                 check=True).stdout
            pic = Image.open(io.BytesIO(png)).convert("RGBA")
            im.paste(pic, (x + 6, y + 4), pic)
        except Exception as e:   # (a sheet shows what fails beside what works)
            d.text((x + 6, y + 50), "ERR " + str(e)[:40], font=font, fill="#c0392b")
        d.text((x + cell / 2, y + cell + 6), item_id[:20], font=font, fill="#3a2414", anchor="mm")
    im.save(path)
    print("wrote", path, im.size)


def main():
    args = sys.argv[1:]

    def value(flag):
        return args[args.index(flag) + 1] if flag in args else ""

    world = World()
    ids = list(world.items)
    if value("--only"):
        ids = value("--only").split(",")
    if value("--kind") == "Thing":
        ids = [THING + i for i in world.things]
    elif value("--kind"):
        ids = [i for i in ids if world.items[i]["kind"] in value("--kind").split(",")]
    if "--v1" in args:
        first = set(json.load(open(os.path.join(ROOT, "data", "v1.json")))["items"])
        ids = [i for i in ids if i in first or world.items[i]["kind"] in ("Recipe", "Ingredient", "Material")]
    if value("--sheet"):
        sheet(world, ids, value("--sheet"))
        return
    os.makedirs(OUT, exist_ok=True)
    for item_id in ids:
        with open(os.path.join(OUT, item_id + ".svg"), "w") as f:
            f.write(picture(world, item_id))
        with open(os.path.join(OUT, item_id + ".svg.import"), "w") as f:
            f.write('[remap]\n\nimporter="keep"\n')   # (read as the file itself, drawn at the size it is shown)
    keep = '[remap]\n\nimporter="keep"\n'
    if not value("--only"):
        os.makedirs(THINGS, exist_ok=True)
        for thing_id, look in world.things.items():
            path = os.path.join(THINGS, things.file_name(look))
            with open(path, "w") as f:
                f.write(picture(world, THING + thing_id))
            with open(path + ".import", "w") as f:
                f.write(keep)
    print("%d pictures, %d collection things" % (len(ids), 0 if value("--only") else len(world.things)))


if __name__ == "__main__":
    main()
