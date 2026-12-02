# Quests: stories, daily, weekly and the monthly pass

The owner's picks (2 Dec): a free and a premium pass track, 4 daily tasks, a gentle login streak, days reset at
the player's own midnight. Modelled on what Hay Day (Farm Pass), Township (Pass, daily tasks) and FarmVille 3
(quests, Farm Pass) settled on: short tasks every day, bigger ones every week, and a month-long track that every
task feeds with points. Everything below is data (data/quests.json, data/goals.json); GoalSystem stays the one
system that counts what the player does and hands out rewards.

## The four layers
| Layer | What | Resets | Feeds the pass |
|---|---|---|---|
| Stories | The neighbours' chains (data/goals.json `chains`): 4-6 steps each, each teaching one feature, a themed reward at the end. At least one is always open past Welcome. | never | 10 points a step |
| Daily | 4 tasks: one easy, two medium, one hard (about 20-30 minutes of normal play over a day's visits). One free swap a day, a second for a rewarded ad. All four: the daily chest. | player's midnight | 10 / 15 / 15 / 25 |
| Weekly | 7 bigger tasks (harvest 300, craft 15, collect from animals 60...). Chests at 3, 5 and 7 done. | Monday, player's midnight | 40 each |
| Pass | A theme each month, 30 tiers of 100 points; a free track for everyone, a premium track bought once a month (gems or a purchase). Its own 5 season tasks (100 points each). | 1st of the month | - |

Login streak (gentle): a 7-day calendar; each day the game is opened gives that day's reward, a missed day
pauses the calendar (never back to day 1); day 7 gives the best and the calendar begins again.

## Making tasks that can always be done
- A task comes from a template ({do, what, n: [low, high], tier, level, needs}) whose `what` is an id, a kind or
  a pick (@crop_unlocked, @animal_owned, @recipe_known...): picks choose only from what this farm has and can do
  now. A template whose `needs` the farm lacks is never chosen.
- Amounts scale with what the farm makes in a day (GoalSystem.per_day_of): a daily task asks at most
  `daily_share` of it, a weekly one at most `weekly_share` of a week's. Never more than the farm could do.
- No two tasks of one board ask for the same verb and thing; no task needs gems or a purchase.
- Tiers: easy (one visit), medium (two visits or a short wait), hard (a full day's cycle: a slow crop, a craft).

## Where "Go" takes the player (one resolver, HudGoals.show_of)
| Task | Go |
|---|---|
| plow, plant, harvest, fertilize | The field: the tool or the seed in hand, an arrow at the right plot; with nothing to work, the step before (plant, then wait, then plow). |
| collect, feed, upgrade, repair, move (a thing) | The thing on the farm: the view moves to it and it is pointed at; nothing to take yet: when it will have. A kind ("any animal"): the nearest. |
| craft, start a craft, sell a good | The crafting building that makes it (the recipe's `building`): its sheet opens on that recipe (its own "buy missing" for the ingredients). Not owned: the Market on that building's card. |
| buy, own, build, expand | The Market on that card (a kind: its shelf). Owned already: nothing to buy, so the thing on the farm. |
| everything else | Its own place (bees: the hive; a vehicle job: the vehicle) - a test holds every verb in the templates to a place. |

## Rewards (tuned with tools/balance_sim, Part 4's income)
- Daily task: coins and XP by tier (about a tenth of a day's income for the four) + pass points. Daily chest: a
  Mystery Box, every third day a few gems.
- Weekly chests: materials, a Mystery Box, gems (10 a week in all, as a free player earns now).
- Pass free track: coins, materials, boosts, decorations, a few gems; premium: more of each, the month's
  exclusive animal or decoration at tier 30. Ends the month's last day; unclaimed tiers are given on opening.

## The board
One Quests sheet with tabs Story, Daily, Weekly, Pass: each task its picture, words, a bar, Go or Claim; each
tab's time left; the pass as a strip of tiers (free above, premium below). A badge on the HUD button counts what
can be claimed.

## Saves
Story progress, today's jobs and claims carry over (the old `daily_*` fields become the Daily board's). New
fields: weekly jobs and claims, the week's start, the pass's month, points, claimed tiers and premium, the
streak's day and last day opened.

## Build order
1. Go (the resolver and its test). 2. Daily and weekly boards with the streak. 3. The pass (free track; the
premium track's purchase wired to the store once its product exists in Play Console). 4. Stories trimmed to
4-6 steps each with a feature each. Each step: balance_sim, tests, pictures.
