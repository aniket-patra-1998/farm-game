extends TestSuite
## The rules every building answers to (Game.buildings): buying, limits, growing, selling, and buying
## missing materials with gems. Each refusal comes with its reason and a message.


func test_108_buying_a_building_says_yes_or_why_not() -> void:
	var g := _farm()
	g.coins = 1000000
	g.gems = 1000
	g.xp = g.xp_for_level(50)
	_clear(g)
	# Too early: its level.
	var low := _farm()
	_eq(low.buildings.can_buy("horse_stable").why, BuildingSystem.Why.LEVEL, "a level 1 farmer can't buy a Stable")
	_check(low.buildings.can_buy("horse_stable").text != "", "and is told why")
	# Too poor: coins.
	var poor := _farm()
	poor.xp = poor.xp_for_level(50)
	poor.coins = 10
	_eq(poor.buildings.can_buy("chicken_coop").why, BuildingSystem.Why.COINS, "not enough coins says so")
	# Two of a building per farm for now: a third is refused, with the limit on the button.
	_check(g.buildings.can_buy("chicken_coop").ok(), "the first Coop can be bought")
	_check(g.buy_and_place("chicken_coop", 0, 0), "and placed")
	_check(g.buy_and_place("chicken_coop", 0, 6), "a second too")
	var again := g.buildings.can_buy("chicken_coop")
	_eq(again.why, BuildingSystem.Why.LIMIT, "a third Coop is over the limit")
	_check(again.short.contains("2"), "the button says the limit (%s)" % again.short)
	var coins_before := g.coins
	_check(not g.buy_and_place("chicken_coop", 0, 12), "buying one anyway is refused")
	_eq(g.coins, coins_before, "and costs nothing")
	for k in 2:
		_check(g.buy_and_place("cow_shed", 4 + 4 * int(k / 3.0), 4 * (k % 3)), "Dairy Farm %d of 2" % (k + 1))
	_eq(g.buildings.owned("cow_shed"), 2, "two Dairy Farms")
	_eq(g.buildings.can_buy("cow_shed").why, BuildingSystem.Why.LIMIT, "a third is over the limit")
	# Other kinds have their own limits: one of each vehicle (on the farm or in a Garage), 99 living things.
	_eq(g.buildings.limit_of("tractor"), 1, "one of each vehicle")
	_eq(g.buildings.limit_of("hedge"), 999, "decorations")
	_eq(g.buildings.limit_of("chicken"), 99, "animals")
	_eq(g.buildings.limit_of("apple_tree"), 99, "trees")
	# Crafting buildings share a limit of three.
	for id in ["bakery", "winery", "spa"]:
		g.objects.append({"uid": g.next_uid, "id": id, "row": 20, "col": 0, "t": 0, "level": 1, "slots": []})
		g.next_uid += 1
	_eq(g.buildings.group_owned("crafting"), 3, "three crafting buildings")
	_check(not g.buildings.can_buy("bakery").ok(), "and no more")
	_done(low)
	_done(poor)
	_done(g)


func test_109_growing_a_building_and_buying_materials_with_gems() -> void:
	var g := _farm()
	g.xp = g.xp_for_level(50)
	g.coins = 1000000
	_clear(g)
	_check(g.buy_and_place("horse_stable", 0, 0), "a Stable frame is placed")
	var st: Dictionary = g.objects.back()
	_eq(g.buildings.can_expand(st).why, BuildingSystem.Why.FRAME, "a frame can't grow before it's built")
	# Finish it with materials bought with gems: exactly what's missing, a gem each.
	var need := g.land.construction_needs(st)
	var missing := 0
	for m in need:
		missing += int(need[m])
	g.gems = missing - 1
	_check(not g.buildings.buy_missing(need), "one gem short buys nothing")
	g.gems = missing
	_eq(g.buildings.gems_for(need), missing * Balance.i("buildings.material_gems"), "a gem a material")
	_check(g.buildings.buy_missing(need), "the missing materials are bought")
	_eq(g.gems, 0, "for exactly their price")
	_check(g.buildings.missing(need).is_empty(), "now nothing is missing")
	g.land.add_materials(int(st["uid"]))
	_check(not g.under_construction(st), "and the Stable is finished")
	# The next size: materials short, then bought, then grown; and at the biggest, no more.
	_needs_met(g, st)
	var short := g.buildings.can_expand(st)
	_eq(short.why, BuildingSystem.Why.MATERIALS, "growing needs its materials")
	_check(short.text != "", "and says which")
	while g.level_of(st) < g.max_level("horse_stable"):
		_needs_met(g, st)   # (each of FarmVille's four steps asks a little more)
		g.gems = 1000
		_check(g.buildings.buy_missing(g.land.expansion_needs(st)), "materials for size %d" % (g.level_of(st) + 1))
		_check(g.land.upgrade_building(int(st["uid"])), "grown to size %d" % (g.level_of(st) + 1))
	_eq(g.capacity(st), 40, "the biggest Stable holds 40")
	_eq(g.buildings.can_expand(st).why, BuildingSystem.Why.BIGGEST, "and grows no more")
	# FarmVille's Stable took 50 materials a size.
	var size_cost := 0
	var per_size := g.building_def("horse_stable").size_materials(2)
	for m in per_size:
		size_cost += int(per_size[m])
	_eq(size_cost, 50, "a Stable size takes 50 materials")
	_done(g)


func test_110_what_can_be_sold() -> void:
	var g := _farm()
	var barn := g.storage.barn()
	_eq(g.buildings.can_sell(barn).why, BuildingSystem.Why.KEPT, "the Barn stays")
	_check(not g.can_sell(barn), "so it can't be sold")
	g.xp = g.xp_for_level(50)
	g.coins = 100000
	g.farm_size = GameState.MAX_SIZE
	g.buy_and_place("chicken_coop", 14, 14)
	_check(g.can_sell(g.objects.back()), "a Coop can be sold")
	_done(g)


func test_785_a_sale_worth_keeping_asks_are_you_sure() -> void:
	var g := _farm()
	_clear(g)
	g.xp = g.xp_for_level(50)
	g.coins = 10000000
	_check(g.buy_and_place("white_hay_bale", 0, 0), "a hay bale")
	_check(not g.buildings.sell_asks(g.objects.back()), "a plain thing sells the quick way")
	var gem_one := ""
	for d: ItemDef in g.catalog.of_kind("animal"):
		if d.gem_cost() > 0 and d.in_market():
			gem_one = d.id
			break
	_check(gem_one != "" and g.place_somewhere(gem_one), "an animal bought with gems")
	_check(g.buildings.sell_asks(g.objects.back()), "asks")
	var cheap := ""
	for d: ItemDef in g.catalog.of_kind("building"):
		if d.gem_cost() <= 0 and d.in_market() and not (d as PlaceableDef).built_in_place() \
				and (d as PlaceableDef).coin_cost() < Balance.i("market.sell_ask_coins"):
			cheap = d.id
			break
	if cheap != "":
		_check(g.buy_and_place(cheap, 10, 10), "a cheap building")
		var b: Dictionary = g.objects.back()
		_check(not g.buildings.sell_asks(b), "plain, it sells the quick way")
		b["level"] = 2
		_check(g.buildings.sell_asks(b), "upgraded, it asks")
	var dear := ""
	for d: ItemDef in g.catalog.of_kind("decor"):
		if d.gem_cost() <= 0 and (d as PlaceableDef).coin_cost() >= Balance.i("market.sell_ask_coins") \
				and d.in_market():
			dear = d.id
			break
	_check(dear != "" and g.place_somewhere(dear), "a dear decoration")
	_check(g.buildings.sell_asks(g.objects.back()), "its price asks")
	_check(not g.buildings.sell_asks(g.storage.barn()), "what can't be sold has no box")
	_done(g)


## A big, empty farm (no starter buildings or plots in the way).
func _clear(g: GameState) -> void:
	g.farm_size = GameState.MAX_SIZE
	g.objects.clear()
	for i in g.plots.size():
		g.plots[i] = {"state": "grass"}
	g.rebuild_occupancy()


func test_125_objects_join_and_leave_the_farm_only_through_game() -> void:
	var offenders: Array[String] = []
	for dir in ["res://scripts", "res://autoload"]:
		for path in _gd_files(dir):
			if path.ends_with("autoload/game.gd"):
				continue
			var text := FileAccess.get_file_as_string(path)
			for needle in ["objects.append(", "objects.erase(", "objects = "]:
				if text.contains("game." + needle) or text.contains("g." + needle):
					offenders.append("%s (%s)" % [path, needle])
	_eq(offenders, [] as Array[String], "add_object, remove_object or set_objects instead")


func _gd_files(dir: String) -> Array[String]:
	var out: Array[String] = []
	for name in DirAccess.get_files_at(dir):
		if name.ends_with(".gd"):
			out.append(dir.path_join(name))
	for sub in DirAccess.get_directories_at(dir):
		out.append_array(_gd_files(dir.path_join(sub)))
	return out


func test_139_a_vehicle_is_on_the_farm_or_in_the_garage_never_both() -> void:
	var g := _farm()
	g.coins = 10000000
	g.xp = g.xp_for_level(60)
	g.farm_size = 24
	_clear(g)
	_check(g.buy_and_place("garage", 8, 8), "a Garage")
	var garage := g.object_at(g.index_of(8, 8))
	_all_materials(g, 100)
	if g.under_construction(garage):
		g.land.add_materials(int(garage["uid"]))
	_check(g.buy_and_place("tractor", 2, 2), "a tractor standing on the farm")
	_eq(g.buildings.owned("tractor"), 1, "is the one tractor")
	_check(not g.homes.put_in_home(int(garage["uid"]), "tractor", {"buy": true}),
		"a second can't be bought into the Garage")
	_eq(g.buildings.can_buy("tractor").why, BuildingSystem.Why.LIMIT, "and the Market says it is at its limit")
	# Parking the one on the farm moves it: still one.
	var loose := g.object_at(g.index_of(2, 2))
	_check(g.homes.put_in_home(int(garage["uid"]), "tractor", {"uid": int(loose["uid"])}), "parked in the Garage")
	_eq(g.buildings.owned("tractor"), 1, "still one tractor")
	# An old save with both: one is kept, and its price comes back.
	g.add_object({"uid": g.next_uid, "id": "tractor", "row": 2, "col": 2, "t": 0})
	g.next_uid += 1
	_eq(g.buildings.owned("tractor"), 2, "an old save held two")
	var coins := g.coins
	_eq(g.buildings.trim_extra_vehicles(), 1, "one is taken away")
	_eq(g.buildings.owned("tractor"), 1, "leaving one")
	_check(int((garage["inside"] as Dictionary).get("tractor", 0)) == 1, "the one in the Garage is the one kept")
	_check(g.coins > coins, "the price is given back")


func test_140_every_kind_has_its_limit_and_it_counts_what_is_inside_and_put_away() -> void:
	var g := _farm()
	g.coins = 100000000
	g.xp = g.xp_for_level(60)
	g.farm_size = 24
	_clear(g)
	# Animals: 99. Some standing on the farm, some inside a home, some in the Barn all count.
	_check(g.buy_and_place("chicken_coop", 0, 0), "a Coop")
	var coop := g.object_at(g.index_of(0, 0))
	g.objects.append({"uid": g.next_uid, "id": "chicken", "row": 10, "col": 10, "t": 0})
	g.next_uid += 1
	(coop.get_or_add("inside", {}) as Dictionary)["chicken"] = 40
	for k in 58:
		g.storage.stored.append({"uid": 8000 + k, "id": "chicken", "t": 0})
	_eq(g.buildings.owned("chicken"), 99, "1 standing + 40 inside + 58 put away")
	_eq(g.buildings.can_buy("chicken").why, BuildingSystem.Why.LIMIT, "the 100th chicken is refused")
	_check(g.buildings.can_buy("chicken").short.contains("99"), "with the limit shown")
	_check(not g.place_somewhere("chicken"), "and a gift or drop can't add one either")
	g.storage.stored.pop_back()
	_check(g.buildings.can_buy("chicken").ok(), "one fewer and it can be bought again")
	# Trees and blooms are living things too.
	_eq(g.buildings.limit_of("apple_tree"), 99, "trees")
	# Decorations: 999.
	_eq(g.buildings.limit_of("hedge"), 999, "decorations")
	for k in 998:
		g.objects.append({"uid": g.next_uid, "id": "hedge", "row": 0, "col": 0, "t": 0})
		g.next_uid += 1
	_check(g.buildings.can_buy("hedge").ok(), "the 999th hedge can be bought")
	g.objects.append({"uid": g.next_uid, "id": "hedge", "row": 0, "col": 0, "t": 0})
	g.next_uid += 1
	_eq(g.buildings.can_buy("hedge").why, BuildingSystem.Why.LIMIT, "the 1000th is refused")
	# A vehicle put away in the Barn is still the one vehicle.
	g.storage.stored.append({"uid": 8500, "id": "tractor", "t": 0})
	_eq(g.buildings.can_buy("tractor").why, BuildingSystem.Why.LIMIT, "a stored tractor means no second one")
	# Buildings: two, and frames count.
	_check(g.buy_and_place("cow_shed", 4, 0), "a first Dairy Farm")
	_check(g.buy_and_place("cow_shed", 4, 6), "a second")
	_eq(g.buildings.can_buy("cow_shed").why, BuildingSystem.Why.LIMIT, "a third is refused")
	_check(not g.buy_and_place("cow_shed", 4, 12), "and not placed")


## Placing, moving in, storing and finishing answer through Game.buildings too: yes, or no with its reason
## and a message, one test per reason.
func test_319_place_move_in_store_and_finish_say_yes_or_why_not() -> void:
	var g := _farm()
	g.coins = 10000000
	g.gems = 1000
	g.xp = g.xp_for_level(60)
	_clear(g)
	# Placing.
	_check(g.buildings.can_place("chicken_coop", 2, 2).ok(), "an empty grassy spot takes a Coop")
	_eq(g.buildings.can_place("chicken_coop", -1, 0).why, BuildingSystem.Why.OFF_FARM, "off the edge")
	_eq(g.buildings.can_place("chicken_coop", g.farm_size - 1, 0).why, BuildingSystem.Why.OFF_FARM,
		"hanging past the edge")
	_check(g.buy_and_place("chicken_coop", 2, 2), "a Coop goes down")
	var taken := g.buildings.can_place("cow_shed", 2, 2)
	_eq(taken.why, BuildingSystem.Why.TAKEN, "a spot with something on it")
	_check(taken.text.contains(str(g.item_data("chicken_coop")["name"])), "names what is there: %s" % taken.text)
	g.plots[g.index_of(16, 2)] = {"state": "planted", "crop": "strawberries", "planted_at": g.now()}
	_eq(g.buildings.can_place("hay_bale", 16, 2).why, BuildingSystem.Why.PLANTED, "on crops")
	_eq(g.buildings.can_place("apple_tree", 2, 2 + g.footprint("chicken_coop").x).why, BuildingSystem.Why.CROWDED,
		"a tree hard against a building")
	_check(g.buildings.can_place("apple_tree", 2, 2 + g.footprint("chicken_coop").x, -1, false).ok(),
		"not strict (laying a saved farm back down) lets it be")
	_check(g.can_place("chicken_coop", 14, 2) == g.buildings.can_place("chicken_coop", 14, 2).ok(),
		"Game.can_place asks the same rule")
	# Moving in.
	var coop := g.object_at(g.index_of(2, 2))
	_check(g.buildings.can_move_in(coop, "chicken").ok(), "a chicken can move into the Coop")
	var wrong := g.buildings.can_move_in(coop, "cow")
	_eq(wrong.why, BuildingSystem.Why.WRONG_KIND, "a cow can't")
	_check(wrong.text != "", "and is told why")
	coop["inside"] = {"chicken": g.capacity(coop)}
	_eq(g.buildings.can_move_in(coop, "chicken").why, BuildingSystem.Why.FULL, "a full Coop")
	_check(g.buy_and_place("pig_pen", 10, 10), "a Pig Pen frame goes down")
	var pen := g.object_at(g.index_of(10, 10))
	_eq(g.buildings.can_move_in(pen, "pig").why, BuildingSystem.Why.NOT_BUILT, "a frame takes no one")
	# Finishing.
	_eq(g.buildings.can_finish(coop).why, BuildingSystem.Why.NOT_A_FRAME, "a finished building is no frame")
	var short := g.buildings.can_finish(pen)
	_eq(short.why, BuildingSystem.Why.MATERIALS, "a frame without its materials")
	_check(short.text != "", "says what is still needed: %s" % short.text)
	for m in g.land.construction_needs(pen):
		g.parts[m] = int(g.land.construction_needs(pen)[m])
	_check(g.buildings.can_finish(pen).ok(), "with every material in hand it can be finished")
	# Storing.
	_check(g.buy_and_place("hay_bale", 18, 18), "a hay bale")
	var bale := g.object_at(g.index_of(18, 18))
	_eq(g.buildings.can_store(coop).why, BuildingSystem.Why.CANT_STORE, "a building can't go in the Barn")
	g.add_object({"uid": g.next_uid, "id": "barn", "row": 14, "col": 14, "t": g.now(), "broken": true,
		"level": 1, "inside": {}})
	g.next_uid += 1
	var barn := g.storage.barn()
	_check(not barn.is_empty(), "the starter Barn, broken")
	_eq(g.buildings.can_store(bale).why, BuildingSystem.Why.BARN_BROKEN, "a broken Barn stores nothing")
	barn.erase("broken")
	_check(g.buildings.can_store(bale).ok(), "a repaired Barn takes the bale")
	for k in g.storage.barn_capacity():
		g.storage.stored.append({"id": "hay_bale", "uid": 90000 + k})
	_check(g.buildings.can_store(bale).ok(), "a full Barn still takes it..")
	_check(g.storage.store_object(int(bale["uid"])), "..storing it")
	_eq(g.storage.stored.size(), g.storage.barn_capacity(), "past its space, to the inbox, not the Barn")
	g.queue_free()


## A thing put down for the player (a sold Orchard's trees, a stray, a mastery sign) lands where placing it by hand
## would be allowed: a tree keeps off a building's ring while there is room elsewhere, and still lands when there
## is not (never lost).
func test_521_a_thing_put_down_for_the_player_keeps_the_placing_rule() -> void:
	var g := _farm()
	g.coins = 10000000
	g.xp = g.xp_for_level(60)
	_clear(g)
	_check(g.buy_and_place("chicken_coop", 2, 2), "a Coop goes down")
	var fp := g.footprint("chicken_coop")
	var ring: Array[Vector2i] = []
	for r in g.farm_size:
		for c in g.farm_size:
			var i := g.index_of(r, c)
			var by_coop := r >= 1 and r <= 2 + fp.y and c >= 1 and c <= 2 + fp.x
			if by_coop and not g.is_occupied(i):
				ring.append(Vector2i(r, c))
			elif not by_coop and Vector2i(r, c) != Vector2i(14, 14):
				g.plots[i] = {"state": "planted", "crop": "strawberries", "planted_at": g.now()}
	_check(ring.size() > 0, "grass left round the Coop")
	_check(g.place_somewhere("apple_tree"), "a tree is put down")
	_eq(Vector2i(int(g.objects[-1]["row"]), int(g.objects[-1]["col"])), Vector2i(14, 14),
		"on the one spot clear of the Coop, not against it")
	_check(g.place_somewhere("apple_tree"), "with only spots by the Coop left, a tree still lands")
	_check(Vector2i(int(g.objects[-1]["row"]), int(g.objects[-1]["col"])) in ring, "beside the Coop")
	_done(g)


func test_665_the_mailbox_stays_and_a_lost_one_comes_back() -> void:
	# (Owner, 28 Nov: the mailbox was sold by mistake, and with it the way to the inbox on the farm.)
	var g := _farm()
	var box := {}
	for o: Dictionary in g.objects:
		if str(o["id"]) == GameState.MAILBOX:
			box = o
	_check(not box.is_empty(), "a new farm has its mailbox")
	_eq(g.buildings.can_sell(box).why, BuildingSystem.Why.KEPT, "the mailbox can't be sold")
	_check(not g.restore_mailbox(), "a farm with its mailbox gets no second one")
	g.remove_object(box)   # (as a save from before 28 Nov, where it was sold)
	_check(g.restore_mailbox(), "a farm without one gets it back")
	var back := g.objects.filter(func(o: Dictionary) -> bool: return str(o["id"]) == GameState.MAILBOX)
	_eq(back.size(), 1, "one mailbox, at its spot")
	_done(g)


func test_748_every_reward_comes_through_the_one_door_and_its_rules() -> void:
	# Owner, 5 Dec: "a global system and rules will be a lot cleaner": RewardRules (data/rewards.json) is the one
	# door every thing given to the player passes, and its table holds every source's rules.
	var offenders: Array[String] = []
	var used := {}
	var call := RegEx.create_from_string("rewards\\.(give|allowed|luck|cap|rule)\\(\"([a-z_]+)\"")
	var call_id_first := RegEx.create_from_string("rewards\\.allowed\\([^,]+, \"([a-z_]+)\"\\)")
	for path in _gd_files("res://scripts") + _gd_files("res://autoload"):
		var code := FileAccess.get_file_as_string(path)
		if code.contains("storage.welcome(") and not path.ends_with("reward_rules.gd"):
			offenders.append(path)
		for m in call.search_all(code):
			used[m.get_string(2)] = path
		for m in call_id_first.search_all(code):
			used[m.get_string(1)] = path
	_eq(offenders, [] as Array[String], "nothing hands a thing over but RewardRules.give")
	var g := _farm()
	for source: String in used:
		_check(g.rewards.sources.has(source), "%s (asked in %s) is a row of data/rewards.json" % [source, used[source]])
	for source: String in g.rewards.sources:
		var row: Dictionary = g.rewards.sources[source]
		for gate: String in row.get("gates", []):
			_check(gate in RewardRules.GATES, "%s's gate %s is one the rules know" % [source, gate])
		_check(str(row.get("else", "skip")) in RewardRules.ELSE, "%s's else is skip or price" % source)
		if row.has("cap"):
			_check(g.rewards.cap(source) > 0, "%s's cap %s is a Balance number" % [source, row["cap"]])
	# The gates, each once: a stray is an unlocked coin animal of this release; a home never gives one left out.
	g.xp = 0
	var locked := ""
	for id: String in g.item_order:
		var it: Dictionary = g.items[id]
		var at := int(it.get("unlock_level", 1))
		if it["kind"] == "animal" and not it.has("gem_cost") and not it.get("limited", false) and at > 1 and at < 99:
			locked = id
			break
	_check(locked != "" and not g.rewards.allowed(locked, "stray"), "a locked animal never wanders in (%s)" % locked)
	_check(not g.rewards.allowed("galaxy_cow", "stray") or not g.items.has("galaxy_cow"), "nor a limited one")
	_check(g.rewards.allowed(locked, "home_baby"), "(a home's own baby is not held to the level)")
	_done(g)
