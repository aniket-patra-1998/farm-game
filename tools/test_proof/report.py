#!/usr/bin/env python3
"""The test proof's own sums (tools/test_proof/run.sh): which functions are still to be broken and by which tests they are
judged (`work`), what stopped a run (`stopped`), and docs/TEST_MAP.md with data for `tools/dev.sh why` (`write`)."""
import glob
import gzip
import json
import os
import random
import re
import sys

TESTS_MOST = 8
AGAIN_MOST = 40      # ..and when none of those noticed, this many more
BROAD = 60           # a function more tests than this use says little about what a failing one broke
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))


def lines(path):
    return [json.loads(x) for x in open(path, encoding="utf-8") if x.startswith("{")] if os.path.exists(path) else []


def read(out):
    functions = json.load(open(os.path.join(out, "..", "proof_functions.json")))
    tests = [t for p in sorted(glob.glob(out + "/map_*.jsonl")) for t in lines(p)]
    broken = {}
    for r in (r for p in sorted(glob.glob(out + "/break_*.jsonl")) for r in lines(p)):
        if r["n"] not in broken or r["by"] or r.get("again"):   # (the second time round has the last word)
            broken[r["n"]] = r
    by = {}
    for t in tests:
        if t["ok"]:
            for n in t["used"]:
                by.setdefault(n, []).append(t)
    return functions, tests, broken, by


def work(out, part, sample=0):
    functions, _tests, broken, by = read(out)
    todo = []
    for n, f in enumerate(functions):
        if n in by and n not in broken and part in f[0]:
            near = sorted(by[n], key=lambda t: (len(t["used"]) * (0.2 + t["seconds"])))[:TESTS_MOST]
            todo.append({"n": n, "tests": [{"path": t["path"], "test": t["test"]} for t in near]})
    if sample:   # (a fair share of what is left, the same ones each time)
        todo = sorted(random.Random(1).sample(todo, min(sample, len(todo))), key=lambda t: t["n"])
    # (a file's functions are judged by the same suites: spread over the pieces of the run in turn)
    json.dump(todo, open(out + "/work.json", "w"))
    print("%d functions to break" % len(todo))


def again(out):
    """The functions nobody noticed, before more of the tests that use them: first those written since, then the next
    nearest. What is noticed now takes the place of what was not (`read` takes the last word)."""
    _functions, tests, broken, by = read(out)
    before = set(json.load(open(out + "/tests_before.json"))) if os.path.exists(out + "/tests_before.json") else \
        {t["test"] for t in tests}
    only = {"test_" + x for x in os.environ.get("TESTS", "").split(",") if x}   # (these alone, written or mended since)
    todo = []
    for n, r in sorted(broken.items()):
        if r["by"] or n not in by or (r.get("again") and not only):
            continue
        near = sorted(by[n], key=lambda t: (len(t["used"]) * (0.2 + t["seconds"])))
        old = [t for t in near if t["test"] in before][TESTS_MOST:]
        near = ([t for t in near if t["test"] not in before] + old)[:AGAIN_MOST]
        if only:
            near = [t for t in by[n] if "_".join(t["test"].split("_")[:2]) in only]
        if near:
            todo.append({"n": n, "again": True, "round": os.environ.get("TESTS", "") or "again",
                         "tests": [{"path": t["path"], "test": t["test"]} for t in near]})
    json.dump(todo, open(out + "/work.json", "w"))
    print("%d functions to break again" % len(todo))


def carry(out, old):
    """The game was copied afresh: what was broken before, under the functions' new numbers (one that is gone, or that
    a new one took the name of, is broken anew)."""
    was = ["%s:%s" % (f[0], f[1]) for f in json.load(open(old))]
    now = {"%s:%s" % (f[0], f[1]): n
           for n, f in enumerate(json.load(open(os.path.join(out, "..", "proof_functions.json"))))}
    for path in glob.glob(out + "/break_*.jsonl"):
        kept = [dict(r, n=now[was[r["n"]]]) for r in lines(path) if was[r["n"]] in now]
        open(path, "w").write("".join(json.dumps(r) + "\n" for r in kept))


def stopped(out, part, kind):
    """A piece of the run ended before its work: the function broken then ended it, unless it said so itself."""
    n = int(open("%s/now_%s" % (out, part)).read())
    path = "%s/%s_%s.jsonl" % (out, kind, part)
    rounds = {w["n"]: w.get("round", "") for w in json.load(open(out + "/work.json"))}
    if (n, rounds.get(n, "")) not in {(r["n"], r.get("round", "")) for r in lines(path)}:
        why = "%s/why_%s" % (out, part)
        by = "(the game never went on)" if os.path.exists(why) else "(the game stopped)"
        open(path, "a").write(json.dumps({"n": n, "by": by, "tried": 1, "failed": [], "round": rounds.get(n, "")}) + "\n")
        if os.path.exists(why):
            os.remove(why)


def point_work(out, many):
    """`many` functions whose breaking was noticed, at random (the same ones each time), to be broken again with every
    test that uses them run: does `why.py` name the one that was broken?"""
    _functions, _tests, broken, by = read(out)
    found = sorted(n for n, r in broken.items() if r["by"].startswith("test_") and len(by.get(n, [])) <= BROAD)
    some = random.Random(1).sample(found, min(many, len(found)))
    todo = [{"n": n, "all": True, "tests": [{"path": t["path"], "test": t["test"]} for t in by[n]]} for n in some]
    json.dump(todo, open(out + "/work.json", "w"))
    print("%d functions to break, each before every test that uses it" % len(todo))


def suite_of(path):
    return os.path.basename(path)[:-len("_test.gd")]


def relied_on(files):
    """How many of the game's other scripts use each one, by its class name, its path or its name on `Game`."""
    texts = {f: open(os.path.join(ROOT, f), encoding="utf-8").read() for f in files}
    game = texts.get("autoload/game.gd", "")
    marks = {}
    for f, text in texts.items():
        words = re.findall(r"^class_name (\w+)", text, re.M)
        if f.startswith("autoload/"):
            words.append(os.path.basename(f)[:-3].capitalize())
        for name in words:
            words = words + ["Game\\." + w for w in re.findall(r"^var (\w+)\s*(?::=|:)\s*%s\b" % name, game, re.M)]
        marks[f] = re.compile(r"\b(?:%s)\b|%s" % ("|".join(words) or "(?!)", re.escape(f)))
    return {f: sum(1 for g, text in texts.items() if g != f and mark.search(text)) for f, mark in marks.items()}


AREAS = (("autoload/", "The core (Game, Sound, Feedback)"), ("scripts/systems/", "The rules (systems)"),
         ("scripts/catalog/", "The items"), ("scripts/world3d/", "The farm in 3D"), ("scripts/world/", "The farm's ground"),
         ("scripts/hud", "The screens"), ("scripts/ui/", "The interface kit"), ("scripts/", "The rest"))
NAMED = 6            # functions named in a file's line
ROOTS = 20           # the scripts most others rely on


def share(part, whole):
    return "%d%%" % round(100.0 * part / whole) if whole else "-"


def write(out):
    functions, tests, broken, by = read(out)
    good = [t for t in tests if t["ok"]]
    number = {t["test"]: i for i, t in enumerate(good)}
    held = {"functions": {"%s:%s" % (f[0], f[1]): sorted(number[t["test"]] for t in by.get(n, []))
                          for n, f in enumerate(functions)},
            "tests": [[t["test"], suite_of(t["path"])] for t in good]}
    with gzip.GzipFile(os.path.join(HERE, "map.json.gz"), "wb", mtime=0) as f:
        f.write(json.dumps(held, separators=(",", ":"), sort_keys=True).encode())
    files = {}
    for n, f in enumerate(functions):
        seen = "unused" if n not in by else "untried" if n not in broken else \
            "noticed" if broken[n]["by"] else "missed"
        files.setdefault(f[0], {"unused": [], "untried": [], "noticed": [], "missed": []})[seen].append(f[1])
    many = relied_on(list(files))

    def sums(names):
        got = {k: sum(len(files[f][k]) for f in names) for k in ("unused", "untried", "noticed", "missed")}
        whole = sum(got.values())
        return whole, whole - got["unused"], got["noticed"], got["noticed"] + got["missed"]

    def caught(seen, tried, used):
        return "-" if not tried else share(seen, tried) + (" of a sample of %d" % tried if tried < used * 0.9 else "")

    def row(name, names):
        whole, used, seen, tried = sums(names)
        return "| %s | %d | %d | %s | %s |" % (name, len(names), whole, share(used, whole), caught(seen, tried, used))
    left, areas = list(files), []
    for start, name in AREAS:
        mine = [f for f in left if f.startswith(start)]
        left = [f for f in left if f not in mine]
        areas.append((name, mine))
    page = ["# The test map", "",
            "Written by `tools/test_proof/run.sh <godot> report` (do not edit). On a copy of the game each test was run alone",
            "to see which functions it uses; then each function was broken on purpose, to see whether the tests nearest to it",
            "notice. \"Noticed\" is the share of the broken ones that made a test fail. When tests fail, `tools/dev.sh why`",
            "goes back from them to the function they point at: of 36 functions broken to try it (2 Jan 2027, run.sh point) it",
            "named the script of 81% and the function itself of 56%; 92% when the function had been changed on the branch.", "",
            "| Part of the game | Scripts | Functions | A test uses | Noticed when broken |", "|---|---|---|---|---|"]
    page += [row(name, mine) for name, mine in areas] + [row("**All**", list(files))]
    page += ["", "## The roots: what most other scripts rely on", "",
             "| Script | Scripts that use it | Functions | A test uses | Noticed when broken |", "|---|---|---|---|---|"]
    for f in sorted(files, key=lambda f: (-many[f], f))[:ROOTS]:
        whole, used, seen, tried = sums([f])
        page.append("| %s | %d | %d | %s | %s |" % (f, many[f], whole, share(used, whole), caught(seen, tried, used)))
    page += ["", "## Blind spots", "", "What no test uses, and what was broken and no test noticed (the most first).", ""]
    for name, mine in areas:
        gaps = sorted((f for f in mine if files[f]["unused"] or files[f]["missed"]),
                      key=lambda f: (-len(files[f]["unused"]) - len(files[f]["missed"]), f))
        if not gaps:
            continue
        page += ["### " + name, ""]
        for f in gaps:
            said = []
            for k, word in (("missed", "not noticed"), ("unused", "no test uses")):
                if files[f][k]:
                    more = len(files[f][k]) - NAMED
                    said.append("%s: %s%s" % (word, ", ".join(files[f][k][:NAMED]), " and %d more" % more if more > 0 else ""))
            page.append("- %s: %s" % (f, "; ".join(said)))
        page.append("")
    open(os.path.join(ROOT, "docs", "TEST_MAP.md"), "w", encoding="utf-8").write("\n".join(page).rstrip() + "\n")
    print("\n".join(page[8:18]))


def pointed(out):
    """After run.sh point: how often why.py's list has the function that was broken."""
    import why
    functions, _tests, _broken, _by = read(out)
    held = why.the_map()
    number = {t[0]: i for i, t in enumerate(held["tests"])}
    places = []
    for r in (r for p in sorted(glob.glob(out + "/point_*.jsonl")) for r in lines(p)):
        failed = {number[t] for t in r["failed"] if t in number}
        if failed:
            name = "%s:%s" % (functions[r["n"]][0], functions[r["n"]][1])
            order = [x[1] for x in why.ranked(held, failed, set(range(len(number))))]
            score = [x[0] for x in why.ranked(held, failed, set(range(len(number)))) if x[1] == name]
            place = order.index(name) if score else 999
            same = name.split(":")[0] in [x.split(":")[0] for x in order[:why.SHOWN]]
            with_change = [x[1] for x in why.ranked(held, failed, set(range(len(number))), {name})].index(name) if score else 999
            places.append((place < why.SHOWN, same, with_change < why.SHOWN))
    print("%d broken: the function itself is named %s, its script %s, and with the change known %s" % (
        len(places), *(share(sum(p[k] for p in places), len(places)) for k in range(3))))


if __name__ == "__main__":
    what, out = sys.argv[1], sys.argv[2]
    if what == "work":
        work(out, sys.argv[3] if len(sys.argv) > 3 else "", int(os.environ.get("SAMPLE", "0")))
    elif what == "stopped":
        stopped(out, sys.argv[3], sys.argv[4])
    elif what == "again":
        again(out)
    elif what == "carry":
        carry(out, sys.argv[3])
    elif what == "write":
        write(out)
    elif what == "point":
        point_work(out, int(sys.argv[3]))
    elif what == "pointed":
        pointed(out)
