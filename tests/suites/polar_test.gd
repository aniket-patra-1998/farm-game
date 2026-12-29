extends TestSuite
## Winter Habitat (ZooSystem, PolarKit, IceKit, IceLife, StageActor): the ice animals' home: its rules, its snow and
## ice, and how its animals slide, leap and swim there.

const LODGE := "polar_lodge"
const FP := Vector2i(5, 5)
const DT := 1.0 / 30.0
const FULL := {"penguin": 8, "seal": 2, "arctic_fox": 2, "reindeer": 2, "snowy_owl": 1, "walrus": 1, "polar_bear": 1}


func _lodge_farm() -> GameState:
	var g := _farm(true)
	g.coins = 100000000
	g.xp = g.xp_for_level(30)
	g.buy_and_place(LODGE, 6, 6)
	return g


func _build(g: GameState) -> Dictionary:
	_all_materials(g, 1000)
	var b := g.object_at(g.index_of(6, 6))
	g.land.add_materials(int(b["uid"]))
	return b


func _barn_has(g: GameState, id: String) -> int:
	return g.storage.stored.filter(func(o: Dictionary) -> bool: return o["id"] == id).size() \
		+ g.social.inbox.filter(func(o: Dictionary) -> bool: return str(o["give"].get("id", "")) == id).size()


func test_934_a_polar_lodge_grows_to_forty_and_brings_its_big_ones_once() -> void:
	var g := _lodge_farm()
	var b := _build(g)
	_check(not g.under_construction(b), "built")
	_eq(_barn_has(g, "walrus"), 1, "a walrus comes to a new Lodge")
	_eq(_barn_has(g, "tiger"), 0, "and no tiger: that is the Zoo's")
	var sizes: Array[int] = [g.capacity(b)]
	_needs_met(g, b)
	while g.land.upgrade_building(int(b["uid"])):
		sizes.append(g.capacity(b))
		_needs_met(g, b)
	_eq(sizes, [20, 30, 40] as Array[int], "20, 30, 40")
	_eq(_barn_has(g, "walrus"), 2, "a second walrus by the biggest size")
	_eq(_barn_has(g, "polar_bear"), 2, "and two polar bears")
	var save := {}
	g.zoo.save_to(save)
	_eq(int(save["zoo_grown"]), 0, "the Zoo's own count is its own")
	g.zoo.grown.clear()
	g.zoo.load_from(save)
	g.building_upgraded.emit(int(b["uid"]), 3)
	_eq(_barn_has(g, "polar_bear"), 2, "never a second time, also after a load")
	_done(g)


func test_935_its_harvest_now_and_then_brings_one_that_is_never_sold_and_its_price_is_soon_earned() -> void:
	var g := _lodge_farm()
	var b := _build(g)
	var before := _barn_has(g, "walrus") + _barn_has(g, "polar_bear")
	for k in 400:
		g.rolls.reset()   # (another day: at most one a day comes)
		g.specials.building_specials(b)
	var came := _barn_has(g, "walrus") + _barn_has(g, "polar_bear") - before
	_check(absf(came / 400.0 - Balance.f("specials.zoo_chance")) < 0.08, "about one harvest in five: %d of 400" % came)
	_eq(g.zoo.odds(LODGE), g.rolls.odds("polar", Balance.f("specials.zoo_chance")), "said as it is rolled")
	for which: String in ["came", "odds", "more", "all"]:
		_check(tr(g.zoo.words(LODGE, which)) != g.zoo.words(LODGE, which), "it says its own words (%s)" % which)
	for id: String in g.item_data(LODGE)["holds"]:
		var it := g.item_data(id)
		_check(g.homes.fit({"id": LODGE, "uid": 5}, id, {}) == HousingSystem.Fit.FITS, "%s may live there" % id)
		if int(it["cost"]) > 0:
			var days := float(it["cost"]) / float(it["payout"])
			_check(days > 7.0 and days < 10.0, "%s is paid back in %.1f days, as the Zoo's are" % [id, days])
	_check(g.homes.fit({"id": "zoo", "uid": 5}, "penguin", {}) != HousingSystem.Fit.FITS, "no penguin in the Zoo")
	Release.whole = false
	var out := Release.has(LODGE) or Release.has("penguin") or Release.has("galaxy_seal")
	Release.whole = true
	_check(not out, "the Lodge waits for its own release")
	_done(g)


## The fill of a Lodge of size `level` where `inside` live, by day, beside its model.
func _fill(level: int, inside: Dictionary, quality := "high") -> BuildingFill:   # not-ui
	Quality._level = quality
	AnimalBehaviour.night = false
	AnimalBehaviour.rain = 0.0
	var o := {"uid": 778, "id": LODGE, "level": level, "t": Game.now(), "inside": inside}
	var model := AssetRegistry.instance(LODGE, {"level": level})
	var fill := BuildingFill.create(o, model)
	fill.add_child(model)
	add_child(fill)
	return fill


func test_936_every_show_on_the_ice_plays_to_its_end_in_its_own_place() -> void:
	for level in [1, 3]:
		var fill := _fill(level, FULL)
		var life := fill.zoo() as IceLife
		_eq(life._floes.size(), 2, "size %d: two floes give under their animals" % level)
		var spec := BuildingSpec.spec(LODGE, level)
		var house: Rect2 = BuildingFill.kept_clear(spec, FP)[0]
		var lake := ZooKit.of(spec, "ice_lake")
		for which: String in life._data["shows"]:
			life._finish(false)
			for group in life._groups.duplicate():   # (all of them free to go)
				life._leave_room(group, false)
			_check(life.start(which), "size %d: %s plays" % [level, which])
			_check(not life.start(which), "%s: its places are taken" % which)
			var bad := ""
			var frames := 0
			var dips := 0.0
			while which in life.playing() and frames < 6000:
				frames += 1
				life._wait = 1000.0
				life.step(DT, true, null)
				for f: Dictionary in life._floes:
					dips = maxf(dips, absf(f["y"]))
				for show in life._shows:
					for one: StageActor in show["actors"]:
						if one.over or one._k < 0:
							continue
						var p := Vector2(one.at.x, one.at.z)
						if not Rect2(0.2, 0.2, 4.6, 4.6).has_point(p):
							bad = "%s off its land at %s" % [one.id, p]
						if which != "owl" and house.has_point(p):
							bad = "%s in the house at %s" % [one.id, p]
						var off := (p - Vector2(lake["at"][0], lake["at"][1])) / Vector2(lake["rx"], lake["rz"])
						if str(one._plan[one._k][0]) == "walk" and one.at.y < 0.1 and off.length() < 0.95:
							bad = "%s walks on the water at %s" % [one.id, p]
						for tree: Array in ZooKit.of(spec, "polar_wood")["trees"]:
							if p.distance_to(Vector2(tree[0], tree[1])) < 0.1:
								bad = "%s through a pine at %s" % [one.id, p]
						if not one.at.is_finite():
							bad = "%s is nowhere" % one.id
			_eq(bad, "", "size %d, %s: nobody goes where they cannot" % [level, which])
			_check(frames > 600 and frames < 3600, "%s lasts a while and ends (%.0f s)" % [which, frames * DT])
			_check(dips < 0.12, "%s: the floes dip and do not sink (%.3f)" % [which, dips])
			_eq(life.outside().size(), 0, "%s: all have gone in" % which)
		fill.queue_free()


## Those who follow one that has gone in go on without it (owner, 27 Dec: the game stopped with "previously freed
## instance" while the penguins' parade went home): here each is freed the moment it has gone.
func test_985_a_file_goes_home_after_its_first_has_gone() -> void:
	var fill := _fill(3, FULL)
	var life := fill.zoo()
	var files := 0
	for which: String in life._data["shows"]:
		life._finish(false)
		for group in life._groups.duplicate():
			life._leave_room(group, false)
		life.start(which)
		var left := 0
		var frames := 0
		while which in life.playing() and frames < 6000:
			frames += 1
			life._wait = 1000.0
			life.step(DT, true, null)
			for show: Dictionary in life._shows:
				for one: StageActor in show["actors"]:
					if one.over and is_instance_valid(one.animal):
						one.animal.free()
						left += 1
				for one: Dictionary in show["line"]:
					if one.get("gone", false) and is_instance_valid(one["a"]):
						(one["a"] as Node).free()
						left += 1
				files += int(left == 1 and (show["line"] as Array).size() > 1)
			if left > 0:
				_check(life._out_now() >= 0 and life._shown("penguin") >= 0, "%s: who is out can still be counted" % which)
		_check(frames < 6000, "%s ends with its first ones gone" % which)
	_check(files > 0, "a file was seen going on without its first")
	fill.queue_free()


func test_937_never_more_out_than_live_there_and_none_at_night_or_unseen() -> void:
	var inside := {"penguin": 3, "seal": 1, "galaxy_penguin": 1, "arctic_fox": 1, "rainbow_seal": 1}
	var fill := _fill(3, inside)
	var life := fill.zoo() as IceLife
	var most := 0
	var seen := {}
	for k in 9000:
		life.step(DT, true, null)
		most = maxi(most, life._out_now())
		for name: String in life.playing():
			seen[name] = true
		for id: String in inside:
			var n := life._shown(id)
			if n > int(inside[id]):
				_check(false, "%d of %s are seen and %d live there" % [n, id, inside[id]])
				return
	_check(most <= ceili(7 * IceLife.OUT_SHARE), "some always stay in (%d out at most)" % most)
	_check(seen.size() >= 3, "and it is never the same: %s" % [seen.keys()])
	_check(life.looking_out().size() > 0, "someone is in the rooms")
	life.live_here({"seal": 1})
	for k in 60:
		life.step(DT, true, null)
	_check(life.outside().all(func(a: Animal3D) -> bool: return a.item_id() in ["seal", "seal_pup"]), "sold: gone")
	life.step(DT, false, null)
	_eq(life.outside().size(), 0, "unseen, nothing is out")
	life.live_here(FULL)
	for k in 90:
		life.step(DT, true, null)
	_check(not life.outside().is_empty() and life.playing().size() <= 2, "seen again: one lively show and one calm")
	AnimalBehaviour.night = true
	for k in 60:
		life.step(DT, true, null)
	_check(life.outside().is_empty() and life.looking_out().is_empty(), "at night they are all in")
	AnimalBehaviour.night = false
	fill.queue_free()
	var weak := _fill(3, FULL, "low")   # not-ui
	life = weak.zoo() as IceLife
	most = 0
	for k in 600:
		life.step(DT, true, null)
		most = maxi(most, life._out_now())
	_check(most > 0 and most < int(Quality.value("yard_most")), "on a weak phone a few (%d)" % most)
	_check(not life.playing().is_empty(), "some are out")
	var held: WeakRef = weakref(life)
	life = null
	weak.free()
	_check(held.get_ref() == null, "sold while they are out, nothing of it is left behind in memory")
	Quality._level = "high"   # not-ui


func test_938_in_its_rooms_they_stand_in_groups_of_a_kind_and_only_blink_and_look() -> void:
	# (owner, 25 Dec: "very minimal animation like only blinking and head tilting", "2 or 3 animals of the same type")
	for level in [1, 3]:
		var fill := _fill(level, FULL)
		var life := fill.zoo() as IceLife
		_eq(life._groups.size(), 4 if level == 3 else 2, "size %d: someone in every room" % level)
		var stood := {}
		var several := 0
		for group in life._groups:
			var kin: Array = group["kin"]
			several += int(kin.size() > 1)
			_check(kin.size() <= 3, "three at most")
			for one: Dictionary in kin:
				stood[one["a"]] = (one["a"] as Animal3D).transform
			for k in kin.size() - 1:
				var apart := absf((kin[k]["a"] as Animal3D).position.x - (kin[k + 1]["a"] as Animal3D).position.x)
				var least := BuildingFill.size_of(group["id"]).y * 0.99 * float(IceLife.SLIM.get(group["id"], 1.0))
				_check(apart >= least, "%s: side by side, not in each other" % group["id"])
		_check(several >= 2, "size %d: mostly two or three together (%d)" % [level, several])
		var looked := 0.0
		for k in 900:
			life.step(DT, true, null)
			for a: Animal3D in stood:
				looked = maxf(looked, absf(a.behaviour.pose.look))
		var moved := 0
		for a: Animal3D in stood:
			moved += int(not is_instance_valid(a) or not a.transform.is_equal_approx(stood[a]))
		_eq(moved, 0, "size %d: in thirty seconds none has stirred from its place" % level)
		_check(looked > 0.3, "but they turn their heads")
		fill.queue_free()


func test_939_its_snow_and_ice_lie_whatever_the_weather_and_show_the_sky_as_its_water_does() -> void:
	for level in [1, 2, 3]:
		var model := AssetRegistry.instance(LODGE, {"level": level})
		var ice := 0
		var snowy := 0
		var powder := 0
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			for k in mi.mesh.get_surface_count():
				var m := mi.get_active_material(k) as ShaderMaterial
				if m == null:
					continue
				ice += int(m == DecorMotion.ice())
				powder += int(m == SnowDrifts.lasting())
				var own: Variant = m.get_shader_parameter("snow_own")
				snowy += int(own is Vector2 and (own as Vector2).x > 0.0)
		_check(ice == 3, "size %d: the ice is one draw, and each loose floe one" % level)
		_check(snowy >= 3 and powder >= 1, "size %d: its roofs, its bridge and its ground wear snow" % level)
		_check(not Objects3D.water_in(model).is_empty(), "size %d: its lake is water, as every pond's" % level)
		_check(AssetRegistry.draws(model) <= AssetRegistry.budget_of(LODGE, "draws"), "size %d: %d draws" % [level,
			AssetRegistry.draws(model)])
		model.free()
	var told := WaterMirror._materials()
	_check(DecorMotion.ice() in told and DecorMotion.ice_foot() in told, "the ice is told of the sky the water shows")
	# A farm without a thing of the ice pays nothing for it: snow lies on its things by the weather alone.
	_check(ModelKit.coat().get_shader_parameter("snow_own") == null, "no other paint wears snow of its own")
