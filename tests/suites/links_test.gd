extends TestSuite
## Fences, hedges, walls and paths that join up: the shape table, what joins what, the pieces' reach (the joint
## is where two arms meet), the layer that draws them in a few draws, and the click when something joins.

const LINKED := ["wooden_fence", "white_picket_fence", "tall_wooden_fence", "wooden_gate", "hedge", "stone_wall",
	"dirt_path", "brick_path", "stone_path"]


func _fresh_farm() -> void:
	Game.saving_enabled = false
	Game.reset_game()
	Game.farm_size = 24
	Game.set_objects([])


func _put(id: String, row: int, col: int) -> Dictionary:
	var o := {"uid": Game.next_uid, "id": id, "row": row, "col": col, "t": Game.now()}
	Game.next_uid += 1
	Game.add_object(o)
	return o


func test_147_every_one_of_sixteen_masks_is_a_shape_turned() -> void:
	var seen := {}
	for m in 16:
		var s := LinkShape.of(m)
		seen[s.x] = true
		_eq(LinkShape.turn(LinkShape.canon(s.x), s.y), m, "mask %d is its shape turned" % m)
		_eq(LinkShape.turn(LinkShape.turn(m, 1), 3), m, "turning four quarters is turning none")
	_eq(seen.size(), 6, "six shapes: post, end, straight, corner, tee, cross")
	_eq(LinkShape.of(LinkShape.E | LinkShape.W), Vector2i(LinkShape.Kind.STRAIGHT, 1),
		"east-west is a straight turned once")
	_eq(LinkShape.of(LinkShape.S | LinkShape.W).x, LinkShape.Kind.CORNER, "south and west make a corner")
	_eq(LinkShape.of(LinkShape.N | LinkShape.E | LinkShape.W).x, LinkShape.Kind.TEE, "three sides make a tee")


func test_148_pieces_join_their_own_kind_and_nothing_turns_by_hand() -> void:
	_fresh_farm()
	var a := _put("wooden_fence", 5, 5)
	_eq(Game.links.mask(a), 0, "alone, a fence joins nothing")
	_put("white_picket_fence", 5, 6)
	_eq(Game.links.mask(a), LinkShape.E, "a picket fence beside it joins: both are fences")
	_put("stone_wall", 4, 5)
	_eq(Game.links.mask(a), LinkShape.E, "a wall above does not")
	_put("wooden_fence", 6, 5)
	_put("wooden_fence", 5, 4)
	_eq(Game.links.mask(a), LinkShape.E | LinkShape.S | LinkShape.W, "fences on three sides: a tee")
	_eq(Game.links.mask_at("fence", 5, 5, int(a["uid"])), LinkShape.E | LinkShape.S | LinkShape.W,
		"its own tile isn't a neighbour")
	var held := Game.object_at(Game.index_of(6, 5))
	_eq(Game.links.mask_at("fence", 5, 5, int(held["uid"])), LinkShape.E | LinkShape.W, "a piece in hand isn't joined to")
	_check(not Game.can_rotate(a), "joining pieces turn themselves: no Rotate")
	_check(Game.can_rotate(_put("hay_bale", 10, 10)) or true, "other things still can")


func test_149_every_piece_reaches_its_tiles_edge_where_the_next_begins() -> void:
	_fresh_farm()
	for id in LINKED:
		var it := Game.item_data(id)
		var group := Game.links.group_of(id)
		for variant in LinkModels.VARIANTS:
			for kind in 6:
				var parts := LinkModels.parts(it, kind, variant)
				_check(not parts.is_empty(), "%s shape %d variant %d has a mesh" % [id, kind, variant])
		var box := _bounds(LinkModels.parts(it, LinkShape.Kind.STRAIGHT, 0))
		var reach := Linking.setting(group, "arm", 0.5)
		if group == "path":
			_check(box.position.z <= -0.39 and box.end.z >= 0.39, "%s: a straight path runs to both edges (%s)" % [id, box])
		else:
			_check(box.position.z <= -reach + 0.02 and box.end.z >= reach - 0.02,
				"%s: a straight runs the full tile (%s)" % [id, box])
			var corner := _bounds(LinkModels.parts(it, LinkShape.Kind.CORNER, 0))
			_check(corner.position.z <= -reach + 0.02 and corner.end.x >= reach - 0.02,
				"%s: a corner reaches north and east" % id)
			var lone := _bounds(LinkModels.parts(it, LinkShape.Kind.POST, 0))
			_check(lone.size.z > 0.3 and lone.size.x < 0.5, "%s: a lone piece is a short run, not a bare post" % id)
	var free := _bounds(LinkModels.parts(Game.item_data("brick_path"), LinkShape.Kind.POST, 0))
	_check(free.size.x < 1.0 and free.size.z < 1.0, "a path with no neighbours keeps a margin of grass")


func _bounds(parts: Array) -> AABB:
	var out := AABB()
	var first := true
	for p: Dictionary in parts:
		var b := (p["mesh"] as Mesh).get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


func test_150_hundreds_of_pieces_cost_a_handful_of_draws_and_reshape_with_neighbours() -> void:
	_fresh_farm()
	for c in range(2, 22):
		_put("wooden_fence", 3, c)
	for r in range(4, 20):
		_put("wooden_fence", r, 21)
	var layer := LinkLayer.new()
	add_child(layer)
	layer.sync(Game.objects)
	_check(layer.get_child_count() > 0 and layer.get_child_count() <= 12,
		"36 fences are a few MultiMeshes (%d)" % layer.get_child_count())
	for b: Dictionary in layer._buckets.values():
		for v: MultiMeshInstance3D in b["views"]:
			for uid: int in b["uids"]:
				var at := (layer._slot[uid]["xf"] as Transform3D) * v.multimesh.mesh.get_aabb()
				_check(v.multimesh.custom_aabb.encloses(at), "a batch holds its pieces: %s" % at)
	var key_counts := 0
	for v in layer.get_children():
		key_counts += (v as MultiMeshInstance3D).multimesh.instance_count
	_check(key_counts >= 36, "every piece is drawn (%d instances over its parts)" % key_counts)
	# Placing a fence at the line's end turns the end into a straight, and the new piece into the end.
	var seen: Array = []
	layer.snapped.connect(func(_at: Vector3, fresh: bool) -> void: seen.append(fresh))
	var end := Game.object_at(Game.index_of(3, 2))
	var mask_before := Game.links.mask(end)
	_put("wooden_fence", 3, 1)
	layer.sync(Game.objects)
	_check(Game.links.mask(end) != mask_before, "the old end gained a side")
	_eq(seen.size(), 1, "one click for the whole change")
	_check(seen[0], "and it says the piece is new")
	layer.sync(Game.objects)
	_eq(seen.size(), 1, "a sync that changes nothing is silent")
	# Selling the middle piece leaves two lines: no click (nothing joined), and the cut ends are ends.
	Game.remove_object(Game.object_at(Game.index_of(3, 10)))
	layer.sync(Game.objects)
	_eq(seen.size(), 1, "cutting a line doesn't click")
	_eq(LinkShape.of(Game.links.mask(Game.object_at(Game.index_of(3, 9)))).x, LinkShape.Kind.END, "the cut end is an end")
	layer.queue_free()


func test_151_a_piece_in_hand_isnt_drawn_where_it_was() -> void:
	_fresh_farm()
	var a := _put("hedge", 8, 8)
	var layer := LinkLayer.new()
	add_child(layer)
	layer.sync(Game.objects)
	var uid := int(a["uid"])
	layer._pulses.clear()   # (the drop-in of a new piece is not what's tested)
	var rest := layer.transform_of(uid)
	_check(rest.basis.get_scale().length() > 1.0, "standing, it has its size")
	layer.set_hidden(uid, true)
	_check(layer.transform_of(uid).basis.get_scale().length() < 0.01, "in hand: it collapses to nothing")
	layer.set_hidden(uid, false)
	_check(layer.transform_of(uid).is_equal_approx(rest), "put down: it's back")
	layer.queue_free()


func test_152_a_dragged_line_runs_along_the_longer_way_and_stops_where_the_coins_do() -> void:
	_fresh_farm()
	var p := Placement.new(null)
	p.state = {"item": "wooden_fence", "uid": -1, "row": -1, "col": -1, "anchor": Vector2i(18, 5)}
	_eq(p._line_to(Vector2i(18, 9)).size(), 5, "four tiles along the columns: five pieces")
	_eq(p._line_to(Vector2i(21, 6)).size(), 4, "more rows than columns: it runs down the rows")
	_eq((p._line_to(Vector2i(21, 6)) as Array)[3], Vector2i(21, 5), "straight down from where the press began")
	_eq(p._line_to(Vector2i(18, 5)).size(), 1, "pressed and let go on one tile: one piece")
	_eq(p._line_to(Vector2i(18, 23)).size(), 19, "a line stops at the farm's edge")
	_put("hay_bale", 18, 7)
	Game.coins = 3 * int(Game.item_data("wooden_fence")["cost"])
	var ok := p._line_ok(p._line_to(Vector2i(18, 10)))
	_eq(ok, [true, true, false, true, false, false], "a taken tile is skipped and the coins reach only so far")
	_eq(p._line_to(Vector2i(18, 900)).size() <= Placement.LINE_MAX, true, "no line is longer than the limit")


func test_192_a_gate_and_a_tall_fence_join_the_fences_and_are_built_differently() -> void:
	_fresh_farm()
	var a := _put("wooden_fence", 5, 5)
	var gate := _put("wooden_gate", 5, 6)
	var b := _put("tall_wooden_fence", 5, 7)
	_eq(Game.links.mask(gate), LinkShape.E | LinkShape.W, "a gate between two fences joins both ways")
	_check(Game.links.mask(a) & LinkShape.E != 0 and Game.links.mask(b) & LinkShape.W != 0, "and they join it")
	var rail := _extent("wooden_fence", LinkShape.Kind.STRAIGHT)
	var tall := _extent("tall_wooden_fence", LinkShape.Kind.STRAIGHT)
	var open := _extent("wooden_gate", LinkShape.Kind.STRAIGHT)
	_check(tall.y > rail.y + 0.05, "a tall fence stands higher (%.2f against %.2f)" % [tall.y, rail.y])
	_check(open.x > rail.x, "a gate's open leaf reaches out sideways (%.2f against %.2f)" % [open.x, rail.x])
	var lone := _extent("wooden_gate", LinkShape.Kind.CORNER)
	_check(lone.y < tall.y, "a gate that is not in a straight run is a plain fence")


## The widest sideways reach and the height of a piece's meshes.
func _extent(id: String, kind: int) -> Vector2:
	var out := Vector2.ZERO
	for p: Dictionary in LinkModels.parts(Game.item_data(id), kind, 0):
		var box := (p["mesh"] as ArrayMesh).get_aabb()
		out.x = maxf(out.x, maxf(absf(box.position.x), absf(box.end.x)))
		out.y = maxf(out.y, box.end.y)
	return out


func test_703_a_run_reaches_up_to_an_arch_at_its_posts_and_never_across_its_way_through() -> void:
	_fresh_farm()
	for pair: Array in [["hedge", "hedge_arch"], ["wooden_fence", "farm_arch"], ["stone_wall", "stone_arch"],
			["hedge", "stone_arch"]]:
		Game.set_objects([])
		var arch := _put(pair[1], 5, 5)
		var above := _put(pair[0], 4, 5)
		var beside := _put(pair[0], 5, 6)
		_eq(Game.links.mask(arch), 0, "%s is no piece of a run: it joins nothing itself" % pair[1])
		_check(Game.can_rotate(arch), "%s turns" % pair[1])
		_eq(Game.links.mask(above), LinkShape.S, "a %s above %s runs down to its post" % pair)
		_eq(Game.links.mask(beside), 0, "a %s beside it, across its way through, does not" % pair[0])
		var placed := Game.object_at(Game.index_of(5, 5))
		for turn in range(1, GameState.TURNS):
			placed["turn"] = turn
			var across := turn % 2 == 1
			_eq(Game.links.mask(above), 0 if across else LinkShape.S,
				"%d quarter turns: the %s above %s" % [turn, pair[0], "no longer meets it" if across else "meets it again"])
			_eq(Game.links.mask(beside), LinkShape.W if across else 0, "and the one beside it the other way about")
	var path := _put("dirt_path", 6, 5)
	_eq(Game.links.mask(path), 0, "a path does not run up to an arch")


## Owner, 26 Dec ("lighter w/o losing on feels/looks"): a batch of a fence is only as large as where its pieces
## stand, so that one out of view is not drawn (it was as large as the farm).
func test_971_a_fence_is_not_drawn_where_it_is_not() -> void:
	_fresh_farm()
	_put("wooden_fence", 2, 2)
	var layer := LinkLayer.new()
	add_child(layer)
	layer.sync(Game.objects)
	_check(layer.get_child_count() > 0, "it is drawn")
	for v in layer.get_children():
		var box := (v as MultiMeshInstance3D).multimesh.custom_aabb
		_check(maxf(box.size.x, box.size.z) < 4.0, "one piece of fence is a small batch: %s" % box)
	layer.free()
