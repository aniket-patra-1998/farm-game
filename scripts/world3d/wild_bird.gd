class_name WildBird
extends RefCounted
## The farm's wild birds (owner, 17 Dec: the old ones were "very poorly drawn"): songbirds made by the animal tool
## on the template the chickens and ducks come from (tools/animal_art, families/bird.py `_S`), with the farm
## animals' face. Drawn as plain meshes, never as boned animals: each kind's file is posed once here, on the
## processor, into a still mesh made in code (wings folded, and wings up for a flying bird's beat), so a decoration
## holding one is plain geometry like the rest of it (it merges, is kept by ModelStore and loads back with nothing
## of the file in it). The songbirds of 9 Dec went in as boned animals inside decorations and were taken out the
## same day: the game closed on the owner's phone (docs/NEXT.md). Their files are always in the app (data/assets.json
## `in_app`); without one, `make` gives null and the caller draws its own bird.
## Who uses it: Perches (birds coming down to sit) and the birdhouse, birdbath and scarecrow (DecorModel).

const KINDS: Array[String] = ["sparrow", "robin", "bluebird", "cardinal", "goldfinch"]   # not-ui (kinds' ids)
const OTHERS: Array[String] = ["blackbird", "hummingbird"]   # not-ui (the scarecrow's crow; a hummingbird's file)
const WINGS := "wing_flap"   # not-ui (the move's name in the file)

static var _made := {}   # "kind/open" -> its mesh, a beak-to-tail length of one, feet at 0 (null: no file)


## A bird of `kind`, `long` tiles from beak to tail, its feet at the origin, facing +X; `open`: its wings up.
## Null when the kind's file is missing.
static func make(kind: String, long: float, open := false) -> MeshInstance3D:
	var shape := mesh(kind, open)
	if shape == null:
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = shape
	mi.scale = Vector3.ONE * long
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # (a bird's shadow is a dot: not worth a pass)
	return mi


## Any one of KINDS, by `rng`.
static func any_kind(rng: RandomNumberGenerator) -> String:
	return KINDS[rng.randi() % KINDS.size()]


## The still mesh of `kind` (made once, shared): a beak-to-tail length of one, feet at y 0, centred, facing +X.
static func mesh(kind: String, open := false) -> ArrayMesh:
	var key := "%s/%s" % [kind, open]
	if not _made.has(key):
		_made["%s/false" % kind] = null
		_made["%s/true" % kind] = null
		var rest := _posed(kind, false)
		if not rest.is_empty() and (rest[1] as AABB).size.x > 0.0:
			var box: AABB = rest[1]
			# (both poses fitted by the folded bird's box, so a beat does not change its size or place)
			var fit := Transform3D(Basis.from_scale(Vector3.ONE / box.size.x),
				-Vector3(box.get_center().x, box.position.y, box.get_center().z) / box.size.x)
			_made["%s/false" % kind] = _moved(rest[0], fit)
			var up := _posed(kind, true)
			_made["%s/true" % kind] = _moved(up[0], fit) if not up.is_empty() else _made["%s/false" % kind]
	return _made[key]


## The kind's file posed (rest, or wings up) into plain arrays, each point where its bones put it and no bones
## left: [its mesh, its box], or [] when there is no file.
static func _posed(kind: String, open: bool) -> Array:
	var model := AssetRegistry.instance(kind)
	if model == null:
		return []
	var found := model.find_children("*", "MeshInstance3D", true, false)   # not-ui (a class)
	var mi := found.front() as MeshInstance3D if not found.is_empty() else null
	var bones := AnimalBones.of(mi) if mi != null and mi.mesh != null else null
	if bones == null:
		model.free()
		return []
	var wings := bones.index(WINGS)
	if open and wings >= 0:
		bones.want(wings, 1.0)
	var at := bones.places()
	var place := ModelKit.relative(model, mi)
	var out := ArrayMesh.new()
	var box := AABB()
	var first := true
	for s in mi.mesh.get_surface_count():
		var arrays := mi.mesh.surface_get_arrays(s)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var follows: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var each := follows.size() / maxi(points.size(), 1)
		for i in points.size():
			var p := Vector3.ZERO
			var n := Vector3.ZERO
			for j in each:
				var w := weights[i * each + j]
				if w <= 0.0:
					continue
				var o := follows[i * each + j] * AnimalBones.AXES
				var t := Transform3D(at[o], at[o + 1], at[o + 2], at[o + 3])
				p += t * points[i] * w
				n += t.basis * normals[i] * w
			points[i] = place * p
			normals[i] = (place.basis * n).normalized()
			box = AABB(points[i], Vector3.ZERO) if first else box.expand(points[i])
			first = false
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_BONES] = null
		arrays[Mesh.ARRAY_CUSTOM0] = null   # (nor where its coat lies: AssetRegistry.NAMED)
		arrays[Mesh.ARRAY_WEIGHTS] = null
		arrays[Mesh.ARRAY_TANGENT] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(s, mi.get_active_material(s))
	model.free()
	return [out, box]


## `m` with every point moved by `by` (normals turned with it).
static func _moved(m: ArrayMesh, by: Transform3D) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in m.get_surface_count():
		var arrays := m.surface_get_arrays(s)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for i in points.size():
			points[i] = by * points[i]
			normals[i] = (by.basis * normals[i]).normalized()
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(s, m.surface_get_material(s))
	return out
