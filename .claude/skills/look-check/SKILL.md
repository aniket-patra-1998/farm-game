---
name: look-check
description: "Barnlight: render pictures of the game to judge or show a visual change (farm views, panels, every model, icons, before and after pairs, sheets of options). Use when a change affects how anything looks, when the owner asks to see something, or before proposing a new look."
---

# Looking at the game

Pictures need a renderer: `tools/dev.sh shot <scene> [-- <the tool's own options>]` runs a tool scene under xvfb
(gl_compatibility on a 1280x720 screen, as CI does; `SHOT_SIZE=1920x1080` for a larger one) and lists the files
it made. The renderer is software: a sheet takes two to four minutes, so name the views you need
(`--views=`) and do not render while a full check runs.

## The owner's rules
- A new look (icon, art, layout) goes to the owner as one sheet of options first, each shown large and at the
  size the game shows it, and is wired in only after a pick. Refining a look that exists: docs/ART_POLISH.md.
- Send a picture only when the owner asks to see something or a pick is needed. Otherwise describe the result.
- Judge at the playing zoom on a phone-shaped screen, not only close up. Never copy FarmVille's artwork.

## Which tool
| To see | Run |
|---|---|
| The farm from fixed views, and each panel (all, buildings, trees_animals, crops, fences, orchard, garden, garage, home_panel, seeds_panel, inbox_panel, goals_panel...) | `tools/look_shot.tscn -- --views=all,crops --out=/tmp/after [--hour=22] [--weather=rain]` |
| Before and after, side by side | look_shot into `/tmp/before` on main's code (`git stash` or a worktree), into `/tmp/after` on the change, then `python3 tools/look_compare.py /tmp/before /tmp/after /tmp/pair [view ...]` |
| Every model, a page per kind | `tools/contact_sheet.tscn` (ci_shots/contact_*.png) |
| Each building empty, filling, full | `tools/state_sheet.tscn` |
| The interface kit; every interface icon | `tools/ui_sheet.tscn`; `tools/icon_sheet.tscn -- --out=/tmp/icons.png` |
| Whether any look moved or broke, without looking | `tools/look_test.tscn` (ci_shots/look_report.txt; `-- --update` after a change that was meant) |
| Sizes against each other | `godot --headless --path . res://tools/scale_probe.tscn` (a table, no picture) |
| The store's views, the harvest in motion | `tools/store_shots.tscn`, `tools/juice_shot.tscn` (docs/STORE.md) |

No tool shows it: write a scratch scene `tools/_<name>.gd` and `.tscn` (git ignores `tools/_*`), run it with
`tools/dev.sh shot`, delete it. Build what it shows through the game's own classes (`Objects3D`, `PortraitIcon`,
`UiIcon`...), so the picture is the game's drawing and not a copy of it.

## Spending little
- Read a picture only when something new needs judging, once. Crop or shrink a sheet first (PIL) so one read
  shows what matters; read `look_report.txt` before any page.
- Drawn 2D art (the app icon, portraits, interface icons, painted crops) comes from `tools/make_*.py` and
  `tools/paint_plants.py` (rsvg-convert, PIL): change the tool and run it; never edit its PNGs by hand.
- State what was not seen (a phone, a panel in the running game) in the pull request.
