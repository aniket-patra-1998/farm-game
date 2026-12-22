extends TestSuite
## Orders (Game.orders, data/orders.json; docs/ORDERS.md): what the board asks, the crate, rarity by level, what
## an order pays, and saving.


func _board(level := 12) -> GameState:
	var g := _farm()
	g.xp = g.xp_for_level(level)
	g.coins = 1000000
	g.gems = 1000
	return g


func _home(g: GameState, home: String, inside: Dictionary) -> Dictionary:
	var spot := g.free_spot_for(home)
	_check(g.buy_and_place(home, spot.x, spot.y), "a %s placed" % home)
	var o: Dictionary = g.objects[g.objects.size() - 1]
	o.erase("construction")
	o["inside"] = inside
	return o


## An order of `rarity` asking for `goods`, put in slot 0.
func _order(g: GameState, rarity: String, goods: Dictionary) -> Dictionary:
	var unit := {}
	var worth := 0
	for id: String in goods:
		unit[id] = g.orders.unit_value(id)
		worth += int(unit[id]) * int(goods[id])
	var o := {"who": "Maple", "rarity": rarity, "goods": goods, "crate": {}, "on": false, "worth": worth, "unit": unit,
		"pay": g.orders._pay(rarity, worth)}
	if g.orders.slots.is_empty():
		g.orders.slots.append(o)
	else:
		g.orders.slots[0] = o
	return o


func test_755_the_board_asks_only_for_what_the_farm_makes() -> void:
	var young := _board(4)
	young.orders.refresh()
	_eq(young.orders.orders().size(), 0, "no orders before level 6")
	var g := _board(12)
	_home(g, "sheep_pen", {"sheep": 4})
	g.orders.refresh()
	_eq(g.orders.orders().size(), g.orders.slot_count(), "a full board at level 12 (%d)" % g.orders.slot_count())
	_eq(g.orders.slot_count(), 2, "two slots at rank 1")
	var made := g.orders._givers()
	_check(made.has("wool"), "the pen's sheep give wool")
	var bad: Array[String] = []
	for k in 200:
		var o := g.orders.make()
		for id: String in o["goods"]:
			if not ((g.crops.has(id) and g.is_unlocked(id)) or made.has(id)):
				bad.append(id)
			_check(int(o["goods"][id]) >= 3, "at least three of %s" % id)
		_check(int(o["pay"].get("coins", 0)) >= int(o["worth"]) or not o["pay"].has("coins"),
			"it pays at least its goods' worth before level 15")
	_eq(bad, [] as Array[String], "every order asks only for what the farm makes")
	_done(young)
	_done(g)


func test_756_a_started_order_fills_its_crate_from_the_farm() -> void:
	var g := _board(12)
	var pen := _home(g, "sheep_pen", {"sheep": 3})
	_order(g, "common", {"wheat": 2, "wool": 3})
	var i := _free(g)
	var sold := _grow_and_harvest(g, i, "wheat")
	_check(int(sold["coins"]) > 0, "not started: a harvest is sold")
	_eq(int(g.orders.slots[0]["crate"].get("wheat", 0)), 0, "and its crate is empty")
	g.orders.start(0)
	var crated := _grow_and_harvest(g, i, "wheat")
	_eq(int(crated["coins"]), 0, "started: the harvest goes to the crate, not sold")
	_eq(str(crated["crated"]), "Maple", "for Maple")
	_eq(int(g.orders.slots[0]["crate"]["wheat"]), 1, "one in the crate")
	pen["t"] = g.now() - 86400 * 2
	var coins := g.coins
	var got := g.collecting.collect(int(pen["uid"]))
	_eq(int(g.orders.slots[0]["crate"]["wool"]), 3, "three sheep collected: three wool in the crate")
	_eq(g.coins - coins, int(got["coins"]), "and their coins are not paid")
	_check(int(got["crated"]) > 0, "it says so")
	_grow_and_harvest(g, i, "wheat")
	_check(g.orders.is_full(g.orders.slots[0]), "the crate is full")
	var over := _grow_and_harvest(g, i, "wheat")
	_check(int(over["coins"]) > 0, "a full crate takes no more: sold again")
	var xp := g.xp
	var pts := g.orders.points
	var pay := g.orders.send(0)
	_check(not pay.is_empty() and g.xp > xp, "sent: its XP")
	_eq(g.orders.points - pts, 1, "a common order's point")
	_check(g.orders.slots[0].has(OrderSystem.NEXT), "the slot waits for the next")
	_skip(g, int(g.orders.data["wait_send"][1][1]))
	g.orders.refresh()
	_check(not g.orders.slots[0].has(OrderSystem.NEXT), "and gets one after the wait")
	_done(g)


func test_757_rarer_orders_come_more_often_as_the_level_rises() -> void:
	var g := _board(10)
	var at10 := g.orders.chances()
	_eq(roundi(float(at10["common"])), 80, "level 10: mostly common")
	_eq(float(at10["legendary"]), 0.0, "no legendary before level 25")
	_eq(float(at10["rare"]), 0.0, "no rare before level 15")
	g.xp = g.xp_for_level(20)
	_eq(roundi(float(g.orders.chances()["rare"])), 9, "level 20: rare 9%")
	_eq(float(g.orders.chances()["legendary"]), 0.0, "still no legendary at 20")
	g.xp = g.xp_for_level(30)
	_eq(roundi(float(g.orders.chances()["legendary"])), 4, "level 30: legendary 4%")
	g.orders.points = int(g.orders.data["ranks"][9])
	_check(float(g.orders.chances()["rare"]) > 13.0, "a higher rank: more rare ones")
	_eq(g.orders.slot_count(), 5, "and five slots at rank 10")
	g.rng.seed = 3
	var rare := 0
	for k in 400:
		if g.orders.pick_rarity() == "rare":
			rare += 1
	_eq(rare, 2, "at most two rare orders a week")
	_done(g)


func test_758_what_each_rarity_pays() -> void:
	var g := _board(31)
	_home(g, "sheep_pen", {"sheep": 3})
	var common := _order(g, "common", {"wheat": 5})
	_eq(int(common["pay"]["coins"]), roundi(int(common["worth"]) * 0.8),
		"past level 30 a common order pays less than its worth")
	var uncommon := _order(g, "uncommon", {"wheat": 5})
	_check(str(uncommon["pay"].get("part", "")) in ["bricks", "nails", "boards"], "an uncommon one adds a building part")
	var rare := _order(g, "rare", {"wool": 3})
	_eq(str(rare["pay"].get("give", "")), "lamb", "a rare one: a young of a kind the farm keeps")
	_check(not rare["pay"].has("coins"), "and no coins")
	g.orders.start(0)
	g.orders.fill_for_gems(0)
	g.orders.send(0)
	_eq(_arrived(g, "lamb"), 1, "the lamb arrives")
	var legendary := _order(g, "legendary", {"wheat": 3})
	var pay: Dictionary = legendary["pay"]
	_check(str(pay.get("give", "")) != "" or int(pay.get("potions", 0)) > 0, "a legendary one: a prize (%s)" % pay)
	_check(int(pay["xp"]) > int(common["pay"]["xp"]), "and more XP than a common one")
	_done(g)


func test_759_orders_are_saved_and_can_be_thrown_away_or_filled() -> void:
	var g := _board(26)
	_order(g, "uncommon", {"wheat": 6, "eggs": 4})
	g.orders.slots.append({OrderSystem.NEXT: g.now() + 100})
	g.crafting.bushels["eggs"] = 3
	g.orders.start(0)
	_eq(g.orders.put_held(0), 3, "held eggs go into the crate")
	_eq(int(g.crafting.bushels.get("eggs", 0)), 0, "taken from the stall")
	_eq(g.orders.missing(0), 7, "seven still missing")
	g.orders.points = 40
	var data := g.persistence.snapshot()
	var fresh := _board(26)
	fresh.orders.load_from(data)
	_eq(fresh.orders.points, 40, "points are kept")
	_eq(int(fresh.orders.slots[0]["crate"]["eggs"]), 3, "and the crate")
	_check(fresh.orders.slots[1].has(OrderSystem.NEXT), "and a slot's wait")
	var gems := fresh.gems
	var cost := fresh.orders.gems_to_fill(0)
	_check(cost >= 7, "at least a gem a missing good (%d)" % cost)
	_check(fresh.orders.fill_for_gems(0), "the rest for gems")
	_eq(gems - fresh.gems, cost, "for those gems")
	_check(fresh.orders.throw_away(0), "thrown away")
	_check(int(fresh.orders.slots[0][OrderSystem.NEXT]) > fresh.now(), "a new one after a wait")
	_done(g)
	_done(fresh)


func test_760_the_board_starts_and_sends_in_taps() -> void:
	var g := Game
	var was := [g.xp, g.coins, g.orders.slots.duplicate(true), g.orders.points]
	g.xp = g.xp_for_level(12)
	_order(g, "common", {"wheat": 3})
	var hud := FarmHud.new()
	add_child(hud)
	await get_tree().process_frame
	var page := VBoxContainer.new()
	hud.add_child(page)
	hud.orders.build(page)
	var act := page.find_child("Act0", true, false) as Button
	_check(act != null and act.text == tr("ORDER_START"), "a new order offers Start")
	act.pressed.emit()
	_check(bool(g.orders.slots[0]["on"]), "Start starts it")
	g.orders.slots[0]["crate"] = {"wheat": 3}
	for c in page.get_children():
		page.remove_child(c)
		c.queue_free()
	hud.orders.build(page)
	act = page.find_child("Act0", true, false) as Button
	_check(act != null and act.text == tr("ORDER_SEND"), "a full crate offers Send")
	act.pressed.emit()
	_check(g.orders.slots[0].has(OrderSystem.NEXT), "Send sends it")
	g.xp = was[0]   # (the game every suite shares, as it was)
	g.coins = was[1]
	g.orders.slots = was[2]
	g.orders.points = was[3]
	hud.queue_free()


func test_761_recipes_open_by_level_and_goods_go_to_orders() -> void:
	# Owner, 5 Dec: crafting on a ladder (the Bakery at level 5), each recipe at its own level, and crafted goods
	# going to orders first (uncommon and rare orders may ask for them).
	var g := _board(5)
	var bakery := _home(g, "bakery", {})
	var shortcake := g.catalog.get_def("strawberry_shortcake") as RecipeDef
	var pie := g.catalog.get_def("three_berry_pie") as RecipeDef
	_eq(shortcake.level(g.catalog), 5, "Strawberry Shortcake opens with the Bakery, at 5")
	_eq(pie.level(g.catalog), 10, "Three Berry Pie at 10, when its cranberries come")
	_check(g.crafting.recipe_unlocked(bakery, "strawberry_shortcake"), "at level 5 the shortcake can be made")
	_check(not g.crafting.recipe_unlocked(bakery, "three_berry_pie"), "the pie cannot yet")
	_check(g.crafting.craft_problem(int(bakery["uid"]), "three_berry_pie").contains("10"), "and it says its level")
	g.xp = g.xp_for_level(12)
	_check(g.crafting.recipe_unlocked(bakery, "three_berry_pie"), "at 12 it can")
	_check(g.orders._pool("uncommon").has("strawberry_shortcake"), "an uncommon order may ask for a good")
	_check(not g.orders._pool("common").has("strawberry_shortcake"), "a common one does not")
	var o := _order(g, "uncommon", {"strawberry_shortcake": 2})
	_check(int(o["worth"]) >= 2 * shortcake.worth(g.catalog), "an order values a good at least at its ingredients")
	_done(g)


## The exploit audit (owner, 5 Dec): gems buy goods at one rate (a gem's worth in coins), so filling an order or
## buying a recipe's bushels with gems never pays more than the gems are worth, and the Farmers Market sells no
## bushel for less than an order pays for it.
func test_762_gems_and_the_market_buy_nothing_below_its_worth() -> void:
	var g := _board(12)
	var rate := Balance.f("market.sell_coins_per_gem")
	var good := "golden_corn_cordial"
	var o := _order(g, "uncommon", {good: 3, "wheat": 3})
	var gems := g.orders.gems_to_fill(0)
	_check(float(gems) * rate >= float(o["pay"].get("coins", 0)),
		"the crate's gems (%d) are worth its coins (%d)" % [gems, int(o["pay"].get("coins", 0))])
	_check(gems > 6, "a crafted good costs more than a gem (%d for six goods)" % gems)
	_eq(g.gems_for_coins(1), 1, "a cheap good still costs a gem")
	var rid := "reserve_wine"
	var worth := 0
	for c: String in g.crafting.missing_bushels(rid):
		worth += g.crafting.value_of(c) * int(g.crafting.missing_bushels(rid)[c])
	_check(float(g.crafting.gems_for_missing(rid)) * rate >= float(worth),
		"Buy missing: the bushels' worth (%d coins) in gems (%d)" % [worth, g.crafting.gems_for_missing(rid)])
	var crop := "strawberries"
	_check(g.crafting.bushel_price(crop) >= g.orders.pays_for(crop),
		"the Market's %s (%d) cost what an order pays (%d)" % [crop, g.crafting.bushel_price(crop), g.orders.pays_for(crop)])
	var young := _board(4)
	_eq(young.crafting.bushel_price(crop), young.crafting.value_of(crop), "before orders open: its plain worth")
	_done(g)
	_done(young)


## Owner, 6 Dec (simpler): orders count for the Farm Pass (each rarity its points, said on the card), the daily
## jobs are three, and a home's two bonuses are one line.
func test_770_orders_earn_pass_points_three_daily_jobs_one_bonus_line() -> void:
	var g := _board(12)
	var o := _order(g, "uncommon", {"wheat": 3})
	_eq(int(o["pay"]["pass"]), int(g.orders.data["rarities"]["uncommon"]["pass"]), "an uncommon order's Pass points")
	g.orders.start(0)
	g.orders.fill_for_gems(0)
	var before := g.farm_pass.points
	g.orders.send(0)
	_eq(g.farm_pass.points - before, int(o["pay"]["pass"]) if g.farm_pass.open() else 0, "sent: the Pass has them")
	var daily: Dictionary = DataFile.read("res://data/goals.json")["daily"]
	_eq(int(daily["count"]), 3, "three daily jobs")
	_eq((daily["tiers"] as Array).size(), 3, "an easy, a medium and a hard one")
	var hud := FarmHud.new()
	add_child(hud)
	await get_tree().process_frame
	var coop := {"uid": -5, "id": "chicken_coop", "row": 0, "col": 0, "inside": {"chicken": 4}}
	var line: String = hud.feed.bonus_line(coop)
	_check(line == "" or (line.begins_with(tr("BONUS_LINE").get_slice("%", 0)) and line.count("\n") == 0),
		"a home's bonus is one line (%s)" % line)
	hud.queue_free()
	_done(g)


## Owner's pick A, 22 Dec: one button for the board. Send all sends every full crate, each paid as alone; Start all
## starts the rest and leaves a started one alone.
func test_856_the_whole_board_is_started_and_sent_at_once() -> void:
	var g := _board(20)
	g.orders.slots.clear()
	for k in 3:
		var kept := g.orders.slots.duplicate()
		g.orders.slots.clear()
		_order(g, "common", {"wheat": 2 + k})
		g.orders.slots = kept + g.orders.slots
	_eq(g.orders.to_start(), [0, 1, 2] as Array[int], "three to start")
	g.orders.start(1)
	_eq(g.orders.to_start(), [0, 2] as Array[int], "one started: two left")
	_eq(g.orders.start_all(), 2, "started together")
	_check(g.orders.slots.all(func(o: Dictionary) -> bool: return bool(o["on"])), "all of them on")
	_eq(g.orders.send_all(), 0, "nothing full: nothing sent")
	var due := 0
	for k: int in [0, 2]:
		g.orders.slots[k]["crate"] = (g.orders.slots[k]["goods"] as Dictionary).duplicate()
		due += int(g.orders.slots[k]["pay"].get("coins", 0))
	var before := g.coins
	_eq(g.orders.send_all(), 2, "both full ones sent")
	_eq(g.coins - before, due, "each paid as if sent alone")
	_check(g.orders.slots[0].has(OrderSystem.NEXT) and g.orders.slots[2].has(OrderSystem.NEXT), "their slots wait")
	_check(not g.orders.slots[1].has(OrderSystem.NEXT), "the unfinished one stays")
	_done(g)
