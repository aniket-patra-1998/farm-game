extends TestSuite
## An animal file's bones and moves (AnimalBones; tools/animal_art export.py): a move is where each bone goes,
## never a second copy of the mesh, and the game adds the moves it wants bone by bone.


func test_640_an_animal_file_keeps_its_moves_as_bones_not_copies_of_its_mesh() -> void:
	# (17 stored copies were nine tenths of every animal's file: 164 MB of the game's 205 MB of models.)
	var heavy: Array[String] = []
	var bare: Array[String] = []
	var shaking := 0
	for id in Animal3D.stride_kinds():
		var model := AssetRegistry.instance(id)
		var mi := Animal3D._first_mesh(model)
		var moves := AnimalBones.moves_of(mi)
		var copies: Array[String] = []
		for k in mi.mesh.get_blend_shape_count():
			copies.append(String(mi.mesh.get_blend_shape_name(k)))
		# (Only a long coat's shake is a move no bone can make: its two halves stay as copies.)
		if not (copies.is_empty() or copies == [CoatTouch.SHAKE_A, CoatTouch.SHAKE_B]):
			heavy.append(id)
		shaking += 1 if not copies.is_empty() else 0
		var walks := moves != null and moves.names.has(Animal3D.walk_move(0))
		if not walks or moves.bones() < 4 or not moves.names.has("blink"):
			bare.append(id)
		model.free()
	_check(heavy.is_empty(), "no animal file stores a move as a copy of its mesh, a coat's shake apart: %s" % [heavy])
	_check(bare.is_empty(), "every animal file has bones, a walk and a blink: %s" % [bare])
	_check(shaking > 0, "and the long coats still shake (%d of them)" % shaking)


func test_641_the_moves_an_animal_wants_add_up_bone_by_bone() -> void:
	var model := AssetRegistry.instance("cow")
	var mi := Animal3D._first_mesh(model)
	var bones := AnimalBones.of(mi)
	_check(bones != null and mi.skin == null and mi.skeleton.is_empty(),
		"the cow follows its own bones, not the file's node")
	var moves := bones.moves
	_eq(bones.places(), moves.rest, "asked for nothing, every bone is where it rests")
	var head := bones.index("head")
	var tail := bones.index("tail")
	_check(head >= 0 and tail >= 0 and bones.index("no such move") == -1, "a move is found by its name")
	bones.want(head, 0.5)
	bones.want(tail, 1.0)
	var at := bones.places()
	var wanted := moves.rest.duplicate()
	for pair: Array in [[head, 0.5], [tail, 1.0]]:
		var carried: PackedInt32Array = moves.where[pair[0]]
		var far: PackedVector3Array = moves.change[pair[0]]
		for j in carried.size():
			for axis in AnimalBones.AXES:
				wanted[carried[j] + axis] += far[j * AnimalBones.AXES + axis] * float(pair[1])
	var off := 0.0
	for k in at.size():
		off = maxf(off, (at[k] - wanted[k]).length())
	_check(off < 0.00001, "each bone is its rest and each wanted move's change by its strength (%.6f off)" % off)
	_check(moves.where[tail].size() < moves.bones(), "a move names only the bones it carries (the tail's: %d of %d)"
		% [moves.where[tail].size(), moves.bones()])
	var other := bones.another()
	_eq(other.places(), moves.rest, "another cow shares the moves, never the pose")
	bones.pose(mi)   # (the bones go to the renderer without a Skeleton3D's turn-and-size poses)
	_check(AnimalBones.box_of(mi).size.x > 0.9, "its box is of the cow as it stands (%s)" % AnimalBones.box_of(mi))
	model.free()


func test_642_an_animal_is_posed_through_its_file_s_bones() -> void:
	var g := _farm()
	var cow := Animal3D.create(g.item_data("cow"), null, Vector3.ZERO)
	add_child(cow)
	_check(cow._file_bones != null and cow._walk_frames == 8, "a cow has its file's bones and its eight walk frames")
	var pose := AnimalPose.new()
	pose.gait = 0.3
	pose.stride = 1.0
	cow._pose_file(pose)
	var walking := cow._file_bones.places()
	pose.stride = 0.0
	cow._pose_file(pose)
	_check(walking != cow._file_bones.moves.rest, "walking moves its bones")
	_eq(cow._file_bones.places(), cow._file_bones.moves.rest, "and standing again they are back at rest")
	var twin := Animal3D.create(g.item_data("cow"), null, Vector3.ZERO)
	add_child(twin)
	pose.head = 1.0
	twin._pose_file(pose)
	_check(twin._file_bones != cow._file_bones and twin._file_bones.moves == cow._file_bones.moves,
		"two cows share one kind's moves and each has its own bones")
	_eq(cow._file_bones.places(), cow._file_bones.moves.rest, "one grazing does not move the other")
	_check(Animal3D.measure_stride("cow") > 0.1, "its stride is measured from its bones' walk (%.2f tiles)"
		% Animal3D.measure_stride("cow"))
	cow.queue_free()
	twin.queue_free()
	_done(g)


func test_643_the_farmer_s_file_keeps_its_moves_as_bones_too() -> void:
	for body: String in ["a", "b"]:
		var model := AssetRegistry.instance("%s%s_%s" % [Farmer3D.FILE, body, "short"])
		var mi := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var moves := AnimalBones.moves_of(mi)
		_eq(mi.mesh.get_blend_shape_count(), 0, "farmer %s: no move is a copy of the mesh" % body)
		for move: String in ["leg_l_f", "leg_r_b", "arm_l_b", "arm_r_f1", "arm_r_f2", "blink"]:
			_check(moves != null and moves.names.has(move), "farmer %s has the move %s" % [body, move])
		model.free()
	var g := _farm()
	var farmer := Farmer3D.new()
	add_child(farmer)
	_check(farmer._file_bones != null, "the farmer on the farm is posed through its file's bones")
	farmer._move("arm_l_f2", 1.0)
	_check(farmer._file_bones.places() != farmer._file_bones.moves.rest, "raising an arm moves them")
	farmer.queue_free()
	_done(g)


func test_644_no_build_carries_art_the_game_never_draws() -> void:
	# (art/pilot and art/style are the first style trials: 10 MB in every build, drawn by a tool alone.)
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	var builds := 0
	for line in presets.split("\n"):
		if not line.begins_with("exclude_filter="):
			continue
		builds += 1
		for left_out: String in ["art/pilot/*", "art/style/*", "tests/*", "tools/*"]:
			_check(line.contains(left_out), "build %d leaves out %s" % [builds, left_out])
	_check(builds >= 3, "every build says what it leaves out (%d)" % builds)


func test_856_loose_hair_trails_swings_past_and_settles() -> void:
	# (owner, 22 Dec: will the fur "sway/bounce with the animal special moments?": a spring, so every moment moves it)
	var hair := HairSwing.new()
	var root := PackedVector3Array([Vector3.ZERO])
	hair.step(root, 0.02)
	_check(hair.at_rest(), "it hangs still at first")
	var behind := 0.0
	var past := 0.0
	for k in 40:   # (a run of 0.8 tiles a second, then a stop)
		if k < 20:
			root[0].x += 0.016
		var off := hair.step(root, 0.02)[0].x
		behind = minf(behind, off)
		past = maxf(past, off if k > 20 else 0.0)
	_check(behind < -0.01, "it trails behind (%.3f)" % behind)
	_check(past > 0.002, "it swings past as the animal stops (%.3f)" % past)
	for k in 150:
		hair.step(root, 0.02)
	_check(hair.at_rest(), "and hangs still again, at no cost")
	root[0].y += 0.5
	_check(hair.step(root, 0.02)[0].length() <= HairSwing.MOST + 0.001, "never further than its length")
	root[0].x += 9.0
	_eq(hair.step(root, 0.02)[0], Vector3.ZERO, "an animal put somewhere else brings its hair")


func test_857_every_coat_has_its_hair_bones() -> void:
	for id: String in ["horse", "sheep", "chicken", "highland_cow", "rabbit"]:
		var model := AssetRegistry.instance(id)
		var kind := AnimalBones.moves_of(Animal3D._first_mesh(model))
		_check(kind.hair.size() >= 2, "%s: its body's hair and more" % id)
		for k in kind.hair.size():
			for j in AnimalBones.AXES:
				_check(kind.rest[kind.hair[k] + j].is_equal_approx(kind.rest[kind.hair_of[k] + j]),
					"%s: hair %d hangs from its bone" % [id, k])
		model.free()
	var bare := AssetRegistry.instance("pig")
	_check(AnimalBones.moves_of(Animal3D._first_mesh(bare)).hair.is_empty(), "and has none")
	bare.free()


func test_867_bones_moved_a_little_at_a_time_end_where_a_fresh_sum_puts_them() -> void:
	# (22 Dec: only the moves that changed are added to where the bones were)
	var cow := Animal3D.create(Game.item_data("cow"), null, Vector3.ZERO)
	add_child(cow)
	var bones := cow._file_bones
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var worst := 0.0
	for step in AnimalBones.AFRESH * 2 + 20:
		for ask in 3:
			bones.want(rng.randi() % bones.moves.names.size(), rng.randf())
		bones.pose(cow._file_mesh)
		var fresh := bones.places()
		for o in fresh.size():
			worst = maxf(worst, fresh[o].distance_to(bones._at[o]))
	_check(worst < 0.0005, "no further than a hair from it (%.6f)" % worst)
	cow.free()


func test_868_hair_swings_only_where_it_can_be_seen() -> void:
	var id := "highland_cow"
	var cow := Animal3D.create(Game.item_data(id), null, Vector3.ZERO)
	add_child(cow)
	var bones := cow._file_bones
	_check(bones._swing != null, "its long coat is loose")
	for step in 6:
		bones.pose(cow._file_mesh, Transform3D(Basis(), Vector3(step * 0.05, 0, 0)), 0.03)
	_check(not bones.hair_at_rest(), "near, it trails behind")
	bones.pose(cow._file_mesh, Transform3D(Basis(), Vector3(0.35, 0, 0)), 0.03, false)
	_check(bones.hair_at_rest(), "from far off it hangs still, at no cost")
	cow.free()


## 24 Dec (owner: "why memory is so large?"): each copy of an animal had its file's whole list of moves copied
## with it, and
## the idle skeleton it came under: 219 KB an animal, 329 MB on a farm of fifteen hundred.
func test_906_a_copied_animal_carries_nothing_it_does_not_use() -> void:
	for id: String in ["cow", "chicken", "horse"]:
		var it := Game.item_data(id)
		Animal3D.create(it, null, Vector3.ZERO).free()   # (the one the others are copied from)
		var before := OS.get_static_memory_usage()
		var copies: Array[Animal3D] = []
		for k in 20:
			copies.append(Animal3D.create(it, null, Vector3(k, 0, 0)))
		var each := (OS.get_static_memory_usage() - before) / 1024.0 / copies.size()
		_check(each < 60.0, "%s: a copy takes little (%.0f KB)" % [id, each])
		var one := copies[7]
		_check(one.find_children("*", "Skeleton3D", true, false).is_empty(), "no skeleton that nothing moves")
		var drawn := one.find_children("*", "MeshInstance3D", true, false)
		_eq(drawn.size(), 1, "and it is drawn once")
		_check(not drawn[0].has_meta(AnimalBones.EXTRAS), "its moves are its kind's, not its own")
		_check(one._file_bones.moves == copies[3]._file_bones.moves, "the same ones for them all")
		for a in copies:
			a.free()


func test_907_a_tree_keeps_only_the_look_it_wears() -> void:
	var tree := AssetRegistry.instance("apple_tree", {"look": 1})
	var looks := 0
	for n: Node in tree.find_children("*", "Node3D", true, false):
		looks += int(String(n.name).begins_with(AssetRegistry.STATE + "look"))
	_eq(looks, 1, "of the four in its file")
	_check(AssetRegistry.draws(tree) > 0, "and that one shows")
	tree.free()
