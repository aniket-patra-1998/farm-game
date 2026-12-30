class_name Habitat
extends RefCounted
## The homes of wild animals as they are drawn and lived in: which kit builds each and who runs its animals, by the
## `habitat` of its record in data/building_models.json. A new habitat is a row here, a kit and, when its animals do
## more than a Zoo's, a life (docs/PIPELINE.md, "A new habitat"); nothing else asks which habitat a home is.
## A kit has: FEATURES and `feature(ctx, f)` (its parts of the model, for BuildingModel), `rooms(s, fp)` (open rooms, as
## `places` makes them), `doorstep(s, fp)` (where the "z z z" rises at night) and `growing(s, fp)` (what the yard
## stands: its trees).

static var _kits := {"zoo": ZooKit, "ice": PolarKit, "savanna": SavannaKit}        # not-ui (the records' `habitat`)
static var _lives := {"zoo": ZooLife, "ice": IceLife, "savanna": SavannaLife}     # not-ui


## Part `f` of a building's model, when it is one of a habitat's: whether it was.
static func feature(ctx: Dictionary, f: Dictionary) -> bool:
	return _kits.values().any(func(kit: GDScript) -> bool: return kit.feature(ctx, f))


## Every kind of part there is.
static func features() -> Array[String]:
	var out: Array[String] = []
	for kit: GDScript in _kits.values():
		out.append_array(kit.FEATURES)
	return out


## The habitats there are: what a record's `habitat` may be.
static func kinds() -> Array:
	return _kits.keys()


## Whether record `s` is a habitat's.
static func is_one(s: Dictionary) -> bool:
	return s.has("habitat")


## How the animals of the home `s` go about (null for any other building).
static func life_of(s: Dictionary) -> ZooLife:
	return _lives[s["habitat"]].new() if is_one(s) else null


## The rooms of the home of record `s` on a plot of `fp` (`places`), none but a duck house's for another
## building.
static func rooms(s: Dictionary, fp: Vector2i) -> Array[Dictionary]:
	if is_one(s):
		return _kits[s["habitat"]].rooms(s, fp)
	var lodge := ZooKit.of(s, "duck_lodge")
	if not lodge.is_empty():
		return DuckLodge.rooms(lodge, fp)
	return []


## Where the "z z z" rises at night (Vector3.INF for another building).
static func doorstep(s: Dictionary, fp: Vector2i) -> Vector3:
	return _kits[s["habitat"]].doorstep(s, fp) if is_one(s) else Vector3.INF


## What its yard stands: {"at" (where each tree of a look stands), "key", "build" (its model, for Instancer) and
## "whole" (stood as it is, not in a batch)}, none for another building.
static func growing(s: Dictionary, fp: Vector2i) -> Array[Dictionary]:
	if is_one(s):
		return _kits[s["habitat"]].growing(s, fp)
	if s.has("wood"):   # (another home with trees of its own: the Duck Pond's)
		return ZooKit.trees_of(s)
	return []


## The house's middle, its ends (each `edge` in) and its front wall, in tiles on its plot.
static func measures(s: Dictionary, fp: Vector2i, edge: float) -> Dictionary:
	var body: Dictionary = s["body"]
	var mid := float(body["at"][0]) * fp.x
	var half_w := float(body["w"]) * fp.x / 2.0
	return {"mid": mid, "left": mid - half_w + edge, "right": mid + half_w - edge, "eave": float(body["h"]),
		"front": (float(body["at"][1]) + float(body["d"]) / 2.0) * fp.y}


## A house's open rooms, the left stall, the right one, then the lofts over them: {"at": the middle of its open
## front, on its floor, "leaf": its half door's height, "loft": bool, "wide": from side to side, "tall": how high it is
## inside (INF: not said)}. `m`: the house's `measures`; `stall`: {"half" (from the middle to it), "deep",
## "leaf", "tall"}; `loft`, {} for none: {"along" (from the middle), "up" (its floor), "half", "deep", "leaf", "tall"}.
static func places(m: Dictionary, stall: Dictionary, loft: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for side: float in [-1.0, 1.0]:
		var end: float = m["left"] if side < 0.0 else m["right"]
		var post: float = float(m["mid"]) + side * float(stall["half"])
		out.append({"at": Vector3((end + post) / 2.0, BuildingSpec.PLINTH + ZooKit.FLOOR,
			float(m["front"]) + float(stall["deep"])), "leaf": stall["leaf"], "loft": false,
			"wide": absf(end - post), "tall": stall.get("tall", INF)})
	if not loft.is_empty():
		for side: float in [-1.0, 1.0]:
			out.append({"at": Vector3(float(m["mid"]) + side * float(loft["along"]), float(loft["up"]) + ZooKit.FLOOR,
				float(m["front"]) + float(loft["deep"])), "leaf": loft["leaf"], "loft": true, "wide": float(loft["half"]) * 2.0,
				"tall": loft.get("tall", INF)})
	return out
