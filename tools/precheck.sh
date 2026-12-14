#!/usr/bin/env bash
# What CI checks, run here before a push (tools/precheck.sh [path/to/godot] [--fast]): the line and file limits gdlint
# enforces (gdlint itself when installed), the generated documents, player-facing text, then every test with
# the engine log gate. Stops at the first failure.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${1:-godot}"
# The tree this run checks, files not yet committed included: a run that passes leaves it in .git/precheck-ok, and
# the pre-push hook lets a push of that tree (or of it plus docs) straight through (tools/dev.sh full, status).
tree_now() {
	local idx
	idx="$(mktemp)"
	cp "$(git rev-parse --git-dir)/index" "$idx" 2>/dev/null || true
	GIT_INDEX_FILE="$idx" git add -A >/dev/null 2>&1
	GIT_INDEX_FILE="$idx" git write-tree
	rm -f "$idx"
}
TREE="$(tree_now 2>/dev/null || true)"
echo "PRECHECK TREE $TREE"
# No test is lost on the way: a branch never has fewer tests than main (a test file written over by a new one of
# the same name once took twelve tests with it, 15 Dec). A test removed on purpose: say so in KEEP_FEWER_TESTS.
if git rev-parse --verify -q origin/main >/dev/null; then
	main_tests="$(git grep -h -c "^func test_" origin/main -- tests/suites | awk '{s+=$1} END {print s+0}')"
	now_tests="$(cat tests/suites/*.gd | grep -c "^func test_" || true)"
	if [ "$now_tests" -lt "$main_tests" ] && [ -z "${KEEP_FEWER_TESTS:-}" ]; then
		echo "TESTS LOST: $now_tests tests here, $main_tests on main (set KEEP_FEWER_TESTS=why to remove some)"
		exit 1
	fi
	echo "tests: $now_tests (main $main_tests)"
fi
if command -v gdlint >/dev/null; then
	gdlint autoload scripts tests tools
else
	python3 - <<'PY'
import pathlib, re, sys
limits = dict(re.findall(r"^(max-line-length|max-file-lines):\s*(\d+)", open(".gdlintrc").read(), re.M))
bad = []
# What gdlint checks that a script can get wrong without noticing: the line and file limits, the order of
# definitions at the top of a file, the same resource loaded twice in one file, and a name that ends with an
# underscore (in_, name_: gdlint's name rules refuse it, and it failed CI on main and two pull requests), a class
# variable not in snake_case, and an indent of tabs and spaces mixed.
NAMED = re.compile(r"\b(?:var|const|for)\s+([A-Za-z_]\w*)")
ARGUMENT = re.compile(r"(?:^|,)\s*([A-Za-z_]\w*)\s*(?=[:=,]|$)")
RANK = [("signal", 1), ("enum", 2), ("const", 3), ("static var", 4), ("@export", 5), ("var _", 6.5), ("var", 6), ("@onready", 7),
        ("static func", 8), ("func", 8), ("class ", 8)]
for f in sorted(p for d in ("autoload", "scripts", "tests", "tools") for p in pathlib.Path(d).rglob("*.gd")):
    lines = f.read_text().split("\n")
    if len(lines) > int(limits["max-file-lines"]):
        bad.append(f"{f}: {len(lines)} lines")
    bad += [f"{f}:{n}: {len(l)} characters" for n, l in enumerate(lines, 1) if len(l) > int(limits["max-line-length"])]
    seen = 0
    for n, l in enumerate(lines, 1):
        lead = l[:len(l) - len(l.lstrip(" \t"))]
        if " " in lead and "\t" in lead:   # (failed CI three times on 2 and 3 Dec)
            bad.append(f"{f}:{n}: mixed tabs and spaces (mixed-tabs-and-spaces)")
        m = re.match(r"(?:static\s+)?var\s+([A-Za-z_]\w*)", l)
        if m and not re.fullmatch(r"_?[a-z][a-z0-9_]*", m.group(1)):
            bad.append(f"{f}:{n}: {m.group(1)} isn't snake_case (class-variable-name)")
        names = NAMED.findall(l)
        if l.lstrip().startswith(("func ", "static func ")) and "(" in l and ")" in l:
            names += ARGUMENT.findall(l[l.index("(") + 1:l.rindex(")")])
        bad += [f"{f}:{n}: {x} ends with an underscore (gdlint's name rules)" for x in names if x.endswith("_")]
        for word, rank in RANK:
            if l.startswith(word):
                if rank < seen:   # (public variables before private ones)
                    bad.append(f"{f}:{n}: definition out of order (class-definitions-order)")
                seen = max(seen, rank)
                break
    loads = re.findall(r'(?<!pre)load\("([^"]+)"\)', "\n".join(lines))
    bad += [f"{f}: {x} loaded twice (duplicated-load)" for x in sorted(set(loads)) if loads.count(x) > 1]
print("\n".join(bad) or "gdlint limits: ok (gdlint itself isn't installed)")
sys.exit(1 if bad else 0)
PY
fi
python3 tools/make_catalog.py --check
python3 tools/make_art_manifest.py --check
python3 tools/make_notebook.py --check
python3 tools/make_art_versions.py --check
python3 tools/make_limited.py --check
python3 tools/make_level_packs.py --check
python3 tools/paint_plants.py --check
python3 tools/strings_lint.py
# --fast (tools/precheck.sh <godot> --fast): only the checks above, in seconds; the push hook runs everything.
if [ "${2:-}" = "--fast" ]; then echo "precheck --fast: static checks ok (tests and the probe not run)"; exit 0; fi
if [ "${PRECHECK_STOP:-}" = lint ]; then exit 0; fi   # (tools/dev.sh lint: the checks that need no engine)
log="$(mktemp)"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
rc=0
"$GODOT" --headless --path . res://tests/run_tests.tscn >"$log" 2>&1 || rc=$?
if grep -E "Parse Error|Compile Error|Failed to load script" "$log"; then echo "A script didn't load"; exit 1; fi
grep -E "checks, 0 failed" "$log" || { grep -E "^FAIL|^  - " "$log"; echo "Tests didn't all pass"; exit 1; }
if [ "$rc" != 0 ]; then echo "The tests passed but the engine crashed on quit (exit $rc)"; exit 1; fi
python3 tools/check_godot_log.py "$log"
# The game played as a player plays it, held to data/perf_targets.json (tools/session_probe; CI runs it too).
plog="$(mktemp)"
prc=0
"$GODOT" --headless --path . res://tools/session_probe.tscn -- --quality=low --farms=new,showcase,filled \
  --frames=120 --targets >"$plog" 2>&1 </dev/null || prc=$?
# An abort on quit after every result is in ("corrupted size" in the engine's teardown, about one run in three
# since 28 Nov; not seen under gdb or glibc's malloc checks): run once more, so only a crash that repeats fails.
# (29 Nov: it is older than any change of that week, seen back to ef9692ea, and only with --targets on a machine
# slow enough that a scene is played again: the tool's teardown, not the game's; up to two more tries.)
for again in 1 2; do
  if [ "$prc" = 134 ] && grep -q "perf targets: all met" "$plog"; then
    echo "the session probe aborted on quit; running it again ($again)"
    prc=0
    "$GODOT" --headless --path . res://tools/session_probe.tscn -- --quality=low --farms=new,showcase,filled \
      --frames=120 --targets >"$plog" 2>&1 </dev/null || prc=$?
  fi
done
grep -E "perf targets|PERF TARGETS" "$plog" | cut -c1-600
grep -q "perf targets: all met" "$plog" || { echo "The session probe's targets were missed"; exit 1; }
if [ "$prc" != 0 ]; then echo "The session probe failed (exit $prc)"; exit 1; fi
# Passed, and nothing changed while it ran: this tree is good to push.
if [ -n "$TREE" ] && [ "$(tree_now)" = "$TREE" ]; then echo "$TREE" >"$(git rev-parse --git-dir)/precheck-ok"; fi
