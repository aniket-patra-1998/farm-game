class_name Linking
extends RefCounted
## Which pieces join their neighbours into one structure (fences, hedges, walls, paths), read from
## data/linking.json. A group is named after the catalog `shape` its pieces share.

const PATH := "res://data/linking.json"

static var _groups: Dictionary = {}


static func _load() -> void:
	if not _groups.is_empty():
		return
	_groups = DataFile.read(PATH).get("groups", {})


## The group a catalog shape belongs to ("" when its pieces don't join).
static func group_of_shape(shape: String) -> String:
	_load()
	return shape if _groups.has(shape) else ""


static func groups() -> Array:
	_load()
	return _groups.keys()


## Whether a piece of group `a` connects to a neighbouring piece of group `b`.
static func joins(a: String, b: String) -> bool:
	_load()
	return b in (_groups.get(a, {}) as Dictionary).get("joins", [])


## Whether a run of `group` reaches up to something of catalog `shape` that is no piece of a run (an arch).
static func meets(group: String, shape: String) -> bool:
	_load()
	return shape in (_groups.get(group, {}) as Dictionary).get("meets", [])


## Whether runs reach up to things of catalog `shape`: such a thing stands out to its tile's edges, as the
## pieces of a run do, where everything else keeps inside its tile's border.
static func is_met(shape: String) -> bool:
	_load()
	for group: String in _groups:
		if meets(group, shape):
			return true
	return false


static func setting(group: String, key: String, fallback := 0.0) -> float:
	_load()
	return float((_groups.get(group, {}) as Dictionary).get(key, fallback))
