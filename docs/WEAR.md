# Upkeep: wear on buildings and vehicles, and climbing upgrade prices (our own addition, not FarmVille 2009)

Owner, 6 Dec: building wear and vehicle rust are one upkeep, one rule: the same levels, the same clock, the same
repair (a share of the thing's worth, and time), one sign, one word ("Wear 3 of 5"). What each level costs is the
thing's own. A vehicle's wear still shows as rust in its paint.

Owner, 19 Nov: "More utilities/upgrades should come at the cost of more maintenance." Built after the design
review (Claude Doc "Farm game: a harder late game", section 6 holds the owner's decisions).

## Wear
- **Pace**: a utility building gains a level of wear every 10 days at its first size, 25% faster for each size
  it has grown (an animal home, whose sizes are FarmVille's finer steps, by how far it has grown: 25% faster
  at its biggest, `BuildingDef.grown`). Time only; nothing wears in a farm's first 14 days.
  Levels 1 to 5.
- **What it costs** (BuildingDef.wear_kind):
  - a home (animal buildings, orchard, beehive, Gopher Garden, Dog House): 10% fewer coins a collect each level;
  - a crafting building: crafts take 15% longer each level;
  - the Garage: keeps less rust off; fully worn, its vehicles rust as fast as those standing outside;
  - storage (the Barn, the Garden Shed): 5% less room each level. Nothing kept is thrown out; a full one takes
    nothing new. From level 4, 2% of the Barn's feed or the Shed's bunches spoils a day (a phone notice warns
    before a building reaches level 4).
  - At level 5 a building stops: a home gives nothing, a crafting building starts nothing. Nothing is lost.
- **Repair**: coins and the building's own materials (those of its sizes), 4, 10, 18, 28 and 40% of what the
  building and its sizes cost at levels 1 to 5, worked from `farm_price` (below), and 10 minutes up to 4 hours. It works
  as worn as it is until the repair is done, then it is like new. Worn out (level 5) it does not work, and the
  repair does not start it again until it is done (owner, 20 Nov). A finished repair is said once
  (`finish_repairs`, on the farm's half-minute timer, as the vehicles' are).
- **Repair all** (owner's pick B, 22 Dec): a button by the zoom row, there only while something is worn, with how many;
  its card (HudRepairs) is one price for every building and vehicle: coins, each material, the longest time. Short of
  it, the most worn the farm can pay for go first, and the card says how many (`WearSystem.repair_plan`, `repair_all`).
- **Sign**: the one sign (RustMarks), one draw for vehicles and buildings; a tap on it offers the repair. A
  building worn out offers its repair on any tap by hand. (Its own picture is a new look: options first.)
  While it is repaired the building keeps the sign, blue, its gear whole and turning and its pips filling as the
  repair goes (`repair_share`), so a repair is never taken for done; a tap says how long is left.
- **The offer** (HudBubble): the name, "Wear 3 of 5", then a tile each for the coins and every material (what the
  farm has of what it needs, a short one marked red), "Takes 1 h" on its own line, and the Repair button. Not one
  line (owner, 20 Nov). A vehicle's offer is laid out the same way.

## Vehicles (rust until 6 Dec)
- **Where a vehicle works from**: any vehicle you own can be driven, parked in a Garage or standing on the farm.
  After a job a vehicle standing outside goes straight into a Garage that has room; with no Garage it stays out.
- **Pace**: parked in a Garage a vehicle gains a level every 14 days (`wear.vehicle_pace` of a building's);
  standing outside, every 7 (`wear.outside_pace`). A worn Garage keeps less off. The weather makes no difference.
  Nothing wears in a farm's first 14 days, vehicles too.
- **What it costs**: each level burns 10% more fuel a plot and works 20% fewer plots of the vehicle's area (rounded
  down, never under one). At level 5 it does not work at all.
- **Repair**: the buildings' rule: 4 to 40% of its worth (its price, at least `farm_price`), 10 minutes to 4
  hours. It cannot work while it is repaired, and comes out like new.
- **Look and sign**: wear spreads over the vehicle's paint as rust, in the paint it already has. From the first
  level it wears the sign over it standing outside; a Garage wears the sign of its most worn vehicle. A vehicle in
  for repair wears none. A tap on a sign offers only that vehicle's repair (`HudBubble.show_repair`).
- A save from before 6 Dec kept rust apart (`rust`): it loads as the vehicle's wear, at the level it had.

## Upgrade prices
- A building's next size costs coins as well as materials: half its price at the second size, 1.6 times more
  at each size on.
- Every upgrade the farm already has (each size grown, each crafting star) makes every next upgrade 4% dearer,
  coins and materials (crafting stars: coins). An animal home is one upgrade when fully grown and a share of
  one on the way, so its three or five sizes climb the price no more than two did.

Switch: `Release.on("wear")`. Numbers: Balance `wear.*`, `upgrade.*`, `fixed.xp`. Rules:
`scripts/systems/wear_system.gd`, `LandSystem.expansion_coins` / `price_climb`; held by `tests/suites/wear_test.gd` and
(vehicles) `tests/suites/rust_test.gd`. Worked out from the clock
(as rust): kept is the wear gathered when its pace last changed, and when. (A Garage's wear changes its
vehicles' rust pace from the moment each was last settled, not level by level: close enough at these paces.)

## What the bot shows (60 days, every style, two seeds: the Economy audit)
10 Dec: from build times (#70, 4 Dec) to 10 Dec nothing finished from a frame, bought on a timer or grown wore at all:
those come in place (Game.object_changed), which wear never heard; only `settle` (objects_changed) took a building
on. The audit read upkeep 0 to 2% for days. `WearSystem._one_changed` takes them on now: upkeep is back to 12 to
19% of a grown farm's earnings in every style (test 794).
The first readings (repairs under 1% of earnings, coins idle on 75 to 87% of days) were the bot's, not the
game's: it skipped every building, filled its farm with plots, never finished a frame nor bought a star, and
each run started on the day it ran (seasons and weather follow the calendar: one seed read 31% upkeep one day,
4% the next). Fixed (20 Nov), with every run starting on 1 June 2026 and upkeep measured over a run's last third
(wear needs 14 days' grace and 10 days a level to show), repairs take 17 to 25% of a grown farm's earnings in every style.
Repairs and upgrades are worked from `farm_price`: a building's own price, never less than 1.6 days of what
the farm earns (its week's average; Balance `wear.income_days`, `wear.income_week`) nor 2,000. So upkeep and
upgrades follow income (option 3, 20 Nov): a cheap coop on a rich farm costs upkeep in step with that farm,
while a dear building keeps the owner's 40% cap. (Priced from the farm's level first, a crafter, earning less
at the same level, sank 52% of its earnings into repairs.) Idle coins: 0% of days in every style.
