# Barnlight (the farm game): notes for contributors and reviewers

A single-player recreation of the original FarmVille (2009) in Godot 4.7 (GDScript) for Android phones and
tablets. Principle: first pure FarmVille, then our own touch, clearly marked.

## Map (the detail: docs/ARCHITECTURE.md; open only the part you touch)
- `autoload/game.gd` (`Game`, `GameState`): the shared core and every signal; owns the subsystems in
  `scripts/systems/` (`Game.storage`, `Game.crafting`, `Game.social`...), each a `GameSystem` that saves its own
  fields and says what the showcase farm shows of it (`showcase()`: a new feature with a state worth seeing
  adds its own, so the showcase keeps up). `Game.player` is the farmer: farm work is queued and done when the farmer
  walks there.
- `data/catalog/*.json` → `scripts/catalog/` classes (item behaviour lives there); every other number or rule
  is in `data/*.json` (Balance, Release, Quality, Feedback, sounds, weather...).
- `scripts/farm_grid.gd` and `scripts/world/`: farm geometry, input, placing; `scripts/world3d/`: the 3D farm,
  models built from data. `scripts/hud.gd`, `scripts/hud/`, `scripts/ui/`: the interface on one kit (docs/UI.md).
- `autoload/sound.gd`, `autoload/feedback.gd`: sounds and the game's moments. `tests/suites/`: one `TestSuite`
  per area. `tools/`: precheck, generators, probes (perf, contact sheet, state sheet; `session_probe`: every scene
  of `ScenePlayer` timed, held to data/perf_targets.json in CI and the pre-push check).
- Docs: one per subject, listed with when to open each in docs/ARCHITECTURE.md ("Docs"). docs/NEXT.md is the
  handoff between sessions (newest first), docs/OPEN_ITEMS.md the open list, docs/V1.md the first release's line.

## Working here
- Go from the task to the files by the map, grep, and read only the part you change: no tour of the repo, and
  no whole-file reads of docs/NEXT.md, docs/CATALOG.md or the large scripts. In docs/NEXT.md read the section
  list (`grep -n "^## " docs/NEXT.md`) and then the one section for your area.
- `tools/dev.sh` is the one door to the checks (run it bare for the list): `lint` and `test <suite>` while
  working, `full` then `status` before a push, `shot <scene>` for a picture, `regen` for the generated lists.
- How and when, loaded only when needed (.claude/skills/<name>/SKILL.md): `check-change` (which checks a change
  needs, tests, reading failures), `look-check` (pictures of the game, sheets of options), `ship-change`
  (branch, commit, push, pull request, handoff), `barnlight-verify` (the same ladder by hand: `tools/precheck.sh
  <godot> --fast`, `tools/run_suites.sh`, look_shot close-ups with `--view=name:row:col:zoom`, known traps).
- New animals, homes and decorations go through docs/PIPELINE.md (skill `new-content`): trial look drawn by the game
  (`tools/dev.sh show`), the owner's pick, build, `tools/dev.sh ready <id>`, checks. Its numbers: tools/content_rules.json.
- Change only what the task needs; say what you did not check. A helper agent earns its cost only for wide,
  independent searches: for a scoped task, grep by the map yourself.

## Rules
- Before every push `tools/precheck.sh <godot>` passes: `tools/dev.sh full` runs it and the pre-push hook lets
  a tree it passed on straight through (once per clone: `tools/dev.sh setup`; never `--no-verify`). CI runs
  Tests on main pushes and PRs; docs-only changes skip Tests, Screenshots, the phone build and the review.
- docs/V1.md is the line for the first release; `Release.has(id)` / `Release.on(feature)` apply it, nothing
  is deleted, tests run with everything on. docs/AUDIT.md is the plan: apply each fix to every similar module.
- Follow `REVIEW.md`. Numbers as named constants or data; item behaviour on catalog classes.
- Player-facing text in `locale/strings.csv`, shown with `tr("KEY")`; numbers through `UiTheme.number` and
  every shown text through `UiTheme.tidy`; sizes by type role. New UI uses the kit (`BookPanel`, `UiKit`'s paper
  look, `CardList` for card menus, `FloatText` for words over the farm), never colours of its own.
- A game moment's sound, buzz and float colour go through `Feedback` (data/feedback.json), never
  `Sound.play`/`Sound.buzz` directly; every sound has its row in art/sound/SOURCES.md (CC0 or made here).
- Objects join and leave the farm only through `Game.add_object` / `remove_object` / `set_objects`; a change
  in place says which: `Game.objects_updated(uid)`. New things arrive only through
  `Game.rewards.give(source, id)` (RewardRules): each source's gates, luck and cap are its row in data/rewards.json.
- Every "can I?" about a building is a `BuildingSystem` `Verdict`; the UI asks, never repeats a rule.
- A plot's row and column are `GameState.row_of`/`col_of`, `Game.on_farm(i)` whether it is on the farm.
- Every new farm action is declared in `data/actions.json` for the helper that fits it (a test enforces it).
- 3D: repeated things through `Instancer`, fitting things into space through `SpaceFit`, shader globals through
  `ShaderGlobals`, a new costly look as a `Quality` field; hold data/perf_budget.json and data/perf_targets.json.
  A change to things says which (`objects_updated(uid)`): listeners of `objects_changed` do only `Game.changed_uids`.
- Art follows docs/ASSETS.md (made offline as files, one registry, a fallback, a budget). Regenerate
  docs/CATALOG.md, art/manifest.json, tools/generate_art.ipynb and data/art_versions.json after catalog or art
  changes (animal art: also data/animal_strides.json, tools/animal_strides.tscn); exported art stays tied to
  its builders (data/art_sources.json).
- One of each part on the farm: anything that turns up in more than one place (a fence, a hay bale, a lamp
  post, a barrel, a bench, a door, a window) is made once in `FarmParts` (scripts/world3d/farm_parts.gd) or is
  the placed decoration itself (`FarmParts.decor`), at one size, and every building, decoration and new thing
  uses that; none draws its own. A building's own numbers go through the shared look
  (data/building_models.json `look`: least walls, steepest roof). docs/ASSETS.md, "One of each part".
- New looks and concepts (icons, art, layouts) are shown as a sheet of options first and wired into the game
  only after the owner picks one; nothing unpicked is pushed. (Refining a look that exists is not a new look:
  docs/ART_POLISH.md says what may be refined directly.)
- Everything on the farm looks right alone and beside its neighbours. A piece that joins or meets a run (fence,
  hedge, wall, arch, gate) is built as one piece cut in two with that run, and goes through
  `tools/border_shot.tscn` (a ring of each run with the piece in it, both turns) before it is shown:
  docs/ASSETS.md, "Standing together".
- One session per feature: before it ends, a short handoff in docs/NEXT.md.
