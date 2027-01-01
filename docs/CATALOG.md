# Catalog

Every item in the game, generated from `data/catalog/` by `tools/make_catalog.py`. Don't edit this file by hand.

**Layout:** category (one data file) → family (variants that share defaults) → variant (one item).
**Status:** ✅ in the game · 🕓 planned (catalogued from FarmVille, not built yet).

| Category | Families | In game | Planned |
|---|---|---|---|
| Crops | 10 | 77 | 0 |
| Materials | 2 | 16 | 0 |
| Trees | 32 | 204 | 0 |
| Animals | 18 | 333 | 0 |
| Buildings | 6 | 25 | 6 |
| Vehicles | 4 | 4 | 0 |
| Decorations | 11 | 106 | 0 |
| recipes | 4 | 55 | 37 |
| young | 3 | 5 | 0 |
| blooms | 6 | 12 | 0 |
| Ingredients | 3 | 22 | 0 |
| Collectibles | 22 sets | 110 | 0 |
| **All** | **121** | **969** | **43** |

## Adding an item

1. Find its category file in `data/catalog/` and the family it belongs to (or add a family).
2. Add a variant with `id` and `name`, plus only what differs from the family's and file's defaults.
3. Give it art: a `shape` for its placeholder drawing now, and an entry in `art/manifest.json` for final art.
4. Run the tests (Godot, F6 on `tests/run_tests.tscn`) and `python3 tools/make_catalog.py`. The catalog loader names any missing or mistyped field, and any reference to something that doesn't exist.

A new **kind** of thing needs a class: add it to `schema.json` (with `extends` and its fields) and a matching `scripts/catalog/<kind>_def.gd` that extends its parent and overrides only what's different.

## Classes

Each class inherits its parent's fields and rules. The code for each is in `scripts/catalog/`.

```
Item - Anything in the catalog.
  Crop - Planted in plowed plots, harvested when ripe.
  Material - Building materials that drop while farming.
  Placeable (abstract) - Anything placed on the farm.
    Producer (abstract) - Placeables that are collected every cycle.
      Tree - Fruit and nut trees.
      Animal - Animals, loose on the farm or inside their home.
      Bloom - FarmVille's Blooms: flowers harvested every cycle. A Single Bloom withers if left ready for 7 days (Flower Food regrows it; never in a Bloom Garden); a Full Bloom, a Single upgraded with gems, never withers and counts double toward their shared mastery.
    Building - Holds animals, trees or vehicles; may be built from a frame and grown size by size.
      Barn - The starter barn: broken until repaired, then storage.
      Crafting - FarmVille's crafting cottages: bushels in, goods out. Sizes are star levels (capacity = crafting slots); each star up costs its size's coins and recipe stars, or its gems.
    Vehicle - Works an area of plots per tap and burns fuel.
    Decoration - Scenery. 1 XP per 100 coins (at least 5).
    Young - FarmVille's mystery young: found while harvesting, put on the farm, given its supply one at a time; on the last it grows into what it was all along (NurtureSystem).
  Recipe - Something a crafting building makes from bushels and produce.
  Ingredient - Our own touch: something an animal, the beehive, a tree or a bloom gives for crafting, beside its coins (milk, eggs, apples, roses). Held with the bushels; recipes use it like a bushel.
```

### Item

Anything in the catalog.

| Field | Type | Default | Required | Meaning |
|---|---|---|---|---|
| `id` | string |  | yes | Unique snake_case id. Saves refer to it, so never rename one that has shipped. |
| `name` | string |  | yes | Shown to the player. |
| `kind` | enum of crop, tree, animal, bee, building, barn, vehicle, decor, material, crafting, recipe, young, bloom, ingredient |  |  | Set by the class; only override for special cases (bee, barn). |
| `unlock_level` | int | 1 |  | Level that unlocks it. 99 = never in the Market (earned, traded or starter only). |
| `color` | color | "#999999" |  | Main colour of the code-drawn placeholder. |
| `accent` | color |  |  | Second colour of the placeholder. |
| `status` | enum of in_game, planned | "in_game" |  | planned = in the catalog for reference only; the game doesn't load it, and only id and name are required. |
| `note` | string |  |  | Anything a developer should know about this entry. |
| `family` | string |  |  | Set by the loader: the family it's listed under. |
| `category` | string |  |  | Set by the loader: the catalog file it's in. |
| `look` | string |  |  | How it looks, in a few words, for art generation (defaults to its name). |
| `art_fill` | number |  |  | Share of its footprint width its art should fill (overrides the class's). |

### Crop (extends Item)

Planted in plowed plots, harvested when ripe.

| Field | Type | Default | Required | Meaning |
|---|---|---|---|---|
| `seed_cost` | int |  | yes | Coins to plant one plot. |
| `grow_seconds` | int |  | yes | Time from planting to ripe. |
| `farmville_seconds` | int |  |  | FarmVille's own growing time, where ours is shorter (12 Dec): how long it waits ripe before it withers, and old saves' star tables, go by it. |
| `sell_price` | int |  | yes | Coins per harvest before bonuses. |
| `xp` | int | 1 |  | XP per harvest. |
| `mastery_steps` | list<int> |  |  | FarmVille's crop mastery: harvests for each of the three stars, each counted from the star before (FarmVille's own numbers for this crop). Left out: the balance.json fallback by growing time. |
| `shape` | enum of berry, grain, root, stalk, flower, fruit, gourd, spike, fluff, leafy |  | yes | Placeholder drawing. |
| `flower` | bool | false |  | Flower harvests can bring bees and Queen Bees. |
| `starter` | bool | false |  | Starter Seeds (our own touch): given once by the Welcome chain, never sold; planted only while held (GoalSystem.seeds). |

### Material (extends Item)

Building materials that drop while farming.

| Field | Type | Default | Required | Meaning |
|---|---|---|---|---|
| `basic` | bool | false |  | Basic materials always drop; others only once you own something that uses them. |

### Placeable (extends Item)

Anything placed on the farm.

| Field | Type | Default | Required | Meaning |
|---|---|---|---|---|
| `cost` | int | 0 |  | Coins in the Market. |
| `gem_cost` | int |  |  | Gems in the Market instead of coins. |
| `w` | int | 1 |  | Footprint width in tiles. |
| `h` | int | 1 |  | Footprint depth in tiles. |
| `roof` | color |  |  | Roof colour of the placeholder. |

### Producer (extends Placeable)

Placeables that are collected every cycle.

| Field | Type | Default | Required | Meaning |
|---|---|---|---|---|
| `cycle_seconds` | int |  | yes | Time between collections. |
| `farmville_seconds` | int |  |  | FarmVille's own time between collections, where ours is shorter (12 Dec): how long a meal lasts, and old saves' star tables, go by it. |
| `payout` | int | 0 |  | Coins per collection. |
| `xp` | int | 1 |  | XP per collection. |
| `product` | string |  |  | What it gives, as shown to the player. |
| `limited` | bool | false |  | A limited animal or tree (LimitedSystem, docs/LIMITED.md): a variety sold in the Market for gems; a home's finds turn out to be one only where one already lives. A limited animal's baby is limited too. |
| `touch` | string | "" |  | A limited one's own touch (docs/LIMITED.md): stars (they blink), rainbow (its colours turn), sunset (they sway), glint (one runs over it), embers (they flicker), shake (it shakes out, shedding a little). An animal's file carries what its touch needs (tools/animal_art limited.py TOUCH); a tree's is drawn by its builder. |
| `variety` | string | "" |  | The variety a limited one is (data/varieties.json: galaxy, rainbow...): one variety can be worn by animals and by trees. |

### Tree (extends Producer)

Fruit and nut trees.

| Field | Type | Default | Required | Meaning |
|---|---|---|---|---|
| `rare_sapling` | string → Tree |  |  | The rare variety an Orchard can sprout from this tree. |
| `rare_of` | string → Tree |  |  | For a rare variety: the tree it sprouts from. |
| `limited_of` | string → Tree |  |  | For a limited tree: the plain tree it is a variety of (its shape and fruit; what an Orchard of only limited trees still finds). |

### Animal (extends Producer)

Animals, loose on the farm or inside their home.

| Field | Type | Default | Required | Meaning |
|---|---|---|---|---|
| `breed` | string |  |  | Chicken breed for Mystery Eggs (white, brown, red, grey, black, golden). |
| `stray_only` | bool | false |  | Only wanders in as a stray; never bought. |
| `home` | string → Building |  |  | For strays: the building the player must own before it can appear. |
| `rare_pig` | bool | false |  | A rare breed traded for truffles at the Pig Pen. |
| `lost` | bool | false |  | A lost animal: only wanders onto the farm (FarmVille's lost animals) and is adopted for free; never in the Market. |
| `young` | bool | false |  | A baby: drawn small and painted as a young animal. |
| `baby` | string → Animal |  |  | The baby this breed has when its home brings one (a Hereford Cow has Hereford Calves). Empty: the plain calf or foal. |
| `grows_into` | string → Animal |  |  | Grows into this animal after its first collection (Baby Turkey into Turkey, Ugly Duckling into Swan). |

### Building (extends Placeable)

Holds animals, trees or vehicles; may be built from a frame and grown size by size.

| Field | Type | Default | Required | Meaning |
|---|---|---|---|---|
| `cycle_seconds` | int | 86400 |  | Time between collections. |
| `farmville_seconds` | int |  |  | FarmVille's own time between collections, where ours is shorter (12 Dec): how long a meal lasts goes by it. |
| `sizes` | list<size> |  | yes | One record per size, smallest first: capacity (what it holds), name (shown; defaults to the building's), and what reaching it from the size before takes: materials, or for a crafting building's stars, coins and recipe_stars (or gems instead); requires: the level and mastery it asks first (Requirements). |
| `one_when_full` | bool | false |  | An animal home with FarmVille's finer sizes: it counts as one upgrade when fully grown and a share of one on the way (the price climb and wear), and every step pays the same XP (BuildingDef.grown). |
| `tab` | enum of animal, storage, crafting, decor |  | yes | Its Market section, as FarmVille sorted buildings: Animal, Storage, Crafting, Decorative. Required (a family's defaults may set it), so every new building chooses its section. |
| `limit` | int | 2 |  | How many one farm may have. Two of each for now (BuildingDef.DEFAULT_LIMIT); the other kinds have theirs in BuildingSystem. |
| `limit_group` | string |  |  | Buildings sharing a limit (FarmVille: 3 crafting buildings in all). |
| `group_limit` | int |  |  | How many of the group one farm may have. |
| `holds` | list<string> → Animal|Tree |  |  | Item ids that can move in. |
| `holds_kind` | enum of tree, vehicle, bloom |  |  | Any item of this kind can move in. |
| `merge_of` | map |  |  | A home made by merging others (data/merges.json): home id -> the size it has to be. It takes every animal they take and counts as one of each (BuildingDef.stands_for). |
| `pay` | float |  |  | What its animals' coins are multiplied by at a collect. |
| `rounds` | int |  |  | How many rounds of produce wait in it until it is collected. |
| `animals_per_feed` | int |  |  | How many of its animals one unit of feed feeds (0: as everywhere, balance feeds.animals_per_feed). |
| `farmhand` | bool |  |  | A collect brings a farmhand now and then (specials.stable_helper_chance). |
| `one_each` | list<string> → Animal |  |  | Specials kept one at a time, taking no space (a bull, a ram). |
| `build_materials` | materials |  |  | If set, it arrives as a frame finished with these. |
| `uses_materials` | list<string> → Material |  |  | Materials that start dropping once you own it. |
| `special` | enum of mystery_eggs, calves, foals, lambs, truffles, nursery, beehive, saplings, garage, garden_shed, blooms, finds_home, zoo |  |  | Its FarmVille extra on each collection. |
| `requires` | map |  |  | What it needs before it can be bought, beyond its level (scripts/systems/requirements.gd): finds {family: n}, owned {building: n}, mastery {id: stars}, stars {group: n}. A size record may have its own requires (with level) for growing to it (docs/PROGRESSION.md). |
| `home_of` | string |  |  | A finds family (data/finds.json) this building is the home of: its level follows how many have been found. |
| `produces` | bool | true |  | false = never ready to collect (the Garage). |
| `grows_into` | map → Animal |  |  | Nursery: baby id -> adult id. |
| `type` | enum of decor, crafting, harvesting, storing |  |  | Which of the four types of building it is; each type has its rules for levels, moving parts and storage looks (CLAUDE.md). |

### Barn (extends Building)

The starter barn: broken until repaired, then storage.

| Field | Type | Default | Required | Meaning |
|---|---|---|---|---|
| `repair_parts` | materials |  | yes | Materials needed to repair it. |
| `repair_coins` | int | 0 |  | Coins to repair it. |
| `repair_xp` | int | 0 |  | XP for repairing it. |

### Vehicle (extends Placeable)

Works an area of plots per tap and burns fuel.

| Field | Type | Default | Required | Meaning |
|---|---|---|---|---|
| `job` | enum of plow, plant, harvest, all |  | yes | What it does to each plot. |
| `fuel_per_plot` | int | 1 |  | Fuel per plot worked. |
| `size` | number | 1.0 |  | How big its model is against the Tractor's 1.0 (the Combine stands clearly larger). |
| `weight` | number | 0.5 |  | 0 light to 1 heavy: a heavy machine drives slower, settles slower on its springs and raises more dust. |
| `upgrade_parts` | list<int> |  | yes | Vehicle Parts for each Garage upgrade (2x2 to 3x2, 3x3, 4x3, 4x4). |
| `upgrade_levels` | list<int> |  | yes | Player level each upgrade needs; same length as upgrade_parts. |
| `build_materials` | materials |  |  | If set, it arrives as a chassis finished with these. |
| `build_xp` | int | 0 |  | XP when the chassis is finished. |

### Decoration (extends Placeable)

Scenery. 1 XP per 100 coins (at least 5).

| Field | Type | Default | Required | Meaning |
|---|---|---|---|---|
| `animal` | string |  |  | A statue's animal: the catalog animal whose own model stands on the plinth, carved in one stone. |
| `light` | map |  |  | The light it throws on the ground at night (LightPools): {"fire": true for a fire's warm, wavering light, "pools": [[dx, dz, across, (how high the flame is)], ...] from its footprint's middle, in tiles, turned with it; "ground": false when the model draws its own pools and only what is near is lit}. Anything with a flame or a lamp has one (a test checks). |
| `pack` | string |  |  | A look from the LowPoly_Farm_02 pack (data/pack_looks.json, docs/ASSETS.md Licensed models): its model's name there. Its file is art/licensed/<id>.scn, never in git. |
| `fallback` | string |  |  | The decoration a pack look is a variant of: drawn whole in its place where the licensed file is missing. |
| `like` | string |  |  | The decoration whose model and picture this one is drawn with, in its own colours (a pink hay bale is `like` hay_bale): a new colour is a line here, no code. |
| `set` | string |  |  | The set it came in (colours, garden_gate, golden; later a season's): what a seasonal drop switches on. |
| `landmark` | boolean |  |  | A showpiece to save for (a castle, a clock tower): sold at the head of the Market's Limited shelf, not among the decorations. |
| `shape` | string |  |  | Placeholder drawing (fence, hedge, haybale, ...). Starter scenery is drawn by id instead. |
| `style` | string |  |  | How a joining piece is built (fences: rail, picket, tall, gate); see LinkModels. |
| `variant` | string |  |  | Shape variant (pine, oak, willow for shade trees). |

### Crafting (extends Building)

FarmVille's crafting cottages: bushels in, goods out. Sizes are star levels (capacity = crafting slots); each star up costs its size's coins and recipe stars, or its gems.

| Field | Type | Default | Required | Meaning |
|---|---|---|---|---|
| `craft_seconds` | int | 21600 |  | Unused since recipes take their star's time (balance crafting.craft_hours_by_star); kept for saves and FarmVille's record (6 hours). |
| `extra_gem_cost` | int |  |  | Price in gems once you already own a crafting building (FarmVille: the first was coins, the rest Farm Cash). |

### Recipe (extends Item)

Something a crafting building makes from bushels and produce.

| Field | Type | Default | Required | Meaning |
|---|---|---|---|---|
| `building` | string → Crafting |  | yes | Where it's made. |
| `star` | int | 1 |  | The building's star level that unlocks it. Its price, fuel, XP and time rise with it (balance: recipes, crafting). |
| `inputs` | map<int> |  | yes | What it uses: crop id (a bushel) or ingredient id (data/catalog/ingredients.json) -> how many. |
| `product` | string |  |  | What kind of good (bread, wine, perfume). |
| `feed` | map |  |  | Our own touch (Feed Mill): makes rich feed for the Barn instead of a good. {type: feed id from data/feeds.json, units: how many}. |
| `shape` | string |  |  | How the good is pictured (GoodsModel): loaf, muffin, cake, pie, cookies, tart, pizza, bottle, jug, glass, perfume, lotion, candle, sachet, soap, cloth, pillow, sack. |
| `craft_seconds` | int |  |  | How long it takes, when not its star's usual time (balance crafting.craft_hours_by_star). |

### Young (extends Placeable)

FarmVille's mystery young: found while harvesting, put on the farm, given its supply one at a time; on the last it grows into what it was all along (NurtureSystem).

| Field | Type | Default | Required | Meaning |
|---|---|---|---|---|
| `supply` | string |  |  | What it's given: watering_can, animal_feed or flower_food (NurtureSystem.SUPPLIES). |
| `needs` | int | 8 |  | How many of its supply it takes to grow. |
| `grows` | string |  |  | What kind of thing it grows into: tree, animal or bloom. |

### Bloom (extends Producer)

FarmVille's Blooms: flowers harvested every cycle. A Single Bloom withers if left ready for 7 days (Flower Food regrows it; never in a Bloom Garden); a Full Bloom, a Single upgraded with gems, never withers and counts double toward their shared mastery.

| Field | Type | Default | Required | Meaning |
|---|---|---|---|---|
| `full` | string → Bloom |  |  | For a Single Bloom: the Full Bloom it upgrades to. |
| `single_of` | string → Bloom |  |  | For a Full Bloom: the Single Bloom it's upgraded from. |
| `upgrade_gems` | int |  |  | For a Single Bloom: gems to upgrade it to its Full Bloom. |
| `accent` | color |  |  | The flower's centre. |

### Ingredient (extends Item)

Our own touch: something an animal, the beehive, a tree or a bloom gives for crafting, beside its coins (milk, eggs, apples, roses). Held with the bushels; recipes use it like a bushel.

| Field | Type | Default | Required | Meaning |
|---|---|---|---|---|
| `value` | int |  | yes | What one is worth in coins: a recipe's price follows its ingredients' worth, and the Farmers Market sells it for this. |
| `products` | list<string> |  |  | Animals that give it, by their `product` ("Milk"). |
| `families` | list<string> |  |  | Trees or blooms that give it, by family ("apple", "rose"). |
| `items` | list<string> |  |  | Things that give it, by id ("beehive"). |
| `shape` | string |  |  | How it is pictured (GoodsModel): pail, milk_bottle, eggs, wool, feather, truffle, jar, fruit, nut, berries, banana, flower. |

## Crops

Crops planted in plowed plots. Seed cost, sell price, XP and growing time are FarmVille's own (2011); unlock levels are ours.

### Berries

Berries.

| | Item | id | Unlock | Seed | Grows | Sells | XP |
|---|---|---|---|---|---|---|---|
| ✅ | Strawberries | `strawberries` | 1 | 10 | 1 h | 35 | 1 |
| ✅ | Starter Seeds | `starter_seeds` | never sold | 0 | 3 min | 20 | 2 |
| ✅ | Raspberries | `raspberries` | 2 | 20 | 30 min | 46 | 1 |
| ✅ | Blueberries | `blueberries` | 16 | 50 | 1 h | 91 | 1 |
| ✅ | Cranberries | `cranberries` | 10 | 55 | 2 h | 98 | 1 |
| ✅ | Blackberries | `blackberries` | 29 | 75 | 1 h | 117 | 1 |
| ✅ | Elderberries | `elderberries` | 39 | 195 | 3 h | 270 | 2 |

### Grains

Grains.

| | Item | id | Unlock | Seed | Grows | Sells | XP |
|---|---|---|---|---|---|---|---|
| ✅ | Wheat | `wheat` | 1 | 13 | 3 h | 63 | 1 |
| ✅ | Corn | `corn` | 20 | 150 | 4 h | 380 | 2 |
| ✅ | Rice | `rice` | 7 | 45 | 3 h | 96 | 1 |
| ✅ | Rye | `rye` | 21 | 140 | 4 h | 290 | 2 |
| ✅ | Red Wheat | `red_wheat` | 30 | 180 | 4 h | 449 | 2 |
| ✅ | Oats | `oats` | 53 | 225 | 2 h | 310 | 1 |
| ✅ | Posole Corn | `posole_corn` | 54 | 280 | 3 h | 370 | 1 |
| ✅ | Amaranth | `amaranth` | 76 | 220 | 4 h | 350 | 2 |

### Beans and Nuts

Beans and Nuts.

| | Item | id | Unlock | Seed | Grows | Sells | XP |
|---|---|---|---|---|---|---|---|
| ✅ | Soybeans | `soybeans` | 2 | 15 | 4 h | 63 | 2 |
| ✅ | Peanuts | `peanuts` | 3 | 20 | 4 h | 78 | 1 |
| ✅ | Peas | `peas` | 32 | 190 | 4 h | 381 | 3 |
| ✅ | Purple Pod Peas | `purple_pod_peas` | 40 | 210 | 4 h | 300 | 3 |
| ✅ | Coffee | `coffee` | 23 | 120 | 4 h | 243 | 1 |
| ✅ | Chickpea | `chickpea` | 10 | 80 | 4 h | 210 | 2 |

### Flowers

Flowers.

| | Item | id | Unlock | Seed | Grows | Sells | XP |
|---|---|---|---|---|---|---|---|
| ✅ | Sunflowers | `sunflowers` | 12 | 135 | 4 h | 315 | 2 |
| ✅ | Lilac | `lilac` | 4 | 35 | 2 h | 75 | 1 |
| ✅ | Daffodils | `daffodils` | 8 | 60 | 4 h | 135 | 2 |
| ✅ | Morning Glory | `morning_glory` | 13 | 60 | 3 h | 123 | 1 |
| ✅ | Red Tulips | `red_tulips` | 15 | 75 | 4 h | 159 | 2 |
| ✅ | Lavender | `lavender` | 17 | 160 | 4 h | 384 | 2 |
| ✅ | Gladiolus | `gladiolus` | 28 | 200 | 90 min | 260 | 1 |
| ✅ | Lilies | `lilies` | 35 | 195 | 4 h | 369 | 2 |
| ✅ | Purple Poppies | `purple_poppies` | 38 | 200 | 2 h | 238 | 1 |
| ✅ | Columbine | `columbine` | 44 | 340 | 1 h | 380 | 1 |
| ✅ | Iris | `iris` | 45 | 400 | 4 h | 520 | 2 |
| ✅ | Orange Daisies | `orange_daisies` | 59 | 410 | 4 h | 590 | 2 |
| ✅ | White Roses | `white_roses` | 80 | 620 | 4 h | 777 | 3 |
| ✅ | Forget-me-nots | `forget_me_nots` | 90 | 725 | 4 h | 900 | 2 |
| ✅ | Pink Roses | `pink_roses` | 26 | 120 | 4 h | 254 | 2 |

### Roots

Roots.

| | Item | id | Unlock | Seed | Grows | Sells | XP |
|---|---|---|---|---|---|---|---|
| ✅ | Potatoes | `potatoes` | 20 | 135 | 4 h | 345 | 2 |
| ✅ | Carrots | `carrots` | 9 | 110 | 3 h | 200 | 1 |
| ✅ | Onions | `onions` | 34 | 170 | 3 h | 275 | 1 |
| ✅ | Ginger | `ginger` | 42 | 170 | 4 h | 320 | 2 |
| ✅ | Heirloom Carrots | `heirloom_carrots` | 57 | 110 | 3 h | 210 | 1 |
| ✅ | Radishes | `radishes` | 1 | 15 | 15 min | 36 | 1 |
| ✅ | Green Onions | `green_onions` | 4 | 20 | 15 min | 44 | 1 |

### Gourds and Melons

Gourds and Melons.

| | Item | id | Unlock | Seed | Grows | Sells | XP |
|---|---|---|---|---|---|---|---|
| ✅ | Pumpkins | `pumpkins` | 5 | 30 | 2 h | 68 | 1 |
| ✅ | Squash | `squash` | 4 | 40 | 4 h | 121 | 2 |
| ✅ | Watermelon | `watermelon` | 18 | 130 | 4 h | 348 | 2 |
| ✅ | Zucchini | `zucchini` | 27 | 120 | 4 h | 220 | 2 |
| ✅ | Yellow Melon | `yellow_melon` | 33 | 205 | 4 h | 528 | 2 |
| ✅ | Acorn Squash | `acorn_squash` | 36 | 175 | 2 h | 258 | 1 |
| ✅ | Square Melon | `square_melon` | 52 | 410 | 4 h | 590 | 2 |
| ✅ | Carnival Squash | `carnival_squash` | 63 | 355 | 2 h | 435 | 1 |
| ✅ | Cucumber | `cucumber` | 43 | 290 | 4 h | 450 | 2 |
| ✅ | Pattypan Squash | `pattypan_squash` | 24 | 65 | 4 h | 160 | 1 |

### Vegetables

Vegetables.

| | Item | id | Unlock | Seed | Grows | Sells | XP |
|---|---|---|---|---|---|---|---|
| ✅ | Tomatoes | `tomatoes` | 14 | 100 | 2 h | 173 | 1 |
| ✅ | Eggplant | `eggplant` | 1 | 25 | 4 h | 88 | 2 |
| ✅ | Bell Peppers | `bell_peppers` | 11 | 75 | 4 h | 198 | 2 |
| ✅ | Spinach | `spinach` | 6 | 35 | 3 h | 95 | 2 |
| ✅ | Artichokes | `artichokes` | 6 | 70 | 4 h | 204 | 2 |
| ✅ | Ghost Chili | `ghost_chili` | 26 | 80 | 90 min | 136 | 1 |
| ✅ | Cabbage | `cabbage` | 27 | 140 | 4 h | 388 | 2 |
| ✅ | Broccoli | `broccoli` | 35 | 200 | 4 h | 473 | 2 |
| ✅ | Asparagus | `asparagus` | 37 | 220 | 4 h | 357 | 2 |
| ✅ | Peppers | `peppers` | 12 | 70 | 4 h | 162 | 2 |
| ✅ | Rhubarb | `rhubarb` | 11 | 65 | 4 h | 150 | 1 |
| ✅ | Lettuce | `lettuce` | 1 | 10 | 5 min | 28 | 1 |

### Sweet Crops

Sweet Crops.

| | Item | id | Unlock | Seed | Grows | Sells | XP |
|---|---|---|---|---|---|---|---|
| ✅ | Sugarcane | `sugarcane` | 19 | 165 | 2 h | 239 | 1 |
| ✅ | Pineapples | `pineapples` | 15 | 95 | 4 h | 242 | 2 |
| ✅ | Grapes | `grapes` | 19 | 85 | 4 h | 270 | 2 |
| ✅ | White Grapes | `white_grapes` | 29 | 245 | 3 h | 360 | 2 |

### Fibre

Fibre.

| | Item | id | Unlock | Seed | Grows | Sells | XP |
|---|---|---|---|---|---|---|---|
| ✅ | Cotton | `cotton` | 9 | 75 | 4 h | 207 | 2 |
| ✅ | Bamboo | `bamboo` | 60 | 420 | 4 h | 550 | 2 |

### Herbs and Teas

Herbs and Teas.

| | Item | id | Unlock | Seed | Grows | Sells | XP |
|---|---|---|---|---|---|---|---|
| ✅ | Green Tea | `green_tea` | 28 | 105 | 2 h | 191 | 1 |
| ✅ | Basil | `basil` | 48 | 300 | 2 h | 400 | 1 |
| ✅ | Lemon Balm | `lemon_balm` | 50 | 230 | 90 min | 290 | 1 |
| ✅ | Saffron | `saffron` | 64 | 365 | 2 h | 450 | 1 |
| ✅ | Clover | `clover` | 70 | 325 | 1 h | 368 | 1 |
| ✅ | Aloe Vera | `aloe_vera` | 22 | 50 | 90 min | 85 | 1 |

## Materials

Building materials. basic ones always drop; the others drop once you own something that uses them.

### Basic Materials

Always drop: frames, expansions and the barn need them.

Shared: `basic` = true

| | Item | id | Basic |
|---|---|---|---|
| ✅ | Bricks | `bricks` | yes |
| ✅ | Nails | `nails` | yes |
| ✅ | Wooden Boards | `boards` | yes |

### Special Materials

Drop once you own something that uses them.

| | Item | id | Basic |
|---|---|---|---|
| ✅ | Harnesses | `harnesses` |  |
| ✅ | Horseshoes | `horseshoes` |  |
| ✅ | Baby Bottles | `bottles` |  |
| ✅ | Blankets | `blankets` |  |
| ✅ | Smokers | `smokers` |  |
| ✅ | Beeswax | `beeswax` |  |
| ✅ | Vehicle Parts | `vehicle_parts` |  |
| ✅ | Flower Ties | `flower_ties` |  |
| ✅ | Garden Edging | `garden_edging` |  |
| ✅ | Trellises | `trellises` |  |
| ✅ | Cut Stone | `cut_stone` |  |
| ✅ | Oak Beams | `oak_beams` |  |
| ✅ | Royal Banners | `royal_banners` |  |

## Trees

Fruit and nut trees: harvested every cycle; can live in an Orchard. Rare varieties link both ways with rare_sapling / rare_of.

### Apple Trees

Apple trees, and the rare variety an Orchard can sprout from them.

Shared: `cycle_seconds` = 28800, `farmville_seconds` = 172800

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Apple Tree | `apple_tree` | 2 | 150 | 8 h | 60 |  |
| ✅ | Honeycrisp Apple Tree | `honeycrisp_apple_tree` | never sold | free | 8 h | 90 | rare variety of apple tree |
| ✅ | Galaxy Apple Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_apple_tree` | 2 | 20 gems | 8 h | 90 |  |
| ✅ | Rainbow Apple Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_apple_tree` | 2 | 20 gems | 8 h | 90 |  |
| ✅ | Golden Apple Tree (a limited variety: values estimated in FarmVille's style) | `golden_apple_tree` | 2 | 20 gems | 8 h | 90 |  |
| ✅ | Sunset Apple Tree (a limited variety: values estimated in FarmVille's style) | `sunset_apple_tree` | 2 | 20 gems | 8 h | 90 |  |
| ✅ | Cotton Candy Apple Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_apple_tree` | 2 | 20 gems | 8 h | 90 |  |

### Lemon Trees

Lemon trees, and the rare variety an Orchard can sprout from them.

Shared: `cycle_seconds` = 28800, `farmville_seconds` = 172800

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Lemon Tree | `lemon_tree` | 4 | 250 | 8 h | 85 |  |
| ✅ | Meyer Lemon Tree | `meyer_lemon_tree` | never sold | free | 8 h | 128 | rare variety of lemon tree |
| ✅ | Galaxy Lemon Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_lemon_tree` | 4 | 20 gems | 8 h | 130 |  |
| ✅ | Rainbow Lemon Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_lemon_tree` | 4 | 20 gems | 8 h | 130 |  |
| ✅ | Golden Lemon Tree (a limited variety: values estimated in FarmVille's style) | `golden_lemon_tree` | 4 | 20 gems | 8 h | 130 |  |
| ✅ | Sunset Lemon Tree (a limited variety: values estimated in FarmVille's style) | `sunset_lemon_tree` | 4 | 20 gems | 8 h | 130 |  |
| ✅ | Cotton Candy Lemon Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_lemon_tree` | 4 | 20 gems | 8 h | 130 |  |

### Cherry Trees

Cherry trees, and the rare variety an Orchard can sprout from them.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Cherry Tree | `cherry_tree` | 6 | 640 | 12 h | 140 |  |
| ✅ | Rainier Cherry Tree | `rainier_cherry_tree` | never sold | free | 12 h | 210 | rare variety of cherry tree |
| ✅ | Galaxy Cherry Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_cherry_tree` | 6 | 20 gems | 12 h | 210 |  |
| ✅ | Rainbow Cherry Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_cherry_tree` | 6 | 20 gems | 12 h | 210 |  |
| ✅ | Golden Cherry Tree (a limited variety: values estimated in FarmVille's style) | `golden_cherry_tree` | 6 | 20 gems | 12 h | 210 |  |
| ✅ | Sunset Cherry Tree (a limited variety: values estimated in FarmVille's style) | `sunset_cherry_tree` | 6 | 20 gems | 12 h | 210 |  |
| ✅ | Cotton Candy Cherry Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_cherry_tree` | 6 | 20 gems | 12 h | 210 |  |

### Orange Trees

Orange trees, and the rare variety an Orchard can sprout from them.

Shared: `cycle_seconds` = 28800, `farmville_seconds` = 172800

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Orange Tree | `orange_tree` | 8 | 800 | 8 h | 120 |  |
| ✅ | Blood Orange Tree | `blood_orange_tree` | never sold | free | 8 h | 180 | rare variety of orange tree |
| ✅ | Galaxy Orange Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_orange_tree` | 8 | 20 gems | 8 h | 180 |  |
| ✅ | Rainbow Orange Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_orange_tree` | 8 | 20 gems | 8 h | 180 |  |
| ✅ | Golden Orange Tree (a limited variety: values estimated in FarmVille's style) | `golden_orange_tree` | 8 | 20 gems | 8 h | 180 |  |
| ✅ | Sunset Orange Tree (a limited variety: values estimated in FarmVille's style) | `sunset_orange_tree` | 8 | 20 gems | 8 h | 180 |  |
| ✅ | Cotton Candy Orange Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_orange_tree` | 8 | 20 gems | 8 h | 180 |  |

### Peach Trees

Peach trees, and the rare variety an Orchard can sprout from them.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Peach Tree | `peach_tree` | 10 | 1,300 | 12 h | 200 |  |
| ✅ | Elberta Peach Tree | `elberta_peach_tree` | never sold | free | 12 h | 300 | rare variety of peach tree |
| ✅ | Galaxy Peach Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_peach_tree` | 10 | 20 gems | 12 h | 300 |  |
| ✅ | Rainbow Peach Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_peach_tree` | 10 | 20 gems | 12 h | 300 |  |
| ✅ | Golden Peach Tree (a limited variety: values estimated in FarmVille's style) | `golden_peach_tree` | 10 | 20 gems | 12 h | 300 |  |
| ✅ | Sunset Peach Tree (a limited variety: values estimated in FarmVille's style) | `sunset_peach_tree` | 10 | 20 gems | 12 h | 300 |  |
| ✅ | Cotton Candy Peach Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_peach_tree` | 10 | 20 gems | 12 h | 300 |  |

### Mango Trees

Mango trees, and the rare variety an Orchard can sprout from them.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Mango Tree | `mango_tree` | 12 | 1,900 | 12 h | 280 |  |
| ✅ | Alphonso Mango Tree | `alphonso_mango_tree` | never sold | free | 12 h | 420 | rare variety of mango tree |
| ✅ | Galaxy Mango Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_mango_tree` | 12 | 35 gems | 12 h | 420 |  |
| ✅ | Rainbow Mango Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_mango_tree` | 12 | 35 gems | 12 h | 420 |  |
| ✅ | Golden Mango Tree (a limited variety: values estimated in FarmVille's style) | `golden_mango_tree` | 12 | 35 gems | 12 h | 420 |  |
| ✅ | Sunset Mango Tree (a limited variety: values estimated in FarmVille's style) | `sunset_mango_tree` | 12 | 35 gems | 12 h | 420 |  |
| ✅ | Cotton Candy Mango Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_mango_tree` | 12 | 35 gems | 12 h | 420 |  |

### Plum Trees

Plum trees, and the rare variety an Orchard can sprout from them.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Plum Tree | `plum_tree` | 3 | 200 | 12 h | 75 |  |
| ✅ | Golden Plum Tree | `golden_plum_tree` | never sold | free | 12 h | 112 | rare variety of plum tree |
| ✅ | Galaxy Plum Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_plum_tree` | 3 | 20 gems | 12 h | 110 |  |
| ✅ | Rainbow Plum Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_plum_tree` | 3 | 20 gems | 12 h | 110 |  |
| ✅ | Sunset Plum Tree (a limited variety: values estimated in FarmVille's style) | `sunset_plum_tree` | 3 | 20 gems | 12 h | 110 |  |
| ✅ | Cotton Candy Plum Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_plum_tree` | 3 | 20 gems | 12 h | 110 |  |

### Fig Trees

Fig trees, and the rare variety an Orchard can sprout from them.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Fig Tree | `fig_tree` | 5 | 480 | 12 h | 105 |  |
| ✅ | Black Mission Fig Tree | `black_mission_fig_tree` | never sold | free | 12 h | 158 | rare variety of fig tree |
| ✅ | Galaxy Fig Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_fig_tree` | 5 | 20 gems | 12 h | 160 |  |
| ✅ | Rainbow Fig Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_fig_tree` | 5 | 20 gems | 12 h | 160 |  |
| ✅ | Golden Fig Tree (a limited variety: values estimated in FarmVille's style) | `golden_fig_tree` | 5 | 20 gems | 12 h | 160 |  |
| ✅ | Sunset Fig Tree (a limited variety: values estimated in FarmVille's style) | `sunset_fig_tree` | 5 | 20 gems | 12 h | 160 |  |
| ✅ | Cotton Candy Fig Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_fig_tree` | 5 | 20 gems | 12 h | 160 |  |

### Banana Trees

Banana trees, and the rare variety an Orchard can sprout from them.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Banana Tree | `banana_tree` | 7 | 720 | 12 h | 150 |  |
| ✅ | Red Banana Tree | `red_banana_tree` | never sold | free | 12 h | 225 | rare variety of banana tree |
| ✅ | Galaxy Banana Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_banana_tree` | 7 | 20 gems | 12 h | 225 |  |
| ✅ | Rainbow Banana Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_banana_tree` | 7 | 20 gems | 12 h | 225 |  |
| ✅ | Golden Banana Tree (a limited variety: values estimated in FarmVille's style) | `golden_banana_tree` | 7 | 20 gems | 12 h | 225 |  |
| ✅ | Sunset Banana Tree (a limited variety: values estimated in FarmVille's style) | `sunset_banana_tree` | 7 | 20 gems | 12 h | 225 |  |
| ✅ | Cotton Candy Banana Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_banana_tree` | 7 | 20 gems | 12 h | 225 |  |

### Avocado Trees

Avocado trees, and the rare variety an Orchard can sprout from them.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Avocado Tree | `avocado_tree` | 9 | 880 | 12 h | 180 |  |
| ✅ | Hass Avocado Tree | `hass_avocado_tree` | never sold | free | 12 h | 270 | rare variety of avocado tree |
| ✅ | Galaxy Avocado Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_avocado_tree` | 9 | 20 gems | 12 h | 270 |  |
| ✅ | Rainbow Avocado Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_avocado_tree` | 9 | 20 gems | 12 h | 270 |  |
| ✅ | Golden Avocado Tree (a limited variety: values estimated in FarmVille's style) | `golden_avocado_tree` | 9 | 20 gems | 12 h | 270 |  |
| ✅ | Sunset Avocado Tree (a limited variety: values estimated in FarmVille's style) | `sunset_avocado_tree` | 9 | 20 gems | 12 h | 270 |  |
| ✅ | Cotton Candy Avocado Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_avocado_tree` | 9 | 20 gems | 12 h | 270 |  |

### Apricot Trees

Apricot trees, and the rare variety an Orchard can sprout from them.

Shared: `cycle_seconds` = 43200, `farmville_seconds` = 345600

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Apricot Tree | `apricot_tree` | 11 | 1,100 | 12 h | 250 |  |
| ✅ | Golden Apricot Tree | `golden_apricot_tree` | never sold | free | 12 h | 375 | rare variety of apricot tree |
| ✅ | Galaxy Apricot Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_apricot_tree` | 11 | 35 gems | 12 h | 375 |  |
| ✅ | Rainbow Apricot Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_apricot_tree` | 11 | 35 gems | 12 h | 375 |  |
| ✅ | Sunset Apricot Tree (a limited variety: values estimated in FarmVille's style) | `sunset_apricot_tree` | 11 | 35 gems | 12 h | 375 |  |
| ✅ | Cotton Candy Apricot Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_apricot_tree` | 11 | 35 gems | 12 h | 375 |  |

### Pomegranate Trees

Pomegranate trees, and the rare variety an Orchard can sprout from them.

Shared: `cycle_seconds` = 43200, `farmville_seconds` = 432000

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Pomegranate Tree | `pomegranate_tree` | 14 | 1,450 | 12 h | 340 |  |
| ✅ | Wonderful Pomegranate Tree | `wonderful_pomegranate_tree` | never sold | free | 12 h | 510 | rare variety of pomegranate tree |
| ✅ | Galaxy Pomegranate Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_pomegranate_tree` | 14 | 35 gems | 12 h | 510 |  |
| ✅ | Rainbow Pomegranate Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_pomegranate_tree` | 14 | 35 gems | 12 h | 510 |  |
| ✅ | Golden Pomegranate Tree (a limited variety: values estimated in FarmVille's style) | `golden_pomegranate_tree` | 14 | 35 gems | 12 h | 510 |  |
| ✅ | Sunset Pomegranate Tree (a limited variety: values estimated in FarmVille's style) | `sunset_pomegranate_tree` | 14 | 35 gems | 12 h | 510 |  |
| ✅ | Cotton Candy Pomegranate Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_pomegranate_tree` | 14 | 35 gems | 12 h | 510 |  |

### Olive Trees

Olive trees, and the rare variety an Orchard can sprout from them.

Shared: `cycle_seconds` = 43200, `farmville_seconds` = 345600

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Olive Tree | `olive_tree` | 16 | 1,750 | 12 h | 360 |  |
| ✅ | Mission Olive Tree | `mission_olive_tree` | never sold | free | 12 h | 540 | rare variety of olive tree |
| ✅ | Galaxy Olive Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_olive_tree` | 16 | 35 gems | 12 h | 540 |  |
| ✅ | Rainbow Olive Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_olive_tree` | 16 | 35 gems | 12 h | 540 |  |
| ✅ | Golden Olive Tree (a limited variety: values estimated in FarmVille's style) | `golden_olive_tree` | 16 | 35 gems | 12 h | 540 |  |
| ✅ | Sunset Olive Tree (a limited variety: values estimated in FarmVille's style) | `sunset_olive_tree` | 16 | 35 gems | 12 h | 540 |  |
| ✅ | Cotton Candy Olive Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_olive_tree` | 16 | 35 gems | 12 h | 540 |  |

### Coconut Trees

Coconut trees, and the rare variety an Orchard can sprout from them.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Coconut Tree | `coconut_tree` | 18 | 2,250 | 12 h | 380 |  |
| ✅ | King Coconut Tree | `king_coconut_tree` | never sold | free | 12 h | 570 | rare variety of coconut tree |
| ✅ | Galaxy Coconut Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_coconut_tree` | 18 | 35 gems | 12 h | 570 |  |
| ✅ | Rainbow Coconut Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_coconut_tree` | 18 | 35 gems | 12 h | 570 |  |
| ✅ | Golden Coconut Tree (a limited variety: values estimated in FarmVille's style) | `golden_coconut_tree` | 18 | 35 gems | 12 h | 570 |  |
| ✅ | Sunset Coconut Tree (a limited variety: values estimated in FarmVille's style) | `sunset_coconut_tree` | 18 | 35 gems | 12 h | 570 |  |
| ✅ | Cotton Candy Coconut Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_coconut_tree` | 18 | 35 gems | 12 h | 570 |  |

### Lime Trees

From FarmVille's tree list.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Lime Tree (values estimated in FarmVille's style) | `lime_tree` | 21 | 6,950 | 12 h | 1245 |  |
| ✅ | Galaxy Lime Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_lime_tree` | 21 | 35 gems | 12 h | 1870 |  |
| ✅ | Rainbow Lime Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_lime_tree` | 21 | 35 gems | 12 h | 1870 |  |
| ✅ | Golden Lime Tree (a limited variety: values estimated in FarmVille's style) | `golden_lime_tree` | 21 | 35 gems | 12 h | 1870 |  |
| ✅ | Sunset Lime Tree (a limited variety: values estimated in FarmVille's style) | `sunset_lime_tree` | 21 | 35 gems | 12 h | 1870 |  |
| ✅ | Cotton Candy Lime Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_lime_tree` | 21 | 35 gems | 12 h | 1870 |  |

### Grapefruit Trees

From FarmVille's tree list.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Grapefruit Tree (values estimated in FarmVille's style) | `grapefruit_tree` | 22 | 4,300 | 12 h | 775 |  |
| ✅ | Galaxy Grapefruit Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_grapefruit_tree` | 22 | 35 gems | 12 h | 1160 |  |
| ✅ | Rainbow Grapefruit Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_grapefruit_tree` | 22 | 35 gems | 12 h | 1160 |  |
| ✅ | Golden Grapefruit Tree (a limited variety: values estimated in FarmVille's style) | `golden_grapefruit_tree` | 22 | 35 gems | 12 h | 1160 |  |
| ✅ | Sunset Grapefruit Tree (a limited variety: values estimated in FarmVille's style) | `sunset_grapefruit_tree` | 22 | 35 gems | 12 h | 1160 |  |
| ✅ | Cotton Candy Grapefruit Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_grapefruit_tree` | 22 | 35 gems | 12 h | 1160 |  |

### Mandarin Trees

From FarmVille's tree list.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Mandarin Tree (values estimated in FarmVille's style) | `mandarin_tree` | 24 | 6,150 | 12 h | 1105 |  |
| ✅ | Galaxy Mandarin Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_mandarin_tree` | 24 | 35 gems | 12 h | 1660 |  |
| ✅ | Rainbow Mandarin Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_mandarin_tree` | 24 | 35 gems | 12 h | 1660 |  |
| ✅ | Golden Mandarin Tree (a limited variety: values estimated in FarmVille's style) | `golden_mandarin_tree` | 24 | 35 gems | 12 h | 1660 |  |
| ✅ | Sunset Mandarin Tree (a limited variety: values estimated in FarmVille's style) | `sunset_mandarin_tree` | 24 | 35 gems | 12 h | 1660 |  |
| ✅ | Cotton Candy Mandarin Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_mandarin_tree` | 24 | 35 gems | 12 h | 1660 |  |

### Date Trees

From FarmVille's tree list.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Date Tree (values estimated in FarmVille's style) | `date_tree` | 26 | 4,950 | 12 h | 880 |  |
| ✅ | Galaxy Date Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_date_tree` | 26 | 50 gems | 12 h | 1320 |  |
| ✅ | Rainbow Date Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_date_tree` | 26 | 50 gems | 12 h | 1320 |  |
| ✅ | Golden Date Tree (a limited variety: values estimated in FarmVille's style) | `golden_date_tree` | 26 | 50 gems | 12 h | 1320 |  |
| ✅ | Sunset Date Tree (a limited variety: values estimated in FarmVille's style) | `sunset_date_tree` | 26 | 50 gems | 12 h | 1320 |  |
| ✅ | Cotton Candy Date Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_date_tree` | 26 | 50 gems | 12 h | 1320 |  |

### Guava Trees

From FarmVille's tree list.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Guava Tree (values estimated in FarmVille's style) | `guava_tree` | 27 | 5,100 | 12 h | 910 |  |
| ✅ | Galaxy Guava Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_guava_tree` | 27 | 50 gems | 12 h | 1365 |  |
| ✅ | Rainbow Guava Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_guava_tree` | 27 | 50 gems | 12 h | 1365 |  |
| ✅ | Golden Guava Tree (a limited variety: values estimated in FarmVille's style) | `golden_guava_tree` | 27 | 50 gems | 12 h | 1365 |  |
| ✅ | Sunset Guava Tree (a limited variety: values estimated in FarmVille's style) | `sunset_guava_tree` | 27 | 50 gems | 12 h | 1365 |  |
| ✅ | Cotton Candy Guava Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_guava_tree` | 27 | 50 gems | 12 h | 1365 |  |

### Persimmon Trees

From FarmVille's tree list.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Persimmon Tree (values estimated in FarmVille's style) | `persimmon_tree` | 29 | 7,200 | 12 h | 1285 |  |
| ✅ | Galaxy Persimmon Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_persimmon_tree` | 29 | 50 gems | 12 h | 1930 |  |
| ✅ | Rainbow Persimmon Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_persimmon_tree` | 29 | 50 gems | 12 h | 1930 |  |
| ✅ | Golden Persimmon Tree (a limited variety: values estimated in FarmVille's style) | `golden_persimmon_tree` | 29 | 50 gems | 12 h | 1930 |  |
| ✅ | Sunset Persimmon Tree (a limited variety: values estimated in FarmVille's style) | `sunset_persimmon_tree` | 29 | 50 gems | 12 h | 1930 |  |
| ✅ | Cotton Candy Persimmon Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_persimmon_tree` | 29 | 50 gems | 12 h | 1930 |  |

### Starfruit Trees

From FarmVille's tree list.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Starfruit Tree (values estimated in FarmVille's style) | `starfruit_tree` | 31 | 7,600 | 12 h | 1355 |  |
| ✅ | Galaxy Starfruit Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_starfruit_tree` | 31 | 50 gems | 12 h | 2030 |  |
| ✅ | Rainbow Starfruit Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_starfruit_tree` | 31 | 50 gems | 12 h | 2030 |  |
| ✅ | Golden Starfruit Tree (a limited variety: values estimated in FarmVille's style) | `golden_starfruit_tree` | 31 | 50 gems | 12 h | 2030 |  |
| ✅ | Sunset Starfruit Tree (a limited variety: values estimated in FarmVille's style) | `sunset_starfruit_tree` | 31 | 50 gems | 12 h | 2030 |  |
| ✅ | Cotton Candy Starfruit Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_starfruit_tree` | 31 | 50 gems | 12 h | 2030 |  |

### Passion Fruit Trees

From FarmVille's tree list.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Passion Fruit Tree (values estimated in FarmVille's style) | `passion_fruit_tree` | 33 | 10,000 | 12 h | 1785 |  |
| ✅ | Galaxy Passion Fruit Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_passion_fruit_tree` | 33 | 50 gems | 12 h | 2680 |  |
| ✅ | Rainbow Passion Fruit Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_passion_fruit_tree` | 33 | 50 gems | 12 h | 2680 |  |
| ✅ | Golden Passion Fruit Tree (a limited variety: values estimated in FarmVille's style) | `golden_passion_fruit_tree` | 33 | 50 gems | 12 h | 2680 |  |
| ✅ | Sunset Passion Fruit Tree (a limited variety: values estimated in FarmVille's style) | `sunset_passion_fruit_tree` | 33 | 50 gems | 12 h | 2680 |  |
| ✅ | Cotton Candy Passion Fruit Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_passion_fruit_tree` | 33 | 50 gems | 12 h | 2680 |  |

### Jackfruit Trees

From FarmVille's tree list.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Jackfruit Tree (values estimated in FarmVille's style) | `jackfruit_tree` | 35 | 6,300 | 12 h | 1125 |  |
| ✅ | Galaxy Jackfruit Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_jackfruit_tree` | 35 | 50 gems | 12 h | 1690 |  |
| ✅ | Rainbow Jackfruit Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_jackfruit_tree` | 35 | 50 gems | 12 h | 1690 |  |
| ✅ | Golden Jackfruit Tree (a limited variety: values estimated in FarmVille's style) | `golden_jackfruit_tree` | 35 | 50 gems | 12 h | 1690 |  |
| ✅ | Sunset Jackfruit Tree (a limited variety: values estimated in FarmVille's style) | `sunset_jackfruit_tree` | 35 | 50 gems | 12 h | 1690 |  |
| ✅ | Cotton Candy Jackfruit Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_jackfruit_tree` | 35 | 50 gems | 12 h | 1690 |  |

### Asian Pear Trees

From FarmVille's tree list.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Asian Pear Tree (values estimated in FarmVille's style) | `asian_pear_tree` | 37 | 4,400 | 8 h | 785 |  |
| ✅ | Galaxy Asian Pear Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_asian_pear_tree` | 37 | 50 gems | 8 h | 1180 |  |
| ✅ | Rainbow Asian Pear Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_asian_pear_tree` | 37 | 50 gems | 8 h | 1180 |  |
| ✅ | Golden Asian Pear Tree (a limited variety: values estimated in FarmVille's style) | `golden_asian_pear_tree` | 37 | 50 gems | 8 h | 1180 |  |
| ✅ | Sunset Asian Pear Tree (a limited variety: values estimated in FarmVille's style) | `sunset_asian_pear_tree` | 37 | 50 gems | 8 h | 1180 |  |
| ✅ | Cotton Candy Asian Pear Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_asian_pear_tree` | 37 | 50 gems | 8 h | 1180 |  |

### Tamarind Trees

From FarmVille's tree list.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Tamarind Tree (values estimated in FarmVille's style) | `tamarind_tree` | 39 | 6,900 | 12 h | 1235 |  |
| ✅ | Galaxy Tamarind Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_tamarind_tree` | 39 | 50 gems | 12 h | 1850 |  |
| ✅ | Rainbow Tamarind Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_tamarind_tree` | 39 | 50 gems | 12 h | 1850 |  |
| ✅ | Golden Tamarind Tree (a limited variety: values estimated in FarmVille's style) | `golden_tamarind_tree` | 39 | 50 gems | 12 h | 1850 |  |
| ✅ | Sunset Tamarind Tree (a limited variety: values estimated in FarmVille's style) | `sunset_tamarind_tree` | 39 | 50 gems | 12 h | 1850 |  |
| ✅ | Cotton Candy Tamarind Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_tamarind_tree` | 39 | 50 gems | 12 h | 1850 |  |

### Almond Trees

From FarmVille's tree list.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Almond Tree (values estimated in FarmVille's style; FarmVille sold nut trees for Farm Cash) | `almond_tree` | 5 | 3 gems | 12 h | 255 |  |
| ✅ | Galaxy Almond Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_almond_tree` | 5 | 20 gems | 12 h | 380 |  |
| ✅ | Rainbow Almond Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_almond_tree` | 5 | 20 gems | 12 h | 380 |  |
| ✅ | Golden Almond Tree (a limited variety: values estimated in FarmVille's style) | `golden_almond_tree` | 5 | 20 gems | 12 h | 380 |  |
| ✅ | Sunset Almond Tree (a limited variety: values estimated in FarmVille's style) | `sunset_almond_tree` | 5 | 20 gems | 12 h | 380 |  |
| ✅ | Cotton Candy Almond Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_almond_tree` | 5 | 20 gems | 12 h | 380 |  |

### Walnut Trees

From FarmVille's tree list.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Walnut Tree (values estimated in FarmVille's style; FarmVille sold nut trees for Farm Cash) | `walnut_tree` | 11 | 5 gems | 12 h | 405 |  |
| ✅ | Galaxy Walnut Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_walnut_tree` | 11 | 35 gems | 12 h | 610 |  |
| ✅ | Rainbow Walnut Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_walnut_tree` | 11 | 35 gems | 12 h | 610 |  |
| ✅ | Golden Walnut Tree (a limited variety: values estimated in FarmVille's style) | `golden_walnut_tree` | 11 | 35 gems | 12 h | 610 |  |
| ✅ | Sunset Walnut Tree (a limited variety: values estimated in FarmVille's style) | `sunset_walnut_tree` | 11 | 35 gems | 12 h | 610 |  |
| ✅ | Cotton Candy Walnut Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_walnut_tree` | 11 | 35 gems | 12 h | 610 |  |

### Cashew Trees

From FarmVille's tree list.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Cashew Tree (values estimated in FarmVille's style; FarmVille sold nut trees for Farm Cash) | `cashew_tree` | 17 | 6 gems | 12 h | 525 |  |
| ✅ | Galaxy Cashew Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_cashew_tree` | 17 | 35 gems | 12 h | 790 |  |
| ✅ | Rainbow Cashew Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_cashew_tree` | 17 | 35 gems | 12 h | 790 |  |
| ✅ | Golden Cashew Tree (a limited variety: values estimated in FarmVille's style) | `golden_cashew_tree` | 17 | 35 gems | 12 h | 790 |  |
| ✅ | Sunset Cashew Tree (a limited variety: values estimated in FarmVille's style) | `sunset_cashew_tree` | 17 | 35 gems | 12 h | 790 |  |
| ✅ | Cotton Candy Cashew Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_cashew_tree` | 17 | 35 gems | 12 h | 790 |  |

### Chestnut Trees

From FarmVille's tree list.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Chestnut Tree (values estimated in FarmVille's style; FarmVille sold nut trees for Farm Cash) | `chestnut_tree` | 8 | 6 gems | 8 h | 260 |  |
| ✅ | Galaxy Chestnut Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_chestnut_tree` | 8 | 20 gems | 8 h | 390 |  |
| ✅ | Rainbow Chestnut Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_chestnut_tree` | 8 | 20 gems | 8 h | 390 |  |
| ✅ | Golden Chestnut Tree (a limited variety: values estimated in FarmVille's style) | `golden_chestnut_tree` | 8 | 20 gems | 8 h | 390 |  |
| ✅ | Sunset Chestnut Tree (a limited variety: values estimated in FarmVille's style) | `sunset_chestnut_tree` | 8 | 20 gems | 8 h | 390 |  |
| ✅ | Cotton Candy Chestnut Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_chestnut_tree` | 8 | 20 gems | 8 h | 390 |  |

### Hazelnut Trees

From FarmVille's tree list.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Hazelnut Tree (values estimated in FarmVille's style; FarmVille sold nut trees for Farm Cash) | `hazelnut_tree` | 14 | 5 gems | 8 h | 300 |  |
| ✅ | Galaxy Hazelnut Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_hazelnut_tree` | 14 | 35 gems | 8 h | 450 |  |
| ✅ | Rainbow Hazelnut Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_hazelnut_tree` | 14 | 35 gems | 8 h | 450 |  |
| ✅ | Golden Hazelnut Tree (a limited variety: values estimated in FarmVille's style) | `golden_hazelnut_tree` | 14 | 35 gems | 8 h | 450 |  |
| ✅ | Sunset Hazelnut Tree (a limited variety: values estimated in FarmVille's style) | `sunset_hazelnut_tree` | 14 | 35 gems | 8 h | 450 |  |
| ✅ | Cotton Candy Hazelnut Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_hazelnut_tree` | 14 | 35 gems | 8 h | 450 |  |

### Pecan Trees

From FarmVille's tree list.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Pecan Tree (values estimated in FarmVille's style; FarmVille sold nut trees for Farm Cash) | `pecan_tree` | 20 | 7 gems | 8 h | 400 |  |
| ✅ | Galaxy Pecan Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_pecan_tree` | 20 | 35 gems | 8 h | 600 |  |
| ✅ | Rainbow Pecan Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_pecan_tree` | 20 | 35 gems | 8 h | 600 |  |
| ✅ | Golden Pecan Tree (a limited variety: values estimated in FarmVille's style) | `golden_pecan_tree` | 20 | 35 gems | 8 h | 600 |  |
| ✅ | Sunset Pecan Tree (a limited variety: values estimated in FarmVille's style) | `sunset_pecan_tree` | 20 | 35 gems | 8 h | 600 |  |
| ✅ | Cotton Candy Pecan Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_pecan_tree` | 20 | 35 gems | 8 h | 600 |  |

### Pistachio Trees

From FarmVille's tree list.

| | Item | id | Unlock | Cost | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|
| ✅ | Pistachio Tree (values estimated in FarmVille's style; FarmVille sold nut trees for Farm Cash) | `pistachio_tree` | 23 | 8 gems | 8 h | 450 |  |
| ✅ | Galaxy Pistachio Tree (a limited variety: values estimated in FarmVille's style) | `galaxy_pistachio_tree` | 23 | 35 gems | 8 h | 675 |  |
| ✅ | Rainbow Pistachio Tree (a limited variety: values estimated in FarmVille's style) | `rainbow_pistachio_tree` | 23 | 35 gems | 8 h | 675 |  |
| ✅ | Golden Pistachio Tree (a limited variety: values estimated in FarmVille's style) | `golden_pistachio_tree` | 23 | 35 gems | 8 h | 675 |  |
| ✅ | Sunset Pistachio Tree (a limited variety: values estimated in FarmVille's style) | `sunset_pistachio_tree` | 23 | 35 gems | 8 h | 675 |  |
| ✅ | Cotton Candy Pistachio Tree (a limited variety: values estimated in FarmVille's style) | `cotton_candy_pistachio_tree` | 23 | 35 gems | 8 h | 675 |  |

## Animals

Animals: collected every cycle; live in the building whose holds lists them. stray_only animals wander in and are adopted, never bought.

### Chickens

Live in the Chicken Coop; breeds decide which Mystery Eggs turn up.

| | Item | id | Unlock | Cost | Gives | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|---|
| ✅ | White Chicken | `chicken` | 1 | 120 | Eggs | 4 h | 40 | breed: white |
| ✅ | Brown Chicken | `brown_chicken` | 5 | 5 gems | Brown Eggs | 4 h | 45 | breed: brown |
| ✅ | Rhode Island Red | `red_chicken` | 9 | 8 gems | Eggs | 4 h | 50 | breed: red |
| ✅ | Scots Grey | `grey_chicken` | 12 | 12 gems | Eggs | 4 h | 55 | breed: grey |
| ✅ | Black Chicken | `black_chicken` | never sold | free | Eggs | 4 h | 60 | breed: black |
| ✅ | Golden Chicken | `golden_chicken` | never sold | free | Golden Eggs | 4 h | 90 | breed: golden |
| ✅ | Cornish Hen | `cornish_chicken` | never sold | free | Eggs | 4 h | 70 | breed: cornish |
| ✅ | Rooster | `rooster` | never sold | free | Nothing | 4 h | 0 | stray, needs a chicken coop |
| ✅ | Chick | `chick` | never sold | free | Eggs | 4 h | 15 |  |
| ✅ | Silkie Chicken (a limited coat: values estimated in FarmVille's style) | `silkie_chicken` | 1 | 20 gems | Eggs | 4 h | 60 |  |
| ✅ | Peacock Chicken (a limited coat: values estimated in FarmVille's style) | `peacock_chicken` | 1 | 20 gems | Eggs | 4 h | 60 |  |
| ✅ | Flame Chicken (a limited coat: values estimated in FarmVille's style) | `flame_chicken` | 1 | 20 gems | Eggs | 4 h | 60 |  |
| ✅ | Bubblegum Chicken (a limited coat: values estimated in FarmVille's style) | `bubblegum_chicken` | 1 | 20 gems | Eggs | 4 h | 60 |  |
| ✅ | Galaxy Chicken (a limited coat: values estimated in FarmVille's style) | `galaxy_chicken` | 1 | 20 gems | Eggs | 4 h | 60 |  |
| ✅ | Royal Chicken (a limited coat: values estimated in FarmVille's style) | `royal_chicken` | 1 | 20 gems | Eggs | 4 h | 60 |  |

### Turkeys

Share the Chicken Coop. A Baby Turkey grows up after its first collection.

| | Item | id | Unlock | Cost | Gives | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|---|
| ✅ | Turkey | `turkey` | 10 | 800 | Feathers | 4 h | 120 |  |
| ✅ | Baby Turkey | `baby_turkey` | 10 | 7 gems | Feathers | 4 h | 40 |  |
| ✅ | Wild Turkey | `wild_turkey` | never sold | free | Feathers | 4 h | 160 |  |
| ✅ | Peacock Turkey (a limited coat: values estimated in FarmVille's style) | `peacock_turkey` | 10 | 20 gems | Feathers | 4 h | 180 |  |
| ✅ | Royal Turkey (a limited coat: values estimated in FarmVille's style) | `royal_turkey` | 10 | 20 gems | Feathers | 4 h | 180 |  |
| ✅ | Autumn Turkey (a limited coat: values estimated in FarmVille's style) | `autumn_turkey` | 10 | 20 gems | Feathers | 4 h | 180 |  |
| ✅ | Bubblegum Turkey (a limited coat: values estimated in FarmVille's style) | `bubblegum_turkey` | 10 | 20 gems | Feathers | 4 h | 180 |  |
| ✅ | Midnight Turkey (a limited coat: values estimated in FarmVille's style) | `midnight_turkey` | 10 | 20 gems | Feathers | 4 h | 180 |  |

### Ducks

Live in the Duck Pond. The Ugly Duckling grows into a Swan.

| | Item | id | Unlock | Cost | Gives | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|---|
| ✅ | Duck | `duck` | 4 | 200 | Feathers | 4 h | 60 |  |
| ✅ | Ugly Duckling | `ugly_duckling` | never sold | free | Feathers | 4 h | 60 |  |
| ✅ | Swan | `swan` | never sold | free | Feathers | 4 h | 180 |  |
| ✅ | Belted Duck | `belted_duck` | never sold | free | Feathers | 4 h | 90 |  |
| ✅ | Rubber Duck (a limited coat: values estimated in FarmVille's style) | `rubber_duck` | 4 | 20 gems | Feathers | 4 h | 90 |  |
| ✅ | Mandarin Duck (a limited coat: values estimated in FarmVille's style) | `mandarin_duck` | 4 | 20 gems | Feathers | 4 h | 90 |  |
| ✅ | Rainbow Duck (a limited coat: values estimated in FarmVille's style) | `rainbow_duck` | 4 | 20 gems | Feathers | 4 h | 90 |  |
| ✅ | Mint Duck (a limited coat: values estimated in FarmVille's style) | `mint_duck` | 4 | 20 gems | Feathers | 4 h | 90 |  |
| ✅ | Galaxy Duck (a limited coat: values estimated in FarmVille's style) | `galaxy_duck` | 4 | 20 gems | Feathers | 4 h | 90 |  |

### Geese

Share the Duck Pond.

| | Item | id | Unlock | Cost | Gives | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|---|
| ✅ | Goose | `goose` | 13 | 1,050 | Down | 4 h | 150 |  |
| ✅ | Golden Goose (a limited coat: values estimated in FarmVille's style) | `golden_goose` | 13 | 20 gems | Down | 4 h | 225 |  |
| ✅ | Storm Goose (a limited coat: values estimated in FarmVille's style) | `storm_goose` | 13 | 20 gems | Down | 4 h | 225 |  |
| ✅ | Rainbow Goose (a limited coat: values estimated in FarmVille's style) | `rainbow_goose` | 13 | 20 gems | Down | 4 h | 225 |  |
| ✅ | Pink Goose (a limited coat: values estimated in FarmVille's style) | `pink_goose` | 13 | 20 gems | Down | 4 h | 225 |  |
| ✅ | Tuxedo Goose (a limited coat: values estimated in FarmVille's style) | `tuxedo_goose` | 13 | 20 gems | Down | 4 h | 225 |  |

### Cows

Live in the Dairy Farm. A bull brings calves of the breeds inside, raised in the Nursery.

| | Item | id | Unlock | Cost | Gives | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|---|
| ✅ | Cow | `cow` | 3 | 300 | Milk | 4 h | 85 |  |
| ✅ | Bull | `bull` | never sold | free | Nothing | 4 h | 0 | stray, needs a cow shed |
| ✅ | Calf | `calf` | never sold | free | Milk | 4 h | 20 |  |
| ✅ | Brown Cow | `brown_cow` | never sold | free | Chocolate Milk | 4 h | 110 |  |
| ✅ | Pink Cow | `pink_cow` | never sold | free | Strawberry Milk | 4 h | 140 |  |
| ✅ | Jersey Cow (values estimated in FarmVille's style) | `jersey_cow` | 8 | 18 gems | Milk | 4 h | 120 |  |
| ✅ | Longhorn Cattle | `longhorn` | 10 | 20 gems | Milk | 4 h | 130 |  |
| ✅ | Hereford Cow | `hereford_cow` | 12 | 22 gems | Milk | 4 h | 140 |  |
| ✅ | Gelbvieh Cow | `gelbvieh_cow` | 14 | 22 gems | Milk | 4 h | 140 |  |
| ✅ | Galician Blond Cow | `galician_blond_cow` | 16 | 24 gems | Milk | 4 h | 150 |  |
| ✅ | Red Cow (values estimated in FarmVille's style) | `red_cow` | 30 | 160,000 | Milk | 4 h | 600 |  |
| ✅ | Belted Cow (values estimated in FarmVille's style) | `belted_cow` | 40 | 40,000 | Milk | 4 h | 300 |  |
| ✅ | Brown Calf | `brown_calf` | never sold | free | Milk | 4 h | 20 |  |
| ✅ | Pink Calf | `pink_calf` | never sold | free | Milk | 4 h | 20 |  |
| ✅ | Jersey Calf | `jersey_calf` | never sold | free | Milk | 4 h | 20 |  |
| ✅ | Longhorn Calf | `longhorn_calf` | never sold | free | Milk | 4 h | 20 |  |
| ✅ | Hereford Calf | `hereford_calf` | never sold | free | Milk | 4 h | 20 |  |
| ✅ | Gelbvieh Calf | `gelbvieh_calf` | never sold | free | Milk | 4 h | 20 |  |
| ✅ | Galician Blond Calf | `galician_blond_calf` | never sold | free | Milk | 4 h | 20 |  |
| ✅ | Red Calf | `red_calf` | never sold | free | Milk | 4 h | 20 |  |
| ✅ | Belted Calf | `belted_calf` | never sold | free | Milk | 4 h | 20 |  |
| ✅ | Strawberry Cow (a limited coat: values estimated in FarmVille's style) | `strawberry_cow` | 3 | 50 gems | Milk | 4 h | 130 |  |
| ✅ | Strawberry Calf | `strawberry_calf` | never sold | free | Milk | 4 h | 20 |  |
| ✅ | Highland Cow (a limited coat: values estimated in FarmVille's style) | `highland_cow` | 3 | 50 gems | Milk | 4 h | 130 |  |
| ✅ | Highland Calf | `highland_calf` | never sold | free | Milk | 4 h | 20 |  |
| ✅ | Galaxy Cow (a limited coat: values estimated in FarmVille's style) | `galaxy_cow` | 3 | 50 gems | Milk | 4 h | 130 |  |
| ✅ | Galaxy Calf | `galaxy_calf` | never sold | free | Milk | 4 h | 20 |  |
| ✅ | Tiger Cow (a limited coat: values estimated in FarmVille's style) | `tiger_cow` | 3 | 50 gems | Milk | 4 h | 130 |  |
| ✅ | Tiger Calf | `tiger_calf` | never sold | free | Milk | 4 h | 20 |  |
| ✅ | Panda Cow (a limited coat: values estimated in FarmVille's style) | `panda_cow` | 3 | 50 gems | Milk | 4 h | 130 |  |
| ✅ | Panda Calf | `panda_calf` | never sold | free | Milk | 4 h | 20 |  |
| ✅ | Rainbow Cow (a limited coat: values estimated in FarmVille's style) | `rainbow_cow` | 3 | 50 gems | Milk | 4 h | 130 |  |
| ✅ | Rainbow Calf | `rainbow_calf` | never sold | free | Milk | 4 h | 20 |  |

### Oxen

Share the Dairy Farm.

| | Item | id | Unlock | Cost | Gives | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|---|
| ✅ | Ox | `ox` | 12 | 3,200 | Fertilizer | 8 h | 120 |  |

### Sheep

Live in the Sheep Pen. A ram brings lambs.

| | Item | id | Unlock | Cost | Gives | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|---|
| ✅ | Sheep | `sheep` | 5 | 560 | Wool | 4 h | 95 |  |
| ✅ | Ram | `ram` | never sold | free | Nothing | 4 h | 0 | stray, needs a sheep pen |
| ✅ | Lamb | `lamb` | never sold | free | Wool | 4 h | 20 |  |
| ✅ | Black Sheep | `black_sheep` | never sold | free | Black Wool | 4 h | 190 |  |
| ✅ | Mouflon Sheep | `mouflon_sheep` | never sold | free | Wool | 4 h | 210 |  |
| ✅ | Cloud Sheep (a limited coat: values estimated in FarmVille's style) | `cloud_sheep` | 5 | 35 gems | Wool | 4 h | 140 |  |
| ✅ | Cloud Lamb | `cloud_lamb` | never sold | free | Wool | 4 h | 20 |  |
| ✅ | Shorn Sheep (a limited coat: values estimated in FarmVille's style) | `shorn_sheep` | 5 | 35 gems | Wool | 4 h | 140 |  |
| ✅ | Shorn Lamb | `shorn_lamb` | never sold | free | Wool | 4 h | 20 |  |
| ✅ | Cotton Candy Sheep (a limited coat: values estimated in FarmVille's style) | `cotton_candy_sheep` | 5 | 35 gems | Wool | 4 h | 140 |  |
| ✅ | Cotton Candy Lamb | `cotton_candy_lamb` | never sold | free | Wool | 4 h | 20 |  |
| ✅ | Rainbow Sheep (a limited coat: values estimated in FarmVille's style) | `rainbow_sheep` | 5 | 35 gems | Wool | 4 h | 140 |  |
| ✅ | Rainbow Lamb | `rainbow_lamb` | never sold | free | Wool | 4 h | 20 |  |
| ✅ | Golden Ram (a limited coat: values estimated in FarmVille's style) | `golden_ram` | 5 | 35 gems | Wool | 4 h | 140 |  |
| ✅ | Golden Lamb | `golden_lamb` | never sold | free | Wool | 4 h | 20 |  |

### Llamas and Alpacas

Share the Sheep Pen; give fleece.

Shared: `product` = "Fleece", `cycle_seconds` = 28800, `farmville_seconds` = 172800

| | Item | id | Unlock | Cost | Gives | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|---|
| ✅ | Llama | `llama` | 18 | 1,600 | Fleece | 8 h | 320 |  |
| ✅ | Alpaca | `alpaca` | 16 | 4,800 | Fleece | 8 h | 150 |  |
| ✅ | Cotton Candy Alpaca (a limited coat: values estimated in FarmVille's style) | `cotton_candy_alpaca` | 16 | 50 gems | Fleece | 8 h | 225 |  |
| ✅ | Mint Alpaca (a limited coat: values estimated in FarmVille's style) | `mint_alpaca` | 16 | 50 gems | Fleece | 8 h | 225 |  |
| ✅ | Galaxy Alpaca (a limited coat: values estimated in FarmVille's style) | `galaxy_alpaca` | 16 | 50 gems | Fleece | 8 h | 225 |  |
| ✅ | Rainbow Llama (a limited coat: values estimated in FarmVille's style) | `rainbow_llama` | 18 | 50 gems | Fleece | 8 h | 480 |  |
| ✅ | Cocoa Llama (a limited coat: values estimated in FarmVille's style) | `cocoa_llama` | 18 | 50 gems | Fleece | 8 h | 480 |  |

### Pigs

Live in the Pig Pen and forage for truffles. Rare breeds are traded for truffles; a boar brings piglets.

| | Item | id | Unlock | Cost | Gives | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|---|
| ✅ | Pig | `pig` | 7 | 720 | Truffles | 4 h | 110 |  |
| ✅ | Berkshire Pig | `berkshire_pig` | never sold | free | Truffles | 4 h | 160 | traded for truffles |
| ✅ | Tamworth Pig | `tamworth_pig` | never sold | free | Truffles | 4 h | 170 | traded for truffles |
| ✅ | Spotted Pig | `spotted_pig` | never sold | free | Truffles | 4 h | 180 | traded for truffles |
| ✅ | Kunekune Pig | `kunekune_pig` | never sold | free | Truffles | 4 h | 200 | traded for truffles |
| ✅ | Boar | `boar` | never sold | free | Nothing | 4 h | 0 | stray, needs a pig pen |
| ✅ | Piglet | `piglet` | never sold | free | Truffles | 4 h | 20 |  |
| ✅ | Saddleback Pig (values estimated in FarmVille's style) | `saddleback_pig` | 35 | 8,000 | Truffles | 4 h | 260 |  |
| ✅ | Blueberry Pig (a limited coat: values estimated in FarmVille's style) | `blueberry_pig` | 7 | 35 gems | Truffles | 4 h | 165 |  |
| ✅ | Blueberry Piglet | `blueberry_piglet` | never sold | free | Truffles | 4 h | 20 |  |
| ✅ | Bumblebee Pig (a limited coat: values estimated in FarmVille's style) | `bumblebee_pig` | 7 | 35 gems | Truffles | 4 h | 165 |  |
| ✅ | Bumblebee Piglet | `bumblebee_piglet` | never sold | free | Truffles | 4 h | 20 |  |
| ✅ | Woolly Pig (a limited coat: values estimated in FarmVille's style) | `woolly_pig` | 7 | 35 gems | Truffles | 4 h | 165 |  |
| ✅ | Woolly Piglet | `woolly_piglet` | never sold | free | Truffles | 4 h | 20 |  |
| ✅ | Rainbow Pig (a limited coat: values estimated in FarmVille's style) | `rainbow_pig` | 7 | 35 gems | Truffles | 4 h | 165 |  |
| ✅ | Rainbow Piglet | `rainbow_piglet` | never sold | free | Truffles | 4 h | 20 |  |
| ✅ | Golden Pig (a limited coat: values estimated in FarmVille's style) | `golden_pig` | 7 | 35 gems | Truffles | 4 h | 165 |  |
| ✅ | Golden Piglet | `golden_piglet` | never sold | free | Truffles | 4 h | 20 |  |
| ✅ | Royal Pig (a limited coat: values estimated in FarmVille's style) | `royal_pig` | 7 | 35 gems | Truffles | 4 h | 165 |  |
| ✅ | Royal Piglet | `royal_piglet` | never sold | free | Truffles | 4 h | 20 |  |

### Goats

Live in the Goat Pen.

| | Item | id | Unlock | Cost | Gives | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|---|
| ✅ | Goat | `goat` | 9 | 960 | Goat Milk | 8 h | 200 |  |
| ✅ | Boer Goat | `boer_goat` | never sold | free | Goat Milk | 8 h | 260 |  |
| ✅ | Arapawa Goat (values estimated in FarmVille's style) | `arapawa_goat` | 55 | 13,000 | Goat Milk | 8 h | 420 |  |
| ✅ | Angora Goat (a limited coat: values estimated in FarmVille's style) | `angora_goat` | 9 | 35 gems | Goat Milk | 8 h | 300 |  |
| ✅ | Lavender Goat (a limited coat: values estimated in FarmVille's style) | `lavender_goat` | 9 | 35 gems | Goat Milk | 8 h | 300 |  |
| ✅ | Dalmatian Goat (a limited coat: values estimated in FarmVille's style) | `dalmatian_goat` | 9 | 35 gems | Goat Milk | 8 h | 300 |  |
| ✅ | Sunset Goat (a limited coat: values estimated in FarmVille's style) | `sunset_goat` | 9 | 35 gems | Goat Milk | 8 h | 300 |  |
| ✅ | Tuxedo Goat (a limited coat: values estimated in FarmVille's style) | `tuxedo_goat` | 9 | 35 gems | Goat Milk | 8 h | 300 |  |
| ✅ | Royal Goat (a limited coat: values estimated in FarmVille's style) | `royal_goat` | 9 | 35 gems | Goat Milk | 2 days | 300 |  |

### Horses

Live in the Horse Stable. A stallion brings foals.

| | Item | id | Unlock | Cost | Gives | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|---|
| ✅ | Horse | `horse` | 11 | 1,450 | Horse Hair | 12 h | 320 |  |
| ✅ | Pony | `pony` | 10 | 2,400 | Horse Hair | 8 h | 95 |  |
| ✅ | Stallion | `stallion` | never sold | free | Nothing | 4 h | 0 | stray, needs a horse stable |
| ✅ | Foal | `foal` | never sold | free | Horse Hair | 4 h | 20 |  |
| ✅ | Gray Horse | `gray_horse` | never sold | free | Horse Hair | 12 h | 340 |  |
| ✅ | Black Pony | `black_pony` | never sold | free | Horse Hair | 8 h | 110 |  |
| ✅ | Mustang | `mustang` | never sold | free | Horse Hair | 12 h | 360 |  |
| ✅ | Gray Foal | `gray_foal` | never sold | free | Horse Hair | 4 h | 20 |  |
| ✅ | Mustang Foal | `mustang_foal` | never sold | free | Horse Hair | 4 h | 20 |  |
| ✅ | Candy Horse (a limited coat: values estimated in FarmVille's style) | `candy_horse` | 11 | 50 gems | Horse Hair | 12 h | 480 |  |
| ✅ | Candy Foal | `candy_foal` | never sold | free | Horse Hair | 4 h | 20 |  |
| ✅ | Zebra Horse (a limited coat: values estimated in FarmVille's style) | `zebra_horse` | 11 | 50 gems | Horse Hair | 12 h | 480 |  |
| ✅ | Zebra Foal | `zebra_foal` | never sold | free | Horse Hair | 4 h | 20 |  |
| ✅ | Galaxy Horse (a limited coat: values estimated in FarmVille's style) | `galaxy_horse` | 11 | 50 gems | Horse Hair | 12 h | 480 |  |
| ✅ | Galaxy Foal | `galaxy_foal` | never sold | free | Horse Hair | 4 h | 20 |  |
| ✅ | Dapple Horse (a limited coat: values estimated in FarmVille's style) | `dapple_horse` | 11 | 50 gems | Horse Hair | 12 h | 480 |  |
| ✅ | Dapple Foal | `dapple_foal` | never sold | free | Horse Hair | 4 h | 20 |  |
| ✅ | Feather Horse (a limited coat: values estimated in FarmVille's style) | `feather_horse` | 11 | 50 gems | Horse Hair | 12 h | 480 |  |
| ✅ | Feather Foal | `feather_foal` | never sold | free | Horse Hair | 4 h | 20 |  |
| ✅ | Royal Horse (a limited coat: values estimated in FarmVille's style) | `royal_horse` | 11 | 90 gems | Horse Hair | 3 days | 480 |  |
| ✅ | Royal Foal | `royal_foal` | never sold | free | Horse Hair | 4 h | 20 |  |

### Donkeys

Share the Horse Stable.

| | Item | id | Unlock | Cost | Gives | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|---|
| ✅ | Donkey (Mystery Box only, as in FarmVille) | `donkey` | never sold | 1,300 | Donkey Milk | 8 h | 270 |  |

### Rabbits

Live in the Rabbit Hutch.

| | Item | id | Unlock | Cost | Gives | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|---|
| ✅ | Rabbit | `rabbit` | 8 | 640 | Fur | 4 h | 100 |  |
| ✅ | Cocoa Rabbit (a limited coat: values estimated in FarmVille's style) | `cocoa_rabbit` | 8 | 20 gems | Fur | 4 h | 150 |  |
| ✅ | Dutch Rabbit (a limited coat: values estimated in FarmVille's style) | `dutch_rabbit` | 8 | 20 gems | Fur | 4 h | 150 |  |
| ✅ | Galaxy Rabbit (a limited coat: values estimated in FarmVille's style) | `galaxy_rabbit` | 8 | 20 gems | Fur | 4 h | 150 |  |
| ✅ | Strawberry Rabbit (a limited coat: values estimated in FarmVille's style) | `strawberry_rabbit` | 8 | 20 gems | Fur | 4 h | 150 |  |
| ✅ | Sunset Rabbit (a limited coat: values estimated in FarmVille's style) | `sunset_rabbit` | 8 | 20 gems | Fur | 4 h | 150 |  |

### Bees

Join a Beehive that has a Queen Bee; make honey and pollinate crops.

| | Item | id | Unlock | Cost | Gives | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|---|
| ✅ | Bee | `bee` | never sold | free | Honey | 4 h | 6 |  |

### Turtles

A lost animal that lives in the Duck Pond.

| | Item | id | Unlock | Cost | Gives | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|---|
| ✅ | Turtle | `turtle` | never sold | free | Shells | 8 h | 130 |  |

### Wild Animals

Live in the Zoo (our own touch, after FarmVille's Zoo of 2011). The woodland ones are sold; the wolf, the moose and the bear come now and then when it is collected, the big cats as it grows.

Shared: `product` = "Zoo Tickets", `cycle_seconds` = 86400, `farmville_seconds` = 86400, `xp` = 5

| | Item | id | Unlock | Cost | Gives | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|---|
| ✅ | Red Squirrel | `squirrel` | 24 | 900 | Zoo Tickets | 1 day | 130 |  |
| ✅ | Doe | `doe` | 24 | 2,400 | Zoo Tickets | 1 day | 300 |  |
| ✅ | Stag | `stag` | 25 | 3,000 | Zoo Tickets | 1 day | 360 |  |
| ✅ | Fox | `fox` | 26 | 2,800 | Zoo Tickets | 1 day | 340 |  |
| ✅ | Raccoon | `raccoon` | 27 | 2,600 | Zoo Tickets | 1 day | 320 |  |
| ✅ | Barn Owl | `barn_owl` | 28 | 2,200 | Zoo Tickets | 1 day | 280 |  |
| ✅ | Spotted Doe | `spotted_doe` | 29 | 3,600 | Zoo Tickets | 1 day | 420 |  |
| ✅ | Spotted Stag | `spotted_stag` | 30 | 4,200 | Zoo Tickets | 1 day | 480 |  |
| ✅ | Wolf (our own touch: never sold; the Zoo brings it (data/zoo.json)) | `wolf` | never sold | free | Zoo Tickets | 1 day | 500 |  |
| ✅ | Moose (our own touch: never sold; the Zoo brings it (data/zoo.json)) | `moose` | never sold | free | Zoo Tickets | 1 day | 550 |  |
| ✅ | Brown Bear (our own touch: never sold; the Zoo brings it (data/zoo.json)) | `brown_bear` | never sold | free | Zoo Tickets | 1 day | 600 |  |
| ✅ | Lioness (our own touch: never sold; the Zoo brings it (data/zoo.json)) | `lioness` | never sold | free | Zoo Tickets | 1 day | 750 |  |
| ✅ | Leopard (our own touch: never sold; the Zoo brings it (data/zoo.json)) | `leopard` | never sold | free | Zoo Tickets | 1 day | 800 |  |
| ✅ | Black Panther (our own touch: never sold; the Zoo brings it (data/zoo.json)) | `black_panther` | never sold | free | Zoo Tickets | 1 day | 850 |  |
| ✅ | Lion (our own touch: never sold; the Zoo brings it (data/zoo.json)) | `lion` | never sold | free | Zoo Tickets | 1 day | 950 |  |
| ✅ | Tiger (our own touch: never sold; the Zoo brings it (data/zoo.json)) | `tiger` | never sold | free | Zoo Tickets | 1 day | 900 |  |
| ✅ | Galaxy Tiger (a limited coat: values estimated in FarmVille's style) | `galaxy_tiger` | 24 | 75 gems | Zoo Tickets | 1 day | 1350 |  |
| ✅ | Rainbow Tiger (a limited coat: values estimated in FarmVille's style) | `rainbow_tiger` | 24 | 75 gems | Zoo Tickets | 1 day | 1350 |  |
| ✅ | Golden Tiger (a limited coat: values estimated in FarmVille's style) | `golden_tiger` | 24 | 75 gems | Zoo Tickets | 1 day | 1350 |  |
| ✅ | Sunset Tiger (a limited coat: values estimated in FarmVille's style) | `sunset_tiger` | 24 | 75 gems | Zoo Tickets | 1 day | 1350 |  |
| ✅ | Cotton Candy Tiger (a limited coat: values estimated in FarmVille's style) | `cotton_candy_tiger` | 24 | 75 gems | Zoo Tickets | 1 day | 1350 |  |
| ✅ | Galaxy Lion (a limited coat: values estimated in FarmVille's style) | `galaxy_lion` | 24 | 75 gems | Zoo Tickets | 1 day | 1425 |  |
| ✅ | Rainbow Lion (a limited coat: values estimated in FarmVille's style) | `rainbow_lion` | 24 | 75 gems | Zoo Tickets | 1 day | 1425 |  |
| ✅ | Golden Lion (a limited coat: values estimated in FarmVille's style) | `golden_lion` | 24 | 75 gems | Zoo Tickets | 1 day | 1425 |  |
| ✅ | Sunset Lion (a limited coat: values estimated in FarmVille's style) | `sunset_lion` | 24 | 75 gems | Zoo Tickets | 1 day | 1425 |  |
| ✅ | Cotton Candy Lion (a limited coat: values estimated in FarmVille's style) | `cotton_candy_lion` | 24 | 75 gems | Zoo Tickets | 1 day | 1425 |  |
| ✅ | Galaxy Lioness (a limited coat: values estimated in FarmVille's style) | `galaxy_lioness` | 24 | 75 gems | Zoo Tickets | 1 day | 1125 |  |
| ✅ | Rainbow Lioness (a limited coat: values estimated in FarmVille's style) | `rainbow_lioness` | 24 | 75 gems | Zoo Tickets | 1 day | 1125 |  |
| ✅ | Golden Lioness (a limited coat: values estimated in FarmVille's style) | `golden_lioness` | 24 | 75 gems | Zoo Tickets | 1 day | 1125 |  |
| ✅ | Sunset Lioness (a limited coat: values estimated in FarmVille's style) | `sunset_lioness` | 24 | 75 gems | Zoo Tickets | 1 day | 1125 |  |
| ✅ | Cotton Candy Lioness (a limited coat: values estimated in FarmVille's style) | `cotton_candy_lioness` | 24 | 75 gems | Zoo Tickets | 1 day | 1125 |  |
| ✅ | Galaxy Leopard (a limited coat: values estimated in FarmVille's style) | `galaxy_leopard` | 24 | 75 gems | Zoo Tickets | 1 day | 1200 |  |
| ✅ | Rainbow Leopard (a limited coat: values estimated in FarmVille's style) | `rainbow_leopard` | 24 | 75 gems | Zoo Tickets | 1 day | 1200 |  |
| ✅ | Golden Leopard (a limited coat: values estimated in FarmVille's style) | `golden_leopard` | 24 | 75 gems | Zoo Tickets | 1 day | 1200 |  |
| ✅ | Sunset Leopard (a limited coat: values estimated in FarmVille's style) | `sunset_leopard` | 24 | 75 gems | Zoo Tickets | 1 day | 1200 |  |
| ✅ | Cotton Candy Leopard (a limited coat: values estimated in FarmVille's style) | `cotton_candy_leopard` | 24 | 75 gems | Zoo Tickets | 1 day | 1200 |  |
| ✅ | Galaxy Black Panther (a limited coat: values estimated in FarmVille's style) | `galaxy_black_panther` | 24 | 75 gems | Zoo Tickets | 1 day | 1275 |  |
| ✅ | Rainbow Black Panther (a limited coat: values estimated in FarmVille's style) | `rainbow_black_panther` | 24 | 75 gems | Zoo Tickets | 1 day | 1275 |  |
| ✅ | Golden Black Panther (a limited coat: values estimated in FarmVille's style) | `golden_black_panther` | 24 | 75 gems | Zoo Tickets | 1 day | 1275 |  |
| ✅ | Sunset Black Panther (a limited coat: values estimated in FarmVille's style) | `sunset_black_panther` | 24 | 75 gems | Zoo Tickets | 1 day | 1275 |  |
| ✅ | Cotton Candy Black Panther (a limited coat: values estimated in FarmVille's style) | `cotton_candy_black_panther` | 24 | 75 gems | Zoo Tickets | 1 day | 1275 |  |
| ✅ | Galaxy Fox (a limited coat: values estimated in FarmVille's style) | `galaxy_fox` | 26 | 35 gems | Zoo Tickets | 1 day | 510 |  |
| ✅ | Rainbow Fox (a limited coat: values estimated in FarmVille's style) | `rainbow_fox` | 26 | 35 gems | Zoo Tickets | 1 day | 510 |  |
| ✅ | Golden Fox (a limited coat: values estimated in FarmVille's style) | `golden_fox` | 26 | 35 gems | Zoo Tickets | 1 day | 510 |  |
| ✅ | Sunset Fox (a limited coat: values estimated in FarmVille's style) | `sunset_fox` | 26 | 35 gems | Zoo Tickets | 1 day | 510 |  |
| ✅ | Cotton Candy Fox (a limited coat: values estimated in FarmVille's style) | `cotton_candy_fox` | 26 | 35 gems | Zoo Tickets | 1 day | 510 |  |
| ✅ | Galaxy Wolf (a limited coat: values estimated in FarmVille's style) | `galaxy_wolf` | 24 | 50 gems | Zoo Tickets | 1 day | 750 |  |
| ✅ | Rainbow Wolf (a limited coat: values estimated in FarmVille's style) | `rainbow_wolf` | 24 | 50 gems | Zoo Tickets | 1 day | 750 |  |
| ✅ | Golden Wolf (a limited coat: values estimated in FarmVille's style) | `golden_wolf` | 24 | 50 gems | Zoo Tickets | 1 day | 750 |  |
| ✅ | Sunset Wolf (a limited coat: values estimated in FarmVille's style) | `sunset_wolf` | 24 | 50 gems | Zoo Tickets | 1 day | 750 |  |
| ✅ | Cotton Candy Wolf (a limited coat: values estimated in FarmVille's style) | `cotton_candy_wolf` | 24 | 50 gems | Zoo Tickets | 1 day | 750 |  |
| ✅ | Galaxy Stag (a limited coat: values estimated in FarmVille's style) | `galaxy_stag` | 25 | 50 gems | Zoo Tickets | 1 day | 540 |  |
| ✅ | Rainbow Stag (a limited coat: values estimated in FarmVille's style) | `rainbow_stag` | 25 | 50 gems | Zoo Tickets | 1 day | 540 |  |
| ✅ | Golden Stag (a limited coat: values estimated in FarmVille's style) | `golden_stag` | 25 | 50 gems | Zoo Tickets | 1 day | 540 |  |
| ✅ | Sunset Stag (a limited coat: values estimated in FarmVille's style) | `sunset_stag` | 25 | 50 gems | Zoo Tickets | 1 day | 540 |  |
| ✅ | Cotton Candy Stag (a limited coat: values estimated in FarmVille's style) | `cotton_candy_stag` | 25 | 50 gems | Zoo Tickets | 1 day | 540 |  |
| ✅ | Galaxy Doe (a limited coat: values estimated in FarmVille's style) | `galaxy_doe` | 24 | 50 gems | Zoo Tickets | 1 day | 450 |  |
| ✅ | Rainbow Doe (a limited coat: values estimated in FarmVille's style) | `rainbow_doe` | 24 | 50 gems | Zoo Tickets | 1 day | 450 |  |
| ✅ | Golden Doe (a limited coat: values estimated in FarmVille's style) | `golden_doe` | 24 | 50 gems | Zoo Tickets | 1 day | 450 |  |
| ✅ | Sunset Doe (a limited coat: values estimated in FarmVille's style) | `sunset_doe` | 24 | 50 gems | Zoo Tickets | 1 day | 450 |  |
| ✅ | Cotton Candy Doe (a limited coat: values estimated in FarmVille's style) | `cotton_candy_doe` | 24 | 50 gems | Zoo Tickets | 1 day | 450 |  |
| ✅ | Galaxy Spotted Stag (a limited coat: values estimated in FarmVille's style) | `galaxy_spotted_stag` | 30 | 50 gems | Zoo Tickets | 1 day | 720 |  |
| ✅ | Rainbow Spotted Stag (a limited coat: values estimated in FarmVille's style) | `rainbow_spotted_stag` | 30 | 50 gems | Zoo Tickets | 1 day | 720 |  |
| ✅ | Golden Spotted Stag (a limited coat: values estimated in FarmVille's style) | `golden_spotted_stag` | 30 | 50 gems | Zoo Tickets | 1 day | 720 |  |
| ✅ | Sunset Spotted Stag (a limited coat: values estimated in FarmVille's style) | `sunset_spotted_stag` | 30 | 50 gems | Zoo Tickets | 1 day | 720 |  |
| ✅ | Cotton Candy Spotted Stag (a limited coat: values estimated in FarmVille's style) | `cotton_candy_spotted_stag` | 30 | 50 gems | Zoo Tickets | 1 day | 720 |  |
| ✅ | Galaxy Spotted Doe (a limited coat: values estimated in FarmVille's style) | `galaxy_spotted_doe` | 29 | 50 gems | Zoo Tickets | 1 day | 630 |  |
| ✅ | Rainbow Spotted Doe (a limited coat: values estimated in FarmVille's style) | `rainbow_spotted_doe` | 29 | 50 gems | Zoo Tickets | 1 day | 630 |  |
| ✅ | Golden Spotted Doe (a limited coat: values estimated in FarmVille's style) | `golden_spotted_doe` | 29 | 50 gems | Zoo Tickets | 1 day | 630 |  |
| ✅ | Sunset Spotted Doe (a limited coat: values estimated in FarmVille's style) | `sunset_spotted_doe` | 29 | 50 gems | Zoo Tickets | 1 day | 630 |  |
| ✅ | Cotton Candy Spotted Doe (a limited coat: values estimated in FarmVille's style) | `cotton_candy_spotted_doe` | 29 | 50 gems | Zoo Tickets | 1 day | 630 |  |
| ✅ | Galaxy Moose (a limited coat: values estimated in FarmVille's style) | `galaxy_moose` | 24 | 50 gems | Zoo Tickets | 1 day | 825 |  |
| ✅ | Rainbow Moose (a limited coat: values estimated in FarmVille's style) | `rainbow_moose` | 24 | 50 gems | Zoo Tickets | 1 day | 825 |  |
| ✅ | Golden Moose (a limited coat: values estimated in FarmVille's style) | `golden_moose` | 24 | 50 gems | Zoo Tickets | 1 day | 825 |  |
| ✅ | Sunset Moose (a limited coat: values estimated in FarmVille's style) | `sunset_moose` | 24 | 50 gems | Zoo Tickets | 1 day | 825 |  |
| ✅ | Cotton Candy Moose (a limited coat: values estimated in FarmVille's style) | `cotton_candy_moose` | 24 | 50 gems | Zoo Tickets | 1 day | 825 |  |
| ✅ | Galaxy Raccoon (a limited coat: values estimated in FarmVille's style) | `galaxy_raccoon` | 27 | 35 gems | Zoo Tickets | 1 day | 480 |  |
| ✅ | Rainbow Raccoon (a limited coat: values estimated in FarmVille's style) | `rainbow_raccoon` | 27 | 35 gems | Zoo Tickets | 1 day | 480 |  |
| ✅ | Golden Raccoon (a limited coat: values estimated in FarmVille's style) | `golden_raccoon` | 27 | 35 gems | Zoo Tickets | 1 day | 480 |  |
| ✅ | Sunset Raccoon (a limited coat: values estimated in FarmVille's style) | `sunset_raccoon` | 27 | 35 gems | Zoo Tickets | 1 day | 480 |  |
| ✅ | Cotton Candy Raccoon (a limited coat: values estimated in FarmVille's style) | `cotton_candy_raccoon` | 27 | 35 gems | Zoo Tickets | 1 day | 480 |  |
| ✅ | Galaxy Brown Bear (a limited coat: values estimated in FarmVille's style) | `galaxy_brown_bear` | 24 | 50 gems | Zoo Tickets | 1 day | 900 |  |
| ✅ | Rainbow Brown Bear (a limited coat: values estimated in FarmVille's style) | `rainbow_brown_bear` | 24 | 50 gems | Zoo Tickets | 1 day | 900 |  |
| ✅ | Golden Brown Bear (a limited coat: values estimated in FarmVille's style) | `golden_brown_bear` | 24 | 50 gems | Zoo Tickets | 1 day | 900 |  |
| ✅ | Sunset Brown Bear (a limited coat: values estimated in FarmVille's style) | `sunset_brown_bear` | 24 | 50 gems | Zoo Tickets | 1 day | 900 |  |
| ✅ | Cotton Candy Brown Bear (a limited coat: values estimated in FarmVille's style) | `cotton_candy_brown_bear` | 24 | 50 gems | Zoo Tickets | 1 day | 900 |  |
| ✅ | Galaxy Squirrel (a limited coat: values estimated in FarmVille's style) | `galaxy_squirrel` | 24 | 20 gems | Zoo Tickets | 1 day | 195 |  |
| ✅ | Rainbow Squirrel (a limited coat: values estimated in FarmVille's style) | `rainbow_squirrel` | 24 | 20 gems | Zoo Tickets | 1 day | 195 |  |
| ✅ | Golden Squirrel (a limited coat: values estimated in FarmVille's style) | `golden_squirrel` | 24 | 20 gems | Zoo Tickets | 1 day | 195 |  |
| ✅ | Sunset Squirrel (a limited coat: values estimated in FarmVille's style) | `sunset_squirrel` | 24 | 20 gems | Zoo Tickets | 1 day | 195 |  |
| ✅ | Cotton Candy Squirrel (a limited coat: values estimated in FarmVille's style) | `cotton_candy_squirrel` | 24 | 20 gems | Zoo Tickets | 1 day | 195 |  |
| ✅ | Galaxy Barn Owl (a limited coat: values estimated in FarmVille's style) | `galaxy_barn_owl` | 28 | 20 gems | Zoo Tickets | 1 day | 420 |  |
| ✅ | Rainbow Barn Owl (a limited coat: values estimated in FarmVille's style) | `rainbow_barn_owl` | 28 | 20 gems | Zoo Tickets | 1 day | 420 |  |
| ✅ | Golden Barn Owl (a limited coat: values estimated in FarmVille's style) | `golden_barn_owl` | 28 | 20 gems | Zoo Tickets | 1 day | 420 |  |
| ✅ | Sunset Barn Owl (a limited coat: values estimated in FarmVille's style) | `sunset_barn_owl` | 28 | 20 gems | Zoo Tickets | 1 day | 420 |  |
| ✅ | Cotton Candy Barn Owl (a limited coat: values estimated in FarmVille's style) | `cotton_candy_barn_owl` | 28 | 20 gems | Zoo Tickets | 1 day | 420 |  |

### Polar Animals

Live in Winter Habitat (our own touch, after the Zoo). Five are sold; the walrus and the polar bear come now and then when it is collected, and as it grows.

Shared: `product` = "Winter Tickets", `cycle_seconds` = 86400, `farmville_seconds` = 86400, `xp` = 5

| | Item | id | Unlock | Cost | Gives | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|---|
| ✅ | Penguin | `penguin` | 30 | 2,600 | Winter Tickets | 1 day | 320 |  |
| ✅ | Arctic Fox | `arctic_fox` | 31 | 3,400 | Winter Tickets | 1 day | 400 |  |
| ✅ | Snowy Owl | `snowy_owl` | 32 | 2,800 | Winter Tickets | 1 day | 340 |  |
| ✅ | Seal | `seal` | 33 | 4,000 | Winter Tickets | 1 day | 460 |  |
| ✅ | Reindeer | `reindeer` | 34 | 4,600 | Winter Tickets | 1 day | 520 |  |
| ✅ | Walrus (our own touch: never sold; Winter Habitat brings it (data/zoo.json)) | `walrus` | never sold | free | Winter Tickets | 1 day | 700 |  |
| ✅ | Polar Bear (our own touch: never sold; Winter Habitat brings it (data/zoo.json)) | `polar_bear` | never sold | free | Winter Tickets | 1 day | 850 |  |
| ✅ | Galaxy Penguin (a limited coat: values estimated in FarmVille's style) | `galaxy_penguin` | 30 | 20 gems | Winter Tickets | 1 day | 480 |  |
| ✅ | Rainbow Penguin (a limited coat: values estimated in FarmVille's style) | `rainbow_penguin` | 30 | 20 gems | Winter Tickets | 1 day | 480 |  |
| ✅ | Golden Penguin (a limited coat: values estimated in FarmVille's style) | `golden_penguin` | 30 | 20 gems | Winter Tickets | 1 day | 480 |  |
| ✅ | Sunset Penguin (a limited coat: values estimated in FarmVille's style) | `sunset_penguin` | 30 | 20 gems | Winter Tickets | 1 day | 480 |  |
| ✅ | Cotton Candy Penguin (a limited coat: values estimated in FarmVille's style) | `cotton_candy_penguin` | 30 | 20 gems | Winter Tickets | 1 day | 480 |  |
| ✅ | Galaxy Polar Bear (a limited coat: values estimated in FarmVille's style) | `galaxy_polar_bear` | 30 | 75 gems | Winter Tickets | 1 day | 1275 |  |
| ✅ | Rainbow Polar Bear (a limited coat: values estimated in FarmVille's style) | `rainbow_polar_bear` | 30 | 75 gems | Winter Tickets | 1 day | 1275 |  |
| ✅ | Golden Polar Bear (a limited coat: values estimated in FarmVille's style) | `golden_polar_bear` | 30 | 75 gems | Winter Tickets | 1 day | 1275 |  |
| ✅ | Sunset Polar Bear (a limited coat: values estimated in FarmVille's style) | `sunset_polar_bear` | 30 | 75 gems | Winter Tickets | 1 day | 1275 |  |
| ✅ | Cotton Candy Polar Bear (a limited coat: values estimated in FarmVille's style) | `cotton_candy_polar_bear` | 30 | 75 gems | Winter Tickets | 1 day | 1275 |  |
| ✅ | Galaxy Seal (a limited coat: values estimated in FarmVille's style) | `galaxy_seal` | 33 | 35 gems | Winter Tickets | 1 day | 690 |  |
| ✅ | Rainbow Seal (a limited coat: values estimated in FarmVille's style) | `rainbow_seal` | 33 | 35 gems | Winter Tickets | 1 day | 690 |  |
| ✅ | Golden Seal (a limited coat: values estimated in FarmVille's style) | `golden_seal` | 33 | 35 gems | Winter Tickets | 1 day | 690 |  |
| ✅ | Sunset Seal (a limited coat: values estimated in FarmVille's style) | `sunset_seal` | 33 | 35 gems | Winter Tickets | 1 day | 690 |  |
| ✅ | Cotton Candy Seal (a limited coat: values estimated in FarmVille's style) | `cotton_candy_seal` | 33 | 35 gems | Winter Tickets | 1 day | 690 |  |
| ✅ | Galaxy Walrus (a limited coat: values estimated in FarmVille's style) | `galaxy_walrus` | 30 | 50 gems | Winter Tickets | 1 day | 1050 |  |
| ✅ | Rainbow Walrus (a limited coat: values estimated in FarmVille's style) | `rainbow_walrus` | 30 | 50 gems | Winter Tickets | 1 day | 1050 |  |
| ✅ | Golden Walrus (a limited coat: values estimated in FarmVille's style) | `golden_walrus` | 30 | 50 gems | Winter Tickets | 1 day | 1050 |  |
| ✅ | Sunset Walrus (a limited coat: values estimated in FarmVille's style) | `sunset_walrus` | 30 | 50 gems | Winter Tickets | 1 day | 1050 |  |
| ✅ | Cotton Candy Walrus (a limited coat: values estimated in FarmVille's style) | `cotton_candy_walrus` | 30 | 50 gems | Winter Tickets | 1 day | 1050 |  |
| ✅ | Galaxy Arctic Fox (a limited coat: values estimated in FarmVille's style) | `galaxy_arctic_fox` | 31 | 35 gems | Winter Tickets | 1 day | 600 |  |
| ✅ | Rainbow Arctic Fox (a limited coat: values estimated in FarmVille's style) | `rainbow_arctic_fox` | 31 | 35 gems | Winter Tickets | 1 day | 600 |  |
| ✅ | Golden Arctic Fox (a limited coat: values estimated in FarmVille's style) | `golden_arctic_fox` | 31 | 35 gems | Winter Tickets | 1 day | 600 |  |
| ✅ | Sunset Arctic Fox (a limited coat: values estimated in FarmVille's style) | `sunset_arctic_fox` | 31 | 35 gems | Winter Tickets | 1 day | 600 |  |
| ✅ | Cotton Candy Arctic Fox (a limited coat: values estimated in FarmVille's style) | `cotton_candy_arctic_fox` | 31 | 35 gems | Winter Tickets | 1 day | 600 |  |
| ✅ | Galaxy Reindeer (a limited coat: values estimated in FarmVille's style) | `galaxy_reindeer` | 34 | 50 gems | Winter Tickets | 1 day | 780 |  |
| ✅ | Rainbow Reindeer (a limited coat: values estimated in FarmVille's style) | `rainbow_reindeer` | 34 | 50 gems | Winter Tickets | 1 day | 780 |  |
| ✅ | Golden Reindeer (a limited coat: values estimated in FarmVille's style) | `golden_reindeer` | 34 | 50 gems | Winter Tickets | 1 day | 780 |  |
| ✅ | Sunset Reindeer (a limited coat: values estimated in FarmVille's style) | `sunset_reindeer` | 34 | 50 gems | Winter Tickets | 1 day | 780 |  |
| ✅ | Cotton Candy Reindeer (a limited coat: values estimated in FarmVille's style) | `cotton_candy_reindeer` | 34 | 50 gems | Winter Tickets | 1 day | 780 |  |
| ✅ | Galaxy Snowy Owl (a limited coat: values estimated in FarmVille's style) | `galaxy_snowy_owl` | 32 | 20 gems | Winter Tickets | 1 day | 510 |  |
| ✅ | Rainbow Snowy Owl (a limited coat: values estimated in FarmVille's style) | `rainbow_snowy_owl` | 32 | 20 gems | Winter Tickets | 1 day | 510 |  |
| ✅ | Golden Snowy Owl (a limited coat: values estimated in FarmVille's style) | `golden_snowy_owl` | 32 | 20 gems | Winter Tickets | 1 day | 510 |  |
| ✅ | Sunset Snowy Owl (a limited coat: values estimated in FarmVille's style) | `sunset_snowy_owl` | 32 | 20 gems | Winter Tickets | 1 day | 510 |  |
| ✅ | Cotton Candy Snowy Owl (a limited coat: values estimated in FarmVille's style) | `cotton_candy_snowy_owl` | 32 | 20 gems | Winter Tickets | 1 day | 510 |  |

### Savanna Animals

Live in the Savanna Habitat (our own touch, after the Zoo). Five are sold; the hippo and the elephant come now and then when it is collected, and as it grows.

Shared: `product` = "Savanna Tickets", `cycle_seconds` = 86400, `farmville_seconds` = 86400, `xp` = 5

| | Item | id | Unlock | Cost | Gives | Every | Pays | Notes |
|---|---|---|---|---|---|---|---|---|
| ✅ | Meerkat | `meerkat` | 36 | 3,000 | Savanna Tickets | 1 day | 370 |  |
| ✅ | Flamingo | `flamingo` | 37 | 3,400 | Savanna Tickets | 1 day | 415 |  |
| ✅ | Ring-Tailed Lemur | `ring_tailed_lemur` | 38 | 3,800 | Savanna Tickets | 1 day | 460 |  |
| ✅ | Zebra | `zebra` | 39 | 5,000 | Savanna Tickets | 1 day | 590 |  |
| ✅ | Giraffe | `giraffe` | 40 | 5,600 | Savanna Tickets | 1 day | 650 |  |
| ✅ | Hippo (our own touch: never sold; the Savanna Habitat brings it (data/zoo.json)) | `hippo` | never sold | free | Savanna Tickets | 1 day | 900 |  |
| ✅ | Elephant (our own touch: never sold; the Savanna Habitat brings it (data/zoo.json)) | `elephant` | never sold | free | Savanna Tickets | 1 day | 1050 |  |
| ✅ | Galaxy Elephant (a limited coat: values estimated in FarmVille's style) | `galaxy_elephant` | 36 | 75 gems | Savanna Tickets | 1 day | 1575 |  |
| ✅ | Rainbow Elephant (a limited coat: values estimated in FarmVille's style) | `rainbow_elephant` | 36 | 75 gems | Savanna Tickets | 1 day | 1575 |  |
| ✅ | Golden Elephant (a limited coat: values estimated in FarmVille's style) | `golden_elephant` | 36 | 75 gems | Savanna Tickets | 1 day | 1575 |  |
| ✅ | Sunset Elephant (a limited coat: values estimated in FarmVille's style) | `sunset_elephant` | 36 | 75 gems | Savanna Tickets | 1 day | 1575 |  |
| ✅ | Cotton Candy Elephant (a limited coat: values estimated in FarmVille's style) | `cotton_candy_elephant` | 36 | 75 gems | Savanna Tickets | 1 day | 1575 |  |
| ✅ | Galaxy Giraffe (a limited coat: values estimated in FarmVille's style) | `galaxy_giraffe` | 40 | 50 gems | Savanna Tickets | 1 day | 975 |  |
| ✅ | Rainbow Giraffe (a limited coat: values estimated in FarmVille's style) | `rainbow_giraffe` | 40 | 50 gems | Savanna Tickets | 1 day | 975 |  |
| ✅ | Golden Giraffe (a limited coat: values estimated in FarmVille's style) | `golden_giraffe` | 40 | 50 gems | Savanna Tickets | 1 day | 975 |  |
| ✅ | Sunset Giraffe (a limited coat: values estimated in FarmVille's style) | `sunset_giraffe` | 40 | 50 gems | Savanna Tickets | 1 day | 975 |  |
| ✅ | Cotton Candy Giraffe (a limited coat: values estimated in FarmVille's style) | `cotton_candy_giraffe` | 40 | 50 gems | Savanna Tickets | 1 day | 975 |  |
| ✅ | Galaxy Zebra (a limited coat: values estimated in FarmVille's style) | `galaxy_zebra` | 39 | 50 gems | Savanna Tickets | 1 day | 885 |  |
| ✅ | Rainbow Zebra (a limited coat: values estimated in FarmVille's style) | `rainbow_zebra` | 39 | 50 gems | Savanna Tickets | 1 day | 885 |  |
| ✅ | Golden Zebra (a limited coat: values estimated in FarmVille's style) | `golden_zebra` | 39 | 50 gems | Savanna Tickets | 1 day | 885 |  |
| ✅ | Sunset Zebra (a limited coat: values estimated in FarmVille's style) | `sunset_zebra` | 39 | 50 gems | Savanna Tickets | 1 day | 885 |  |
| ✅ | Cotton Candy Zebra (a limited coat: values estimated in FarmVille's style) | `cotton_candy_zebra` | 39 | 50 gems | Savanna Tickets | 1 day | 885 |  |
| ✅ | Galaxy Hippo (a limited coat: values estimated in FarmVille's style) | `galaxy_hippo` | 36 | 50 gems | Savanna Tickets | 1 day | 1350 |  |
| ✅ | Rainbow Hippo (a limited coat: values estimated in FarmVille's style) | `rainbow_hippo` | 36 | 50 gems | Savanna Tickets | 1 day | 1350 |  |
| ✅ | Golden Hippo (a limited coat: values estimated in FarmVille's style) | `golden_hippo` | 36 | 50 gems | Savanna Tickets | 1 day | 1350 |  |
| ✅ | Sunset Hippo (a limited coat: values estimated in FarmVille's style) | `sunset_hippo` | 36 | 50 gems | Savanna Tickets | 1 day | 1350 |  |
| ✅ | Cotton Candy Hippo (a limited coat: values estimated in FarmVille's style) | `cotton_candy_hippo` | 36 | 50 gems | Savanna Tickets | 1 day | 1350 |  |
| ✅ | Galaxy Ring Tailed Lemur (a limited coat: values estimated in FarmVille's style) | `galaxy_ring_tailed_lemur` | 38 | 20 gems | Savanna Tickets | 1 day | 690 |  |
| ✅ | Rainbow Ring Tailed Lemur (a limited coat: values estimated in FarmVille's style) | `rainbow_ring_tailed_lemur` | 38 | 20 gems | Savanna Tickets | 1 day | 690 |  |
| ✅ | Golden Ring Tailed Lemur (a limited coat: values estimated in FarmVille's style) | `golden_ring_tailed_lemur` | 38 | 20 gems | Savanna Tickets | 1 day | 690 |  |
| ✅ | Sunset Ring Tailed Lemur (a limited coat: values estimated in FarmVille's style) | `sunset_ring_tailed_lemur` | 38 | 20 gems | Savanna Tickets | 1 day | 690 |  |
| ✅ | Cotton Candy Ring Tailed Lemur (a limited coat: values estimated in FarmVille's style) | `cotton_candy_ring_tailed_lemur` | 38 | 20 gems | Savanna Tickets | 1 day | 690 |  |
| ✅ | Galaxy Meerkat (a limited coat: values estimated in FarmVille's style) | `galaxy_meerkat` | 36 | 20 gems | Savanna Tickets | 1 day | 555 |  |
| ✅ | Rainbow Meerkat (a limited coat: values estimated in FarmVille's style) | `rainbow_meerkat` | 36 | 20 gems | Savanna Tickets | 1 day | 555 |  |
| ✅ | Golden Meerkat (a limited coat: values estimated in FarmVille's style) | `golden_meerkat` | 36 | 20 gems | Savanna Tickets | 1 day | 555 |  |
| ✅ | Sunset Meerkat (a limited coat: values estimated in FarmVille's style) | `sunset_meerkat` | 36 | 20 gems | Savanna Tickets | 1 day | 555 |  |
| ✅ | Cotton Candy Meerkat (a limited coat: values estimated in FarmVille's style) | `cotton_candy_meerkat` | 36 | 20 gems | Savanna Tickets | 1 day | 555 |  |
| ✅ | Galaxy Flamingo (a limited coat: values estimated in FarmVille's style) | `galaxy_flamingo` | 37 | 20 gems | Savanna Tickets | 1 day | 620 |  |
| ✅ | Rainbow Flamingo (a limited coat: values estimated in FarmVille's style) | `rainbow_flamingo` | 37 | 20 gems | Savanna Tickets | 1 day | 620 |  |
| ✅ | Golden Flamingo (a limited coat: values estimated in FarmVille's style) | `golden_flamingo` | 37 | 20 gems | Savanna Tickets | 1 day | 620 |  |
| ✅ | Sunset Flamingo (a limited coat: values estimated in FarmVille's style) | `sunset_flamingo` | 37 | 20 gems | Savanna Tickets | 1 day | 620 |  |
| ✅ | Cotton Candy Flamingo (a limited coat: values estimated in FarmVille's style) | `cotton_candy_flamingo` | 37 | 20 gems | Savanna Tickets | 1 day | 620 |  |

## Buildings

Buildings: animal homes, storage, crafting. sizes = one record per size, smallest first: what it holds (capacity), its name, and what it takes to reach it from the size before (materials; for a crafting building's stars, coins and recipe stars, or gems instead). Frames (build_materials) are finished with materials first. tab = its Market tab; limit = how many one farm may have (limit_group + group_limit: a shared limit, e.g. 3 crafting buildings in all).

### Animal Homes

Hold animals; one tap collects everyone inside.

Shared: `tab` = "animal"

| | Item | id | Unlock | Cost | Size | Holds | Tab | Limit | Built from | Special |
|---|---|---|---|---|---|---|---|---|---|---|
| ✅ | Chicken Coop | `chicken_coop` | 4 | 5,000 | 2x2 | 20 / 40 / 60 / 80 / 100 | animal | 2 |  | mystery_eggs |
| ✅ | Duck Pond | `duck_pond` | 5 | 6,400 | 3x3 | 20 / 30 / 40 | animal | 2 |  |  |
| ✅ | Poultry Farm | `poultry_farm` | never sold | 750,000 | 5x5 | 160 | animal | 1 |  | mystery_eggs |
| ✅ | Dairy Farm | `cow_shed` | 6 | 16,000 | 3x3 | 20 / 30 / 40 | animal | 2 |  | calves |
| ✅ | Sheep Pen | `sheep_pen` | 7 | 9,600 | 3x3 | 20 / 30 / 40 | animal | 2 |  | lambs |
| ✅ | Goat Pen | `goat_pen` | 9 | 9,600 | 3x3 | 20 / 30 / 40 | animal | 2 |  |  |
| ✅ | Rabbit Hutch | `rabbit_hutch` | 8 | 6,400 | 2x2 | 20 / 30 / 40 | animal | 2 |  |  |
| ✅ | Pig Pen | `pig_pen` | 16 | 8,000 | 3x3 | 20 / 30 / 40 | animal | 2 | frame | truffles |
| ✅ | Horse Stable | `horse_stable` | 12 | 8,000 | 3x3 | 20 / 25 / 30 / 35 / 40 | animal | 2 | frame | foals |
| ✅ | Zoo | `zoo` | 24 | 60,000 | 5x5 | 20 / 30 / 40 | animal | 2 | frame | zoo |
| ✅ | Winter Habitat | `polar_lodge` | 30 | 90,000 | 5x5 | 20 / 30 / 40 | animal | 2 | frame | zoo |
| ✅ | Savanna Habitat | `savanna_habitat` | 36 | 130,000 | 5x5 | 20 / 30 / 40 | animal | 2 | frame | zoo |

### Nursery

Raises baby animals into adults.

Shared: `tab` = "animal"

| | Item | id | Unlock | Cost | Size | Holds | Tab | Limit | Built from | Special |
|---|---|---|---|---|---|---|---|---|---|---|
| ✅ | Nursery Barn | `nursery_barn` | 8 | free | 3x3 | 20 / 30 / 40 | animal | 2 | frame | nursery |

### Orchards

Hold trees.

Shared: `tab` = "animal"

| | Item | id | Unlock | Cost | Size | Holds | Tab | Limit | Built from | Special |
|---|---|---|---|---|---|---|---|---|---|---|
| ✅ | Orchard | `orchard` | 8 | 9,600 | 3x3 | 20 / 40 | animal | 2 |  | saplings |
| ✅ | Bloom Garden | `bloom_garden` | 10 | 10 | 3x3 | 20 / 40 | animal | 2 | frame | blooms |

### Production

Make goods from what the farm grows.

Shared: `tab` = "animal"

| | Item | id | Unlock | Cost | Size | Holds | Tab | Limit | Built from | Special |
|---|---|---|---|---|---|---|---|---|---|---|
| ✅ | Beehive | `beehive` | 3 | 5,000 | 2x2 | 200 / 300 | animal | 2 | frame | beehive |
| 🕓 | Greenhouse (breeds hybrid crop seeds) | `greenhouse` | 1 |  |  |  |  |  |  |  |
| 🕓 | Windmill (grinds grain into flour) | `windmill` | 1 |  |  |  |  |  |  |  |

### Crafting

FarmVille's crafting cottages, on a ladder (owner, 5 Dec: Bakery 5, Spa 10, Winery 15, Feed Mill 20; FarmVille opened all at 25): bushels from your harvests in, goods out. Goods go to orders first; sell them for a little, or turn them into fuel.

Shared: `tab` = "crafting", `limit_group` = "crafting", `group_limit` = 3

| | Item | id | Unlock | Cost | Size | Holds | Tab | Limit | Built from | Special |
|---|---|---|---|---|---|---|---|---|---|---|
| ✅ | Bakery | `bakery` | 5 | 2,500 | 3x3 | 2 / 3 / 4 / 5 | crafting | 3 crafting |  |  |
| ✅ | Winery | `winery` | 15 | 25,000 | 3x3 | 2 / 3 / 4 / 5 | crafting | 3 crafting |  |  |
| ✅ | Spa | `spa` | 10 | 10,000 | 3x3 | 2 / 3 / 4 / 5 | crafting | 3 crafting |  |  |
| 🕓 | Juice Press | `juice_press` | 1 |  |  |  |  |  |  |  |
| 🕓 | Spinning Mill | `spinning_mill` | 1 |  |  |  |  |  |  |  |
| ✅ | Feed Mill | `feed_mill` | 20 | 40,000 | 3x3 | 2 / 3 / 4 / 5 | crafting | 3 crafting |  |  |

### Storage

Keep things off the farm.

Shared: `tab` = "storage"

| | Item | id | Unlock | Cost | Size | Holds | Tab | Limit | Built from | Special |
|---|---|---|---|---|---|---|---|---|---|---|
| ✅ | Barn | `barn` | never sold | free | 4x4 | 30 / 60 / 100 / 160 / 250 | storage | 2 |  |  |
| ✅ | Garage | `garage` | 22 | 80,000 | 3x3 | 20 | storage | 2 | frame | garage |
| ✅ | Garden Shed (FarmVille: 30,000 coins (or 30 Farm Cash), holds 100 Perfect Bunches, 10 free bunches when built) | `garden_shed` | 4 | 30,000 | 2x1 | 100 | storage | 2 |  | garden_shed |
| ✅ | Gopher Garden | `gopher_garden` | 6 | 13,000 | 2x2 | 1 / 4 / 10 / 20 | storage | 1 |  | finds_home |
| ✅ | Dog House | `dog_house` | 10 | 19,000 | 2x2 | 1 / 4 / 10 / 20 | animal | 1 |  | finds_home |
| 🕓 | Storage Shed | `storage_shed` | 1 |  |  |  |  |  |  |  |
| 🕓 | Silo | `silo` | 1 |  |  |  |  |  |  |  |

## Vehicles

Vehicles work an area of plots per tap (2x2 up to 4x4) and burn fuel. Upgrades in the Garage cost Vehicle Parts.

### Tractors

Plow.

| | Item | id | Unlock | Cost | Job | Fuel a plot | Upgrade parts |
|---|---|---|---|---|---|---|---|
| ✅ | Tractor | `tractor` | 12 | 8,000 | plow | 1 | 2, 5, 10, 15 |

### Harvesters

Harvest.

| | Item | id | Unlock | Cost | Job | Fuel a plot | Upgrade parts |
|---|---|---|---|---|---|---|---|
| ✅ | Harvester | `harvester` | 13 | 48,000 | harvest | 1 | 2, 5, 10, 15 |

### Seeders

Plant.

| | Item | id | Unlock | Cost | Job | Fuel a plot | Upgrade parts |
|---|---|---|---|---|---|---|---|
| ✅ | Seeder | `seeder` | 14 | 48,000 | plant | 1 | 2, 5, 10, 15 |

### Combines

Harvest, plow and plant in one tap.

| | Item | id | Unlock | Cost | Job | Fuel a plot | Upgrade parts |
|---|---|---|---|---|---|---|---|
| ✅ | Combine | `combine` | 31 | 800,000 | all | 3 | 6, 15, 30, 45 |

## Decorations

Decorations: 1 XP per 100 coins (at least 5), sell for 5%. shape picks the drawing until final art exists.

### Starter Scenery

On every new farm.

| | Item | id | Unlock | Cost | Size | Shape |
|---|---|---|---|---|---|---|
| ✅ | Farmhouse | `farmhouse` | never sold | free | 3x3 |  |
| ✅ | Mailbox | `mailbox` | never sold | free | 1x1 |  |
| ✅ | Farm Stand | `farm_stand` | never sold | free | 1x1 |  |

### Paths

Ground tiles.

Shared: `art_fill` = 1.0

| | Item | id | Unlock | Cost | Size | Shape |
|---|---|---|---|---|---|---|
| ✅ | Dirt Path | `dirt_path` | 1 | 20 | 1x1 | path |
| ✅ | Brick Path | `brick_path` | 5 | 50 | 1x1 | path |
| ✅ | Stone Path | `stone_path` | 8 | 80 | 1x1 | path |

### Fences and Walls

Run along a tile; Rotate turns them.

Shared: `art_fill` = 1.0

| | Item | id | Unlock | Cost | Size | Shape |
|---|---|---|---|---|---|---|
| ✅ | Wooden Fence | `wooden_fence` | 1 | 50 | 1x1 | fence |
| ✅ | White Picket Fence | `white_picket_fence` | 3 | 300 | 1x1 | fence |
| ✅ | Pink Picket Fence | `pink_picket_fence` | 5 | 300 | 1x1 | fence |
| ✅ | Blue Picket Fence | `blue_picket_fence` | 5 | 300 | 1x1 | fence |
| ✅ | Green Picket Fence | `green_picket_fence` | 5 | 300 | 1x1 | fence |
| ✅ | Tall Wooden Fence | `tall_wooden_fence` | 5 | 450 | 1x1 | fence |
| ✅ | Wooden Gate | `wooden_gate` | 4 | 200 | 1x1 | fence |
| ✅ | Hedge | `hedge` | 4 | 250 | 1x1 | hedge |
| ✅ | Stone Wall | `stone_wall` | 6 | 400 | 1x1 | wall |

### Farm Props

| | Item | id | Unlock | Cost | Size | Shape |
|---|---|---|---|---|---|---|
| ✅ | Hay Bale | `hay_bale` | 1 | 100 | 1x1 | haybale |
| ✅ | White Hay Bale | `white_hay_bale` | 3 | 100 | 1x1 | haybale |
| ✅ | Pink Hay Bale | `pink_hay_bale` | 3 | 100 | 1x1 | haybale |
| ✅ | Blue Hay Bale | `blue_hay_bale` | 3 | 100 | 1x1 | haybale |
| ✅ | Green Hay Bale | `green_hay_bale` | 3 | 100 | 1x1 | haybale |
| ✅ | Red Hay Bale | `red_hay_bale` | 3 | 100 | 1x1 | haybale |
| ✅ | Purple Hay Bale | `purple_hay_bale` | 3 | 100 | 1x1 | haybale |
| ✅ | Haystack | `haystack` | 3 | 300 | 1x1 | haystack |
| ✅ | Scarecrow | `scarecrow` | 2 | 500 | 1x1 | scarecrow |
| ✅ | Water Trough | `water_trough` | 4 | 800 | 1x1 | trough |
| ✅ | Bonfire | `bonfire` | 4 | 400 | 1x1 | bonfire |
| ✅ | Wheelbarrow | `wheelbarrow` | 5 | 600 | 1x1 | wheelbarrow |
| ✅ | Water Well | `water_well` | 7 | 1,500 | 1x1 | well |
| ✅ | Stone Well | `stone_well` | 7 | 1,500 | 1x1 | well |

### Garden

| | Item | id | Unlock | Cost | Size | Shape |
|---|---|---|---|---|---|---|
| ✅ | Flower Bed | `flower_bed` | 2 | 300 | 1x1 | flowerbed |
| ✅ | Yellow Flower Bed | `yellow_flower_bed` | 4 | 300 | 1x1 | flowerbed |
| ✅ | Blue Flower Bed | `blue_flower_bed` | 4 | 300 | 1x1 | flowerbed |
| ✅ | White Flower Bed | `white_flower_bed` | 4 | 300 | 1x1 | flowerbed |
| ✅ | Pink Flamingo | `pink_flamingo` | 3 | 200 | 1x1 | flamingo |
| ✅ | Blue Flamingo | `blue_flamingo` | 5 | 200 | 1x1 | flamingo |
| ✅ | White Flamingo | `white_flamingo` | 5 | 200 | 1x1 | flamingo |
| ✅ | Yellow Flamingo | `yellow_flamingo` | 5 | 200 | 1x1 | flamingo |
| ✅ | Bench | `bench` | 3 | 400 | 1x1 | bench |
| ✅ | Armchair | `armchair` | 5 | 500 | 1x1 | bench |
| ✅ | Garden Chair | `garden_chair` | 4 | 400 | 1x1 | bench |
| ✅ | High Stool | `high_stool` | 4 | 300 | 1x1 | bench |
| ✅ | Stool | `stool` | 3 | 200 | 1x1 | bench |
| ✅ | Little Stool | `little_stool` | 3 | 150 | 1x1 | bench |
| ✅ | White Bench | `white_bench` | 5 | 400 | 1x1 | bench |
| ✅ | Green Bench | `green_bench` | 5 | 400 | 1x1 | bench |
| ✅ | Birdhouse | `birdhouse` | 5 | 600 | 1x1 | birdhouse |
| ✅ | Blue Birdhouse | `blue_birdhouse` | 7 | 600 | 1x1 | birdhouse |
| ✅ | Yellow Birdhouse | `yellow_birdhouse` | 7 | 600 | 1x1 | birdhouse |
| ✅ | Green Birdhouse | `green_birdhouse` | 7 | 600 | 1x1 | birdhouse |
| ✅ | Birdbath | `birdbath` | 6 | 700 | 1x1 | birdbath |
| ✅ | Picnic Table | `picnic_table` | 6 | 1,500 | 1x1 | picnic |
| ✅ | Garden Gnome | `garden_gnome` | 7 | 500 | 1x1 | gnome |
| ✅ | Green Gnome | `green_gnome` | 9 | 500 | 1x1 | gnome |
| ✅ | Blue Gnome | `blue_gnome` | 9 | 500 | 1x1 | gnome |
| ✅ | Yellow Gnome | `yellow_gnome` | 9 | 500 | 1x1 | gnome |
| ✅ | Purple Gnome | `purple_gnome` | 9 | 500 | 1x1 | gnome |
| ✅ | Lamp Post | `lamp_post` | 8 | 900 | 1x1 | lamp |
| ✅ | Hook Lantern | `hook_lantern` | 8 | 900 | 1x1 | lamp |
| ✅ | Lantern Post | `lantern_post` | 8 | 700 | 1x1 | lamp |
| ✅ | Tall Lantern Post | `tall_lantern_post` | 9 | 800 | 1x1 | lamp |
| ✅ | Slim Lantern Post | `slim_lantern_post` | 8 | 600 | 1x1 | lamp |
| ✅ | Sundial | `sundial` | 9 | 2,500 | 1x1 | sundial |
| ✅ | Small Pond | `small_pond` | 10 | 2,500 | 2x2 | pond |
| ✅ | Arbor | `arbor` | 10 | 5,000 | 1x1 | arbor |
| ✅ | Wooden Bridge | `wooden_bridge` | 11 | 3,000 | 1x1 | bridge |
| ✅ | Fountain | `fountain` | 14 | 15,000 | 2x2 | fountain |
| ✅ | Gazebo | `gazebo` | 15 | 25,000 | 2x2 | gazebo |
| ✅ | Pavilion | `pavilion` | 15 | 25,000 | 2x2 | gazebo |
| ✅ | Log Cabin | `log_cabin` | 20 | 250,000 | 3x3 | cabin |
| ✅ | Porch Cottage | `porch_cottage` | 20 | 250,000 | 3x3 | cabin |
| ✅ | Dormer Farmhouse | `dormer_farmhouse` | 24 | 350,000 | 3x3 | cabin |

### Arches and Borders

An entrance and things to stand along a border (owner, 3 Dec: FarmVille's arches with hedges, and light additions).

| | Item | id | Unlock | Cost | Size | Shape |
|---|---|---|---|---|---|---|
| ✅ | Ranch Arch | `farm_arch` | 9 | 8,000 | 1x1 | arch |
| ✅ | Hedge Arch | `hedge_arch` | 8 | 6,000 | 1x1 | arch |
| ✅ | Stone Arch | `stone_arch` | 12 | 12,000 | 1x1 | arch |
| ✅ | Flower Urn | `stone_urn` | 6 | 2,500 | 1x1 | urn |
| ✅ | Stone Pillar | `stone_pillar` | 6 | 1,500 | 1x1 | pillar |
| ✅ | Ball Topiary | `ball_topiary` | 7 | 1,800 | 1x1 | topiary |
| ✅ | Spiral Topiary | `spiral_topiary` | 9 | 2,200 | 1x1 | topiary |
| ✅ | Rain Barrel | `rain_barrel` | 3 | 400 | 1x1 | barrel |
| ✅ | Oak Barrel | `oak_barrel` | 3 | 400 | 1x1 | barrel |
| ✅ | Green Drum | `green_drum` | 4 | 350 | 1x1 | barrel |
| ✅ | Produce Crates | `produce_crates` | 4 | 600 | 1x1 | crates |

### Statues

The farm's own animals in stone, each standing on a plinth (owner, 3 Dec). Drawn from the animal's model (`animal`), so a new animal's statue is a line here.

| | Item | id | Unlock | Cost | Size | Shape |
|---|---|---|---|---|---|---|
| ✅ | Chicken Statue | `chicken_statue` | 10 | 6,000 | 1x1 | statue |
| ✅ | Sheep Statue | `sheep_statue` | 12 | 8,000 | 1x1 | statue |
| ✅ | Pig Statue | `pig_statue` | 14 | 10,000 | 1x1 | statue |
| ✅ | Cow Statue | `cow_statue` | 16 | 12,000 | 1x1 | statue |
| ✅ | Horse Statue | `horse_statue` | 18 | 15,000 | 1x1 | statue |
| ✅ | Lion Statue (the Castle's last stage gives it (data/landmarks.json); never sold. Its model is a licensed file kept out of the repository (docs/ASSETS.md, Licensed models): our own lion stands on the plinth where it is missing) | `lion_statue` | 30 | 20,000 | 1x1 | statue |

### Shade Trees

Trees for looks; they give no fruit.

| | Item | id | Unlock | Cost | Size | Shape |
|---|---|---|---|---|---|---|
| ✅ | Pine Tree | `pine_tree` | 4 | 800 | 1x1 | shadetree |
| ✅ | Oak Tree | `oak_tree` | 5 | 1,000 | 1x1 | shadetree |
| ✅ | Maple Tree | `maple_tree` | 9 | 1,200 | 1x1 | shadetree |
| ✅ | Willow Tree | `willow_tree` | 12 | 2,000 | 1x1 | shadetree |

### Earned

Given, never bought.

| | Item | id | Unlock | Cost | Size | Shape |
|---|---|---|---|---|---|---|
| ✅ | Mastery Sign | `mastery_sign` | never sold | free | 1x1 | mastery |
| ✅ | Perfect Bunch (Found while harvesting flowers (FarmVille's Perfect Bunches); lasts 14 days once placed) | `perfect_bunch` | never sold | free | 1x1 | flowerbed |

### Prestige

Big showpieces to save coins for (owner, 27 Nov): no power, only pride. Their shape is the old 2D stand-in only; PrestigeModel draws them.

| | Item | id | Unlock | Cost | Size | Shape |
|---|---|---|---|---|---|---|
| ✅ | Hot Air Balloon | `hot_air_balloon` | 20 | 75,000 | 3x3 | gazebo |
| ✅ | Clock Tower | `clock_tower` | 25 | 30,000 | 3x3 | lamp |
| ✅ | Stone Castle | `stone_castle` | 30 | 50,000 | 5x5 | cabin |

### Royal

The castle's theme set (data/landmarks.json says how each is come by: a stage's gift, sold from a stage, or for gems). RoyalDecor draws them.

| | Item | id | Unlock | Cost | Size | Shape |
|---|---|---|---|---|---|---|
| ✅ | Royal Banner Post | `royal_banner_post` | 30 | 2,500 | 1x1 | pillar |
| ✅ | Royal Lamp Post | `royal_lamp_post` | 30 | 6,000 | 1x1 | lamp |
| ✅ | Royal Topiary | `royal_topiary` | 30 | 9,000 | 1x1 | topiary |
| ✅ | Castle Wall | `castle_wall` | 30 | 4,000 | 1x1 | wall |
| ✅ | Castle Wall Tower | `castle_wall_tower` | 30 | 4,000 | 1x1 | wall |
| ✅ | Royal Throne (sold once the castle is finished (data/landmarks.json sale)) | `royal_throne` | 30 | 25,000 | 1x1 | bench |
| ✅ | Royal Carriage | `royal_carriage` | 30 | 60 gems | 2x1 | bench |
| ✅ | Golden Fountain | `golden_fountain` | 30 | 45 gems | 2x2 | fountain |
| ✅ | Royal Arch | `royal_arch` | 30 | 30 gems | 1x3 | arch |

## recipes

Three recipes per star per building, made from what the first release grows and raises: bushels of its crops, and produce (data/catalog/ingredients.json: eggs, milk, honey, orchard fruit, cut flowers). Ingredients are chosen so a recipe's worth rises with its star. FarmVille's 2010 recipes (the SuperCheats crafting guide) that need crops outside the first release are kept as planned, for when those crops come; the ones marked in the game are FarmVille's own.

### Bakery recipes

Made in the Bakery. The ones marked planned are FarmVille's own, waiting for their crops.

Shared: `building` = "bakery", `product` = "Baked goods"

| | Item | id |  |
|---|---|---|
| ✅ | Pumpkin Bread | `pumpkin_bread` |  |
| ✅ | Strawberry Shortcake | `strawberry_shortcake` |  |
| ✅ | Three Berry Pie | `three_berry_pie` |  |
| ✅ | Carrot Muffins | `carrot_muffins` |  |
| ✅ | Summer Squash Tart | `summer_squash_tart` |  |
| ✅ | Peanut Butter Cookies | `peanut_butter_cookies` |  |
| ✅ | Raspberry Blondie | `raspberry_blondie` |  |
| ✅ | Apple Pie | `apple_pie` |  |
| ✅ | Cherry Almond Cake | `cherry_almond_cake` |  |
| ✅ | Farmhouse Pizza | `farmhouse_pizza` |  |
| ✅ | Banana Nut Loaf | `banana_nut_loaf` |  |
| ✅ | Honey Corn Bread | `corn_bread` |  |
| ✅ | Peach Cobbler | `peach_cobbler` |  |
| ✅ | Honey Carrot Cake | `honey_carrot_cake` |  |
| ✅ | Truffle Pie | `truffle_pie` |  |
| 🕓 | Spicy Muffins | `spicy_muffins` |  |
| 🕓 | Pattypan Tart | `pattypan_tart` |  |
| 🕓 | Triple Berry Pie | `triple_berry_pie` |  |
| 🕓 | Mocha Blackberry Cake | `mocha_blackberry_cake` |  |
| 🕓 | Vegetable Tart | `vegetable_tart` |  |
| 🕓 | Baked Cucumber | `baked_cucumber` |  |
| 🕓 | Oatmeal Cookies | `oatmeal_cookies` |  |
| 🕓 | Pizza Bread | `pizza_bread` |  |
| 🕓 | Carrot Cake | `carrot_cake` |  |
| 🕓 | Ginger Snaps | `ginger_snaps` |  |
| 🕓 | Potato and Onion Bread | `potato_and_onion_bread` |  |

### Spa recipes

Made in the Spa. The ones marked planned are FarmVille's own, waiting for their crops.

Shared: `building` = "spa", `product` = "Spa goods"

| | Item | id |  |
|---|---|---|
| ✅ | Rose Water | `rose_water` |  |
| ✅ | Cotton Wash Cloth | `cotton_wash_cloth` |  |
| ✅ | Fresh Sachet | `fresh_sachet` |  |
| ✅ | Tulip Sachet | `tulip_sachet` |  |
| ✅ | Goat Milk Soap | `goat_milk_soap` |  |
| ✅ | Citrus Bath Oil | `citrus_bath_oil` |  |
| ✅ | Honey Candle | `honey_candle` |  |
| ✅ | Feather Pillow | `feather_pillow` |  |
| ✅ | Daisy Lotion | `daisy_lotion` |  |
| ✅ | Wool Blanket | `wool_blanket` |  |
| ✅ | Lily Soap | `lily_soap` |  |
| ✅ | Sunflower Oil Rub | `sunflower_oil_rub` |  |
| ✅ | Iris Perfume | `iris_perfume` |  |
| ✅ | Meadow Candle | `meadow_candle` |  |
| ✅ | Royal Bath Set | `royal_bath_set` |  |
| 🕓 | Floral Perfume | `floral_perfume` |  |
| 🕓 | Soothing Herbal Lotion | `soothing_herbal_lotion` |  |
| 🕓 | Devotion Perfume | `devotion_perfume` |  |
| 🕓 | Petal Sachet | `petal_sachet` |  |
| 🕓 | Relaxation Oil | `relaxation_oil` |  |
| 🕓 | Energizing Lotion | `energizing_lotion` |  |
| 🕓 | Lily of the Valley Soap | `lily_of_the_valley_soap` |  |
| 🕓 | Restoring Candle | `restoring_candle` |  |
| 🕓 | Iris Soap | `iris_soap` |  |
| 🕓 | Meditation Candle | `meditation_candle` |  |
| 🕓 | Pick Me Up Sachet | `pick_me_up_sachet` |  |
| 🕓 | Daffodil Lotion | `daffodil_lotion` |  |
| 🕓 | Farmers Frenzy Perfume | `farmers_frenzy_perfume` |  |
| 🕓 | Transcendent Candle | `transcendent_candle` |  |

### Winery recipes

Made in the Winery. The ones marked planned are FarmVille's own, waiting for their crops.

Shared: `building` = "winery", `product` = "Drinks"

| | Item | id |  |
|---|---|---|
| ✅ | Strawberry Cranberry Juice | `strawberry_cranberry_juice` |  |
| ✅ | Apple Cider | `apple_cider` |  |
| ✅ | Sweet Saki | `sweet_saki` |  |
| ✅ | Berry Wine | `berry_wine` |  |
| ✅ | Honey Lemonade | `lemonade` |  |
| ✅ | Sunrise Punch | `sunrise_punch` |  |
| ✅ | Spicy Tomato Juice | `spicy_tomato_juice` |  |
| ✅ | Country Red Wine | `country_red_wine` |  |
| ✅ | Plum Wine | `plum_wine` |  |
| ✅ | Honey Mead | `honey_mead` |  |
| ✅ | Peach Sangria | `peach_sangria` |  |
| ✅ | Watermelon Cooler | `watermelon_cooler` |  |
| ✅ | Tropical Punch | `tropical_punch` |  |
| ✅ | Reserve Wine | `reserve_wine` |  |
| ✅ | Golden Corn Cordial | `golden_corn_cordial` |  |
| 🕓 | Red Table Wine | `red_table_wine` |  |
| 🕓 | White Sangria | `white_sangria` |  |
| 🕓 | Dry Saki | `dry_saki` |  |
| 🕓 | Fruit Wine | `fruit_wine` |  |
| 🕓 | Blackberry Wine | `blackberry_wine` |  |
| 🕓 | Raspberry Wine | `raspberry_wine` |  |
| 🕓 | Blueberry Wine | `blueberry_wine` |  |
| 🕓 | Herbal Elixir | `herbal_elixir` |  |
| 🕓 | Pumpkin Vinegar | `pumpkin_vinegar` |  |
| 🕓 | Cucumber Wine | `cucumber_wine` |  |
| 🕓 | Melon Juice | `melon_juice` |  |
| 🕓 | Rose Petal Water | `rose_petal_water` |  |

### Feed Mill recipes

Made in the Feed Mill (our own touch): bushels in, rich feed out for the Barn.

Shared: `building` = "feed_mill", `product` = "Rich feed"

| | Item | id |  |
|---|---|---|
| ✅ | Animal Feed Sacks | `animal_feed_sacks` |  |
| ✅ | Rich Grain Mix | `rich_grain_mix` |  |
| ✅ | Rich Green Mash | `rich_green_mash` |  |
| ✅ | Rich Root Meal | `rich_root_meal` |  |
| ✅ | Rich Fruit Blend | `rich_fruit_blend` |  |
| ✅ | Rich Nectar Cake | `rich_nectar_cake` |  |
| ✅ | Grain Feast | `grain_feast` |  |
| ✅ | Garden Feast | `garden_feast` |  |
| ✅ | Harvest Feast | `harvest_feast` |  |
| ✅ | Orchard Feast | `orchard_feast` |  |

## young

FarmVille's mystery young (NurtureSystem). Not sold in the Market: found while harvesting.

### Seedlings

From Orchard harvests; 8 Watering Cans grow one into a tree of the Orchard's kinds.

| | Item | id |  |
|---|---|---|
| ✅ | Mystery Seedling | `mystery_seedling` |  |
| ✅ | Rare Mystery Seedling | `rare_mystery_seedling` |  |

### Babies

From animal home harvests; 8 Animal Feed raise one into an animal of the home's kinds. A Rare Mystery Baby is the same, found less often and likelier to be one of the home's limited animals.

| | Item | id |  |
|---|---|---|
| ✅ | Mystery Baby | `mystery_baby` |  |
| ✅ | Rare Mystery Baby | `rare_mystery_baby` |  |

### Bulbs

From Bloom harvests; 5 Flower Food grow one into a Single Bloom.

| | Item | id |  |
|---|---|---|
| ✅ | Mystery Bulb | `mystery_bulb` |  |

## blooms

FarmVille's Blooms (2012). Payouts, cycles, prices and the Full Bloom's double pay are ours: sources give none.

### Roses

Single Rose Bloom and its Full Bloom.

Shared: `color` = "#d6304a", `accent` = "#f2c94c"

| | Item | id |  |
|---|---|---|
| ✅ | Single Rose Bloom | `rose_bloom` |  |
| ✅ | Full Rose Bloom | `rose_full_bloom` |  |

### Tulips

Single Tulip Bloom and its Full Bloom.

Shared: `color` = "#f27a1a", `accent` = "#f9d27a"

| | Item | id |  |
|---|---|---|
| ✅ | Single Tulip Bloom | `tulip_bloom` |  |
| ✅ | Full Tulip Bloom | `tulip_full_bloom` |  |

### Daisys

Single Daisy Bloom and its Full Bloom.

Shared: `color` = "#fbfbf5", `accent` = "#f2b705"

| | Item | id |  |
|---|---|---|
| ✅ | Single Daisy Bloom | `daisy_bloom` |  |
| ✅ | Full Daisy Bloom | `daisy_full_bloom` |  |

### Sunflowers

Single Sunflower Bloom and its Full Bloom.

Shared: `color` = "#f5c518", `accent` = "#6b3e1e"

| | Item | id |  |
|---|---|---|
| ✅ | Single Sunflower Bloom | `sunflower_bloom` |  |
| ✅ | Full Sunflower Bloom | `sunflower_full_bloom` |  |

### Lilys

Single Lily Bloom and its Full Bloom.

Shared: `color` = "#f7b5c8", `accent` = "#f4e04d"

| | Item | id |  |
|---|---|---|
| ✅ | Single Lily Bloom | `lily_bloom` |  |
| ✅ | Full Lily Bloom | `lily_full_bloom` |  |

### Iriss

Single Iris Bloom and its Full Bloom.

Shared: `color` = "#6b5bd2", `accent` = "#f6d743"

| | Item | id |  |
|---|---|---|
| ✅ | Single Iris Bloom | `iris_bloom` |  |
| ✅ | Full Iris Bloom | `iris_full_bloom` |  |

## Ingredients

Our own touch: what animals, the beehive, trees and blooms give for crafting, beside their coins. Found when collecting (crafting.produce_chance), once you own a crafting building; held with the bushels. Values are ours: about what its giver pays for a day, so a recipe's price follows what went into it.

### Animal Produce

From the animals, by what each gives (an animal's `product`), and from the beehive.

| | Item | id | Worth | From |
|---|---|---|---|---|
| ✅ | Eggs | `eggs` | 70 | Eggs, Brown Eggs |
| ✅ | Milk | `milk` | 120 | Milk |
| ✅ | Goat Milk | `goat_milk` | 150 | Goat Milk |
| ✅ | Wool | `wool` | 140 | Wool, Black Wool |
| ✅ | Feathers | `feathers` | 90 | Feathers |
| ✅ | Truffles | `truffles` | 300 | Truffles |
| ✅ | Honey | `honey` | 220 | beehive |

### Orchard Fruit

From the trees, by family (every apple tree gives apples), loose or in an Orchard.

| | Item | id | Worth | From |
|---|---|---|---|---|
| ✅ | Apples | `apples` | 90 | apple |
| ✅ | Plums | `plums` | 100 | plum |
| ✅ | Lemons | `lemons` | 110 | lemon |
| ✅ | Figs | `figs` | 120 | fig |
| ✅ | Almonds | `almonds` | 130 | almond |
| ✅ | Cherries | `cherries` | 130 | cherry |
| ✅ | Bananas | `bananas` | 140 | banana |
| ✅ | Oranges | `oranges` | 140 | orange |
| ✅ | Chestnuts | `chestnuts` | 150 | chestnut |
| ✅ | Peaches | `peaches` | 160 | peach |

### Cut Flowers

From the blooms, by family, loose or in a Bloom Garden.

| | Item | id | Worth | From |
|---|---|---|---|---|
| ✅ | Cut Roses | `cut_roses` | 180 | rose |
| ✅ | Cut Tulips | `cut_tulips` | 200 | tulip |
| ✅ | Cut Daisies | `cut_daisies` | 220 | daisy |
| ✅ | Cut Lilies | `cut_lilies` | 260 | lily |
| ✅ | Cut Irises | `cut_irises` | 280 | iris |

## Collectibles

Drops found while harvesting, gathered into sets and traded in for rewards (`data/collections.json`).

### Berry Patch

Found from strawberries, raspberries, blueberries, cranberries.

Ladybug Pin, Berry Basket, Garden Gloves, Straw Hat, Tin Watering Can

### Golden Fields

Found from wheat, corn, rice.

Scarecrow Button, Grain Sack, Old Sickle, Corn Doll, Harvest Charm

### Bean Counter

Found from soybeans, peanuts, chickpea.

Seed Pouch, Pod Peeler, Peanut Jar, Bean Scoop, Shelling Bowl

### Flower Show

Found from sunflowers, lilac, daffodils.

Bee Badge, Seed Packet, Pressed Petal, Flower Press, Garden Trowel

### Bouquet

Found from morning glory, red tulips, lavender.

Ribbon Bow, Flower Snips, Tulip Bulb, Lavender Sachet, Glass Vase

### Root Cellar

Found from potatoes, carrots, radishes, green onions.

Oil Lantern, Pickle Jar, Rusty Key, Old Almanac, Spinning Top

### Gourd Gallery

Found from pumpkins, squash, watermelon.

Carving Knife, Vine Clip, Melon Baller, Gourd Rattle, Prize Ribbon

### Market Garden

Found from tomatoes, eggplant, bell peppers, peppers, rhubarb, spinach, artichokes, lettuce.

Trowel, Garden Twine, Pepper Pot, Salad Spinner, Seed Packet

### Sweet Tooth

Found from sugarcane, pineapples, grapes.

Candy Cane, Pineapple Crown, Grape Press, Sugar Cube, Honey Dipper

### Cotton Mill

Found from cotton.

Spindle, Cotton Boll, Thimble, Bobbin, Quilt Square

### Bramble Patch

Found from blackberries, elderberries, white grapes, coffee.

Thorn Gloves, Jam Jar, Bramble Hook, Picking Pail, Berry Stain

### Grain Silo

Found from rye, red wheat, oats, posole corn, amaranth.

Flail, Seed Drill, Winnowing Basket, Grain Scoop, Silo Key

### Pea Pod

Found from peas, purple pod peas.

Pea Shooter, Pod Clip, Shelling Tray, Twine Ball, Pea Trellis Tag

### Wildflower Meadow

Found from gladiolus, lilies, purple poppies, columbine.

Meadow Map, Butterfly Net, Dried Poppy, Lily Pad, Field Guide

### Bridal Bouquet

Found from iris, orange daisies, white roses, forget me nots, pink roses.

Lace Ribbon, Silver Pin, Rose Thorn, Daisy Chain, Keepsake Box

### Kitchen Roots

Found from onions, ginger, heirloom carrots.

Braided Onions, Ginger Grater, Root Brush, Clay Crock, Recipe Card

### Vine Harvest

Found from zucchini, yellow melon, acorn squash, square melon, carnival squash, cucumber, pattypan squash.

Vine Snips, Melon Scale, Square Mould, Pickling Jar, Blue Ribbon

### Veg Patch

Found from ghost chili, cabbage, broccoli, asparagus.

Chili Ristra, Cabbage Crate, Asparagus Knife, Slug Trap, Garden Kneeler

### Herb Garden

Found from green tea, basil, lemon balm, saffron, clover, bamboo, aloe vera.

Tea Tin, Mortar and Pestle, Saffron Thread, Four-Leaf Clover, Bamboo Whisk

### Orchard Harvest

Found spotted while farming.

Fruit Picker, Apple Peeler, Cider Jug, Pruning Saw, Golden Apple

### Barnyard

Found spotted while farming.

Cow Bell, Milk Pail, Horseshoe, Feed Scoop, Blue Ribbon Rosette

### Farm Birds

Found spotted while farming.

Robin, Sparrow, Bluebird, Cardinal, Goldfinch
