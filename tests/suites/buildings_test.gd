extends TestSuite
## Placing, moving and rotating things, land expansion, and FarmVille's animal buildings.
const CLASH := 0.03   # tiles: two yard parts touching this much or less are side by side (test 843)


func test_10_place_and_move_objects() -> void:
	var g := _farm()
	_check(g.buy_and_place("chicken", 8, 8), "buy a chicken")
	_eq(g.coins, Balance.i("economy.start_coins") - 120, "chicken price")
	_check(not g.can_place("chicken", 8, 8), "can't stack on another object")
	_check(not g.can_place("chicken", 1, 1), "can't place on the farmhouse")
	_check(not g.can_place("chicken", 5, 4), "can't place on planted crops")
	_check(not g.can_place("chicken", 12, 0), "can't place off the farm")
	var uid := int(g.object_at(g.index_of(8, 8))["uid"])
	_check(g.move_object(uid, 11, 11), "move it")
	_check(g.object_at(g.index_of(8, 8)).is_empty(), "old tile is free")
	_eq(int(g.object_at(g.index_of(11, 11))["uid"]), uid, "new tile holds it")
	_check(not g.field.plow(g.index_of(11, 11)), "can't plow under an object")
	_done(g)






func test_11_shelter_fill_collect_upgrade() -> void:
	var g := _farm()
	g.coins = 100000
	_check(not g.buy_and_place("chicken_coop", 8, 8), "coop locked at level 1")
	g.add_xp(g.xp_for_level(4))
	_check(g.buy_and_place("chicken_coop", 8, 8), "buy coop at level 4")
	for c in 3:
		_check(g.buy_and_place("chicken", 11, c), "buy chicken %d" % c)
	var coop := g.object_at(g.index_of(8, 8))
	var uid := int(coop["uid"])
	_eq(g.homes.fill_building(uid), 6, "3 bought + 3 starter chickens move in")
	_eq(g.inside_total(coop), 6, "coop holds six")
	_eq(g.homes.loose_matching(coop), 0, "no loose chickens left")
	_check(g.collect(uid).is_empty(), "not ready straight away")
	_skip(g, 86400)
	_eq(g.collect(uid)["coins"], 240, "6 chickens x 40 coins")
	_needs_met(g, coop)
	_check(not g.land.upgrade_building(uid), "can't expand without materials")
	for m in GameState.basic_parts:
		g.parts[m] = 10
	_check(g.land.upgrade_building(uid), "expand with 10 bricks, nails and boards")
	_eq(g.capacity(coop), 40, "Big Chicken Coop holds 40")
	_eq(g.size_name(coop), "Big Chicken Coop", "its second size, of FarmVille's five")
	_eq(g.building_def("chicken_coop").max_level(), 5, "a coop grows to Super")
	_eq(int(g.parts["bricks"]), 0, "materials used up")
	_done(g)






func test_792_the_barn_expands_to_the_big_barn_when_everything_is_ticked() -> void:
	var g := _farm()
	g.xp = g.xp_for_level(20)
	g.coins = 100000
	var barn := g.storage.barn()
	var uid := int(barn["uid"])
	var held := g.storage.barn_capacity()
	_check(not g.buildings.can_expand(barn).ok(), "without materials it can't")
	_check(g.buildings.can_expand(barn).text != "", "and says why (%s)" % g.buildings.can_expand(barn).text)
	for m in g.land.expansion_needs(barn):
		g.parts[m] = int(g.land.expansion_needs(barn)[m])
	_check(g.buildings.can_expand(barn).ok(), "every material and the coins ticked: the Barn can expand (tester, 10 Dec)")
	var grew: Array[int] = []
	g.building_upgraded.connect(func(at: int, _level: int) -> void: grew.append(at))
	_check(g.land.upgrade_building(uid), "Expand answers")
	_skip(g, 7 * 86400)
	g.builds.finish_due()
	_eq(g.level_of(g.object_by_uid(uid)), 2, "grown a size once its build time is up")
	_eq(g.size_name(g.object_by_uid(uid)), "Big Barn", "the Big Barn")
	_eq(grew, [uid] as Array[int], "grown as a size, not as a crafting building's star")
	_check(g.storage.barn_capacity() > held, "and it holds more (%d, was %d)" % [g.storage.barn_capacity(), held])
	_done(g)


func test_12_every_expansion_needs_its_level_gems_skip_only_the_coins() -> void:
	var g := _farm()
	g.coins = 100000
	g.gems = 20
	_check(not g.land.expand(false), "coins need level 5")
	_check(not g.land.expand(true), "and so do gems: they never skip the level")
	_eq(g.gems, 20, "nothing spent")
	g.xp = g.xp_for_level(int(g.land.next_expansion()["level"]))
	_check(g.land.expand(true), "at its level, gems expand (no coins asked)")
	_eq(g.farm_size, 14, "farm grew to 14")
	_eq(g.gems, 10, "10 gems spent")
	_check(g.can_place("chicken", 13, 13), "new land is usable")
	_done(g)






func test_13_old_12x12_saves_migrate() -> void:
	var g := _farm()
	var old: Array = []
	for k in 144:
		old.append({"state": "grass"})
	old[5 * 12 + 7] = {"state": "plowed"}
	var wide: Array = SaveMigrations.widen_old_grid(old)
	_eq(wide.size(), GameState.MAX_SIZE * GameState.MAX_SIZE, "widened size")
	_eq(wide[g.index_of(5, 7)]["state"], "plowed", "plot keeps its row and column")
	_done(g)






func test_38_stable_is_built_from_a_frame_with_materials() -> void:
	var g := _farm()
	g.coins = 1000000
	g.xp = g.xp_for_level(12)
	_check(g.buy_and_place("horse_stable", 8, 8), "stable frame placed")
	var st := g.object_at(g.index_of(8, 8))
	var uid := int(st["uid"])
	_check(g.under_construction(st), "it arrives as a frame")
	_check(not g.is_ready(st), "a frame never produces")
	g.place_somewhere("horse")
	_eq(g.homes.fill_building(uid), 0, "can't move horses into a frame")
	_eq(g.land.add_materials(uid), 0, "nothing to add with no materials")
	g.parts["bricks"] = 4
	_eq(g.land.add_materials(uid), 4, "adds the 4 bricks held")
	_eq(int(g.land.construction_needs(st)["bricks"]), 6, "6 bricks still missing")
	_all_materials(g, 10)
	g.land.add_materials(uid)
	_check(not g.under_construction(st), "finished once every material is in")
	_eq(int(g.parts["harnesses"]), 0, "harnesses used")
	_eq(int(g.parts["bricks"]), 4, "spare bricks kept (4 were already in)")
	_eq(g.homes.fill_building(uid), 1, "the horse moves in")
	_done(g)






func test_39_stable_horses_daily_stallion_brings_foals() -> void:
	var g := _farm(true)
	g.coins = 1000000
	g.xp = g.xp_for_level(12)
	g.buy_and_place("horse_stable", 8, 8)
	var st := g.object_at(g.index_of(8, 8))
	var uid := int(st["uid"])
	_all_materials(g, 10)
	g.land.add_materials(uid)
	for k in 4:
		g.place_somewhere("horse")
	var day := g.cycle_of(st)   # (the stable's day: FarmVille's was 24 h, ours a sixth of it: owner, 12 Dec)
	_eq(g.cycle_of(g.objects.filter(func(o): return o["id"] == "horse")[0]), 3 * day, "a loose horse takes 3 stable days")
	_check(day <= 86400, "horses in the stable are ready within a day")
	g.homes.fill_building(uid)
	# No stallion: no foals, ever.
	for d in 20:
		_skip(g, day)
		g.collect(uid)
	_eq(_count(g, "foal"), 0, "no stallion, no foals")
	# With a stallion: foals arrive, and he takes no space.
	g.place_somewhere("stallion")
	var inside_before := g.inside_total(st)
	g.homes.fill_building(uid)
	_check(g.has_inside(st, "stallion"), "stallion moved in")
	_eq(g.inside_total(st), inside_before, "the stallion doesn't take a space")
	g.place_somewhere("stallion")
	g.homes.fill_building(uid)
	_eq(int(st["inside"]["stallion"]), 1, "only one stallion lives inside")
	for d in 40:
		_skip(g, day)
		g.collect(uid)
	_check(_arrived(g, "foal") > 0, "foals were born, into the Barn or the inbox (%d)" % _arrived(g, "foal"))
	_eq(_count(g, "foal"), 0, "never dropped on the farm")
	_check(g.farmhands + g.arborists > 0, "harvests gave farmhands or arborists")
	_done(g)






func test_40_dairy_bull_brings_calves_and_fertilizer() -> void:
	var g := _farm(true)
	g.coins = 1000000
	g.xp = g.xp_for_level(6)
	_check(g.buy_and_place("cow_shed", 8, 8), "Dairy Farm bought outright, no frame")
	var dairy := g.object_at(g.index_of(8, 8))
	var uid := int(dairy["uid"])
	_check(not g.under_construction(dairy), "no construction needed")
	for k in 3:
		g.place_somewhere("cow")
	g.place_somewhere("bull")
	g.homes.fill_building(uid)
	_check(g.has_inside(dairy, "bull"), "the bull lives inside")
	_eq(g.inside_total(dairy), 4, "4 cows take spaces; the bull doesn't")
	for d in 40:
		_skip(g, 86400)
		g.collect(uid)
	_check(_arrived(g, "calf") > 0, "calves were born, into the Barn or the inbox (%d)" % _arrived(g, "calf"))
	_check(g.fertilizer_bags > 0, "harvests left fertilizer")
	# A fertilizer bag is used before coins.
	var i := _free(g)
	if g.is_occupied(i):
		i = g.index_of(7, 4)
	if g.field.phase(i) != GameState.Phase.PLOWED:
		g.field.plow(i)
	g.field.plant(i, "strawberries")
	var coins := g.coins
	var bags := g.fertilizer_bags
	_check(g.field.fertilize(i), "fertilize")
	_eq(g.coins, coins, "no coins spent while a bag is held")
	_eq(g.fertilizer_bags, bags - 1, "a bag was used")
	_done(g)






func test_41_nursery_raises_babies_into_adults() -> void:
	var g := _farm()
	g.coins = 1000000
	g.xp = g.xp_for_level(8)
	_check(g.buy_and_place("nursery_barn", 8, 8), "nursery frame placed")
	var n := g.object_at(g.index_of(8, 8))
	var uid := int(n["uid"])
	_all_materials(g, 10)
	g.land.add_materials(uid)
	_check(not g.under_construction(n), "nursery finished")
	g.place_somewhere("calf")
	g.place_somewhere("foal")
	_eq(g.homes.fill_building(uid), 2, "a calf and a foal move in")
	# Harvesting raises nobody: babies grow on Animal Feed poured into the trough (RaisingSystem).
	for d in 5:
		_skip(g, 86400)
		g.collect(uid)
	_eq(g.raising.babies(n), ["calf", "foal"], "harvests alone raise nobody; oldest first")
	var need := g.raising.need_each()
	_eq(g.raising.room(n), 2 * need, "the trough takes what two babies need")
	g.nurture.supplies["animal_feed"] = need + 3
	_eq(g.raising.pour(uid), ["Cow"], "enough for one: the oldest, the calf, grows up")
	_eq(g.raising.trough(n), 3, "the rest stays in the trough")
	_check(g.social.inbox.any(func(m: Dictionary) -> bool: return m["give"]["id"] == "cow"), "the cow waits in the inbox")
	_eq(g.raising.babies(n), ["foal"], "the foal is next")
	_eq(g.raising.room(n), need - 3, "the trough takes only what the foal still needs")
	g.nurture.supplies["animal_feed"] = 100
	_eq(g.raising.pour(uid), ["Horse"], "the foal grows into a horse")
	_eq(g.nurture.has_supply("animal_feed"), 100 - (need - 3), "no feed poured past what was needed")
	_eq(g.inside_total(n), 0, "the babies left the nursery")
	_eq(g.raising.room(n), 0, "an empty nursery's trough takes nothing")
	_eq(g.raising.pour(uid), [], "and pouring does nothing")
	# Outside the nursery, babies never grow.
	g.place_somewhere("calf")
	for d in 10:
		_skip(g, 86400)
	_eq(_count(g, "calf"), 1, "a calf outside stays a calf")
	_done(g)






func test_42_coop_mystery_eggs_follow_breeds() -> void:
	var g := _farm(true)
	Balance.override("limited.rare_share", 0.0)   # (no rare eggs here: this is about the breeds' colours)
	g.coins = 1000000
	g.xp = g.xp_for_level(4)
	g.buy_and_place("chicken_coop", 8, 8)
	var coop := g.object_at(g.index_of(8, 8))
	var uid := int(coop["uid"])
	coop["level"] = 3
	coop["inside"] = {"chicken": 40, "brown_chicken": 20}
	coop["t"] = g.now()
	for d in 40:
		_skip(g, 86400)
		g.collect(uid)
	var total := 0
	for colour in g.mystery.mystery_eggs:
		total += int(g.mystery.mystery_eggs[colour])
		_check(colour == "white" or colour == "brown", "egg colours match the breeds (got %s)" % colour)
	_check(total >= 4, "60 chickens find eggs regularly (%d in 40 days)" % total)
	var colour: String = "white" if int(g.mystery.mystery_eggs.get("white", 0)) > 0 else "brown"
	var before := int(g.mystery.mystery_eggs[colour])
	var prize := g.mystery.open_mystery_egg(colour)
	_check(prize != "", "opening an egg gives a prize (%s)" % prize)
	_eq(int(g.mystery.mystery_eggs[colour]), before - 1, "the egg is used up")
	_eq(g.mystery.open_mystery_egg("golden"), "", "can't open an egg you don't have")
	Balance.reload()
	_done(g)






func test_43_expansions_cost_materials_and_follow_farmville_sizes() -> void:
	var g := _farm()
	g.coins = 1000000
	g.xp = g.xp_for_level(12)
	g.buy_and_place("horse_stable", 8, 8)
	var st := g.object_at(g.index_of(8, 8))
	var uid := int(st["uid"])
	_all_materials(g, 1000)
	g.land.add_materials(uid)
	var sizes: Array[int] = [g.capacity(st)]
	_needs_met(g, st)
	while g.land.upgrade_building(uid):
		sizes.append(g.capacity(st))
		_needs_met(g, st)
	_eq(sizes, [20, 25, 30, 35, 40] as Array[int], "a stable grows by fives, four times (FarmVille's)")
	_check(not g.land.can_expand(st), "no expansion past full size")
	_eq(g.cycle_of(st), int(g.item_data("horse_stable")["cycle_seconds"]), "expanding doesn't change timing")
	_eq(g.building_def("chicken_coop").capacities(), [20, 40, 60, 80, 100] as Array[int],
		"Chicken Coop, Big, Huge, Giant, Super")
	for id: String in ["cow_shed", "sheep_pen", "goat_pen", "rabbit_hutch", "duck_pond", "nursery_barn", "pig_pen"]:
		_eq(g.building_def(id).capacities(), [20, 30, 40] as Array[int], "%s: 20, 30, 40" % id)
	_done(g)






## The animal homes' finer sizes cost no more in all than the two they replaced: a home counts as one upgrade
## when it is full and a share of one on the way (the price climb and wear), each step pays the same XP, and
## every step's stars can be earned with animals a farm of that level can buy for coins.
func test_695_a_full_home_is_one_upgrade_and_its_stars_can_be_earned() -> void:
	var g := _farm()
	g.coins = 100000000
	g.xp = g.xp_for_level(12)
	g.buy_and_place("horse_stable", 8, 8)
	var st := g.object_at(g.index_of(8, 8))
	_all_materials(g, 1000)
	g.land.add_materials(int(st["uid"]))
	var shares: Array[float] = [g.land.upgrades_owned()]
	var paid: Array[int] = []
	_needs_met(g, st)
	var xp := g.xp
	while g.land.upgrade_building(int(st["uid"])):
		shares.append(g.land.upgrades_owned())
		paid.append(g.xp - xp)
		_needs_met(g, st)
		xp = g.xp
	_eq(shares, [0.0, 0.25, 0.5, 0.75, 1.0] as Array[float], "a stable's four steps make one upgrade")
	_eq(paid, [Balance.i("upgrade.size_xp"), Balance.i("upgrade.size_xp"), Balance.i("upgrade.size_xp"),
		Balance.i("upgrade.size_xp")] as Array[int], "and each pays the same XP")
	_check(is_equal_approx(g.wear._pace(st), 1.0 + Balance.f("wear.size_faster")), "a full home wears as one size grown")
	_eq(g.building_def("barn").grown(3), 2.0, "another building still counts each size")
	for id: String in g.item_order:
		var def := g.building_def(id)
		if def == null or not def.one_when_full():
			continue
		var caps := def.capacities()
		for n in range(1, caps.size()):
			_check(caps[n] > caps[n - 1], "%s holds more at size %d" % [id, n + 1])
			var need: Dictionary = def.size(n + 1).get("requires", {})
			for group: String in need.get("stars", {}):
				var can := 0
				for animal: String in g.item_order:
					var it := g.item_data(animal)
					if g.mastery.in_group(animal, group) and int(it.get("cost", 0)) > 0 \
							and not bool(it.get("limited", false)) and not bool(it.get("stray_only", false)) \
							and int(it.get("unlock_level", 1)) <= int(need["level"]):
						can += g.mastery.thresholds(animal).size()
				_check(can >= int(need["stars"][group]), "%s size %d: %d %s stars can be earned by level %d (%d)" % [id,
					n + 1, int(need["stars"][group]), group, int(need["level"]), can])
	_done(g)


func test_44_specific_materials_only_drop_for_buildings_you_own() -> void:
	var g := _farm()
	var pool := g.daily.wanted_parts()
	_check(not pool.has("harnesses"), "no harnesses before owning a stable")
	_check(not pool.has("bottles"), "no bottles before owning a nursery")
	g.coins = 1000000
	g.xp = g.xp_for_level(12)
	g.buy_and_place("horse_stable", 8, 8)
	pool = g.daily.wanted_parts()
	_check(pool.has("harnesses") and pool.has("horseshoes"), "stable materials drop once you own the frame")
	_check(not pool.has("smokers"), "beehive materials still don't")
	_done(g)






func test_45_gem_breeds_and_helpers() -> void:
	var g := _farm()
	g.xp = g.xp_for_level(5)
	var coins := g.coins
	g.gems = 5
	_check(g.buy_and_place("brown_chicken", 8, 8), "brown chicken bought with gems")
	_eq(g.gems, 0, "5 gems spent")
	_eq(g.coins, coins, "no coins spent")
	_check(not g.buy_and_place("brown_chicken", 8, 9), "no gems left for another")
	# A farmhand collects every ready animal at once.
	_skip(g, 86400)
	g.farmhands = 1
	var collected := g.use_helper("animal")
	_check(collected >= 4, "farmhand collected every animal (%d)" % collected)
	_eq(g.farmhands, 0, "farmhand used")
	for o in g.objects:
		if g.kind_of(o) == "animal":
			_check(not g.is_ready(o), "%s collected" % o["id"])
	_done(g)






func test_46_bull_and_stallion_only_wander_in_with_their_building() -> void:
	var g := _farm()
	g.xp = g.xp_for_level(20)
	var seen := {}
	for k in 300:
		if g.strays._spawn_stray():
			var s: Dictionary = g.objects[-1]
			seen[s["id"]] = true
			g.objects.pop_back()
			g.rebuild_occupancy()
	_check(not seen.has("bull") and not seen.has("stallion"), "no bull or stallion without their buildings")
	g.coins = 10000000
	g.buy_and_place("cow_shed", 8, 8)
	seen = {}
	for k in 300:
		if g.strays._spawn_stray():
			seen[g.objects[-1]["id"]] = true
			g.objects.pop_back()
			g.rebuild_occupancy()
	_check(seen.has("bull"), "a lonely bull can wander in once you own a Dairy Farm")
	_check(not seen.has("stallion"), "still no stallion without a stable")
	_done(g)


func test_92_animals_only_go_into_homes_made_for_them() -> void:
	var g := _farm()
	g.coins = 1000000
	g.xp = g.xp_for_level(15)
	g.farm_size = 24  # room for three buildings
	const FIT := HousingSystem.Fit
	_check(g.buy_and_place("cow_shed", 8, 8), "a Dairy Farm")
	_check(g.buy_and_place("chicken_coop", 8, 14), "a Chicken Coop")
	_check(g.buy_and_place("horse_stable", 14, 8), "a Horse Stable frame")
	var dairy := g.object_at(g.index_of(8, 8))
	var coop := g.object_at(g.index_of(8, 14))
	var stable := g.object_at(g.index_of(14, 8))
	# What fits where.
	_eq(g.homes.fit(dairy, "cow"), FIT.FITS, "a cow fits the Dairy Farm")
	_eq(g.homes.fit(coop, "cow"), FIT.WRONG_KIND, "a cow can't live in the Coop")
	_eq(g.homes.fit(coop, "turkey"), FIT.FITS, "the Coop takes turkeys as well as chickens")
	_eq(g.homes.fit(stable, "horse"), FIT.NOT_BUILT, "a frame takes no one yet")
	var cow_homes: Array = g.homes.homes_for("cow").map(func(pair: Array) -> String: return pair[0]["id"])
	_check(cow_homes.has("cow_shed") and not cow_homes.has("chicken_coop") and not cow_homes.has("horse_stable"),
		"only the Dairy Farm lights up for a cow (%s)" % [cow_homes])
	# A cow on the farm, dropped on the wrong home, stays put; on the right one, it moves in.
	_check(g.place_somewhere("cow"), "a cow on the farm")
	var cow_uid := int(g.objects[-1]["uid"])
	_check(not g.homes.put_in_home(int(coop["uid"]), "cow", {"uid": cow_uid}), "refused by the Coop")
	_check(not g.object_by_uid(cow_uid).is_empty(), "and still on the farm")
	var t0 := g.now()
	_skip(g, 100)
	_check(g.homes.put_in_home(int(dairy["uid"]), "cow", {"uid": cow_uid}), "the cow moves into the Dairy Farm")
	_check(g.object_by_uid(cow_uid).is_empty(), "off the farm")
	_eq(int(dairy["inside"]["cow"]), 1, "and inside")
	_eq(int(dairy["t"]), t0 + 100, "the first one in starts the building's cycle")
	# Bought straight into its home: paid for once, no spot on the farm needed.
	var coins := g.coins
	var objects := g.objects.size()
	_check(g.homes.put_in_home(int(coop["uid"]), "chicken", {"buy": true}), "a chicken bought straight into the Coop")
	_eq(g.coins, coins - int(g.item_data("chicken")["cost"]), "paid its price")
	_eq(g.objects.size(), objects, "nothing new standing on the farm")
	_eq(int(coop["inside"]["chicken"]), 1, "it's inside")
	# A bull is one-each: the second is turned away, without taking a space.
	_check(not g.homes.put_in_home(int(dairy["uid"]), "bull", {"buy": true}), "a bull can't be bought (it's won)")
	g.place_somewhere("bull")
	var bull := int(g.objects[-1]["uid"])
	g.place_somewhere("bull")
	var bull2 := int(g.objects[-1]["uid"])
	var spaces := g.inside_total(dairy)
	_check(g.homes.put_in_home(int(dairy["uid"]), "bull", {"uid": bull}), "a bull moves in")
	_eq(g.inside_total(dairy), spaces, "without taking a space")
	_eq(g.homes.fit(dairy, "bull"), FIT.HAS_ONE, "only one bull")
	_check(not g.homes.put_in_home(int(dairy["uid"]), "bull", {"uid": bull2}), "a second bull is refused")
	_check(not g.object_by_uid(bull2).is_empty(), "and stays on the farm")
	# A full home is lit amber and refuses more.
	dairy["inside"]["cow"] = g.capacity(dairy)
	_eq(g.homes.fit(dairy, "cow"), FIT.FULL, "a full Dairy Farm")
	_check(g.homes.homes_for("cow").has([dairy, FIT.FULL]), "still lit (amber) while full")
	# From the Barn into a home.
	g.storage.stored.append({"uid": 9999, "id": "turkey", "t": 0})
	var stored_n := g.storage.stored.size()
	_check(g.homes.put_in_home(int(coop["uid"]), "turkey", {"stored": stored_n - 1}),
		"a stored turkey moves into the Coop")
	_eq(g.storage.stored.size(), stored_n - 1, "out of the Barn")
	# The Barn takes anything already on the farm (once it's fixed), but sells nothing.
	var barn := {}
	for o in g.objects:
		if o["id"] == "barn":
			barn = o
	var flamingo: Dictionary = g.objects[-1] if g.place_somewhere("pink_flamingo") else {}
	if not barn.is_empty() and not flamingo.is_empty():
		_eq(g.homes.fit(barn, "chicken"), FIT.WRONG_KIND, "the Barn isn't a shop")
		if g.storage.barn_repaired():
			_check(g.homes.put_in_home(int(barn["uid"]), "pink_flamingo", {"uid": int(flamingo["uid"])}),
				"the Barn stores a decoration dropped on it")
		else:
			_eq(g.homes.fit(barn, "pink_flamingo", {"uid": int(flamingo["uid"])}), FIT.BARN_BROKEN, "a broken Barn")
	_done(g)


func test_93_vehicles_and_babies_through_the_drop() -> void:
	var g := _farm()
	g.coins = 1000000
	g.xp = g.xp_for_level(35)
	g.farm_size = 24
	const FIT := HousingSystem.Fit
	_check(g.buy_and_place("garage", 8, 8), "a Garage")
	var garage := g.object_at(g.index_of(8, 8))
	_all_materials(g, 100)
	if g.under_construction(garage):
		g.land.add_materials(int(garage["uid"]))
	_check(not g.under_construction(garage), "the Garage is built")
	# The first vehicle bought straight into the Garage still fills the fuel tank.
	_check(not g.vehicles.fuel_unlocked, "no fuel before any vehicle")
	_check(g.homes.put_in_home(int(garage["uid"]), "tractor", {"buy": true}), "a tractor bought into the Garage")
	_eq(g.object_payout(garage), Vector2i.ZERO, "vehicles in a Garage pay nothing (and opening it is no error)")
	_check(g.vehicles.fuel_unlocked and g.vehicles.fuel > 0, "buying it filled the fuel tank")
	# A Combine is built from its chassis on the farm: it can't skip that by going straight in.
	_eq(g.homes.fit(garage, "combine", {"buy": true}), FIT.BUILD_FIRST, "a Combine is built where it stands")
	var coins := g.coins
	_check(not g.homes.put_in_home(int(garage["uid"]), "combine", {"buy": true}), "refused")
	_eq(g.coins, coins, "and not charged")
	_check(g.buy_and_place("combine", 14, 14), "a Combine chassis on the farm")
	var chassis := g.object_at(g.index_of(14, 14))
	_eq(g.homes.fit(garage, "combine", {"uid": int(chassis["uid"])}), FIT.BUILD_FIRST,
		"an unfinished chassis isn't lit up as fitting")
	_check(not g.homes.put_in_home(int(garage["uid"]), "combine", {"uid": int(chassis["uid"])}),
		"but an unfinished chassis can't park")
	# A calf dropped in the Nursery Barn starts growing up.
	_check(g.buy_and_place("nursery_barn", 8, 14), "a Nursery Barn")
	var nursery := g.object_at(g.index_of(8, 14))
	g.land.add_materials(int(nursery["uid"]))
	_check(not g.under_construction(nursery), "the Nursery is built")
	g.place_somewhere("calf")
	var calf := int(g.objects[-1]["uid"])
	_check(g.homes.put_in_home(int(nursery["uid"]), "calf", {"uid": calf}), "the calf moves in")
	_eq((nursery.get("growing", []) as Array).size(), 1, "and starts growing up")
	_done(g)


func test_135_the_barn_grows_and_what_is_past_its_space_waits_in_the_inbox() -> void:
	var g := _farm()
	_eq(g.building_def("barn").max_level(), 5, "the barn has five sizes")
	_check(g.building_def("barn").capacity(5) > g.building_def("barn").capacity(1) * 5,
		"the biggest holds many times more")
	var cap := g.storage.barn_capacity()
	for k in cap + 7:   # (an older save, kept past the Barn's space)
		g.storage.stored.append({"uid": 9000 + k, "id": "chicken", "t": 0})
	var mail := g.social.inbox.size()
	_eq(g.storage.spill_over(), 7, "on load, the seven past the Barn's space..")
	_eq(g.social.inbox.size(), mail + 7, "..go to the inbox, the one Gift Box")
	_eq(g.storage.stored.size(), cap, "and the Barn holds its own space, never more")
	_check(not g.storage.receive("cow"), "a full Barn takes nothing more")
	_done(g)


func test_309_trees_and_buildings_keep_off_each_others_edges() -> void:
	var g := _farm()
	var tree_id := ""
	for id: String in g.items:
		if g.catalog.get_def(id) is TreeDef:
			tree_id = id
			break
	for i in g.plots.size():
		g.plots[i] = {"state": "grass"}
	var fp := g.footprint("chicken_coop")
	g.objects.clear()
	g.add_object({"uid": 8801, "id": "chicken_coop", "row": 4, "col": 2, "t": g.now()})
	g.rebuild_occupancy()
	_check(not g.can_place(tree_id, 4, 2 + fp.x), "a tree is not planted against a building")
	_check(not g.can_place(tree_id, 4 + fp.y, 2 + fp.x), "nor on its corner")
	_check(g.can_place(tree_id, 4, 2 + fp.x + 1), "but one tile clear of it is fine")
	g.objects.clear()
	g.add_object({"uid": 8802, "id": tree_id, "row": 4, "col": 2, "t": g.now()})
	g.rebuild_occupancy()
	_check(not g.can_place("chicken_coop", 4, 3), "a building is not set against a tree")
	_check(g.can_place(tree_id, 4, 3), "a tree beside a tree is fine")
	g.add_object({"uid": 8803, "id": "chicken_coop", "row": 5, "col": 3, "t": g.now()})
	_eq(g.settle_objects(), 0, "a farm already laid out that way is not rearranged when loaded")
	_done(g)



## Fill offers only what would move in: a home with one space left offers one, however many wait outside; a
## full home offers none (it said "Add 3 animals" on a full pen, and the press did nothing). The number on the
## button is always the number Fill moves.
func test_364_fill_offers_only_what_fits_and_a_full_home_offers_none() -> void:
	var g := _farm()
	g.coins = 100000
	g.add_xp(g.xp_for_level(4))
	_check(g.buy_and_place("chicken_coop", 8, 8), "a coop")
	_check(g.buy_and_place("chicken", 11, 0), "one more chicken loose")
	var coop := g.object_at(g.index_of(8, 8))
	var uid := int(coop["uid"])
	var loose := g.homes.loose_matching(coop)
	_check(loose >= 2, "chickens wait outside (%d)" % loose)
	_eq(g.homes.room_for_loose(coop), loose, "an empty coop offers every loose chicken")
	coop["inside"] = {"chicken": g.capacity(coop) - 1}   # (one space left)
	_eq(g.homes.room_for_loose(coop), 1, "one space left: offers one, not %d" % loose)
	_eq(g.homes.fill_building(uid), 1, "and one moves in")
	_eq(g.inside_total(coop), g.capacity(coop), "the coop is full")
	_eq(g.homes.loose_matching(coop), loose - 1, "the rest still wait outside")
	_eq(g.homes.room_for_loose(coop), 0, "a full home offers none")
	_eq(g.homes.fill_building(uid), 0, "and Fill moves none")
	_check(g.homes.room_for_loose({}) == 0, "nothing offered for no building")
	_done(g)


## A one-each home (the stable's stallion) is offered one of each: two stallions loose, one offered, one moves in;
## with him inside, none offered (the earlier offer counted every loose one).
func test_365_fill_offers_one_of_each_to_a_one_each_home() -> void:
	var g := _farm(true)
	g.coins = 1000000
	g.xp = g.xp_for_level(12)
	_check(g.buy_and_place("horse_stable", 8, 8), "a stable")
	var st := g.object_at(g.index_of(8, 8))
	var uid := int(st["uid"])
	_all_materials(g, 10)
	g.land.add_materials(uid)
	_check(not g.under_construction(st), "built")
	for n in 2:
		_check(g.place_somewhere("stallion"), "stallion %d loose" % n)
	_eq(g.homes.loose_matching(st), 2, "two stallions wait outside")
	_eq(g.homes.room_for_loose(st), 1, "one is offered")
	_eq(g.homes.fill_building(uid), 1, "one moves in")
	_eq(g.homes.room_for_loose(st), 0, "with him inside, none offered")
	_done(g)


## Buildings are told apart by their catalog role, never by their id in code (REVIEW.md: item behaviour on
## catalog classes): `special_of` reads the role, the Barn is known by its class, Fill is the catalog's (a beehive
## takes none: its bees join from harvests); and no game rule or panel compares an object's id with a building's.
func test_381_buildings_are_known_by_their_role_not_their_id() -> void:
	var g := _farm()
	var buildings := 0
	for id: String in g.items:
		if not g.is_building_item(id):
			continue
		buildings += 1
		_eq(g.special_of({"id": id}), str(g.item_data(id).get("special", "")), "%s's role is the catalog's" % id)
		_eq(g.homes.fills_by_hand({"id": id}), g.special_of({"id": id}) != "beehive", "%s: Fill is the catalog's" % id)
	_check(buildings > 10, "every building checked (%d)" % buildings)
	_eq(g.special_of({}), "", "nothing has no role")
	_check(g.storage.is_barn(g.storage.barn()), "the Barn is known by its class")
	_check(not g.storage.is_barn({"id": "chicken_coop"}) and not g.storage.is_barn({}), "and nothing else is")
	var hive_id := ""
	for id: String in g.items:
		if g.special_of({"id": id}) == "beehive":
			hive_id = id
	_check(hive_id != "" and not g.homes.fills_by_hand({"id": hive_id}), "a beehive takes nothing by hand")
	# The source: no `o["id"] == "<a building>"` in the rules or the interface (the art may name its models).
	var ids: Array[String] = []
	for id: String in g.items:
		if g.is_building_item(id):
			ids.append(id)
	var by_id := RegEx.create_from_string("\\[\"id\"\\]\\)?\\s*(==|!=)\\s*\"(%s)\"" % "|".join(ids))
	var found: Array[String] = []
	for dir: String in ["res://autoload", "res://scripts/systems", "res://scripts/hud", "res://scripts/catalog",
			"res://scripts/ui"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				var text := FileAccess.get_file_as_string(dir + "/" + f)
				for m in by_id.search_all(text):
					found.append("%s: %s" % [f, m.get_string()])
	for f in ["res://scripts/farm_grid.gd", "res://scripts/hud.gd"]:
		for m in by_id.search_all(FileAccess.get_file_as_string(f)):
			found.append("%s: %s" % [f.get_file(), m.get_string()])
	_eq(found, [] as Array[String], "no building is checked by its id in the rules or the interface")
	_done(g)


## Build and upgrade times (owner, 4 Dec; docs/BUILD_TIMES.md): a new home is a frame for its build time and works
## when done; a size comes after its upgrade time, the home working on meanwhile; one build at a time; an ad takes a
## share off (capped a build); gems finish it now.
func test_741_build_and_upgrade_times() -> void:
	BuildTimers.take_time = true
	var g := _farm()
	g.coins = 1000000
	g.gems = 1000
	g.add_xp(g.xp_for_level(4))
	_eq(g.builds.seconds_for("chicken_coop"), 3600, "a level 4 home: an hour (Township's Dairy)")
	_eq(g.builds.seconds_for("chicken_coop", 1), 7200, "its next size: one band on")
	_check(g.buy_and_place("chicken_coop", 8, 8), "bought")
	var coop := g.object_at(g.index_of(8, 8))
	var uid := int(coop["uid"])
	_check(g.under_construction(coop) and g.builds.building(coop), "a frame while it is built")
	_check(not g.buildings.can_buy("chicken_coop").ok() or g.buildings.limit_of("chicken_coop") <= 1
		or g.buildings.can_buy("chicken_coop").why == BuildingSystem.Why.BUILDER_BUSY, "one build at a time")
	_eq(g.buildings.can_buy("chicken_coop").why if g.builds.busy() else -1, BuildingSystem.Why.BUILDER_BUSY,
		"another home waits for the builder")
	_check(g.builds.cut_by_ad(uid), "an ad takes time off")
	_eq(g.builds.left(coop), 2700, "a quarter of the hour")
	_check(g.builds.cut_by_ad(uid) and g.builds.cut_by_ad(uid), "three ads..")
	_check(not g.builds.cut_by_ad(uid), "..and no more on one build")
	_skip(g, 900)
	g.builds.finish_due()
	_check(not g.under_construction(coop), "built when its time is up")
	_check(not g.builds.busy(), "the builder is free")
	_needs_met(g, coop)
	for m in GameState.basic_parts:
		g.parts[m] = 50
	_check(g.land.upgrade_building(uid), "a size paid for")
	_eq(g.level_of(coop), 1, "it keeps its size while it grows")
	_check(g.builds.upgrading(coop) and not g.buildings.can_expand(coop).ok(), "and grows one size at a time")
	var gems := g.builds.gems_to_finish(coop)
	_eq(gems, 8, "Township's price for two hours left")
	var had := g.gems
	_check(g.builds.finish_now(uid), "gems finish it now")
	_eq(g.level_of(coop), 2, "the size has come")
	_check(g.gems <= had - gems + 50, "the gems spent")
	BuildTimers.take_time = false
	_done(g)


func test_803_buildings_are_built_from_the_farms_shared_parts() -> void:
	# One fence, one hay bale, one lamp post on the whole farm (FarmParts): a building's yard holds the very
	# ones you can lay and place, drawn by the same code, so none can drift from the other.
	var building := FileAccess.get_file_as_string("res://scripts/world3d/building_model.gd")
	var links := FileAccess.get_file_as_string("res://scripts/world3d/link_models.gd")
	_check(building.contains("FarmParts.run_parts(") and not building.contains("func _fence("),
		"a yard's fence is the laid fence, not one of the building's own")
	_check(links.contains("FarmParts.fence_post(") and links.contains("FarmParts.fence_arm("),
		"the laid fence is drawn through the shared parts")
	for part: String in ["hay_bale", "lamp_post"]:
		_check(building.contains("FarmParts.decor_part(\"%s\"" % part), "a yard's %s is the placed one" % part)
	var fp := Game.footprint("cow_shed")
	var shed := BuildingModel.build(Game.item_data("cow_shed"), fp, 1, false)
	var parts: Array = BuildingModel.yard_parts(Game.item_data("cow_shed"), fp, 1)
	_check(shed.get_node_or_null(NodePath(FarmParts.YARD)) != null and parts.size() > 8,
		"its model keeps the yard's parts apart, for the farm to draw in batches (%d parts)" % parts.size())
	_check(AssetRegistry.draws(shed.get_node(NodePath(FarmParts.YARD))) == 0, "and they are none of the building's draws")
	shed.free()
	# (An animal home's yard has no loose bales now, owner 15 Dec: "illogical"; an orchard's still has.)
	var orchard := BuildingModel.yard_parts(Game.item_data("orchard"), Game.footprint("orchard"), 1)
	var bales := orchard.filter(func(p: Dictionary) -> bool: return p["kind"] == FarmParts.DECOR and p["id"] == "hay_bale")
	_check(bales.size() == 1 and FarmParts.key_of(bales[0]) == Objects3D.decor_key("hay_bale", 0, ""),
		"a yard's hay bale is drawn in the placed hay bales' batch")


## The next land on the farm's edge (the owner's pick B, 12 Dec): the strip the next step adds is dashed round
## and a tap there opens the land card; its tag says the size and what it asks for: the level's star until the
## level, coins, gems when short of coins; nothing is shown once the farm is full size.
func test_804_the_next_land_is_dashed_and_its_tag_says_what_it_asks() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	var grid := FarmGrid.new()
	var size := Game.farm_size
	var next := int(Game.land.next_expansion()["size"])
	_eq(grid.next_land_size(), next, "the next step's size is shown")
	var outline := grid.next_land_outline()
	_eq(outline.size(), 5, "round the two front sides")
	_eq(outline[2], grid.top_of(next, next), "through the new front corner")
	_check(grid.in_next_land(size, 0) and grid.in_next_land(0, next - 1), "the strip along both front sides")
	_check(not grid.in_next_land(size - 1, size - 1) and not grid.in_next_land(next, 0), "not the farm, nor past it")
	var step := Game.land.next_expansion()
	var s := HudExpandTag.state(next)
	_eq(str(s["money"]), "star", "below the step's level: its star")
	_eq(int(s["price"]), int(step["level"]), "..with the level")
	_check(not bool(s["ready"]), "..greyed")
	Game.xp = Game.xp_for_level(int(step["level"]))
	Game.coins = int(step["coins"])
	_eq(str(HudExpandTag.state(next)["money"]), "coin", "at its level with the coins: coins")
	Game.coins = 0
	Game.gems = int(step["gems"])
	s = HudExpandTag.state(next)
	_eq(str(s["money"]), "gem", "short of coins with the gems: gems")
	_eq(int(s["price"]), int(step["gems"]), "..its gems")
	var tag := HudExpandTag.new(null)
	tag.show_state(s)
	_eq(tag._size.text, "%d×%d" % [next, next], "the tag shows the size")
	tag.free()
	var steps: Array = Game.land.expansion_steps
	Game.land.expansion_steps = []   # (as at full size: no step left)
	_eq(grid.next_land_size(), 0, "full size: no next land")
	_eq(grid.next_land_outline().size(), 0, "..nothing dashed")
	Game.land.expansion_steps = steps
	grid.free()
	Game.reset_game()


## A baby home says how its babies come, in plain words (owner's tester, 13 Dec: "I can't make babies in the
## cowshed"): with the father inside, the odds a collection brings one and that there is nothing to tap; without
## him, how to get one. The Sheep Pen and the Pig Pen say it too, the same way.
func test_812_a_baby_home_says_how_its_babies_come() -> void:
	var hud := FarmHud.new()
	add_child(hud)
	await get_tree().process_frame
	for row: Array in [["cow_shed", "bull", "calf"], ["horse_stable", "stallion", "foal"],
			["sheep_pen", "ram", "lamb"], ["pig_pen", "boar", "piglet"]]:
		var home: String = row[0]
		var odds := roundi(1.0 / Balance.f("specials.%s_chance" % row[2]))
		for with_him: bool in [true, false]:
			var o := {"uid": -1, "id": home, "inside": {str(row[1]): 1} if with_him else {}}
			var page := VBoxContainer.new()
			hud.add_child(page)
			hud.buildings.add_building_special_info(page, o)
			var words := "\n".join(page.find_children("*", "Label", true, false).map(
				func(l: Label) -> String: return l.text))
			var keys: Array = HudBuildings.BABY_WORDS[row[2]]
			if with_him:
				_check(words.contains(UiTheme.tidy(tr(str(keys[0])) % odds)),
					"%s with a %s: the odds, 1 in %d" % [home, row[1], odds])
				_check(words.contains(UiTheme.tidy(tr("BABIES_GO_TO_BARN"))), "%s: where babies go" % home)
			else:
				_check(words.contains(UiTheme.tidy(tr(str(keys[1])))) and words.contains(UiTheme.tidy(
					tr(str(keys[2])) % Game.strays.feeds_needed())),
					"%s without a %s: how to get one" % [home, row[1]])
			page.free()
	hud.queue_free()


## Nothing a building stands in its yard stands on anything else (owner, 16 Dec: "why are items overlapping? I
## thought we had a clear logic to look for each item's boundary"): at every size of every building, each loose
## part of its yard (a hay bale, a lamp, a barrel) is clear of the others, of the fence and of the building's own
## walls, and inside its plot.
func test_843_a_buildings_yard_parts_never_stand_on_each_other_or_the_building() -> void:
	var clashes: Array[String] = []
	for id: String in Game.item_order:
		if not Game.is_building_item(id):
			continue
		var fp := Game.footprint(id)
		for level in range(1, Game.look_levels(id) + 1):
			var spec := BuildingSpec.spec(id, level)
			var body: Dictionary = spec.get("body", {})
			var rects := []   # [what, its ground rectangle, loose]
			if float(body.get("w", 0.0)) > 0.0 and float(body.get("h", 0.0)) > 0.0:
				var at: Array = body.get("at", [0.5, 0.42])
				var size := Vector2(float(body["w"]) * fp.x, float(body.get("d", 0.66)) * fp.y)
				var c := Vector2(float(at[0]) * fp.x, float(at[1]) * fp.y)
				rects.append(["walls", Rect2(c - size / 2.0, size), false])
			for part: Dictionary in BuildingSpec.model().yard_parts(Game.item_data(id), fp, level):
				var model := FarmParts.model_of(part)
				var r := _ground(model, part["xf"])
				model.free()
				var loose: bool = part["kind"] == FarmParts.DECOR
				rects.append([str(part.get("id", part["kind"])), r, loose])
				if loose and not Rect2(Vector2.ZERO, Vector2(fp)).grow(0.02).encloses(r):
					clashes.append("%s size %d: its %s stands off its plot" % [id, level, part.get("id", "")])
			for i in rects.size():
				for j in range(i + 1, rects.size()):
					if not (rects[i][2] or rects[j][2]):
						continue   # (fences meet each other and the walls by design: only loose parts are checked)
					var hit := (rects[i][1] as Rect2).intersection(rects[j][1])
					if hit.size.x > CLASH and hit.size.y > CLASH:
						clashes.append("%s size %d: %s on %s" % [id, level, rects[i][0], rects[j][0]])
	_eq(clashes, [] as Array[String], "no part of a yard stands on another")



## A part's footprint on the ground, where `xf` stands it.
func _ground(model: Node3D, xf: Transform3D) -> Rect2:
	var box := AABB()
	var first := true
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = m.transform * m.mesh.get_aabb()
		var p := m.get_parent()
		while p != null and p != model and p is Node3D:
			b = (p as Node3D).transform * b
			p = p.get_parent()
		box = b if first else box.merge(b)
		first = false
	box = xf * box
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)


func test_895_the_feed_mill_turns_and_feeds_until_it_is_full() -> void:
	# (owner, 23 Dec: "slowly rotate when the mill is not full and also feed should flow through the chute in the box")
	Game.saving_enabled = false
	Game.reset_game()
	var objects := Objects3D.new()
	var top := Game.max_level("feed_mill")
	var mill := {"uid": 940, "id": "feed_mill", "row": 0, "col": 0, "level": top, "slots": [], "t": Game.now()}
	var recipe: String = Game.crafting.recipes_of("feed_mill")[0].id
	_check(objects._at_work(mill), "it turns with nothing in it: there is room")
	for k in Game.crafting.slot_count(mill):
		_check(objects._at_work(mill), "it turns with %d done" % k)
		(mill["slots"] as Array).append({"r": recipe, "done": Game.now() - 5, "took": 60})
	_check(not objects._at_work(mill), "full, it stands still")
	var bakery := {"uid": 941, "id": "bakery", "row": 0, "col": 0, "level": 1, "slots": [], "t": Game.now()}
	_check(not objects._at_work(bakery), "the others work only while they craft")
	objects.free()
	var model := BuildingModel.build(Game.item_data("feed_mill"), Game.footprint("feed_mill"), top, true)
	var moving := {}
	for n in model.find_children("*", "Node3D", true, false):   # not-ui (a class)
		moving[String(n.name).split("_")[0]] = true
	_check(moving.has("spin") and moving.has("slide") and moving.has("grain"),
		"its sails turn, feed slides down the chute and drops")
	model.free()
	# (a building's own name must not read as an effect's: the mill's file once came out empty)
	for id: String in Game.item_order:
		_check(not DecorMotion.EFFECTS.has(id.split("_")[0]), "%s is not named as an effect" % id)
	Game.reset_game()


func test_896_pots_of_one_flower_are_one_batch_and_light() -> void:
	# (owner, 23 Dec: "use our existing flowers and just place them on a clay vessel... way cheaper and lighter")
	var one := FarmParts.pot_part("sunflower", Vector3.ZERO)
	var other := FarmParts.pot_part("sunflower", Vector3(3, 0, 2))
	_eq(FarmParts.key_of(one), FarmParts.key_of(other), "two pots of sunflowers are one batch")
	_check(FarmParts.key_of(one) != FarmParts.key_of(FarmParts.pot_part("daisy", Vector3.ZERO)), "daisies are another")
	for family in PaintedBloom.families():
		var pot := FarmParts.model_of(FarmParts.pot_part(str(family), Vector3.ZERO))
		_check(AssetRegistry.triangles(pot) <= 110, "a pot of %s is light (%d)" % [family, AssetRegistry.triangles(pot)])
		_check(AssetRegistry.draws(pot) <= 2, "and its clay and its flowers are a draw each")
		pot.free()


func test_899_the_farmhouse_grows_with_the_farmer() -> void:
	# (its rebuild on 23 Dec had dropped the parts it gains at Balance `feel.farmhouse_levels`)
	var fp := Game.footprint("farmhouse")
	var seen := {}
	for stage in range(1, Balance.a("feel.farmhouse_levels").size() + 2):
		var model := ModelKit.bake(BuildingModel.build(Game.item_data("farmhouse"), fp, stage))
		seen[AssetRegistry.triangles(model)] = true
		model.free()
	_eq(seen.size(), Balance.a("feel.farmhouse_levels").size() + 1, "each of its stages is a look of its own")


## Owner, 30 Dec: "basically they seem poorly assembled": the pack's way of laying a building out, held for every one of
## ours at every size.
func test_1008_every_building_is_laid_out_and_not_strewn() -> void:
	var kinds: Array[String] = ["farmhouse", "log_cabin"]
	for id in Game.item_order:
		if Game.is_building_item(id):
			kinds.append(id)
	for id in kinds:
		var tops := {}
		for level: int in [1] + BuildingModel.sizes_of(id):
			var ctx := BuildingModel._assemble(Game.item_data(id), Game.footprint(id), level, false, false, 0)
			var said := "%s %d" % [id, level]
			if ctx.has("lo") and str((ctx["spec"]["body"] as Dictionary).get("shape", "block")) != "tower":
				var spots: Array = ctx.get("window_at", [])
				for k in spots.size():
					var at: Vector3 = spots[k]["at"]
					var half := float(spots[k]["size"]) / 2.0
					_check(at.z - half > (ctx["lo"] as Vector3).z and at.z + half < (ctx["hi"] as Vector3).z,
						"%s: window %d is inside its wall" % [said, k])
					for n in range(k + 1, spots.size()):
						var other: Vector3 = spots[n]["at"]
						_check(absf(other.y - at.y) > half or absf(other.z - at.z) > half * 2.0 + BuildingModel.CASING * 2.0,
							"%s: windows %d and %d do not run into each other" % [said, k, n])
				tops[level] = float(ctx.get("top", 0.0))
			(ctx["root"] as Node3D).free()
		var last := 0.0
		for level: int in tops:
			_check(tops[level] >= last - 0.001, "%s %d is no lower than the size before (%.2f, %.2f)" % [id, level,
				tops[level], last])
			last = tops[level]


## The strip at the eave was drawn turned away, on every building: a hole between the roof and its edge board.
func test_1009_every_slope_of_a_roof_faces_the_sky() -> void:
	for kind: String in ["gable", "gambrel", "hip"]:
		for rise: float in [0.08, 0.3, 0.9]:
			var root := Node3D.new()
			ModelKit.roof(root, kind, Vector3(0, 0, 0), Vector3(1.4, 1, 2), rise, 0.12, ModelKit.paint(Color.RED),
				ModelKit.paint(Color.WHITE))
			var down := 0
			var slopes := root.get_child(0) as MeshInstance3D
			for n: Vector3 in slopes.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]:
				down += int(n.y <= 0.0)
			_eq(down, 0, "%s, %.2f high: no slope looks down" % [kind, rise])
			root.free()

