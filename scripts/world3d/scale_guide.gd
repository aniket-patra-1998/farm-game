class_name ScaleGuide
extends RefCounted
## How big things are against each other. Every model is built on its own, so nothing else stops a flower
## standing as tall as a tree. This builds an item's model, measures how tall it really stands (in tiles),
## and compares it with the range its class should have (data/scale_guide.json), the same way for everything.


const DATA := "res://data/scale_guide.json"
const PICTURE_LOOK := 7   # the look an item's picture shows (of Instancer.VARIANTS)

static var _ranges := {}
static var _factors := {}
static var _decor := {}
static var _animals := {}   # the data's `animals`
static var _stands := {}
static var _measured := {}   # item id -> its measured height (building a model to measure it takes ~20 ms)
static var _all := {}        # the whole data file, read once


## The data file, read once.
static func _data() -> Dictionary:
	if _all.is_empty():
		_all = DataFile.read(DATA)
	return _all


## The farmer's height in tiles: the scale bible's unit (data/scale_guide.json `farmer`).
static func farmer() -> float:
	return float(_data().get("farmer", 0.7))


## How tall `what` stands on the scale bible, in tiles (`bible`: a door, a vehicle, a lamp post...).
static func bible(what: String) -> float:
	return float((_data()["bible"] as Dictionary)[what]) * farmer()


## Vehicle `id`'s size against its sheet, so it stands the bible's vehicle height (data: `vehicles`).
static func vehicle_size(id: String) -> float:
	return float((_data()["vehicles"] as Dictionary).get(id, 1.0))


## What to multiply an item's size by so it stands within its kind's range (1.0 when it already does, or its
## kind has no range). Measured once per item and kept.
static func factor(id: String) -> float:
	if _factors.has(id):
		return _factors[id]
	var f := 1.0
	var it := Game.item_data(id)
	if str(it.get("kind", "")) == "tree" and TreeSpec.stands_by_itself(it):
		_factors[id] = f   # built to stand within its range (TreeModel), so not built here just to be measured
		return f
	var range_of: Array = _heights().get(str(it.get("kind", "")), [])
	if range_of.size() == 2:
		var h := height_of(id)
		if h > 0.0:
			f = clampf(h, float(range_of[0]), float(range_of[1])) / h
	_factors[id] = f
	return f


## How tall a kind is built to stand, in tiles (the data's `stand`, else the lowest of its range, else 0): trees
## reach it with their trunks.
static func lowest(kind: String) -> float:
	if _stands.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		_stands = (parsed as Dictionary).get("stand", {}) if parsed is Dictionary else {}
		_stands[""] = 0.0      # read once, even when the data has none
	if _stands.has(kind):
		return float(_stands[kind])
	var range_of: Array = _heights().get(kind, [])
	return float(range_of[0]) if range_of.size() == 2 else 0.0


## How much bigger a decoration is drawn than it is modelled (1.0 for anything with no entry and no default).
static func decor_scale(id: String) -> float:
	if _decor.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		_decor = (parsed as Dictionary).get("decor", {}) if parsed is Dictionary else {}
		if _decor.is_empty():
			_decor = {"default": 1.0}
	return float((_decor.get("ids", {}) as Dictionary).get(id, _decor.get("default", 1.0)))


## How big an animal is drawn against its file, on the open farm (the data's `animals`: its own size if it
## has one, else `default` times its catalog family's share, `families`, and a young one `young` of that; 1.0
## with no data).
static func animal_scale(id: String) -> float:
	var sizes := _animal_sizes()
	var own: Dictionary = sizes.get("ids", {})
	id = Game.limited.kind_of(id)   # (a special type is as big as its plain animal)
	if own.has(id):
		return float(own[id])
	var it := Game.item_data(id)
	var family := str(it.get("family", ""))
	var young := float(sizes.get("young", 1.0)) if bool(it.get("young", false)) else 1.0   # (a calf: a share of a cow)
	return float(sizes.get("default", 1.0)) * float((sizes.get("families", {}) as Dictionary).get(family, 1.0)) * young


## ..and in a building's yard, against that (`yard_ids`, else `yard`).
static func yard_scale(id: String) -> float:
	var sizes := _animal_sizes()
	return float((sizes.get("yard_ids", {}) as Dictionary).get(id, sizes.get("yard", 1.0)))


## ..and a wild animal in its own home (the Zoo, the Winter and the Savanna Habitat), against its size on the open farm
## (`home_ids`, of `animal_scale`; else its whole size): the biggest are a little smaller there, to walk under
## its porch and round its lake.
static func home_scale(id: String) -> float:
	return float((_animal_sizes().get("home_ids", {}) as Dictionary).get(Game.limited.kind_of(id), 1.0))


## Whether animal `id` has a size of its own, not its family's share.
static func has_own_size(id: String) -> bool:
	return (_animal_sizes().get("ids", {}) as Dictionary).has(Game.limited.kind_of(id))


static func _animal_sizes() -> Dictionary:
	if _animals.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		_animals = (parsed as Dictionary).get("animals", {}) if parsed is Dictionary else {}
		if _animals.is_empty():
			_animals = {"default": 1.0}
	return _animals


static func _heights() -> Dictionary:
	if _ranges.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		_ranges = (parsed as Dictionary).get("heights", {}) if parsed is Dictionary else {"": []}
	return _ranges


## An item's real height in tiles: its model built as the farm builds it and measured (0 if it has no model).
static func height_of(id: String) -> float:
	if _measured.has(id):
		return _measured[id]   # (TreeLife asks for every leaf that falls: built each time, it froze the farm)
	# Always measured at full detail, so a crowd being built (which lowers it) never changes what an item measures.
	var detail := ModelKit.detail
	ModelKit.detail = 1.0
	var node := model_of(id)
	ModelKit.detail = detail
	if node == null:
		return 0.0
	var h := _top(node, Transform3D.IDENTITY)
	node.free()
	_measured[id] = maxf(h, 0.0)
	return _measured[id]


static func model_of(id: String) -> Node3D:
	var it := Game.item_data(id)
	var fp := Game.footprint(id)
	var mid := Vector3(fp.x / 2.0, 0, fp.y / 2.0)
	match str(it.get("kind", "")):
		"animal":
			var a := Animal3D.create(it, null, mid)
			a.update(0.016)
			return a
		"tree":   # (at full size, as the guide measures it: a tree's picture is of its file, ItemIcons)
			var t := Node3D.new()
			TreeSpec.builder().build_at(t, mid, it, 1.0, true, PICTURE_LOOK)
			return ModelKit.bake(t)
		"vehicle":
			return Builders.vehicle().build(it, false)
		"decor":
			return Objects3D.decor_look(id, PICTURE_LOOK, "")   # (the farm's shared looks: built once)
		"bloom":
			return PaintedBloom.picture_card(id, PaintedCrops.facing())
		"young":
			return Builders.young().build(it, {"id": id, "uid": 7, "fed": 4}, 0.5)
		"building", "barn", "crafting":
			return Objects3D.building_look(id, Game.max_level(id))
	return null


## The highest point of everything under `node`, in its parent's space.
static func _top(node: Node3D, to_parent: Transform3D) -> float:
	var t := to_parent * node.transform
	var top := -INF
	var drawn := (node is MeshInstance3D and (node as MeshInstance3D).mesh != null) \
		or (node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null)
	if drawn:
		var b := t * (node as VisualInstance3D).get_aabb()
		top = b.position.y + b.size.y
	for c in node.get_children():
		if c is Node3D:
			top = maxf(top, _top(c, t))
	return top
