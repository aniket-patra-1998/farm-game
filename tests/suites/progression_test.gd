extends TestSuite
## Progression (docs/PROGRESSION.md): what a building's next size, a crafting star and a land step ask for
## beyond their price (a level, mastery stars on the right things), what they pay, and that the data never leaves
## a player at a dead end.


## Mastery points for `stars` stars on `id`.
func _stars(g: GameState, id: String, stars: int) -> void:
	g.mastery.points[id] = int(g.mastery.thresholds(id)[stars - 1]) if stars > 0 else 0


func test_10_star_groups_count_the_right_things() -> void:
	var g := _farm()
	_stars(g, "wheat", 2)
	_stars(g, "lilac", 1)
	_stars(g, "apple_tree", 1)
	_stars(g, "chicken", 3)
	_stars(g, "cow", 1)
	_eq(g.mastery.stars_in("crops"), 2, "crops: wheat's two, never a flower")
	_eq(g.mastery.stars_in("flowers"), 1, "flowers: the lilac")
	_eq(g.mastery.stars_in("trees"), 1, "trees")
	_eq(g.mastery.stars_in("animals"), 4, "animals: chickens and the cow")
	_eq(g.mastery.stars_in("chicken_coop"), 3, "a home counts only the animals it holds")
	_eq(g.mastery.stars_in("all"), 8, "all of them")
	_done(g)


func test_11_level_and_stars_needs_read_and_tick() -> void:
	var g := _farm()
	var req := {"level": 8, "stars": {"chicken_coop": 3}}
	var needs := Requirements.needs(g, req)
	_eq(needs.size(), 2, "a level and stars")
	_check(not needs[0]["ok"] and not needs[1]["ok"], "neither met on a new farm")
	_check(str(needs[1]["text"]).contains("0 of 3"), "stars say how far along: " + str(needs[1]["text"]))
	g.xp = g.xp_for_level(8)
	_stars(g, "chicken", 3)
	_check(Requirements.first_unmet_of(g, req).is_empty(), "both met")
	_done(g)


func test_12_a_home_grows_only_once_its_animals_are_mastered() -> void:
	var g := _farm()
	g.coins = 200000
	g.xp = g.xp_for_level(4)
	_check(g.buy_and_place("chicken_coop", 8, 8), "a coop")
	var coop := g.object_at(g.index_of(8, 8))
	for m in GameState.basic_parts:
		g.parts[m] = 50
	_eq(g.buildings.can_expand(coop).why, BuildingSystem.Why.REQUIRES, "level 4: the Huge Coop waits for level 8")
	g.xp = g.xp_for_level(8)
	var v := g.buildings.can_expand(coop)
	_eq(v.why, BuildingSystem.Why.REQUIRES, "level 8 but no chicken stars")
	_check(v.text.contains("Chicken Coop"), "it says which animals: " + v.text)
	_check(not g.land.upgrade_building(int(coop["uid"])), "and refuses")
	_stars(g, "chicken", 2)
	_stars(g, "brown_chicken", 1)
	var xp := g.xp
	_check(g.land.upgrade_building(int(coop["uid"])), "three stars on its animals (any of them): it grows")
	_eq(g.xp - xp, LandSystem.size_xp(2), "growing a size pays XP")
	_done(g)


func test_13_a_crafting_star_needs_its_level_even_with_gems() -> void:
	var g := _farm()
	g.xp = g.xp_for_level(5)
	g.coins = 5000000
	g.gems = 500
	_check(g.buy_and_place("bakery", 8, 8), "a Bakery at 5")
	var bakery := g.object_at(g.index_of(8, 8))
	bakery.erase("construction")   # (built: its build time is BuildTimers')
	var uid := int(bakery["uid"])
	_check(not g.crafting.can_add_star(uid, true), "the 2-Star Bakery needs level 8: gems don't skip it")
	g.xp = g.xp_for_level(8)
	_check(g.crafting.can_add_star(uid, true), "at 8, gems do it")
	var xp := g.xp
	_check(g.crafting.add_star(uid, true), "a second star")
	_eq(g.xp - xp, LandSystem.size_xp(2), "and it pays XP")
	_done(g)


func test_14_land_from_the_middle_game_needs_mastery_stars() -> void:
	var g := _farm()
	var step := {}
	for st in g.land.expansion_steps:
		if not st.get("requires", {}).is_empty():
			step = st
			break
	_check(not step.is_empty(), "some step asks for stars")
	g.farm_size = int(step["size"]) - 2
	g.xp = g.xp_for_level(int(step["level"]))
	g.coins = int(step["coins"]) * 2
	g.gems = int(step["gems"]) * 2
	_check(not g.land.step_ready(step), "the level alone is not enough")
	_check(not g.land.can_expand_with_coins(), "nor the coins")
	_check(not g.land.expand(true), "nor gems: they skip the coins, never the needs")
	_eq(g.gems, int(step["gems"]) * 2, "nothing spent")
	var need := int(step["requires"]["stars"]["all"])
	var crops := g.crop_order.slice(0, need)
	for id: String in crops:   # (one star each, on as many crops as it takes)
		_stars(g, id, 1)
	_check(g.mastery.stars_in("all") >= need, "the stars earned")
	var xp := g.xp
	_check(g.land.expand(false), "now it can be bought")
	_eq(g.farm_size, int(step["size"]), "the farm grew")
	_eq(g.xp - xp, int(step.get("xp", 0)), "and land pays its XP")
	_done(g)


func test_15_a_mastery_star_pays_building_materials() -> void:
	var g := _farm()
	for m in GameState.basic_parts:
		g.parts[m] = 0
	g.parts["nails"] = 1
	g.mastery.add("wheat", int(g.mastery.thresholds("wheat")[0]))
	var got := 0
	for m in ["bricks", "nails", "boards"]:
		got += int(g.parts.get(m, 0))
	_eq(got - 1, int(Balance.a("mastery.star_parts")[0]), "the first star's materials")
	_check(int(g.parts["bricks"]) >= 1 and int(g.parts["boards"]) >= 1, "the ones held least first")
	_done(g)


## No dead ends: every need any size, land step or item asks for can be met by then; every level gate comes
## after the thing itself unlocks; land only gets dearer and asks for more.
func test_16_every_need_can_be_met_in_time() -> void:
	var g := _farm()
	var gates := []   # [what, requires, the level it is asked at]
	for id: String in g.items:
		var it: Dictionary = g.items[id]
		var unlock := int(it.get("unlock_level", 1))
		if it.has("requires"):
			gates.append([id, it["requires"], unlock])
		var def := g.building_def(id)
		if def == null or unlock >= 99:
			continue
		for n in range(2, def.max_level() + 1):
			var req: Dictionary = def.size(n).get("requires", {})
			if req.is_empty():
				continue
			_check(int(req.get("level", 0)) >= unlock, "%s size %d: its level comes after the building" % [id, n])
			if n > 2:
				var before: Dictionary = def.size(n - 1).get("requires", {})
				_check(int(req.get("level", 0)) >= int(before.get("level", 0)), "%s: each size later" % id)
			gates.append(["%s size %d" % [id, n], req, maxi(unlock, int(req.get("level", 1)))])
	var last := {"level": 0, "coins": 0, "stars": 0}
	for st in g.land.expansion_steps:
		var stars := int(st.get("requires", {}).get("stars", {}).get("all", 0))
		_check(int(st["level"]) >= int(last["level"]) and int(st["coins"]) > int(last["coins"])
			and stars >= int(last["stars"]), "land step %d: later, dearer, never asking less" % int(st["size"]))
		last = {"level": int(st["level"]), "coins": int(st["coins"]), "stars": stars}
		gates.append(["land %d" % int(st["size"]), g.land.step_requires(st), int(st["level"])])
	for gate in gates:
		var req: Dictionary = gate[1]
		var at := int(gate[2])
		for kind: String in req:
			_check(Requirements.SENTENCES.has(kind), "%s: a kind of need the game knows (%s)" % [gate[0], kind])
			if kind == "stars":
				for group: String in req[kind]:
					_check(_stars_open(g, group, at) >= int(req[kind][group]),
						"%s: %d stars on %s can be earned by level %d" % [gate[0], int(req[kind][group]), group, at])
			elif kind == "owned":
				for b: String in req[kind]:
					_check(int(g.item_data(b).get("unlock_level", 99)) <= at,
						"%s: a %s can be owned by level %d" % [gate[0], b, at])
					_check(not _asks_for(g, b, str(gate[0]).get_slice(" ", 0)), "%s and %s don't wait on each other" % [
						gate[0], b])
			elif kind == "mastery":
				for m: String in req[kind]:
					_check(g.mastery.masterable(m), "%s: %s can be mastered" % [gate[0], m])
	_done(g)


## The stars there are to earn in `group` by `level`: three on each of its things open by then.
func _stars_open(g: GameState, group: String, level: int) -> int:
	var n := 0
	for id: String in g.crop_order + g.item_order:
		var unlock := int(g.crops[id].get("unlock_level", 1)) if g.crops.has(id) else \
			int(g.item_data(id).get("unlock_level", 99))
		if unlock <= level and g.mastery.in_group(id, group) and Release.has(id):
			n += 3
	return n


## Does building `b` (its purchase or any size) ask to own `other`?
func _asks_for(g: GameState, b: String, other: String) -> bool:
	var all: Array = [g.item_data(b).get("requires", {})]
	var def := g.building_def(b)
	if def != null:
		for sz in def.sizes():
			all.append(sz.get("requires", {}))
	for req: Dictionary in all:
		if req.get("owned", {}).has(other):
			return true
	return false


## Saves from before: a home already grown, land already bought and a crafting star already earned stay as
## they were, whatever the farm's stars (needs are asked of the next step only).
func test_17_older_farms_keep_what_they_have() -> void:
	var path := "user://test_progression_save.json"
	var g := _farm()
	g.save_path = path
	g.saving_enabled = true
	g.xp = g.xp_for_level(30)
	g.coins = 1000000
	_check(g.buy_and_place("chicken_coop", 8, 8), "a coop")
	g.object_at(g.index_of(8, 8))["level"] = 5   # (grown before needs were asked, with no stars)
	g.farm_size = 22
	g.save_game()
	_done(g)
	var h := GameState.new()
	h.save_path = path
	add_child(h)
	h.saving_enabled = false
	_eq(h.farm_size, 22, "the land stays")
	var coop := h.object_at(h.index_of(8, 8))
	_eq(h.level_of(coop), 5, "the Super Coop stays Super")
	_eq(h.buildings.can_expand(coop).why, BuildingSystem.Why.BIGGEST, "and is at its biggest")
	h.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## The old Tractor (owner, 2 Dec: "we have the tractor quest but no broken tractor on the farm"): a new farm
## has it, broken, in the yard; it does not run, sell, store or count as bought; its project's end mends it where
## it stands (no second one in the Barn), with its card; a farm begun before gets it back on load.
func test_684_the_old_tractor_waits_on_the_farm_and_its_project_mends_it() -> void:
	var g := _farm(false, true)
	var uid := g.wreck_uid()
	_check(uid >= 0, "a new farm has the old Tractor")
	var o := g.object_by_uid(uid)
	_eq(Vector2i(int(o["row"]), int(o["col"])), GameState.WRECK_SPOT, "in the yard")
	_check(not g.vehicles.owned_vehicles().has("tractor"), "it does not run")
	_check(not g.buildings.can_sell(o).ok() and not g.buildings.can_store(o).ok(), "it can't be sold or stored")
	_eq(g.buildings.owned("tractor"), 0, "nor counts as one bought (a Tractor can still be bought)")
	_eq(g.goals.own_count("tractor"), 0, "nor ticks 'own a Tractor'")
	var cards: Array = []
	g.moment.connect(func(c: Dictionary) -> void: cards.append(c))
	var stored := g.storage.stored.size()
	g.goals.give({"xp": 200, "item": "tractor"})
	_eq(g.wreck_uid(), -1, "its project's end mends it")
	_check(g.vehicles.owned_vehicles().has("tractor"), "and it runs where it stands")
	_eq(g.storage.stored.size(), stored, "no second Tractor in the Barn")
	_check(cards.any(func(c: Dictionary) -> bool: return str(c.get("title", "")) == tr("MOMENT_REBUILT")),
		"a card says so")
	g.remove_object(g.object_by_uid(uid))
	_check(g.restore_wreck(), "a farm without it gets it back while the project is not done")
	g.goals.projects_done.append(GameState.WRECK_PROJECT)
	g.remove_object(g.object_by_uid(g.wreck_uid()))
	_check(not g.restore_wreck(), "never once it is rebuilt")
	_done(g)


## Every fix is rewarded with its card (owner, 2 Dec): a worn vehicle's repair and a worn building's repair give
## XP when done; the Barn mended and a frame finished say so on a big card with what they gave.
func test_685_a_fix_pays_and_says_so() -> void:
	var g := _farm()
	var cards: Array = []
	g.moment.connect(func(c: Dictionary) -> void: cards.append(c))
	g.wear.worn[WearSystem.VEHICLE + "tractor"] = {"w": 0.0, "t": g.now(), "p": 1.0, "out": true, "fix": g.now() - 1,
		"span": 600}
	var xp := g.xp
	if g.wear.is_on():
		g.wear.finish_repairs()
		_eq(g.xp - xp, Balance.i("fixed.xp"), "a vehicle's repair done gives XP")
		_check(cards.any(func(c: Dictionary) -> bool: return c.has("gains")), "with its card")
	var parts: Dictionary = g.storage.repair_needs()
	for p in parts:
		g.parts[p] = int(parts[p])
	cards.clear()
	if g.storage.repair_barn():
		_check(cards.any(func(c: Dictionary) -> bool: return bool(c.get("big", false))), "the Barn mended: a big card")
	_done(g)
