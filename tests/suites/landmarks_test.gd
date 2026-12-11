extends TestSuite
## The landmarks (the prestige decorations: a balloon, a clock tower, a castle): where the Market sells them, how
## its Limited shelf is laid out round them, and what their models are made of.

const CASTLE := "stone_castle"
const CLOCK := "clock_tower"


func test_656_the_limited_shelf_opens_short_landmarks_then_a_card_a_kind() -> void:
	var market := HudMarket.new(null)
	var marks := market.landmarks()
	_eq(marks, ["hot_air_balloon", "clock_tower", "stone_castle", "royal_carriage", "golden_fountain",
		"royal_arch"] as Array[String], "the landmarks, in catalog order")
	for id in marks:
		_check(not id in market.shelf_items("decor"), "%s is not among the decorations" % id)
		_eq(market.tab_for(id), market.tab_for("galaxy_cow"), "%s is on the Limited tab" % id)
		_check((Game.catalog.get_def(id) as DecorationDef).is_landmark(), "its catalog entry says so")
	_check(not (Game.catalog.get_def("bench") as DecorationDef).is_landmark(), "a bench is no landmark")
	# The shelf's front: a card for each kind, not every variety (owner, 27 Nov: "too clunky and messy").
	var kinds := market.limited_kinds("animal")
	var varieties := market.limited_section("animal")
	_check(kinds.size() >= 8 and kinds.size() * 3 <= varieties.size(),
		"a card a kind (%d), far fewer than their varieties (%d)" % [kinds.size(), varieties.size()])
	var seen := {}
	var under := 0
	for first in kinds:
		var plain := market._plain_kind(first)
		_check(not seen.has(plain), "one card for %s" % plain)
		seen[plain] = true
		_eq(market.limited_of_kind(plain)[0], first, "it wears its first variety's picture")
		under += market.limited_of_kind(plain).size()
	_eq(under, varieties.size(), "and every variety is under one of the cards")
	var cows := market.limited_of_kind("cow")
	_check("galaxy_cow" in cows and not "galaxy_apple_tree" in cows, "a kind's card opens only that kind's")
	var face := market.kind_face(cows[0])
	_eq(face["name"], Game.name_of("cow"), "the card is named for the plain kind")
	_check(str((face["badge"] as Array)[1]).contains(str(cows.size())), "and says how many kinds it has")
	_check(not market.limited_kinds("tree").is_empty(), "trees have their cards too")
	# Sent to a limited thing (a search result, a goal), the shelf opens on its kind.
	market.tab_for("galaxy_cow")
	_eq(market._limited_kind, "cow", "the shelf opens on the kind of the thing asked for")


func test_657_a_landmark_is_built_grand_and_its_parts_live() -> void:
	_eq(Game.footprint("stone_castle"), Vector2i(5, 5), "the castle's land takes its moat")
	_eq(Game.footprint("clock_tower"), Vector2i(3, 3), "the tower stands on a square")
	var tower := _built("clock_tower")
	var faces := tower.find_children(DecorMotion.CLOCK + "_*", "Node3D", true, false)
	_eq(faces.size(), 4, "a clock face to each side")
	var clock: ClockHands = null
	var hands: Array[Node3D] = []
	for c in faces[0].get_children():
		if c is ClockHands:
			clock = c
		elif c is Node3D:
			hands.append(c as Node3D)
	_check(clock != null and hands.size() == 2, "each with two hands and what turns them")
	if clock != null and hands.size() == 2:
		clock.show_hour(15.5)
		_check(absf(hands[0].rotation.z + TAU * 3.5 / ClockHands.HOURS_ROUND) < 0.001, "the hour hand at half past three")
		_check(absf(hands[1].rotation.z + PI) < 0.001, "the minute hand at the half hour")
		clock.show_hour(0.0)
		_check(absf(hands[0].rotation.z) < 0.001 and absf(hands[1].rotation.z) < 0.001, "both up at midnight")
	_check(_tall(tower) > 4.5, "it towers (%.1f tiles)" % _tall(tower))
	tower.free()
	var balloon := _built("hot_air_balloon")
	var craft := balloon.find_children(DecorMotion.SWAY + "_*", "Node3D", true, false)
	_eq(craft.size(), 1, "the balloon and its basket are one floating part")
	_check(craft.size() == 1 and craft[0].get_children().any(func(c: Node) -> bool: return c is Swayer),
		"that rides the air")
	balloon.free()
	var castle := _built("stone_castle")
	var wide := _box(castle).size.x
	_check(wide > 4.6, "the castle's moat reaches the edge of its land (%.1f tiles)" % wide)
	castle.free()
	# A landmark's parts move by script, so it is drawn as a model of its own, not in a batch.
	_check(Objects3D.stands_alone("clock_tower") and not Objects3D.stands_alone("bench"),
		"a landmark stands alone; a bench is batched")
	# Fine stonework is a surface of its own.
	var fine := ModelKit.surface(PrestigeModel.STONE, "stone", 0.35, PrestigeModel.FINE)
	_check(fine != ModelKit.surface(PrestigeModel.STONE, "stone", 0.35), "fine courses are their own surface")
	_eq(fine.get_shader_parameter("scale"), PrestigeModel.FINE, "drawn at their size")


## The landmark `id` as the farm builds it.
func _built(id: String) -> Node3D:
	return DecorModel.build(Game.item_data(id), Game.footprint(id), {"uid": 1, "id": id, "row": 3, "col": 3})


## How tall a built model stands, in tiles.
func _tall(model: Node3D) -> float:
	return _box(model).end.y


## The box round everything a built model draws, in the model's own space.
func _box(model: Node3D) -> AABB:
	var all := AABB()
	var any := false
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var at := mi.transform
		var up: Node = mi.get_parent()
		while up != null and up != model and up is Node3D:
			at = (up as Node3D).transform * at
			up = up.get_parent()
		var box := at * mi.get_aabb()
		all = box if not any else all.merge(box)
		any = true
	return all


# ---------------------------------------------------------------- the Landmarks system (Game.landmarks)

func _castle(g: GameState) -> Dictionary:
	g.coins = 10000000
	g.gems = 100000
	g.xp = g.xp_for_level(60)
	var spot := g.free_spot_for(CASTLE)
	_check(g.buy_and_place(CASTLE, spot.x, spot.y), "the castle's site is placed")
	return g.objects[g.objects.size() - 1]


func test_784_a_landmark_is_bought_as_its_site_and_built_stage_by_stage() -> void:
	var g := _farm()
	var o := _castle(g)
	var uid := int(o["uid"])
	_eq(g.landmarks.stage(o), 0, "a new castle is its site")
	_check(not g.landmarks.can_build(o), "nothing is built without its materials")
	var mats := g.landmarks.materials(CASTLE)
	_eq(mats.size(), 3, "two shared materials and its own")
	var need := int(g.landmarks.next(o)["needs"])
	g.parts[mats[0]] = need + 3
	_eq(g.landmarks.give(uid, mats[0], 99), need, "only what the stage lacks goes in")
	_eq(int(g.parts[mats[0]]), 3, "and is spent from what is held")
	_eq(g.landmarks.give(uid, mats[0], 1), 0, "a full material takes no more")
	var gems := g.gems
	_eq(g.landmarks.gems_to_fill(o), need * 2 * int(g.landmarks.data["gems_each"]), "gems fill what is still short")
	_check(g.landmarks.fill_with_gems(uid) and g.gems < gems, "the rest is bought with gems")
	_check(g.landmarks.can_build(o), "every material in: it can be built")
	_check(g.landmarks.build(uid) and g.landmarks.building(o), "its timer begins")
	_eq(g.landmarks.give(uid, mats[1], 1), 0, "nothing is given while it is built")
	_skip(g, int(g.landmarks.stages(CASTLE)[1]["seconds"]))
	g.landmarks.finish_due()
	_eq(g.landmarks.stage(o), 1, "its time up, the keep stands")
	_check((o.get("given", {}) as Dictionary).is_empty(), "the next stage starts empty")
	_check(not g.buildings.can_buy("royal_chicken").ok(), "a stage's animal is never sold: it is earned")
	_check(not g.buildings.can_buy("royal_horse").ok(), "the Royal Horse waits for the corner towers")
	for k in range(2, g.landmarks.top(CASTLE) + 1):
		_check(g.landmarks.fill_with_gems(uid) and g.landmarks.build(uid), "stage %d filled and begun" % k)
		_check(g.landmarks.finish_now(uid), "and finished with gems")
		_eq(g.landmarks.stage(o), k, "stage %d stands" % k)
	for royal: String in ["royal_chicken", "royal_pig", "royal_goat"]:
		_check((o.get("got", []) as Array).has(royal), "building gave the %s" % royal)
	_check(g.buildings.can_buy("royal_horse").ok(), "and the Royal Horse is on sale")
	_check(g.landmarks.finished(o) and not g.landmarks.can_build(o) and g.landmarks.next(o).is_empty(),
		"the last stage is the end")
	_done(g)


func test_785_a_landmark_pays_once_a_day_and_is_one_a_farm_never_sold() -> void:
	var g := _farm()
	var o := _castle(g)
	var uid := int(o["uid"])
	_check(g.landmarks.harvest(uid).is_empty(), "a site just placed has nothing yet")
	_skip(g, int(g.landmarks.data["harvest_every"]))
	_check(g.landmarks.ready(o) and g.has_ready(o), "a day on, it wears the ready sign")
	var coins := g.coins
	var got := g.landmarks.harvest(uid)
	_eq(g.coins - coins, int(g.landmarks.stages(CASTLE)[0]["harvest"][0]), "it pays its stage's coins")
	_check(int(got.get("coins", 0)) > 0 and g.landmarks.harvest(uid).is_empty(), "once a day")
	_check(not g.buildings.can_buy(CASTLE).ok(), "one castle a farm")
	_check(not g.buildings.can_sell(o).ok(), "and it is never sold")
	_done(g)


func test_786_a_castle_from_before_landmarks_is_a_finished_one() -> void:
	var g := _farm()
	var old := {"id": CASTLE, "uid": 4242, "row": 0, "col": 0, "t": 0}
	_eq(g.landmarks.stage(old), g.landmarks.top(CASTLE), "no stage in the save: the finished castle")
	_check(g.landmarks.finished(old) and g.landmarks.missing_all(old) == 0, "with nothing left to build")
	_eq(g.landmarks.look(old), "|stage%d" % g.landmarks.top(CASTLE), "drawn at its last stage")
	_eq(g.landmarks.look({"id": "bench"}), "", "anything else adds nothing to its look")
	for row: Dictionary in g.landmarks.stages(CASTLE):
		_check(tr(str(row["name"])) != str(row["name"]), "stage %s has its name" % row["name"])
	_done(g)


func test_791_the_royal_decorations_are_sold_by_the_castles_stage() -> void:
	var g := _farm()
	g.coins = 10000000
	g.gems = 100000
	g.xp = g.xp_for_level(60)
	for id: String in RoyalDecor.IDS:
		_check(g.catalog.get_def(id) != null, "%s is in the catalog" % id)
		_check(not g.buildings.can_buy(id).ok(), "%s is not sold without a castle" % id)
	var o := _castle(g)
	for id: String in ["royal_carriage", "golden_fountain", "royal_arch"]:
		_check(g.buildings.can_buy(id).ok(), "%s is sold for gems once the site is laid" % id)
		_check(g.catalog.get_def(id).gem_cost() > 0, "%s costs gems" % id)
	_check(not g.buildings.can_buy("royal_banner_post").ok(), "the Banner Post waits for the keep")
	o["stage"] = 1
	_check(g.buildings.can_buy("royal_banner_post").ok(), "the Banner Post is sold once the keep stands")
	_check(not g.buildings.can_buy("castle_wall").ok(), "the wall waits for the corner towers")
	o["stage"] = 3
	for id: String in ["royal_lamp_post", "royal_topiary", "castle_wall", "castle_wall_tower"]:
		_check(g.buildings.can_buy(id).ok(), "%s is sold from the corner towers" % id)
	o["stage"] = g.landmarks.top(CASTLE)
	_check(not g.buildings.can_buy("royal_throne").ok(), "the throne is never sold")
	_done(g)


func test_792_materials_come_from_orders_ads_and_the_neighbours_each_capped() -> void:
	var g := _farm()
	_eq(g.landmarks.wanted(), "", "with no landmark, nothing is wanted")
	_eq(g.landmarks.order_part(), "", "and an order pays its usual part")
	var o := _castle(g)
	var mats := g.landmarks.materials(CASTLE)
	g.parts[mats[0]] = 50
	g.parts[mats[1]] = 50
	_eq(g.landmarks.wanted(), mats[2], "the material the farm is shortest of is the one wanted")
	for k in g.landmarks.a_day("orders"):
		_eq(g.landmarks.order_part(), mats[2], "an order pays it")
	_eq(g.landmarks.order_part(), "", "until the day's orders have promised theirs")
	var saved := {}
	g.landmarks.save_to(saved)
	g.landmarks.reset()
	g.landmarks.load_from(saved)
	_eq(g.landmarks.order_part(), "", "the day's count is saved")
	_check(g.landmarks.a_day("neighbours") > 0, "the neighbours' ask has its cap")
	if g.social.enabled():
		_check(g.landmarks.can_ask(o), "the neighbours can be asked")
		_check(g.landmarks.ask(int(o["uid"])), "the ask goes out")
		_check(not g.landmarks.can_ask(o), "once a day")
	var held := int(g.parts.get(mats[2], 0))
	g.offers.give_material()
	_eq(int(g.parts.get(mats[2], 0)), held + 1, "an ad gives one of the wanted material")
	for k in Balance.i("ads.material_per_day") + 2:
		g.offers.give_material()
	_eq(int(g.parts.get(mats[2], 0)), held + Balance.i("ads.material_per_day"), "no more than its day's cap")
	o["stage"] = g.landmarks.top(CASTLE)
	_eq(g.landmarks.wanted(), "", "a finished landmark wants nothing")
	_done(g)


func test_793_a_finished_castle_gives_its_star_a_title_and_a_royal_order() -> void:
	var g := _farm()
	var o := _castle(g)
	_eq(g.landmarks.title(), "", "no title before it is finished")
	_check(g.landmarks.royal_order_due().is_empty(), "and no royal order")
	o["stage"] = g.landmarks.top(CASTLE)
	var first := g.landmarks.title()
	_check(first != "" and tr(first) != first, "finished, it gives a title with its words")
	g.landmarks.next_title()
	_check(g.landmarks.title() != first, "a tap wears the other")
	_check(not g.landmarks.royal_order_due().is_empty(), "a royal order is due")
	var pay := {"xp": 100}
	g.landmarks.royal_order(pay)
	_check(int(pay["xp"]) > 100, "it pays more XP")
	_check(g.landmarks.royal_order_due().is_empty(), "one a day")
	var saved := {}
	g.landmarks.save_to(saved)
	g.landmarks.reset()
	g.landmarks.load_from(saved)
	_check(g.landmarks.royal_order_due().is_empty() and g.landmarks.title() != first, "its day and the title are saved")
	var model := DecorModel.build(g.item_data(CASTLE), g.footprint(CASTLE), o)
	_check(not CrownStars.mark_of(model).is_empty(), "the finished castle carries the farm's star")
	model.free()
	o["stage"] = 2
	var half := DecorModel.build(g.item_data(CASTLE), g.footprint(CASTLE), o)
	_check(CrownStars.mark_of(half).is_empty(), "a castle still being built does not")
	half.free()
	_done(g)


func test_803_the_clock_tower_is_the_second_landmark_built_beside_the_castle() -> void:
	var g := _farm()
	var castle := _castle(g)
	var spot := g.free_spot_for(CLOCK)
	_check(g.buy_and_place(CLOCK, spot.x, spot.y), "the clock tower's site is placed while a castle is building")
	var o: Dictionary = g.objects[g.objects.size() - 1]
	var uid := int(o["uid"])
	_eq(g.landmarks.stage(o), 0, "a new clock tower is its site")
	_eq(g.landmarks.top(CLOCK), g.landmarks.top(CASTLE), "it has as many stages as the castle")
	var mats := g.landmarks.materials(CLOCK)
	_check(mats.size() == 3 and mats[2] == "brass_gears" and mats.slice(0, 2) == g.landmarks.materials(CASTLE).slice(0, 2),
		"the two shared materials and its own, Brass Gears")
	_check(Game.catalog.get_def("brass_gears") != null and Game.catalog.get_def("royal_banners") != null,
		"its material is in the catalog, as the castle's is")
	for row: Dictionary in g.landmarks.stages(CLOCK):
		_check(tr(str(row["name"])) != str(row["name"]), "stage %s has its name" % row["name"])
	var tall := -1.0
	for k in range(1, g.landmarks.top(CLOCK) + 1):
		_check(g.landmarks.fill_with_gems(uid) and g.landmarks.build(uid), "stage %d filled and begun" % k)
		_check(g.landmarks.finish_now(uid), "and finished with gems")
		_eq(g.landmarks.stage(o), k, "stage %d stands" % k)
	_check(g.landmarks.finished(o) and g.landmarks.stage(castle) == 0, "it is finished; the castle is still its site")
	# Its look grows with it: no two stages alike, the last the tallest.
	var seen := {}
	for k in g.landmarks.top(CLOCK) + 1:
		var model := DecorModel.build(Game.item_data(CLOCK), Game.footprint(CLOCK), {"id": CLOCK, "uid": 1, "stage": k})
		var box := _box(model)
		seen["%.2f|%d" % [box.end.y, _mesh_count(model)]] = true
		_check(box.end.y >= tall, "stage %d stands no lower than the one before (%.2f)" % [k, box.end.y])
		tall = box.end.y
		model.free()
	_eq(seen.size(), g.landmarks.top(CLOCK) + 1, "every stage looks its own")
	var old := {"id": CLOCK, "uid": 4243, "row": 0, "col": 0, "t": 0}
	_check(g.landmarks.finished(old), "a clock tower from before landmarks is a finished one")
	_done(g)


func _mesh_count(node: Node3D) -> int:
	var n := 0
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		n += mi.mesh.get_faces().size()
	return n

