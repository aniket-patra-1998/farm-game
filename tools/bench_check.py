#!/usr/bin/env python3
"""Whether every phone of a benchmark run measured a real farm: python3 tools/bench_check.py <folder of reports>.

A report (LoadBenchmark, one JSON file a phone) says how long each farm took to build; -1 is a farm that never was
built, so every number after it is an empty farm's. Exit 1 when a phone has one, or has no report of a farm at all.
"""
import json
import pathlib
import sys

FARMS = ["own_farm", "showcase_cold", "showcase_warm", "filled"]


def problems(report):
    """What is wrong with one phone's report, in words ([]: nothing)."""
    seen = [f for f in FARMS if isinstance(report.get(f), dict)]
    if not seen:
        return ["it measured no farm"]
    return ["%s was never built" % f for f in seen if report[f].get("built_ms", -1) < 0]


def main(folder):
    bad = 0
    for path in sorted(pathlib.Path(folder).glob("*.json")):
        wrong = problems(json.loads(path.read_text()))
        if wrong:
            bad += 1
            print("::error::%s: %s" % (path.stem, ", ".join(wrong)))
        else:
            print("%s: every farm was built" % path.stem)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
