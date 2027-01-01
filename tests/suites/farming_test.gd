extends TestSuite
## Plowing, planting, growing, harvesting, withering, and levelling up.

const FREE_TILES := 84   # of a new farm's 144: what its buildings, plots, animals and scenery must leave to plow
                         # (84 since its tractor stands on two tiles: the scale bible, 15 Dec)

const FREE_WHOLE := 55  # ..and of one brought back (its pond, yard and flowers)


func test_01_new_farm_starts_like_the_classic_opening() -> void:
	var g := _farm()
	_eq(g.coins, Balance.i("economy.start_coins"), "starting coins")
	_eq(g.gems, Balance.i("economy.start_gems"), "starting gems")
	_eq(g.farm_size, GameState.START_SIZE, "starting size")
	for c in GameState.STARTER_ROW:   # (owner, 2 Dec: a row to harvest with one drag, a row to plant)
		_eq(g.field.phase(g.index_of(5, 4 + c)), GameState.Phase.RIPE, "starter strawberries ripe (%d)" % c)
	for c in GameState.STARTER_PLOWED:
		_eq(g.field.phase(g.index_of(6, 4 + c)), GameState.Phase.PLOWED, "plowed starter plot (%d)" % c)
	_eq(g.field.phase(g.index_of(7, 4)), GameState.Phase.GROWING, "half-grown plot growing")
	# The Welcome chain teaches a new farm (welcome_test 500); the three-step tutorial stays for farms without goals.
	_eq(g.tutorial_step, GameState.Tutorial.DONE, "the old tutorial gives way to the Welcome chain")
	_check(g.goals.chain_step.has("welcome"), "a new farm is on the Welcome chain")
	var ids: Array = g.objects.map(func(o): return o["id"])
	for want in ["farmhouse", "barn", "mailbox", "farm_stand", "cow", "apple_tree"]:
		_check(ids.has(want), "starter farm has a %s" % want)
	_eq(ids.count("chicken"), 3, "three starter chickens (a row to collect with one drag)")
	for o in g.objects:
		if o["id"] in ["chicken", "cow", "apple_tree"]:
			_check(g.is_ready(o), "starter %s has its first collect waiting" % o["id"])
	_check(g.storage.barn().get("broken", false), "the barn starts broken")
	_check(not g.is_occupied(g.index_of(5, 4)), "no object on the starter crops")
	_done(g)


## A new farm is laid out as a farm someone lives on (StarterFarm; owner, 2 Dec: "thoughtfully designed... a clear
## focal point... sufficiently spacious without making it look empty"): every piece of its scenery stands where
## the layout says, on the farm and on nothing else, is marked as the farm's own start, and most of the land is
## still free to plow (a fuller layout left the play bot no room for the tree a goal asked for).
func test_676_a_new_farm_is_laid_out_and_leaves_room() -> void:
	var g := _farm(false, true)
	var marked := 0
	for o: Dictionary in g.objects:
		if bool(o.get(StarterFarm.MARK, false)):
			marked += 1
	_eq(marked, StarterFarm.scenery().size(), "every piece of the layout was placed (none fell on another)")
	for piece: Array in StarterFarm.scenery():
		var at := g.object_at(g.index_of(int(piece[1]), int(piece[2])))
		_check(str(at.get("id", "")) == str(piece[0]) and g.on_farm(g.index_of(int(piece[1]), int(piece[2]))),
			"%s stands at row %d, column %d" % piece)
	_eq(str(g.object_at(g.index_of(StarterFarm.COW.x, StarterFarm.COW.y)).get("id", "")), "cow",
		"the cow stands behind the rail")
	var free := 0
	for r in g.farm_size:
		for c in g.farm_size:
			var i := g.index_of(r, c)
			if not g.is_occupied(i) and g.field.phase(i) == GameState.Phase.GRASS:
				free += 1
	_check(free >= FREE_TILES, "most of a new farm is free to plow (%d tiles, at least %d)" % [free, FREE_TILES])
	_done(g)


## A run-down new farm is brought back a part at a time by Maple's steps (StarterMends): each finished step's pieces
## arrive where the layout says and its long grass goes; the dead crops are cleared; everything it uses is in the
## first release; and it is all kept in the save.
func test_1011_maples_steps_bring_the_farm_back() -> void:
	var g := _farm(false, true)
	var mends := StarterFarm.mends()
	_eq(mends.size(), (g.goals.chain_of(str(StarterFarm.data()["chain"]))["steps"] as Array).size(), "a part a step")
	_check(g.starter.run_down(), "a new farm is run down")
	for at: Array in StarterFarm.data()["dead"]:
		_eq(g.field.phase(g.index_of(int(at[0]), int(at[1]))), GameState.Phase.WITHERED, "its crops died at %s" % [at])
	for at: Array in StarterFarm.weeds(0):
		var i := g.index_of(int(at[0]), int(at[1]))
		_check(g.on_farm(i) and not g.is_occupied(i) and g.field.phase(i) == GameState.Phase.GRASS,
			"long grass at %s stands on bare lawn" % [at])
	var grass := StarterFarm.weeds(0).size()
	for step in mends.size():
		g.goals._claim_chain("welcome")
		_eq(g.starter.mended, step + 1, "step %d brings its part" % (step + 1))
		for piece: Array in mends[step].get("add", []):
			var o := g.object_at(g.index_of(int(piece[1]), int(piece[2])))
			_check(str(o.get("id", "")) == str(piece[0]) and bool(o.get(StarterFarm.MARK, false)), "%s stands" % [piece])
			_check(Release.has(str(piece[0])), "%s is in the release" % piece[0])
		var left := StarterFarm.weeds(step + 1).size()
		_check(left < grass or mends[step].get("clear", false), "less long grass after step %d" % (step + 1))
		grass = left
		if step == 3:   # (kept half way)
			var data := {}
			g.starter.save_to(data)
			g.starter.mended = 0
			g.starter.load_from(data)
			_eq(g.starter.mended, 4, "how far it is stays with the farm")
	_eq(grass, 0, "no long grass at the end")
	_check(not g.starter.run_down(), "and the farm is whole")
	for at: Array in StarterFarm.data()["dead"]:
		_check(g.field.phase(g.index_of(int(at[0]), int(at[1]))) != GameState.Phase.WITHERED, "the dead crops are gone")
	var free := 0
	for i in g.plots.size():
		if g.on_farm(i) and not g.is_occupied(i) and g.field.phase(i) == GameState.Phase.GRASS:
			free += 1
	_check(free >= FREE_WHOLE, "a farm brought back leaves room (%d tiles, at least %d)" % [free, FREE_WHOLE])
	g.starter.load_from({})
	_check(not g.starter.run_down(), "a farm saved before this has nothing to come")
	_done(g)


## The dead crops of a new farm are its scenery (the review of 30 Dec): nobody is offered an ad or an Unwither for them.
func test_1019_a_new_farms_dead_crops_are_not_the_players_loss() -> void:
	var g := _farm(false, true)
	_eq(g.withered_count(), 0, "nothing of the player's has withered")
	_check(not g.use_unwither(), "nothing to unwither")
	var dead: Array = StarterFarm.data()["dead"][0]
	var i := g.index_of(int(dead[0]), int(dead[1]))
	_eq(g.field.phase(i), GameState.Phase.WITHERED, "they stand there all the same")
	g.plots[i] = {"state": "planted", "crop": "wheat", "planted_at": 0}
	g.plot_changed.emit(i)
	_eq(g.withered_count(), 1, "one of the player's own counts")
	_eq(g.clear_withered(), 1, "and it alone is cleared by the away card's Clear")
	for at: int in g.plots.size():
		if g.plots[at].has(StarterFarm.MARK):
			_check(not g.clear_withered_at(at), "a Harvester passing leaves the old farm's to Maple")
			_eq(g.field.phase(at), GameState.Phase.WITHERED, "so it can still be brought back")
	_done(g)


## What the player has put somewhere stays: a part that comes back leaves that tile out, and plots they use.
func test_1012_the_player_comes_first() -> void:
	var g := _farm(false, true)
	g.add_object({"uid": g.next_uid, "id": "hay_bale", "row": 1, "col": 3, "t": g.now()})
	g.next_uid += 1
	var i := g.index_of(2, 3)
	g.plots[i] = {"state": "plowed"}
	g.starter.step_done("welcome", 0)
	_eq(str(g.object_at(g.index_of(1, 3))["id"]), "hay_bale", "their hay bale stays")
	_check(not g.is_occupied(i) and g.field.phase(i) == GameState.Phase.PLOWED, "and their plot")
	_eq(str(g.object_at(g.index_of(2, 4))["id"]), "yellow_flower_bed", "the rest comes")
	g.starter.step_done("barley_coop", 3)
	_eq(g.starter.mended, 1, "another neighbour's steps bring nothing")
	_done(g)


## The long grass drawn is what is still run down and bare: gone where the player plows, and all of it on a farm
## brought back.
func test_1013_long_grass_goes_as_the_farm_is_used() -> void:
	Game.starter_scenery = true
	Game.reset_game()
	Game.starter_scenery = false
	var over := Overgrowth.new()
	add_child(over)
	_eq(over.tiles.size(), StarterFarm.weeds(0).size(), "it stands where the layout says")
	var i := Game.index_of(5, 0)
	_check(over.tiles.has(i), "(there too)")
	Game.plots[i] = {"state": "plowed"}
	Game.plot_changed.emit(i)
	await get_tree().process_frame
	_check(not over.tiles.has(i), "plowed: gone")
	Game.starter.mended = StarterFarm.mends().size()
	Game.objects_changed.emit()
	await get_tree().process_frame
	_check(over.tiles.is_empty() and over._stands.is_empty(), "brought back: none, and nothing drawn")
	over.queue_free()
	Game.reset_game()
	_check(not Game.starter.run_down(), "rule tests' open farm is not run down")


## The first visit closes on a level-up: harvesting the ripe plots, collecting the animals and plowing a field of
## ten (about half the coins in hand) reaches level 2 (data/balance.json level_xp; it took 55 XP, three visits).
func test_01b_first_visit_reaches_level_2() -> void:
	var g := _farm()
	g.field.harvest(g.index_of(5, 4))
	g.field.harvest(g.index_of(5, 5))
	for o in g.objects.duplicate():
		if g.is_ready(o):
			g.collect(int(o["uid"]))
	var plowed := 0   # (FarmVille's level 2 is at 15 XP: a dozen plots and two harvests, 3 Dec)
	for i in g.plots.size():
		if g.level() >= 2 or plowed == 14:
			break
		if g.on_farm(i) and not g.is_occupied(i) and g.plots[i]["state"] == "grass" and g.field.plow(i):
			g.field.plant(i, "strawberries")
			plowed += 1
	_check(plowed <= 14, "a dozen or so plots plowed and planted")
	_check(g.coins > 0, "with coins left over")
	_eq(g.level(), 2, "level 2 in the first visit")
	_done(g)






func test_02_plow_plant_grow_wither() -> void:
	var g := _farm()
	var i := _free(g)
	_check(g.field.plow(i), "plow grass")
	_eq(g.coins, Balance.i("economy.start_coins") - Balance.i("economy.plow_cost"), "plow cost")
	_check(not g.field.plow(i), "can't plow twice")
	_check(not g.field.plant(i, "cotton"), "locked crop refused at level 1")
	_check(g.field.plant(i, "strawberries"), "plant strawberries")
	_eq(g.field.phase(i), GameState.Phase.GROWING, "growing after planting")
	_skip(g, 4 * 3600)
	_eq(g.field.phase(i), GameState.Phase.RIPE, "ripe after 4 h")
	_skip(g, 4 * 3600 * Balance.i("crops.ripe_window_mult"))   # (the window, twice since 29 Nov)
	_eq(g.field.phase(i), GameState.Phase.WITHERED, "withered after the ripe window")
	_check(g.field.harvest(i).is_empty(), "withered crops can't be harvested")
	_done(g)






func test_03_harvest_pays_and_counts_mastery() -> void:
	var g := _farm()
	var i := _free(g)
	var before := g.coins
	var result := _grow_and_harvest(g, i, "strawberries")
	_eq(result["coins"], 35, "strawberry harvest coins")
	_eq(g.coins, before - Balance.i("economy.plow_cost") - 10 + 35, "coin balance after the cycle")
	_eq(g.field.phase(i), GameState.Phase.PLOWED, "plot is plowed again after harvest")
	_eq(g.mastery.points_of("strawberries"), 1, "mastery count")
	_done(g)






func test_04_fertilizer_adds_twenty_percent_and_double_mastery() -> void:
	var g := _farm()
	var i := _free(g)
	g.field.plow(i)
	_check(not g.field.fertilize(i), "can't fertilize an empty plot")
	g.field.plant(i, "strawberries")
	_check(g.field.fertilize(i), "fertilize a growing crop")
	_check(not g.field.fertilize(i), "can't fertilize twice")
	_skip(g, 4 * 3600)
	var result := g.field.harvest(i)
	_eq(result["coins"], 42, "35 coins + 20%")
	_eq(g.mastery.points_of("strawberries"), 2, "fertilized harvest counts double")
	_done(g)






func test_05_unwither_revives_withered_crops() -> void:
	var g := _farm()
	var i := _free(g)
	g.field.plow(i)
	g.field.plant(i, "strawberries")
	_skip(g, 9 * 3600 + 4 * 3600 * (Balance.i("crops.ripe_window_mult") - 1))   # (the longer window)
	_eq(g.field.phase(i), GameState.Phase.WITHERED, "withered")
	var held := g.unwithers
	_check(g.use_unwither(), "use unwither")
	_eq(g.field.phase(i), GameState.Phase.RIPE, "ripe again")
	_eq(g.unwithers, held - 1, "one unwither used")
	_done(g)






func test_06_level_up_pays_coins_and_a_gem() -> void:
	var g := _farm()
	var coins := g.coins
	var gems := g.gems
	g.add_xp(g.xp_for_level(2))
	_eq(g.level(), 2, "reached level 2")
	_eq(g.coins, coins + g.level_reward(2), "level reward coins")
	_eq(g.gems, gems + Balance.i("economy.gems_per_level"), "level reward gem")
	_done(g)






func test_07_ribbons_award_tiers() -> void:
	var g := _farm()
	g.coins = 10000
	for r in range(8, 12):
		for c in range(7, 12):
			g.field.plow(g.index_of(r, c))
	_eq(g.ribbons.stat("plowed"), 20, "plowed counter")
	_eq(int(g.ribbons.ribbon_tiers.get("plow_pro", 0)), 1, "Plow Pro yellow ribbon at 20 plots")
	_done(g)


func test_114_the_sell_tool_clears_plots_back_to_grass() -> void:
	# FarmVille's delete: a plot put down by mistake goes back to grass, free; a crop on it is lost.
	var g := _farm()
	var i := g.index_of(10, 10)
	_check(not g.field.can_clear_plot(i), "grass is already grass")
	_check(g.field.plow(i), "plowed")
	var coins := g.coins
	_check(g.field.clear_plot(i), "a plowed plot clears")
	_eq(g.field.phase(i), GameState.Phase.GRASS, "back to grass")
	_eq(g.coins, coins, "for free")
	g.field.plow(i)
	g.field.plant(i, g.crops.keys()[0])
	_check(g.field.clear_plot(i), "a growing crop clears too (the tool asks first)")
	_eq(g.field.crop_at(i), "", "and the crop is gone")
	var j := g.index_of(6, 6)
	g.buy_and_place("hay_bale", 6, 6)
	_check(g.is_occupied(j) and not g.field.can_clear_plot(j), "nothing is cleared from under an object")
	_check(not g.field.clear_plot(j), "and clearing there does nothing")
	_done(g)


## Every crop, at its exact edges: one second before ripe it grows and can't be picked; at ripe it can; one
## second before its ripe window closes it still can; at the close it has withered.
func test_40_every_crop_ripens_and_withers_exactly_on_its_edges() -> void:
	var g := _farm()
	g.clock = StillClock.new()   # (the real clock's second could tick between two checks: it failed CI on 3 Dec)
	g.coins = 100000000
	g.xp = g.xp_for_level(120)
	var i := _free(g)
	for id: String in g.crops:
		var crop: Dictionary = g.crops[id]
		var grow := int(crop["grow_seconds"])
		var window := g.field.ripe_window(crop)
		g.field.clear_plot(i)
		g.field.plow(i)
		_check(g.field.plant(i, id), "%s is planted" % id)
		_skip(g, grow - 1)
		_eq(g.field.phase(i), GameState.Phase.GROWING, "%s: a second before ripe it grows" % id)
		_check(g.field.harvest(i).is_empty(), "%s: and can't be picked" % id)
		_skip(g, 1)
		_eq(g.field.phase(i), GameState.Phase.RIPE, "%s: ripe on the second" % id)
		_skip(g, window - 1)
		_eq(g.field.phase(i), GameState.Phase.RIPE, "%s: still ripe a second before the window closes" % id)
		_skip(g, 1)
		_eq(g.field.phase(i), GameState.Phase.WITHERED, "%s: withered as it closes" % id)
	_done(g)


func test_41_nothing_changes_when_a_step_is_refused() -> void:
	var g := _farm()
	var i := _free(g)
	g.field.plow(i)
	g.coins = 0
	_check(not g.field.plant(i, "strawberries"), "no seeds without coins")
	_eq(g.plots[i], {"state": "plowed"}, "the plot is untouched")
	_eq(g.coins, 0, "and no coins went")
	g.coins = 1000
	g.field.plant(i, "strawberries")
	_check(g.field.fertilize(i), "fertilized")
	var coins := g.coins
	_check(not g.field.fertilize(i), "a second fertilizer is refused")
	_eq(g.coins, coins, "without charging for it")
	g.coins = 0
	var j := g.index_of(11, 12)
	_check(not g.field.plow(j), "no plowing without coins")
	_eq(g.field.phase(j), GameState.Phase.GRASS, "the grass is untouched")
	_done(g)


func test_42_the_clock_going_back_and_a_long_absence_are_both_handled() -> void:
	var g := _farm()
	var i := _free(g)
	g.field.plow(i)
	g.field.plant(i, "strawberries")
	_skip(g, -86400)
	_eq(g.field.phase(i), GameState.Phase.GROWING, "planted 'in the future' it is still growing, not ripe")
	_check(g.field.harvest(i).is_empty(), "and can't be picked")
	_skip(g, 86400 + 4 * 3600)
	_eq(g.field.phase(i), GameState.Phase.RIPE, "with the clock right again it ripens on time")
	_skip(g, 30 * 86400)
	_eq(g.field.phase(i), GameState.Phase.WITHERED, "a month away, it has withered")
	_done(g)


func test_43_a_pollinated_crop_stays_ripe_longer_and_pays_once() -> void:
	var g := _farm()
	var i := _free(g)
	g.field.plow(i)
	g.field.plant(i, "strawberries")
	g.plots[i]["pol"] = true
	var window := g.field.ripe_window(g.crops["strawberries"])
	_skip(g, 4 * 3600 + window)
	_eq(g.field.phase(i), GameState.Phase.RIPE, "still ripe past the plain window")
	_skip(g, window * (Balance.i("economy.pollinated_ripe_mult") - 1))
	_eq(g.field.phase(i), GameState.Phase.WITHERED, "withered at the end of the longer one")
	var j := g.index_of(11, 12)
	g.field.plow(j)
	g.field.plant(j, "strawberries")
	_skip(g, 4 * 3600)
	var coins := g.coins
	_check(not g.field.harvest(j).is_empty(), "picked")
	var paid := g.coins - coins
	_check(g.field.harvest(j).is_empty(), "a second pick of the same crop (a job queued twice) gets nothing")
	_eq(g.coins - coins, paid, "so it is paid once")
	_done(g)


func test_44_fertilizer_doubles_mastery_for_every_crop() -> void:
	var g := _farm()
	g.coins = 100000000
	g.xp = g.xp_for_level(120)
	var i := _free(g)
	for id: String in g.crops:
		var before := g.mastery.points_of(id)
		g.field.plow(i)
		g.field.plant(i, id)
		g.field.fertilize(i)
		_skip(g, int(g.crops[id]["grow_seconds"]))
		_check(not g.field.harvest(i).is_empty(), "%s picked" % id)
		_eq(g.mastery.points_of(id) - before, 2, "%s: a fertilized crop counts twice" % id)
	_done(g)


func test_576_the_old_tutorial_never_asks_for_what_is_not_there() -> void:
	# Owner, 19 Nov: "Tap your ripe crops to harvest!" floated over a field of empty plowed plots. A harvest step
	# with nothing ripe moves on to plowing.
	var g := _farm()
	g.tutorial_step = GameState.Tutorial.HARVEST
	_eq(g.tutorial_text(), tr("YOUR_FIRST_CROPS_ARE_READY_TAP"), "ripe starter crops: harvest them")
	for c in GameState.STARTER_ROW:
		g.field.harvest(g.index_of(5, 4 + c))
	_check(not g.any_plot_in(GameState.Phase.RIPE), "nothing ripe now")
	g.tutorial_step = GameState.Tutorial.HARVEST   # (an older save stuck on the step)
	_eq(g.tutorial_text(), tr("CHOOSE_PLOW_THEN_TAP_A_GRASSY"), "nothing ripe: plow next")
	_done(g)


func test_582_phone_notifications_are_few_true_and_never_at_night() -> void:
	# Owner, 19 Nov: phone notifications. Planned from the farm's own timers: the next crop ready (named), the
	# animals, the next day's gift; at most notify.most, notify.gap apart, none in the quiet hours (moved to 8 am).
	var g := _farm()
	var plan := PhoneNotices.plan(g)
	_check(not plan.is_empty() and plan.size() <= Balance.i("notify.most") + 1, "a few: %d" % plan.size())
	_eq(str(plan[-1]["text"]), tr("NOTIFY_COME_BACK"), "the come-back note last, beside the few (owner, 5 Dec)")
	var bias := DayCycle.device_bias_minutes() * 60
	var quiet: Array = Balance.a("notify.quiet")
	for k in plan.size():
		var at := int(plan[k]["at"])
		_check(at > g.now(), "in the future")
		var hour := float(posmod(at + bias, 86400)) / 3600.0
		_check(hour >= float(quiet[1]) and hour < float(quiet[0]), "never in the quiet hours (%.2f)" % hour)
		if k > 0:
			_check(at - int(plan[k - 1]["at"]) >= Balance.i("notify.gap"), "an hour apart at least")
	var texts := plan.map(func(r: Dictionary) -> String: return str(r["text"]))
	_check(texts.any(func(t: String) -> bool: return t.contains("ready to harvest") or t.contains("daily gift")),
		"it says what is waiting %s" % str(texts))
	# A moment at 11 pm is moved to the end of the quiet hours, the next morning.
	var day := floori((g.now() + bias) / 86400.0) * 86400
	var late := day + 23 * 3600 - bias
	_eq(PhoneNotices._out_of_quiet(late, bias), day + 86400 + int(float(quiet[1]) * 3600) - bias, "11 pm -> 8 am")
	_done(g)


## Owner, 5 Dec: notices for a build done, workshop goods, trees, a repair, the Farm Pass and the weather too.
func test_742_more_phone_notices() -> void:
	var g := _farm()
	BuildTimers.take_time = true
	g.coins = 1000000
	g.add_xp(g.xp_for_level(4))
	g.plots.fill({"state": "grass"})   # (no crops: the build's note is the soonest)
	_check(g.buy_and_place("chicken_coop", 8, 8), "a coop on its way")
	var plan := PhoneNotices.plan(g)
	var texts := plan.map(func(r: Dictionary) -> String: return str(r["text"]))
	_check(texts.has(tr("NOTIFY_BUILT") % g.name_of("chicken_coop")), "its build done: %s" % str(texts))
	var more := PhoneNotices._more(g)
	_check(more.size() >= 1, "the more notes")
	BuildTimers.take_time = false
	_done(g)


func test_585_a_young_farm_is_helped_to_plant_once_a_day() -> void:
	# Owner, 19 Nov ("a gentler start"): for its first week a farm short of seed money for a few plots is topped up
	# once a day; the first day is the starting coins' and Welcome's, and a grown farm is never helped.
	var g := _farm()
	var need := Balance.i("economy.young_farm_plots") * (g.cheapest_seed_cost() + Balance.i("economy.plow_cost"))
	_check(g.any_plot_in(GameState.Phase.GRASS) or g.any_plot_in(GameState.Phase.PLOWED), "room to plant")
	g.coins = 0
	g.check_rescue()
	_eq(g.coins < need, true, "not on the first day")
	g.born_day = g.day_number() - 1
	g.helped_day = g.born_day
	g.coins = 0
	g.check_rescue()
	_check(g.coins >= need, "the second day: enough for a few plots (%d)" % g.coins)
	g.coins = 0
	g.check_rescue()
	_check(g.coins < need, "once a day")
	g.born_day = g.day_number() - Balance.i("economy.young_farm_days")
	g.helped_day = -1
	g.check_rescue()
	_check(g.coins < need, "a grown farm is not helped")
	_done(g)


func test_586_the_rare_coop_gives_the_eggs_it_asks_to_open() -> void:
	# Owner, 19 Nov: the rare coop project could never finish (Mystery Eggs too rare); its middle step now gives
	# the eggs its last step asks to open, through the goal reward "eggs".
	var g := _farm()
	var before := int(g.mystery.mystery_eggs.get("white", 0))
	g.goals.give({"eggs": {"white": 2}})
	_eq(int(g.mystery.mystery_eggs.get("white", 0)) - before, 2, "two white Mystery Eggs given")
	var chain := g.goals.project_of("rare_coop")
	_check(not chain.is_empty(), "the rare coop project exists")
	var given := 0
	var asked := 0
	for s: Dictionary in chain.get("stages", []):
		given += int((s.get("reward", {}) as Dictionary).get("eggs", {}).get("white", 0))
		for t: Dictionary in s.get("tasks", []):
			if str(t.get("do")) == "open_egg":
				asked += int(t.get("n", 0))
	_check(given >= asked and asked > 0, "gives %d, asks %d" % [given, asked])
	_done(g)


func test_597_a_stray_is_fed_from_the_barn_to_be_adopted() -> void:
	# Owner, 19 Nov: "we decided to feed animal feed to the stray animal to adopt it" (FarmVille's adoption task):
	# a few feedings of a feed its kind eats, one unit each from the Barn, then it is the farm's.
	var g := _farm(true)
	g.feeds.active = true
	g.xp = g.xp_for_level(8)
	_check(g.strays._spawn_stray(), "a stray came")
	var uid := g.next_uid - 1
	var stray := g.object_by_uid(uid)
	g.feeds.stock = {}
	_eq(g.strays.feed_stray(uid), "STRAY_NO_FEED", "no feed it eats: not fed")
	var eats := ""
	for f in g.feeds.feed_ids():
		if g.feeds.grade(stray, f) > 0.0:
			eats = f
	_check(eats != "", "its kind eats something")
	g.feeds.stock = {eats: 10}
	for k in g.strays.feeds_needed() - 1:
		_eq(g.strays.feed_stray(uid), "fed", "fed %d" % (k + 1))
		_check(g.object_by_uid(uid).get("stray", false), "still a stray")
	_eq(g.strays.feed_stray(uid), "adopted", "the last feeding adopts it")
	_check(not g.object_by_uid(uid).get("stray", false), "it is the farm's")
	_eq(g.feeds.count(eats), 10 - g.strays.feeds_needed(), "a unit each feeding")
	_done(g)


func test_596_neighbours_send_a_few_things_a_day_not_dozens() -> void:
	# Owner, 19 Nov: a new farm's inbox had 60 things waiting.
	var g := _farm()
	for k in 3:
		_skip(g, 86400)
		g.social.settle()
	_check(g.social.inbox.size() <= 3 * Balance.i("social.mail_per_day"), "a few a day: %d" % g.social.inbox.size())
	_check(g.social.inbox.size() <= Balance.i("social.inbox_limit"), "never past the limit")
	_done(g)


func test_674_a_return_is_a_harvest_clear_withered_and_a_free_unwither_a_day() -> void:
	# (Owner's pick 2B, 29 Nov: crops stay ripe twice as long, the away card clears withered plots in one tap, and
	# one Unwither comes a day while a farm holds fewer than economy.free_unwithers_most.)
	var g := _farm()
	var i := _free(g)
	g.field.plow(i)
	g.field.plant(i, "strawberries")
	_skip(g, 4 * 3600 + 4 * 3600 * Balance.i("crops.ripe_window_mult") + 60)
	_eq(g.field.phase(i), GameState.Phase.WITHERED, "withered after its (longer) window")
	var coins := g.coins
	_check(g.clear_withered() >= 1 and g.withered_count() == 0, "Clear clears them all (the farm's first crops too)")
	_eq(g.field.phase(i), GameState.Phase.PLOWED, "plowed and ready to plant")
	_eq(g.coins, coins, "for nothing")
	g.unwithers = 0
	g.unwither_day = -1
	g.check_rescue()
	_eq(g.unwithers, 1, "a free Unwither today")
	g.check_rescue()
	_eq(g.unwithers, 1, "one a day")
	g.unwithers = Balance.i("economy.free_unwithers_most")
	g.unwither_day = -1
	g.check_rescue()
	_eq(g.unwithers, Balance.i("economy.free_unwithers_most"), "never more than the most kept")


## The plot tray (Township's way): a tap by hand on a plot wanting work offers its tool; a tap on that tool works
## the plot; the tool in hand before comes back; a usable vehicle that does the job is offered beside it.
func test_675_the_plot_tray_offers_the_tool_a_plot_wants() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	var grid := FarmGrid.new()
	grid.tool = "hand"
	var grass := -1
	for i in Game.farm_size * Game.farm_size:
		if Game.on_farm(i) and Game.object_at(i).is_empty() and Game.field.phase(i) == GameState.Phase.GRASS:
			grass = i
			break
	_check(grass >= 0, "a grass plot")
	_check(not grid.offers_tray(grass), "the tray is off (owner, 2 Dec: a plowed plot opens the Market's seeds)")
	var tools := grid.tray_tools(grass)
	_eq(str(tools[0]["tool"]), "plow", "grass wants the hoe")
	grid.tray_begin("plow", "", Vector2.ZERO)
	_eq(grid.tool, "plow", "the hoe is in hand while pressed")
	grid.tray_end(grass)
	_eq(grid.tool, "hand", "and the hand is back after")
	_check(Game.player.queued_plots().has(grass), "the tap queued the plow there")
	grid.tool = "plow"
	_check(not grid.offers_tray(grass), "with a tool in hand, a tap is that tool's (no tray)")
	grid.tool = "hand"
	Game.field.plow(grass)
	Game.player.clear_queue()
	grid.last_crop = ""
	_eq(str(grid.tray_tools(grass)[0]["tool"]), "plant", "a plowed plot wants seeds")
	_eq(str(grid.tray_tools(grass)[0]["crop"]), "", "none in hand yet: picking one comes first")
	grid.last_crop = "strawberries"
	_eq(str(grid.tray_tools(grass)[0]["crop"]), "strawberries", "the last seed, ready to plant")
	grid.free()
	Game.reset_game()


## FarmVille's planting (owner, 2 Dec: "planting should just open the market"): a tap by hand on a plowed plot asks
## for seeds (the HUD opens the Market's Seeds page); a withered one is re-tilled by hand; nothing pops up.
func test_686_a_plowed_plot_tapped_by_hand_asks_for_seeds() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	var grid := FarmGrid.new()
	grid.tool = "hand"
	var asked: Array = []
	grid.seeds_wanted.connect(func(p: int) -> void: asked.append(p))
	var spot := -1
	for i in Game.farm_size * Game.farm_size:
		if Game.on_farm(i) and Game.object_at(i).is_empty() and Game.field.phase(i) == GameState.Phase.GRASS:
			spot = i
			break
	Game.field.plow(spot)
	_check(spot >= 0 and Game.field.phase(spot) == GameState.Phase.PLOWED, "a plowed plot")
	grid.work_plot(spot)
	_eq(asked, [spot], "it asks for seeds for that plot")
	_eq(grid.find_children("*", "HudTray", true, false).size(), 0, "and nothing pops up on the field")
	grid.tool = "plant"
	grid.selected_crop = "strawberries"
	grid.work_plot(spot)
	_check(Game.player.queued_plots().has(spot), "with a seed in hand the same tap plants")
	Game.player.clear_queue()
	grid.free()
	Game.reset_game()


## A clock that stands still, so a test's own skips are the only time that passes.
class StillClock extends TrustedClock:
	var at := float(int(Time.get_unix_time_from_system()))

	func now_f() -> float:
		return at


## Owner, 6 Dec (a tester: "when I tap, it doesn't happen, the plot beside it gets selected"): a tap that hits
## nothing exactly takes the nearest thing within half a fingertip, unless the plot under the finger is its own
## (a crop, a plot the tool works); a thing beyond a finger's reach is not taken.
func test_771_a_tap_just_off_a_thing_takes_that_thing() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	var grid := FarmGrid.new()
	add_child(grid)
	grid.tool = "hand"
	var grass := -1
	var crop := -1
	for i in Game.farm_size * Game.farm_size:
		if Game.on_farm(i) and Game.object_at(i).is_empty():
			if grass < 0 and Game.field.phase(i) == GameState.Phase.GRASS and not grid.would_act(i):
				grass = i
			elif crop < 0 and Game.field.phase(i) == GameState.Phase.GROWING:
				crop = i
	_check(grass >= 0, "a plot of plain grass")
	var at := grid.to_screen(grid.center_of(grass))
	var reach := grid.finger_px() / 2.0
	_check(reach > 4.0, "a fingertip is more than a few pixels (%.0f)" % reach)
	var thing := at + Vector2(reach * 0.5, 0)
	grid.picker = func(p: Vector2) -> int: return 7 if p.distance_to(thing) < 2.0 else -1
	_eq(grid.near_thing(at), 7, "a thing half a finger off the tap is the tap's")
	var far := at + Vector2(reach * 3.0, 0)
	grid.picker = func(p: Vector2) -> int: return 7 if p.distance_to(far) < 2.0 else -1
	_eq(grid.near_thing(at), -1, "one beyond a finger's reach is not")
	if crop >= 0:
		var on_crop := grid.to_screen(grid.center_of(crop))
		var by_crop := on_crop + Vector2(reach * 0.5, 0)
		grid.picker = func(p: Vector2) -> int: return 7 if p.distance_to(by_crop) < 2.0 else -1
		_eq(grid.near_thing(on_crop), -1, "a tap on a crop is the crop's, whatever stands near")
	grid.queue_free()
