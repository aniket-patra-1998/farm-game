class_name ShowcaseFarm
extends RefCounted
## A farm with everything in it, for testing and checking the art (debug builds only; see GameState
## open_showcase). The farm at its biggest, the player at a level past every unlock, plenty of coins,
## gems, materials and tools, and laid out in tidy zones, each starting on a new row with a lane before it:
##
##   buildings     every building at its biggest size, homes full of the animals they take (most of them
##                 ready to collect, some part-way), an orchard of trees, a beehive of bees, a garage of
##                 vehicles; and building sites of one building at three stages of construction
##   vehicles      one of each
##   trees         one of each kind, fruiting
##   animals       one of each, in rows by kind
##   decorations   one of each shape (a colour of one stands for all its colours)
##   crops         across the bottom rows: every crop, most ripe, some growing, with a few plots withered
##                 and a few plowed and waiting for seed
##
## Then every system dresses its own part (GameSystem.showcase): VIP at its top level and active, so the Barn
## is the farm's hero at its best; the vehicles at every stage of rust, half of them left outside the Garage;
## the crafting buildings at work, finished and idle in turn. A new system with something to show adds its own
## there, so the showcase keeps up with the game. What stands at one size or level at a time is walked by hand
## (the showcase card's buttons): `step_sizes` for every building's looks and the frame of what its next size
## adds, `step_vip` and `toggle_vip` for the Barn's looks, its badge and its yard.
##
## It's built in its own save (SAVE_PATH), so the player's own farm is never touched.

const SAVE_PATH := GameState.SHOWCASE_SAVE_PATH
const CROP_ROWS := 3             # rows of plots across the bottom of the farm
const LANE := 1                  # rows left empty between zones
const LEVEL_PAST_UNLOCKS := 5    # the player's level, past the highest unlock level
const COINS := 5000000
const GEMS := 50000
const STOCK := 99                # of each building material, and of each tool
const SITE := "pig_pen"          # the building shown under construction
const SITE_STAGES: Array[float] = [0.15, 0.5, 0.85]
const READY_EVERY := 3           # of homes and trees and animals, all but every third are ready to collect
const PART_WAY := 0.6            # and those are this far through their cycle
const WITHERED_PLOTS := 4
const PLOWED_PLOTS := 6
const ONE_SEASONS: Array[String] = ["leaf_fall", "snow"]   # the weathers only some seasons have   # not-ui
## Kinds that stand on the farm, in the order their zones are laid out (buildings first, decorations last).
const ZONES: Array[String] = ["building", "vehicle", "tree", "animal", "decor"]
const RUN_IDS := ["hedge", "white_picket_fence", "wooden_fence", "tall_wooden_fence", "stone_wall"]
const OPENING_SECONDS := 300   # the weather it opens with holds this long, then the real one (owner, 27 Dec)
const RUN_LENGTH := 6   # tiles in a straight run of one fence kind in the showcase
const FILL_KINDS := ["apple_tree", "cow", "hay_bale", "chicken", "orange_tree", "sheep"]   # what fill() repeats

static var _lent := false        # a weather tried by hand has brought its own season with it..
static var _season_was := ""     # ..and this was held before


## Builds the showcase into `g` (which is reset first). Returns what was left out for want of room (ids;
## empty when everything fits, which a test checks).
static func build(g: GameState) -> Array[String]:
	_lent = false
	g.reset_game()
	g.first_sitting = false
	g.clear_until = 0   # (the season's own weather: a new farm's clear spell hid the snow falling, 14 Dec)
	var now := g.now()
	g.objects.clear()
	for i in g.plots.size():
		g.plots[i] = {"state": "grass"}
	g.rebuild_occupancy()
	g.farm_size = GameState.MAX_SIZE
	g.xp = g.xp_for_level(top_level(g))
	g.coins = COINS
	g.gems = GEMS
	g.tutorial_step = GameState.Tutorial.DONE
	for id: String in g.goals.new_farm_chains():   # (Maple's welcome steps are a new farm's: none in the showcase)
		g.goals.chain_step.erase(id)
		if not g.goals.chains_done.has(id):
			g.goals.chains_done.append(id)
	for p in g.part_ids:
		g.parts[p] = STOCK
	g.unwithers = STOCK
	g.fertilize_alls = STOCK
	g.farmhands = STOCK
	g.arborists = STOCK
	g.gardeners = STOCK
	g.fertilizer_bags = STOCK
	var left_out: Array[String] = []
	var cursor := Vector2i.ZERO   # (row, col) where the next thing goes
	var shelf := 0                # how deep the row being filled is
	var last_row := GameState.MAX_SIZE - CROP_ROWS - LANE  # objects stay above the crop field
	for zone in ZONES:
		if cursor.y > 0:
			cursor = Vector2i(cursor.x + shelf + LANE, 0)
			shelf = 0
		for id in _zone_items(g, zone):
			var fp := g.footprint(id)
			if cursor.y + fp.x > g.farm_size:
				cursor = Vector2i(cursor.x + shelf, 0)
				shelf = 0
			if cursor.x + fp.y > last_row or not g.can_place(id, cursor.x, cursor.y):
				left_out.append(id)
				continue
			_place(g, id, cursor.x, cursor.y, now)
			cursor.y += fp.x
			shelf = maxi(shelf, fp.y)
	_link_runs(g, now, last_row)
	left_out = _tuck_in(g, left_out, now, last_row)
	_fill_homes(g, now)
	g.social.deliver({"what": InboxItem.ITEM, "id": "cow", "n": 1})   # a grown baby waiting in the inbox
	_raise_young(g)
	_plant_field(g, now)
	g.rebuild_occupancy()
	for system in g.systems:
		system.showcase()
	announce(g)
	return left_out


## A farm as players fill theirs (perf_probe --fill): every free tile of the showcase taken by a few kinds over
## and over (`FILL_KINDS`, in rows), so what is drawn many times alike is measured as it is played, not only one
## of each. Returns how many it put down.
static func fill(g: GameState) -> int:
	var now := int(g.now())
	var put := 0
	for row in g.farm_size:
		var id: String = FILL_KINDS[row % FILL_KINDS.size()]
		if not g.items.has(id):
			continue
		for col in g.farm_size:
			if g.can_place(id, row, col):
				_place(g, id, row, col, now)
				put += 1
	g.objects_updated()
	return put


## A crowd of homes (owner, 26 Dec: "when a player has a lot of such buildings"): the farm cleared, then `copies` of
## every home at its biggest size, full of its animals, side by side round the farm's middle. Returns how many it put
## down.
static func homes(g: GameState, copies := 2) -> int:
	var now := int(g.now())
	g.set_objects([])
	for i in g.plots.size():
		g.plots[i] = {"state": "grass"}
	g.rebuild_occupancy()
	var middle := Vector2.ONE * g.farm_size / 2.0
	var places: Array[Vector2i] = []
	for row in g.farm_size:
		for col in g.farm_size:
			places.append(Vector2i(row, col))
	places.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return Vector2(a).distance_squared_to(middle) < Vector2(b).distance_squared_to(middle))
	var put := 0
	for c in copies:
		for id: String in g.item_order:
			if not g.is_building_item(id) or not g.is_home({"id": id}) or BuildingSpec.awaits(id):
				continue
			for at in places:
				if g.can_place(id, at.x, at.y):
					_place(g, id, at.x, at.y, now)
					put += 1
					break
	_fill_homes(g, now)
	g.objects_updated()
	return put


## What found no room in its zone's rows goes on free ground nearest the decorations (row ends, the lanes):
## the farm is nearly full with one of everything. Returns what still has no place.
static func _tuck_in(g: GameState, ids: Array[String], now: int, last_row: int) -> Array[String]:
	var still: Array[String] = []
	for id in ids:
		var fp := g.footprint(id)
		var at := Vector2i(-1, -1)
		for row in range(last_row - fp.y, -1, -1):
			for col in range(0, g.farm_size - fp.x + 1):
				if g.can_place(id, row, col):
					at = Vector2i(row, col)
					break
			if at.x >= 0:
				break
		if at.x >= 0:
			_place(g, id, at.x, at.y, now)
		else:
			still.append(id)
	return still


## A straight run of each fence, hedge and wall (they join their neighbours, so one piece shows nothing): the first
## free stretch of RUN_LENGTH tiles, along a row.
static func _link_runs(g: GameState, now: int, last_row: int) -> void:
	for id in RUN_IDS:
		if not g.items.has(id):
			continue
		var done := false
		for row in range(0, last_row):
			for col in range(0, g.farm_size - RUN_LENGTH):
				var free := true
				for k in RUN_LENGTH:
					free = free and g.can_place(id, row, col + k)
				if free:
					for k in RUN_LENGTH:
						_place(g, id, row, col + k, now)
					done = true
					break
			if done:
				break


## Every mystery young half grown, set to grow into its kind's first item, with supplies to finish it.
static func _raise_young(g: GameState) -> void:
	for s in NurtureSystem.SUPPLIES:
		g.nurture.supplies[s] = STOCK
	for o in g.objects:
		if g.nurture.is_young(o):
			o["fed"] = g.nurture.needs(o) / 2
			o["becomes"] = g.nurture.first_of(g.nurture.def_of(o).grows())


## A level past every unlock, so nothing in the Market is locked.
static func top_level(g: GameState) -> int:
	var most := 1
	for id in g.items:
		most = maxi(most, int(g.items[id].get("unlock_level", 1)))
	for id in g.crops:
		most = maxi(most, int(g.crops[id].get("unlock_level", 1)))
	return most + LEVEL_PAST_UNLOCKS


## What goes in a zone, in the order it's laid out: buildings biggest first (then the building sites),
## animals and trees by family so kinds stand together, decorations biggest first.
static func _zone_items(g: GameState, zone: String) -> Array[String]:
	var out: Array[String] = []
	var varieties := {}   # a tree variety -> one of it stands here
	for id in g.item_order:
		var kind := str(g.items[id].get("kind", ""))
		# Mystery young are small: they stand with the decorations; blooms grow with the trees.
		# Limited animals do not stand loose here: one lives in each home that takes them (_fill_homes). Each coat
		# is a file of its own, and the heaviest farm's budget has no room for seventy more. Limited trees are
		# every tree five times over: one tree of each variety stands here (and one is in the Orchard).
		if g.limited.is_limited(id):
			var variety := str(g.items[id].get("variety", ""))
			if kind != "tree" or varieties.has(variety):
				continue
			varieties[variety] = true
		if BuildingSpec.awaits(id):   # (a building whose look is not made yet)
			continue
		# A colour of a decoration (`like`) is the same model in another paint: the one it is like stands here.
		if g.items[id].has("like"):
			continue
		# (The prestige pieces are as big as buildings: they stand with the buildings, which pack the big ones.)
		var big := kind == "decor" and (Builders.prestige().IDS as Array).has(id)
		if kind == zone and not big or zone == "building" and (g.is_building_item(id) or big) \
				or zone == "decor" and kind == "young" or zone == "tree" and kind == "bloom":
			out.append(id)
	if zone == "building" or zone == "decor":
		out.sort_custom(func(a: String, b: String) -> bool:
			var fa := g.footprint(a)
			var fb := g.footprint(b)
			return fa.y > fb.y or fa.y == fb.y and fa.x > fb.x)
	if zone == "building":
		for k in SITE_STAGES.size():
			out.append(SITE)
	if zone == "animal" or zone == "tree":
		out.sort_custom(func(a: String, b: String) -> bool:
			var fa := str(g.items[a].get("family", ""))
			var fb := str(g.items[b].get("family", ""))
			return fa < fb or fa == fb and a < b)
	return out


## One thing, finished and at its biggest; a building site for each extra SITE.
static func _place(g: GameState, id: String, row: int, col: int, now: int) -> void:
	var it := g.item_data(id)
	var kind := str(it.get("kind", ""))
	var obj := {"uid": g.next_uid, "id": id, "row": row, "col": col, "t": now}
	g.next_uid += 1
	if kind == "crafting":
		obj["slots"] = []
	if g.is_building_item(id):
		obj["level"] = g.max_level(id)
		obj["inside"] = {}
		var sites := g.objects.filter(func(o: Dictionary) -> bool: return o["id"] == SITE).size()
		if id == SITE and sites > 0 and sites <= SITE_STAGES.size():
			obj["level"] = 1
			obj["construction"] = _materials_for(it, SITE_STAGES[sites - 1])
	g.add_object(obj)


## The share `share` of a building's materials, as if they'd been put in.
static func _materials_for(it: Dictionary, share: float) -> Dictionary:
	var need: Dictionary = it.get("build_materials", {})
	var have := {}
	for m in need:
		have[m] = int(floor(int(need[m]) * share))
	return have


## Every home filled with what it takes (round the kinds in turn, so a home of many kinds holds some of
## each); then the clocks set so most things are ready to collect and the rest are part-way.
static func _fill_homes(g: GameState, now: int) -> void:
	var k := 0
	for b in g.objects:
		if g.is_home(b) and not g.under_construction(b):
			var def := g.catalog.get_def(str(b["id"])) as BuildingDef
			if def != null and not def.stores_anything():
				var takes: Array[String] = []
				var limited := false
				for id in g.item_order:
					if g.building_accepts(b, id):
						# One limited animal (or tree) a home, the first it takes: enough to show them (and their
						# finds), and each coat is a file of its own, which the heaviest farm's budget has no room for.
						if g.limited.is_limited(id):
							if limited:
								continue
							limited = true
						takes.append(id)
				var added := true
				while added:
					added = false
					for id in takes:
						# Up to each item's limit across the whole farm (one of each vehicle, and the ones
						# standing on the farm are parked afterwards), as the real game allows.
						if g.buildings.owned(id) >= g.buildings.limit_of(id):
							continue
						if g.homes.fit(b, id) == HousingSystem.Fit.FITS:
							g.homes.house(b, id)
							added = true
		if str(b["id"]) == "garage" and not g.under_construction(b):
			_park_some(g, b)
		var cycle := g.cycle_of(b)
		if cycle > 0 and not g.under_construction(b):
			b["t"] = now - (cycle + 1 if k % READY_EVERY != READY_EVERY - 1 else int(cycle * PART_WAY))
		if not (Builders.prestige().IDS as Array).has(str(b["id"])):
			k += 1   # (the prestige pieces, laid out with the buildings, don't shift which homes are ready)


## Parks every other vehicle standing on the farm in Garage `garage`, so both are seen: vehicles in a Garage and
## vehicles left out on the farm (they rust differently, and wear their rust signs differently).
static func _park_some(g: GameState, garage: Dictionary) -> void:
	var standing := g.objects.filter(func(o: Dictionary) -> bool: return g.kind_of(o) == "vehicle")
	for k in range(0, standing.size(), 2):
		g.homes.put_in_home(int(garage["uid"]), str(standing[k]["id"]), {"uid": int(standing[k]["uid"])})


## Steps every finished building a size (`by`: 1 or -1), within the sizes it has: the way to see each look of
## every building, and the frame of what its next size adds. (The Barn's look is its VIP level: step_vip.)
static func step_sizes(g: GameState, by: int) -> void:
	for o in g.objects:
		if g.is_building_item(str(o["id"])) and not g.under_construction(o):
			o["level"] = clampi(g.level_of(o) + by, 1, g.max_level(str(o["id"])))
	g.objects_updated()


## A weather tried by hand ("": the real one) comes with a season that has it: Leaf Fall with autumn's trees, snow with
## winter (owner, 30 Dec: "I don't see the autumn weather in the game", out of autumn). The next one that any season
## has gives back the season there was.
static func try_weather(state: String) -> void:
	Game.look_turn.start()
	if _lent:
		Season.held = _season_was
		_lent = false
	SurfaceWeather.forget_pack()   # (what is remembered of the day's snow and leaves was another season's)
	Game.weather_override = state
	if state in ONE_SEASONS and not _has(Game.season(), state):
		for season: String in Season.data()["seasons"]:
			if _has(season, state):
				_season_was = Season.held
				_lent = true
				Season.held = season
				return


static func _has(season: String, state: String) -> bool:
	var odds: Dictionary = Balance.d("weather.odds")   # (a region's own odds, or else the season's anywhere)
	return [Season.odds_key(season), season].any(func(key: String) -> bool:
		return float((odds.get(key, {}) as Dictionary).get(state, 0.0)) > 0.0)


## The next season of the year, held whatever the date (Season.held), then the calendar's own again.
static func step_season() -> void:
	var all: Array = Season.data()["seasons"]
	var at := all.find(Season.held) + 1
	Game.look_turn.start()
	_lent = false   # (chosen now, not lent by a weather)
	Season.held = str(all[at]) if at < all.size() else ""


## Steps the VIP level (`by`), from none to the top: each look of the Barn, its badge's number, its yard.
static func step_vip(g: GameState, by: int) -> void:
	var level := clampi(g.vip.level() + by, 0, g.vip.max_level())
	g.vip.points = 0 if level == 0 else int(Balance.a("vip.level_points")[level - 1])
	g.objects_updated()


## Lets the showcase's VIP lapse, or starts it again: the badge grey and still, or lit and turning.
static func toggle_vip(g: GameState) -> void:
	g.vip.until = 0 if g.vip.active() else g.now() + Balance.i("vip.week_days") * VipSystem.DAY
	g.objects_updated()


## The crop field across the bottom: every crop in a row, most ripe and a few at each stage of growing;
## then a few withered plots (to try Unwither on) and a few plowed ones (to plant).
static func _plant_field(g: GameState, now: int) -> void:
	var first_row := GameState.MAX_SIZE - CROP_ROWS
	var spots: Array[int] = []
	for r in range(first_row, GameState.MAX_SIZE):
		for c in GameState.MAX_SIZE:
			spots.append(g.index_of(r, c))
	var k := 0
	for crop_id in g.crop_order:
		if k >= spots.size():
			break
		var grow := int(g.crops[crop_id]["grow_seconds"])
		# Every fifth is still growing (at a different stage each time round); the rest are ripe.
		var age := grow + 1 if k % 5 != 4 else int(grow * (0.15 + 0.2 * (int(k / 5.0) % 4)))
		g.plots[spots[k]] = {"state": "planted", "crop": crop_id, "planted_at": now - age}
		k += 1
	for w in WITHERED_PLOTS:
		if k >= spots.size():
			break
		var crop_id := g.crop_order[w]
		var crop: Dictionary = g.crops[crop_id]
		var long_ago := int(crop["grow_seconds"]) + g.field.ripe_window(crop) + 60
		g.plots[spots[k]] = {"state": "planted", "crop": crop_id, "planted_at": now - long_ago}
		k += 1
	for p in PLOWED_PLOTS:
		if k >= spots.size():
			break
		g.plots[spots[k]] = {"state": "plowed"}
		k += 1


## Tells everything showing the farm that it's a different farm now.
## The weather the showcase opens with: snow falling in a season it can snow in (the owner, 15 Dec: the showcase
## showed winter's snow lying and none falling, the hour's roll being cloudy), else the real weather (""). Tapping
## the clock still tries every weather from there.
static func opening_weather(g: GameState) -> String:
	return opening_weather_in(Season.odds_key(g.season()))


## ..in the season whose weather odds are `odds_key` (data/balance.json weather.odds).
static func opening_weather_in(odds_key: String) -> String:
	var odds: Dictionary = (Balance.d("weather.odds") as Dictionary).get(odds_key, {})
	return "snow" if float(odds.get("snow", 0.0)) > 0.0 else ""


static func announce(g: GameState) -> void:
	g.coins_changed.emit(g.coins)
	g.gems_changed.emit(g.gems)
	g.xp_changed.emit(g.xp, g.level())
	g.tutorial_changed.emit(g.tutorial_step)
	g.collections_changed.emit()
	g.ribbons_changed.emit()
	g.inventory_changed.emit()
	g.farm_expanded.emit(g.farm_size)
	g.objects_changed.emit()
	g.plot_changed.emit(-1)


## Stress: the barn packed to the brim and the gift box to its limit, with a mix of trees, animals and scenery
## (the heaviest a player's storage can get). Returns how many things were put away.
static func fill_storage(g: GameState) -> int:
	var ids: Array[String] = []
	for zone in ["tree", "animal", "decor"]:
		ids.append_array(_zone_items(g, zone))
	if ids.is_empty():
		return 0
	var now := g.now()
	g.storage.stored.clear()
	while g.storage.has_room():
		var id := ids[g.storage.stored.size() % ids.size()]
		g.storage.stored.append({"uid": g.next_uid, "id": id, "t": now})
		g.next_uid += 1
	return g.storage.stored.size()
