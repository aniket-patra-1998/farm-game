extends TestSuite
## The farmer and their queue of work (PlayerSystem).


func test_117_work_is_queued_and_the_farmer_walks_to_it() -> void:
	# FarmVille: a tap queues the job; it happens (and is paid for) when the farmer has walked there and
	# worked at it, one job after another.
	var g := _farm()
	g.coins = 1000
	g.farm_size = GameState.MAX_SIZE
	var p := g.player
	p.pos = Vector2(2.5, 20.5)
	var done: Array = []
	p.action_done.connect(func(job: Dictionary, result: Dictionary) -> void: done.append([job["kind"], result]))
	var far := g.index_of(20, 9)
	var near := g.index_of(20, 10)
	_eq(p.enqueue({"kind": "plow", "plot": far}), PlayerSystem.Refused.NONE, "a plow job is queued")
	_eq(p.enqueue({"kind": "plow", "plot": near}), PlayerSystem.Refused.NONE, "and another behind it")
	_eq(g.field.phase(far), GameState.Phase.GRASS, "nothing happens at the tap")
	_eq(g.coins, 1000, "and nothing is paid yet")
	_eq(p.queued_plots().size(), 2, "both plots show as waiting")
	p.advance(0.5)
	_check(p.is_walking(), "the farmer is on the way")
	_check(p.pos.x > 2.5 and p.pos.x < 9.0, "part of the way there after half a second")
	p.advance(6.5 / PlayerSystem.WALK_SPEED)
	_check(p.is_working(), "then at the plot, working")
	_eq(g.field.phase(far), GameState.Phase.GRASS, "not done until the work is")
	p.advance(PlayerSystem.ACTION_SECONDS)
	_eq(g.field.phase(far), GameState.Phase.PLOWED, "the first plot is plowed")
	_eq(g.coins, 1000 - Balance.i("economy.plow_cost"), "and paid for then")
	_eq(done.size(), 1, "its completion is announced")
	p.advance(10.0)
	_eq(g.field.phase(near), GameState.Phase.PLOWED, "the second follows")
	_check(p.queue.is_empty() and not p.is_working() and not p.is_walking(), "and the farmer rests")
	_check(p.pos.distance_to(Vector2(10.5, 20.5)) < 0.6, "standing at the last plot's edge")
	_done(g)


func test_118_the_farmer_walks_round_things_and_works_from_where_they_stand_if_boxed_in() -> void:
	var g := _farm()
	g.coins = 100000
	g.farm_size = GameState.MAX_SIZE
	var p := g.player
	p.pos = Vector2(20.5, 20.5)
	# A wall of hay bales between the farmer and the plot: the walk goes round its end.
	for r in range(17, 24):
		_check(g.buy_and_place("hay_bale", r, 22), "a bale at row %d" % r)
	p.enqueue({"kind": "plow", "plot": g.index_of(20, 24)})
	var walked := 0.0
	var crossed_wall := false
	while p.queue.size() > 0 and walked < 20.0:
		p.advance(0.05)
		walked += 0.05
		if int(p.pos.x) == 22 and int(p.pos.y) >= 17 and int(p.pos.y) < 24:
			crossed_wall = true
	_eq(g.field.phase(g.index_of(20, 24)), GameState.Phase.PLOWED, "the plot beyond the wall is plowed")
	_check(not crossed_wall, "without walking through the bales")
	_check(walked > 4.0 / PlayerSystem.WALK_SPEED + PlayerSystem.ACTION_SECONDS, "by the long way round")
	# Boxed in on every side (FarmVille's fenced-in farmer): the work is done from where they stand.
	p.pos = Vector2(26.5, 26.5)
	for cell: Vector2i in [Vector2i(25, 25), Vector2i(25, 26), Vector2i(25, 27), Vector2i(26, 25), Vector2i(26, 27),
			Vector2i(27, 25), Vector2i(27, 26), Vector2i(27, 27)]:
		_check(g.buy_and_place("hay_bale", cell.x, cell.y), "boxed in at %s" % cell)
	p.enqueue({"kind": "plow", "plot": g.index_of(27, 14)})
	p.advance(PlayerSystem.ACTION_SECONDS + 0.01)
	_eq(g.field.phase(g.index_of(27, 14)), GameState.Phase.PLOWED, "a boxed-in farmer plows at once")
	_eq(p.pos, Vector2(26.5, 26.5), "without moving")
	# Something put down on the farmer: they step out to the nearest free tile.
	p.pos = Vector2(15.5, 15.5)
	g.buy_and_place("hay_bale", 15, 15)
	p.advance(0.01)
	_check(not g.is_occupied(g.index_of(int(p.pos.y), int(p.pos.x))), "the farmer steps off a tile that's built on")
	_done(g)


func test_119_the_queue_refuses_what_cannot_be_done_or_paid_for_and_jobs_can_be_cancelled() -> void:
	var g := _farm()
	var p := g.player
	g.farm_size = GameState.MAX_SIZE
	var a := g.index_of(20, 3)
	var b := g.index_of(20, 4)
	g.coins = Balance.i("economy.plow_cost")
	_eq(p.enqueue({"kind": "harvest", "plot": a}), PlayerSystem.Refused.NOTHING_TO_DO, "grass can't be harvested")
	_eq(p.enqueue({"kind": "plow", "plot": a}), PlayerSystem.Refused.NONE, "one plow is affordable")
	_eq(p.enqueue({"kind": "plow", "plot": a}), PlayerSystem.Refused.QUEUED, "a plot takes one job at a time")
	_eq(p.enqueue({"kind": "plow", "plot": b}), PlayerSystem.Refused.COINS,
		"a second can't be paid for with the first still owed")
	_check(p.cancel({"kind": "plow", "plot": a}), "a waiting job can be cancelled")
	_check(p.queue.is_empty() and not p.cancel({"kind": "plow", "plot": a}), "and then it's gone")
	p.advance(5.0)
	_eq(g.field.phase(a), GameState.Phase.GRASS, "a cancelled job never happens")
	_eq(g.coins, Balance.i("economy.plow_cost"), "or costs anything")
	# A job whose work has gone by the time the farmer arrives reports nothing done.
	var results: Array = []
	p.action_done.connect(func(_job: Dictionary, result: Dictionary) -> void: results.append(result))
	p.enqueue({"kind": "plow", "plot": a})
	g.field.plow(a)
	g.coins = 0
	p.advance(20.0)
	_check(results.size() == 1 and results[0].is_empty(), "an overtaken job reports an empty result")
	g.coins = 1000000
	for k in PlayerSystem.queue_max() + 5:
		p.enqueue({"kind": "plow", "plot": g.index_of(22 + k / 10, k % 10)})
	_eq(p.queue.size(), PlayerSystem.queue_max(), "the queue fills to its limit and no further")
	# The farmer is saved (name, look, place); the queue is not.
	p.clear_queue()
	p.farmer_name = "Asha"
	p.farm_name = "Mango Acres"
	p.look["hat"] = "cap"
	p.pos = Vector2(4.5, 7.5)
	p.enqueue({"kind": "plow", "plot": b})
	var data := {}
	p.save_to(data)
	var back: Dictionary = JSON.parse_string(JSON.stringify(data))
	p.reset()
	p.load_from(back)
	_eq(p.farmer_name, "Asha", "the farmer's name is saved")
	_eq(p.farm_name, "Mango Acres", "and the farm's")
	_eq(str(p.look["hat"]), "cap", "and their look")
	_eq(p.pos, Vector2(4.5, 7.5), "and where they stand")
	_check(p.queue.is_empty(), "but not the queue")
	_done(g)


func test_120_one_search_finds_the_nearest_side_and_the_grid_follows_every_move() -> void:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, 10, 10)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in range(0, 9):
		grid.set_point_solid(Vector2i(5, y), true)          # a wall with a gap at the bottom
	var goals: Array[Vector2i] = [Vector2i(9, 0), Vector2i(4, 0), Vector2i(6, 9)]
	var way := PlayerSystem._nearest_way(grid, Vector2i(0, 0), goals)
	_eq(way[-1], Vector2i(4, 0), "the nearest reachable goal is chosen")
	_eq(way.size(), 5, "by the fewest steps")
	var round := PlayerSystem._nearest_way(grid, Vector2i(0, 0), [Vector2i(9, 0)] as Array[Vector2i])
	_check(round.has(Vector2i(5, 9)), "a goal behind the wall is reached through the gap")
	for k in range(1, round.size()):
		_check(not grid.is_point_solid(round[k]), "never through the wall")
	grid.set_point_solid(Vector2i(5, 9), true)
	_check(PlayerSystem._nearest_way(grid, Vector2i(0, 0), [Vector2i(9, 0)] as Array[Vector2i]).is_empty(),
		"no way at all gives nothing")
	# The walking grid follows a move that leaves the number of objects the same.
	var g := _farm()
	g.coins = 100000
	g.buy_and_place("hay_bale", 2, 2)
	var p := g.player
	_check(p._walkable().is_point_solid(Vector2i(2, 2)), "the hay bale's tile is solid")
	var to := g.nearest_free_spot("hay_bale", 6, 6)
	_check(g.move_object(int(g.object_at(g.index_of(2, 2))["uid"]), to.x, to.y), "moved")
	_check(not p._walkable().is_point_solid(Vector2i(2, 2)), "its old tile is free again")
	_check(p._walkable().is_point_solid(Vector2i(to.y, to.x)), "its new tile is solid")
	_done(g)


## A path is ground to walk on (owner, 2 Dec: a new farm has a lane from the farmhouse to the Barn): the farmer
## crosses a line of path pieces straight, where the same line of hay bales (test 118) sends them round its end.
func test_678_the_farmer_walks_over_a_path() -> void:
	var g := _farm()
	g.coins = 100000
	g.farm_size = GameState.MAX_SIZE
	var p := g.player
	p.pos = Vector2(20.5, 20.5)
	for r in range(17, 24):
		_check(g.buy_and_place("dirt_path", r, 22), "a path piece at row %d" % r)
	p.enqueue({"kind": "plow", "plot": g.index_of(20, 24)})
	var walked := 0.0
	var crossed := false
	while p.queue.size() > 0 and walked < 20.0:
		p.advance(0.05)
		walked += 0.05
		if int(p.pos.x) == 22 and int(p.pos.y) >= 17 and int(p.pos.y) < 24:
			crossed = true
	_eq(g.field.phase(g.index_of(20, 24)), GameState.Phase.PLOWED, "the plot beyond the path is plowed")
	_check(crossed, "by walking over the path")
	_check(walked < 6.0 / PlayerSystem.WALK_SPEED + PlayerSystem.ACTION_SECONDS, "the short way (%.1f s)" % walked)
	_done(g)



## Owner, 22 Dec: sixty plots tapped and the game closed lost all that was not done. The queue is saved, and taken up
## when the farm opens: what can still be done, in its order, paid for as any job is.
func test_851_the_farmer_takes_up_what_was_left_when_the_game_closed() -> void:
	var g := _farm()
	g.coins = 1000
	var plots: Array[int] = [g.index_of(8, 8), g.index_of(8, 9), g.index_of(8, 10)]
	for i in plots:
		g.player.enqueue({"kind": "plow", "plot": i})
	var data := {}
	g.player.save_to(data)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(data))   # (as a save holds it: every number a decimal)
	(saved["farmer_jobs"] as Array).append_array([{"kind": "plow"}, {"kind": "collect"}, {"kind": "dance", "plot": 3},
		{"kind": "vehicle", "item": "tractor"}, {"kind": "plow", "plot": 999999}, 7])   # (a hand-edited save)
	g.player.clear_queue()
	g.field.plow(plots[1])   # (done meanwhile: let go)
	g.player.load_from(saved)
	var again := {}
	g.player.save_to(again)
	_eq((again["farmer_jobs"] as Array).size(), (saved["farmer_jobs"] as Array).size(), "saved before it starts: kept")
	g.player.advance(0.01)
	_eq(g.player.queue.map(func(j: Dictionary) -> int: return int(j["plot"])), [plots[0], plots[2]],
		"the jobs that can still be done, in their order")
	g.player.advance(60.0)
	_eq(g.field.phase(plots[2]), GameState.Phase.PLOWED, "and they are done")
	g.player.enqueue({"kind": "plow", "plot": g.index_of(8, 11)})
	g.player.reset()
	g.player.advance(0.01)
	_check(g.player.queue.is_empty(), "a farm begun anew has none")
	_done(g)


## Owner's pick A, 22 Dec (harvest and replant in one swipe): a harvest that carries the seed in hand (`then`) plants it
## in the same visit, once, before the next job; the coins the rest of the queue needs are not spent on it.
func test_854_a_harvest_with_a_seed_in_hand_plants_it_in_the_same_visit() -> void:
	var g := _farm()
	g.coins = 5000
	var p := g.player
	var plots: Array[int] = [g.index_of(8, 8), g.index_of(8, 9)]
	var ripen := func() -> void:
		for i in plots:
			g.plots[i] = {"state": "planted", "crop": "wheat",
				"planted_at": g.now() - int(g.crops["wheat"]["grow_seconds"])}
	ripen.call()
	var done: Array[String] = []
	p.action_done.connect(func(job: Dictionary, result: Dictionary) -> void:
		done.append("%s %d%s" % [job["kind"], plots.find(int(job["plot"])), "" if not result.is_empty() else " nothing"]))
	for i in plots:
		_eq(p.enqueue({"kind": "harvest", "plot": i, "then": "strawberries"}), PlayerSystem.Refused.NONE, "queued")
	var took := 0.0
	while not p.queue.is_empty() and took < 60.0:
		p.advance(0.05)
		took += 0.05
	_eq(done, ["harvest 0", "plant 0", "harvest 1", "plant 1"] as Array[String], "each plot done before the next")
	for i in plots:
		_eq(str(g.field.crop_at(i)), "strawberries", "the seed in hand stands there, not what was harvested")
		_eq(g.field.phase(i), GameState.Phase.GROWING, "and grows")
	# Short of coins: harvested, left plowed, and what is queued behind it still paid for.
	ripen.call()
	var cost := int(g.crops["strawberries"]["seed_cost"])
	p.enqueue({"kind": "harvest", "plot": plots[0], "then": "strawberries"})
	p.enqueue({"kind": "plow", "plot": g.index_of(8, 10)})
	done.clear()
	p.action_done.connect(func(job: Dictionary, _r: Dictionary) -> void:
		if job["kind"] == "harvest":
			g.coins = Balance.i("economy.plow_cost") + cost - 1)
	p.advance(60.0)
	_eq(done, ["harvest 0", "plow -1"] as Array[String], "no seed bought with the plow's coins")
	_eq(g.field.phase(plots[0]), GameState.Phase.PLOWED, "the plot is left plowed")
	# A closed game keeps the seed with its harvest.
	g.coins = 5000
	p.enqueue({"kind": "harvest", "plot": plots[1], "then": "strawberries"})
	var data := {}
	p.save_to(data)
	p.load_from(JSON.parse_string(JSON.stringify(data)))
	p.advance(60.0)
	_eq(str(g.field.crop_at(plots[1])), "strawberries", "saved and taken up with its seed")
	_done(g)


## The farm's side of it: with a seed in hand a ripe plot's job carries the seed; with any other tool it is a harvest.
func test_855_only_a_seed_in_hand_replants() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	var grid := FarmGrid.new()
	var i := Game.index_of(8, 8)
	Game.plots[i] = {"state": "planted", "crop": "wheat",
		"planted_at": Game.now() - int(Game.crops["wheat"]["grow_seconds"])}
	grid.tool = "plant"
	grid.selected_crop = "strawberries"
	_eq(grid.job_for(i), {"kind": "harvest", "plot": i, "then": "strawberries"}, "a seed in hand does both")
	for tool: String in ["hand", "plow", "harvest", "fertilize"]:
		grid.tool = tool
		_eq(grid.job_for(i), {"kind": "harvest", "plot": i}, "%s only harvests" % tool)
	grid.tool = "plant"
	grid.selected_crop = ""
	_eq(grid.job_for(i), {"kind": "harvest", "plot": i}, "and so does the tool with no seed picked")
	grid.free()
	Game.reset_game()


## What is free is not asked for in coins (an outside audit, 30 Dec): with none in hand a bag of fertilizer, a goal's
## gift seed and a pollinated one each cover one queued job, and a second is refused.
func test_1015_the_queue_knows_what_is_free() -> void:
	var g := _farm()
	var p := g.player
	g.farm_size = GameState.MAX_SIZE
	var seed_cost := int(g.crops["wheat"]["seed_cost"])
	var plowed: Array[int] = []
	var growing: Array[int] = []
	for c in 4:
		plowed.append(g.index_of(20, 3 + c))
		g.plots[plowed[c]] = {"state": "plowed"}
		growing.append(g.index_of(22, 3 + c))
		g.plots[growing[c]] = {"state": "planted", "crop": "wheat", "planted_at": g.now()}
	g.coins = 0
	g.fertilizer_bags = 1
	_eq(p.enqueue({"kind": "fertilize", "plot": growing[0]}), PlayerSystem.Refused.NONE, "a bag in hand is enough")
	_eq(p.enqueue({"kind": "fertilize", "plot": growing[1]}), PlayerSystem.Refused.COINS, "one bag, one plot")
	g.goals.give_seeds("wheat", 1)
	g.bees.pollinated["wheat"] = [1, g.now() + 86400]
	for c in 2:
		_eq(p.enqueue({"kind": "plant", "plot": plowed[c], "crop": "wheat"}), PlayerSystem.Refused.NONE,
			"a gift seed, then a pollinated one (%d)" % c)
	_eq(p.enqueue({"kind": "plant", "plot": plowed[2], "crop": "wheat"}), PlayerSystem.Refused.COINS, "and no third")
	_eq(p.committed(), 0, "nothing is owed")
	g.coins = seed_cost
	_eq(p.enqueue({"kind": "plant", "plot": plowed[2], "crop": "wheat"}), PlayerSystem.Refused.NONE, "a third is paid for")
	_eq(p.enqueue({"kind": "plant", "plot": plowed[3], "crop": "wheat"}), PlayerSystem.Refused.COINS, "a fourth is not")
	_check(p.cancel({"kind": "plant", "plot": plowed[0], "crop": "wheat"}), "one taken back")
	_eq(p.enqueue({"kind": "plant", "plot": plowed[3], "crop": "wheat"}), PlayerSystem.Refused.NONE, "frees its seed")
	p.advance(120.0)
	_check(g.field.is_fertilized(growing[0]) and g.fertilizer_bags == 0, "the bag was used")
	for c in [1, 2, 3]:
		_eq(g.field.phase(plowed[c]), GameState.Phase.GROWING, "every job taken was done (%d)" % c)
	_eq(g.coins, 0, "for one seed's price")
	# (Coins spent on something else while jobs waited: a replant with a gift seed costs nothing more, so it goes on.)
	g.plots[plowed[0]] = {"state": "plowed"}
	g.plots[plowed[1]] = {"state": "plowed"}
	g.coins = seed_cost
	_eq(p.enqueue({"kind": "plant", "plot": plowed[0], "crop": "wheat"}), PlayerSystem.Refused.NONE, "one paid for")
	g.coins = 0
	var other: String = g.crop_order.filter(func(id: String) -> bool: return id != "wheat" and g.is_unlocked(id))[0]
	g.goals.give_seeds(other, 1)
	p._replant({"plot": plowed[1], "then": other})
	_check(p.is_queued({"kind": "plant", "plot": plowed[1]}), "a free replant is not refused for coins")
	_done(g)
