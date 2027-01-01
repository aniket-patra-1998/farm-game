extends TestSuite
## Full homes merged into one new one (MergeSystem, data/merges.json): the Poultry Farm from a full Super Chicken Coop
## and a full Huge Duck Pond (the owner, 31 Dec 2026 and 1 Jan 2027; claude/poultry-farm-merge-design-2027-01-01.md).

const FARM := "poultry_farm"
const DAY := 86400

var g: GameState


func _home(uid: int, id: String, level: int, row: int, col: int, inside: Dictionary) -> Dictionary:
	return {"uid": uid, "id": id, "level": level, "row": row, "col": col, "t": g.now(), "inside": inside}


## A farm with both homes full, far apart, and everything the merge costs in hand.
func _ready_farm() -> void:
	if is_instance_valid(g):
		_done(g)
	g = _farm()
	g.farm_size = 30
	g.plots.clear()
	for i in g.farm_size * g.farm_size:
		g.plots.append({"state": "grass"})
	g.set_objects([_home(1, "chicken_coop", 5, 1, 1, {"chicken": 90, "galaxy_chicken": 10, "rooster": 1}),
		_home(2, "duck_pond", 3, 24, 24, {"duck": 38, "goose": 2})])
	g.next_uid = 3
	g.rebuild_occupancy()
	g.coins = 900000
	for m in ["bricks", "nails", "boards"]:
		g.parts[m] = 50


func _egg() -> Dictionary:
	return g.object_by_uid(3)


## The farm with its Poultry Farm hatched.
func _merged() -> Dictionary:
	_ready_farm()
	_check(g.merges.start(FARM, 10, 10), "the egg is placed")
	_check(g.merges.hatch(3), "and hatches")
	return _egg()


func test_1044_two_full_homes_become_one() -> void:
	_ready_farm()
	BuildTimers.take_time = true
	var coins := g.coins
	_check(g.merges.can_start(FARM).ok(), "both full, everything in hand: it can be started")
	_check(g.merges.start(FARM, 10, 10), "the egg is placed")
	_eq([coins - g.coins, g.parts["bricks"], g.parts["nails"], g.parts["boards"]], [750000, 35, 35, 35],
		"its price is paid")
	var egg := _egg()
	_eq(g.builds.left(egg), DAY, "it warms for a day")
	_check(not g.builds.busy(), "and leaves the builder free")
	_check(not g.merges.can_hatch(egg) and not g.merges.hatch(3), "it does not hatch before its time")
	_eq([g.buildings.owned("chicken_coop"), g.buildings.owned("duck_pond")], [1, 1], "the homes still stand")
	_check(not g.can_sell(g.object_by_uid(1)) and not g.can_sell(g.object_by_uid(2)), "and are kept")
	g.object_by_uid(1)["t"] = g.now() - 20000
	_check(int(g.collect(1).get("coins", 0)) > 0, "a home is collected from while the egg warms")
	_check(not g.merges.can_start(FARM).ok(), "one a farm: no second egg")
	egg["construction"]["until"] = g.now()
	g.builds.finish_due()
	_check(g.merges.is_egg(_egg()), "its time up, it waits for a tap")
	# One home's round is ready, the other's half way.
	g.object_by_uid(1)["t"] = g.now() - 14400
	g.object_by_uid(2)["t"] = g.now() - 7200
	g.object_by_uid(1)["stalls"] = [{"mother": "chicken", "father": "rooster", "end": g.now() + 60}]
	coins = g.coins
	_check(g.merges.hatch(3), "the tap hatches it")
	_check(g.coins > coins, "what was ready is collected, not lost")
	var farm := _egg()
	_eq(farm["inside"], {"chicken": 90, "galaxy_chicken": 10, "rooster": 1, "duck": 38, "goose": 2}, "everyone moved in")
	_eq([g.object_by_uid(1), g.object_by_uid(2)], [{}, {}], "the two homes are gone")
	_eq(int(farm["t"]), g.now() - 7200, "the half round goes on")
	_eq((farm["stalls"] as Array).size(), 1, "the young on its way comes along")
	_check(not g.under_construction(farm) and g.capacity(farm) == 160, "it works, with room for 160")
	BuildTimers.take_time = false
	_done(g)


func test_1045_what_a_merge_asks_for() -> void:
	_ready_farm()
	g.object_by_uid(1)["inside"]["chicken"] = 89
	_eq(g.merges.home_lacks(FARM, g.object_by_uid(1)), "animals", "one hen short is not full")
	_eq(g.merges.can_start(FARM).why, BuildingSystem.Why.REQUIRES, "and stops it")
	g.object_by_uid(1)["inside"]["chicken"] = 90
	g.object_by_uid(2)["level"] = 2
	_eq(g.merges.home_lacks(FARM, g.object_by_uid(2)), "size", "nor is a smaller pond enough")
	g.object_by_uid(2)["level"] = 3
	g.parts["nails"] = 14
	_eq(g.merges.can_start(FARM).why, BuildingSystem.Why.MATERIALS, "a nail short")
	g.parts["nails"] = 15
	g.coins = 749999
	_eq(g.merges.can_start(FARM).why, BuildingSystem.Why.COINS, "a coin short")
	g.coins = 750000
	_check(not g.merges.start(FARM, 27, 27), "not half off the farm")
	_eq([g.coins, g.parts["nails"]], [750000, 15], "and nothing is paid for that")
	g.wear.daily_earned = 1000000.0
	_eq(g.merges.coins_for(FARM), 1600000, "a farm that earns more pays 1.6 days of it")
	Release.whole = false
	_check(not g.merges.can_start(FARM).ok(), "and none of it in this release")
	_check(not Release.has(FARM), "nor the farm itself")
	Release.whole = true
	_done(g)


func test_1046_an_egg_called_off_gives_everything_back() -> void:
	_ready_farm()
	g.merges.start(FARM, 10, 10)
	_check(g.merges.cancel(3), "it can be called off")
	_eq([g.coins, g.parts["bricks"], g.parts["nails"], g.parts["boards"]], [900000, 50, 50, 50],
		"its whole price is back")
	_check(_egg().is_empty() and g.can_place(FARM, 10, 10), "and its ground is free")
	_check(g.can_sell(g.object_by_uid(1)), "the homes are the player's again")
	g.merges.start(FARM, 10, 10)
	g.remove_object(g.object_by_uid(2))
	_check(not g.merges.hatch(_last_uid()), "an egg with a home gone never hatches")
	_eq(g.merges.mend(), 1, "a damaged save with one is mended")
	_eq(g.coins, 900000, "its price given back")
	_merged()
	_check(not g.merges.cancel(3), "once hatched there is no going back")
	_check(not g.can_sell(_egg()), "and it is never sold")
	_done(g)


func _last_uid() -> int:
	return int((g.objects.back() as Dictionary)["uid"])


func test_1047_a_merged_home_counts_as_both() -> void:
	_ready_farm()
	var climb := g.land.price_climb()
	var feed_luck := g.boosts.total("feed_chance")
	g.merges.start(FARM, 10, 10)
	_eq(g.land.price_climb(), climb, "an egg makes nothing dearer")
	g.merges.hatch(3)
	var farm := _egg()
	_eq(g.land.price_climb(), climb, "nor does the farm make anything cheaper")
	_eq([g.buildings.owned("chicken_coop"), g.buildings.owned("duck_pond"), g.buildings.owned(FARM)], [1, 1, 1],
		"it is one coop and one pond for the limits")
	_eq(g.goals.own_count("chicken_coop"), 1, "a goal that asks for a coop sees one")
	_eq(g.boosts.total("feed_chance"), feed_luck, "the coop's boost stays")
	_eq(g.breeding.line_of_home(FARM), g.breeding.line_of_home("chicken_coop"), "its hens breed on")
	_eq(g.breeding.stalls(farm), g.breeding.stalls({"id": "chicken_coop", "level": 5}), "in as many stalls")
	_eq(g.orders._young(), "chick", "and the neighbours' orders still pay a chick")
	for id in ["chicken", "swan", "turkey", "rooster", "turtle"]:
		_check(g.building_accepts(farm, id), "a %s may move in" % id)
	_check(not g.building_accepts(farm, "cow"), "a cow may not")
	_done(g)


func test_1048_its_ducks_lay_no_mystery_eggs() -> void:
	var farm := _merged()
	var laying := g.merges.of_role(farm, "mystery_eggs")
	_eq(laying, {"chicken": 90, "galaxy_chicken": 10, "rooster": 1}, "only the coop's own count")
	farm["inside"] = {"duck": 100}
	g.drops_enabled = true
	var found := ""
	for k in 300:
		found += g.mystery.roll_mystery_egg(farm)
	_eq(found, "", "a hundred ducks find none")
	var coop := _home(9, "chicken_coop", 1, 0, 0, {"chicken": 20})
	_eq(g.merges.of_role(coop, "mystery_eggs"), {"chicken": 20}, "a plain coop is as it was")
	_done(g)


func test_1049_its_baskets_hold_three_rounds() -> void:
	var farm := _merged()
	g.drops_enabled = false
	farm["inside"] = {"chicken": 100}
	var hen := int(g.item_data("chicken")["payout"])
	_eq(g.object_payout(farm).x, roundi(hen * 100 * 1.1), "its animals pay a tenth more")
	_eq(g.object_payout(_home(9, "chicken_coop", 5, 0, 0, {"chicken": 100})).x, hen * 100, "a coop's as they did")
	var cycle := g.cycle_of(farm)
	var one := 0
	for rounds: Array in [[1, 1], [2, 2], [3, 3], [9, 3]]:
		farm["t"] = g.now() - int(rounds[0]) * cycle - 100
		farm.erase(FeedSystem.FED)
		var got := int(g.collect(3).get("coins", 0))
		one = got if one == 0 else one
		_eq(got, one * int(rounds[1]), "after %d rounds it gives %d" % rounds)
		_check(absi(int(farm["t"]) - (g.now() - 100 if int(rounds[0]) < 3 else g.now())) <= 1, "the round begun goes on")
	var coop := _home(9, "chicken_coop", 1, 20, 1, {"chicken": 20})
	g.add_object(coop)
	coop["t"] = g.now() - 9 * cycle
	_eq(g.rounds_ready(coop), 1, "a coop holds one round, as it did")
	farm["inside"] = {"chicken": 120, "duck": 40}
	_eq(g.feeds.units_needed(farm), 27, "its mill: one feed for six of them")
	_done(g)


func test_1050_a_golden_egg_a_day() -> void:
	var farm := _merged()
	_check(g.merges.gift_ready(farm), "the first lies there as it hatches")
	var seen := {}
	for k in 120:
		farm.erase("gift_day")
		g.feeds.stock.clear()
		var parts := int(g.parts.values().reduce(func(a: int, b: int) -> int: return a + b, 0))
		var eggs := int(g.mystery.mystery_eggs.values().reduce(func(a: int, b: int) -> int: return a + b, 0))
		var got := g.merges.take_gift(3)
		if got["kind"] == "parts":
			seen["parts"] = true
			_eq(int(g.parts.values().reduce(func(a: int, b: int) -> int: return a + b, 0)) - parts, 2, "two parts")
		elif got["kind"] == "feed":
			seen["feed"] = true
			_eq(g.feeds.total(str(got["id"])), 5, "five of a feed they like")
		else:
			seen["eggs"] = true
			_eq(int(g.mystery.mystery_eggs.values().reduce(func(a: int, b: int) -> int: return a + b, 0)) - eggs, 1,
				"a Mystery Egg")
	_eq(seen.size(), 3, "all three come")
	_eq(g.merges.take_gift(3), {}, "one a day")
	farm["gift_day"] = g.day_number() - 1
	_check(g.merges.gift_ready(farm), "and another the next day")
	farm["inside"] = {"chicken": 79}
	_check(not g.merges.gift_ready(farm), "a farm half empty has none")
	_done(g)


func test_1051_a_farmhand_collects_at_the_homes() -> void:
	_ready_farm()
	g.farmhands = 1
	for uid in [1, 2]:
		g.object_by_uid(uid)["t"] = g.now() - 20000
	var coins := g.coins
	_check(g.use_helper("animal") >= 2, "one farmhand collects at both homes")
	_check(g.coins > coins and g.farmhands == 0, "for their coins")
	_eq(Actions.at_homes("collect"), ["animal"], "only a farmhand: an arborist's orchards are as they were")
	Release.whole = false
	g.farmhands = 1
	g.object_by_uid(1)["t"] = g.now() - 20000
	g.use_helper("animal")
	_check(g.is_ready(g.object_by_uid(1)), "not in this release: there it only feeds them, as it did")
	Release.whole = true
	_done(g)


func test_1052_an_egg_and_a_farm_are_saved() -> void:
	_ready_farm()
	BuildTimers.take_time = true
	g.save_path = "user://test_merges.json"
	g.saving_enabled = true
	g.merges.start(FARM, 10, 10)
	g.save_game()
	_check(g.load_game(), "a farm with an egg loads")
	_check(g.merges.is_egg(_egg()) and g.builds.left(_egg()) > DAY - 60, "the egg warms on")
	_eq(g.merges.homes_of_egg(_egg()).size(), 2, "and knows its homes")
	_egg()["construction"]["until"] = g.now()
	_check(g.merges.hatch(3), "it hatches")
	g.save_game()
	_check(g.load_game(), "the farm loads")
	_eq([_egg().get("id", ""), g.inside_total(_egg())], [FARM, 140], "with everyone in it")
	g.saving_enabled = false
	DirAccess.remove_absolute(g.save_path)
	BuildTimers.take_time = false
	_done(g)


func test_1053_a_building_with_no_look_yet_is_in_no_release() -> void:
	Release.whole = false
	for id: String in Game.item_order:
		_check(not BuildingSpec.awaits(id) or not Release.has(id), "%s waits for its look" % id)
	_check(not Release.on(MergeSystem.FEATURE) or not BuildingSpec.awaits(FARM), "so does merging")
	Release.whole = true


## The look (1 Jan 2027: the owner's "it's a big part of the farm, we should make it optimized and light to the max").
func test_1054_its_file_is_the_farms_own_art_and_about_as_light_as_the_two_it_replaces() -> void:
	var node := AssetRegistry.instance(FARM, {"level": 1})
	_check(node != null, "it has a file")
	var own: Array = [ModelKit.glass(), ModelKit.glow_material(), ModelKit.shade_material(), ModelKit.pond_water(),
		ModelKit.yard_material(), ModelKit.built_crown(), DecorMotion.falling(), DecorModel.lamp_glass(Color("#ffe066"))]
	var odd: Array[String] = []
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(k)
			var master := mat is ShaderMaterial and (mat as ShaderMaterial).shader == AssetRegistry.MASTER
			if not master and not mat in own and not mat.resource_name.begins_with(ModelKit.LIVE_BLOOM):
				odd.append("%s %s" % [mi.name, mat.resource_name])
	_eq(odd, [] as Array[String], "drawn with the kit's own materials")
	var apart := 0
	var pieces := 0
	var into: Dictionary = Game.items[FARM]["merge_of"]
	for id: String in into:
		var one := AssetRegistry.instance(id, {"level": int(into[id])})
		apart += AssetRegistry.triangles(one)
		pieces += AssetRegistry.draws(one)
		one.free()
	# (its sixteen trees, its falls and its lanterns are in the count: theirs are drawn apart from their files)
	_check(AssetRegistry.triangles(node) < apart * 1.5, "half as many faces again at most (%d for %d)"
		% [AssetRegistry.triangles(node), apart])
	_check(AssetRegistry.draws(node) <= pieces + 8, "and half as many pieces (%d for %d)"
		% [AssetRegistry.draws(node), pieces])
	for part: Dictionary in PoultryKit.yard(Vector2i(5, 5)):
		_check(not Game.item_data(str(part["id"])).has("pack"), "%s is the farm's own, in no bought pack" % part["id"])
	node.free()


## A crown's leaves are cards whose corners are one point until they are drawn: a far shape of them has none left.
func test_1055_its_trees_keep_their_leaves_and_their_shade_at_every_distance() -> void:
	var node := AssetRegistry.instance(FARM, {"level": 1})
	var leaves := node.get_node(ModelKit.LEAVES) as MeshInstance3D
	_eq(leaves.get_active_material(0), ModelKit.built_crown(), "its leaves rustle and keep their pink")
	_check(leaves.lod_bias >= ModelKit.LEAVES_KEPT, "they stay whole from far away")
	_eq(leaves.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "and cast nothing leaf by leaf")
	var shade: MeshInstance3D = null
	for c in node.get_children():
		if ModelKit.is_shade(c):
			shade = c
	_check(shade != null and String(shade.name).contains(ModelKit.SHADE_ALL), "one plain shape casts their shade")
	_check(shade.lod_bias >= ModelKit.SHADE_KEPT, "..and keeps its faces")
	var isle := PoultryKit.ISLE_AT * PoultryKit.SHARE
	var over := 0
	for p: Vector3 in shade.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		over += 1 if Vector2(p.x - isle.x, p.z - isle.z).length() < 1.0 and p.y > 0.35 else 0
	_check(over > 50, "the island's grove is in it (%d points)" % over)
	node.free()


func test_1056_only_its_own_blossom_has_the_pink_light() -> void:
	_eq(ModelKit.built_crown().get_shader_parameter("rosy_leaves"), 1.0, "its blossom keeps its pink")
	for m: ShaderMaterial in [ModelKit.sprays(), ModelKit.sprays(0.0, TreeSpec.SWAY)]:
		_check(m.get_shader_parameter("rosy_leaves") in [null, 0.0], "the farm's other trees are lit as they were")


func test_1057_blossom_lies_under_its_grove_and_leaves_in_autumn() -> void:
	var node := AssetRegistry.instance(FARM, {"level": 1})
	var fill := BuildingFill.create({"uid": 9, "id": FARM, "level": 1, "t": 0, "inside": {"chicken": 4}}, node)
	var was: Variant = ShaderGlobals.value(&"autumn", 0.0)
	var petals := node.get_node(BuildingFill.PETALS) as Node3D
	var fallen := node.get_node(BuildingFill.FALLEN) as Node3D
	for row: Array in [[0.0, true, false], [0.5, true, true], [1.0, false, true], [0.0, true, false]]:
		ShaderGlobals.set_value(&"autumn", row[0])
		fill._turn_litter()
		_eq([petals.visible, fallen.visible], [row[1], row[2]], "with autumn at %.1f" % row[0])
		_check(is_equal_approx(petals.position.y, -BuildingFill.LITTER_DEEP * float(row[0])), "blossom sinks as leaves rise")
	ShaderGlobals.set_value(&"autumn", was)
	fill.free()
	node.free()


## Its lamps are known without building it all in code (most of a second on a phone), so the two must agree.
func test_1058_its_lamps_stand_where_its_builder_puts_them() -> void:
	var fp := Game.footprint(FARM)
	var built := BuildingModel._assemble(Game.item_data(FARM), fp, 1, false, false, 0)
	var said := func(parts: Array) -> Array:
		return parts.map(func(p: Dictionary) -> String: return "%s %s" % [p["id"], (p["xf"] as Transform3D).origin.snapped(
			Vector3.ONE * 0.001)])
	_eq(said.call(PoultryKit.yard(fp)), said.call(built["yard"]), "each in its place")
	(built["root"] as Node3D).free()


## Trees built into a model only say who sheds; every other habitat still plants its own (1 Jan: a size only the built
## ones carry was asked of all).
func test_1059_every_habitat_still_plants_what_grows_round_it() -> void:
	for id: String in Game.zoo.homes():
		var level := Game.max_level(id)
		var node := AssetRegistry.instance(id, {"level": level})
		var fill := BuildingFill.create({"uid": 9, "id": id, "level": level, "t": 0, "inside": {}}, node)
		var asked := Habitat.growing(BuildingModel.spec(id, level), Game.footprint(id)).size()
		for k in 500:
			fill._plant_some()
		var whole := fill.get_children().filter(func(c: Node) -> bool: return c != fill._wood).size()
		_check(asked > 0 and fill._wood.get_child_count() + whole >= asked, "%s: %d kinds grow (%d and %d stand)"
			% [id, asked, fill._wood.get_child_count(), whole])
		fill.free()
		node.free()


## The review of 1 Jan: the second home's stalls were dropped, with the young on its way in them.
func test_1070_the_young_on_their_way_in_either_home_still_come() -> void:
	_ready_farm()
	var end := g.now() + 500
	var young := {"mother": "chicken", "father": "rooster", "end": end, "wait": 900, "young": "chicken", "potions": 0}
	var into := {"stalls": [{}, young.duplicate()], "resting": {"chicken": [end]}}
	var home := {"stalls": [young.duplicate(), {}], "resting": {"chicken": [end + 5], "rooster": [end]}}
	g.breeding.join_homes(into, home)
	_eq(into["stalls"], [young, young], "both are kept, the empty stalls are not")
	_eq(into["resting"], {"chicken": [end, end + 5], "rooster": [end]}, "and who rests, from either home")
	_eq(home, {}, "nothing is left for the other home's to overwrite")
	g.object_by_uid(1)["stalls"] = [{}, young.duplicate()]
	g.merges.start(FARM, 10, 10)
	_check(g.merges.hatch(3), "it hatches")
	_eq(g.breeding.stall(_egg(), 0), young, "the coop's young comes in the farm")
	_done(g)


## The review of 1 Jan: a home worn out while the egg warmed gave nothing, and its old round came along whole.
func test_1071_a_worn_out_home_is_repaired_before_it_hatches() -> void:
	_ready_farm()
	g.merges.start(FARM, 10, 10)
	var coop := g.object_by_uid(1)
	coop["t"] = g.now() - 90000
	g.object_by_uid(2)["t"] = g.now() - 90000
	g.wear.worn["1"] = {"w": 1000.0 * DAY, "t": g.now(), "p": 1.0, "out": false, "fix": 0, "span": 0}
	_eq(g.merges.worn_home(_egg()), coop, "the coop is worn out")
	_check(not g.merges.hatch(3), "the egg waits for its repair")
	_check(g.merges.is_egg(_egg()) and g.objects.size() == 3, "and nothing has changed")
	_done(g)


func test_1072_what_waited_in_the_homes_is_on_the_card() -> void:
	_ready_farm()
	g.drops_enabled = false
	g.object_by_uid(1)["t"] = g.now() - 90000
	g.merges.start(FARM, 10, 10)
	var cards: Array = []
	var keep := func(card: Dictionary) -> void: cards.append(card)
	g.moment.connect(keep)
	var waiting := roundi(g.object_payout(g.object_by_uid(1)).x * g.feeds.coin_multiplier(g.object_by_uid(1)))
	g.merges.hatch(3)
	g.moment.disconnect(keep)
	var gains: Dictionary = {}
	for card: Dictionary in cards:
		if card.get("picture", "") == FARM:
			gains = card["gains"]
	_eq(int(gains.get("coins", 0)), waiting, "the coins of the coop's round")
	_check(waiting > 0, "which were some")
	_done(g)


# ---------------------------------------------------------------- a farm with no room (owner, 1 Jan 2027)


## The ready farm with every tile of the egg's ground at 10, 10 taken: a bakery with a craft on, a pen with animals, a
## tree beside it, and decorations on the rest.
func _full_farm() -> void:
	_ready_farm()
	g.add_object(_home(20, "pig_pen", 2, 10, 10, {"pig": 4}))
	g.add_object({"uid": 21, "id": "bakery", "row": 10, "col": 13, "t": g.now(), "level": 1,
		"slots": [{"recipe": "bread", "done": g.now() + 500, "took": 900}]})
	g.add_object({"uid": 22, "id": "apple_tree", "row": 15, "col": 11, "t": g.now() - 100})
	g.next_uid = 30
	for row in range(10, 15):
		for col in range(10, 15):
			if g.holder_at(g.index_of(row, col)) == -1:
				g.add_object({"uid": g.next_uid, "id": "hay_bale", "row": row, "col": col, "t": g.now()})
				g.next_uid += 1


func _where() -> Dictionary:
	var out := {}
	for o: Dictionary in g.objects:
		out[int(o["uid"])] = [o["id"], int(o["row"]), int(o["col"])]
	return out


func test_1079_what_is_in_the_way_goes_to_the_barn_whole_and_its_ground_is_empty() -> void:
	_full_farm()
	var pen := g.object_by_uid(20)
	pen["t"] = g.now() - 300
	g.wear.worn["20"] = {"w": 777.0, "t": g.now(), "p": 1.0, "out": false, "fix": 0, "span": 0}
	var stood := _where()
	var pigs := g.buildings.owned("pig")
	_check(not g.can_place(FARM, 10, 10), "no room there for anything else")
	_check(g.merges.site.verdict(FARM, 10, 10).ok(), "but for a merged home")
	_check(g.merges.start(FARM, 10, 10), "and it is placed")
	_eq(g.storage.held(), 0, "none of it takes the Barn's space")
	_eq([g.buildings.owned("pig_pen"), g.buildings.owned("pig"), g.goals.own_count("pig_pen")], [1, pigs, 1],
		"the pen and its pigs are still the player's")
	_check(g.object_by_uid(22).is_empty(), "a tree standing too close went too")
	g.debug_time_offset += 5000
	_check(g.merges.cancel(int(g.merges.egg(FARM)["uid"])), "called off")
	_eq(_where(), stood, "everything stands where it stood")
	pen = g.object_by_uid(20)
	_eq(g.now() - int(pen["t"]), 300, "the pen's round goes on from where it was")
	_eq(int(g.object_by_uid(21)["slots"][0]["done"]) - g.now(), 500, "and the bakery's bread")
	_eq(roundi(g.wear.gathered(20)), 777, "a building does not come back repaired")
	_done(g)


func test_1080_a_home_put_away_for_the_egg_still_goes_into_it() -> void:
	_ready_farm()
	var coop := g.object_by_uid(1)
	coop["t"] = g.now() - 90000
	var coins := g.coins
	g.merges.start(FARM, 0, 0)   # (over the coop)
	_check(g.object_by_uid(1).is_empty() and g.coins > coins - g.merges.coins_for(FARM), "collected from, then put away")
	var egg := g.merges.egg(FARM)
	_eq(g.merges.homes_of_egg(egg).size(), 2, "the egg knows both homes")
	_eq(g.merges.mend(), 0, "and is a sound one")
	g.save_path = "user://test_merges.json"
	g.saving_enabled = true
	g.save_game()
	_check(g.load_game(), "saved and loaded")
	egg = g.merges.egg(FARM)
	egg["construction"]["until"] = g.now()
	_check(g.merges.hatch(int(egg["uid"])), "it hatches")
	_eq(g.inside_total(g.object_by_uid(int(egg["uid"]))), 140, "with everyone in it")
	_check(g.object_by_uid(1).is_empty() and g.object_by_uid(2).is_empty() and g.storage.stored.is_empty(),
		"and nothing is left behind")
	_done(g)


func test_1081_what_has_to_stay_and_crops_are_never_put_away() -> void:
	_ready_farm()
	g.plots[g.index_of(12, 12)] = {"state": "planted", "crop": "wheat", "planted_at": g.now()}
	_eq(g.merges.site.verdict(FARM, 10, 10).why, BuildingSystem.Why.PLANTED, "crops growing there are harvested first")
	g.plots[g.index_of(12, 12)] = {"state": "grass"}
	for id: String in ["barn", "garage", "beehive", "mailbox"]:
		var o := _home(40, id, 1, 11, 11, {})
		g.add_object(o)
		_eq(g.merges.site.verdict(FARM, 10, 10).why, BuildingSystem.Why.TAKEN, "the %s stays" % id)
		g.remove_object(o)
	var pen := _home(40, "pig_pen", 1, 11, 11, {})
	g.add_object(pen)
	BuildTimers.take_time = true
	g.builds.start_upgrade(pen, 2)
	_check(not g.merges.site.verdict(FARM, 10, 10).ok(), "so does a building being upgraded")
	_check(not g.merges.start(FARM, 10, 10) and g.coins == 900000, "and nothing is paid")
	BuildTimers.take_time = false
	_done(g)


func test_1082_it_starts_out_where_the_least_is_in_its_way() -> void:
	_full_farm()
	var best := g.merges.best_place(FARM)
	_eq(g.merges.site.in_the_way(FARM, best.x, best.y).size(), 0, "on free ground while there is some")
	for row in g.farm_size:
		for col in g.farm_size:
			if g.holder_at(g.index_of(row, col)) == -1:
				g.plots[g.index_of(row, col)] = {"state": "planted", "crop": "wheat", "planted_at": g.now()}
	best = g.merges.best_place(FARM)
	_eq(best, Vector2i(10, 10), "crops everywhere else: where things can be put away")
	g.plots[g.index_of(10, 10)] = {"state": "grass"}
	g.remove_object(g.object_by_uid(20))
	g.plots[g.index_of(10, 10)] = {"state": "planted", "crop": "wheat", "planted_at": g.now()}
	_eq(g.merges.best_place(FARM), SiteClearing.NOWHERE, "and nowhere when crops grow on all of it")
	_done(g)


## A Barn that is full still takes a building put by, and a later tidy-up sends only its own things on to the inbox.
func test_1083_a_full_barn_keeps_what_was_put_by() -> void:
	_full_farm()
	var barn := _home(50, "barn", 1, 24, 2, {})
	g.add_object(barn)
	while g.storage.has_room():
		g.storage.stored.append({"uid": g.next_uid, "id": "bench", "t": g.now()})
		g.next_uid += 1
	var full := g.storage.held()
	_check(g.merges.start(FARM, 10, 10), "a full Barn is no reason against it")
	_eq([g.storage.held(), g.storage.spill_over()], [full, 0], "its own space is as it was, and nothing is sent on")
	_check(g.storage.index_of_uid(20) >= 0, "the pen is there")
	var at := g.storage.index_of_uid(20)
	_check(g.storage.place_from_storage(at, 2, 20), "and can be placed again by hand")
	_eq(g.object_by_uid(20)["inside"], {"pig": 4}, "with its pigs")
	_done(g)


## The review of 1 Jan: what was put by was never saved, loaded and placed back; JSON gives every number as a float.
func test_1085_what_was_put_by_survives_the_app_closing() -> void:
	_full_farm()
	var pen := g.object_by_uid(20)
	pen["t"] = g.now() - 300
	g.wear.worn["20"] = {"w": 777.0, "t": g.now(), "p": 1.0, "out": false, "fix": 0, "span": 0}
	var stood := _where()
	g.merges.start(FARM, 10, 10)
	g.save_path = "user://test_merges_put_by.json"
	g.saving_enabled = true
	g.save_game()
	_check(g.load_game(), "saved and loaded")
	g.debug_time_offset += 7000
	_check(g.merges.cancel(int(g.merges.egg(FARM)["uid"])), "called off two hours later")
	_eq(_where().size() >= stood.size(), true, "everything is back")
	for uid: int in stood:
		_eq(_where().get(uid), stood[uid], "where it stood")
	pen = g.object_by_uid(20)
	_eq([pen["level"], pen["inside"]], [2, {"pig": 4}], "the pen's size and pigs")
	_check(typeof(pen["level"]) == TYPE_INT and typeof(pen["inside"]["pig"]) == TYPE_INT, "as whole numbers")
	_eq(g.now() - int(pen["t"]), 300, "its round where it was")
	_eq(int(g.object_by_uid(21)["slots"][0]["done"]) - g.now(), 500, "the bakery's bread")
	_eq(roundi(g.wear.gathered(20)), 777, "and its wear")
	_done(g)


func test_1086_what_has_no_room_to_go_back_waits_and_is_said() -> void:
	_full_farm()
	var said: Array[String] = []
	var hear := func(text: String) -> void: said.append(text)
	g.message.connect(hear)
	g.merges.start(FARM, 10, 10)
	g.add_object({"uid": 90, "id": "bench", "row": 15, "col": 11, "t": g.now()})   # (where the tree stood)
	g.merges.cancel(int(g.merges.egg(FARM)["uid"]))
	g.message.disconnect(hear)
	_check(g.storage.index_of_uid(22) >= 0, "the tree waits in the Barn")
	_check(said.has(g.tr("MERGE_SOME_WAIT")), "and the player is told")
	_done(g)


func test_1087_a_home_that_hatched_from_the_barn_leaves_no_wear_behind() -> void:
	_ready_farm()
	g.wear.worn["1"] = {"w": 777.0, "t": g.now(), "p": 1.0, "out": false, "fix": 0, "span": 0}
	g.merges.start(FARM, 0, 0)
	var egg := g.merges.egg(FARM)
	egg["construction"]["until"] = g.now()
	_check(g.merges.hatch(int(egg["uid"])), "it hatches")
	_check(not g.wear.worn.has("1"), "the coop's wear went with the coop")
	_done(g)


## Measured with the play bot (1 Jan, 180 days): with 40 of each a player with both homes ready waited 23 to 88 days for
## materials, and one who comes once a day never got there.
func test_1088_the_materials_are_what_a_player_finds_in_a_few_weeks() -> void:
	_ready_farm()
	for m: String in g.merges.materials_for(FARM):
		_check(int(g.merges.materials_for(FARM)[m]) <= 20, "%s: at most 20" % m)
	_done(g)


## The play bot's keeper (tools/balance_sim): without it the economy audit never saw a merge.
func test_1089_the_play_bot_merges_hatches_and_takes_the_egg_of_the_day() -> void:
	_ready_farm()
	var sim: Node = (load("res://tools/balance_sim.gd") as GDScript).new()
	sim.set("game", g)
	sim.set("style", "keeper")
	sim.set("_actions", 100)
	_check(sim.call("_saving"), "both homes ready, it saves for the merge")
	sim.call("_merge")   # (nothing takes time in the tests: the egg hatches in the same visit)
	_check(g.buildings.owned(FARM) == 1 and not sim.call("_saving"), "it puts the egg down and hatches it")
	_eq(g.merges.egg(FARM), {}, "which is no egg any more")
	sim.call("_merge")
	_check(not g.merges.gift_ready(g.object_by_uid(3)), "and it takes the egg of the day")
	sim.free()
	_done(g)


## The quick search (sums first) picks a place as cheap as looking at every one of them does.
func test_1090_the_best_place_is_the_cheapest_of_all() -> void:
	_full_farm()
	var site := g.merges.site
	var homes := g.merges.ready_homes(FARM)
	var fp := g.footprint(FARM)
	var costs: Dictionary = site.call("_costs", homes)
	var near := Vector2.ZERO
	for home in homes:
		near += Vector2(int(home["row"]), int(home["col"])) / homes.size()
	var whole := func(at: Vector2i) -> float:
		return SiteClearing.FAR_COSTS * near.distance_to(at) + float(site.call("_cost_at", costs, at.x, at.y, fp, INF))
	var least := INF
	for row in g.farm_size - fp.y + 1:
		for col in g.farm_size - fp.x + 1:
			least = minf(least, whole.call(Vector2i(row, col)))
	_check(is_finite(least), "there is a place")
	_check(whole.call(site.best(FARM, homes)) <= least + 0.001, "and the quick search finds one as cheap")
	_done(g)
