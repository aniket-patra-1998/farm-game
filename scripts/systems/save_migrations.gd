class_name SaveMigrations
extends RefCounted
## Brings a save from an older version up to the current one, one step at a time. `STEPS[v]` turns a version-v save
## into a version v+1 save, so a save several versions old runs every step in between, in order. A change to what a
## save holds that isn't just a new field with a default bumps `GameState.SAVE_VERSION`, adds a step here for the
## old version, and a test (saving_test) writes the old shape and loads it.

## From version -> the step that makes the next one. (Fields that were only added since take their defaults when
## each system loads, so most steps are empty; the list still records every version.)
const STEPS := {
	1: "v1_to_v2",   # 2: FarmVille footprints. Objects keep their saved tiles; Game.settle_objects fixes shapes on load.
	2: "v2_to_v3",   # 3: FarmVille's XP table and mastery counts. XP and mastery points are moved onto the new
					#     tables so no level or star is lost and the way to the next keeps its share (rescaled).
	3: "v3_to_v4",   # 4: FarmVille's sizes for the animal homes. A home's size is moved to the new size that
					#     holds what it held, so nobody loses room or animals and nobody pays twice.
	4: "v4_to_v5",   # 5: merged homes (MergeSystem). Nothing to move: an older game must not open a farm with one.
}

## Where each of an animal home's two old sizes went when the homes got FarmVille's sizes (the v3 -> v4 step): the
## smallest new size that holds at least what the old one held. (Version 3: a coop held 20 then 60, a pig pen 30
## then 40, the others 20 then 40. Version 4: the coop 20, 40, 60, 80, 100; the stable 20 to 40 by fives; the
## others 20, 30, 40.) A record of that change, so it does not follow the catalog as it changes again.
const V4_HOME_SIZE := {"chicken_coop": [1, 3], "cow_shed": [1, 3], "sheep_pen": [1, 3], "goat_pen": [1, 3],
	"rabbit_hutch": [1, 3], "duck_pond": [1, 3], "nursery_barn": [1, 3], "horse_stable": [1, 5], "pig_pen": [2, 3]}

## Version 2's tables (data/balance.json before FarmVille's numbers, 3 Dec), kept for the v2 -> v3 step.
const V2_LEVEL_XP := [0, 12, 160, 300, 485, 754, 1085, 1491, 1941, 2447, 2997, 3603, 4253, 4959, 5715, 6521, 7371,
	8277, 9233, 10239]
const V2_XP_AFTER := 1250   # XP for the first level past the table, and this much more each level after:
const V2_XP_GROWTH := 40
const V2_FAST_SECONDS := 21600
const V2_CROP_FAST := [150, 450, 900]
const V2_CROP_MEDIUM := [80, 240, 480]
const V2_CROP_SLOW := [40, 120, 240]
const V2_PRODUCER_DAILY := [9, 27, 54]
const V2_PRODUCER_TWO_DAYS := [6, 18, 36]
const V2_PRODUCER_SLOW := [3, 9, 18]
const DAY := 86400


## `data` upgraded to the current version (in place). False when it can't be (too old, or from a newer game).
static func upgrade(data: Dictionary) -> bool:
	var version := int(data.get("version", 0))
	if version > GameState.SAVE_VERSION or version < GameState.OLDEST_SAVE_VERSION:
		return false
	while version < GameState.SAVE_VERSION:
		_step(version, data)
		version += 1
		data["version"] = version
	_widen_old_grid_in(data)
	return true


## Runs the step that turns a version-`from` save into the next version. Each step in STEPS has a case here.
static func _step(from: int, data: Dictionary) -> void:
	match from:
		1:
			pass   # v1 -> v2: the shapes are mended by Game.settle_objects after the objects are in
		2:
			_v2_to_v3(data)
		3:
			_v3_to_v4(data)
		4:
			pass   # v4 -> v5: only new things since
		_:
			push_warning("Save: no step recorded for version %d (%s)" % [from, data.get("version")])


## v3 -> v4: each animal home on the farm takes the new size that holds what its old size held (V4_HOME_SIZE).
## Nothing is paid or told: the home is what it was, by its new number.
static func _v3_to_v4(data: Dictionary) -> void:
	var objects: Array = data["objects"] if data.get("objects") is Array else []
	for o: Variant in objects:
		if o is Dictionary and V4_HOME_SIZE.has(str(o.get("id", ""))):
			var to: Array = V4_HOME_SIZE[str(o["id"])]
			o["level"] = int(to[clampi(int(o.get("level", 1)), 1, to.size()) - 1])


## Saves from before land expansion stored a 12x12 grid whatever their version: copy it into the full-size grid.
static func _widen_old_grid_in(data: Dictionary) -> void:
	var plots: Array = data["plots"] if data.get("plots") is Array else []
	if plots.size() == GameState.OLD_GRID_SIZE * GameState.OLD_GRID_SIZE:
		data["plots"] = widen_old_grid(plots)


## Copy the 12x12 grid into the top-left of the full-size grid.
static func widen_old_grid(old: Array) -> Array:
	var wide: Array = []
	for i in GameState.MAX_SIZE * GameState.MAX_SIZE:
		wide.append({"state": "grass"})
	for r in GameState.OLD_GRID_SIZE:
		for c in GameState.OLD_GRID_SIZE:
			wide[r * GameState.MAX_SIZE + c] = old[r * GameState.OLD_GRID_SIZE + c]
	return wide


## v2 -> v3: FarmVille's XP table and mastery counts (3 Dec). The level a save had, and how far it was to the next,
## are kept on the new table; so is every item's star count and its way to the next star.
static func _v2_to_v3(data: Dictionary) -> void:
	var xp := int(data.get("xp", 0))
	var lvl := 1
	while xp >= _v2_xp_for(lvl + 1):
		lvl += 1
	var share := float(xp - _v2_xp_for(lvl)) / maxf(1.0, float(_v2_xp_for(lvl + 1) - _v2_xp_for(lvl)))
	data["xp"] = Game.xp_for_level(lvl) + roundi(share * (Game.xp_for_level(lvl + 1) - Game.xp_for_level(lvl)))
	var points: Variant = data.get("mastery", {})
	if not points is Dictionary:
		return
	for id: String in (points as Dictionary).keys():
		var old := _v2_thresholds(id)
		if old.is_empty():
			continue
		points[id] = rescale(int(points[id]), old, Game.mastery.thresholds(id))


## Points on a star table `old` moved onto `new` (both counted from zero): the same star, the same share of the way
## to the next; past the last star, what was over it is kept as it was.
static func rescale(p: int, old: Array, new: Array) -> int:
	var lo_old := 0
	var lo_new := 0
	for i in mini(old.size(), new.size()):
		if p < int(old[i]):
			var share := float(p - lo_old) / maxf(1.0, float(int(old[i]) - lo_old))
			return lo_new + floori(share * (int(new[i]) - lo_new))
		lo_old = int(old[i])
		lo_new = int(new[i])
	return lo_new + (p - lo_old)


static func _v2_xp_for(lvl: int) -> int:
	if lvl <= 1:
		return 0
	if lvl - 1 < V2_LEVEL_XP.size():
		return int(V2_LEVEL_XP[lvl - 1])
	var n := lvl - V2_LEVEL_XP.size()
	return int(V2_LEVEL_XP[-1]) + n * V2_XP_AFTER + V2_XP_GROWTH * n * (n - 1) / 2


## Version 2's star table for an item ([] for one no longer in the game).
static func _v2_thresholds(id: String) -> Array:
	# (Version 2's tables went by FarmVille's times: a timer we shortened keeps its old one, `farmville_seconds`.)
	if Game.crops.has(id):
		var grow := int(Game.crops[id].get("farmville_seconds", Game.crops[id]["grow_seconds"]))
		if grow <= V2_FAST_SECONDS:
			return V2_CROP_FAST
		return V2_CROP_MEDIUM if grow < DAY else V2_CROP_SLOW
	var item: Dictionary = Game.item_data(id)
	if item.is_empty():
		return []
	var cycle := int(item.get("farmville_seconds", item.get("cycle_seconds", DAY)))
	if cycle <= DAY:
		return V2_PRODUCER_DAILY
	return V2_PRODUCER_TWO_DAYS if cycle <= 2 * DAY else V2_PRODUCER_SLOW
