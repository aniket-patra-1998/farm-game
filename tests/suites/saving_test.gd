extends TestSuite
## Saving and loading: every field and every system survives a round trip.


func test_16_save_and_load_round_trip() -> void:
	var path := "user://test_save.json"
	var g := _farm()
	g.save_path = path
	g.saving_enabled = true
	g.coins = 4321
	g.gems = 9
	g.farm_size = 16
	g.add_unwithers(3)
	g.buy_and_place("chicken", 8, 8)
	g.parts["nails"] = 3
	g.storage.barn().erase("broken")
	g.storage.store_object(int(g.object_at(g.index_of(4, 0))["uid"])) # the mailbox
	g.save_game()
	var held := g.unwithers
	_done(g)

	var h := GameState.new()
	h.save_path = path
	add_child(h)
	h.saving_enabled = false # don't write the scratch file again after this test removes it
	_eq(h.coins, 4321 - 120, "coins restored")
	_eq(h.gems, 9, "gems restored")
	_eq(h.farm_size, 16, "farm size restored")
	_eq(h.unwithers, held, "unwithers restored")
	_eq(h.object_at(h.index_of(8, 8)).get("id", ""), "chicken", "objects restored")
	_eq(int(h.parts["nails"]), 3, "parts restored")
	_check(h.storage.barn_repaired(), "barn repair restored")
	_eq(h.storage.stored.size(), 1, "stored items restored")
	_eq(h.storage.stored[0]["id"], "mailbox", "the stored item is the mailbox")
	h.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))






func test_88_every_system_saves_and_loads_its_own_fields() -> void:
	var g := _farm(true)
	g.crafting.bushels = {"wheat": 3}
	g.vehicles.fuel_tanks = 2
	g.vehicles.vehicle_levels = {"tractor": 1}
	g.bees.queen_bees = 1
	g.pigpen.truffles = 7
	g.shed.bunches = ["lilac"]
	g.mystery.mystery_eggs = {"white": 2}
	g.collectibles.coll_levels = {"berries": 1}
	g.ribbons.stats = {"harvests": 12}
	g.mastery.points = {"wheat": 40, "cow": 9}
	g.nurture.supplies = {"watering_can": 3, "animal_feed": 5}
	var owners := {}
	var data := {}
	for system in g.systems:
		var mine := {}
		system.save_to(mine)
		for k in mine:
			_check(not owners.has(k), "save key %s is written by one system only" % k)
			owners[k] = system
		data.merge(mine)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(data))
	var h := GameState.new()
	h.saving_enabled = false
	add_child(h)
	for system in h.systems:
		system.load_from(saved)
	var again := {}
	for system in h.systems:
		system.save_to(again)
	_eq(JSON.stringify(again), JSON.stringify(data), "every system's state survives a save and load")
	_eq(h.crafting.bushels, {"wheat": 3}, "numbers come back as whole numbers")
	# Every subsystem the game holds is registered (so it is reset, saved and loaded), counted from the game
	# itself rather than a number kept by hand (Persistence has no state of its own and is the one left out).
	var held := 0
	for p: Dictionary in h.get_property_list():
		var v: Variant = h.get(str(p["name"])) if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE else null
		if v is GameSystem and not v is Persistence:
			held += 1
			_check(h.systems.has(v), "the %s system is registered" % p["name"])
	_eq(h.systems.size(), held, "all subsystems are registered (%d)" % held)
	h.queue_free()
	_done(g)


func test_111_an_old_save_settles_into_the_new_footprints() -> void:
	# A building's footprint is not what an old save knew: here a chicken stands on the Pig Pen's last row (the pen
	# is 3x3). Loading moves the chicken to the nearest free spot, says so, and nothing overlaps.
	var path := "user://test_save_v1.json"
	var g := _farm()
	g.save_path = path
	g.saving_enabled = true
	g.farm_size = GameState.MAX_SIZE
	g.save_game()
	_done(g)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	data["version"] = 1
	var uid := int(data.get("next_uid", 1))
	data["objects"].append({"id": "pig_pen", "uid": uid, "row": 14, "col": 14, "t": 0})
	data["objects"].append({"id": "chicken", "uid": uid + 1, "row": 16, "col": 14, "t": 0})
	data["next_uid"] = uid + 2
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()

	var h := GameState.new()
	h.save_path = path
	add_child(h)
	h.saving_enabled = false
	_eq(h.object_at(h.index_of(14, 14)).get("id", ""), "pig_pen", "the pig pen keeps its spot")
	_eq(h.object_at(h.index_of(16, 14)).get("id", ""), "pig_pen", "and covers its last row")
	var chicken := h.object_by_uid(uid + 1)
	_eq(chicken.get("id", ""), "chicken", "the chicken is still on the farm")
	var moved := absi(int(chicken["row"]) - 16) + absi(int(chicken["col"]) - 14)
	_check(moved == 1, "it moved to the nearest free spot (%d tiles)" % moved)
	_eq(h.object_at(h.index_of(int(chicken["row"]), int(chicken["col"]))).get("uid", -1), uid + 1,
		"where nothing else stands")
	_eq(h.settle_objects(), 0, "after that, everything fits")
	h.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_124_a_damaged_save_falls_back_to_the_backup_and_saves_are_batched() -> void:
	var path := "user://test_save_backup.json"
	var g := _farm()
	g.save_path = path
	g.saving_enabled = true
	g.coins = 1111
	g.save_game()
	g.coins = 2222
	g.save_game()  # the first save is now the backup
	g.saving_enabled = false
	_check(FileAccess.file_exists(path + GameState.BACKUP_SUFFIX), "the last good save is kept")
	_check(not FileAccess.file_exists(path + GameState.TEMP_SUFFIX), "no half-written file is left")
	_done(g)

	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{\"version\": 2, \"coins\": 33")  # a write cut short
	f.close()
	var h := GameState.new()
	h.save_path = path
	add_child(h)
	h.saving_enabled = false
	_eq(h.coins, 1111, "the farm comes back from the backup, not as a new game")

	h.saving_enabled = true
	h.queue_save()
	h.queue_save()
	_check(h.persistence.due_msec >= 0, "a change waits to be saved")
	h.save_game()
	_eq(h.persistence.due_msec, -1, "and one save covers all of them")
	h.saving_enabled = false
	h.queue_free()
	for suffix in ["", GameState.BACKUP_SUFFIX, GameState.TEMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))


func test_142_a_queued_save_is_written_off_the_main_thread_and_is_the_whole_farm() -> void:
	var path := "user://test_save_thread.json"
	var g := _farm()
	g.save_path = path
	g.saving_enabled = true
	g.coins = 4321
	g.save_game(true)
	g.coins = 99                # changed while the thread may still be writing: the copy must not see it
	g.finish_saving()
	var h := _farm()
	h.save_path = path
	h.saving_enabled = false
	_check(h.load_game(), "the background save loads")
	_eq(h.coins, 4321, "it holds the farm as it was when the save began")
	g.save_game(true)           # a second one waits for the first, and a plain save waits too
	g.save_game()
	_check(not g.persistence.is_writing(), "nothing is left running")
	g.saving_enabled = false
	_done(h)
	_done(g)
	for suffix in ["", GameState.BACKUP_SUFFIX, GameState.TEMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))


func test_143_a_damaged_save_is_mended_on_load_never_a_crash() -> void:
	var items := {"hay_bale": true, "cow_shed": true}
	var good := {"id": "hay_bale", "uid": 5, "row": 3, "col": 4, "t": 10}
	var data := {
		"coins": -50, "gems": "lots", "xp": NAN, "farmhands": 2.0,
		"next_uid": 1,
		"objects": [
			good.duplicate(),
			"not an object",
			{"id": "hay_bale", "uid": 6, "col": 1},                       # no row
			{"id": "gone_item", "uid": 7, "row": 1, "col": 1, "t": 0},    # item no longer exists
			{"id": "hay_bale", "uid": 5, "row": 9, "col": 9, "t": 0},     # same uid as the first
			{"id": "hay_bale", "uid": 8, "row": 99, "col": 1, "t": 0},    # off the grid
			{"id": "cow_shed", "uid": 9.0, "row": 2.0, "col": 2.0, "level": "high", "t": 1.0},
		],
		"plots": [{"state": "plowed"}, 7, {}],
	}
	var fixed := SaveCheck.clean(data, items, 30, {"state": "grass"})
	_check(fixed >= 8, "everything wrong was counted (%d)" % fixed)
	_eq((data["objects"] as Array).size(), 2, "only the two sound objects stay")
	_eq((data["objects"][0] as Dictionary)["uid"], 5, "the first of two sharing a uid stays")
	var cow: Dictionary = data["objects"][1]
	_eq(cow["uid"], 9, "float numbers become whole numbers")
	_check(not cow.has("level"), "an unreadable level is dropped")
	_eq(data["next_uid"], 10, "new things are numbered above every kept uid")
	_check(not data.has("coins") and not data.has("gems") and not data.has("xp"), "bad counts fall back to defaults")
	_eq(data["farmhands"], 2, "a good count is kept as a whole number")
	_eq(data["plots"][1], {"state": "grass"}, "a damaged plot becomes grass")
	_eq(data["plots"][2], {"state": "grass"}, "so does an empty one")
	_eq(SaveCheck.clean({"objects": [good.duplicate()], "plots": []}, items, 30, {"state": "grass"}), 0,
		"a sound save is left alone")

	var path := "user://test_save_damaged.json"
	var g := _farm()
	g.save_path = path
	g.saving_enabled = false
	var f := FileAccess.open(path, FileAccess.WRITE)
	var plots: Array = []
	for i in 900:
		plots.append({"state": "grass"})
	f.store_string(JSON.stringify({"version": 2, "coins": 77, "plots": plots, "next_uid": 0,
		"objects": [{"id": "hay_bale", "uid": 1}, 5, null, {"id": "hay_bale", "uid": 2, "row": 1, "col": 1, "t": 0}]}))
	f.close()
	_check(g.load_game(), "a save with broken objects still loads")
	_eq(g.coins, 77, "and keeps what was sound")
	var kept := g.objects.filter(func(o: Dictionary) -> bool: return str(o["id"]) != GameState.MAILBOX)
	_eq(kept.size(), 1, "only the whole object is on the farm (beside the mailbox a farm always gets back)")
	_check(g.next_uid > 2, "new things get fresh uids")
	_done(g)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_144_saves_from_other_versions_migrate_or_are_refused() -> void:
	var path := "user://test_save_versions.json"
	var g := _farm()
	g.save_path = path
	g.saving_enabled = true
	g.coins = 555
	g.save_game()
	_done(g)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_eq(int(data["version"]), GameState.SAVE_VERSION, "a save is written in the current version")
	# The oldest version we still read: fields added since are missing, and each gets its default.
	for key in ["tutorial_step", "farm_size", "clear_until", "unwithers", "parts", "farmhands", "next_uid"]:
		data.erase(key)
	data["version"] = GameState.OLDEST_SAVE_VERSION
	_write_json(path, data)
	var old := GameState.new()
	old.save_path = path
	add_child(old)
	old.saving_enabled = false
	_eq(old.coins, 555, "an old save keeps its coins")
	_eq(old.tutorial_step, GameState.Tutorial.DONE, "an old player has already done the tutorial")
	_eq(old.farm_size, GameState.START_SIZE, "missing fields take their defaults")
	_eq(old.unwithers, Balance.i("economy.start_unwithers"), "including starting gifts")
	_check(old.next_uid >= 1, "and new things can be numbered")
	old.queue_free()
	# A save from a newer game is not read (and not overwritten by a half-understood copy).
	data["version"] = GameState.SAVE_VERSION + 1
	_write_json(path, data)
	var future := GameState.new()
	future.save_path = path
	add_child(future)
	future.saving_enabled = false
	_eq(future.coins, Balance.i("economy.start_coins"), "a save from a newer game is not read: a new farm starts")
	var kept := "%s.v%d" % [path, GameState.SAVE_VERSION + 1]
	_check(FileAccess.file_exists(kept), "and kept aside, so the new farm doesn't overwrite it")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(kept))
	future.queue_free()
	# Two things never share a uid.
	var h := _farm()
	var before := h.objects.size()
	h.add_object({"uid": 7777, "id": "hay_bale", "row": 1, "col": 1, "t": 0})
	h.add_object({"uid": 7777, "id": "hay_bale", "row": 3, "col": 3, "t": 0})
	_eq(h.objects.size(), before + 1, "an object with a taken uid is not added")
	_done(h)
	for suffix in ["", GameState.BACKUP_SUFFIX, GameState.TEMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))


func _write_json(path: String, data: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()


func test_178_a_clock_set_back_does_not_leave_timers_in_the_future() -> void:
	var path := "user://test_save_clock.json"
	var g := _farm()
	g.save_path = path
	g.saving_enabled = true
	g.set_objects([])
	g.coins = 10000000
	g.xp = g.xp_for_level(60)
	_check(g.buy_and_place("chicken_coop", 1, 1), "coop bought")
	var coop := g.object_at(g.index_of(1, 1))
	g.plots[g.index_of(8, 8)] = {"state": "planted", "crop": "wheat", "planted_at": g.now()}
	var stamped := int(coop["t"])
	g.save_game()
	g.finish_saving()
	# The save says it was made an hour from now: the device clock has since been set back an hour.
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	saved["saved_at"] = int(saved["saved_at"]) + 3600
	var out := FileAccess.open(path, FileAccess.WRITE)
	out.store_string(JSON.stringify(saved))
	out.close()
	var h := _farm()
	h.save_path = path
	h.saving_enabled = false
	_check(h.load_game(), "loads")
	var loaded := h.object_at(h.index_of(1, 1))
	_check(int(loaded["t"]) <= h.now(), "no timer is in the future")
	_check(absi(int(loaded["t"]) - (stamped - 3600)) <= 2, "each timer keeps its progress (shifted by the skew)")
	_check(int(h.plots[h.index_of(8, 8)]["planted_at"]) <= h.now(), "a planted plot too")
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))


func test_436_a_clock_set_back_moves_every_timer_not_just_crops_and_objects() -> void:
	var path := "user://test_save_clock_all.json"
	const BACK := 3600
	var g := _farm()
	g.save_path = path
	g.saving_enabled = true
	g.set_objects([])
	var t := g.now()
	g.vehicles.fuel_t = t - 10
	g.vip.until = t + 5000
	g.strays.next_stray_at = t + 700
	g.bees.pollinated = {"wheat": [3, t + 900]}
	g.wear.worn[WearSystem.VEHICLE + "tractor"] = {"w": 0.0, "t": t - 20, "p": 1.0, "out": true, "fix": t + 300,
		"span": 300}
	g.clear_until = t + 400
	g.add_object({"uid": 900, "id": "chicken_coop", "row": 1, "col": 1, "t": t, "forage_until": t + 600,
		"slots": [{"r": "x", "done": t + 800, "took": 800}]})
	g.save_game()
	g.finish_saving()
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	saved["saved_at"] = int(saved["saved_at"]) + BACK   # the device clock has since been set back an hour
	var out := FileAccess.open(path, FileAccess.WRITE)
	out.store_string(JSON.stringify(saved))
	out.close()
	var h := _farm()
	h.save_path = path
	h.saving_enabled = false
	_check(h.load_game(), "loads")
	var near := func(got: int, want: int) -> bool: return absi(got - want) <= 2
	_check(near.call(h.vehicles.fuel_t, t - 10 - BACK), "the fuel refill clock")
	_check(near.call(h.vip.until, t + 5000 - BACK), "active VIP keeps its time left, not an hour more")
	_check(near.call(h.strays.next_stray_at, t + 700 - BACK), "the next stray")
	_check(near.call(int(h.bees.pollinated["wheat"][1]), t + 900 - BACK), "pollinated seeds' end")
	var r: Dictionary = h.wear.worn.get(WearSystem.VEHICLE + "tractor", {})
	_check(not r.is_empty() and near.call(int(r["fix"]), t + 300 - BACK) and near.call(int(r["t"]), t - 20 - BACK),
		"a vehicle's wear and its repair under way")
	_check(near.call(h.clear_until, t + 400 - BACK), "a new farm's clear weather")
	var o := h.object_by_uid(900)
	_check(not o.is_empty() and near.call(int(o["forage_until"]), t + 600 - BACK), "an object's own moments")
	_check(not o.is_empty() and near.call(int(o["slots"][0]["done"]), t + 800 - BACK), "a crafting slot")
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))


func test_188_saves_are_brought_up_one_version_at_a_time() -> void:
	var data := {"version": GameState.OLDEST_SAVE_VERSION, "plots": []}
	_check(SaveMigrations.upgrade(data), "the oldest version we read upgrades")
	_eq(int(data["version"]), GameState.SAVE_VERSION, "to the current one")
	for v in range(GameState.OLDEST_SAVE_VERSION, GameState.SAVE_VERSION):
		_check(SaveMigrations.STEPS.has(v), "there is a step recorded for version %d" % v)
	_check(not SaveMigrations.upgrade({"version": GameState.SAVE_VERSION + 1}), "a save from a newer game is left alone")
	_check(not SaveMigrations.upgrade({"version": 0}), "and one from before we read any")
	var old: Array = []
	for k in GameState.OLD_GRID_SIZE * GameState.OLD_GRID_SIZE:
		old.append({"state": "grass"})
	var wide := {"version": GameState.SAVE_VERSION, "plots": old}
	SaveMigrations.upgrade(wide)
	_eq((wide["plots"] as Array).size(), GameState.MAX_SIZE * GameState.MAX_SIZE, "a 12x12 grid is widened")


func test_189_the_level_is_remembered_until_the_xp_or_the_numbers_change() -> void:
	var g := _farm()
	g.xp = g.xp_for_level(7)
	_eq(g.level(), 7, "level 7 at its XP")
	g.xp = g.xp_for_level(7) - 1
	_eq(g.level(), 6, "one XP short")
	g.xp = g.xp_for_level(9)
	_eq(g.level(), 9, "and up again")
	var table: Array = Balance.a("economy.level_xp")
	Balance.override("economy.level_xp", table.map(func(v): return int(v) * 2))
	_check(g.level() < 9, "a change to the XP table is seen at once")
	Balance.reload()
	_eq(g.level(), 9, "and so is putting it back")


func test_190_the_farm_opens_with_what_happened_while_away() -> void:
	var g := _farm()
	g.set_objects([])
	for i in g.plots.size():
		g.plots[i] = {"state": "grass"}   # the start farm has fields of its own
	var wheat: String = "wheat"
	var grow := int(g.crops[wheat]["grow_seconds"])
	var window := g.field.ripe_window(g.crops[wheat])
	var now := g.now()
	# One ripened an hour ago (an hour after the save), and one withered ten minutes ago.
	g.plots[g.index_of(2, 2)] = {"state": "planted", "crop": wheat, "planted_at": now - grow - 3600}
	g.plots[g.index_of(2, 3)] = {"state": "planted", "crop": wheat, "planted_at": now - grow - window - 600}
	var from_t := now - 2 * 3600       # saved two hours ago
	var line := AbsenceReport.build(g, from_t, now)
	_check(line.contains("1 crops ripened"), "one crop ripened meanwhile (%s)" % line)
	_check(line.contains("1 crops withered"), "and one withered (%s)" % line)
	_eq(AbsenceReport.build(g, now - 60, now), "", "a minute away says nothing")
	g.plots[g.index_of(2, 2)] = {"state": "grass"}
	g.plots[g.index_of(2, 3)] = {"state": "grass"}
	_eq(AbsenceReport.build(g, from_t, now), "", "nothing to tell, nothing said")


func test_191_save_writes_are_checked_and_keep_the_last_good_save() -> void:
	var dir := "user://write_test"
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir + "/farm.json"
	_eq(Persistence._write_safely("{\"a\":1}", path), OK, "a first save is written")
	_eq(Persistence._write_safely("{\"a\":2}", path), OK, "a second save is written")
	_eq(FileAccess.get_file_as_string(path), "{\"a\":2}", "the save is the new one")
	_eq(FileAccess.get_file_as_string(path + GameState.BACKUP_SUFFIX), "{\"a\":1}", "the last one is the backup")
	_check(not FileAccess.file_exists(path + GameState.TEMP_SUFFIX), "no temporary file is left")
	_check(Persistence._write_safely("{}", "user://no_such_dir/farm.json") != OK, "a save that can't be written says so")
	for f in [path, path + GameState.BACKUP_SUFFIX]:
		DirAccess.remove_absolute(f)
	DirAccess.remove_absolute(dir)


func test_192_a_load_trace_is_kept_line_by_line_and_the_last_one_survives() -> void:
	LoadTrace.begin("first")
	LoadTrace.mark("one step")
	LoadTrace.begin("second")
	_check(LoadTrace.previous().contains("begin first") and LoadTrace.previous().contains("one step"),
		"the trace before is kept, every line of it")
	_check(FileAccess.get_file_as_string(LoadTrace.PATH).contains("begin second"), "the new one is written at once")


func test_437_a_tampered_save_never_loads_a_negative_count() -> void:
	var path := "user://test_save_negative.json"
	var g := _farm()
	g.save_path = path
	g.saving_enabled = false
	var plots: Array = []
	for i in GameState.MAX_SIZE * GameState.MAX_SIZE:
		plots.append({"state": "grass"})
	var part: String = GameState.part_ids[0] if not GameState.part_ids.is_empty() else "nails"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": GameState.SAVE_VERSION, "coins": 77, "plots": plots, "next_uid": 3,
		"objects": [{"id": "hay_bale", "uid": 1, "row": 1, "col": 1, "t": 0}],
		"parts": {part: -5}, "bushels": {"wheat": -3, "corn": 2, "odd": {"x": 1}, "rice": 1e300}, "gems": 1e300,
		"feed_stock": {"hay": -1},
		"mystery_eggs": {"white": NAN}, "owned": {"bell": -2}, "mastery": {"wheat": -40},
		"queen_bees": -2, "truffles": -9, "fuel": -100, "fuel_tanks": -1, "daily_streak": -4,
		"stored": [{"id": "hay_bale", "uid": 2}, "junk", {"id": "hay_bale"}, {"id": "hay_bale", "uid": 1}]}))
	f.close()
	_check(g.load_game(), "a tampered save still loads")
	_eq(g.coins, 77, "and keeps what was sound")
	_eq(int(g.parts.get(part, 0)), 0, "a negative part count is dropped")
	_check(not g.crafting.bushels.has("wheat") and not g.crafting.bushels.has("odd"), "bad bushel counts are dropped")
	_eq(int(g.crafting.bushels.get("corn", 0)), 2, "a good one is kept")
	_check(not g.crafting.bushels.has("rice"), "a count too big to be exact is dropped")
	_check(g.gems >= 0 and g.gems < 1000000, "so are gems of 1e300 (%d)" % g.gems)
	_eq(SaveCheck.whole(1e300), null, "on every chip, not only where it would turn negative")
	_eq(SaveCheck.whole(9.0e15), 9000000000000000, "a big exact one stays")
	_check(not g.feeds.stock.has("hay"), "no negative feed")
	_check(g.mystery.mystery_eggs.is_empty(), "no unreadable egg count")
	_check(not g.collectibles.owned.has("bell"), "no negative collectible")
	_check(not g.mastery.points.has("wheat"), "no negative mastery")
	for v: int in [g.bees.queen_bees, g.pigpen.truffles, g.vehicles.fuel, g.vehicles.fuel_tanks, g.daily.daily_streak]:
		_check(v >= 0, "a system's count is never negative (%d)" % v)
	_eq(g.storage.stored.size(), 1, "only the sound stored thing stays (no uid, junk and a uid on the farm go)")
	_check(g.next_uid > 2, "new things are numbered above the stored ones")
	_done(g)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_480_a_clock_set_back_while_the_game_runs_moves_every_timer_with_it() -> void:
	# A phone resumes without loading: a clock set back while the game waited in the background was only noticed
	# on the next load, so until then every timer waited the difference on top (a crop an hour from ripe, two).
	const BACK := 3600
	var g := _farm()
	g.set_objects([])
	var t := g.now()
	g.persistence.watch_clock()
	g.vip.until = t + 5000
	g.clear_until = t + 400
	g.add_object({"uid": 900, "id": "chicken_coop", "row": 1, "col": 1, "t": t, "forage_until": t + 600,
		"slots": [{"r": "x", "done": t + 800, "took": 800}]})
	var i := g.index_of(6, 6)
	g.plots[i] = {"state": "planted", "crop": "wheat", "planted_at": t - 100}
	g.social.outbox.append({"id": 77, "t": t - 50, "answers": [{"by": 0, "due": t + 900, "give": {}}]})
	g.debug_time_offset -= BACK
	var near := func(got: int, want: int) -> bool: return absi(got - want) <= 2
	_check(near.call(g.persistence.watch_clock(), BACK), "the step back is seen")
	_check(near.call(int(g.plots[i]["planted_at"]), t - 100 - BACK), "a growing crop keeps its progress")
	_check(near.call(g.vip.until, t + 5000 - BACK), "the systems' timers (VIP) move with it")
	_check(near.call(g.clear_until, t + 400 - BACK), "and the clear spell")
	var o := g.object_by_uid(900)
	_check(near.call(int(o["t"]), t - BACK) and near.call(int(o["forage_until"]), t + 600 - BACK)
		and near.call(int(o["slots"][0]["done"]), t + 800 - BACK), "a placed thing's moments and its crafting slot")
	var post: Dictionary = g.social.outbox.back()
	_check(near.call(int(post["t"]), t - 50 - BACK) and near.call(int(post["answers"][0]["due"]), t + 900 - BACK),
		"a neighbour's answer on its way arrives when it would have")
	g.debug_time_offset -= Persistence.CLOCK_SLACK - 1
	_eq(g.persistence.watch_clock(), 0, "a network time correction of a second is left alone")
	g.debug_time_offset += BACK * 5
	_eq(g.persistence.watch_clock(), 0, "a clock moved on is time passing, not a shift")
	_check(near.call(int(g.plots[i]["planted_at"]), t - 100 - BACK), "so nothing moves")


## A hand-edited or damaged save with a field of the wrong kind (nothing, a word or a list where a number or a map
## goes) stopped the load halfway: a new farm started and was saved over the player's. Every field of a filled
## farm's save is spoilt in turn: the farm still loads with all else kept. A save it cannot use is kept aside.
func test_532_a_field_of_the_wrong_kind_never_loses_the_farm() -> void:
	var path := "user://test_save_kinds.json"
	var g := _farm()
	g.save_path = path
	ShowcaseFarm.build(g)
	g.saving_enabled = true
	g.save_game()
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var fresh := _farm()
	_eq(SaveCheck.match_shape(base.duplicate(true), fresh.persistence.snapshot()), 0,
		"a filled farm's save matches a new farm's shape: nothing sound is dropped")
	fresh.free()
	var things := g.objects.size()
	g.free()
	var failed: Array[String] = []
	for key: String in base:
		for bad: Variant in [null, "x", [1]]:
			var d: Dictionary = base.duplicate(true)
			d[key] = bad
			_write(path, d)
			var h := _farm()
			h.save_path = path
			var kept := key in ["plots", "version"] or (h.load_game() and (key == "objects" or h.objects.size() == things))
			if not kept:
				failed.append("%s=%s" % [key, JSON.stringify(bad)])
			h.free()
	_eq(failed, [] as Array[String], "every spoilt field loads the farm, all else kept")
	var d2: Dictionary = base.duplicate(true)
	d2["pollinated"] = {"wheat": "x", "corn": [1, null]}
	d2["finds_claimed"] = {"a": "b"}
	_write(path, d2)
	var h2 := _farm()
	h2.save_path = path
	_check(h2.load_game() and h2.bees.pollinated.is_empty() and h2.finds.claimed.is_empty(),
		"bad entries inside a field are dropped too")
	h2.free()
	d2["plots"] = [{"state": "grass"}]
	_write(path, d2)
	DirAccess.remove_absolute(path + Persistence.UNUSABLE_SUFFIX)
	var h3 := _farm()
	h3.save_path = path
	_check(not h3.load_game(), "a damaged grid cannot be used")
	_check(FileAccess.file_exists(path + Persistence.UNUSABLE_SUFFIX), "so it is kept aside, not lost under a new farm")
	h3.free()


## The harvest pity counters load from a damaged save as counts: a word, a list or a negative number starts that
## counter again from 0 (it stopped HarvestDrops' load with a script error); a sound one is kept.
func test_533_damaged_pity_counters_start_again_from_zero() -> void:
	var g := _farm()
	var data := {"pity": {"golden": [1], "collectible": 4}}
	g.drops.load_from(data)
	_eq(g.drops.pity, {"golden": 0, "collectible": 4}, "a list is no count; a sound one is kept")
	g.drops.load_from({"pity": {"golden": "x", "collectible": -3}})
	_eq(g.drops.pity, {"golden": 0, "collectible": 0}, "a word or a negative count starts from 0")
	g.free()


## Who lives inside a placed or stored thing loads as counts: a damaged "inside" (a word, a list, a count of the
## wrong kind) made every count of the farm (BuildingSystem.owned) fail with a script error.
func test_534_a_damaged_inside_loads_as_counts() -> void:
	var data := {"objects": [
		{"id": "chicken_coop", "uid": 1, "row": 0, "col": 0, "t": 0, "inside": "x"},
		{"id": "chicken_coop", "uid": 2, "row": 4, "col": 0, "t": 0, "inside": {"chicken": 3, "cow": [1], "duck": -2}}],
		"stored": [{"id": "chicken_coop", "uid": 3, "t": 0, "inside": [1]}]}
	SaveCheck.clean(data, {"chicken_coop": {}}, GameState.MAX_SIZE, {"state": "grass"})
	_eq(data["objects"][0]["inside"], {}, "a word inside is no one")
	_eq(data["objects"][1]["inside"], {"chicken": 3}, "sound counts kept, damaged ones dropped")
	_eq(data["stored"][0]["inside"], {}, "a stored thing's too")


func _write(path: String, data: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()


## FarmVille's XP table and mastery counts (3 Dec): a version-2 save keeps its level and every star, and the share
## of the way to the next.
func test_693_a_v2_save_keeps_its_level_and_stars_on_farmville_tables() -> void:
	var path := "user://test_save_v2_tables.json"
	var g := _farm()
	g.save_path = path
	g.saving_enabled = true
	g.save_game()
	_done(g)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	data["version"] = 2
	var old_30 := SaveMigrations._v2_xp_for(30)
	data["xp"] = old_30 + (SaveMigrations._v2_xp_for(31) - old_30) / 2   # level 30, halfway to 31
	data["mastery"] = {"wheat": 480, "strawberries": 300, "apple_tree": 27}   # 3 stars; 1, two-thirds on; 2
	_write_json(path, data)
	var h := GameState.new()
	h.save_path = path
	add_child(h)
	h.saving_enabled = false
	_eq(h.level(), 30, "the level is kept")
	var half := (h.xp_for_level(31) - h.xp_for_level(30)) / 2
	_check(absi(h.xp - h.xp_for_level(30) - half) <= 1, "and halfway to the next stays halfway")
	_eq(h.mastery.stars("wheat"), 3, "a mastered crop stays mastered")
	_eq(h.mastery.stars("strawberries"), 1, "a star is kept")
	var straw: Array = h.mastery.thresholds("strawberries")
	_check(h.mastery.points_of("strawberries") > int(straw[0]) and h.mastery.points_of("strawberries") < int(straw[1]),
		"with its way to the next")
	_eq(h.mastery.stars("apple_tree"), 2, "a tree keeps its stars")
	h.queue_free()
	for suffix in ["", GameState.BACKUP_SUFFIX, GameState.TEMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))



## A version-3 save's animal homes keep their room on FarmVille's sizes: a full coop (60) is the size that holds
## 60, a first-size pig pen (30) the one that holds 30, a full stable the biggest; the next upgrade costs what it
## did (a full home is one upgrade, as it was), and nothing is paid for the move.
func test_694_a_v3_save_keeps_every_home_its_room() -> void:
	var path := "user://test_save_v3_homes.json"
	var held := {"chicken_coop": [2, 60], "pig_pen": [1, 30], "horse_stable": [2, 40], "cow_shed": [2, 40],
		"sheep_pen": [1, 20]}
	var g := _farm()
	g.set_objects([])
	var k := 0
	for id: String in held:
		g._add_starter_object(id, (k / 3) * 4, (k % 3) * 4, {"level": held[id][0]})   # (the old sizes' numbers)
		k += 1
	g.save_path = path
	g.saving_enabled = true
	g.save_game()
	_done(g)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	data["version"] = 3
	data["xp"] = 0
	_write_json(path, data)
	var h := GameState.new()
	h.save_path = path
	add_child(h)
	h.saving_enabled = false
	for o in h.objects:
		var id := str(o["id"])
		if held.has(id):
			_check(h.capacity(o) >= int(held[id][1]), "%s keeps its room (%d, held %d)" % [id, h.capacity(o), held[id][1]])
	var sizes := {}
	for o in h.objects:
		sizes[str(o["id"])] = h.level_of(o)
	_eq(sizes.get("chicken_coop"), 3, "a full coop is the size that holds 60")
	_eq(sizes.get("pig_pen"), 2, "a first-size pig pen is the size that holds 30")
	_eq(sizes.get("horse_stable"), 5, "a full stable is the biggest")
	_eq(sizes.get("sheep_pen"), 1, "a first-size pen stays the first")
	_eq(h.xp, 0, "the move pays no XP")
	# Three full homes of old (coop, stable, dairy): the coop is now 2 of 4 steps grown, the pig pen 1 of 2.
	_check(is_equal_approx(h.land.upgrades_owned(), 0.5 + 0.5 + 1.0 + 1.0), "homes count by how far they have grown (%s)"
		% h.land.upgrades_owned())
	_done(h)

## Clock cheating (owner, 3 Dec): the internet's Date is read right, and a trusted clock never follows the phone.
func test_701_an_http_date_is_read_as_unix_seconds() -> void:
	var at := Time.get_unix_time_from_datetime_dict({"year": 2026, "month": 12, "day": 3, "hour": 9, "minute": 30,
		"second": 5})
	_eq(TrustedClock.parse_date("Thu, 03 Dec 2026 09:30:05 GMT"), at, "the date")
	_eq(TrustedClock.date_of(PackedStringArray(["Server: x", "DATE: Thu, 03 Dec 2026 09:30:05 GMT"])), at,
		"found among the headers whatever their case")
	_eq(TrustedClock.parse_date("yesterday"), 0, "nonsense is 0")
	_eq(TrustedClock.date_of(PackedStringArray(["Server: x"])), 0, "no Date is 0")


func test_702_a_held_clock_waits_for_the_internet_and_never_goes_back() -> void:
	var c := TrustedClock.new()
	_eq(c.mode, TrustedClock.Mode.DEVICE, "a clock that checks nothing is the phone's")
	_check(absf(c.now_f() - Time.get_unix_time_from_system()) < 1.0, "and reads it")
	c.hold(1000.0)
	_eq(c.mode, TrustedClock.Mode.DEVICE, "and is never held")
	c.url = "https://example.invalid"   # not-ui (a test URL; nothing is asked: no host)
	c.hold(1000.0)
	_check(absf(c.now_f() - 1000.0) < 1.0, "held at the trusted time, not the phone's")
	var caught := []
	c.caught_up.connect(func(a: int, b: int) -> void: caught.append([a, b]))
	c.took(90000.0)
	_eq(c.mode, TrustedClock.Mode.TRUSTED, "the internet's time came")
	_check(absf(c.now_f() - 90000.0) < 1.0, "the clock is the internet's")
	_eq(caught.size(), 1, "the game is told the time it missed")
	_eq(int(caught[0][0]), 1000, "from the held time")
	_eq(int(caught[0][1]), 90000, "to the real one")
	c.took(50.0)
	_check(c.now_f() >= 90000.0, "a later check never moves it back")
	_eq(caught.size(), 1, "and catches up on nothing")
	c.paused()
	c.resumed()
	_eq(c.mode, TrustedClock.Mode.HELD, "back from the background: held until checked")
	_check(absf(c.now_f() - 90000.0) < 1.0, "where it left off, whatever the phone's clock says")


func test_703_a_farm_on_a_trusted_clock_ripens_by_the_internet_not_the_phone() -> void:
	var g := _farm()
	g.clock.url = "https://example.invalid"   # not-ui (a test URL)
	g.clock.caught_up.connect(g._caught_up)
	var start := float(Time.get_unix_time_from_system()) - 86400.0 * 3   # the phone is three days ahead
	g.clock.hold(start)
	var i := g.index_of(8, 8)
	g.plots[i] = {"state": "planted", "crop": "strawberries", "planted_at": g.now()}
	_check(g.now() < int(Time.get_unix_time_from_system()) - 86400, "the farm's time is the trusted one")
	var grow := int(g.crops["strawberries"]["grow_seconds"])
	g.clock.took(start + grow + 60.0)
	_check(g.now() - int(g.plots[i]["planted_at"]) >= grow, "ripe once the internet's time has moved on")
	_check(g.now() < int(Time.get_unix_time_from_system()) - 86400, "still not the phone's")
	_done(g)


## Cloud save (owner, 3 Dec): what goes up comes back whole, and a phone never overwrites a newer farm unasked.
func test_705_cloud_save_packs_whole_and_asks_before_a_newer_farm_is_replaced() -> void:
	var text := JSON.stringify({"version": 4, "saved_at": 1000, "xp": 50, "objects": [], "name": "Ünïcode farm"})
	var bytes := CloudSave.pack(text)
	_check(bytes.size() > 0 and bytes.get_string_from_ascii().is_valid_identifier() == false, "packed")
	_eq(CloudSave.unpack(bytes), text, "comes back whole")
	var signed: Array = []
	for b in bytes:
		signed.append(b - 256 if b > 127 else b)   # (as Java's bytes come through JSON)
	_eq(CloudSave.unpack(signed), text, "even as a list of signed numbers")
	_eq(CloudSave.unpack([1, 2, 3]), "", "nonsense is nothing")
	var local := {"version": 4, "saved_at": 1000, "xp": 50, "objects": []}
	_eq(CloudSave.decide(local, {}, 4), CloudSave.Choice.UPLOAD, "no farm in the cloud: this one goes up")
	_eq(CloudSave.decide(local, local.duplicate(), 4), CloudSave.Choice.SAME, "the same farm: nothing to do")
	var older := {"version": 4, "saved_at": 500, "xp": 10, "objects": []}
	_eq(CloudSave.decide(local, older, 4), CloudSave.Choice.UPLOAD, "an older one in the cloud: this one goes up")
	var newer := {"version": 4, "saved_at": 5000, "xp": 900, "objects": []}
	_eq(CloudSave.decide(local, newer, 4), CloudSave.Choice.ASK, "a newer one (another phone): the player is asked")
	_eq(CloudSave.decide({}, newer, 4), CloudSave.Choice.ASK, "a new phone with no farm: asked too")
	var future := {"version": 9, "saved_at": 5000, "xp": 900, "objects": []}
	_eq(CloudSave.decide(local, future, 4), CloudSave.Choice.TOO_NEW, "a newer app's save is never loaded")
	_eq(CloudSave.decide(local, {"xp": 3}, 4), CloudSave.Choice.BAD, "a broken one is not a farm")


## The farm found in the cloud is offered with its own level and day (25 Dec: the level was never checked, and it is
## what the player chooses by), and the answer of a phone with a broken or empty cloud loses nothing.
func test_933_the_clouds_farm_is_offered_with_its_own_level() -> void:
	var g := _farm()
	var cloud := CloudSave.new()
	cloud._game = g
	for level: int in [1, 2, 7, 30]:
		var xp := g.xp_for_level(level)
		_eq(cloud.level_of(xp), level, "just at level %d" % level)
		_eq(cloud.level_of(g.xp_for_level(level + 1) - 1), level, "and one XP short of the next")
	var cards: Array[Dictionary] = []
	g.moment.connect(func(card: Dictionary) -> void: cards.append(card))
	cloud._ask({"xp": g.xp_for_level(7), "saved_at": 1798156800, "objects": []})   # (25 Dec 2026)
	_eq(cards.size(), 1, "asked once")
	_eq(str(cards[0]["words"]), tr("CLOUD_FOUND") % [7, 25, 12, 2026], "its level and its day")
	cloud.free()
	_done(g)
