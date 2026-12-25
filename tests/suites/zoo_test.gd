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


func test_908_a_zoo_grows_to_forty_and_each_size_brings_its_big_cats_once() -> void:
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


func test_909_a_zoos_harvest_now_and_then_brings_an_animal_that_is_never_sold() -> void:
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


func test_910_the_zoo_waits_for_its_own_release() -> void:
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


func test_911_a_zoos_animals_look_out_of_its_rooms_never_more_than_live_there() -> void:
	for level in [1, 2, 3]:
		var rooms := ZooKit.rooms(BuildingSpec.spec(ZOO, level), FP)
		_eq(rooms.size(), 4 if level == 3 else 2, "size %d: %d rooms" % [level, rooms.size()])
	var alone := _fill(3, {"tiger": 1})
	_eq(alone.zoo().looking_out(), ["tiger"] as Array[String], "one tiger is in one room, not four")
	alone.queue_free()
	var full := _fill(3, {"tiger": 1, "leopard": 1, "wolf": 2, "raccoon": 1, "moose": 1, "barn_owl": 1})
	_eq(_rooms_used(full), 4, "a Zoo with enough shows someone in every room")
	for room: Dictionary in full.zoo()._rooms:
		if room["loft"] and room["id"] != "":
			_check(room["id"] in ["leopard", "raccoon", "barn_owl"], "%s fits a loft" % room["id"])
		if room["id"] == "":
			continue
		var stand: Vector3 = room["stand"]
		_check(stand.z < (room["at"] as Vector3).z + 0.1, "%s stands inside its room" % room["id"])
	full.zoo().live_here({})
	for k in 200:
		full.zoo().step(0.05, true, null)
	_eq(full.zoo().looking_out(), [] as Array[String], "all sold or moved out: the rooms are empty")
	full.queue_free()


func test_912_they_come_out_of_the_wood_and_go_in_on_the_other_side() -> void:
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


func test_913_when_big_cats_are_out_the_others_look_out_and_at_night_nobody_does() -> void:
	var fill := _fill(3, {"tiger": 1, "lion": 1, "leopard": 2, "lioness": 2, "wolf": 2, "moose": 2, "raccoon": 2,
		"fox": 2})
	var life := fill.zoo()
	for turn: Array in [["cat", false], ["wolf", true]]:
		life._finish(false)
		life.start(turn[0])
		life._swap = 1000.0
		for k in 160:
			life.step(0.05, true, null)
		var right := life.looking_out().filter(func(id: String) -> bool: return life._is_cat(id) == turn[1]).size()
		_check(right >= 4 and right * 2 > life.looking_out().size(), "with a %s out, mostly the others look out (%d of %d)"
			% [turn[0], right, life.looking_out().size()])
		_eq(_rooms_used(fill), 4, "every room has someone")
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


## How many of a Zoo's rooms have someone in them.
func _rooms_used(fill: BuildingFill) -> int:
	var used := {}
	for place: Dictionary in fill.zoo()._rooms:
		if place["id"] != "":
			used[(place["room"] as Dictionary)["at"]] = true
	return used.size()


func test_914_two_look_out_of_a_window_when_they_get_on_and_fit() -> void:
	# (owner, 24 Dec: "one animal per window is too light")
	var most := 0
	for level in [1, 3]:
		for seed_of in 12:
			var fill := _fill(level, {"tiger": 2, "lion": 2, "leopard": 2, "wolf": 2, "moose": 2, "stag": 2, "fox": 2,
				"raccoon": 2, "galaxy_tiger": 1} if seed_of % 3 else {"moose": 3, "brown_bear": 3, "doe": 3, "squirrel": 2})
			var life := fill.zoo()
			life._rng.seed = seed_of
			life._rooms.map(life._empty)
			life._cats_out = seed_of % 2 == 0
			life._fill_rooms(true)
			most = maxi(most, life.looking_out().size())
			for a: Dictionary in life._rooms:
				for b: Dictionary in life._rooms:
					if is_same(a, b) or not is_same(a["room"], b["room"]) or a["id"] == "" or b["id"] == "":
						continue
					var pair := "%s and %s" % [a["id"], b["id"]]
					_eq(life._is_cat(a["id"]), life._is_cat(b["id"]), "%s: no big cat beside another animal" % pair)
					var apart := absf((a["stand"] as Vector3).x - (b["stand"] as Vector3).x)
					var need := (BuildingFill.size_of(a["id"]).y + BuildingFill.size_of(b["id"]).y) / 2.0
					_check(apart >= need * (1.0 if not a["sits"] else 0.9), "%s: side by side, not in each other (%.2f, %.2f)"
						% [pair, apart, need])
			fill.queue_free()
	_eq(most, 8, "a full Huge Zoo has two in every window")
	_check(ZooLife._kind("galaxy_tiger") == "tiger", "a Galaxy Tiger goes about as a tiger does")


func test_917_a_zoo_of_one_animal_changes_who_looks_out_and_an_unseen_one_rests() -> void:
	# (review of PR 212: with its one tiger out, the change of rooms divided by none)
	var fill := _fill(1, {"tiger": 1})
	var life := fill.zoo()
	for swaps in 3:
		life.start("cat")
		for k in 60:   # (its room is empty by now: it is outside)
			life.step(0.05, true, null)
		_eq(life.looking_out(), [] as Array[String], "the one tiger is out, so nobody looks out")
		life._swap = 0.0
		life.step(0.05, true, null)
		_check(life._swap > 0.0, "the change of rooms came and went")
		life._finish(false)
		for k in 60:
			life.step(0.05, true, null)
		_eq(life.looking_out(), ["tiger"] as Array[String], "home again, it looks out again")
	# Out of sight it settles once, and then nothing is worked out until something changes.
	life.step(0.05, false, null)
	life._rooms.map(life._empty)
	life.step(0.05, false, null)
	_eq(life.looking_out(), [] as Array[String], "unseen and settled, it does nothing")
	life.live_here({"tiger": 1, "lion": 1})
	life.step(0.05, false, null)
	_check(not life.looking_out().is_empty(), "someone moved in: it settles again")
	fill.queue_free()


func test_918_a_zoos_odds_are_the_rolls_and_its_harvest_gives_feed() -> void:
	var g := _zoo_farm()
	_eq(g.zoo.odds(), g.rolls.odds("zoo", Balance.f("specials.zoo_chance")), "said as they are rolled, VIP and all")
	var b := _build(g)
	b["inside"] = {"doe": 5}
	g.nurture.supplies["animal_feed"] = 0
	for k in 200:
		g.nurture.from_home(b)
	_check(int(g.nurture.supplies["animal_feed"]) > 0, "Animal Feed now and then, as every home's harvest")
	_done(g)


## An animal that comes to the Zoo is told in words and shown over it, once (25 Dec: it could come unsaid).
func test_932_an_animal_that_comes_to_the_zoo_is_announced() -> void:
	var g := _zoo_farm()
	var said: Array[String] = []
	var shown: Array = []
	g.message.connect(func(t: String) -> void: said.append(t))
	g.found_on.connect(func(uid: int, words: String, _rarity: String) -> void: shown.append([uid, words]))
	var b := _build(g)
	var tiger := str(g.item_data("tiger")["name"])
	_eq(shown, [[int(b["uid"]), tiger]], "the tiger's name over its Zoo")
	_eq(said.filter(func(t: String) -> bool: return t.begins_with(tr("CAME_TO_ZOO") % tiger)).size(), 1, "and said once")
	_done(g)
