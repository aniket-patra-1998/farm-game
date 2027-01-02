extends TestSuite
## The Zoo (ZooSystem, ZooKit, ZooLife): the wild animals' home: its rules, its house and wood, and how its animals
## take turns in its rooms and out before it.

const ZOO := "zoo"
const FP := Vector2i(5, 5)
const FULL := {"tiger": 3, "lion": 3, "leopard": 3, "lioness": 3, "wolf": 3, "moose": 3, "raccoon": 4, "fox": 4,
	"stag": 3, "doe": 4, "squirrel": 3}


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
	g.zoo.grown.clear()
	g.zoo.load_from(save)
	g.building_upgraded.emit(int(b["uid"]), 3)
	_eq(_barn_has(g, "tiger"), 1, "and never a second time, also after a load")
	_done(g)


func test_909_a_zoos_harvest_now_and_then_brings_an_animal_that_is_never_sold() -> void:
	var g := _zoo_farm()
	var b := _build(g)
	var kinds: Dictionary = g.zoo.of(ZOO)["comes"]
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
		var rooms := Habitat.rooms(BuildingSpec.spec(ZOO, level), FP)
		_eq(rooms.size(), 4 if level == 3 else 2, "size %d: %d rooms" % [level, rooms.size()])
	var alone := _fill(3, {"tiger": 1})
	_eq(alone.zoo().looking_out(), ["tiger"] as Array[String], "one tiger is in one room, not four")
	alone.queue_free()
	var full := _fill(3, FULL)
	_eq(full.zoo()._groups.size(), 4, "a Zoo with enough shows someone in every room")
	var places := Habitat.rooms(BuildingSpec.spec(ZOO, 3), FP)
	for group in full.zoo()._groups:
		var place: Dictionary = places[group["room"]]
		_check(not place["loft"] or full.zoo()._lies(group["id"]) or BuildingFill.height_of(group["id"]) < ZooLife.BIG,
			"%s fits a loft" % group["id"])
		for one: Dictionary in group["kin"]:
			var stand: Vector3 = (one["a"] as Animal3D).home
			_check(stand.z < (place["at"] as Vector3).z + 0.1, "%s stands inside its room" % group["id"])
	full.zoo().live_here({})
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
			for group in life._groups.duplicate():   # (all of them free to go)
				life._leave_room(group, false)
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


func test_913_the_rooms_are_calm_and_at_night_or_in_the_rain_nobody_goes_out() -> void:
	# (owner, 25 Dec: "very minimal animation like only blinking and head tilting")
	var fill := _fill(3, FULL)
	var life := fill.zoo()
	life._wait = 1000.0
	var stood := {}
	for group in life._groups:
		for one: Dictionary in group["kin"]:
			stood[one["a"]] = (one["a"] as Animal3D).position
	var looked := 0.0
	for k in 800:
		life.step(0.05, true, null)
		for a: Animal3D in stood:
			looked = maxf(looked, absf(a.behaviour.pose.look))
	for a: Animal3D in stood:
		_check(a.position.is_equal_approx(stood[a]), "%s keeps its place" % a.item_id())
	_check(looked > 0.3, "but they turn their heads")
	AnimalBehaviour.night = true
	for k in 100:
		life.step(0.05, true, null)
	_check(life.looking_out().is_empty() and life.outside().is_empty(), "at night they are all in, asleep")
	AnimalBehaviour.night = false
	AnimalBehaviour.rain = 1.0
	life._wait = 0.0
	for k in 100:
		life.step(0.05, true, null)
	_eq(life.outing(), "", "in the rain nobody goes out")
	_check(not life.looking_out().is_empty(), "but they look out at it")
	AnimalBehaviour.rain = 0.0
	fill.queue_free()


func test_914_two_or_three_of_a_kind_look_out_of_a_window_together() -> void:
	# (owner, 24 Dec: "one animal per window is too light"; 25 Dec: "2 or 3 animals of the same type")
	for level in [1, 3]:
		for seed_of in 8:
			var fill := _fill(level, FULL)
			var life := fill.zoo()
			life._rng.seed = seed_of
			life.step(0.05, false, null)
			life._settled = 0
			for group in life._groups.duplicate():
				life._leave_room(group, false)
			life._fill_rooms()
			for group in life._groups:
				var kin: Array = group["kin"]
				_check(kin.size() in [2, 3], "%d of %s together" % [kin.size(), group["id"]])
				var least := ZooLife.size_in_home(group["id"]).y * float(ZooLife.SLIM.get(group["id"], 1.0)) * 0.99
				for k in kin.size() - 1:
					var apart := absf((kin[k]["a"] as Animal3D).position.x - (kin[k + 1]["a"] as Animal3D).position.x)
					_check(apart >= least, "%s: side by side, not in each other (%.2f)" % [group["id"], apart])
			fill.queue_free()
	_check(ZooLife._kind("galaxy_tiger") == "tiger", "a Galaxy Tiger goes about as a tiger does")


func test_917_never_more_are_seen_than_live_there_and_an_unseen_zoo_rests() -> void:
	var inside := {"tiger": 2, "stag": 1, "doe": 4, "fox": 1}
	var fill := _fill(1, inside)
	var life := fill.zoo()
	for k in 4000:
		life.step(0.05, true, null)
		for id: String in inside:
			if life._shown(id) > int(inside[id]):
				_check(false, "%d of %s are seen and %d live there" % [life._shown(id), id, inside[id]])
				return
	# Out of sight it settles once, and then nothing is worked out until something changes.
	life.step(0.05, false, null)
	_check(life.outside().is_empty() and not life.looking_out().is_empty(), "out of sight, others stand in the rooms")
	for group in life._groups.duplicate():
		life._leave_room(group, false)
	life.step(0.05, false, null)
	_eq(life.looking_out(), [] as Array[String], "unseen and settled, it does nothing")
	life.live_here({"tiger": 1, "lion": 1})
	_check(not life.looking_out().is_empty(), "someone moved in: it settles again")
	fill.queue_free()


func test_918_a_zoos_odds_are_the_rolls_and_its_harvest_gives_feed() -> void:
	var g := _zoo_farm()
	_eq(g.zoo.odds(ZOO), g.rolls.odds("zoo", Balance.f("specials.zoo_chance")), "said as they are rolled, VIP and all")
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


## A home of wild animals is named in data/zoo.json, in its building's record and in `Habitat`: they agree, or a new one
## would stand empty or break when it is first drawn (review of PR 227).
func test_955_every_home_of_wild_animals_is_whole() -> void:
	var g := _zoo_farm()
	var models := FileAccess.get_file_as_string("res://data/building_models.json")
	var records: Dictionary = JSON.parse_string(models)["buildings"]
	for home: String in g.zoo.homes():
		var kind := str((records.get(home, {}) as Dictionary).get("habitat", ""))
		_check(kind in Habitat.kinds(), "%s: its record says which habitat it is ('%s')" % [home, kind])
		var words: Dictionary = g.zoo.of(home).get("words", {})
		_eq(words.keys().size(), ZooSystem.SAYS.size(), "%s says as much as the others" % home)
		for which: String in ZooSystem.SAYS:
			_check(tr(g.zoo.words(home, which)) != g.zoo.words(home, which), "%s has its words for '%s'" % [home, which])
	for id: String in records:
		if records[id] is Dictionary and (records[id] as Dictionary).has("habitat"):
			_check(id in g.zoo.homes(), "%s is a home the Zoo's rules know" % id)
	for kind: String in Habitat.kinds():
		_check(Habitat.life_of({"habitat": kind}) != null, "%s: its animals have a life" % kind)
	_check(Habitat.doorstep({}, Vector2i.ONE) == Vector3.INF, "another building has no doorstep for a z z z")
	_done(g)


## Every kind that lives in a wild home fits in one of its rooms, at every size of it: one too wide or too tall was
## never seen at a window, without a word (the bigger animals of 2 Jan; the review of 4054a5b4). The few too tall
## for every room are named in the home's `outdoors`: they come out instead.
func test_1098_every_kind_fits_in_a_room_of_its_home() -> void:
	for home: String in Game.zoo.homes():
		for level in [1, 2, 3]:
			var o := {"uid": 778, "id": home, "level": level, "t": Game.now(), "inside": {}}
			var stands := Node3D.new()
			var fill := BuildingFill.create(o, stands)
			add_child(fill)
			var life := fill.zoo()
			var places := Habitat.rooms(life._yard.spec(), life._yard.footprint())
			for id: String in Game.item_data(home)["holds"]:
				var fits := places.map(func(place: Dictionary) -> int: return life._slots(place, id))
				if ZooLife._kind(id) in Game.zoo.of(home).get("outdoors", []):
					continue
				_check(fits.max() >= 1, "%s, size %d: %s fits in a room (%s)" % [home, level, id, fits])
			fill.queue_free()
			if stands.get_parent() == null:
				stands.free()
