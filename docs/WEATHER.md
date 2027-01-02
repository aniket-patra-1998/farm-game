# Weather, season by season: rain first

Status: building. Done: search (step 1), the fog fix, lightning, thunder and the rain's sound (step 2). Our own touch throughout: FarmVille (2009) had no weather.
Switch: `Release.on("weather_life")`; every number below lives in data (`data/weather.json`, Balance `weather.*`).

## What we have today

- `Weather` (scripts/weather.gd): one state per 3-hour block (clear, partly cloudy, cloudy, rain, storm, fog,
  snow), a pure function of the date and the region's season odds (data/seasons.json), eased at block edges.
  Because it is pure, any past or future stretch is known: offline time costs nothing to work out.
- Looks: `Weather.LOOKS` in code (cover, dim, desat, rain, fog, lightning); 2D rain streaks and a screen flash
  (weather_layer.gd); in 3D `SurfaceWeather` wets every surface through the `wetness` global; fog is
  `environment.fog_density = 0.012 * fog` (exponential, from the camera).
- Rules: rain while a crop grew adds `seasons.rain_bonus` to its harvest (`Game.rained_between`); butterflies and
  birds keep out of rain (`AmbientLife`).
- Missing: thunder, a lightning bolt, puddles, rain creatures, any reason to care that it rains.

## Why fog is too dense, and the fix

Exponential fog grows with distance from the camera, and our camera sits far above the farm, so the farm
itself, the thing being looked at, is half lost at 0.012 × 0.75. Fix: **depth fog that begins past the farm**
(Godot 4 `fog_mode = FOG_MODE_DEPTH`, `fog_depth_begin` at the farm's far edge, `fog_depth_end` well beyond),
plus a light height fog on the ground only. The farm stays clear; the woods and the meadow fade into a soft
haze, which reads as fog without hiding play. Fog becomes "mist" in the morning after rain (see Afterwards).
Strength and depths come from `data/weather.json`, per state.

## What the others do (and what we take)

- Stardew Valley: rain waters crops; storms bring lightning that can destroy crops and trees, and lightning
  rods catch strikes and turn them into Battery Packs; a Rain Totem calls rain. We take: rain that matters to
  crops. We leave: lightning striking the farm (too harsh for a cozy farm), and so no lightning rod.
- Animal Crossing: some creatures appear only in rain (snails), others hide (butterflies, many beetles);
  heavy rain darkens the sky more; thunderstorms are cosmetic; villagers carry umbrellas; the music changes;
  flowers are watered. We take: rain-only creatures, umbrellas, a rain music and sound layer, darker heavy rain.
- Real-time rain rendering (fxguide, Realtime Rain VFX breakdown, Godot puddle shaders): wetness darkens and
  shines surfaces, puddles are a noise mask on flat ground, ripples are expanding rings per cell. The costly
  parts are screen-space reflections and many ripple cells per pixel: we skip SSR (a sky tint and a fresnel
  sheen instead) and use one ring per cell, so puddles cost no extra draws on a phone.

## The rain, as the player lives it

Three strengths from the existing states: **drizzle** (rain, eased low), **rain**, **storm** (heavy rain with
lightning). A rain spell has a shape: clouds gather (the sky dims, wind rises, birds leave), first drops, the
full rain, then it eases off, and the farm is wet and alive for a while after.

### While it rains
- Rain falls in 3D around the view (one GPU particle system following the camera, its count by Quality),
  splashes on the ground and rings on ponds and puddles (in the ground and water shaders, not particles).
- Puddles gather on open ground: grass and bare tiles, never on plots in use or under things. They grow as the
  rain goes on and shrink after it (a `puddles` global, 0..1, eased like `wetness`), shaped by a noise mask fixed
  per tile so the same dips fill every time. They ripple while it rains and mirror the sky.
- Rain sounds in two layers (light patter, heavy downpour) by strength; closer to roofs when zoomed in.
- Animals shelter: those out in yards go in (heads at the windows), back out when it stops. The farmer wears a
  raincoat or carries an umbrella. Butterflies and birds leave (as now).
- Frogs come out near puddles and ponds and hop about (scenery: a tap does nothing); snails crawl on fences and decorations; earthworms show
  on plowed plots. All drawn in batches (one MultiMesh per kind), few on low quality.

### Storms (heavy rain)
- Lightning: a branching bolt far out over the meadow (one ribbon mesh, shown for a few frames), the sky and the
  sun light flash white, then **thunder after a delay** that says how far it struck (0.5 to 4 s; near ones a
  crack, far ones a rumble; three or four recorded or synthesised variants, never the same twice in a row).
- Frequency rises and falls with the storm's strength; a strike close to the farm is rare.
- Nothing on the farm is ever struck or destroyed by lightning: it is sky and sound only.

### Afterwards
- The farm drips and dries: wetness and puddles ease out over an hour or so; puddles last longest in shade.
- A **rainbow** sometimes, when the sun comes back the same day.
- Morning mist after night rain (the depth fog above, gentle, burning off by mid-morning).
- **Mushrooms** pop up on open grass for a while after rain: tap to pick (coins and XP, or a crafting
  ingredient). A few per rain spell, seeded by the spell, capped per farm, so the same rain always gives the
  same mushrooms and a picked one is saved as picked.

## Spells and showers (owner, 27 Dec: "why does it always snow, can't it stop for some time?")

- A spell of snow falls for at most two blocks (6 hours), then holds off for two under broken cloud; rain (storms with
  it) four blocks, then one (Balance `weather.spells`, `Weather._broken`). Rules, forecast and time away follow it.
- Within a block snow and rain come in showers: once in about an hour and a half they stop for 15 to 40 minutes and
  the sky opens (data/weather.json `life.showers`, `Weather.shower`). Looks and sounds only: `seen` is what the sky
  shows, `state` the spell the rules go by. A storm has no pause. A weather held by hand has none either.
- The showcase opens with snow and lets go of it after five minutes.

## Autumn (owner, 27 Dec: "like the pink autumn in Japan plus standard autumn", only some trees and those of buildings)

- As winter has lying snow and snowfall, autumn has turned trees (all season) and is to have Leaf Fall (a weather).
- data/autumn.json: which kinds turn and to which hue (each kind the same always, so a tree is still known by its
  colour), and the evergreens, which stay. An orchard's, a Zoo's and a building's small round tree turn as well;
  limited trees, hedges, bushes, crops and the lawn do not.
- The trees turn over the season's first 12 days, one after another and each from its top, and get their leaves back
  over winter's first 10 (`Autumn.turned`, pure). No tree is ever bare: a ripe fruit tree always reads as one.
- A crown carries its hue in its leaves (`Autumn.MARK`, over a clump's beat); the leaf shaders turn it by the globals
  `autumn` and `autumn_hues` (shaders/autumn.gdshaderinc). No new meshes or draws. Change a hue's order or a kind's
  hue: export the plants and buildings again.
- Leaves fall (`FallingLeaves`: broad ones rock, slim ones spin, those a gust tears off roll), lie under turned trees
  and float on waters near them (`FallenLeaves`), moved by their shaders (leaf3d, falling: leaf_fall3d; the owner approved
  the motion from a film). A gust makes the lying ones hop, someone walking through stirs them up, wet ones stick. The
  carpet builds over 25 days, thins at the season's end and is gone 3 days into winter (`Autumn.carpet`). Never on
  plots, on water's banks or under other things. How many: Quality `fallen_leaves`. Three draws on the whole farm.
- **Leaf Fall** (`leaf_fall`), autumn's own weather: sunny, a touch golden and gusty, strongest late in the afternoon and
  nearly still at night; 6 hours at most, with lulls (data/weather.json `life`, Balance `weather.spells`). Many more
  leaves come down, gusts come twice as often, and now and then a small whirl of leaves crosses open grass. Its own
  icon and name, and no sound of its own (the owner didn't want one, 27 Dec). It spoils nothing; the nut trees,
  persimmon and Asian pear love it (+20%), and it counts as sun for what loves sun. Autumn Leaves drift down the
  screen to be caught, as snowflakes do.
- It **breathes** (owner, 2 Jan, from a film): every 8 to 13 seconds a soft front crosses what is looked at
  (`TreeLife.breathe`), each tree leans a little as it passes and lets leaves go from its top, and they glide off on it
  (`FallingLeaves` GLIDE). A falling leaf is larger and brighter than a lying one and has its shadow under it, both in one
  draw (shaders/leaf_fall3d.gdshader; those that lie: leaf3d). Test 1099.
- To look at it: the showcase farm's Settings, "Season" (`Season.held`), or `tools/look_shot.tscn -- --season=Autumn`.
- The full design: the owner's project, autumn-design.

## The rules (what rain changes)

- Rain waters crops (kept: `seasons.rain_bonus` on the harvest of a crop that saw rain while growing).
- **Ripe crops wither faster in the wet** (as asked): time a ripe crop spends in rain counts double against its
  wither window, so a crop ripe all through a rain withers in half its usual time. Worked out from the weather's
  pure function, so offline time is exact and the ready list and the "withers in" bubble stay true.
- **Monsoon finds**: harvesting during rain, or within a few hours after it, raises the chance of rain-loving
  finds, per family in data/finds.json (`rain_boost`): gophers (existing family) more often, and a new **frogs**
  family (tree frog, bullfrog, golden frog: a set for the collections, a pond home later) found only after rain.
- Rain barrel (decoration, our own touch): fills with rain, and a full barrel gives a Watering Can (what
  Mystery Seedlings grow on), so rain feeds the seedling loop. Its fill is worked out from the rain since it was
  last emptied; only that time is saved.
- Helpers and vehicles work in the rain as ever.

## How it is built (scalable, cheap on a phone)

- **One source of truth**: `Weather` stays the pure clock of states. `data/weather.json` takes over `LOOKS` and
  adds per-state rules and life: `wither_rate`, `find_boost`, `puddles`, `creatures` (kinds, counts by Quality),
  `lightning` (strikes a minute, near share), `fog` (density, depth begin and end). A new season's weather
  (snow, heat, wind) is new entries, not new code.
- **`WeatherSystem`** (`Game.weather`, a GameSystem): the rules. `wet_seconds(from, to)`, `wither_at(plot)`,
  `find_boost(family, at)`, `rain_spell_at(t)` (start, end, strength: the spell a mushroom or barrel belongs to),
  `mushrooms_now()`; saves only picked mushrooms and barrels' last emptying. Signals `weather_changed(state)` at
  block edges and `struck(at, near)` for a strike, so the world, sound and HUD listen and never poll.
- **Looks**, all reading the same eased values through `ShaderGlobals` (`wetness`, `puddles`, `rain`, `flash`):
  the ground shader (puddle mask, ripples, sheen) and water shader (rings) do the work with no extra draws;
  `Rainfall3D` (one GPU particle node); `Lightning3D` (one bolt mesh, the flash on the lights);
  `RainLife` (frogs, snails, worms) beside `AmbientLife`, batched, spots chosen by `SpaceFit` on open tiles;
  `Mushrooms` drawn as one batch; sounds by `Feedback.moment("thunder_near")`, loops by `Feedback.hum("rain")`.
- **Quality** (data/quality.json): rain particle count, creatures shown, ripples on or off, puddle reflections,
  lightning bolt mesh on mid and up (low gets the flash and thunder only).
- **Offline**: everything is worked out from time (rain spells, wither, mushrooms, barrels), so coming back after
  a day away shows the right puddles, withered crops and mushrooms with nothing simulated in between.
- **Tests**: wither in rain is half the window, exactly, across block edges; finds boosted only in and after
  rain; mushrooms the same for the same spell and never more than the cap; the perf budget holds with a storm
  on the showcase farm on mid and low; every weather sound and moment exists.

## Build order

1. Search everywhere it helps (docs/SEARCH.md), before the weather.
2. Fog fix (depth fog), thunder and the lightning bolt and flash; the rain sound layers.
3. Rules: wither in the wet, monsoon finds, the frogs family; `WeatherSystem` and data/weather.json.
4. Puddles and ripples in the ground and water shaders; rain particles in 3D.
5. Rain life: frogs, snails, worms; animals sheltering; the farmer's umbrella.
6. Afterwards: mushrooms, rainbow, morning mist; the rain barrel.

## Decided

- Frogs are scenery: a tap does nothing.
- No lightning rod.
- The South Asia monsoon region's own longer, heavier rains: later, not now.

## Weather and the harvest (owner, 27 Nov)

data/weather_effects.json, by crop and tree family, from what growers know; `WeatherEffects` (`Game.weather_fx`).
- **Withers faster when ripe.** A ripe crop left out in weather it can't take keeps `weather.spoil_share` (half)
  of the ripe time it had left when the weather came (`WeatherEffects.hastened`; owner, 7 Dec; it was an hour
  after the weather came): rain on berries and flowers; storms on those, grain and cotton; snow (frost)
  on gourds, vegetables, beans, herbs, sweets, cotton and flowers. Growing crops are never harmed, so harvesting
  in time always saves them; a withered field can be rescued (Unwither, or a rescue ad: docs/ADS.md).
  `FieldSystem.withers_at` is the one wither time (phase, the away report, glints, phone notices use it).
- **Loved weather.** A crop or tree that grew through its loved weather for at least `weather.love_share` of
  its time gives `weather.loved_bonus` (20%) more, said on the harvest ("Loved the rain +20%"): sun for berries,
  melons, grapes, cotton and the citrus, date, fig, olive, pomegranate, apricot, avocado and guava trees; rain
  for grain and beans and banana, coconut and mango trees; frost for roots and apple, cherry, peach and plum
  trees (winter chill); mist for herbs. Blooms too (27 Nov): sun for roses, sunflowers and daisies, rain for
  irises and lilies, frost for tulips. An Orchard or Bloom Garden gives the bonus for the share of what stands in
  it that had its weather (`WeatherEffects.loved_inside`), and says that much ("Loved the rain +15%"). Plain rain still waters every crop (`seasons.rain_bonus`).
- **Open blooms.** A Single Bloom on the farm, open and waiting to be picked, is spoiled the same way
  (`blooms_spoil`): storms batter every open flower; frost takes sunflowers, daisies and lilies (tulips, irises and
  roses take it). `Game.bloom_withers_at` is the one wither time. Test 659.
- Off on a young farm (`seasons.from_level`), in a new farm's clear spell, and with the seasons off. Test 655.

## Winter snow (owner, 5 Dec)

- **It builds up, never over the whole farm** (option A, level B): `SurfaceWeather.snow_pack` from the date and the
  region: none outside winter, building over `snow.build_days` (21) of a winter with snow in its odds (every region,
  India's too), all winter at `snow.most` (0.22 of the open ground), thawing over `snow.thaw_days` (10) of the
  season after. A snowfall tops it up to the most within a minute; it settles back slowly. data/weather.json `snow`.
- **Powder** (owner, 14 Dec: "powder like, grainy like sand accumulating"; the snow sheet's B): every top and
  the lawn are dusted over their finest grains, white more of them as more falls, the grass showing through
  between; full where the ground's own patches lie (by world position, so a patch on the grass carries on over the
  roof beside it); each grain lit or in shade, the odd one glinting (shaders/snow.gdshaderinc `snow_lying`,
  `snow_colour_at`; ground3d, yard3d). Raised tops hold half again more than the ground; steep faces shed it.
  Quality `snow_patches` off (low): tops simply white, no noise per pixel.
- **Drifts** (SnowDrifts): low lumpy grainy mounds along the foot of every building, decoration and fence and
  round each tree's foot, never on plowed land; they rise with the snow that lies and sink with its thaw. One batch;
  Quality `snow_drifts` (off on low). Numbers: data/weather.json `snow.drifts`.
- **Never on plowed land** (owner, 14 Dec): the soil and the crops in it stay clear; flowers keep a dusting
  (painted3d `snow_dust`). A vehicle's paint keeps little (ModelKit.vehicle_paint: it is driven).
- **Ponds freeze** once the season's snow is `snow.ice_from` of the most (global `water_ice`); the pond's birds sit
  out on the bank (AnimalBehaviour.frozen).
- **Snowflakes to catch** (SnowDrift, FindsSystem's drifting finds): while it snows, a big snowflake now and then
  drifts down the screen, swaying and rocking; a tap catches it into the Snowflakes collection (five kinds, a
  reward when complete, `per_day` a day). The other weather finds are parked (docs/OPEN_ITEMS.md).
