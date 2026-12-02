# Where work stands (handoff for the next session)

Read this and CLAUDE.md. Earlier handoffs: docs/NEXT_ARCHIVE.md (grep it by subject, don't read it whole). How to
check a change: the `barnlight-verify` skill (.claude/skills/). Keep this file short: replace the "Now" section
each session and move what it replaces to the top of NEXT_ARCHIVE.md.

## Now (2 Dec)
- Merged 2 Dec: People's pictures (PR 36: the farmers and six neighbours drawn, art/portraits; not yet seen on a
  phone).
- Plot tray (2 Dec, owner's pick): a tap by hand on grass/withered/plowed shows its tool beside it (HudTray), tap
  or drag it across the field; usable vehicles for that job sit beside it. Welcome step 2 teaches the drag (hand
  animates a swipe, no spotlight). Vehicles: queued plots, no-seed and unaffordable plots skipped (no fuel), seeds
  short said once, Harvester clears withered free. Instant results (no farmer walk) deferred until testers try it.
- Progression (docs/PROGRESSION.md, 2 Dec): one `requires` record for items, building sizes and land steps
  (level, stars on a group or a home's animals, owned, mastery); homes grow once their animals have 3 stars,
  crafting stars need levels (gems never skip a need), land from 18x18 needs mastery stars and costs 1 day of
  income early to about a week late; stars pay materials, sizes and land pay XP. The sim prints PROGRESSION and
  "upgrades waiting"; tests/suites/progression_test.gd checks no need is a dead end.
- Done 28-29 Nov on main: the guided start as a spotlight (Skip, arrow waits for the farmer), Market in five picture
  tabs with framed tiles and "Saving for", Collections pictures, a return made a harvest (ripe twice as long,
  Clear withered, a free Unwither a day), stories open by level (no stall at level 5-6), the APK offers testers
  a newer build (UpdateCheck), ads safety (test ads in debug builds, Privacy choices).
- Start-up on phones is 18-23 s: the 3D world alone ~9.6 s (0.3 s on desktop). Finer StartMarks (w_env,
  w_ground, w_crops, w_objects, w_life) are in; read the next phone_bench REPORT start and fix what it points at.
  Placing a Barn: objects_3d_sync 450 ms (its model built on the main thread).
- Ads: the EU consent form relaunches the activity on the emulator and Godot quits; unproven on a real phone. Plan:
  a debug-only "Test EU consent" switch in Settings so the owner can try it on his phone.
- Waiting on the owner: AdMob account and its four IDs (app, two units, publisher); Play Console last.
- Open: steps 11-13 of the guide complete at once for a player who did them early; late-game coins (130-220k by
  day 21-30 in the simulation) want bigger things to buy (options first); the farm's zoomed-out look; building
  sheets cover the building they are about (docs/OPEN_ITEMS.md).
