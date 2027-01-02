#!/usr/bin/env bash
# One door to the checks a change needs, with short output (CLAUDE.md "Working here"; the how and when:
# .claude/skills/check-change, look-check, ship-change):
#   tools/dev.sh setup               once per clone: the pre-push hook switched on; says which Godot it found
#   tools/dev.sh sync                fetches, and says how far main has moved past this branch
#   tools/dev.sh lint                the checks that need no engine (seconds): lint, generated files, strings
#   tools/dev.sh test <part>[,..]    the suites whose file names contain a part (tests/suites/<part>*_test.gd)
#   tools/dev.sh full                the whole pre-push check, started in the background (about 5 minutes)
#   tools/dev.sh slow                the few slow tests the full check leaves to CI (about 4 minutes)
#   tools/dev.sh status [seconds]    how that run stands; with a number, waits up to that long for its end
#   tools/dev.sh probe               the session probe alone, twice (a slow machine or a slow game?)
#   tools/dev.sh shot <scene> [..]   a tool scene that needs a renderer, under xvfb; lists the pictures made
#   tools/dev.sh ready [id ..]       what an animal or a wild home still lacks (docs/PIPELINE.md); bare: everything
#   tools/dev.sh animals "<a>,<b>"   those animals made again from the art tool, and every list that follows
#   tools/dev.sh show <what> [..]    a home or animals side by side as the phone draws them (tools/show.gd)
#   tools/dev.sh regen               every generated list made again (after a catalog or art change)
#   tools/dev.sh why [tests]         from failing tests to the part that broke (bare: the last full run's failures)
#   tools/dev.sh next-test           the next free test number
#   tools/dev.sh godot               the engine these use: $GODOT, else `godot` on the PATH, else ~/godot
set -uo pipefail
cd "$(dirname "$0")/.."
GITDIR="$(git rev-parse --git-dir)"
LOG="$GITDIR/precheck.log"          # the last full run (kept out of the working tree)
STAMP="$GITDIR/precheck-ok"         # the tree the pre-push check last passed on (tools/hooks/pre-push reads it)
PROBE="res://tools/session_probe.tscn -- --quality=low --farms=new,showcase,filled,homes --frames=120 --targets"
SHOT_SIZE="${SHOT_SIZE:-1280x720}"   # the screen a `shot` draws on (CI's; SHOT_SIZE=1920x1080 for a larger one)

find_godot() {
	local found="${GODOT:-}"
	[ -z "$found" ] && found="$(command -v godot || true)"
	local dir
	for dir in "$HOME/godot" /home/claude/godot; do   # (the second: where the cloud sessions keep it)
		[ -z "$found" ] && [ -x "$dir/godot" ] && found="$dir/godot"
		[ -z "$found" ] && found="$(ls -1 "$dir"/Godot_v*_linux.x86_64 2>/dev/null | sort -V | tail -1)"
	done
	if [ -z "$found" ] || [ ! -x "$found" ]; then
		local want
		want="$(grep -m1 -oE 'GODOT_VERSION: *[0-9.]+' .github/workflows/tests.yml | grep -oE '[0-9.]+$')"
		echo "no Godot found: set GODOT, or unzip Godot $want (the link is in .github/workflows/tests.yml)" \
			"into ~/godot" >&2
		return 1
	fi
	echo "$found"
}

# The tree as it stands now, files not yet committed included (what a check really ran on).
tree_now() {
	local idx
	idx="$(mktemp)"
	cp "$GITDIR/index" "$idx" 2>/dev/null || true
	GIT_INDEX_FILE="$idx" git add -A >/dev/null 2>&1
	GIT_INDEX_FILE="$idx" git write-tree
	rm -f "$idx"
}

# The project imported again when the commit under it has changed (a branch switch, main brought in): run on a
# stale import, the engine can sit for ever on a new addon or class instead of failing.
fresh_import() {   # godot
	local at
	at="$(git rev-parse HEAD)"
	[ "$(cat "$GITDIR/imported-at" 2>/dev/null)" = "$at" ] && [ -d .godot ] && return 0
	echo "importing the project (the code under it changed)"
	timeout 600 "$1" --headless --path . --import >/dev/null 2>&1 || true
	echo "$at" >"$GITDIR/imported-at"
}

run_tests() {   # godot, parts
	timeout "${TEST_TIMEOUT:-900}" "$1" --headless --path . res://tests/run_tests.tscn -- "--only=$2" 2>&1 \
		</dev/null || echo "TESTS STOPPED (exit $?: 124 is the ${TEST_TIMEOUT:-900} s limit)"
}

why() {   # the part of the game that failing tests point at (docs/TEST_MAP.md)
	python3 tools/test_proof/why.py "$@" || true
}

cmd="${1:-help}"
shift || true
case "$cmd" in
godot)
	find_godot ;;
setup)
	git config core.hooksPath tools/hooks
	echo "pre-push hook on (tools/hooks). Godot: $(find_godot || echo none)"
	for tool in gdlint xvfb-run rsvg-convert gh; do
		command -v "$tool" >/dev/null || echo "not installed: $tool"
	done ;;
sync)
	git fetch -q origin "+refs/heads/*:refs/remotes/origin/*" || exit 1
	echo "$(git rev-parse --abbrev-ref HEAD): main is $(git rev-list --count HEAD..origin/main) ahead of it," \
		"it is $(git rev-list --count origin/main..HEAD) ahead of main" ;;
lint)
	PRECHECK_STOP=lint tools/precheck.sh ;;
test)
	[ $# -ge 1 ] || { echo "which suites? e.g. tools/dev.sh test hud,saving"; exit 2; }
	G="$(find_godot)" || exit 1
	fresh_import "$G"
	out="$(run_tests "$G" "$1")"
	if grep -qE "Parse Error|Compile Error|Failed to load script|Could not find type" <<<"$out"; then
		echo "a script didn't load: importing the project and trying once more"   # (a new class_name)
		rm -f "$GITDIR/imported-at"
		fresh_import "$G"
		out="$(run_tests "$G" "$1")"
	fi
	grep -E "^FAIL|^  - |checks,|SCRIPT ERROR|Parse Error|Compile Error|Failed to load|TESTS STOPPED" <<<"$out" \
		| head -40
	grep -qE "checks, 0 failed" <<<"$out" || { why --log=<(echo "$out") --suites="$1"; false; } ;;
slow)
	G="$(find_godot)" || exit 1
	fresh_import "$G"
	out="$(tools/run_tests.sh "$G" slow)"
	rc=$?
	grep -E "^FAIL|^  - |^all pieces|SCRIPT ERROR|Parse Error" <<<"$out" | head -40
	exit $rc ;;
full)
	G="$(find_godot)" || exit 1
	if [ -f "$LOG" ] && ! grep -q "^PRECHECK EXIT" "$LOG" && pgrep -f "tools/precheck.sh" >/dev/null; then
		echo "a full run is already going: tools/dev.sh status"; exit 1
	fi
	: >"$LOG"
	(nohup bash -c "tools/precheck.sh '$G' >>'$LOG' 2>&1; echo \"PRECHECK EXIT \$?\" >>'$LOG'" \
		>/dev/null 2>&1 &)
	echo "started (about 5 minutes; lint fails within one). Don't render or edit meanwhile: tools/dev.sh status 540" ;;
status)
	[ -f "$LOG" ] || { echo "no full run yet: tools/dev.sh full"; exit 1; }
	left="${1:-0}"
	while ! grep -q "^PRECHECK EXIT" "$LOG" && [ "$left" -gt 0 ]; do sleep 10; left=$((left - 10)); done
	if ! grep -q "^PRECHECK EXIT" "$LOG"; then
		echo "still running; last line: $(tail -1 "$LOG" | cut -c1-160)"; exit 3
	fi
	grep -E "checks, [0-9]+ failed|godot log:|perf targets|PERF TARGETS" "$LOG" | cut -c1-400
	if grep -q "^PRECHECK EXIT 0" "$LOG"; then
		echo "passed: a push of this tree goes straight through the hook"; exit 0
	fi
	grep -E "^FAIL|^  - |characters$|out of order|loaded twice|ends with an underscore|not up to date|problems" \
		"$LOG" | head -30
	why --log="$LOG"
	tail -3 "$LOG" | cut -c1-300
	exit 1 ;;
probe)
	# After a full run failed on a missed target only: met twice running here, it was the machine, and this
	# tree is stamped as passed (say so in the pull request). Missed again, it is the game.
	G="$(find_godot)" || exit 1
	for round in 1 2; do
		# shellcheck disable=SC2086
		out="$("$G" --headless --path . $PROBE 2>&1 </dev/null)"
		grep -E "perf targets|PERF TARGETS" <<<"$out" | cut -c1-400
		grep -q "perf targets: all met" <<<"$out" || { echo "missed on round $round: look at the scene named"; exit 1; }
	done
	if [ -f "$LOG" ] && grep -q "checks, 0 failed" "$LOG" && grep -q "session probe's targets were missed" "$LOG" \
		&& [ "$(sed -n 's/^PRECHECK TREE //p' "$LOG" | tail -1)" = "$(tree_now)" ]; then
		tree_now >"$STAMP"
		echo "the full run's only failure was this probe, now met twice: stamped as passed"
	fi ;;
shot)
	[ $# -ge 1 ] || { echo "which scene? e.g. tools/dev.sh shot tools/look_shot.tscn -- --views=all"; exit 2; }
	G="$(find_godot)" || exit 1
	fresh_import "$G"
	scene="res://${1#res://}"
	shift
	mark="$(mktemp)"
	outdir=""
	for arg in "$@"; do case "$arg" in --out=*) outdir="${arg#--out=}" ;; esac; done
	xvfb-run -a -s "-screen 0 ${SHOT_SIZE}x24" "$G" --rendering-method gl_compatibility --path . \
		--resolution "$SHOT_SIZE" "$scene" "$@" 2>&1 </dev/null \
		| grep -E "SCRIPT ERROR|Parse Error|^ERROR|FAIL|CHANGED|wrote|saved" | head -20
	echo "pictures made:"
	find ci_shots ${outdir:+"$outdir"} -newer "$mark" -type f 2>/dev/null | sort | head -40
	rm -f "$mark" ;;
regen)
	G="$(find_godot)" || exit 1
	"$G" --headless --path . -s tools/make_easy_shaders.gd >/dev/null 2>&1 \
		|| { echo "tools/make_easy_shaders.gd failed"; exit 1; }   # (shaders/easy: EasyLight)
	"$G" --headless --path . res://tools/feet.tscn >/dev/null 2>&1 </dev/null \
		|| { echo "tools/feet.tscn failed"; exit 1; }   # (where things meet the ground: Feet)
	for tool in make_catalog make_art_manifest make_notebook make_art_versions make_limited make_level_packs; do
		python3 "tools/$tool.py" >/dev/null || { echo "tools/$tool.py failed"; exit 1; }
	done
	echo "made again; changed:"; git status --short | head -20
	echo "(not made here: the painted crops, tools/paint_plants.py; animal strides, tools/animal_strides.tscn)" ;;
ready)
	python3 tools/ready.py "$@" ;;
animals)
	# One at a time, and in this order: each step reads what the one before it wrote.
	[ $# -ge 1 ] || { echo 'which animals, by the art tool'"'"'s names? e.g. tools/dev.sh animals "penguin,barn owl"'; exit 2; }
	G="$(find_godot)" || exit 1
	IFS=, read -ra names <<<"$1"
	for name in "${names[@]}"; do
		(cd tools/animal_art && python3 -m animal_art export ../../art/models/animals "$name" >/dev/null) \
			|| { echo "the art tool failed on: $name"; exit 1; }
	done
	timeout 900 "$G" --headless --path . --import >/dev/null 2>&1 || true
	python3 tools/make_art_versions.py --exported animals >/dev/null || exit 1
	"$G" --headless --path . res://tools/animal_strides.tscn >/dev/null 2>&1 </dev/null
	"$0" regen
	python3 tools/ready.py "${names[@]}" ;;
show)
	[ $# -ge 1 ] || { sed -n '2,20p' tools/show.gd | sed 's/^## \{0,1\}//'; exit 2; }
	G="$(find_godot)" || exit 1
	fresh_import "$G"
	size="${SHOT_SIZE_SHOW:-1800x1100}"
	mark="$(mktemp)"
	timeout -k 3 "${SHOW_TIMEOUT:-580}" xvfb-run -a -s "-screen 0 ${size}x24" "$G" --audio-driver Dummy --fixed-fps 30 \
		--rendering-method mobile --rendering-driver vulkan --path . --resolution "$size" res://tools/show.tscn -- "$@" \
		2>&1 </dev/null | grep -E "SCRIPT ERROR|Parse Error|SHADER ERROR|^SHOW" | head -30
	find ci_shots/show -newer "$mark" -type f 2>/dev/null | sort | head -5
	rm -f "$mark" ;;
why)
	why "${@:---log=$LOG}" ;;
next-test)
	echo $(($(grep -rhoE "func test_[0-9]+" tests | grep -oE "[0-9]+" | sort -n | tail -1) + 1)) ;;
*)
	sed -n '2,19p' "$0" | sed 's/^# \{0,1\}//' ;;
esac
