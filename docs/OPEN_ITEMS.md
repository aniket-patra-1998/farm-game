# Open items

> Since 27 Nov (PR 29) crops and flowers are painted pictures (`PaintedCrops`, `PaintedBloom`, docs/WORLD.md); `Crops3D`, `CropModels`, `CropForms`, `CropFormSpec`, `BloomModel` and the crop3d and bloom3d shaders named below are gone. What follows is the record of that time.

Kept in the order we agreed: stress round done first, then visual detail, then the farming-core roadmap.

## From the test map (2 Jan 2027)
- The week's tasks (`weekly_week`), a landmark's materials from orders (`LandmarkSystem.day`) and `goal_recent` start anew on
  any other day or week, a clock set back too; every daily limit only goes forward (`day_turned`). Small: an internet clock
  (TrustedClock) already stops most of it. To settle: weeks forward only, as days are.
- The full break of the 3D farm (about 2,000 functions, hours), and tests for the screens' blind spots (docs/TEST_MAP.md).

## The grown farm (1 Jan 2027, the owner knows)
- A player who fills animal homes earns about 290,000 a day, twice the older bots, and is level 20 on day 9 (docs/BALANCE.md).
- From day 60, with three visits a day, one day in four has something to buy at 1 to 3 visits' income; the farm holds 4 to 5
  million. Its upgrades wait for bricks, nails and boards while about 340 special parts lie unused. Picked: a parts swap at
  the Barn (version A; put off by the owner, 2 Jan: "let's not do part swap now"). After it: the Clock Tower in stages; a golden finish for full buildings (later).

## Before launch: the must-do list (owner, 3 Dec)

**Google Play (the owner's, in Play Console)**
- Closed test: at least 12 testers opted in for 14 days in a row before production access can be asked for
  (personal accounts made after 13 Nov 2023); then a few days of Google's review. Start recruiting first.
- Store paperwork: the privacy policy is live at https://farm-game-packs.pages.dev/privacy/ (updated 3 Dec); the
  answers for Data safety, content rating and target audience are in docs/PLAY_FORMS.md.
- Store listing: icon, feature graphic, phone and tablet screenshots (tools/store_shots.tscn), descriptions.
- Money: the Farm Pass product (`farm_pass_month`), AdMob live (the owner's phone added as a test device first),
  the publisher id in data/ads.json for app-ads.txt; one real purchase, restore and refund tested.
- Target API: 36 (Android 16) is required for new apps; export_presets.cfg already targets 36.

**The game (ours)**
- Cloud save: built (3 Dec, docs/CLOUD_SAVE.md); waits on the owner's Play Games setup and its game id, then a
  two-phone test.
- Real phones: a cheap Android, a mid one and a tablet: frame rate, heat, battery, memory, start time, download
  size. Watch the new interface's sky strip and glint (PR 48) there.
- Clock cheating: guarded (3 Dec, TrustedClock: the internet's time); to watch on a phone: a first start and a resume
  after a long sleep.
- Ad consent: confirm Google's consent form shows in the EU and UK on a release build.

**Ads: more from them without hurting play (suggestions, owner to pick; docs/ADS.md is today's system)**
- Mediation first (no change to play): let other networks (AppLovin, Unity, Meta...) bid for each view through
  AdMob mediation or AppLovin MAX. Needs the owner's accounts with those networks.
- Built 3 Dec (docs/ADS.md 4-7): speed-ups, doubling, a full tank, and the Farm Pass skipping the ad. Left out: a
  second Mystery Box spin (the gift ladder pays boxes).
- Keep out: interstitials, banners, app-open ads.
- Measure before raising caps: ads per daily player, share who watch, day-7 retention of watchers against
  non-watchers (the `ad:*` analytics events exist).



## Crowns
- Crowns as one picture on mid (CrownPictures) for speed: shape the same, its light and its shadow not yet.
- What trimmed crowns save, in milliseconds, and whether low pays for the strips it never draws (its hedges and pines): the
  next phone run (review of PR 229).

## Speed
- `YardTurns.FULL` and `SHOWS` are the same on every phone; a weak one could have fewer (Quality), once a phone run says what
  homes cost there (review of PR 231).
- The first young one of a kind in a habitat's show is made in 3.6 ms (its file is read then), later ones in 0.3: read them
  while the farm opens.
- Posing an animal (about 60 us at 60 frames a second, 16 of them a frame) is now most of what homes cost: its bones are
  added up in script (`AnimalBones._add_up`).
- No probe opens a card list of thousands: test 374 counts the cards made, not the time. A scene in `ScenePlayer` with a full
  Storage would hold it (review of PR 226).

## Orders (5 Dec; docs/ORDERS.md)
- Phase 2: the Wagon (FarmVille's co-op job alone: a big order every three days from rank 3, gold, silver and
  bronze by how fast; medals drawn on the options sheet). Phase 3: neighbour hearts (each neighbour's own gift).
- The order board standing on the farm by the farmhouse, a crate mark over a field whose harvest goes to an order,
  the rank decorations at 5, 10, 15, 20 (new looks: a sheet first).
- A legendary order asking for a bred coat; a notice when a crate fills.
- The balance sim's orders player (two or three orders a day): idle days down, earnings within the audit's targets.

## Breeding (5 Dec; docs/BREEDING.md)
- The chicken line's second trait: the egg colour a hen lays, as coloured Mystery Eggs (the line is in, with feather
  colours and patterns).
- The other Love Potion sources of the design: the login's seventh day, a neighbour's weekly gift, the Farm Pass
  (every tenth free tier, every fifth premium) and its free seasonal or weather father every third month.
- The book's 80th milestone: a father of the player's choosing. The Flock Book page itself (patterns down, coats
  across). The reveal moment for a new coat (now said in the stall and a message).
- The balance sim's breeding player: a free player finds a new coat at least every few days.
- The balance sim's VIP player; and level 20 comes on day 9 to 11, against a target of 14 (outside audit, 30 Dec).
- A session probe run with every home full of patterned animals, and the Firebase phones.

## Parked ideas and open looks (owner, 27 Nov)
- **The Ecosystem (parked by the owner, 27 Nov).** Once the Goat Pen, Dairy Farm, Chicken Coop, Beehive and Duck
  Pond are all at their biggest size they can be joined into one special building, after real integrated farms:
  the round duck pond in the centre with a footpath ring, the four homes at the four corners with their yards,
  one boundary round it all, so it reads as one connected place and not five buildings side by side. Decided so
  far: 7x7 tiles, two benefits of its own (compost: fertiliser with each collection; bees: fields near it count
  as pollinated), no barn added. Not decided: cost, whether it can be split back, first release or after. Found
  while sketching it: at 7x7 with a pond that size the homes come out at about 60% of their size alone; homes
  bigger than today need about 9x9. No look has been approved and no game code exists. The write-up is in the
  claude.ai project (`claude/ecosystem-concept.md`).
- **A deeper Farm Pass (owner, 4 Dec: later).** A recurring pass that runs itself month after month with no
  hand work: seasons, themes, rewards and the grand prize made from data and rules (the catalog's limited and themed
  items in turn), not authored by hand each month. Today's pass (30 tiers of 75, the bonus chest, the Farmhand and
  5th-task perks, the grand prize given as a baby) is the version for now.
- **The Water Wheel (parked by the owner, 4 Dec).** FarmVille's 2011 building: harvested once a day for Watering
  Cans (for Mystery Seedlings, 8 cans a tree), built in five stages from Axles, Gears and Ropes (stages 1-2 the
  kit; stage 3: 4 of each, 1 can a day; stage 4: 16 of each, 2 cans; stage 5: 30 of each, 3 cans; 150 parts in
  all), bigger and grander with each stage; visitors could harvest it for a chance at a can. In FarmVille the
  parts came from friends' gifts. Fits what exists: cans, seedlings, neighbours' gifts through the inbox, staged
  builds. To decide: the pace (FarmVille's three steps, or two more levels of our own for 4 and 5 cans), where
  parts come from (gifts only, or also a small chance from its own harvest: our own touch), and its five looks
  (a sheet first). No code or look yet.
- **Animals in the painted look (waiting on the owner).** A sample was shown (flat tones, no gloss, richer colour,
  bodies and motion untouched). To fix before building it: browns turn orange under the colour boost, and the
  tone edges are patchy on round bodies. Wild birds were not in the sample.
- **Left over from the painted trees, crops and flowers (pull requests 28 and 29):** a crown is never simplified
  from far; a tree still has four looks where two would halve its files; a flower's bud has not been looked at in
  the game; the kept-pictures cache (`user://painted`) has only run on a desktop; frame speed with painted crops
  has not been measured on a phone.
- **Winter extras (parked by the owner, 5 Dec).** Two touches for after the winter snow: on a windy winter day a
  puff of snow falls from the trees; icicles hang along the roof edges (new art: a sheet of options first).
- **Weather finds, the rest (parked by the owner, 5 Dec; the design: claude.ai project
  `claude/weather-play-design.md`).** Built: the snowflakes that drift down in snow (SnowDrift). Parked, their first
  looks not liked: snowballs and a Snowman that gives a daily gift till the thaw; an ice hole on frozen ponds
  for winter fish; frogs and snails in the rain; mushrooms after rain; fallen branches after a storm (wood for
  upgrades). Each needs a new look shown first.

## Performance (stress round, part 2)
- Draw calls on the max farm: about 2,800 (was 8,000; the woods are baked per area and yard animals thin out
  when zoomed out). Next biggest: buildings (~45 surfaces each); use `tools/perf_probe` census to find them.
- Saving: a queued save now copies the farm (about 11 ms on the full-barn stress farm, was 25) and writes on a thread; pausing/closing still saves before returning.
- Off-screen free animals still think every second frame (cheap); building yards already throttle.
- 2D world in 3D mode: measured at 350 of 7,400 nodes, nothing per frame (the overlay and taps use it), so it stays; revisit only if memory matters.

## Ground: done
Meadow variety and bare earth, stronger lawn edge (mown border, earth lip, contact shade at the wall), forest floor under
the woods, worn dirt / shaded brick / stepping-stone paths, footprints and wheel tracks (Trails), pond and fountain banks.
Left as is: buildings already stand on a stone footing with contact shade and worn ground, so no extra berm; farmland keeps the plot soil material.

## Ponds in the new art (owner, 17 Dec)
- Next after the duck pond moments: bring every pond's own things (the Duck Pond and the small pond: kerb, bank,
  reeds and cattails, lily pads and flowers, the bridge, the lodge) in line with the new art (smooth
  animals, the anime water, the painted plants). A sheet of options first. The owner's motto for these: "do
  whatever is feasible very well", not hyperrealistic.

## Art (docs from the procedural art plan; checked against the code, all its findings hold)
Order: P0 fixed daylight showcase baseline -> P1 tree silhouettes (6-tree pilot: oak, mango, apple, willow, pine,
one fruit tree) -> P1 flower-bed and shrub compositions -> P1 ground tuft/flower variants and patches ->
P2 prop silhouettes -> P2 lighting calibration -> P3 distance simplification.
Rules we keep: no more balls to fix blobs; measure each step with the stress probe; no gameplay data, ids,
footprints or save changes; deterministic seeds; keep MultiMesh/bake.
- Vehicles: done: sizes and weights per kind (Combine ~1.9x the Tractor's width, garage doorway fits two at their own sizes), VehicleRun drives the field (wheels and reels turn, springs, dust, smoke, tracks laid lane by lane). The work itself happens as it drives (VehicleWork: each plot is worked, fuel burned and paid for as the vehicle passes it). Not yet: engine sound loop, implements (plow blades, seed drills) and a look pass on the models.
- Decoration detail kit (ridge caps, lanterns).

## Systems
- Save validation (SaveValidator, `add_object` invariants, migrations test).
- CI: fail on import errors, read-only permissions, SHA-pinned actions; README sync; Android export preset.
- HUD split, PlacementSystem, game.gd persistence module.

## Balance (the numbers)
- Done: every number in `data/balance.json` read through `Balance`; weather as steady seasonal spells; `tools/balance_sim.tscn`
  and docs/BALANCE.md (baseline, findings).
- Done: pace retuned to "slower, FarmVille-like" (level 20 in ~14 days at three visits a day, ~28 at one) via
  `economy.level_xp`; the bot buys land, trees and animals and has a per-visit action budget.
- To tune next: the coin sinks (land costs, building prices, crafting) once the bot buys buildings too; coins still pile up.

## Farming core
- Done: feeding (docs/FEEDS_DRAFT.md, approved): `FeedSystem`, five feeds from harvests and trees, tastes, one effect per
  feeding, hunger (-15% coins, never none; data/balance.json feeds.hunger_penalty), the Barn's stock, the farmhand feeds; the action registry
  (data/actions.json) so every action is offered to its helper.
- Postponed by the owner (look at later): quests (data/quests.json: missions across all systems, rewards, the counts ribbons use).
- Layout synergies (AdjacencySystem, data/synergies.json): done for orchards and animal homes (coins). Open: bloom gardens, same-crop plots, crafting beside crops, paths and decor, XP boosts, a tag on the farm outside placing.
- Boosts per home (HomeBoostSystem, data/home_boosts.json): done (feed chance, golden luck). Open: more boost kinds.
- Feed Mill (crafting building, bushels to rich feed, data/catalog recipes `feed_mill_recipes`) and dogs (find family + Dog House; dogs add +3% each to gopher finds, cap 50%) are done; the Nursery already existed. Dogs do not dig up finds of their own; the Feed Mill and Dog House have only code-drawn looks so far.
- Queen Bee is now a find (family `queen_bee` in data/finds.json: conditional trigger, pity, grants a queen to the Barn). Birds and collectibles are still on their own system (own pity, collection book, ribbons); moving them is open.
- Feeding look and feel done: hungry animals wear a bubble, a fed one hops and says what the feed did (tests 185). Done since: the look-test tool (`tools/look_test.tscn`, record in `tests/look_refs.json`) and the central Feedback service (`Feedback`, data/feedback.json). Feeding still needs a balance pass in the simulator (animals and hunger are not in the bot yet).

## Joined structures (fences, hedges, walls, paths)
- The 2D fallback world still draws them as separate straight tiles (no joins); 3D is the real game.
- Hedges sway again (paint3d/canopy3d read each instance's own foot, so MultiMesh pieces sway on their own beats). Gates (a swing gate in a straight run) and tall close-board fences exist as fence styles (`style` in the catalog).
- Not yet: drag to draw a whole line (done for fences, see links tests), the 2D fallback joins, joining to building yards and pens, corner posts shared with neighbouring paths' edges. Old saves keep their `flip` field; it's ignored for these.

## Animal rendering rework (perf probe, 2026-11-12)
Done: animals were already one skinned mesh each; they are now one painted surface (the shared `ModelKit.coat()`; each part's colour and shine ride in its vertex colour and alpha, `paint3d` `shine_in_alpha`) plus the contact shade. Animals went from 3 mesh instances and 4-5 surfaces to 2 and 2; the showcase farm from 3,016 to 2,710 draw calls (animal meshes 576 to 384). Thin parts (legs, ears, tail) now cast a shadow too, so the shadow pass has about 5% more triangles. Open: the contact shades are still one draw per animal; a shared MultiMesh for them would save about 190 more on that farm.

## From the code review (2026-11-12)
Fixed: a signal connected every frame in `AmbientLife`; `day_number()` now turns over at the player's local midnight; animal and tree collects no longer feed the crop collectible pity; clock set back is mended on load (timers shift by the skew); `level()` is cached; saves go through a version chain (`SaveMigrations`); crops rebuild only when something changed (growth drawn in 12 steps); a "while you were away" line (ripened, withered, ready; `AbsenceReport`).
Checked and already fine: loose animals are not animated off screen (`Animal3D.animate` returns early outside the view).
Open: Android local notifications when crops ripen (needs an Android plugin and a permission flow; the away line is the in-game half); crops grown continuously by the shader instead of in steps (custom data is full: colour and richness; needs a second data channel); O(size²) free-tile scans in mass sell (not in the perf probe yet).

## Interface
- Portrait phones: the interface is landscape only for now (docs/UI.md); a portrait layout is a later pass.
- Neighbour bar: a placeholder quick bar until there are neighbours (with the social feature).

## Decorations at scale (measured 2026-11-15 on a 30x30 farm of 16 kinds of decoration; branch `decor-look`)
Done: standalone decorations are drawn in batches (`DecorLayer`: one MultiMesh per part of a look per 12-tile
region; `Instancer.pieces_of` takes a model apart; the grass and stones round each are six shared looks), a plain
decoration's key is made cheaply, a big farm finishes building (the build budget counts building only), and
decorations that never vary are built once, not in eight looks.
Measured, once built (before -> after): 100 decorations 350 -> 170 draws; 300: 1,098 -> 183 draws, 1,786 -> 727
nodes, built in 9.3 s over 48 frames -> 0.3 s in 1; 700: 2,610 -> 433 draws, 4,136 -> 1,696 nodes, 634,000 ->
451,000 triangles, a change on the farm 17.9 -> 9.3 ms of script (the farm's whole budget is 2,250 draws).
Open, in order of what it buys:
- Done since: what one change costs on that 700-decoration farm went from about 40 ms of script to about 8 ms.
  The whole field was laid again after every change (now only the plots whose tile holds something else:
  `Game.tiles_revision`, `objects_updated`), the hidden 2D layer placed and redrew every piece (17 ms -> 2), and
  the ground and the fences looked again though nothing had moved.
- What is left of a change is the 3D layer looking at every thing (4 ms at 700) and the occupancy being rebuilt
  (1.5 ms): to go lower, a change has to name its thing (`objects_changed` carries nothing; things are plain
  dictionaries changed in place in 35 places).
- The timer's look each second at trees and buildings still runs in one frame on this branch (spread over
  frames on `building-look`, not merged).
- A simpler far version of each decoration (they average about 650 triangles and are small on screen zoomed out).
- Trees that are decorations, the bridge, buildings and animals are still a node each; the same layer could draw
  whatever of those stands still.
- Decorations made as files (docs/ASSETS.md), as animals, trees and the farmer are.
## Buildings and their panels (measured on the showcase farm, 2026-11-15; branch `building-look`)
Done: what a change on the farm costs in script time went from about 35 ms to about 8 ms (the hidden 2D layer no
longer places and redraws its pieces in 3D; fences, neighbour masks and the ground's shade are redone only when
something comes, goes or moves); the timer's look each second is spread over frames; a tapped building opens as a
small sheet that is built once and refilled.
Open:
- The full building panel (the sheet's More), and the crafting and Barn panels, are still thrown away and built
  again on every refresh (about 23 ms for a dairy). Make them update in place like the sheet, and restyle them to
  match it.
- The 3D look at everything after a change is still about 7 ms (every thing's key is made again). To cut it further
  the game has to say which thing changed (`objects_changed` carries nothing).
- The 2D layer still keeps a hidden piece per thing (224 on the showcase farm). Removing it altogether touches
  placement and taps.
- The sheet covers the building it is about and overlaps the bottom bars: move the camera so the building sits
  above it. Its Move, Turn and Sell are words, not icons yet.
- Crafting buildings (bakery, winery, spa, feed mill) have the smaller footprint but not yet their own identity
  and countable upgrades.

## Feel (branch `feel-upgrades`)

- Done: a swipe's plots climb a scale and count up over the finger ("x7"); the farmer's jobs of one kind done in a
  row climb the same scale and say their count every fifth (Balance `feel.*`, `Feedback.moment(name, step)`). The
  Next ready button (beside the zoom buttons, with a count) travels to the nearest ready thing not yet shown. While
  you were away is a card of rows that each go to their thing (`AwayCard`, `AbsenceReport.items`). After 20 s with
  no touch the interface fades away until the next touch (`feel.idle_view_seconds`, 0 turns it off).
- Already there before this branch, so not redone: coins and stars fly to the top bar and the coin counter rolls.
- Open: numbered markers on the farmer's queued plots (they are outlined, and a tap takes one back out, but
  carry no number); the streak and the swipe notes have been tested but not heard on a phone; the idle view and
  the camera's journey have not been watched in motion; the away card's "hungry" and "stray" rows use a barn and
  a star for their pictures.

## Seasons, progress and life on the farm (branch `feel-upgrades`)

- Done: seasons on the real calendar by region (`Season`, `data/seasons.json`, Balance `seasons.*`): the monsoon,
  home seasons for every crop, off-season crops sell for more and wither sooner (seed shelf says so), rain waters
  growing crops (+10%), a forecast under the clock, a lawn coloured by the season, the region in Settings.
- Done: a mastered crop's plants stand fuller with a golden cast (the plant's fourth instance value); the farmhouse
  gains a wing, a second storey, then a balcony and flag at the farmer's levels 10, 20 and 35.
- Done: animals sleep at night and a rooster crows at first light on a farm with chickens; a home that eats has
  a feed trough in its yard, full when fed and bare when hungry, and hungry animals look about instead of grazing.
- Open: fruit appearing one piece at a time and falling when picked (trees are drawn from files with a ready and a
  bare look: it needs new tree art); a hungry animal walking to its trough (yard animals stray only a little from
  their place); heads at the windows drooping at night; collections and ribbons shown on the farm (a trophy, a
  plaque); crops looking tired in summer heat; the season's lawn follows a changed region only at the next
  start; the seasons' numbers (1.5x, half the ripe time, +10% for rain, from level 6) are first guesses, not
  yet run through the balance simulation; the weather is the game's own, made from the date, not the real sky.

## Finds, reveals and smooth growth (branch `feel-upgrades`)

- Done: a crop's luck is decided when it is planted and kept with its plot (`FieldSystem._hold_luck`,
  `HarvestDrops.decide_drop`/`give_drop`, `FindsSystem.decide`/`give`); a ripe plot that holds a find glints in its
  rarity's colour (`Glints3D`); every find, on a plot or on a thing, is said by one burst with one colour, size and
  chime per rarity (`Game.found`, `Game.found_on`, `FarmGrid.show_find`, `Feedback.rarity`, data/feedback.json).
- Done: a mystery young one shakes three times and opens into what it was (`Objects3D.hatch`), named in its
  rarity; a Mystery Egg and the Mystery Box open the same way over the panels (`RevealCard`).
- Done: a crop's life is one smooth change: each stage starts at the height the one before ended at, the ripe plant
  is drawn from three-quarters grown with green fruit that colours up, and a ripe crop wilts over the last 40%
  of its time (crop3d). A tree's fruit grows on the tree, one piece at a time, by the farm's clock (fruit3d,
  `Objects3D.ripen`); trees are one model each now, not a bare and a full one.
- Open: a crop left to wither loses what it held, and the luck spent on it is not given back; the withered crop
  is still its own model, taken up at the wilted plant's colour and lowness (a small change, not a blend);
  blooms still change picture when they open and when they wither; picked fruit does not fall and bounce; the
  shake-open of a mystery young one, the glints' twinkle and the reveal have been seen in stills, not in motion;
  in the 2D fallback view (not what ships) there are no glints and a mystery opens at once.

## Blooms and the Bloom Garden (branch `feel-upgrades`)

- Done: each of the six blooms is its own flower (`BloomModel`: a rose's layered cup, a tulip's egg, a daisy's
  rays, a sunflower's disc, a lily's recurved star, an iris's standards and falls), with its own leaves. A bloom
  fills its tile (`data/scale_guide.json`: 0.85-1.1 tiles tall) and is mostly head. A Single Bloom is its
  flower and a smaller one beside it; a Full Bloom is a tall bunch of five in a rosette of leaves, built to
  stand inside one tile (`FULL_*`), its heads lighter (`_head`'s `light`). Petals and leaves are smooth shared
  blades that carry their own colours: foot to tip, a darker crease or a lighter vein (a tulip's warm foot, a
  lily's pale throat, a sunflower's orange-to-yellow rays, a rose's light rims). A bloom is one surface, one
  draw. Nothing in a flower is ruled: stems are bent tubes, heads look a little their own way, petals and
  leaves each sit, tilt, measure and twist a little differently, a rose's petals follow a spiral, and each flower
  takes its own tone of the kind's colour (`TONES`), which is painted softer than the catalog's (`SOFT`). Light
  wraps round petals and leaves and they never shine (bloom3d's `light`). Its whole life is its shader's (bloom3d): heads start as closed green buds and open at their turn, and
  a Single Bloom left too long yellows, browns and bends over the last 40% of the time it may stand ready. One
  model per bloom, never rebuilt (`Objects3D.ripen`); a garden's blooms are planted once, smaller, as a bed. The
  Bloom Garden has a white picket fence and its arch from the first size.
- Done: blooms are made ahead of time as files like trees (`art/models/blooms/<id>.scn`, four looks each,
  `tools/export_plants`; `Objects3D.bloom_look`): a bloom on its own comes from its file, one crowded by
  neighbours is still built once in code, as a tree is. Ripening and wilting times are a material's own, shared
  by everything on the same cycle (`Objects3D.timed_material`), not per-instance shader values: the renderer
  holds only 4,096 things with those, and CI's screenshot run on a full farm went over it.
- Open: a Bloom Garden's blooms are still built in code, as an Orchard's trees are; petals shade but have no
  speckles (FarmVille's tiger lily); a Full Bloom of
  sunflowers is 2,950 triangles (the heaviest; the test's limit is 3,100); the Bloom Garden's ground is plain soil, with no
  raised beds or paths between rows; only the six flowers the catalog has (FarmVille had dozens).

## Crafting: recipes, pictures and the menu (branch `feel-upgrades`)

- Done, recipes and balance: Bakery, Winery and Spa each have 15 recipes over four stars (4, 4, 4, 3, by what
  they are worth), made only of what the
  first release grows and raises (`data/catalog/recipes.json`); FarmVille's recipes that need other crops are
  kept there as planned, for when those crops come. A new catalog class, Ingredient
  (`data/catalog/ingredients.json`): eggs, milk, goat milk, wool, feathers, truffles, honey, ten orchard fruits
  and five cut flowers, dropped when collecting from animals, the beehive, trees and blooms once you own a
  crafting building (`crafting.produce_chance`), held with the bushels and used by recipes like one. A good's
  price, fuel, XP and time rise with its star (`recipes.markup_per_star`, `fuel_per_recipe_star`,
  `crafting.craft_xp_*`, `craft_hours_by_star`); every star's goods sell for more than any below (tested).
- Done, pictures: every good and every produce is a small 3D model (`GoodsModel`): a good is its recipe's
  `shape` in the colours of what goes into it, produce its own shape; ItemIcons pictures them and the CI baker
  covers them.
- Done, the menu (`HudCrafting`): three tabs, built from the menus' shared pieces (CardList cards, a strip that
  tells about the card picked, `UiKit.count_row`, the panel's buttons). Make: the slots as cards with a bar and
  the time left (kept up to date; a craft that finishes with the panel open lands in Goods), the recipe picked
  (what it gives, each ingredient as have of need, Make or the missing ingredients for gems), every recipe as a
  card (tap to pick), the next star. Goods: the goods as cards; the one picked is sold or used, and Sell all.
  Pantry: what is held, and the Farmers Market as cards (a tap buys one).
- Open: the new numbers (produce chance, markups, craft times) have not been run through the balance bot; the
  feed sacks differ only by colour; goods are only pictures (nothing shows on the building or flies to the
  shelf when a craft is done); the planned FarmVille recipes return with the crops exercise; sunflower blooms
  give no produce (the crop already gives sunflowers); making a recipe is two taps (pick its card, then Make).

## Buildings: the storybook redesign and the building rules (branch `feel-upgrades`, pull request 9)

The rules are in CLAUDE.md (four types: decor, crafting, harvesting, storing). Done for the four crafting
buildings (Feed Mill, Bakery, Winery, Spa), and held by tests (`world3d_test` test_385, 387; `assets_test` 388):

- Four levels, a look each, 1 to 4 slots; the 15 recipes are spread 4, 4, 4, 3 by what they are worth (the Feed
  Mill's ten: 4, 2, 2, 2), and times, prices, XP, fuel and level costs are retuned for four tiers.
- Animated parts 0, 1, 1, 2 by level, each a machine you can see standing still, moving only while crafting:
  the mill's sails (level 1's are broken) and grain chute, the bakery's oven (fire and smoke) and roof chimney,
  the winery's press and tap, the spa's boiler and fountain.
- Storage parts 1, 1, 2, then 2 or 3, with four looks (empty, a quarter, half, full): the mill's silos (three
  when maxed; a glass up the side; a full one runs over), the bakery's and spa's stalls, the winery's casks
  (kegs drawn off them).
- Every state is a named part of one model per level (`BuildingDress.when`: `when_working_true`,
  `when_fill_2`...), switched in place; nothing is built again when a craft starts or finishes.
- They ship as glTF files through Godot's importer (`art/models/buildings/<id>_<level>.glb`, and
  `<id>_site_<stage>.glb` for the building going up; `tools/export_buildings.tscn`), tied to their builders like
  the plants. Only the level or stage that stands is loaded. They draw with the master shader (which now
  carries the wall patterns and per-part shine) and the kit's shared glass, light pools and shade; what moves
  is a named part the game starts (`smoke_3`, `spin_55_2`). At the top level, crafting and full, they are 8
  draws (the budget, back from 10) and under 6,000 triangles. To fit: the Spa's pool is still painted water,
  the oven has no fire of its own, and the boiler's steam rises from the pool only.
- A maxed building has gold roof edges and a gold band; its gold star floats over it, turning, with a glow
  (one shared layer for the whole farm: CrownStars, docs/WORLD.md).
- The Spa is a round bathhouse under a dome (the tower body the mill uses, broad and low).

Harvesting buildings (2026-11-17; rules in CLAUDE.md, held by `assets_test` test_389):

- All twelve have two sizes now (the first and the last of what they had, names kept; the Pig Pen and the
  Beehive gained a second). A farm saved with a bigger size is brought down to the second.
- 3 Dec (owner: FarmVille's progression as it was): the nine animal homes have FarmVille's sizes instead, the
  coop and the stable five and the other seven three (docs/PROGRESSION.md "Building sizes"). The sizes between
  each add one thing (a lean-to, a second house, a silo, a storey); the biggest is one grand house with an upper
  storey and, beside it, its crown tower (the house's own walls, window and roof on a stone foot) carrying a
  gold weathervane of the home's animal (`GoldVane`: its Market picture in gold, hung by the game on the file's
  `vane_<animal>` mark, turning with the wind, a band of light and glints crossing it), in a white picket
  fence with a stone court and two lantern posts. Each biggest has a life of its own: feathers (coop), a
  pennant (stable), a tolling bell (dairy), smoke (sheep), birds (goats, rabbits), a jet in the
  water (pond, which grows with each size), a turning mobile (nursery), a whirligig (pigs). 8 to 10 draws full.
  The orchard, the beehive and the bloom garden keep two sizes. Not seen on a phone.
- All twelve are redesigned and shipped as glTF files, a file for each size and construction stage: one
  storey, then two with gold roof edges and a star; a rough yard with two hay bales; windows lit at night; a
  ready part with four looks (eggs, milk cans, honey pots, wool, truffles, oat sacks, feeding bottles, fruit
  crates, flower baskets). The Beehive is one hive on a stand (two tiers at size 2), the Duck Pond's house
  stands on stilts with a second on top, the Orchard and Bloom Garden have a shed and a pavilion at the back
  with their plants in front. Full, they are 4 to 8 draws.
- Night: nothing is hidden. The animals sleep where they stand in the yard, as before (the first plan, to
  take them indoors, darken the windows and raise a "zzz", was dropped on 2026-11-17).
- Not checked on a phone.

VIP and vehicle rust (2026-11-17; docs/VIP.md, docs/RUST.md, `vip_test`, `rust_test`, `assets_test` test_390):

- Built: the VIP system (points from the login streak and gems, 15 levels, active time, the 1 to 2 multiplier
  on home boosts, layout bonuses and the collection chances), the Barn's 15 VIP looks with its badge and its
  VIP page, and vehicle rust (pace, fuel and area, repair, parking after a job, the rust in the paint, the
  lines and the Repair button on a vehicle's card).
- Still to build on VIP: rare-quality crafted goods and rare babies in the Nursery Barn (new rolls on the same
  multiplier); a way to finish a repair at once with gems.
- The Garage unlocks at level 22 and the Tractor at 12: until 22 a vehicle can only stand outside, at the
  faster pace. To decide: unlock the Garage with the first vehicle.
- docs/PLAYER_EXPERIENCE.md part 4 ("a fair economy") was written before VIP: its targets are a free
  player's. The balance bot does not yet play a VIP 15 farm beside the free one.
- Not checked on a phone: the badge at farm zoom, its halo at night.

Open:

- Storing buildings (2026-11-17): the Barn, Garage and Garden Shed keep their sizes and what they do; their
  looks are redone in line with the others and shipped as glTF files (`assets_test` test_390). The Barn gains
  a look for each of its five sizes (a silo at 2, a second storey at 3, a second silo at 4, gold and a star
  at 5).
- Decor (no upgrades, a yellow light at night) is not brought under the rules yet: the Farmhouse, Log Cabin,
  Gopher Garden and Dog House still have the older shapes and are built in code. Open questions for it: the
  Gopher Garden and Dog House have four sizes today, and the Farmhouse grows in stages.
- The plants' files (trees, crops, blooms) are still Godot scenes with shaders of their own, not glTF with the
  master shader; `tools/asset_lint` and the per-type import scripts docs/ASSETS.md names do not exist yet.
- (Before the crafting ladder of 5 Dec.) The balance bot (30 days, three visits a day, 2026-11-16) reaches level 25, where crafting unlocked, on day 25
  with about 670,000 coins, earning about 2,000 coins an hour by then. It does not buy or use crafting buildings,
  so the crafting numbers are checked by a table only: a craft gains 340 to 530 coins a slot-hour over its
  ingredients at every star. Teaching the bot to craft is open.
- A building under construction is drawn as a square frame even when it will be a round tower.
- The moving parts have only been checked in still pictures, not on a phone, and the file buildings' windows
  have not been looked at by night (a test holds that they are the kit's glowing glass).
- The code review workflow runs for pushes to main; on a branch it is started by hand.
- Animals' walking still looks unconnected to the ground (not started).
