extends TestSuite
## The Poultry Farm's life (PoultryLife, PoultryMoments; claude/poultry-farm-merge-design-2027-01-01.md, "The farm in
## the world"): the player's own birds on rounds that go by the steps and the bridges, in by the coop's door in the
## rain, asleep on dry ground at night, their young behind them now and then; eggs in the baskets, leaves on the
## island.

const FARM := "poultry_farm"
const TICK := 0.05
const LIVING := {"chicken": 30, "red_chicken": 12, "galaxy_chicken": 1, "rooster": 1, "chick": 6, "duck": 25,
	"goose": 3, "swan": 2}

var _node: Node3D
var _fill: BuildingFill


func _farm_with(inside: Dictionary) -> void:
	_weather(0.0, false)
	_node = AssetRegistry.instance(FARM, {"level": 1})
	_fill = BuildingFill.create({"uid": 9, "id": FARM, "level": 1, "t": 0, "inside": inside}, _node)
	_fill.set_process(false)   # (its time is the test's: _live)
	_node.add_child(_fill)
	add_child(_node)


func _done_with() -> void:
	_fill.events().finish(false)
	_weather(0.0, false)
	_node.free()


func _weather(rain: float, night: bool) -> void:
	AnimalBehaviour.rain = rain
	AnimalBehaviour.night = night


## `seconds` of their life; `seen` is called with each bird on a round and where it is (on the plan's six tiles).
func _live(seconds: float, seen := Callable()) -> void:
	for k in int(seconds / TICK):
		_fill.birds().step()
		if _fill.events().running():
			_fill.events().step(TICK, true)
		for a in _fill.residents:
			a.behaviour.update(TICK)
			a.update(TICK)
		if seen.is_valid():
			for one in _fill.birds()._walks:
				var a: Animal3D = one["a"]
				seen.call(one, Vector2(a.position.x, a.position.z) / PoultryLife.K)


func test_1060_the_farm_shows_the_players_own_birds_the_rarest_first() -> void:
	var shown := PoultryLife.who_shows(LIVING, 15)
	var ids := shown.map(func(row: Array) -> String: return row[0])
	_eq(shown.size(), 15, "fifteen on a strong phone")
	for id: String in ids:
		_check(ids.count(id) <= int(LIVING[id]), "no more of %s than live there" % id)
		_check(not AnimalRig.of(Game.item_data(id)).young, "the young come out with their mothers")
	for id: String in ["galaxy_chicken", "red_chicken", "chicken", "rooster", "duck", "goose", "swan"]:
		_check(id in ids, "every kind is seen before any is seen twice: %s" % id)
	for row: Array in shown:
		var place: Dictionary = row[1]
		_eq(PoultryLife.is_water_bird(row[0]), place["who"] == PoultryLife.Who.WATER, "%s in its own half" % row[0])
		if place.has("crows"):
			_eq(row[0], "rooster", "the rooster has his lookout")
		if place.has("leads"):
			_eq(str(Game.item_data(row[0])["family"]), place["leads"], "a mother of their own kind leads the young")
		if place.has("net"):
			_check(BuildingFill.height_of(row[0]) <= PoultryLife.NET_TALL, "%s fits behind its net" % row[0])
	_eq(PoultryLife.who_shows({"duck": 2}, 15).size(), 2, "two ducks are two ducks")
	_eq(PoultryLife.who_shows({}, 15), [], "an empty farm is empty")


func test_1061_they_go_by_the_steps_and_the_bridges_and_never_meet_there() -> void:
	_farm_with(LIVING)
	var wet := {}
	var met := {}
	var went := {}
	var over := {}
	_live(420.0, func(one: Dictionary, p: Vector2) -> void:
		var a: Animal3D = one["a"]
		if one["land"] and PoultryPlan.swims(p):
			wet[a.item_id()] = p
		if one["lake"] and not PoultryPlan.swims(p):
			wet[a.item_id() + " ashore"] = p
		went[a] = maxf(went.get(a, 0.0), p.distance_to(one["from"]))
		if one["land"] and p.distance_to(Vector2(PoultryPlan.ISLE_AT.x, PoultryPlan.ISLE_AT.z)) < PoultryPlan.ISLE:
			over[a.item_id()] = true
		for other in _fill.birds()._walks:
			if other["a"] != a and a.position.distance_to((other["a"] as Animal3D).position) < 0.1:
				met["%s %s" % [a.item_id(), (other["a"] as Animal3D).item_id()]] = p)
	_eq(wet, {}, "no hen in the lake, no lake duck out of it")
	_eq(met, {}, "no two in one place")
	_eq(went.values().filter(func(far: float) -> bool: return far < 0.15).size(), 0, "every one of them walks its round")
	_check(not over.is_empty(), "a hen goes over the bridge")
	_done_with()


func test_1062_in_the_rain_the_hens_go_in_and_the_ducks_stay_out() -> void:
	_farm_with(LIVING)
	var met := {}
	var apart := func(one: Dictionary, p: Vector2) -> void:
		var a: Animal3D = one["a"]
		for other in _fill.birds()._walks:
			var b: Animal3D = other["a"]
			if b != a and one["land"] and other["land"] and not a.behaviour.indoors and not b.behaviour.indoors \
					and a.position.distance_to(b.position) < 0.1:
				met["%s %s" % [a.item_id(), b.item_id()]] = p
	_live(60.0)
	_weather(1.0, false)
	_live(150.0, apart)
	for one in _fill.birds()._walks:
		_eq((one["a"] as Animal3D).behaviour.indoors, one["land"], "%s in the rain" % (one["a"] as Animal3D).item_id())
	_weather(0.0, false)
	_live(150.0, apart)
	_eq(met, {}, "in and out by the door and the steps one after another")
	for one in _fill.birds()._walks:
		_check(not (one["a"] as Animal3D).behaviour.indoors and one["plan"] == one["ring"], "%s is back on its round"
			% (one["a"] as Animal3D).item_id())
	_done_with()


func test_1063_at_night_they_sleep_on_dry_ground_off_the_steps() -> void:
	_farm_with(LIVING)
	var wrong := {}
	for night in 9:   # (night falls at another moment of their rounds each time)
		_weather(0.0, false)
		_live(7.0)
		_weather(0.0, true)
		_live(25.0)
		for one in _fill.birds()._walks:
			var a: Animal3D = one["a"]
			var p := Vector2(a.position.x, a.position.z) / PoultryLife.K
			if a.behaviour.state != AnimalBehaviour.State.SLEEP:
				continue
			if PoultryPlan.swims(p) or _on_a_way(p):
				wrong["%s, night %d" % [a.item_id(), night]] = p
	_eq(wrong, {}, "nobody sleeps on the water, the steps or a bridge")
	_eq(_fill.birds().beds().filter(func(at: Vector3) -> bool: return at.is_finite()).size(), 2, "a \"z z z\" a house")
	_done_with()


## Whether `p` is on the coop's steps or one of the bridges.
func _on_a_way(p: Vector2) -> bool:
	if absf(p.x - PoultryPlan.STAIR.x) < PoultryPlan.STAIR.y and p.y > PoultryPlan.YARD.end.y + 0.05 \
			and p.y < PoultryPlan.YARD.end.y + PoultryPlan.STAIR_OUT:
		return true
	return PoultryPlan.ways().any(func(way: Array) -> bool:
		var a := Vector2(way[0].x, way[0].z)
		var b := Vector2(way[1].x, way[1].z)
		var near := Geometry2D.get_closest_point_to_segment(p, a, b)
		return near.distance_to(p) < 0.1 and near.distance_to(a) > 0.1 and near.distance_to(b) > 0.1)


func _off(a: Animal3D, b: Animal3D) -> float:
	return Vector2(a.position.x, a.position.z).distance_to(Vector2(b.position.x, b.position.z))


func test_1064_now_and_then_the_young_follow_a_mother_over_a_bridge() -> void:
	_farm_with(LIVING)
	for row: Array in [["chicks", "chicken"], ["parade", "duck"]]:
		var tries := 0
		while not _fill.events().start(row[0]) and tries < 120:
			_live(1.0)
			tries += 1
		_eq(_fill.events().moment(), row[0], "it begins as her round does")
		var young := _fill.events().young().duplicate()
		_check(young.size() >= 3, "three or more come out")
		_eq(str(Game.item_data((_fill.events()._mother as Animal3D).item_id())["family"]), row[1], "behind their own kind")
		var far := {}
		var behind := 0.0
		var line := 0.0
		var mother: Animal3D = _fill.events()._mother
		_check(_off(mother, young[0]) < 0.35 and is_equal_approx(young[0].perch, mother.perch), "beside her")
		for k in 240:
			_live(1.0)
			if not _fill.events().running():
				break
			behind = maxf(behind, _off(mother, young[0]))
			line = maxf(line, _off(mother, young[-1]))
			for c: Animal3D in young:
				far[c] = maxf(far.get(c, 0.0), c.position.distance_to(_node.transform * c.home))
		_check(behind < 0.55, "the first keeps close behind her (%.2f)" % behind)
		_check(line < 1.3, "and the last not far off (%.2f)" % line)
		_check(PoultryLife.is_at_start(_fill.events()._walk) if not _fill.events()._walk.is_empty() else true, "back home")
		_check(not _fill.events().running(), "and ends with it")
		_check(far.values().all(func(d: float) -> bool: return d > 1.0), "each went the whole way (%s)" % [far.values()])
	_done_with()


func test_1065_a_basket_of_eggs_for_every_round_that_waits() -> void:
	var g := _farm()
	var o := {"uid": 1, "id": FARM, "level": 1, "row": 1, "col": 1, "inside": {"chicken": 50},
		"t": g.now(), "fed": g.now()}
	for waits in 5:
		o["t"] = g.now() - waits * Game.cycle_of(o) - 1
		_eq(Objects3D.store_fill(o), mini(waits, 3), "%d rounds on" % waits)
	_done(g)
	for held in BuildingDress.FILLS:
		var node := AssetRegistry.instance(FARM, {"level": 1, "fill": held})
		var shown := 0
		for look in range(1, BuildingDress.FILLS):
			shown += int((node.find_child("%sfill_%d" % [AssetRegistry.STATE, look], true, false) as Node3D).visible)
		_eq(shown, int(held > 0), "one look of its eggs at a time")
		node.free()


## Before, the game's rule left out a tree that stands close behind another, and its leaves lay at the height of the
## lawn.
func test_1066_its_trees_all_shed_and_the_leaves_lie_on_its_island() -> void:
	_farm_with({})
	var rows: Array = _fill.crowns["wood"]
	_check(rows.size() >= 16, "its trees are known (%d)" % rows.size())
	var life := TreeLife.new()
	add_child(life)
	for row: Dictionary in rows:
		_check(not life._hidden({"crown": row["at"], "ground": row["ground"]}, [{"crown": row["at"]
			+ Vector3(0.1, 0, 0.1)}]), "one close behind another sheds too")
	life.free()
	var isle := Vector2(PoultryPlan.ISLE_AT.x, PoultryPlan.ISLE_AT.z) * PoultryLife.K
	_check(PoultryLife.leaf_lands(isle + Vector2(0.5, 0.0)) > PoultryLife.LAKE_TOP + 0.03,
		"a leaf lies on the island's grass")
	_eq(PoultryLife.leaf_lands(isle + Vector2(1.0, 0.0)), PoultryLife.LAKE_TOP, "and floats on the lake")
	_done_with()


## A walk whose time ran out in the very frame it arrived left its rest unspent, and the bird stood there for good.
func test_1067_one_that_arrives_as_its_time_runs_out_still_stops_there() -> void:
	var mind := AnimalBehaviour.new(AnimalRig.of(Game.item_data("chicken")), 3, Vector2.ONE)
	mind.planned = true
	mind.tour = [Vector2(0.3, 0.0)] as Array[Vector2]
	mind.tour_rests = [2.0] as Array[float]
	mind.tour_acts = ["look"] as Array[String]
	mind.go_on()
	mind.update(TICK)
	mind._left = 0.0
	mind._target = mind.offset
	mind.state = AnimalBehaviour.State.WALK
	mind._choose_next()
	_eq([mind.state, mind.tour_rests.size()], [AnimalBehaviour.State.LOOK, 0], "it rests where it came to")


## The review of 1 Jan: the bridges were worked out again for every bird on every frame, and the birds' places hung on
## two names in the code.
func test_1078_its_bridges_are_worked_out_once_and_its_birds_come_from_data() -> void:
	_check(is_same(PoultryPlan.ways(), PoultryPlan.ways()), "the two bridges, kept")
	_check(PoultryLife._crows("rooster") and not PoultryLife._crows("chicken"), "who crows (data/home_events.json)")
	_check(PoultryLife.is_water_bird("swan") and not PoultryLife.is_water_bird("turkey"), "who lives on the water")
