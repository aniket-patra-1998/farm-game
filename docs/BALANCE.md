# Balance: where the numbers are and what they do

All tuning numbers live in `data/balance.json` (chances, gaps, timers, payouts, caps, costs, weather odds) and
are read with `Balance.f/i/a/d("section.name")`. `tests/suites/balance_test.gd` fails if code asks for a key the file
lacks, or the file has a number nothing uses. FarmVille's real rates were never published, so most values are
our estimates; a `note` says what each is and where a claim about FarmVille was made.

## Try a change before shipping it
`godot --headless --path . res://tools/balance_sim.tscn -- --days=14 --visits=3 --seed=1 [--set=harvest.golden_chance=0.01]`
plays the real game with a tidy bot (visits a few times a day, harvests everything, replants the best crop that is
ripe and not yet withered at the next visit, plows as coins allow) and prints per-day level, coins and drops, the
drop rates the real rolls give over 100,000 harvests, and the weather's shares and spells per season.

## Merging two homes, and the player who fills homes (1 Jan 2027)
The bots kept their animals loose, so the audit never saw an animal home work. The `keeper` is a builder who fills,
feeds, collects and grows homes, and merges (`--with=merge_homes` turns the switched-off feature on). 180 days:
- Filled homes double the income: about 290,000 a day from level 25 on, against 150,000 to 170,000 for the builder. Level 20
  comes on day 9 or 10. Prices that follow income (wear, upgrades) keep up; idle coins stay under target.
- Both homes are ready on day 76 and 83 (two seeds, three visits a day), and on day 150 with one visit a day.
- At 40 of each material the egg came 23 to 88 days later, and never with one visit a day: only about 20 of each are
  found in a month then, repairs take some, and the finds are shared with the special parts of every building
  owned (40 to 70 of each of those lay unused). At 15 of each it takes 5 and 10
  days, and 15 and 38 with one visit a day.
- The two homes bring in about 16,000 a day after repairs, the Poultry Farm about 44,000 (three baskets keep the
  night's rounds). It also finds a farmhand about every third day.
- Its price is 750,000 (the owner, 1 Jan; was 500,000, earned back in 14 to 20 days): earned back in 22 and 32 days
  (two seeds), 44 and 53 with one visit a day.

## The audit of 27 Nov (owner: "not too easy"; helpers scarce, ads a capped second route)
Applied: levels 6 to 20 take 25% more XP; a new player keeps economy.keep_coins for fields until level 5 (a buy an
open goal asks for is never held back); today's deal (market.deal_off on one item a day); decorations give no XP
from level 15; upgrade and expansion steps grow by 1.85 (was 1.6); a Stable
harvest gives a helper 6% of the time (was 15%) and the Mystery Box's helpers weigh half; start coins 300. Sim
(seed 1, 35 days): engaged (3 visits, builder) level 20 on day 18, casual (1 visit) on day 28; something to buy on
81 to 82% of days (casual was 36%). The Bakery at 15 for 60,000 was tried and undone the same day: the 60-day crafter
audit then had nothing to buy on 45% of days and the Bakery paid back in 18.5 days (target 18); at 25 for 100,000
all targets hold (14.6 days). Still open: an engaged builder holds about
190,000 coins by day 30 (new sinks, or tuning from real players through data/remote/tuning.json).

## Crafting ladder and two simulator fixes (5 Dec)
- The sim never finished a timed building (the game's own timer calls BuildTimers.finish_due; the sim skips time,
  so frames stood forever): its builder's homes and the crafter's Bakery never worked, and coins sat idle. Now each
  visit finishes what is due. Its `--set=key=value` read the wrong part of the flag and set every value to 0. And the
  crafter plants a recipe's crops only if they last until its next visit, and crafts early in a visit.
- With the crafting ladder (Bakery 5 for 2,500 ... Feed Mill 20 for 40,000; goods sell for 1.25 times their
  ingredients, orders pay more), 60 days, 3 visits, seed 1: goals, builder and casual (1 visit) meet every target;
  plain and crafter miss only upkeep (1-2% of earnings, target 10%). The crafter builds the Bakery on day 1 and it
  pays back in about a day (3 visits) or ten (1 visit, slower crops only). Level 20 on day 10-11 (3 visits), 18
  (1 visit); level 25 on day 23-25 and 34.

## Pace (seed 1, 35 days; the bot also buys land, trees and animals, and has about 5 minutes of work per visit)
Target: the FarmVille pace, level 20 in about two weeks for someone who visits three times a day, and four to five
weeks for someone who visits once a day. Since 3 Dec the level table is FarmVille's own (`economy.level_xp`: 8,700 XP
for level 20, 433,000 for 70; docs/PROGRESSION.md). Measured on it (90 days, three visits, goals / builder / crafter):
| visits a day | level 10 | level 20 | level 30 | level 40 |
|---|---|---|---|---|
| 3 | day 2 | day 9 to 10 | day 39 to 56 | day 88 (goals) |
Our goals and FarmVille's bigger mastery rewards pay more XP than FarmVille's farm alone did, so the early levels
come faster than two weeks (the builder reaches 20 on day 9, one day under the `level20_day` target); past level 25
FarmVille's 10,000 a level slows the farm as intended.
Findings:
- Before the retune (table of 2060 XP for level 20) the same bot reached level 20 on day 4 (three visits) and day 10
  (one visit): land expansion multiplies plots, and XP grows with plots, so the table had to grow a lot.
- Coins still pile up (100-300k) because the bot only buys land and a few animals: the real sinks (buildings,
  decorations, crafting) are not in the bot yet. Land costs and the buildings' prices are the next thing to tune.
- A crop withers as long after ripening as it took to grow, so a once-a-day player can only use crops that grow
  12-24 hours: the choice of crop is the whole game for them (they sit at level 1-2 for the first days).
- Drops per 1000 harvests at 0 stars: golden 6, collectible 62-80 (pity at 30 lifts it), bird 29, super 54, bonus 44.
- Weather (summer): clear 49%, partly cloudy 25%, cloudy 10%, rain 9%, storm 2%, fog 4%; spells average 2.9 blocks (about 9 hours).

## Prestige decorations (owner, 27 Nov)
Coin sinks for the late game, pride only (no XP past level 15, no power): Hot Air Balloon (level 20, 75,000),
Clock Tower (25, 150,000), Stone Castle (30, 500,000); PrestigeModel draws them (rebuilt 27 Nov, the owner:
"not up to the mark": the castle 5x5 with a moat and its drawbridge down, the tower 3x3 on a square with hands
that tell the farm's hour, the balloon bigger and riding the air), and the Market sells them at the head of its
Limited tab (Landmarks). The owner picked three of four
candidates (the Golden Farmer Statue was left out). The 60-day sims still meet every target.

