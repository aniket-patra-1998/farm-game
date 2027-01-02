#!/usr/bin/env python3
"""From failing tests back to the part of the game that broke (tools/dev.sh why; it also runs by itself after a failed
check). The test map (map.json.gz, made by run.sh) knows which functions every test uses. A function that all the
failing tests use and few of the passing ones do is the likeliest to be broken, and one that was changed on this
branch more so.

    python3 tools/test_proof/why.py test_1049 1099       those tests failed, the rest of the game's passed
    python3 tools/test_proof/why.py --log=<a run's log>  the failures in a log (--suites=hud,saving: only those ran)
"""
import gzip
import json
import math
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
MAP = os.path.join(HERE, "map.json.gz")
SHOWN = 5            # functions named
CHANGED = 2.0        # a function changed on this branch counts this many times as likely
FUNC = re.compile(r"^(?:static )?func (\w+)")


def the_map():
    return json.loads(gzip.open(MAP, "rt", encoding="utf-8").read())


def ranked(held, failed, ran, changed=()):
    """[(score, function, how many of the failed use it, how many of the passed)], the likeliest first."""
    out = []
    for name, used in held["functions"].items():
        users = set(used) & ran
        bad = len(users & failed)
        if bad:
            score = bad / math.sqrt(len(failed) * len(users)) * (CHANGED if name in changed else 1.0)
            out.append((score, name, bad, len(users) - bad))
    return sorted(out, key=lambda r: (-r[0], r[1]))


def changed_here():
    """The functions this branch changed, committed or not: "file:function"."""
    def git(*words):
        return subprocess.run(("git", "-C", ROOT) + words, capture_output=True, text=True, check=False).stdout
    base = git("merge-base", "HEAD", "origin/main").strip() or "HEAD"
    out, path, where = set(), "", []
    for line in git("diff", "-U0", base, "--", "*.gd").splitlines():
        if line.startswith("+++ "):
            path = line[6:]
            full = os.path.join(ROOT, path)
            where = [""]
            for text in (open(full, encoding="utf-8") if os.path.exists(full) else ()):
                found = FUNC.match(text)
                where.append(found.group(1) if found else where[-1])
        elif line.startswith("@@"):
            at = re.search(r"\+(\d+)(?:,(\d+))?", line)
            first, many = int(at.group(1)), int(at.group(2) or 1)
            out |= {"%s:%s" % (path, where[n]) for n in range(first, first + max(many, 1)) if n < len(where)}
    return out


def main(words):
    held = the_map()
    names = held["tests"]
    log = next((w[6:] for w in words if w.startswith("--log=")), "")
    parts = next((w[9:].split(",") for w in words if w.startswith("--suites=")), [])
    asked = [w for w in words if not w.startswith("--")]
    if log:
        asked = re.findall(r"^  - (test_\w+)", open(log, encoding="utf-8", errors="replace").read(), re.M)
    numbers = {re.sub(r"^(?:test_)?(\d+).*", r"\1", w) for w in asked}
    failed = {n for n, (test, _s) in enumerate(names) if test.split("_")[1] in numbers or test in asked}
    if not failed:
        if numbers:
            print("why: these tests are not in the map (new since it was made: tools/test_proof/run.sh <godot> map)")
        return
    ran = {n for n, (_t, suite) in enumerate(names) if not parts or any(suite.startswith(p) for p in parts)} | failed
    changed = changed_here()
    print("where to look first (%d failing tests share these parts of the game):" % len(failed))
    for _score, name, bad, good in ranked(held, failed, ran, changed)[:SHOWN]:
        path, func = name.split(":")
        print("  %s  %s()%s: used by %d of the failing tests and %d that passed" % (
            path, func, ", changed on this branch" if name in changed else "", bad, good))


if __name__ == "__main__":
    main(sys.argv[1:])
