# Build and upgrade times

Owner, 4 Dec 2026: buildings take time to build and to upgrade, as in other farm games; the times are taken
from theirs, not invented. Code: `BuildTimers` (scripts/systems/build_timers.gd, `Game.builds`); numbers:
data/balance.json `builds` and `ads.build_per_day`.

## What takes time
- A new animal home or crafting building: once its materials are in (or at once if it needs none) it stands
  as a frame for its build time and works only when it is done (`construction` {until, total, ads}).
- A bigger size of a home, or a crafting building's star: paid at once, it comes after its upgrade time; the
  building works on meanwhile at the size it has (owner: yes) (`upgrade` {until, total, ads, to}).
- Repairs keep their own times (docs/WEAR.md). Decorations, animals, trees, crops and vehicles are instant.
- One build at a time (owner): the farm has one builder. A frame finished while another runs waits its turn
  (`queued`); no other size, star or timed building is started meanwhile (`Why.BUILDER_BUSY`).

## How long (`builds.bands`, by the building's unlock level)
| Unlock level | Time | From |
|---|---|---|
| 1-3 | 40 s | Hay Day's Feed Mill |
| 4-6 | 1 h | Township's Dairy Factory (level 4) |
| 7-8 | 2 h | Township's Sugar Factory (level 7) |
| 9-11 | 6 h | Township's Textile Factory (level 9) |
| 12-20 | 10 h | Township's Tailor Shop (level 12) |
| 21-39 | 1 day | Hay Day's later town buildings |
| 40+ | 1 day 8 h | Hay Day's longest town building |

An upgrade to size (or star) n counts n - 1 rows on from the building's own row (owner: upgrades take time,
as Clash of Clans' do; Hay Day and Township grow their barns with materials alone).

## Faster
- Gems finish it now, priced by the time left (`builds.gems`: Township's table for buildings, 1 gem under
  5 minutes .. 20 under 8 h 30 m; one more each `builds.gems_beyond` seconds past it).
- An ad takes `builds.ad_share` (a quarter) of the whole time off, `builds.ads_per_build` (3) times a build
  at most, so ads alone never finish it; `ads.build_per_day` (6) a day (AdOffers `build`).
- The building's sheet shows the time left, Watch an ad and Finish now.

Tests: buildings_test test_741. The rule tests build at once (`BuildTimers.take_time` off in the runner).
