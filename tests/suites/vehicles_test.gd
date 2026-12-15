extends TestSuite
## Vehicles, fuel and the garage.


func _all_plots(g: GameState, r0: int, c0: int, w: int, h: int, ph: GameState.Phase) -> bool:
	for r in range(r0, r0 + h):
		for c in range(c0, c0 + w):
			if g.field.phase(g.index_of(r, c)) != ph:
				return false
	return true






## Parks these vehicles in a finished Garage (vehicles are only driven from one).
func _park(g: GameState, ids: Array) -> void:
	var inside := {}
	for id in ids:
		inside[id] = 1
		for o in g.objects.filter(func(x: Dictionary) -> bool: return x["id"] == id):
			g.remove_object(o)
	g.add_object({"uid": g.next_uid, "id": "garage", "row": 0, "col": 8, "level": 1, "inside": inside, "t": g.now()})
	g.next_uid += 1
	g.objects_updated()   # (things changed places: told, as every rule that moves something tells it)


func test_55_tractor_plows_two_by_two_with_fuel() -> void:
	var g := _farm()
	g.coins = 1000000
	g.xp = g.xp_for_level(11)
	_check(not g.buy_and_place("tractor", 11, 0), "Tractor unlocks at level 12")
	_check(not g.vehicles.fuel_unlocked, "no fuel before a vehicle")
	g.xp = g.xp_for_level(12)
	_check(g.buy_and_place("tractor", 11, 0), "Tractor bought for 5,000 coins")
	_check(g.vehicles.fuel_unlocked, "the first vehicle unlocks the fuel tank")
	_eq(g.vehicles.fuel_now(), Balance.i("vehicles.fuel_tank"), "it starts full: 150")
	_eq(g.vehicles.vehicle_area("tractor"), Vector2i(2, 2), "a new tractor works 2x2")
	_eq(g.vehicles.usable_vehicles(), ["tractor"] as Array[String],
		"a tractor standing outside can be driven too (it only rusts faster: docs/RUST.md)")
	_park(g, ["tractor"])
	_check(g.vehicles.use_vehicle("seeder", 8, 8, "wheat").is_empty(), "can't drive a vehicle you don't own")
	var coins := g.coins
	var r := g.vehicles.use_vehicle("tractor", 8, 8)
	_eq(int(r["plots"]), 4, "one tap plows 4 plots")
	_eq(int(r["fuel"]), 4, "1 fuel a plot")
	_eq(g.vehicles.fuel_now(), Balance.i("vehicles.fuel_tank") - 4, "fuel left")
	_eq(g.coins, coins - 4 * Balance.i("economy.plow_cost"), "plowing still costs coins")
	_check(_all_plots(g, 8, 8, 2, 2, GameState.Phase.PLOWED), "all 4 plowed")
	_eq(int(g.vehicles.use_vehicle("tractor", 8, 8)["plots"]), 0, "nothing left to plow there")
	_eq(g.vehicles.fuel_now(), Balance.i("vehicles.fuel_tank") - 4, "no fuel used when there's no work")
	# Objects in the way are skipped, without using fuel.
	g.buy_and_place("chicken", 9, 10)
	r = g.vehicles.use_vehicle("tractor", 8, 10)
	_eq(int(r["plots"]), 3, "the plot under the chicken is skipped")
	_eq(int(r["fuel"]), 3, "and costs no fuel")
	_done(g)






func test_56_seeder_plants_and_harvester_harvests() -> void:
	var g := _farm()
	g.coins = 1000000
	g.xp = g.xp_for_level(14)
	for v in ["tractor", "seeder", "harvester"]:
		_check(g.buy_and_place(v, 11, ["tractor", "seeder", "harvester"].find(v) * 2), "%s bought" % v)   # (two tiles each)
	_park(g, ["tractor", "seeder", "harvester"])
	g.vehicles.use_vehicle("tractor", 8, 8)
	_check(g.vehicles.use_vehicle("seeder", 8, 8, "").is_empty(), "the seeder needs a seed")
	var coins := g.coins
	_eq(int(g.vehicles.use_vehicle("seeder", 8, 8, "wheat")["plots"]), 4, "seeder plants 4 plots")
	_eq(g.coins, coins - 4 * int(g.crops["wheat"]["seed_cost"]), "seeds are paid for")
	_check(_all_plots(g, 8, 8, 2, 2, GameState.Phase.GROWING), "all 4 growing")
	_eq(int(g.vehicles.use_vehicle("harvester", 8, 8)["plots"]), 0, "nothing ripe yet")
	_skip(g, int(g.crops["wheat"]["grow_seconds"]))
	var before := g.ribbons.stat("harvests")
	var r := g.vehicles.use_vehicle("harvester", 8, 8)
	_eq(int(r["plots"]), 4, "harvester harvests 4 plots")
	_check(int(r["coins"]) > 0 and int(r["xp"]) > 0, "harvests pay coins and XP")
	_eq(g.ribbons.stat("harvests") - before, 4, "they count as harvests")
	_check(_all_plots(g, 8, 8, 2, 2, GameState.Phase.PLOWED), "plots left plowed")
	_done(g)






func test_57_fuel_refills_slowly_and_spare_tanks() -> void:
	var g := _farm()
	g.coins = 1000000
	g.xp = g.xp_for_level(12)
	g.buy_and_place("tractor", 11, 0)
	_park(g, ["tractor"])
	g.vehicles.fuel = 0
	g.vehicles.fuel_t = g.now()
	_check(g.vehicles.use_vehicle("tractor", 8, 8).is_empty(), "nothing runs on an empty tank")
	_skip(g, 10 * Balance.i("vehicles.fuel_regen_seconds"))
	_eq(g.vehicles.fuel_now(), 10, "1 fuel every 10 minutes")
	_skip(g, 1000 * Balance.i("vehicles.fuel_regen_seconds"))
	_eq(g.vehicles.fuel_now(), Balance.i("vehicles.fuel_tank"), "never more than a full tank")
	g.vehicles.fuel = 2
	g.vehicles.fuel_t = g.now()
	g.vehicles.fuel_tanks = 1
	var r := g.vehicles.use_vehicle("tractor", 8, 8)
	_eq(int(r["plots"]), 4, "a spare tank is opened when the tank runs dry")
	_eq(g.vehicles.fuel_tanks, 0, "spare tank used")
	_eq(g.vehicles.fuel_now(), Balance.i("vehicles.fuel_tank") - 2, "the tank was refilled")
	g.gems = Balance.i("vehicles.fuel_tank_gem_cost")
	_check(g.vehicles.buy_fuel_tank(), "buy a tank for %d gems" % Balance.i("vehicles.fuel_tank_gem_cost"))
	_eq(g.vehicles.fuel_tanks, 1, "a spare tank held")
	_check(not g.vehicles.buy_fuel_tank(), "no gems left")
	_done(g)






func test_58_garage_upgrades_vehicles_with_parts() -> void:
	var g := _farm()
	g.coins = 10000000
	g.xp = g.xp_for_level(22)
	g.buy_and_place("tractor", 11, 0)
	_check(not g.daily.wanted_parts().has("vehicle_parts"), "no Vehicle Parts drop before a Garage")
	g.parts["vehicle_parts"] = 100
	_check(not g.vehicles.upgrade_vehicle("tractor"), "no upgrades without a Garage")
	_check(g.buy_and_place("garage", 0, 4), "Garage frame placed")
	var garage := g.object_at(g.index_of(0, 4))
	_check(g.under_construction(garage), "the Garage is built from a frame")
	_check(g.daily.wanted_parts().has("vehicle_parts"), "Vehicle Parts drop once you own a Garage")
	_check(not g.vehicles.upgrade_vehicle("tractor"), "not until it's finished")
	for m in ["bricks", "nails", "boards"]:
		g.parts[m] = 10
	g.land.add_materials(int(garage["uid"]))
	_check(not g.under_construction(garage), "10 bricks, nails and boards finish it")
	_check(not g.vehicles.upgrade_vehicle("tractor"), "a tractor standing outside can't be upgraded")
	_eq(g.vehicles.usable_vehicles(), ["tractor"] as Array[String], "though it can be driven from where it stands")
	var tractor: Dictionary = g.objects.filter(func(o: Dictionary) -> bool: return o["id"] == "tractor")[0]
	_check(g.homes.put_in_home(int(garage["uid"]), "tractor", tractor), "parked in the Garage")
	_eq(g.vehicles.parked_vehicles(), ["tractor"] as Array[String], "now it is parked, and can be upgraded")
	var sizes: Array = [g.vehicles.vehicle_area("tractor")]
	_check(g.vehicles.upgrade_vehicle("tractor"), "upgrade 1")
	sizes.append(g.vehicles.vehicle_area("tractor"))
	_check(g.vehicles.upgrade_vehicle("tractor"), "upgrade 2")
	sizes.append(g.vehicles.vehicle_area("tractor"))
	_eq(int(g.parts["vehicle_parts"]), 100 - 2 - 5, "2 then 5 parts")
	_check(not g.vehicles.upgrade_vehicle("tractor"), "upgrade 3 needs level 26")
	g.xp = g.xp_for_level(26)
	_check(g.vehicles.upgrade_vehicle("tractor"), "upgrade 3")
	sizes.append(g.vehicles.vehicle_area("tractor"))
	_check(g.vehicles.upgrade_vehicle("tractor"), "upgrade 4")
	sizes.append(g.vehicles.vehicle_area("tractor"))
	_check(not g.vehicles.upgrade_vehicle("tractor"), "fully upgraded")
	_eq(
		sizes,
		[Vector2i(2, 2), Vector2i(3, 2), Vector2i(3, 3), Vector2i(4, 3), Vector2i(4, 4)],
		"2x2 up to 4x4, FarmVille's sizes"
	)
	_eq(int(g.parts["vehicle_parts"]), 100 - 32, "32 parts in all")
	_eq(g.ribbons.stat("vehicle_upgrades"), 4, "upgrades counted for the Gearhead ribbon")
	_check(int(g.ribbons.ribbon_tiers.get("gearhead", 0)) >= 2, "Gearhead ribbon earned")
	var r := g.vehicles.use_vehicle("tractor", 8, 8)
	_eq(int(r["plots"]), 16, "a 4x4 tractor plows 16 plots in one tap")
	_done(g)






func test_59_combine_chassis_and_all_in_one() -> void:
	var g := _farm()
	g.coins = 10000000
	g.xp = g.xp_for_level(30)
	_check(not g.buy_and_place("combine", 11, 0), "Combine unlocks at level 31")
	g.xp = g.xp_for_level(31)
	_check(g.buy_and_place("combine", 11, 0), "Combine chassis bought")
	var combine := g.object_at(g.index_of(11, 0))
	_check(g.under_construction(combine), "it arrives as a chassis")
	_check(g.vehicles.use_vehicle("combine", 8, 8, "wheat").is_empty(), "a chassis can't drive")
	_check(g.daily.wanted_parts().has("vehicle_parts"), "Vehicle Parts drop for the chassis")
	g.parts["vehicle_parts"] = 40
	var xp_before := g.xp
	g.land.add_materials(int(combine["uid"]))
	_check(not g.under_construction(combine), "40 Vehicle Parts finish it")
	_check(g.xp - xp_before >= 5000, "finishing it gives 5,000 XP")
	_park(g, ["combine"])
	var r := g.vehicles.use_vehicle("combine", 8, 8, "wheat")
	_eq(int(r["plots"]), 4, "plows and plants 4 plots in one tap")
	_eq(int(r["fuel"]), 12, "3 fuel a plot")
	_check(_all_plots(g, 8, 8, 2, 2, GameState.Phase.GROWING), "planted")
	_skip(g, int(g.crops["wheat"]["grow_seconds"]))
	var before := g.ribbons.stat("harvests")
	r = g.vehicles.use_vehicle("combine", 8, 8, "wheat")
	_eq(g.ribbons.stat("harvests") - before, 4, "harvested")
	_check(_all_plots(g, 8, 8, 2, 2, GameState.Phase.GROWING), "and planted again, in the same tap")
	_done(g)






func test_60_garage_parks_vehicles_and_state_saves() -> void:
	var path := "user://test_save_vehicles.json"
	var g := _farm()
	g.save_path = path
	g.coins = 10000000
	g.xp = g.xp_for_level(31)
	g.buy_and_place("garage", 0, 4)
	var garage := g.object_at(g.index_of(0, 4))
	garage.erase("construction")
	g.buy_and_place("tractor", 11, 0)
	g.buy_and_place("combine", 11, 2)
	_eq(g.homes.fill_building(int(garage["uid"])), 1, "the tractor parks; the unfinished combine doesn't")
	_check(g.object_at(g.index_of(11, 0)).is_empty(), "the tractor left the field")
	_check(g.vehicles.owned_vehicles().has("tractor"), "a parked tractor still counts")
	_eq(int(g.vehicles.use_vehicle("tractor", 8, 8)["plots"]), 4, "and still works from the toolbar")
	_skip(g, 30 * 86400)
	_check(not g.is_ready(garage), "a garage never needs collecting")
	_check(g.collect(int(garage["uid"])).is_empty(), "nothing to collect")
	g.vehicles.vehicle_levels["tractor"] = 2
	g.vehicles.fuel = 77
	g.vehicles.fuel_t = g.now()
	g.vehicles.fuel_tanks = 3
	g.saving_enabled = true
	g.save_game()
	g.saving_enabled = false
	_done(g)

	var h := GameState.new()
	h.save_path = path
	add_child(h)
	h.saving_enabled = false
	_check(h.vehicles.fuel_unlocked, "fuel tank restored")
	_eq(h.vehicles.fuel_now(), 77, "fuel restored")
	_eq(h.vehicles.fuel_tanks, 3, "spare tanks restored")
	_eq(h.vehicles.vehicle_area("tractor"), Vector2i(3, 3), "upgrades restored")
	_check(h.vehicles.owned_vehicles().has("tractor"), "the parked tractor is still there")
	h.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## A block only partly ready, FarmVille's way: only plots that need the job are worked and burn fuel; the area is
## cut at the farm's edge; plots the farmer is on his way to are his; a Seeder short of seed coins plants what it
## can, leaves the rest plowed and says so once; a Harvester clears a withered plot for nothing.
func test_61_partial_blocks_and_edges() -> void:
	var g := _farm()
	g.coins = 1000000
	g.xp = g.xp_for_level(14)
	for v in ["tractor", "seeder", "harvester"]:
		_check(g.buy_and_place(v, 11, ["tractor", "seeder", "harvester"].find(v) * 2), "%s bought" % v)   # (two tiles each)
	_park(g, ["tractor", "seeder", "harvester"])
	# The edge: an area hanging off the farm's corner works only the plot on the farm.
	var n := g.farm_size - 1
	var corner := g.index_of(n, n)
	if g.object_at(corner).is_empty() and g.field.phase(corner) == GameState.Phase.GRASS:
		var fuel := g.vehicles.fuel_now()
		_eq(int(g.vehicles.use_vehicle("tractor", n, n)["plots"]), 1, "off the edge: the one plot on the farm")
		_eq(fuel - g.vehicles.fuel_now(), 1, "and fuel for that one only")
	# A mixed block: two plowed, one growing, one the farmer has queued.
	g.vehicles.use_vehicle("tractor", 8, 8)
	var a := g.index_of(8, 8)
	var b := g.index_of(8, 9)
	var c := g.index_of(9, 8)
	var d := g.index_of(9, 9)
	g.field.plant(b, "wheat")
	g.player.enqueue({"kind": "plant", "plot": c, "crop": "wheat"})
	var fuel2 := g.vehicles.fuel_now()
	var r := g.vehicles.use_vehicle("seeder", 8, 8, "wheat")
	_eq(int(r["plots"]), 2, "only the plowed plots nobody else is working")
	_eq(fuel2 - g.vehicles.fuel_now(), 2, "fuel for those two only")
	_eq(g.field.phase(c), GameState.Phase.PLOWED, "the farmer's plot is left to him")
	_check(g.field.phase(a) == GameState.Phase.GROWING and g.field.phase(d) == GameState.Phase.GROWING, "planted")
	g.player.clear_queue()
	# Seeds short: coins for one seed, a block of four plowed.
	g.vehicles.use_vehicle("tractor", 6, 8)
	g.coins = int(g.crops["wheat"]["seed_cost"])
	var said: Array[String] = []
	g.message.connect(func(t: String) -> void: said.append(t))
	var fuel3 := g.vehicles.fuel_now()
	var s := g.vehicles.use_vehicle("seeder", 6, 8, "wheat")
	_eq(int(s["plots"]), 1, "plants the one it can pay for")
	_eq(fuel3 - g.vehicles.fuel_now(), 1, "and burns fuel for that one")
	_check(_all_plots(g, 6, 9, 1, 2, GameState.Phase.PLOWED), "the rest stay plowed")
	_eq(said.filter(func(t: String) -> bool: return t.contains("left plowed")).size(), 1, "said once")
	# A withered block: the Harvester clears it, for no coins.
	g.coins = 1000
	_skip(g, int(g.crops["wheat"]["grow_seconds"]) * 20)
	if g.field.phase(a) == GameState.Phase.WITHERED:
		var coins := g.coins
		var h := g.vehicles.use_vehicle("harvester", 8, 8)
		_check(int(h["plots"]) >= 1 and g.field.phase(a) == GameState.Phase.PLOWED, "withered plots cleared")
		_eq(g.coins, coins, "for nothing")
	else:
		_check(false, "wheat should have withered by now (phase %d)" % g.field.phase(a))
	_done(g)
