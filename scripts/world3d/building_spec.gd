class_name BuildingSpec
extends RefCounted
## What a building is, from data/building_models.json, without building it: its description at a size, what it
## takes up on its footprint, where its yard's things and troughs stand, and the names its parts carry. The farm
## asks these every sync; BuildingModel (loaded by path, only when a look has to be built) builds the model.
## Kept apart so a phone's start does not compile the builders (docs/PERF_RUN.md, the start).

const PLINTH := 0.13         # a building's stone footing stands this high
const STALL_TALL := 0.56     # a stall door's frame, when its record does not say; its lower leaf's share of that
const STALL_LEAF := 0.54
const LAMP_SPOTS := [[0.95, 0.07], [0.06, 0.94]]   # where a yard's lantern posts stand (shares of its ground)
const PATH := "res://data/building_models.json"
const MODEL := "res://scripts/world3d/building_model.gd"   # the builders, loaded when first asked for (`model`)
const FOOT_OUT := 0.085      # a building's stone footing is this much wider than its walls (BuildingModel.PLINTH)
const WINDOWS := &"window_spots"   # meta on a marker child: the windows animals can look out of ([{at, size}])
const DOOR := &"door_swing"   # meta on a door's hinge: which way it swings open
const SLIDE_SHARE := 0.85   # ..of its own height, that is
const SLIDE := "slide"   # not-ui (a meta on a door that rolls up: how far)
const PLAN := "plan"         # not-ui (the state of the part that shows what is still to be built: `_plan`)
const BALE := Vector3(0.13, 0.15, 0.09)   # a hay bale's half length, its height and half width, in tiles
const HUT := Vector3(0.5, 0.5, 0.2)   # a yard's little house when it does not say: its width, depth and wall height
const HIVE_ROOM := 0.05       # the room a hive or its bench keeps clear round it in its yard, in tiles
const FEATURE_R := {"rock": 0.3, "pool": 0.32, "wallow": 0.34, "carrots": 0.26, "fuel_pump": 0.18, "burrow": 0.34,
	"patch": 0.4}
const PATCH_DEEP := 0.72       # a vegetable patch's depth as a share of its width
const TROUGH := Vector3(0.5, 0.13, 0.17)   # a water trough when its record does not say: length, height, width
const TROUGH_FROM_CORNER := 0.12   # it ends this far back from the yard's front left corner..
## A climbing stand's tables: across, along and up from its spot, half its width.
const CLIMB := [[0.0, 0.0, 0.17, 0.2], [0.06, -0.62, 0.36, 0.2], [-0.5, -0.74, 0.56, 0.2]]
const TROUGHS: Array[String] = ["water_trough", "food_trough"]
const TROUGH_OFF_FENCE := 0.05     # ..standing this far in from the left fence
const YARD_INSET := 0.06        # a yard's fence stands this far in from its plot's edge (BuildingModel._yard)
const WOOD := Color("#8a5a36")
const HAY := Color("#e2c25a")
const LODGE := Vector3(0.46, 0.5, 0.38)   # a duck lodge: half its width, its ground floor's height, half its depth..
const LODGE_STILTS := 0.15                # ..its floor this high on posts, a ramp up to it this many times as long
const POND_BRIDGE := 0.22                  # a walled pond's bridge: this wide, its arch rising this share of its run
const POND_ARCH := 0.14
const LANDING_OUT := 0.12                  # each end of it this far out past the wall, on a stone step this high..
const LANDING_HIGH := 0.035
const LANDING_DEEP := 0.12                 # ..reaching this far on past the end
const LODGE_RAMP_RUN := 3.0               # as it climbs (a gentle 1 in 3 for ducks), this wide, its foot resting
const LODGE_RAMP := 0.13                  # this high (on the ground, not under the plot's grass)
const RAMP_FOOT := 0.02

static var _data := {}
static var _fills := {}   # fill_of, by "id|level"


## How a building is built at a size (`level`, 1 the smallest): its own description over the defaults,
## then each size's changes up to `level` laid on in turn (data "levels": {"2": {...}, "3": {...}}).
## A size's "drop" first removes features of those types; its "features" are added; anything else
## (body, roof, door: merged; windows, window_rows: replaced) changes the building itself.
## A number of the look every building shares (data/building_models.json "look"); 1 when it is not set.
static func look_of(key: String) -> float:
	_load()
	return float((_data.get("look", {}) as Dictionary).get(key, 1.0))


## The shared look laid over a building's own numbers: lower walls and a bigger door (chunky, as the farm art
## these follow is), and for a home with a yard a smaller shed drawn back into its corner, so the yard and the
## animals in it are most of what is seen.
static func _styled(s: Dictionary) -> Dictionary:
	var body: Dictionary = s["body"]
	var cls := str(s.get("class", ""))
	if cls != "":
		_classed(s, cls)
		return s
	body["h"] = float(body.get("h", 0.85)) * look_of("walls")
	var door_style := str((s.get("door", {}) as Dictionary).get("style", "barn"))
	if float(body["h"]) >= look_of("walls_small") and door_style not in ["none", "hatch"]:
		# A building you walk into has walls you could stand under (a hutch or an A-frame coop is its own thing),
		# and its roof does not outweigh them.
		body["h"] = maxf(float(body["h"]), look_of("walls_least"))
		var roof: Dictionary = s.get("roof", {})
		if roof.has("pitch") and str(roof.get("type", "gable")) in ["gable", "gambrel"]:
			roof["pitch"] = minf(float(roof["pitch"]), look_of("pitch_most"))
	var yard := (s.get("features", []) as Array).any(func(f: Dictionary) -> bool: return f.get("type") == "yard")
	if yard:
		var k := look_of("shed")
		var at: Array = body.get("at", [0.5, 0.42])
		var w := float(body.get("w", 0.7))
		var d := float(body.get("d", 0.66))
		body["at"] = [float(at[0]) - w * (1.0 - k) / 2.0, float(at[1]) - d * (1.0 - k) / 2.0]
		body["w"] = w * k
		body["d"] = d * k
	var door: Dictionary = s.get("door", {})
	door["w"] = float(door.get("w", 0.28)) * look_of("door")
	door["h"] = minf(float(door.get("h", 0.55)) * look_of("door"), float(body["h"]) * 0.8)
	s["door"] = door
	return s


## A building of a class (barn, house, hut) stands to the scale bible: its walls reach its class's eave at every
## size (a hut's legs counted in), its door is the bible's door (a barn's) or a house door; the shared look's
## squashing and least walls are for buildings without a class.
static func _classed(s: Dictionary, cls: String) -> void:
	var body: Dictionary = s["body"]
	var lift := 0.0
	for f: Dictionary in s.get("features", []):
		if f.get("type") == "stilts":
			lift = float(f.get("h", 0.2))
	body["h"] = ScaleGuide.bible(cls + "_eave") - lift
	var door: Dictionary = s.get("door", {})
	if str(door.get("style", "barn")) not in ["none", "hatch"]:
		door["tall"] = ScaleGuide.bible("door" if cls == "barn" else "house_door")
	door["w"] = float(door.get("w", 0.28)) * look_of("door")
	s["door"] = door
	# (`own_size`: drawn as big as its record says: the Zoo, whose house and land were settled together)
	if not body.get("own_size", false) and (s.get("features", []) as Array).any(
			func(f: Dictionary) -> bool: return f.get("type") == "yard"):
		var k := look_of("shed")
		var at: Array = body.get("at", [0.5, 0.42])
		var w := float(body.get("w", 0.7))
		var d := float(body.get("d", 0.66))
		body["at"] = [float(at[0]) - w * (1.0 - k) / 2.0, float(at[1]) - d * (1.0 - k) / 2.0]
		body["w"] = w * k
		body["d"] = d * k


static func has(id: String) -> bool:
	_load()
	return (_data["buildings"] as Dictionary).has(id)


## Whether building `id` has its rules but no look yet: it is in no release (test 1053), and has no file or picture.
static func awaits(id: String) -> bool:
	return Game.is_building_item(id) and not has(id)


static func spec(id: String, level := 1) -> Dictionary:
	_load()
	var out: Dictionary = (_data["default"] as Dictionary).duplicate(true)
	var own: Dictionary = ((_data.get("buildings", {}) as Dictionary).get(id, {}) as Dictionary).duplicate(true)
	var sizes: Dictionary = own.get("levels", {})
	own.erase("levels")
	_lay_on(out, own)
	for l in range(2, level + 1):
		var step: Dictionary = sizes.get(str(l), {})
		var dropped: Array = step.get("drop", [])
		out["features"] = (out.get("features", []) as Array).filter(
			func(f: Dictionary) -> bool: return not dropped.has(f.get("type")))
		(out["features"] as Array).append_array(step.get("features", []))
		var rest := step.duplicate(true)
		rest.erase("drop")
		rest.erase("features")
		_lay_on(out, rest)
	return _styled(out)


## What a building's model says about its fill (see BuildingFill): cached, since it is asked for every sync.
## Read-only: callers must not change it.
static func fill_of(id: String, level := 1) -> Dictionary:
	var key := "%s|%d" % [id, level]
	if not _fills.has(key):
		_fills[key] = spec(id, level).get("fill", {})
	return _fills[key]


## The sizes a building has changes for (2, 3...), from its description (tests check them).
static func sizes_of(id: String) -> Array:
	_load()
	var own: Dictionary = (_data.get("buildings", {}) as Dictionary).get(id, {})
	return (own.get("levels", {}) as Dictionary).keys().map(func(k: String) -> int: return int(k))


static func _load() -> void:
	if not _data.is_empty():
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {"default": {}, "buildings": {}}
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error(PATH + " is missing or not valid JSON")


static func _lay_on(out: Dictionary, changes: Dictionary) -> void:
	for k in changes:
		if typeof(changes[k]) == TYPE_DICTIONARY and typeof(out.get(k)) == TYPE_DICTIONARY:
			(out[k] as Dictionary).merge(changes[k], true)
		else:
			out[k] = changes[k]


## What a building at `spec` takes up on its footprint, as rectangles on the ground (x along columns, y
## along rows): its main block and its annexes, and what stands beside it (a silo, a trough, a deck...).
## Where animals can stand in the yard is the rest (BuildingFill).
static func taken(s: Dictionary, fp: Vector2i) -> Array[Rect2]:
	var fw := float(fp.x)
	var fd := float(fp.y)
	var body: Dictionary = s["body"]
	var bw := float(body.get("w", 0.7)) * fw
	var bd := float(body.get("d", 0.66)) * fd
	var at: Array = body.get("at", [0.5, 0.42])
	var lo := Vector2(float(at[0]) * fw - bw / 2.0, float(at[1]) * fd - bd / 2.0)
	var hi := lo + Vector2(bw, bd)
	var out: Array[Rect2] = []
	if bw > 0.0:
		out.append(Rect2(lo, hi - lo))
	for f: Dictionary in s.get("features", []):
		match str(f.get("type", "")):
			"wing":
				var depth := float(f.get("depth", 0.32))
				if str(f.get("side", "right")) == "front":
					out.append(Rect2(lo.x, hi.y, bw, depth))
				else:
					out.append(Rect2(hi.x, lo.y, depth, bd))
			"hay_bales" when f.has("at"):
				var spot := yard_spot(f, fw, fd)
				var half := Vector2(BALE.x * 2.0 + 0.04, BALE.z * 2.0) * float(f.get("scale", 1.0))
				out.append(Rect2(spot - half, half * 2.0))
			"rack" when f.has("at"):
				var spot := yard_spot(f, fw, fd)
				out.append(Rect2(spot.x - 0.28, spot.y - 0.16, 0.56, 0.32))
			"hive_bench", "painted_hive":   # (the straw ones stand on the bench)
				var spot := yard_spot(f, fw, fd)
				var room := Vector2(float(f["w"]), float(f.get("d", f["w"]))) / 2.0 + Vector2.ONE * HIVE_ROOM
				out.append(Rect2(spot - room, room * 2.0 + Vector2(0.0, HIVE_ROOM)))
			"greens" when "arbour" in f.get("with", []):
				out.append(Rect2(hi.x, lo.y, minf(0.6, fw - hi.x), bd))
			"stall":
				var spot := yard_spot(f, fw, fd)
				out.append(Rect2(spot.x - 0.36, spot.y - 0.16, 0.72, 0.5))
			"lean_to", "terrace", "barrels", "hay_bales":
				out.append(Rect2(hi.x, lo.y, minf(0.5, fw - hi.x), bd))
			"porch", "stall_doors":
				out.append(Rect2(lo.x, hi.y, bw, 0.32))
			"water_trough", "food_trough":
				var spot := trough_at(f, fw, fd)
				var size := trough_size(f)   # (they run along the yard's depth)
				out.append(Rect2(spot.x - size.z / 2.0 - 0.04, spot.y - size.x / 2.0 - 0.04, size.z + 0.08,
					size.x + 0.08))
			"silo":
				var p: Array = f.get("at", [0.85, 0.2])
				var r := float(f.get("r", 0.22)) + 0.04
				out.append(Rect2(float(p[0]) * fw - r, float(p[1]) * fd - r, r * 2.0, r * 2.0))
			"climb":
				for table: Array in climb_tables(f, fw, fd):
					var mid: Vector3 = table[0]
					var r: float = float(table[1]) + 0.03
					out.append(Rect2(mid.x - r, mid.z - r, r * 2.0, r * 2.0))
			"hut":
				var spot := yard_spot(f, fw, fd)
				var half := Vector2(float(f.get("w", HUT.x)), float(f.get("d", HUT.y))) / 2.0 + Vector2(0.06, 0.06)
				out.append(Rect2(spot - half, half * 2.0 + Vector2(0.0, 0.1)))
			"duck_lodge":
				var spot := yard_spot(f, fw, fd)
				var half := Vector2(LODGE.x, LODGE.z) + Vector2.ONE * 0.04
				out.append(Rect2(spot - half, half * 2.0 + Vector2(0.0, 0.22)))   # (its ramp out in front)
			"duck_house":
				var p: Array = f.get("at", [0.82, 0.2])
				out.append(Rect2(float(p[0]) * fw - 0.24, float(p[1]) * fd - 0.2, 0.48, 0.8))
			"beehives":
				var n := int(f.get("count", 3))
				for k in n:
					var x := lerpf(0.4, fw - 0.4, k / maxf(n - 1.0, 1.0))
					out.append(Rect2(x - 0.18, fd * (0.4 + 0.2 * (k % 2)) - 0.16, 0.36, 0.32))
			"ramp":
				out.append(Rect2((lo.x + hi.x) / 2.0 - 0.1, hi.y, 0.2, 0.45))
			"nests":
				out.append(Rect2(hi.x, lo.y, 0.14, bd))
			"patch":   # (a bed wider than it is deep)
				var spot := yard_spot(f, fw, fd)
				var r := float(f.get("r", FEATURE_R["patch"]))
				out.append(Rect2(spot.x - r, spot.y - r * PATCH_DEEP, r * 2.0, r * 2.0 * PATCH_DEEP))
			"wallow" when f.has("len"):   # (a trough of mud, along the yard's front)
				var spot := yard_spot(f, fw, fd)
				var size := trough_size(f)
				out.append(Rect2(spot.x - size.x / 2.0 - 0.04, spot.y - size.z / 2.0 - 0.04, size.x + 0.08,
					size.z + 0.08))
			"rock", "pool", "wallow", "carrots", "fuel_pump", "burrow":
				var spot := yard_spot(f, fw, fd)
				var r := float(f.get("r", FEATURE_R.get(str(f["type"]), 0.3)))
				out.append(Rect2(spot.x - r, spot.y - r, r * 2.0, r * 2.0))
	return out


## Where a yard's water trough stands (its middle; it runs along z): against the left fence by the front corner,
## near the gate, where the farmer fills it over the rails (owner, 15 Dec: the yards "illogical"; it stood loose in
## the yard). The food trough stands across the yard from it, the same way against the right fence (owner, 23 Dec:
## "on the opposite side"): seen over that fence's rails from above.
static func trough_at(f: Dictionary, fw: float, fd: float) -> Vector2:
	var size := trough_size(f)
	var in_from := YARD_INSET + TROUGH_OFF_FENCE + size.z / 2.0
	return Vector2(fw - in_from if f.get("type") == "food_trough" else in_from,
		fd - YARD_INSET - TROUGH_FROM_CORNER - size.x / 2.0)


## The tables of a goats' climbing stand (`climb`): [the middle of each one's top, half its width], the lowest first,
## going back along the yard from its spot and round its corner.
static func climb_tables(f: Dictionary, fw: float, fd: float) -> Array:
	var spot := yard_spot(f, fw, fd)
	var out := []
	for t: Array in CLIMB.slice(0, int(f.get("steps", 2))):
		out.append([Vector3(spot.x + float(t[0]), float(t[2]), spot.y + float(t[1])), float(t[3])])
	return out


## A trough's length, height and width: as long as its animal's body and about knee high (`len`, `h`,
## `w` in its record, in tiles; owner, 15 Dec: it was "too small", a hoof long beside a horse).
static func trough_size(f: Dictionary) -> Vector3:
	return Vector3(float(f.get("len", TROUGH.x)), float(f.get("h", TROUGH.y)), float(f.get("w", TROUGH.z)))


## Where the animals of a yard can drink and eat: the middle of each trough in it (BuildingFill sends them).
static func troughs(s: Dictionary, fp: Vector2i) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for f: Dictionary in s.get("features", []):
		if str(f.get("type", "")) in TROUGHS:
			out.append(trough_at(f, fp.x, fp.y))
	return out



## The duck lodge of spec `s` on footprint `fp` (BuildingModel._duck_lodge), in the yard's tiles: its ground
## floor ("floor", a Rect2), the floor's height ("high"), the middle of its way in ("door") and its ramp's foot
## ("foot"); {} for a home without one.
static func lodge_of(s: Dictionary, fp: Vector2i) -> Dictionary:
	for f: Dictionary in s.get("features", []):
		if f.get("type") == "duck_lodge":
			return lodge_from(f, fp.x, fp.y)
	return {}


## The pond feature of spec `s` (its `type` "pond"), or {} without one.
static func pond_of(s: Dictionary) -> Dictionary:
	for f: Dictionary in s.get("features", []):
		if f.get("type") == "pond":
			return f
	return {}


## The duck lodge of feature `f` on a footprint `fw` by `fd` (see lodge_of).
static func lodge_from(f: Dictionary, fw: float, fd: float) -> Dictionary:
	var spot := yard_spot(f, fw, fd)
	var half := Vector2(LODGE.x, LODGE.z)
	var door := Vector2(spot.x - half.x * 0.5, spot.y + half.y)
	return {"floor": Rect2(spot - half, half * 2.0), "high": LODGE_STILTS, "door": door,
		"foot": door + Vector2(0, LODGE_STILTS * LODGE_RAMP_RUN)}

## Where a feature that stands in the yard goes: its `at` (shares of the footprint), or the front right corner.
static func yard_spot(f: Dictionary, fw: float, fd: float) -> Vector2:
	var at: Array = f.get("at", [0.74, 0.74])
	return Vector2(float(at[0]) * fw, float(at[1]) * fd)


## The whole building at its size, under a new node. `fp` is the footprint in tiles (columns, rows).
## `active` is whether it is at work (a bakery with something in the oven): only then does its chimney smoke.


## The builders (BuildingModel), loaded by path the first time a building's look has to be built: a look kept
## on disk (ModelStore) never needs them, so a start never compiles them for it.
static func model() -> GDScript:
	return load(MODEL)
