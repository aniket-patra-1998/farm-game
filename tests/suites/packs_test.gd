extends TestSuite
## Asset packs (AssetPacks, docs/PACKS.md): files left out of the app are fetched when first needed, checked
## against the source's manifest, kept on the device and loaded; and the export agrees with the address set.

const GHOST := "res://art/models/limited_test/ghost.glb"   # a file no app has: only its pack brings it
const MADE := "user://test_packs_made"
const BROKEN := "user://test_packs_broken"
const KEPT := "user://test_packs_kept"
const PRESETS := "res://export_presets.cfg"
const KEPT_624 := "user://test_packs_kept_624"


func _wipe(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))


func _write(path: String, what: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(what))
	file.close()


func test_583_a_file_left_out_of_the_app_is_fetched_when_first_needed() -> void:
	for folder: String in [MADE, BROKEN, KEPT]:
		_wipe(folder)
	# A pack that brings GHOST, made from what the importer made of a real animal's file.
	var entry := PackMaker.make("ghost", {GHOST: str(AssetRegistry.entry("galaxy_cow")["model"])}, MADE)
	_check(not entry.is_empty() and FileAccess.file_exists(MADE.path_join(str(entry.get("file", "")))),
		"a pack is made")
	_check(str(entry.get("file", "")).contains(str(entry.get("sha256", "-")).left(8)), "named by its own hash")
	_write(MADE.path_join(PackMaker.MANIFEST), {"ghost": entry})
	DirAccess.copy_absolute(MADE.path_join(str(entry["file"])), BROKEN.path_join(str(entry["file"])))
	_write(BROKEN.path_join(PackMaker.MANIFEST),
		{"ghost": {"file": entry["file"], "bytes": entry["bytes"], "sha256": "not it"}})
	var files: Array[String] = [GHOST]
	# With no source nothing is fetched; a pack that does not check out is not kept or loaded, and waits.
	var packs := AssetPacks.new()
	add_child(packs)
	packs.kept = KEPT
	packs.add_pack("ghost", files)
	_check(not packs.want(GHOST), "with nowhere to fetch from, nothing is on its way")
	var waits := [0]
	packs.waiting.connect(func() -> void: waits[0] += 1)
	packs.source = FolderPackSource.new(BROKEN)
	_check(packs.want(GHOST), "wanted: its pack is on its way")
	_check(waits[0] == 1 and packs.pending() == 1 and not ResourceLoader.exists(GHOST),
		"a pack that does not match its manifest is not loaded, and is tried again later")
	_check(not FileAccess.file_exists(KEPT.path_join(str(entry["file"]))), "nor kept")
	packs.free()
	# From a good source: fetched once, checked, kept, loaded, and said.
	packs = AssetPacks.new()
	add_child(packs)
	packs.kept = KEPT
	packs.add_pack("ghost", files)
	packs.source = FolderPackSource.new(MADE)
	var came: Array = []
	packs.arrived.connect(func(paths: Array[String]) -> void: came.append_array(paths))
	_check(packs.away(GHOST) and packs.want(GHOST, false) and came.is_empty() and not ResourceLoader.exists(GHOST),
		"asked about without fetching (a picture in the Market): it could come, and is not sent for")
	_check(packs.want(GHOST), "wanted")
	_check(not packs.want(GHOST), "(asked again once it is here: nothing more to fetch)")
	_eq(came, [GHOST], "its file arrives")
	_eq(packs.pending(), 0, "nothing is left on its way")
	_check(ResourceLoader.exists(GHOST) and load(GHOST) is PackedScene, "and is there to load")
	_check(FileAccess.file_exists(KEPT.path_join(str(entry["file"])))
		and FileAccess.file_exists(KEPT.path_join(AssetPacks.INDEX)), "the pack is kept on the device")
	# The registry asks for a missing file's pack itself, and draws the file once it is there.
	var games := AssetPacks.shared
	AssetPacks.shared = packs
	AssetRegistry._extra["ghost_cow"] = {"model": GHOST, "budget": "animal"}
	var model := AssetRegistry.instance("ghost_cow")
	_check(model != null, "the animal is drawn from its fetched file")
	if model != null:
		model.free()
	_check(not AssetRegistry.away("ghost_cow"), "(and is no longer away)")
	# A picture shown of its stand-in is made again once the file is there.
	ItemIcons._textures["ghost_cow"] = ImageTexture.new()
	(load(ItemIcons.MAKER) as GDScript).call(&"remake", files)
	_check(ItemIcons._waiting.has("ghost_cow"), "its picture is made again, of the file")
	ItemIcons._textures.erase("ghost_cow")
	ItemIcons._waiting.erase("ghost_cow")
	AssetRegistry._extra.erase("ghost_cow")
	AssetPacks.shared = games
	packs.free()
	# The next start loads what was kept, with no source.
	packs = AssetPacks.new()
	add_child(packs)
	packs.kept = KEPT
	packs.load_kept()
	_check((packs.get("_index") as Dictionary).has("ghost"), "a kept pack is loaded at the next start, with no network")
	packs.free()
	# (The kept pack stays where it is: it is loaded for the rest of this run, and holds a real animal's made file.)
	for folder: String in [MADE, BROKEN]:
		_wipe(folder)


func test_584_the_packs_are_the_limited_animals_and_the_export_agrees_with_the_address() -> void:
	var packs := AssetPacks.shared
	_check(packs != null, "the game has its packs")
	if packs == null:
		return
	var limited := 0
	var levelled := 0
	for pack: String in packs.packs():
		if not packs.limited_pack(pack):
			levelled += (packs.packs()[pack] as Array).size()
	for id: String in Game.item_order:
		var d := Game.catalog.get_def(id) as AnimalDef
		var file := str(AssetRegistry.entry(id).get("model", ""))
		if d != null and d.is_limited():
			limited += 1
			_check(file.begins_with("res://art/models/limited/") and packs.has(file)
				and packs.limited(id), "%s's file is a Limited pack's" % id)
		elif not file.begins_with("res://art/models/limited/") and packs.has(file):
			_check(not packs.limited(id), "%s's file is a level pack's" % id)
			_check(Game.catalog.get_def(id).unlock_level > int(DataFile.read(AssetPacks.LEVEL_PACKS)["starter_level"]),
				"%s is past the starter levels" % id)
	var brought := 0
	for pack: String in packs.packs():
		if packs.limited_pack(pack):
			brought += (packs.packs()[pack] as Array).size()
	_eq(brought, limited, "every limited animal's file is in one Limited pack (its own, or its parent's)")
	_check(levelled > 0, "the models past the starter levels are in level packs")
	_eq(packs.total(), packs.packs().size() - DataFile.read(AssetPacks.LEVEL_PACKS)["packs"].size(),
		"the Limited tab counts only its own packs")
	# The Play Store build leaves the level packs' files out; the APKs keep them (the bench draws the same farm).
	var cfg := ConfigFile.new()
	cfg.load(PRESETS)
	var some_file := str((DataFile.read(AssetPacks.LEVEL_PACKS)["packs"].values()[0] as Dictionary)["files"][0])
	for n in 8:
		var section := "preset.%d" % n
		if not cfg.has_section(section):
			continue
		var out := str(cfg.get_value(section, "exclude_filter", "")).contains(some_file.trim_prefix("res://"))
		_eq(out, str(cfg.get_value(section, "name")).contains("AAB"), "%s leaves the level packs out" % section)
	# One switch: with an address, the export leaves those files out and may use the internet; with none, neither.
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(AssetPacks.CONFIG))
	var address := str(config.get("base_url", ""))
	var presets := FileAccess.get_file_as_string(PRESETS)
	_eq(presets.contains("art/models/limited/*"), address != "",
		"the export leaves the limited files out exactly when there is an address to fetch them from")
	if address != "":
		_check(not presets.contains("permissions/internet=false"), "and the app may use the internet")
		_check(packs.source != null, "and the game has its source")


## A source that is asked and never answers (the Download's queue is what is checked; 583 fetches for real).
class Silent extends PackSource:
	var asked: Array[String] = []

	func fetch(name: String, _to: String, _done: Callable) -> void:
		asked.append(name)


func test_610_the_limited_tabs_download_fetches_every_pack() -> void:
	# Owner, 20 Nov: "a download option in the limited tab... it first downloads everything so that placing is
	# seamless". fetch_all sends for every pack not here (one after another); downloaded says when all are;
	# until then a limited animal whose file is away can't be bought (BuildingSystem.Why.DOWNLOAD).
	var packs := AssetPacks.new()
	add_child(packs)
	packs.kept = "user://test_packs_none"
	packs.add_pack("one", ["res://art/models/limited_test/one.glb"] as Array[String])
	packs.add_pack("two", ["res://art/models/limited_test/two.glb"] as Array[String])
	_check(packs.downloaded(), "with nowhere to fetch from, every file is in the app")
	var source := Silent.new()
	packs.source = source
	_check(not packs.downloaded() and packs.missing() == 2 and packs.total() == 2, "two packs to download")
	_check(not packs.downloading(), "nothing sent for yet")
	packs.fetch_all()
	_check(packs.downloading() and packs.pending() == 2, "the Download sends for both")
	_eq(source.asked, [PackMaker.MANIFEST] as Array[String], "the list of packs first, then each in turn")
	packs.fetch_all()
	_eq(packs.pending(), 2, "asked twice: nothing more")
	packs.free()


func test_624_the_downloader_waits_its_turn_needs_room_heeds_the_app_and_packs_no_code() -> void:
	# (Its own kept folder: 583's kept pack is loaded for the rest of the run and must stay where it is.)
	for folder: String in [MADE, KEPT_624]:
		_wipe(folder)
	var model := str(AssetRegistry.entry("galaxy_cow")["model"])
	# A pack never carries code (Google Play forbids downloading it): every script ships in the app.
	_check(PackMaker.is_code("res://scripts/game.gd") and PackMaker.is_code("lib/x.so") and not PackMaker.is_code(GHOST),
		"code is told from art")
	_check(PackMaker.make("bad", {"res://limited_test/bad.gd": model}, MADE).is_empty(), "a pack with code is not made")
	var entry := PackMaker.make("ghost", {GHOST: model}, MADE)
	_check(not entry.is_empty(), "an art pack is made")
	var files: Array[String] = [GHOST]
	# Packs made for a newer app: nothing is fetched, the player is asked to update, and nothing is retried.
	_write(MADE.path_join(PackMaker.MANIFEST), {AssetPacks.MIN_APP: 5, "ghost": entry})
	var packs := AssetPacks.new()
	add_child(packs)
	packs.kept = KEPT_624
	packs.app_code = 4
	packs.add_pack("ghost", files)
	var said := {"update": 0, "room": 0, "wait": 0}
	packs.update_needed.connect(func() -> void: said["update"] += 1)
	packs.no_room.connect(func() -> void: said["room"] += 1)
	packs.waiting.connect(func() -> void: said["wait"] += 1)
	packs.source = FolderPackSource.new(MADE)
	packs.want(GHOST)
	_check(said["update"] == 1 and packs.stopped and said["wait"] == 0, "an older app asks for an update, once")
	_check(not FileAccess.file_exists(KEPT_624.path_join(str(entry["file"]))), "and fetches nothing")
	packs.fetch_all()
	_eq(said["update"], 1, "nor tries again this session")
	packs.free()
	# A device without room for the pack: said, nothing written, tried again later at a wait jittered around RETRY.
	packs = AssetPacks.new()
	add_child(packs)
	packs.kept = KEPT_624
	packs.app_code = 5
	packs.spare_bytes = 1 << 60   # (more room than any device has)
	packs.add_pack("ghost", files)
	packs.no_room.connect(func() -> void: said["room"] += 1)
	packs.source = FolderPackSource.new(MADE)
	packs.want(GHOST)
	_check(said["room"] == 1 and not FileAccess.file_exists(KEPT_624.path_join(str(entry["file"]) + AssetPacks.PART)),
		"no room: said, and nothing half-written")
	var again := packs.get("_again") as Timer
	_check(again != null and again.time_left > 0.0, "tried again later")
	if again != null:
		_check(again.wait_time >= AssetPacks.RETRY * (1.0 - AssetPacks.JITTER)
			and again.wait_time <= AssetPacks.RETRY * (1.0 + AssetPacks.JITTER), "after a jittered wait")
	packs.free()
	# The app's version code in data/packs.json is the one exported.
	var presets := ConfigFile.new()
	presets.load(PRESETS)
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(AssetPacks.CONFIG))
	for section: String in presets.get_sections():
		if section.ends_with(".options") and presets.has_section_key(section, "version/code"):
			_eq(int(presets.get_value(section, "version/code")), int(config.get("app_code", -1)),
				"%s exports the app_code the downloader compares" % section)
	_check(int(config.get("min_app_code", 0)) <= int(config.get("app_code", 0)), "this app takes its own packs")
	_wipe(MADE)


func test_625_level_packs_come_a_level_ahead_extras_last_and_never_what_the_app_has() -> void:
	var packs := AssetPacks.new()
	add_child(packs)
	packs.kept = KEPT_624
	var a: Array[String] = ["res://nowhere/a.glb"]
	var b: Array[String] = ["res://nowhere/b.glb"]
	var c: Array[String] = ["res://nowhere/c.glb"]
	var x: Array[String] = ["res://nowhere/x.glb"]
	var had: Array[String] = [str(AssetRegistry.entry("cow")["model"])]   # (a file this app has)
	packs.add_pack("extras", x, AssetPacks.EXTRAS)
	packs.add_pack("level_09", c, 9)
	packs.add_pack("level_07", b, 7)
	packs.add_pack("level_06", a, 6)
	packs.add_pack("level_05", had, 5)
	packs.add_pack("limited_one", c.duplicate())
	var silent := Silent.new()
	packs.source = silent
	packs.fetch_ahead(6)
	_eq(packs.get("_asked"), ["level_06", "level_07", "extras"] as Array[String],
		"up to the next level, lowest first, extras last; not later levels, not what the app has, not Limited packs")
	_check(packs.in_app("level_05") and not packs.in_app("level_06"), "the app's own files are told apart")
	_eq(packs.total(), 1, "the Limited tab counts only its own pack")
	_check(packs.limited_pack("limited_one") and not packs.limited_pack("level_06"), "a level pack is not Limited")
	packs.free()


func test_626_the_start_asks_the_source_and_only_a_phone_is_kept_offline() -> void:
	for folder: String in [MADE, KEPT_624]:
		_wipe(folder)
	_write(MADE.path_join(PackMaker.MANIFEST), {AssetPacks.MIN_APP: 1, "a": {"file": "a.pck", "bytes": 1, "sha256": "x"}})
	var packs := AssetPacks.new()
	add_child(packs)
	packs.kept = KEPT_624
	packs.app_code = 1
	var heard: Array = []
	packs.reach(func(ok: bool) -> void: heard.append(ok))
	packs.source = FolderPackSource.new(MADE)
	packs.reach(func(ok: bool) -> void: heard.append(ok))
	packs.source = Unreachable.new()
	packs.reach(func(ok: bool) -> void: heard.append(ok))
	_eq(heard, [true, true, false], "no source: every file is here; a source that answers; one that does not")
	_check((packs.get("_manifest") as Dictionary).has("a"), "the list that came is kept for the fetches")
	_check(not FileAccess.file_exists(KEPT_624.path_join(PackMaker.MANIFEST + AssetPacks.REACH)), "and not left over")
	packs.free()
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(AssetPacks.CONFIG))
	_check(bool(config.get("online_only", false)), "the game plays only online (owner, 25 Nov)")
	OnlineGate.check(self)
	_eq(get_children().filter(func(c: Node) -> bool: return c is OnlineGate).size(), 0,
		"not on a desktop or in tests: the gate is a phone's")
	# The gate tries again by itself (a phone slow to find its network), and goes when an answer comes.
	var was := AssetPacks.shared
	var asks: String = Game.clock.url
	Game.clock.url = ""   # (the gate asks for the time as it goes: not a real server's, in a test)
	var late := AssetPacks.new()
	add_child(late)
	late.kept = KEPT_624
	late.app_code = 1
	late.source = Unreachable.new()
	AssetPacks.shared = late
	var gate := OnlineGate.new()
	add_child(gate)
	gate._build()
	var again: Timer = gate.find_children("*", "Timer", false, false).front()
	_check(again != null and again.wait_time <= 10.0, "the gate has a timer of its own")
	again.timeout.emit()
	_check(get_tree().paused and not gate.is_queued_for_deletion(), "still no answer: it stays")
	late.source = FolderPackSource.new(MADE)
	again.timeout.emit()
	_check(not get_tree().paused and gate.is_queued_for_deletion(), "an answer: the farm goes on without a tap")
	get_tree().paused = false
	AssetPacks.shared = was
	Game.clock.url = asks
	late.free()
	_check(FileAccess.get_file_as_string("res://scripts/ui/online_gate.gd").contains("StartMarks.benchmark_wanted()"),
		"the benchmark build, which has every file, measures without it")
	_wipe(MADE)


## A source that never answers yes (no network).
class Unreachable extends PackSource:
	func fetch(_name: String, _to: String, done: Callable) -> void:
		done.call(false)


func test_628_the_play_store_build_is_barnlight_and_the_test_builds_keep_their_ids() -> void:
	var presets := ConfigFile.new()
	presets.load(PRESETS)
	var ids := {}
	for section: String in presets.get_sections():
		if section.ends_with(".options") and presets.has_section_key(section, "package/unique_name"):
			ids[presets.get_value(section.trim_suffix(".options"), "name")] = presets.get_value(section, "package/unique_name")
	# (owner, 25 Nov: Barnlight. The id can never change after the first upload; the test builds keep theirs, so
	# a phone's farm in them stays where it is.)
	_eq(ids.get("Android (Play Store AAB)"), "com.aniketpatra.barnlight", "the Play Store id")
	_eq(ids.get("Android (debug APK)"), "com.example.farmgame.debug", "the test build's id is unchanged")


func test_629_remote_tuning_takes_only_numbers_the_file_knows_and_wins_over_it() -> void:
	var was := Balance.f("specials.stable_helper_chance")
	var taken := Balance.take_remote({"values": {"specials.stable_helper_chance": 0.5, "no.such_key": 3.0,
		"economy.level_xp": "not a list"}})
	_eq(taken, 1, "only a known key with the file's type is taken")
	_eq(Balance.f("specials.stable_helper_chance"), 0.5, "and it wins over data/balance.json")
	Balance.take_remote({})
	_eq(Balance.f("specials.stable_helper_chance"), was, "an empty tuning puts the file's number back")
	var shipped: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/remote/tuning.json"))
	for key: String in shipped.get("values", {}):
		_check(Balance.has(key), "the shipped tuning names a real number: %s" % key)
	_check(Balance.REMOTE.begins_with("user://") and AssetPacks.TUNING == "tuning.json", "fetched beside the packs")


func test_630_the_audit_of_27_nov_holds_a_floor_a_deal_scarce_helpers_and_no_late_decor_xp() -> void:
	Game.reset_game()
	# A new player keeps enough to plow and plant.
	var cheap := ""
	for id: String in Game.item_order:
		var it := Game.item_data(id)
		if str(it.get("kind", "")) == "decor" and int(it.get("unlock_level", 1)) <= 1 and not it.has("gem_cost") \
				and int(it.get("cost", 0)) > 0:
			cheap = id
			break
	_check(cheap != "", "a level-1 decoration to try")
	Game.coins = int(Game.item_data(cheap)["cost"]) + Balance.i("economy.keep_coins") - 1
	_eq(Game.buildings.can_buy(cheap).why, BuildingSystem.Why.COINS, "a buy leaving under the floor is held back")
	Game.coins += 1
	_check(Game.buildings.can_buy(cheap).ok(), "one that leaves the floor is not")
	# Today's deal: one item, cheaper, the same all day.
	Game.coins = 1000000
	Game.xp = int(Balance.a("economy.level_xp")[14])
	var deal := Game.buildings.deal_id()
	_check(deal != "" and deal == Game.buildings.deal_id(), "a deal, the same when asked again")
	if deal != "":
		var full := int(Game.item_data(deal)["cost"])
		_eq(int(Game.buildings.price_of(deal)["coins"]), roundi(full * (1.0 - Balance.f("market.deal_off"))),
			"the deal is market.deal_off cheaper")
		_check(full >= Balance.i("market.deal_min_cost") and not Game.limited.is_limited(deal), "and a fit item")
	# Decorations stop paying XP at economy.decor_xp_until_level.
	var d := Game.catalog.get_def(cheap)
	Game.xp = int(Balance.a("economy.level_xp")[Balance.i("economy.decor_xp_until_level") - 1])
	_eq(d.buy_xp(), 0, "no decoration XP from its level")
	Game.reset_game()
	# Helpers are scarce in play.
	_check(Balance.f("specials.stable_helper_chance") <= 0.06, "a Stable harvest rarely gives a helper")


func test_631_play_statistics_go_through_the_gameanalytics_sdk_only_with_keys_and_consent() -> void:
	var shipped: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Analytics.CONFIG))
	_check(str(shipped.get("game_key", "")) == "" or str(shipped.get("secret_key", "")) != "", "keys come in pairs")
	_check(FileAccess.file_exists("res://addons/GameAnalytics/GameAnalytics.gdextension"), "the official SDK is in")
	var sdk := FakeSdk.new()
	var a := Analytics.new()
	add_child(a)
	sdk.attach(a)
	a.config = {"game_key": "k", "secret_key": "s", "events": ["buy"]}
	var was: Variant = PlayerSettings.value(Analytics.SETTINGS[0], Analytics.SETTINGS[1], true)
	PlayerSettings.keep(Analytics.SETTINGS[0], {Analytics.SETTINGS[1]: false})
	a.start()
	a.design("buy:cow")
	_eq(sdk.calls.size(), 0, "opted out: the SDK is not even started")
	PlayerSettings.keep(Analytics.SETTINGS[0], {Analytics.SETTINGS[1]: true})
	a.start()
	_check(sdk.names().has("init"), "with keys and consent the SDK starts")
	a._did("buy", "cow", 1)
	a._did("harvest", "wheat", 1)
	_check(sdk.names().has("addDesignEvent") and sdk.last("addDesignEvent")[0] == "buy:cow",
		"listed verbs become design events")
	_eq(sdk.count("addDesignEvent"), 1, "others don't")
	PlayerSettings.keep(Analytics.SETTINGS[0], {Analytics.SETTINGS[1]: false})
	a.start()
	_eq(sdk.last("setEnabledEventSubmission")[0], false, "turned off in Settings: sending stops at once")
	PlayerSettings.keep(Analytics.SETTINGS[0], {Analytics.SETTINGS[1]: was})
	a.free()
	sdk.free_stand_in()


## Stands in for GameAnalytics' SDK: takes each call Analytics would make of it (Analytics.send).
class FakeSdk extends RefCounted:
	var calls: Array = []
	var stand_in := Object.new()   # (Analytics.sdk must be something; the calls come here instead)

	func take(method: String, args: Array) -> void:
		calls.append([method, args])

	func names() -> Array:
		return calls.map(func(c: Array) -> String: return c[0])

	func count(n: String) -> int:
		return names().count(n)

	func last(n: String) -> Array:
		for i in range(calls.size() - 1, -1, -1):
			if calls[i][0] == n:
				return calls[i][1]
		return []

	func attach(a: Analytics) -> void:
		a.sdk = stand_in
		a.send = take

	func free_stand_in() -> void:
		stand_in.free()


func test_633_a_purchase_is_given_once_by_its_token_and_the_starter_pack_only_once() -> void:
	Game.reset_game()
	var s := Game.purchases
	_check(PurchaseSystem.client == null and not s.open(), "no store away from a Play build")
	_eq(s.on_sale()[0], "starter_pack", "the starter pack first, while not bought")
	var gems := Game.gems
	var pack := {"purchase_token": "t1", "product_ids": ["gems_medium"], "purchase_state": PurchaseSystem.PURCHASED}
	s.take(pack)
	_eq(Game.gems, gems + 240, "a paid pack gives its gems")
	s.take(pack)
	_eq(Game.gems, gems + 240, "the same purchase handed back again (not yet consumed) is not given twice")
	s.take({"purchase_token": "t2", "product_ids": ["gems_small"], "purchase_state": PurchaseSystem.PENDING})
	_eq(Game.gems, gems + 240, "a pending one waits for its payment")
	var hands := Game.farmhands
	s.take({"purchase_token": "t3", "product_ids": ["starter_pack"], "purchase_state": PurchaseSystem.PURCHASED})
	_eq(Game.farmhands, hands + 2, "the starter pack's contents")
	_check(not s.on_sale().has("starter_pack"), "and it leaves the shop once bought")
	_check(s.words("starter_pack").contains("60") and s.words("gems_large").contains("520"), "each says what it gives")
	var saved := {}
	s.save_to(saved)
	s.reset()
	s.load_from(saved)
	_check(s.owned.has("starter_pack") and s.given.has("t1"), "owned and given are saved")
	var shop: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PurchaseSystem.CONFIG))
	for p: Dictionary in shop["products"]:
		_check(HudMarket.PACK_NAMES.has(p["id"]), "a name for %s" % p["id"])
	Game.reset_game()


func test_634_errors_purchases_and_ads_reach_the_statistics_and_the_review_is_asked_rarely() -> void:
	var sdk := FakeSdk.new()
	var a := Analytics.new()
	add_child(a)
	sdk.attach(a)
	a.config = {"game_key": "k", "secret_key": "s"}
	var was: Variant = PlayerSettings.value(Analytics.SETTINGS[0], Analytics.SETTINGS[1], true)
	PlayerSettings.keep(Analytics.SETTINGS[0], {Analytics.SETTINGS[1]: true})
	a.start()
	a.business("gems", "gems_medium", 44900, "INR")
	_eq(sdk.last("addBusinessEvent").slice(0, 4), ["INR", 44900, "gems", "gems_medium"], "a purchase with its price")
	a.ad("reward_received", "gift")
	_eq(sdk.last("addAdEvent").slice(0, 4), ["reward_received", "rewarded_video", "admob", "gift"], "an ad event")
	Analytics.ErrorTap.take()
	var tap := Analytics.ErrorTap.new()
	for k in Analytics.ERROR_REPEATS + 5:
		tap._log_error("f", "res://x.gd", 3, "", "the same error", false, Logger.ERROR_TYPE_ERROR, [])
	tap._log_error("f", "res://x.gd", 4, "", "a warning", false, Logger.ERROR_TYPE_WARNING, [])
	a._send_errors()
	_eq(sdk.count("addErrorEvent"), Analytics.ERROR_REPEATS, "one error message at most ERROR_REPEATS times; no warnings")
	var before := Balance.i("ads.per_day")
	a._on_configs(JSON.stringify({"tuning": JSON.stringify({"values": {"ads.per_day": before + 1}})}))
	_eq(Balance.i("ads.per_day"), before + 1, "a remote config named tuning tunes Balance")
	Balance.reload()
	PlayerSettings.keep(Analytics.SETTINGS[0], {Analytics.SETTINGS[1]: was})
	a.free()
	sdk.free_stand_in()
	var level: int = Balance.a("review.levels")[0]
	var many := Balance.i("review.least_sessions")
	_check(ReviewAsk.wanted(level, many, 100, 0), "asked after a listed level-up")
	_check(not ReviewAsk.wanted(level + 1, many, 100, 0), "not after any other")
	_check(not ReviewAsk.wanted(level, many - 1, 100, 0), "not in the first sessions")
	_check(not ReviewAsk.wanted(level, many, 100, 100 - Balance.i("review.gap_days") + 1), "not again too soon")


## Stands in for the ad player (rewarded_ads.gd): always loaded, and it notes which format each play asked for.
class FakeAdPlayer:
	extends Node
	var asked: Array = []

	func loaded() -> bool:
		return true

	func play(on_reward: Callable, short := false) -> void:
		asked.append(short)
		on_reward.call()


func test_667_the_ads_ladder_rescue_and_coins_and_where_they_are_offered() -> void:
	# (Owner, 27-28 Nov: three commons then a rare, a rescue for withered crops, coins for a buy; offered on the
	# farm itself: a Free gift button, Revive over the toolbar, and in the Market. No level gate.)
	var g := _farm()
	AdOffers.ads_ready = func() -> bool: return true
	_check(g.offers.gift_shown(), "a gift is offered from the first level")
	var rare_at := Balance.i("ads.ladder")
	for k in rare_at - 1:
		_check(not g.offers.next_is_rare(), "gift %d is common" % (k + 1))
		g.offers.give_gift()
	_check(g.offers.next_is_rare(), "gift %d is the guaranteed rare" % rare_at)
	g.offers.give_gift()
	_check(not g.offers.next_is_rare(), "and the ladder starts again")
	var before := g.coins
	var n := g.offers.coins_offer(123)
	_eq(n % Balance.i("ads.coins_round"), 0, "a coins ad gives a round number (%d)" % n)
	_check(n >= 123, "at least what is missing")
	g.offers.give_coins(n)
	_eq(g.coins, before + n, "and gives it")
	_eq(g.offers.coins_offer(1000000), 0, "no ad for more than an ad gives")
	AdOffers.ads_ready = func() -> bool: return false
	_check(not g.offers.gift_shown() and g.offers.coins_offer(10) == 0, "nothing is offered with no ad ready")
	AdOffers.ads_ready = Callable()
	_done(g)
	# On the farm: the gift button shows while an ad is ready, and hides when not.
	Game.saving_enabled = false
	Game.reset_game()
	Game.goals.chain_step.erase(HudGuide.CHAIN)   # (past the guided start, which holds the ads back)
	Game.goals.chains_done.append(HudGuide.CHAIN)
	AdOffers.ads_ready = func() -> bool: return true
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	for i in 3:
		await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	hud.ads.refresh()
	_check(hud.ads.gift.is_visible_in_tree(), "the Free gift button is on the farm's screen")
	_check(not hud.ads.rescue.visible, "Revive waits for withered crops")
	var look: Timer = hud.ads.gift.get_node("Look")
	look.start(HudAds.CHECK)
	hud.ads.gift.visible = false
	for tile in 20:   # (a field harvested)
		Game.plot_changed.emit(tile)
	_check(not hud.ads.gift.visible, "a tile harvested does not walk the farm for the ads")
	_check(look.time_left > 0.0 and look.time_left <= HudAds.SOON, "one look soon after is enough for them all")
	look.timeout.emit()
	_check(hud.ads.gift.visible, "and it shows what is offered")
	AdOffers.ads_ready = func() -> bool: return false
	hud.ads.refresh()
	_check(not hud.ads.gift.visible, "and goes when no ad is ready")
	AdOffers.ads_ready = Callable()
	main.queue_free()
	await get_tree().process_frame


## More placements (owner, 3 Dec): a speed-up, doubling, a full tank, each with its day's cap; the Farm Pass gets
## the rewards without the ad.
func test_704_speed_ups_doubling_and_fuel_each_capped_and_the_pass_skips_the_ad() -> void:
	var g := _farm()
	g.set_objects([])
	AdOffers.ads_ready = func() -> bool: return true
	var cut := Balance.i("ads.speed_minutes") * 60
	var i := g.index_of(8, 8)
	var j := g.index_of(8, 9)
	g.plots[i] = {"state": "planted", "crop": "wheat", "planted_at": g.now()}
	g.plots[j] = {"state": "planted", "crop": "wheat", "planted_at": g.now()}
	var left := g.field.seconds_until_ripe(i)
	_check(g.offers.speed_shown(-2 - i), "a growing crop offers a speed-up")
	g.offers.give_speed(-2 - i)
	_check(absi(g.field.seconds_until_ripe(i) - (left - cut)) <= 1, "it ripens that much sooner")
	_check(absi(g.field.seconds_until_ripe(j) - (left - cut)) <= 1, "and so does every growing crop")
	g.plots[i]["planted_at"] = g.now() - int(g.crops["wheat"]["grow_seconds"]) + 60
	_check(not g.offers.speed_shown(-2 - i), "not for a crop about to ripen")
	g.offers.give_speed(-2 - j)
	_check(g.field.seconds_until_ripe(j) >= 0, "never past ripe")
	g.coins = 10000000
	g.xp = g.xp_for_level(60)
	_check(g.buy_and_place("chicken_coop", 1, 1), "a building to stand in for a workshop")
	var thing := g.object_at(g.index_of(1, 1))
	thing["slots"] = [{"r": "r", "done": g.now() + cut + 600}]
	g.offers.kinds[AdOffers.SPEED] = 0
	g.offers.give_speed(int(thing["uid"]))
	_eq(int(thing["slots"][0]["done"]), g.now() + 600, "a building's running craft is done that much sooner")
	thing.erase("slots")
	g.offers.kinds[AdOffers.SPEED] = Balance.i("ads.speed_per_day")
	_check(not g.offers.speed_shown(-2 - j), "speed-ups stop at their day's cap")
	var coins := g.coins
	var xp := g.xp
	_check(g.offers.double_shown({"coins": 50, "xp": 5}), "a reward with coins or XP may be doubled")
	_check(not g.offers.double_shown({"item": "x"}), "one with neither may not")
	g.offers.give_double({"coins": 50, "xp": 5, "gems": 9})
	_eq(g.coins, coins + 50, "its coins again")
	_eq(g.xp, xp + 5, "and its XP")
	_check(not g.offers.double_action({"coins": 50}).is_empty(), "a reward card gets the button")
	g.vehicles.fuel_unlocked = true
	g.vehicles.fuel = 0
	g.vehicles.fuel_t = g.now()
	_check(g.offers.fuel_shown(), "an empty tank offers fuel")
	g.offers.give_fuel()
	_eq(g.vehicles.fuel_now(), Balance.i("vehicles.fuel_tank"), "a full tank")
	_check(not g.offers.fuel_shown(), "not while it is full")
	var data := {}
	g.offers.save_to(data)
	var h := _farm()
	h.offers.load_from(JSON.parse_string(JSON.stringify(data)))
	_eq(int(h.offers.kinds.get(AdOffers.FUEL, 0)), 1, "today's counts are kept in the save")
	_done(h)
	AdOffers.ads_ready = func() -> bool: return false
	_check(not g.offers.double_shown({"coins": 5}), "nothing without an ad ready")
	g.farm_pass.premium = true
	_check(g.offers.double_shown({"coins": 5}), "the Farm Pass needs no ad")
	var got := []
	g.offers._watch(AdOffers.DOUBLE, func() -> void: got.append(1))
	_eq(got.size(), 1, "and gets the reward at once")
	AdOffers.ads_ready = Callable()
	_done(g)


func test_791_a_page_shows_how_far_its_pictures_have_come_and_lets_go_when_they_are_here() -> void:
	var kept := "user://packs_test_791"
	_wipe(kept)
	DirAccess.make_dir_recursive_absolute(kept)
	var packs := AssetPacks.new()
	add_child(packs)
	packs.kept = kept
	var files: Array[String] = [GHOST]
	packs.add_pack("ghost", files)
	_eq(packs.share_of("res://nothing/brings_this.glb"), -1.0, "a file no pack brings waits on none")
	_eq(packs.share_of(GHOST), -1.0, "nor does one whose pack nobody asked for")
	packs._manifest = {"ghost": {"file": "ghost-1.pck", "bytes": 1000, "sha256": ""}}
	packs._asked.append("ghost")
	_eq(packs.share_of(GHOST), 0.0, "asked, not yet its turn: 0")
	packs._busy = true
	var part := FileAccess.open(kept.path_join("ghost-1.pck" + AssetPacks.PART), FileAccess.WRITE)
	part.store_buffer(_bytes(600))
	part.close()
	_check(is_equal_approx(packs.share_of(GHOST), 0.6),
		"coming: as far as its part file has got (%s)" % packs.share_of(GHOST))
	var line := HudBreeding.pictures_line(files, packs)
	_check(line != null, "the page's line is there while it comes")
	add_child(line)
	var words := (line.get_child(0) as Label).text
	_eq(words, UiTheme.tidy(tr("PICTURES_COMING") % UiTheme.number(60)), "saying how far")
	_check(is_equal_approx((line.get_child(1) as ProgressBar).value, 0.6), "with the bar as far")
	packs._asked.clear()
	packs._busy = false
	await get_tree().create_timer(HudBreeding.PICTURES_TICK + 0.2).timeout
	_check(not is_instance_valid(line) or line.is_queued_for_deletion(), "once it has come the line goes")
	_eq(HudBreeding.pictures_line(files, packs), null, "and none is made for pictures already here")
	packs.free()
	_wipe(kept)


func _bytes(n: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(n)
	return out


## Every reward an ad gives counts once toward the day's ads and its own cap, stops at both, and starts again the
## next day (25 Dec: a reward that forgot to count itself would have been free without end, and no test noticed).
func test_928_every_ads_reward_counts_once_and_stops_at_the_days_caps() -> void:
	var day := Balance.i("ads.per_day")
	var ready := _ad_rewards()
	for kind: String in ready:
		var g := _farm()
		g.coins = 10000000
		g.gems = 100000
		g.xp = g.xp_for_level(60)
		var make_ready: Callable = ready[kind][0]
		var give: Callable = ready[kind][1]
		var cap: int = ready[kind][2]
		make_ready.call(g)
		give.call(g)
		_eq(g.offers.watched, 1, "%s: one ad counted" % kind)
		for k in day + 2:
			make_ready.call(g)
			give.call(g)
		_eq(g.offers.watched, mini(cap, day), "%s: stops at its day's cap" % kind)
		g.debug_time_offset += 86400
		make_ready.call(g)
		give.call(g)
		_eq(g.offers.watched, 1, "%s: and starts again the next day" % kind)
		g.debug_time_offset += 86400
		g.offers._roll_day()
		g.offers.watched = day
		make_ready.call(g)
		give.call(g)
		_eq([g.offers.watched, g.offers.rares, g.offers.kinds], [day, 0, {}], "%s: none past the day's ads" % kind)
		_done(g)
	var names := (load("res://scripts/systems/ad_offers.gd") as Script).get_script_constant_map()
	for n: String in names:   # (a kind is a constant named as its word; a Mystery Box is a prize, not an ad)
		if names[n] is String and str(names[n]) == n.to_lower():
			_check(ready.has(names[n]), "the %s ad is held here too" % names[n])


## Each ad's reward -> [what makes the farm ready for it, how it is given, how many a day].
func _ad_rewards() -> Dictionary:
	var crop := func(g: GameState, ago: int) -> void:
		g.plots[g.index_of(8, 8)] = {"state": "planted", "crop": "wheat", "planted_at": g.now() - ago}
	var home := func(g: GameState) -> Dictionary:
		if g.object_by_uid(9001).is_empty():
			g.add_object({"uid": 9001, "id": "sheep_pen", "row": 2, "col": 2, "level": 1, "inside": {}, "t": g.now()})
		return g.object_by_uid(9001)
	return {
		AdOffers.GIFT: [func(_g: GameState) -> void: pass,
			func(g: GameState) -> void: g.offers.give_gift(), Balance.i("ads.per_day")],
		AdOffers.COINS: [func(_g: GameState) -> void: pass,
			func(g: GameState) -> void: g.offers.give_coins(50), Balance.i("ads.per_day")],
		AdOffers.RESCUE: [func(g: GameState) -> void: crop.call(g, 100 * int(g.crops["wheat"]["grow_seconds"])),
			func(g: GameState) -> void: g.offers.give_rescue(), Balance.i("ads.rares_per_day")],
		AdOffers.SPEED: [func(g: GameState) -> void: crop.call(g, 0),
			func(g: GameState) -> void: g.offers.give_speed(-2 - g.index_of(8, 8)), Balance.i("ads.speed_per_day")],
		AdOffers.DOUBLE: [func(_g: GameState) -> void: pass,
			func(g: GameState) -> void: g.offers.give_double({"coins": 5}), Balance.i("ads.double_per_day")],
		AdOffers.FUEL: [func(g: GameState) -> void: _empty_tank(g),
			func(g: GameState) -> void: g.offers.give_fuel(), Balance.i("ads.fuel_per_day")],
		AdOffers.BUILD: [func(g: GameState) -> void:
				home.call(g)["construction"] = {"until": g.now() + 9000, "total": 9000, "ads": 0},
			func(g: GameState) -> void: g.offers.give_build(9001), Balance.i("ads.build_per_day")],
		AdOffers.BREED: [func(g: GameState) -> void: home.call(g)["stalls"] = [{"end": g.now() + 9000, "wait": 9000}],
			func(g: GameState) -> void: g.offers.give_breed(9001, 0), Balance.i("ads.breed_per_day")],
		AdOffers.POTION: [func(_g: GameState) -> void: pass,
			func(g: GameState) -> void: g.offers.give_potion(), Balance.i("ads.potion_per_day")],
		AdOffers.MATERIAL: [func(g: GameState) -> void: _site(g),
			func(g: GameState) -> void: g.offers.give_material(), Balance.i("ads.material_per_day")],
		AdOffers.ORDER: [func(g: GameState) -> void: g.orders.slots = [{OrderSystem.NEXT: g.now() + 1000}],
			func(g: GameState) -> void: g.offers.give_order(), Balance.i("ads.order_per_day")],
		AdOffers.SWAP: [func(g: GameState) -> void: g.goals.refresh(),
			func(g: GameState) -> void: g.offers.give_swap(0), Balance.i("ads.swap_per_day")],
	}


func _empty_tank(g: GameState) -> void:
	g.vehicles.fuel_unlocked = true
	g.vehicles.fuel = 0
	g.vehicles.fuel_t = g.now()


## A castle's site on `g`, once.
func _site(g: GameState) -> void:
	if g.landmarks.wanted() == "":
		var spot := g.free_spot_for("stone_castle")
		g.buy_and_place("stone_castle", spot.x, spot.y)


## A download that failed, or came as a "not found" page, is never taken for the file.
func test_929_only_a_whole_download_counts_as_one() -> void:
	_check(HttpPackSource.arrived(HTTPRequest.RESULT_SUCCESS, 200), "a whole one")
	_check(not HttpPackSource.arrived(HTTPRequest.RESULT_SUCCESS, 404), "a page that is not there is not a pack")
	_check(not HttpPackSource.arrived(HTTPRequest.RESULT_SUCCESS, 500), "nor a server's error")
	_check(not HttpPackSource.arrived(HTTPRequest.RESULT_TIMEOUT, 200), "nor one cut off on the way")


## The showcase farm is ours to look at the game with (owner, 25 Dec): no player's build carries its ready-made
## models (138 MB), and its door is shown in test builds only.
func test_935_no_players_build_carries_the_showcase() -> void:
	var presets := ConfigFile.new()
	presets.load(PRESETS)
	var players := 0
	for section in presets.get_sections():
		var named := str(presets.get_value(section, "name", ""))
		if named.contains("Play Store") or named.contains("(player)"):
			players += 1
			_check("baked/*.scn" in str(presets.get_value(section, "exclude_filter", "")).split(", "), named)
	_eq(players, 3, "the Play Store, Windows and macOS builds")
	var settings := FileAccess.get_file_as_string("res://scripts/hud/hud_settings.gd")
	_check(settings.contains("if OS.is_debug_build():\n\t\tcontent.add_child(showcase_card())"), "its door: test builds")
