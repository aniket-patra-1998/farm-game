class_name LandSystem
extends GameSystem
## Construction with building materials, building upgrades, and land expansion.
## Part of the game state: reached as `Game.land`; shared state is on `game`.

var expansion_steps: Array = []    # from data/expansions.json


func _init(owner: GameState) -> void:
	super(owner)


func load_data() -> void:
	expansion_steps = game.read_json("res://data/expansions.json").get("steps", [])


## Materials still needed to finish a frame: {material: count}. Empty when done.
func construction_needs(b: Dictionary) -> Dictionary:
	if not game.under_construction(b):
		return {}
	var need: Dictionary = game.item_data(b["id"]).get("build_materials", {})
	var have: Dictionary = b["construction"]
	var left := {}
	for m in need:
		var short := int(need[m]) - int(have.get(m, 0))
		if short > 0:
			left[m] = short
	return left


## How far a frame has got, 0..1: the share of its materials put in (1 once it's finished).
func construction_progress(b: Dictionary) -> float:
	if not game.under_construction(b):
		return 1.0
	var need: Dictionary = game.item_data(b["id"]).get("build_materials", {})
	var have: Dictionary = b["construction"]
	var total := 0
	var given := 0
	for m in need:
		total += int(need[m])
		given += mini(int(have.get(m, 0)), int(need[m]))
	return float(given) / total if total > 0 else 1.0   # (none to give: only its build time)


## Puts held materials into a frame. Finishes the building when nothing is missing.
func add_materials(uid: int) -> int:
	var b := game.object_by_uid(uid)
	if b.is_empty() or not game.under_construction(b) or game.builds.timing(b):
		return 0
	var left := construction_needs(b)
	var added := 0
	var have: Dictionary = b["construction"]
	for m in left:
		var give := mini(int(left[m]), int(game.parts.get(m, 0)))
		if give > 0:
			game.parts[m] = int(game.parts[m]) - give
			have[m] = int(have.get(m, 0)) + give
			added += give
	if added == 0:
		game.message.emit(tr("NO_MATERIALS_TO_ADD_YET_THEY"))
		return 0
	if construction_needs(b).is_empty():
		if game.builds.timed(b):   # (a building: now its build time, BuildTimers; a vehicle's chassis is done)
			game.builds.start_build(b)
		else:
			finish_frame(uid)
	else:
		game.message.emit(tr("ADDED_MATERIALS_TO_THE") % [added, game.item_data(b["id"])["name"]])
	game.inventory_changed.emit()
	game.objects_updated(uid)
	return added


## A frame done (its materials in and its build time over): it works, and says so on its card.
func finish_frame(uid: int) -> void:
	var b := game.object_by_uid(uid)
	if b.is_empty():
		return
	b.erase("construction")
	b["t"] = game.now()
	var done_it := game.item_data(b["id"])
	var how := tr("FINISHED_OPEN_IT_TO_MOVE_ANIMALS") % done_it["name"]
	if done_it["kind"] == "vehicle":
		how = tr("BUILT_PICK_IT_IN_THE_TOOLBAR") % done_it["name"]
	elif done_it.get("special", "") == "garage":
		how = tr("GARAGE_FINISHED_PARK_VEHICLES_INSIDE_AND")
	elif done_it["kind"] == "crafting":
		how = tr("BUILT_START_MAKING")
	var xp := int(done_it.get("build_xp", 0)) if done_it.has("build_materials") else 0   # (a frame's XP, as before)
	if xp > 0:
		game.add_xp(xp)
	game.tell({"big": true, "grew": true, "picture": str(b["id"]), "title": tr("MOMENT_BUILT") % str(done_it["name"]),
		"words": how, "gains": {"xp": xp} if xp > 0 else {}})   # (a frame finished: its card, owner 2 Dec)
	if done_it.has("build_materials"):   # (a frame built with materials counts as built, as before; one bought is a buy)
		game.record("build", str(b["id"]))
	game.building_upgraded.emit(uid, 1)
	game.objects_updated(uid)


## Materials for the next expansion, or {} at full size: the size's own, and more for every upgrade the farm
## already has (price_climb).
func expansion_needs(b: Dictionary) -> Dictionary:
	if game.level_of(b) >= game.max_level(b["id"]):
		return {}
	var base := game.building_def(b["id"]).size_materials(game.level_of(b) + 1)
	var out := {}
	var climb := price_climb()
	for m: String in base:
		out[m] = ceili(int(base[m]) * climb)
	return out


## The coins for the next expansion (0 at full size, or for a size that takes no materials): a share of the
## building's price at its second size, `upgrade.step_growth` times more at each size on, and price_climb()
## on top (owner, 19 Nov: upgrades should get dearer as the farm grows; docs/WEAR.md).
func expansion_coins(b: Dictionary) -> int:
	if expansion_needs(b).is_empty():
		return 0
	var price := game.wear.farm_price(int(game.item_data(str(b["id"])).get("cost", 0)))   # (grows with the farm)
	var steps := game.level_of(b) - 1   # (0 for the second size)
	return roundi(price * Balance.f("upgrade.size_coins") * pow(Balance.f("upgrade.step_growth"), steps)
		* price_climb())


## How many upgrades the farm has: every size a building has grown and every star a crafting building has
## (an animal home counts as one when it is fully grown, a share of one on the way: BuildingDef.grown).
func upgrades_owned() -> float:
	var n := 0.0
	for o in game.objects:
		var def := game.building_def(str(o["id"]))
		if def != null and not game.under_construction(o):
			n += def.counts_grown(game.level_of(o))
	return n


## What every upgrade's price is multiplied by for the upgrades the farm already has.
func price_climb() -> float:
	return 1.0 + Balance.f("upgrade.owned_more") * upgrades_owned()


func can_expand(b: Dictionary) -> bool:
	return game.buildings.can_expand(b).ok()


## Expands a building one size, paying its materials (FarmVille's Big and Huge sizes); the size comes after its
## upgrade time (BuildTimers).
func upgrade_building(uid: int) -> bool:
	var b := game.object_by_uid(uid)
	if not game.buildings.grows_by_size(b) or not can_expand(b):
		return false
	var need := expansion_needs(b)
	if not game.spend(expansion_coins(b)):
		return false
	for m in need:
		game.parts[m] = int(game.parts[m]) - int(need[m])
	game.builds.start_upgrade(b, game.level_of(b) + 1)   # (it grows when its time is up: finish_upgrade)
	game.inventory_changed.emit()
	game.objects_updated(uid)
	return true


## A size's upgrade time over (BuildTimers): the building is the size `to`, with its XP and its card.
func finish_upgrade(uid: int, to: int) -> void:
	var b := game.object_by_uid(uid)
	if b.is_empty():
		return
	b["level"] = to
	var xp := upgrade_xp(b)
	game.add_xp(xp)
	game.tell({"big": true, "grew": true, "picture": "%s%s%d" % [b["id"], ItemIcons.SIZED, game.level_of(b)],
		"title": tr("MOMENT_GREW") % game.size_name(b),
		"words": tr("NOW_HOLDS") % [game.size_name(b), game.capacity(b)], "gains": {"xp": xp}})
	game.record("upgrade", str(b["id"]))
	game.building_upgraded.emit(uid, game.level_of(b))
	game.objects_updated(uid)


## The XP a building's new size (or a crafting building's new star) pays: upgrade.size_xp for each size past
## the first.
static func size_xp(size: int) -> int:
	return Balance.i("upgrade.size_xp") * maxi(0, size - 1)


## The XP growing `b` to the size it now has pays: size_xp, but the same for every step of an animal home
## (BuildingDef.one_when_full: its many small steps would otherwise pay ten times a two-size home's).
func upgrade_xp(b: Dictionary) -> int:
	var def := game.building_def(str(b["id"]))
	if def != null and def.one_when_full():
		return Balance.i("upgrade.size_xp")
	return size_xp(game.level_of(b))


## The next expansion step, or {} when the farm is at full size.
func next_expansion() -> Dictionary:
	for step in expansion_steps:
		if int(step["size"]) > game.farm_size:
			return step
	return {}


func can_expand_with_coins() -> bool:
	var step := next_expansion()
	return not step.is_empty() and step_ready(step) and game.coins >= int(step["coins"])


## What a land step asks for beyond its price: its level, and any `requires` it has (mastery stars from the
## middle game on: a bigger farm is earned by farming well, not by coins alone; docs/PROGRESSION.md).
func step_requires(step: Dictionary) -> Dictionary:
	var out := {"level": int(step.get("level", 1))}
	out.merge(step.get("requires", {}))
	return out


## Is every need of a land step met (its price aside)?
func step_ready(step: Dictionary) -> bool:
	return Requirements.first_unmet_of(game, step_requires(step)).is_empty()


## Every step needs its level and its needs, bought with coins or gems: gems skip the coins, never the needs
## (land is the farm's size, and bought early it let a payer level two or three times as fast).
func expand(use_gems: bool) -> bool:
	var step := next_expansion()
	if step.is_empty():
		return false
	if game.level() < int(step["level"]):
		game.message.emit(tr("REACH_LEVEL_TO_EXPAND") % int(step["level"]))
		return false
	var unmet := Requirements.first_unmet_of(game, step_requires(step))
	if not unmet.is_empty():
		game.message.emit(tr("NEEDS_X") % unmet["text"])
		return false
	if use_gems:
		if not game.spend_gems(int(step["gems"])):
			game.message.emit(tr("NOT_ENOUGH_GEMS_TO_EXPAND"))
			return false
	else:
		if not game.spend(int(step["coins"])):
			game.message.emit(tr("NOT_ENOUGH_COINS_TO_EXPAND"))
			return false
	game.farm_size = int(step["size"])
	game.add_xp(int(step.get("xp", 0)))
	game.tell({"big": true, "picture": "ui:fit", "title": tr("MOMENT_LAND"),
		"words": tr("YOUR_FARM_GREW_TO_X") % [game.farm_size, game.farm_size], "gains": {"xp": int(step.get("xp", 0))}})
	game.record("expand", str(game.farm_size))
	game.farm_expanded.emit(game.farm_size)
	game.plot_changed.emit(-1)
	game.queue_save()
	return true
