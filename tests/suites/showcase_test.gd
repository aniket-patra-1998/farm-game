extends TestSuite
## The showcase farm (debug builds): everything on one farm, laid out tidily, for testing.

const COVER_MOST_MS := 30   # building under the loading cover may take this much of a frame at most (30 fps)
const ZONE_KINDS := ["building", "crafting", "barn", "vehicle", "tree", "animal", "decor"]


func test_106_the_showcase_farm_has_everything_laid_out() -> void:
	var g := _farm()
	var left_out := g.open_showcase()
	_eq(left_out.size(), 0, "everything fits on the farm %s" % [left_out])
	_check(g.in_showcase(), "it's the showcase, in its own save")
	_eq(g.farm_size, GameState.MAX_SIZE, "the farm is at its biggest")
	_eq(g.level(), ShowcaseFarm.top_level(g), "the player is past every unlock")
	for id in g.items:
		_check(int(g.items[id].get("unlock_level", 1)) <= g.level(), "%s is unlocked" % id)
	# One of everything that stands on a farm.
	var placed := {}
	for o in g.objects:
		placed[o["id"]] = int(placed.get(o["id"], 0)) + 1
	# (Limited animals and trees are the one exception: one lives in each home that takes them, and none stands
	# loose but one tree of each variety: each coat is a file of its own and every tree comes in five, which the
	# heaviest farm's budget has no room for.)
	var homes_with := 0
	var loose := {}   # a tree variety -> how many of it stand loose
	for o in g.objects:
		var limited := g.limited.held(o.get("inside", {}))
		homes_with += 1 if not limited.is_empty() else 0
		_check(limited.size() <= 1, "%s holds one limited kind at most" % o["id"])
		if g.limited.is_limited(str(o["id"])):
			_eq(g.kind_of(o), "tree", "%s stands loose: only a limited tree does" % o["id"])
			var variety := str(g.item_data(str(o["id"])).get("variety", ""))
			loose[variety] = int(loose.get(variety, 0)) + 1
	_check(homes_with >= 9, "a limited animal or tree lives in each home that takes them (%d homes)" % homes_with)
	for variety: String in Varieties.of_trees():
		_eq(int(loose.get(variety, 0)), 1, "one %s tree stands on the farm" % variety)
	_eq(loose.size(), Varieties.of_trees().size(), "and no other limited thing does")
	for id in g.items:
		if g.limited.is_limited(id) or g.items[id].has("like") or BuildingSpec.awaits(id):   # (a colour; no look yet)
			continue
		if ZONE_KINDS.has(str(g.items[id].get("kind", ""))):
			# (A vehicle is on the farm or parked in the Garage, never both.)
			_check(placed.has(id) or g.buildings.owned(id) > 0, "%s is on the farm" % id)
			if id != ShowcaseFarm.SITE:  # (the showcase builds one building at three stages of construction)
				_check(g.buildings.owned(id) <= g.buildings.limit_of(id), "%s is within its limit" % id)
	# Nothing overlaps, and everything is on the farm.
	var covered := {}
	var overlaps := 0
	for o in g.objects:
		var fp := g.footprint(o["id"])
		for r in range(int(o["row"]), int(o["row"]) + fp.y):
			for c in range(int(o["col"]), int(o["col"]) + fp.x):
				_check(r < g.farm_size and c < g.farm_size, "%s stands on the farm" % o["id"])
				if covered.has(Vector2i(r, c)):
					overlaps += 1
				covered[Vector2i(r, c)] = true
	_eq(overlaps, 0, "nothing stands on anything else")
	# Buildings at their biggest, homes full; building sites part-built, at different stages.
	var sites: Array[float] = []
	var ready := 0
	for o in g.objects:
		if not g.is_home(o):
			continue
		if g.under_construction(o):
			sites.append(g.land.construction_progress(o))
			continue
		_eq(g.level_of(o), g.max_level(o["id"]), "%s is at its biggest" % o["id"])
		var def := g.catalog.get_def(o["id"]) as BuildingDef
		if not def.holds().is_empty() and not def.stores_anything():
			_check(g.inside_total(o) >= g.capacity(o) or o["id"] == "garage" or o["id"] == "beehive",
				"%s is full (%d of %d)" % [o["id"], g.inside_total(o), g.capacity(o)])
			if g.is_ready(o):
				ready += 1
	_eq(sites.size(), ShowcaseFarm.SITE_STAGES.size(), "a building is shown at each stage of construction")
	_check(sites.size() == 3 and sites[0] < sites[1] and sites[1] < sites[2], "further along each time %s" % [sites])
	_check(ready > 0, "homes are ready to collect from (%d)" % ready)
	# Every crop in the field, most ripe; a few withered and a few plowed.
	var phases := {}
	var crops_planted := {}
	for i in g.plots.size():
		phases[g.field.phase(i)] = int(phases.get(g.field.phase(i), 0)) + 1
		if g.field.crop_at(i) != "":
			crops_planted[g.field.crop_at(i)] = true
	_eq(crops_planted.size(), g.crops.size(), "every crop is planted")
	_check(int(phases.get(GameState.Phase.RIPE, 0)) > g.crops.size() / 2.0, "most are ripe to harvest")
	_check(int(phases.get(GameState.Phase.GROWING, 0)) > 0, "some are growing")
	_eq(int(phases.get(GameState.Phase.WITHERED, 0)), ShowcaseFarm.WITHERED_PLOTS, "a few have withered")
	_eq(int(phases.get(GameState.Phase.PLOWED, 0)), ShowcaseFarm.PLOWED_PLOTS, "a few are plowed for seed")
	# Back to your own farm, as it was.
	g.open_own_farm()
	_check(not g.in_showcase(), "and back to your own farm")
	_check(g.farm_size < GameState.MAX_SIZE, "which is the farm you had")
	_done(g)


func test_421_the_showcase_shows_each_system_at_its_best_and_its_looks_can_be_walked() -> void:
	var g := _farm()
	g.feeds.active = true   # as in the game (test farms turn feeding off for exact payouts)
	g.open_showcase()
	# Every system dresses its own part (GameSystem.showcase), so the showcase keeps up with the game.
	var dressed: Array[String] = []
	for system in g.systems:
		var own: Array = (system.get_script() as Script).get_script_method_list()
		if own.any(func(m: Dictionary) -> bool: return m["name"] == "showcase"):   # not-ui
			dressed.append(str((system.get_script() as Script).get_global_name()))
	for name: String in ["VipSystem", "WearSystem", "CraftingSystem", "FieldSystem", "MasterySystem", "StraySystem",
			"BeehiveSystem", "PigPenSystem", "BarnStorage", "CollectiblesSystem", "RibbonsSystem", "FeedSystem",
			"VehicleSystem", "MysterySystem"]:   # not-ui
		_check(dressed.has(name), "%s says what the showcase shows of it" % name)
	# What the farm and its sheets show of those: a stray to adopt, fertilized beds beside plain ones, crops at
	# every count of stars (mastered too), a hive with its Queen Bee, a pen's truffles ready to collect.
	_check(g.objects.any(func(o: Dictionary) -> bool: return o.get("stray", false)), "a stray waits on the farm")
	var beds := range(g.plots.size()).filter(func(i: int) -> bool: return g.field.phase(i) == GameState.Phase.RIPE)
	var fed_beds := beds.filter(func(i: int) -> bool: return g.field.is_fertilized(i))
	_check(fed_beds.size() > 0 and fed_beds.size() < beds.size(), "fertilized beds beside plain ones")
	var star_counts := {}
	for crop_id: String in g.crop_order:
		star_counts[g.mastery.stars(crop_id)] = true
	_eq(star_counts.size(), g.mastery.thresholds(g.crop_order[0]).size() + 1, "crops at every count of stars")
	_check(g.bees.hives().any(func(h: Dictionary) -> bool: return g.bees.has_queen(h)), "a hive has its Queen Bee")
	var pens := g.objects.filter(func(o: Dictionary) -> bool: return g.special_of(o) == "truffles")
	_check(pens.any(func(o: Dictionary) -> bool: return g.pigpen.is_foraging(o) and g.pigpen.forage_seconds_left(o) == 0),
		"a pen's truffles are ready")
	# And what the sheets show: the Barn half full, collections and ribbons at every stage, the feed stock.
	_check(g.storage.stored.size() > 0 and g.storage.has_room(), "the Barn holds things, with room to spare")
	var sets := g.collectibles.collections.map(func(c: Dictionary) -> int:
		return (c["items"] as Array).filter(func(it: Dictionary) -> bool: return g.collectibles.owned.has(it["id"])).size())
	var whole := (g.collectibles.collections[0]["items"] as Array).size()
	_check(sets.has(0) and sets.has(whole), "sets complete and not begun %s" % [sets])
	var tiers := {}
	for r: Dictionary in g.ribbons.ribbon_data["ribbons"]:
		tiers[int(g.ribbons.ribbon_tiers.get(r["id"], 0))] = true
	_eq(tiers.size(), (g.ribbons.ribbon_data["tiers"] as Array).size() + 1, "ribbons at every tier")
	_check(g.feeds.feed_ids().all(func(f: String) -> bool: return g.feeds.total(f) > 0), "the feed stock holds each feed")
	_check(g.vehicles.fuel_now() > 0, "the vehicles have fuel to run")
	var ups := {}
	for id in g.vehicles.owned_vehicles():
		ups[g.vehicles.vehicle_level(id)] = true
	_check(ups.size() > 1, "vehicles at more than one upgrade %s" % [ups.keys()])
	_check(not g.crafting.goods.is_empty() and not g.crafting.bushels.is_empty(), "goods and bushels to sell and craft")
	_check(not g.mystery.mystery_eggs.is_empty(), "Mystery Eggs to open")
	# The Barn is the hero at its best: whole, at the top VIP level, and VIP active.
	var barns := g.objects.filter(func(o: Dictionary) -> bool: return str(o["id"]) == "barn")
	_eq(barns.size(), 1, "the showcase has its Barn")
	_check(not bool(barns[0].get("broken", false)), "whole, not broken")
	_check(g.vip.active() and g.vip.level() == g.vip.max_level(), "VIP is at its top level and active")
	_eq(g.look_level(barns[0]), g.look_levels("barn"), "so the Barn wears its grandest look")
	# Vehicles at every stage of rust between them, some in the Garage and some left out.
	var rusts: Array = g.vehicles.owned_vehicles().map(func(id: String) -> int: return g.wear.vehicle_level(id))
	_check(rusts.has(0) and rusts.has(g.wear.max_level()), "vehicles from like new to worn out %s" % [rusts])
	var out := g.vehicles.owned_vehicles().filter(func(id: String) -> bool: return g.wear.stands_outside(id))
	_check(out.size() > 0 and out.size() < rusts.size(), "some left out on the farm, some in the Garage")
	# Crafting buildings at work, finished and idle.
	var states := {}
	for o in g.objects:
		if g.kind_of(o) == "crafting" and not g.under_construction(o):
			var slots: Array = o["slots"]
			states["idle" if slots.is_empty() else ("done" if int(slots[0]["done"]) <= g.now() else "working")] = true
	_eq(states.size(), 3, "crafting buildings show all three of their looks %s" % [states.keys()])
	# What stands at one size at a time is walked by hand.
	var bakery := g.objects.filter(func(o: Dictionary) -> bool: return str(o["id"]) == "bakery")[0] as Dictionary
	var top := g.max_level("bakery")
	ShowcaseFarm.step_sizes(g, -1)
	_eq(g.level_of(bakery), top - 1, "a step down: every building a size smaller")
	for step in top + 2:
		ShowcaseFarm.step_sizes(g, -1)
	_eq(g.level_of(bakery), 1, "never under its first size")
	for step in top + 2:
		ShowcaseFarm.step_sizes(g, 1)
	_eq(g.level_of(bakery), top, "and back up to its biggest, never past it")
	ShowcaseFarm.step_vip(g, -1)
	_eq(g.vip.level(), g.vip.max_level() - 1, "a VIP level down: the Barn's look before")
	for step in g.vip.max_level() + 2:
		ShowcaseFarm.step_vip(g, -1)
	_eq(g.vip.level(), 0, "down to no VIP at all")
	ShowcaseFarm.step_vip(g, 1)
	_eq(g.vip.level(), 1, "and up again")
	ShowcaseFarm.toggle_vip(g)
	_check(not g.vip.active(), "VIP lapses (the badge grey and still)")
	ShowcaseFarm.toggle_vip(g)
	_check(g.vip.active(), "and starts again")
	_done(g)


func test_454_a_farm_opened_in_place_is_covered_and_built_at_full_speed() -> void:
	var g := GameState.new()
	add_child(g)
	g.saving_enabled = false
	g.reset_game()
	var told := [0]
	g.farm_opened.connect(func() -> void: told[0] += 1)
	g.open_showcase()
	_eq(told[0], 1, "opening the showcase says a farm was opened in place (Main covers it)")
	g.open_own_farm()
	_eq(told[0], 2, "and so does going back to your own")
	g.free()
	var objects := Objects3D.new()   # (before its first sync: in the tree, a farm small enough to stand in one
	# frame's budget is already synced, so the check would hang on how fast this machine built the shared farm)
	_eq(objects.call("_budget_ms"), Objects3D.OPENING_BUDGET_MS, "a farm first opening builds more a frame")
	LoadingCover.covering += 1
	_eq(objects.call("_budget_ms"), Objects3D.COVERED_BUDGET_MS,
		"and under the loading cover, what leaves the cover moving")
	var under_cover := Objects3D.COVERED_BUDGET_MS
	_check(under_cover <= COVER_MOST_MS and under_cover >= Objects3D.BUILD_BUDGET_MS,
		"the cover's picture keeps moving: building takes no more than %d ms of a frame under it" % COVER_MOST_MS)
	LoadingCover.covering -= 1
	objects.free()


func test_554_a_slow_phone_s_steady_frames_lift_the_loading_cover() -> void:
	_check(LoadingCover.settled_frame(16.0, -1.0), "a quick frame is settled")
	_check(LoadingCover.settled_frame(90.0, 80.0), "a low-end phone's own steady pace (A05s: ~70-95 ms) is settled")
	_check(not LoadingCover.settled_frame(90.0, -1.0), "a slow first frame with none before is not")
	_check(not LoadingCover.settled_frame(400.0, 90.0), "a first draw's stall is not")
	_check(not LoadingCover.settled_frame(90.0, 400.0), "nor the frame right after it")
	_check(LoadingCover.settled_frame(140.0, 145.0), "steady up to STEADY_MOST_MS")
	_check(not LoadingCover.settled_frame(200.0, 200.0), "a phone slower than that waits for MOST_SECONDS")


## The loading cover's pictures (data/loading_screens.json): three scenes, each with its picture in the size the
## data says; one asked for by name is that one, one not named is one of them; and whatever the screen's shape
## (a phone, a long phone, a tablet), the picture covers it with no bare edge.
func test_689_the_loading_pictures_cover_any_screen() -> void:
	var pic: Dictionary = LoadingScene.data()["picture"]
	_eq(LoadingScene.names().size(), 3, "dusk, dawn and night")
	for named: String in LoadingScene.names():
		var spec: Dictionary = LoadingScene.data()["scenes"][named]
		var tex := load(str(spec["file"])) as Texture2D
		_check(tex != null, "%s has its picture" % named)
		if tex != null:
			_eq(tex.get_size(), Vector2(float(pic["width"]), float(pic["height"])), "%s: the picture's size" % named)
		var scene := LoadingScene.make(named)
		_eq(scene.scene_name, named, "asked for by name, it is %s" % named)
		for screen: Vector2 in [Vector2(1280, 720), Vector2(1600, 720), Vector2(1720, 720), Vector2(960, 720)]:
			var m := scene.fit(screen)
			var from := m * Vector2(float(pic["left"]), 0.0)
			var to := m * Vector2(float(pic["left"]) + float(pic["width"]), float(pic["height"]))
			_check(from.x <= 0.01 and from.y <= 0.01 and to.x >= screen.x - 0.01 and to.y >= screen.y - 0.01,
				"%s covers a %s screen (%s to %s)" % [named, str(screen), str(from), str(to)])
		scene.free()
	var any := LoadingScene.make()
	_check(LoadingScene.names().has(any.scene_name), "not named, it is one of them")
	any.free()
	_check(load(str(LoadingScene.data()["sails"]["file"])) is Texture2D, "the windmill's sails have their image")


## The showcase has the season's own weather: it was built as a new farm, whose clear spell kept the snow from
## falling there (the owner, 14 Dec: "why is it not snowing in the showcase farm?").
func test_821_the_showcase_has_the_season_s_weather_and_no_new_farm_steps() -> void:
	Game.saving_enabled = false
	Game.open_showcase()
	_check(Game.clear_until <= Game.now(), "no new farm's clear spell")
	_check(not HudGuide.guiding(), "and no new farm's guided steps (Maple's 1/10 showed over the showcase)")
	Game.open_own_farm()


## In a season it can snow in, the showcase opens with snow falling (the owner, 15 Dec: snow lay there and none
## fell, the hour's roll being cloudy); in any other, the real weather. Back home, the real weather again.
func test_826_the_showcase_opens_snowing_when_it_can_snow() -> void:
	var odds: Dictionary = Balance.d("weather.odds")
	var snowy_seasons := 0
	for key: String in odds:
		var snows := float((odds[key] as Dictionary).get("snow", 0.0)) > 0.0
		snowy_seasons += 1 if snows else 0
		_eq(ShowcaseFarm.opening_weather_in(key), "snow" if snows else "", "%s: snow falling only where it can snow" % key)
	_check(snowy_seasons > 0, "some season snows")
	Game.saving_enabled = false
	Game.open_showcase()
	var want := ShowcaseFarm.opening_weather(Game)
	_eq(Game.weather_override, want, "the showcase opens with that weather")
	if want == "snow":
		_eq(str(Game.weather()["state"]), "snow", "and snow is what falls")
		Game.debug_time_offset += ShowcaseFarm.OPENING_SECONDS - 5
		_eq(Game.weather_override, "snow", "for a few minutes")
		Game.debug_time_offset += 10
		Game.weather()
		_eq(Game.weather_override, "", "then the real weather takes over (owner, 27 Dec: it snowed there for ever)")
		Game.weather_override = "snow"
		Game.debug_time_offset += 86400
		_eq(str(Game.weather()["state"]), "snow", "one tried by hand stays till it is changed")
	Game.open_own_farm()
	_eq(Game.weather_override, "", "back home, the real weather")
