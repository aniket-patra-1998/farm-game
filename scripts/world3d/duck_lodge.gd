class_name DuckLodge
extends ZooLife
## The duck house's open rooms, one to a storey, and the ducks in them (owner, 30 Dec: "windows on all the storeys and
## when full ducks should peek out, kind of like the visual of the habitats"). They are a habitat's rooms
## (Habitat.rooms, ZooKit.room, ZooLife: two or three side by side behind a low half door, the middle one higher, only
## blinking and turning their heads), only smaller. The rest of the ducks are the yard's, as ever.

const DEPTH := 0.6         # the house takes this share of the platform's depth (the porch the rest)
const SKIRT := 0.3         # the roof round the ground floor under another: its rise over half its span..
const RISES := 1.05        # ..and how far up it the next floor starts (over its peak: it stood in the room)
const UPPER := 0.5         # the upper floor this high, this much narrower (owner: tapering)
const TAPER := 0.86         # (less looked thin: owner, 30 Dec)
const DOOR_BAY := 0.22     # the ground floor's left end is its door's, the rest its room
const LEAF := 0.065        # a room's half door..
const TALLS := [0.41, 0.425]  # ..and each storey's opening, floor to beam
const SIDE_BY_SIDE := 3
const NET_AT := -0.012     # a net closes each opening, this far from its front (owner, 30 Dec)..
const BACK := 0.022        # ..and the ducks stand right behind it: one further in loses its head behind the beam
const BED_LOW := Vector2(0.02, 0.035)   # the straw they stand on, and how much higher the middle one's
const OPENS_AT := 0.5      # a room has ducks once the home is this full of its share (the last of two: 3/4 full)

var _rooms_open := 0       # how many of its rooms have ducks now (share)


## The storeys of the lodge of feature `f` on a footprint `fw` by `fd`: [its lowest corner, its highest] each.
static func storeys(f: Dictionary, fw: float, fd: float) -> Array:
	var spot := BuildingSpec.yard_spot(f, fw, fd)
	var half := BuildingSpec.LODGE
	var lo := Vector3(spot.x - half.x, BuildingSpec.LODGE_STILTS, spot.y - half.z)
	var hi := Vector3(spot.x + half.x, lo.y + half.y, lo.z + half.z * 2.0 * DEPTH)
	var out := [[lo, hi]]
	if int(f.get("storeys", 1)) > 1:
		var mid := (lo + hi) / 2.0
		var up := (hi - lo) / 2.0 * TAPER
		var y := hi.y + SKIRT * (hi.z - lo.z) / 2.0 * RISES
		out.append([Vector3(mid.x - up.x, y, mid.z - up.z), Vector3(mid.x + up.x, y + UPPER, mid.z + up.z)])
	return out


## The open front of each storey: [its lowest corner, its highest].
static func openings(f: Dictionary, fw: float, fd: float) -> Array:
	var out := []
	for floor_box: Array in storeys(f, fw, fd):
		var lo: Vector3 = floor_box[0]
		var hi: Vector3 = floor_box[1]
		out.append([Vector3(lo.x + (DOOR_BAY if out.is_empty() else 0.0), lo.y, lo.z),
			Vector3(hi.x, lo.y + float(TALLS[out.size()]), hi.z)])
	return out


## Its rooms, as Habitat.rooms gives a habitat's.
static func rooms(f: Dictionary, fp: Vector2i) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for box: Array in openings(f, fp.x, fp.y):
		out.append({"at": Vector3((box[0].x + box[1].x) / 2.0, box[0].y + ZooKit.FLOOR, box[1].z), "leaf": LEAF,
			"loft": false, "wide": box[1].x - box[0].x, "tall": box[1].y - box[0].y,
			"most": SIDE_BY_SIDE, "bed": BED_LOW, "back": BACK, "deep": box[1].z - box[0].z - STRAW_BACK - 0.03})
	return out


## The life of the rooms of `yard`'s duck house; null for a home without one.
static func in_yard(yard: BuildingFill) -> DuckLodge:
	if yard.feature("duck_lodge").is_empty():
		return null
	var life := DuckLodge.new()
	life._yard = yard
	life._rng.seed = yard.uid * 7 + 3
	return life


## Takes the ducks that look out of its rooms from those who live `inside` a home with room for `holds`, and returns the
## rest, the yard's to show: every duck is seen once. The fuller the home, the more of its rooms have ducks at them; at
## least half of them stay on the pond.
func share(inside: Dictionary, holds: int) -> Dictionary:
	var rest := inside.duplicate()
	var living := 0
	for id: String in inside:
		living += int(inside[id])
	var places := Habitat.rooms(_yard.spec(), _yard.footprint())
	var theirs := {}
	var left := floori(living / 2.0)
	_rooms_open = 0
	for k in places.size():
		if float(living) / maxi(holds, 1) < (k + OPENS_AT) / places.size():
			break
		var most := ""   # (of the kind there are most of, that fits the room)
		for id: String in rest:
			if _slots(places[k], id) > 0 and (most == "" or int(rest[id]) > int(rest[most])):
				most = id
		var n := mini(mini(_slots(places[k], most), int(rest[most])), left) if most != "" else 0
		if n <= 0:
			break
		_rooms_open += 1
		left -= n
		rest[most] -= n
		theirs[most] = int(theirs.get(most, 0)) + n
	live_here(theirs)
	return rest


func _room_open(k: int) -> bool:
	return k < _rooms_open


## (The yard's were left out before: share.)
func _kept_out(_living_here: int) -> int:
	return 0


## (Nobody goes on an outing from here: the pond is theirs.)
func _step_outing(_delta: float, _cam: Camera3D) -> void:
	pass
