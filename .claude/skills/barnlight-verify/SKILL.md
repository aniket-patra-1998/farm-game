---
name: barnlight-verify
description: How to check a Barnlight change quickly and as the owner sees it - fast static checks, single test suites, pictures of panels and the farm, the phone-shaped play-through, CI phone builds and real-phone runs. Use before pushing, when a precheck fails, or to look at UI/tutorial/play changes.
---

# Checking a Barnlight change

Godot: `/home/claude/godot/godot` (G below). Push only with `git push origin HEAD:main`; the pre-push hook runs
`tools/precheck.sh` (about 15 min). Climb this ladder and stop at the rung the change needs.

## 1. Seconds: static checks (run before every commit)
`tools/precheck.sh G --fast` - line/file limits, definition order, generated files, player text. The usual
failures, and their fix:
- line over 120 chars - split it (comments too).
- a literal string flagged as player text - `# not-ui (why)` at the end of the line, or move it to
  `locale/strings.csv` and use `tr("KEY")`. A key added but not used by literal is flagged unused.
- definitions out of order - signals, then consts, then vars, before any func (test files too).
- `data/art_versions.json is out of date` (any art/catalog/build-file change) - `python3 tools/make_art_versions.py`.
  The other `make_*.py --check` lines print their own regenerate command.

## 2. Minutes: the suites the change touches
`tools/run_suites.sh G <part>[,<part>] [--import]` - prints the summary and failures only.
- `--import` after a new `class_name` or a strings.csv change (else "not declared" or raw keys in tests).
- A new test: `func test_<next>_<what>()`, the next number after
  `grep -rhoE "func test_[0-9]+" tests/suites | grep -oE "[0-9]+" | sort -n | tail -1`.
- Bare Controls added by a test need their own `CanvasLayer` to receive taps (test 670).

## 3. Look at it (UI, art, tutorial)
- Panels and showcase views, before/after:
  `xvfb-run -a -s "-screen 0 1600x720x24" G --rendering-method gl_compatibility --resolution 1600x720 --path . res://tools/look_shot.tscn -- --out=/tmp/x --views=market_panel,seeds_panel`
  (views: all, buildings, trees_animals, crops, home_panel, crafting_panel, barn_panel, seeds_panel,
  market_panel, collections_panel, ribbons_panel, inbox_panel, goals_panel). The showcase is rich: things that
  show only when coins are short (Saving for) need a test, not a picture.
- The game as a player meets it (real taps, phone shape, a picture a turn): `GUIDE_SHOTS=/tmp/s` with the same
  xvfb/renderer flags and `res://tests/run_tests.tscn -- --only=guided_play` (header of
  `tests/suites/guided_play_test.gd`; about 20 min rendered, 3 min headless). Add `PLAY_DAYS=n` for days after the
  guide, or `PLAY_TO_LEVEL=10 PLAY_VISITS=3|1` for visits with two days away (prints RETURN/VISIT lines).
  Tile a few frames with PIL and Read one image, not dozens. The owner wants no pictures sent unless asked,
  except option sheets for new looks.
- A new brand-new-player start, filmed: `XDG_DATA_HOME=/tmp/fresh ... --write-movie /tmp/f/f.png --fixed-fps 20
  --quit-after 120 res://scenes/main.tscn` (empty user dir = new farm).

## 4. Phones (CI, after a push)
- Phone build: `gh api "repos/aniket-patra-1998/farm-game/actions/workflows/apk.yml/runs?per_page=1"`; about 25 min.
  It publishes to the `apk-latest` release (barnlight-player.apk, farm-game-debug.apk, version.json).
- Emulator: `gh api -X POST repos/aniket-patra-1998/farm-game/actions/workflows/start-check.yml/dispatches -f ref=main
  -f "inputs[run_id]=<apk run>" -f "inputs[check]=start|ads" -f "inputs[api]=34"`; read with the job log
  (`grep -E "PASS|FAIL|ADCHECK"`). The ads check (`tools/ad_check.sh`) is not reliable yet: Godot quits when
  Android relaunches the activity under Google's consent web view.
- Real phones (Firebase Test Lab, `phone_bench.yml`, nightly 09:10 UTC): `REPORT start` (start-up marks, see
  StartMarks), `REPORT scenes.*` (hitches with their timers). Spark quota: a hand dispatch before the 08:00 UTC
  reset after the nightly ran fails with TEST_QUOTA_EXCEEDED.

## Known traps (each cost a session a failed push or a wrong fix)
- On Android a touch reaches the farm even under a button: a placement takes only a release whose press came after
  it started (`Placement`, `state["down"]`). Check new tap flows for the same.
- A static Callable or Resource into a node outlives it at quit: clear it on exit (`release_statics`, GuideArrow).
- The session probe can abort on quit (`corrupted size`) with `--targets`; precheck retries it twice. Two aborts in
  a row with new code is worth a real look.
- Tests run with every Release feature on; the showcase has millions of coins.
