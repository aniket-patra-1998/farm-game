---
name: check-change
description: "Barnlight: choose and run the right checks for a change (lint, one test suite, the full pre-push check, the performance probe, the economy and interface audits) and read their failures. Use before committing or pushing a change to this repo, when writing a test, or when a check or CI fails."
---

# Checking a change

Everything runs through `tools/dev.sh` (run it bare for the list). Check the smallest thing that can fail first.

## The loop
1. `tools/dev.sh lint` after editing scripts, data or strings (under a minute; no engine).
2. `tools/dev.sh test <part>[,<part>]` for the suites of the area touched (a part of a file name in
   tests/suites: `hud`, `saving`, `economy`...). It imports the project first when the commit under it has changed,
   and again by itself when a script does not load (a new `class_name`). Never run the engine by hand on a
   stale import: it can hang instead of failing.
3. `tools/dev.sh full`, then `tools/dev.sh status 540` once, when the change is finished: the whole pre-push
   check in the background. Do not edit, render or run other suites while it runs: the probe times frames, and
   a tree that changed during the run is not stamped.
   It leaves the 8 slow tests (tests/test_runner.gd `SLOW`) to CI, which runs every test on the pull request. A
   change to panels, screen sizes, text size, the guided start, the save's fields or what farm actions pay: run
   `tools/dev.sh slow` here first (about 4 minutes), after the full run, not beside it.
4. Passed: the tree is stamped and `git push` goes straight through the hook. Never `--no-verify`.

## Which checks a change needs, beyond its suites
| What changed | Also run |
|---|---|
| data/balance.json, prices, drops, rewards, timers | `godot --headless --path . res://tools/balance_sim.tscn -- --days=14 --style=goals [--set=section.name=value]`; before shipping, `tools/audit.sh <godot> [days]` (minutes per style; CI's Economy audit runs it too). Test 443 hunts exploits. |
| HUD, panels, anything a tap opens | `tools/dev.sh test hud,menus`; `godot --headless --path . res://tools/ui_audit.tscn -- --days=2` (every phone shape); then the look-check skill for a picture. |
| Catalog rows or art files | `tools/dev.sh regen`; the look test (look-check skill). Builders changed: export again (docs/ASSETS.md). |
| Code that runs every frame, the 3D world, loading | The probe is in the full run. Draw calls need a renderer: `tools/dev.sh shot tools/perf_probe.tscn -- --quality=low --size=2400x1080 --tiles=12`. |
| Saved fields | `tools/dev.sh test saving,edge`; an older save must still load (REVIEW.md, correctness). |
| Player-facing words | `locale/strings.csv` and `tr()`; `tools/dev.sh lint` holds it. |
| Only docs or `*.md` | Nothing: the hook and CI skip them. |

## Tests
- One `TestSuite` per area in tests/suites; a test is `func test_<number>_<what_it_holds>()` with a `##` comment
  saying the rule and why it exists (the owner's words when they set it). `tools/dev.sh next-test` gives the
  next free number.
- `_check(condition, "what is being held")`. Each test builds its own farm (`Game.saving_enabled = false`,
  `Game.reset_game()`); a test that needs frames is a coroutine (`await get_tree().process_frame`).
- New logic gets a test in the same change; a bug fix gets the test that would have caught it.

## Reading a failure
- After failing tests, `tools/dev.sh test` and `status` name the functions those tests share and the passing ones do
  not, a function this branch changed first (`tools/dev.sh why 1049 1101` asks it of any tests). Start there.
- docs/TEST_MAP.md: what every test uses, and the blind spots (broken on purpose, no test noticed). Touching a blind
  spot, write its test. tests/suites/whole_test.gd holds what every system must do (save, start over, the clock).
- `tools/dev.sh status` prints the failing lines; the whole log is `.git/precheck.log`.
- "PERF TARGETS MISSED" on a change that touches no per-frame code: `tools/dev.sh probe`. Met twice running, it
  was the machine: the tree is stamped, and the pull request says which target was missed and that it did not
  repeat. Missed again: it is real, open the scene it names (tools/session_probe.gd, data/perf_targets.json).
- gdlint is not installed in the cloud sessions; the fallback in tools/precheck.sh holds the rules that have
  bitten (line and file length, order of definitions, a load repeated, a name ending in `_`). CI's gdlint is
  the judge: after a push, `gh run list --branch <branch> --limit 3`, and for a failed job
  `gh api repos/aniket-patra-1998/farm-game/actions/jobs/<id>/logs | grep -E "  - |checks,|SCRIPT ERROR|Error"`.
- A rule gdlint enforces that the fallback missed: add it to the fallback in the same fix.
