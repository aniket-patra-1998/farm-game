#!/usr/bin/env bash
# Runs some test suites and prints only what matters: the summary, failures and script errors.
#   tools/run_suites.sh <godot> <suite>[,<suite>...] [--import]
# Suite names match by part of the file name (tests/suites/<name>_test.gd: "hud" runs hud_test and hud_goals_test).
# --import first: needed after a new class_name or a changed locale/strings.csv (else "not declared" / raw keys).
# Env passes through (GUIDE_SHOTS, PLAY_DAYS, PLAY_TO_LEVEL, PLAY_VISITS: guided_play_test's header).
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT="${1:?godot path}"
ONLY="${2:?suites}"
[ "${3:-}" = "--import" ] && "$GODOT" --headless --path . --import >/dev/null 2>&1
log="$(mktemp)"
"$GODOT" --headless --path . res://tests/run_tests.tscn -- --only="$ONLY" >"$log" 2>&1
rc=$?
grep -E "SCRIPT ERROR|Parse Error|^  - |FAIL |tests, [0-9]+ checks" "$log" | head -40
echo "(full log: $log)"
exit $rc
