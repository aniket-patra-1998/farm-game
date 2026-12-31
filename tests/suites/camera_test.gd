extends TestSuite
## The view's journeys (FarmCamera.glide): the farm settled onto as it opens, the view making room for a building's
## panel, and the player always in charge.

const STEP := 1.0 / 60.0


func _camera(view_area := Rect2(-4000, -4000, 8000, 8000)) -> FarmCamera:
	var c := FarmCamera.new()
	c.min_zoom = 0.2
	c.max_zoom = 2.0
	c.area_provider = func() -> Rect2: return view_area
	add_child(c)
	c.set_process(false)
	c.snap(Vector2.ZERO, 1.0)
	return c


func test_1034_a_journey_sets_off_and_arrives_gently_and_never_jumps() -> void:
	var c := _camera()
	c.glide(Vector2(600, 0), 1.0, 0.8)
	var last := 0.0
	var steps: Array[float] = []
	while c.is_going():
		c._process(STEP)
		steps.append(c.position.x - last)
		last = c.position.x
	var most: float = steps.max()
	_check(absf(c.position.x - 600.0) <= 0.01, "it arrives")
	_check(steps[0] < most * 0.1 and steps[-1] < most * 0.1,
		"gently at both ends (%.1f, %.1f of %.1f)" % [steps[0], steps[-1], most])
	_check(steps.min() >= 0.0, "and never turns back")
	c.glide(Vector2.ZERO, 1.0, 0.8)
	c._process(1.0)   # (one long frame)
	_check(c.position.x > 590.0, "a long frame does not make it jump (%.0f)" % c.position.x)
	c.begin_drag()
	_check(not c.is_going(), "a finger takes it over")
	c.free()


func test_1035_the_view_makes_room_for_a_panel_and_goes_back() -> void:
	var c := _camera()
	var view := c.get_viewport_rect().size
	var free := Rect2(100, 60, view.x - 200, view.y * 0.5 - 60)
	var arrive := func() -> void:
		while c.is_going():
			c._process(STEP)
	c.lean(Rect2(-60, 60 + 20 - view.y / 2.0, 120, (free.size.y - 40) * 0.95), free, view.y * 0.5)
	_check(not c.is_going(), "what stands clear already moves nothing")
	c.stand_up()
	var box := Rect2(-60, view.y * 0.25, 120, 100)   # (low on the screen: under the panel)
	c.lean(box, free, view.y * 0.5)
	arrive.call()
	var on_screen := Rect2((box.position - c.position) * c.zoom.x + view / 2.0, box.size * c.zoom.x)
	_check(free.encloses(on_screen), "it stands clear over the panel (%s in %s)" % [on_screen, free])
	c._process(1.0)
	on_screen = Rect2((box.position - c.position) * c.zoom.x + view / 2.0, box.size * c.zoom.x)
	_check(free.encloses(on_screen), "and stays there")
	c.stand_up()
	arrive.call()
	_check(absf(c.position.length() - 0.0) <= 0.5, "the panel gone, the view is back where it was")
	c.lean(box, free, view.y * 0.5)
	arrive.call()
	c.begin_drag()
	c.pan_by(Vector2(50, 0))
	c.end_drag()
	var kept := c.position
	c.stand_up()
	_check(not c.is_going() and c.position == kept, "moved by the player, it stays where they put it")
	_check(c.zoom.x > 1.0, "a small one is seen from a little closer")
	c.snap(Vector2.ZERO, 1.0)
	c.lean(Rect2(-900, -900, 1800, 1800), free, view.y * 0.5)
	arrive.call()
	_check(c.zoom.x < 1.0, "a big one is seen from a little further out")
	c.free()


func test_1036_a_tapped_building_stands_over_its_panel_and_an_opened_farm_is_settled_onto() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.xp = Game.xp_for_level(12)
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await Objects3D.until_settled(get_tree())
	var hud: FarmHud = main.get("hud")
	var camera: FarmCamera = main.get("camera")
	var uid := Game.next_uid
	Game.next_uid += 1
	Game.add_object({"uid": uid, "id": "chicken_coop", "row": Game.farm_size - 4, "col": Game.farm_size - 4,
		"t": Game.now(), "level": 1, "inside": {}})
	Game.objects_updated(uid)
	await Objects3D.until_settled(get_tree())
	var was := camera.position
	hud.show_building(uid)
	await Objects3D.until_settled(get_tree())
	for k in 4:
		await get_tree().process_frame
	while camera.is_going():
		await get_tree().process_frame
	var box: AABB = main.get("world_3d").objects.box_of(uid)
	var foot: Vector2 = (main.get("grid") as Node2D).get_global_transform_with_canvas() * IsoProjection.grid_of(
		Vector3(box.end.x, 0, box.end.z))
	var top: float = hud.sheet.get_global_rect().position.y
	_check(foot.y <= top + 1.0, "its foot is over the panel (%.0f <= %.0f)" % [foot.y, top])
	hud.sheet.close()
	while camera.is_going():
		await get_tree().process_frame
	_check(camera.position.distance_to(was) < 1.0, "the panel closed, the view is back")
	main.call(&"_settle_in")
	_check(camera.is_going() and camera.zoom.x < camera.target_zoom, "an opened farm is settled onto from further out")
	_check((hud.get("_root") as Control).modulate.a < 0.01, "the interface waits..")
	camera.begin_drag()
	_check(not camera.is_going(), "..and a touch takes the view at once")
	UiFx.set_calm(true)
	camera.end_drag()
	main.call(&"_settle_in")
	_check(not camera.is_going(), "with Reduce motion it is simply there")
	UiFx.set_calm(false)
	main.queue_free()
	await get_tree().process_frame
