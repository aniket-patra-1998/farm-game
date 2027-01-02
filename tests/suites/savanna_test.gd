extends TestSuite
## The Savanna Habitat (ZooSystem, SavannaKit, SavannaLife, HourPosts): its rules, and how one kind of animal visits its
## lake at a time, by the hour, and never through its house.

const HOME := "savanna_habitat"
const FP := Vector2i(5, 5)
const DT := 1.0 / 30.0
const CELL := 0.05
const LOW := 0.09            # what lies lower than this is walked over
const BRUSHES := 6           # points of an animal that may graze a leaf: more is walking through something
const NOON := 12.0
const HOURS := {"drink": 7.0, "bath": 12.0, "pair": 17.0}
const FULL := {"meerkat": 4, "flamingo": 6, "ring_tailed_lemur": 3, "zebra": 3, "giraffe": 2, "hippo": 2, "elephant": 4}

var _bodies := {}            # animal id -> its points (_body_of)


func _home_farm() -> GameState:
	var g := _farm(true)
	g.coins = 100000000
	g.xp = g.xp_for_level(36)
	g.buy_and_place(HOME, 6, 6)
	return g


func _build(g: GameState) -> Dictionary:
	_all_materials(g, 1000)
	var b := g.object_at(g.index_of(6, 6))
	g.land.add_materials(int(b["uid"]))
	return b


func _barn_has(g: GameState, id: String) -> int:
	return g.storage.stored.filter(func(o: Dictionary) -> bool: return o["id"] == id).size() \
		+ g.social.inbox.filter(func(o: Dictionary) -> bool: return str(o["give"].get("id", "")) == id).size()


func test_942_a_savanna_habitat_grows_to_forty_and_its_elephants_become_a_family() -> void:
	var g := _home_farm()
	var b := _build(g)
	_check(not g.under_construction(b), "built")
	_eq(_barn_has(g, "elephant"), 1, "an elephant comes to a new one")
	var sizes: Array[int] = [g.capacity(b)]
	_needs_met(g, b)
	while g.land.upgrade_building(int(b["uid"])):
		sizes.append(g.capacity(b))
		_needs_met(g, b)
	_eq(sizes, [20, 30, 40] as Array[int], "20, 30, 40")
	_eq(_barn_has(g, "elephant"), 3, "a family of three by the biggest size")
	_eq(_barn_has(g, "hippo"), 2, "and two hippos")
	_eq(_barn_has(g, "walrus"), 0, "nobody of the ice")
	var save := {}
	g.zoo.save_to(save)
	g.zoo.grown.clear()
	g.zoo.load_from(save)
	g.building_upgraded.emit(int(b["uid"]), 3)
	_eq(_barn_has(g, "elephant"), 3, "never a second time, also after a load")
	_done(g)


func test_943_its_harvest_brings_one_that_is_never_sold_and_its_prices_are_soon_earned() -> void:
	var g := _home_farm()
	var b := _build(g)
	var before := _barn_has(g, "hippo") + _barn_has(g, "elephant")
	for k in 400:
		g.rolls.reset()   # (another day: at most one a day comes)
		g.specials.building_specials(b)
	var came := _barn_has(g, "hippo") + _barn_has(g, "elephant") - before
	_check(absf(came / 400.0 - Balance.f("specials.zoo_chance")) < 0.08, "about one harvest in five: %d of 400" % came)
	for which: String in ["came", "odds", "more", "all"]:
		_check(tr(g.zoo.words(HOME, which)) != g.zoo.words(HOME, which), "it says its own words (%s)" % which)
	for id: String in g.item_data(HOME)["holds"]:
		var it := g.item_data(id)
		_check(g.homes.fit({"id": HOME, "uid": 5}, id, {}) == HousingSystem.Fit.FITS, "%s may live there" % id)
		if int(it["cost"]) > 0:
			var days := float(it["cost"]) / float(it["payout"])
			_check(days > 7.0 and days < 10.0, "%s is paid back in %.1f days, as the Zoo's are" % [id, days])
	_check(g.homes.fit({"id": "zoo", "uid": 5}, "zebra", {}) != HousingSystem.Fit.FITS, "no zebra in the Zoo")
	Release.whole = false
	var out := Release.has(HOME) or Release.has("zebra") or Release.has("galaxy_elephant")
	Release.whole = true
	_check(not out, "it waits for its own release")
	_done(g)


## The fill of one of size `level` where `inside` live, at `hour`, beside its model.
func _fill(level: int, inside: Dictionary, hour := NOON) -> BuildingFill:
	Quality._level = "high"   # not-ui
	AnimalBehaviour.night = false
	AnimalBehaviour.rain = 0.0
	AnimalBehaviour.hour = hour
	var o := {"uid": 779, "id": HOME, "level": level, "t": Game.now(), "inside": inside}
	var model := AssetRegistry.instance(HOME, {"level": level})
	var fill := BuildingFill.create(o, model)
	fill.add_child(model)
	add_child(fill)
	return fill


func _life(fill: BuildingFill) -> SavannaLife:
	return fill.zoo() as SavannaLife


## All its animals free to go: nobody in the rooms, nothing playing.
func _empty_rooms(life: SavannaLife) -> void:
	life._finish(false)
	for group in life._groups.duplicate():
		life._leave_room(group, false)


## Every place the home takes up as it is drawn (its walls, roof, stones, bushes, trees), in cubes of CELL.
func _taken(fill: BuildingFill, spec: Dictionary) -> Dictionary:
	var out := {}
	var parts: Array = [[fill.get_child(fill.get_child_count() - 1), Transform3D.IDENTITY]]
	var made: Array[Node3D] = []
	for tree: Dictionary in ZooKit.trees_of(spec):
		for at: Transform3D in tree["at"]:
			made.append((tree["build"] as Callable).call())
			parts.append([made[-1], at])
	for part: Array in parts:
		for mi: MeshInstance3D in (part[0] as Node3D).find_children("*", "MeshInstance3D", true, false):
			var xf: Transform3D = (part[1] as Transform3D) * ModelKit.relative(part[0], mi)
			var f := mi.mesh.get_faces()
			for i in range(0, f.size(), 3):
				var a := xf * f[i]
				var b := xf * f[i + 1] - a
				var c := xf * f[i + 2] - a
				var n := ceili(maxf(b.length(), c.length()) / CELL) + 1
				for u in n + 1:
					for v in n + 1 - u:
						var p := a + b * u / n + c * v / n
						if p.y > LOW:
							out[Vector3i((p / CELL).floor())] = true
	for one in made:
		one.free()
	return out


## The points of `id`'s model, a few hundred of them.
func _body_of(id: String) -> PackedVector3Array:
	var out := PackedVector3Array()
	var model := AssetRegistry.instance(id)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var points: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in range(0, points.size(), 7):
			out.append(ModelKit.relative(model, mi) * points[i])
	model.free()
	return out


func test_944_every_visit_plays_to_its_end_and_nobody_walks_through_anything() -> void:
	for level in [1, 3]:
		var fill := _fill(level, FULL)
		var life := _life(fill)
		var taken := _taken(fill, BuildingSpec.spec(HOME, level))
		_check(taken.size() > 2000, "the home is measured (%d cubes)" % taken.size())
		_check(taken.has(Vector3i((Vector3(3.2, 0.6, 0.7) / CELL).floor())) or taken.size() > 5000, "its walls are in it")
		for which: String in HOURS:
			AnimalBehaviour.hour = HOURS[which]
			_empty_rooms(life)
			_check(life.start(which), "size %d: %s plays" % [level, which])
			_check(not life.start(which), "%s: the lake is taken" % which)
			var worst := [0, ""]
			var most_in := 0
			var frames := 0
			while which in life.playing() and frames < 6000:
				frames += 1
				life._wait = 1000.0
				life._step_outing(DT, null)
				var bathing := 0
				for show in life._shows:
					for one: StageActor in show["actors"]:
						if one.over:
							continue
						bathing += int(one.animal.behaviour.pose.display > 0.5 and life.off_middle(one.at) < 1.0)
						if frames % 4 != 0:
							continue
						var stands := Transform3D(Basis(Vector3.UP, one._yaw).scaled(Vector3.ONE * one.animal.drawn_size()), one.at)
						var hits := 0
						for p in _body_of_kept(one.id):
							hits += int(taken.has(Vector3i(((stands * p) / CELL).floor())))
						if hits > worst[0]:
							worst = [hits, "%s at %s" % [one.id, one.at]]
				most_in = maxi(most_in, bathing)
			_check(worst[0] <= BRUSHES, "size %d, %s: nobody walks through anything (%s)" % [level, which, worst])
			_check(frames > 240 and frames < 1500, "%s lasts a while and ends (%.0f s)" % [which, frames * DT])
			_eq(life.outside().size(), 0, "%s: all have gone in" % which)
			if which == "bath":
				_check(most_in >= 2, "they shower together, in the water (%d at once)" % most_in)
		fill.queue_free()


func _body_of_kept(id: String) -> PackedVector3Array:
	if not _bodies.has(id):
		_bodies[id] = _body_of(id)
	return _bodies[id]


func test_945_only_those_who_live_there_are_seen_and_the_hour_says_who_comes() -> void:
	for want: Array in [[1, 1], [2, 2], [3, 3], [5, 3]]:
		var fill := _fill(1, {"elephant": want[0]})
		var life := _life(fill)
		_empty_rooms(life)
		_eq(life._cast_of(life._data["shows"]["bath"]).size(), mini(want[1], life._may_be_out()), "%d elephants" % want[0])
		_eq(life.standing(), 0, "and nobody else stands about")
		fill.queue_free()
	var few := _fill(3, {"zebra": 2, "ring_tailed_lemur": 2}, HOURS["pair"])
	_check(not "zebra" in _life(few).looking_out() and _life(few).start("pair"), "two zebras come out")
	few.queue_free()
	var mixed := _fill(1, FULL)
	var life := _life(mixed)
	for which: String in HOURS:
		AnimalBehaviour.hour = HOURS[which]
		_empty_rooms(life)
		_check(life.start(), "somebody comes at %s" % HOURS[which])
		_eq(life.playing(), [which], "at %s it is %s" % [HOURS[which], which])
	AnimalBehaviour.hour = NOON
	life.live_here({"zebra": 2})
	_empty_rooms(life)
	_check(life.start() and life.playing() == ["pair"], "no elephants: the zebras come at noon instead")
	life.live_here({"zebra": 1, "galaxy_flamingo": 1, "flamingo": 1, "hippo": 1})
	_eq(life.standing(), 2, "two flamingos, whatever their coats")
	AnimalBehaviour.night = true
	AnimalBehaviour.hour = 23.0
	for k in 120:
		life.step(DT, true, null)
	_eq(life.outside().size() + life.looking_out().size(), 0, "at night all are in")
	_eq(life.standing(), 3, "but the flock, and the hippo in the water")
	life.live_here({})
	_eq(life.standing(), 0, "sold: gone")
	AnimalBehaviour.night = false
	AnimalBehaviour.hour = NOON
	mixed.queue_free()


func test_948_who_stands_in_a_room_fits_under_its_roof() -> void:
	for level in [1, 3]:
		var fill := _fill(level, FULL)
		var life := _life(fill)
		for place: Dictionary in Habitat.rooms(BuildingSpec.spec(HOME, level), FP):
			for id: String in FULL:
				if life._slots(place, id) == 0:
					continue
				var bed: Vector2 = ZooLife.BED["loft" if place["loft"]
					else ("big" if ZooLife.height_in_home(id) >= ZooLife.BIG else "small")]
				var top := ZooLife.height_in_home(id) + ZooLife._straw_high(1, 2, bed)
				_check(top <= float(place["tall"]), "size %d: %s stands %.2f high in a room of %.2f" % [level, id, top,
					place["tall"]])
		_check(life._slots(Habitat.rooms(BuildingSpec.spec(HOME, level), FP)[0], "zebra") > 0, "a zebra has room")
		fill.queue_free()


func test_946_never_more_are_seen_than_live_there_and_an_unseen_home_rests() -> void:
	var inside := {"meerkat": 3, "flamingo": 4, "zebra": 2, "elephant": 2, "ring_tailed_lemur": 1}
	var fill := _fill(3, inside)
	var life := _life(fill)
	var seen := {}
	for k in 9000:
		AnimalBehaviour.hour = 6.0 + 13.0 * k / 9000.0
		life.step(DT, true, null)
		for name: String in life.playing():
			seen[name] = true
		for id: String in inside:
			if life._shown(id) > int(inside[id]):
				_check(false, "%d of %s are seen and %d live there" % [life._shown(id), id, inside[id]])
				return
	_check(not seen.is_empty(), "the day's visits come: %s" % [seen.keys()])
	life.step(DT, false, null)
	_eq(life.outside().size(), 0, "unseen, nobody is out")
	_check(not life._posts.visible, "and nothing is drawn moving")
	fill.queue_free()


func test_947_nobody_bathes_in_a_frozen_lake() -> void:
	var fill := _fill(1, FULL)
	var life := _life(fill)
	_empty_rooms(life)
	var was: float = ShaderGlobals.value(&"water_ice", 0.0)
	ShaderGlobals.set_value(&"water_ice", 1.0)
	_eq(life._cast_of(life._data["shows"]["bath"]).size(), 0, "no bath on the ice")
	_check(life.start(), "another comes to the shore instead")
	_check(not "bath" in life.playing(), "and it is not the elephants")
	ShaderGlobals.set_value(&"water_ice", was)
	fill.queue_free()


func test_949_the_hours_visitors_leave_the_rooms_while_we_watch() -> void:
	var fill := _fill(1, {"zebra": 2, "meerkat": 3}, 15.4)
	var life := _life(fill)
	_eq(life.looking_out(), ["zebra", "zebra"] as Array[String], "before their hour the zebras stand in a room")
	life._wait = 1000.0
	life.step(DT, true, null)
	AnimalBehaviour.hour = 15.6
	life._wait = 0.0
	for k in 30:
		life.step(DT, true, null)
	_eq(life.looking_out().count("zebra"), 0, "seen all along, they leave it as their hour comes")
	_eq(life.playing(), ["pair"], "and come to the lake")
	fill.queue_free()


func test_950_a_family_showers_without_a_drop_vanishing_in_the_air() -> void:
	var fill := _fill(3, FULL)
	var life := _life(fill)
	_empty_rooms(life)
	_check(life.start("bath"), "the bath begins")
	var most := 0
	var together := 0
	for k in 1500:
		life._wait = 1000.0
		life._step_outing(DT, null)
		together = maxi(together, life.showering)
		if life._spray != null:
			life._spray.advance(DT)
			most = maxi(most, life._spray._live)
	_check(together >= 2, "%d shower at once" % together)
	_check(most > DustPuffs.CAPACITY / 3 and most <= DustPuffs.CAPACITY * 0.95, "%d drops in the air, of %d there can be"
		% [most, DustPuffs.CAPACITY])
	fill.queue_free()


func test_951_no_two_visits_share_an_hour() -> void:
	for home: String in Game.zoo.homes():
		var shows: Dictionary = Game.zoo.of(home).get("life", {}).get("shows", {})
		var timed := shows.keys().filter(func(show: String) -> bool: return shows[show].has("hours"))
		for quarter in 96:
			var on := timed.filter(func(show: String) -> bool: return HourPosts.on(shows[show], quarter / 4.0))
			_check(on.size() <= 1, "%s: %s at %.2f" % [home, on, quarter / 4.0])


## The family bathes side by side, each in the water with room round it (owner, 2 Jan: "side by side to utilise the
## space"), and no wild animal of a home's own size is larger in there than on the farm.
func test_1097_the_bathing_family_stands_side_by_side() -> void:
	var hole := ZooKit.of(BuildingSpec.spec(HOME, 3), "watering_hole")
	var wide := ZooLife.size_in_home("elephant").y
	var stood: Array[Vector3] = []   # (where, and half its width there)
	for part: Dictionary in Game.zoo.of(HOME)["life"]["shows"]["bath"]["cast"]:
		var walk: Array = (part["plan"] as Array).filter(func(one: Array) -> bool: return one[0] == "walk")[0]
		var at: Array = walk[1][-1]
		_check(SavannaKit.off_middle(hole, at[0], at[1]) < 0.9, "%s is in the water" % [at])
		stood.append(Vector3(at[0], wide * float(part.get("size", 1.0)) / 2.0, at[1]))
	_eq(stood.size(), 3, "three bathe")
	for k in range(1, stood.size()):
		var apart := Vector2(stood[k].x - stood[k - 1].x, stood[k].z - stood[k - 1].z)
		var beside := absf(apart.dot(Vector2.ONE.normalized()))   # (they face the left: along (-1, 1))
		_check(beside > stood[k].y + stood[k - 1].y, "%d stands beside the one before it, clear of it (%.2f of %.2f)"
			% [k, beside, stood[k].y + stood[k - 1].y])
	var sizes: Dictionary = DataFile.read(ScaleGuide.DATA)["animals"]
	for id: String in sizes["home_ids"]:
		_check(ScaleGuide.has_own_size(id) and ScaleGuide.home_scale(id) <= 1.0, "%s: smaller in its home" % id)
		_eq(ScaleGuide.home_scale("golden_" + id), ScaleGuide.home_scale(id) if Game.item_data("golden_" + id) else 1.0,
			"and its golden one as it")
