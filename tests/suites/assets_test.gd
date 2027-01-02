extends TestSuite
## Assets made as files (docs/ASSETS.md): every listed asset loads, fits its budget and its footprint, and names
## its states the one way; the registry draws an unlisted or missing one as its stand-in; states show and hide
## the right parts; plain materials become the master material.

const PHOTO_MAKER: GDScript = preload("res://tools/make_photos.gd")
const EXPORTER := "res://tools/export_buildings.gd"

const TEST_FILE := "user://test_asset.scn"
const GOOD_TRIANGLES := 420   # the most one of the goods on a shelf may take
const FIXTURE := "res://tests/fixtures/asset_fixture.glb"   # made by tools/make_asset_fixture.gd


func test_346_every_listed_asset_loads_fits_its_budget_and_its_footprint() -> void:
	var listed := (JSON.parse_string(FileAccess.get_file_as_string(AssetRegistry.DATA)) as Dictionary)
	var budgets: Dictionary = listed["budgets"]
	var found := {}   # animals that are found, not sold (the dogs): data/finds.json
	for family: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string("res://data/finds.json")) as Dictionary) \
			.get("families", {}).values():
		for kind: Dictionary in family.get("kinds", []):
			found[str(kind.get("id", ""))] = true
	for id: String in listed["assets"]:
		var e: Dictionary = listed["assets"][id]
		_check(not Game.item_data(id).is_empty() or Game.crops.has(id) or found.has(id) or id.begins_with(Farmer3D.FILE)
			or bool(e.get("in_app", false)), "%s is a catalog item, the farmer or one only shown (in_app)" % id)
		_check(budgets.has(str(e.get("budget", ""))), "%s has a budget kind" % id)
		# (A tree's file holds each of its looks, ripe and not: one of them is drawn at a time. A building's holds
		# each level and state: it is counted at its top level, crafting and full, the most it ever draws.)
		var node := AssetRegistry.instance(id, {"look": 0, "ready": true, "level": Game.max_level(id), "working": true,
			"fill": BuildingDress.FULL})
		_check(node != null, "%s loads (%s)" % [id, e.get("model", "")])
		if node == null:
			continue
		var tris := AssetRegistry.triangles(node)
		var most := AssetRegistry.budget_of(id)
		_check(tris <= most, "%s: %d triangles within %d" % [id, tris, most])
		var draws := AssetRegistry.draws(node)
		_check(draws <= AssetRegistry.budget_of(id, "draws"), "%s: %d draws within %d" % [id, draws,
			AssetRegistry.budget_of(id, "draws")])
		var fp := Game.footprint(id)
		var box := SpaceFit.reach(node, node.transform)
		# (a tree's crown overhangs by design; an animal walks about its spot, and a horse is longer than a tile)
		if not str(e.get("budget", "")) in ["tree", "animal", "crop", "farmer"]:
			_check(box.size.x <= fp.x + 0.01 and box.size.y <= fp.y + 0.01, "%s fits its %s footprint" % [id, str(fp)])
		node.free()


func test_347_an_unlisted_or_missing_asset_is_drawn_by_its_stand_in() -> void:
	_check(AssetRegistry.instance("no_such_item") == null, "an unlisted item has no file: its stand-in is drawn")
	AssetRegistry.add("test_missing", {"model": "res://art/models/not_there.glb", "budget": "decoration"})
	_check(not AssetRegistry.has_model("test_missing"), "a listed file that is missing counts as none")
	_check(AssetRegistry.instance("test_missing") == null, "and its stand-in is drawn")
	AssetRegistry.add("test_missing", {})
	# An animal's stand-in (owner, 5 Dec: the code-built animals went; every animal is a file): one plain body of
	# its rig's size, tappable, that still moves with its mind.
	var it: Dictionary = Game.item_data("cow").duplicate()
	it["id"] = "no_such_cow"
	var mind := AnimalBehaviour.new(AnimalRig.of(it), 3, Vector2.ZERO)
	var cow := Animal3D.create(it, mind, Vector3.ZERO)
	var meshes := cow.find_children("*", "MeshInstance3D", true, false)
	_eq(meshes.size(), 1, "a missing animal is one plain body")
	_check(cow.pick_box().size.x > Animal3D.PICK_MIN, "of its rig's size, and tappable")
	var before: Vector3 = (meshes[0] as Node3D).get_parent().position
	mind.poke()
	for k in 6:
		mind.update(0.05)
		cow.update(0.05)
	_check((meshes[0] as Node3D).get_parent().position != before, "it moves with its mind (a tap's start)")
	cow.free()


func test_348_states_show_their_parts_and_plain_materials_become_the_master() -> void:
	var root := Node3D.new()
	root.name = "Asset"
	var always := ModelKit.box(root, Vector3.ZERO, Vector3.ONE * 0.4, StandardMaterial3D.new())
	always.name = "body"
	for part: Array in [["when_ready_true", 1.0], ["when_level_2", 2.0], ["when_level_3", 3.0]]:
		var holder := Node3D.new()
		holder.name = str(part[0])
		root.add_child(holder)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.2 * float(part[1]), 0.5, 0.3)
		ModelKit.box(holder, Vector3.ZERO, Vector3.ONE * 0.2, mat)
	for n in root.get_children():
		_own(n, root)
	var scene := PackedScene.new()
	scene.pack(root)
	ResourceSaver.save(scene, TEST_FILE)
	root.free()
	AssetRegistry.forget()
	AssetRegistry.add("test_asset", {"model": TEST_FILE, "budget": "decoration"})
	var node := AssetRegistry.instance("test_asset", {"ready": true, "level": 2})
	_check(node != null, "the file loads")
	_check((node.get_node("when_ready_true") as Node3D).visible, "a ready part shows while ready")
	_check((node.get_node("when_level_2") as Node3D).visible, "the level's part shows")
	_check(not (node.get_node("when_level_3") as Node3D).visible, "another level's part is hidden")
	_check((node.get_node("body") as Node3D).visible, "a part without a state always shows")
	AssetRegistry.apply_state(node, {"ready": false, "level": 3})
	_check(not (node.get_node("when_ready_true") as Node3D).visible, "and hides when no longer ready")
	_check((node.get_node("when_level_3") as Node3D).visible, "a new level shows its part")
	var mi := node.get_node("body").get_child(0) as MeshInstance3D if node.get_node("body").get_child_count() > 0 \
		else node.get_node("body") as MeshInstance3D
	var m := mi.get_active_material(0)
	_check(m is ShaderMaterial and (m as ShaderMaterial).shader == AssetRegistry.MASTER,
		"plain materials draw as the master")
	_check(AssetRegistry.triangles(node) > 0, "its triangles are counted")
	node.free()
	AssetRegistry.add("test_asset", {})
	AssetRegistry.forget()
	DirAccess.remove_absolute(TEST_FILE)


func _own(n: Node, owner: Node) -> void:
	n.owner = owner
	for c in n.get_children():
		_own(c, owner)


func test_349_a_real_gltf_file_goes_through_the_import_and_the_registry_rules() -> void:
	AssetRegistry.forget()
	AssetRegistry.add("asset_fixture", {"model": FIXTURE, "budget": "building"})
	_check(AssetRegistry.has_model("asset_fixture"), "the imported .glb loads as a scene")
	var node := AssetRegistry.instance("asset_fixture", {"ready": false})
	var body := _find(node, "body") as MeshInstance3D
	_check(body != null and body.mesh is ArrayMesh, "its parts keep their names through glTF")
	if body != null and body.mesh is ArrayMesh:
		_check((body.mesh as ArrayMesh).shadow_mesh != null, "the importer made a cheap shadow mesh")
		_check(body.get_active_material(0) is ShaderMaterial, "its plain material draws as the master")
	_check(not (_find(node, "when_ready_true") as Node3D).visible, "a state part follows the state")
	_check(AssetRegistry.triangles(node) <= AssetRegistry.budget_of("asset_fixture"), "within its triangles")
	_check(AssetRegistry.draws(node) <= AssetRegistry.budget_of("asset_fixture", "draws"), "within its draws")
	Objects3D.mark_parts(node)
	_check((_find(node, "door") as Node).has_meta(BuildingModel.DOOR), "a part named door swings")
	var marked := node.get_children().filter(func(c: Node) -> bool: return c.has_meta(BuildingModel.WINDOWS))
	_eq(marked.size(), 1, "its windows are where animals look out")
	if marked.size() == 1:
		_eq((marked[0].get_meta(BuildingModel.WINDOWS) as Array).size(), 1, "one window")
	node.free()
	AssetRegistry.add("asset_fixture", {})
	AssetRegistry.forget()


func test_350_see_through_glowing_or_two_sided_materials_are_kept_as_made() -> void:
	var plain := StandardMaterial3D.new()
	_check(AssetRegistry.is_plain(plain), "a plain opaque material becomes the master")
	for set_up: Callable in [func(m: StandardMaterial3D) -> void: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA,
			func(m: StandardMaterial3D) -> void: m.emission_enabled = true,
			func(m: StandardMaterial3D) -> void: m.cull_mode = BaseMaterial3D.CULL_DISABLED,
			func(m: StandardMaterial3D) -> void: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR]:
		var m := StandardMaterial3D.new()
		set_up.call(m)
		_check(not AssetRegistry.is_plain(m), "a material set up on purpose is kept")
	var rough := StandardMaterial3D.new()
	rough.roughness = 0.3
	_check(AssetRegistry.master_for(rough) != AssetRegistry.master_for(plain), "a different roughness is its own master")


func _find(n: Node, part: String) -> Node:
	if String(n.name) == part:
		return n
	for c in n.get_children():
		var f := _find(c, part)
		if f != null:
			return f
	return null


func test_351_a_file_building_keeps_its_view_shows_states_in_place_and_opens_its_yard() -> void:
	AssetRegistry.forget()
	AssetRegistry.add("chicken_coop", {"model": FIXTURE, "budget": "building"})
	var objects := Objects3D.new()
	var coop := {"uid": 9001, "id": "chicken_coop", "row": 0, "col": 0, "level": 1}
	_check(objects.uses_file(coop), "a listed building is drawn from its file")
	_check(not objects.uses_file({"uid": 9002, "id": "white_picket_fence", "row": 0, "col": 0}),
		"a fence that joins its neighbours stays with the LinkLayer")
	_check(not objects.uses_file({"uid": 9003, "id": "cow", "row": 0, "col": 0}), "an animal waits for its own step")
	var key := objects._key(coop)
	var ready := coop.duplicate()
	ready["t"] = 0   # (a long time ago: ready)
	_eq(objects._key(ready), key, "coming ready doesn't rebuild it (no lost door swing or yard)")
	var higher := coop.duplicate()
	higher["level"] = 2
	_check(objects._key(higher) != key, "a new level is a new model")
	var node := AssetRegistry.instance("chicken_coop", objects.state_of(coop))
	Objects3D.mark_parts(node)
	var fill := BuildingFill.create(coop, node)
	_eq(fill._doors.size(), 1, "its door swings when collected")
	_eq(fill._windows.size(), 1, "its window is where animals look out")
	fill.free()
	node.free()
	objects.free()
	AssetRegistry.add("chicken_coop", {})
	AssetRegistry.forget()


func test_352_a_tap_lands_on_the_animal_under_it_and_a_window_shows_its_own_head() -> void:
	var goat := Animal3D.create(Game.item_data("boer_goat"), null, Vector3.ZERO)
	var box := goat.pick_box()
	_check(box.size.x < 1.0 and box.size.z < 1.0, "a goat's tap box is about its body, not a big square")
	var down := Vector3.DOWN
	_check(goat.hit(Vector3(0, 5, 0), down) < INF, "a tap on its middle lands on it")
	_eq(goat.hit(Vector3(0, 5, box.end.z + 0.2), down), INF, "a tap just beside it does not")
	goat.rotation.y = PI / 2.0
	_eq(goat.hit(Vector3(box.end.x - 0.02, 5, 0), down), INF, "its box turns as it faces")
	goat.free()
	var head := BuildingFill._head_mesh("cow")
	var cow := Animal3D.create(Game.item_data("cow"), null, Vector3.ZERO)
	_check(head != null and head.get_aabb().size.x < cow.pick_box().size.x / cow._size,
		"a window shows the cow's head cut from its file, not the whole cow")
	cow.free()


func test_353_an_items_picture_follows_its_art() -> void:
	var tree := ItemIcons._model("apple_tree")
	_check(AssetRegistry.triangles(tree) > 0, "a tree made as a file is pictured in a look")
	tree.free()
	var before := ItemIcons._key("cow")
	var files: Dictionary = ArtVersion._data["files"]
	var was: String = files["cow"]
	files["cow"] = "changed"
	_check(ItemIcons._key("cow") != before, "new art for the cow: its picture is made again")
	files["cow"] = was
	_eq(ItemIcons._key("cow"), before, "the same art: the same picture")
	_check(ArtVersion.of("wheat") != ArtVersion.of("cow"), "a crop's picture follows its own form's file")


## A painted flower in a pot: the kit's own card for its picture (PaintedBloom).
func _flower(mat: Material) -> bool:
	return mat.resource_name.begins_with(ModelKit.LIVE_BLOOM) and mat == PaintedBloom.material_named(mat.resource_name)


func test_388_crafting_buildings_are_gltf_files_that_follow_the_art_rules() -> void:
	# The four crafting buildings are made as glTF files, one for each level (only the level that stands is
	# loaded), brought in by Godot's importer (shadow meshes). They draw with the master shader and the kit's own
	# shared glass, light pools, shade and water, nothing else. What changes with time (at work or not, how
	# full) is shown on the model that stands, never by building it again; what moves is a named part.
	var objects := Objects3D.new()
	var shared: Array = [ModelKit.glass(), ModelKit.glow_material(), ModelKit.shade_material(), ModelKit.water(),
		ModelKit.yard_material(),
		ModelKit.frame_material(),
		ModelKit.sprays()]
	for id: String in ["bakery", "winery", "spa", "feed_mill"]:
		_check(AssetRegistry.has_model(id), "%s is made as a file" % id)
		for level in range(1, 5):
			var path := AssetRegistry.file_of(AssetRegistry.entry(id), {"level": level})
			_check(path.ends_with("_%d.glb" % level) and ResourceLoader.exists(path), "%s level %d has its own glTF file"
				% [id, level])
			var at_level := AssetRegistry.instance(id, {"level": level, "working": true, "fill": BuildingDress.FULL})
			var wrong := 0
			var shadowed := 0
			for mi: MeshInstance3D in at_level.find_children("*", "MeshInstance3D", true, false):
				if DecorMotion.is_part(mi.get_parent()) and not String(mi.get_parent().name).begins_with(DecorMotion.SPIN):
					continue   # (an effect the game started under a named part: smoke, steam)
				shadowed += 1 if (mi.mesh as ArrayMesh).shadow_mesh != null else 0
				for k in mi.mesh.get_surface_count():
					var mat := mi.get_active_material(k)
					var master := mat is ShaderMaterial and (mat as ShaderMaterial).shader == AssetRegistry.MASTER
					wrong += 0 if master or mat in shared or _flower(mat) else 1
			_eq(wrong, 0, "%s level %d draws with the master shader and the kit's shared materials only" % [id, level])
			_check(shadowed > 0, "%s level %d went through the importer (shadow meshes)" % [id, level])
			at_level.free()
		# Going up, it is drawn from files too: one for each stage.
		_check(AssetRegistry.has_site(id), "%s going up is made as files" % id)
		for stage in Objects3D.BUILD_STAGES:
			var going_up := AssetRegistry.instance(id, {"stage": stage})
			var site: Node3D = load(EXPORTER).site(id, stage)
			_check(going_up != null and AssetRegistry.triangles(going_up) == AssetRegistry.triangles(site),
				"%s stage %d: its file shows what the builder makes" % [id, stage])
			if going_up != null:
				going_up.free()
			site.free()
	var mill := {"uid": 9101, "id": "feed_mill", "row": 0, "col": 0, "level": 4, "built": true, "slots": []}
	_check(objects.uses_file(mill), "the Feed Mill is drawn from its file")
	var busy := mill.duplicate(true)
	busy["slots"] = [{"r": "animal_feed_sacks", "done": Game.now() + 600, "took": 600}]
	var full := mill.duplicate(true)
	for k in Game.crafting.slot_count(mill):
		full["slots"].append({"r": "animal_feed_sacks", "done": Game.now() - 5, "took": 600})
	_eq(objects._key(busy), objects._key(mill), "starting a craft doesn't build it again")
	_eq(objects._key(full), objects._key(mill), "nor does filling up")
	_eq(objects.state_of(mill)["working"], true, "an empty mill turns: it has room (owner, 23 Dec)")
	_eq(objects.state_of(full)["working"], false, "a full one stands still")
	_eq(objects.state_of(busy)["working"], true, "one with something in a slot is at work")
	_eq(objects.state_of(full)["fill"], BuildingDress.FULL, "one with every slot finished is full")
	var node := AssetRegistry.instance("feed_mill", objects.state_of(mill))
	var built: Node3D = load(EXPORTER).building("feed_mill", 4)   # (what the tool writes: the faces that are seen)
	AssetRegistry.apply_state(built, objects.state_of(mill))
	_eq(_solid(node), _solid(built), "empty, the file shows what the builder makes")
	for state: Dictionary in [objects.state_of(busy), objects.state_of(full)]:
		AssetRegistry.apply_state(node, state)
		AssetRegistry.apply_state(built, state)
		_eq(_solid(node), _solid(built), "and the same at work %s, fill %d"
			% [state["working"], state["fill"]])
	AssetRegistry.apply_state(node, objects.state_of(busy))
	var spinners := node.find_children("*", "Spinner", true, false)
	_eq(spinners.size(), 1, "its sails are a named part the game turns")
	_check(is_equal_approx((spinners[0] as Spinner).speed, BuildingDress.SAIL_SPEED), "at the speed its name carries")
	var glass := 0
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			glass += 1 if mi.get_active_material(k) == ModelKit.glass() else 0
	_check(glass >= 1, "its windows are the kit's own glass, which glows at night (%d)" % glass)
	node.free()
	built.free()
	objects.free()


func test_389_harvesting_buildings_follow_their_rules() -> void:
	# A harvesting building (animals, bees, trees or blooms live in it and it is collected from) has two sizes,
	# one storey, then two; an animal home has FarmVille's (owner, 3 Dec: the coop and the stable five, the other
	# seven three), its first one storey and its biggest a grand house with its crown tower. Each is a glTF file
	# like the crafting buildings, with a rough yard and a couple of
	# hay bales, windows lit at night as every building's are, and a ready part that fills as the collect timer
	# runs. Night hides nothing: the animals sleep where they stand in the yard.
	var harvesting: Array[String] = []
	for id: String in Game.item_order:
		if Game.items[id].has("merge_of"):   # (a home two others become has one look of its own: merges_test, 1054)
			continue
		if Game.building_type(id) == Objects3D.HARVESTING:
			harvesting.append(id)
			var sizes := 2
			if Game.building_def(id).one_when_full():
				sizes = 5 if id in ["chicken_coop", "horse_stable"] else 3
			_eq(Game.max_level(id), sizes, "%s has its %d sizes" % [id, sizes])
	_eq(harvesting.size(), 15, "the fifteen harvesting buildings")
	var objects := Objects3D.new()
	var shared: Array = [ModelKit.glass(), ModelKit.glow_material(), ModelKit.shade_material(), ModelKit.water(),
		ModelKit.yard_material(),
		DecorModel.lamp_glass(Color("#ffe066")),   # (the lamp posts by the largest homes)
		ModelKit.frame_material(),
		ModelKit.pond_water(),
		ModelKit.sprays(),
		DecorMotion.ice(), DecorMotion.ice_foot(), SnowDrifts.lasting()]
	for id: String in harvesting:
		var fp := Game.footprint(id)
		_check(AssetRegistry.has_model(id), "%s is made as a file" % id)
		var tall: Array[float] = []
		for level: int in [1, Game.max_level(id)]:
			var spec := BuildingModel.spec(id, level)
			var path := AssetRegistry.file_of(AssetRegistry.entry(id), {"level": level})
			_check(path.ends_with("_%d.glb" % level) and ResourceLoader.exists(path), "%s size %d has its own glTF file"
				% [id, level])
			var node := AssetRegistry.instance(id, {"level": level, "fill": BuildingDress.FULL})
			var wrong := 0
			var lit := 0
			var top := 0.0
			for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
				if mi.get_active_material(0) != ModelKit.frame_material():   # (not the frame of what is to come)
					top = maxf(top, (Objects3D._local_to(node, mi) * mi.mesh.get_aabb()).end.y)
				for k in mi.mesh.get_surface_count():
					var mat := mi.get_active_material(k)
					var master := mat is ShaderMaterial and (mat as ShaderMaterial).shader == AssetRegistry.MASTER
					# (what moves is the kit's own too: a Sheep Pen's smoke, a Dairy Farm's weathervane)
					var moves := mat is ShaderMaterial and (mat as ShaderMaterial).shader.resource_path in [
						DecorMotion.SPRAY_SHADER, DecorMotion.ORBIT_SHADER]
					wrong += 0 if master or moves or mat in shared else 1
					lit += 1 if mat == ModelKit.glass() else 0
			# (A building at its biggest stands as tall as its star floats: CrownStars draws it over the model's mark.)
			var star := CrownStars.mark_of(node)
			if not star.is_empty():
				top = maxf(top, (star[0] as Node3D).position.y + float(star[1]) * (CrownStars.FLOAT + 1.0))
			tall.append(top)
			_eq(wrong, 0, "%s size %d draws with the master shader and the kit's shared materials only" % [id, level])
			_check(lit > 0 or int(spec.get("windows", 0)) == 0 or float(spec["body"]["w"]) <= 0.0,
				"%s size %d: its windows are the kit's own glass, lit at night" % [id, level])
			_check(AssetRegistry.draws(node) <= AssetRegistry.budget_of(id, "draws"),
				"%s size %d: full, %d draws within %d" % [id, level, AssetRegistry.draws(node),
				AssetRegistry.budget_of(id, "draws")])
			if id in Game.zoo.homes():   # (the owner's own picks: a wood, a lake and nothing piled up)
				node.free()
				continue
			# Its states are parts of the one model: the looks of its ready part.
			for look in range(1, BuildingDress.FILLS):
				var part := node.find_child("%sfill_%d" % [AssetRegistry.STATE, look], true, false) as Node3D
				_check(part != null and part.visible == (look == BuildingDress.FULL), "%s size %d: ready look %d is a part"
					% [id, level, look])
			node.free()
			# A yard is rough ground with nothing loose in it (owner, 15 Dec: no bales); an animal home's biggest has
			# its own ground in a white picket fence, lantern posts, its crown and its gold animal (no tower).
			var kinds: Array = (spec["features"] as Array).map(func(b: Dictionary) -> String: return str(b["type"]))
			var grand := level > 1 and Game.building_def(id).one_when_full()
			var classed := str(spec.get("class", "")) != ""   # (the homes in the new style, owner 15 Dec)
			if kinds.has("duck_lodge"):
				# The Duck Pond (owner, 16 Dec: claude/duck-pond-design): a grass yard in a thin picket fence at every
				# size, no lamps; at its biggest its crown and the golden duck in the water.
				for f: Dictionary in spec["features"]:
					if f["type"] == "yard":
						_check(str(f.get("fence", "")) == "picket" and str(f.get("ground", "")) == "grass",
							"%s size %d: a grass yard in a picket fence" % [id, level])
				_check(not kinds.has("lanterns"), "%s size %d: no lamps" % [id, level])
				_check(not grand or (kinds.has("crown") and not kinds.has("crown_tower")),
					"%s size %d: its crown, and no golden duck fountain (owner, 17 Dec)" % [id, level])
				continue
			if id == "beehive":
				# The second batch of homes (owner, 16 Dec: claude/animal-homes-redo-design): a grass yard in a thin
				# picket fence, a straw hive and painted ones in it (owner, 26 Dec: "C"), at every size.
				for f: Dictionary in spec["features"]:
					if f["type"] == "yard":
						_check(str(f.get("fence", "")) == "picket" and str(f.get("ground", "")) == "grass",
							"%s size %d: a grass yard in a picket fence" % [id, level])
				_check(kinds.has("straw_hive") and kinds.has("painted_hive"), "%s size %d: straw and painted" % [id, level])
				continue
			if grand and classed:
				_check(not kinds.has("crown_tower") and kinds.has("lanterns") and kinds.has("crown")
					and kinds.has("gold_vane"), "%s size %d: its crown, gold animal and lanterns, no tower" % [id, level])
			elif grand:
				_check(kinds.has("crown_tower") and kinds.has("lanterns"), "%s size %d: its crown tower and lanterns"
					% [id, level])
			for f: Dictionary in spec["features"]:
				if f["type"] == "yard" and grand:
					_check(str(f.get("fence", "")) == "picket" and kinds.has("court"),
						"%s size %d: a stone court in a picket fence" % [id, level])
				elif f["type"] == "yard":
					_check(f.get("rough", false), "%s size %d: its yard is rough ground" % [id, level])
					var bales := (spec["features"] as Array).filter(func(b: Dictionary) -> bool:
						return b["type"] == "hay_bales")
					_check(bales.is_empty() if classed else bales.size() == 1 and int(bales[0].get("count", 0)) == 2,
						"%s size %d: %s" % [id, level, "no loose bales in it" if classed else "a couple of hay bales"])
		_check(tall[1] > tall[0] * 1.3, "%s: one storey, then two (%.2f, %.2f tall)" % [id, tall[0], tall[1]])
		_check(AssetRegistry.has_site(id), "%s going up is made as files" % id)
		_check(fp.x > 0, "%s has a footprint" % id)
	# The ready part fills as the collect timer runs, shown in place.
	var dairy := {"uid": 9301, "id": "cow_shed", "row": 0, "col": 0, "level": 2, "built": true, "t": Game.now(),
		"inside": {"cow": 6}}
	var cycle := Game.cycle_of(dairy)
	var key := objects._key(dairy)
	for step: Array in [[0.0, 0], [0.3, 1], [0.6, 2], [1.01, BuildingDress.FULL]]:
		dairy["t"] = Game.now() - int(cycle * float(step[0]))
		_eq(objects.state_of(dairy)["fill"], step[1], "%d%% of the way to ready: ready look %d" % [int(float(step[0])
			* 100.0), step[1]])
		_eq(objects._key(dairy), key, "shown in place, not built again")
	var was_night := AnimalBehaviour.night
	AnimalBehaviour.night = false
	AnimalBehaviour.hour = 8.0
	var node := AssetRegistry.instance("cow_shed", objects.state_of(dairy))
	Objects3D.mark_parts(node)
	var fill := BuildingFill.create(dairy, node)
	node.add_child(fill)
	add_child(node)
	_check(fill._doors.size() == 2 and fill._windows.size() >= 1, "its file names its doors and windows (%d, %d)"
		% [fill._doors.size(), fill._windows.size()])
	_check(fill.residents.size() > 0 and fill.residents.all(func(a: Animal3D) -> bool: return a.visible),
		"by day its cows are out in the yard")
	_check(fill._produce == null, "and the yard piles no produce beside its ready part")
	AnimalBehaviour.night = true
	_eq(objects._key(dairy), key, "night doesn't build it again")
	fill.refresh(dairy)
	_check(fill.residents.all(func(a: Animal3D) -> bool: return a.behaviour._wants_in()),
		"as night falls they all go in, to sleep behind their doors (owner, 15 Dec)")
	_check(fill._peekers == null or fill._peekers.visible, "and whoever is at a window stays there")
	AnimalBehaviour.night = was_night
	node.queue_free()
	objects.free()


## An animal home's biggest size wears its crown: its file marks where its gold weathervane stands (the home's
## own animal: the game hangs the plate there, once), and each has the life the owner picked for it (3 Dec): a
## bell that tolls, feathers, a pennant, birds, smoke, a whirligig, a mobile; the pond's golden duck
## stands in its middle without its jet (owner, 3 Dec), butterflies over its lilies its life now.
func test_696_a_home_at_its_biggest_wears_its_gold_vane_and_its_own_life() -> void:
	var life := {"chicken_coop": "feathers", "horse_stable": "orbit_flutter", "cow_shed": "orbit_tolling",
		"sheep_pen": "smoke", "goat_pen": "orbit_circling", "rabbit_hutch": "orbit_circling",
		"nursery_barn": "spin", "pig_pen": "spin"}
	var homes := 0
	for id: String in Game.item_order:
		var def := Game.building_def(id)
		if def == null or not def.one_when_full():
			continue
		homes += 1
		if not life.has(id):   # (nor the Zoo: its wood and who comes out of it)
			continue   # (the Duck Pond: no fountain with its vane, no butterflies; its pond is its life: owner, 17 Dec)
		var node := AssetRegistry.instance(id, {"level": def.max_level(), "fill": BuildingDress.FULL})
		var marks := node.find_children(GoldVane.MARK + "_*", "Node3D", true, false)
		_eq(marks.size(), 1, "%s: one mark for its vane" % id)
		if marks.size() == 1:
			var mark := marks[0] as Node3D
			_check((def.holds() as Array).has(GoldVane.animal_of(mark)), "%s: its vane is one of its own animals (%s)"
				% [id, GoldVane.animal_of(mark)])
			_check(DecorMotion.is_part(mark), "%s: the mark is a part the game knows" % id)
			GoldVane.hang(node)
			GoldVane.hang(node)
			_eq(mark.get_child_count(), 1, "%s: the vane is hung once" % id)
			var plate := mark.get_child(0) as MeshInstance3D
			_check(plate != null and plate.material_override == GoldVane.material(GoldVane.animal_of(mark)),
				"%s: every vane of an animal shares its material" % id)
		var named := false
		for part in node.find_children("%s_*" % life[id], "Node3D", true, false):
			named = named or DecorMotion.is_part(part)
		_check(named, "%s: its own life is a part named %s" % [id, life[id]])
		var first := AssetRegistry.instance(id, {"level": 1})
		_check(first.find_children(GoldVane.MARK + "_*", "Node3D", true, false).is_empty(),
			"%s: only its biggest has the vane" % id)
		first.free()
		node.free()
	_eq(homes, 12, "the twelve animal homes")
	_check(DecorMotion.ORBITS.has("tolling") and DecorMotion.ORBITS.has("circling")
		and DecorMotion.EFFECTS.has("feathers"),
		"the bell's toll, the circling birds and the feathers are ways the game knows")
	# The Duck Pond grows by its lodge (owner, 16 Dec: one floor, then two; its pond as big as its plot allows at
	# every size).
	var floors: Array[int] = []
	for level in [1, 2, 3]:
		for f: Dictionary in BuildingModel.spec("duck_pond", level)["features"]:
			if f["type"] == "duck_lodge":
				floors.append(int(f.get("storeys", 1)))
	_eq(floors, [1, 2, 2] as Array[int], "the Duck Pond's lodge: one floor, then two")


func test_390_storing_buildings_are_gltf_files_too() -> void:
	# The Barn, the Garage and the Garden Shed keep their sizes and what they do; their looks are glTF files
	# like the other buildings', a file for each look and construction stage, drawn with the master shader and
	# the kit's shared materials, within the building budget. The Garage's shutter is a named part that rolls
	# up. The Barn's look follows the VIP level, not its size (docs/VIP.md): fifteen looks, a badge with the
	# level's number that glimmers and turns while VIP is active and is still and grey when it has lapsed, and a
	# file for the starter Barn standing broken.
	var shared: Array = [ModelKit.glass(), ModelKit.glow_material(), ModelKit.shade_material(), ModelKit.water(),
		ModelKit.yard_material(),
		ModelKit.frame_material(),
		ModelKit.shine_material(),
		ModelKit.sprays()]
	var storing: Array[String] = []
	for id: String in Game.item_order:
		if Game.building_type(id) == "storing":
			storing.append(id)
	_eq(storing.size(), 3, "the three storing buildings")
	_eq(Game.building_def("barn").capacities(), [30, 60, 100, 160, 250] as Array[int], "the Barn keeps its five sizes")
	_eq(Game.look_levels("barn"), Game.vip.max_level(), "and has a look for each VIP level")
	_eq(Game.look_levels("garage"), 1, "a building's looks are its sizes otherwise")
	for id: String in storing:
		_check(AssetRegistry.has_model(id) and AssetRegistry.has_site(id), "%s and its building site are files" % id)
		var seen := {}
		for level in range(1, Game.look_levels(id) + 1):
			var path := AssetRegistry.file_of(AssetRegistry.entry(id), {"level": level})
			_check(path.ends_with("_%d.glb" % level) and ResourceLoader.exists(path), "%s look %d has its own glTF file"
				% [id, level])
			var node := AssetRegistry.instance(id, {"level": level, "vip": true})
			var wrong := 0
			for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
				if String(mi.get_parent().name).begins_with("sparkle"):
					continue   # (the glints the game started under their named part: an effect's own mesh)
				for k in mi.mesh.get_surface_count():
					var mat := mi.get_active_material(k)
					var master := mat is ShaderMaterial and (mat as ShaderMaterial).shader == AssetRegistry.MASTER
					wrong += 0 if master or mat in shared or _flower(mat) else 1
			_eq(wrong, 0, "%s look %d draws with the master shader and the kit's shared materials only" % [id, level])
			_check(AssetRegistry.draws(node) <= AssetRegistry.budget_of(id, "draws"), "%s look %d: %d draws within %d"
				% [id, level, AssetRegistry.draws(node), AssetRegistry.budget_of(id, "draws")])
			var built: Node3D = load(EXPORTER).building(id, level)
			AssetRegistry.apply_state(built, {"level": level, "vip": true})
			_eq(_solid(node), _solid(built), "%s look %d: the file is what the builder makes"
				% [id, level])
			seen[JSON.stringify(BuildingModel.spec(id, level))] = true
			built.free()
			node.free()
		_eq(seen.size(), Game.look_levels(id), "%s: each look is its own" % id)
	var garage := AssetRegistry.instance("garage", {"level": 1})
	Objects3D.mark_parts(garage)
	var shutters := garage.get_children().filter(func(n: Node) -> bool: return n.has_meta(BuildingModel.SLIDE))
	_check(shutters.size() == 1 and float(shutters[0].get_meta(BuildingModel.SLIDE)) > 0.3
		and float(shutters[0].get_meta(BuildingModel.DOOR)) == 0.0, "the Garage's shutter is a part that rolls up")
	garage.free()
	# The Barn shows the VIP level and whether VIP is active, in place.
	var objects := Objects3D.new()
	var points := Game.vip.points
	var until := Game.vip.until
	var barn := {"uid": 9401, "id": "barn", "row": 0, "col": 0, "level": 2, "built": true, "t": Game.now()}
	Game.vip.points = 0
	Game.vip.until = 0
	_eq(Game.look_level(barn), 1, "before the first VIP level the Barn wears its first look")
	_check(not objects.state_of(barn).has("vip"), "with no badge")
	Game.vip.points = 1000   # VIP 5
	Game.vip.until = Game.now() + 1000
	_eq(Game.look_level(barn), 5, "at VIP 5 it wears its fifth look, whatever its size")
	_eq(objects.state_of(barn)["level"], 5, "that look's file is the one shown")
	_eq(objects.state_of(barn)["vip"], true, "its badge is the active one")
	var key := objects._key(barn)
	var node := AssetRegistry.instance("barn", objects.state_of(barn))
	var on := node.find_child(AssetRegistry.STATE + "vip_true", true, false) as Node3D
	var off := node.find_child(AssetRegistry.STATE + "vip_false", true, false) as Node3D
	_check(on != null and off != null and on.visible and not off.visible, "gold while VIP is active")
	var turning := on.get_children().filter(func(n: Node) -> bool:
		return String(n.name).begins_with(DecorMotion.SPIN) and n.get_children().any(
			func(c: Node) -> bool: return c is Spinner))
	_eq(turning.size(), 1, "and turning slowly on its foot: a named part the game turns")
	var glimmers := 0
	for c in (turning[0].get_children() if turning.size() == 1 else []):
		var mi := c as MeshInstance3D
		for k in (mi.mesh.get_surface_count() if mi != null else 0):
			glimmers += 1 if mi.get_active_material(k) == ModelKit.shine_material() else 0
	_eq(glimmers, 1, "its metal glimmers: one draw with the kit's shine")
	var glints := on.get_children().filter(func(n: Node) -> bool:
		return String(n.name).begins_with("sparkle") and n.get_child_count() == 1)
	_eq(glints.size(), 1, "and glints twinkle round it: a named effect, one draw")
	Game.vip.until = Game.now() - 1
	_eq(objects.state_of(barn)["vip"], false, "lapsed: the grey one")
	_eq(objects._key(barn), key, "shown in place, not built again")
	AssetRegistry.apply_state(node, objects.state_of(barn))
	_check(on != null and off != null and off.visible and not on.visible, "grey metal, and still")
	_check(off == null or off.find_children("*", "Spinner", true, false).is_empty(), "nothing turns it")
	var dull := 0
	for mi: MeshInstance3D in (off.find_children("*", "MeshInstance3D", true, false) if off != null else []):
		for k in mi.mesh.get_surface_count():
			dull += 1 if mi.get_active_material(k) == ModelKit.shine_material() else 0
	_eq(dull, 0, "and nothing glimmers")
	Game.vip.points = 1600   # VIP 6
	_check(objects._key(barn) != key, "a new VIP level is a new look")
	node.free()
	barn["broken"] = true
	_check(not objects.state_of(barn).has("vip"), "the starter Barn standing broken wears no badge")
	var broken_path := AssetRegistry.file_of(AssetRegistry.entry("barn"), objects.state_of(barn))
	_check(broken_path.ends_with("barn_broken.glb") and ResourceLoader.exists(broken_path),
		"and has a file of its own for that")
	Game.vip.points = points
	Game.vip.until = until
	objects.free()


func test_391_a_grander_barn_keeps_more_company_in_its_yard() -> void:
	# The Barn is the farm's centre: a 4 by 4 plot, larger than any other building's. Its yard keeps company
	# for show (data/building_models.json `fill.company`), more with every five VIP levels: two trees from the
	# start, a cow and a pig from VIP 6, a tractor from VIP 11. A broken Barn has none.
	_eq(Game.footprint("barn"), Vector2i(4, 4), "the Barn stands on a 4 by 4 plot")
	for id: String in Game.item_order:
		if Game.is_building_item(id) and id != "barn" and not id in Game.zoo.homes() \
				and Game.merges.merge_of(id).is_empty():   # (a wood, a lake; homes merged into one)
			_check(Game.footprint(id).x * Game.footprint(id).y < 16, "%s is smaller than the Barn" % id)
	Game.saving_enabled = false
	Game.reset_game()
	var barn := {"uid": 9402, "id": "barn", "row": 0, "col": 0, "level": 1, "built": true, "t": Game.now()}
	var node := AssetRegistry.instance("barn", {"level": 1})
	Objects3D.mark_parts(node)
	var fill := BuildingFill.create(barn, node)
	node.add_child(fill)
	add_child(node)
	var seen: Array = []
	var points: Array = Balance.a("vip.level_points")
	for vip in [0, 1, 5, 6, 10, 11, 15]:
		Game.vip.points = 0 if vip == 0 else int(points[vip - 1])
		fill.refresh(barn)
		seen.append([fill.residents.size(), fill._props.get_child_count()])
	_eq(seen, [[0, 2], [0, 2], [0, 2], [2, 2], [2, 2], [2, 3], [2, 3]],
		"two trees, then a cow and a pig, then a tractor: [animals, trees and vehicles] at VIP 0, 1, 5, 6, 10, 11, 15")
	barn["level"] = Game.max_level("barn")
	fill.refresh(barn)
	_eq([fill.residents.size(), fill._props.get_child_count()], [2, 3], "its storage size changes none of it")
	var fp := Game.footprint("barn")
	var spots: Array[Vector2] = [BuildingSpec.yard_spot(fill._spec["fill"], fp.x, fp.y)]
	for one: Dictionary in fill._spec["fill"]["company"]:
		_check(one.has("at"), "each of its company has a spot of its own (%s)" % one["id"])
		spots.append(BuildingSpec.yard_spot(one, fp.x, fp.y))
	var room := SpaceFit.tile_room(fp)
	var built := BuildingSpec.taken(fill._spec, fp)
	for k in spots.size():
		_check(room.has_point(spots[k]), "its company stands inside its plot")
		_check(not built.any(func(rect: Rect2) -> bool: return rect.has_point(spots[k])),
			"clear of the Barn and its silos (spot %d)" % k)
		for other in range(k + 1, spots.size()):
			_check(spots[k].distance_to(spots[other]) > 0.6, "and of each other (spots %d and %d)" % [k, other])
	for a: Animal3D in fill.residents:
		_check(spots.any(func(spot: Vector2) -> bool:
			return spot.distance_to(Vector2(a.position.x, a.position.z)) <= BuildingFill.WANDER * 2.0),
			"an animal of its company keeps to its spot")
	barn["broken"] = true
	fill.refresh(barn)
	_check(fill.residents.is_empty() and fill._props.get_child_count() == 0, "a broken Barn keeps no company")
	node.queue_free()


func test_392_a_building_that_can_still_grow_shows_what_it_lacks_as_a_frame() -> void:
	var part := AssetRegistry.STATE + BuildingModel.PLAN + "_true"   # not-ui (a part's name)
	for id: String in ["bakery", "chicken_coop", "winery"]:
		var last := Game.look_levels(id)
		for level in [1, last]:
			var model := AssetRegistry.instance(id, {"level": level, "working": false, "fill": 0})
			var frame := model.get_node_or_null(part) as Node3D
			if level == last:
				_check(frame == null, "%s at its last look has nothing left to show" % id)
				model.free()
				continue
			_check(frame != null and not frame.visible, "%s look %d has the frame, hidden until it is asked for" % [id, level])
			var meshes := frame.find_children("*", "MeshInstance3D", true, false)
			var draws := 0
			var shapes := 0
			for mi: MeshInstance3D in meshes:
				draws += mi.mesh.get_surface_count()
				shapes += mi.mesh.get_faces().size()
				_check(mi.get_active_material(0) == ModelKit.frame_material(), "%s: drawn with the kit's frame material" % id)
				_eq(mi.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s: a frame casts no shadow" % id)
			_eq(draws, 1, "%s look %d: its whole frame is one draw" % [id, level])
			var next := AssetRegistry.instance(id, {"level": level + 1, "working": false, "fill": 0})
			var whole := 0
			for mi: MeshInstance3D in next.find_children("*", "MeshInstance3D", true, false):
				if mi.is_visible_in_tree() or not mi.is_inside_tree():
					whole += mi.mesh.get_faces().size()
			_check(shapes > 0 and shapes < whole, "%s look %d frames only what the next adds (%d of %d)" % [id, level,
				shapes, whole])
			AssetRegistry.apply_state(model, {"level": level, "working": false, "fill": 0, BuildingModel.PLAN: true})
			_check(frame.visible, "%s: and it shows when the building stands on the farm" % id)
			model.free()
			next.free()
	# The Barn's looks are its VIP level, not something built: its description turns the frame off.
	var barn := BuildingModel.build(Game.item_data("barn"), Game.footprint("barn"), 1, false)
	_check(barn.get_node_or_null(part) == null, "the Barn shows no frame")
	barn.free()
	Game.saving_enabled = false
	Game.reset_game()
	var objects := Objects3D.new()
	add_child(objects)
	var coop := {"uid": 9501, "id": "chicken_coop", "row": 1, "col": 1, "t": Game.now(), "level": 1, "inside": {}}
	_check(not objects.state_of(coop)[BuildingModel.PLAN], "a building on the farm shows no frame by itself")
	Game.show_plan(9501)   # (its upgrade open: owner 16 Dec, the frame only then; test 841 opens the real card)
	_check(objects.state_of(coop)[BuildingModel.PLAN], "while its upgrade is open, it is asked to show its frame")
	coop["broken"] = true
	_check(not objects.state_of(coop)[BuildingModel.PLAN], "not a broken one")
	Game.show_plan(-1)
	objects.queue_free()


func test_453_files_load_side_by_side_on_worker_threads() -> void:
	AssetRegistry.forget()
	var threaded := AssetRegistry.threaded
	AssetRegistry.threaded = true   # (as on a phone; off without a screen, see AssetRegistry.threaded)
	var paths: Array[String] = []
	for id in ["cow", "chicken", "apple_tree"]:
		paths.append(AssetRegistry.file_of(AssetRegistry.entry(id), {}))
	AssetRegistry.preload_files(paths)
	for p in paths:   # (as many at once as leave workers free: test 989; the others have asked)
		_check(AssetRegistry._asked.has(p) or ResourceLoader.load_threaded_get_status(p)
			!= ResourceLoader.THREAD_LOAD_INVALID_RESOURCE, "%s is being loaded on the loader's threads" % p)
	AssetRegistry.preload_files(paths)   # (asked again: nothing new)
	for id in ["cow", "chicken", "apple_tree"]:
		var node := AssetRegistry.instance(id)
		_check(node != null, "%s is drawn from its file once it has loaded" % id)
		if node != null:
			node.free()
	AssetRegistry.preload_files(["", "res://art/models/none_such.glb"])   # (missing: skipped, nothing said)
	AssetRegistry.threaded = threaded
	AssetRegistry.forget()


## Files never take every worker thread (30 Dec: a game started for the first time after an install stood still for
## good: each file being read waited for the renderer, and the renderer for shaders the same workers make).
func test_989_files_leave_workers_for_the_shaders() -> void:
	AssetRegistry.forget()
	var threaded := AssetRegistry.threaded
	AssetRegistry.threaded = true
	var paths: Array[String] = []
	for id in ["cow", "chicken", "apple_tree", "pig", "sheep", "goat", "horse", "duck", "cherry_tree", "lemon_tree"]:
		paths.append(AssetRegistry.file_of(AssetRegistry.entry(id), {}))
	AssetRegistry.preload_files(paths)
	var most := maxi(OS.get_processor_count() - AssetRegistry.LEAVES_FREE, 1)
	_check(AssetRegistry._loading.size() <= most, "%d files at once, of %d workers" % [AssetRegistry._loading.size(),
		OS.get_processor_count()])
	_eq(AssetRegistry._loading.size() + AssetRegistry._asked.size(), paths.size(), "the rest wait their turn")
	var over := 0
	for k in 2000:
		AssetRegistry.load_on()
		var now := 0
		for p: String in AssetRegistry._loading:
			now += int(ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS)
		over = maxi(over, now)
		if AssetRegistry._asked.is_empty():
			break
		OS.delay_msec(2)
	_check(AssetRegistry._asked.is_empty(), "each has its turn")
	_check(over <= most, "and never more at once (%d)" % over)
	AssetRegistry.threaded = threaded
	AssetRegistry.forget()


func test_523_a_window_head_keeps_the_same_triangles_as_cut_one_by_one() -> void:
	var model := AssetRegistry.instance("cow")
	var mi := Animal3D._first_mesh(model)
	var arrays := mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var all := AnimalBones.box_of(mi)
	var front := all.end.x - all.size.x * BuildingFill.HEAD_SHARE
	var above := all.position.y + all.size.y * BuildingFill.HEAD_ABOVE
	var one_by_one := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		var inside := true
		for j in 3:
			var p := v[idx[t + j]]
			inside = inside and p.x > front and p.y > above
		if inside:
			one_by_one.append_array([idx[t], idx[t + 1], idx[t + 2]])
	var kept := BuildingFill.head_triangles(v, idx, front, above)
	_check(not kept.is_empty() and kept.size() < idx.size(), "the cow's head is some of its triangles, not none or all")
	_eq(kept, one_by_one, "the same triangles in the same order as judging each corner of each triangle")
	model.free()


func test_609_a_thing_bought_waits_for_its_file_without_stopping_the_game() -> void:
	# Owner, 20 Nov: "whenever I place a limited animal on the farm the game lags" (its file read there and then),
	# and no stand-in on the farm instead. A thing to carry has its file read on a worker thread first:
	# file_ready asks for it and costs no wait; it says so once it is read; then it is built from it.
	AssetRegistry.forget()
	var threaded := AssetRegistry.threaded
	AssetRegistry.threaded = true
	var t0 := Time.get_ticks_usec()
	var ready := AssetRegistry.file_ready("galaxy_cow")
	_check(Time.get_ticks_usec() - t0 < 100000, "asking costs no wait")
	for k in 5000:
		if ready:
			break
		OS.delay_msec(2)
		ready = AssetRegistry.file_ready("galaxy_cow")
	_check(ready, "then it is read")
	var node := AssetRegistry.instance("galaxy_cow")
	_check(node != null, "and built from its file")
	if node != null:
		node.free()
	_check(AssetRegistry.file_ready("pretend_no_such_item"), "a thing with no file of its own never waits")
	AssetRegistry.threaded = threaded
	AssetRegistry.forget()


func test_679_every_item_has_its_picture() -> void:
	var missing: Array[String] = []
	for id: String in Game.item_order:
		if BuildingSpec.awaits(id):
			continue
		var needs := ItemIcons.photo_file(id) if ItemIcons.photographed(id) else ItemIcons.DRAWN % id
		if not FileAccess.file_exists(needs):
			missing.append(id)
	_eq(missing.size(), 0, "every item has its picture (tools/make_photos.tscn, or tools/make_item_icons.py), missing: %s"
		% ", ".join(missing.slice(0, 5)))
	ItemIcons._textures.erase("cow")
	var tex := ItemIcons.of("cow") as ImageTexture
	_check(not ItemIcons.is_made("cow"), "a picture made ahead is blank until its turn")
	ItemIcons.draw_some()
	_check(ItemIcons.is_made("cow"), "..then there, inside a frame's budget")
	_eq(tex.get_width(), ItemIcons.side(), "..at the screen's own picture size")
	var img := Image.new()
	_eq(img.load_svg_from_string(FileAccess.get_file_as_string(ItemIcons.DRAWN % "cow"), 1.0), OK, "its file reads")
	var mid := int(ItemIcons.DRAWN_UNIT * 0.5)
	_check(img.get_pixel(mid, mid).a > 0.5, "..as the cow itself, not a blank")
	var face := ItemIcons.image_of("cow")
	_check(face.get_pixel(face.get_width() / 2, face.get_width() / 2).a > 0.9 and face.get_pixel(0, 0).a < 0.1,
		"the cow herself, close, with round corners")
	_eq(ItemIcons._ahead("cow_shed" + ItemIcons.SIZED + "3"), ItemIcons.photo_file("cow_shed" + ItemIcons.SIZED + "3"),
		"a building at any size shows that size")
	# A large place has the whole photo; a seed's small picture stays its drawing, its card shows the ripe field.
	var whole := ItemIcons.photo("cow")
	_check(whole != tex, "a card's top has the whole photo")
	ItemIcons.draw_some()
	_eq(whole.get_width(), ItemIcons.PHOTO_SIDE, "..as it was taken")
	_check(ItemIcons._ahead("wheat").ends_with(".svg") and ItemIcons._ahead(ItemIcons.PHOTO + "wheat").ends_with(".photo"),
		"wheat is drawn small, photographed large")
	_eq(ItemIcons.photo("brick"), ItemIcons.of("brick"), "what is never photographed shows its drawing")


## The owner's pick (30 Dec 2026, "can't we create 2d icons from the 3d trees, animals"): the farm's things are pictured
## from their own models, so a picture is out of date once its model has changed.
func test_1028_the_photos_are_of_the_things_as_they_are() -> void:
	var maker := PHOTO_MAKER
	var made: Dictionary = maker.call(&"made")
	var old: Array[String] = []
	for id: String in maker.call(&"wanted"):
		if str((made.get(id, [""]) as Array)[0]) != str(maker.call(&"made_from", id)):
			old.append(id)
	_eq(old.size(), 0, "run tools/make_photos.tscn (its head says how): out of date: %s" % ", ".join(old.slice(0, 8)))
	for id: String in made:
		_check(FileAccess.file_exists(ItemIcons.photo_file(id)), "%s's is there" % id)
	for preset: String in ["art/painted/*, art/icons/photos/*"]:
		_eq(FileAccess.get_file_as_string("res://export_presets.cfg").count(preset),
			FileAccess.get_file_as_string("res://export_presets.cfg").count("include_filter="), "every build takes them along")


## A thing photographed on the phone (a bred animal, in its own coat) stands on the same corner of a farm, where its
## plain kind stands in its own photo, so their cards are alike.
func test_1029_a_thing_photographed_here_stands_where_its_kind_does() -> void:
	var part := ItemIcons.where("sheep@dots@mint")
	_eq(part, ItemIcons.where("sheep"), "where its kind stands")
	var cut := Image.create(100, 100, false, Image.FORMAT_RGBA8)
	cut.fill_rect(Rect2i(20, 30, 60, 50), Color.MAGENTA)
	_eq(ItemIcons.empty_for("sheep@dots@mint"), ItemIcons.EMPTY + "sheep_pen", "before the Sheep Pen, as its kind does")
	var laid := IconFrame.laid(cut, part, ItemIcons.empty_for("sheep@dots@mint"))
	var mid := Vector2i(((Vector2(float(part[0]), float(part[1])) + Vector2.ONE * float(part[2]) * 0.5)
		* ItemIcons.PHOTO_SIDE).round())
	_eq(laid.get_width(), ItemIcons.PHOTO_SIDE, "as large as the others")
	_check(laid.get_pixelv(mid).is_equal_approx(Color.MAGENTA), "it stands there")
	var grass := laid.get_pixel(5, ItemIcons.PHOTO_SIDE - 5)
	_check(grass.g > grass.r, "on the grass")
	var close := ItemIcons._close(laid, ItemIcons.where("sheep@dots@mint"))
	_check(close.get_width() == ItemIcons.side() and close.get_pixel(ItemIcons.side() / 2, ItemIcons.side() / 2).r > 0.9,
		"and its small picture is of it")


## A crafted good has two pictures (owner, 2 Jan 2027, pick A and B): on its farm table for a large card, and the same
## good with nothing behind it for the small places; each as large as the others of its card, none the whole photo.
func test_1100_a_good_stands_on_its_table_on_a_card_and_alone_in_small_places() -> void:
	var goods := 0
	for home: String in ["bakery", "spa", "winery"]:
		for r: RecipeDef in Game.catalog.recipes_of(home):
			goods += 1
			_check(FileAccess.file_exists(ItemIcons.photo_file(r.id)), "%s on its table" % r.id)
			_check(FileAccess.file_exists(ItemIcons.ALONE % r.id), "%s alone" % r.id)
	_check(goods > 30, "the goods of the crafting buildings")
	var table := ItemIcons.card("rose_water")
	var alone := ItemIcons.of("rose_water")
	_check(ItemIcons.card("cow") == ItemIcons.of("cow"), "anything else: its one small picture")
	for k in 200:
		if ItemIcons.is_made("rose_water") and ItemIcons.is_made(ItemIcons.CARD + "rose_water"):
			break
		ItemIcons.draw_some()
	_eq(table.get_size(), alone.get_size(), "a card's is no larger than any small picture")
	var mid := ItemIcons.side() / 2
	var laid := ItemIcons.image_of(ItemIcons.CARD + "rose_water")
	var bare := ItemIcons.image_of("rose_water")
	_check(laid.get_pixel(mid, 6).a == 1.0 and laid.get_pixel(0, 0).a == 0.0, "the garden behind it, corners round")
	_eq(bare.get_pixel(mid, 2).a, 0.0, "nothing behind it in a small place")
	_check(bare.get_used_rect().get_area() > 0.25 * mid * mid, "and it is there")


## Every size of a building is a photo of its own, and the slider goes through them, no further than the ends.
func test_1030_a_building_s_sizes_slide_by() -> void:
	var slider := PhotoSlider.new()
	slider.size = Vector2(300, 300)
	add_child(slider)
	var most := Game.max_level("chicken_coop")
	slider.show_thing("chicken_coop", 2, most)
	var seen: Array[int] = []
	slider.turned.connect(func(level: int) -> void: seen.append(level))
	for k in most + 1:
		slider.turn(1)
		await get_tree().create_timer(PhotoSlider.TIME + 0.1).timeout
	_eq(slider.level, most, "it stops at the biggest")
	_eq(seen, range(3, most + 1), "one size at a time")
	_check((slider.find_child("After", true, false) as Button).disabled, "nothing after it")
	slider.show_thing("cow")
	_check(not (slider.find_child("After", true, false) as Button).visible, "a thing with one look has no arrows")
	slider.queue_free()
	# A card's top shows about half of a photo's height: all of a llama from its ears to its feet, or as good as.
	var llama := PhotoView.of("llama")
	var hen := PhotoView.of("chicken")
	_check(llama.part_top(0.55) > hen.part_top(0.55), "the llama's card looks a little lower, or its feet are cut")
	_check(llama.part_top(0.55) <= float(ItemIcons.where("llama")[1]) + 0.1, "..but not past its head")
	llama.free()
	hen.free()


func test_684_every_collection_thing_has_its_drawn_picture() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/collections.json"))
	var missing: Array[String] = []
	for set_def: Dictionary in data["collections"]:
		for item: Dictionary in set_def["items"]:
			if not FileAccess.file_exists(ThingIcon.drawn_path(item["look"])):
				missing.append(str(item["id"]))
	_eq(missing.size(), 0, "every collection item has a drawn picture (tools/make_item_icons.py), missing: %s"
		% ", ".join(missing.slice(0, 5)))
	var pail := ThingIcon.of(data["collections"][0]["items"][0]["look"], 64.0)
	_check(UiSvg.file(pail._file, 64.0) != null, "a look's file draws")
	_eq(ThingIcon.drawn_path(["jar"]), "", "a look too short to name a file has none (the drawn shape stands in)")
	pail.free()


## Owner, 5 Dec (touches of life): in a yard, each young one has a grown one of its family as its mother; a ready
## yard's animals are ready (they call now and then); a fed one's animals eat.
func test_767_a_yard_s_young_keep_to_their_mothers_and_a_fed_yard_eats() -> void:
	var objects := Objects3D.new()
	var was_night := AnimalBehaviour.night
	AnimalBehaviour.night = false
	var pen := {"uid": 9401, "id": "sheep_pen", "row": 0, "col": 0, "level": 1, "built": true, "t": Game.now(),
		"inside": {"sheep": 2, "lamb": 2}}
	var node := AssetRegistry.instance("sheep_pen", objects.state_of(pen))
	Objects3D.mark_parts(node)
	var fill := BuildingFill.create(pen, node)
	node.add_child(fill)
	add_child(node)
	var young := fill.residents.filter(func(a: Animal3D) -> bool: return a.rig.young)
	_check(not young.is_empty(), "the pen's lambs are out in the yard (%d)" % young.size())
	for a: Animal3D in young:
		var mum := a.behaviour.mother
		_check(mum != null and not mum.rig.young and mum.rig.family == a.rig.family, "each has a ewe for its mother")
	_check(fill.residents.all(func(a: Animal3D) -> bool: return not a.behaviour.ready), "not ready: none calls")
	pen["t"] = Game.now() - Game.cycle_of(pen) - 1
	fill.refresh(pen)
	_check(fill.residents.all(func(a: Animal3D) -> bool: return a.behaviour.ready), "ready: every one may call")
	fill.fed()
	_check(fill.residents.all(func(a: Animal3D) -> bool: return a.behaviour.state == AnimalBehaviour.State.GRAZE),
		"fed: they all eat")
	AnimalBehaviour.night = was_night
	node.queue_free()
	objects.free()


## Every folder the export ships whole (its include_filter), walked for names Android's packaging would change.
func _shipped_gz(dir: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gz"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_shipped_gz(dir.path_join(d), out)


func test_780_no_shipped_file_ends_in_gz_android_would_rename_it() -> void:
	# Android's Gradle packaging (the Play build) strips a ".gz" ending and unzips the file, so the game finds
	# nothing under the name it asks for: every painted crop and flower was missing from the Play build (6 Dec).
	var found: Array[String] = []
	for dir: String in ["res://art", "res://data", "res://fonts", "res://locale"]:
		_shipped_gz(dir, found)
	_eq(found, [] as Array[String], "no shipped file ends in .gz")
	_check(FileAccess.file_exists(PaintedCrops.ART % "strawberries_ripe"), "the painted crops are where the game asks")
	_check(PaintedCrops.paint_at(PaintedCrops.ART % "strawberries_ripe") != null, "and they still paint")


func test_897_goods_on_the_shelves_are_known_kinds_and_light() -> void:
	# Fewer goods and larger, each its own shape (owner, 23 Dec: eggs and bread "very small and poorly drawn").
	var models: Dictionary = BuildingSpec._data["buildings"]
	for id: String in models:
		for kind: String in _goods_in(models[id]):
			_check(GoodsKit.SIZE.has(kind), "%s sells %s, which GoodsKit draws" % [id, kind])
	for kind: String in GoodsKit.SIZE:
		var root := Node3D.new()
		GoodsKit.put(root, Vector3.ZERO, kind, 0, Vector2(0.2, 0.2))
		var triangles := 0
		var box := AABB()
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):   # not-ui (a class)
			for k in mi.mesh.get_surface_count():
				var arrays := mi.mesh.surface_get_arrays(k)
				var at: Variant = arrays[Mesh.ARRAY_INDEX]
				triangles += ((at as PackedInt32Array).size() if at != null else
					(arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
			box = box.merge(ModelKit.relative(root, mi) * mi.mesh.get_aabb())
		_check(triangles <= GOOD_TRIANGLES, "%s is light (%d triangles)" % [kind, triangles])
		_check(box.size.y <= 0.22 and box.position.y > -0.02, "%s keeps to the room on its shelf (%s)" % [kind, box])
		root.free()


## Every kind of goods a building's record names, at any size.
func _goods_in(record: Variant) -> Array[String]:
	var out: Array[String] = []
	if record is Dictionary:
		for key: String in record:
			if key == "goods" and record[key] is String:
				out.append(record[key])
			else:
				out.append_array(_goods_in(record[key]))
	elif record is Array:
		for part: Variant in record:
			out.append_array(_goods_in(part))
	return out


func test_898_a_buildings_leaves_come_back_from_its_file() -> void:
	# (the first Bakery with plants stood on the farm with bare balls for bushes: its file could not carry leaves)
	var plain := StandardMaterial3D.new()
	plain.resource_name = ModelKit.file_name_of(ModelKit.sprays())
	_check(ModelKit.live(plain) == ModelKit.sprays(), "leaves by the name a file gives them are the kit's own")
	for level in range(1, 5):
		var model := AssetRegistry.instance("bakery", {"level": level})
		_check(model != null, "the Bakery at %d has its file" % level)
		if model == null:
			continue
		var leafy := false
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):   # not-ui (a class)
			for k in mi.mesh.get_surface_count():
				leafy = leafy or mi.get_active_material(k) == ModelKit.sprays()
		_check(leafy, "the Bakery at %d has its plants" % level)
		model.free()


## Owner, 30 Dec: "make buildings even lighter while keeping the looks": a file has the faces the camera sees, and one
## plain shape that casts its shadow.
func test_1010_a_building_file_has_what_is_seen_and_a_shape_for_its_shadow() -> void:
	for id: String in ["cow_shed", "bakery", "barn"]:
		var file := AssetRegistry.instance(id, {"level": 1})
		var whole := ModelKit.bake(BuildingModel.build(Game.item_data(id), Game.footprint(id), 1, false))
		var shades := 0
		for c in file.get_children():
			if ModelKit.is_shade(c):
				shades += 1
				_eq((c as MeshInstance3D).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,
					"%s: its shade is seen in the shadow alone" % id)
			elif String(c.name).begins_with(ModelKit.BODY):
				_eq((c as MeshInstance3D).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
					"%s: its body casts no second one" % id)
		_eq(shades, 1, "%s has one shape for its shadow" % id)
		_check(AssetRegistry.triangles(file) < AssetRegistry.triangles(whole) * 0.95, "%s: fewer triangles (%d, whole %d)"
			% [id, AssetRegistry.triangles(file), AssetRegistry.triangles(whole)])
		ModelKit.no_shadows(file)
		_check(not (file.get_node(ModelKit.SHADE) as Node3D).visible, "%s: with no shadow to cast it is not drawn" % id)
		file.free()
		whole.free()


## The triangles of building `node` that its file holds: not those of an effect the game starts under a named part, at
## any depth.
static func _solid(node: Node) -> int:
	var n := AssetRegistry.triangles(node)
	if (node is Node3D and not (node as Node3D).visible) or n == 0:
		return 0
	for part in node.find_children("*", "Node3D", true, false):
		if DecorMotion.is_part(part) and _shown_in(part, node):
			for c in part.get_children():
				n -= AssetRegistry.triangles(c)
	return n


static func _shown_in(part: Node, root: Node) -> bool:
	var up := part
	while up != root:
		if up is Node3D and not (up as Node3D).visible:
			return false
		up = up.get_parent()
		if DecorMotion.is_part(up):
			return false   # (counted with the one it is under)
	return true


## A builder changed and its files not made again passed unseen: the Rabbit Hutch lost a railing in its builder, and
## only the next export would have shown it (the review of 1 Jan).
func test_1068_every_buildings_file_is_what_its_builder_makes() -> void:
	for id: String in Game.item_order:
		if not ExportBuildings.exported(id) or BuildingSpec.spec(id).get("thinned", false):
			continue
		var level := Game.look_levels(id)
		var made := ExportBuildings.building(id, level)
		var file := (load("%s%s_%d.glb" % [ExportBuildings.BUILDINGS, id, level]) as PackedScene).instantiate() as Node3D
		var a := _weight_of(made)
		var b := _weight_of(file)
		_check(absf(a.w - b.w) < 0.001 * maxf(a.w, 1.0)
			and Vector3(a.x, a.y, a.z).distance_to(Vector3(b.x, b.y, b.z)) < 0.0003,
			"%s size %d: run tools/export_buildings.tscn (%s, the file %s)" % [id, level, a, b])
		made.free()
		file.free()


## The middle of a model's faces by their size, and their size in all (w): a part lost, moved or doubled changes it.
## What stands in its yard is left out (bought lamps stand there only where the packs are).
func _weight_of(model: Node3D) -> Vector4:
	var mid := Vector3.ZERO
	var all := 0.0
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if ModelKit.is_shade(mi) or String(model.get_path_to(mi)).begins_with(FarmParts.YARD):
			continue
		var at := Objects3D._local_to(model, mi)
		for k in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(k)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null \
				else range(points.size())
			for t in range(0, index.size(), 3):
				var p := at * points[index[t]]
				var q := at * points[index[t + 1]]
				var r := at * points[index[t + 2]]
				var big := (q - p).cross(r - p).length() / 2.0
				mid += (p + q + r) / 3.0 * big
				all += big
	return Vector4(mid.x / maxf(all, 0.001), mid.y / maxf(all, 0.001), mid.z / maxf(all, 0.001), all)


func test_1069_only_the_farms_blossom_keeps_to_one_pink() -> void:
	var pink := Color("#ff94b6")
	var usual := TreeModel.tones(pink, 0.0, 0.34)
	var close := TreeModel.tones(pink, 0.0, 0.34, 0.2)
	for k in usual.size():
		_check(absf(angle_difference(usual[k].h * TAU, (pink.h + TreeModel.TONE_HUE[k]) * TAU)) < 0.02,
			"a pastel tree's tones drift as every tree's do")
		_check(absf(angle_difference(close[k].h * TAU, pink.h * TAU)) <= absf(TreeModel.TONE_HUE[k]) * TAU * 0.2 + 0.02,
			"the blossom's hardly")
	for id: String in Game.items:
		_check(not Game.items[id].has("hue_drift"), "%s is no wood's" % id)
