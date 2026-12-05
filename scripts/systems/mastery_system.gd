class_name MasterySystem
extends GameSystem
## Mastery, the FarmVille way, for everything that's harvested: crops, trees and animals.
## Part of the game state: reached as `Game.mastery`; shared state is on `game`.
##
## Every harvest of an item earns it points: a crop per plot (double when fertilized), a tree or an animal
## each time it's collected, standing on the farm or living in a home (a home's harvest counts each one in
## it, so the more of a kind you keep, the sooner it's mastered). Three stars, each paying coins and XP; the
## third puts that item's mastery sign on the farm. A crop's stars also raise its price (game.field.harvest).
## How many points a star needs follows how often it can be harvested: a crop by its growing time, a tree or
## animal by its cycle (FarmVille: an animal's first star took about 3 to 9 harvests).

## The tables are data (data/balance.json, mastery): the points per star and what each star pays.
const DAY := 86400
const STAR_PARTS := ["bricks", "nails", "boards"]   # what a star pays (Balance mastery.star_parts)
const TREE := "tree"   # not-ui: the catalog kind whose stars follow mastery.tree_points

var points := {}                       # item or crop id -> mastery points


func _init(owner: GameState) -> void:
	super(owner)


func reset() -> void:
	points = {}


func save_to(data: Dictionary) -> void:
	data["mastery"] = points


func load_from(data: Dictionary) -> void:
	points = GameSystem.int_map(data.get("mastery", {}))


func points_of(id: String) -> int:
	return int(points.get(id, 0))


## The points each star needs, counted from zero: a crop's own FarmVille numbers (catalog `mastery_steps`, each
## counted from the star before), a tree's FarmVille table (mastery.tree_points), else by how often the item can
## be harvested.
func thresholds(id: String) -> Array:
	if game.crops.has(id):
		var steps: Array = game.crops[id].get("mastery_steps", [])
		if not steps.is_empty():
			var out := []
			var total := 0
			for s in steps:
				total += int(s)
				out.append(total)
			return out
		var grow := int(game.crops[id]["grow_seconds"])
		if grow <= Balance.i("mastery.fast_crop_seconds"):
			return Balance.a("mastery.crop_points_fast")
		return Balance.a("mastery.crop_points_medium") if grow < DAY else Balance.a("mastery.crop_points_slow")
	if str(game.item_data(id).get("kind", "")) == TREE:
		return Balance.a("mastery.tree_points")
	var cycle := int(game.item_data(id).get("cycle_seconds", DAY))
	if cycle <= DAY:
		return Balance.a("mastery.producer_points_daily")
	if cycle <= 2 * DAY:
		return Balance.a("mastery.producer_points_two_days")
	return Balance.a("mastery.producer_points_slow")


func stars(id: String) -> int:
	var n := points_of(id)
	var out := 0
	for need in thresholds(id):
		if n >= int(need):
			out += 1
	return out


## The points the next star needs (the last star's once all are earned).
func next_need(id: String) -> int:
	var need := thresholds(id)
	return int(need[mini(stars(id), need.size() - 1)])


## How far along the way to the next star `id` is, 0..1 (1 once mastered).
func progress(id: String) -> float:
	var need := thresholds(id)
	var s := stars(id)
	if s >= need.size():
		return 1.0
	var from := 0 if s == 0 else int(need[s - 1])
	return clampf(float(points_of(id) - from) / maxf(int(need[s]) - from, 1.0), 0.0, 1.0)


## Can this item be mastered (a crop, or a tree or animal that's harvested)?
func masterable(id: String) -> bool:
	return game.crops.has(id) or ["tree", "animal", "bloom"].has(str(game.item_data(id).get("kind", "")))


## Is `id` one of `group`'s, for counting stars in a group (Requirements' "stars")? Groups: "all", "crops" (not
## flowers), "flowers" (flower crops and blooms), "trees", "animals", or a building's id (the animals it holds).
func in_group(id: String, group: String) -> bool:
	if not masterable(id):
		return false
	var kind := str(game.item_data(id).get("kind", ""))
	match group:
		"all":
			return true
		"crops":
			return game.crops.has(id) and not bool(game.crops[id].get("flower", false))
		"flowers":
			return kind == "bloom" or (game.crops.has(id) and bool(game.crops[id].get("flower", false)))
		"trees":
			return kind == "tree"
		"animals":
			return kind == "animal"
	var home := game.building_def(group)
	return home != null and home.holds().has(id)


## Every star earned on a group's items (see in_group).
func stars_in(group: String) -> int:
	var n := 0
	for id: String in points:
		if in_group(id, group):
			n += stars(id)
	return n


## The showcase: what is harvested at every count of stars in turn, from none to mastered, so each crop's
## mastered look and the mastery sheet's stars are all seen.
func showcase() -> void:
	var k := 0
	for id: String in game.crop_order + game.item_order:
		if points.has(id) or not masterable(id):
			continue
		var needs := thresholds(id)
		var star := k % (needs.size() + 1)
		points[id] = 0 if star == 0 else int(needs[star - 1])
		k += 1


## `count` harvests of `id`: points for what it's mastered as (a Full Bloom counts double, for its flower's
## shared mastery under the Single Bloom's id). Returns the stars gained.
func add_harvest(id: String, count: int) -> int:
	var d := game.catalog.get_def(id)
	if d is BloomDef:
		return add((d as BloomDef).single_id(), count * (d as BloomDef).mastery_points())
	return add(id, count)


## Adds points for `count` harvests of `id`, awarding any stars reached. Returns the stars gained.
func add(id: String, count: int) -> int:
	if count <= 0 or not masterable(id):
		return 0
	var before := stars(id)
	points[id] = points_of(id) + count
	var after := stars(id)
	for star in range(before + 1, after + 1):
		award_star(id, star)
	return after - before


func award_star(id: String, star: int) -> void:
	var coins := int(Balance.a("mastery.star_coins")[star - 1])
	var xp := int(Balance.a("mastery.star_xp")[star - 1])
	game.add_coins(coins)
	game.add_xp(xp)
	var parts := _give_parts(int(Balance.a("mastery.star_parts")[star - 1]))
	var mastered := star >= thresholds(id).size()
	game.tell({"big": mastered, "picture": id,
		"title": tr("MOMENT_MASTERED") % name_of(id) if mastered else tr("MASTERY_STAR") % [name_of(id), star],
		"words": tr("MOMENT_MASTERED_SAYS") % name_of(id) if mastered else "",
		"gains": {"coins": coins, "xp": xp, "parts": parts}})
	game.record("master", id)
	if star != 3:
		return
	# FarmVille's mastery sign, to show off on the farm (any mastered item).
	if game.place_somewhere("mastery_sign"):
		game.objects[-1]["crop"] = id   # (the mastered card says it stands on the farm)
		game.objects_updated(int(game.objects[-1]["uid"]))
		return
	# A farm with no free grass: it arrives like any new thing, never lost.
	var went := game.rewards.give("mastery", "mastery_sign", {"crop": id})
	game.message.emit(tr("MASTERED_A_MASTERY_SIGN_IS_WAITING") % name_of(id) + " "
		+ tr("ARRIVED_IN_BARN" if went == BarnStorage.BARN else "ARRIVED_IN_INBOX"))


## A star's building materials, one at a time to whichever of the generic three the farm holds least of.
func _give_parts(n: int) -> Dictionary:
	var given := {}
	for i in n:
		var least := ""
		for m: String in STAR_PARTS:
			if least == "" or int(game.parts.get(m, 0)) < int(game.parts.get(least, 0)):
				least = m
		game.parts[least] = int(game.parts.get(least, 0)) + 1
		given[least] = int(given.get(least, 0)) + 1
	if n > 0:
		game.inventory_changed.emit()
	return given


## What a mastery sign or message calls the item.
func name_of(id: String) -> String:
	if game.crops.has(id):
		return str(game.crops[id]["name"])
	return str(game.item_data(id).get("name", id))


## The colour a mastery sign for `id` is painted (the crop's or the item's own).
func colour_of(id: String) -> String:
	if game.crops.has(id):
		return str(game.crops[id].get("color", ""))
	return str(game.item_data(id).get("color", ""))
