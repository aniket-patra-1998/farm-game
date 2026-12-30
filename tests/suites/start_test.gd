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
	_check(frames > main.world_3d.steps().size(), "a frame passed between any two steps")
	_check(main.can_process() and Game.is_processing(), "then it runs")
	_check(main.world_3d.visible and main.world_3d.objects.is_inside_tree(), "and the farm is seen")
	await Objects3D.until_settled(get_tree())
	var stood := main.world_3d.objects.find_children("*", "MeshInstance3D", true, false).size()
	main.free()
	var at_once := MAIN_SCENE.instantiate() as FarmMain
	add_child(at_once)
	_check(at_once.built and at_once.hud != null, "inside another scene it is made at once")
	await Objects3D.until_settled(get_tree())
	_eq(at_once.world_3d.objects.find_children("*", "MeshInstance3D", true, false).size(), stood, "the same farm")
	at_once.free()
	Game.reset_game()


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
	cover.lift_from(null)
	cover._process(0.016)
	_check(cover._bar.value >= LoadingCover.MAKING, "all made: the second half")
	cover.free()


## One plain material of the files stays alive, so the engine's program for them is made once (test: the masters' own).
func test_1022_the_files_plain_material_is_kept() -> void:
	AssetRegistry.instance("cow").free()
	_check(not AssetRegistry._masters.is_empty(), "a cow's file has a plain material")
	_check(AssetRegistry._kept.size() >= AssetRegistry._masters.size(), "each one a master stands in for is kept")
