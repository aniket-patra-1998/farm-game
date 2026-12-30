extends TestSuite
## How a tree is drawn (scripts/world3d/tree_model.gd): its fruit, its leaves, a palm's fronds, a seedling's
## stages. The older rules of trees are in world3d_test.




## The lit shaders that keep the engine's light at every level: water's shine is its look, the rest are few and small.
const LIT_BY_ENGINE: Array[String] = ["crown_star3d", "falls3d", "lamp3d", "orbit3d", "plain3d", "snowflake3d",
	"spray3d", "trail3d", "water3d"]



## Fruit is drawn as the leaves are, cards among them, and all of it shows (owner, 26 Dec: "treating fruits different
## than trees" was wrong; of 14 on a tree 4 or 5 were seen).
func test_590_a_trees_fruit_sits_in_its_leaves_and_moves_with_them() -> void:
	var g := _farm()
	var to_eye := PaintedCrops.facing().z
	for id: String in ["apple_tree", "avocado_tree", "olive_tree", "tamarind_tree"]:
		for look in 3:
			var tree := Objects3D.tree_look(id, 0, look, false)   # (merged, as it stands on the farm)
			var fruit := _cards_of(tree, ModelKit.FRUIT_SHADER)
			var leaves := _cards_of(tree, ModelKit.CROWN_SHADER)
			_check(fruit.size() >= TreeModel.FRUIT_SPOTS - 3 and fruit.size() <= TreeModel.FRUIT_SPOTS,
				"%s: %d of %d places have fruit" % [id, fruit.size(), TreeModel.FRUIT_SPOTS])
			var hidden := 0
			for one: Array in fruit:
				for leaf: Array in leaves:
					var off: Vector3 = leaf[0] - one[0]
					var near := off.dot(to_eye)
					if near > 0.0 and (off - to_eye * near).length() < float(leaf[1]) * TreeModel.FRUIT_LEAF:
						hidden += 1
						break
			_eq(hidden, 0, "%s: none is behind a leaf" % id)
			tree.free()
	var holder := Node3D.new()
	add_child(holder)
	TreeModel.build_at(holder, Vector3.ZERO, g.item_data("apple_tree"), 1.0, true, 1)
	ModelKit.sway_all(holder, TreeSpec.SWAY)
	var baked := ModelKit.bake(holder)
	var kept := 0
	for mi: MeshInstance3D in baked.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			var sm := mi.get_surface_override_material(k) as ShaderMaterial
			var simpler: Array = RenderingServer.mesh_get_surface(mi.mesh.get_rid(), k).get("lods", [])
			if sm != null and sm.shader.resource_path == ModelKit.FRUIT_SHADER:
				kept += 1
				_eq(simpler.size(), 0, "the fruit is never made simpler")
				_eq(float(sm.get_shader_parameter("sway")), TreeSpec.SWAY, "it bends with its tree")
			elif sm != null and sm.shader.resource_path == ModelKit.CROWN_SHADER:
				_eq(simpler.size(), 0, "nor are its leaf sprays (each its own small piece: they would go)")
	_eq(kept, 1, "all the baked tree's fruit is one draw")
	baked.free()
	_done(g)


## The cards under `model` drawn with `shader`, each [its middle, its width].
func _cards_of(model: Node3D, shader: String) -> Array:
	var out: Array = []
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			var m := mi.get_active_material(k) as ShaderMaterial
			if m == null or m.shader == null or m.shader.resource_path != shader:
				continue
			var arrays := mi.mesh.surface_get_arrays(k)
			var seen := {}
			for i in (arrays[Mesh.ARRAY_TEX_UV2] as PackedVector2Array).size():
				var card: Vector2 = arrays[Mesh.ARRAY_TEX_UV2][i]
				var at: Vector3 = arrays[Mesh.ARRAY_VERTEX][i]
				if card.x < 0.0 and not seen.has([at, card]):
					seen[[at, card]] = true
					out.append([at, -card.x])
	return out


## Owner, 26 Dec ("C", the colours as painted): paint merged into a mesh is seen as it was painted, on every
## building, fence, decoration, vehicle and tree. (Coats keep the look their own shader gives them.)
func test_952_merged_paint_keeps_its_colours() -> void:
	for path: String in [ModelKit.PAINT_SHADER, ModelKit.WALL_SHADER, "res://shaders/shine3d.gdshader",
			"res://shaders/easy/paint3d.gdshader", "res://shaders/easy/wall3d.gdshader"]:
		var code := FileAccess.get_file_as_string(path)
		_check(code.contains("tint = paint_true(COLOR.rgb);") or code.contains("COLOR.rgb = paint_true(COLOR.rgb);"),
			"%s: no merged colour is read as light" % path)
	var solid := FileAccess.get_file_as_string("res://shaders/master_solid.gdshader")
	_check(solid.contains("	if (alpha_holds != 0) {\n		COLOR.rgb = paint_true(COLOR.rgb);"),
		"nor on the paint, walls and roof of a model from a file (a door was paler than its wall)")
	for file in DirAccess.get_files_at("res://scripts/world3d"):   # (but the two that work out light, not paint)
		if file.ends_with(".gd") and not file in ["farm_3d.gd", "easy_light.gd"]:   # not-ui
			_check(not FileAccess.get_file_as_string("res://scripts/world3d/" + file).contains("srgb_to_linear"),
				"%s leaves its paints alone (corrected twice they go dark)" % file)


## Any form of tree can bear any shape of fruit, so a new one needs only its row in data/tree_shapes.json: a
## shape its form has no place for hangs as a round one does (review of PR 228: it broke the build).
func test_953_any_form_of_tree_bears_any_shape_of_fruit() -> void:
	var g := _farm()
	var families: Dictionary = TreeSpec.data()["families"]
	for family: String in families:
		_bears({"id": family, "family": family}, family)
	for form: String in TreeModel.forms():
		if form == "weeping":
			continue   # (a willow has no fruit)
		for shape: String in ["round", "oval", "small", "long", "cluster", "big", "a_new_one"]:
			families["trial"] = {"form": form, "fruit_shape": shape}
			_bears({"id": "trial", "family": "trial"}, "%s, %s" % [form, shape])
	families.erase("trial")
	_done(g)


func _bears(it: Dictionary, what: String) -> void:
	var holder := Node3D.new()
	add_child(holder)
	TreeModel.build_at(holder, Vector3.ZERO, it, 1.0, true, 1)
	var bears := not _cards_of(holder, ModelKit.FRUIT_SHADER).is_empty()
	_check(bears or str(TreeSpec.data()["families"][it["family"]].get("form", "")) == "weeping", "%s bears" % what)
	holder.free()


func test_591_a_seedling_grows_from_a_sprout_into_a_little_tree() -> void:
	var g := _farm()
	var it := g.item_data(NurtureSystem.SEEDLING)
	var tops: Array[float] = []
	for growth: float in [0.0, YoungModel.SPROUT_UNTIL, 0.6, 1.0]:
		var young := YoungModel.build(it, {"id": NurtureSystem.SEEDLING, "uid": 7}, growth)
		add_child(young)
		tops.append(ScaleGuide._top(young, Transform3D.IDENTITY))
		young.free()
	_check(tops[0] < 0.3, "new, it is a sprout in its mound (%.2f tall)" % tops[0])
	_check(tops[1] > tops[0] and tops[2] > tops[1] + 0.1 and tops[3] > tops[2] + 0.1,
		"then a little tree, taller with each can (%s)" % str(tops))
	_check(tops[3] < 1.0, "and still well short of a grown tree when it turns into one (%.2f)" % tops[3])
	_done(g)






func test_592_a_palms_fronds_and_a_bananas_leaves_are_real_leaves() -> void:
	# Feather fronds with leaflets, and broad paddles, in place of wire and flat blades (owner, 20 Nov). They bob
	# in the wind frond by frond, and stay whole from the farm's distance.
	var g := _farm()
	for id: String in ["coconut_tree", "date_tree", "banana_tree"]:
		var it := g.item_data(id)
		var sh := TreeModel.shape_of(it)
		var holder := Node3D.new()
		add_child(holder)
		TreeModel.build_at(holder, Vector3.ZERO, it, 1.0, false, 1)
		var leaves: Array[MeshInstance3D] = []
		for part: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):
			var m := part.material_override as ShaderMaterial
			if m != null and m.shader.resource_path == ModelKit.FROND_SHADER:
				leaves.append(part)
		_eq(leaves.size(), 1, "%s: its leaves are one part" % id)
		var arrays := leaves[0].mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var each := FrondMesh.STEPS * 12
		var n := points.size() / each
		_check(points.size() % each == 0 and n >= int(sh["clumps"]) - 4 and n <= int(sh["clumps"]),
			"%s: its leaves, but for those that would hang before its fruit (%d)" % [id, n])
		var lit := {}
		for c: Color in arrays[Mesh.ARRAY_COLOR]:
			lit[snappedf(c.a, 0.1)] = true
		_check(lit.size() >= 3, "%s: some of them in the sun and some in shade" % id)
		var along := 0.0
		for uv: Vector2 in arrays[Mesh.ARRAY_TEX_UV]:
			along = maxf(along, uv.x)
			_check(uv.x >= 0.0 and uv.x <= 1.0 and uv.y >= 0.0 and uv.y <= 1.0, "%s: a point knows its place" % id)
		_eq(along, 1.0, "%s: a frond's tip is its far end (it bobs most there)" % id)
		ModelKit.sway_all(holder, TreeSpec.SWAY)
		_eq(float((leaves[0].material_override as ShaderMaterial).get_shader_parameter("sway")), TreeSpec.SWAY,
			"%s: its leaves bend with it" % id)
		var baked := ModelKit.bake(holder)
		for mi: MeshInstance3D in baked.find_children("*", "MeshInstance3D", true, false):
			for k in mi.mesh.get_surface_count():
				var sm := mi.get_surface_override_material(k) as ShaderMaterial
				if sm != null and sm.shader.resource_path == ModelKit.FROND_SHADER:
					_eq((RenderingServer.mesh_get_surface(mi.mesh.get_rid(), k).get("lods", []) as Array).size(), 0,
						"%s: its leaves are never made simpler" % id)
		baked.free()
	var palm := TreeModel.shape_of(g.item_data("coconut_tree"))
	var date := TreeModel.shape_of(g.item_data("date_tree"))
	_check(float(date["lean"]) < float(palm["lean"]), "a date palm stands straighter than a coconut palm")
	_done(g)






func test_593_leaves_flutter_down_and_fruit_bounces_then_both_are_gone() -> void:
	var leaves := FallingLeaves.new()
	var fruit := FallingBits.new()
	add_child(leaves)
	add_child(fruit)
	var lands := leaves.drop(Vector3(0, 1.0, 0), Vector3.ZERO, Color.GREEN, 0.05)
	fruit.drop(Vector3(0, 1.0, 0), Vector3(0.3, 0, 0), Color.RED, 0.08)
	_eq([leaves.live(), fruit.live()], [1, 1], "one of each in the air")
	var fruit_hits := 0
	var high_again := false
	for step in 400:
		leaves.tick(0.02)
		fruit.tick(0.02)
		if fruit._hits[0] > fruit_hits:
			fruit_hits = fruit._hits[0]
		high_again = high_again or (fruit._hits[0] == 1 and fruit._pos[0].y > 0.12)
	_check(lands[1] > 1.5, "a leaf drifts down slowly (%.1f s from a tile up)" % lands[1])
	_check((lands[0] as Vector3).y < 0.05, "to the grass")
	_check(fruit_hits > FallingBits.BOUNCES and high_again, "a fruit bounces before it rolls to rest")
	_eq([leaves.live(), fruit.live()], [0, 0], "both fade and are gone")
	_check(not leaves.is_processing() and not fruit.is_processing(), "and nothing runs while nothing is falling")
	for i in FallingLeaves.CAPACITY + 5:
		leaves.drop(Vector3.ZERO, Vector3.ZERO, Color.GREEN, 0.05)
	_eq(leaves.live(), FallingLeaves.CAPACITY, "more than it holds: the oldest give way")
	leaves.free()
	fruit.free()






func test_594_the_trees_small_life_is_for_show() -> void:
	# A leaf now and then, a fruit from a ripe tree, a gust, a shake when harvested: none of it changes the game.
	Game.reset_game()
	Game.farm_size = 20
	Game.objects.clear()
	Game.next_uid = 1
	for k in 3:
		Game.objects.append({"uid": Game.next_uid, "id": "apple_tree", "row": 5, "col": 5 + k * 2, "t": Game.now()})
		Game.next_uid += 1
	Game.objects.append({"uid": Game.next_uid, "id": "cow", "row": 9, "col": 9, "t": Game.now()})
	Game.rebuild_occupancy()
	var life := TreeLife.new()
	add_child(life)
	var taker := Wind.new()
	life.winds = [taker]
	life.calm = 0.6
	_eq(taker.wind, 0.6, "it hands the weather's wind on")
	_eq(life.trees().size(), 3, "it knows the farm's lone trees (not its animals)")
	var before := [Game.coins, Game.xp, Game.objects.duplicate(true)]
	# No tree is ripe: leaves fall, no fruit does.
	for step in 600:
		life.tick(0.1)
	_check(life.leaves.live() > 0, "leaves drift down as time passes")
	_eq(life.fruit.live(), 0, "no fruit falls from a tree that is not ripe")
	# Ripe, one lets a fruit go now and then, in its own colour.
	for o: Dictionary in life.trees():
		o["t"] = Game.now() - 30 * 86400
	life.drop_fruit(life.trees()[0])
	_eq(life.fruit.live(), 1, "a ripe tree drops a fruit")
	_eq(life.fruit._tint[0], life.fruit_colour(life.trees()[0]), "in the colour of its own fruit")
	_check(life.fruit._pos[0].distance_to(life.crown_of(life.trees()[0])) < 1.0, "from its own crown")
	# A gust rises and dies away, and blows leaves across.
	var had := life.leaves.live()
	life.blow()
	var hard := life.gust
	var from := life.front
	var met := []   # (when its front came to each tree)
	for step in 120:
		life.tick(0.1)
		for k in life.trees().size():
			var o: Dictionary = life.trees()[k]
			if met.size() == k and life.front >= TreeLife.along(Vector3(o["col"], 0, o["row"])):
				met.append(step)
	_check(hard >= TreeLife.GUST_WIND.x and hard <= TreeLife.GUST_WIND.y and life.gust == 0.0,
		"a gust blows and is gone (%.1f)" % hard)
	_check(from < TreeLife.along(Vector3(0, 0, Game.farm_size)), "it comes from outside the farm")
	_check(met.size() == 3 and met[0] < met[1] and met[1] < met[2],
		"and reaches one tree after another (%s)" % [met])
	_eq(ShaderGlobals.value(&"gust_front").y, 0.0, "and nothing goes on leaning after it")
	_eq(taker.wind, 0.6, "the weather's own wind stays the weather's")
	_check(life.leaves.live() > had, "and carries leaves off the trees")
	# Harvested, a tree's fruit leaps off and its leaves fall; anything else is left alone.
	had = life.leaves.live()
	var fruit_had := life.fruit.live()
	life.harvested(int(Game.objects[3]["uid"]))
	_eq([life.leaves.live(), life.fruit.live()], [had, fruit_had], "a cow collected sheds nothing")
	life.harvested(int(Game.objects[0]["uid"]))
	_check(life.fruit.live() >= mini(fruit_had + TreeLife.SHAKE_FRUIT, FallingBits.CAPACITY)
		and life.leaves.live() > had, "a harvested tree's fruit leaps off and leaves fall")
	_eq([Game.coins, Game.xp], [before[0], before[1]], "none of it pays anything")
	# Someone walking by close to a tree brushes a leaf or two off it, once, and only that one.
	life.leaves = FallingLeaves.new()
	life.add_child(life.leaves)
	life.passers = func() -> Array[Vector2]: return [Vector2(5.5, 6.0)] as Array[Vector2]
	life._brush(1.0, life.trees())
	var brushed := life.leaves.live()
	_check(brushed >= 1 and brushed <= TreeLife.BRUSH_LEAVES, "a tree brushed past lets a leaf go (%d)" % brushed)
	life._brush(1.0, life.trees())
	_eq(life.leaves.live(), brushed, "not again at once")
	for k in 4:
		_eq(Game.objects[k]["id"], (before[2] as Array)[k]["id"], "or moves anything")
	life.free()
	Game.reset_game()






func test_603_a_limited_tree_wears_its_variety() -> void:
	# The same tree in its variety's colours, with the variety's touch; a Galaxy tree has stars. None has a file:
	# there are five of every tree, so each is built on the device (tools/export_plants leaves them out).
	var plain := _tree("apple_tree")
	for variety: String in Varieties.of_trees():
		var id := variety + "_apple_tree"
		var it := Game.item_data(id)
		_check(not AssetRegistry.has_model(id) and AssetRegistry.has_model("apple_tree"), "%s is built, not a file" % id)
		var tree := _tree(id)
		var touch := int(ModelKit.LEAF_TOUCHES.get(str(it["touch"]), 0))
		var leafy := 0
		var stars := 0
		for part: MeshInstance3D in tree.find_children("*", "MeshInstance3D", true, false):
			for k in part.mesh.get_surface_count():
				var mat := part.get_active_material(k) as ShaderMaterial
				if mat == null:
					continue
				if mat.shader.resource_path == ModelKit.STAR_SHADER:
					stars += 1
				elif mat.shader.resource_path in ModelKit.LEAF_SHADERS:
					leafy += 1
					_eq(_touch(mat), touch, "%s's leaves have its touch" % id)
		_check(leafy > 0, "%s has leaves" % id)
		_eq(stars > 0, variety == "galaxy", "only a Galaxy tree has stars (%s)" % id)
		_check(absf(_height(tree) - _height(plain)) < 0.25, "%s is the size of its plain tree" % id)
		tree.free()
	# A pastel variety asks for a softer crown than a plain tree's leaves are ever painted (owner, 20 Nov: Cotton
	# Candy slightly softer); the others are as strong as any tree.
	var pale := float(Varieties.of("cotton_candy").get("pale", 1.0))
	var pink := Varieties.leaves("cotton_candy")[0]
	var soft: Color = TreeSpec.builder().call(&"tones", pink, 0.0, pale)[2]   # (a crown's middle tone)
	var strong: Color = TreeSpec.builder().call(&"tones", pink)[2]
	_check(pink.s < soft.s and soft.s < strong.s,
		"a Cotton Candy crown is softer than a plain crown would be (%.2f < %.2f)" % [soft.s, strong.s])
	for variety: String in Varieties.of_trees():
		_eq(Varieties.of(variety).has("pale"), variety == "cotton_candy", "only Cotton Candy is pale (%s)" % variety)
	# A plain tree is untouched.
	for part: MeshInstance3D in plain.find_children("*", "MeshInstance3D", true, false):
		for k in part.mesh.get_surface_count():
			var mat := part.get_active_material(k) as ShaderMaterial
			if mat != null and mat.shader.resource_path in ModelKit.LEAF_SHADERS:
				_eq(_touch(mat), 0, "a plain tree's leaves have no touch")
			_check(mat == null or mat.shader.resource_path != ModelKit.STAR_SHADER, "and no stars")
	plain.free()


func test_604_a_hummingbird_calls_at_a_limited_tree() -> void:
	# Owner, 20 Nov: it circles the tree and goes in as if its nest were there. One bird, at limited trees only.
	Game.reset_game()
	Game.farm_size = 20
	Game.objects.clear()
	Game.next_uid = 1
	for id: String in ["apple_tree", "lemon_tree"]:
		Game.objects.append({"uid": Game.next_uid, "id": id, "row": 5, "col": 3 + Game.next_uid * 2, "t": Game.now()})
		Game.next_uid += 1
	Game.rebuild_occupancy()
	var life := TreeLife.new()
	add_child(life)
	for step in 1500:
		life.tick(0.1)
		_check(life.bird.away() and not life.bird.visible, "no hummingbird comes to a farm of plain trees")
	Game.objects.append({"uid": Game.next_uid, "id": "galaxy_apple_tree", "row": 9, "col": 9, "t": Game.now()})
	Game.rebuild_occupancy()
	Game.objects_changed.emit()
	var before := [Game.coins, Game.xp, Game.objects.duplicate(true)]
	var tree: Dictionary = Game.objects[2]
	var crown := life.crown_of(tree)
	var came := false
	for step in 600:
		life.tick(0.1)
		came = came or not life.bird.away()
		if came:
			break
	_check(came, "one comes to a limited tree before long")
	_check(life.bird.position.distance_to(crown) > 3.0, "from far off")
	var seen := {}
	var nearest := INF
	var hid := false
	for step in 400:
		life.tick(0.05)
		seen[life.bird.phase] = true
		if life.bird.phase == Hummingbird.Phase.CIRCLE:
			var off := life.bird.position - crown
			_check(absf(Vector2(off.x, off.z).length() - TreeLife.CROWN_R * Hummingbird.CIRCLE_R) < 0.01
				and absf(off.y) <= Hummingbird.BOB + 0.001, "it circles the crown")
		if life.bird.phase == Hummingbird.Phase.NEST:
			hid = hid or not life.bird.visible
			nearest = minf(nearest, life.bird.position.distance_to(crown))
		elif not life.bird.away():
			_check(life.bird.visible, "it is seen whenever it is not inside")
		if life.bird.away():
			break
	for p: int in Hummingbird.Phase.values():
		_check(seen.has(p), "its call has every part (%s)" % Hummingbird.Phase.keys()[p])
	_check(hid and nearest < TreeLife.CROWN_R * 0.5, "it goes in among the leaves and is hidden there")
	_check(life.bird.away() and not life.bird.visible, "and is off again")
	_eq([Game.coins, Game.xp, Game.objects], before, "its call changes nothing")
	# One bird: a second call waits for the first to end, and it is gone when another farm is shown.
	life.call_at(tree)
	_check(not life.bird.away(), "called, it comes")
	Game.farm_opened.emit()
	_check(life.bird.away() and not life.bird.visible, "and is gone when the farm on screen changes")
	life.free()
	Game.reset_game()


func test_605_a_cotton_candy_tree_shivers_and_sheds_petals() -> void:
	Game.reset_game()
	Game.farm_size = 20
	Game.objects.clear()
	Game.next_uid = 1
	for id: String in ["apple_tree", "galaxy_apple_tree", "cotton_candy_apple_tree"]:
		Game.objects.append({"uid": Game.next_uid, "id": id, "row": 5, "col": 3 + Game.next_uid * 2, "t": Game.now()})
		Game.next_uid += 1
	Game.rebuild_occupancy()
	var life := TreeLife.new()
	add_child(life)
	var candy: Dictionary = Game.objects[2]
	life.shiver(candy)
	_eq(life.leaves.live(), TreeLife.SHIVER_PETALS, "a shiver lets a few petals go")
	var pale := Varieties.leaves("cotton_candy")
	for k in life.leaves.live():
		var near := false
		for hue in pale:
			near = near or _far(life.leaves._tint[k], hue * FallingLeaves.painted()) < TreeLife.LEAF_VARY * 2.0
		_check(near, "in its variety's colours")
		_check(life.leaves._pos[k].distance_to(life.crown_of(candy)) < 1.0, "from its own crown")
	# Left to itself, only the Cotton Candy tree shivers (the others shed a leaf now and then, as any tree).
	var shivers := [0]
	life.objects = null
	var deep := Varieties.leaves("galaxy")
	_check(_far(life.leaf_colour(Game.objects[1]), deep[0]) < 0.6, "a Galaxy tree's leaves fall dark")
	_eq(str(Game.item_data("galaxy_apple_tree")["touch"]) == TreeLife.SHAKES, false, "a Galaxy tree does not shiver")
	_eq(str(Game.item_data("cotton_candy_apple_tree")["touch"]), TreeLife.SHAKES, "a Cotton Candy tree does")
	shivers[0] = life.leaves.live()
	life._shiver_in = 0.0
	life._leaf_in = 100.0
	life._gust_in = 100.0
	life._drop_in = 100.0   # (a ripe fruit that falls takes a leaf with it: one in some hundred runs counted it)
	life.tick(0.01)
	_eq(life.leaves.live() - shivers[0], TreeLife.SHIVER_PETALS, "now and then it shivers by itself")
	life.free()
	Game.reset_game()


## Tree `id` as the farm builds it (look 0, ripe).
func _tree(id: String) -> Node3D:
	var tree := Node3D.new()
	add_child(tree)
	TreeSpec.builder().build_at(tree, Vector3.ZERO, Game.item_data(id), ScaleGuide.factor(id), true, 0, true)
	return tree


## The touch a leaf material has on (0: none, never set).
func _touch(mat: ShaderMaterial) -> int:
	var touch: Variant = mat.get_shader_parameter("touch")
	return int(touch) if touch != null else 0


func _height(tree: Node3D) -> float:
	var top := 0.0
	for part: MeshInstance3D in tree.find_children("*", "MeshInstance3D", true, false):
		top = maxf(top, (part.global_transform * part.get_aabb()).end.y)
	return top


## How far apart two colours are.
func _far(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


func test_606_a_falling_leaf_builds_nothing() -> void:
	# The trees' life asked a tree's height by building its whole model, for every leaf: a hitch each time one fell,
	# and dozens in a gust (20 Nov, on the phone: a lot laggier). The farm already knows how tall each tree stands.
	Game.reset_game()
	Game.farm_size = 20
	Game.objects.clear()
	Game.next_uid = 1
	for id: String in ["apple_tree", "lemon_tree"]:
		Game.objects.append({"uid": Game.next_uid, "id": id, "row": 5, "col": 3 + Game.next_uid * 2, "t": Game.now()})
		Game.next_uid += 1
	Game.rebuild_occupancy()
	var life := TreeLife.new()
	add_child(life)
	var farm := Farm.new()
	life.objects = farm
	var tree: Dictionary = Game.objects[0]
	_check(absf(life.crown_of(tree).y - Farm.TALL * TreeLife.CROWN_AT) < 0.001,
		"a crown is where the farm says its tree stands")
	life.blow()
	for step in 240:
		life.tick(1.0 / 60.0)
	_check(life.leaves.live() >= 5, "a gust takes leaves off the trees it passes (%d)" % life.leaves.live())
	_check(life._tops.is_empty(), "and no tree's model was built to place them")
	# With no farm to ask (a tool, a test), a kind is measured once, however many leaves fall.
	life.objects = null
	for k in 40:
		life.shed(tree)
	_eq(life._tops.size(), 1, "one measure for forty leaves")
	# The farm's answer is the top of the box it keeps for each thing it shows.
	var bare := Objects3D.new()
	_eq(bare.height_of(1), 0.0, "a thing not shown has no height")
	bare.free()
	farm.free()
	life.free()
	Game.reset_game()


func test_607_a_trees_fruit_stays_light() -> void:
	# A tree's fruit is never made simpler with distance, so every ripe tree in view draws all of it: a card each.
	for row: Array in [["apple_tree", 24], ["orange_tree", 24], ["cherry_tree", 24]]:
		var tree := _tree(str(row[0]))
		var tris := 0
		for part: MeshInstance3D in tree.find_children("*", "MeshInstance3D", true, false):
			for k in part.mesh.get_surface_count():
				var mat := part.get_active_material(k) as ShaderMaterial
				if mat != null and mat.shader.resource_path == ModelKit.FRUIT_SHADER:
					tris += part.mesh.surface_get_arrays(k)[Mesh.ARRAY_INDEX].size() / 3
		_check(tris > 10 and tris <= int(row[1]), "%s's fruit is %d triangles (at most %d)" % [row[0], tris, row[1]])
		tree.free()


## Something that takes the wind (as the ground and the crops do).
class Wind:
	extends RefCounted
	var wind := 0.0


## A farm that knows how tall its trees stand (as Objects3D does, from the views it keeps).
class Farm extends Objects3D:
	const TALL := 2.0

	func height_of(_uid: int) -> float:
		return TALL

	func shake(_uid: int, _share := 1.0) -> void:
		pass


func test_608_an_items_height_is_measured_once() -> void:
	# Owner, 20 Nov: the game lagged and jittered after the tree life came in. Each falling leaf measured its tree's
	# height by building the whole tree (about 20 ms, every few seconds: frames of 280 ms on a computer, 400 on a
	# phone). An item's height is measured once and remembered.
	var g := _farm()
	var first := Time.get_ticks_usec()
	var h := ScaleGuide.height_of("apple_tree")
	var once := Time.get_ticks_usec() - first
	var again := Time.get_ticks_usec()
	for k in 50:
		_eq(ScaleGuide.height_of("apple_tree"), h, "the same height every time")
	var fifty := Time.get_ticks_usec() - again
	_check(h > 0.0, "a tree has a height")
	_check(fifty < maxi(once, 2000), "fifty more asks cost less than one build (%d us vs %d us)" % [fifty, once])
	_done(g)


func test_651_a_crown_is_one_painted_shape_covered_in_leaf_clumps() -> void:
	# (owner, 26 Nov: trees as the classic farm games paint them. One crown, not lumps; no see-through leaf cards;
	# no black lines round it; no loose ring of leaves behind it.)
	var tree := Objects3D.tree_look("apple_tree", 0, 0, false)
	add_child(tree)
	var seen := TreeModel.SEEN_FROM * cos(IsoProjection.PITCH) + Vector3.UP * sin(IsoProjection.PITCH)
	var crowns := 0
	for mi: MeshInstance3D in tree.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			var m := mi.get_active_material(k) as ShaderMaterial
			if m == null or m.shader == null or m.shader.resource_path != ModelKit.CROWN_SHADER:
				continue
			crowns += 1
			var arrays := mi.mesh.surface_get_arrays(k)
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			var facing := 0
			var darkest := 1.0
			for i in normals.size():
				facing += int(arrays[Mesh.ARRAY_TEX_UV2][i].x < 0.0 and (mi.transform.basis * normals[i]).dot(seen) > 0.0)
				darkest = minf(darkest, colours[i].v)
			var cards := 0
			var clumps := 0
			for i in normals.size():
				if arrays[Mesh.ARRAY_TEX_UV2][i].x < 0.0:
					cards += 1
					clumps += int(arrays[Mesh.ARRAY_TEX_UV][i].x > 1.5)   # (its first strip's: LeafCull.on_card)
			# (those anyone can see: LeafCull leaves out the ones behind others, and those others can stand in for)
			_check(clumps / LeafClumps.CORNERS.size() > TreeModel.SPRAYS / 3,
				"a crown is clumps of leaves all over its big mass and its puffs (%d)" % (clumps / 4))
			_eq(facing, cards, "made for the side the farm is seen from")
			_check(darkest >= TreeModel.LEAF_VALUE.x * TreeModel.TONE_VALUE[0] - 0.01,
				"and none of its tones is near black (%.2f)" % darkest)
	_eq(crowns, 1, "a tree's whole crown is one draw")
	tree.free()
	_eq(Objects3D._tree_turn({"uid": 5}).get_euler().y, 0.0, "a lone tree is never turned away from the camera")
	_check(ModelKit.WHOLE_SHADERS.has(ModelKit.CROWN_SHADER), "and its sprays are never made simpler from far")
	_check(absf(FallingLeaves.painted() - pow(ModelKit.SPRAY_DEPTH, 1.0 / ModelKit.SPRAY_CURVE)) < 0.001,
		"a leaf falls in its crown's colours, not paler")


## The crown shapes of a tree, as [mesh arrays] of each surface drawn by the crown shader.
func _crown_arrays(tree: Node3D) -> Array:
	var out: Array = []
	for mi: MeshInstance3D in tree.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			var m := mi.get_active_material(k) as ShaderMaterial
			if m != null and m.shader != null and m.shader.resource_path == ModelKit.CROWN_SHADER:
				out.append(mi.mesh.surface_get_arrays(k))
	return out


func test_795_leaf_clumps_lay_what_they_say() -> void:
	# (the shared helper behind hedges, arches, bushes, pines and ivy: review of #118, 11 Dec)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var leaf := Color(0.3, 0.6, 0.3)
	_eq(LeafClumps.light(1.0, 1.0), LeafClumps.FACING + LeafClumps.HIGH, "a clump facing the light, at the top: fully lit")
	_eq(LeafClumps.light(-1.0, 0.0), 0.0, "one facing away, at the foot: unlit")
	_eq(LeafClumps.light(1.0, 5.0), LeafClumps.light(1.0, 1.0), "and no higher than the top")
	var ball := LeafClumps.begin()
	LeafClumps.over_ball(ball, Vector3(1, 2, 3), Vector3.ONE * 0.5, 0.1, 30, leaf, rng)
	_eq(ball.v.size(), 30 * LeafClumps.CORNERS.size(), "a ball gets the clumps asked for, four corners each")
	var on_skin := true
	var under := false
	for p: Vector3 in ball.v:
		on_skin = on_skin and absf((p - Vector3(1, 2, 3)).length() - 0.5) < 0.001
		under = under or (p.y - 2.0) / 0.5 < -0.8
	_check(on_skin, "every clump sits on the ball's skin")
	_check(not under, "and none on its underside")
	var box := LeafClumps.begin()
	LeafClumps.over_box(box, Vector3.ZERO, Vector3(1, 0.5, 1), 0.1, 0.25, leaf, rng, [false, true, false, true])
	var on_left := false
	var on_right := false
	for k in box.v.size():
		on_left = on_left or (is_zero_approx(box.v[k].x) and box.n[k].x < -0.5)
		on_right = on_right or (is_equal_approx(box.v[k].x, 1.0) and box.n[k].x > 0.5)
	_check(on_right and not on_left, "a box's sides left out (one against its neighbour) get no clumps")
	var cone := LeafClumps.begin()
	LeafClumps.over_cone(cone, Vector3.ZERO, 0.3, 1.0, 0.1, 20, leaf, rng)
	var inside := true
	for p: Vector3 in cone.v:
		inside = inside and p.y >= -0.001 and p.y <= 1.001 and Vector2(p.x, p.z).length() <= 0.3 * (1.0 - p.y) + 0.001
	_eq(cone.v.size(), 20 * 4, "a cone gets the clumps asked for")
	_check(inside, "each on the cone's face")
	var holder := Node3D.new()
	var shown := LeafClumps.end(holder, ball)
	_check(is_equal_approx(shown.extra_cull_margin, ball.widest),
		"its leaves reach past its cards' middles: it is not cut from view too soon")
	var baked := ModelKit.bake(holder)
	var kept := 0.0
	for mi: MeshInstance3D in baked.find_children("*", "MeshInstance3D", true, false):
		kept = maxf(kept, mi.extra_cull_margin)
	_check(is_equal_approx(kept, ball.widest), "and a baked model keeps that margin (a hedge, an arch, a bush)")
	baked.free()
	var root := Node3D.new()
	var bush := LeafClumps.end(root, LeafClumps.begin())
	_check(bush == null and root.get_child_count() == 0, "an empty batch makes nothing")
	root.free()


func test_796_a_crowns_clumps_are_cards() -> void:
	var it := Game.item_data("apple_tree")
	var tree := Node3D.new()
	TreeModel.build_at(tree, Vector3.ZERO, it, 1.0, false, 0, false)
	var crowns := _crown_arrays(tree)
	_check(not crowns.is_empty(), "an apple tree has a crown")
	for arrays: Array in crowns:
		var uv2s: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		var cards := 0
		var plain := 0
		var odd := 0
		for uv2 in uv2s:
			if uv2.x < 0.0:
				cards += 1
			elif uv2.x == 0.0 and fposmod(uv2.y, Autumn.MARK) == 0.0:   # (only its autumn hue)
				plain += 1
			else:
				odd += 1
		_eq(odd, 0, "every vertex of a crown is a clump's (its size as minus) or the plain shape's (none)")
		_eq(cards % LeafClumps.CORNERS.size(), 0, "a clump is four corners")
	tree.free()


func test_797_an_orchard_stands_in_rows_of_one_kind() -> void:
	# (review of #118, 11 Dec: kinds wrapped into the next row, "AAAA / APPP")
	_eq(BuildingFill.grouped(["b", "a", "a"] as Array[String], true), ["a", "a", "b"] as Array[String],
		"an orchard's trees are grouped, the kind there is most of first")
	_eq(BuildingFill.grouped(["b", "a"] as Array[String], true), ["a", "b"] as Array[String],
		"and kinds of the same number by name")
	var ids: Array[String] = ["a", "a", "a", "a", "a", "a", "p", "p", "p"]
	var rows_of := func(places: Array[Vector2i]) -> Dictionary:
		var kinds := {}
		for k in ids.size():
			var row: Dictionary = kinds.get(places[k].y, {})
			row[ids[k]] = true
			kinds[places[k].y] = row
		return kinds
	var roomy := BuildingFill.row_places(ids, 4, 3)
	_eq(roomy.size(), ids.size(), "a place for every tree")
	var kinds: Dictionary = rows_of.call(roomy)
	_check(kinds.values().all(func(row: Dictionary) -> bool: return row.size() == 1),
		"with room, each row is one kind (%s)" % [roomy])
	_eq(roomy[6], Vector2i(0, 2), "the pears start a row of their own")
	var lone := BuildingFill.row_places(["a", "a", "a", "a", "a", "p", "p", "p"] as Array[String], 4, 3)
	_eq(lone[5], Vector2i(1, 1), "but one apple is not left alone in a row: it reads as a gap, so the pears join it")
	var middle := BuildingFill.row_places(["a", "a", "a", "b", "c", "c", "c"] as Array[String], 4, 3)
	_eq(middle[3], Vector2i(3, 0), "a kind of one tree joins the row before it, not a row of its own")
	_eq(middle[4], Vector2i(0, 1), "and the next kind starts its own row after it")
	var last := BuildingFill.row_places(["a", "a", "a", "a", "b"] as Array[String], 4, 3)
	_eq(last[4], Vector2i(0, 1), "a last kind of one stands where the row runs on (a full row before it)")
	ids = ["a", "a", "a", "a", "a", "p", "p", "p"]
	var full := BuildingFill.row_places(ids, 4, 2)
	_check(full.all(func(p: Vector2i) -> bool: return p.y < 2 and p.x < 4),
		"in a full orchard every tree still has a place in the grid")
	var seen := {}
	for p in full:
		seen[p] = true
	_eq(seen.size(), ids.size(), "and no two share one")
	var beds := BuildingFill.grid_places(3, 2)
	_eq(beds.size(), 6, "a garden's beds: every place in turn")
	_eq(beds[4], Vector2i(1, 1), "row by row")


func test_798_a_weak_phone_draws_fewer_leaf_clumps() -> void:
	# (CLAUDE.md: a new costly look is a Quality field; review of #118, 11 Dec)
	var low := float(Quality.value("leaf_cards", "low"))
	var mid := float(Quality.value("leaf_cards", "mid"))
	_check(low < mid, "low draws fewer clumps than mid (%.2f, %.2f)" % [low, mid])
	_eq(float(Quality.value("leaf_cards", "high")), 1.0, "high draws every one")
	var shader := FileAccess.get_file_as_string("res://shaders/crown3d.gdshader")
	_check(shader.contains("global uniform float leaf_cards"), "the crown shader reads the share")
	var was := Quality.level()
	Quality.use("low")
	Farm3D.apply_quality_finish()
	_eq(float(ShaderGlobals.value(&"leaf_cards")), low, "and the level sets it")
	Quality.use(was)
	Farm3D.apply_quality_finish()


func test_802_the_leaf_share_floor_is_one_number_and_baking_keeps_each_meshs_margin() -> void:
	# (review of #122, 11 Dec)
	var shader := FileAccess.get_file_as_string("res://shaders/crown3d.gdshader")
	var m := RegEx.create_from_string("const float LEAST_CARDS = ([0-9.]+);").search(shader)
	_check(m != null and is_equal_approx(float(m.get_string(1)), Farm3D.LEAST_LEAF_CARDS),
		"the crown shader's smallest leaf share is Farm3D's (%s)" % (m.get_string(1) if m != null else "none"))
	var root := Node3D.new()
	var lit := MeshInstance3D.new()   # (casts a shadow)
	lit.mesh = BoxMesh.new()
	lit.extra_cull_margin = 0.2
	root.add_child(lit)
	var flat := MeshInstance3D.new()   # (casts none)
	flat.mesh = BoxMesh.new()
	flat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flat.extra_cull_margin = 0.5
	flat.scale = Vector3(1, 2, 1)   # (an uneven scale: its widest axis counts)
	root.add_child(flat)
	var baked := ModelKit.bake(root)
	var margins := {}
	for mi: MeshInstance3D in baked.find_children("*", "MeshInstance3D", true, false):
		margins[mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF] = mi.extra_cull_margin
	_check(is_equal_approx(float(margins.get(true, -1.0)), 0.2), "the shadow-casting mesh keeps its parts' margin")
	_check(is_equal_approx(float(margins.get(false, -1.0)), 1.0), "the other keeps its own, by the widest axis")
	baked.free()



## Crisp, bold crowns (owner, 15 Dec: the trees sheet's "sharper + bold"): the leaf picture drawn at 512 and kept
## lossless (at 256, compressed, the leaves looked low-res), read a little sharper than the distance asks; the
## crown's colours bold: little white in its middle tone or its sun, deep darks, richer.
func test_833_crowns_are_crisp_and_bold() -> void:
	var tex: Texture2D = load(ModelKit.LEAF_CLUMP)
	_eq(tex.get_width(), 512, "the leaf picture is drawn at 512")
	_check(FileAccess.get_file_as_string(ModelKit.LEAF_CLUMP + ".import").contains("compress/mode=0"),
		"and kept lossless")
	var code := FileAccess.get_file_as_string("res://shaders/crown3d.gdshader") \
		+ FileAccess.get_file_as_string("res://shaders/leaf_tones.gdshaderinc")
	_check(code.contains("texture(clump, UV, LEAF_SHARPEN)") and code.contains("const float LEAF_SHARPEN = -0.75"),
		"read a little sharper")
	for want: String in ["uniform float pale = 0.028", "uniform float sun_mix = 0.16", "uniform float leaf_dark = 0.6",
			"uniform float vivid = 1.25"]:
		_check(code.contains(want), "bold: " + want)


## A tree's crown as one picture (owner, 23 Dec: "making low even lighter"): its mesh gets one card for its crown,
## every other part whole and in its place, and a tree shown so ripens on its own times and gets its leaves back.
func test_872_a_crown_can_be_one_card_in_the_same_mesh() -> void:
	var tree := Objects3D.tree_look("apple_tree", 0, 1)
	var mi := CrownPictures._parts(tree)[0] as MeshInstance3D
	var full := mi.mesh as ArrayMesh
	var crown := CrownPictures._crown_of(full)
	_eq(crown.size(), 1, "one surface of leaves")
	Objects3D.ripen(tree, 1000.0, 500.0)
	var pictures := CrownPictures.new()
	var facing := PaintedCrops.facing()
	var measured := CrownPictures._measured(full, facing)
	var half := float(measured["half"])
	_check(half > 0.3 and half < 1.2, "about a tile across (%s)" % half)
	var m := ShaderMaterial.new()
	m.shader = load(CrownPictures.CARD_SHADER)
	var card := CrownPictures._with_card(measured, Rect2(0, 0, 0.5, 0.5), m)
	_eq(card.get_surface_count(), full.get_surface_count(), "the same surfaces")
	_eq(card.get_aabb(), full.get_aabb(), "as big to a tap and to the camera")
	for k in full.get_surface_count():
		if k in crown:
			_eq(card.surface_get_array_len(k), 4, "one card for the leaves")
		else:
			_eq(card.surface_get_array_len(k), full.surface_get_array_len(k), "surface %d whole" % k)
			_eq(card.surface_get_material(k), full.surface_get_material(k), "..in its own material")
	pictures._keep(full, card)
	pictures.dress(tree)
	_eq(mi.mesh, card, "shown as its picture")
	var shown := mi.get_surface_override_material(crown[0]) as ShaderMaterial
	_check(shown != null and shown.shader == m.shader and float(shown.get_shader_parameter("ripe_len")) == 500.0,
		"ripening on its own times")
	Objects3D.ripen(tree, 2000.0, 700.0)
	shown = mi.get_surface_override_material(crown[0]) as ShaderMaterial
	_check(shown.shader == m.shader and float(shown.get_shader_parameter("ripe_len")) == 700.0, "..and on its next ones")
	pictures.undress(tree)
	_eq(mi.mesh, full, "its own leaves back")
	shown = mi.get_surface_override_material(crown[0]) as ShaderMaterial
	_check(shown.shader.resource_path == ModelKit.CROWN_SHADER and float(shown.get_shader_parameter("ripe_len")) == 700.0,
		"..ripening still")
	pictures.free()
	tree.free()


## The low level's own light (EasyLight): each lit shader's twin is what its shader makes now (run
## tools/make_easy_shaders.gd after changing one), and the shaders get their own code back at any other level.
func test_873_every_lit_shader_has_its_easy_twin() -> void:
	var twins := EasyLight.twins()
	for path: String in twins:
		_check(FileAccess.get_file_as_string(path) == twins[path], "%s is up to date" % path)
	for file in DirAccess.get_files_at("res://shaders"):
		var name := file.get_basename()
		if file.get_extension() != "gdshader" or name in EasyLight.LIT:
			continue
		var code := FileAccess.get_file_as_string("res://shaders/" + file)
		_check(not code.contains("shader_type spatial") or code.contains("unshaded") or name in LIT_BY_ENGINE,
			"%s has an easy twin, or is named here as one that keeps the engine's light" % name)
	var wall: Shader = load(EasyLight.FROM % "wall3d")
	var own := wall.code
	EasyLight.use(true)
	_check(wall.code != own and wall.code.contains("easy_finish("), "lit by itself")
	EasyLight.use(false)
	_eq(wall.code, own, "and by the engine again")


## A picture read off the chip is handed over outside the renderer's frame (GpuRead): CrownPictures reads meshes then,
## which crashed two phones from inside it (23 Dec).
func test_874_a_picture_read_back_is_handed_over_after_the_renderers_frame() -> void:
	var got := []
	GpuRead._answer(func(image: Image) -> void: got.append(image), Image.create(2, 2, false, Image.FORMAT_RGBA8))
	_eq(got.size(), 0, "not in the middle of it")
	await get_tree().process_frame
	await get_tree().process_frame
	_eq(got.size(), 1, "but right after")


## The light is changed over in play only when no pipeline is being made (EasyLight.tick): Godot locks up otherwise.
func test_875_the_easy_light_waits_for_the_pipelines_being_made() -> void:
	EasyLight.use(true, 40)
	_check(not EasyLight.on and not EasyLight.settled(), "not while some may be on their way")
	EasyLight.tick(EasyLight.QUIET, 40)
	await get_tree().create_timer(0.2).timeout
	EasyLight.tick(EasyLight.QUIET * 0.6, 40)
	EasyLight.tick(EasyLight.QUIET, 41)
	_check(not EasyLight.on, "more were asked for: from the start again")
	await get_tree().create_timer(0.2).timeout
	EasyLight.tick(EasyLight.QUIET * 0.6, 41)
	_check(not EasyLight.on, "nor before those begun are made")
	EasyLight.tick(EasyLight.QUIET * 0.6, 41)
	_check(EasyLight.on and EasyLight.settled(), "then it changes over")
	EasyLight.use(false, 0)
	_check(not EasyLight.on, "at once where nothing was asked for")


## A tree's picture is kept only while some tree has its mesh (review, 23 Dec: they piled up over a long session).
func test_880_a_trees_picture_goes_with_the_last_tree_that_has_it() -> void:
	var pictures := CrownPictures.new()
	var full := ArrayMesh.new()
	var card := ArrayMesh.new()
	var held: WeakRef = weakref(card)
	pictures._keep(full, card)
	card = null
	pictures._keep(ArrayMesh.new(), null)
	_check(pictures._has_card(full) and held.get_ref() != null, "kept while a tree has it")
	full = null
	pictures._keep(ArrayMesh.new(), null)
	_check(held.get_ref() == null, "then let go")
	pictures.free()


## A star (as a fruit was, till 26 Dec) is the half of a ball the farm's camera sees (ModelKit.front_ball), whatever
## turn its tree is made with: every part of a whole ball that faces the camera is there, its faces outwards, and it
## has a third of the triangles.
func test_915_a_ball_on_a_tree_is_the_half_the_camera_sees() -> void:
	var to_eye := PaintedCrops.facing().z
	for turn: float in [0.0, 1.1, 4.0]:
		for radii: Vector3 in [Vector3.ONE * 0.1, Vector3(0.1, 0.13, 0.1)]:
			var tree := Node3D.new()
			tree.rotation.y = turn
			var fruit := ModelKit.front_ball(tree, Vector3.ZERO, radii, null, 10, 0.5)
			var arrays := fruit.mesh.surface_get_arrays(0)
			var placed := tree.basis * fruit.basis
			var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var faces: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var shown := 0.0   # how much of the view it covers, of the oval a whole one would
			for k in range(0, faces.size(), 3):
				var a := placed * at[faces[k]]
				var b := placed * at[faces[k + 1]]
				var c := placed * at[faces[k + 2]]
				shown += maxf((c - a).cross(b - a).dot(to_eye) * 0.5, 0.0)
			var tall := Vector2(radii.y * cos(IsoProjection.PITCH), radii.x * sin(IsoProjection.PITCH)).length()
			var whole := PI * radii.x * tall
			_check(shown > whole * 0.9 and shown < whole * 1.02, "turned %.1f: %.4f of %.4f" % [turn, shown, whole])
			_check(faces.size() / 3 <= 30, "%d triangles" % [faces.size() / 3])
			tree.free()


## With nothing falling, nothing of what falls is drawn (23 Dec: 96 empty balls of each kind, every frame).
func test_892_nothing_is_drawn_while_nothing_falls() -> void:
	var bits := FallingBits.new()
	add_child(bits)
	_eq(bits.multimesh.visible_instance_count, 0, "none at first")
	bits.drop(Vector3(0, 0.5, 0), Vector3.ZERO, Color.RED, 0.05)
	_check(bits.multimesh.visible_instance_count != 0, "a fruit that falls is drawn")
	for k in 400:
		bits.tick(0.05)
	_eq([bits.live(), bits.multimesh.visible_instance_count], [0, 0], "and none again when it has gone")
	bits.free()


## The light of the level the game starts on is set as it begins, before anything is drawn (EasyLight.begin): by the
## time there is a farm some pipelines are on their way, and it would wait for a quiet moment in play (23 Dec).
func test_884_the_light_is_chosen_as_the_game_begins() -> void:
	var was := Quality.level()
	Quality._level = "low"
	EasyLight.begin()
	_check(EasyLight.on, "low: its own from the start")
	EasyLight.use(true, 9)
	_check(EasyLight.on and EasyLight.settled(), "and the farm asking for it again changes nothing")
	Quality._level = "mid"
	EasyLight.begin()
	_check(not EasyLight.on, "mid: the engine's")
	Quality._level = was
	EasyLight.begin()
	var source := FileAccess.get_file_as_string("res://autoload/game.gd")
	_check(source.find("EasyLight.begin()") > 0 and source.find("EasyLight.begin()") < source.find("_load_items()"),
		"the game does so before it loads a thing")


func test_889_a_tree_brushed_or_tapped_ends_upright_on_the_ground() -> void:
	# (a brush used to stop whatever moved the tree: one just planted hung in the air, one tapped stayed leaning)
	Game.reset_game()
	Game.objects = [{"uid": 971, "id": "apple_tree", "row": 5, "col": 5, "t": Game.now()}]
	var objects := Objects3D.new()
	add_child(objects)
	var node := objects._node(971)
	_check(node != null, "the tree stands on the farm")
	if node == null:
		objects.free()
		return
	var ground := node.position
	var done := func() -> void:
		for moves: StringName in [Objects3D.MOVES, Objects3D.SWAYS]:
			var tw: Tween = node.get_meta(moves) if node.has_meta(moves) else null
			if tw != null and tw.is_valid():
				tw.custom_step(5.0)
	objects.drop_in(971)
	(node.get_meta(Objects3D.MOVES) as Tween).custom_step(0.1)
	_check(node.position.y > ground.y, "planted, it falls in from above")
	objects.brush(971, Vector2.RIGHT)
	done.call()
	_check(node.position.is_equal_approx(ground), "brushed as it falls it still lands (%s)" % node.position)
	_check(node.scale.is_equal_approx(Vector3.ONE), "at its own size (%s)" % node.scale)
	objects.brush(971, Vector2.RIGHT)
	(node.get_meta(Objects3D.SWAYS) as Tween).custom_step(0.2)
	_check(node.rotation.length() > 0.01, "brushed, it leans")
	objects.bounce(971)
	done.call()
	_check(node.rotation.length() < 0.001 and node.scale.is_equal_approx(Vector3.ONE),
		"tapped as it leans it still comes upright (%s)" % node.rotation)
	objects.free()
	Game.reset_game()


func test_890_a_gust_passes_over_a_farm_without_trees() -> void:
	Game.reset_game()
	Game.objects = [{"uid": 972, "id": "apple_tree", "row": 5, "col": 5, "t": Game.now()}]
	var life := TreeLife.new()
	add_child(life)
	life.set_process(false)
	life.blow()
	life.tick(0.1)
	_check(ShaderGlobals.value(&"gust_front").y > 0.0, "a gust sets off")
	Game.objects = []
	life._stale = true
	for step in 120:
		life.tick(0.1)
	_eq(life.gust, 0.0, "its last tree gone, it still crosses the farm and is over")
	_eq(ShaderGlobals.value(&"gust_front").y, 0.0, "and the crops stand upright again")
	life.blow()
	life.front = 0.0
	ShaderGlobals.set_value(&"gust_front", Vector2(0.0, 2.0))
	life.free()
	_eq(ShaderGlobals.value(&"gust_front").y, 0.0, "nor does it stay when the farm goes")
	Game.reset_game()


func test_894_a_gust_can_be_put_anywhere_on_its_way() -> void:
	# (the speed tests' own: a slow phone's frames must not decide how much of a gust is timed)
	var life := TreeLife.new()
	add_child(life)
	life.set_process(false)
	life.cross(0.0)
	_check(life.gust == TreeLife.GUST_WIND.y and life.front <= TreeLife.along(Vector3(0, 0, Game.farm_size)),
		"at its hardest, before the farm")
	life.cross(1.0)
	_check(life.front >= TreeLife.along(Vector3(Game.farm_size, 0, 0)), "and past it")
	_check(ScenePlayer.SCENES.has("gust") and LoadBenchmark.FILLED_SCENES.has("gust"), "timed on both farms")
	life.free()


## Owner, 24 Dec: zoomed out, an orchard turned into plain balls ("the orchards", of what looks bad from far). Its
## trees are the farm's own at every zoom, and on low their crowns are pictures like any other tree's.
func test_902_an_orchards_trees_are_drawn_as_the_farms_own_at_every_zoom() -> void:
	var place := Node3D.new()
	var it := Game.item_data("apple_tree")
	var batch := Instancer.place(place, Instancer.parts_of("test_902", func() -> Node3D:
		var tree := Node3D.new()
		TreeModel.build_at(tree, Vector3.ZERO, it, 1.0, false, 0, false)
		return ModelKit.bake(tree)), [Transform3D(), Transform3D(Basis(), Vector3.RIGHT)] as Array[Transform3D])
	var parts := CrownPictures._parts(place)
	_eq(parts.size(), batch.size(), "a batch of trees is shown as its picture as a tree is")
	var full: ArrayMesh = batch[0].multimesh.mesh
	_check(not CrownPictures._crown_of(full).is_empty(), "and has leaves to take one of")
	var pictures := CrownPictures.new()
	pictures.dress(place)
	_eq(pictures.pending(), 1, "one picture for the whole batch")
	var card := ArrayMesh.new()
	pictures._keep(full, card)
	pictures._show(batch[0], full)
	_check(batch[0].multimesh.mesh == card, "it shows the picture")
	pictures.undress(place)
	_check(batch[0].multimesh.mesh == full, "and its own leaves again when the level goes up")
	place.free()
	pictures.free()


## Owner, 24 Dec ("boost the performance"): a crown is made without the clumps nobody can see. The camera never
## turns, and
## two thirds of them lay behind others.
func test_903_a_crown_is_made_without_the_leaves_nobody_sees() -> void:
	var picture := (load(ModelKit.LEAF_CLUMP) as Texture2D).get_image()
	if picture.is_compressed():
		picture.decompress()
	picture.convert(Image.FORMAT_RGBA8)
	picture.resize(LeafCull.ACROSS, LeafCull.ACROSS, Image.INTERPOLATE_TRILINEAR)
	var off := 0
	for y in LeafCull.ACROSS:
		for x in LeafCull.ACROSS:
			off += int((picture.get_pixel(x, y).a >= 0.5) != bool(LeafCull.LEAVES[y] >> x & 1))
	_check(off <= 12, "its squares are the leaf picture's own (%d of 256 differ)" % off)
	var eye := Vector3(0.0, 0.0, 1.0)
	var b := LeafClumps.begin()
	LeafClumps.card(b, Vector3(0, 0, -1), eye, 1.0, 0.3, Color.GREEN, 0.2)   # (behind the next, turned alike: unseen)
	LeafClumps.card(b, Vector3(0, 0, 0), eye, 1.0, 0.3, Color.GREEN, 0.4)
	LeafClumps.card(b, Vector3(0.5, 0, -1), eye, 1.0, 0.3, Color.GREEN, 0.6)   # (half out from behind it)
	LeafClumps.card(b, Vector3(3, 0, 1), eye, 1.0, 0.3, Color.GREEN, 0.8)   # (alone, and the nearest)
	LeafClumps.reach_to(b, Vector3(0, 2, 0))
	LeafCull.seen(b, eye, 1.0)
	_eq(b.cards.size(), 3, "the one wholly behind another is left out, and only that one")
	_eq(snappedf(b.c[0].a, 0.1), 0.8, "the nearest is drawn first")
	_eq(b.uv2[b.i[-1]], Vector2.ZERO, "what is no clump comes last")
	_eq(b.v.size() % LeafClumps.CORNERS.size(), 3, "and is as it was")


## Owner, 26 Dec ("make current trees lighter keeping the looks same"): of a clump that is drawn, only what can be seen
## of it is; its shadow is the whole clump's, as the sun sees other parts of it.
func test_956_a_clump_is_drawn_no_further_than_it_shows() -> void:
	var eye := Vector3(0.0, 0.0, 1.0)
	var alone := LeafClumps.begin()
	LeafClumps.card(alone, Vector3.ZERO, eye, 1.0, 0.0, Color.GREEN, 0.4)
	LeafCull.seen(alone, eye, 1.0)
	var whole := _leaf_drawn(alone)
	_check(whole > 0.6 and whole <= 1.0, "a clump alone is drawn as far as its leaves go (%.2f of its card)" % whole)
	var pair := LeafClumps.begin()
	LeafClumps.card(pair, Vector3.ZERO, eye, 1.0, 0.0, Color.GREEN, 0.4)
	LeafClumps.card(pair, Vector3(0.3, 0, -1), eye, 1.0, 0.0, Color.GREEN, 0.6)   # (most of it behind the first)
	LeafCull.seen(pair, eye, 1.0)
	var second := _leaf_drawn(pair) - whole
	_check(second < whole * 0.95, "one mostly behind another is drawn less (%.2f of %.2f)" % [second, whole])
	for id: String in ["apple_tree", "cherry_tree", "willow_tree"]:
		var tree := Objects3D.tree_look(id, 0, 1, false)
		var drawn := 0.0
		var cards := 0.0
		for mi: MeshInstance3D in tree.find_children("*", "MeshInstance3D", true, false):
			for k in CrownPictures._crown_of(mi.mesh):
				var arrays := mi.mesh.surface_get_arrays(k)
				var crown := LeafClumps.begin()
				crown.uv = arrays[Mesh.ARRAY_TEX_UV]
				crown.uv2 = arrays[Mesh.ARRAY_TEX_UV2]
				crown.i = arrays[Mesh.ARRAY_INDEX]
				drawn += _leaf_drawn(crown)
				for i in crown.uv.size():
					cards += crown.uv2[i].x ** 2 / 4.0 if crown.uv[i].x > 1.5 else 0.0
		tree.free()
		_check(drawn > cards * 0.4 and drawn < cards * 0.76,
			"%s: about three quarters of its clumps' cards are drawn (%.2f of %.2f)" % [id, drawn, cards])
	var reach := 0.0
	for i in range(pair.cards[1], pair.v.size()):
		reach = maxf(reach, LeafCull.on_card(pair.uv[i]).x)
	_check(reach > 0.9, "and all of its open side is there (to %.2f)" % reach)
	# Its shadow: a clump's first strip knows the whole clump's corners, and its other strips say they fold away.
	for b: LeafClumps.Batch in [alone, pair]:
		for c in b.cards.size():
			var first := b.cards[c]
			var last: int = b.cards[c + 1] if c + 1 < b.cards.size() else b.v.size()
			for i in range(first, last):
				if i < first + LeafClumps.CORNERS.size():
					var corner := LeafClumps.CORNERS[i - first]
					_eq(Vector2(float(b.uv[i].x > 3.5), float(b.uv[i].y > 3.5)), corner, "a whole clump's corner")
					_check(b.uv[i].x > 1.5, "said by its first strip")
				else:
					_check(b.uv[i].x < -0.5, "its other strips throw no shadow of their own")
	var shader := FileAccess.get_file_as_string(ModelKit.CROWN_SHADER)
	_check(shader.contains("strip_on_card(UV, IN_SHADOW_PASS || CARDS_DRAWN < 1.0)"),
		"the whole clump is drawn for its shadow, and where the clump that hid it may not be drawn")


## The review of PR 229: the crown's shader and LeafCull read a strip's corners by one number, and what is left out of a
## clump allows for how far the shader makes it tremble.
func test_957_the_shader_and_the_trimming_agree() -> void:
	var strips := FileAccess.get_file_as_string("res://shaders/leaf_strips.gdshaderinc")
	_eq(_number_after(strips, "STRIP_WHOLE = "), LeafCull.WHOLE.x, "one number says which strip is which")
	_eq(LeafCull.WHOLE.x, LeafCull.WHOLE.y, "the same both ways")
	for path: String in [ModelKit.CROWN_SHADER, "res://shaders/easy/crown3d.gdshader",
			"res://shaders/easy/crown_picture3d.gdshader"]:
		_check(FileAccess.get_file_as_string(path).contains("leaf_strips.gdshaderinc"), path + " reads them by it")
	var crown := FileAccess.get_file_as_string(ModelKit.CROWN_SHADER)
	_check(crown.contains("+ 0.5 * sin(TIME * LEAF_PACE * 1.7")
		and crown.contains("* (0.5 + blows) * breath"), "how a clump trembles")
	var windy := 0.0
	var weather: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/weather.json"))["looks"]
	for state: String in weather:
		if weather[state] is Dictionary:
			windy = maxf(windy, float((weather[state] as Dictionary)["wind"]))
	var moves := 0.5 * 1.5 * _number_after(crown, "uniform float flutter = ") * (0.5 + windy)
	_check(crown.contains("+ beat * 0.5)"), "and a ripple takes neighbouring clumps nearly together, so none is uncovered")
	_check(windy > 1.0 and moves <= LeafCull.SPARE + LeafCull.EDGE,
		"a clump's edge trembles no further than was left on (%.3f of a card, in a storm between its gusts)" % moves)


## The number that follows `said` in `text`.
func _number_after(text: String, said: String) -> float:
	return text.get_slice(said, 1).to_float()


## Owner, 26 Dec (crown look A, "sunlit, gentle"): the light comes from above, so a crown is brightest at its top and
## deepest at its foot, and the clump in the middle of its front is no lamp.
func test_965_a_crown_is_lit_from_above() -> void:
	var sun := TreeModel.CLUMP_SUN.normalized()
	var seen := PaintedCrops.facing().z
	var side := Vector3.UP.cross(seen).normalized()
	var lit := func(way: Vector3) -> float:
		return TreeModel._sunlit(way, way, sun, seen, way.y * 0.5 + 0.5)
	var top: float = lit.call(Vector3.UP)
	var foot: float = lit.call((seen + Vector3.DOWN * 2.0).normalized())
	_check(top > 0.84 and foot < 0.32, "its top is in full sun, its foot in full shade (%.2f, %.2f)" % [top, foot])
	var middle: float = lit.call(seen)
	var beside: float = lit.call((seen + side).normalized())
	_check(middle < beside, "the clump facing the eye is no brighter than those beside it (%.2f, %.2f)" % [middle, beside])


## Owner, 26 Dec ("made even lighter w/o losing on looks"): a clump that barely shows is left out where others fill its
## place, and never where it makes the crown's outline.
func test_966_a_clump_others_can_stand_in_for_is_left_out() -> void:
	var eye := Vector3(0.0, 0.0, 1.0)
	for filled: bool in [false, true]:
		var b := LeafClumps.begin()
		LeafClumps.card(b, Vector3.ZERO, eye, 1.0, 0.0, Color.GREEN, 0.2)
		LeafClumps.card(b, Vector3(0.16, 0, -1), eye, 1.0, 0.0, Color.GREEN, 0.4)   # (a little of it shows)
		if filled:
			LeafClumps.card(b, Vector3(0.2, 0, -2), eye, 1.3, 0.0, Color.GREEN, 0.6)
		LeafCull.seen(b, eye, 1.0)
		var drawn: Array = Array(b.cards).map(func(first: int) -> float: return snappedf(b.c[first].a, 0.1))
		_eq(str(drawn), str([0.2, 0.6] if filled else [0.2, 0.4]), "filled from behind: %s" % filled)
	# A big one behind, of which hardly anything shows: it stays where one before it was left out for it.
	var b := LeafClumps.begin()
	LeafClumps.card(b, Vector3.ZERO, eye, 5.0, 0.0, Color.GREEN, 0.2)
	LeafClumps.card(b, Vector3(1.51, 0, -1), eye, 1.0, 0.0, Color.GREEN, 0.4)
	LeafClumps.card(b, Vector3(0.1, 0, -2), eye, 5.0, 0.0, Color.GREEN, 0.6)
	LeafCull.seen(b, eye, 1.0)
	_eq(b.cards.size(), 2, "no hole where both would have been left out")


## How much leaf card `b` draws, in cards one across (what is no card left out).
func _leaf_drawn(b: LeafClumps.Batch) -> float:
	var out := 0.0
	for k in range(0, b.i.size(), 3):
		var at := LeafCull.on_card(b.uv[b.i[k]])
		var one := LeafCull.on_card(b.uv[b.i[k + 1]]) - at
		var other := LeafCull.on_card(b.uv[b.i[k + 2]]) - at
		out += absf(one.cross(other)) / 2.0 * minf(b.uv2[b.i[k]].x, 0.0) ** 2
	return out


func test_993_the_wind_moves_a_trees_leaves_and_not_the_tree() -> void:
	# (owner, 11 Dec: "a very subtle movement of only the leaves"; 30 Dec: "they sway the entire thing but only the leaves
	# should sway": the gusts of 23 Dec had whole crowns leaning)
	for part: String in ["crown3d", "crown_card3d", "fruit3d", "frond3d", "star3d"]:
		var code := FileAccess.get_file_as_string("res://shaders/%s.gdshader" % part)
		_check(not code.contains("wind_bend("), "%s: nothing leans with the wind as a whole" % part)
	for part: String in ["crown3d", "crown_card3d", "frond3d", "painted3d"]:
		_check(FileAccess.get_file_as_string("res://shaders/%s.gdshader" % part).contains("gust_here("),
			"%s: its leaves feel a gust" % part)
