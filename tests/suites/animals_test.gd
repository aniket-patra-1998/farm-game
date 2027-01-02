extends TestSuite
## Animals: the beehive, pig pen, orchard, strays, breeding, and how animals walk and behave.


func test_14_bees_only_join_a_hive_with_a_queen() -> void:
	var g := _farm(true)
	var hive := _built_hive(g)
	g.bees.queen_bees = 0
	var queens_found := 0
	for k in 200:
		if g.bees.flower_harvest_bees() == "A Queen Bee!":
			queens_found += 1
			g.bees.queen_bees = 0 # keep her out of the hive for this part
	_eq(g.inside_total(hive), 0, "no bees join a hive without a queen")
	_check(queens_found <= 6, "Queen Bees are rare (%d in 200 flower harvests)" % queens_found)
	g.bees.queen_bees = 1
	_check(g.bees.add_queen(int(hive["uid"])), "the queen moves in")
	_eq(g.bees.queen_bees, 0, "the held queen was used")
	for k in 200:
		g.bees.flower_harvest_bees()
	var bees := g.inside_total(hive)
	_check(bees >= 30 and bees <= 70, "about a quarter of flower harvests bring a bee (%d of 200)" % bees)
	_skip(g, 86400)
	var drops := g.drops_enabled
	g.drops_enabled = false
	_eq(int(g.collect(int(hive["uid"]))["coins"]), 6 * bees, "honey pays 6 coins a bee")
	g.drops_enabled = drops
	# Real flower harvests report the bee.
	g.xp = maxi(g.xp, g.xp_for_level(4))
	var seen := false
	for k in 30:
		var r := _grow_and_harvest(g, _free(g), "lilac")
		if str(r.get("bee", "")) != "":
			seen = true
	_check(seen, "a lilac harvest brought a bee")
	_done(g)






func test_573_at_most_three_strays_a_week() -> void:
	# Owner, 19 Nov: strays came every 3 to 6 hours, far too often. Now about one every two days, never more than
	# strays.week_most (3) in any 7 days, and the count survives a save.
	var g := _farm()
	var most := Balance.i("strays.week_most")
	_eq(most, 3, "three a week")
	_check(Balance.i("strays.stray_min_gap") >= 86400, "never two in a day")
	var came := 0
	for k in 10:   # every gap forced open, a stray adopted at once: only the cap stops them
		g.strays.next_stray_at = 0
		g.strays.check_strays()
		for o in g.objects.filter(func(o): return o.get("stray", false)):
			g.strays.adopt_stray(int(o["uid"]))
			came += 1
		_skip(g, 3600)
	_eq(came, most, "the fourth waits for the week to turn")
	var data := {}
	g.strays.save_to(data)
	var h := _farm()
	h.strays.load_from(JSON.parse_string(JSON.stringify(data)))
	_eq(h.strays.arrived.size(), most, "the week's count is saved")
	_skip(g, StraySystem.WEEK)
	g.strays.next_stray_at = 0
	g.strays.check_strays()
	_eq(g.objects.filter(func(o): return o.get("stray", false)).size(), 1, "a week later one comes again")
	_done(g)
	_done(h)


## Owner, 4 Dec: only animals the player has unlocked and could buy with coins wander in; never a limited-time or
## gem one (77 limited animals could before).
func test_740_strays_are_unlocked_coin_animals() -> void:
	var g := _farm()
	g.xp = g.xp_for_level(20)
	for k in 60:
		g.strays.arrived = []
		g.strays.next_stray_at = 0
		g.strays.check_strays()
		for o in g.objects.filter(func(o): return o.get("stray", false)):
			var it: Dictionary = g.item_data(str(o["id"]))
			_check(not it.get("limited", false) and not it.has("gem_cost"), "not limited or gems: %s" % o["id"])
			_check(it.get("lost", false) or it.get("stray_only", false) or int(it["unlock_level"]) <= g.level(),
				"unlocked: %s" % o["id"])
			g.remove_object(o)
	_done(g)


func test_15_strays_arrive_get_adopted_or_leave() -> void:
	var g := _farm()
	g.strays.next_stray_at = 0
	g.strays.check_strays()
	var strays := g.objects.filter(func(o): return o.get("stray", false))
	_eq(strays.size(), 1, "one stray arrives")
	var s: Dictionary = strays[0]
	_check(not g.is_ready(s), "strays don't produce")
	g.ribbons.ribbon_tiers["animal_lover"] = 4 # isolate the adoption XP from the first-ribbon reward
	var xp := g.xp
	_check(g.strays.adopt_stray(int(s["uid"])), "adopt")
	_check(not s.get("stray", false), "no longer a stray")
	_eq(g.xp, xp + Balance.i("strays.stray_adopt_xp"), "adoption XP")

	g.strays.next_stray_at = 0
	g.strays.check_strays()
	_eq(g.objects.filter(func(o): return o.get("stray", false)).size(), 1, "another stray")
	g.strays.next_stray_at = g.now() + 999999 # stop new arrivals
	_skip(g, Balance.i("strays.stray_stays") + 1)
	g.strays.check_strays()
	_eq(g.objects.filter(func(o): return o.get("stray", false)).size(), 0, "unadopted stray left")
	_done(g)






## A finished Beehive at 8,8 (frame placed, materials added).
func _built_hive(g: GameState) -> Dictionary:
	g.coins = 1000000
	g.xp = maxi(g.xp, g.xp_for_level(3))
	g.buy_and_place("beehive", 8, 8)
	var hive := g.object_at(g.index_of(8, 8))
	_all_materials(g, 10)
	g.land.add_materials(int(hive["uid"]))
	return hive






func test_47_beehive_frame_and_queen_bee() -> void:
	var g := _farm()
	g.coins = 1000000
	g.xp = g.xp_for_level(3)
	_check(g.buy_and_place("beehive", 8, 8), "hive frame placed")
	var hive := g.object_at(g.index_of(8, 8))
	var uid := int(hive["uid"])
	_check(g.under_construction(hive), "the Beehive is built from a frame")
	g.gems = 100
	_check(not g.bees.add_queen(uid, true), "no queen in an unfinished frame")
	_all_materials(g, 10)
	g.land.add_materials(uid)
	_check(not g.under_construction(hive), "frame finished with smokers, beeswax and the basics")
	_eq(int(g.parts["smokers"]), 0, "smokers used")
	_eq(g.capacity(hive), 200, "holds up to 200 bees")
	_check(not g.land.expansion_needs(hive).is_empty(), "a hive has a second size, like every harvesting building")
	g.bees.queen_bees = 0
	_check(not g.bees.add_queen(uid), "no queen held")
	g.gems = Balance.i("bees.queen_gem_cost")
	_check(g.bees.add_queen(uid, true), "queen bought with gems")
	_eq(g.gems, 0, "%d gems spent" % Balance.i("bees.queen_gem_cost"))
	_check(g.bees.has_queen(hive), "the hive has its queen")
	g.bees.queen_bees = 1
	_check(not g.bees.add_queen(uid), "only one queen per hive")
	_eq(g.bees.queen_bees, 1, "the spare queen is kept")
	_check(g.daily.wanted_parts().has("smokers"), "smokers drop once you own a hive")
	_done(g)






func test_48_bees_pollinate_fertilized_crops() -> void:
	var g := _farm(true)
	_eq(g.bees.pollination_chance(), 0.0, "no bees, no pollination")
	var none := 0
	for k in 100:
		none += g.bees.pollinate("strawberries")
	_eq(none, 0, "nothing pollinated without bees")
	var hive := _built_hive(g)
	hive["queen"] = true
	hive["inside"] = {"bee": 100}
	_eq(g.bees.pollination_chance(), 0.25, "100 bees: 25%")
	hive["inside"] = {"bee": 200}
	_eq(g.bees.pollination_chance(), 0.5, "200 bees: 50%, the most")
	# Harvesting fertilized crops gives pollinated seeds; unfertilized ones never do.
	var i := _free(g)
	var from_plain := 0
	for k in 20:
		from_plain += int(_grow_and_harvest(g, i, "strawberries").get("pollinated", 0))
	_eq(from_plain, 0, "unfertilized crops aren't pollinated")
	var got := 0
	for k in 20:
		g.field.plow(i)
		g.bees.pollinated.clear()
		g.field.plant(i, "strawberries")
		g.field.fertilize(i)
		_skip(g, int(g.crops["strawberries"]["grow_seconds"]))
		got += int(g.field.harvest(i).get("pollinated", 0))
	_check(got >= 25, "about half of fertilized harvests were pollinated (%d seeds)" % got)
	# Planting pollinated seeds: free, and the crop stays ripe twice as long.
	g.bees.pollinated = {"strawberries": [2, g.now() + Balance.i("bees.pollinated_lifetime")]}
	var j := g.index_of(10, 10)
	g.field.plow(i)
	g.field.plow(j)
	var coins := g.coins
	_check(g.field.plant(i, "strawberries"), "plant a pollinated seed")
	_eq(g.coins, coins, "pollinated seeds are free")
	_eq(g.bees.pollinated_seeds("strawberries"), 1, "one pollinated seed left")
	_check(g.plots[i].get("pol", false), "the plot is pollinated")
	g.bees.pollinated.clear()
	g.field.plant(j, "strawberries")
	_check(not g.plots[j].get("pol", false), "an ordinary seed")
	var grow := int(g.crops["strawberries"]["grow_seconds"])
	var window := g.field.ripe_window(g.crops["strawberries"])
	_skip(g, grow + window + 3600)
	_eq(g.field.phase(j), GameState.Phase.WITHERED, "the ordinary crop withered")
	_eq(g.field.phase(i), GameState.Phase.RIPE, "the pollinated crop is still ripe")
	_skip(g, window)
	_eq(g.field.phase(i), GameState.Phase.WITHERED, "but not forever")
	# Pollinated seeds expire after 2 days.
	g.bees.pollinated = {"wheat": [5, g.now() + Balance.i("bees.pollinated_lifetime")]}
	_eq(g.bees.pollinated_seeds("wheat"), 5, "5 pollinated wheat seeds")
	_skip(g, Balance.i("bees.pollinated_lifetime"))
	_eq(g.bees.pollinated_seeds("wheat"), 0, "expired after 2 days")
	_done(g)






func test_49_pollinated_crops_super_harvest_three_times_as_often() -> void:
	var g := _farm(true)
	var plain := 0
	var boosted := 0
	g.drops.pity = {"golden": 0, "collectible": 0}
	for k in 6000:
		if str(g.drops.roll_drop("", 0).get("type", "")) == "super_harvest":
			plain += 1
		if str(g.drops.roll_drop("", 0, Balance.i("economy.pollinated_super_mult")).get("type", "")) == "super_harvest":
			boosted += 1
	var ratio := float(boosted) / maxf(1.0, plain)
	_check(ratio > 2.3 and ratio < 3.7, "about 3x the super harvests (%d vs %d)" % [boosted, plain])
	_done(g)






func test_50_fertilize_all_from_the_hive() -> void:
	var g := _farm(true)
	var hive := _built_hive(g)
	hive["queen"] = true
	hive["inside"] = {"bee": 50}
	hive["t"] = g.now()
	for d in 60:
		_skip(g, 86400)
		g.collect(int(hive["uid"]))
	_check(g.fertilize_alls > 0, "collecting honey left a Fertilize All (%d in 60 days)" % g.fertilize_alls)
	# Using it fertilizes every growing crop for free.
	g.drops_enabled = false
	var spots := [g.index_of(9, 0), g.index_of(9, 1), g.index_of(10, 0)]
	for i in spots:
		if g.field.phase(i) != GameState.Phase.PLOWED:
			g.field.plow(i)
		g.field.plant(i, "wheat")
	g.fertilize_alls = 1
	g.fertilizer_bags = 0
	var coins := g.coins
	_check(g.bees.use_fertilize_all() >= 3, "every growing crop fertilized")
	for i in spots:
		_check(g.field.is_fertilized(i), "plot %d fertilized" % i)
	_eq(g.coins, coins, "no coins spent")
	_eq(g.fertilize_alls, 0, "used up")
	_eq(g.bees.use_fertilize_all(), 0, "none left")
	_done(g)






func test_51_bees_leave_when_you_stay_away() -> void:
	var g := _farm()
	var hive := _built_hive(g)
	hive["queen"] = true
	hive["inside"] = {"bee": 100}
	_eq(g.bees.apply_absence(2 * 86400), "", "2 days away: nothing happens")
	_eq(g.inside_total(hive), 100, "all bees stay")
	var note := g.bees.apply_absence(5 * 86400)
	_eq(g.inside_total(hive), 70, "5 days away: 2 days past the limit, 30% leave")
	_check(note.contains("30 bees"), "the player is told (%s)" % note)
	_check(g.bees.has_queen(hive), "the queen stays two weeks")
	g.bees.apply_absence(15 * 86400)
	_eq(g.inside_total(hive), 0, "15 days away: every bee is gone")
	_check(not g.bees.has_queen(hive), "and the queen flew off")
	_done(g)






func test_52_pig_pen_truffles_and_rare_breeds() -> void:
	var g := _farm()
	g.coins = 1000000
	g.xp = g.xp_for_level(15)
	_check(not g.buy_and_place("pig_pen", 8, 8), "Pig Pen unlocks at level 16")
	g.xp = g.xp_for_level(16)
	_check(g.buy_and_place("pig_pen", 8, 8), "pig pen frame placed")
	var pen := g.object_at(g.index_of(8, 8))
	var uid := int(pen["uid"])
	_check(g.under_construction(pen), "built from a frame")
	_all_materials(g, 8)
	g.land.add_materials(uid)
	_check(not g.under_construction(pen), "boards, bricks and nails finish it")
	_check(not g.pigpen.feed_slop(uid), "no slop without pigs")
	for k in 12:
		g.place_somewhere("pig")
	_eq(g.homes.fill_building(uid), 12, "12 pigs move in")
	var coins := g.coins
	_check(g.pigpen.feed_slop(uid), "feed slop")
	_eq(g.coins, coins - Balance.i("pigpen.slop_cost"), "slop costs %d coins" % Balance.i("pigpen.slop_cost"))
	_check(not g.pigpen.feed_slop(uid), "already foraging")
	_eq(g.pigpen.collect_truffles(uid), 0, "nothing until foraging is over")
	_skip(g, Balance.i("pigpen.forage_seconds"))
	_eq(g.pigpen.collect_truffles(uid), 2, "12 pigs find 2 truffles")
	_eq(g.pigpen.truffles, 2, "truffles held")
	_eq(g.pigpen.collect_truffles(uid), 0, "collected once")
	# Truffles buy rare breeds; rare breeds aren't in the market.
	_check(not g.pigpen.trade_truffles("berkshire_pig"), "10 truffles needed")
	g.pigpen.truffles = 10
	_check(not g.pigpen.trade_truffles("pig"), "only rare breeds")
	_check(g.pigpen.trade_truffles("berkshire_pig"), "trade for a Berkshire")
	_eq(g.pigpen.truffles, 0, "10 truffles spent")
	_eq(_arrived(g, "berkshire_pig"), 1, "the Berkshire arrives in the Barn or the inbox, as every new animal")
	_eq(g.pigpen.rare_pigs().size(), 4, "4 rare breeds")
	for id in g.pigpen.rare_pigs():
		_check(int(g.item_data(id)["payout"]) > int(g.item_data("pig")["payout"]), "%s pays more than a pig" % id)
		_eq(int(g.item_data(id)["unlock_level"]), 99, "%s can't be bought" % id)
	# A pen with a single pig still finds one truffle.
	pen["inside"] = {"pig": 1}
	g.pigpen.feed_slop(uid)
	_skip(g, Balance.i("pigpen.forage_seconds"))
	_eq(g.pigpen.collect_truffles(uid), 1, "one pig finds one truffle")
	_done(g)






func test_53_orchard_harvests_give_mystery_seedlings_or_watering_cans() -> void:
	# FarmVille: every Orchard harvest gives a Mystery Seedling or a Watering Can. A seedling grows into one of
	# the Orchard's trees, now and then its rare variety.
	var g := _farm(true)
	g.born_day = g.day_number() + 100000   # (its buildings never wear here: wear_test tests wear)
	g.coins = 1000000
	g.farm_size = GameState.MAX_SIZE
	g.xp = g.xp_for_level(8)
	_check(g.buy_and_place("orchard", 8, 8), "orchard bought")
	var orch := g.object_at(g.index_of(8, 8))
	orch["inside"] = {"cherry_tree": 10}
	orch["t"] = g.now()
	for k in 200:
		_skip(g, g.cycle_of(orch))
		g.collect(int(orch["uid"]))
	# (Now and then the seedling is a Rare one: limited_test 601.)
	var seedlings: Array = _young_all(g, "mystery_seedling") + _young_all(g, NurtureSystem.RARE_SEEDLING)
	var cans := g.nurture.has_supply("watering_can")
	_eq(seedlings.size() + cans, 200, "every harvest gave one or the other")
	_check(seedlings.size() > 70 and seedlings.size() < 130, "about half of them seedlings (%d)" % seedlings.size())
	var rare := 0
	for o: Dictionary in seedlings:
		_check(o["becomes"] in ["cherry_tree", "rainier_cherry_tree"], "a seedling grows into the trees inside")
		_eq(int(o["fed"]), 0, "and starts unwatered")
		if o["becomes"] == "rainier_cherry_tree":
			rare += 1
	_check(rare >= 1 and rare <= seedlings.size() / 4, "about 1 in 10 is the rare Rainier Cherry (%d)" % rare)
	_check(g.building_accepts(orch, "rainier_cherry_tree"), "rare trees can live in the orchard")
	for id in g.item_order:
		var it: Dictionary = g.items[id]
		if it.has("rare_sapling"):
			var r := g.item_data(it["rare_sapling"])
			_check(not r.is_empty(), "%s has its rare variety" % id)
			_eq(r.get("rare_of", ""), id, "%s links back" % r.get("id", "?"))
			_check(int(r["payout"]) > int(it["payout"]), "%s pays more" % r.get("id", "?"))
			_eq(int(r["unlock_level"]), 99, "%s can't be bought" % r.get("id", "?"))
	_done(g)


func test_54_new_building_state_survives_a_save() -> void:
	var path := "user://test_save_buildings.json"
	var g := _farm()
	g.save_path = path
	var hive := _built_hive(g)
	hive["queen"] = true
	hive["inside"] = {"bee": 42}
	g.bees.queen_bees = 1
	g.fertilize_alls = 2
	g.pigpen.truffles = 7
	g.bees.pollinated = {"wheat": [3, g.now() + 3600]}
	g.xp = g.xp_for_level(16)
	g.buy_and_place("pig_pen", 0, 4)
	var pen := g.object_at(g.index_of(0, 4))
	pen.erase("construction")
	pen["inside"] = {"pig": 5}
	g.pigpen.feed_slop(int(pen["uid"]))
	g.saving_enabled = true
	g.save_game()
	g.saving_enabled = false
	_done(g)

	var h := GameState.new()
	h.save_path = path
	add_child(h)
	h.saving_enabled = false
	var hive2 := h.object_at(h.index_of(8, 8))
	_check(h.bees.has_queen(hive2), "queen restored")
	_eq(h.inside_total(hive2), 42, "bees restored")
	_eq(h.bees.queen_bees, 1, "held queen restored")
	_eq(h.fertilize_alls, 2, "Fertilize All restored")
	_eq(h.pigpen.truffles, 7, "truffles restored")
	_eq(h.bees.pollinated_seeds("wheat"), 3, "pollinated seeds restored")
	var pen2 := h.object_at(h.index_of(0, 4))
	_check(h.pigpen.is_foraging(pen2), "foraging restored")
	_check(h.pigpen.forage_seconds_left(pen2) > 0, "foraging time restored")
	h.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))






func test_90_animals_walk_on_their_legs() -> void:
	var g := _farm(true)
	# Every animal in the catalog has a rig, and every rig override is for a real animal.
	for v in AnimalRig.variant_ids():
		_check(g.items.has(v), "rig variant %s is a real animal" % v)
	var families := AnimalRig.families()
	var missing: Array[String] = []
	for id in g.items:
		var it: Dictionary = g.items[id]
		if it.get("kind", "") == "animal" and not families.has(str(it.get("family", id))):
			missing.append(id)
	_eq(missing.size(), 0, "every animal has a rig for its family %s" % [missing])
	# A foot's step cycle closes on itself, and on the ground it slides back exactly its reach.
	var reach := 10.0
	_check(AnimalGait.foot_offset(0.0, reach, 3.0).is_equal_approx(AnimalGait.foot_offset(1.0, reach, 3.0)),
		"a step ends where the next begins")
	var slid := AnimalGait.foot_offset(0.0, reach, 3.0).x \
		- AnimalGait.foot_offset(AnimalGait.STANCE - 0.0001, reach, 3.0).x
	_check(absf(slid - reach) < 0.01, "a planted foot slides back its whole reach (%.3f)" % slid)
	_eq(AnimalGait.foot_offset(0.3, reach, 3.0).y, 0.0, "a planted foot stays on the ground")
	_check(AnimalGait.foot_offset(AnimalGait.STANCE + (1.0 - AnimalGait.STANCE) / 2.0, reach, 3.0).y < -2.9,
		"a stepping foot lifts")
	# The body moves one cycle length per walk cycle: exactly how far a planted foot slides, so feet don't skate.
	var cow := AnimalRig.of(g.item_data("cow"))
	var slide_per_cycle := AnimalGait.STRIDE * cow.size("leg", 12.0) / AnimalGait.STANCE
	_check(is_equal_approx(cow.cycle_length(), slide_per_cycle), "the walk cycle matches the stride")
	# The knee joint keeps both bones their length.
	var hip := Vector2(0, 0)
	var foot := Vector2(3, 14)
	var knee := AnimalGait.joint(hip, foot, 8.0, 8.0, 1.0)
	_check(is_equal_approx(knee.distance_to(hip), 8.0) and is_equal_approx(knee.distance_to(foot), 8.0),
		"a leg bends at the knee without stretching")
	# Behaviour: deterministic per animal, stays near home, walks only while its legs are moving.
	var a := AnimalBehaviour.new(cow, 42, Vector2(14, 7))
	var b := AnimalBehaviour.new(cow, 42, Vector2(14, 7))
	var other := AnimalBehaviour.new(cow, 43, Vector2(14, 7))
	var states := {}
	var max_out := 0.0
	var differs := false
	var gait_moved_while_still := false
	for i in 3000:
		var before := a.offset
		var gait_before := a.pose.gait
		a.update(1.0 / 30.0)
		b.update(1.0 / 30.0)
		other.update(1.0 / 30.0)
		states[a.state] = true
		max_out = maxf(max_out, Vector2(a.offset.x / 14.0, a.offset.y / 7.0).length())
		differs = differs or not a.offset.is_equal_approx(other.offset)
		if a.offset.is_equal_approx(before) and not is_equal_approx(a.pose.gait, gait_before):
			gait_moved_while_still = true
	_check(a.offset.is_equal_approx(b.offset) and a.state == b.state, "the same animal moves the same way every load")
	_check(differs, "two animals don't move in step")
	_check(max_out <= 1.001, "an animal stays within its wander range (went %.2f)" % max_out)
	_check(states.has(AnimalBehaviour.State.WALK) and states.has(AnimalBehaviour.State.GRAZE),
		"over a few minutes a cow walks and grazes")
	_check(not gait_moved_while_still, "legs only cycle while the body actually moves (or steps round: test_432)")
	# A long frame (the app resuming) doesn't fling it.
	var c := AnimalBehaviour.new(cow, 7, Vector2(14, 7))
	var start := c.offset   # (each starts somewhere of its own in its range: never a straight row)
	_check(not AnimalBehaviour.new(cow, 8, Vector2(14, 7)).offset.is_equal_approx(start), "animals start spread out")
	c.update(5.0)
	_check((c.offset - start).length() < 2.0, "a hitch doesn't teleport an animal")
	# Birds peck, and a turkey displays.
	var turkey := AnimalBehaviour.new(AnimalRig.of(g.item_data("turkey")), 3, Vector2(14, 7))
	var pecked := false
	var displayed := false
	for i in 6000:
		turkey.update(1.0 / 30.0)
		pecked = pecked or turkey.pose.head > 0.9
		displayed = displayed or turkey.pose.display > 0.9
	_check(pecked and displayed, "a turkey pecks and fans its tail")
	# Young animals are smaller with bigger heads.
	var calf := AnimalRig.of(g.item_data("calf"))
	_check(calf.young and calf.scale < cow.scale and calf.head_scale > 1.0, "a calf is small with a big head")
	_done(g)


func test_91_babies_look_and_play_alike() -> void:
	var g := _farm(true)
	var young_weights := {}
	for id in g.items:
		var it: Dictionary = g.items[id]
		if it.get("kind", "") != "animal":
			continue
		var rig := AnimalRig.of(it)
		if not rig.young:
			continue
		# One temperament for every baby, whatever the species.
		var w := JSON.stringify(rig.behaviour())
		young_weights[w] = true
		_check(rig.behaviour().has("frolic"), "%s plays" % id)
		_check(rig.num("eye_scale", 1.0) > 1.0, "%s has big baby eyes" % id)
		_check(not rig.flag("udder") and rig.text("horns", "none") == "none", "%s has no udder or horns" % id)
	_eq(young_weights.size(), 1, "every baby shares one way of behaving")
	var cow := AnimalRig.of(g.item_data("cow"))
	var calf := AnimalRig.of(g.item_data("calf"))
	_check(calf.size("leg") / calf.pair("body").x > cow.size("leg") / cow.pair("body").x,
		"a calf is leggy: long legs for its short body")
	_check(AnimalRig.of(g.item_data("baby_turkey")).flag("fluff"), "a poult is fluffy")
	# A calf frolics: it dashes and bounces off the ground, then settles.
	var b := AnimalBehaviour.new(calf, 11, Vector2(14, 7))
	var bounced := false
	var dashed := false
	for i in 4000:
		b.update(1.0 / 30.0)
		if b.state == AnimalBehaviour.State.FROLIC:
			dashed = true
			bounced = bounced or b.pose.hop > 0.8
	_check(dashed and bounced, "a calf frolics and bounces")
	var adult := AnimalBehaviour.new(cow, 11, Vector2(14, 7))
	var adult_frolics := false
	for i in 4000:
		adult.update(1.0 / 30.0)
		adult_frolics = adult_frolics or adult.state == AnimalBehaviour.State.FROLIC
	_check(not adult_frolics, "grown cows don't frolic")
	_done(g)


func test_116_animals_and_trees_are_mastered_and_collecting_gives_no_xp() -> void:
	# FarmVille: collecting an animal or tree pays coins and mastery, never XP; a home's harvest counts every
	# animal in it toward that animal's mastery, so keeping more of a kind masters it sooner.
	var g := _farm()
	g.farm_size = GameState.MAX_SIZE
	g.place_somewhere("cow")
	var cow: Dictionary = g.objects[-1]
	_skip(g, g.cycle_of(cow))
	var xp := g.xp
	var got := g.collect(int(cow["uid"]))
	_check(int(got.get("coins", 0)) > 0, "a cow pays coins")
	_eq(g.xp - xp, int(got.get("xp", 0)), "and only a bonus drop gives XP")
	_eq(g.mastery.points_of("cow"), 1, "one harvest, one mastery point")
	g.xp = g.xp_for_level(16)
	g.coins = 1000000
	_check(g.buy_and_place("pig_pen", 20, 20), "a pig pen goes up")
	var pen := g.object_at(g.index_of(20, 20))
	_all_materials(g, 8)
	g.land.add_materials(int(pen["uid"]))
	for k in 12:
		g.place_somewhere("pig")
	g.homes.fill_building(int(pen["uid"]))
	_skip(g, g.cycle_of(pen))
	g.collect(int(pen["uid"]))
	_eq(g.mastery.points_of("pig"), 12, "a pen of 12 pigs harvested: 12 points toward pig mastery")
	var need: int = g.mastery.thresholds("pig")[0]
	g.mastery.points["pig"] = need - 1
	var coins := g.coins
	_eq(g.mastery.add("pig", 1), 1, "the next harvest reaches a star")
	_eq(g.coins - coins, int(Balance.a("mastery.star_coins")[0]), "which pays its coins")
	g.mastery.add("pig", 1000)
	_check(g.objects.any(func(o: Dictionary) -> bool: return o["id"] == "mastery_sign" and o.get("crop") == "pig"),
		"and full mastery puts up the pig's mastery sign")
	_check(not g.mastery.masterable("hay_bale"), "decorations aren't mastered")
	_done(g)


## An animal goes one stride of ground for each cycle of its legs whichever way it walks, so its feet grip the
## ground; it bounds as a thrown body does, not as a ball; and it comes round to its way before it sets off.
func test_432_animals_feet_grip_the_ground() -> void:
	var g := _farm(true)
	var rig := AnimalRig.of(g.item_data("cow"))
	var stride := 0.33
	var speeds: Array[float] = []
	for way: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 1)]:
		var a := AnimalBehaviour.new(rig, 5, Vector2(900, 900))
		a.stride_tiles = stride
		a.offset = Vector2.ZERO
		a._target = way.normalized() * 800.0
		a._enter(AnimalBehaviour.State.WALK, 600.0)
		for i in 60:
			a.update(1.0 / 60.0)   # (its legs blend in)
		var from := a.offset
		var cycles := 0.0
		for i in 120:
			var gait := a.pose.gait
			a.update(1.0 / 60.0)
			cycles += fposmod(a.pose.gait - gait, 1.0)
		var ground := IsoProjection.ground_of(a.offset - from).length()
		_check(absf(ground / cycles - stride) < 0.001, "going %s it covers a stride a cycle (%.4f)" % [way, ground / cycles])
		speeds.append(ground / 2.0)
	_check(absf(speeds[0] - speeds[1]) < 0.001 and absf(speeds[0] - speeds[2]) < 0.001,
		"and goes as fast over the ground up the screen as across it %s" % [speeds])
	# Its body's own stride is what it walks at: the file's walk, measured.
	var made := Animal3D.file_stride("cow")
	_check(made > 0.2 and made < 0.6, "a cow's walk covers a third of a tile or so a cycle (%.3f)" % made)
	var mind := AnimalBehaviour.new(rig, 5, Vector2(60, 30))
	var body := Animal3D.create(g.item_data("cow"), mind, Vector3.ZERO)
	# (drawn at its kind's size on the farm, its stride is that much of the file's: ScaleGuide.animal_scale)
	_check(is_equal_approx(mind.stride_tiles, body.stride())
		and is_equal_approx(body.stride(), made * ScaleGuide.animal_scale("cow")), "and its mind is told so")
	body.free()
	# A bound: up from the ground, highest half way through its flight, down again, and then on the ground.
	var air := AnimalBehaviour.AIR
	_check(is_zero_approx(AnimalBehaviour.bound(0.0)) and is_equal_approx(AnimalBehaviour.bound(air / 2.0), 1.0),
		"a bound leaves the ground and tops out half way through its flight")
	_check(is_equal_approx(AnimalBehaviour.bound(air * 0.25), AnimalBehaviour.bound(air * 0.75)),
		"it falls as it rose")
	_check(is_zero_approx(AnimalBehaviour.bound(air + 0.05)) and is_zero_approx(AnimalBehaviour.bound(0.99)),
		"and it is on the ground between bounds, not bounced straight back up")
	# Facing the wrong way it stands and steps round; once it has come round, it goes.
	var t := AnimalBehaviour.new(rig, 9, Vector2(900, 900))
	t.stride_tiles = stride
	t.offset = Vector2.ZERO
	t._target = Vector2(800, 0)
	t._enter(AnimalBehaviour.State.WALK, 600.0)
	t.turned(PI, 0.0)
	for i in 30:
		t.update(1.0 / 60.0)
	_check(t.offset.length() < 0.001, "an animal facing away doesn't walk off sideways")
	var gait := t.pose.gait
	t.turned(PI * 0.9, stride * 0.25)
	_check(is_equal_approx(fposmod(t.pose.gait - gait, 1.0), 0.25), "its legs step as far as the turn carries its feet")
	t.update(1.0 / 60.0)
	_check(t.pose.stride > 0.0, "(stepping, not sliding round)")
	t.turned(0.0, 0.0)
	for i in 30:
		t.update(1.0 / 60.0)
	_check(t.offset.x > 1.0, "and once it faces its way it sets off")
	# Tapped, it gives a start: off the ground and back, not held up.
	var p := AnimalBehaviour.new(rig, 11, Vector2(60, 30))
	p.poke()
	var top := 0.0
	for i in ceili(AnimalBehaviour.JUMP_TIME * 60.0) + 2:
		p.update(1.0 / 60.0)
		top = maxf(top, p.pose.hop)
	_check(top > AnimalBehaviour.POKE_HOP * 0.9 and is_zero_approx(p.pose.hop),
		"a tapped animal jumps and lands (%.2f)" % top)
	_done(g)


## An animal's day (looks only): lively in the cool of the morning, resting in the afternoon heat; the rhythm is
## data (animal_rigs.json rhythm) and only shifts the lively choices against the restful ones.
func test_450_animals_are_busy_in_the_morning_and_rest_in_the_afternoon_heat() -> void:
	var morning := AnimalRig.busy_at(8.0)
	var afternoon := AnimalRig.busy_at(14.0)
	_check(morning > 1.0 and afternoon < 1.0, "busier than usual at 8 (%.2f), quieter at 14 (%.2f)" % [morning,
		afternoon])
	_check(is_equal_approx(AnimalRig.busy_at(19.0), 1.0) and is_equal_approx(AnimalRig.busy_at(3.0), 1.0),
		"and their usual self in the evening and before dawn (night is sleep's)")
	_check(AnimalRig.busy_at(9.5) < morning and AnimalRig.busy_at(9.5) > 1.0, "eased between the points, not stepped")
	_check(AnimalRig.lively().has("walk") and not AnimalRig.lively().has("graze"), "walking is lively, grazing is not")
	var cow := AnimalRig.of(_farm().item_data("cow"))
	var was_hour := AnimalBehaviour.hour
	var was_night := AnimalBehaviour.night
	AnimalBehaviour.night = false
	var walks := {}
	for h: float in [8.0, 14.0]:
		AnimalBehaviour.hour = h
		var n := 0
		for s in 40:
			var mind := AnimalBehaviour.new(cow, 1000 + s, Vector2(14, 7))
			for k in 12:
				mind.call("_choose_next")
				if mind.state == AnimalBehaviour.State.WALK:
					n += 1
		walks[h] = n
	_check(walks[8.0] > walks[14.0] * 2, "a herd walks about far more at 8 than at 14 (%d against %d of 480 choices)"
		% [walks[8.0], walks[14.0]])
	AnimalBehaviour.hour = was_hour
	AnimalBehaviour.night = was_night


## Animals in the weather (looks only): in the rain one standing about turns its tail to it and stands about
## more; in a storm it keeps close to home (animal_rigs.json weather).
func test_451_animals_turn_from_the_rain_and_keep_close_in_a_storm() -> void:
	var cow := AnimalRig.of(_farm().item_data("cow"))
	var was := [AnimalBehaviour.hour, AnimalBehaviour.night, AnimalBehaviour.rain]
	AnimalBehaviour.night = false
	AnimalBehaviour.hour = 12.0
	var away := signf(AnimalRig.weather("away", -1.0))
	var counts := {}
	for r: float in [0.0, 0.7, 1.0]:
		AnimalBehaviour.rain = r
		var standing := 0
		var turned := 0
		var walks := 0
		var farthest := 0.0
		for s in 40:
			var mind := AnimalBehaviour.new(cow, 2000 + s, Vector2(14, 7))
			for k in 12:
				mind.call("_choose_next")
				if mind.state == AnimalBehaviour.State.WALK or mind.state == AnimalBehaviour.State.FROLIC:
					walks += 1
					farthest = maxf(farthest, mind.call("_norm", mind.get("_target")))
				else:
					standing += 1
					if mind.facing == away:
						turned += 1
		counts[r] = {"standing": standing, "turned": turned, "walks": walks, "farthest": farthest}
	_check(counts[0.0]["turned"] < counts[0.0]["standing"], "in fair weather it faces either way")
	_eq(counts[0.7]["turned"], counts[0.7]["standing"], "in the rain every one standing about has its tail to it")
	_check(counts[0.7]["walks"] < counts[0.0]["walks"], "and it walks about less (%d against %d)"
		% [counts[0.7]["walks"], counts[0.0]["walks"]])
	_check(counts[0.0]["farthest"] > 0.8, "in fair weather it wanders its whole range (%.2f)" % counts[0.0]["farthest"])
	_check(counts[1.0]["farthest"] <= AnimalRig.weather("huddle", 1.0) + 0.001,
		"in a storm it keeps close to home (%.2f of its range)" % counts[1.0]["farthest"])
	var mind := AnimalBehaviour.new(cow, 7, Vector2(14, 7))
	mind.facing = -away
	mind.poke()
	_eq(mind.facing, -away, "one tapped in the rain still looks round at you")
	AnimalBehaviour.hour = was[0]
	AnimalBehaviour.night = was[1]
	AnimalBehaviour.rain = was[2]


## Animals notice the farmer walking by (looks only): one standing near their way turns to watch them a moment,
## facing their side, and not again for a while; one far off, asleep or walking does not.
func test_452_animals_turn_to_watch_the_farmer_walk_by() -> void:
	var cow := AnimalRig.of(_farm().item_data("cow"))
	var was_night := AnimalBehaviour.night
	AnimalBehaviour.night = false
	var mind := AnimalBehaviour.new(cow, 11, Vector2(14, 7))
	mind.state = AnimalBehaviour.State.GRAZE
	mind.facing = 1.0
	_check(mind.see_farmer(-1.0), "a grazing cow turns to the farmer passing on its left")
	_check(mind.state == AnimalBehaviour.State.LOOK and mind.facing == -1.0, "and watches them, facing their way")
	_eq(mind.time_left(), AnimalRig.farmer("look", 0.0), "for a moment")
	mind.state = AnimalBehaviour.State.IDLE
	_check(not mind.see_farmer(1.0), "but not again straight away")
	mind.update(AnimalRig.farmer("again", 9.0) + 0.5)   # (one long step is cut to 0.1 s: wait it out)
	for k in int(AnimalRig.farmer("again", 9.0) * 10.0) + 5:
		mind.update(0.1)
	mind.state = AnimalBehaviour.State.IDLE
	mind.noticed = 0.0
	_check(mind.see_farmer(1.0), "only after a while")
	var sleeper := AnimalBehaviour.new(cow, 12, Vector2(14, 7))
	sleeper.state = AnimalBehaviour.State.SLEEP
	_check(not sleeper.see_farmer(1.0), "a sleeping one sleeps on")
	var life := FarmLife.new()
	var near := AnimalBehaviour.new(cow, 13, Vector2(14, 7))
	var far := AnimalBehaviour.new(cow, 14, Vector2(14, 7))
	near.state = AnimalBehaviour.State.IDLE
	far.state = AnimalBehaviour.State.IDLE
	life.set("_minds", {1: {"mind": near, "home": Vector2(3.5, 3.5)}, 2: {"mind": far, "home": Vector2(12.5, 12.5)}})
	_eq(life.see_farmer(Vector2(4.5, 3.5)), 1, "the farm: only the one near their way turns")
	_eq(near.facing, 1.0, "towards them (a tile further along its column is to the screen's right)")
	life.free()
	AnimalBehaviour.night = was_night


func test_513_kept_strides_are_the_files_own() -> void:
	# Every file-made kind's stride is kept, from its file as it is now (tools/animal_strides writes them), so a
	# farm opening never reads every animal file's moves; a kept one is exactly what its file measures.
	var stale: Array[String] = []
	for id in Animal3D.stride_kinds():
		var kept := Animal3D.kept_stride(id)
		if kept < 0.0 or absf(kept - Animal3D.measure_stride(id)) > 0.00001:
			stale.append(id)
	_check(stale.is_empty(), "every animal's kept stride is its file's (run tools/animal_strides.tscn): %s" % [stale])
	for id: String in ["cow", "chicken", "penguin", "lion"]:
		var reach := Animal3D.measure_reach(id)
		var kept := Animal3D.kept_reach(id)
		_check(kept.size() == reach.size() and range(reach.size()).all(func(k: int) -> bool:
			return absf(kept[k] - reach[k]) < 0.001), "%s: how far each move carries it is kept too" % id)
	# A kind whose file has changed since is measured as it opens, never given an old stride.
	var data: Dictionary = ArtVersion._data.duplicate(true)
	ArtVersion._data["files"]["cow"] = "changed"
	_check(Animal3D.kept_stride("cow") < 0.0, "a changed file's kept stride is not used")
	ArtVersion._data = data


func test_574_a_test_skip_hurries_timers_never_the_sky() -> void:
	# Owner, 19 Nov: after a few presses of Skip 1 hour the farm showed 10 pm at 5 pm, for good. A skip moves every
	# timer (now) but the farm's look (look_now: sky, clock, the animals' day) stays on the real time; an older save,
	# whose whole offset was skips, comes back to the real time.
	var g := _farm()
	var look := g.look_now()
	var t := g.now()
	g.debug_skip(3600)
	_eq(g.now() - t, 3600, "the timers move an hour")
	_check(absi(g.look_now() - look) <= 1, "the sky does not")
	var data := {"debug_time_offset": 5 * 3600}
	var h := _farm()
	h.debug_time_offset = int(data["debug_time_offset"])
	h.skipped = int(data.get("skipped", h.debug_time_offset))
	_check(absi(h.look_now() - int(Time.get_unix_time_from_system())) <= 1, "an old save's sky is back on real time")
	_done(g)
	_done(h)


## Owner, 5 Dec (touches of life, looks and calls only): a ready animal now and then turns to you and calls; one
## that is not ready never does.
func test_764_a_ready_animal_turns_to_you_and_calls_now_and_then() -> void:
	var cow := AnimalRig.of(_farm().item_data("cow"))
	var was := [AnimalBehaviour.night, AnimalBehaviour.rain]
	AnimalBehaviour.night = false
	AnimalBehaviour.rain = 0.0
	var calls := [0, 0]
	var looked := true
	for k in 2:
		var mind := AnimalBehaviour.new(cow, 21, Vector2(14, 7))
		mind.ready = k == 1
		for i in 3000:   # (five minutes)
			mind.update(0.1)
			if mind.calling:
				calls[k] += 1
				looked = looked and mind.noticed > 0.0 and mind.state == AnimalBehaviour.State.LOOK
				mind.calling = false   # (its body voices it and says so: Animal3D._call)
	_eq(calls[0], 0, "not ready: it never calls")
	_check(calls[1] >= 3, "ready: it calls now and then (%d in five minutes)" % calls[1])
	_check(calls[1] < 60, "but not all the time")
	_check(looked, "turning round to look at you as it does")
	AnimalBehaviour.night = was[0]
	AnimalBehaviour.rain = was[1]


## A young one keeps to its mother's side, goes after her soon after she sets off, and never strays past its own
## ground to do it.
func test_765_a_young_one_keeps_close_to_its_mother() -> void:
	var g := _farm()
	var was := [AnimalBehaviour.night, AnimalBehaviour.rain]
	AnimalBehaviour.night = false
	AnimalBehaviour.rain = 0.0
	var range_px := Vector2(14, 7)
	var mum := AnimalBehaviour.new(AnimalRig.of(g.item_data("sheep")), 31, range_px)
	var apart := [0.0, 0.0]
	var max_out := 0.0
	for k in 2:
		var lamb := AnimalBehaviour.new(AnimalRig.of(g.item_data("lamb")), 32, range_px)
		var from := Vector2(20, 0)   # (her spot, a little to its right)
		if k == 1:
			lamb.mother = mum
			lamb.mother_from = from
		for i in 6000:
			mum.update(0.05)
			lamb.update(0.05)
			apart[k] += (from + mum.offset - lamb.offset).length()
			max_out = maxf(max_out, lamb.offset.length() / range_px.length()) if k == 1 else max_out
	_check(apart[1] < apart[0] * 0.8, "with its mother it stays nearer her (%.0f vs %.0f px on average)"
		% [apart[1] / 6000.0, apart[0] / 6000.0])
	_check(max_out <= AnimalRig.life("follow_reach", 1.5) + 0.05, "never past its own ground (%.2f of its range)"
		% max_out)
	# She sets off: it goes after her within a moment.
	var lamb := AnimalBehaviour.new(AnimalRig.of(g.item_data("lamb")), 33, range_px)
	lamb.mother = mum
	lamb.state = AnimalBehaviour.State.IDLE
	mum.state = AnimalBehaviour.State.WALK
	var went := false
	for i in int(AnimalRig.life("follow_delay_max", 1.2) * 10.0) + 2:
		mum.state = AnimalBehaviour.State.WALK
		lamb.update(0.1)
		went = went or lamb.state == AnimalBehaviour.State.WALK
	_check(went, "she sets off: it follows within %.1f s" % AnimalRig.life("follow_delay_max", 1.2))
	# At large: the nearest ewe within FarmLife.MOTHER_NEAR tiles is its mother; a cow is not, nor a far ewe.
	var life := FarmLife.new()
	var loose := AnimalBehaviour.new(AnimalRig.of(g.item_data("lamb")), 34, range_px)
	var near_ewe := AnimalBehaviour.new(AnimalRig.of(g.item_data("sheep")), 35, range_px)
	var far_ewe := AnimalBehaviour.new(AnimalRig.of(g.item_data("sheep")), 36, range_px)
	var cow := AnimalBehaviour.new(AnimalRig.of(g.item_data("cow")), 37, range_px)
	life.set("_minds", {1: {"mind": loose, "home": Vector2(5.5, 5.5)}, 2: {"mind": cow, "home": Vector2(5.5, 6.5)},
		3: {"mind": near_ewe, "home": Vector2(7.5, 5.5)}, 4: {"mind": far_ewe, "home": Vector2(15.5, 5.5)}})
	life._find_mothers()
	_check(loose.mother == near_ewe, "at large: the nearest ewe is its mother, not the cow beside it")
	_check(loose.mother_from.x > 0.0, "she is two columns along: to the screen's right")
	_check(near_ewe.mother == null, "a grown one follows no one")
	life.free()
	AnimalBehaviour.night = was[0]
	AnimalBehaviour.rain = was[1]
	_done(g)


## Fed, an animal puts its head down and eats, then gives a little hop; a tapped animal's neighbours glance round.
func test_766_a_fed_animal_eats_and_neighbours_glance_at_a_tap() -> void:
	var cow := AnimalRig.of(_farm().item_data("cow"))
	var was_night := AnimalBehaviour.night
	AnimalBehaviour.night = false
	var mind := AnimalBehaviour.new(cow, 41, Vector2(14, 7))
	mind.poke()
	mind.eat()
	_eq(mind.state, AnimalBehaviour.State.GRAZE, "fed: it eats")
	_eq(mind.noticed, 0.0, "rather than looking round at you")
	var head_down := false
	var hopped := false
	var eat_steps := int(AnimalRig.life("eat_time", 2.5) * 20.0)
	for i in eat_steps + 20:
		mind.update(0.05)
		head_down = head_down or mind.pose.head > 0.8
		hopped = hopped or (i >= eat_steps - 2 and mind.pose.hop > 0.05)
	_check(head_down, "its head down to the feed")
	_check(hopped, "then a little happy hop")
	var life := FarmLife.new()
	var tapped := AnimalBehaviour.new(cow, 42, Vector2(14, 7))
	var near := AnimalBehaviour.new(cow, 43, Vector2(14, 7))
	var far := AnimalBehaviour.new(cow, 44, Vector2(14, 7))
	near.state = AnimalBehaviour.State.GRAZE
	far.state = AnimalBehaviour.State.GRAZE
	life.set("_minds", {1: {"mind": tapped, "home": Vector2(5.5, 5.5)}, 2: {"mind": near, "home": Vector2(5.5, 4.5)},
		3: {"mind": far, "home": Vector2(12.5, 12.5)}})
	_eq(life.glance_from(1), 1, "a tap: the neighbour glances round, the far one grazes on")
	_eq(near.state, AnimalBehaviour.State.LOOK, "it looks")
	_eq(near.facing, -1.0, "towards the tapped one (a row further along is to the screen's left)")
	_eq(far.state, AnimalBehaviour.State.GRAZE, "the far one is left be")
	life.free()
	AnimalBehaviour.night = was_night


## Animal homes by day and night (owner, 15 Dec): by day a home's doors stand open while it has animals; at dusk its
## animals go in through the door (as from the rain) and the doors shut; at night none of its animals is out, and
## its "z z z" rises from its door, not over each animal; a pond's birds still sleep on its bank.
func test_834_animals_sleep_inside_behind_shut_doors_at_night() -> void:
	var was := AnimalBehaviour.night
	var mind := AnimalBehaviour.new(AnimalRig.of(Game.item_data("cow")), 7, Vector2(40, 20))
	mind.shelter_at = Vector2(10, 0)
	AnimalBehaviour.night = false
	mind.rain = 0.0
	_check(not mind._wants_in(), "by day, out in the yard")
	AnimalBehaviour.night = true
	_check(mind._wants_in(), "at night, in through its home's door")
	mind.roost_at = Vector2(5, 5)
	_check(not mind._wants_in(), "a pond's bird with a roost sleeps on the bank instead")
	var homeless := AnimalBehaviour.new(AnimalRig.of(Game.item_data("cow")), 8, Vector2(40, 20))
	_check(not homeless._wants_in(), "one with no home's door sleeps where it is")
	var fill := BuildingFill.new()
	AnimalBehaviour.night = false
	_check(fill._door_rest() == 0.0, "an empty home's doors stay shut")
	fill.residents.append(Animal3D.new())
	_eq(fill._door_rest(), BuildingFill.DOOR_DAY, "a home with animals: its doors stand open by day")
	AnimalBehaviour.night = true
	_eq(fill._door_rest(), 0.0, "and shut at night")
	AnimalBehaviour.night = false
	fill._indoors = fill.residents.size()
	_eq(fill._door_rest(), 0.0, "and once all are in from the rain (owner, 16 Dec)")
	fill._indoors = 0
	AnimalBehaviour.night = true
	(fill.residents[0] as Node).free()
	fill.residents.clear()
	fill.free()
	SleepMarks.doors.clear()
	var marks := SleepMarks.new()
	add_child(marks)
	SleepMarks.at_door(marks, Vector3(3, 0.4, 3))
	_eq(marks.show_over([] as Array[Animal3D]), 1, "a z z z at the door of a home whose animals sleep inside")
	SleepMarks.at_door(marks, Vector3.INF)
	_eq(marks.show_over([] as Array[Animal3D]), 0, "none when they're out")
	# (The owner, 16 Dec: "each building should have only 1 zzz": a home's animals sleep under its door's one.)
	_check(FileAccess.get_file_as_string("res://scripts/world3d/sleep_marks.gd").contains("or a.housed:"),
		"a home's own animals have no z z z of their own")
	_check(FileAccess.get_file_as_string("res://scripts/world3d/building_fill.gd").contains("a.housed = true"),
		"and its animals know they are housed")
	marks.queue_free()
	AnimalBehaviour.night = was


func test_847_a_hen_now_and_then_leads_her_chicks_in_a_line() -> void:
	# Owner, 17 Dec: rare moments at a home, by chance, not all the time; at the Chicken Coop a hen walks out with
	# her chicks (accepted as it is; a hen's flap was tried and scrapped).
	HomeEvents._playing = 0
	for id: String in HomeEvents.rows():
		var row: Dictionary = HomeEvents.rows()[id]
		_check(float(row["chance"]) < 1.0 and float(row["every"][0]) >= 30.0, "%s's come by chance, now and then" % id)
		_check(not (row.get("moments", {}) as Dictionary).is_empty(), "%s names its moments" % id)
	var was_night := AnimalBehaviour.night
	var was_rain := AnimalBehaviour.rain
	AnimalBehaviour.night = false
	AnimalBehaviour.rain = 0.0
	var fill := _yard_of("chicken_coop")
	var mind := AnimalBehaviour.new(AnimalRig.of(Game.item_data("chicken")), 5, Vector2(14, 7))
	var mom := Animal3D.create(Game.item_data("chicken"), mind, Vector3(0.3, 0, 0.3), 0.8)
	mom.set_meta(BuildingFill.SPOT, Vector2(0.3, 0.3))
	fill.add_child(mom)
	fill.residents.append(mom)
	var events := fill.events()
	_check(events != null and events.start("chicks"), "a hen leads her chicks")
	var young := events.young()
	var row: Dictionary = HomeEvents.rows()["chicken_coop"]
	_check(young.size() >= int(row["count"][0]) and young.size() <= int(row["count"][1]), "her chicks come out")
	_check(fill.residents.size() == young.size() + 1, "they are in the yard with her")
	_eq(young[0].behaviour.leader, mind, "the first follows her")
	for k in range(1, young.size()):
		_eq(young[k].behaviour.leader, young[k - 1].behaviour, "each the one ahead")
	_check(not mind.tour.is_empty(), "she has a round to walk")
	for f in 600:   # (ten seconds of the yard)
		mind.update(1.0 / 60.0)
		for c in young:
			c.behaviour.update(1.0 / 60.0)
	var spread := 0.0
	for c in young:
		var lead := c.behaviour.leader
		var lead_at: Vector2 = c.behaviour.leader_from + lead.offset
		spread = maxf(spread, (lead_at - c.behaviour.offset).length() / maxf(c.behaviour.gap, 0.001))
	_check(spread < 3.0, "the line keeps together as she walks (%.1f gaps at most)" % spread)
	events.finish(false)
	_check(events.young().is_empty() and fill.residents.size() == 1 and mind.tour.is_empty(),
		"at its end the chicks go and she carries on")
	AnimalBehaviour.night = true
	_check(not events.start(), "never at night")
	AnimalBehaviour.night = false
	fill.free()
	AnimalBehaviour.night = was_night
	AnimalBehaviour.rain = was_rain


func test_848_staged_moments_walk_one_line_through_their_gateways() -> void:
	# claude/home-moments-staged-design-2026-12-17: a staged moment brings its own animals; they appear at the start
	# of one straight line through the home's gateways, and go at its end. The parade over the bridge's deck, the
	# lesson in and out of the kerb's two gates.
	HomeEvents._playing = 0
	var was_night := AnimalBehaviour.night
	var was_rain := AnimalBehaviour.rain
	AnimalBehaviour.night = false
	AnimalBehaviour.rain = 0.0
	var inside := Rect2(Vector2.ONE * BuildingSpec.YARD_INSET, Vector2(3, 3) - Vector2.ONE * BuildingSpec.YARD_INSET * 2.0)
	var pond := _yard_of("duck_pond")
	var f := BuildingSpec.pond_of(pond._spec)
	var mid := BuildingSpec.yard_spot(f, 3, 3)
	pond.set_water(Vector3(mid.x, 0.03, mid.y), Vector2(0.87, 1.13), null)
	_resident(pond, "duck", Vector2(1.44, 0.85))
	var paths := pond.paths()
	_eq(paths.gates.size(), 2, "the Duck Pond's kerb has its two gates")
	_check(PondPaths.gate_angles(f, Vector2i(3, 3)).size() == 2, "and its model leaves them open")
	var events := pond.events()
	_check(events.start("parade"), "the parade starts")
	var line: Dictionary = events._line
	for p: Vector2 in [line["s"], line["e"]]:
		_check(inside.has_point(p) and paths.on_bridge(p), "it starts and ends on the bridge's steps, in the yard")
	_check(absf((line["s"] as Vector2).y - paths.ends[0].y) < 0.01, "along the deck's middle line")
	_check(_walk(pond, events, 40.0), "it walks over and is gone")
	_check(events.start("lesson"), "the lesson starts")
	line = events._line
	var run: Vector2 = (line["e"] as Vector2) - (line["s"] as Vector2)
	for g in paths.gates:
		var t := (g - (line["s"] as Vector2)).dot(run.normalized())
		var off := ((line["s"] as Vector2) + run.normalized() * t).distance_to(g)
		_check(off < 0.02 and t > 0.0 and t < run.length(), "its line goes through each gate")
	for stop: Array in line["way"].slice(1, -1):
		var p: Vector2 = stop[0]
		_check(paths.in_water(p) and not paths.on_bridge(p, 0.1) and p.y > paths.c.y,
			"she swims about the open water in front of the bridge")
	_check(_walk(pond, events, 60.0), "the family swims in, about and out, and is gone")
	_eq(pond.residents.size(), 1 + _leaving(pond), "the pond keeps its own duck")
	pond.free()
	# (never more than a couple of homes at once, the farm over; and never at night)
	pond = _yard_of("chicken_coop")
	_resident(pond, "chicken", Vector2(0.8, 0.8))
	events = pond.events()
	HomeEvents._playing = HomeEvents.MOST_AT_ONCE
	_check(not events.start("chicks"), "the farm's cap holds")
	HomeEvents._playing = 0
	AnimalBehaviour.night = true
	_check(not events.start("chicks"), "never at night")
	pond.free()
	AnimalBehaviour.night = was_night
	AnimalBehaviour.rain = was_rain


func test_851_a_pig_bathes_in_its_own_trough_and_walks_back() -> void:
	# (owner, 22 Dec: "occasionally a pig will go in it and plop and wriggle in it": one of the yard's own)
	var was := [AnimalBehaviour.night, AnimalBehaviour.rain, AnimalBehaviour.hour]
	AnimalBehaviour.night = false
	AnimalBehaviour.rain = 0.0
	AnimalBehaviour.hour = 8.0
	var pen := _yard_of("pig_pen")
	var pig := _resident(pen, "pig", Vector2(1.6, 2.2))
	var far := _resident(pen, "pig", Vector2(0.5, 0.5))
	var life := YardLife.new(pen, 3)
	var w := pen.feature("wallow")
	var mid := BuildingSpec.yard_spot(w, 3, 3)
	_check(life.bathe([far, pig]), "a pig goes to bathe")
	_check(far.behaviour.tour.is_empty() and not pig.behaviour.tour.is_empty(), "the nearest one")
	_check(not life.bathe([far]), "one at a time")
	var bathed := false
	for k in 1500:
		pig.behaviour.update(0.03)
		pig.update(0.03)
		if pig.behaviour.in_trick():
			bathed = bathed or Vector2(pig.position.x, pig.position.z).distance_to(mid) < 0.12
	_check(bathed, "it wriggles in the middle of the trough")
	_check(pig.behaviour.tour.is_empty() and pig.behaviour.offset.length() < 40.0, "and is home again")
	pen.free()
	AnimalBehaviour.night = was[0]
	AnimalBehaviour.rain = was[1]
	AnimalBehaviour.hour = was[2]


func test_852_a_homes_yard_follows_the_hours() -> void:
	# (owner, 22 Dec: many in the early morning, few at peak noon, more again to the evening, none at night: one rule)
	_check(AnimalRig.out_at(8.0) >= 0.99 and AnimalRig.out_at(18.0) >= 0.99, "all out in the cool of the day")
	_check(AnimalRig.out_at(13.0) <= 0.35, "few at noon")
	_check(AnimalRig.rest_at(13.0) > AnimalRig.rest_at(8.0) and AnimalRig.rest_at(8.0) > 0.0,
		"and one at large lies down more in the heat")
	var was_hour := AnimalBehaviour.hour
	AnimalBehaviour.hour = 8.0
	_eq(YardLife.out_now(10), 10, "ten in the morning")
	AnimalBehaviour.hour = 13.0
	_eq(YardLife.out_now(10), 3, "three at noon")
	_eq(YardLife.out_now(2), 2, "a small home's few stay out")
	var pen := _yard_of("sheep_pen")
	for k in 6:
		var a := _resident(pen, "sheep", Vector2(0.6 + k * 0.3, 2.2))
		a.behaviour.shelter_at = Vector2(0, -20)
	var life := YardLife.new(pen, 3)
	life.call_by_hour(true)
	var inside := pen.residents.filter(func(a: Animal3D) -> bool: return a.behaviour.indoors).size()
	_eq(inside, 3, "seen at noon, the rest are already in")
	AnimalBehaviour.hour = 8.0
	life.call_by_hour(false)
	inside = pen.residents.filter(func(a: Animal3D) -> bool: return a.behaviour.called_in).size()
	_eq(inside, 2, "they come out one by one")
	pen.free()
	AnimalBehaviour.hour = was_hour


func test_862_a_horse_in_its_stall_shows_only_its_head_and_neck() -> void:
	# (owner, 22 Dec: "only the top part should be out right?")
	var spec := BuildingSpec.spec("horse_stable")
	var posts := YardLife.doorways(spec, Game.footprint("horse_stable"), 9)
	_check(posts.size() >= 3 and posts.all(func(p: Dictionary) -> bool: return p["stall"]), "a place at every stall")
	var tall := Animal3D.chest_of("horse", 0.4)
	_check(tall > 0.05 and tall < Animal3D.chest_of("horse", 2.0), "its head reaches further than its chest")


func test_854_no_animal_is_heavier_than_it_needs_to_be() -> void:
	# (owner, 22 Dec: lighter, the looks kept: a striped hen had 9456 triangles)
	var wild := int(DataFile.read("res://tools/content_rules.json")["animal"]["triangles"])
	for id: String in Game.item_order:
		if str(Game.items[id].get("kind", "")) != "animal" or not AssetRegistry.has_model(id):
			continue
		var model := AssetRegistry.instance(id)
		var mesh := Animal3D._first_mesh(model).mesh
		var n := 0
		for k in mesh.get_surface_count():
			n += mesh.surface_get_arrays(k)[Mesh.ARRAY_INDEX].size() / 3
		var most := 5800 if id.begins_with("royal_") else 3300
		if str(Game.items[id].get("family", "")) in Game.zoo.families():   # (stripes, a mane; few show at once)
			most = wild
		_check(n <= most, "%s has %d triangles" % [id, n])
		model.free()


func test_855_a_coat_sways_in_the_farms_wind_from_its_roots() -> void:
	# (owner, 22 Dec: hair that sways "slowly with wind", long hair most; a pig has none)
	var loose := {}
	for id: String in ["horse", "highland_cow", "sheep", "chicken", "pig"]:
		var model := AssetRegistry.instance(id)
		var mi := Animal3D._first_mesh(model)
		var most := 0.0
		var skin := 0
		var ends := 0
		for c: Color in mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
			skin += int(c.a <= 0.505)
			ends += int(c.a > 0.52)
			most = maxf(most, c.a * 2.0 - 1.0)
		loose[id] = most
		var weave: Variant = (mi.get_active_material(0) as ShaderMaterial).get_shader_parameter("weave")
		if id == "pig":
			_check(weave == null, "a pig's skin is bare")
		else:
			_check(weave != null and skin > 300 and ends > 300, "%s: a skin that stays, locks that sway" % id)
			_check(mi.mesh.surface_get_format(0) & BuildingFill.COAT_FORMAT != 0, "%s knows where its coat lies" % id)
		model.free()
	_check(loose["horse"] > loose["chicken"] * 1.5 and loose["horse"] > loose["sheep"], "a mane swings furthest")
	var code := FileAccess.get_file_as_string("res://shaders/master_solid.gdshader")
	_check(code.contains("gust.gdshaderinc") and code.contains("hair_lean("), "by the farm's one wind")


## A yard of building `id` on its own (3 by 3), for the moments' tests.
func _yard_of(id: String) -> BuildingFill:
	var fill := BuildingFill.new()
	fill.uid = 77
	fill._id = id
	fill._spec = BuildingSpec.spec(id)
	fill._fp = Vector2i(3, 3)
	add_child(fill)
	return fill


## One of the yard's own animals of `id`, standing at `spot`.
func _resident(fill: BuildingFill, id: String, spot: Vector2) -> Animal3D:
	var mind := AnimalBehaviour.new(AnimalRig.of(Game.item_data(id)), 5, Vector2(14, 7))
	var a := Animal3D.create(Game.item_data(id), mind, Vector3(spot.x, 0, spot.y), 0.8)
	a.set_meta(BuildingFill.SPOT, spot)
	fill.add_child(a)
	fill.residents.append(a)
	return a


## Runs the yard's staged moment up to `most` seconds; whether it ended by itself (each of its animals gone at its
## line's end).
func _walk(fill: BuildingFill, events: HomeEvents, most: float) -> bool:
	for k in int(most * 30.0):
		for a in fill.residents.duplicate():
			if is_instance_valid(a) and a.has_meta(&"staged"):
				a.behaviour.update(1.0 / 30.0)
				a.update(1.0 / 30.0)
		events.step(1.0 / 30.0, true)
		if not events.running():
			return true
	events.finish(false)
	return false


## The yard's staged animals still on their way out (their going plays out over the next moment).
func _leaving(fill: BuildingFill) -> int:
	return fill.residents.filter(func(a: Animal3D) -> bool: return a.has_meta(&"staged")).size()


## A change that says what it touched is looked at alone (22 Dec: one cow placed on a full farm looked at every mind).
func test_853_a_change_looks_only_at_the_animals_it_touched() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.set_objects([])
	var life := FarmLife.new()
	add_child(life)
	for k in 3:
		Game.add_object({"uid": 700 + k, "id": ["lamb", "cow", "cow"][k], "row": 4, "col": 4 + k * 3, "t": Game.now()})
	Game.objects_updated()
	await get_tree().process_frame
	var minds: Dictionary = life.get("_minds")
	_eq(minds.size(), 3, "a mind each")
	var kept: AnimalBehaviour = minds[701]["mind"]
	Game.add_object({"uid": 703, "id": "sheep", "row": 4, "col": 5, "t": Game.now()})
	Game.objects_updated(703)
	await get_tree().process_frame
	_check(minds.has(703) and minds[701]["mind"] == kept, "the new one has one, the others keep theirs")
	_check((minds[700]["mind"] as AnimalBehaviour).mother == minds[703]["mind"], "and the lamb beside it a mother")
	Game.remove_object(Game.object_by_uid(703))
	Game.objects_updated(703)
	await get_tree().process_frame
	_check(not minds.has(703), "sold: its mind goes")
	_check((minds[700]["mind"] as AnimalBehaviour).mother == null, "and the lamb is on its own again")
	Game.move_object(702, 9, 9)
	await get_tree().process_frame
	_eq(minds[702]["home"], life.call("_home", Game.object_by_uid(702)), "moved: it lives where it stands now")
	life.free()
	Game.reset_game()


func test_858_a_yard_has_fixed_places_to_lie_and_drink_and_animals_at_large_lie_down_too() -> void:
	# (owner, 22 Dec: "we can fix some places, only there an animal can sit"; "they can even drink also randomly")
	var was := [AnimalBehaviour.night, AnimalBehaviour.rain, AnimalBehaviour.hour]
	AnimalBehaviour.night = false
	AnimalBehaviour.rain = 0.0
	AnimalBehaviour.hour = 8.0
	for id in ["cow_shed", "sheep_pen", "chicken_coop", "horse_stable"]:
		var def := Game.catalog.get_def(id)
		var lengths: Array[Vector2] = []
		for k in 6:
			lengths.append(BuildingFill.size_of(def.holds()[0]))
		var fixed := []
		for seed_value in [3, 40]:
			var stood: Array = YardLife.crowd(BuildingSpec.spec(id, 1), Game.footprint(id), lengths, seed_value, 1)["stood"]
			# (one yard's second drinks and the next's eats; a stable's few big horses go to the troughs first)
			var does := stood.slice(0, 3).map(func(spot: Dictionary) -> String: return spot["habit"])
			_check(does.has("rest") or id == "horse_stable", "%s: one lies by the wall (%s)" % [id, does])
			_check(does.has("drink") or does.has("eat"), "%s: one is at a trough (%s)" % [id, does])
			for spot: Dictionary in stood:
				if spot["habit"] == "rest" and does[0] == "rest":
					fixed.append(spot["at"])
					break
		_check(fixed.size() < 2 or fixed[0] == fixed[1], "%s: its place is the same for every such home" % id)
	var mind := AnimalBehaviour.new(AnimalRig.of(Game.item_data("horse")), 5, Vector2(14, 7))
	var horse := Animal3D.create(Game.item_data("horse"), mind, Vector3.ZERO)
	add_child(horse)
	AnimalBehaviour.hour = 13.0
	var lay := 0
	var slid := 0
	for k in 6000:
		var before := mind.offset
		mind.update(0.1)
		horse.update(0.1)
		if mind.pose.lie > AnimalBehaviour.LYING:
			lay += 1
			slid += 1 if mind.offset != before else 0
	_check(lay > 300 and lay < 5000, "a horse at large lies down some of a hot noon (%d of 6000)" % lay)
	_eq(slid, 0, "and never slides along lying down")
	horse.afloat = true
	horse.update(0.1)
	_check(not mind.can_rest, "nobody lies down on the water")
	horse.free()
	AnimalBehaviour.night = was[0]
	AnimalBehaviour.rain = was[1]
	AnimalBehaviour.hour = was[2]


func test_859_no_two_animals_of_a_yard_share_ground() -> void:
	# (owner, 22 Dec: "I just hope the placement logic is sound, no weird overlap")
	var a := BodyBox.of(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	_check(a.crosses(BodyBox.of(Vector2(0.6, 0.0), 0.0, Vector2(1.0, 0.4))), "nose to tail too close they cross")
	_check(not a.crosses(BodyBox.of(Vector2(0.0, 0.5), 0.0, Vector2(1.0, 0.4))), "side by side they do not")
	_check(a.crosses(BodyBox.of(Vector2(0.0, 0.5), PI / 2.0, Vector2(1.0, 0.4))), "but one turned across does")
	var was := [AnimalBehaviour.night, AnimalBehaviour.rain, AnimalBehaviour.hour]
	AnimalBehaviour.night = false
	AnimalBehaviour.rain = 0.0
	AnimalBehaviour.hour = 8.0
	for id in ["cow_shed", "sheep_pen", "chicken_coop"]:
		var fill := _home_yard(id, 2)
		var shared := 0
		for step in 500:
			fill._life.step(0.1)
			for one in fill.residents:
				one.behaviour.update(0.1)
				one.update(0.1)
			if step % 5 == 0:
				shared += _sharing(fill)
		_check(shared <= 2, "%s: over a minute of strolls nobody walks or lies in another (%d)" % [id, shared])
		fill.free()
	AnimalBehaviour.night = was[0]
	AnimalBehaviour.rain = was[1]
	AnimalBehaviour.hour = was[2]


func _home_yard(id: String, level: int) -> BuildingFill:
	var fill := BuildingFill.new()
	fill.uid = 7
	fill._id = id
	fill._fp = Game.footprint(id)
	fill._spec = BuildingSpec.spec(id, level)
	fill.set_process(false)
	add_child(fill)
	var inside := {}
	for kind: String in Game.catalog.get_def(id).holds():
		inside[kind] = 3
	fill._show_residents({"id": id, "level": level, "inside": inside})
	return fill


func _sharing(fill: BuildingFill) -> int:
	var boxes: Array[BodyBox] = []
	for one in fill.residents:
		if not one.behaviour.indoors and not one.behaviour.posted:
			var ground := one.ground() * 0.9   # (a brush in passing is no overlap)
			boxes.append(BodyBox.of(Vector2(one.position.x, one.position.z), one.heading, ground))
	var out := 0
	for i in boxes.size():
		for j in i:
			out += int(boxes[i].crosses(boxes[j]))
	return out


func test_864_the_rooster_sits_on_the_ridge_and_never_on_the_weathervane() -> void:
	# (22 Dec: at level 5 he sat on the gold weathervane, a hand above the roof)
	var ridges := [1.15, 1.15, 1.57, 1.88, 1.97]
	for lv in range(1, 6):
		var fill := _home_yard("chicken_coop", lv)
		var model := BuildingModel.build(Game.item_data("chicken_coop"), Game.footprint("chicken_coop"), lv)
		add_child(model)
		var at := RoofPerch.of(fill, "chicken_coop", lv).ridge(model)
		_check(absf(at.y - float(ridges[lv - 1])) < 0.04, "level %d: on the ridge (%.2f)" % [lv, at.y])
		model.free()
		var again := RoofPerch.of(fill, "chicken_coop", lv).ridge(fill)
		_eq(again, at, "level %d: the next coop of this look is not measured again" % lv)
		fill.free()
	var body := Rect2(0.0, 0.0, 1.0, 1.0)
	var vane := PackedVector2Array([Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(0.68, 1.3), Vector2(0.75, 1.3)])
	var by := RoofPerch.ridge_of(vane, body)
	_check(by.y == 1.0 and absf(by.x - 0.71) > RoofPerch.VANE_ROOM, "clear of a vane where it would have sat (%s)" % by)
	_check(not RoofPerch.ridge_of(PackedVector2Array([Vector2(0.5, 2.0)]), body).is_finite(), "a mast alone is no ridge")


func test_865_a_full_yard_keeps_the_rooster_on_the_roof() -> void:
	var was := [AnimalBehaviour.night, AnimalBehaviour.rain, AnimalBehaviour.hour]
	AnimalBehaviour.night = false
	AnimalBehaviour.rain = 0.0
	AnimalBehaviour.hour = 10.0
	var fill := _home_yard("chicken_coop", 2)
	fill._show_residents({"id": "chicken_coop", "level": 2, "inside": {"chicken": 5, "rooster": 1}})
	var bird: Animal3D = fill.residents[-1]
	var spot := {"at": Vector2(bird.home.x, bird.home.z), "face": bird.behaviour.face, "habit": "", "sip": 1.0}
	_eq(fill.free_place(bird, spot), spot, "its own place while it is free")
	fill.residents[0].home = bird.home
	fill.residents[0].behaviour.face = bird.behaviour.face
	var other := fill.free_place(bird, spot)
	_check(other != spot, "another when it is taken")
	fill._life.set_places([] as Array[Dictionary])
	_eq(fill.free_place(bird, spot), {}, "and none when the yard is full")
	var roof := RoofPerch.of(fill, "chicken_coop", 2)
	roof.who = bird
	roof.way = RoofPerch.Way.SITS
	roof._spot = spot
	roof.step(0.1, null)
	_check(roof.way == RoofPerch.Way.SITS and roof._t > 0.0, "it stays up and looks again in a while")
	fill.free()
	AnimalBehaviour.night = was[0]
	AnimalBehaviour.rain = was[1]
	AnimalBehaviour.hour = was[2]


func test_866_a_yard_asked_again_answers_from_what_it_kept() -> void:
	# (22 Dec: homes with a doorway worked their places out again every time what was inside changed, 5 to 14 ms each)
	for id in ["cow_shed", "horse_stable", "sheep_pen", "pigpen", "chicken_coop"]:
		var sizes: Array[Vector2] = [Vector2(0.6, 0.28), Vector2(0.6, 0.28), Vector2(0.5, 0.25), Vector2(0.5, 0.25)]
		var spec := BuildingSpec.spec(id, 3)
		var first := YardLife.crowd(spec, Game.footprint(id), sizes, 11)
		var kept := YardLife._kept.size()
		var again := YardLife.crowd(BuildingSpec.spec(id, 3), Game.footprint(id), sizes, 11)
		_eq(YardLife._kept.size(), kept, "%s: nothing new to keep" % id)
		_check(first["stood"] == again["stood"] and first["places"] == again["places"], "%s: the same places" % id)
		var wide := sizes.duplicate()
		wide[0] = Vector2(0.9, 0.4)
		YardLife.crowd(spec, Game.footprint(id), wide, 11)
		_check(YardLife._kept.size() > kept, "%s: a bigger one first is another question" % id)


func test_860_a_rooster_flies_up_to_the_roof_and_every_bird_beats_its_wings() -> void:
	var was := [AnimalBehaviour.night, AnimalBehaviour.rain, AnimalBehaviour.hour]
	AnimalBehaviour.night = false
	AnimalBehaviour.rain = 0.0
	AnimalBehaviour.hour = 10.0
	var fill := _home_yard("chicken_coop", 2)
	fill._show_residents({"id": "chicken_coop", "level": 2, "inside": {"chicken": 5, "rooster": 1}})
	var roof := RoofPerch.of(fill, "chicken_coop")
	roof._ridge = Vector3(0.8, 1.2, 0.5)
	_check(RoofPerch.of(fill, "cow_shed") == null, "no roof but the coop's has its bird")
	var up := roof.go_up(null)
	if not up:   # (the rooster may stand in the doorway: then it is asked again when it does not)
		for one in fill.residents:
			one.behaviour.posted = false
		up = roof.go_up(null)
	_check(up and roof.who.item_id() == "rooster", "the rooster sets off")
	var widest := 0.0
	for step in 40:
		roof.step(0.05, null)
		roof.who.behaviour.update(0.05)
		roof.who.update(0.05)
		widest = maxf(widest, roof.who.behaviour.pose.wing)
	_check(widest > 0.8, "its wings beating (%.2f)" % widest)
	_check(roof.way == RoofPerch.Way.SITS and roof.who.position.distance_to(roof._ridge) < 0.05, "and sits on the ridge")
	AnimalBehaviour.night = true
	for step in 1600:
		roof.step(0.1, null)
		roof.who.behaviour.update(0.1)
	_check(roof.way == RoofPerch.Way.SITS and not roof.who.behaviour.indoors, "it sleeps the night up there")
	AnimalBehaviour.night = false
	AnimalBehaviour.rain = 0.6
	var bird := roof.who
	for step in 40:
		roof.step(0.05, null)
	_check(roof.way == RoofPerch.Way.HOME and bird.perch == 0.0 and not bird.behaviour.posted, "rain brings it down")
	fill.free()
	AnimalBehaviour.rain = 0.0
	for id in ["chicken", "duck", "turkey", "goose"]:
		var mind := AnimalBehaviour.new(AnimalRig.of(Game.item_data(id)), 3, Vector2(10, 5))
		mind.call("_enter", AnimalBehaviour.State.FLAP, 2.6)
		var beats := 0
		var last := 0.0
		for step in 124:
			mind.update(0.02)
			beats += int(mind.pose.beat < last and mind.pose.wing > 0.0)
			last = mind.pose.beat
			if step == 60:
				_eq(mind.pose.wing, 1.0, "%s has its wings wide open" % id)
		_check(beats >= 3 and beats <= 6, "%s beats them slowly round a few times (%d)" % [id, beats])
		_check(mind.pose.wing < 1.0, "and folds them away again")
	AnimalBehaviour.night = was[0]
	AnimalBehaviour.rain = was[1]
	AnimalBehaviour.hour = was[2]


func test_861_animals_placed_side_by_side_at_large_keep_out_of_each_other() -> void:
	# (owner, 23 Dec: a grazing horse had its nose in the next one's tail)
	var was := [AnimalBehaviour.night, AnimalBehaviour.rain, AnimalBehaviour.hour]
	AnimalBehaviour.night = false
	AnimalBehaviour.rain = 0.0
	AnimalBehaviour.hour = 9.0
	Game.reset_game()
	var herd: Array[Dictionary] = []
	for k in 6:
		herd.append({"uid": 900 + k, "id": "horse", "row": 2 + k / 3, "col": 2 + k % 3, "t": 0})
	herd.append({"uid": 950, "id": "horse", "row": 9, "col": 9, "t": 0})
	Game.set_objects(herd)
	var life := FarmLife.new()
	add_child(life)
	life.set_process(false)
	_check(is_inf(life.mind(950).face), "one with nobody near stands either way round")
	var shared := 0
	for step in 900:
		for k in 6:
			life.mind(900 + k).update(0.1)
		var boxes: Array[BodyBox] = []
		for k in 6:
			var mind := life.mind(900 + k)
			boxes.append(BodyBox.of(FarmLife._place(life._minds[900 + k], mind.offset), mind.face, life._size_of(900 + k)))
			for j in k:
				shared += int(boxes[k].crosses(boxes[j]))
	_eq(shared, 0, "six horses a tile apart never stand in one another")
	life.free()
	Game.reset_game()
	AnimalBehaviour.night = was[0]
	AnimalBehaviour.rain = was[1]
	AnimalBehaviour.hour = was[2]


func test_882_every_yard_with_a_water_trough_has_a_food_trough_across_from_it() -> void:
	# (owner, 23 Dec: "a food trough on the opposite side having the same interaction")
	var homes := {"chicken_coop": "chicken", "cow_shed": "cow", "sheep_pen": "sheep", "goat_pen": "goat",
		"rabbit_hutch": "rabbit", "pig_pen": "pig", "horse_stable": "horse", "nursery_barn": "calf"}
	for id: String in homes:
		var fp := Game.footprint(id)
		for size in range(1, Game.max_level(id) + 1):
			var spec := BuildingSpec.spec(id, size)
			var at := {}
			for f: Dictionary in spec["features"]:
				if str(f["type"]) in BuildingSpec.TROUGHS:
					at[f["type"]] = BuildingSpec.trough_at(f, fp.x, fp.y)
			_eq(at.size(), 2, "%s size %d has both troughs" % [id, size])
			_check(at["water_trough"].x < fp.x * 0.3 and at["food_trough"].x > fp.x * 0.7, "%s: one each side" % id)
			var food: Vector2 = at["food_trough"]
			var under := BuildingSpec.taken(spec, fp).filter(func(r: Rect2) -> bool: return r.has_point(food))
			_eq(under.size(), 1, "%s size %d: nothing else stands on its food trough" % [id, size])
			var sizes: Array[Vector2] = []
			for k in 10:
				sizes.append(BuildingFill.size_of(homes[id]))
			var did := {}
			for seed_value in 4:
				for spot in YardLife.places(spec, fp, [] as Array[Dictionary], sizes, seed_value):
					did[spot["habit"]] = true
					if spot["habit"] == "eat":
						_check(cos(spot["face"]) > 0.0, "%s: one eating faces the food trough" % id)
			_check(did.has("drink") and did.has("eat"), "%s size %d: some drink, some eat (%s)" % [id, size, did.keys()])
	var heap := FarmParts.feed_heap(Vector3.ZERO, Vector3(0.8, 0.2, 0.3), "hay")
	_check(heap.get_child_count() > 0, "its feed lies heaped in it")
	heap.free()


func test_883_an_animal_turns_as_a_body_does_head_first_and_the_small_are_quick() -> void:
	# (owner, 23 Dec: "the animals rotation and sitting are bad and heavy", "baby animals should be nimble")
	var took := {}
	for id: String in ["cow", "calf", "goat", "chicken", "chick"]:
		var mind := AnimalBehaviour.new(AnimalRig.of(Game.item_data(id)), 3, Vector2(20, 10))
		var a := Animal3D.create(Game.item_data(id), mind, Vector3.ZERO)
		add_child(a)
		a.heading = 0.0
		var most := 0.0
		var first := 0.0
		var steps := 0
		while absf(angle_difference(a.heading, 2.0)) > 0.05 and steps < 400:
			var was := a.heading
			a._come_round(2.0, Animal3D.TURN_RATE, 1.0 / 60.0)
			var by := absf(angle_difference(was, a.heading))
			first = by if steps == 0 else first
			most = maxf(most, by)
			steps += 1
		_check(first < most * 0.4, "%s gathers into its turn (%.3f, then %.3f)" % [id, first, most])
		took[id] = steps
		a.free()
	_check(took["calf"] < took["cow"] and took["chick"] < took["chicken"], "the young turn quicker (%s)" % took)
	_check(took["goat"] < took["cow"] and took["chick"] < 60, "and the small ones than the big (%s)" % took)
	var cow := AnimalRig.of(Game.item_data("cow"))
	var calf := AnimalRig.of(Game.item_data("calf"))
	_check(calf.num("nimble") > cow.num("nimble") and calf.num("speed") > cow.num("speed") * 1.5,
		"a calf is nimbler and faster on its feet than its mother")
	var lying := Animal3D.create(Game.item_data("cow"), null, Vector3.ZERO)
	add_child(lying)
	_check(lying._kneels(0.5) < -0.1 and lying._kneels(0.0) == 0.0 and lying._kneels(1.0) == 0.0,
		"a cow goes down on its knees first, and lies level")
	lying.free()


func test_887_goats_climb_their_stand_and_lie_down_on_it() -> void:
	# (owner, 23 Dec: the stone goat house, its door a goat's own size, and goats that lie up on the tables)
	var fp := Game.footprint("goat_pen")
	var tall := BuildingFill.height_of("goat")
	for size in range(1, Game.max_level("goat_pen") + 1):
		var spec := BuildingSpec.spec("goat_pen", size)
		var posts := YardLife.doorways(spec, fp, 9)
		var up := posts.filter(func(p: Dictionary) -> bool: return p.has("table"))
		_eq(up.size(), 2, "size %d: a goat on each of the two highest tables" % size)
		_check((up[0]["at"] as Vector3).y >= (up[1]["at"] as Vector3).y, "the highest first")
		_check(float((spec["door"] as Dictionary)["tall"]) > tall * 1.2, "a goat walks in at its door upright")
	var mind := AnimalBehaviour.new(AnimalRig.of(Game.item_data("goat")), 4, Vector2.ZERO)
	var was := [AnimalBehaviour.night, AnimalBehaviour.rain, AnimalBehaviour.hour]
	AnimalBehaviour.night = false
	AnimalBehaviour.rain = 0.0
	AnimalBehaviour.hour = 9.0
	mind.can_rest = true
	mind.posted = true
	mind.lounges = true
	var lay := 0
	for step in 3000:
		mind.update(0.1)
		lay += int(mind.pose.lie >= 1.0)
	_check(lay > 600 and lay < 2900, "up there it lies down for spells, and stands (%d of 3000)" % lay)
	_eq(mind.offset, Vector2.ZERO, "and never walks off its table")
	AnimalBehaviour.night = was[0]
	AnimalBehaviour.rain = was[1]
	AnimalBehaviour.hour = was[2]


func test_888_a_yard_is_never_still_its_rabbits_least_of_all() -> void:
	# (owner, 23 Dec: "I don't see any rabbit animation in the rabbit house". Every place of its yard counted as the
	# wrong size for one so small, and an animal settled at its place never did its trick, in any home.)
	var was := [AnimalBehaviour.night, AnimalBehaviour.rain, AnimalBehaviour.hour]
	AnimalBehaviour.night = false
	AnimalBehaviour.rain = 0.0
	AnimalBehaviour.hour = 9.0
	Game.reset_game()
	for h: Array in [["rabbit_hutch", "rabbit"], ["goat_pen", "goat"], ["cow_shed", "cow"]]:
		var o := {"uid": 960 + Game.objects.size(), "id": h[0], "row": 0, "col": 0, "level": 1, "inside": {h[1]: 9},
			"t": Game.now()}
		Game.objects.append(o)
		var root := Node3D.new()
		add_child(root)
		var fill := BuildingFill.create(o, root)
		root.add_child(fill)
		fill.set_process(false)
		var tricks := 0
		var walks := 0
		var doing := {}
		for step in 4800:   # (four minutes: a goat's trick comes about once in one, and two were once missed)
			fill._life.step(0.05)
			for a in fill.residents:
				a.behaviour.update(0.05)
				a.update(0.05)
				var now := [a.behaviour.in_trick(), a.behaviour.state == AnimalBehaviour.State.WALK]
				var before: Array = doing.get(a, [false, false])
				tricks += int(now[0] and not before[0])
				walks += int(now[1] and not before[1])
				doing[a] = now
		_check(tricks >= 2, "%s: they do their tricks at home (%d in four minutes)" % [h[0], tricks])
		if h[1] == "rabbit":
			_check(walks >= 16, "the rabbits are up and about (%d hops off in four minutes)" % walks)
		root.free()
	Game.reset_game()
	AnimalBehaviour.night = was[0]
	AnimalBehaviour.rain = was[1]
	AnimalBehaviour.hour = was[2]
	_check(AnimalTrick.any_of("rabbit", 0.1) != AnimalTrick.any_of("rabbit", 0.9), "a rabbit knows two")
	_check(AnimalTrick.any_of("cow", 0.9) == AnimalTrick.of("cow"), "a cow its one")


func test_893_the_trick_there_is_room_for_is_the_one_done() -> void:
	# (a yard asked whether there was room for a family's first trick, and then any of its tricks was done)
	var spin := {"name": "spins", "seconds": 1.0, "moves": {"spin": [[0, 0], [1, 1]]}}
	var nod := {"name": "nods", "seconds": 1.0, "moves": {"head": [[0, 0], [0.5, 1], [1, 0]]}}
	_check(AnimalTrick.sweeps(spin) and not AnimalTrick.sweeps(nod), "one of the two needs room")
	var was := [AnimalBehaviour.night, AnimalBehaviour.rain]
	AnimalBehaviour.night = false
	AnimalBehaviour.rain = 0.0
	Game.reset_game()
	var o := {"uid": 960, "id": "rabbit_hutch", "row": 0, "col": 0, "level": 1, "inside": {"rabbit": 9}, "t": Game.now()}
	Game.objects.append(o)
	var root := Node3D.new()
	add_child(root)
	var fill := BuildingFill.create(o, root)
	root.add_child(fill)
	fill.set_process(false)
	var rabbit := AnimalTrick.of("rabbit")
	var knew: Array = rabbit.get("more", [])
	rabbit["more"] = [spin, spin, spin, nod]
	var at: Vector3 = fill.residents[0].position
	var done := {}
	for a in fill.residents:   # (all in one spot: no room to turn for any)
		a.position = at
	for go in 200:
		for a in fill.residents:
			a.behaviour._trick = {}
			a.behaviour.noticed = 0.0
			a.behaviour.state = AnimalBehaviour.State.IDLE
		if fill._life.perform():
			for a in fill.residents:
				if not a.behaviour._trick.is_empty():
					done[a.behaviour._trick["name"]] = true
	_check(done.has("nods"), "crowded, they do what takes no room (%s)" % [done.keys()])
	_check(not done.has("spins"), "and never the one that would sweep through the next")
	rabbit["more"] = knew
	root.free()
	Game.reset_game()
	AnimalBehaviour.night = was[0]
	AnimalBehaviour.rain = was[1]


func test_900_an_animal_nobody_sees_costs_little_and_keeps_its_day() -> void:
	# Owner, 24 Dec (a farm twice as large): one on screen thinks as it is posed, the rest in turns, so what a frame
	# costs goes by what is on screen; and scrolling to one never finds it behind its time.
	var life := FarmLife.new()
	var minds := {}
	for k in 120:
		minds[k] = {"mind": AnimalBehaviour.new(AnimalRig.of(Game.item_data("cow")), k, Vector2(14, 7)),
			"home": Vector2(k % 12, k / 12)}
	life.set("_minds", minds)
	life.drawn = true
	var most := 0
	var waited := 0.0
	for f in 90:
		var before := life.now
		life._process_timed(1.0 / 30.0)
		var thought := 0
		for m: Dictionary in minds.values():
			var it := m["mind"] as AnimalBehaviour
			thought += int(it.thought_at > before)
			waited = maxf(waited, life.now - it.thought_at)
		most = maxi(most, thought)
	_check(most <= 10, "of 120 nobody sees, a few think in any frame (%d)" % most)
	_check(waited <= FarmLife.UNSEEN_STEP * 1.5, "and none waits long (%.2f s)" % waited)
	var was_night := AnimalBehaviour.night
	AnimalBehaviour.night = true
	for f in 30 * 20:
		life._process_timed(1.0 / 30.0)
	var asleep := 0
	for m: Dictionary in minds.values():
		asleep += int((m["mind"] as AnimalBehaviour).state == AnimalBehaviour.State.SLEEP)
	_check(asleep >= 80, "night falls on them too: scrolled to, they are asleep already (%d of 120)" % asleep)
	var slow := AnimalBehaviour.new(AnimalRig.of(Game.item_data("cow")), 5, Vector2(14, 7))
	for k in 40:
		slow.catch_up((k + 1) * FarmLife.UNSEEN_STEP)
		_check(slow.offset.length() <= 14.0 * 1.01, "a long step never carries it off its ground")
	AnimalBehaviour.night = was_night
	_eq(slow.pose.time, 20.0, "all the time that passed is lived, however long the steps")
	life.free()


func test_901_only_the_animals_near_the_view_are_looked_at() -> void:
	# The rest cost a frame nothing at all; one whose middle is just off the screen is still seen, for half of it is on.
	var objects := Objects3D.new()
	var cam := Camera3D.new()
	add_child(cam)
	IsoProjection.aim(cam, Vector2(0.0, 60.0 * FarmGrid.TILE_H / 2.0), 1.0, 720.0)   # (the middle of a farm of 60)
	for k in 100:
		var a := Animal3D.new()
		a.home = Vector3((k % 10) * 6 + 3, 0, (k / 10) * 6 + 3)
		objects._views[k] = {"node": a}
	objects._list_animals()
	objects._find_near(cam)
	_check(objects._near.size() > 0 and objects._near.size() < 40, "of 100 across a big farm, those near the view (%d)"
		% objects._near.size())
	for a in objects._animals:
		_check(objects._near.has(a) or not cam.is_position_in_frustum(a.home), "none in view is left out")
	IsoProjection.aim(cam, Vector2(0.0, 60.0 * FarmGrid.TILE_H / 2.0), 0.05, 720.0)
	objects._find_near(cam)
	_eq(objects._near.size(), 100, "zoomed out in the same frame to see the whole farm, all of them")
	for a in objects._animals:
		a.free()
	objects.free()
	cam.free()


## Owner, 24 Dec (120 frames a second): a faster screen asks no more of the animals.
func test_904_an_animal_is_posed_as_often_on_a_faster_screen() -> void:
	for at: Array in [[30.0, 1], [60.0, 1], [90.0, 1], [120.0, 2], [144.0, 2], [240.0, 4]]:
		_eq(Animal3D.pace_at(at[0]), at[1], "at %d frames a second" % int(at[0]))
	var was := Animal3D.pace
	for seen: int in [1, 16, 40, 200]:
		Animal3D.pace = 1
		var plain := Animal3D.stride_for(seen)
		Animal3D.pace = 2
		_eq(Animal3D.stride_for(seen), plain * 2, "%d on screen: twice the frames, the same time" % seen)
	Animal3D.pace = was


## A rabbit goes by a hop of its own (owner, 26 Dec: it had a cow's walk lifted up and down, "stiff and heavy"): both
## hind feet push off together, it is off the ground for the game's part of the hop, and a hop carries it some way.
func test_964_a_rabbit_hops_and_does_not_walk() -> void:
	for id: String in Animal3D.stride_kinds():
		if not id.ends_with("rabbit"):
			continue
		var model := AssetRegistry.instance(id)
		var mi := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D   # not-ui (a class)
		var length := AnimalBones.box_of(mi).size.x
		var hop := Animal3D.measure_stride(id)
		_check(hop > length * 0.4 and hop < length * 1.5, "%s: a hop of %.2f of its length" % [id, hop / length])
		model.free()
	var mind := AnimalBehaviour.new(AnimalRig.of(Game.item_data("rabbit")), 3, Vector2(400, 400))
	mind.offset = Vector2.ZERO
	mind._target = Vector2(390, 0)
	mind._enter(AnimalBehaviour.State.WALK, 60.0)
	var up := 0
	var down := 0
	for k in 240:
		mind.update(1.0 / 60.0)
		if mind.pose.hop > 0.05:
			up += 1
			_check(mind.pose.gait < AnimalBehaviour.HOP_AIR, "in the air only in the hop's part of the air")
		else:
			down += 1
	_check(up > 40 and down > 80, "it hops, with a breath on the ground between (%d up, %d down)" % [up, down])


func test_314_animal_shades_are_one_batch_that_follows_them_and_frees_their_slots() -> void:
	var sun := ContactShades.sun_light
	ContactShades.sun_light = 0.0   # (a low sun gives each a second, long one)
	var farm := Node3D.new()
	add_child(farm)
	var animals: Array[Animal3D] = []
	for k in 3:
		var a := Animal3D.create(Game.items["cow"], null, Vector3(2 + k * 2, 0, 3))
		farm.add_child(a)
		a.update(0.016)
		animals.append(a)
	var batch := ContactShades.of(animals[0])
	await get_tree().process_frame
	_eq(batch.get_parent(), farm, "one batch, under the farm")
	_eq(farm.find_children("*", "ContactShades", false, false).size(), 1, "and only one")
	var slot := animals[1]._shade_slot
	var at := batch.where_of(slot)
	_check(Vector2(at.x - 4.0, at.z - 3.0).length() < 0.6, "its shade is under it: %s" % at)
	_check(batch.strength_of(slot) > 0.3, "and shows (%.2f)" % batch.strength_of(slot))
	animals[1].visible = false
	_eq(batch.strength_of(slot), 0.0, "a hidden cow's shade hides")
	animals[1].free()
	_check(batch.take() == slot, "a cow that leaves gives its slot to the next")
	farm.free()
	ContactShades.sun_light = sun


## Without real shadows (mid and low graphics) an animal in the sun has a second shade, on the side away from it.
func test_967_a_low_sun_gives_an_animal_a_second_shade() -> void:
	var sun := ContactShades.sun_light
	var cast := ContactShades.sun_cast
	ContactShades.sun_light = 1.0
	ContactShades.sun_cast = Vector3(0.0, 0.0, 2.0)
	Quality._level = "mid"
	var farm := Node3D.new()
	add_child(farm)
	var cow := Animal3D.create(Game.items["cow"], null, Vector3(2, 0, 3))
	farm.add_child(cow)
	cow.update(0.016)
	var batch := ContactShades.of(cow)
	_check(cow._sun_slot >= 0 and cow._sun_slot != cow._shade_slot, "a slot of its own")
	_check(batch.where_of(cow._sun_slot).z > batch.where_of(cow._shade_slot).z + 0.1, "it lies away from the sun")
	farm.free()
	Quality._level = ""
	ContactShades.sun_light = sun
	ContactShades.sun_cast = cast


func test_996_an_animal_is_posed_again_once_it_would_show() -> void:
	# (owner, 30 Dec: the animals' animations "lighter and streamlined w/o losing the current look and feel")
	var cow := Animal3D.create(Game.item_data("cow"), null, Vector3.ZERO)
	add_child(cow)
	cow.update(0.02)
	var px := Animal3D._eye_px
	Animal3D._eye_px = 100.0
	var here := cow.position
	var body := cow._body_at
	cow._file_bones.shifted = 0.001
	var frame := 1.0 / 60.0
	_eq(cow._turns_unseen(here, cow.heading, body, frame, frame), Animal3D.HARDLY_MOST,
		"a breath of a tenth of a pixel waits")
	cow._file_bones.shifted = 0.05
	_eq(cow._turns_unseen(here, cow.heading, body, frame, frame), 1, "a head going down is posed every turn")
	cow._file_bones.shifted = 0.0
	_eq(cow._turns_unseen(here - Vector3(0.02, 0, 0), cow.heading, body, frame, frame), 1, "and so is a walk")
	_eq(cow._turns_unseen(here - Vector3(0.004, 0, 0), cow.heading, body, frame, frame * 4.0), 1,
		"a slow one is posed at every turn when its turns come seldom")
	Animal3D._eye_px = 300.0
	_eq(cow._turns_unseen(here, cow.heading, body, frame, frame), Animal3D.HARDLY_MOST - 1, "close up it waits less")
	Animal3D._eye_px = px
	cow.free()
