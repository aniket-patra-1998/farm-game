extends TestSuite
## Decorating by hand: what is in hand turns before it lands and the next of the same remembers it; Another
## from a placed piece's bubble; rings of fence, rows of decorations with a gap; an arch dropped into a run
## swaps in for the piece there, all or nothing (docs/ARCHITECTURE.md, "Decorating by hand").


func _fresh() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.farm_size = 24
	Game.set_objects([])
	for plot: Dictionary in Game.plots:   # (the starter crops off: open grass to build on)
		plot["state"] = "grass"
	Game.coins = 10000000
	Game.xp = Game.xp_for_level(40)


func _put(id: String, row: int, col: int, turn := 0) -> Dictionary:
	var o := {"uid": Game.next_uid, "id": id, "row": row, "col": col, "t": Game.now(), "turn": turn}
	Game.next_uid += 1
	Game.add_object(o)
	return o


## The farm's main scene, its models given a few frames to arrive.
func _scene() -> Node:
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	return main


func _tile(world: Farm3D, row: int, col: int) -> Vector2:
	return world.camera.unproject_position(Vector3(col + 0.5, 0.0, row + 0.5))


func _touch(pos: Vector2, released: bool) -> InputEventScreenTouch:
	var e := InputEventScreenTouch.new()
	e.pressed = not released
	e.position = pos
	return e


## Presses and lets go on tile (row, col) with what is in hand.
func _drop_at(grid: FarmGrid, world: Farm3D, row: int, col: int) -> void:
	grid.placement.input(_touch(_tile(world, row, col), false))
	grid.placement.input(_touch(_tile(world, row, col), true))


func test_719_what_is_in_hand_turns_before_it_lands_and_the_next_of_the_same_remembers() -> void:
	_fresh()
	var main: Node = await _scene()
	_fresh()
	await get_tree().process_frame   # (the farm, now its new size, settles under the camera)
	await get_tree().process_frame
	var grid: FarmGrid = main.get("grid")
	var world: Farm3D = main.get("world_3d")
	var hud: FarmHud = main.get("hud")
	grid.start_placing("bench")
	_check(grid.placement.can_turn_in_hand(), "a bench in hand can turn")
	_check(hud._turn_button.visible, "and the placing bar offers Turn")
	grid.placement.turn_in_hand()
	grid.placement.turn_in_hand()
	_eq(int(grid.placing["turn"]), 2, "two presses: two quarter turns, in hand")
	grid.placement.input(_touch(_tile(world, 6, 6), false))
	await get_tree().process_frame
	_check(world.objects._ghost_key.ends_with("|2"), "the see-through bench in hand is turned as the hand is")
	grid.placement.input(_touch(_tile(world, 6, 6), true))
	var bench := Game.object_at(Game.index_of(6, 6))
	_eq(str(bench.get("id", "")), "bench", "it landed where it was let go")
	_eq(GameState.turn_of(bench), 2, "facing as it was turned in hand")
	_eq(int(grid.placing.get("turn", -1)), 2, "the next bench, still in hand, faces the same way")
	grid.cancel_placing()
	grid.start_placing("hay_bale")
	_eq(int(grid.placing["turn"]), 0, "something else starts unturned")
	grid.cancel_placing()
	grid.start_placing("bench")
	_eq(int(grid.placing["turn"]), 2, "a bench bought later still remembers")
	grid.cancel_placing()
	# A piece being moved: only the hand turns, so a cancelled move leaves it as it was.
	var uid := int(bench["uid"])
	grid.start_placing("bench", uid)
	grid.placement.turn_in_hand()
	_eq(GameState.turn_of(Game.object_by_uid(uid)), 2, "turning in hand doesn't turn the piece itself")
	grid.cancel_placing()
	_eq(GameState.turn_of(Game.object_by_uid(uid)), 2, "a cancelled move leaves it facing as it did")
	grid.start_placing("bench", uid)
	grid.placement.turn_in_hand()
	_drop_at(grid, world, 9, 9)
	var moved := Game.object_by_uid(uid)
	_eq([int(moved["row"]), int(moved["col"]), GameState.turn_of(moved)], [9, 9, 3], "moved and turned in one drop")
	# What can't turn on the farm can't turn in hand.
	for id: String in ["hedge", "chicken_coop", "chicken"]:
		grid.start_placing(id)
		_check(not grid.placement.can_turn_in_hand(), "a %s in hand offers no Turn" % id)
		_check(not grid.placement.turn_in_hand(), "and a press does nothing")
		_check(not hud._turn_button.visible, "the bar shows no Turn for a %s" % id)
		grid.cancel_placing()
	main.queue_free()
	await get_tree().process_frame


func test_720_a_piece_from_the_barn_keeps_its_turn_and_can_be_turned_before_it_lands() -> void:
	_fresh()
	var main: Node = await _scene()
	_fresh()
	await get_tree().process_frame   # (the farm, now its new size, settles under the camera)
	await get_tree().process_frame
	var grid: FarmGrid = main.get("grid")
	var world: Farm3D = main.get("world_3d")
	_put("barn", 18, 18)
	var bench := _put("bench", 4, 4, 1)
	_check(Game.storage.store_object(int(bench["uid"])), "a turned bench goes to the Barn")
	var at := Game.storage.index_of_uid(int(bench["uid"]))
	_check(at >= 0, "and is found there by its uid")
	grid.placement.start_stored(at)
	_eq(int(grid.placing["turn"]), 1, "taken out, it is in hand facing as it stood")
	_eq(grid.placement.shapes().size(), 0, "a piece from the Barn is one piece: no row or ring")
	grid.placement.turn_in_hand()
	_drop_at(grid, world, 7, 7)
	_eq(GameState.turn_of(Game.object_at(Game.index_of(7, 7))), 2, "and lands as it was turned in hand")
	main.queue_free()
	await get_tree().process_frame


func test_721_a_placed_decorations_bubble_offers_another_like_it_and_turn_only_where_it_turns() -> void:
	_fresh()
	var main: Node = await _scene()
	_fresh()
	await get_tree().process_frame   # (the farm, now its new size, settles under the camera)
	await get_tree().process_frame
	var grid: FarmGrid = main.get("grid")
	var bubble: HudBubble = (main.get("hud") as FarmHud).bubble
	var bench := _put("bench", 5, 5, 3)
	var coop := _put("chicken_coop", 10, 10)
	coop["level"] = 1
	coop["inside"] = {}
	_check(HudBubble.can_buy_another(bench), "a bench can be bought again")
	_check(not HudBubble.can_buy_another(coop), "a coop is a building: no Another")
	bubble._show_things(int(bench["uid"]))
	_check((bubble._thing_buttons["another"] as Control).visible, "the bench's bubble shows Another")
	_check((bubble._thing_buttons["turn"] as Control).visible, "and Turn")
	bubble._show_things(int(coop["uid"]))
	_check(not (bubble._thing_buttons["another"] as Control).visible, "the coop's shows no Another")
	_check(not (bubble._thing_buttons["turn"] as Control).visible, "nor a Turn that could only fail")
	_check((bubble._thing_buttons["move"] as Control).visible, "it still moves")
	bubble._uid = int(bench["uid"])
	bubble._do_thing("another")
	_eq([str(grid.placing.get("item", "")), int(grid.placing.get("uid", 0)), int(grid.placing.get("turn", -1))],
		["bench", -1, 3], "Another: a new bench in hand, bought on landing, facing as the one tapped")
	grid.cancel_placing()
	Game.coins = 0
	_check(not HudBubble.can_buy_another(bench), "without the coins there is no Another")
	main.queue_free()
	await get_tree().process_frame


func test_722_a_ring_is_the_border_of_the_rectangle_each_tile_once_and_coins_lay_what_they_reach() -> void:
	_fresh()
	var p := Placement.new(null)
	p.state = {"item": "hedge", "uid": -1, "row": -1, "col": -1, "shape": Placement.RING, "anchor": Vector2i(5, 5)}
	var ring: Array = p._line_to(Vector2i(8, 9))
	_eq(ring.size(), 14, "a ring 4 rows by 5 columns is 14 pieces")
	var seen := {}
	for t: Vector2i in ring:
		seen[t] = true
		_check(t.x == 5 or t.x == 8 or t.y == 5 or t.y == 9, "%s is on the border" % t)
	_eq(seen.size(), 14, "each tile once")
	for i in range(1, ring.size()):
		var step: Vector2i = ring[i] - ring[i - 1]
		_eq(absi(step.x) + absi(step.y), 1, "walked in order: each piece beside the last")
	_eq(p._line_to(Vector2i(5, 9)).size(), 5, "a ring one tile thick is a line")
	_eq(p._line_to(Vector2i(2, 1)).size(), 14, "dragged up and left, the same size of ring the other way")
	p.state["anchor"] = Vector2i(0, 0)
	_check(p._line_to(Vector2i(23, 23)).size() <= Placement.RING_MAX, "a huge ring is cut to the most allowed")
	p.state["anchor"] = Vector2i(5, 5)
	Game.coins = 6 * int(Game.item_data("hedge")["cost"])
	_eq(p._line_ok(ring).count(true), 6, "coins for six lay six")
	_put("hay_bale", 5, 7)
	_eq(p._line_ok(ring).slice(0, 4), [true, true, false, true], "a taken tile is skipped")
	Game.coins = 1000000
	p._lay(ring, p._line_ok(ring))
	var hedges := Game.objects.filter(func(o: Dictionary) -> bool: return o["id"] == "hedge")
	_eq(hedges.size(), 13, "the ring is laid round the hay bale")
	var corner := Game.object_at(Game.index_of(8, 9))
	_eq(Game.links.mask(corner), LinkShape.N | LinkShape.W, "its far corner joins both sides")


func test_838_a_fence_stays_in_hand_after_each_line_and_a_refused_spot_says_whose_it_is() -> void:
	# (A tester, 16 Dec: "Fence ta kache lagano jacche na ... br br mrkt e gia abr kinte hocche": a fence would not go
	# down in front of the Barn, on what looked like open grass, and each line meant another trip to the Market.)
	_fresh()
	_put("barn", 10, 10)
	Game.coins = 1000000
	var p := Placement.new(null)
	p.state = {"item": "wooden_fence", "uid": -1, "row": -1, "col": -1, "shape": Placement.LINE,
		"anchor": Vector2i(12, 6)}
	var into: Array = p._line_to(Vector2i(12, 13))
	var ok := p._line_ok(into)
	_eq(ok.count(true), 4, "a line run into the Barn's ground lays only up to it")
	_eq(p.why_not(into, ok), tr("PLACE_TAKEN") % Game.name_of("barn"), "and says whose ground the rest is")
	_eq(tr("PLACE_TAKEN") % Game.name_of("barn"), "That spot belongs to the Barn.", "in words that fit open grass")
	var barn_uid := int(Game.object_at(Game.index_of(10, 10))["uid"])
	_eq(p.blockers(into, ok), [barn_uid], "the Barn is the one whose whole plot is shown")
	p.state["anchor"] = Vector2i(11, 11)
	var inside: Array = p._line_to(Vector2i(11, 12))
	_eq(p._line_ok(inside).count(true), 0, "inside the plot, nothing")
	_eq(p.why_not(inside, p._line_ok(inside)), tr("PLACE_TAKEN") % Game.name_of("barn"), "and the bar says why")
	Game.plots[Game.index_of(3, 3)] = {"state": "planted", "crop": "wheat", "t": Game.now()}
	p.state["anchor"] = Vector2i(3, 3)
	var crop: Array = p._line_to(Vector2i(3, 3))
	_eq(p.why_not(crop, p._line_ok(crop)), tr("PLACE_PLANTED"), "a crop says it is a crop")
	var cost := int(Game.item_data("wooden_fence")["cost"])
	Game.coins = cost - 1
	p.state["anchor"] = Vector2i(20, 2)
	var poor: Array = p._line_to(Vector2i(20, 4))
	_eq(p.why_not(poor, p._line_ok(poor)), Game.buildings.can_buy("wooden_fence").text, "and coins say coins")
	# Laid, the fence stays in hand for the next line, paid as each lands, till Cancel or the coins run out.
	Game.coins = 1000000
	p.state["anchor"] = Vector2i(16, 2)
	var line: Array = p._line_to(Vector2i(16, 6))
	p._lay(line, p._line_ok(line))
	_eq(str(p.state.get("item", "")), "wooden_fence", "the fence is still in hand after its line")
	_eq(str(p.state.get("shape", "")), Placement.LINE, "ready for another line")
	_check(not p.state.has("anchor") and not p.state.has("line"), "starting fresh")
	p.state["anchor"] = Vector2i(18, 2)
	line = p._line_to(Vector2i(18, 3))
	Game.coins = cost * 2
	p._lay(line, p._line_ok(line))
	_check(p.state.is_empty(), "with no coins left for one more, it is put down")
	_eq(Game.objects.filter(func(o: Dictionary) -> bool: return o["id"] == "wooden_fence").size(), 7, "5 then 2 laid")


func test_723_a_row_of_decorations_lays_copies_a_gap_apart_all_turned_as_the_hand() -> void:
	_fresh()
	var p := Placement.new(null)
	p.state = {"item": "bench", "uid": -1, "row": -1, "col": -1, "turn": 1, "shape": Placement.ONE, "gap": 0}
	_eq(p.shapes(), [Placement.ONE, Placement.ROW] as Array[String], "a bench can go one at a time or in a row")
	_check(not p._lays_a_line(), "one at a time is not dragged out")
	p.set_shape(Placement.ROW)
	p.next_gap()
	_eq(int(p.state["gap"]), 1, "the gap steps to one")
	p.state["anchor"] = Vector2i(10, 4)
	var row: Array = p._line_to(Vector2i(11, 10))
	_eq(row, [Vector2i(10, 4), Vector2i(10, 6), Vector2i(10, 8), Vector2i(10, 10)],
		"over seven tiles with a gap of one: four benches, along the longer way")
	p._lay(row, p._line_ok(row))
	for t: Vector2i in row:
		_eq(GameState.turn_of(Game.object_at(Game.index_of(t.x, t.y))), 1, "the bench at %s faces as the hand" % t)
	_eq(p._kept_item, "bench", "the hand remembers what it bought")
	var q := Placement.new(null)
	q.state = {"item": "small_pond", "uid": -1, "row": -1, "col": -1, "turn": 0, "shape": Placement.ROW, "gap": 0,
		"anchor": Vector2i(2, 3)}
	_eq(q._line_to(Vector2i(2, 9)), [Vector2i(1, 2), Vector2i(1, 4), Vector2i(1, 6), Vector2i(1, 8)],
		"two-by-two ponds sit side by side, the first centred where the press began")
	q.state["anchor"] = Vector2i(0, 5)
	_eq(q._line_to(Vector2i(0, 9)).size(), 0, "copies that would hang off the farm's edge are left out")
	var hedge := Placement.new(null)
	hedge.state = {"item": "hedge", "uid": -1, "row": -1, "col": -1}
	_eq(hedge.shapes(), [Placement.LINE, Placement.RING] as Array[String], "a hedge goes in a line or a ring")
	_check(hedge._lays_a_line(), "and is always dragged out")


func test_724_an_arch_swaps_in_for_the_piece_of_a_run_facing_along_it_all_or_nothing() -> void:
	_fresh()
	_put("barn", 18, 18)
	for c in range(3, 8):
		_put("hedge", 5, c)
	var piece := Game.object_at(Game.index_of(5, 5))
	var p := Placement.new(null)
	p.state = {"item": "hedge_arch", "uid": -1, "turn": 0}
	_eq(p._swap_turn(piece), 1, "an east-west run takes the arch turned across")
	p.state["turn"] = 3
	_eq(p._swap_turn(piece), 3, "already across: the hand's own facing is kept")
	_check(not Game.can_place("hedge_arch", 5, 5), "the tile is taken")
	_check(Game.buildings.can_swap_in("hedge_arch", 5, 5, {"buy": true}).ok(), "but the arch can swap in")
	var coins := Game.coins
	_check(Game.swap_in("hedge_arch", 5, 5, 1, {"buy": true}), "swapped in")
	var arch := Game.object_at(Game.index_of(5, 5))
	_eq([str(arch["id"]), GameState.turn_of(arch)], ["hedge_arch", 1], "the arch stands there, turned across")
	_eq(Game.storage.index_of_uid(int(piece["uid"])) >= 0, true, "the hedge went to the Barn")
	_eq(Game.coins, coins - int(Game.buildings.price_of("hedge_arch")["coins"]), "the arch was paid for")
	_check(Game.links.mask(Game.object_at(Game.index_of(5, 4))) & LinkShape.E != 0, "the run reaches it from the west")
	_check(Game.links.mask(Game.object_at(Game.index_of(5, 6))) & LinkShape.W != 0, "and from the east")
	# A north-south run: not turned.
	for r in range(10, 13):
		_put("stone_wall", r, 2)
	var p2 := Placement.new(null)
	p2.state = {"item": "stone_arch", "uid": -1, "turn": 1}
	_eq(p2._swap_turn(Game.object_at(Game.index_of(11, 2))), 2, "a north-south run takes it unturned, the near way")
	# What it won't swap in for: a path, a bench, a building.
	_put("dirt_path", 14, 14)
	_put("bench", 14, 16)
	_check(not Game.buildings.can_swap_in("hedge_arch", 14, 14).ok(), "an arch stands in no path")
	_check(not Game.buildings.can_swap_in("hedge_arch", 14, 16).ok(), "nor in place of a bench")
	_check(not Game.buildings.can_swap_in("hedge_arch", 18, 18).ok(), "nor of a building")


func test_725_a_swap_that_cant_finish_changes_nothing_and_a_full_barn_refuses_it() -> void:
	_fresh()
	var barn := _put("barn", 18, 18)
	for c in range(3, 8):
		_put("hedge", 5, c)
	var piece := Game.object_at(Game.index_of(5, 5))
	var before := Game.objects.map(func(o: Dictionary) -> String: return "%s@%d,%d" % [o["id"], o["row"], o["col"]])
	# The coins gone between the hedge going to the Barn and the arch being bought: it all goes back.
	var spend := func() -> void: Game.coins = 0
	Game.inventory_changed.connect(spend, CONNECT_ONE_SHOT)
	_check(not Game.swap_in("hedge_arch", 5, 5, 1, {"buy": true}), "the arch couldn't be bought")
	var after := Game.objects.map(func(o: Dictionary) -> String: return "%s@%d,%d" % [o["id"], o["row"], o["col"]])
	before.sort()
	after.sort()
	_eq(after, before, "the run stands as it did")
	_eq(Game.storage.stored.size(), 0, "nothing was left in the Barn")
	_eq(GameState.turn_of(Game.object_at(Game.index_of(5, 5))), GameState.turn_of(piece), "the hedge faces as it did")
	# A full Barn: refused with the reason, nothing spilled to the gift box.
	Game.coins = 1000000
	while Game.storage.has_room():
		Game.storage.stored.append({"uid": Game.next_uid, "id": "hay_bale"})
		Game.next_uid += 1
	var full := Game.buildings.can_swap_in("hedge_arch", 5, 5, {"buy": true})
	_check(not full.ok() and full.text != "", "a full Barn refuses, and says why")
	_check(not Game.swap_in("hedge_arch", 5, 5, 1, {"buy": true}), "so nothing is swapped")
	_eq(str(Game.object_at(Game.index_of(5, 5))["id"]), "hedge", "the hedge stays")
	# An arch out of the full Barn makes its own room.
	Game.storage.stored[0] = {"uid": Game.next_uid, "id": "stone_arch", "turn": 0}
	Game.next_uid += 1
	_check(Game.swap_in("stone_arch", 5, 5, 1, {"stored": 0}), "an arch from the Barn swaps in though it is full")
	_eq(str(Game.object_at(Game.index_of(5, 5))["id"]), "stone_arch", "it stands in the run")
	_check(Game.storage.index_of_uid(int(piece["uid"])) >= 0, "and the hedge took its place in the Barn")
	_check(not barn.is_empty(), "(the Barn stood throughout)")


func test_726_carrying_an_arch_over_a_run_says_it_will_swap_and_letting_go_swaps_it() -> void:
	_fresh()
	var main: Node = await _scene()
	_fresh()
	await get_tree().process_frame   # (the farm, now its new size, settles under the camera)
	await get_tree().process_frame
	var grid: FarmGrid = main.get("grid")
	var world: Farm3D = main.get("world_3d")
	_put("barn", 18, 18)
	for r in range(4, 9):
		_put("wooden_fence", r, 6)
	var piece := Game.object_at(Game.index_of(6, 6))
	grid.start_placing("farm_arch")
	grid.placement.turn_in_hand()
	grid.placement.input(_touch(_tile(world, 6, 6), false))
	_eq(int(grid.placing.get("swap", -1)), int(piece["uid"]), "over the fence, the arch would swap in for it")
	_eq(int(grid.placing.get("swap_turn", -1)), 2, "facing along the north-south run, as near the hand's turn")
	await get_tree().process_frame
	_eq(world.objects._swapped, int(piece["uid"]), "the fence piece hides under the arch")
	grid.placement.input(_touch(_tile(world, 6, 6), true))
	var arch := Game.object_at(Game.index_of(6, 6))
	_eq([str(arch["id"]), GameState.turn_of(arch)], ["farm_arch", 2], "let go: the arch stands in the fence")
	_check(Game.storage.index_of_uid(int(piece["uid"])) >= 0, "and the fence piece is in the Barn")
	grid.cancel_placing()
	await get_tree().process_frame
	_eq(world.objects._swapped, -1, "nothing stays hidden")
	main.queue_free()
	await get_tree().process_frame


## What the farm, the Barn and the purse are, to compare before and after.
func _state() -> String:
	var objs := Game.objects.map(func(o: Dictionary) -> String:
		return "%s@%s,%s,%d" % [o["uid"], o.get("row"), o.get("col"), GameState.turn_of(o)])
	objs.sort()
	var barn := Game.storage.stored.map(func(o: Dictionary) -> String: return str(o.get("uid")))
	return "%s|%s|%d|%d|%d" % [",".join(objs), ",".join(barn), Game.coins, Game.gems, Game.xp]


func test_727_each_free_edit_is_taken_back_exactly() -> void:
	_fresh()
	_put("barn", 18, 18)
	var bench := _put("bench", 5, 5, 1)
	var uid := int(bench["uid"])
	Game.edits.clear()
	var before := _state()
	_check(Game.edits.move(uid, 8, 9, 3), "moved and turned")
	_check(Game.edits.undo().ok(), "undone")
	_eq(_state(), before, "a move taken back: where it stood, facing as it did")
	_check(Game.edits.turn(uid), "turned")
	_check(Game.edits.undo().ok(), "undone")
	_eq(_state(), before, "a turn taken back")
	_check(Game.edits.store(uid), "to the Barn")
	_check(Game.edits.undo().ok(), "undone")
	_eq(_state(), before, "back out of the Barn to its own spot, facing as it did")
	_check(Game.storage.store_object(uid), "(put in the Barn by hand)")
	var stored := _state()
	_check(Game.edits.take_out(Game.storage.index_of_uid(uid), 2, 2), "taken out")
	_check(Game.edits.undo().ok(), "undone")
	_eq(_state(), stored, "a take-out taken back: in the Barn again")
	_check(not Game.edits.can_undo(), "nothing left to take back")


func test_728_buying_or_selling_is_never_taken_back() -> void:
	_fresh()
	var bench := _put("bench", 5, 5)
	Game.edits.clear()
	_check(Game.edits.move(int(bench["uid"]), 6, 6), "moved")
	_check(Game.buy_and_place("hay_bale", 10, 10), "a hay bale bought")
	_check(not Game.edits.can_undo(), "Undo stops at a purchase")
	_check(not Game.edits.undo().ok(), "and takes nothing back")
	_eq(str(Game.object_at(Game.index_of(10, 10)).get("id", "")), "hay_bale", "the hay bale stays bought")
	_eq([int(bench["row"]), int(bench["col"])], [6, 6], "and the move before it stays")
	_check(Game.edits.move(int(bench["uid"]), 7, 7), "moved again")
	_check(Game.sell_object(int(Game.object_at(Game.index_of(10, 10))["uid"])), "the hay bale sold")
	_check(not Game.edits.can_undo(), "Undo stops at a sale")


func test_729_a_step_that_cant_go_back_says_why_and_the_one_before_is_next() -> void:
	_fresh()
	var a := _put("bench", 5, 5)
	Game.edits.clear()
	_check(Game.edits.turn(int(a["uid"])), "turned")
	_check(Game.edits.move(int(a["uid"]), 8, 8), "moved")
	_put("hay_bale", 5, 5)   # (its old spot taken)
	var v := Game.edits.undo()
	_check(not v.ok() and v.text != "", "the move can't go back, and says why")
	_eq([int(a["row"]), int(a["col"])], [8, 8], "nothing moved")
	_check(Game.edits.undo().ok(), "the turn before it is next, and goes back")
	_eq(GameState.turn_of(a), 0, "unturned")


func test_730_undo_keeps_twenty_steps_a_group_is_one_and_a_new_farm_forgets() -> void:
	_fresh()
	var a := _put("bench", 5, 5)
	var b := _put("bench", 5, 7)
	Game.edits.clear()
	for k in 25:
		Game.edits.turn(int(a["uid"]))
	_eq(Game.edits.journal.size(), DecorEdits.STEPS, "twenty steps kept")
	Game.edits.clear()
	Game.edits.begin_group()
	Game.edits.move(int(a["uid"]), 9, 5)
	Game.edits.move(int(b["uid"]), 9, 7)
	Game.edits.end_group()
	_eq(Game.edits.journal.size(), 1, "two moves together are one step")
	_check(Game.edits.undo().ok(), "undone")
	_eq([int(a["row"]), int(b["row"])], [5, 5], "both back")
	Game.edits.turn(int(a["uid"]))
	Game.farm_opened.emit()
	_check(not Game.edits.can_undo(), "another farm opened: nothing to take back")
	Game.edits.turn(int(a["uid"]))
	Game.reset_game()
	_check(not Game.edits.can_undo(), "a new farm: nothing to take back")


func test_731_the_undo_button_rises_after_a_free_edit_and_takes_it_back() -> void:
	_fresh()
	var main: Node = await _scene()
	_fresh()
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var bench := _put("bench", 5, 5)
	Game.edits.clear()
	_check(not hud.undo.visible, "hidden with nothing to take back")
	Game.edits.turn(int(bench["uid"]))
	_check(hud.undo.visible, "a turn: Undo rises")
	hud.undo.press()
	_eq(GameState.turn_of(bench), 0, "pressed: the turn is taken back")
	await get_tree().create_timer(0.4).timeout
	_check(not hud.undo.visible, "and with nothing more it goes")
	main.queue_free()
	await get_tree().process_frame


func test_732_undo_waits_while_something_is_in_hand() -> void:
	_fresh()
	var main: Node = await _scene()
	_fresh()
	await get_tree().process_frame
	var hud: FarmHud = main.get("hud")
	var grid: FarmGrid = main.get("grid")
	var bench := _put("bench", 5, 5)
	Game.edits.clear()
	Game.edits.turn(int(bench["uid"]))
	_check(hud.undo.visible, "a turn: Undo rises")
	grid.start_placing("bench", int(bench["uid"]))
	await get_tree().process_frame
	hud.undo.press()
	_eq(GameState.turn_of(bench), 1, "with the bench in hand, Undo takes nothing back")
	await get_tree().create_timer(0.4).timeout
	_check(not hud.undo.visible, "and it is not offered while something is in hand")
	grid.cancel_placing()
	main.queue_free()
	await get_tree().process_frame


func test_733_a_purchase_inside_a_group_walls_it_and_a_swap_or_a_home_walls_too() -> void:
	_fresh()
	var a := _put("bench", 5, 5)
	Game.edits.clear()
	_check(Game.edits.move(int(a["uid"]), 6, 6), "moved")
	Game.edits.begin_group()
	Game.edits.move(int(a["uid"]), 7, 7)
	_check(Game.buy_and_place("hay_bale", 10, 10), "bought in the middle of a group")
	Game.edits.end_group()
	_check(not Game.edits.can_undo(), "the group and everything before it stay: no purchase comes back")
	_check(Game.edits.move(int(a["uid"]), 8, 8), "moved again")
	_put("barn", 18, 18)
	for c in range(3, 8):
		_put("hedge", 12, c)
	_check(Game.swap_in("hedge_arch", 12, 5, 1, {"buy": true}), "an arch swapped in")
	_check(not Game.edits.can_undo(), "Undo does not step past the swap")


func test_734_undoing_a_take_out_puts_it_back_exactly_a_gifts_ready_harvest_too() -> void:
	_fresh()
	_put("barn", 18, 18)
	Game.storage.stored.append({"uid": 9700, "id": "apple_tree", "ready": true, "t": 12345})
	Game.edits.clear()
	var before: Dictionary = (Game.storage.stored[-1] as Dictionary).duplicate(true)
	_check(Game.edits.take_out(Game.storage.stored.size() - 1, 4, 4), "a gift tree taken out")
	_check(not Game.object_by_uid(9700).get("ready", false), "(coming out uses its ready harvest)")
	_check(Game.edits.undo().ok(), "undone")
	_check(Game.object_by_uid(9700).is_empty(), "off the farm")
	_eq(Game.storage.stored[Game.storage.index_of_uid(9700)], before, "in the Barn exactly as it lay: still ready")


## Owner, 30 Dec: "when I select a building and drop it it's fences are gone": the see-through copy in hand took the
## places of the lifted thing's own fences, hay bales and lamps in the farm's batches, and they went when it did.
func test_999_what_is_lifted_and_put_back_is_all_there() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.farm_size = 24
	Game.set_objects([{"uid": 7, "id": "cow_shed", "row": 6, "col": 6, "t": Game.now(), "level": 2, "inside": {}},
		{"uid": 8, "id": "bench", "row": 14, "col": 14, "t": Game.now()}])
	Game.next_uid = 9
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await Objects3D.until_settled(get_tree())
	var objects := (main.get("world_3d") as Farm3D).objects
	var grid: FarmGrid = main.get("grid")
	var layer := objects.decor
	var yard: Array = (objects._yards[7] as Array).duplicate()
	_check(yard.size() > 4, "the shed has a yard of parts (%d)" % yard.size())
	for thing: Array in [["cow_shed", 7, yard.map(func(one: Array) -> int: return int(one[0]))], ["bench", 8, [8]]]:
		var ids: Array = thing[2]
		var stood := ids.map(func(id: int) -> Transform3D: return layer.transform_of(id))
		var all := layer.counts().y
		grid.start_placing(str(thing[0]), int(thing[1]))
		for k in 3:
			await get_tree().process_frame
		_eq(layer.counts().y, all, "%s in hand: its copy stands nothing on the farm" % thing[0])
		var seen := objects._ghost.find_children("*", "MeshInstance3D", true, false)
		_check(not seen.is_empty(), "and is there to be seen")
		grid.cancel_placing()
		for k in 6:
			await get_tree().process_frame
		_check(ids.all(func(id: int) -> bool: return layer.has_piece(id)), "%s put back: all of it stands" % thing[0])
		_eq(ids.map(func(id: int) -> Transform3D: return layer.transform_of(id)), stood, "as it stood")
	main.queue_free()
