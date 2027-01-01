extends TestSuite
## How the game starts: the loading cover first, the farm made behind it (docs/PERF_RUN.md, the start).


## A player's own start: the loading cover is up first and the farm is made behind it a step a frame, as it is made at
## once elsewhere (29 Dec: a mid phone showed the still start picture for 13 s). Nothing half made runs or hears Back.
func test_1020_the_farm_opens_a_step_a_frame_behind_the_cover() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	var main := MAIN_SCENE.instantiate() as FarmMain
	main.opens_in_steps = true
	add_child(main)
	_check(not main.built and main.hud == null, "nothing is made in the frame it starts")
	_check(not main.can_process() and not Game.is_processing(), "and nothing runs or changes meanwhile")
	main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	var frames := 0
	while not main.built and frames < 200:
		await get_tree().process_frame
		frames += 1
	_check(main.built, "it is all made after %d frames" % frames)
	_check(frames >= main.steps().size(), "a frame passed between any two steps")
	_check(main.can_process() and Game.is_processing(), "then it runs")
	_check(main.world_3d.visible and main.world_3d.objects.is_inside_tree(), "and the farm is seen")
	await Objects3D.until_settled(get_tree())
	var stood := _standing(main)
	main.free()
	var at_once := MAIN_SCENE.instantiate() as FarmMain
	add_child(at_once)
	_check(at_once.built and at_once.hud != null, "inside another scene it is made at once")
	await Objects3D.until_settled(get_tree())
	_check(not stood.is_empty(), "things stand on it")
	_eq(_standing(at_once), stood, "the same farm")
	at_once.free()
	Game.reset_game()


## What stands on the farm: uid -> which model (not every mesh there: a passing butterfly is one too).
func _standing(main: FarmMain) -> Dictionary:
	var views: Dictionary = main.world_3d.objects._views
	var out := {}
	for uid: Variant in views:
		if is_instance_valid(views[uid]["node"]):
			out[uid] = views[uid]["key"]
	return out


## Left while it was opening, the game's own clock goes on.
func test_1024_a_start_that_is_cut_short_leaves_the_game_running() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	var main := MAIN_SCENE.instantiate() as FarmMain
	main.opens_in_steps = true
	add_child(main)
	await get_tree().process_frame
	_check(not Game.is_processing(), "held still while it opens")
	main.free()
	_check(Game.is_processing(), "and running again")


## The cover's bar never goes back: its first half fills as the farm's parts are made, the rest as its things stand.
func test_1021_the_loading_bar_only_fills() -> void:
	var cover := LoadingCover.new()
	add_child(cover)
	cover._build("Test Farm")
	var last := -1.0
	for made: float in [0.0, 0.3, 0.9]:
		cover.made = made
		cover._process(0.016)
		var bar := cover._bar.value
		_check(bar > last and bar < LoadingCover.MAKING, "%.1f made: %.2f" % [made, bar])
		_check(cover.can_process() and not cover._fading, "it moves, and stays up however quick the frames are")
		last = cover._bar.value
	cover._shown = LoadingCover.MOST_SECONDS + 1.0
	cover._process(0.016)
	_check(not cover._fading, "a slow phone is never shown a farm half made")
	cover.lift_from(null)
	cover._process(0.016)
	_check(cover._bar.value >= LoadingCover.MAKING, "all made: the second half")
	cover.free()


## A file's own plain material stays alive once a master stands in for it, whatever becomes of the file: with the last
## of them the engine throws its program away and makes it again for the next file.
func test_1022_a_file_s_plain_material_is_kept() -> void:
	var box := BoxMesh.new()
	var plain := StandardMaterial3D.new()
	plain.albedo_color = Color(0.123, 0.456, 0.789)
	box.material = plain
	var mi := MeshInstance3D.new()
	mi.mesh = box
	AssetRegistry._to_masters(mi)
	_check(box.surface_get_material(0) is ShaderMaterial, "a master stands in for it")
	var still: WeakRef = weakref(plain)
	plain = null
	mi.free()
	box = null
	_check(still.get_ref() != null, "and it is still there with its model gone")
