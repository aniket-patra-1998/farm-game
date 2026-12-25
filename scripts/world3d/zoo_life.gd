class_name ZooLife
extends RefCounted
## The animals of a Zoo (owner, 24 Dec; claude/wild-habitats-design-2026-12-24), run by its yard (BuildingFill). Those
## that live there take turns: some stand in its rooms (ZooKit.rooms), two to a room where two get on and fit (owner,
## 24 Dec: one "is too light"), looking out over the half door, stepping back and coming on again, cats lying in the
## lofts; and now and then one, or a little herd of deer, comes out of the wood on one side, goes down to the water,
## and on into the wood on the other. While big cats are out the others look out, and the other way round, and the
## cats come out less often. Outings are only while the yard is seen, never at night nor begun in the rain; at night
## the rooms are empty and the door has its "z z z".
## Nothing here is owned, saved or counted: it shows who lives there, never more of a kind than there are (but for a
## herd's fawn, which is for show). What goes out and how often is data/zoo.json `life`; the ways are the wood's own
## (`ends`, `lane`, `water` of the zoo_wood record in data/building_models.json).

const POSE_STEP := 1.0 / 31.0 # seconds between two poses of one in a room: it moves slowly, and there are eight
const LOOK_EVERY := 0.5       # seconds between two looks for someone for an empty room
const GONE := 0.02           # a room's animal this little out is not there
const COME := 0.7            # how fast one comes on or steps back (its whole way a second)
const COME_FROM := 0.75      # ..and how far back, in tiles
const PACES := 0.15          # one in a stall steps this far back now and then
const LIES_AHEAD := 0.06     # one lying in a loft has its chin over the rail
const STANDS_BACK := 0.05    # one standing has its chest this far behind the half door
const LYING_CHEST := 9.0     # (a chest height over any animal's: its foremost point)
const STANDING_CHEST := 0.11 # the half door meets its chest this high, in tiles
const LYING_DROP := 0.03
const SHORT := 0.35          # one no taller than this stands in a loft; in a stall it sits up on a bale of hay..
const BALE_TOP := 0.35       # ..this high, the bale's middle this far behind the half door
const BALE_BACK := 0.36
const BALE_IN := 0.34        # ..and this far along the room, two on it this far each side of that
const BALE_SIDE := 0.13
const BALE := "hay_bale"     # not-ui (a decoration's id)
const WALL_GAP := 0.06       # the first in a room stands this far from its left wall (the side the farm sees into)..
const PAIR_GAP := 0.03       # ..the second this far from the first..
const PAIR_FROM := 0.3       # ..who has at least this much of the room,
const PAIR_BEHIND := 0.05    # ..and this far behind
const ROOMS_SHARE := 0.8     # of the most animals a yard shows (Quality), how many may be in the rooms
const TURN := 0.16           # how far one in a room turns with its look, and where it rests between
const REST_TURN := -0.12
const JITTER := 0.05         # tiles: no two outings walk quite the same line
const ARRIVED := 0.14        # tiles: this near its way's end, one goes into the wood
const LEAST_WAIT := 1.6      # seconds between a room's animal stepping back and the same one coming out of the wood
const HERD_APART := 0.6      # seconds between two of a herd
# Where a herd stops along the lane when it comes from the right: x, and how far down to the water (against `reach`).
const HERD_STOPS := [[1.6, 0.32], [2.02, 0.26], [3.08, 0.24], [3.54, 0.34], [2.62, 0.02]]

var _yard: BuildingFill
var _data := {}
var _wood := {}
# The places in its rooms, two to each of ZooKit.rooms (every room's first, then every room's second), each with its
# room's own ("at" moved to its side, "leaf", "loft", "wide"), "room" (what the two share: its bale) and who is there:
# "id" (or ""), "a", "out", "want", "t", "z".
var _rooms: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _owned := {}
var _cast: Array[Animal3D] = []      # out on the lawn now
var _to_come: Array[Dictionary] = [] # ..and still to come out of the wood: {"id", "in" (seconds), "way", ...}
var _outing := ""                    # the outing now, "" for none
var _cats_out := false               # whose turn outside it is, or was last
var _wait := 2.0                     # seconds to the next outing
var _swap := 10.0                    # ..and to the next change of who looks out
var _began := false
var _look_in := 0.0                  # seconds to the next look for someone for an empty room
var _settled := 0                    # out of sight it has settled for the day (1) or the night (2); 0: it has not
var _cats := {}                      # the plain kinds of every outing with `cats` (data/zoo.json)


## The life of `yard`'s Zoo, null for any other building.
static func of(yard: BuildingFill, model: Node3D) -> ZooLife:
	var rooms := ZooKit.rooms(yard.spec(), yard.footprint())
	if rooms.is_empty():
		return null
	var on_ice := not ZooKit.of(yard.spec(), "ice_lake").is_empty()
	var life: ZooLife = IceLife.new() if on_ice else ZooLife.new()
	life._yard = yard
	life._floes_of(model)
	life._data = Game.zoo.of(yard.building()).get("life", {})
	life._wood = ZooKit.of(yard.spec(), "zoo_wood")
	life._rng.seed = yard.uid * 7 + 3
	for row: Dictionary in (life._data.get("outings", {}) as Dictionary).values():
		if row.get("cats", false):
			for kind: String in row["kinds"]:
				life._cats[kind] = true
	for second: bool in [false, true]:
		for k in rooms.size():
			var place := rooms[k].duplicate()
			place["at"] -= Vector3(float(place["wide"]) / 2.0 - WALL_GAP, 0.0, PAIR_BEHIND if second else 0.0)
			place["room"] = rooms[k]
			place["second"] = second
			place.merge({"id": "", "a": null, "out": 0.0, "want": 0.0, "t": life._rng.randf() * 9.0, "z": 0.0})
			life._rooms.append(place)
	return life


## The floes of its lake's ice, which its animals stand on (IceLife).
func _floes_of(_model: Node3D) -> void:
	pass


## Who lives there now ({id: how many}): whoever has left steps back, and a new one is shown soon.
func live_here(inside: Dictionary) -> void:
	var was := _owned
	_settled = 0
	_look_in = 0.0
	_owned = {}
	for id: String in inside:
		if int(inside[id]) > 0:
			_owned[id] = int(inside[id])
	for room in _rooms:
		if room["id"] != "" and _shown(room["id"]) > int(_owned.get(room["id"], 0)):
			room["want"] = 0.0
	if _began and not AnimalBehaviour.night:
		for id: String in _owned:
			if not was.has(id) and _shown(id) == 0:
				_ask_in(id)
				break
	_began = true
	if _rooms.all(func(room: Dictionary) -> bool: return room["id"] == "") and not AnimalBehaviour.night:
		_fill_rooms(was.is_empty())


## Each frame: `seen` the yard is in view and near enough to tell its animals.
func step(delta: float, seen: bool, cam: Camera3D) -> void:
	if not seen:
		var settled := 2 if AnimalBehaviour.night else 1
		if _settled == settled:
			return   # (nobody sees it and nothing has changed: nothing to work out)
		_settled = settled
		_finish(false)
		if AnimalBehaviour.night:
			_rooms.map(_empty)
		else:
			_fill_rooms(true)
		return
	_settled = 0
	_step_rooms(delta)
	_step_outing(delta, cam)


## Who stands in its rooms now, and who is out on the lawn (tests, and the picture tools).
func looking_out() -> Array[String]:
	var out: Array[String] = []
	for room in _rooms:
		if room["id"] != "":
			out.append(room["id"])
	return out


func outside() -> Array[Animal3D]:
	return _cast


func outing() -> String:
	return _outing


## Everyone out or looking out does what a poked animal does (a harvest, a tap).
func cheer() -> void:
	for a in _cast:
		a.behaviour.poke()


# ---------------------------------------------------------------- the rooms


func _step_rooms(delta: float) -> void:
	var every := POSE_STEP * maxi(int(Quality.value("pose_every")), 1)
	for room in _rooms:
		if room["a"] == null:
			continue
		if AnimalBehaviour.night:
			room["want"] = 0.0
		room["due"] = float(room.get("due", _rng.randf() * every)) + delta   # (each at its own moment)
		if room["due"] >= every:
			_live(room, minf(room["due"], 0.1))
			room["due"] = 0.0
		if room["out"] <= GONE and room["want"] <= 0.0:
			_empty(room)
	if AnimalBehaviour.night:
		return
	_swap -= delta
	if _swap <= 0.0:
		_swap = _between("swap")
		var up := _rooms.filter(func(room: Dictionary) -> bool: return room["id"] != "" and room["want"] > 0.0)
		if not up.is_empty() and up.size() < _living():   # (someone else to look out)
			up[_rng.randi() % up.size()]["want"] = 0.0
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		_fill_rooms(false)


## Every empty room gets one of those who live there and are not out, as many rooms as the graphics level draws;
## `at_once`: they stand there already.
func _fill_rooms(at_once: bool) -> void:
	var most := mini(_rooms.size(), int(float(Quality.value("yard_most")) * _rooms_share()))
	for room in _rooms.slice(0, most):
		if room["id"] == "":
			var id := _pick(room)
			if id != "":
				_put(room, id, at_once)


func _rooms_share() -> float:
	return ROOMS_SHARE


## Who comes to `room` next: more likely one of those whose turn it is to look out, and a kind not shown yet.
func _pick(room: Dictionary) -> String:
	var ids: Array[String] = []
	var weights: Array[float] = []
	for id: String in _owned:
		if _shown(id) >= int(_owned[id]) or not _fits(room, id):
			continue
		ids.append(id)
		weights.append((1.0 if _is_cat(id) != _cats_out else 0.02) * (0.1 if _shown(id) > 0 else 1.0)
			* (0.05 if not room["loft"] and _rooms[-1]["loft"] and (_lies(id) or _short(id)) else 1.0))   # (left for a loft)
	var k := RollSystem.weighted_index(_rng, weights)
	return ids[k] if k >= 0 else ""


func _fits(room: Dictionary, id: String) -> bool:
	if room["loft"] and not _lies(id) and not _short(id):
		return false
	var mate := _mate(room)
	if not mate.is_empty() and (_is_cat(id) != _is_cat(mate["id"]) or _short(id) != _short(mate["id"])):
		return false
	if _short(id) and not room["loft"]:
		return true   # (up on the bale together)
	var ends := _start_of(room) + BuildingFill.size_of(id).y
	if room["second"] or mate.is_empty():
		return ends <= float(room["wide"]) - WALL_GAP
	return ends <= float(mate["from"])


## Where one coming to `place` stands from, along its room from WALL_GAP off its left wall.
func _start_of(place: Dictionary) -> float:
	if not place["second"]:
		return 0.0
	var mate := _mate(place)
	return maxf(PAIR_FROM, BuildingFill.size_of(mate["id"]).y if not mate.is_empty() else 0.0) + PAIR_GAP


func _short(id: String) -> bool:
	return BuildingFill.height_of(id) < SHORT


## The other place of `place`'s room, when someone is there to stay ({} for nobody).
func _mate(place: Dictionary) -> Dictionary:
	for other in _rooms:
		if other["second"] != place["second"] and is_same(other["room"], place["room"]) and other["id"] != "" \
				and other["want"] > 0.0:
			return other
	return {}


## New here: the first room it fits is made free for it.
func _ask_in(id: String) -> void:
	for room in _rooms:
		if _fits(room, id):
			if room["id"] == "":
				_put(room, id, false)
			else:
				room["want"] = 0.0
				room["next"] = id
			return


func _put(room: Dictionary, id: String, at_once: bool) -> void:
	var next := str(room.get("next", ""))
	room.erase("next")
	if next != "" and _shown(next) < int(_owned.get(next, 0)):
		id = next
	var from := _start_of(room)
	var at: Vector3 = room["at"] + Vector3(from + BuildingFill.size_of(id).y / 2.0, 0.0, 0.0)
	var mind := AnimalBehaviour.new(AnimalRig.of(Game.item_data(id)), _rng.randi(), Vector2.ZERO)
	var a := Animal3D.create(Game.item_data(id), mind, at, 1.0)
	mind.face = YardLife.TOWARD
	mind.keep_facing = true
	mind.posted = true
	a.heading = YardLife.TOWARD
	a.housed = true
	var lies: bool = room["loft"] and _lies(id)
	var sits: bool = not room["loft"] and _short(id)
	if lies:
		at.z -= Animal3D.chest_of(id, LYING_CHEST) * a.drawn_size() - LIES_AHEAD
		at.y += float(room["leaf"]) - LYING_DROP
	elif sits:
		if not is_instance_valid(room["room"].get("bale")):   # (one for the two of them, in the room's middle)
			var bale := FarmParts.decor_part(BALE, (room["at"] as Vector3) * Vector3(1, 1, 0)
				+ Vector3(BALE_IN, 0.0, (room["room"]["at"] as Vector3).z - BALE_BACK))
			var stood := FarmParts.model_of(bale)
			stood.transform = bale["xf"] as Transform3D * stood.transform
			_yard.add_child(stood)
			room["room"]["bale"] = stood
		at.x = float(room["at"].x) + BALE_IN + (BALE_SIDE if room["second"] else -BALE_SIDE)
		at += Vector3(0, BALE_TOP, -BALE_BACK)
	else:
		at.z -= Animal3D.chest_of(id, STANDING_CHEST / a.drawn_size()) * a.drawn_size() + STANDS_BACK
	_yard.add_child(a)
	room.merge({"id": id, "a": a, "stand": at, "from": from, "lies": lies, "sits": sits, "want": 1.0, "z": 0.0,
		"out": 1.0 if at_once else 0.0}, true)
	_live(room, 0.0)


func _empty(room: Dictionary) -> void:
	if is_instance_valid(room["a"]):
		(room["a"] as Node).queue_free()
	room["a"] = null
	room["id"] = ""
	var shared: Dictionary = room["room"]
	if is_instance_valid(shared.get("bale")) and not _rooms.any(func(other: Dictionary) -> bool:
			return is_same(other["room"], shared) and other["id"] != "" and other.get("sits", false)):
		(shared["bale"] as Node).queue_free()
		shared.erase("bale")
	room["out"] = 0.0
	room["want"] = 0.0


## One in a room lives there: it steps back a little and comes on again, looks left and right in its own time, lowers
## its head now and then, waves its tail; coming or going, it walks.
func _live(room: Dictionary, dt: float) -> void:
	var a: Animal3D = room["a"]
	var pose := a.behaviour.pose
	var still: bool = room["lies"] or room["sits"]
	room["t"] += dt
	var t: float = room["t"]
	room["out"] = move_toward(room["out"], room["want"], dt * COME)
	var z := -COME_FROM * (1.0 - smoothstep(0.0, 1.0, room["out"]))
	if not still:
		z -= PACES * smoothstep(0.35, 0.75, 0.5 + 0.5 * sin(t * 0.62))
	var moved: float = z - room["z"]
	room["z"] = z
	a.home = (room["stand"] as Vector3) + Vector3(0, 0, z)
	a.visible = room["out"] > GONE
	if room["sits"]:   # (up on its bale it does not walk: it is there, or it is not)
		a.home = room["stand"]
	a.behaviour.stand_still(dt)
	if room["lies"]:
		pose.lie = 1.0
	elif not room["sits"] and dt > 0.0:
		pose.stride = move_toward(pose.stride, clampf(absf(moved) / dt * 7.0, 0.0, 0.8), dt * 3.0)
		pose.gait = fposmod(pose.gait + moved * 2.6, 1.0)
	var look := smoothstep(-0.35, 0.35, sin(t * 0.9)) * 2.0 - 1.0
	pose.look = lerpf(pose.look, look * (0.95 if sin(t * 0.37) > -0.3 else 0.1), clampf(dt * 3.5, 0.0, 1.0))
	pose.head = 0.0 if still else lerpf(pose.head, 0.16 * smoothstep(0.7, 0.95, sin(t * 0.5 + 1.0)),
		clampf(dt * 3.0, 0.0, 1.0))
	pose.tail = sin(t * 1.7) * 0.6
	a.update(dt)
	a.heading = YardLife.TOWARD + REST_TURN + (TURN / 3.0 if still else TURN) * look


# ---------------------------------------------------------------- the outings


func _step_outing(delta: float, cam: Camera3D) -> void:
	if AnimalBehaviour.night:
		_finish(true)
		return
	for one in _to_come.duplicate():
		one["in"] -= delta
		if one["in"] <= 0.0:
			_to_come.erase(one)
			_appear(one)
	for a: Animal3D in _cast.duplicate():
		if cam == null:   # (no camera to look with: tests)
			a.behaviour.update(delta)
			a.update(delta)
		else:
			a.animate(delta, cam, true)
		if Vector2(a.position.x, a.position.z).distance_to(a.get_meta(&"end")) < ARRIVED:
			_cast.erase(a)
			_go(a)
	if _outing != "":
		if _cast.is_empty() and _to_come.is_empty():
			_outing = ""
			_wait = _between("every")
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = _between("every")
		if AnimalBehaviour.rain < AnimalRig.weather("turn_from", 0.3):
			start()


## An outing begins now: `which` of data/zoo.json `life.outings`, or one by their weights of those whose animals live
## here. Whoever of them is looking out steps back first, and the rooms go over to the others. Whether one did.
func start(which := "") -> bool:
	var rows: Dictionary = _data.get("outings", {})
	if _outing != "":
		return false
	if which == "":
		var able: Array = rows.keys().filter(func(k: String) -> bool: return not _members(rows[k]).is_empty())
		var k := RollSystem.weighted_index(_rng, able.map(func(k: String) -> float: return float(rows[k]["weight"])))
		if k < 0:
			return false
		which = able[k]
	var row: Dictionary = rows[which]
	var who := _members(row)
	if who.is_empty():
		return false
	_outing = which
	_cats_out = bool(row.get("cats", false))
	var from := _rng.randi() % 2
	for k in who.size():
		var way := _herd_way(k, from) if who.size() > 1 else _lone_way(from)
		_to_come.append({"id": who[k], "in": LEAST_WAIT + k * HERD_APART, "way": way, "pace": float(row["pace"])
			* (1.0 if not AnimalRig.of(BuildingFill.item_of(who[k])).young else 1.1)})
	# (never more of a kind than live here; and those whose turn it was to look out go in, one by one)
	for room in _rooms:
		if room["id"] != "" and (_shown(room["id"]) > int(_owned.get(room["id"], 0)) or _is_cat(room["id"]) == _cats_out
				and _others(_cats_out)):
			room["want"] = 0.0
	return true


## Who goes on an outing of `row`: one of its kinds, or as many as its `most`, whoever leads first.
func _members(row: Dictionary) -> Array[String]:
	var left := {}
	for kind: String in row["kinds"]:
		for id: String in _owned:
			if _kind(id) == kind:
				left[id] = int(_owned[id])
	var out: Array[String] = []
	var most := mini(int(row.get("most", 1)), maxi(int(Quality.value("yard_most")) / 2, 1))
	var young := str(row.get("young", ""))
	if most > 1:   # (one of each in turn, in the row's order: the stag leads; and a place for the young)
		if young != "" and most > 2:
			most -= 1
		while out.size() < most and not left.is_empty():
			for id: String in left.keys():
				if out.size() < most:
					out.append(id)
				left[id] -= 1
				if left[id] <= 0:
					left.erase(id)
		if young != "" and out.size() > 1:
			out.append(young)
	elif not left.is_empty():
		out.append(left.keys()[_rng.randi() % left.size()])
	return out


## Whether anyone else lives here but cats (`cats`) or but the others.
func _others(cats: bool) -> bool:
	return _owned.keys().any(func(id: String) -> bool: return _is_cat(id) != cats)


## The way of one alone: out of the wood, a look about, down to the water, on across, another look, into the wood.
func _lone_way(from: int) -> Array:
	var a: Array = _wood["ends"][from]
	var b: Array = _wood["ends"][1 - from]
	var lane := float(_wood["lane"])
	return [[_at(a[0]), 0.0, ""], [_at(a[1]), 0.9, "look"], [_at(_wood["water"][from]), _rng.randf_range(2.6, 3.6),
		"graze"], [_at([2.5, lane]), 0.0, ""], [_at([3.2 if from == 0 else 1.8, lane]), 1.1, "look"], [_at(b[1]), 0.0, ""],
		[_at(b[0]), 9.0, ""]]


## The way of the `k`th of a herd: it stops at a place of its own along the water.
func _herd_way(k: int, from: int) -> Array:
	var a: Array = _wood["ends"][from]
	var b: Array = _wood["ends"][1 - from]
	var lane := float(_wood["lane"])
	var stop: Array = HERD_STOPS[k % HERD_STOPS.size()]
	var side := -1.0 if from == 0 else 1.0
	var x := 2.5 + side * (float(stop[0]) - 2.5)
	return [[_at(a[0]), 0.0, ""], [_at(a[1]), 0.0, ""], [_at([x + side * 0.35, lane]), 0.0, ""],
		[_at([x, lane + float(stop[1]) * float(_wood.get("reach", 1.0))]), _rng.randf_range(2.6, 3.8),
		"graze" if float(stop[1]) > JITTER else "look"], [_at(b[1]), 0.0, ""], [_at(b[0]), 9.0, ""]]


func _at(p: Array) -> Vector2:
	return Vector2(float(p[0]) + _rng.randf_range(-JITTER, JITTER), float(p[1]) + _rng.randf_range(-JITTER, JITTER))


## One comes out from between the trees, growing in softly, and goes its way.
func _appear(one: Dictionary) -> void:
	var it := Game.item_data(one["id"])
	if it.is_empty():   # (the herd's fawn: for show, not in the catalog)
		it = {"id": one["id"], "family": "wild", "young": true, "kind": "animal"}
	var way: Array = one["way"]
	var s: Vector2 = way[0][0]
	var mind := AnimalBehaviour.new(AnimalRig.of(it), _rng.randi(), Vector2.ONE)
	mind.pace = one["pace"]
	var a := Animal3D.create(it, mind, Vector3(s.x, 0.0, s.y), 1.0)
	var tour: Array[Vector2] = []
	var rests: Array[float] = []
	var acts: Array[String] = []
	for stop: Array in way.slice(1):
		var off: Vector2 = stop[0] - s
		tour.append(IsoProjection.grid_of(Vector3(off.x, 0.0, off.y)))
		rests.append(stop[1])
		acts.append(stop[2])
	mind.tour = tour
	mind.tour_rests = rests
	mind.tour_acts = acts
	mind.go_on()
	var first: Vector2 = way[1][0] - s
	a.heading = atan2(-first.y, first.x)
	a.housed = true
	a.set_meta(&"end", way[-1][0])
	_yard.add_child(a)
	a.update(0.0)
	_cast.append(a)
	var full := a.scale
	a.scale = full * HomeEvents.POP_FROM
	_yard.create_tween().tween_property(a, "scale", full, HomeEvents.POP_GROW).set_trans(Tween.TRANS_SINE)


## ..and is gone between the trees again.
func _go(a: Animal3D) -> void:
	var tw := _yard.create_tween()
	tw.tween_property(a, "scale", a.scale * HomeEvents.POP_FROM, HomeEvents.POP_GROW).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(a.queue_free)


func _finish(softly: bool) -> void:
	for a in _cast:
		if softly:
			_go(a)
		else:
			a.queue_free()
	_cast.clear()
	_to_come.clear()
	_outing = ""


# ---------------------------------------------------------------- helpers


## How many of `id` are to be seen now, or on their way.
func _shown(id: String) -> int:
	var n := 0
	for room in _rooms:
		n += int(room["id"] == id)
	for a in _cast:
		n += int(a.item_id() == id)
	for one in _to_come:
		n += int(one["id"] == id)
	return n


func _living() -> int:
	var n := 0
	for id: String in _owned:
		n += int(_owned[id])
	return n


func _is_cat(id: String) -> bool:
	return _cats.has(_kind(id))


func _lies(id: String) -> bool:
	return _kind(id) in (_data["lies"] as Array)


## The plain animal `id` is a type of (a Galaxy Tiger goes about as a tiger does), or itself.
static func _kind(id: String) -> String:
	return Game.limited.kind_of(id)


func _between(key: String) -> float:
	var span: Array = _data[key]
	return _rng.randf_range(float(span[0]), float(span[1]))
