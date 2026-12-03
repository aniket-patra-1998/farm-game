class_name LightPools
extends Node3D
## The pools of light every fire and lamp on the farm throws on the ground at night (owner, 3 Dec: "the area
## around the bonfire has to be slightly lit ... true for all the items in the farm which have fire"): a
## bonfire's wide, warm, wavering pool, a lamp post's steady one, a ranch arch's lanterns', a yard's lantern posts'.
## What gives light is data: a catalog item's `light` ({"fire": bool, "pools": [[dx, dz, across], ...]}, from its
## footprint's middle in tiles, turned as the item is), and a building's "lanterns" feature (its spots). Pools are
## drawn here, two batches for the whole farm (lamps; fires), not in the models, so a model keeps its own size
## (taps, fitting, its footprint) however far its light reaches. On the night's layer: drawn only after dusk;
## their glow follows the hour with every other light (ModelKit.set_window_glow).

const LANTERN_POOL := 1.2   # how far across a yard's lantern post lights the ground, in tiles
const FEATURE := "lanterns"   # not-ui (BuildingModel's feature of lantern posts)

var _lamps: MultiMeshInstance3D
var _fires: MultiMeshInstance3D
var _dirty := true


func _ready() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	_lamps = _batch(plane, ModelKit.glow_material())
	_fires = _batch(plane, ModelKit.fire_glow_material())
	Game.objects_changed.connect(func() -> void: _dirty = true)
	Game.object_changed.connect(func(uid: int) -> void:   # (in place: a building grown a size gains its lanterns)
		if Game.is_building_item(str(Game.object_by_uid(uid).get("id", ""))):
			_dirty = true)
	Game.farm_opened.connect(func() -> void: _dirty = true)


func _batch(mesh: Mesh, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.layers = ModelKit.NIGHT_LAYER
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _process(_delta: float) -> void:
	if _dirty:
		_dirty = false
		rebuild()


## Lays every pool out again from what stands on the farm now.
func rebuild() -> void:
	var lamps: Array[Transform3D] = []
	var fires: Array[Transform3D] = []
	for o: Dictionary in Game.objects:
		for pool: Array in pools_of(o):
			var across := float(pool[1])
			var xf := Transform3D(Basis.from_scale(Vector3(across, 1.0, across)), pool[0] as Vector3)
			if pool[2]:
				fires.append(xf)
			else:
				lamps.append(xf)
	_fill(_lamps, lamps)
	_fill(_fires, fires)


static func _fill(node: MultiMeshInstance3D, at: Array[Transform3D]) -> void:
	var mm := node.multimesh
	mm.instance_count = at.size()
	for k in at.size():
		mm.set_instance_transform(k, at[k])
	node.visible = not at.is_empty()
	if not at.is_empty():
		var box := AABB(at[0].origin, Vector3.ZERO)
		for xf: Transform3D in at:
			box = box.expand(xf.origin)
		mm.custom_aabb = box.grow(LANTERN_POOL * 2.0 + 2.0)


## The pools of light thing `o` throws, each [its middle on the ground (x, lift, z), how far across, a fire's?]:
## none for most things.
static func pools_of(o: Dictionary) -> Array:
	if o.is_empty() or not o.has("row") or o.get("stray", false):
		return []
	var id := str(o["id"])
	var fp := Game.footprint(id)
	var corner := Vector3(int(o["col"]), ModelKit.GLOW_LIFT, int(o["row"]))
	var middle := corner + Vector3(fp.x / 2.0, 0, fp.y / 2.0)
	var out: Array = []
	var light: Dictionary = Game.item_data(id).get("light", {})
	if not light.is_empty():
		var turn := Basis(Vector3.UP, PI / 2.0 * GameState.turn_of(o))   # (as Objects3D turns the thing itself)
		for p: Array in light.get("pools", []):
			out.append([middle + turn * Vector3(float(p[0]), 0, float(p[1])), float(p[2]), bool(light.get("fire", false))])
	if Game.is_building_item(id) and not Game.under_construction(o):
		for f: Dictionary in BuildingModel.spec(id, int(o.get("level", 1))).get("features", []):
			if str(f.get("type", "")) == FEATURE:
				for at: Array in f.get("spots", BuildingModel.LAMP_SPOTS):
					out.append([corner + Vector3(float(at[0]) * fp.x, 0, float(at[1]) * fp.y), LANTERN_POOL, false])
	return out
