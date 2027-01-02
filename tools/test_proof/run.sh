#!/usr/bin/env bash
# The test proof (docs/TEST_MAP.md): is every part of the game really held by a test? On a copy of the game (never the
# game itself) it runs each test and notes which functions it uses, then breaks each function in turn and sees whether
# the tests that use it notice.
#   tools/test_proof/run.sh <godot> map             which test uses what (about 15 minutes)
#   tools/test_proof/run.sh <godot> break [part]    ..then each function broken (hours for all; part: of a file's path)
#   tools/test_proof/run.sh <godot> again           what nobody noticed, before more tests (after new ones: map first)
#   tools/test_proof/run.sh <godot> report          docs/TEST_MAP.md and map.json.gz from what has been run
#   tools/test_proof/run.sh <godot> point [many]    does why.py find what was broken? (some functions, every test)
# TESTS=1101,1102 (with again): only those tests, before all that is still unnoticed.
# SAMPLE=200 breaks only so many, at random: the 3D farm's functions take hours, and a share of them tells as much.
# Nothing here runs by itself or ships with the game. WORK=<folder> says where the copy is (default /tmp/test_proof).
set -uo pipefail
cd "$(dirname "$0")/../.."
GODOT="${1:?godot}"; DO="${2:?map, break, again, report or point}"; WORK="${WORK:-/tmp/test_proof}"; PARTS="${PARTS:-2}"
HERE="$PWD/tools/test_proof"; OUT="$WORK/game/proof_out"; STUCK=90; LOG_MOST=5000000

copy() {
	[ "$WORK" != "$PWD" ] && mkdir -p "$WORK/game" || exit 1
	(cd "$WORK/game" && find . -mindepth 1 -maxdepth 1 ! -name proof_out ! -name .godot -exec rm -rf {} +) || exit 1
	tar cf - --exclude=./.git --exclude=./art/licensed . | tar xf - -C "$WORK/game" || exit 1
	mkdir -p "$OUT"; touch "$WORK/game/.proof-copy" "$OUT/.gdignore"
	cp "$HERE/proof.gd" "$WORK/game/scripts/debug/proof.gd"
	cp "$HERE/proof_runner.gd" "$HERE/proof_runner.tscn" "$WORK/game/tests/"
	python3 "$HERE/instrument.py" "$WORK/game" || exit 1   # (only a marked copy: it changes the scripts)
	(cd "$WORK/game" && "$GODOT" --headless --path . --import >"$WORK/import.log" 2>&1)
	if grep -E -A1 "Parse Error" "$WORK/import.log" | head -6 | grep .; then
		echo "the copy does not compile: see tools/test_proof/instrument.py" >&2
		exit 1
	fi
}

play() {   # <mode> <part>: one piece of the run, its own user folder
	(cd "$WORK/game" && XDG_DATA_HOME="$WORK/user$2" "$GODOT" --headless --fixed-fps 60 --log-file /dev/null --path . \
		res://tests/proof_runner.tscn -- --proof="$1" --part="$2/$PARTS" 2>&1 |
		(head -c "$LOG_MOST" >"$WORK/$1_$2.log"; cat >/dev/null))   # (a broken function may complain without end)
}

case "$DO" in
map)
	[ -f "$WORK/game/proof_functions.json" ] && cp "$WORK/game/proof_functions.json" "$OUT/functions_before.json"
	ls "$OUT"/map_*.jsonl >/dev/null 2>&1 && grep -hoE '"test":"[^"]+"' "$OUT"/map_*.jsonl | cut -d'"' -f4 \
		| python3 -c 'import json,sys; print(json.dumps(sys.stdin.read().split()))' >"$OUT/tests_before.json"
	copy
	[ -f "$OUT/functions_before.json" ] && python3 "$HERE/report.py" carry "$OUT" "$OUT/functions_before.json"
	rm -f "$OUT"/map_*.jsonl
	for p in $(seq 1 "$PARTS"); do play map "$p" & done; wait
	tail -qn1 "$OUT"/map_*.jsonl | cut -c1-80 ;;
break|again|point)
	MODE=break; [ "$DO" = point ] && MODE=point
	if [ "$DO" = again ]; then
		python3 "$HERE/report.py" again "$OUT" || exit 1
	elif [ "$DO" = point ]; then
		rm -f "$OUT"/point_*.jsonl
		python3 "$HERE/report.py" point "$OUT" "${3:-40}" || exit 1
	else
		python3 "$HERE/report.py" work "$OUT" "${3:-}" || exit 1
	fi
	for p in $(seq 1 "$PARTS"); do
		(rm -f "$OUT/done_$p"
		while [ ! -f "$OUT/done_$p" ]; do
			play "$MODE" "$p" & job=$!
			while kill -0 $job 2>/dev/null; do   # (a function that never ends when broken: stopped, and it counts as noticed)
				sleep 5
				newest=$(stat -c %Y "$OUT/now_$p" 2>/dev/null || date +%s)
				if [ $(($(date +%s) - newest)) -gt $STUCK ]; then
					pkill -f -- "--proof=$MODE --part=$p/$PARTS"; echo hang >"$OUT/why_$p"
				fi
			done
			[ -f "$OUT/done_$p" ] || python3 "$HERE/report.py" stopped "$OUT" "$p" "$MODE"
		done) &
	done; wait
	[ "$DO" != point ] || python3 "$HERE/report.py" pointed "$OUT" ;;
report) python3 "$HERE/report.py" write "$OUT" ;;
esac
