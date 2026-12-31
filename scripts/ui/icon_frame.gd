class_name IconFrame
extends RefCounted
## From where an item's model is seen in its picture (data/icon_frames.json; the owner's pick C, 30 Dec): an animal by
## its head alone, found by which points of it move when it looks round, everything else whole. Whatever its size, it
## fills the picture.

const DATA := "res://data/icon_frames.json"
const LOOKS := "look_left"    # not-ui (the move that turns an animal's head)
const HEAD_MOVES := 0.42      # a point of it moved this share of the most is its head, not its neck
const ROOM := 1.06            # air left round a thing shown whole

static var _data := {}

var portrait := false
var basis := Basis.IDENTITY   # the camera's
var middle := Vector3.ZERO    # what it looks at
var size := 1.0               # how much it sees, in tiles


## What the data says of item `id` ({}: this kind of thing is not photographed, it has a drawn picture).
static func rule_of(id: String) -> Dictionary:
	if _data.is_empty():
		_data = DataFile.read(DATA)
	var it := Game.item_data(id)
	var out: Dictionary = (_data["kinds"] as Dictionary).get(str(it.get("kind", "")), {})
	if out.is_empty():
		return out
	out = out.duplicate()
	out.merge((_data["families"] as Dictionary).get(str(it.get("family", "")), {}), true)
	out.merge((_data["ids"] as Dictionary).get(Game.limited.kind_of(id), {}), true)
	return out


## The frame of `model` (in the tree), item `id`'s, by `rule`.
static func of(model: Node3D, rule: Dictionary) -> IconFrame:
	var out := IconFrame.new()
	out.basis = Basis.from_euler(Vector3(-deg_to_rad(float(rule["down"])), deg_to_rad(float(rule["turn"])), 0.0))
	var points := PackedVector3Array()
	if rule.get("portrait", false):
		points = _head(model)
		out.portrait = not points.is_empty()
	if points.is_empty():
		points = _whole(model)
	var low := Vector2.INF
	var high := -Vector2.INF
	var seen := out.basis.inverse()
	for p in points:
		var at := seen * p
		low = low.min(Vector2(at.x, at.y))
		high = high.max(Vector2(at.x, at.y))
	var wide := high - low
	var mid := (low + high) / 2.0 + Vector2(float(rule.get("right", 0.0)), float(rule.get("up", 0.0))) * wide
	out.middle = out.basis * Vector3(mid.x, mid.y, 0.0)
	var air := float(rule.get("face", 1.0)) if out.portrait else float(rule.get("room", ROOM))
	out.size = maxf(maxf(wide.x, wide.y), 0.05) * air
	return out


## The points of an animal's head as it stands (none: a file without that move).
static func _head(model: Node3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):   # not-ui
		var moves := AnimalBones.moves_of(mi)
		var k := moves.names.find(LOOKS) if moves != null else -1
		if k < 0:
			continue
		var to := model.transform * ModelKit.relative(model, mi)
		var stands := PackedVector3Array()
		var goes := PackedFloat32Array()
		var most := 0.0
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			for i in at.size():
				var rest := moves.moved(at[i], bones, weights, i * 4, -1)
				var far := rest.distance_to(moves.moved(at[i], bones, weights, i * 4, k))
				stands.append(to * rest)
				goes.append(far)
				most = maxf(most, far)
		for i in stands.size():
			if goes[i] >= most * HEAD_MOVES:
				out.append(stands[i])
	return out


static func _whole(model: Node3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for g: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):   # not-ui
		if not g.is_visible_in_tree() or ModelKit.is_shade(g):
			continue
		var mi := g as MeshInstance3D
		var box := AnimalBones.box_of(mi) if mi != null and AnimalBones.moves_of(mi) != null else g.get_aabb()
		var to := model.transform * ModelKit.relative(model, g)
		for corner in 8:
			out.append(to * box.get_endpoint(corner))
	return out
