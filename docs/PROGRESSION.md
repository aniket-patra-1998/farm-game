# Progression: level, mastery, upgrades and land

The farm level is the backbone; mastery decides which upgrades a farm has earned; coins (or gems) pay for them.
Every rule is data; this page says why each number is what it is. Checked by `tests/suites/progression_test.gd`
(no dead ends) and measured with `tools/balance_sim` (its `PROGRESSION` lines).

## FarmVille's numbers (owner's pick, 3 Dec: "pure FarmVille")

- **Levels:** FarmVille's XP table to level 100 (`economy.level_xp`: level 2 at 15, 20 at 8,700, 70 at 433,000, 100
  at 1,387,500), then 74,000 a level and 5,000 more each level after.
- **Crop mastery:** each crop's own FarmVille counts (catalog `mastery_steps`: harvests for each star, counted from
  the star before; Strawberries 500, 1,000, 3,750). Trees: FarmVille's Cherry Tree (113, 226, 339 a star) for every
  tree (`mastery.tree_points`, counted from zero). Animals keep theirs (FarmVille's first star took 3 to 9).
- **Star rewards:** FarmVille's 25 / 75 / 250 XP and 500 / 1,500 / 5,000 coins; the materials (`mastery.star_parts`)
  are ours, standing in for neighbours' gifts.
- **Crafting:** on a ladder (owner, 5 Dec; our own touch, Hay Day's and Township's shape): Bakery at level 5 for
  2,500, Spa 10 for 10,000, Winery 15 for 25,000, Feed Mill 20 for 40,000; each recipe opens at the level its crops
  come (RecipeDef.level). Stars: 2 / 5 / 15 times the price and FarmVille's 6 / 18 / 27 recipe upgrades. FarmVille
  opened all three at level 25 for 100,000 (docs: the project's claude/crafting-unlock-design.md).
- **Vehicles:** already FarmVille's (2 / 5 / 10 / 15 parts, 2x2 to 4x4, past the second level from level 26).
- **Saves** from before (version 2) keep every level and star: SaveMigrations moves XP and mastery points onto the
  new tables, the same share of the way to the next.

## How the pieces tie together

- **XP, many ways in:** harvests and goals (as before), mastery stars (`mastery.star_xp`), every building size
  or crafting star (`upgrade.size_xp` x the new size less one) and every land step (`xp` in data/expansions.json).
- **Mastery pays for upgrades:** each star pays building materials (`mastery.star_parts`: 2, 4, 6 of bricks,
  nails and boards, least-held first), beside its coins and XP. Before this, homes waited on neighbours' gifts
  alone (2 upgrades in 60 simulated days).
- **Needs (`requires`, scripts/systems/requirements.gd):** one record, the same everywhere: an item's purchase,
  a building's next size (`sizes[n].requires`), a land step (`steps[n].requires`). Kinds: `level`, `stars`
  (on a group: crops, flowers, trees, animals, all, or a home's own animals), `mastery` (one thing), `owned`,
  `finds`. The building sheet, the crafting card and the Market's land card list them, ticked.
- **Gems** buy the coins (and a building's missing materials), never a need: a payer is never ahead in level.

## Building sizes

| Next size | Needs |
|---|---|
| An animal home's 2nd size | its unlock level + 4, 3 stars on that home's animals (the Nursery Barn: 6 animal stars) |
| ..its 3rd size | unlock + 8, 9 stars across all animals (the Nursery Barn: 12) |
| ..its 4th and 5th (coop, stable) | unlock + 12 and + 16, 15 and 21 stars across all animals |
| Huge Orchard | level 12, 1 fruit-tree star (FarmVille asked none; trees master on its slow Cherry counts) |
| Huge Bloom Garden | level 14, 4 flower stars |
| Bigger Beehive | level 10, a Bloom Garden (bees need flowers), 2 flower stars |
| Crafting 2 / 3 / 4 stars | its unlock level + 3 / + 8 / + 15; 2 / 5 / 15 times its price and 6 / 18 / 27 recipe stars (owner, 5 Dec: the ladder; FarmVille's were 50k / 100k / 400k at 25) |
| Feed Mill (to buy) | a Chicken Coop |

The nine animal homes have FarmVille's sizes (owner, 3 Dec), with its capacities and its materials for each
step; where FarmVille asked for neighbours we ask for a level and stars (our own touch):

| Home | Sizes (it holds) | Materials a step |
|---|---|---|
| Chicken Coop | 20, Big 40, Huge 60, Giant 80, Super 100 | bricks, nails, boards: 10, 15, 20, 30 each |
| Horse Stable | 20, 25, 30, 35, 40 | 10 each of bricks, nails, boards, harnesses, horseshoes |
| Nursery Barn | 20, 30, 40 | 10 each of bricks, nails, boards, bottles, blankets |
| Pig Pen | 20, 30, 40 | 12, then 20 each of bricks, nails, boards |
| Dairy Farm, Sheep Pen, Goat Pen, Rabbit Hutch, Duck Pond | 20, Big 30, Huge 40 | 15, then 20 each |
| Zoo (our own sizes and odds; not in the first release) | 20, Big 30, Huge 40 | 20, then 25 each |
| Winter Habitat (level 30, 90,000 coins; our own, as the Zoo; not in the first release) | 20, Big 30 (level 34), Huge 40 (level 38) | 25, then 30 each |

From the 3rd size the stars count every animal (an animal earns three, and most homes have one or two kinds a
farm of that level can buy for coins: a test holds that every step's stars can be earned so). Finer steps to the
same room cost no more in all: a home counts as one upgrade when it is fully grown and a share of one on the
way (the price climb and wear: `BuildingDef.grown`, catalog `one_when_full`), and every step pays the same XP.
A save from before keeps every home its room (`SaveMigrations`, version 4: the smallest new size that holds
what the old one held). Their looks: docs/OPEN_ITEMS.md ("Harvesting buildings").

A home's stars count any animal it holds, so three chickens' first stars or one chicken's three all do; a home
kept full gets there in days. An empty home never needs to be bigger, so it waits. The Barn grows with VIP
(docs/VIP.md) and is not gated here.

## Land

| Size | Level | Coins (FarmVille's) | Gems | Stars (all) | XP |
|---|---|---|---|---|---|
| 14 | 5 | 10k | 10 | - | 100 |
| 16 | 9 | 25k | 20 | - | 200 |
| 18 | 14 | 50k | 35 | 4 | 400 |
| 20 | 18 | 75k | 60 | 5 | 700 |
| 22 | 22 | 250k | 90 | 7 | 1000 |
| 24 | 27 | 500k | 130 | 11 | 1500 |
| 26 | 33 | 2M | 180 | 15 | 2000 |
| 28 | 40 | 4M | 240 | 22 | 2500 |
| 30 | 48 | 5M | 300 | 30 | 3000 |

Coins are FarmVille's (Homestead 10k to Farm Estate 4M; 30x30 is the English County's 5M). FarmVille also asked for
neighbours (8 to 45); a single-player farm has none, so total mastery stars stand in, set to what a three-visits-a-day
farm holds at each step's level on FarmVille's mastery counts (the sim's `stars` lines): land waits on level and
coins, and on stars only for a farm that masters nothing. A free player earns about 10 gems a week.

## Measured (tools/balance_sim, 60 days, 3 visits a day unless said)

Re-run after any change: `--days=60 --style=goals|builder|casual` and `--days=120 --style=goals`. Results at
the time of writing are in the change's report; the sim's `upgrades waiting` line says why each building that
could grow has not.
