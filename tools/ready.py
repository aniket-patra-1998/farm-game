#!/usr/bin/env python3
"""Is it finished? What an animal or a home still lacks before it can ship (docs/PIPELINE.md, "Finish"):

    tools/ready.py                 everything in the game (tools/dev.sh lint runs this)
    tools/ready.py penguin zoo     these only, with what is fine and what is worth knowing

The rules are data (tools/content_rules.json); this only compares. Exit 1 when anything is missing."""
import json
import os
import struct
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def read(path):
    with open(os.path.join(ROOT, path), encoding="utf-8") as f:
        return json.load(f)


def rows(path):
    """Every item of a catalog file, its family's defaults under its own fields."""
    out = {}
    for family in read(path)["families"]:
        for v in family["variants"]:
            out[v["id"]] = {**family.get("defaults", {}), **v, "family": family["id"]}
    return out


def triangles(path):
    """A model file's triangles, all its parts together."""
    with open(path, "rb") as f:
        head = f.read(20)
        doc = json.loads(f.read(struct.unpack("<I", head[12:16])[0]))
    return sum(doc["accessors"][p["indices"]]["count"] // 3 for m in doc["meshes"] for p in m["primitives"])


class Ready:
    def __init__(self):
        self.rules = read("tools/content_rules.json")
        self.animals = rows("data/catalog/animals.json")
        self.buildings = rows("data/catalog/buildings.json")
        self.assets = read("data/assets.json")["assets"]
        self.noses = read("data/animal_sleep.json")["noses"]
        self.strides = read("data/animal_strides.json")["strides"]
        self.guide = read("data/scale_guide.json")["animals"]
        self.sounds = read("data/sounds.json")
        self.models = read("data/building_models.json")["buildings"]
        self.life = read("data/zoo.json")
        self.held = {a for b in self.buildings.values() for a in b.get("holds", [])}

    def animal(self, name):
        """(what is missing, what is worth knowing) for one animal."""
        a, bad, note = self.animals[name], [], []
        if name not in self.held:
            note.append("no home holds it (data/catalog/buildings.json `holds`)")
        if not a.get("look") and not a.get("limited"):
            note.append("no `look`: the line its picture is described by (docs/CATALOG.md)")
        # (a bee has a drawn one; test 1028 holds every photo to its model as it is)
        if not any(os.path.exists(os.path.join(ROOT, "art/icons", p % name)) for p in ("photos/%s.photo", "items/%s.svg")):
            bad.append("no picture for its card: run tools/make_photos.tscn")
        self._file(name, a, bad, note)
        if a["family"] in self.rules["strict_families"]:
            self._money(name, a, bad)
            self._own(name, a, bad)
        return bad, note

    def _file(self, name, a, bad, note):
        """Its model: there, inside its budget, and the lists made from it in step."""
        rule = self.rules["animal"]
        entry = self.assets.get(name)
        if entry is None:
            (bad if a["family"] in self.rules["strict_families"] else note).append("no model file in data/assets.json")
            return
        path = os.path.join(ROOT, entry["model"].replace("res://", ""))
        if not os.path.exists(path):
            bad.append("its model file is missing: %s" % entry["model"])
            return
        if entry.get("budget") != "animal":
            return
        have, kb = triangles(path), os.path.getsize(path) // 1024
        if have > rule["triangles"]:
            bad.append("%d triangles, over the %d an animal may have" % (have, rule["triangles"]))
        if kb > rule["kilobytes"]:
            bad.append("%d KB, over the %d an animal may weigh" % (kb, rule["kilobytes"]))
        note.append("%d triangles, %d KB" % (have, kb))
        if not a.get("limited") and a["family"] != "bee":   # (a bee is never seen to walk or sleep)
            for what, held in (("sleeping pose", self.noses), ("stride", self.strides)):
                if name not in held:
                    bad.append("no %s measured: tools/dev.sh animals \"%s\"" % (what, name.replace("_", " ")))

    def _money(self, name, a, bad):
        rule = self.rules["animal"]
        if a.get("limited"):
            plain = self.animals.get(name[len(a["variety"]) + 1:], {})
            if a.get("gem_cost") not in rule["gem_prices"]:
                bad.append("%s gems: not one of the agreed prices %s" % (a.get("gem_cost"), rule["gem_prices"]))
            if plain and abs(a["payout"] - rule["gem_pays"] * plain["payout"]) > 5:
                bad.append("pays %d; a gem type pays %s times the plain one's %d" % (
                    a["payout"], rule["gem_pays"], plain["payout"]))
        elif a["cost"]:
            days = a["cost"] / a["payout"] * a["cycle_seconds"] / 86400
            low, high = rule["payback_days"]
            if not low <= days <= high:
                bad.append("paid back in %.1f days; the rule is %s to %s" % (days, low, high))
        elif a["unlock_level"] != rule["not_sold_level"]:
            bad.append("costs nothing at level %d; one never sold is level %d" % (a["unlock_level"], rule["not_sold_level"]))
        elif not self._comes(name):
            bad.append("neither sold nor brought by a home (data/zoo.json `comes`, `grown`): nobody can get it")

    def _comes(self, name):
        for home in self.rules["habitat"]["homes"]:
            row = self.life.get(home, {})
            if name in row.get("comes", {}) or any(name in more for more in row.get("grown", {}).values()):
                return True
        return False

    def _own(self, name, a, bad):
        """What only a plain wild animal needs: its size, its voice, its five gem types."""
        if a.get("limited"):
            return
        for kind in self.rules["animal"]["gem_types"]:
            if "%s_%s" % (kind, name) not in self.animals:
                bad.append("no %s type (tools/make_limited.py)" % kind.replace("_", " "))
        if name not in self.guide["ids"] and a["family"] not in self.guide["families"]:
            bad.append("no size beside the others (data/scale_guide.json)")
        voices = self.sounds
        if name not in voices["quiet"] and name not in voices["own_voices"] and name not in voices["voices"]:
            bad.append("no voice and not listed as `quiet` (data/sounds.json)")

    def habitat(self, name):
        """(what is missing, what is worth knowing) for one home of wild animals."""
        b, rule, bad, note = self.buildings[name], self.rules["habitat"], [], []
        sizes = b.get("sizes", [])
        if [s["capacity"] for s in sizes] != rule["capacity"]:
            bad.append("room for %s; the rule is %s" % ([s["capacity"] for s in sizes], rule["capacity"]))
        if (b["w"], b["h"]) != (rule["tiles"], rule["tiles"]):
            bad.append("%d by %d tiles; the rule is %d" % (b["w"], b["h"], rule["tiles"]))
        self._growing(b, sizes, bad)
        if name not in self.models:
            bad.append("no record in data/building_models.json")
        if name not in self.life:
            bad.append("no life in data/zoo.json: its rooms and its yard would stand empty")
        entry = self.assets.get(name)
        if entry is None:
            bad.append("no model files in data/assets.json (tools/export_buildings.tscn)")
        else:
            files = [entry["model"].replace("{level}", str(i + 1)) for i in range(len(sizes))]
            files += [entry["site"].replace("{stage}", str(i)) for i in range(rule["building_steps"])]
            for i, res in enumerate(files):
                path = os.path.join(ROOT, res.replace("res://", ""))
                if not os.path.exists(path):
                    bad.append("missing: %s" % res)
                elif i < len(sizes):
                    have = triangles(path)
                    note.append("size %d: %d triangles" % (i + 1, have))
                    if have > rule["triangles"]:
                        bad.append("size %d: %d triangles, over %d" % (i + 1, have, rule["triangles"]))
        plain = [x for x in b["holds"] if not self.animals[x].get("limited")]
        sold = [x for x in plain if self.animals[x]["cost"]]
        note.append("%d kinds, %d of them sold" % (len(plain), len(sold)))
        if len(sold) < rule["sold_at_least"]:
            bad.append("only %d kinds are sold; at least %d" % (len(sold), rule["sold_at_least"]))
        first = min(self.animals[x]["unlock_level"] for x in sold) if sold else 0
        if first > b["unlock_level"]:
            bad.append("opens at level %d with nothing to buy for it until %d" % (b["unlock_level"], first))
        return bad, note

    def _growing(self, b, sizes, bad):
        """Each size asks for a few levels, some stars and a step more of each material than the one before."""
        rule, before, level = self.rules["habitat"], b.get("build_materials", {}), b["unlock_level"]
        if sorted(before) != sorted(rule["materials"]):
            bad.append("built from %s; the rule is %s" % (sorted(before), sorted(rule["materials"])))
        for s in sizes[1:]:
            needs, stuff = s.get("requires", {}), s.get("materials", {})
            if needs.get("level", 0) - level != rule["level_between_sizes"]:
                bad.append("%s: level %s; the rule is %d after the size before" % (
                    s["name"], needs.get("level"), rule["level_between_sizes"]))
            if not needs.get("stars"):
                bad.append("%s asks for no stars" % s["name"])
            for m in rule["materials"]:
                if stuff.get(m, 0) - before.get(m, 0) != rule["materials_step"]:
                    bad.append("%s: %s %s; the rule is %d more than the size before" % (
                        s["name"], stuff.get(m, 0), m, rule["materials_step"]))
            before, level = stuff, needs.get("level", level)

    def one(self, name):
        if name in self.animals:
            return self.animal(name)
        if name in self.rules["habitat"]["homes"]:
            return self.habitat(name)
        if name in self.buildings:
            return [], ["a home or building of the farm: held by the tests, not by these rules"]
        return ["not in the catalog: an animal needs its row in data/catalog/animals.json, a home of wild animals"
                " its row in buildings.json and its name in tools/content_rules.json"], []


def main():
    ready, asked = Ready(), [a.replace(" ", "_") for a in sys.argv[1:]]
    names = asked or list(ready.animals) + ready.rules["habitat"]["homes"]
    missing = 0
    for name in names:
        bad, note = ready.one(name)
        missing += len(bad)
        if asked:
            print("%s: %s" % (name, "NOT READY" if bad else "ready"))
        for line in bad:
            print("  missing: %s%s" % ("" if asked else name + ": ", line))
        for line in note if asked else []:
            print("  note: %s" % line)
    print("content rules: %s" % ("%d things missing (docs/PIPELINE.md)" % missing if missing else
                                 "ok (%d checked)" % len(names)))
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
