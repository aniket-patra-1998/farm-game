extends TestSuite
## The Zoo (ZooSystem, ZooKit, ZooLife): the wild animals' home: its rules, its house and wood, and how its animals
## take turns in its rooms and out before it.

const ZOO := "zoo"
const FP := Vector2i(5, 5)


## A farm with a Zoo built at size 1, with its materials to grow.
func _zoo_farm() -> GameState:
	var g := _farm(true)
	g.coins = 100000000
	g.xp = g.xp_for_level(24)
	g.buy_and_place(ZOO, 6, 6)
	return g


func _zoo_of(g: GameState) -> Dictionary:
	return g.object_at(g.index_of(6, 6))


func _build(g: GameState) -> Dictionary:
	_all_materials(g, 1000)
	var b := _zoo_of(g)
	g.land.add_materials(int(b["uid"]))
	return b


func _barn_has(g: GameState, id: String) -> int:
	return g.storage.stored.filter(func(o: Dictionary) -> bool: return o["id"] == id).size() \
		+ g.social.inbox.filter(func(o: Dictionary) -> bool: return str(o["give"].get("id", "")) == id).size()


func test_906_a_zoo_grows_to_forty_and_each_size_brings_its_big_cats_once() -> void:
	var g := _zoo_farm()
	_eq(_barn_has(g, "tiger"), 0, "no tiger while its Zoo is a frame")
	var b := _build(g)
	_check(not g.under_construction(b), "built")
	_eq(_barn_has(g, "tiger"), 1, "a tiger comes to a new Zoo")
	var sizes: Array[int] = [g.capacity(b)]
	_needs_met(g, b)
	while g.land.upgrade_building(int(b["uid"])):
		sizes.append(g.capacity(b))
		_needs_met(g, b)
	_eq(sizes, [20, 30, 40] as Array[int], "20, 30, 40")
	for id: String in ["tiger", "lioness", "leopard", "lion", "black_panther"]:
		_eq(_barn_has(g, id), 1, "one %s" % id)
	var save := {}
	g.zoo.save_to(save)
	g.zoo.grown = 0
	g.zoo.load_from(save)
	g.building_upgraded.emit(int(b["uid"]), 3)
	_eq(_barn_has(g, "tiger"), 1, "and never a second time, also after a load")
	_done(g)


func test_907_a_zoos_harvest_now_and_then_brings_an_animal_that_is_never_sold() -> void:
	var g := _zoo_farm()
	var b := _build(g)
	var kinds: Dictionary = g.zoo.data["comes"]
	var before := 0
	for id: String in kinds:
		_eq(int(g.item_data(id)["cost"]), 0, "%s is never sold" % id)
		_check(g.homes.fit({"id": ZOO, "uid": 5}, id, {}) == HousingSystem.Fit.FITS, "%s may live in a Zoo" % id)
		before += _barn_has(g, id)
	for k in 400:
		g.rolls.reset()   # (another day: at most one a day comes)
		g.specials.building_specials(b)
	var came := -before
	for id: String in kinds:
		_check(_barn_has(g, id) > 0, "a %s came" % id)
		came += _barn_has(g, id)
	_check(absf(came / 400.0 - Balance.f("specials.zoo_chance")) < 0.08, "about one harvest in five: %d of 400" % came)
	_done(g)


func test_908_the_zoo_waits_for_its_own_release() -> void:
	# (owner, 24 Dec: switched off for the first release)
	Release.whole = false
	var out := Release.has(ZOO) or Release.has("tiger") or Release.has("doe")
	Release.whole = true
	_check(not out, "neither the Zoo nor its animals are in the first release")


## The fill of a Zoo of size `level` where `inside` live, by day.
func _fill(level: int, inside: Dictionary) -> BuildingFill:
	Quality._level = "high"   # not-ui
	AnimalBehaviour.night = false
	AnimalBehaviour.rain = 0.0
	var o := {"uid": 777, "id": ZOO, "level": level, "t": Game.now(), "inside": inside}
	var fill := BuildingFill.create(o, Node3D.new())
	add_child(fill)
	return fill


func test_909_a_zoos_animals_look_out_of_its_rooms_never_more_than_live_there() -> void:
	for level in [1, 2, 3]:
		var rooms := ZooKit.rooms(BuildingSpec.spec(ZOO, level), FP)
		_eq(rooms.size(), 4 if level == 3 else 2, "size %d: %d rooms" % [level, rooms.size()])
	var alone := _fill(3, {"tiger": 1})
	_eq(alone.zoo().looking_out(), ["tiger"] as Array[String], "one tiger is in one room, not four")
	alone.queue_free()
	var full := _fill(3, {"tiger": 1, "leopard": 1, "wolf": 2, "raccoon": 1, "moose": 1, "barn_owl": 1})
	_eq(full.zoo().looking_out().size(), 4, "a Zoo with enough shows one in every room")
	for room: Dictionary in full.zoo()._rooms:
		if room["loft"]:
			_check(room["id"] in ["leopard", "raccoon", "barn_owl"], "%s fits a loft" % room["id"])
		var stand: Vector3 = room["stand"]
		_check(stand.z < (room["at"] as Vector3).z + 0.1, "%s stands inside its room" % room["id"])
	full.zoo().live_here({})
	for k in 200:
		full.zoo().step(0.05, true, null)
	_eq(full.zoo().looking_out(), [] as Array[String], "all sold or moved out: the rooms are empty")
	full.queue_free()


func test_910_they_come_out_of_the_wood_and_go_in_on_the_other_side() -> void:
	for level in [1, 2, 3]:
		var fill := _fill(level, {"stag": 1, "doe": 3, "tiger": 1, "lion": 1, "wolf": 1, "fox": 1, "brown_bear": 1})
		var taken := BuildingFill.kept_clear(BuildingSpec.spec(ZOO, level), FP)
		var wood := ZooKit.of(BuildingSpec.spec(ZOO, level), "zoo_wood")
		var lake := ZooKit.of(BuildingSpec.spec(ZOO, level), "zoo_lake")
		for which: String in ["herd", "cat", "bear", "wolf", "small"]:
			var life := fill.zoo()
			_check(life.start(which), "size %d: %s goes out" % [level, which])
			_check(not life.start("wolf"), "one outing at a time")
			var most := 0
			var bad := ""
			for k in 1600:
				life.step(0.05, true, null)
				most = maxi(most, life.outside().size())
				for a in life.outside():
					var p := Vector2(a.position.x, a.position.z)
					if (taken[0] as Rect2).has_point(p):
						bad = "%s in the house at %s" % [a.item_id(), p]
					var off := (p - Vector2(lake["at"][0], lake["at"][1])) / Vector2(lake["rx"], lake["rz"])
					if off.length() < 1.0:
						bad = "%s in the water at %s" % [a.item_id(), p]
					for tree: Array in wood["trees"]:
						if p.distance_to(Vector2(tree[0], tree[1])) < 0.16:
							bad = "%s through a tree at %s" % [a.item_id(), p]
				if life.outing() != which:
					break
			_check(life.outing() != which, "size %d: the %s's outing ends" % [level, which])
			_eq(bad, "", "size %d: %s keeps off the house, the water and the trees" % [level, which])
			_eq(most, 5 if which == "herd" else 1, "%s: how many are out" % which)
			life._finish(false)
			life._wait = 1000.0
		fill.queue_free()


func test_911_when_big_cats_are_out_the_others_look_out_and_at_night_nobody_does() -> void:
	var fill := _fill(3, {"tiger": 1, "lion": 1, "leopard": 2, "lioness": 2, "wolf": 2, "moose": 2, "raccoon": 2,
		"fox": 2})
	var life := fill.zoo()
	for turn: Array in [["cat", false], ["wolf", true]]:
		life._finish(false)
		life.start(turn[0])
		life._swap = 1000.0
		for k in 160:
			life.step(0.05, true, null)
		for id in life.looking_out():
			_eq(life._is_cat(id), turn[1], "with a %s out, %s looks out" % [turn[0], id])
		_eq(life.looking_out().size(), 4, "every room has someone")
	AnimalBehaviour.night = true
	for k in 100:
		life.step(0.05, true, null)
	_check(life.looking_out().is_empty() and life.outside().is_empty(), "at night they are all in, asleep")
	_check(not life.start("") or life.outside().is_empty(), "and none comes out")
	AnimalBehaviour.night = false
	AnimalBehaviour.rain = 1.0
	life._finish(false)
	life._wait = 0.0
	for k in 100:
		life.step(0.05, true, null)
	_eq(life.outing(), "", "in the rain nobody goes out")
	_check(not life.looking_out().is_empty(), "but they look out at it")
	AnimalBehaviour.rain = 0.0
	fill.queue_free()
