extends TestSuite
## Decorations as the owner asked on 12 and 13 Dec (branch decor-rebuild, review of #140): their colours held off
## white (DecorPaint.held), their boxes' edges cut where it shows (ModelKit.styled), the lawn's own grass (Tufts),
## the farm's painted flowers turned to the eye in one draw a picture and kept by name (PaintedBloom.add), and a
## fence one colour wherever it stands (FarmParts.paint_of).

func test_805_a_decorations_colours_are_held_off_white_and_a_pastel_keeps_its_hue() -> void:
	_eq(DecorPaint.held(Color.WHITE), DecorPaint.CREAM, "white is painted cream")
	_eq(DecorPaint.held(Color("#f4efe4")), DecorPaint.CREAM, "and so is an off-white")
	var grey := DecorPaint.held(Color("#c8c8c8"))
	_check(grey.v <= DecorPaint.GREY_MOST + 0.001 and grey.s < DecorPaint.NEAR_WHITE, "a light grey stays a grey, darker")
	var pink := Color("#f4b6c8")
	var held := DecorPaint.held(pink)
	_check(absf(held.h - pink.h) < 0.01 and absf(held.s - pink.s) < 0.01, "a pastel keeps its hue and strength")
	_check(held.v <= DecorPaint.HELD_MOST + 0.001, "only its lightness is held")
	_eq(DecorPaint.held(Color("#2f5a95")), Color("#2f5a95"), "a colour dark enough is as it is")
	for col: Color in [Color.WHITE, Color("#c8c8c8"), pink, Color("#e3c46a"), DecorPaint.CREAM]:
		_check(DecorPaint.held(DecorPaint.held(col)).is_equal_approx(DecorPaint.held(col)),
			"holding twice is holding once (%s)" % col)


func test_806_a_decorations_flowers_are_the_family_nearest_its_colour_from_the_catalog() -> void:
	var families := PaintedBloom.families()
	_check(families.size() >= 6 and "rose" in families and "iris" in families, "the families come from the catalog")
	_eq(PaintedBloom.family_like(Color("#c8352b")), "rose", "a red bed has roses")
	_eq(PaintedBloom.family_like(Color("#7a5bd0")), "iris", "a purple one irises")
	_eq(PaintedBloom.family_like(Color.WHITE), "daisy", "a white one daisies")
	_eq(PaintedBloom.family_like(Color("#f2c230")), "sunflower", "a yellow one sunflowers")


## The parts of `node` drawing painted flowers (PaintedBloom.end).
func _bloom_parts(node: Node) -> Array:
	var out := []
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):   # not-ui (a class name)
		if mi.material_override != null and mi.material_override.resource_name.begins_with(ModelKit.LIVE_BLOOM):
			out.append(mi)
	return out


func test_807_a_decorations_flowers_face_the_eye_however_it_is_turned_in_one_draw_a_picture() -> void:
	var node := DecorModel.build(Game.item_data("flower_bed"), Vector2i.ONE, {})
	var parts := _bloom_parts(node)
	var pictures := {}
	var flowers := 0
	for mi: MeshInstance3D in parts:
		var mat := mi.material_override as ShaderMaterial
		_eq(mat.get_shader_parameter("feet_in_mesh"), true, "its cards are turned to the eye in the shader")
		_check(mat.get_shader_parameter("picture") != null, "and show their picture")
		pictures[mat.resource_name] = true
		var points := mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
		flowers += points.size() / Tufts.CARD.size()
		for p: Vector3 in points:
			_check(p.y < 0.2, "each card's corners sit at its flower's foot, in the bed")
	_eq(parts.size(), pictures.size(), "one part (one draw) for each picture, however many flowers")
	_eq(flowers, 9, "nine flowers in the bed")
	node.free()


func test_808_a_kept_decoration_saves_its_flowers_by_name_and_comes_back_with_their_pictures() -> void:
	ModelStore.stamp = "test"
	ModelStore.target = "user://test_models"
	var key := "test-flower-bed"
	var built := ModelStore.cached(key, func() -> Node3D: return DecorModel.build(Game.item_data("flower_bed"),
		Vector2i.ONE, {}))
	ModelStore.target = ""
	_check(not _bloom_parts(built).is_empty(), "the built bed has its flowers")
	for mi: MeshInstance3D in _bloom_parts(built):
		_check((mi.material_override as ShaderMaterial).get_shader_parameter("picture") != null,
			"saving put the live material back")
	var scene := ResourceLoader.load("user://test_models/" + key.md5_text() + ".scn", "",
		ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var again := scene.instantiate() as Node3D
	for mi: MeshInstance3D in _bloom_parts(again):
		_eq((mi.material_override as ShaderMaterial).get_shader_parameter("picture"), null,
			"the file carries the flower's name, not its picture")
	ModelStore._relink(again)
	var parts := _bloom_parts(again)
	_eq(parts.size(), _bloom_parts(built).size(), "every flower part comes back")
	for mi: MeshInstance3D in parts:
		_check((mi.material_override as ShaderMaterial).get_shader_parameter("picture") != null,
			"with its picture, made again on loading (no white cards)")
	built.free()
	again.free()
	ModelStore.stamp = ""


func test_809_a_decorations_grass_is_the_lawns_tufts_in_one_part() -> void:
	var root := Node3D.new()
	_eq(Tufts.grass(root, []), null, "no feet, no tufts")
	var feet := [Vector3(0.2, 0, 0.3), Vector3(0.8, 0.1, 0.6)]
	var mi := Tufts.grass(root, feet, 1.5)
	_eq(mi.material_override, Tufts.grass_material(), "every thing's tufts share the one material")
	_eq(mi.material_override.resource_name, ModelKit.LIVE_TUFTS, "found again by name in a kept model")
	_check(mi.has_meta(ModelKit.KEEP), "kept whole by the bake")
	var box := (mi.mesh as ArrayMesh).custom_aabb
	for foot: Vector3 in feet:
		_check(box.has_point(foot) and box.has_point(foot + Vector3.UP * Tufts.REACH), "its box holds each tuft")
	root.free()


func test_810_a_decorations_boxes_have_their_edges_cut_only_where_it_shows() -> void:
	var root := Node3D.new()
	var plain := ModelKit.box(root, Vector3.ZERO, Vector3.ONE * 0.2, ModelKit.paint(Color.RED))
	_check(plain.mesh is BoxMesh, "a box is a box unless a decoration is built")
	var made := []   # (a lambda's locals are its own: what it builds comes back through this)
	var outer := ModelKit.styled(true, 0.22, func() -> Node3D:
		made.append(ModelKit.box(root, Vector3.ZERO, Vector3.ONE * 0.2, ModelKit.paint(Color.RED)))
		made.append(ModelKit.box(root, Vector3.ZERO, Vector3(0.2, 0.02, 0.2), ModelKit.paint(Color.RED)))
		ModelKit.styled(false, 0.0, func() -> Node3D: return null)   # (a build inside another)
		made.append([ModelKit.held, ModelKit.soften])
		return root)
	_eq(made[2], [true, 0.22], "a build inside keeps the outer one's switches")
	_check(not (made[0] as MeshInstance3D).mesh is BoxMesh, "a decoration's thick box has its edges cut")
	_check((made[1] as MeshInstance3D).mesh is BoxMesh, "a thin one, whose cut would not show, is left a box")
	_eq([ModelKit.held, ModelKit.soften], [false, 0.0], "the switches are back as they were")
	_eq(outer, root, "the build's own result")
	root.free()


## Every colour `node` is painted (its parts' colours in the mesh where merged, else its materials').
func _paints_of(node: Node) -> Array:
	var out := []
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):   # not-ui (a class name)
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var cols: Variant = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_COLOR]
			if cols != null and (cols as PackedColorArray).size() > 0:
				for c: Color in cols:
					out.append(Color(c, 1.0))
	return out


func test_811_a_fence_is_one_colour_placed_in_a_yard_or_at_a_gate() -> void:
	var white := Color("#f4efe4")
	_eq(FarmParts.paint_of(white), DecorPaint.held(white), "a fence is painted as every decoration is")
	var yard: Node3D = FarmParts.model_of(FarmParts.run_parts(Vector3.ZERO, Vector3(0, 0, 1), "picket", white)[0])
	var placed := LinkModels.node(Game.item_data("white_picket_fence"), LinkShape.Kind.STRAIGHT, 0)
	for pair: Array in [[yard, "a yard's"], [placed, "a placed one's"]]:
		var paints := _paints_of(pair[0])
		_check(not paints.is_empty(), "%s fence is painted" % pair[1])
		var lightest := 0.0
		for c: Color in paints:
			lightest = maxf(lightest, c.v)
		_check(lightest <= DecorPaint.HELD_MOST + 0.01, "%s fence is held off white (%.2f)" % [pair[1], lightest])
	yard.free()
	placed.free()


## The pack's looks (owner, 16 Dec: kept beside ours as new variants): each has its recipe, each names the
## decoration it is a variant of, and where its licensed file is missing (CI, a build without the private repo) it
## is drawn as that decoration, whole.
func test_842_a_pack_look_has_its_recipe_and_stands_in_as_its_original_without_its_file() -> void:
	var looks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/pack_looks.json"))["looks"]
	var packed: Array[String] = []
	for id: String in Game.item_order:
		if Game.items[id].has("pack"):
			packed.append(id)
	_eq(packed.size(), looks.size(), "every pack look in the catalog has its recipe, and every recipe its item")
	for id: String in packed:
		var it: Dictionary = Game.items[id]
		_check(looks.has(id) and str(looks[id]["pack"]) == str(it["pack"]), "%s: its recipe names the same model" % id)
		var fallback := str(it.get("fallback", ""))
		_check(Game.items.has(fallback) and not Game.items[fallback].has("pack"), "%s stands in as %s" % [id, fallback])
		_eq(Game.footprint(id), Game.footprint(fallback), "%s: the size of the decoration it is a variant of" % id)
		if ResourceLoader.exists(DecorationDef.LICENSED % id):
			_eq(Objects3D.decor_key(id, 0, ""), Instancer.key_of(["decor", id, 0, "", Game.mastery.colour_of("")]),
				"%s with its file is a look of its own" % id)
			continue   # (this machine has the licensed file: it is drawn, as in the game)
		# (without it, it shares its original's look and batch: a build without the files draws no more than before)
		_eq(Objects3D.decor_key(id, 0, ""), Objects3D.decor_key(fallback, 0, ""), "%s is kept and drawn as %s" % [id,
			fallback])
		var drawn := ModelKit.bake(DecorModel.build(it, Game.footprint(id), {}))
		var stand := ModelKit.bake(DecorModel.build(Game.item_data(fallback), Game.footprint(fallback), {}))
		_eq(AssetRegistry.triangles(drawn), AssetRegistry.triangles(stand), "%s without its file is drawn as %s" % [id,
			fallback])
		drawn.free()
		stand.free()


func test_845_wild_birds_are_plain_meshes_always_in_the_app() -> void:
	# The farm's wild birds (owner, 17 Dec) are the animal tool's songbirds drawn as still meshes made here: no
	# bones, nothing of their file in a decoration (the boned songbirds of 9 Dec closed the game on a phone), and
	# their files never in a level pack, so a decoration can draw one from the first minute.
	for kind: String in WildBird.KINDS + ["blackbird"]:
		for open: bool in [false, true]:
			var m := WildBird.mesh(kind, open)
			_check(m != null, "%s is made (%s)" % [kind, open])
			if m == null:
				continue
			for s in m.get_surface_count():
				_check(m.surface_get_format(s) & Mesh.ARRAY_FORMAT_BONES == 0, "%s holds no bones" % kind)
			var box := m.get_aabb()
			if not open:
				_check(absf(box.size.x - 1.0) < 0.01, "%s is one long" % kind)
				_check(absf(box.position.y) < 0.01, "%s stands on its feet" % kind)
		_check(WildBird.mesh(kind, true).get_aabb() != WildBird.mesh(kind, false).get_aabb(),
			"%s lifts its wings to beat" % kind)
	for id: String in ["birdhouse", "birdbath", "scarecrow"]:
		var node := DecorModel.build(Game.item_data(id), Game.footprint(id), {})
		_check(node.find_children("*", "Skeleton3D", true, false).is_empty(), "%s holds no skeleton" % id)
		for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			_check(mi.mesh == null or not mi.mesh.resource_path.contains("animals/"),
				"%s draws nothing from an animal's file" % id)
		node.free()
	_check(WildBird.make("no_such_bird", 0.1) == null, "a missing bird's file gives no bird..")
	var drawn := DecorModel.bird("no_such_bird", Color.RED, Color.WHITE)
	_check(drawn.get_child_count() > 0, "..and a decoration draws its own instead")
	drawn.free()
	var packs := FileAccess.get_file_as_string("res://data/level_packs.json")
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	var assets: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/assets.json"))["assets"]
	for kind: String in WildBird.KINDS + WildBird.OTHERS:
		_check(bool(assets.get(kind, {}).get("in_app", false)), "%s is marked as always in the app" % kind)
		_check(not packs.contains("/%s.glb" % kind) and not presets.contains("/%s.glb" % kind),
			"%s's file is in the app, not in a pack" % kind)


## The Lion Statue never stands empty (owner, 26 Dec): its bought model is only in some builds, and where it is not,
## the farm's own lion stands there in stone.
func test_962_the_lion_statue_always_has_its_lion() -> void:
	var node := DecorModel.build(Game.item_data("lion_statue"), Vector2i.ONE, {})
	var figures := node.find_children("statue_*", "", true, false)
	_eq(figures.size(), 1, "one figure on the plinth")
	node.free()


## A home's door is a door in its wall, with a way in behind it (owner, 26 Dec: the hutch's was one black slab nearly as
## wide as its front, and swung open it left a bare wall).
func test_963_a_homes_door_is_a_door_and_not_its_whole_front() -> void:
	for size in range(1, 4):
		var node := BuildingModel.build(Game.item_data("rabbit_hutch"), Game.footprint("rabbit_hutch"), size)
		var leaves := 0
		for hinge: Node in node.find_children("*", "Node3D", true, false):
			if hinge.has_meta(BuildingSpec.DOOR):
				leaves += 1
				for mi: Node in hinge.find_children("*", "MeshInstance3D", true, false):
					_check((mi as MeshInstance3D).get_aabb().size.x < 0.35, "size %d: a leaf, not a slab" % size)
		_eq(leaves, 2, "size %d: two leaves" % size)
		node.free()


## Every fountain's water falls the same way (owner, 27 Dec: "these two fountains dont have the same water physics"):
## a jet at the top, and from each bowl drops, a sheet over the lip and rings where it lands on the water below.
func test_974_every_fountain_has_the_same_water() -> void:
	for row: Array in [["fountain", 1, 0.8], ["golden_fountain", 2, RoyalDecor.BASIN_WATER]]:
		var id: String = row[0]
		var bowls: int = row[1]
		var node := DecorModel.build(Game.item_data(id), Game.footprint(id), {"id": id, "uid": 1})
		var seen := {"spray": 0, "sheet": 0, "rings": 0}
		for mi: Node in node.find_children("*", "MeshInstance3D", true, false):
			var m := (mi as MeshInstance3D).material_override as ShaderMaterial
			if m == null:
				continue
			if m.shader.resource_path.ends_with("spray3d.gdshader"):
				seen["spray"] += 1
			elif m.shader.resource_path.ends_with("falls3d.gdshader"):
				var rings: bool = m.get_shader_parameter("rings") == true
				seen["rings" if rings else "sheet"] += 1
				var box := (mi as MeshInstance3D).mesh.get_aabb()
				_check(box.size.x * 0.5 < float(row[2]), "%s: its water stays in the basin (%.2f)" % [id, box.size.x * 0.5])
				_check(box.size.y >= 0.25 * (bowls - 1), "%s: water for each of its bowls" % id)
		_eq(seen, {"spray": 1 + bowls, "sheet": 1, "rings": 1}, "%s: a jet, each bowl's drops, its sheets and rings" % id)
		node.free()
