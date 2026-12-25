extends TestSuite
## Building wear and climbing upgrade prices (docs/WEAR.md, our own addition; owner, 19 Nov): wear gathers with
## time as rust does, costs each kind of building something of its work, stops it at the last level, and a
## repair (coins and the building's own materials, at most 40% of what it cost) takes it off.

const DAY := 86400


## A farm past its first weeks, with coins and materials to spare.
func _grown_farm() -> GameState:
	var g := _farm()
	g.born_day = g.day_number() - 60
	g.coins = 1000000
	g.xp = g.xp_for_level(30)
	for m: String in ["bricks", "nails", "boards"]:
		g.parts[m] = 500
	return g


func _place(g: GameState, id: String, row: int, col: int, extra := {}) -> Dictionary:
	var o := {"uid": g.next_uid, "id": id, "row": row, "col": col, "level": 1, "inside": {}, "t": g.now()}
	o.merge(extra, true)
	g.next_uid += 1
	g.add_object(o)
	g.objects_updated()
	return g.object_by_uid(int(o["uid"]))


## Sets building `o`'s wear to `level` (just past it), from now.
func _wear(g: GameState, o: Dictionary, level: int) -> void:
	g.wear.worn[str(o["uid"])] = {"w": level * Balance.f("wear.level_days") * DAY + 60.0, "t": g.now(),
		"p": 1.0, "out": false, "fix": 0, "span": 0}


func test_587_a_building_wears_with_time_faster_when_bigger_never_while_young() -> void:
	var g := _grown_farm()
	var coop := _place(g, "chicken_coop", 4, 4)
	var days := Balance.i("wear.level_days")
	_eq(g.wear.max_level(), 5, "five levels of wear")
	_eq(g.wear.level_of(coop), 0, "a new coop is like new")
	_skip(g, days * DAY - 60)
	_eq(g.wear.level_of(coop), 0, "not yet")
	_skip(g, 120)
	_eq(g.wear.level_of(coop), 1, "a level in %d days" % days)
	_check(g.wear.needs_repair(coop), "it wants a repair")
	_needs_met(g, coop)
	g.land.upgrade_building(int(coop["uid"]))
	_eq(g.level_of(coop), 2, "grown a size")
	_eq(g.wear.level_of(coop), 1, "growing keeps its wear")
	var grown := g.building_def("chicken_coop").grown(2)   # (one of a coop's four steps)
	_skip(g, int(days * DAY / (1.0 + Balance.f("wear.size_faster") * grown)) + 60)
	_eq(g.wear.level_of(coop), 2, "a bigger coop wears faster")
	_skip(g, 400 * DAY)
	_eq(g.wear.level_of(coop), 5, "never past the last level")
	_check(g.wear.stopped(coop), "where it stops")
	# A young farm wears nothing in its first weeks.
	var y := _farm()
	var young := _place(y, "chicken_coop", 4, 4)
	_skip(y, (Balance.i("wear.grace_days") - 1) * DAY)
	_eq(y.wear.level_of(young), 0, "a young farm's buildings don't wear")
	_skip(y, (days + 1) * DAY)
	_eq(y.wear.level_of(young), 1, "after its first weeks they do")
	# Decor never wears; the Barn (storage) does.
	_check(not g.wear.wears({"uid": 0, "id": "windmill"}), "decor never wears")
	_eq(g.building_def("barn").wear_kind(), "storage", "the Barn wears as storage")
	_eq(g.building_def("bakery").wear_kind(), "crafting", "a Bakery as crafting")
	_eq(g.building_def("garage").wear_kind(), "garage", "the Garage as a Garage")
	_eq(g.building_def("dog_house").wear_kind(), "home", "the Dog House as a home")
	_done(g)
	_done(y)


func test_588_a_worn_home_gives_less_and_a_worn_out_one_nothing() -> void:
	var g := _grown_farm()
	var cycle := int(g.item_data("chicken_coop").get("cycle_seconds", DAY))
	var coop := _place(g, "chicken_coop", 4, 4, {"inside": {"chicken": 10}})
	coop["t"] = g.now() - cycle - 10
	_check(is_equal_approx(g.wear.goods_factor(coop), 1.0), "like new: its full pay")
	_wear(g, coop, 2)
	_check(is_equal_approx(g.wear.goods_factor(coop), 1.0 - 2 * Balance.f("wear.goods_less")), "worn twice: less")
	_check(not g.collect(int(coop["uid"])).is_empty(), "a worn coop still collects")
	_wear(g, coop, 5)
	coop["t"] = g.now() - cycle - 10
	_check(g.collect(int(coop["uid"])).is_empty(), "worn out: nothing")
	_done(g)


func test_589_a_worn_crafting_building_crafts_slower_and_worn_out_starts_nothing() -> void:
	var g := _grown_farm()
	var bakery := _place(g, "bakery", 4, 4, {"slots": []})
	_check(is_equal_approx(g.wear.craft_factor(bakery), 1.0), "like new: its own time")
	_wear(g, bakery, 3)
	_check(is_equal_approx(g.wear.craft_factor(bakery), 1.0 + 3 * Balance.f("wear.craft_slower")), "worn: slower")
	_wear(g, bakery, 5)
	var rid := g.crafting.recipes_of("bakery")[0].id
	_eq(g.crafting.craft_problem(int(bakery["uid"]), rid), tr("WEAR_STOPPED"), "worn out: starts nothing")
	_done(g)


func test_590_a_worn_out_garage_keeps_no_wear_off_its_vehicles() -> void:
	var g := _grown_farm()
	g.buy_and_place("tractor", 11, 0)
	var garage := _place(g, "garage", 4, 0)
	var tractor: Dictionary = g.objects.filter(func(o: Dictionary) -> bool: return o["id"] == "tractor")[0]
	g.homes.put_in_home(int(garage["uid"]), "tractor", {"uid": int(tractor["uid"])})
	_wear(g, g.object_by_uid(int(garage["uid"])), 5)
	var start := g.wear.vehicle_gathered("tractor")
	_skip(g, DAY)
	var outside := Balance.f("wear.vehicle_pace") * Balance.f("wear.outside_pace")
	_check(is_equal_approx(g.wear.vehicle_gathered("tractor") - start, DAY * outside),
		"its tractor wears as fast as outside")
	_done(g)


func test_591_worn_storage_holds_less_throws_nothing_out_and_spoils_late() -> void:
	var g := _grown_farm()
	var barn := g.storage.barn()
	_check(not barn.is_empty(), "the farm has its Barn")
	var room := g.storage.barn_capacity()
	var feed_room := g.feeds.cap()
	_wear(g, barn, 2)
	_eq(g.storage.barn_capacity(), floori(room * (1.0 - 2 * Balance.f("wear.room_less"))), "less room")
	_check(g.feeds.cap() < feed_room, "less room for feed")
	g.feeds.stock = {"corn": 100}
	g.wear.spoil_t = g.now()
	_skip(g, DAY)
	_eq(g.wear.spoil(), 0, "below the spoiling level nothing spoils")
	_eq(int(g.feeds.stock["corn"]), 100, "and nothing is thrown out")
	_wear(g, barn, Balance.i("wear.spoil_from"))
	_skip(g, 5 * DAY)
	var lost := g.wear.spoil()
	_eq(lost, floori(100 * Balance.f("wear.spoil_share") * 5), "a little spoils a day")
	_eq(int(g.feeds.stock["corn"]), 100 - lost, "taken from the stock")
	_done(g)


func test_592_a_repair_costs_coins_and_materials_at_most_40_percent() -> void:
	var g := _grown_farm()
	var coop := _place(g, "chicken_coop", 4, 4)
	_needs_met(g, coop)
	g.land.upgrade_building(int(coop["uid"]))
	var price := int(g.item_data("chicken_coop")["cost"])
	var size_parts: Dictionary = g.building_def("chicken_coop").size_materials(2)
	_wear(g, coop, 5)
	var cost := g.wear.repair_cost(int(coop["uid"]))
	_check(int(cost["coins"]) <= ceili(g.wear.farm_price(price) * 0.4) + ceili(g.land.expansion_coins(coop) * 0.4)
		and int(cost["coins"]) > 0, "coins: %d" % int(cost["coins"]))
	g.wear.daily_earned = 100000.0
	_eq(g.wear.farm_price(price), roundi(100000.0 * Balance.f("wear.income_days")),
		"a farm earning more than a coop costs works its repairs from its earnings")
	g.wear.daily_earned = 0.0
	_check(g.wear.farm_price(1000000) == 1000000, "a dear building keeps its own price")
	for m: String in size_parts:
		_check(int(cost["materials"].get(m, 0)) <= ceili(int(size_parts[m]) * 0.4) and cost["materials"].has(m),
			"its own materials, a share: %s" % m)
	var coins := g.coins
	var bricks := int(g.parts["bricks"])
	_check(g.wear.repair(int(coop["uid"])), "the repair starts")
	_eq(coins - g.coins, int(cost["coins"]), "coins paid")
	_eq(bricks - int(g.parts["bricks"]), int(cost["materials"].get("bricks", 0)), "materials paid")
	_check(g.wear.repairing(int(coop["uid"])), "under repair")
	_skip(g, int(cost["seconds"]) + 1)
	_eq(g.wear.level_of(coop), 0, "like new")
	_check(not g.wear.needs_repair(coop), "nothing more to repair")
	_done(g)


func test_608_a_repair_takes_its_time_and_the_building_works_as_worn_as_it_is() -> void:
	# Owner, 20 Nov: a building sent for repair seemed repaired at once. It takes its time (10 minutes to 4 hours),
	# works as worn as it is meanwhile (worn out: not at all), and says when it is done.
	var g := _grown_farm()
	var coop := _place(g, "chicken_coop", 4, 4)
	var uid := int(coop["uid"])
	_wear(g, coop, 2)
	var said: Array[String] = []
	g.message.connect(func(words: String) -> void: said.append(words))
	var cost := g.wear.repair_cost(uid)
	_check(int(cost["seconds"]) >= 600, "a repair takes ten minutes at least: %d s" % int(cost["seconds"]))
	_check(g.wear.repair(uid), "the repair starts")
	_eq(g.wear.level_of(coop), 2, "it is as worn as it was")
	_check(absf(g.wear.goods_factor(coop) - (1.0 - 2 * Balance.f("wear.goods_less"))) < 0.001, "and gives as it did")
	_check(g.wear.repairing(uid) and not g.wear.needs_repair(coop), "in for its repair: it wants no other")
	_check(g.wear.repair_share(uid) < 0.01, "just begun")
	_skip(g, int(cost["seconds"]) / 2)
	_check(absf(g.wear.repair_share(uid) - 0.5) < 0.02, "half way after half its time")
	_eq(g.wear.finish_repairs(), [] as Array[String], "not done yet")
	_eq(g.wear.level_of(coop), 2, "still as worn")
	# Saved and loaded half way, it is still half way.
	var kept := {}
	g.wear.save_to(kept)
	g.wear.load_from(kept)
	_check(absf(g.wear.repair_share(uid) - 0.5) < 0.02, "a repair's progress is saved")
	_skip(g, int(cost["seconds"]) / 2 + 1)
	said.clear()
	_eq(g.wear.finish_repairs(), [str(uid)] as Array[String], "done when its time is up")
	_eq(g.wear.level_of(coop), 0, "like new")
	_eq(said, [tr("WEAR_REPAIR_DONE") % g.name_of("chicken_coop")] as Array[String], "and says so, once")
	_eq(g.wear.finish_repairs(), [] as Array[String], "only once")
	_check(not g.wear.repairing(uid) and g.wear.repair_share(uid) == 0.0, "no repair now")
	# Worn out, it does not work, and a repair does not start it again until it is done.
	_wear(g, coop, g.wear.max_level())
	_check(g.wear.stopped(coop), "worn out: stopped")
	_check(g.wear.repair(uid), "its repair starts")
	_check(g.wear.stopped(coop) and g.wear.goods_factor(coop) == 0.0, "still stopped while it is repaired")
	_skip(g, int(g.wear.repair_left(uid)) + 1)
	g.wear.finish_repairs()
	_check(not g.wear.stopped(coop) and g.wear.goods_factor(coop) == 1.0, "and back at work when it is done")
	_done(g)


func test_609_the_repair_offer_is_laid_out_and_a_building_in_repair_says_how_long() -> void:
	# Owner, 20 Nov: the wear, the coins, the materials and the time were one long line.
	Game.reset_game()
	Game.born_day = Game.day_number() - 60
	Game.coins = 1000000
	Game.xp = Game.xp_for_level(30)
	for m: String in ["bricks", "nails", "boards"]:
		Game.parts[m] = 500
	var coop := _place(Game, "chicken_coop", 4, 4)
	var uid := int(coop["uid"])
	_needs_met(Game, Game.object_by_uid(uid))
	Game.land.upgrade_building(uid)   # (a grown building's repair needs its sizes' materials too)
	_wear(Game, coop, 3)
	var cost := Game.wear.repair_cost(uid)
	var hud := FarmHud.new()
	add_child(hud)
	await get_tree().process_frame
	var bubble := hud.bubble
	bubble.to_screen = func(p: Vector2) -> Vector2: return p
	bubble.show_repair(Vector2(300, 300), WearSystem.key_of(uid))
	_eq(bubble._line.text, UiTheme.tidy(tr("WEAR_LEVEL") % [3, Game.wear.max_level()]), "its line: how worn it is, only")
	_check(not (cost["materials"] as Dictionary).is_empty(), "this repair needs materials")
	var tiles := 1 + (cost["materials"] as Dictionary).size()
	_eq(bubble._costs.get_child_count(), tiles, "a tile for the coins and each material")
	_check(bubble._costs.visible and bubble._takes.visible, "shown under the line")
	_eq(bubble._takes.text, UiTheme.tidy(tr("WEAR_REPAIR_TAKES") % FarmGrid.format_duration(int(cost["seconds"]))),
		"the time on a line of its own")
	_check(bubble._act.visible, "and the Repair button")
	# A material the farm is short of wears the red count.
	var part := str((cost["materials"] as Dictionary).keys()[0])
	Game.parts[part] = 0
	bubble.show_repair(Vector2(300, 300), WearSystem.key_of(uid))
	_eq(bubble._costs.get_child_count(), tiles, "shown again, the tiles are made again")
	var counts := bubble._costs.get_child(1).find_children("*", "Label", true, false)
	_check((counts[0] as Label).text.begins_with("0/") and (counts[0] as Label).has_theme_stylebox_override("normal"),
		"short: 0 of what it needs, marked")
	Game.parts[part] = 500
	# In for its repair, the bubble says how long is left and offers nothing more.
	_check(Game.wear.repair(uid), "the repair starts")
	var left_before := Game.wear.repair_left(uid)
	bubble.show_repair(Vector2(300, 300), WearSystem.key_of(uid))
	var said := [left_before, Game.wear.repair_left(uid)].map(func(left: int) -> String:   # (a second may tick between)
		return UiTheme.tidy(tr("WEAR_REPAIR_LEFT") % FarmGrid.format_duration(left)))
	_check(said.has(bubble._line.text), "being repaired: how long is left (%s)" % bubble._line.text)
	_check(not bubble._act.visible and not bubble._costs.visible and not bubble._takes.visible, "and no offer")
	# Its sign stays over it, and is told how far the repair is (the gear turns, the pips fill).
	var marks := RustMarks.new()
	add_child(marks)
	marks.show_at([Vector3.ZERO] as Array[Vector3], [WearSystem.key_of(uid)] as Array[String], [0.6] as Array[float],
		[0.25] as Array[float])
	_eq(marks.mends(), [0.25] as Array[float], "the sign knows how far the repair is")
	marks.show_at([Vector3.ZERO] as Array[Vector3], ["tractor"] as Array[String], [0.6] as Array[float])
	_eq(marks.mends(), [] as Array[float], "a sign with no repair says none")
	marks.queue_free()
	hud.queue_free()
	Game.reset_game()


func test_593_upgrades_get_dearer_with_size_and_with_every_upgrade_owned() -> void:
	var g := _grown_farm()
	var coop := _place(g, "chicken_coop", 4, 4)
	var first := g.land.expansion_coins(coop)
	_check(first > 0, "a size up costs coins: %d" % first)
	var bricks := int(g.building_def("chicken_coop").size_materials(2).get("bricks", 0))
	_eq(int(g.land.expansion_needs(coop).get("bricks", 0)), bricks, "a farm with no upgrades: the catalog's")
	var pen := _place(g, "sheep_pen", 8, 4)
	_needs_met(g, pen)
	g.land.upgrade_building(int(pen["uid"]))
	_eq(g.land.upgrades_owned(), 0.5, "half an upgrade owned: the pen is halfway to its biggest")
	_check(g.land.expansion_coins(coop) > first, "the next upgrade costs more")
	_check(int(g.land.expansion_needs(coop).get("bricks", 0)) >= bricks, "never fewer materials")
	var coins := g.coins
	_needs_met(g, coop)
	_check(g.land.upgrade_building(int(coop["uid"])), "it grows")
	_check(coins - g.coins > first, "and its coins were paid")
	_done(g)


func test_594_wear_is_saved() -> void:
	var g := _grown_farm()
	var coop := _place(g, "chicken_coop", 4, 4)
	_wear(g, coop, 3)
	var data := {}
	g.wear.save_to(data)
	g.wear.worn = {}
	g.wear.load_from(JSON.parse_string(JSON.stringify(data)))
	_eq(g.wear.level_of(coop), 3, "wear survives a save")
	_done(g)


func test_794_a_building_finished_or_placed_starts_wearing() -> void:
	var g := _grown_farm()
	g.coins = 10000000
	g.xp = g.xp_for_level(30)
	_check(g.buy_and_place("horse_stable", 8, 8), "a stable frame")
	var st := g.object_at(g.index_of(8, 8))
	var uid := int(st["uid"])
	for m in GameState.part_ids:
		g.parts[m] = 50
	g.land.add_materials(uid)
	_skip(g, 7 * 86400)
	g.builds.finish_due()
	_check(not g.under_construction(st), "built")
	_check(g.wear.worn.has(str(uid)), "a building finished from its frame is on wear's clock (it never was: #70, 4 Dec)")
	var spot := g.free_spot_for("chicken_coop")
	_check(g.buy_and_place("chicken_coop", spot.x, spot.y), "a coop bought")
	var coop := g.object_at(g.index_of(spot.x, spot.y))
	_skip(g, 7 * 86400)
	g.builds.finish_due()
	_check(g.wear.worn.has(str(coop["uid"])), "and so is one bought and placed")
	_skip(g, 40 * 86400)
	_check(g.wear.level_of(st) >= 2, "the stable wears (%d)" % g.wear.level_of(st))
	_check(g.wear.level_of(coop) >= 2, "the coop wears (%d)" % g.wear.level_of(coop))
	_done(g)


## Owner's pick B, 22 Dec: Repair all. One price for everything worn; short of it, the most worn it can pay for first.
func test_857_everything_worn_is_repaired_at_once_the_most_worn_first() -> void:
	var g := _grown_farm()
	var coop := _place(g, "chicken_coop", 4, 4)
	var pen := _place(g, "pig_pen", 4, 12)
	var stable := _place(g, "horse_stable", 12, 4)
	_check(g.buy_and_place("tractor", 11, 0), "a tractor outside")
	_wear(g, coop, 1)
	_wear(g, pen, 3)
	_wear(g, stable, 0)
	g.wear.worn[WearSystem.VEHICLE + "tractor"] = {"w": 60.0 * DAY, "t": g.now(), "p": 1.0, "out": false, "fix": 0,
		"span": 0}
	var keys := g.wear.to_repair()
	_check(not keys.has(str(stable["uid"])), "one like new is not in it")
	_check(keys.find(str(pen["uid"])) < keys.find(str(coop["uid"])), "the most worn first (%s)" % [keys])
	var plan := g.wear.repair_plan()
	var pen_cost := g.wear.repair_cost(int(pen["uid"]))
	var sum := int(pen_cost["coins"]) + int(g.wear.repair_cost(int(coop["uid"]))["coins"])
	_check(keys.has(WearSystem.VEHICLE + "tractor"), "vehicles too")
	sum += int(g.wear.vehicle_repair_cost("tractor")["coins"])
	_eq(int(plan["coins"]), sum, "one price for them all")
	_eq((plan["can"] as Array).size(), keys.size(), "all of them can be paid")
	# Coins for the first in the list and nothing more.
	var first := keys[0]
	var first_cost := int(g.wear._cost_of(first)["coins"])
	g.coins = int(g.wear._cost_of(first)["coins"])
	_eq(g.wear.repair_plan()["can"], [first] as Array[String], "short: the most worn it can pay for")
	_eq(g.wear.repair_all(), 1, "one started")
	_eq(g.coins, 0, "and paid")
	_check(not g.wear.to_repair().has(first), "it is in for repair")
	_eq(g.wear.repair_all(), 0, "nothing more without coins")
	g.coins = 1000000
	_eq(g.wear.repair_all(), keys.size() - 1, "the rest")
	_eq(1000000 - g.coins, sum - first_cost, "each paid once")
	_check(g.wear.to_repair().is_empty(), "nothing left to repair")
	_skip(g, int(plan["seconds"]) + 1)
	g.wear.finish_repairs()
	_eq(g.wear.level_of(pen), 0, "and they come out like new")
	_done(g)


## Every size's price, not only that it rises (25 Dec: the growth from size to size could be turned round unnoticed).
func test_930_each_size_costs_its_step_more_than_the_one_before() -> void:
	var g := _grown_farm()
	for id: String in ["chicken_coop", "sheep_pen", "horse_stable"]:
		var b := _place(g, id, 4, 4)
		var at := g.wear.farm_price(int(g.item_data(id)["cost"])) * Balance.f("upgrade.size_coins")
		for size in range(1, g.max_level(id)):
			b["level"] = size
			_check(not g.land.expansion_needs(b).is_empty(), "%s size %d can grow" % [id, size])
			_eq(g.land.expansion_coins(b), roundi(at * g.land.price_climb()), "%s, from size %d" % [id, size])
			at *= Balance.f("upgrade.step_growth")
		b["level"] = g.max_level(id)
		_eq(g.land.expansion_coins(b), 0, "%s at full size costs nothing more" % id)
		g.remove_object(b)
	_done(g)
