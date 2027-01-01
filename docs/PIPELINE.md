# From an idea to the game: one way for every new animal, home and decoration

After the brainstorming, new content goes through the same six steps each time. Each step has one command or one
file, and one thing that must be true before the next begins. The numbers (prices, sizes, budgets) are data,
`tools/content_rules.json`; `tools/dev.sh ready <id>` says what an item still lacks.

| Step | What is made | Done when |
| --- | --- | --- |
| 1. Idea | A short list: what it is, why players want it, what it does that nothing else does | The owner chose |
| 2. Trial look | The look alone, on a local branch, drawn by the game (`tools/dev.sh show`) | The owner picked it from a picture |
| 3. Movement | Its walk and its one or two moments, as a short film | The owner picked it from a film |
| 4. Build | Files, catalog rows, home, rules, sound, text | `tools/dev.sh ready <id>` says ready |
| 5. Check | Tests, economy, cost, a phone | The table in "Check" is filled in |
| 6. Ship | Pull request, then a merge on the owner's word | Green, and the owner said merge |

Nothing unpicked is pushed. A picked look goes in exactly as it was shown.

## Animals at a window or in a room

One way only, for every home (the owner's rules, from 16 to 30 Dec; breaking them has been sent back each time):
- A wide open room with real depth, built with `ZooKit.room`; never a small window, never a black or painted panel.
- `Habitat.rooms` says where the rooms are and `ZooLife` stands the animals in them. No home has a system of its own.
- Two or three of a kind side by side behind a low half door, the second a little higher; none touches the frame, a post, a
  beam or its neighbour. One alone looks empty; one behind a corner post is wasted.
- They stand right at the half door: the farm is seen from above, and one further in loses its head behind the beam or the
  eaves. No porch roof before a room.
- They only blink and turn their heads. At night the rooms are empty.
- Look at it from the farm's view and close up, by day and night, before showing it.

## 1. Idea
Say for each candidate: how the player gets it, where it lives, what it does, and what it costs to draw. Check
docs/OPEN_ITEMS.md and the Project's design docs first: it may have been decided already.

## 2. Trial look
**An animal** is a function in `tools/animal_art/animal_art/families/` and a row beside it. Start from the nearest
one (a hunter from `cat`, a grazer from `deer`, a bird from `owl`), then:
- Proportions from the real animal, the head a little bigger than life. A reference model is looked at, never copied.
- Its own shape: two animals never share a body with another coat.
- Eyes by kind (`gaze.KINDS`): a hunter's look ahead, a grazer's sit on the sides, all level.
- Feet hardly wider than the leg. No flat pale colour (`_soft`). Colours a step darker than wanted: the game's light lifts them.
- A row in export.py for its coat: `LOCKS` (how the hair lies) and `WEAVE_ROWS` (hair, feathers, or none: bare skin).
- `python3 -m animal_art export ../../art/models/animals "<name>"`, then `tools/dev.sh show --animals=cow,<near one>,<name>`.

**A home** is a record in data/building_models.json and a kit in scripts/world3d (`ZooKit`, `PolarKit`, `SavannaKit`). It is one
building, a yard, water and planting. Use what the farm has: `FarmParts` for fences, doors, lamps and benches, the
farm's water, trees, bushes and flowers.

**Judge only what the game draws.** The art tool's own preview has outlines and light the game has not; two sheets
were refused for that. Put an animal the owner knows in every picture, for size.

## 3. Movement
- Water is registered as the farm's water from the start. The animal's pace comes from its stride, never by eye.
- In a home's rooms: two or three of a kind close together, only blinking and turning their heads.
- Outside: one lively and one calm show at a time, then a rest. A show is a row in data/zoo.json, not code.
- One stage, one kind at a time, one straight line side-on: the savanna was refused until it was cut to that (owner, 25 Dec).
- Check every walk against the home as drawn (tests/suites/savanna_test.gd, 944): by eye they went through the porch.
- They come and go with the soft appearing the ducks have. No turning where a straight line will do.
- An animal without a neck needs a row in motion.py `BOWS`, or it folds in half when it lowers its head.
- Film: `tools/dev.sh show --home=<id> --shows=<name> --frames=300`, joined with ffmpeg.

## 4. Build
**An animal**, in this order:
1. Its row in data/catalog/animals.json, in the family of its home; its name in the home's `holds`.
2. `tools/dev.sh animals "<name>"`: its file, then the lists made from it, each after what it reads.
3. Its five gem types: a row in tools/make_limited.py. Its picture: tools/make_photos.tscn (it makes what is missing).
4. Its size (data/scale_guide.json) beside a cow. A large one that lives in a wild home: also `home_ids`, to fit its rooms. Its voice (data/sounds.json): a real recording, or `quiet` until there is one.
5. `tools/dev.sh ready <id>`.

**A home**: its row in data/catalog/buildings.json, its life in data/zoo.json, its name in
tools/content_rules.json `homes`; `godot --headless --path . res://tools/export_buildings.tscn`; its pictures (tools/make_photos.tscn); then `ready`.

The rules it is held to:

| | Rule |
| --- | --- |
| A sold wild animal | paid back in 7 to 9 days, a harvest a day |
| Never sold | comes by harvests or as the home grows; pays more than any sold one |
| Gem types | five of each, at 20, 35, 50 or 75 gems by size; pay half as much again |
| A home | 5 by 5 tiles; room for 20, 30, 40; each size 4 levels later, some stars, and 5 more bricks, nails and boards |
| Its first animal | can be bought the level the home opens |
| An animal's file | 5,600 triangles and 640 KB at most |
| A home's file | 21,500 triangles, 12 draws at most (data/assets.json `grounds`) |

An exception is the owner's to make. It is changed in tools/content_rules.json, with the reason in the commit.

### A new habitat (a home of wild animals)
1. `scripts/world3d/<name>_kit.gd`: FEATURES, `feature`, `rooms`, `doorstep`, `growing` (the head of `Habitat` says what each
   gives; `Habitat.places` makes the rooms from the kit's sizes).
2. A row in `Habitat` and `"habitat": "<key>"` in its record in data/building_models.json.
3. Its row in data/zoo.json: what comes and how (`words`: its texts; `life`: rooms, walks, `shows`).
4. How its animals go about: `ZooLife` (rooms and walks) or `StageLife` (little shows outside) does as it is; a class of its
   own only for a ground of its own (`IceLife`: floes; `SavannaLife`: the hours and the lake).
5. Its id and its animals' family in tools/content_rules.json (`homes`, `strict_families`).
The tests read the homes from the data: nothing else in the game names a habitat.

## 5. Check
Fill this in for the pull request. "Not done" is an answer; leaving a line out is not.

| Check | How |
| --- | --- |
| Rules and files | `tools/dev.sh ready`, `lint` |
| Behaviour | its own test suite (new rules proved by breaking them once), `tools/dev.sh full` |
| Economy | `balance_sim --days=14 --style=goals`; `tools/audit.sh` before a merge. Its farms buy only what the first release holds (data/v1.json): for anything else, also set what a full home earns a day beside what a farm of that level earns |
| Cost | draws, triangles and milliseconds a frame against the nearest thing already in the game |
| Low graphics | `tools/dev.sh show ... --quality=low` looked at |
| A real phone | the daily phone run, or by the owner |

## 6. Ship
The `ship-change` skill. Then write down what was learnt: a rule that would have saved a round goes into this file or
into tools/content_rules.json, not only into a handoff note.
