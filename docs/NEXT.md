# Where work stands (handoff between sessions)

Newest first. Do not read this file whole: `grep -n "^## " docs/NEXT.md`, then read the section for the area you
touch. Ending a session, add a section at the top, ten lines at most: what exists now and where, the test
numbers, what is not done. When this file passes about 300 lines, move its oldest sections, word for word, to
the top of docs/NEXT_ARCHIVE.md (the hourly loops' logs and everything before 26 Nov are already there).


## The test map, and tests broken on purpose (2 Jan, the owner: "each fault ... is caught and also pinpointed")
- tools/test_proof (`run.sh`: map, break, again, report, point; its head says how) works on a copy of the game: which
  functions each test uses, then each broken in turn to see whether a test notices. docs/TEST_MAP.md is what it found.
- `tools/dev.sh why [tests]` goes from failing tests back to the function at fault; `test` and `status` say it by themselves.
- tests/suites/whole_test.gd (1101 to 1104): every field of every system saved, forgotten by a new farm and moved with the
  clock; every fault in an item's data named; every ad's reward. It found one fault: a new farm counted the old one's strays.
- The rules went from 74% noticed to 91%. Not done: the 3D farm is a sample (about 2,000 functions left, hours to run); the
  screens are the weakest (69%); what is only drawn is the look test's to hold, not this map's.

## Real pictures of the crafted goods (2 Jan, the owner picked A for big cards and B for small places)
- The 55 goods of the Bakery, Spa, Winery and Feed Mill are modelled for their pictures only (tools/goods/: kit, produce,
  a file a building) and taken by tools/make_photos.tscn with the rest: on a farm table (`ItemIcons.card`, the page about
  a recipe) and with nothing behind (`ItemIcons.of`). A new recipe: a function of its id in its building's file.
- Rounding a small picture's corners is worked out once: every card's picture is made in about half the time.
- Test 1100. Not done: the finds (about 110 drawings), the ingredients and the building parts, in the same way.

## Leaf Fall breathes (2 Jan, the owner: "still looks off and feels like it lacks something")
- What was wrong: a leaf in the air looked like one that lies, and only dropped from under the crown. Now soft breaths lift
  leaves off the treetops and they glide, larger, brighter, with a shadow (docs/WEATHER.md, "It breathes"; test 1099).
- One draw as before; script time in autumn on the filled farm the same as before (1.9 to 2.5 ms, before 2.3 to 2.6).
- Not done: a phone run.

## The big wild animals redrawn (2 Jan, the owner: "they are the premium animals and they should look the part right")
- New bodies for the elephant, giraffe, zebra, hippo, lion, lioness, tiger, leopard and black panther, with their five
  limited coats (tools/animal_art `families/savanna.py`, `families/wild.py`; each at most 5,600 triangles). A spotted
  coat may ask for rounder spots (`spot_sides`).
- Sizes are per animal (data/scale_guide.json `animals.ids`), a little smaller in their own home (`home_ids`,
  `ScaleGuide.home_scale`): a home measures with `ZooLife.size_in_home` and `height_in_home`, never the farm's size.
- The elephants bathe side by side (the owner's words; data/zoo.json `bath`). The exporter refuses a lifted trunk that
  leaves a piece behind (`_holds_together`). An animal made larger is photographed again by itself (`has_own_size`).
- Tests 854, 914, 944, 1097; 1020 no longer counts passing small life. The CI review may take 80 turns (40 ran out).
- Every kind fits a room of its home at every size (test 1098; a giraffe in none, by design: it visits the lake).
- Not done: a phone run.

## Photos of the farm on every card (1 and 2 Jan, the owner's idea: "just a screenshot of the items on a farm")
- Every animal, tree, flower, building at each size, decoration, vehicle and seed field is photographed in the game itself:
  tools/make_photos.tscn (docs/ARCHITECTURE.md, "Item pictures"). It takes only what has changed; in batches
  (`--most=60`: it keeps what it builds, and runs out of memory past a few hundred). `--into=<folder>` to look first.
- Animals stand before their own home, babies before their mother's ("can the background be their respective housing", 2 Jan).
  The stage is not a new player's farm: its long yellow grass is off (`Overgrowth`).
- `ItemIcons.photo` whole, `ItemIcons.of` close. `PhotoView` fills a place, `PhotoSlider` turns through a building's sizes
  (the building page and the Market's detail). The page's ring of the time to wait is words now.
- Gone: the weather behind portraits (`PictureSky`), the page's sky and lawn (`SkyBand.round_corner`), heads in rings.
- Tests 679, 1028, 1029, 1030, 1033. The review of 6ec9d10b: one count of withered crops, the players' build list checks the
  bought models too, a new 3D piece is hidden at once.
- Not done: a phone run; look-alike drawings of crafted goods and finds.

## A light pass (1 Jan, the owner: "an optimization/lightening pass on the game first"); no look changes
Measured on the showcase filled full, on a PC (a cheap phone is four to six times slower):
- **The stall each second.** Five small looks of the interface (ads, repairs, doors, clock, 2D pieces) came due in one frame: 10
  to 25 ms. Each is light now (`FieldSystem.trouble`, `GoalSystem.own_count`, `WearSystem.repair_count`) and has its own
  moment (`SlowLook.every`: use it for any new one). Frames over 6 ms while nothing happens: 43 of 3,000 -> 13.
- **Placing, moving, selling.** Everything that answers a change looks only at what it names: the ground, the 2D pieces, fences,
  trees, vehicles' wear, signs; the farmer's map is made when he needs a path. About 35 ms a placing -> 16.
- **The players' app.** The pictures and licensed models of what the release does not have are left out
  (tools/make_level_packs.py, `unseen`): 772 files, 12.5 MB, and about 1.5 MB of unused files. A new release list: `dev.sh regen`.
- Tests 1091 to 1096 (tests/suites/light_looks_test.gd): each short look says what the long one says.
- The review of 619e213c: the audit says so when no egg hatches, and has a once-a-day keeper.
- Not done: a phone run; opening a panel (30 ms on a PC); a whole field harvested at once (50 ms).

## Merged homes, step 5 of 5: the money (1 Jan)
- The play bot's `keeper` style fills homes and merges; `--with=`, `--merge-materials=`, `--merge-coins=`. In the nightly
  audit for 130 days, with two targets (`merge_wait_days`, `merge_payback_days`). Figures: docs/BALANCE.md.
- Materials 40 -> 15 of each (data/merges.json): at 40 a once-a-day player never got the egg.
- The price 500,000 -> 750,000 (the owner): earned back in about a month, 53 days with one visit a day.
- From the review of step 4: a put-by thing saved, loaded and put back is tested (1085), what has no room to go back is said
  (1086), no wear left behind (1087), the search for the best place is 2.7 times faster, the ghost's question is kept 250 ms.
- Left: phones, the lake's sound, and the owner's yes to switch it on in an update (`merge_homes`, `farmhand_homes`, and
  `poultry_farm` in data/v1.json's items). Special building parts pile up unused on a grown farm (docs/BALANCE.md).

## Merged homes, step 4 of 5: the player's path (1 Jan)
- The page (`MergePage`): from a full home's sheet, the egg, the Market's card. A goal (`merge` gate in data/goals.json), a
  phone notice, events. It starts in hand where the least is in the way (`SiteClearing.best`); `MergeCheck` asks first.
- No room on the farm (the owner's rule, 1 Jan): what is in the way goes to the Barn whole and its ground is empty
  (`SiteClearing`, `BarnStorage.put_by`): buildings with who lives in them, time standing still, none of the Barn's space.
  Called off, all goes back where it stood. The two homes may be among it: the egg takes them from the Barn. Crops are never
  lost, and the Barn, Garage, Garden Shed, hives, vehicles, landmarks, strays and what is being built stay where they are.
- `MergeEgg` (on its nest, rocks when ready; also the small egg of the day), `HatchShow` (Farm3D moves the view, a tap ends
  it, none with Reduce motion). Sounds of its own: tools/sound_cuts/make_hatching.py (the owner's pick B).
- Farmhands at homes have a switch of their own (`farmhand_homes`). Tests 1070 to 1084. Still switched off (`merge_homes`).
- Next, step 5: the play bot merging, the 180-day check, phones, the lake's sound. Smaller notes of the reviews are open.

## Merged homes, step 3 of 5: the Poultry Farm's life (1 Jan)
- `PoultryLife` (BuildingFill `_manor`): the player's own birds, one of each kind first, the rarest first, on rounds of stops
  (`PLACES`) that go by the steps and the bridges; one land bird there at a time. Rain: land birds in by the coop's door,
  ducks out. Night: each sleeps at its next stop, lake ducks on a bank. An animal led this way has `planned` and `between`.
- `PoultryPlan`: the ground plan both the builder and the birds go by (no builder is named at the start, test 577).
- `PoultryMoments`: a hen with chicks or a duck with ducklings over a bridge (data/home_events.json, `lines`).
- A basket of eggs for each round that waits (`Objects3D.store_fill`). Petals sink as autumn's leaves rise (`_turn_litter`).
  Trees on a hill or an island all shed, and the leaves lie at that ground's height (`TreeLife`, a stand's `ground`).
- Winter needed nothing new: by the owner's rules (15 and 17 Dec) no snow lies on the ground and water never freezes.
- From the review of step 2: the Rabbit Hutch's left railing is back in its builder (its file never lost it), the two Cotton
  Candy trees have their colours back (`hue_drift` in a wood's look), an export that cannot thin is not stamped. Exported
  files that differ only in the last digit (zoo_2, zoo_3, every tree .scn) are put back; compare before doing so (test 1068).
- Open from the reviews of 29 to 31 Dec and of step 1 (rules): `_move_in` for two homes with the same field, farmhands at
  homes behind a switch of their own, a home worn out while its egg warms, every round's finds on the card. Do them in step 4.
- Tests 1060 to 1069. Still switched off. Next, step 4: the page, placing, the egg and hatching, sounds (he hears them first).

## Merged homes, step 2 of 5: the Poultry Farm's look (1 Jan)
- The picked look, as a file (`PoultryKit`, record `poultry_farm` in data/building_models.json, budget `merged`): 27 pieces,
  28,300 faces with its lanterns (the trial: 233 and 75,000). Still switched off, and nobody lives in it yet.
- `thinned` in a building's record: `tools/cull_hidden.py` (python's numpy and meshoptimizer) makes rounded shapes simpler
  and drops what the farm's eye never sees. Only this farm has it; others could.
- Trees are built into the model: `ModelKit.built_crown` (their blossom keeps its pink), one plain shape casts their shade
  (`SHADE_ALL`), their leaves never take a far shape (`LEAVES_KEPT`: on a low phone they all fell off).
- Its statue: tools/parts/goose_statue.glb (made by goose_statue.py in Blender), needed only to export. Export with
  art/licensed moved away, or its yard holds bought lamps.
- Tests 1054 to 1059. Next, step 3: its birds on their rounds (trial: claude/poultry-life-trial.md in the Project), rain,
  winter (shown first), petals turning to leaves bit by bit, ready signs. Not tried on a phone.

## Merged homes, step 1 of 5: the rules (1 Jan; design: the Project's poultry-farm-merge-design-2027-01-01.md)
- A full Super Chicken Coop and a full Huge Duck Pond become the Poultry Farm. `MergeSystem` (`Game.merges`,
  data/merges.json): `can_start`, `start` (an egg on the farm, `construction.merge`), `hatch`, `cancel`, `take_gift`.
  The building is in the catalog with `merge_of`, `pay`, `rounds`, `animals_per_feed`, `farmhand`.
- Whoever asks for a coop or a pond asks `merges.is_a` / `stands_for` (limits, goals, orders, breeding, boosts, strays).
- Switched off: `merge_homes` in data/v1.json, and the farm is on no release list. It has no look yet
  (`BuildingSpec.awaits`), so no file, no picture, and it is left out of the showcase. Saves are version 5.
- Tests 1044 to 1053. Next: the look (trial on branch trial-poultry-farm, local) in 40 pieces or fewer, then its life,
  then the page, placing, egg and hatching, then the play bot and the 180-day check.

## Leaf sizes (1 Jan)
- A leaf that falls, lies or is whirled up is as big as the leaves on its own tree: `TreeLife.leaf_share(o)`, from the
  tree's `half` (its crown's reach), which `BuildingFill.crowns` and `BuildingGreens.tree_of` now give. Before, the
  small trees at the Bakery and the Zoo shed a full grown tree's leaves. Farm trees are as they were. Test 1043.
- The Poultry Farm (a full coop and a full pond merged) is designed and its look picked; its build starts next.

## 31 Dec: the animals' faces and coats (branch animal-faces-2)
- Owner: the faces were "very bad" zoomed in; his rooster, duck, pegasus and dog models were the guide. All farm animals: the
  face runs in one mass from brow to nose (`anatomy.run`), calmer eyes (`face.face`). Fowl, turkey, duck and goose heads are
  `bird._fowl_head` / `softbill`, made of `geometry.loft` and `blade` (hard parts tagged "whole" are never thinned).
- **Kept as they were, his word:** the horse family's faces and eyes, the pigs' heads (only the lid changed), the songbirds.
- Coats were "too haphazard and coarse": `tools/make_coat_grain.py` draws fine combed hair, even wool and feathers with no
  hard edges, and `locks.KINDS` lie one way, fewer of them (the horse, cow, sheep and goat about 15% lighter).
- Both owls redrawn (`wild.owl`, `polar.snowy`). Lower legs: a foot follows its own leg only (`rig.SHIN_REACH`).
- Not done: seen on a phone. After a change to the art tool: `tools/remake_animals.sh`, then `tools/make_photos.tscn`.

## The book's pages as one family (31 Dec, the owner's pick of the pages' sheet)

- `PageKit` (scripts/ui/page_kit.gd): cards, coloured bands, pills, a good's ring, a corner count. `BookPanel.set_head(parts)`:
  a page's facts and main button in its header over the sky; they leave with the page.
- `CardList.tiles`: cards of any make, a few across (the inbox, Collections, Ribbons); search and reuse as before.
- Orders: a card an order, its goods in rings. Quests: a page in the middle of the screen, no longer a small pop-up.
  Collections: every set's items on its card, Trade there, and which sets to show. Ribbons: medals won in the header. Daily
  gift: seven cards, today's taller.
- Tests 1041, 1042. Not done: Farm Pass, Breeding and My farm in the same style.

## Building as an event (31 Dec, the owner's yes to proposal 4)

- `BuildingWorks` (scripts/world3d/building_works.gd): a building being upgraded stands in the building site's own scaffolding
  until it is done (`BuildingModel.scaffold_round`; an open home, a pond or a garden, has none); then knocks, a cloud
  (`WorldFx` "cloud"), and the new one behind it. It hangs on the building's node. Reduce motion: simply changed.
- Its words, fireworks and card wait until it is seen (`Objects3D.unveils_in`, `FarmGrid.unveils_in`).
- A card wrote "+%d XP": a word that was also another text's key was translated twice. Tests 1037 to 1040.
- The first start: more worker threads were tried on two phones and did not clearly help (not used).

## The opening and a camera that takes part (31 Dec, the owner's yes to proposals 1 and 2)

- The loading screen lifts onto a farm seen from a little further out, which settles in while the interface comes in after
  it (`FarmMain._settle_in`, `FarmHud.come_in`; `LoadingCover.lifting`). With Reduce motion it is simply there.
- `FarmCamera.glide` is every journey of the view (soft start and end, a slow frame never jumps it); `go_to` uses it. A
  building tapped stands clear above its panel (`lean`, asked by the panel through `hud.make_room`), and the view goes back
  when the panel closes (`stand_up`), unless the player moved the farm meanwhile.
- The start's marks name each step (fNN, sNN) for the phone timing run. Tests 1034 to 1036.
- Not done: the first start after installing is still long (the marks of 31 Dec say where); lamb, other pages, music, building show.

## The main screen, the Market and the building panel redone (31 Dec, the owner's picks 1, 2 and 3)

- Every button over the farm is one kind of tile (`UiKit.tile`, `tile_face`; sizes tile, tile_big): on the right Market, Barn,
  Inbox and More (`HudMore`: collections, ribbons, Settings), on the left the doors (daily, quests, Pass, Free gift), below left
  the boosts and the order board, below right the tools with Seeds largest in the corner.
- `PlayerBadge` (scripts/hud/player_badge.gd) is the farmer's picture with the XP as a green ring and the level's star; it took
  the place of the XP bar and the player's card (UiXpBar is gone). Held, it says the XP. VIP is a tag on it; its page is in the hub.
- The coin and gem pills open the Market and the gems by a tap anywhere on them. The sky's sign stands on the farm's name.
- One Free gift button, not two (the same offer, count and cap). Test 1031.
- The Market (docs/MARKET.md): pages down the left, a grid of cards that scrolls down, a price that buys at one tap. Counting
  what can be bought on every page is gone with the front page. Test 1032.
- The building panel (docs/UI.md): wide, its picture on a lawn under the sky at the left. Test 1033.
- Not done: the panels' opening and closing, coins flying to the counter (next). None of it tried on a phone.

## Leaves the colour of their own tree (30 Dec, the owner's picture)

- What falls and lies went by the date, and was pink from the first second of Leaf Fall; the trees turn over 45 seconds. Both
  go by what the trees show now: `Autumn.shown`, `turned_at` (the crown shader's own sum) and `lies_from` (a lying leaf comes
  once its tree has turned; leaf3d INSTANCE_CUSTOM.w). Evergreens drop a few of their own colour (`carpet.stays`).
- Every tree in view lets one go about every three seconds in Leaf Fall (data/autumn.json `falling`), not one for the screen.
- The showcase's homes are fed for good, so their troughs are full; one at an empty trough looks about and does not eat.
- Tests 1025 to 1027. Pictures taken through the whole change, high and mid. Not tried on a phone.

## The loading screen first (30 Dec)

- A player's own start (`FarmMain._open`): the cover goes up as soon as there is code to draw it, then the farm is made
  behind it a step a frame (`FarmMain.steps`, `Farm3D.steps`), everything else held still. Inside a tool's or a test's scene
  it is made at once, as before. The bar's first half is the parts, the second the things (`LoadingCover.made`, `lift_from`).
  The phone's still picture was the whole start (13.2 s on the A069, 29 Dec); the start mark "cover" says where it ends now.
- `AssetRegistry._kept`: one of each plain file material stays alive, or the engine makes its program again (0.4 s here).
- Left: about 3 s of a mid phone's start is code loading (328 scripts: everything names everything; tools/start_lines.py).
- The reviews of #256 and #257: each duck is seen once (`DuckLodge.share`), a change in autumn looks at one home's trees
  (`TreeLife._due`), a new farm's dead crops are not cleared by Clear or a Harvester, a free replant is never refused.
- Tests 1020 to 1024. Not tried on a phone: read "cover" against "main_built" in the next phone run (30 Dec, nightly).
- The snow check (`tools/snow_measure.gd`) measures the new farm brought back whole: run down, it has little for snow to lie on.

## Every tree sheds, and the duck house (30 Dec)

- Autumn: one rule for all trees. `Objects3D.stands` lists those at buildings (orchards, woods, the Barn's company, a small
  garden tree: `BuildingFill.crowns`, `BuildingGreens.tree_of`), `TreeLife.shedding`/`turned` take them with the rest,
  `FallenLeaves._under` lays under each. Leaves are rounded and a fifth fewer; they fall slowly, about one every two
  seconds in Leaf Fall and never a rush (data/autumn.json `falling`).
- Duck Pond: a cherry in its corner (`wood`), no feed tub; its house has a habitat's netted room on each storey
  (`DuckLodge`, a `ZooLife`). The rules for animals at windows are in docs/PIPELINE.md: read them first.
- The review of the new farm: its dead crops are nobody's loss (test 1019), its steps say what changed, pictures in CI.
- Tests 1017 to 1019. Not tried on a phone.

## An outside audit, checked (30 Dec)

- Fixed: the queue charged for free seeds and fertilizer bags (`PlayerSystem.owed_for`, test 1015); the lamp of eight
  homes' largest size had lost its glass in its file (`ModelKit.LIVE_LAMP`, test 1016).
- True and open: no VIP or orders player in the balance simulator; level 20 comes on day 9 to 11, not 14 (docs/BALANCE.md).
- Already done when it was read: the review it says was missed (29 Dec), quests, orders, feeding in the simulator.

## A new farm, run down and brought back (30 Dec)

- data/starter_farm.json: what stands at first, the long grass, the dead crops, and what each of Maple's ten steps brings
  back (the flowers, the lane, the hens' yard, at the end the pond and its ducks). `StarterMends` (`Game.starter`) does
  it and saves how far it is; a farm saved before has nothing to come. `Overgrowth` draws the grass.
- A piece is left out where the player has put something or plowed. `HudGuide._brought_back` takes the view there first.
- The first sitting is a clear summer morning whatever the date and the hour (`Season.at`, `DayCycle.FIRST_LOOK`); the
  clock and the calendar come back after an absence once the guided start is over.
- Tests 1011 to 1014; 669 (the guided player) drags the hay bale to open grass. Not tried on a phone.

## Buildings put together the pack's way, dressed, and lighter (30 Dec)

- The rules are in docs/ASSETS.md, "How a building is put together"; numbers in data/building_models.json.
- New: `GableKit` (trusses, brackets, hayloft doors). Fixed: holes at every eave and pent roof, corner boards through roofs,
  windows run into wings, the Barn's wing before its door.
- Files: a third fewer triangles and a fifth fewer draws, shadows counted. The Farmhouse and Log Cabin turn, so they
  keep all their faces.

## Colours that mix, and weather that gathers (30 Dec)

- Breeding: `BreedingSystem.mix_of`/`mixes`/`colour_found`; the pale coat colours are stronger (data/coats.json).
- A season or weather picked by hand: the sky turns over `weather.turn_seconds` (8 s); the trees turn over 45 s, leaves come
  to lie one by one over 90 s (gone in 30 s), snow and wet take a minute (data/weather.json `gather`, `snow.tried_seconds`).
- Next: the young born beside its mother in the pen (show it first); a new player's first farm (ideas first).
  Tests 1006, 1007.

## The interface and its background work (30 Dec)

- Drawn icons (ribbons, gift, lock...) are pressed into one picture each (`UiIcon._pressed`, `UiSvg.drawn`): the ribbons'
  page 898 draws to 186, the pass 476 to 261, the main screen 75 to 52.
- The overlay (`OverlayLayer`) is drawn only when what it shows moves or changes; before, 30 times a second.
- A card popping in is no longer drawn again each frame (`UiFx.grow`), and they pop first to last (it was the reverse).
- At rest: foot shades no longer run each frame, nor does the 2D sky behind the 3D farm.
- `LookTurn.start(only)`: "Always daytime" turns the hour alone. Animals' waited turns count what a turn really takes.
- Not done: the pass and Settings still take one long frame to build as they open. Tests 1000 to 1005.

## 30 Dec 2026: breeding, luck and a better pair (tests 997, 998)
- `BreedingSystem.luck` and `suggest` (docs/BREEDING.md, data/breeding.json `luck`), built from the owner's picks 1 and 3.
- Next, shown to him before they go in: colours that mix (a table in the coat library, about 6% a try), and the young born
  beside its mother in the pen.

## 30 Dec 2026: what is lifted and put back is all there (test 999)
- The see-through copy in hand is all its own now (`Objects3D.IN_HAND`): it had taken the lifted thing's places in the farm's
  batches, so a home put back lost its fences, hay bales and lamps, and a bench itself.
- The owner says the game is very slow in autumn: not found. Scripts, draws and a wood of 64 trees on the high level cost
  within 3% of summer here, and the nightly phones run the autumn scene as fast as a still one. Two small costs gone: the
  colour grade made anew each second, the leaves laid again at each furrow (`FallenLeaves.QUIET`).
- Nor is the lag he sees growing as the showcase runs: 14 minutes left alone, and rounds of weathers, seasons, pages, pans,
  hours skipped and lifts, leave frame time, nodes, draws and video memory flat here. Asked: his device and its readout.

## 30 Dec 2026: lighter animals, autumn's leaves, the well (tests 994 to 996)
- An animal is posed again once any of it would have gone a pixel on the screen (`Animal3D._turns_unseen`), at most three
  turns on (two close up): 33 to 42% less work an animal here, no larger a jump than one lying down already made. Each move's
  reach is measured with the strides (data/animal_strides.json `reach`); a pose asks only for the moves that changed.
- `FallenLeaves` looks at a change only when a thing it lay by came, went or moved (`_place_of`); all four passers stir.
- From the review of PR 247: the Market's count and the pass are tested to the end, the next file is handed out at once,
  tests/shots.gd takes `world3d_autumn.png`.
- The stone well's wall is whole (`tools/pack_import.gd` `mend_well`; the model itself is in the private art repo).

## 30 Dec 2026: only leaves blow, things stand in the grass, looks turn (tests 990 to 993)
- Wind (owner's yes from a film): crowns, fruit, stars and trunks stand; leaves tremble and ripple (crown3d, crown_card3d),
  fronds stream from their base (frond3d), a crop's stem gives a quarter and its picture's leaves stir (painted3d).
- Ground (owner's yes from a sheet): `Feet` (data/feet.json, made by `tools/dev.sh regen`) says where a tree or a standing
  decoration touches the ground; the shade map, the grass and the contact shade go round that, not the whole tile.
  The sun's shadow starts nearer the foot (farm_3d `shadow_bias`); an animal wears the grass less; no last specks of snow.
- `LookTurn` (`Game.look_turn`): a weather, season or hour changed by hand turns over `weather.turn_seconds`, sky, sun, snow,
  leaves and all. Settings' weather button brings the season too. The low level turns its crowns once, at the end.
- project.godot: eight workers on every phone; with two cores the first start could still freeze.
- Not done: the stone well (bought model) lost stones of its wall in the import; no phone has run this.

## 30 Dec 2026: a first start that cannot freeze, and lighter dialogs (tests 988, 989)
- On a machine with few processors a first start with no shader cache froze for good: `AssetRegistry.preload_files` gave every
  worker a file; each waited for the renderer, which waited for shaders the same workers make. Files now leave two workers
  free (`LEAVES_FREE`, `load_on`). To try it: a clean XDG_DATA_HOME and the mobile renderer; the old code froze each time.
- `LateCards`: a row of cards makes only those in view, the next ones one a frame. The Market's shelves and search and the
  pass's track use it. The Market counts what can be bought a little each frame (`COUNT_USEC`).
- Opening, here: Market 154 to 14 ms, Expand Land 114 to 14, Seeds 54 to 24, pass 45 to 25; a claim 43 to 24. A claim
  leaves the pass's track where it was. Not done: Settings (47 ms). Not measured on a phone.

## 30 Dec 2026: the parade's crash, and autumn in the showcase (tests 985 to 987)
- The game stopped ("previously freed instance") when one of a file at a wild home had gone in and the next still followed
  it (`StageLife._follow`; `_ids_of` had the same fault). The tests stepped shows without frames, so nobody was ever freed:
  test 985 frees each as it goes. Test 986 forbids typing a thing before asking whether it is still valid, everywhere.
- Out of autumn, trying Leaf Fall in the showcase brings autumn's trees too, and snow winter (`ShowcaseFarm.try_weather`).
- Four hours of play at the three wild homes, who lives there changing: no error. Not covered: a phone.

## 27 Dec 2026: how white a winter is, and the reviews of PRs 242 and 244 (tests 973, 974)
- Lying snow melted too fast (bare 59% of a winter): `melt_loss` 0.03 and `rain_loss` 0.25 leave it bare about 11%, at
  most about five days at a stretch. On purpose: rain clears it in hours, sun in three or four days; test 973 holds it.
- `Game.weather_tried()` is a weather tried by hand; how fast it works is data/weather.json `snow.tried_seconds`.
- `DecorMotion.spill` takes all of a fountain's bowls: one mesh for the sheets and one for the rings (5 draws, not 7).

## Autumn's trees (27 Dec, branch autumn-trees)
- Trees turn pink, crimson, orange or gold by kind (data/autumn.json, `Autumn`, shaders/autumn.gdshaderinc;
  docs/WEATHER.md "Autumn"). The showcase's Settings step through the seasons (`Season.held`).
- Fixed on the way: a tree from its file had a flat box (`Objects3D._bounds`), so leaves and fruit fell from the ground.
- Then the leaves (branch autumn-leaves, on top of it): falling, lying, floating (`FallingLeaves`, `FallenLeaves`,
  shaders/leaf3d.gdshader); `FallingBits` is fruit only now. The speed checks play an "autumn" scene.
- Then Leaf Fall, the weather (branch leaf-fall, on top): odds, look, whirls, no sound of its own (owner, 27 Dec),
  what loves it, leaves to catch (`LeafFindModel`). Not seen on a phone; its balance not simulated beyond the tests.
- Export the plants only once every shader compiles: a crown saved with a broken one loses its leaf picture.

## 27 Dec 2026: a new lion, and one water for every fountain (test 974)
- The lion (owner: "mane does not look hairy", "more muscular", picked from today and new side by side): his own head
  (`wild._lion_head`), shoulders and thighs (`_brawn`), eye (`gaze` "lion"), and a mane of about 345 loose locks grown on
  a dark under-shape (`locks.tresses`, numbers in `TRESS`; the under-shapes are marked `part="mane"`). 4,788 triangles
  (5,006 before). The five special lions share it; the lioness is as she was. Proportions looked at on the carved lion.
- Fountains: `DecorMotion.spill(root, c, profile, reach)` is a bowl's drops, sheet and rings; both fountains use it.

## 27 Dec 2026: rain and sun take the lying snow (test 973)
- The owner tried snow, then rain, then sun in the showcase and the snow stayed. Lying snow followed the season alone.
- `SurfaceWeather._kept`: the season's snow times the share that still lies. In real play that is `SnowPack.levels()["keep"]`
  (melts on mild sunny days, washed off by rain within hours: `melt_loss`, `rain_loss` in data/weather.json `pack`; back with
  a snowfall). A weather tried by hand does it in `TRIED_SECONDS` (20), and the ground dries as fast.
- Not done: `SnowPack`'s icicles, frost and wet snow are still drawn by nothing.

## The hitch each second (27 Dec, branch lighter-moves)
- The timer's look put up every ready sign again each second, all in one frame. Now only when one comes or goes
  (`Objects3D._found_ready`), and a thing's state is shown only when it is another (`_show_state`). The signs have a
  frame of their own. The look's worst frame on a full farm here: 2.2 to 1.1 ms. Test 972.
- What a frame's scripts are made of on that farm (about 3.3 ms here): posing animals 45% (21 poses of 65 µs), the homes and
  habitats besides about 15%, the look 8%. Tried and dropped, no gain: passing over animals that wait without asking them.
  A cheaper pose is what is left: its bones' sums are a third of it.

## The soft second light, worked out by the shaders (27 Dec, branch soft-light)
- `Farm3D.fill` is no light of the engine's any more, only what `EasyLight.tell` tells the shaders: each lit shader adds it in
  its last line (`EasyLight.SOFT`, shaders/soft_light.gdshaderinc). The phone's trial said the light cost 4.3 to 4.8 ms.
- A new lit shader needs that line (test 969). Window glass, the farm's earth and falling leaves were the engine's own plain
  material and are `plain3d` now. An item picture's studio has its own lights (`STUDIO_UNSEEN`).
- Compared with main: day, night, snow, low graphics and the market's pictures; only what moves differs.
- On the same phone (A069, mid, snow): 26.5 to 23.2 ms of drawing a frame, a full farm 31.8 to 30.2; one run each. The
  showcase's snow stops after 5 minutes now, so later runs are not to be set beside these without a look at `weather`.
- Next: what a frame costs besides drawing (scripts 12 to 17 ms there), posing first. Test 971 holds the paths' batches.
- Tried on a phone and dropped, both slower: the ground drawn last (2.1 to 2.9 ms more), the leaves last (3.6 to 5.4 more).

## Snow and rain that stop (27 Dec, branch weather-breaks)
- Snow could fall 48 hours on end and rain 84, and the showcase's opening snow never ended. Spells are broken up now and
  fall in showers (docs/WEATHER.md "Spells and showers"; test 970). `Game.hold_weather` holds a weather for a time.
- A little less snow and rain falls in all. Not seen on a phone.

## Everything lighter, the looks the same (26 Dec, branch lighter-farm)
- Owner: "animals, building, everything can be made lighter w/o losing on feels/looks". Where a frame's drawing goes on a
  middle phone (A069, mid, the showcase in snow, 30 ms): decorations 5.3, leaves 4.6, lying snow 4.0, buildings and trunks
  3.7, the interface 2.5, animals 1.3; all lighting together 7 to 9; the simpler models of LOD 24 would save only 1.8.
- A batch of decorations, paths or fences is as large as where its things stand (`DecorLayer._around`): at 14 tiles across
  514 to 457 draws, 411,000 to 377,000 triangles in view. Snow is not worked out where none can lie (walls, `SNOW_STEEP`).
- On the same phone (A069, mid, snow), with the new trees: 30.1 to 26.5 ms of drawing a frame, a full farm 39.9 to 31.8. Test 968.
- The review of PR 235: palms and bananas have the light they had (`FROND_SUN`; they had moved with the crowns' sun), and a
  clump left out for one behind it keeps that one (`LeafCull` `owed`).

## Crowns lit from above, and lighter; the review of PR 232 (26 Dec, branch crowns-sunlit)
- The owner picked look A ("sunlit, gentle"): a crown's light comes from high up, its top bright and warm, its foot deep and
  cool, the clump in the middle of its front no brighter than the rest (`TreeModel._sunlit`, `leaf_tones.gdshaderinc`).
- "Even lighter w/o losing on looks": `LeafCull` also leaves out a clump showing under 0.3 of itself (`SPARED`) where others
  behind fill its place, never on the crown's outline. Seven trees: 651 clumps to 444, leaf area 19% less, triangles 7% less.
  Higher (0.45, 0.6) looked patchy. Tests 965, 966; 967 is an animal's second shade in a low sun.
- Phones, nightly run of 26 Dec (PRs 227 to 232) against 25 Dec, A069, mid, showcase standing still: leaves 7.8 to 4.6 ms of
  drawing, a frame 43 to 34 ms. This change is not in it yet.
- Next: the same for animals, buildings and the rest (owner, 26 Dec).

## The rabbits' hop and the new Beehive (26 Dec, branch rabbit-hop, on rabbit-hutch)
- The six rabbits have a hop of their own (tools/animal_art motion.py `HOP`: push, stretch, land, gather, the ears
  with it) in the walk's eight frames; its rhythm is `AnimalBehaviour.HOP_AIR`, `HOP_AIR_PACE`, `HOP_LAND_PACE`, its
  length is measured from the planted feet (`Animal3D._feet_back`). They go about twice as fast. Test 964.
- The Beehive is the owner's pick "C": BeehiveKit's straw hive on a bench and painted ones round it, at both sizes.
  The shelter, the old skeps and the white boxes are gone. Not seen on a phone.

## The hutch's door, the statue's lion (26 Dec, branch rabbit-hutch)
- The Rabbit Hutch's door was one black slab nearly as wide as its front, with a bare wall behind it when open. It has
  the homes' double door now, with a dark way in (the `mesh` door style is gone). Tests 962, 963.
- The Lion Statue stood empty in the Windows and Mac builds: only apk.yml fetched the bought model. Both do now
  (tools/fetch_licensed.sh), and a build without it shows our own lion in the same stone.

## The review of PR 231, and why the interface audit came and went (26 Dec, branch yard-review)
- `panel_stuck` was the audit's own: the bot plays a first hour in a moment, so 4 cards, 8 steps of the guide and Maple's
  postcard come one after another, and it pressed Back 12 times at most. It now goes on until Back lets go of nothing.
  To see such a miss here, run it with an empty user folder (`XDG_DATA_HOME` and `HOME` set to a new one), as CI does.
- A calm habitat's show goes on every other frame, evenly (it was every second or third); a crowd that comes into view is not
  held back (`Animal3D.evened` never goes below the budget); homes look after their doors in different frames. Tests 959 to 961.
- Two of every home at 60 frames a second, four times in turn against the code before PR 231: 5.5 to 4.2 ms a frame, one in
  twenty over 7.4 to 5.9 (a scratch scene, 1,200 frames each; the kept probe: `session_probe`, farm `homes`).

## Many animated buildings at once; the review of PR 230 (26 Dec, branch yard-budget)
- Owner: "when a player has a lot of such buildings, is the game able to handle all of that workload efficiently?" `YardTurns`
  ranks the homes in view by how near the middle of the screen they are: the nearest, up to 16 animals, move as ever; in the
  others those standing about are posed half as often (never under 6 times a second), habitats play their shows every other
  frame, and only the two nearest habitats begin one (one begun is played to its end). Few homes in view: nothing changes.
- Also: an animal between its turns costs next to nothing (`_wait_turns`), turns that come together are spread over frames
  (`Animal3D.evened`), a walker in a show moves each frame but is posed 31 times a second (`go`), a show's cast comes out one a
  frame, and a home's doors and "z z z" are looked after eight times a second.
- Measured with two of every home, full, side by side, mid, at 10 in the morning, four times old and new in turn: at 60 frames
  a second the scripts went from 4.9 to 4.0 ms a frame (18% less), one frame in twenty over 6.5 to 5.6; at 30 hardly less (5.8
  to 5.6: calm animals keep their usual rate there, or they would jerk). Short runs vary more than that: compare long ones.
- `session_probe` plays that farm on every push (`homes`, data/perf_targets.json `still_ms`): it catches a home that costs a
  lot more, not a few percent. Tests 958 to 960.
- The review: the leaves' tolerance is named (`LeafCull.EDGE`), test 952 looks through all of scripts/world3d; the farmer
  drawn before and after looks the same (his face is greyish in both: not touched, the owner told).
- Not checked: a phone. There the picture itself costs more than the scripts (docs/OPEN_ITEMS.md, Crowns).

## True colours for the whole farm; the review of PR 229 (26 Dec, branch crowns-review)
- Owner picked "C", the colours as painted, with the dark roofs lightened. Paint merged into a mesh is read as painted
  everywhere (`paint_true` in paint3d, wall3d, shine3d and master_solid's paint and walls; animals' coats as they were), so
  the trees' own switch (`true_paint_all`) is gone. A kit never corrects its colours by hand (test 952): the Savanna's
  ground and the Winter Habitat's `deep` did, and went dark; both look as approved again.
- Lighter paint: the Winery's roof, the Barn (walls and its two darkest roofs: it keeps its blue roof and red walls), and the
  pack's dormer farmhouse and porch cottage (data/pack_looks.json). **Those two models go to farm-game-licensed with the merge.**
- The review: a leaf strip's corners are read in one place (`leaf_strips.gdshaderinc`, test 957); `SPARE` is held to a storm's
  tremble. At a storm gust's full 3.7 a leaf deep in a crown may show its neighbour's green, never a hole.
- A missed audit prints its reasons in the job's log: `panel_stuck` came twice on 26 Dec and not here, cause not known.
- Not checked: a phone. Shop icons are drawings of their own and were not touched.

## Lighter crowns, the same look; the reviews of PR 227 and 228 (26 Dec, branch crowns-lighter)
- Owner: "Can we optimize /make current trees lighter keeping the looks same?" `LeafCull` now draws only the part of each
  leaf clump the farm's view can see, in up to five strips: 38% less leaf to fill over seven trees (125.7 to 78.1), about 10%
  more crown triangles. Pines, hedges and the habitats' trees go the same way (test 956).
- A clump is still whole for its shadow (the sun sees other parts) and where only a share of the clumps is drawn (low): its
  first strip's UV holds the whole card's corners (`LeafCull.on_card`, crown3d.gdshader).
- Same look, checked with the shaders' clock held still (two runs differ by the wind alone, and the sun moves the shadows):
  under 120 pixels of five close trees differ, calm and in a gust, on high and mid, none on low; the whole farm's trees too.
- Reviews: one set of leaf tones (`leaf_tones.gdshaderinc`), any tree bears any fruit shape (953), swaying keeps true paint
  (954), every habitat checked whole (955).
- Not checked: a phone. The gain in milliseconds is not known until its next run (leaves were 7.8 ms of 33 on 25 Dec).

## Trees: fruit drawn as the leaves are, new palms, true colours (26 Dec, branch tree-care)
- Owner: new crowns made of big puffs "are bad", today's crowns stay; "we are doing something fundamentally different by
  treating fruits different than trees"; "too big", then the small ones ("B"); "let's start with trees" for the colours.
- Fruit is cards among the leaves (`FruitClumps`, fruit3d.gdshader, tools/make_fruit_clump.py), 12 places on a crown, each
  before the nearest leaves so none is hidden (test 590). No ball fruit, no discs on low (`fruit_card3d` is gone).
- Palms and bananas: leaves cut out of a picture in the crown's tones (`FrondMesh.leaf`, tools/make_frond_leaves.py); they
  follow the tree's crop as crowns do.
- **Found: paint merged into a mesh comes out pale on phones** (its vertex colours are read as light). Put right for trees only
  (`ModelKit.true_paint_all`, paint_true.gdshaderinc, test 952). The rest of the farm: docs/OPEN_ITEMS.md.
- An apple tree 725 triangles to 429; the tree files 3.5 MB to 2.4. Not checked: a phone.
- Next: crowns as one picture on mid too, only if nobody can tell (about a quarter of the leaf area to draw; docs/OPEN_ITEMS.md).

## One list of habitats (26 Dec, branch habitat-registry; nothing looks or moves differently)
- `Habitat` (scripts/world3d/habitat.gd): each home's kit and life by the `habitat` of its record; no more branches in `ZooKit`.
- `StageLife` and `StageActor` (were `IceLife`, `IceActor`): the shows outside; `IceLife` and `SavannaLife` on it hold only
  their own ground. `ZooSystem.WORDS` went into data/zoo.json (`words`). The tests read the homes from the data.
- A new habitat, step by step: docs/PIPELINE.md, "A new habitat".
- Checked: the walks, shows and rooms of all three homes at every size, step for step the same as main; every building file
  exported again, none changed.
- From the last review: the drops' pace is worked out once a step, test 950 is stricter, test 951 (no two visits share an hour).
- Not done: a speed guard for a card list of thousands (docs/OPEN_ITEMS.md).

## The Savanna Habitat, what the review of its merge found (25 Dec, branch savanna-fixes)
- The hour's visitors leave the rooms while we watch (`SavannaLife._turn_the_hour`, test 949): they stayed in until unseen.
- All who shower at once share the drops of the pool (`IceActor.DROPS_MOST`, test 950): some vanished in mid-air.
- The stones' height is measured once; the posts are made anew only when who stands there changed.
- test_374 (the card list) counts its work instead of timing it: it had turned main red on a slow runner.
- Each test begins dry, by day, at noon (tests/test_runner.gd): one that runs the whole game left its weather of the moment, and
  test_839 (a duck that shelters from rain) failed when it rained.

## The Savanna Habitat (25 Dec, branch savanna-habitat; owner approved the look and the movement from a film)
- Owner: "the entire habitat itself I believe can be made way simpler and better. Including animals, animations"; then "Good".
  One idea: the lake is the stage, one kind visits at a time (giraffe, elephants, zebras; the hippo at night).
- Seven animals (tools/animal_art families/savanna.py), five gem types each. Sold: meerkat 36, flamingo 37, lemur 38, zebra 39,
  giraffe 40. Never sold: hippo, elephant (one with the home, one more with each size: the bath becomes a family).
- `SavannaLife` on `IceLife`; new in every home's shows: `after` and `size` in a cast. `HourPosts`: who only stands.
- Tests 942 to 948; 944 walks every visit against the home as drawn. Phone draw budget 1850 to 1900 (reason in the file).
- Dropped on the owner's word: flamingos flying off. Not done: a phone; recordings for all seven (data/sounds.json `quiet`).
- Its bigger sizes (a second storey, then two more open rooms) were not in the film: shown with the pull request.

## The ice animals' home is called Winter Habitat (25 Dec, branch winter-haven)
- Owner: the name "Polar Lodge" "needs to change"; then "let's name it winter habitat and Savanna Habitat" (the next home,
  for African animals).
- Only what a player reads changed (and its tickets: Winter Tickets). The id stays `polar_lodge` (saves, files, art), and so
  do the code's names (`PolarKit`, family `polar`) and older notes.

## Cards over the farm (25 Dec, branch stuck-menu)
- The interface audit failed now and then on `panel_stuck`: a level-up that waited behind a card came up as a panel
  closed, and the audit did not know it. It now lets cards go with Back, and names what holds the farm.
- `Game.cover(self, on)`: each panel and card holds the farm for itself; `Game.modal_open` is whether any does. (One
  switch for all said "free" when a level-up over an open panel closed.)
- Back closes a level-up and a reveal (it said "press again to leave", and a second press quit). Tests 940, 941.
- The Play build already leaves the showcase's models out (since 12 Dec): 27.5 MB of game files. Not on a phone yet.

## One way for new content (25 Dec, branch pipeline, on top of polar-lodge)
- Owner: "make all the steps/processes standardized for production like a production pipeline". docs/PIPELINE.md (six steps, each
  with its gate), the skill `new-content`, the numbers in tools/content_rules.json.
- `tools/dev.sh ready [id]` (tools/ready.py): what an animal or a wild home still lacks; lint runs it over everything.
- `tools/dev.sh animals "<a>,<b>"`: an animal's file and every list made from it, in the right order.
- `tools/dev.sh show --animals=... | --home=...` (tools/show.gd): one picture or a film as a phone draws it.
- Farm animals are held to the file rules only (their prices are FarmVille's). Decorations have no rules in it yet.

## The Polar Lodge (25 Dec, branch polar-lodge; owner picked the look, the movement and the ice "B")
- A home for seven ice animals: level 30, 90,000 coins, 20 / 30 / 40 animals, off in the first release as the Zoo is. Five are
  sold (2,600 to 4,600, paid back in 8 to 9 days); the walrus and the polar bear come by harvests and as it grows. 35 gem types.
- `ZooSystem` serves both homes: data/zoo.json by building id. A new such home is a row there, a kit and its record.
- Its look: `PolarKit`, `IceKit` (ice, floes, `snow_own`: snow whatever the weather); its shows: data/zoo.json `shows`, played
  by `IceLife` and `IceActor`. A merged part comes out paler than its paint names; `IceKit.wear_snow` keeps the picked depth.
- 12 draws a size (15,000 to 18,000 triangles), its pines 3 more; 0.17 ms a frame. Outside one lively and one calm show at a time.
- The rooms of both homes are `ZooLife`'s: two or three of a kind, calm, blinking and looking; the Zoo's changed with it.
- Tests 934-939 (tests/suites/polar_test.gd). Not checked: a real phone; the animals have no recordings yet (`quiet`).

## The tests: gaps closed, and a third of the time (25 Dec, branch test-gaps)
- Owner asked whether the tests are enough. 32 random mistakes were put in the rules: 19 caught, 13 not. The ones that
  mattered now have a test (927-933, and in 159, 166, 673): each ad reward's count, prices size by size, selling a full
  home, a failed download or update answer, the cloud farm's level, a Rich feed's share, the Zoo's arrivals.
- `tools/run_tests.sh` runs the tests in pieces side by side. `test_runner.gd` `SLOW`: 8 tests that take over half the
  time run in CI on every pull request, not before a push (`tools/dev.sh slow` runs them here).
- Resting dust, water rings and fireworks are hidden (three draws fewer on a still farm).
- Found by it: the postcard ran off a sharp phone's screen at the largest text (`FarmPostcard._break_opens`), and
  `UiTheme.rescale` left a pretended phone's text size behind for every later test. That had hidden that a panel scrolled
  to a thing before it was laid out (a craft's Stop button out of view): `UiKit.bring_into_view`, all four places.
- Tap sounds: the owner said no for now. Not done: the mistake check as a tool to run now and then.

## Taps answered in kind (25 Dec, branch tap-reactions; the owner liked the clip)
- `TapReactions` (Farm3D `taps`): a tree sheds leaves, a building's doors swing (`BuildingFill.knock`), a vehicle shudders
  and puffs, straw or leaves fly, a statue glints, other decorations rock on their feet (`DecorLayer` `rock`). Which
  decoration does what: data/taps.json, by shape; one not named rocks.
- Crops, flowers and grass bend away from the finger: global `tap_wave` (gust.gdshaderinc `tap_here`).
- What is being gathered keeps its harvest's own show (`object_poked` `gathered`); Reduce motion keeps the small swell.
- No sounds of their own: too much for the game, the owner said (25 Dec). Not seen on a phone.

## 24 Dec: the Zoo and the homes are heard (branch zoo-sounds)
- Owner picked all of them on a listening page: tiger, leopard, black panther, lion, lioness, wolf, bear, stags, moose,
  squirrel; a new horse in place of ours; a bulbul for the songbirds that perch; a forest by the Zoo.
- From Pixabay, so not in this public repository: `farm-game-licensed` holds the .ogg files, the phone build brings them
  into art/licensed/ (apk.yml), a recipe's `licensed` in data/sounds.json plays them where they are. Recipe of the cuts:
  tools/sound_cuts/make_licensed.py; art/sound/SOURCES.md, "Not in this repository".
- `Sound.voice` knows a kind's own call (`own_voices`). `HomeCalls`: a tapped home calls with one of its animals, and now
  and then one in view calls by itself. `Soundscape.near`: a place's own sound (the Zoo's wood, by day).
- Still quiet (`quiet`): fox, raccoon, barn owl, does; the owner likes Freesound 173208, 717839, 558397, 351113 (CC0), to be
  downloaded by him. Tests 921-923. Not checked: a real phone, and the mix by ear in the game.

## Night glow (25 Dec, branch night-glow; owner's pick B of three)
- Windows are golden at night (`ModelKit.GLASS_LIT`, `LAMPLIGHT`). Homes and lamps spill wide warm light on the ground and
  hang a soft glow in the air (`LightPools._lay_glow`, shaders/halo3d): two more batches for the whole farm, night only.
- A home is a building with a body (`LightPools.homes_of`), or a decoration with catalog `light: {"home": true}` (the
  farmhouse and the cabins). The pond, beehive and gopher patch no longer count as lit windows.
- The owner said no to dimming the ready signs at night, and took B without the fireflies of C. The night stays as deep.
- Seen on mid and low; not on a phone. Seen on the way, not from this: the showcase on low takes about 6 GB in the
  software renderer here and is killed (mid is not).

## A first look by day; no snow on animals; the postcard (24 Dec, branches first-look and postcard)
- A new farm's first sitting is lit as day whatever the clock says (`Game.first_sitting`, `DayCycle.FIRST_LOOK`). It ends
  after half an hour away or when the game is opened again, but not while the guided start is on (`goals.guiding()`).
- No snow lies on animals or the farmer (`snow_keep` 0 in `AssetRegistry.NAMED`; the owner's rule of 15 Dec: only on
  trees and buildings). A stand-in animal built without a file still takes it.
- The guided start ends with Maple's postcard (owner's pick C): `FarmPostcard`, over everything once a level-up is out of
  the way; it gives nothing. Its picture is `FarmPhoto`: the farm's own world seen by a second camera for four frames,
  then kept, so the player's view never moves. `Confetti` is the level-up's, now shared (none with Reduce motion).

## Trees: only the half that is seen (24 Dec)
- Measured first: joining trees of a kind saves no draws (339 surfaces to 316), so it was not done. Trees were a third of
  all triangles and never get simpler with distance (WHOLE_SHADERS).
- `ModelKit.front_ball`: fruit and stars are the half of a ball that faces the farm's camera (30 triangles for 80; its inner
  ring as many-sided as its edge, or fruit half sunk in a leaf shows as a diamond: test 919). The
  crown's inside shape leaves out the faces turned away (`INSIDE_UNSEEN`). The 46 tree files: 95k triangles to 56k; the
  showcase farm in view: 13 to 19% fewer at every zoom. Looks and shadows (low sun from both sides) compared: the same.
- A tree is never turned on the farm; one that is must be built with its turn (as `SEEN_FROM` already asks).
- Not checked: a real phone. Next for the zoomed-out view: about 700 draws are neither trees, animals nor buildings.

## 24 Dec: the Zoo, a home for wild animals (branch forest-animals)
- Sixteen wild animals (family `wild`: art tool `families/wild.py`, `gaze.py`; `icon_art/wild.py`) and the Zoo (special `zoo`):
  5x5, level 24, 60,000 coins, three sizes (20, 30, 40). All off in the first release (not in data/v1.json). The owner
  picked the look, the sizes and the rules (project doc claude/wild-habitats-design-2026-12-24).
- `ZooKit` its house (stalls and lofts are real rooms), lake, bushes, wood; `ZooLife` who looks out and who comes out of the
  wood (data/zoo.json `life`; the ways are `ends`, `lane`, `water` of the record's zoo_wood). `ZooSystem`: a harvest brings a
  wolf, moose or bear (specials.zoo_chance, one a day), each size its big cats (`grown`, once a farm).
- Trees, flowers and tufts stand at run time (`ZooKit.growing`, `BuildingFill._plant_wood`): a model file drops cards that are
  points until drawn. A body with `own_size` is not shrunk for its yard.
- Two look out of a window where they get on and fit (`ZooLife._fits`: no cat beside a deer), up to eight in all, posed 31
  times a second. Its trees bear fruit and stand in three batches (`wood` of its record); its bushes and climbers go through
  `LeafCull`; its file leaves out the faces that look away from every eye (`ExportBuildings._leave_out_backs`).
- The five types (galaxy, rainbow, golden, sunset, cotton candy) of all sixteen: 80 limited animals, gems only (20, 35, 50;
  big cats 75), `limited.WILD_TYPES`; a type goes about as its plain animal does (`ZooLife._kind`).
- Medium, showcase view on this PC: 26 draws and 48k triangles more than bare lawn; a Stable 17 and 24k, an Orchard 24 and 36k.
  Not on a phone yet. Found, not changed: a cherry's and a peach's trunk have 912 triangles, other trees' 72.
- To make: the squirrel's hop, the owl turning its head, voices (`quiet` in sounds.json). Tests 908-914, 917, 918.
- Review of PR 212 fixed (branch audit-release): a Zoo of one animal divided by none when its rooms changed; an unseen Zoo
  settles once and rests; its odds as rolled; Animal Feed from its harvest. The economy audit's robot buys only what is on sale.

## 24 Dec: a farm's memory (branch still-blocks)
- Owner: "why memory is so large?". A copied animal carried its file's whole list of moves and an idle skeleton, 219 KB; now
  27 (`AnimalBones.lighten`). A tree kept all four looks of its file; now the one it wears (`AssetRegistry` FOR_LIFE).
- Full 60 x 60 farm on a PC, the engine's own count, no graphics memory: 838 -> 508 MB, 34,200 -> 21,600 nodes. A new player's
  farm is about 170 MB, the showcase about 380 before this.
- Fences and decorations were joined by region already (LinkLayer, DecorLayer): nothing to gain there. What is still drawn one
  by one is the trees (3 draws each): joining them needs their fruit's time per instance in the crown and fruit shaders.
- Tests 906, 907.

## 24 Dec: more frames on fast phones (branch fast-phones)
- Owner: "boost the performance and fps", "forget the cheap phones": the phone test now runs on a Galaxy S26, S24 and Nothing (4a).
- `PhoneSpeed`: Android 15 starts a game at 60 Hz unless it asks, and the engine reads the screen's rate once. It asks for the
  rate the frame setting wants, has the engine look again, and tells Android's performance hints each frame's work.
- `LeafCull`: a crown is made without the leaves nobody can see (60% of its cards); mid draws all that are left.
- An animal is posed 60 times a second on any screen (`Animal3D.pace`). A crop's stage and next change are worked out once
  (`CropClock.stage_and_next`): a whole field told 9.5 -> 2.7 ms.
- S26 on mid before this: showcase 120 a second, full farm 60 to 70. The same view swings 6 to 15 ms with the chip's clocks, so
  judge a cut by counts or by runs side by side (`filled_play` against `filled_unhinted`), never by one GPU time.
- The phone test times each effect turn about with the view without it (LookTries._saves), and tells what PhoneSpeed asked.
- Tests 903-905.

## 24 Dec: orchards keep their trees zoomed out (branch orchard-far, on scale-farm)
- Zoomed out, orchards turned into plain coloured balls, already in the view the game opens with (owner: "the orchards").
  The far look is gone (TreeModel.far_from, BuildingFill's plant lod); an orchard's trees are the same at every zoom.
- On low their crowns are pictures like any other tree's (CrownPictures takes batches; `BuildingFill.planted`); they had
  been left out, and drew every leaf. Showcase, opening view: low 247k -> 223k triangles, mid 667k -> 704k, draws the same.
- The owner agreed (24 Dec): a bigger farm never zooms out past today's furthest plot size, and there is no simple far look.
- Found, not fixed: `Objects3D.ripen` passes over batches, so an orchard's trees look ripe all the time. Test 902.

## 24 Dec: animals nobody sees rest (branch scale-farm; step 1 of a farm of 60 x 60)
- An animal thinks as it is posed (`AnimalBehaviour.catch_up`, `FarmLife.now`); the rest take turns, each within half a second
  (`UNSEEN_STEP`), so night and rain find them on time. Only the blocks of 6 x 6 tiles near the view are looked at a frame
  (`Objects3D._find_near`, BLOCK). Tests 900, 901.
- Scripts a frame on this PC, farm filled (session_probe): 30 x 30 4.0 -> 3.0 ms; 60 x 60 28.1 -> 5.9 ms.
- An animal half off the screen is posed too (`Animal3D.sees`); one just past the edge stands where its mind has it.
- The owner picked (24 Dec): 60 x 60 as the largest farm in time; a big farm opens at today's plot size, not whole. Not
  built: that opening, still things merged by block, the far look (swapped where it differs by under a pixel), and
  `MAX_SIZE` stays 30 till they are. Everything stays loaded: loading by area would show on a fast flick.
- Next to look at: with the whole of a full 60 in view, looking over 1,500 animals takes 4 ms a frame; ready_marks 9 ms at once.

## Four small things from the review of PR 203, 23 Dec (branch gust-tidy)
- One ramp for every animal's feet: `FarmParts.ramp` (the duck lodge, the hutch, the goats' stand), as wide as its animal needs.
- A yard picks the trick, looks whether there is room for that one, and has it done (`do_trick(trick)`, test 893).
- A gust ruffles the water it passes over (`blown` in water3d.gdshader: crests running before it, never through the ripples'
  own pace, which made them jump) and swings what hangs (orbit3d).
- The speed tests play a gust (`gust`, beside `still`: ScenePlayer, both farms on a phone; `TreeLife.cross`, 894).
- tools/snow_measure.gd holds the farm still and lets the hour's light settle: main's Screenshots failed twice on what moved,
  not on the snow (refs measured again; the look is as approved).
- Not done: a gust on a phone is not measured yet; the sign over a thing being repaired still shows the Settings gear.

## 23 Dec: seven buildings rebuilt (branch shops-rest)
- Winery, Spa, Feed Mill, Farmhouse, Log Cabin, Garage, Garden Shed: each its own shape by its record
  (data/building_models.json) from `ShopKit` and `HomesteadKit` (scripts/world3d/homestead_kit.gd: veranda, gable porch,
  ell, stone chimney, crossed logs, mill gallery and frame, colonnade, glasshouse, workshop, grain pipe).
- The Feed Mill's grain has a way: silos, a pipe into the mill, a chute from a hatch in its wall, the bin. `"runs":
  "until_full"` in its record: sails and feed go while it has room (`Objects3D._at_work`, test_895).
- The Garage is a room behind its door (`body.room`: `HomesteadKit.room`), its floor and walls darker the further in; its
  vehicles stand in it one behind the other, and its shutter rolls up short (`BuildingFill._roll`).
- Pots of flowers are `FarmParts.pot_part` (clay pot, the farm's own painted bloom), batched over the farm (test_896).
- A building's look is judged in the game's own light, on the farm: a plain test scene greys warm walls.
- The phone's draw ratchet is 1,750 (why: data/perf_budget.json). Next, if the owner says so: buildings and other still
  things merged into a few big meshes per part of the farm, and phone time as the measure.

## 23 Dec: goods that look their part, the new Bakery (branch goods-and-shops)
- Goods on racks, tables, counters, gate piles and in the coop's nests are `GoodsKit` (scripts/world3d/goods_kit.gd):
  each its own outline, few and large, light (test_897). The shelves stayed; a rack has two taller ones, not three.
- The Bakery is the owner's approved redesign: `ShopKit` (timbers, shopfront, hanging sign, provisions, seating,
  flags) and `BuildingGreens` (beds, pots, roses, a tree) by its record in data/building_models.json. Two loaves
  always stand on its back shelf; finished baking fills the rest.
- A building's file carries leaves now (`ModelKit.LIVE_LEAVES`, test_898).

## The full farm on low, 23 Dec (branch full-farm-low)
- What a full farm draws at the playing view on low: 293,000 triangles before, 171,000 now (545 draws both). Mid: about 15%
  fewer. The same to the eye, side by side on both levels.
- Low: a tree's round fruit are discs turned to the camera (`fruit_card3d`, CrownPictures `_discs`): 8 triangles each, not 80.
- Every level: small baked meshes get simpler versions too (`ModelKit.LOD_MIN_TRIANGLES` 180, was 600: pickets, flowers at
  things' feet, straw); FallingBits draws nothing while nothing falls (16,000 triangles every frame).
- The phone test times the full farm by owner (`filled_gpu`) and without snow (`no_snow_cover`).
- Not measured on a phone yet (the day's five runs were spent). Next to try there: whole trees as one picture (each is still 3 draws).

## 23 Dec: the picked looks (goat house, icons) and the wind
- Goat Pen: the stone chalet (owner's pick B), a door for a goat and a climbing stand (`climb`,
  `BuildingSpec.climb_tables`); its top goats stand on the tables, day and night.
- Icons `up` and `repair` are drawn files now (tools/make_ui_icons.py, picks B and B); the sign over a worn thing shows
  the same picture (shaders/rust3d.gdshader). Drawn in code still: move, lock, plus, cross, zoom, eye, weather...
- The wind is shaders/gust.gdshaderinc for every plant (`wind_bend`, `gust_here`): a gust is a front that crosses the
  farm (`TreeLife.front`, the global `gust_front`), leaning each thing as it comes. A tree the farmer or a vehicle
  passes is brushed (`Objects3D.brush`). After a change there: `tools/dev.sh regen` (the easy twins).
- Yards: an animal settled at its place now does its trick too (`YardLife.perform`), the rabbits stroll (every place of
  their hutch had counted as the wrong size) and wash their faces (`more` in data/animal_tricks.json); goats lie down up
  on their tables. Pigs leaner (families/pig.py LEAN, TALLER). Tests 887, 888; what sways a tree has its own tween
  (`Objects3D.SWAYS`), so a brush never stops a fall (889), and a gust passes over a farm without trees (890).

## Three small faults put right, 23 Dec (branch celebrate-safely)
- A show over a grown building is asked for by a method, not a lambda, so it goes with its farm (test 886); its card waits
  for the whole show even when another card was waiting (`HudMoments._hold`, 885).
- The easy light is chosen as the game begins, before anything is drawn (`EasyLight.begin`, 884), and changed at once only
  while no pipeline of any kind was asked for. Crown cards and the water take the low level's haze; it is told only as it changes.
- tests/shots.gd draws the low level by day, in fog and at night (`low_*.png`), and its weather pictures without the interface:
  the Market had been standing open over every one of them.

## 23 Dec: castle stages, celebrations, livelier animals, food troughs
- The castle on the farm is drawn at its stage: `Objects3D.shows_of` carries it (`_decor_built` had passed neither
  id nor stage, so every castle was the ruined site). Test 881.
- A building built or grown, a crafting star and a castle stage: a show first (`Fireworks3D`: fountains, rockets,
  paper; SHOWS by occasion), its animals cheer (`BuildingFill.cheer`), its sheet closes, then its card (`grew`).
- Animals: turning gathers and eases, head first (`Animal3D._come_round`, `AnimalMotion` `to_turn`); lying down is on
  the knees first, then a settle and cud; `nimble` per family and the young's `nimble_scale`/`waits`/`speed_scale` in
  data/animal_rigs.json; the goat walks (WALK4), the four-legged young share the "young" gait. Tests 882, 883.
- Every home with a water trough has a `food_trough` across from it (`BuildingSpec.trough_at`); fed, it is heaped
  (`FarmParts.feed_heap`).

## Low lighter still: the ground, rain and haze, 23 Dec (branch low-lighter-still)
- On phones after PR 197 (run 51305131272): A05s showcase 163 -> 59 ms of GPU a frame, full farm 269 -> 83. Then:
- `value_noise.gdshaderinc` (every level): ground, snow, soil and finish read their noise from one small table
  (tools/make_value_noise.py) and not from sines worked out per pixel. New shaders with patches use it.
- On low the engine's fog never comes on: the easy shaders draw the haze (`easy_hazed`, `EasyLight.tell_haze`). It cost
  12 ms, and turning it on as rain began cost a second at 200 ms a frame.
- The easy light comes on at the start again (it had waited for a quiet moment in play).
- Review of PR 198: a wing stroke is one splash (`Animal3D.take_stroke`), one water height, the ripples uncompressed.
- The phone test closes the cards over the farm before it measures (6 ms of the A05s's 59 were a visitor's card), so
  numbers from here on are a little lower for that alone; each scene says how many pipelines it had made.
- Review of PR 197: a tree's picture is let go with the last tree that has it (test 880). Still open from it: a phone
  stepped down to low in play makes all its shaders anew in one go; no picture of the low look in tests/shots.gd.
- Not measured on a phone yet. Next: animals and decorations on the A05s, and the first opening of the showcase (65 s).

## The small extras, 23 Dec (branch small-extras, on top of clear-water)
- Owner: "Let's skip the unnecessary ... make them look better and also lighter". Gone: the ponds' dragonflies, frog and
  leaping fish, the rabbit hutch's box butterflies (a robin circles it now). The bird round a birdhouse and over the big Goat
  Pen, the small pond's and the moat's ducks and the hummingbird are now the animal tool's own birds, made simpler
  (`WildBird.light`; `DecorMotion.flier`, `paddler`), one draw each.
- A small pond by day: 6 parts and 2,442 triangles before, 2 and 1,476 now; the hummingbird 8 draws before, 1 now.
- The water on phones: its picture was shown in the drawing of itself, which the phones' renderer refuses (the tools'
  says nothing): two pictures take turns now. It came out dark and grey there, too; docs/WATER.md says how to see it.
  **All our pictures are the tools' renderer's: wood, grass and more are paler on phones as well. Not looked into.**
- Test 879, and 849 for the two pictures. Not checked: a real phone.

## The low level made light: tree pictures, its own light, half the pixels, 23 Dec (branch lighter-low)
- Owner: "making low even lighter and easier", then "Yes" to the before and after sheet. Timed on an A05s first
  (LookTries, the phone test's `tries`): leaf cards 60 of 163 ms (122 of 268 on a full farm), the engine's light 65.
- `crown_pictures` (CrownPictures, crown_card3d): each tree's crown is drawn once into a picture and shown on one card.
  `easy_light` (EasyLight, shaders/easy): each lit shader works out the sun, fill and sky itself. After changing a lit
  shader: `tools/dev.sh regen` (test 873 holds the twins to it). `scale` 0.5 on low. Mid and up are untouched.
- The tools' renderer (Compatibility) wants colours as the screen shows them: `easy_scaled` in easy_light.gdshaderinc.
- phone_bench.yml `run_id` tries a branch's build; its report now has every part by name. A limited tree's moving touch
  stands still in its picture. Hedges, bushes and the woods still have leaf cards. Next: the ground and the animals.
- Phones crashed on its first build where no test here could (Compatibility only): GpuRead's `done` ran inside the
  renderer's frame, and EasyLight changed shaders whose pipelines were being made. Both fixed at the root (tests 874, 875).
  The phones' renderer runs here too: `apt-get install mesa-vulkan-drivers`, then godot with `--rendering-method mobile`.
- The nightly phones are now A05s, Nord CE 3 Lite, Nothing Phone (4a) and S24 (4 of the 5 free runs a day).
## Clear water, 23 Dec (branch clear-water)
- Owner: the water was "too pale and it looks too thick"; he picked the bright blue of three. docs/WATER.md "Look" and
  "Mirror" say how it is made. Same cost by day, about a third less in rain, a little less at night; low no dearer.
- New with it: the hour's sky in every water, rings that bend the reflections, swimmers' own images in the water,
  birds that rise and beat their wings on it, swans that float (they lay under it to the neck).
- The small pond's two ducks and the moat's (shaders/orbit3d) have no image in the water yet.
- Test 338 (the draw budget) now always measures the day: by night 32 animals fewer are out, so main passed at night
  and failed by day, one draw over. A pond on low has one dragonfly (a draw each): inside the budget by day too.
- Tests 869 to 871. Not checked: a real phone.

## Lighter animals, the same looks, 23 Dec (branch animal-speed)
- An animal's pose touches only what changed: moves by number (`Animal3D.Asked`), bones summed from the last pose
  (`AnimalBones._add_up`, afresh each `AFRESH`), nodes and ground shades told only of a change. 62 to 41 µs a pose
  (46 before the fur). Loose hair is one exact step (`HairSwing`), and hangs still further off than `HAIR_PPU`.
- `YardLife` really keeps its answers (its key held objects, so homes with a doorway worked them out again each time,
  5 to 14 ms; now 0.2). `RoofPerch.ridge_of` finds the ridge, not the weathervane, once for each look; the rooster
  stays up while the yard is full.
- Checked: every bone of 20 kinds over 1,000 steps the same as before (a sleeper's tail may stop at another point of
  its wag). Tests 864 to 868. Not checked: a real phone, what the fur costs its graphics chip.

## Lively animals 3 of 3: the new Chicken Coop, 23 Dec (branch new-coop)
- Owner's pick A of four: one building on the ground with a wide door, a second storey at level 3, a third from 4, cream
  with red trim, in place of the raised hut. Its parts: `CoopDress` (straw nests, the loft's front, a gable window).

## Lively animals 2 of 3: homes full of life, 23 Dec (branch lively-homes)
- `YardLife`: who stands where, in the doorway, at the stalls (only those tall enough, head and neck out), who strolls,
  the pig's bath. How many are out goes by the hour, one rule for all (`rhythm.out`), at most 10 (`yard_most` in
  data/quality.json: 4 on low). A yard's animals think only when their turn to be posed comes. A Duck Pond keeps its own.
- Fixed places (`YardLife.places`): the first lies by the wall, the next drinks at the trough (`DOINGS`); at noon those
  stay. A place has a `habit` and a `face`; `AnimalBehaviour` keeps to it. The goods shelf moved off the trough.
- Room is judged by the body's own box (`BodyBox`): places, strolls (`way_clear`), small steps (`step_ok`). 72 yards
  simulated: no overlaps but 0.04 % in the Cow Shed, where only 4 or 5 cows fit.
- `RoofPerch`: a rooster flies up to the coop's ridge, sits, sleeps there if it is evening (data/home_events.json
  `roofs`). The hen's walk with chicks goes round the others and back the way she came. Owner: no moments for the rest.

## Lively animals 1 of 3: movement, fur and wings, 23 Dec (branch lively-animals)
- **One set of moves** for an animal at large and at home: a walk for each kind (`GAITS`, tools/animal_art motion.py),
  its trick (data/animal_tricks.json, AnimalTrick), simpler sleepers (docs/ANIMAL_SLEEP.md), and lying down awake
  (the move `rest`, State.REST; more often in the heat: `rhythm` in data/animal_rigs.json).
- **Hairy, matte and lighter animals**: about 2,700 triangles in place of 4,100. The skin is thinned (`build._thin`),
  short round-ended locks grow out of it (`locks.py`: straight pointed ones were "too sharp"), and fine strands are
  drawn over both (docs/ASSETS.md). Locks sway in the farm's one wind and lie flat in the rain
  (shaders/coat_hair.gdshaderinc); loose hair has weight (`HairSwing`, off on low). Eyes untouched. Test 854 is the
  weight's ceiling; the files' numbers are rounded (`export.FINE`), or the download grows.
- **Wings** of real feathers, folded away inside the body (`wings.py`), go round four points of a beat (`WingBeat`),
  bending at the wrist, slower the bigger the bird: a plain lift was "stiff and too fast" (owner). Wild birds too.
- **Knees** were measured on the wrong side on short legs (`rig._set_knees`).
- Animals placed close together keep to the way round with most room and step only where it is clear
  (`FarmLife._make_room`, `BodyBox`).
- The homes' yards change in the next branch: until then their animals do not go to the trough to drink.
- Not checked: any of it on a phone. The limited animals' packs want making again after the merge.

## Three time-savers: replant, all orders, all repairs, 22 Dec (branch ease-buttons)
- Owner's picks from a sheet, "A, A, B". Harvest and replant in one swipe: with a seed in hand a ripe plot's job carries
  it (`then`, FarmGrid.job_for) and the farmer plants it in the same visit, REPLANT_SECONDS more (`_replant`; tests 854,
  855); never with coins the rest of the queue needs. A tag over the Plant tool says so while something is ripe.
- Orders: one button by the rank, Send all or Start all, for two or more (test 856; docs/ORDERS.md).
- Repair all: a button by the zoom row and its price card, HudRepairs (test 857; docs/WEAR.md). On screen: test 858.
- Not checked: a phone. Still the owner's call: 2 the farmer hurrying, 7 a second building waiting its turn; 9 the
  first showcase opening.

## Mailbox, the farmer's queue, and one tap's cost, 22 Dec (branch ease-fixes)
- Owner's picks 5, 6 and 8 of the ease-of-play list (22 Dec). Answers to your own asks come in past the inbox's limit
  (test 852). The farmer's queue is saved and taken up when the farm opens, each job asked again (`_take_up`, test 851).
- Measured on a filled farm (536 things, a PC), the act alone: a harvest 5.8 to 3.0 ms, an animal collected 7.0 to 3.7;
  after one placed or sold, the animals' look 3.6 to 0.7 and the signs 3.2 to 1.0. What went: every goal's progress
  counted at every harvest (`take_sure_find`), every animal's mind, every rust sign and star at every change.
- The phone benchmark's `harvest` scene harvests a whole day at once: its 117 to 130 ms is not a tap's.
- Still open from the list: 1 harvest and replant in one swipe, 3 orders start and send all, 4 repair all (looks first);
  2 the farmer hurrying and 7 a second building waiting its turn (the owner's call); 9 the first showcase opening.

## A deeper lawn, softer stone, 22 Dec (branch lawn-stone)
- Owner: "the easiest and biggest visual improvements", picked from a before/after of the showcase ("yes I like them").
- The lawn's colours in every season are deeper (data/seasons.json `lawn`; Ground3D.LAWN the same as Spring's): it was
  the brightest large thing on the farm, and white animals, palms and pale roofs faded into it.
- Fieldstone's joints (surface_patterns `style_k` 2: footings, plinths, walls, the castle, the clock tower) are a soft
  warm mortar, not near black, and its stones a little lighter.
- Not done: the lawn is still lighter on mid than on low (lit per pixel or per corner). To be looked at on a phone.

## A full bushel stall makes room, 22 Dec (branch stall-makes-room)
- Owner's pick A: full, it gives up the bushel it holds most of for one a recipe needs (`CraftingSystem._spare`,
  `_needs`): never what a recipe needs, never for a crop no recipe uses; the Farmers Market sells by the same rule
  (`has_room_for`). Test 850. The numbers from the audit's crafter are in the pull request.

## The economy audit after the castle, 22 Dec (branch audit-castle)
- The bot (tools/balance_sim.gd) builds a landmark: clears its ground, harvests it, asks the neighbours, answers its
  mail, fills orders, gives and builds; `landmark:` line says the days and the sources. Goals and builder pass again.
- Measured on four farms, no gems or ads: the castle stands 15 to 17 days after it is placed (level 30, day 46); 45 to
  51 of its materials come from asking the neighbours, 1 to 5 from orders, 7 from its harvest.
- The crafter bot grows what pays beside its recipe's crops. That showed a gap in the game: the 100-bushel stall filled
  with bushels no recipe wants and a player could not clear it (3 goods in 60 days). Fixed next, below.

## The pond's reflection is a kept picture, 22 Dec (branch pond-picture)
- Owner: "optimize the pond so that it looks even better but also is way cheaper"; before/after shown, "yes raise pr".
- It goes past step 1 below (drawn each frame while water is in view; `window_for` and the shader's `mirror_from` are
  gone): the camera never turns, so WaterMirror keeps one picture framed on the waters in view
  (`Objects3D.still_waters`), drawn again only when something changed or every 4 s; the shader finds its place by the
  world, not the screen. Duck Pond close up, mid, desktop: 897 draws to 464 (581 in a frame that draws it).
- Only what stands still is mirrored (WaterMirror.LAYER, `show_still`): signs and animals no longer show in it.
- Fix: a dabbling bird's ground shade tipped up with it, a dark streak over the pond (Animal3D._push_shade).
- Tests 844, 849, 418. Not done: a phone (the nightly benchmark's flagship will tell); puddles; swimmers have no
  reflection.

## Step 1 of the 22 Dec review: testers' builds, the phone test, the pond's mirror (branch step1-builds-bench-mirror)
- apk.yml: without the pack's looks (.scn) in the licensed repository the Play bundle is thrown away with a warning,
  and the testers' APKs still go out (they had been stuck on 17 Dec).
- The benchmark build skips OnlineGate (paused under it, two of three phones never built a farm); phone_bench.yml fails
  when a farm was never built (tools/bench_check.py). The gate tries again by itself every 6 s.
- WaterMirror draws only while still water (`Objects3D.still_waters`) is on screen, and only that part of the picture
  (`window_for`; shader `mirror_from`/`mirror_part`): 1,941 -> 901 draws in a showcase view without water, 3,294 ->
  2,950 for the whole farm. Test 844 holds the crop to the full mirror.
- An hour gone or rain starting (`plot_changed(-1)`): beds, crops and lawn a frame each (Farm3D `_update_whole_field`),
  the lawn only where its ground changed; the ads' buttons look once after a harvest, not once a tile (HudAds SOON).
- Next: the economy audit's `projects_open` (goals and builder styles, since the castle), then one wind, one landing.

## A Market card says why it can't be bought, 22 Dec (branch market-why)
- A tester: "after buying one thing from the Market, why can't I buy anything else?" While one building was being
  built (one build at a time, owner 4 Dec) every other card read "Not enough to buy" with a red price.
- `HudMarket.card_face` now gives the rule's own words (`Verdict.text`), "Builder busy" on the card, a red price only
  when short of it; `BuildTimers.busy_words` names the build and its time left. Test 848.

## The castle comes back, alone, 18 Dec (branch castle-v2)
- Owner, 17 Dec: the castle only (stages, materials, page, stage pop-up, royal decorations and royal animals); no
  titles, royal orders or Clock Tower; about two weeks. Merged from origin/landmarks; titles and royal orders
  removed (code, strings, tests); the Clock Tower is a plain decoration again (Brass Gears gone).
- Cost: 2, 3, 4, 5, 6, 8 of each of the three materials (84 in all, ~6 a day from the free sources), timers 30 min
  to a day (data/landmarks.json). The throne is sold once the castle is finished.
- Looks: the castle in look A (PrestigeModel CASTLE_*, `ModelKit.surface_own` keeps a surface's own pattern size
  through merging); royal decorations in the same stone (RoyalDecor `_castle_stone`, far fewer triangles); the
  royal animals wear the crimson outfit (tools/animal_art dress.py, the 9 Dec pick) on today's smooth bodies.
- Tests 789; landmarks 9 tests. Not done: close PR 129; the lion needs the licensed repo's files in CI builds.

## Night and snow fixes, 17 Dec (branch night-fixes)
- Owner's notes: the Duck Pond's top size had a golden duck fountain (crown_tower) and butterflies he did not ask
  for: both gone from data/building_models.json. Birds and butterflies (orbit3d `day_only`) are gone at night; the
  circling bird flies a wide loop and beats its wings with short glides (`glide`). In the snow, water stays water
  (data/weather.json snow `freeze` false) and snow rings it exactly as rain does (the `snowfall` global, water3d).
- Not found: a white glow round a birdbath at night in the snow (not seen in a summer-night render).

## The Dog House's real dogs, 17 Dec (branch dog-house, on motion-simple)
- Owner's pick A: the dogs found (Game.finds "dog") stand about the Dog House's yard as its animals
  (BuildingFill._show_dogs, item_of for dogs not in the catalog), the real dog files, a "dog" rig family, sizes in
  data/scale_guide.json `ids`. As many as fit (two to three in today's yard). The stand-in (BuildingStock._dog) is
  gone. Fix: a store without company no longer clears its yard's animals (_show_company). Test 312 updated.

## Simpler animal motion; straighter dog legs; the pig's sit fixed, 17 Dec (branch motion-simple)
- AnimalMotion keeps only what shows: lean (pitch, roll), head lag and look, tail, landing squash; the ears, a
  rested hind leg, the trot and a steadied head (worked out, never drawn) are gone. AnimalBehaviour: calmer,
  longer doings (idle 2.5-6 s, graze 5-11, look 1.8-3.5, walk up to 3-7) and fewer stops to turn (TURN_FREE 0.7,
  TURN_HOLD 2.0). Owner watched a before/after of the sheep pen: "looks great".
- Dogs: anatomy.dog_hind at a gentle angle (owner: "the dogs' legs are bent"); the five dog files re-exported. Not
  yet in the Dog House: it still draws its stand-in (BuildingStock._dog); sheet shown, A standing / B lying, no pick.
- The pig's sit lifts its front again (+SIT_TILT). Not done: the birds' peck pulls the body down (art tool rig).

## Home moments, staged; troughs B; gates; swim glide; painted lilies, 17 Dec (branch pond-plants, on duck-life)
- Design: claude/home-moments-staged-design-2026-12-17 (project). HomeEvents: staged lines (parade over the Duck
  Pond's bridge, lesson in and out of the kerb's two gates, a pig through the open-ended mud trough) bring their own
  animals, appear and disappear with a pop and a twinkle or ring; the Coop's chicks use its own (a hen's flap was
  tried and scrapped, 17 Dec).
  data/home_events.json (about one a minute and a half per home in view; at most 2 homes at once).
- PondPaths (bridge band, deck height, gates); the pond's own ducks keep off the bridge (walk_ok); the pond feature's
  `lane` makes the gates (PondModel `gates`). FarmParts.trough: every trough (yards, the placed one), `open_ends`.
- Animal3D: swimmers glide (no waddle on water), young ride high; the sit pose. AnimalBehaviour: tour_rests/
  tour_acts, pace, keep_facing, a tour's last walk not cut short. PondModel: reeds of painted leaves, the bank in
  the pads' paint, water lilies as real flowers on their pads (lily_flower): the Duck Pond within 10 draws.
- Tests 847 (chicks), 848 (each line through its gateways). Not done: the pond's
  reeds and other items in the new art (docs/OPEN_ITEMS.md, "Ponds in the new art").

## The pack's looks as decoration variants; yard parts never overlap, 16 Dec (branch pack-decor)
- Owner: keep all of ours and add the LowPoly_Farm_02 pack's looks beside them as new variants (claude/pack-decorations-
  list-2026-12-16). First 15: Stone Well, Pavilion, Porch Cottage, Dormer Farmhouse, four lanterns, Oak Barrel, Green
  Drum, five chairs and stools. Catalog `pack` + `fallback`, recipes in data/pack_looks.json, files made by
  tools/pack_import.tscn into art/licensed/ (git-ignored), drawn by DecorModel or, without the file, as the original
  (test 842). Market pictures drawn in tools/icon_art/places.py. docs/ASSETS.md "Licensed models".
- Pavilion, Porch Cottage and Dormer Farmhouse follow the Gazebo and Log Cabin, which are not in V1 (owner to decide).
- Test 843: a building's loose yard parts never stand on each other, the fence or its walls (owner: "why are items
  overlapping?"); the top sizes' lamp posts stood on the fence: `FarmParts.clear_of_fence` moves them in.
- Still to do by the owner: the private repo aniket-patra-1998/farm-game-licensed holds the .scn files; its deploy
  key goes in the secret LICENSED_ART_KEY. The pack licence's "no AI" term is the owner's to settle before release.
- Next: the water (anime-like quality, real reflections, beautiful at night); the owner's pick of the pack ideas.

## Smooth animals, cow and hen fixes, round ducks, the wild birds, 17 Dec (branch smooth-animals)
- Owner's picks (sheets of 17 Dec): every animal smooth and round with half the skin's triangles, "do not change
  the eyes"; the cow's dewlap gone (it read as a bent leg); hens' short broad beak growing out of the face; ducks
  with a bigger, rounder head on a shorter neck (eyes kept their size); songbirds a bit smaller.
- Art tool: build.lightest skins fine and cuts by quadric collapse (qem.c), the face drawn on the grid skin and
  carried over (face_of); coats blended across points (export._blend_coats). All animals re-exported (about a
  quarter fewer triangles in all, the skins half). Tool tests: turtle's shell as a share; the four-bone cut
  allows a handful of points.
- Wild birds (WildBird): the songbirds as plain meshes posed here (folded, wings up), never boned; birdhouse,
  birdbath, scarecrow and Perches use them, each with its old bird as the fallback. Files always in the app
  (assets.json `in_app`, make_level_packs). The 9 Dec songbirds closed the game on the owner's phone (boned birds
  inside decorations, kept by ModelStore; files in the extras pack): neither holds now. Test 845.
- Not done: the hummingbird and the circling/flock birds are still drawn as before. Must be seen on the
  owner's phone (a grown farm with a birdhouse) before merging.

## Anime water: one water, a mirror of the farm, 17 Dec (branch water-anime)
- Owner's request: water that is anime-like, with real reflections, lamps' light at night, the ground's rain
  rings plus ripples, one look for every water. Shown as sheets (today vs new: noon, night, rain, night rain);
  owner: "I like the water. It's good enough."
- Done: shaders/water3d.gdshader is the new water; WaterMirror (scripts/world3d/water_mirror.gd) on Farm3D;
  ModelKit.GROUND_LAYER (meadow, lawn, beds) left out of the mirror; yard3d hides from an eye below the ground;
  Quality `water_mirror` (off on low). docs/WATER.md "Mirror". Test 844 (water suite).
- Not done: puddles still drawn by the ground shader (move them onto the same look); a lamp in front of a pond
  lights only water right beside it; pond rims unchanged. Not seen on a phone: the mirror's cost there.

## The next size's frame only while upgrading, 16 Dec (branch plan-on-upgrade)
- Owner: the yellow frame of what a building's next size adds shows only when it is being upgraded. It is on while
  the building's upgrade card is on screen (a home's Grow page; the Barn has no frame) and off everywhere else
  (`Game.show_plan`, `Game.plan_shown`; test 841). Off, it is not drawn: fewer draws on a farm of growing homes.

## Animal homes, second batch, and a leaner base kit, 16 Dec (branch duck-pond-lodge)
- Designs and sources: project docs claude/duck-pond-design-2026-12-16, claude/animal-homes-redo-design-2026-12-16,
  claude/base-art-research-2026-12-16 (how the LowPoly_Farm_02 pack builds things: bevelled pieces, thin parts; the
  pack is a blueprint only, nothing of it is in this repo). Heights unchanged (owner 16 Dec).
- Duck Pond: a walled pond crossed by an arched footbridge (`BridgeKit.arched`), the duck house built like the pack's
  structure 16 (stilts, boarded house, tapered upper floor, porch with a spindle railing, ramp), at the top-left;
  thin picket fence, grass yard, no lamps, no pillars. Every other duck sleeps on its porch and goes in from the rain
  by the ramp; the rest on the bank (tests 839, 840).
- Beehive (a shelter over straw skeps, hive boxes), Gopher Garden, Dog House (bowls, a lookout at the top): grass
  yards in thin picket fences (test 389 checks the beehive's). The first batch of homes keeps its picked looks.
- The base kit, for every building: boxes softened (`ModelKit.styled`), timbers as bevelled `ModelKit.bar`s (ends
  left off where never seen), slimmer roof trim, posts, pickets and boards, `TimberKit.balustrade`; rafter ends and
  ground specks removed. Barn walls (`"walls": "planks"`) take wide planks in their own tones, painted in one draw.
- Goods (eggs, cans...) are unchanged (owner: keep them as they are).
- Next: the Barn, grand and unique, with the same recipe and the pack's parts as blueprints. Later: the haze (mid tier at full scale).

## Fences stay in hand; refused spots say whose they are, 16 Dec (branch fence-placing)
- A tester could not lay a fence in front of the Barn (its 4x4 plot is mostly open-looking grass) and had to go
  back to the Market after every line. Lines and rings now stay in hand like a single decoration (`_lay`,
  `keeps_placing`); a refused spot says why live on the bar (`Placement.why_not`, BuildingSystem's words) and the
  owner's whole plot is ringed (`blockers`, `OverlayArt.draw_owner_ground`, `BuildingSystem.holder_in`). Test 838.
- Still open: buildings whose plot is mostly bare grass (Barn, Bakery, Winery, Spa, Feed Mill, Beehive, Garden
  Shed) need visible ground of their own; that comes with their redesign.

## Animal homes in the new style; flower heads, 16 Dec (branch homes-new-style)
- Eight homes rebuilt from the LowPoly_Farm_02 shapes (blueprints only: the pack stays out of this repo; the
  owner has its FBX, the colour texture still to come for its props). Classes barn/house/hut (scale bible),
  `TimberKit` (scripts/world3d/timber_kit.gd), trough rule, produce stalls, no towers, crown at the top size.
- Doors open in sun, shut at night and once all are in from rain; one "z z z" a home at its door (it was hidden
  behind the wall: SLEEP_OUT). Heads at windows off (PEEKING). Flowers on things: `PaintedBloom.add_head`.
- Cost: stable size 4 12.8k → 7.7k triangles; phone view 299k (target 300k). Tests 835-837, 834 extended.
- Not done: the pack's props in yards (needs color_1024x1024.jpg), the other buildings in this style (next),
  checking rain shelter in motion (animals walk in from rain 0.5 up; a midday shower is under it).

## A leaner start, 13 Dec (branch lean-start); plain words (#144, branch clear-words)
- The vehicle, baby and royal builders load by path on first use (scripts/world3d/builders.gd, `Builders`);
  the Market (hud.gd STALL_SCRIPT) and the benchmark (StartMarks.BENCHMARK) too. Measured on PC: 2796 KB
  of scripts compiled before the first frame, now 2563 KB (271 → 266 classes). The building, decor and tree
  builders stay: the farm builds its yards and sites with them for the first frame.
- Naming view classes in the Game autoload costs nothing extra (they are reached anyway): left as it is.
- Next for the start: a loading screen that moves while scripts compile (item 2); read the nightly A05s run.
- #144: words a player reads say it plainly; tools/strings_lint.py fails on code-words ('(s)', 'x%d', 'round').

## The review of #140 answered, 13 Dec (branch review-140)
- A decoration's painted flowers are gathered (PaintedBloom.begin/add/end): one part a picture, turned to the eye
  in painted3d (`feet_in_mesh`), so a turned bed or pot keeps its flowers; families come from the catalog.
- A fence is painted by FarmParts.paint_of wherever it stands (placed, a yard's, a gate): one colour.
- ModelKit.styled sets and restores the build switches; a box is softened only where the cut shows (SOFT_SHOWN).
- The lawn's wildflower is back in Ground3D as it was; Tufts is the grass alone.
- Tests 805-811 (tests/suites/decor_test.gd); tests/shots.gd takes decor_close (the fountain, gazebo, sundial).

## Decorations: held colours, the lawn's grass, painted flowers, a running fountain, 13 Dec (branch decor-rebuild)
- Owner: decorations looked pale and smooth, with blob grass and still water. Every decoration is built with
  ModelKit.held (DecorPaint.held: whites to cream, light colours and greys capped, since a merged part's colour
  renders lighter than painted) and `soften` (box edges cut; not run pieces, not the stone arch: DecorModel.SHARP).
- Mailbox, farm stand, gazebo (lantern: a light pool) and sundial rebuilt from the new kit tools.
- Grass on decorations is the lawn's tufts (Tufts.grass: grass_tuft3d `feet_in_mesh`); Dressing has no tufts now
  (the ground's edge tufts are there) and its flowers are as they were. Flowers in beds, pots, the urn, the bunch
  and the arbor are PaintedBloom.in_model (kept models save the card's material by name: ModelKit.saved_as/live).
- Fountain: DecorMotion.falls (a sheet over the bowl's lip) and .landing (rings): shaders/falls3d.
- The contact sheet lights as the farm does (Farm3D.SUN_FULL, TONEMAP_WHITE). Not done: statues, stone pillar
  and wall still pale; the mailbox may be big; not seen on a phone or in motion.

## Progress prices to match the quicker income, 12 Dec (branch market-prices)
- The owner's pick 1 for the Market target (something worth 1 to 3 visits of income on 70% of days; it missed at
  63-67% after the shorter timers doubled income per visit): every building, home, animal, tree and vehicle that
  unlocks at level 5 or later costs 1.6 times FarmVille's price, and so does land from level 5 (building sizes
  follow their building's price). Decorations, seeds and materials are as they were; levels 1 to 4 are untouched,
  so the first hour is as it was. docs/V1.md "Timers" row.
- Local audit (45 days, 3 visits, seeds 1 and 2, all five styles and the first hour): every target met.

## Level 20 back to about ten days; the crafter bot's withering rule, 12 Dec (branch audit-fix)
- The owner kept the audit's target (level 20 in at least 10 days): levels 1 to 10 keep FarmVille's table; from
  level 11 each level needs more, twice FarmVille's by level 20 and after (data/balance.json). Test 22's range
  moved with it. Local audit sims (45 days, seeds 1 and 2): level 20 on day 10 to 12 in every style.
- The crafter bot judged a crop by "twice its growing time" as how long it waits ripe; with the shorter timers
  that ruled out every crop, so it never crafted (payback inf). It now asks the crop's own ripe window.
- Open: the Market target (something worth 1 to 3 visits of income on 70% of days) misses on some seeds (63 to
  67%): income per visit is about twice what it was. A call for the owner (raise progress prices, or trim
  harvest pay on the shortened crops, or move the target).

## Levels a little steeper after the shorter timers, 12 Dec (branch trim-pay)
- The owner: trim the faster pace a little. Levels 1 to 10 keep FarmVille's table (the first sessions stay
  quick); from level 11 each level needs a little more, a quarter more by level 20 and after (data/balance.json
  `level_xp`, `xp_per_level_after_table`, `xp_growth_after_table`). Coins per harvest are as they were: a trim of
  them barely moved the coins a farm spends (goal rewards carry most of it).
- Balance sim (14 days, 3 visits, goals, seed 1): level 20 on day 7 (6 with the shorter timers, 11 before them);
  all six targets met. The sim's bot finishes a day's small goal job before a big one fills every free plot.

## Shorter timers, 12 Dec (branch shorter-timers)
- The owner's pick B after a tester's note ("4-5 or 6 hours; new players see how long it takes and don't come
  back"): every crop grows in a quarter of FarmVille's time, snapped to a ladder (5, 10, 15, 30, 45 min, 1, 1.5, 2,
  3, 4, 6, 8, 12, 16, 24 h), capped at 4 h to level 10, 12 h to 20, 24 h after; animals, trees and harvest
  buildings take a sixth (animals 4 to 12 h, trees 8 to 12 h). FarmVille's own time stays beside each as
  `farmville_seconds`; docs/V1.md "Timers" marks it as our own touch.
- What goes by FarmVille's time still: how long a ripe crop waits before it withers (CropDef.ripe_window), how
  long a meal lasts (FeedSystem.meal_span: a fed animal stays fed through the collects inside it), and old v2
  saves' star tables. Daily jobs: things are counted at most once a visit (goals.daily_visits 3), a day's planting
  job asks no more plots than the farm has (GoalJobs.field_plots).
- Balance sim (14 days, 3 visits, goals, seed 1): all six targets met; level 20 on day 6 (was 11); coins spent
  1.18M (was 0.50M); feeders x1.17 of the plain price, never-feeders x0.85. Payouts are as they were: a trim of
  coins and XP per harvest is the owner's call.
Newest first. Do not read this file whole: `grep -n "^## A softer sun, deeper shade, no white glaze, 12 Dec (branch softer-light)
- The owner picked the lighting sample: the shared light (shaders/finish.gdshaderinc) has a softer, less yellow
  sun (FINISH_SUN), deeper shade (FINISH_AMBIENT), a faint sun-side edge (FINISH_EDGE: it was a white glaze on
  every curve), and painted whites held off white (HELD_WHITE, PALE_FROM, PALE_TO). It touches everything drawn
  with the shared finish: buildings, decorations, animals, trees, vehicles.
- Not seen: a phone; night and weather by eye.

## The owner's four picks of 12 Dec (branch picks-12dec)
- Trees (pick C, stronger): a tree's leaves follow its crop, duller and cooler while its fruit grows, richer and warm
  in the sun as it comes ripe (crown3d.gdshader GROWING_*/RIPE_*; the crowns take the timed materials the fruit
  already had: Objects3D.CLOCKED_SHADERS). A tree that says nothing (scenery, yards) is ripe.
- Ground (pick B): a ragged ring of trampled, darker earth where a thing meets the grass (the shade map's falloff;
  ground3d.gdshaderinc and ground_bake.gdshader CONTACT, CONTACT_TINT); decorations shade their tile more (0.45).
- Timers (pick A): a wooden clock icon (tools/make_ui_icons.py `clock`), shown before a "Ready in" line in the
  tap bubble; the orders' and the Pass's clocks take the same picture.
- Seeds (pick 3): a plot just sown shows tiny sprouts at once (PaintedCrops.SEEDLING, painted by
  tools/paint_plants.py), not bare soil until a fifth of its time.
- Not seen: a phone; the bubble's clock by eye.
Newest first. Do not read this file whole: `grep -n "^## The vehicles rebuilt from their silhouettes, 12 Dec (branch vehicle-pilot)
- The owner: the vehicles were toys, blocks, all one shape, with a white glaze. Each is now its own machine drawn
  from a side silhouette he approved (ModelKit.extrude: an outline pushed out with rounded edges, narrowing to a
  nose; ModelKit.lathe: tyres with bulging sides, hubs, lamps; ModelKit.soft_box, curve, arc): the Tractor, the
  Harvester (spout over the cab, pickup drum), the Seeder (open tractor, canopy, drill with a seed box), the
  Combine (tall body, cab high, header with a reel and an auger). Framed cab glass, mirrors, lamps, louvres, two
  tones, tail lights. Drawn in sheet units (VehicleModel.UNIT, SIZE each) and standing over their tile at their
  own size (no SpaceFit on the farm; test 310 leaves vehicles out, as trees). Footprints unchanged.
- The glaze: the shared light's sun-side edge and brushy patches. A shader may now turn both down
  (finish.gdshaderinc FINISH_RIM, FINISH_PATCHES; paint3d `edge_rim`, `patches`); ModelKit.machine is the
  vehicles' paint, kept out of the shared coat (is_coatable).
- Not seen: a phone; the Garage's inside (its tests pass); smoke and dirt are not added.

## Grass as thin blades, 12 Dec (branch finer-tufts)
- The owner (and a tester): the tufts along plots and buildings looked like big pale lumps. Now each tuft is a
  bunch of thin pointed blades (tools/make_grass_art.py; the grain picture is unchanged), each drawn at its own
  size (the shader dropped the instance's scale before, so all were one size), most small and now and then a
  bigger one (`TUFT_LEAST..TUFT_MOST`, `TUFT_SKEW`), laid anywhere along an edge with some left out
  (`EDGE_TUFT_GAPS`), not in an even row. Test 799 counts half an edge's tufts as thick.
- Not seen: a phone (low quality draws 40% of them).

## " docs/NEXT.md`, then read the section for the area you
touch. Ending a session, add a section at the top, ten lines at most: what exists now and where, the test
numbers, what is not done. When this file passes about 300 lines, move its oldest sections, word for word, to
the top of docs/NEXT_ARCHIVE.md (the hourly loops' logs and everything before 26 Nov are already there).

## Landmarks: the Clock Tower is the second, castle walls join, 12 Dec (branch landmarks; replaces PR 113)
- This branch is `castle-complete` (PR 113) with main and the buildings' shared parts (PR 127) merged in, and
  the trees, buildings and animals exported again.
- **Clock Tower** (the owner's picks, 12 Dec): a landmark in data/landmarks.json with its own material, Brass
  Gears (catalog, picture, model), seven stages (`LANDMARK_CLOCK_0`..`6`) drawn by `PrestigeModel._clock_tower`
  from `stage`: footing and scaffold, base and door, the shaft, the clock's room and belfry, the faces, the roof
  and spire, and a grander last stage (parapet, stone lantern, taller spire, gold edges, pennants). Its shaft is
  real bricks (`RoyalDecor._masonry` with a tone and a course), its dressings sandstone, its roof slate: the
  owner found the painted bricks flat, the white parts bad and the blue roof odd. Its site costs 30,000 coins
  (it was a 150,000 decoration); one from before landmarks is a finished one. Test 803.
- **Not done for the Clock Tower:** its stages give nothing yet (`unlocks` are empty): its own set, a town
  square's pieces, has to be drawn and picked first. No title, royal-order equivalent or sale gates of its own.
- **Castle walls join** (`castle_wall`, `castle_wall_tower`: shape `wall`, style `royal` / `royal_tower`, drawn by
  `RoyalDecor.wall_piece` through `LinkModels`): a run is one wall, the round tower stands where it turns or ends
  with the walls running into it. The Royal Topiary wears the farm's leaf clumps.
- **Balance, unsolved:** the castle needs 390 materials and the Clock Tower 306, against 5 to 7 a day from the
  free sources on paper: months each. `tools/balance_sim.gd` still does not know landmarks. The numbers are first
  figures for the owner to set.
- Still open from PR 113: the title is not shown to neighbours; the lion's licensed file in phone builds is
  unconfirmed. The castle's stone, windows and moat wait for the shared palette and parts.

## The castle finished end to end; the animals' new look (10 Dec, branch castle-complete on animal-looks)
- Royal decorations (owner's pick): catalog family `royal`, drawn by scripts/world3d/royal_decor.gd through DecorModel,
  stickers in tools/icon_art/royal.py. data/landmarks.json `sale` (stage each is sold from), `earned` (never sold).
- Material sources (LandmarkSystem `wanted`, `order_part`, `ask`; AdOffers MATERIAL): orders 2 a day, neighbours'
  ask 3, an ad 2 (ads.material_per_day), goal project `castle` 30 in all, Farm Pass patterns. Tests 791-793.
- Finished castle: crown star (DecorModel._crown_star), titles (hub card, tap changes), a royal order a day
  (orders.json legendary + `royal`; gift roll `royal_order_gift`: the throne).
- Animals (tools/animal_art/animal_art/anatomy.py): joints, muscles, locks, faces; only adult horses' phone mesh finer.
- Not done: a simulator run of landmark numbers (tools/balance_sim.gd knows no landmarks; paper pace 8-11 weeks);
  the title is not shown to neighbours; the wall does not join in runs as one piece; the lion's licensed file in builds.

## Landmarks: the system, step 1 (9 Dec, branch castle-looks; design: claude/landmarks-system-design.md)
- `Game.landmarks` (LandmarkSystem, data/landmarks.json): the Stone Castle is bought as its site (50,000 coins) and
  built through stages 1-6. On its object: `stage`, `given`, `build_end`, `harvested`; none of them: a finished
  castle from before landmarks. Give materials (`give`, `give_all`, `fill_with_gems`), `build` (its own masons, not
  the farm's builder), `finish_now`; each stage built pays its reward, gives its unlocks that exist (RewardRules
  source `landmark`) and tells one box. `harvest` once a day, a material by chance. One a farm, never sold.
- Materials: Cut Stone, Oak Beams (shared), Royal Banners (the castle's): catalog, icons, models; held in Game.parts.
- Looks: DecorModel draws the castle at its object's stage (PrestigeModel.stage); Objects3D's key carries it; a
  landmark with a harvest or a stage to begin wears the ready sign. Tests: landmarks 784-786.
- Its page: a tap on a landmark opens LandmarkPage (stage rail, the next stage and what it gives, three material
  rows with Give, the daily harvest, then Give all / Build with its time / Finish now). A stage's reward is a thing
  of its theme set only (owner: animals and decorations, never coins; premium pieces are never given); the Lion
  Statue is stage 6's. A stage has its own timer: nothing on the farm works on it or waits for it.
- Royal animals are in (limited.py rows with dress="royal", crimson; babies wear it: royal foal, royal piglet):
  chicken, pig, goat are stage 2, 4, 5's gifts and never sold; the Royal Horse is 90 gems, on sale from stage 3
  (`sale` in data/landmarks.json, `LandmarkSystem.sale_gate`, asked by BuildingSystem.can_buy). The Lion Statue is
  a catalog decoration, stage 6's gift. Their Market stickers are their plain kind's (no crown drawn).
- Not done: the royal decorations (redo in the game's style, show first); the other sources of materials (orders,
  neighbours, ads, goals, Farm Pass); the crown star, title and royal orders; the balance run; the castle's Market
  picture is still the old sticker.

## Castle looks and the royal set (9 Dec, branch castle-looks; owner's decisions: claude/landmarks-decisions.md)
- Castle stages 0-6 approved (PrestigeModel.stage; the game still draws STAGE_NOW 5). Royal outfit: crimson picked;
  parked in tools/animal_art (limited.ROYAL), not exported yet.
- Lion Statue: a bought model (CGTrader, royalty free, no re-uploading), so its file is NOT in git: art/licensed/
  (ignored), made by tools/make_statue.py; `DecorModel._carved_statue` ("lion_statue") draws it on the animal
  statues' plinth, an empty plinth where the file is missing. docs/ASSETS.md, "Licensed models". Not in the catalog.
- Not done: the other royal decorations (a first concept was rejected: thin, brown, too much gold; redo each from
  the game's nearest existing decoration and judge beside the existing set); the Royal Guard Statue is dropped;
  how builds get licensed files; the Landmarks system (claude/landmarks-system-design.md), its page, the theme set.
- A lion made in the animal tool (dog.LIONS, parked) was rejected by the owner; it stays unused.
- A trap found: a change to any code-built look changes ArtVersion's "built", so every item picture is stale and
  is drawn again while the tests and the session probe run (test world3d 315 and perf targets then miss, a different
  scene each run). Bake them first: `xvfb-run godot --rendering-method gl_compatibility --path . res://tools/bake_icons.tscn`.

## The next land on the farm's edge, 12 Dec (branch expand-border)
- The owner's pick B (of three sample sheets): FarmVille 3's dashed border. The land the next step adds (the strip
  along the two front sides: the farm grows down and right) is dashed on the grass (`FarmGrid.next_land_outline`,
  `OverlayArt.draw_dashed_outline`); a tap there opens the Market's land card (`panel_requested("land")` ->
  `FarmHud.show_land`). A paper pill at its front corner (`HudExpandTag`) says it in pictures: the new `land` icon
  (tools/make_ui_icons.py, UiIcon), the size, then coins, gems when short of coins, the level's star greyed below
  the level, a lock for any other need. Away while placing, on the showcase, with a panel open, off screen, or
  at full size. Test 804.
- Not seen: a phone; how it reads on a farm at 20x20 and up (the corner moves further from the middle).

## Buildings from shared parts, 11 Dec (branch building-depth)
- The owner's finding: the same part was drawn in several places at different sizes (a yard's fence 0.26 tall,
  the laid fence 0.36; hay bales drawn three ways), which cost the farm its charm. Now `FarmParts`
  (scripts/world3d/farm_parts.gd) holds the fence's post and arm, which `LinkModels` draws its fences through and
  every yard uses (`fence_run`), and `FarmParts.decor` stands the placed decoration itself in a yard: the hay
  bale and the lamp post. The rule is in CLAUDE.md; test 803 holds it.
- Drawn in batches: a building's model keeps its yard's parts under one node (`FarmParts.YARD`, there for its
  pictures); on the farm `Objects3D._stand_yard` takes that node out and stands each part
  (`BuildingModel.yard_parts`) in the DecorLayer, so every fence span on the farm is one batch and a yard's hay
  bale is drawn with the placed ones. A yard's parts are none of a building's draws (`AssetRegistry.draws`):
  the nine homes that stood at 12 to 15 draws with the parts in them are back within their 10. Not done: the
  parts do not bounce or drop in with their building (they stand still), and the saving has not been measured.
- The shared look (data/building_models.json `look`): a walk-in building's walls are at least `walls_least` and
  its gable or gambrel no steeper than `pitch_most` (hutches and A-frames, under `walls_small`, are left); a
  pale-walled building with no `trim` of its own takes its roof's colour for its frame (it read as a blank box).
- The cow shed is rebuilt at larger proportions (the owner's pick: "this is what I want"); the bakery has timber
  trim, shutters, a lower roof and an awning on posts; a wing has corner boards and a frieze; a door's worn patch
  is a stone step and laid stones (`BuildingDress.ground`); earth is banked at a footing and the lawn shows bare
  soil under a building (`ground3d.gdshaderinc` `soil`: not yet seen to show on the baked farm lawn).
- Still drawn by buildings themselves, to move into `FarmParts` next: barrels, benches, troughs, crates, flower
  boxes, signs, doors and windows (three window builders: body, wing, tower). The other buildings' own numbers
  (plot share, level steps, towers) are not yet gone through one by one. The placed hay bale (0.6 tall) and lamp
  post (1.4 tall) are large in a 2x2 yard: the owner has seen them on the cow shed and kept the sizes.
## Wear's grace ends at the player's midnight, 12 Dec
- `WearSystem._grace_end` turned a local day number back into a time as UTC days: in India a farm's first-weeks
  grace ended 5.5 hours late, and test 587 failed between local midnight and 05:30. It takes the clock's offset off.

## Review Minors for #122 and #124, 11 Dec (on #125)
- Breeding cards: `HudBreeding._coat_material` makes one material a look and reads the stickers' body colours
  once; `CoatLook.rgb` is the one colour-to-numbers helper; `CoatLook.colour` warns on a colour the library
  lacks. Test 801 also ties each `sticker` colour to its drawing (art/icons/items/<kind>.svg) and each line's
  colours to the library. tests/shots.gd takes `showcase_breeding.png`.
- Orchards: a kind of one tree never stands alone in a row (it joins the row before it), as the last tree of a
  kind never did. Test 797.
- Test 802: crown3d's LEAST_CARDS equals Farm3D.LEAST_LEAF_CARDS; ModelKit.bake keeps each mesh's own margin, by
  a part's widest axis. The quality loop puts back no choice where the player had none.

## Review fixes for #123 (ground), 11 Dec
- `Ground3D.update_tiles` works a tile's tufts out again only when what its grass meets changes (`_ground_key`:
  dug, a building or tree placed or gone) or its wear moved (`worn`, from the shade being painted again); a crop
  sown, growing, watered or harvested works out nothing. The neighbour walk is one helper (`_sides`), and the
  update is timed (PerfReadout `ground_tiles`). CI's showcase harvest frame had grown to 63-92 ms with the
  five-tile recompute on every plot change.
- Quality `ground_grain` (off on low): the grain is one texture read a pixel on the largest surface on screen.
- `Quality.use(level)`: a level in use without keeping it as the player's choice (tests 798, 800, the quality loop).
- session_probe reads the scripts before it retries a scene (a second harvest doubled the reading).
- The old tuft material is gone (the flowers load their shader themselves); docs/V1.md marks the tufts as ours.
- Test 799: a building placed thickens the grass at its foot; public `tile_tuft_count`.

## Breeding cards wear their coats, 11 Dec (PR #124, replaces #121)
- Each card's sticker is repainted in its coat where it draws its kind's own body colour (`sticker` per line in
  data/breeding.json; shaders/coat_sticker.gdshader); a patterned coat has patches of its mark's colour. Seen on all
  twelve kinds in plain, white, black, sky, gold and a pinto pattern, and on the horse page.
- A plain animal's card uses its line's plain coat (HudBreeding._look, BreedingSystem.look): a plain horse is
  chestnut, a plain pig pink, a boar brown (all were called "White" with a white badge). Test 801. Plain young (a
  foal, chick or piglet with no coat) still fall back to "White"; breeding never makes one.

## Ground: grain and soft tufts, 11 Dec (branch ground-trial, on fluffy-trees)
- The lawn read as glass: one flat painting at 24 texels a tile, nothing standing on it. Now a tiling grain of
  blade marks lies over the painting (`ground3d.gdshaderinc` `grain`), and the tufts are back (`SHOW_TUFTS`) as
  soft cut-out cards (`shaders/grass_tuft3d.gdshader`) the colour of the painted grass under them: few on the
  open lawn (`OPEN_TUFTS`), thick along plots, paths, fences and buildings and round trees (`EDGE_TUFTS`,
  `TREE_TUFTS`), over a plot's edge a little (`EDGE_TUFT_OVER`).
- Not done: plots joined into fields (tried, set aside by the owner), trails where things walk, the low phone's
  cost, the seasons seen through (the tufts read the painting, so they should follow).
- Brought up to main (11 Dec, evening): Quality `grass_tufts` (low 0.4, else 1) folds a share of the tufts in
  grass_tuft3d.gdshader; tests 799 (thick along a building's foot and a plot's edge, few on the open lawn, none on a
  plot) and 800 (the setting). Owner saw the before and after sheet and said yes.
- `update_tiles` works out a changed tile's neighbours too (edge tufts hang on them) and lays the batch again only
  when some tile's tufts changed; the tuft card is made once. Before, every plot change (each frame of a harvest or
  rain) laid every tuft again: about 1 ms of scripts in CI's later showcase scenes (and on main, hidden tufts too).

## Review fixes for #120, 11 Dec
- crown3d: a clump folded away by `leaf_cards` skips the wind's work; the smallest share is one named number
  (Farm3D.LEAST_LEAF_CARDS, crown3d's LEAST_CARDS).
- `ModelKit.bake` carries cull margins in their own accumulator (by shadow), from a part's largest scale axis.
- `BuildingFill.grid_places` (garden beds) apart from `row_places` (orchards); an orchard row ends early for the
  next kind only with ROW_LEAST (2) trees in it, so a lone tree shares a row instead of standing as a gap.
- Tests 796 (the crown's most common clump colour), 797, 798 (sets Quality._level, keeps no player choice);
  the quality loop in world3d_test puts the player's kept choice back.
- Open: the leaf_cards levels (low 0.55, mid 0.8) wait for the real-phone run on 12 Dec; the sheet at low, mid and
  high was sent to the owner on 11 Dec.

## Review fixes for #118 (trees), 11 Dec
- Quality `leaf_cards` (low 0.55, mid 0.8, high and ultra 1): the share of leaf clumps drawn; each kept one is a
  little wider (the fourth root of the share). In crown3d.gdshader, so the exported trees need no second set.
- `LeafClumps.light` is the one light rule (crowns, fruit tufts, fronds, hedges, bushes); `LeafClumps.card` the one
  card writer (`_sprayed`, `_tufts`); TreeModel's copies of its constants are gone. `ModelKit.bake` keeps a part's
  cull margin (a leaf batch's `widest`), so baked hedges, arches and bushes are not cut from view early. A margin,
  not a bigger box: SpaceFit measures the shape, so nothing on the farm changed size.
- Orchards: `BuildingFill.row_places` starts each kind on a row of its own while the rest still fit.
- Gone: `TreeModel._limb`, `_swell`'s unused parameter, `trunk_r` on leafy forms (only palms and bananas read it).
  Loose numbers named (tree_model, decor_model, crown3d and frond3d shaders).
- Tests 651 (now counts the puffs' clumps), 795 to 798. Trees re-exported (same shapes; tufts now one indexed mesh).
- Not done: the leaf edges' mipmap thinning (a fix changes the look at playing zoom: needs a picture first);
  `build_at`'s long list of arguments.

## Trees: the fluffy look, 11 Dec (branch fluffy-trees)
- The owner picked a trial look (the art-base rework, project doc claude/art-base-research-2026-12-11.md): every
  leafy tree is now a stout flared trunk (`TreeModel._trunk`, no forks) under a round crown of one big mass and
  five puffs, covered in cut-out clumps of leaves (`_sprayed`, `_clump`; `art/textures/leaf_clump.png` from
  `tools/make_leaf_clump.py`). The shader turns each card to the eye, so a tree turned or planted in an
  orchard looks the same. `LeafClumps` lays the same clumps over hedges, clipped bushes and scenery pines.
- Palms and bananas: broad blunt leaflets (no spikes or white ribs), three painted tones a frond
  (`_frond_tone`), a browner, stouter trunk.
- `shaders/crown3d.gdshader` makes three tones from a clump's leaf colour (vertex colour) and how lit it is
  (its alpha): warm pale sun, middle, cool shade, the lines between them following the leaves.
- Fruit sits in the leaves: each gets a tuft over part of it (`_tufts`); each a little plainer (4 rings, not 5).
- Orchards, as FarmVille's (the owner's picture of one, 11 Dec): every tree shows, in straight rows running up
  the field with each kind together (most of a kind first, at the front), all one size, unturned and close, so
  a row's crowns run together in one band on tall bare trunks and the row behind shows over it
  (`BuildingFill._show_plants`: `ORCHARD_ROW_LONG`, `TREE_FILL`). An orchard's tree is the farm's own tree
  (same crown and tones; a little sparser only when an orchard holds many kinds), only taller (`build_at`'s `stand_tall`).
- Kinds keep their shapes (umbrella, teardrop, columnar, spreading: `_swell`); a crown's own lobes are gone.
- The far look is the crown's own shader and tones on plain round shapes (`_far_ball`, `_far_leaf`), so a tree
  keeps its colour zoomed out. A willow's falls are long hanging clumps (`HANGS`, crown3d's `hang_shape`).
  Snow caps a crown's top clumps on their upper leaves (`snow_from`, `snow_leaf`). Ivy and potted leaves are
  clumps too.
- Tests: trees and world3d suites pass (504 reworded).
- Wind (the owner's pick, 11 Dec): the crown barely leans (`lean`); each clump trembles in place on its own beat,
  more as a breath of wind crosses the crown (`flutter`); trunk and fruit stand still.
- Not done: the phone cost of the cut-outs (measure on the low phone), the royal
  topiary (on the castle branch).
## Review fixes for #116, 10 Dec
- Wear: one `_track(uid)` serves `settle` and a change in place, and one `object_changed` handler does both jobs.
- `UiKit.scroll_parent(node)` (the walk to the nearest ScrollContainer, used by the crafting sheet and tests).
- The crafting sheet forgets which pick it scrolled to once the sheet is hidden: the same craft picked after a
  reopen is scrolled to again (test 789). New `TestSuite._until(ready)` replaces fixed frame waits (test 668).
- Perf checked the same day: the probe met every target; the phones match 7 and 9 Dec. On the mid and low phones
  the bench never sees a farm "built" (each phase runs to its 90 s limit), so their load time goes unmeasured.
## Tester fixes, 10 Dec
- The Barn's Expand never answered: `can_expand` asked only homes (kind "building"), and the Barn is kind "barn".
  `BuildingSystem.grows_by_size` (homes and storing buildings) now decides, for the verdict and the upgrade alike.
- The Quests pop-up's rows sit in a scroll area sized to the room below the doors (the Story tab ran off screen).
- Tests 792 (the Barn grows to the Big Barn) and 793 (the pop-up ends on screen and scrolls).
## Songbirds (#106) taken back out (9 Dec)
- The owner's phone closed seconds after opening from #106 on (test builds 1-4 bisected it: #3 opens, #4 closes);
  fresh installs and Firebase phones ran fine, so it needs a phone with earlier versions' packs and save. #106 is
  reverted whole; the songbirds come back once the cause is found (branch songbirds, pack reshuffle and the
  boned birds in the scarecrow, birdhouse and birdbath are the suspects).
## Asking before gems, stopping a craft, Are you sure before a sale (9 Dec, branch gem-confirm-craft-cancel)
- docs/QOL.md is the design. `GemAsk` (scripts/ui/gem_ask.gd): every gem spend takes a second tap (Confirm, the
  gem meter showing what would be left via `Game.gem_ask`); Settings, Farm "Ask before spending gems" (on; off,
  spends of gems.ask_always_from and up still ask). Every UiKit.priced button goes through GemAsk.on_press
  (test 787 checks the source); fathers, goal swaps, Unwither for gems and the Market's gem buildings too.
- `CraftingSystem.stop_craft`: a running craft stops with every ingredient back; restart credits keep starts
  counted once. The crafting panel: tap a slot (or a one-tap start picks it) for Stop under the slots.
- `SellCheck` (scripts/hud/sell_check.gd) + `BuildingSystem.sell_asks`: a plain "Are you sure?" box (owner, 9 Dec:
  no lists of what is lost) before selling gems/limited/prize/built/upgraded/full/crafting/dear things.
  Tests 784-789. Not seen on a phone yet.

## One bird for the whole farm: songbirds on the animal template (9 Dec, branch songbirds; owner's pick)
- tools/animal_art, families/bird.py: `_S` rows on the chickens' and ducks' template (sparrow, robin, bluebird,
  cardinal, goldfinch, blackbird, hummingbird); new there: tail "song", `cap`, `mask`, `crest`, `beak_long`,
  `beak_thin`, a throat for "breast". Registry family "songbird"; models in art/models/animals, data/assets.json.
- `WildBird` (scripts/world3d): `make(kind, long)`, `any(rng, long)`, `open(share)` beats the file's `wing_flap`.
- Used by Perches (the block bird is gone), Hummingbird (its own model is gone), and DecorModel.songbird: the
  scarecrow's crow, the birdhouse's sitter, the birdbath's two.
- Not done: the birds circling the birdhouse and the goat tower (`DecorMotion.bird`) are baked paint moved by
  a shader, so a boned model cannot go there as it is; the flock high overhead stays silhouettes (by choice).
- Seen in a picture at noon; suites world3d, decorating, weather pass.

## Breeding has its own page (9 Dec, branch breeding-page; owner: "a new depth... I want it spot on")
- `hud.breeding.open(uid)` (HudBreeding): a full BookPanel page. Pairs as chips, the book's chip at the row's end; a
  free pair is one phone screen: father ♥ mother cards (Change), "Likely <young>" in words ("3 in 4", "New!"), then
  potions and Breed in one row. Change shows the parents as cards, away ones greyed ("back in 1d"), fathers for sale.
- The birth: the young on rays, its coat, new or known, breeder XP on a bar. The book: level, coats found on a bar,
  rows only for plain and patterns open or found, the rest as chips. Changes of view fade over.
- The sheet's Breed tab is the page's door. A home whose young has come wears the ready sign (`born`, Objects3D);
  a tap on it opens the page at that pair, once a young (`greet`).
- Rules: `collect` clears the stall only once the young has landed; `start` saves at once. Nothing else changed.
- Tests: breeding 754/768, hud 775 (every breeding page, every shape); the probe's panels scene opens the page and
  its book. Not done: fathers for sale use the Market's pictures; a first-time introduction; a real phone's look.

## A tester's notes: side columns, crop times, scaffolding, the perching bird (9 Dec, branch tester-fixes)
- HUD: the doors (left) and the menu (right) are `VFlowContainer`s held between the meters and the bottom row;
  on a short screen they fold into a second column inward. On a 20:9 phone they ran over the wheelbarrow, the
  tools and each other. Look at the HUD with `UiTheme.pretend_screen`: a desktop window's sizes hide this.
- Market: a card of anything with `grow_seconds` says "Ready in 12h" (`HudMarket.grows_in`, CARD_GROWS).
- Scaffolding (`BuildingModel._scaffold`, owner: "more realistic", every building): two rows of steel poles on
  base plates, a tube a lift, a deck between, cross braces, a guard rail, a leant ladder; `SCAFFOLD_*`. All
  site models exported again. A new building is still a frame until built (not changed).
- Perching bird (`Perches._bird`): bigger (0.11), pale breast, eyes, cocked tail, legs, wings folded while it
  sits (`_fold`). Seen on a hedge, fence, scarecrow and hay bale.
- Suites hud, menus, world3d pass. Not done: breeding (next, design first).

## The Farm Pass page, redrawn (9 Dec, branch pass-page; owner: "professional, simple yet sophisticated")
- His pick: the design "Farm Pass redesign" (claude.ai/artifact/N6NnSzDkfQUDcoCq9vDUXv), re-laid for a phone's
  type (body is 26 units on a 16:9 phone, not the design's 15: three top cards did not fit). Plain paper, navy
  and gold, no scenery: the sky stage, hills and vine are gone; the season's name stands in the title.
- `PassPage`: two cards on top (tier on a medal, the bar to the next; Premium in one line with its price, or
  "Premium on"), the track with the grand prize pinned at its right, a foot (Claim all from two waiting, what
  becomes of unclaimed rewards or the bonus chest's bar after the last tier, Earn points to the quests).
- `PassTrack`: one rail of numbered dots, navy premium cards over it, white free ones under; to claim: gold
  edge and Claim; claimed: washed out under a tick; milestone: gold line and a star; one lock, by the lane's
  name; days left by the rail. `card()`, `dot()`, `band()` size them from the type. `claim_all()` adds numbers
  and parts; of two boxes its card names one (each was given). No rule changed (all FarmPass's).
- Look at it with `UiTheme.pretend_screen` (hud test 775's shapes): a desktop window's type is far smaller.
  Not done: the old `pass_hill*`, `pass_road`, `pass_bud`, `pass_heart` colours are still in data/ui_theme.json.

## Ads never hang on a silent consent step (7 Dec, branch consent-timeout)
- The emulator ad check on 6 Dec's build (run 47685943566): no more "Can't open" painted files; UMP says the EU form
  is required and available, then load_consent_form never answered at all (no form, no error), and ads waited
  for it for ever. Now `CONSENT_SECONDS` (20): past it, ads start only if consent is NOT_REQUIRED or OBTAINED
  (Google's rule for asking ads), else none; every path starts ads through `_go` (once). Whether the form itself
  shows needs the owner's AdMob app with a consent message (Privacy & messaging).

## Accelerated withering (7 Dec, branch weather-wither; owner: "that's the rule I want")
- A ripe crop (or open Single Bloom) caught in weather it can't take used to wither an hour after the weather came
  (`weather.spoil_grace_seconds`). Now it keeps `weather.spoil_share` (0.5) of the ripe time it had left
  (`WeatherEffects.hastened`): it withers faster, not at once. The families each weather hurts are unchanged
  (data/weather_effects.json). The showcase's tried weather still withers at once (owner, 27 Nov: to show it).
  seasons_test updated; docs/WEATHER.md.

## Launch polish: the lawn's pale bands, fresh store pictures, the ad check (6 Dec, branch launch-polish)
- The pale vertical bands in every still were the farm lawn's mown stripes: along the world diagonal, which is
  straight up and down on this camera, so they read as light columns. Now along the tile rows (diagonal on the
  screen, with the field rows), a little softer (`mow` 0.09 -> 0.06): ground_common.gdshaderinc.
- store/: the eight screenshots and the feature graphic taken again (docs/STORE.md) after the day's looks.
- **Painted crops and flowers were missing from the Play build.** Android's Gradle packaging (the Play AAB and the
  debug APK; not the player APK testers use) strips a ".gz" ending and unzips the file, so `x.paint.gz` shipped as
  `x.paint` and the game found nothing. Now `.paintz` (the same gzip bytes): 256 files renamed, PaintedCrops /
  PaintedBloom / paint_plants.py; test 780 fails on any shipped file ending in .gz. Seen in the debug APK's list
  and the emulator's log ("Can't open pack-referenced file ... strawberries_ripe.paint.gz").
- The emulator ad check (Start check, `check: ads`, run 47675706064 on 6 Dec's build): the game starts now (28 Nov
  it didn't); UMP says the EU form is required and available, but the form never showed and no ad ever loaded,
  and the log said nothing of why (the error callbacks dropped Google's error). Now each step and failure is
  logged ("consent form failed to load <code> <message>", "ads ready", "loading rescue"): run the check again
  once this is on main. Expected cause of the form: no consent message set up in AdMob for the app id yet (the
  owner's AdMob, Privacy & messaging).
- Goal test 483 flaked twice on 6 Dec: the balance bot moved the clock itself, but real seconds leaked in on top
  (TrustedClock read the device), so a run's timing shifted when animals came ready. `TrustedClock.frozen_at`:
  the bot freezes the clock at its start, so only the bot moves time.

## Cozy rain (6 Dec, branch cozy-rain; owner picked B "cool and cozy" from a sheet of three)
- Rain was gloomy: it darkened and greyed everything. Now Weather.LOOKS rain dim 0.22 -> 0.10, desat 0.30 -> 0.12
  (storm 0.38 -> 0.22, 0.40 -> 0.20) and a new `cool` (rain 0.6, storm 0.9): main turns the light toward
  `COOL_LIGHT` and the grade lifts a little blue into the shadows (`COOL_LIFT`); windows glow in the rain
  (`RAIN_GLOW` of their night glow).
- Puddles read as water: fewer and smaller (`puddle_from` 0.68), holding the sky's cool light (`puddle_sky`),
  rings while it rains, a darker wet rim; the ground around only a little darker (`wet_darken`). The rings are one
  function for ponds and puddles (shaders/rain_rings.gdshaderinc).
- Rain you can see: streaks 3 x 38 (were 2 x 22), a little brighter, more slant. Test 779.
- Seen in stills only; the rings and the falling rain move. Faint pale vertical bands show in every rain still,
  before this change too: cause not found yet.

## Unused code out (6 Dec, branch tidy-dead; owner: "go ahead")
- The Goals book panel (`FarmHud.show_goals`, `HudGoals.show_goals`/`tabs`/`build_tab`/`job_tile`/`tab_of`, its TABS)
  was reachable only from tools and a debug scene: players see goals in the Quests pop-up. Removed; the tests,
  look_shot (`quests_panel`), ui_audit and the scene player use the pop-up. (PR 94's Goals tiles were on that
  panel: they went with it.) `HudGoals.card` stays (a wreck's project, `show_goal`).
- Eleven public functions nothing called are gone (and two strings and GOALS nothing showed). Kept on purpose:
  `TreeModel.far_model` (removing it re-exports every tree file), a debug tool's `start_mark`.
- Not removed, waiting on the owner: the social outbox (asking neighbours for parts and fuel, sharing young, gifts
  to neighbours: built and tested, no button reaches it).

## A livelier farm: crops in the wind, gems roll, a rainbow after rain (6 Dec, branch farm-motion; owner: "do all")
- Crops did sway (painted3d `sway` 0.018 tiles: unseen at the playing zoom); now 0.05 with a gust that rolls across
  the field (`gust_share`), calm air keeps a little.
- The gem counter rolls up like the coins (`FarmHud._roll`, one roller for both; a spend snaps). Test 778.
- A rainbow after a real shower ends by day, by chance (data/weather.json `rainbow`; `SurfaceWeather._bow`, the
  `rainbow` shader global), drawn in every panel's live sky (sky_band `bow_strength`). Test 777.
- Found already there: rain rings on ponds (water3d). Parked: the farmhouse's chimney smoke at meal times: the
  farmhouse is drawn baked, which drops moving parts (its chimney smoke is never built); a deeper change.
## Orders and Goals as tiles (6 Dec, branch panel-tiles; owner's picks from sheets: Orders C, Goals C; the rail stays)
- Orders: the board opens wide (Shape.CARDS) with the orders as tiles three to a row (`HudOrders.COLUMNS`): who asks,
  a small x to throw away (`THROW`), the goods (count tiles at full size), what it pays, the button across the
  foot; the rarity is the tile's edge colour (the pill and the crate with its bar are gone). A waiting slot is a
  tile too.
- Goals: Today and This week are tiles (`HudGoals.job_tile`, `JOB_COLUMNS`), the panel wide; the Story tab keeps
  its cards. Collect is gold everywhere (a grey Collect read as not yet ready).
- Tiles to a row fit the panel (`UiKit.fit_columns`, at most 3): test 735 caught a week's 7 jobs three to a row
  running off the screen at the largest text.
- Not seen on a real phone. Next: the five animations the owner said yes to (crops in the wind, rain rings on
  ponds, gems roll, farmhouse smoke at meal times, a rainbow after rain).
## One popup at a time; a sheet's header reads on any sky (6 Dec, branch one-popup; owner: "do everything except 2")
- A level-up waits while a big card (a find, a visitor) is up (`FarmHud._celebrate`, `HudMoments.big_up`); before,
  a level reached by the card's Collect or by a harvest under a find card popped over it. Test 776. (look_shot
  still shows a visitor behind panels: it opens them by code under the card; a player can't, the card's dim stops
  taps.)
- A building sheet's header (it stands on the live sky, the owner's look, kept): Move, Turn, Sell were grey quiet
  buttons, gone on a rainy or night sky; now `UiKit.sky_button` (ink on the title plate's paper, `plate_box`). The
  ring shows only while waiting (ready: the Collect button says it; a full empty ring said nothing). The title
  plate is as wide as its name (no empty paper strip).
- Next (owner picked 3, 4, 5 and size/spacing): sheets of options for a calmer right-hand column, leaner Orders
  cards, Goals like the Market, two panel widths, finger-size taps, one spacing scale.

## Every panel checked at a phone's text size (6 Dec, branch phone-fit; owner: "check what are remaining such bugs")
- Test 775 opens, with a phone's smallest text (`UiTheme.pretend(1.0, PHONE_LEAST)`), the book's panels, every
  building's panel or sheet on the showcase farm, orders, inbox, goals, quests, each hub tab, gems, and the
  Market's detail card for every building and three of each other kind; any shown button or words outside a
  scroll that leave the screen fail it. Today: none. It caught the coop card when that bug was put back.
- Probed too: an up-down drag starting on a card in a sideways row still scrolls the page (nested scrolls fine).
- Not covered: a building sheet's other tabs, tablets' 4:3 screen (headless can't change the screen's shape),
  real phones. The HUD suite takes ~28 s more.

## Quick crops (6 Dec, branch quick-crops; a tester: "shorter-time crops"; owner: 1+2, "why not all 3", "all crops should give xp")
- Raspberries from level 2 (were 8). Three new crops, our own touch (the catalog has no field for it: this note says so), drawn by
  tools/paint_plants.py (new root kinds `radish`, `scallion`; lettuce is the leafy rosette): Lettuce 30 min L1
  10/28, Radishes 1 h L1 15/36, Green Onions 90 min L4 20/44; ~6 coins an hour a plot after the 15-coin plow.
- Every crop gives XP now: raspberries 0 -> 1 (FarmVille's was 0), the three new ones 1. Watch: a lettuce plot
  gives 2 XP (plow + harvest) each 30 min, so active play levels faster than on FarmVille.
- In data/v1.json and data/seasons.json (lettuce and radishes cool seasons, green onions all year); a test wants
  every crop in a collection: radishes and green onions joined Root Cellar, lettuce the vegetables one. The plant export re-ran (its builders' hash), rewriting the tree .scn files.
## Lists scroll under a finger on a card (6 Dec, branch market-scroll; a tester: the Market won't scroll sideways)
- Buttons and panels stop input by default, so a drag that began on a Market card never reached its ScrollContainer.
  `UiKit.let_drag_through`, hooked on `node_added` in FarmHud, sets every button or panel inside a scroll to PASS:
  every list in the game, not only the Market. A tap still presses; a drag that scrolls presses nothing (probed
  with touch events in a scratch scene). Test 772. BookPanel's own `_let_drags_through` stays (it also catches
  panels set to STOP after they join).
- Same branch, a tester's second report: a building's card in the Market ran off a phone's screen (text cut, Buy
  gone). Two causes: the holds line named every kind (the coop 21, the Nursery Barn 36), now three then "and N
  more" (`HOLDS_NAMED`); and the card had no height cap, now its words scroll within `DETAIL_WORDS_HIGH` of the
  screen, title and Buy always shown. Why the tests missed it: a phone raises the smallest text to ~25-28 units
  (UiTheme `MIN_FONT_DP`), the tests draw at 14. Test 774 uses `UiTheme.pretend(1.0, 28)` and failed before the
  fix. Open: no sweep yet of every panel at a phone's text size (others may run off the same way).
- Not seen on a real phone.

## A tap's finger reach, and where supplies come from (6 Dec, branch finger-reach; a tester's two reports)
- "When I tap, it doesn't happen; the plot beside it gets selected": a thing was hit only by an exact ray, so a tap
  just off an animal, a tree or a building fell to the grass under the finger. A tap that hits nothing exactly, on
  grass the tool would not work, now takes the nearest thing within half a fingertip (Balance input.finger_mm 7, on
  the screen's own dots an inch: FarmGrid.near_thing, finger_px). A crop, or a plot the tool works, keeps its tap.
  Test 771. Not seen on her phone: ask what she tapped if it still happens.
- "Where do I get Animal Feed?": a young one's care card says where its supply comes from (SUPPLY_FROM_*), and the
  Nursery's info names the sources (animal homes now and then, the Nursery each time, the Feed Mill's sacks).
## The goals' job picker in its own file (6 Dec, branch split-files; owner: "yes", nothing changed for the player)
- `GoalJobs` (scripts/systems/goal_jobs.gd, `Game.goals.jobs`): picking a job from the daily templates, its size,
  what the farm gives in a day, a pick's choices. GoalSystem makes, swaps and claims jobs and forwards
  `affordable_plots`, `per_day_of`, `pick_candidates`, so no caller changed. goal_system.gd 979 -> 882 lines.
- AdOffers (512 lines) left whole on purpose: a dozen small offers, each "shown, watch, give", on one shared
  cap-and-watch core; split, they would be scattered, not simpler.

## Upkeep: building wear and vehicle rust are one system (6 Dec, branch upkeep; owner: "yes")
- RustSystem went into WearSystem (`Game.wear`): one `worn` record per thing (a building by uid, a vehicle as
  `WearSystem.VEHICLE` + id), one clock, one repair rule (a share of the thing's worth, `farm_price`, and time),
  one XP (`fixed.xp`), one word ("Wear"); each kind keeps its own effects. A vehicle repair now costs the
  buildings' share of its worth (4-40%, was 5-50% of its price), and vehicles get the new farm's 14-day grace too.
- Old saves: `rust` loads as the vehicle's wear at the level it had (scaled by `wear.vehicle_pace`).
- Balance `rust.*` became `wear.vehicle_pace`, `outside_pace`, `fuel_more`, `area_less`; texts RUST_* became WEAR_*;
  docs/RUST.md folded into docs/WEAR.md. Internal names kept: RustMarks, FarmGrid.tapped_rust, the "rust" look key.
- Tests: rust_test (vehicles) ported, wear_test, saving, progression, showcase, invariants, guided play, scale.

## Simpler: treats, orders count for the Farm Pass, one bonus line (6 Dec, branch simpler; owner)
- Our crop feeds are "treats" to the player (locale only: FeedSystem keeps its name), so they no longer clash with
  FarmVille's Animal Feed (babies, the Nursery, the Feed Mill's sacks).
- Orders give Farm Pass points when sent (data/orders.json rarities `pass`: 3 / 5 / 10 / 20, said on the card);
  the daily jobs are three (easy, medium, hard), so a day's Pass points stay about the same.
- A home's two bonuses (beside its own kind; what it gives the whole farm) are one line behind its i
  (HudFeed.bonus_line). Test 770.
- Still to do from the owner's "yes" (6 Dec): building wear and vehicle rust as one Upkeep; the two biggest code
  files (goal_system, ad_offers) split. Paused: how animals at large react to weather.

## Animals: the code-built ones gone, feeding without an effect to pick, touches of life (5 Dec, branch animal-life; owner)
- Every animal is a file (147), so Animal3D's code-built animals went (~600 lines: quad, bird, turtle and bee builders,
  their skinning and posing); a missing file shows a plain rounded stand-in that still moves (`_build_stand_in`,
  docs/ASSETS.md's fallback). Test 347 extended.
- Feeding (FeedSystem): no effect to pick; every feeding gives more coins (`produce_bonus` x taste), a Rich feed the
  same coins and rarer finds (`rare_multiplier`); "faster" is gone (`speed_cut` only honours a feeding saved before).
  The card: one Feed button per feed, saying what it gives (HudFeed.gains). Balance speed_bonus, rich_bonus and
  feeds.json `effects` went. Tests 166 and 171 follow; 763 (the card).
- Touches of life (AnimalBehaviour; data/animal_rigs.json `life`; looks and calls only): a ready animal now and then
  turns to you and calls (Animal3D._call: on screen only, the farm at most once each `call_gap` s); a young one keeps
  to its mother's side and goes after her when she sets off, never past its own ground (FarmLife._find_mothers at
  large, BuildingFill._find_mothers in a yard); a tapped animal's neighbours glance round (FarmLife.glance_from); a
  fed animal or yard eats, then hops (FarmGrid.object_fed -> Farm3D._fed). Tests 764-767.
- Left out on purpose: hunger for animals at large (unfed is their usual state: a farm of restless animals is not
  cozy; the yard's trough already shows it), a shared "grew up" moment (each way already says it; it would need a
  new sound), renaming our feeds (a new name: the owner's pick).

## Crafting on a ladder, and the simulator mended (5 Dec, branch crafting-ladder on orders; owner)
- Bakery 5 (2,500), Spa 10 (10,000), Winery 15 (25,000), Feed Mill 20 (40,000); stars at +3 / +8 / +15 levels for 2 /
  5 / 15 times the price (data/catalog/buildings.json). `RecipeDef.level`: a recipe opens at its crops' level, never
  below its building's (CraftingSystem.recipe_unlocked; the card says "Opens at level N").
- Goods go to orders first: uncommon and rare orders may ask for them (data/orders.json `goods`); recipes.sell_markup
  2.0 -> 1.25. Design: the project's claude/crafting-unlock-design.md.
- balance_sim: finishes due builds each visit, `--set` fixed, the crafter crafts early and plants only lasting
  crops. The 60-day audit: goals, builder, casual meet all; plain and crafter miss only upkeep (docs/BALANCE.md).
- Test 761 (orders_test); crafting_test 79 and 530, progression_test 13 follow the ladder.
- Exploit audit (owner, 5 Dec: "fix all"): gems buy goods at one rate, market.sell_coins_per_gem (50 coins a gem;
  `Game.gems_for_coins`): an order's missing goods (at their worth or the order's pay, the more; was 1 gem each, so 3
  gems filled 16,500 coins of cordial) and Buy missing bushels (was 1 each, a 777-coin rose too). The Farmers Market
  sells a bushel for no less than an order pays (`OrderSystem.pays_for`; it paid a quarter more to level 15). Test
  762. Checked and left: the clock (TrustedClock), Undo, the Barn, reward claims, breeding's buy and sell, saves.

## Orders: the neighbours' orders with crates, rarity and rank (5 Dec, branch orders; owner)
- docs/ORDERS.md. `OrderSystem` (`Game.orders`, data/orders.json), the crate hooks in FieldSystem.harvest and
  CollectSystem.collect, `HudOrders` (the board, layout B), the side menu's Orders button, icons crate, seal and
  rosette (tools/make_ui_icons.py), ad `order`, rolls `order_rare` and `order_legendary`, rewards source `orders`.
- Tests 755-760 (orders_test). look_shot has an `orders_panel` view.
- Trap: Feedback.rarity's "color" is already a Color (Color(str(it)) is black).
- Not done: docs/OPEN_ITEMS.md "Orders".

## Breeding: one system, lines for sheep, pigs, chickens and horses, coats in the shader, the stall (5 Dec, branch breeding; owner)
- docs/BREEDING.md. `BreedingSystem` (`Game.breeding`, data/breeding.json), `BreedId`, `Catalog.add_bred`, `CoatLook`
  (data/coats.json, data/animal_coats.json; a material per coat worn), shaders/coat_pattern.gdshaderinc (in
  master_solid), `HudBreeding` (the home sheet's Breed tab), ads `breed` and `potion`, roll `breed_surprise`.
- The breeding files re-exported with coat points (tools/animal_art `_coat_points`, `registry.COATED`); the rooster
  (sickle tail, five-point comb) and chick are new (owner's pick of a sheet).
- Tests 749-754 (breeding_test). look_shot has a `breed_panel` view.
- Trap: per-animal shader values (instance uniforms) ran out of the renderer's room (4096) on the showcase farm, and
  a rule forbids them (finds_test 375): a coat is a shared material's values.
- Not done: docs/OPEN_ITEMS.md "Breeding".

## Winter: snow in patches, frozen ponds, snowflakes, castle gold, pen grounds (5 Dec, branch winter-snow, PR 76; owner)
- Snow builds up over 21 days of winter to at most 0.22 of the ground (option A, level B), thaws in spring:
  SurfaceWeather.snow_pack, data/weather.json `snow`; every region's winter snows (India too). shaders/snow.gdshaderinc
  lays it on what faces up in the ground's patches (Quality `snow_patches`). Ponds freeze in deep winter (global
  `water_ice`); pond birds sit on the bank (AnimalBehaviour.frozen). Tests 743, 210, 83, water_test.
- Snowflakes drift down while it snows (SnowDrift; FindsSystem drift_*; family `snowflake`; SnowflakeModel for
  their pictures). Tests 744, 745. The other weather finds are parked (OPEN_ITEMS, claude/weather-play-design.md).
- Castle gold lines (pick A, prestige_model); top-size yards in the animal's own ground (pick B, `_own_ground`).
- Not done: drifts at building bases; the flake's feel on a phone; PR 75 (notices) still open.

## Build and upgrade times (4 Dec, branch build-times; owner)
- BuildTimers (Game.builds, docs/BUILD_TIMES.md): a new home or crafting building is a frame for its build time
  (after its materials), works when done; a size or star is paid and comes after its upgrade time, the building
  working on; one builder (Why.BUILDER_BUSY; a frame done meanwhile waits, `queued`). Times: Township's factories
  and Hay Day's buildings by unlock level (builds.bands), one band on per size; gems by time left (Township's
  table); an ad a quarter off, 3 a build, 6 a day. The sheet's row: time left, Watch an ad, Finish now.
- Rule tests build at once (BuildTimers.take_time off in the runner); test 741 turns it on.
- Not done: the ad icon (owner picking from a sheet: clapperboard, TV, play badge); a bubble over a building
  being built (only its sheet says the time); not seen on screen.

## The Farm Pass, calm: the vine is the track (4 Dec, branch pass-vine; owner)
- Owner: the first page was "all over the place". Now one moving thing (the stage's sky), the book's own frame
  (PassFrame, its shine, vine round the edge and snow are gone), no boxes round rewards.
- PassTrack: a green stalk through the middle, grown as far as the points; each tier's number on a knot on it
  (gold every 5th, a light on the latest); premium rewards above, free below, the icon and an outlined count on the
  scene; a glow and a slow breath to claim, a tick claimed, a lock on premium until bought.
- PassPage's head, one line: the season, days left, points to the next tier; Premium (perks behind an i) or
  "Premium on"; the grand prize small on a glow (the turning rays gone).
- Parked: "each level a branch with a big flower, the reward in the flower's middle" (owner wants it later; my
  first try put the rewards beside the flowers, not in them).

## The game's font: pick D (4 Dec, branch font-d; owner)
- Titan One for titles, buttons and numbers (Barn Numbers: its digits one width); Baloo 2 for words (Barn Sans:
  SemiBold, Latin only, drawn 1.15 larger, its line cut to the Latin letters'). tools/make_fonts.py makes both
  from Google Fonts' files; Poppins is gone (licences: fonts/OFL-*.txt, shown in Settings, About). Every text in
  the game follows: the project font, UiTheme.BOLD/HEAVY, the VIP badge (barns re-exported), store art.
- The new metrics found a layout loop: a home sheet's animals in two wrapping rows whose scroll bar came and
  went (each changing the width, so the height, so the bar) froze the game in one frame; that scroll now has no
  bar (dragged), BuildingSheet's heights whole pixels.

## Quest swaps for an ad or gems; strays only unlocked coin animals (4 Dec, branch quest-swap; owner)
- Daily jobs: the day's free swap stays; after it each swap costs an ad (ads.swap_per_day, 3) or gems
  (goals.swap_gems, 5); each swap draws a new job (the seed counts the swaps). HudGoals.swaps gives both lists'
  buttons. Test 739.
- Strays (StraySystem._spawn_stray): never a `limited` (77 animals) or gem animal; only one unlocked at the
  player's level (was level + 2), at coin price; kinds already on the farm twice as likely. Lost animals and the
  home-only strays (bull, ram, boar, stallion) kept as before. Test 740.
- Waiting on the owner: the Pass layout (sheet of A vine track, B two bands, C stepping stones), fonts, Market,
  fewer numbers on screen.

## The Farm Pass, its own page (4 Dec, branch pass-page; owner's picks)
- Rules (FarmPass, data/goals.json `pass`): 30 tiers of 75 points; every 5th tier a milestone (free: a mystery
  box; premium: a rare helper in turn: Farmhand, Arborist, Gardener, Fertilize All, Unwither); after tier 30 a bonus
  chest every 150 points, no end; premium's perk: one more daily task (at once when bought); an animal grand prize
  comes as its baby (a Rare Mystery Baby that becomes it). Test 738.
- The page (PassPage, PassTrack.road, PassFrame): its own panel from the HUD's Pass door, the hub and the quests'
  chip (the Goals book lost its Pass tab). A stage under the live sky (SkyBand) with hills; the season's card; the
  premium action or its perks; the grand prize in a velvet case with slow rays; the road with a signpost a tier,
  premium on a velvet band, free on paper; the bonus chest's bar after the last tier.
- The living frame (PassFrame): wood with a gold line, all gold on premium; a shine sweeping round it; a vine grown
  as far as the tiers reached, a flower at each milestone passed, a bud ahead; the season's touch (snow and flakes,
  petals, fireflies, drops, leaves: Game.season). Reduce motion stops the sweep and the drift.
- The HUD: the Pass door is a ticket with a ring (how far into the next tier, or the next bonus chest:
  FarmPass.share), its rim gold once premium, its count badge and days left; a VIP door (crown) while VIP runs,
  opening the VIP page.
- Icons in look A (owner's pick, "soft lit"): tools/make_ui_icons.py and UiIcon's drawn ones lost the ink line and
  white sticker edge for a darker rim of each shape's own colour, a soft shadow and a gloss; new crown and ticket.
  Item pictures keep their own "bold sticker" look (a separate pick).
- Later (OPEN_ITEMS): a deeper pass that runs itself month after month. Not seen: the doors on a phone (the look
  shot's farm view is under the guided start). "Every 5 levels" means pass tiers (owner, 4 Dec).
## Accessibility: text size, reduce motion, a cross where it can't go (4 Dec, branch fps-choice)
- Settings' Text size (Normal, Large, Largest: data/ui_theme.json `text_sizes`): `UiTheme.font` and `text_px` scale
  every text; panels take it when opened, the farm's bars on the next start. Test 735 sweeps every menu and the HUD
  at Largest on a phone's text floor: all read whole.
- Settings' Reduce motion (`UiFx.calm`): panels only fade (no grow or rise), buttons don't bounce, counters don't
  swell, and what settles back has no overshoot (also on the farm). Test 736.
- Colour-blind: a place that can't be used while placing, and a home that's full, carry a white cross as well as
  red or amber (OverlayArt). The ready sign was already a shape (the pink pin).
- Touch targets (branch touch-icons): every tappable thing is at least about 48 dp. `panel_button_height` 48
  (was 40), tabs and chips 48, the close cross and every ⓘ 48, the bars' + 48, the guide's Skip lifted to 48. The
  menus sweep's "too small to tap" rule follows `panel_button_height`, and test 584 now holds the HUD's buttons
  to it too, so nothing smaller comes back.

## Undo for rearranging (3 Dec, branch decor-undo; the decorating design's S4)
- `DecorEdits` (scripts/systems/decor_edits.gd, `Game.edits`): move, turn, store, take_out, begin/end_group, undo,
  can_undo; buying or selling (Game.did) walls the journal. Callers switched: Placement drops, the bubble's and the
  rotate/store tools', the building sheet's Turn. `HudUndo` (scripts/hud/hud_undo.gd): the button over the tools.
- Tests 727-731 (decorating_test). Not done: S5 Decorate mode onward (each needs an option sheet first); a drop
  into a home (an animal into its coop, a piece onto the Barn) is not recorded. Not seen on a phone.
## Panel clouds redrawn; the loading screen kept moving (3 Dec, branch sky-clouds; the owner's two notes)
- "Clouds seem weird": the panels' sky (`shaders/sky_band.gdshader`) drew its clouds from thresholded noise, which
  came out as flat ragged smears. Now two rows of puffy clouds (`puffs`: round puffs on a flat underside, each
  cloud its own size and height; the far row smaller, slower, fainter), shaded under, lit by the hour, grey and
  thicker in rain and snow. Still one pass, no script.
- "The login screen's animations lag while the farm loads": under the loading cover the farm built for 150 ms a
  frame, so the cover's picture moved six times a second. `Objects3D.COVERED_BUDGET_MS` is 24: about thirty
  frames a second, most of each still spent building (test 454 holds it at 30 ms or under).
- Not measured: how much longer a phone's loading takes for it (the cloud cannot time a phone: run the load
  benchmark). A material's first draw at the end of loading can still stall a frame.

## Decorating by hand: turn in hand, Another, rings, rows, arch swap-in (3 Dec, branch decor-tools; S1 to S3)
- The design (seven systems, revised 3 Dec): the project doc claude/decorating-systems-design.md. Built: S1 to S3.
- `Placement` (scripts/world/placement.gd): `turn_in_hand` (only the hand turns; lands via the new `turn` argument of
  `Game.buy_and_place`, `move_object`, `storage.place_from_storage`); `_kept_item/_kept_turn`, `hold_like`; shapes
  LINE/RING/ONE/ROW (`shapes`, `set_shape`, `next_gap`, `_ring_to`, `_row_to`), chips on the placing bar (`hud.gd`
  `_fill_shapes`); arch swap-in (`_hover_swap`, `_swap_turn`, `_drop_swapping`; `BuildingSystem.can_swap_in`,
  `Game.swap_in`, all or nothing). Bubble: Another (`HudBubble.can_buy_another`); its Turn now asks `can_rotate`.
- 3D: the ghost turns with the hand (key holds the turn), a row's ghost (`_update_row_ghost`, rebuilt per copy),
  the swapped piece hides (`_swapped`). Tests 719-726 (tests/suites/decorating_test.gd).
- Not done: S4 (undo, free edits only) onward; not seen on a phone; no pictures made (the chips are the Market's).
## Night light, gold, panels on the sky, the Pass and Rewards pages, a smooth login (3 Dec, branch polish-night-login)
- Design: project doc claude/visual-polish-design.md (gophers dropped by the owner). Owner: copy the established
  pass and VIP layouts; fix the cut clouds (not a redraw); fires light their surroundings; gold readable at night.
- `LightPools` (scripts/world3d/light_pools.gd) + catalog `light`; `ModelKit.gold` / `finish_gold`; glow3d `flicker`,
  `falloff`, `gain`; `ModelStore._one_of` relinks the kit's materials by name. Models re-exported (save set aside:
  the exporter reads the local farm, and the Barn's look follows it).
- Panels: `SkyBand.under` on every panel and card; sky_band clouds rounded inside the strip. `PassTrack`, `VipPage`.
- Login: opens only once the farm is built and still (`HudLogin.farm_quiet`); the VIP bar fills by value only.
- look_shot: `--bare`, and pass_panel, rewards_panel, login_panel. Tests 714-717 (night_light_test).
- Light on what stands near (owner, 18:57): `LightPools.lights_of` (windows and doors, lamps, fires), the nearest
  the view as the global `night_lights` picture, `finish_night` in every painted shader; Quality `night_lights`
  (low 0, mid 6, high 12, ultra 16). Test 718. Not seen on a phone: its cost there is not measured yet.
## Catching gophers, FarmVille's way (3 Dec, branch gopher-catch, on top of gopher-models; the owner's picks)
- A gopher now pops up on the plot at the harvest and is caught by a tap (`FindsSystem.pop_up`, `catch`, `loose`;
  `GopherPops` draws it: a mound and the gopher's own model, up and down, no other motion by the owner's word).
- A catch costs feed (1, 1, 2, 3 units by rarity; the first gopher is free; from the Barn's biggest
  pile) and pays gift seeds of the crop just harvested (3, 5, 8, 20). Left 8 seconds, it gets away.
- The garden's levels open kinds (`opens` in data/finds.json): plain, brown at 1 owned, spotted at 4, striped at
  10, golden at 20. docs/FARMING_CORE.md has the rules; the garden's panel says them.
- The garden redone (owner's pick): bare soil in the fence (`yard` `bare`), its own vegetable `patch`, 3 to 6 big
  burrows with the real gophers sat still; a second bed, sacks, barrels and lanterns by size.
- Tests 706-710. Numbers are first guesses (the 180-day run was not played with them). Not done: gophers on
  plowing and planting (FarmVille had both); portraits in the panel; a sound; not played on a phone.

## Gopher models (3 Dec, branch gopher-models; the owner's picks: the round build, five coats)
- The game had no gopher but a few balls bobbing in the Gopher Garden. Now five real models, made by the animal
  builder like every animal (`tools/animal_art`, `families/small.py` `gopher`, `registry.GOPHERS`): plain, brown,
  spotted, striped, golden. Each file is named for its kind in data/finds.json and listed in data/assets.json,
  with bones and the standard moves (walk, head, jaw, looks, blink, tail, breath, sleep as a loaf, ear flick).
- **Nothing draws them yet.** `BuildingStock._gopher` (the balls) is still what the garden shows.
- Next, the owner's order: FarmVille's gopher system (June 2012), ours in art and names. A gopher pops up on a
  plot while you plow, plant or harvest; tap it before it ducks to catch it, paying a treat (owner: animal feed
  for now, no neighbours yet); caught gophers go to the garden; each catch pays seeds; the garden's levels open
  new gophers. Then: the garden drawn with these models, portraits for its panel, the pop-up moves.

## More decorations: colours, arches and borders, stone statues (3 Dec, branch decor-pass; the owner's picks)
- 43 -> 81 decorations: 24 colours, nine new shapes (three arches, urn, pillar, topiaries, barrel, crates), five
  statues. A catalog line can say `like` (another decoration in its own colour, no code), `set`, `animal`.
- Owner: "hedge and arch are a complete unit broken in two", and a rule for all that joins. Runs reach up to an
  arch at its posts (data/linking.json `meets`, `LinksSystem._reaches`); arches stand to the tile's edge in the
  run's own stuff (hedge arch: one smooth sweep, `DecorModel._swept`). docs/ASSETS.md "Standing together"; the
  check is `tools/border_shot.tscn`. Tests 701-704.
- Found: a turned piece was a mirror, drawn inside out and dark in batches. Turning is true quarter turns now,
  four facings (owner's pick): `turn` 0-3 on the object, `GameState.turn_of` (an old save's `flip` reads as 1).
- Not done: buildings do not turn (owner: not now); turning in hand; Golden set (dropped); phone, night, rain.

## The interface's new look, "Barnlight" (3 Dec, branch interface-look; the owner's picks from sample sheets)
- Every box: `UiKit.paper(box, margin)` = the page in a dusk frame (`panel_box`) + a gold line (`FrameLine`,
  `shaders/frame_line.gdshader`); a box keeps its size. Main button gold with ink words (`UiKit.primary`).
- Sky in three tiers: `SkyBand` (`shaders/sky_band.gdshader`) across a panel's header (BookPanel, the Market:
  its awning is gone) and down the level-up pop-up's picture column; small boxes have only the line. Reads the
  globals `dark` and `rain`, asks the clock and weather every 15 s, plain on the low level.
- Also: wide `LevelUpPopup` with a `Rosette`; the Mastered stamp (`MasteryStars._stamp`); the barn coin and
  round-cut gem (`tools/make_ui_icons.py`, `F` marks); gold-edged pills on the farm screen; the no-internet page
  as a box over the night loading scene; one loading tip (`LOADING_TIP_1..6`). Tests 697 to 700. docs/UI.md.
- Not done: not seen or measured on a phone (the sky's cost above all); other pop-ups (reveal, moments, login)
  are still tall, with the frame only; the close button, tool buttons and level card are as they were.

## The animal homes on FarmVille's sizes (3 Dec, branch home-sizes; owner: copy FarmVille, then the looks he picked)
- Sizes: `data/catalog/buildings.json` (coop 20 to 100, stable 20 to 40, the other seven 20/30/40; FarmVille's
  materials; needs: unlock + 4 a step, 3 stars on the home's animals, then 9/15/21 across all animals).
  `one_when_full` homes count as one upgrade when full (`BuildingDef.grown`: price climb, wear), same XP a step.
  Saves: version 4, `SaveMigrations._v3_to_v4` keeps every home its room.
- Looks: `data/building_models.json` levels for every size; `BuildingModel` parts `crown_tower`, `lanterns`,
  `court`, `feathers`, `butterflies`, a growing `pond`, a turning `mobile`; `GoldVane` + `shaders/vane3d.gdshader`
  (hung like `GateSign`); orbit ways `tolling`, `fluttering`. 13 new files, the homes' and the Barn's rewritten.
- Tests 694 to 696; test 101 now waits for the ground's repaint (it failed one run in three here).
- Economy run (180 days, goal-following bot): 9 animal stars at day 90, 13 upgrades in all; the coop's and
  stable's 4th size still wait on 15 stars at day 180. Not seen on a phone; the moving parts only in stills.

## Main, 3 Dec: cloud save built (waits on the owner's Play Games setup), the privacy policy and Play's forms
- CloudSave (`Game.cloud`): the farm as one Play Games Saved Game; a newer cloud farm is asked about ("Use that farm" /
  "Keep this one"), nothing goes up before the answer; up on pause and every 5 minutes. The plugin
  (addons/GodotPlayGameServices, vendored and patched) adds nothing to a build without
  `godot_play_game_services/game_id` (export_presets.cfg, release preset): today's builds are unchanged.
  docs/CLOUD_SAVE.md has the owner's steps. Test 705. Moment cards can now name and do their own Later.
- The privacy policy (data/remote/site/privacy.html, the packs site's /privacy/) covers cloud save, the clock check
  and crash reports; docs/PLAY_FORMS.md has the answers for Play's App content and Data safety forms.
- Ad mediation: not built; it needs the owner's network accounts first (docs/OPEN_ITEMS.md, before launch).

## Main, 3 Dec: clock cheating guarded, and four more ad placements (owner: "do all that is possible, solid")
- TrustedClock (`Game.clock`): on a phone that plays online, the farm's time is the packs host's Date (a HEAD
  request), carried on the monotonic timer; held at the save's time at a cold start and at the pause's on a resume
  until it answers, then `GameState._caught_up` does what loading would have (bees, away report, daily checks).
  Never moves back; no connection: held, running only while played. DEVICE (the phone's clock) on desktop, tests,
  CI. Tests 701-703. Not tried on a phone: watch the first start and a resume after a long sleep.
- AdOffers: speed-up (bubble), doubling (login board, quest card, trade-in card: coins and XP only), a full tank
  (out of fuel), the Farm Pass premium skips the ad; caps `ads.speed_per_day`, `double_per_day`, `fuel_per_day`.
  docs/ADS.md 4-7. Test 704.

## Main, 3 Dec: a tap no longer wobbles
- Tapping a thing on the farm made it squash and spring back (it read as jelly: owner). Now it grows 5% whole and
  back once in 0.18 s (DecorLayer.TAP_POP / TAP_TIME, `tap_scale`), the same in Objects3D, DecorLayer, LinkLayer
  and the 2D FarmPiece. A thing dropping in on placement keeps its landing squash. Not seen on a phone.

## Main, 3 Dec: FarmVille's progression numbers (owner's pick "pure FarmVille"; building sizes left to the owner)
- XP: FarmVille's table to level 100 (`economy.level_xp`). Crop mastery: each crop's FarmVille counts (catalog
  `mastery_steps`, MasterySystem.thresholds); trees on FarmVille's Cherry counts (`mastery.tree_points`); animals
  unchanged (already FarmVille's). Star rewards 25/75/250 XP, 500/1,500/5,000 coins. Land: FarmVille's coins, stars
  in place of neighbours (4 to 30). Crafting stars 50k/100k/400k, 6/18/27 recipe stars. Vehicles were already FV's.
- Cascade: save v3 migration keeps levels and stars (SaveMigrations._v2_to_v3, saving test 693); welcome step and
  daily quests at level 5 (FV level 3 is 30 XP); Huge Orchard needs 1 tree star (trees master far slower).
- Measured (90 days): crop stars 7 to 15 by day 90 (was 24 by day 30), L30 on day 39 to 56, land 24x24 day 38 to 48,
  crafting payback 25 days (was 38). Economy audit: builder misses want_days (55%, was 68%) and level20_day (9, target
  10): our goals XP on top of FarmVille's table; owner to decide (trim goal XP, or the target).
- Building sizes: spec only, claude/building-sizes-farmville.md in the project (owner's; its migration is v4).

## Main, 2 Dec (late night, 6): just-in-time tips (pick A, last part)
- `scripts/hud/hud_tips.gd` (`HudTips`, made by FarmHud): past the guided start, the first craft, find, feed,
  decoration, recipe start and fertilize each show one tip card (`TIP_*` strings), once (PlayerSettings
  `tips_seen`); none while the guided start runs. Test hud 692.
- Left out: "Replay the tutorial" (it would pay the chain's rewards again). Open: whether pick A also covers the
  two drag sheets (feed tray drag, recipe ring on the farm); not built.

## Main, 2 Dec (late night, 5): the guided start, made properly (owner's pick A, "the first ten minutes")
- A new farm: a row of 6 ripe Strawberries (`GameState.STARTER_ROW`), 4 plowed plots under it, three hens with eggs,
  an Apple Tree full of fruit (`STARTER_TREE`). The Welcome chain is 10 beats teaching the drags: harvest the row,
  plant Starter Seeds from a plot (4 given: reward `seeds_n`), collect the hens, the tree, plow, the Barn, the Hay
  Bale and its own Move button, a harvest by yourself, level 3 and the left buttons.
- Spotlight on the first eight beats; a taught drag lights a soft capsule along the real row (capsule_dim.gdshader,
  `HudGuide._row_drag`) with the hand dragging along it; the view frames each beat once (`HudGuide._frame_step`).
- Collect tasks point at a thing that is ready (`FarmGrid.READY_SPOT`); quest tiles widen to their longest word.
- Not done from the design: the just-in-time tips and "Replay the tutorial".

## Main, 2 Dec (late night, 4): story chains 4-6 steps; quest pay grows with the farm
- maple_orchard, clover_bees and hazel_baker gained a step each (now 4); every chain is 4-6 (welcome is the guided
  start, 13).
- Daily and weekly jobs pay `GoalSystem.job_reward`: coins grow `goals.coins_grow` a level, XP a share of the level
  (`goals.daily_xp_share`, `weekly_xp_share`). Sim (14 days, goals, seed 1): pace unchanged (L15 day 7), targets met.
- Farm Pass premium as a Play purchase: planned (`farm_pass_month`), waits for the owner's Play Console product.

## Main, 2 Dec (late night, 3): rewards on cards; menus at a phone's text
- Told on cards now (Game.tell): a neighbour helped, an egg or truffles found, golden harvests and collections, coins
  in the Barn, a young farm's help, a young one found (big), a ribbon won (big, with its coins and XP).
- menus_test 691: every menu swept again with a phone's text (UiTheme.pretend(1.0, 24)): all read whole.
- Waiting on the owner: "feed and craft by dragging" sheet (Hay Day's feed tray, a recipe ring on the farm).
- The PLAY_DAYS day-one player is too simple to judge a first day (one tap per Show me, gives up after three).

## Main, 2 Dec (late night, 2): fewer taps, second pass
- Feeding: one-tap Feed (the best feed it likes, the effect last picked), "Feed all N hungry" with a farmhand, the
  full choice folded under "Choose another feed" (HudFeed).
- Crafting: tapping a recipe that can be made makes it (Township's); one that can't shows what it needs with Get.
- The Market opens on the page last looked at (`MarketStall.last_page`); Back goes to the tiles.
- Words that still sent players to the Store tool now say "tap it and press Store".

## Main, 2 Dec (late night): fewer taps (owner's picks, the "fewer taps" page)
- Back (Android's, Escape): `FarmHud.go_back` closes the top thing a press (card, daily board, away card, hub,
  quests, Market page by page, panel, sheet, placing, tool); on the bare farm a second Back within 2 s leaves
  (`Main._back`; `application/config/quit_on_go_back` off).
- The hand drags: from a ripe crop it harvests (hand is a swipe tool), from a ready thing it collects every ready
  thing crossed (`FarmGrid._gathering`).
- A bought decoration stays in hand (`Placement.keeps_placing`); taking goods out starts the same recipe again
  (Balance `crafting.repeat`); a field tool idle for `input.tool_rest` s, or tapped on a thing, gives back the hand.
- The tap bubble carries Move, Turn, Store, Sell (asks once), and Clear plot on a plot; the bottom bar is five tools.
- The daily board waits for the away card. Tests 689, 690.

## Loading pictures (2 Dec, branch loading-screens; owner: all three, random, each with its own life)
- The loading cover (`LoadingCover`) shows a picture now, not a green page: the app icon's farm drawn wide, at
  dusk, dawn or night (`art/loading/*.png`, `tools/make_loading_art.py`, which reuses `tools/make_app_icon.py`;
  the icon itself is unchanged). One is picked at random each time the cover comes.
- `LoadingScene` (scripts/ui/loading_scene.gd, data/loading_screens.json) draws what moves over it, by the clock:
  sails turning and the barn's light breathing in all three; birds and first stars at dusk; a flock and mist at
  dawn; twinkling stars, fireflies and a shooting star at night. The picture covers any screen shape.
- Over it: the game's name (`GAME_NAME`), and on a dark plate the farm's name, the word and a bar (the kit's thin
  bar) that fills as the farm is built. Theme: `loading_*`. Test 689.
- Not done: not seen on a phone (motion under a real load, the picture's load time at the start); no tip line
  (the owner did not ask; tips would need writing); the online gate still has the plain green page.
## Main, 2 Dec (night, 5): the farm hub
- `scripts/hud/hud_hub.gd` (HudHub): the player's card opens it, compact over the farm. Tabs Me (picture in its
  frame, name, farm and level, the frames to wear, VIP / daily gift / Farm Pass cards opening their pages, the farm
  in numbers from the ribbons' counters), Rewards (the VIP page), Trophies (ribbons, collections), Account
  (settings). Frames: Balance `profile.frames` (a level, a VIP level, or the pass's last tier); the choice is saved
  (`PlayerSystem.frame`). The card at the left shows the same framed face. Test 688.
- Not done: more pictures to unlock (only the two farmers exist), sign-in/backup on Account.

## Main, 2 Dec (night, 4): compact quests
- `scripts/hud/hud_quests.gd` (HudQuests): the Quests door's pop-up beside the doors: chips Today, This week,
  Story (Farm Pass opens its page), one row a quest (picture, first task not done, thin bar and count, coins and XP,
  Go or Collect, Swap on a daily). Collecting a quest now shows its card with what it gave.
- Fixed a leak the precheck caught: the Market's section rail was made and never added on one-section pages.

## Main, 2 Dec (night, 3): the left doors and player card; every go lands on the thing
- `scripts/hud/hud_doors.gd` (HudDoors): the player's card (picture, level, VIP; a tap opens the hub, for now the
  VIP page) heads a column of doors: Daily gift (`HudLogin.view`, even once claimed), Quests (`show_quests`), Farm
  Pass (days left), Free gift (while an ad can be watched). The goal faces show only during the guided start.
- `scripts/ui/spotlight.gd` (Spotlight): finds a card by id in any open list or tagged control, scrolls to it and
  lights it. `FarmHud.get_thing(id)` goes where a thing is had (seeds, the building making it on its recipe, the
  Market). Used by quests' Go, Get on a recipe's missing input, a need's Go in the Market's detail. Test 687.
- Next: compact quests pop-up, the farm hub (owner approved both, round two sheet).

## Main, 2 Dec (night, 2): planting the FarmVille way; every Go lands on the thing
- A tap by hand on a plowed plot opens the Market's Seeds page (`FarmGrid.seeds_wanted` -> `FarmHud.seeds_for_plot`);
  one tap on a seed puts it in hand and plants that plot. A withered plot is re-tilled by hand. The plot tray is
  off (Balance `input.plot_tray` 0). The Plant tool and a Seeder also open the Market's seeds. Test 686.
- Gifted Starter Seeds come first on the Seeds page. A quest's Go to the Market scrolls to the card and lights it
  (`MarketStall.spotlight`); a locked seed's Go lights its card.
- Next (owner's picks, round two): left doors + player card, compact quests, the farm hub.

## Main, 2 Dec (night): the old Tractor on the farm; every fix rewarded
- A new farm has the old Tractor, broken (full rust look), in the yard (`GameState.WRECK_SPOT`); older farms get it
  once on load (save key `wreck_laid`). It does not run, sell, store, go in a Garage or count as owned; tapping it
  opens its project; the project's end mends it in place (`mend_wreck`) with a big card. Test 684.
- Fixes pay with a card: a vehicle's or building's repair done gives XP (Balance `fixed.*`); the Barn mended,
  a frame finished: big cards with what they gave. Test 685.
## 2 Dec: the collections' things drawn (branch collection-icons)
- Owner, with the Milk Pail reward card: "this item's icon is still the old weird looking ones". They were the 110 collection
  items left out of the item pictures.
- tools/icon_art/things.py draws all 76 shapes in the sticker look; `python3 tools/make_item_icons.py` now also writes
  art/icons/things/<shape>_<colour>_<accent>.svg, a file a look. `ThingIcon` draws the file (`UiSvg.file`) and keeps its
  code-drawn shape only for a look with no file. Test 684.
- Not done: nothing seen on a phone; the reward card itself (rays, wording) is part of the interface polish still to pick.

## Main, 2 Dec (late): text sizes on a phone (docs/UI.md "Text")
- `UiTheme.font_for` lifts the whole type ladder to a phone's 14 dp floor (headings and titles were a point or
  two over body); panel titles on the title role; stall and moment buttons got body text (engine 16 before);
  card names shrink to fit then "…"; the stall's tiles fit their words. Test: ui_kit_test 342.
- Not done: a layout test at phone size (`UiTheme.pretend(1.0, 24)` over menus_test 380); numbers' placement
  panel by panel; seed cards are narrow for long names on a phone.

## Main, 2 Dec (evening): the Market as a market stall (docs/MARKET.md)
- `scripts/hud/market_stall.gd` (MarketStall) replaces the Market book: tiles, a rail and tall cards, the detail
  card and Buy, search, the guide's arrow; FarmHud's show_market / show_gems / show_market_for open it.
- Buying still goes through placing (`place_requested`) and `choose_seed`; prices and rules untouched.
- Tests: search_test 388 and guided_play_test 669 now drive the stall. Not seen on a phone; gem packs with a real
  store (Play billing) not seen.
- Next: fonts, number placement and text sizes across the interface (the owner's AAA polish ask).

## Main, 2 Dec (afternoon): moments as cards, login board, quests and Farm Pass, desktop build
- HudMoments (Game.tell): big "Congratulations!" cards (first finds, collection items, mastered, land, homes grown,
  strays with Feed to adopt) and small merged cards; HudLogin: the 7-day login board with VIP points (gentle).
- Quests (docs/QUESTS.md): Today 4 tiered tasks, This week 7 + chests, Farm Pass (FarmPass: 30 tiers, free and
  premium for 250 gems; a store product later). Show me goes to the crafting building / nearest kind.
- Snow off (Balance weather.odds). Desktop player builds: desktop.yml -> release desktop-latest (Windows, macOS).
- Not done: Story chains trimmed to 4-6 steps each; premium as a real purchase; rewards tuned with balance_sim.

## 2 Dec: homes that fit lit round their own shape (branch storage-outline, on item-icons)
- Owner: the box round a target building "is not the desired presentation"; light only what can store the thing.
- Which homes: unchanged, `HousingSystem.fit` through `Placement.refresh_homes`; `FarmGrid.fitting_homes()` keeps the FITS ones.
- How: `Outline3D` (scripts/world3d/outline_3d.gd) puts those buildings on render layer 1<<11, a second camera draws only
  them into a half-size mask, shaders/outline_mask.gdshader draws the line just outside the shapes. Rests when none.
- A building's shape leaves out its contents (BuildingFill), the next-size frame, night light pools, and flat ground unless it has a yard.
- Test 680 (drops). Not done: the layout-bonus glow (`_draw_layout_bonus`) is still a footprint diamond; the mask's cost is
  not measured on a phone (a second small 3D pass while something is carried); the 2D fallback keeps the old hull line.

## 2 Dec: drawn item pictures (branch item-icons)
- Owner: the pictures in shops, crafting, "basically everything" are awful. Picked style B "bold sticker" from a sheet of three.
- Every catalog item (641) now has art/icons/items/<id>.svg, made by `python3 tools/make_item_icons.py` (needs rsvg-convert);
  drawings live in tools/icon_art/ (kit, plants, animals, goods, places), driven by catalog kind/family/shape/colours.
- `ItemIcons.of` uses the drawn file when there is one (drawn a few a frame); the 3D-photo path stays as the fallback.
- `card_icon` 80 → 92. Test 679 holds every item to a drawn picture: after a catalog change run the tool.
- Not done: the 110 collection items (`ThingIcon`, still shapes in two colours); tools/bake_icons now has little to bake;
  nothing seen on a phone; weaker drawings to revisit: rabbit hutch, stone wall, harness, watermelon.

## Main, 2 Dec: progression, the plot tray, animals grounded, PRs 36-42 merged
- Progression (docs/PROGRESSION.md): one `requires` record for items, building sizes and land steps (level, stars
  on a group or a home's animals, owned, mastery); homes grow once their animals have 3 stars, crafting stars
  need levels (gems never skip a need), land from 18x18 needs mastery stars; stars pay materials, sizes and land
  pay XP. balance_sim prints PROGRESSION and "upgrades waiting"; progression_test checks no dead ends.
- Plot tray (HudTray): a tap by hand on grass/withered/plowed shows its tool beside it, tap or drag it across the
  field, usable vehicles beside it. Welcome step 2 teaches the drag. Vehicles skip queued, seedless and
  unaffordable plots (no fuel), say "left plowed" once, the Harvester clears withered free. Tests 61, 675.
- Animals grounded on phones: ContactShades strength 0.55, an animal's patch 1.05x its body, and a sun shade
  (away from the sun, Farm3D._aim_light) where Quality animal_shadows is off. look_shot --view=name:row:col:zoom.
- Merged: PR 36 (portraits) and the stacked PRs 37-42 (workflow, starter farm, Barn, art cohesion, trees, water).
- Open: phone start-up 18-23 s (the 3D world ~9.6 s; read phone_bench REPORT start); the EU consent relaunch quit
  (plan: a debug "Test EU consent" switch); waiting on the owner's AdMob IDs; Play Console last.

## Water made calm (2 Dec, branch water-calm; owner: the ripples "look poor")
- What was wrong: a bright pool blue under a sharp, warping net of light, a hard white foam line round a pond's
  bank, blinking diamond glints, a glassy shine, and a thin pure white ring round every swimmer once a second.
- shaders/water3d.gdshader: calmer colours with a gentler run from shallow to deep; the net replaced by two
  broad slow swells of light (fewer sines a pixel than before); the bank pales and laps softly and is half
  clear; glints fewer and breathing; less shine. shaders/ring3d.gdshader: a soft pale band that fades in and
  dims at night. BuildingFill: a swimmer's ring every two seconds, wider and slower.
- Rain rings, ice and the moon's glitter are as they were. Not looked at: rain, snow, night, a phone.

## Trees with volume, leaves that stir, trunks that stand (2 Dec, branch tree-overhaul; owner: tree overhaul)
- Why crowns were flat: both sunlit tones came to full brightness on any bright leaf (`minf(v * TONE_VALUE, 1)`),
  so a crown was one colour. TreeModel: TONE_VALUE/TONE_SATURATION give real shade and paler sunlight; stronger
  SPRAY_UP/SUN/UNDER; LOBE_LIGHT darkens the creases between a crown's swells (bigger SWELL); the `umbrella` and
  `columnar` shapes data/tree_shapes.json named were never built into the sprayed crown and now are.
- Orchards: data/crowding.json tree `swell` 0.1 -> 0 (a crowded crown no longer widens into its neighbours);
  lit tops over shaded undersides are what part one crown from the next.
- Sway: TreeSpec.SWAY 0.035 -> 0.014, the trunk stands (`ModelKit.sway_all(.., false)`), each leaf stirs on its
  own beat (crown3d `rustle`). 46 tree files exported again.
- Not done: silhouettes are still close at the playing zoom; growth stages, limited trees, night and rain were
  not looked at; tests/look_refs.json not updated; not seen on a phone.

## Crops and flowers brought into the farm's family (2 Dec, branch art-cohesion; owner: one art style)
- Looked at the showcase as a whole on a 1600x720 screen: the painted crops and flowers were the loudest things
  on the farm (shown 20% stronger than painted, and brighter than a tree's crown). `shaders/painted3d.gdshader`:
  `vivid` 1.2 -> 0.94, `depth` 0.66 -> 0.6, and each plot leans a little warm or cool as trees do.
- Left as they are, for the owner: the tree crowns (approved 26 Nov; `data/tree_shapes.json` `leaf_tone` is the
  one knob), the oak and maple decorations (the same sprays at 1.25 size read as big shards), the limited trees'
  rainbow of colours. tools/look_shot.tscn shows the guided start's strip and dark over the showcase: use
  tools/store_shots.tscn (HUD hidden) for clean pictures until that is fixed.

## The Barn: one red barn from the first day, and half mended while broken (2 Dec, branch barn-repair)
- Owner: "I really hate how the broken barn looks"; picked mid-repair of three; then: its look "completely
  changed at max level", "the doors overlap with roof", "an ugly patch of land in front".
- Broken (BuildingModel._broken): a canvas tarp roped over the roof, new pale boards and gaps still open, a
  ladder on the side wall, a stack of boards and a paint can, doors a little open, the walls' paint faded.
- data/building_models.json: the Barn is red with the later levels' roof from level 1 (it was bare planks to
  level 3). DOOR_HEAD keeps every barn-style door under its eave; BuildingDress.PATH_REACH ends the worn earth
  at a doorstep. Both touch other buildings' files too (44 .glb exported again). Not seen on a phone.

## A new farm laid out, and the first hour traced (2 Dec, branch starter-farm; owner: starter farm and first 30 minutes)
- scripts/world/starter_farm.gd (`StarterFarm.SCENERY`): a lane from the farmhouse to the Barn, a rail round the
  animals' corner (the cow stands there now), flower beds by the farmhouse, a scarecrow by the field; each piece
  marked `starter`. Kept light: every piece is a tile that cannot be plowed. No shade tree (it broke test 669).
- Paths are walked over (`DecorationDef.walked_on`, `PlayerSystem._walkable`): a lane was a wall. Test 678.
- Goals: starter scenery is not counted by "own" tasks (Poppy's 12 decorations); Barley's first two hens come
  ready. Tests 676, 677. Rule tests run on an open farm (`Game.starter_scenery = false` in the runner).
- tools/balance_sim: `--first-hour --trace` lists each open goal's tasks at 10, 20, 30... minutes; the bot sells
  a piece of starter scenery when a goal needs a tile and the farm is full.
- Found, not changed (the economy's call): Welcome's 13 steps take the bot 9 minutes, and from minute 10 to 60
  nothing can be finished: every open goal waits on a harvest (strawberries are 4 hours), an animal's day, or
  coins only a harvest brings. A first crop of a few minutes would fill it.

## The guided start as a spotlight (28 Nov, main; owner's pick A of three)
- GuideArrow is a spotlight while guiding (HudGuide sets GuideArrow.spot_allowed): the screen dims but for a
  circle (`guide_hole`) round the target, a gold ring pulses and a drawn hand taps. A tap outside does nothing and
  rests the spotlight for REST_MS; no spotlight while something is in hand, behind a level-up, or before HudIntro.
- Maple's bubble (HudGuide.strip) sits bottom-left over the tools (moves up when the target falls under it), hides
  while a panel or sheet is open; pips for the steps. Well done is a short card (BookPanel.open_panel `short`).
- Check it as the owner sees it: guided_play_test with GUIDE_SHOTS and a renderer at 1600x720 (the test's header).
  That run found and fixed: Place's own tap dropping the chicken back (Placement waits for a press of its own),
  Place pushed off the inbox's edge, plow's arrow on grass behind the Hay Bale (FarmGrid.nearest_tappable).
- Open: steps 11-13 complete at once for a player who already did them (credit from `recent`); the last screen.

## 28 Nov: the owner's fixes batch
- Goal faces open on the tap's release (they shut again at once); backdrop ignores the opening tap's twin.
- Goal card: fits its content while opening (BookPanel._fit_height), task words wrap to two lines, Show me always
  does something (nothing ripe: growing, else seeds, else plow; a thing not on the farm: its Market shelf), finds
  and earnings show the way (harvest), projects have a line of their own (`say`).
- Goals credit work done earlier today when they open (GoalSystem.recent; a collected goal spends its work).
- Mailbox can't be sold (KEPT) and a lost one comes back after a load; finds with no home yet say where they wait
  and show in Collections ("finds:<family>" cards).
- Panels scroll by a drag on their cards (PanelContainers pass drags: BookPanel._let_drags_through).
- First screen (HudIntro, owner's pick III). Ads: Free gift button, Revive, coins in the Market (docs/ADS.md).
- Open: collection set cards show rings only (the items inside have pictures); a picture in the ring needs CardFace
  to draw both. The mailbox not opening on the owner's phone did not reproduce (tests open it with any tool).
- Guided start (owner's pick A): the Welcome chain is `guided` and 13 steps (data/goals.json): mailbox claim,
  Barn mend (parts from the Apple Tree step), take out and place the Hay Bale, move it, fertilize, a sure find.
  HudGuide: the strip, the arrow that comes back (HudGoals.point_only), Well done cards (Next collects), "Your farm
  is ready" at the end; only the guided face shows and ads wait for the end. New verbs claim, take_out, move.
  Left out of the owner's 19 (said why): selling crops (coins come at harvest), the Mystery Box (it opens itself),
  a helper (nothing ready to work that early), Barley's letter (his goals open at the end).

## Ready-made pieces in place of our own (27 Nov, main; owner picked all three)
- Statistics: GameAnalytics' official Godot SDK 3.2.0 (addons/GameAnalytics, GDExtension; Android arm64 and Linux
  binaries only). analytics.gd is now a thin layer: design, business, ad and error events; a remote config named
  "tuning" tunes Balance. Our REST client (signing, queue, init call) is gone. Tests 631, 634 use a stand-in SDK.
- Notifications: the Notification Scheduler plugin 6.0 (addons/NotificationSchedulerPlugin) in place of our own
  Java plugin (android/plugins/farm_notices, removed with its CI build): notices now survive a phone restart.
  Small icon: the white barn (assets/NotificationSchedulerPlugin/android). Not yet seen on a phone.
- Rain and snow: Godot's GPUParticles2D (scripts/weather_layer.gd) in place of marks drawn on the CPU each frame:
  rain streaks aligned to their fall, splash rings that grow and fade, snow in two depths born across the sky with
  a turbulent sway. Gradient pictures made in code. Lightning's flash is still a drawn rect. Not yet on a phone.

## Resolution as big mobile games do it (27 Nov, main)
- Owner, 27 Nov (picked three of four): below full scale the 3D is brought up with AMD FSR 1 (Godot's own; not in
  the Compatibility renderer), never drawn taller than 1080 px (data/quality.json `upscale`), and Settings has a
  Frame rate (Auto / 30 / 60) apart from Graphics (`Quality.fps_choice`; the player's pick wins over the level's
  and AutoQuality's caps). Not done (not picked): dynamic resolution. Test 658. Not yet seen on a phone.

## Store pictures (27 Nov, branch store-art)
- docs/STORE.md: eight screenshots and the feature graphic in `store/`, in the style the owner picked (a caption
  band over the game), made by tools/store_shots.tscn and tools/make_store_art.py from the showcase farm.
  The preview video is made by tools/store_film.tscn and tools/make_store_film.py (store/preview.mp4, not in git).
  It carries the game's own music and ambience. The icon (store and app) is drawn by tools/make_app_icon.py.
  Not done: the YouTube upload.

## Landmarks rebuilt, and the Limited tab made short (27 Nov, branch prestige-looks)
- The three prestige decorations are landmarks (`"landmark": true` in the catalog; `DecorationDef.is_landmark`).
  Rebuilt in `PrestigeModel` after the owner's "not up to the mark": fine stonework (`ModelKit.surface`'s new
  `scale`), the castle on 5x5 with a moat, an open drawbridge on chains, a keep with lit windows; the clock tower
  on 3x3, its hands turned to the farm's hour (`ClockHands`, a `clock_*` part) and its dials alight at night; the
  balloon bigger, floating (`Swayer`, a `sway_*` part). Landmarks are drawn as models of their own
  (`Objects3D.stands_alone`), since a batch runs no scripts. Looks seen by the owner as the work went; no
  separate sheet was approved.
- The Market sells them under Landmarks at the head of the Limited tab, which now shows a card a kind and opens
  a kind's varieties on a tap (`HudMarket._build_limited`). Tests 656, 657.
- Not done: the balance simulation was not rerun (prices unchanged; only footprints grew); not seen on a phone;
  the clock tower's Market picture is still slim because the tower is tall.

## Version 1 has 13 more items (27 Nov)
- 27 Nov (owner): 13 built items switched on for version 1 (data/v1.json), so something new unlocks every level
  or two up to 20: crops peppers 12, blueberries 16, lavender 17, potatoes 20, rye 21, coffee 23; trees mango 12,
  pomegranate 14, olive 16, coconut 18; animals goose 13, alpaca 16, llama 18 (their homes were already in).
  Looked at in the game; not run through the balance simulation.

## Launch plumbing (27 Nov, main)
- Analytics as GameAnalytics' SDKs do it: init call (enabled flag, server clock), queue kept on the phone, errors
  through a Godot Logger (ErrorTap) as error events, purchases as business events. app-ads.txt from
  data/ads.json publisher_id. In-app review (InappReview plugin 5.2) after level-ups 6/12/20 (ReviewAsk). Test 634.

## Purchases (27 Nov, main)
- docs/PURCHASES.md: Play Billing plugin 3.3.0, three gem packs and a starter pack on the Market's Gems tab.
  Not yet tried: needs a Play Console upload and license testers.

## Weather and the harvest (27 Nov, main)
- docs/WEATHER.md "Weather and the harvest": ripe crops spoil in weather their family can't take; loved weather
  pays 20% more (crops, trees, and since 27 Nov blooms: alone, and by share in a Bloom Garden or Orchard).
  Not done: weather does not spoil blooms (they keep their own withering).
- Winter trees (owner, 27 Nov, shown four options): keep them as they are, leaves with a small snow cap; no bare
  branches. Nothing changed.

## Rewarded ads (27 Nov, main)
- docs/ADS.md. AdMob plugin v5.1.0 vendored (addons/admob: runtime, editor exporter, core Android "ads" library;
  no samples, C#, mediation; ios/bin/package.gd is a stub so headless exports don't fetch iOS binaries).
- The gift ladder (3 commons, then a guaranteed rare) and the crop rescue; 2 rares a day at most, no gems; test ids. Test 632.
- 27 Nov: the gift ladder plays the shorter rewarded interstitial (`android_unit_short` in data/ads.json), a
  rescue the rewarded ad; either plays when the other is not loaded. Not tried on a phone.
- Not yet seen on a phone: the consent form and a test ad playing. Next: weather rescues.

## Crops painted (26 Nov, branch painted-crops, on top of trees-light)
- The owner picked painted pictures over 3D models for crops and flowers (docs/WORLD.md "Crops are painted
  pictures"). This branch does the crops on the farm: all 74, four looks each.
- Measured: 149 recipes, 8.9 MB as text, 0.5 MB zipped; a picture takes 10 to 20 ms to make on a desktop.
- Flowers on the farm are painted too (PaintedBloom: 6 kinds, single and full, bud / open / dry; 24 recipes).
- Market pictures of crops (what each gives, gathered: 74 more recipes) and flowers are painted; a harvest pops the
  card; made pictures are kept on the device; with crops painted the modelled ones lay nothing out.
- 27 Nov: the modelled crops and flowers are gone. The Bloom Garden's beds, the bouquet, heights and the art
  reference tool show painted cards; removed Crops3D, CropModels, CropForms, CropFormSpec, BloomModel, crop3d and
  bloom3d shaders, data/crop_forms.json, the exported crop and bloom files, Quality's crop_shadows. CropClock (new)
  keeps the farm's clock and a plot's stage. tools/export_plants.gd exports trees only. Older entries below and
  other docs (ARCHITECTURE, ART_BIBLE, OPEN_ITEMS, PERF_RUN, SYSTEMS_REVIEW) still name the removed classes.
- 27 Nov: plots are planted closer (owner: thinner than the classic farm games'): a row more each way, plants
  lapping over each other, half-grown plants bigger (paint_plants.py `grid`, `YOUNG`).
- Super and golden harvests are rules and words (HarvestDrops, FieldSystem), not part of how a crop is drawn:
  unchanged. A mastered crop's golden cast and a fertilised plot's bigger plants are in painted3d.
- Not measured: the size in a build, the time to make a picture on a phone, frame time.

## Trees repainted (26 Nov, branch trees-light)
- The owner asked for trees like the classic farm games' and picked the look from samples. Built into `TreeModel`:
  one crown shingled in leaf sprays, five flat tones, a trunk forking low (docs/WORLD.md "A tree is one painted crown").
- Gone: the lumpy core with see-through leaf cards (`ModelKit.canopy`, `foliage_cards`, canopy3d, foliage3d).
- Measured: tree files 16.8 MB to 10.2 MB (still four looks each); a tree is 3 draws, was 4; about 4,200 points a look,
  was about 3,600 to 6,400 by kind. Not measured: frame time on a phone.
- Falling leaves are shown in the crown's colours (FallingBits: the same curve and depth as crown3d).
- Open: a crown is never made simpler from far (its sprays would vanish), so a far zoom draws every triangle;
  two looks a tree instead of four would halve the files;
  crops and flowers are painted cards now (see above), so the finish has nothing left to do there.
