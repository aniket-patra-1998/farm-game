#!/usr/bin/env bash
# Every rule test, in pieces side by side (one engine on one core took 13 minutes for them all):
#   tools/run_tests.sh <godot> quick    all but the few slow tests (tests/test_runner.gd SLOW): before a push
#   tools/run_tests.sh <godot> slow     only those
#   tools/run_tests.sh <godot> whole    both: CI, on every pull request
# Prints each piece's log, then one line of totals ("N tests, N checks, N failed") as a run in one piece does.
# Each piece has its own user folder, so none meets another's saves or settings. Fails when a test fails, a script
# does not load, an engine crashes, or a test of tests/suites was in no piece.
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT="${1:?godot path}"
WHAT="${2:?quick, slow or whole}"
case "$WHAT" in
quick) pieces=("skip 1/2" "skip 2/2") ;;
slow) pieces=("only 1/2" "only 2/2") ;;
whole) pieces=("skip 1/2" "skip 2/2" "only 1/2" "only 2/2") ;;
*) echo "quick, slow or whole, not '$WHAT'"; exit 2 ;;
esac
dir="$(mktemp -d)"
trap 'rm -rf "$dir"' EXIT
pids=()
for i in "${!pieces[@]}"; do
	read -r slow part <<<"${pieces[$i]}"
	mkdir -p "$dir/user$i"
	XDG_DATA_HOME="$dir/user$i" "$GODOT" --headless --path . res://tests/run_tests.tscn -- \
		"--slow=$slow" "--part=$part" >"$dir/$i.log" 2>&1 </dev/null &
	pids+=($!)
done
bad=0
for i in "${!pieces[@]}"; do
	rc=0
	wait "${pids[$i]}" || rc=$?
	cat "$dir/$i.log"
	if ! grep -qE "^[0-9]+ tests, [0-9]+ checks, " "$dir/$i.log"; then
		echo "FAIL  piece ${pieces[$i]} stopped before its end (exit $rc)"; bad=1
	elif [ "$rc" != 0 ] && grep -q "checks, 0 failed" "$dir/$i.log"; then
		echo "FAIL  piece ${pieces[$i]}: its tests passed but the engine crashed on quit (exit $rc)"; bad=1
	fi
done
if grep -hE "Parse Error|Compile Error|Failed to load script" "$dir"/*.log; then echo "A script didn't load"; bad=1; fi
read -r tests checks failed < <(grep -hE "^[0-9]+ tests, [0-9]+ checks, " "$dir"/*.log \
	| awk '{t += $1; c += $3; f += $5} END {print t + 0, c + 0, f + 0}')
there="$(cat tests/suites/*_test.gd | grep -c "^func test_")"
slow_there="$(grep -cE '^	"test_[0-9]+_' tests/test_runner.gd)"
case "$WHAT" in quick) want=$((there - slow_there)) ;; slow) want=$slow_there ;; *) want=$there ;; esac
if [ "$tests" != "$want" ]; then echo "FAIL  $tests tests ran of the $want there are"; bad=1; fi
echo "all pieces ($WHAT): $tests tests, $checks checks, $failed failed"
[ "$failed" = 0 ] && [ "$bad" = 0 ]
