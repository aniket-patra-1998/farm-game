# Progression: level, mastery, upgrades and land

The farm level is the backbone; mastery decides which upgrades a farm has earned; coins (or gems) pay for them.
Every rule is data; this page says why each number is what it is. Checked by `tests/suites/progression_test.gd`
(no dead ends) and measured with `tools/balance_sim` (its `PROGRESSION` lines).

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
| Huge Chicken Coop / Duck Pond / Dairy / Sheep Pen | level 8 / 9 / 10 / 11, 3 stars on that home's animals |
| Huge Rabbit Hutch / Goat Pen / Horse Stable / Pig Pen | level 12 / 13 / 16 / 20, 3 stars on that home's animals |
| Huge Nursery Barn | level 12, 6 animal stars |
| Huge Orchard | level 12, 4 fruit-tree stars |
| Huge Bloom Garden | level 14, 4 flower stars |
| Bigger Beehive | level 10, a Bloom Garden (bees need flowers), 2 flower stars |
| Crafting 2 / 3 / 4 stars | its unlock level + 3 / + 8 / + 15 (recipe stars as before) |
| Feed Mill (to buy) | a Chicken Coop |

A home's stars count any animal it holds, so three chickens' first stars or one chicken's three all do; a home
kept full gets there in days. An empty home never needs to be bigger, so it waits. The Barn grows with VIP
(docs/VIP.md) and is not gated here.

## Land

| Size | Level | Coins | Gems | Stars (all) | XP |
|---|---|---|---|---|---|
| 14 | 5 | 5k | 10 | - | 100 |
| 16 | 9 | 20k | 20 | - | 200 |
| 18 | 14 | 60k | 35 | 8 | 400 |
| 20 | 18 | 150k | 60 | 15 | 700 |
| 22 | 22 | 300k | 90 | 25 | 1000 |
| 24 | 27 | 500k | 130 | 35 | 1500 |
| 26 | 33 | 800k | 180 | 45 | 2000 |
| 28 | 40 | 1.3M | 240 | 58 | 2500 |
| 30 | 48 | 2M | 300 | 72 | 3000 |

Target: the first two within about a day of income (early land is never the wall), the middle ones three to
eight days, the last ones a week or more and months of play. A free player earns about 10 gems a week.

## Measured (tools/balance_sim, 60 days, 3 visits a day unless said)

Re-run after any change: `--days=60 --style=goals|builder|casual` and `--days=120 --style=goals`. Results at
the time of writing are in the change's report; the sim's `upgrades waiting` line says why each building that
could grow has not.
