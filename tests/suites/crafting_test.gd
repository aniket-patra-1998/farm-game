extends TestSuite
## Crafting: bushels, recipes, mastery, goods and the Farmers Market.

const CRAFT_MARKUP_MIN := 1.2   # a good sells for at least 20% more than its ingredients (owner, 5 Dec: goods go to
								# orders first, so selling pays only a little over; it was 30% when selling was all)


func test_79_every_building_has_fifteen_recipes_over_four_stars_made_of_what_the_farm_gives() -> void:
	var g := _farm()
	for b in ["bakery", "winery", "spa"]:
		var rs := g.crafting.recipes_of(b)
		_eq(rs.size(), 15, "%s has 15 recipes" % b)
		var dearest := 0   # what the dearest good of the star below sells for
		for star in range(1, 5):
			var of_star := rs.filter(func(r): return r.star() == star)
			var due := 4 if star < 4 else 3
			_eq(of_star.size(), due, "%s: %d recipes at %d stars" % [b, due, star])
			var cheapest := 1 << 30
			var top := 0
			for r: RecipeDef in of_star:
				cheapest = mini(cheapest, r.sell_price(g.catalog, 0))
				top = maxi(top, r.sell_price(g.catalog, 0))
				for c: String in r.inputs():
					_check(g.crops.has(c) or g.catalog.get_def(c) is IngredientDef, "%s: %s is a crop or produce" % [r.id, c])
			_check(cheapest > dearest, "%s: every %d-star good sells for more than any below (%d > %d)" % [b, star,
				cheapest, dearest])
			dearest = top
	_eq(
		_ints((g.catalog.get_def("pumpkin_bread") as RecipeDef).inputs()),
		{"pumpkins": 4, "wheat": 4},
		"Pumpkin Bread is FarmVille's own: 4 pumpkins, 4 wheat"
	)
	_check(g.catalog.planned.has("red_table_wine") and g.catalog.get_def("red_table_wine") == null,
		"FarmVille's recipes for crops outside the first release are kept, planned")
	# The first release shows every one of them: nothing needs a crop or an animal it leaves out.
	var whole := Release.whole
	Release.whole = false
	for b in ["bakery", "winery", "spa"]:
		_eq(g.crafting.recipes_of(b).size(), 15, "%s: all 15 recipes in the first release" % b)
	_eq(g.crafting.recipes_of("feed_mill").size(), g.catalog.recipes_of("feed_mill").size(),
		"the Feed Mill: every recipe in the first release")
	Release.whole = whole
	# A recipe's star sets its time, fuel and XP.
	var bread := g.catalog.get_def("pumpkin_bread") as RecipeDef
	var pie := g.catalog.get_def("truffle_pie") as RecipeDef
	_eq(bread.craft_seconds(), 3600, "a 1-star recipe takes an hour")
	_eq(pie.craft_seconds(), 8 * 3600, "a 4-star one takes eight")
	_check(pie.fuel(0) > bread.fuel(0) and pie.xp() > bread.xp(), "a higher star gives more fuel and XP")
	var bakery := g.catalog.get_def("bakery") as CraftingDef
	# Owner, 5 Dec: crafting on a ladder (Hay Day's and Township's shape), not FarmVille's level 25 for all.
	var ladder := {"bakery": [5, 2500], "spa": [10, 10000], "winery": [15, 25000], "feed_mill": [20, 40000]}
	for id: String in ladder:
		var d := g.catalog.get_def(id) as CraftingDef
		_eq([d.unlock_level, d.coin_cost()], ladder[id],
			"the %s opens at level %d for %d" % [id, ladder[id][0], ladder[id][1]])
	_eq(
		bakery.star_cost(1),
		{"coins": 5000, "recipe_stars": 6, "gems": 15},
		"2 stars: twice its price and 6 recipe stars, or 15 gems"
	)
	_eq(
		bakery.star_cost(3),
		{"coins": 37500, "recipe_stars": 27, "gems": 40},
		"4 stars: fifteen times its price and 27 recipe stars, or 40 gems"
	)
	_eq(bakery.star_cost(4), {}, "4 stars is the top")
	_eq(bakery.max_level(), 4, "a crafting building has four levels")
	_check(not g.items.has("pumpkin_bread"), "recipes aren't placeable items")
	_done(g)






func test_80_first_crafting_building_is_coins_the_rest_gems() -> void:
	var g := _farm()
	_eq(g.crafting.crafting_price("bakery"), {"coins": int(g.item_data("bakery")["cost"])}, "the first costs coins")
	var uid := _crafting_building(g)
	_check(g.crafting.is_crafting(g.object_by_uid(uid)), "it's a crafting building")
	_eq(g.crafting.free_slots(g.object_by_uid(uid)), 2, "two slots at 1 star (owner, 20 Nov)")
	_eq(g.crafting.crafting_price("winery"), {"gems": 80}, "the next costs 80 gems")
	g.gems = 10
	_check(not g.can_afford_item("winery"), "can't afford it without the gems")
	_done(g)






func test_386_a_saved_crafting_building_above_four_stars_comes_down_to_four() -> void:
	# Crafting buildings had five stars once. A farm saved then loads with its building at the top there is now.
	var g := _farm(true)
	g.add_object({"uid": g.next_uid, "id": "bakery", "row": 1, "col": 1, "level": 5, "built": true})
	g.settle_objects()
	var bakery: Dictionary = g.objects.filter(func(o): return str(o["id"]) == "bakery")[0]
	_eq(g.level_of(bakery), 4, "a 5-star Bakery from an old save is a 4-star one")
	_eq(g.crafting.slot_count(bakery), 5, "with five slots")
	_done(g)


func _ints(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[k] = int(d[k])
	return out






func test_81_bushels_craft_goods_sell_and_fuel() -> void:
	var g := _farm(true)
	g.born_day = g.day_number() + 100000   # (its buildings never wear here: wear_test tests wear)
	g.coins = 100000
	g.objects = g.objects.filter(func(o): return g.kind_of(o) != "animal")
	g.rebuild_occupancy()
	# No crafting building: no bushels.
	for k in 30:
		var r := _grow_and_harvest(g, _open_plot(g), "strawberries")
		_eq(r.get("bushel", ""), "", "no bushels before crafting")
		if r.get("bushel", "") != "":
			break
	var uid := _crafting_building(g)
	var got := 0
	for k in 60:
		if _grow_and_harvest(g, _open_plot(g), "wheat").get("bushel", "") == "wheat":
			got += 1
	_check(got > 0, "harvests drop bushels of their crop (%d in 60)" % got)
	_eq(int(g.crafting.bushels.get("wheat", 0)), got, "bushels are kept")
	# Craft Pumpkin Bread.
	g.crafting.bushels = {"pumpkins": 4, "wheat": 5}
	_eq(g.crafting.craft_problem(uid, "pumpkin_bread"), "", "ready to bake")
	_eq(g.crafting.craft_problem(uid, "apple_pie"), "Unlocks at 2 stars", "2-star recipes are locked")
	_check(g.crafting.start_craft(uid, "pumpkin_bread"), "baking")
	_eq(g.crafting.bushels, {"wheat": 1}, "bushels used")
	_eq(g.crafting.free_slots(g.object_by_uid(uid)), 1, "one of its two slots still free (owner, 20 Nov)")
	_eq(g.crafting.finish_crafts(uid), 0, "not done yet")
	_skip(g, 1800)
	_eq(g.crafting.finish_crafts(uid), 0, "nor after half an hour")
	_skip(g, 1800)
	_eq(g.crafting.finish_crafts(uid), 1, "done after an hour: a 1-star recipe's time")
	_eq(int(g.crafting.goods["pumpkin_bread"]), 1, "a loaf of pumpkin bread")
	_eq(g.ribbons.stat("crafted"), 1, "counted for the Crafty ribbon")
	var price := g.crafting.good_price("pumpkin_bread")
	_check(
		price > 4 * int(g.crops["pumpkins"]["sell_price"]) + 4 * int(g.crops["wheat"]["sell_price"]),
		"goods sell for more than their bushels (%d)" % price
	)
	var coins := g.coins
	_eq(g.crafting.sell_good("pumpkin_bread"), price, "sold")
	_eq(g.coins, coins + price, "for coins")
	_check(not g.crafting.goods.has("pumpkin_bread"), "gone once sold")
	# Use a good for fuel.
	g.crafting.goods["pumpkin_bread"] = 1
	g.vehicles.fuel_unlocked = true
	g.vehicles.fuel = Balance.i("vehicles.fuel_tank") - 5
	g.vehicles.fuel_tanks = 0
	_eq(g.crafting.use_good("pumpkin_bread"), Balance.i("recipes.fuel_base"), "a good gives fuel")
	_eq(g.vehicles.fuel_tanks, 1, "fuel past a full tank fills a spare tank")
	# Buy the missing bushels with gems.
	g.crafting.bushels = {}
	g.gems = 100
	var cost := g.crafting.gems_for_missing("strawberry_shortcake")
	var each := func(c: String) -> int: return 4 * g.gems_for_coins(g.crafting.value_of(c))
	_eq(cost, each.call("strawberries") + each.call("wheat"), "each bushel at its worth")
	_check(g.crafting.buy_missing_and_craft(uid, "strawberry_shortcake"), "bought 8 bushels and started")
	_eq(g.gems, 100 - cost, "for those gems")
	_done(g)






func test_784_a_craft_under_way_stops_with_every_ingredient_back_and_counts_once() -> void:
	var g := _farm()
	g.born_day = g.day_number() + 100000   # (no wear here)
	var uid := _crafting_building(g)
	g.crafting.bushels = {"pumpkins": 4, "wheat": 5}
	_check(g.crafting.start_craft(uid, "pumpkin_bread"), "baking")
	_eq(g.ribbons.stat("crafts_started"), 1, "a start is counted")
	_check(g.crafting.can_stop(uid, 0), "a craft under way can be stopped")
	_eq(g.crafting.craft_age(g.object_by_uid(uid), 0), 0, "it started just now")
	_skip(g, 600)
	_eq(g.crafting.craft_age(g.object_by_uid(uid), 0), 600, "ten minutes on")
	var back := g.crafting.stop_craft(uid, 0)
	_eq(back, {"pumpkins": 4, "wheat": 4}, "every ingredient comes back")
	_eq(g.crafting.bushels, {"pumpkins": 4, "wheat": 5}, "held again, as before")
	_eq(g.crafting.free_slots(g.object_by_uid(uid)), 2, "the slot is free at once")
	_check(not g.crafting.can_stop(uid, 0), "nothing left to stop")
	_eq(g.crafting.stop_craft(uid, 0), {}, "stopping nothing gives nothing")
	_check(g.crafting.start_craft(uid, "pumpkin_bread"), "started again")
	_eq(g.ribbons.stat("crafts_started"), 1, "a restart is not counted again (start and stop can't fill goals)")
	_eq(g.crafting.restarts, {}, "its credit is used")
	g.crafting.bushels = {"pumpkins": 4, "wheat": 4}
	_check(g.crafting.start_craft(uid, "pumpkin_bread"), "a second loaf in the other slot")
	_eq(g.ribbons.stat("crafts_started"), 2, "a new start counts")
	g.crafting.stop_craft(uid, 1)
	var saved := {}
	g.crafting.save_to(saved)
	var again := _farm()
	again.crafting.load_from(saved)
	_eq(again.crafting.restarts, {"pumpkin_bread": 1}, "the credit is saved")
	_done(again)
	# Past the cap: what was yours comes back whole.
	g.crafting.bushels = {"pumpkins": Balance.i("crafting.bushel_kind_cap"), "wheat": 4}
	_check(g.crafting.start_craft(uid, "pumpkin_bread"), "baking with a full stall")
	g.crafting.bushels["pumpkins"] = Balance.i("crafting.bushel_kind_cap")
	g.crafting.stop_craft(uid, 1)
	_eq(int(g.crafting.bushels["pumpkins"]), Balance.i("crafting.bushel_kind_cap") + 4, "back even past the cap")
	# A finished craft is collected, not stopped.
	_skip(g, 4 * 3600)
	_check(not g.crafting.can_stop(uid, 0), "a finished craft can't be stopped")
	_done(g)


func test_82_stars_mastery_and_the_farmers_market() -> void:
	var g := _farm()
	var uid := _crafting_building(g, "winery")
	var o := g.object_by_uid(uid)
	_needs_met(g, g.object_by_uid(uid))
	_check(not g.crafting.can_add_star(uid, false), "no recipe stars yet")
	g.crafting.crafted = {"apple_cider": 15, "sweet_saki": 15, "strawberry_cranberry_juice": 5}
	_eq(g.crafting.recipe_stars("apple_cider"), 2, "15 crafts: 2 mastery stars")
	_eq(g.crafting.building_recipe_stars("winery"), 5, "5 stars across the Winery's recipes")
	_check(not g.crafting.can_add_star(uid, false), "6 are needed")
	g.crafting.crafted["strawberry_cranberry_juice"] = 15
	_check(g.crafting.can_add_star(uid, false), "now there are 6")
	var coins := g.coins
	_check(g.crafting.add_star(uid, false), "2 stars")
	_eq(g.coins, coins - 50000, "for 50,000 coins")
	_eq(g.crafting.free_slots(o), 3, "3 slots")
	_check(g.crafting.recipe_unlocked(o, "berry_wine"), "2-star recipes unlocked")
	g.gems = 24
	_needs_met(g, o)   # (the 3-Star's level: gems skip coins and recipe stars, never the level)
	_check(g.crafting.add_star(uid, true), "3 stars for gems")
	_eq(g.gems, 0, "24 gems")
	# The Farmers Market sells this building's crops, 3 bushels each, new every day.
	var stall := g.crafting.market_stall()
	_eq(stall.size(), Balance.i("crafting.stall_crops"), "%d crops on offer" % Balance.i("crafting.stall_crops"))
	var winery_crops := {}
	for r in g.crafting.recipes_of("winery"):
		for c in r.inputs():
			winery_crops[c] = true
	for c in stall:
		_check(winery_crops.has(c), "%s is used by the Winery" % c)
		_eq(int(stall[c]), Balance.i("crafting.stall_each"), "3 of each")
	var crop: String = stall.keys()[0]
	for k in 3:
		_check(g.crafting.buy_bushel(crop), "bought a %s bushel" % crop)
	_check(not g.crafting.buy_bushel(crop), "sold out for today")
	_eq(int(g.crafting.bushels[crop]), 3, "3 bushels")
	_skip(g, 86400)
	_eq(
		int(g.crafting.market_stall().values().reduce(func(a, b): return a + b, 0)),
		Balance.i("crafting.stall_crops") * Balance.i("crafting.stall_each"),
		"restocked the next day"
	)
	# Bushels are capped.
	g.crafting.bushels = {"rice": Balance.i("crafting.bushel_cap")}
	g.crafting.add_bushels("wheat", 1)   # (one a recipe needs takes another's place: test 850)
	_eq(g.crafting.total_bushels(), Balance.i("crafting.bushel_cap"), "never past %d" % Balance.i("crafting.bushel_cap"))
	_done(g)


func test_371_collecting_gives_produce_and_recipes_use_it() -> void:
	var g := _farm(true)
	g.born_day = g.day_number() + 100000   # (its buildings never wear here: wear_test tests wear)
	g.coins = 10000000
	g.xp = g.xp_for_level(30)
	_eq(g.crafting.produce_of("cow"), "milk", "a cow gives milk")
	_eq(g.crafting.produce_of("brown_chicken"), "eggs", "any chicken gives eggs")
	_eq(g.crafting.produce_of("apple_tree"), "apples", "an apple tree gives apples")
	_eq(g.crafting.produce_of("rose_full_bloom"), "cut_roses", "a rose bloom gives cut roses")
	_eq(g.crafting.produce_of("beehive"), "honey", "the beehive gives honey")
	_eq(g.crafting.produce_of("bull"), "", "a bull gives nothing")
	_eq(g.crafting.produce_of("bakery"), "", "nor does a building that isn't a hive")
	_check(g.buy_and_place("cow", 3, 3), "a cow")
	var cow := int(g.object_at(g.index_of(3, 3))["uid"])
	for k in 20:
		_skip(g, 2 * 86400)
		g.collect(cow)
	_check(g.crafting.bushels.is_empty(), "no produce before there is a crafting building")
	var uid := _crafting_building(g)
	_check(g.buy_and_place("cow", 3, 3), "a cow again (the helper clears the animals)")
	cow = int(g.object_at(g.index_of(3, 3))["uid"])
	var said := 0
	for k in 60:
		_skip(g, 2 * 86400)
		for extra: String in g.collect(cow).get("extras", []):
			if extra.contains(g.name_of("milk")):
				said += 1
	var milk := int(g.crafting.bushels.get("milk", 0))
	_check(milk > 5 and milk < 45, "about a third of collections give milk (%d of 60)" % milk)
	_eq(said, milk, "each one is said with the collection")
	# A home's animals each have their chance.
	g.crafting.bushels = {}
	var given := g.crafting.roll_produce({"id": "cow_shed", "uid": -5, "inside": {"cow": 20}})
	_check(int(given.get("milk", 0)) > 1, "a shed of 20 cows gives several (%s)" % given)
	# Produce is held with the bushels and used like one.
	g.crafting.bushels = {"carrots": 3, "wheat": 3, "eggs": 1}
	_eq(g.crafting.missing_bushels("carrot_muffins"), {"eggs": 1}, "Carrot Muffins need two eggs")
	g.crafting.bushels["eggs"] = 2
	_check(g.crafting.start_craft(uid, "carrot_muffins"), "baking with eggs")
	_check(g.crafting.bushels.is_empty(), "the eggs are used")
	_eq(g.crafting.value_of("milk"), (g.catalog.get_def("milk") as IngredientDef).value(), "produce has its own worth")
	_eq(g.crafting.value_of("wheat"), int(g.crops["wheat"]["sell_price"]), "a bushel is worth what its crop sells for")
	g.crafting.bushels = {"rice": Balance.i("crafting.bushel_cap")}
	g.crafting.roll_produce({"id": "cow_shed", "uid": -5, "inside": {"cow": 40}})
	_eq(g.crafting.total_bushels(), Balance.i("crafting.bushel_cap"), "produce never goes past the bushels' cap")
	_done(g)


func test_372_every_good_and_every_produce_has_its_own_picture() -> void:
	var g := _farm()
	var looks := {}
	for kind: String in ["recipe", "ingredient"]:
		for d in g.catalog.of_kind(kind):
			var shape := (d as RecipeDef).shape() if d is RecipeDef else (d as IngredientDef).shape()
			_check((GoodsModel.GOODS if d is RecipeDef else GoodsModel.PRODUCE).has(shape),
				"%s: %s is a shape the pictures know" % [d.id, shape])
			var model := GoodsModel.build(d.id)
			_check(model != null, "%s has a model" % d.id)
			if model == null:
				continue
			var points := 0
			var colours := []
			for part in model.find_children("*", "MeshInstance3D", true, false):
				var mesh := (part as MeshInstance3D).mesh
				for s in mesh.get_surface_count():
					points += (mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			_check(points > 60, "%s is a thing, not a blob (%d points)" % [d.id, points])
			if d is RecipeDef:
				colours = GoodsModel.flavours(d as RecipeDef)
				_eq(colours.size() >= 3, true, "%s takes its colours from what goes into it" % d.id)
				looks["%s %s" % [shape, (colours[0] as Color).to_html(false)]] = true
			model.free()
	_check(looks.size() >= 40, "the goods are told apart by shape and colour (%d looks)" % looks.size())
	_check(GoodsModel.build("wheat") == null and GoodsModel.build("nails") == null and GoodsModel.build("nope") == null,
		"a crop, a building part or nothing is not a good")
	var loaf := GoodsModel.flavours(g.catalog.get_def("pumpkin_bread") as RecipeDef)
	_eq(loaf[0].to_html(false), GoodsModel.colour_of("pumpkins").to_html(false), "Pumpkin Bread is pumpkin coloured first")
	_done(g)



## A harvest says the bushels the stall really took: with one place left of its kind and a star on the crop (two found),
## it reports one, and a harvest that reaches a star still reports what the stars before it gave.
func test_485_a_harvest_reports_the_bushels_it_added() -> void:
	var g := _farm(true)
	g.objects = g.objects.filter(func(o): return g.kind_of(o) != "animal")
	g.rebuild_occupancy()
	_crafting_building(g)
	g.mastery.add("wheat", 1000)
	_check(g.mastery.stars("wheat") >= 1, "wheat has a star")
	var cap := Balance.i("crafting.bushel_kind_cap")
	var seen := 0
	for k in 300:
		g.crafting.bushels = {"wheat": cap - 1}
		var r := _grow_and_harvest(g, _open_plot(g), "wheat")
		if r.get("bushel", "") == "":
			continue
		seen += 1
		_eq(int(r["bushels"]), 1, "one place left: one bushel said")
		_eq(int(g.crafting.bushels.get("wheat", 0)), cap, "and one kept")
		if seen >= 2:
			break
	_check(seen > 0, "a bushel was found in 300 harvests")
	g.crafting.bushels = {}
	g.mastery.points.erase("wheat")
	var found := 0
	for k in 300:
		var before := g.mastery.stars("wheat")
		var had := int(g.crafting.bushels.get("wheat", 0))
		var r := _grow_and_harvest(g, _open_plot(g), "wheat")
		if r.get("bushel", "") != "":
			found += 1
			_eq(int(r["bushels"]), 1 + before, "the bushels said are the ones the stars before the harvest gave")
			_eq(int(g.crafting.bushels.get("wheat", 0)) - had, int(r["bushels"]), "and the ones kept")
		if found >= 5 or g.crafting.total_bushels() > cap - 10:
			break
	_check(found > 0, "bushels found")


## A good's price per recipe mastery star is data (recipes.markup_per_mastery_star), not a number in code.
func test_520_a_goods_mastery_markup_is_data() -> void:
	var cat := Game.catalog
	var recipe := cat.of_kind("recipe")[0] as RecipeDef
	var plain := recipe.sell_price(cat, 0)
	_check(plain > 0, "a good sells for something (%d)" % plain)
	_check(recipe.sell_price(cat, 3) > plain, "mastery stars raise its price")
	Balance.override("recipes.markup_per_mastery_star", 0.5)
	_eq(recipe.sell_price(cat, 2), int(round(recipe.worth(cat) * Balance.f("recipes.sell_markup")
		* (1.0 + Balance.f("recipes.markup_per_star") * (recipe.star() - 1)) * 2.0)), "the price follows the data")
	Balance.reload()


## Part 4's crafting target (step 8): every recipe's good, at no mastery star, sells for at least 30% more than its
## ingredients would at the Market (RecipeDef.worth), so crafting beats selling the crops.
func test_530_every_good_is_worth_more_than_its_ingredients() -> void:
	var cat := Game.catalog
	var under := []
	for d in cat.of_kind("recipe"):
		var r := d as RecipeDef
		if r.worth(cat) > 0 and r.sell_price(cat, 0) < r.worth(cat) * CRAFT_MARKUP_MIN:
			under.append("%s %d < %d" % [r.id, r.sell_price(cat, 0), roundi(r.worth(cat) * CRAFT_MARKUP_MIN)])
	_eq(under, [], "every good pays at least 20% over its ingredients")
	_check(cat.of_kind("recipe").size() > 0, "there are recipes")


## Township's repeat (owner's pick, 2 Dec): taking finished goods out starts the same recipe again when the
## pantry has what it needs; with nothing to make it from, the slot stays free.
func test_690_taking_goods_out_starts_the_same_again() -> void:
	var g := _farm()
	var uid := _crafting_building(g)
	g.crafting.bushels = {"pumpkins": 8, "wheat": 10}
	_check(g.crafting.start_craft(uid, "pumpkin_bread"), "baking")
	_skip(g, 3700)
	_eq(g.crafting.finish_crafts(uid), 1, "one loaf out")
	var slots: Array = g.object_by_uid(uid).get("slots", [])
	_eq(slots.size(), 1, "and another started at once")
	_eq(str(slots[0]["r"]) if not slots.is_empty() else "", "pumpkin_bread", "the same recipe")
	_skip(g, 3700)
	_eq(g.crafting.finish_crafts(uid), 1, "the second out")
	_eq((g.object_by_uid(uid).get("slots", []) as Array).size(), 0, "none again: the pantry is short")
	_done(g)


## Owner's pick, 22 Dec: a stall full of bushels no recipe wants stopped the crafting for good (the audit's crafter
## sold 3 goods in 60 days). Full, it gives up what it holds most of for one a recipe needs, and nothing else.
func test_850_a_full_stall_makes_room_for_what_a_recipe_needs() -> void:
	var g := _farm(true)
	var uid := _crafting_building(g)
	var home := g.object_by_uid(uid)
	var recipe: RecipeDef = null
	for r in g.crafting.recipes_of(str(home["id"])):
		if recipe == null and g.crafting.recipe_unlocked(home, r.id):
			recipe = r
	var ins := recipe.inputs()
	var need: String = ins.keys()[0]
	var other := ""
	for id: String in g.crops:
		if other == "" and not (g.crafting.call("_needs") as Dictionary).has(id):
			other = id
	var cap := Balance.i("crafting.bushel_cap")
	g.crafting.bushels = {other: cap}
	_eq(g.crafting.add_bushels(need, 2), 2, "a full stall takes what a recipe needs")
	_eq(int(g.crafting.bushels[other]), cap - 2, "in the place of what it held most of")
	_eq(g.crafting.total_bushels(), cap, "and stays at its cap")
	_eq(g.crafting.add_bushels(other, 1), 0, "a bushel no recipe needs still finds no room")
	# What a recipe needs is never given up, and nothing is swapped for a kind held as much already.
	var kept := {}
	for id: String in g.crafting.call("_needs"):
		kept[id] = int(g.crafting.call("_needs")[id])
	g.crafting.bushels = kept.duplicate()
	g.crafting.bushels[other] = cap - g.crafting.total_bushels()
	for k in 30:
		g.crafting.add_bushels(need, 1)
	for id: String in kept:
		_check(int(g.crafting.bushels.get(id, 0)) >= int(kept[id]), "%s: what a recipe needs is kept" % id)
	_check(int(g.crafting.bushels[need]) <= Balance.i("crafting.bushel_kind_cap"), "and one kind never past its own cap")
	# The Farmers Market sells into a full stall too, on the same rule.
	g.crafting.bushels = {other: cap}
	_check(g.crafting.has_room_for(need) and not g.crafting.has_room_for(other), "bought: only what a recipe needs")
	_done(g)
