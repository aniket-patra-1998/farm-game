extends Node
## Makes each licensed look of data/pack_looks.json into art/licensed/<id>.scn (docs/ASSETS.md, "Licensed models"):
## the pack's model, its pieces coloured by our rules in our paint (its lantern glass the kit's live glass), sized
## to the decoration it is a variant of, merged to one draw a material, held to the budget. The pack file is read
## from --fbx=<path> (default tools/_lowpoly/farm02.fbx, git-ignored); nothing it writes is ever in git.
## Run: godot --headless --path . res://tools/pack_import.tscn [-- --fbx=res://... --only=stone_well]

const LOOKS := "res://data/pack_looks.json"
const OUT := "res://art/licensed"
const FBX := "res://tools/_lowpoly/farm02.fbx"
const TILE_BUDGET := 2500     # triangles a tile of footprint, as the decoration budget (data/assets.json)..
const MOST := 15000           # ..up to a building's
const WELD := 0.0005          # corners nearer than this are one (a piece is triangles joined through corners)

const WELL_STONES := 12        # stones to a course of a mended well (mend_well), and the triangles they take
const WELL_TRIS := 200
const WELL_COURSES := 2
const WELL_WALL := Vector2(0.12, 0.25)   # from its step to under its rim
const WHITE := Color("#f2ece2")
const STONE := Color("#8f8b84")
const WOOD := Color("#8c5d36")
const DARK_WOOD := Color("#5b3d27")
const IRON := Color("#3a3a3e")


func _ready() -> void:
	var fbx := FBX
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fbx="):
			fbx = a.trim_prefix("--fbx=")
		elif a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	if not ResourceLoader.exists(fbx):
		printerr("pack_import: no pack file at %s (the original download, kept out of git)" % fbx)
		get_tree().quit(1)
		return
	var src: Node = (load(fbx) as PackedScene).instantiate()
	var holder: Node3D = src.get_child(0) if src.get_child_count() == 1 else src
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var looks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LOOKS))["looks"]
	var failed := 0
	for id: String in looks:
		if only != "" and id != only:
			continue
		var made := _make(holder, id, looks[id])
		if made.is_empty():
			failed += 1
			continue
		print("pack_import: %s <- %s, %d triangles, %d draws (budget %d)" % [id, looks[id]["pack"], made["tris"],
			made["draws"], made["budget"]])
		if made["tris"] > made["budget"]:
			printerr("pack_import: %s is over its budget" % id)
			failed += 1
	src.free()
	get_tree().quit(1 if failed > 0 else 0)


## One look: built, sized, merged, checked and saved. {} when it could not be made.
func _make(holder: Node3D, id: String, look: Dictionary) -> Dictionary:
	var item := Game.item_data(id)
	if item.is_empty():
		printerr("pack_import: %s is not in the catalog" % id)
		return {}
	var orig: Node3D = holder.get_node_or_null(str(look["pack"]))
	if orig == null:
		printerr("pack_import: the pack has no %s" % look["pack"])
		return {}
	var mi: MeshInstance3D = orig if orig is MeshInstance3D else orig.find_children("*", "MeshInstance3D", true,
		false)[0]
	var xf: Transform3D = holder.transform * orig.transform * (mi.transform if mi != orig else Transform3D.IDENTITY)
	var arr: Array = mi.mesh.surface_get_arrays(0)
	var v := PackedVector3Array()
	for p: Vector3 in arr[Mesh.ARRAY_VERTEX]:
		v.append(xf * p)
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var box := AABB(v[0], Vector3.ZERO)
	for p in v:
		box = box.expand(p)
	var k := _scale(item, look, box)
	for i in v.size():   # (in tiles, standing on y = 0 round its middle)
		v[i] = (v[i] - Vector3(box.get_center().x, box.position.y, box.get_center().z)) * k
	var h := box.size.y * k
	var paint: Dictionary = look["paint"]
	var by_material := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	for piece: Array in _pieces(v, idx):
		var mat := _material(paint, v, idx, piece, h, rng)
		if not by_material.has(mat):
			by_material[mat] = []
		(by_material[mat] as Array).append_array(piece)
	var root := Node3D.new()
	root.name = id
	for mat: Material in by_material:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t: int in by_material[mat]:
			var n := (v[idx[t + 2]] - v[idx[t]]).cross(v[idx[t + 1]] - v[idx[t]]).normalized()   # (Godot: clockwise)
			for j in 3:
				st.set_normal(n)
				st.add_vertex(v[idx[t + j]])
		st.index()   # (shared corners: smaller, and what the simplifier works on)
		var part := MeshInstance3D.new()
		part.mesh = st.commit()
		part.mesh.surface_set_material(0, mat)
		root.add_child(part)
	var fp := Game.footprint(id)
	var budget := mini(TILE_BUDGET * fp.x * fp.y, MOST)
	if str(paint["kind"]) == "well":
		_simplify(root, budget - WELL_TRIS)
		mend_well(root)
	else:
		_simplify(root, budget)
	var baked := ModelKit.bake(root)
	var cost := _cost(baked)
	cost["budget"] = budget
	for c in baked.find_children("*", "", true, false):
		c.owner = baked
	var packed := PackedScene.new()
	packed.pack(baked)
	var err := ResourceSaver.save(packed, "%s/%s.scn" % [OUT, id])
	baked.free()
	if err != OK:
		printerr("pack_import: could not save %s (%s)" % [id, error_string(err)])
		return {}
	return cost


## A well's ring of stones made whole: the simplifier drops some of them, and one saw the grass through its wall. Its
## wall between its step and its rim is laid anew, whole, with dark water in it; what lies flat on the ground, which
## nobody sees, goes too.
static func mend_well(root: Node3D) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var arrays := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var kept := PackedInt32Array()
		var all: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for t in range(0, all.size(), 3):
			var three := [v[all[t]], v[all[t + 1]], v[all[t + 2]]]
			var on_ground := three.all(func(p: Vector3) -> bool: return p.y <= 0.005)
			var in_wall := three.all(func(p: Vector3) -> bool:
				return p.y >= WELL_WALL.x - 0.01 and p.y <= WELL_WALL.y + 0.005 and Vector2(p.x, p.z).length() < 0.33)
			if not on_ground and not in_wall:
				kept.append_array(all.slice(t, t + 3))
		if kept.is_empty() or kept.size() == all.size():
			continue
		arrays[Mesh.ARRAY_INDEX] = kept
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, mi.mesh.surface_get_material(0))
		mi.mesh = mesh
	var stones := [STONE, STONE.darkened(0.1), STONE.darkened(0.18)]
	for course in WELL_COURSES:
		var low := Vector3.UP * lerpf(WELL_WALL.x - 0.02, WELL_WALL.y + 0.05, float(course) / WELL_COURSES)
		var high := Vector3.UP * lerpf(WELL_WALL.x - 0.02, WELL_WALL.y + 0.05, float(course + 1) / WELL_COURSES)
		for k in WELL_STONES:
			var from := TAU * (k + 0.5 * (course % 2)) / WELL_STONES
			var to := from + TAU / WELL_STONES
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for side: Array in [[0.298, 1.0], [0.2, -1.0]]:
				var a := Vector3(cos(from), 0, sin(from)) * float(side[0])
				var b := Vector3(cos(to), 0, sin(to)) * float(side[0])
				var out := ((a + b) * float(side[1])).normalized()
				var quad := [a + low, a + high, b + high, a + low, b + high, b + low]
				if float(side[1]) > 0.0:
					quad.reverse()
				for p: Vector3 in quad:
					st.set_normal(out)
					st.add_vertex(p)
			var part := MeshInstance3D.new()
			part.mesh = st.commit()
			part.mesh.surface_set_material(0, ModelKit.paint(stones[(k * 7 + course * 5) % 3]))
			root.add_child(part)
	ModelKit.cylinder(root, Vector3(0, 0.12, 0), 0.21, 0.01, ModelKit.paint(Color("#2f4650")), -1.0, 12)


## Over its budget (a well of many separate stones): the heaviest part (one colour's pieces) is simplified first,
## with Godot's own mesh simplifier (the levels of detail it makes), one level at a time, until the whole fits; thin
## parts (a roof, a post) are left as they are.
func _simplify(root: Node, budget: int) -> void:
	var done := {}   # (parts simplified as far as they go)
	for step in 40:
		var parts: Array = root.find_children("*", "MeshInstance3D", true, false)
		var total := 0
		var heaviest: MeshInstance3D = null
		for m: MeshInstance3D in parts:
			var t := _tris(m.mesh)
			total += t
			if not done.has(m) and (heaviest == null or t > _tris(heaviest.mesh)):
				heaviest = m
		if total <= budget or heaviest == null:
			return
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, heaviest.mesh.surface_get_arrays(0), [], {},
			heaviest.mesh.surface_get_material(0))
		im.generate_lods(25.0, 60.0, [])
		if im.get_surface_lod_count(0) == 0:
			done[heaviest] = true
			continue
		var need := _tris(heaviest.mesh) - (total - budget)
		var level := 0
		while level < im.get_surface_lod_count(0) - 1 and im.get_surface_lod_indices(0, level).size() / 3 > need:
			level += 1
		var arrays := im.get_surface_arrays(0)
		arrays[Mesh.ARRAY_INDEX] = im.get_surface_lod_indices(0, level)
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, im.get_surface_material(0))
		if _tris(mesh) >= _tris(heaviest.mesh):
			done[heaviest] = true
			continue
		heaviest.mesh = mesh


func _tris(mesh: Mesh) -> int:
	var a: Array = mesh.surface_get_arrays(0)
	return ((a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if a[Mesh.ARRAY_INDEX] != null else
		(a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3


## How much to scale the pack's metres: to fit the footprint (`plot`, a share of it), or to stand `height` times as
## tall as the decoration it is a variant of.
func _scale(item: Dictionary, look: Dictionary, box: AABB) -> float:
	var size: Dictionary = look["size"]
	if size.has("plot"):
		var fp := Game.footprint(str(item["id"]))
		return float(maxi(fp.x, fp.y)) * float(size["plot"]) / maxf(box.size.x, box.size.z)
	var ref := Objects3D.decor_built(str(item["fallback"]))
	var tall := _height(ref)
	ref.free()
	return tall * float(size["height"]) / box.size.y


func _height(n: Node) -> float:
	var top := 0.0
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = m.transform * m.mesh.get_aabb()
		var p := m.get_parent()
		while p != null and p != n and p is Node3D:
			b = (p as Node3D).transform * b
			p = p.get_parent()
		top = maxf(top, b.end.y)
	return top


## The model's pieces: its triangles (by their first index) grouped by the corners they share.
func _pieces(v: PackedVector3Array, idx: PackedInt32Array) -> Array:
	var rep := {}
	var parent: Array = range(v.size())
	for i in v.size():
		var key := v[i].snapped(Vector3.ONE * WELD)
		if rep.has(key):
			parent[i] = rep[key]
		else:
			rep[key] = i
	for t in range(0, idx.size(), 3):
		var a := _root(parent, idx[t])
		for j in [1, 2]:
			var b := _root(parent, idx[t + j])
			if a != b:
				parent[b] = a
	var groups := {}
	for t in range(0, idx.size(), 3):
		var r := _root(parent, idx[t])
		if not groups.has(r):
			groups[r] = []
		(groups[r] as Array).append(t)
	return groups.values()


func _root(parent: Array, x: int) -> int:
	while parent[x] != x:
		parent[x] = parent[parent[x]]
		x = parent[x]
	return x


## A piece's material, from its size, its place and which way its biggest faces look (the paint's `kind`).
func _material(paint: Dictionary, v: PackedVector3Array, idx: PackedInt32Array, tris: Array, h: float,
		rng: RandomNumberGenerator) -> Material:
	var box := AABB(v[idx[tris[0]]], Vector3.ZERO)
	var sloped := 0.0
	var upright := 0.0
	var flat := 0.0
	for t: int in tris:
		for j in 3:
			box = box.expand(v[idx[t + j]])
		var c := (v[idx[t + 1]] - v[idx[t]]).cross(v[idx[t + 2]] - v[idx[t]])
		var ny := absf(c.normalized().y) if c.length() > 0.0 else 0.0
		if ny > 0.97:
			flat += c.length()
		elif ny > 0.25:
			sloped += c.length()
		else:
			upright += c.length()
	var dims := [box.size.x, box.size.y, box.size.z]
	dims.sort()
	var thin: bool = dims[0] < 0.3 * dims[1]
	var mid := box.get_center().y / h
	var tone := func(col: Color, amount: float) -> Material:   # (three shades of a colour, not endless ones)
		return ModelKit.paint(col.darkened(float(rng.randi_range(0, 2)) / 2.0 * amount))
	match str(paint["kind"]):
		"house":
			var wall := Color(str(paint["wall"]))
			var roof := Color(str(paint["roof"]))
			if sloped > upright and sloped > flat and box.position.y > 0.2 * h:
				return tone.call(roof, 0.08)   # (any roof: the main one, a porch's, a dormer's)
			if flat > upright and thin and box.position.y > 0.3 * h:
				return tone.call(roof, 0.08)   # (a near-flat roof: a porch's, a pavilion's)
			if dims[0] > 0.2 * h:
				return ModelKit.paint(wall)   # (a hull: the walls)
			if box.end.y < 0.12 * h and flat >= upright:
				return tone.call(WOOD, 0.08)   # (porch floors and steps)
			if thin and upright > sloped + flat and dims[1] > 0.05 * h:
				return ModelKit.paint(wall)   # (a dormer's or a wing's own wall)
			return ModelKit.paint(WHITE)
		"well":
			if box.end.y < 0.45 * h:
				return tone.call(STONE, 0.12)   # (its ring of stones, each a piece of its own)
			if sloped > upright and mid > 0.6:
				return ModelKit.paint(Color(str(paint["roof"])))
			return tone.call(WOOD, 0.06)
		"lamp":
			if mid > 0.75 and dims[1] > 0.04 * h and tris.size() > 20:
				return ModelKit.glass()   # (the lantern: lit at night as every window is)
			return ModelKit.paint(IRON)
		"barrel":
			if dims[0] < 0.12 * h and box.size.y < 0.15 * h:
				return ModelKit.paint(IRON)
			return tone.call(Color("#8a5a34"), 0.1)
		"drum":
			if box.size.y < 0.12 * h:
				return ModelKit.paint(Color("#2f3b34"))
			return ModelKit.paint(Color("#4f6b5a"))
	if tris.size() > 40 and thin and dims[1] > 0.25 * h:
		return ModelKit.paint(DARK_WOOD)   # (a wheel)
	return tone.call(WOOD, 0.08)


func _cost(n: Node) -> Dictionary:
	var tris := 0
	var draws := 0
	for g: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for s in g.mesh.get_surface_count():
			var a: Array = g.mesh.surface_get_arrays(s)
			var ix = a[Mesh.ARRAY_INDEX]
			tris += (ix.size() if ix != null else a[Mesh.ARRAY_VERTEX].size()) / 3
			draws += 1
	return {"tris": tris, "draws": draws}
