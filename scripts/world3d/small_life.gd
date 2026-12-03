class_name SmallLife
extends RefCounted
## The data of the farm's small life (data/farm_life.json) and where on the farm its things stand: what draws
## butterflies and fireflies (AmbientLife), the rare sights (RareSights), where birds come down to sit (Perches).

const PATH := "res://data/farm_life.json"

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


## Whether the placed thing `o` is one of `rule`'s: its catalog shape in `shapes`, or its id in `ids`.
static func matches(o: Dictionary, rule: Dictionary) -> bool:
	var id := str(o.get("id", ""))
	return id in rule.get("ids", []) or str(Game.item_data(id).get("shape", "")) in rule.get("shapes", [])


## The middle of the placed thing `o`, as (column, row) in tiles.
static func middle(o: Dictionary) -> Vector2:
	var fp := Game.footprint(str(o["id"]))
	return Vector2(int(o["col"]) + fp.x / 2.0, int(o["row"]) + fp.y / 2.0)


## The middles of everything on the farm that is one of `rule`'s.
static func places(rule: Dictionary) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for o: Dictionary in Game.objects:
		if matches(o, rule):
			out.append(middle(o))
	return out
