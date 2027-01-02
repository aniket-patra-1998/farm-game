class_name ZooLife
extends RefCounted
## The animals of a home with open rooms (Habitat.rooms), run by its yard (BuildingFill): the Zoo's (owner, 24 Dec) and,
## with lives of their own outside (StageLife), the Winter and the Savanna Habitats'.
## In its rooms they stand in little groups, two or three of a kind close together, the middle one higher on the straw,
## and hardly move: they blink and turn their heads (owner, 25 Dec: "very minimal animation like only blinking and head
## tilting", "2 or 3 animals of the same type"); big cats lie in a loft with their chins over its rail. A group changes
## only while nobody is looking.
## Now and then one of the rest, or a little herd of deer, comes out of the wood on one side, goes down to the water,
## and on into the wood on the other. Outings are only while the yard is seen, never at night nor begun in the rain; at
## night the rooms are empty and the door has its "z z z".
## Nothing here is owned, saved or counted: it shows who lives there, never more of a kind than there are (but for a
## herd's fawn, which is for show). What goes out and how often is data/zoo.json `life`; the ways are the wood's own
## (`ends`, `lane`, `water` of the zoo_wood record in data/building_models.json).

const LYING_CHEST := 9.0     # (a chest height over any animal's: its foremost point)
const LIES_AHEAD := 0.06     # one lying in a loft has its chin this far over the rail
const LYING_DROP := 0.03
const GROUP := 3              # as many of a kind in a room at most
const GROUP_WEAK := 2         # ..and on a level that shows few animals (Quality yard_most)
const APART := 0.02          # tiles between two of them; and off its left wall, the side the farm sees into
const OFF_WALL := 0.05
const SLIM := {"reindeer": 0.62}   # one wide by its antlers alone stands this much of its width from the next..
const SET_BACK := 0.13       # ..who is this much further in, so both are seen
const BIG := 0.3             # one taller than this stands on a low bed of straw, a smaller one on bales
# how high their straw is, and how much higher the middle one's
const BED := {"big": Vector2(0.1, 0.0), "small": Vector2(0.2, 0.1), "loft": Vector2(0.05, 0.06)}   # how high
const BED_DEEP := 0.42
const STRAW_BACK := 0.05     # (straw never reaches through a half door)
const BED_BACK := 0.07       # their chests, and the straw, this far behind the half door
const LOOK_FOR := Vector2(2.5, 7.0)   # seconds a head keeps the way it is turned..
const LOOK_FAR := 0.55       # ..how far it turns, and how fast
const LOOK_RATE := 0.8
const HEAD_LOW := 0.07       # it tips down a little as it turns
const LIVE_EVERY := 1.0 / 15.0
const CALM := 2              # (in a home that is not among the nearest: YardTurns)
const KEPT_OUT := 4          # as many are kept for the shows, or half of those who live there
const JITTER := 0.05         # tiles: no two outings walk quite the same line
const ARRIVED := 0.14        # tiles: this near its way's end, one goes into the wood
const LEAST_WAIT := 1.6      # seconds between a room's animal stepping back and the same one coming out of the wood
const HERD_APART := 0.6      # seconds between two of a herd
# Where a herd stops along the lane when it comes from the right: x, and how far down to the water (against `reach`).
const HERD_STOPS := [[1.6, 0.32], [2.02, 0.26], [3.08, 0.24], [3.54, 0.34], [2.62, 0.02]]

var _yard: BuildingFill
var _data := {}
var _wood := {}
var _groups: Array[Dictionary] = []  # in its rooms: {"room" (its place in Habitat.rooms), "id", "kin", "straw"}
var _rng := RandomNumberGenerator.new()
var _owned := {}
var _cast: Array[Animal3D] = []      # out on the lawn now
var _to_come: Array[Dictionary] = [] # ..and still to come out of the wood: {"id", "in" (seconds), "way", ...}
var _outing := ""                    # the outing now, "" for none
var _wait := 2.0                     # seconds to the next outing
var _settled := 0                    # out of sight it has settled for the day (1) or the night (2); 0: it has not


## The life of `yard`'s home (Habitat.life_of), null for a building that is no habitat.
static func of(yard: BuildingFill, model: Node3D) -> ZooLife:
	var life := Habitat.life_of(yard.spec())
	if life == null:
		return null
	life._yard = yard
	life._set_stage(model)
	life._data = Game.zoo.of(yard.building()).get("life", {})
	life._wood = ZooKit.of(yard.spec(), "zoo_wood")
	life._rng.seed = yard.uid * 7 + 3
	return life


## What it needs of its home's model `_model`, or adds to its yard (the ice's floes, the savanna's dry grass).
func _set_stage(_model: Node3D) -> void:
	pass


## Who lives there now ({id: how many}): whoever has left is gone, and an empty room gets a group.
func live_here(inside: Dictionary) -> void:
	_settled = 0
	_owned = {}
	for id: String in inside:
		if int(inside[id]) > 0:
			_owned[id] = int(inside[id])
	for group in _groups.duplicate():
		if _shown(group["id"]) > int(_owned.get(group["id"], 0)):
			_leave_room(group, true)
	if not AnimalBehaviour.night:
		_fill_rooms()


## Each frame: `seen` the yard is in view and near enough to tell its animals.
func step(delta: float, seen: bool, cam: Camera3D) -> void:
	if seen and not AnimalBehaviour.night:
		if _settled != 0 or _groups.is_empty():
			_settled = 0
			_fill_rooms()
		_step_rooms(delta)
		_step_outing(delta, cam)
		return
	var settled := 2 if AnimalBehaviour.night else 1
	if _settled == settled:
		return   # (nobody sees it, or all are asleep: nothing to work out)
	_settled = settled
	_finish(seen)
	for group in _groups.duplicate():
		_leave_room(group, seen)
	if not AnimalBehaviour.night:
		_fill_rooms()   # (others look out when it is seen again)


## Who stands in its rooms now, and who is out (tests, and the picture tools).
func looking_out() -> Array[String]:
	var out: Array[String] = []
	for group in _groups:
		for k in (group["kin"] as Array).size():
			out.append(group["id"])
	return out


func outside() -> Array[Animal3D]:
	return _cast


func outing() -> String:
	return _outing


## Everyone out does what a poked animal does (a harvest, a tap).
func cheer() -> void:
	for a in _cast:
		a.behaviour.poke()


# ---------------------------------------------------------------- the rooms


## Every empty room gets a group of one kind, as long as enough are left for the shows.
func _fill_rooms() -> void:
	var places := Habitat.rooms(_yard.spec(), _yard.footprint())
	for k in places.size():
		if not _room_open(k) or _groups.any(func(group: Dictionary) -> bool: return group["room"] == k):
			continue
		var living := _living()
		var room := living - mini(KEPT_OUT, _kept_out(living)) - looking_out().size()
		var ids: Array[String] = []
		var many: Array[int] = []
		var weights: Array[float] = []
		for id: String in _owned:
			var n := mini(mini(_slots(places[k], id), int(_owned[id]) - _shown(id)), room)
			if n > 0:
				ids.append(id)
				many.append(n)
				weights.append(_fits_well(places, k, id, n))
		var which := RollSystem.weighted_index(_rng, weights)
		if which >= 0:
			_groups.append(_group(k, places[k], ids[which], many[which]))


## Whether room `k` has anyone in it now.
func _room_open(_k: int) -> bool:
	return true


## The straw of room `place` for one of `id`: how high, and how much higher the middle one's.
static func _bed(place: Dictionary, id: String) -> Vector2:
	return place.get("bed", BED["loft" if place["loft"] else ("big" if height_in_home(id) >= BIG else "small")])


## How many of `living` are left for outside: one alone looks out of a Zoo's window.
func _kept_out(living: int) -> int:
	return floori(living / 2.0)


## How well `n` of `id` suit room `k`: two or three better than one, a kind not in another room, the small ones up in a
## loft.
func _fits_well(places: Array[Dictionary], k: int, id: String, n: int) -> float:
	var out := 1.0 if n > 1 else 0.01
	if _groups.any(func(group: Dictionary) -> bool: return _kind(group["id"]) == _kind(id)):
		out *= 0.05
	if not places[k]["loft"] and places[-1]["loft"] and (_lies(id) or height_in_home(id) < BIG):
		out *= 0.2
	return out


## How long and wide `id` is in its home, and how tall: every room and place here is measured with these.
static func size_in_home(id: String) -> Vector2:
	return BuildingFill.size_of(id) * ScaleGuide.home_scale(id)


static func height_in_home(id: String) -> float:
	return BuildingFill.height_of(id) * ScaleGuide.home_scale(id)


## How many of `id` stand side by side in `place` (0: too big for it, or too tall: a giraffe's head went through the
## Savanna's roof; `tall` is a room's height, where its kit says it).
func _slots(place: Dictionary, id: String) -> int:
	var high := height_in_home(id)
	var bed := _bed(place, id)
	if not (place["loft"] and _lies(id)) and high + bed.x + bed.y > float(place.get("tall", INF)):
		return 0
	if place["loft"] and not _lies(id) and high >= BIG:
		return 0
	var most := mini(int(place.get("most", GROUP)), GROUP if int(Quality.value("yard_most")) > KEPT_OUT else GROUP_WEAK)
	return mini(most, int((float(place["wide"]) - OFF_WALL * 2.0) / size_in_home(id).y))


func _group(k: int, place: Dictionary, id: String, n: int) -> Dictionary:
	var wide := size_in_home(id).y * float(SLIM.get(_kind(id), 1.0))
	var back := SET_BACK if SLIM.has(_kind(id)) else 0.0
	var each := minf((float(place["wide"]) - OFF_WALL * 2.0) / n, wide + APART)
	var left := OFF_WALL + each / 2.0 - float(place["wide"]) / 2.0
	var bed := _bed(place, id)
	var at: Vector3 = place["at"] - Vector3(0, 0, float(place.get("back", BED_BACK)))
	var deep := float(place.get("deep", BED_DEEP))
	var lies: bool = place["loft"] and _lies(id)
	if lies:   # (on the boards, their chins over the rail)
		bed = Vector2(float(place["leaf"]) - LYING_DROP, 0.0)
		at.z += BED_BACK + LIES_AHEAD
	var straw := Node3D.new() if lies else Instancer.copy_of(Instancer.key_of(["room_straw", n, each, bed, deep]),
		_straw.bind(n, each, bed, deep))
	straw.position = Vector3(at.x + left, at.y, minf(at.z, (place["at"] as Vector3).z - STRAW_BACK))
	_yard.add_child(straw)
	var kin: Array[Dictionary] = []
	for i in n:
		var mind := AnimalBehaviour.new(AnimalRig.of(Game.item_data(id)), _rng.randi(), Vector2.ZERO)
		var a := Animal3D.create(Game.item_data(id), mind, at, ScaleGuide.home_scale(id))
		mind.face = YardLife.TOWARD
		mind.keep_facing = true
		mind.posted = true
		a.heading = YardLife.TOWARD
		a.housed = true
		a.home = at + Vector3(left + i * each, _straw_high(i, n, bed),
			-Animal3D.chest_of(id, LYING_CHEST) * a.drawn_size() - back * i)
		_yard.add_child(a)
		mind.pose.lie = float(lies)
		a.update(0.0)
		kin.append({"a": a, "look": 0.0, "to": 0.0, "in": _rng.randf_range(0.5, LOOK_FOR.y),
			"due": _rng.randf() * LIVE_EVERY})
	return {"room": k, "id": id, "kin": kin, "straw": straw, "lies": lies}


static func _straw_high(i: int, n: int, bed: Vector2) -> float:
	return bed.x + (bed.y if n > 1 and i == 1 else 0.0)


## The straw `n` of them stand on, each on its own block, the first's front in the middle of it at the origin.
static func _straw(n: int, each: float, bed: Vector2, deep: float) -> Node3D:
	var made := Node3D.new()
	for i in n:
		var x := (i - 0.5) * each
		ModelKit.box(made, Vector3(x + 0.004, 0, -deep), Vector3(x + each - 0.004, _straw_high(i, n, bed), 0),
			ModelKit.paint(ZooKit.STRAW.darkened(0.06 * (i % 2))))
	return ModelKit.bake(made)


## They stand still, blink, and now and then turn their heads: one that does neither is not posed at all.
func _step_rooms(delta: float) -> void:
	for group in _groups:
		for one: Dictionary in group["kin"]:
			one["due"] += delta
			if one["due"] < LIVE_EVERY * (1 if _yard.near else CALM):
				continue
			var dt: float = minf(one["due"], 0.1)
			one["due"] = 0.0
			one["in"] -= dt
			if one["in"] <= 0.0:
				one["in"] = _rng.randf_range(LOOK_FOR.x, LOOK_FOR.y)
				one["to"] = [0.0, -LOOK_FAR, LOOK_FAR][_rng.randi() % 3]
			var a: Animal3D = one["a"]
			var pose := a.behaviour.pose
			var shut := pose.blink
			a.behaviour.stand_still(dt)
			var was: float = one["look"]
			one["look"] = move_toward(was, one["to"], LOOK_RATE * dt)
			var turned := smoothstep(0.0, LOOK_FAR, absf(one["look"]))
			pose.look = signf(one["look"]) * LOOK_FAR * turned
			pose.head = HEAD_LOW * turned
			pose.lie = float(group["lies"])
			pose.tail = 0.0
			pose.stride = 0.0
			if was != one["look"] or shut != pose.blink:
				a.update(dt)


func _leave_room(group: Dictionary, softly: bool) -> void:
	for one: Dictionary in group["kin"]:
		if softly:
			_go(one["a"])
		else:
			(one["a"] as Node).queue_free()
	(group["straw"] as Node).queue_free()
	_groups.erase(group)


# ---------------------------------------------------------------- the outings


func _step_outing(delta: float, cam: Camera3D) -> void:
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
	if _wait <= 0.0 and _yard.may_show:
		_wait = _between("every")
		if AnimalBehaviour.rain < AnimalRig.weather("turn_from", 0.3):
			start()


## An outing begins now: `which` of data/zoo.json `life.outings`, or one by their weights of those whose animals live
## here and are not in a room. Whether one did.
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
	var from := _rng.randi() % 2
	for k in who.size():
		var way := _herd_way(k, from) if who.size() > 1 else _lone_way(from)
		_to_come.append({"id": who[k], "in": k * HERD_APART, "way": way, "pace": float(row["pace"])
			* (1.0 if not AnimalRig.of(BuildingFill.item_of(who[k])).young else 1.1)})
	return true


## Who goes on an outing of `row`: one of its kinds, or as many as its `most`, whoever leads first.
func _members(row: Dictionary) -> Array[String]:
	var left := {}
	for kind: String in row["kinds"]:
		for id: String in _owned:
			if _kind(id) == kind and int(_owned[id]) > _shown(id):
				left[id] = int(_owned[id]) - _shown(id)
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
	var a := Animal3D.create(it, mind, Vector3(s.x, 0.0, s.y), ScaleGuide.home_scale(str(it.get("id", ""))))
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
	var n := looking_out().count(id)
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


func _lies(id: String) -> bool:
	return _kind(id) in (_data.get("lies", []) as Array)


## The plain animal `id` is a type of (a Galaxy Tiger goes about as a tiger does), or itself.
static func _kind(id: String) -> String:
	return Game.limited.kind_of(id)


func _between(key: String) -> float:
	var span: Array = _data[key]
	return _rng.randf_range(float(span[0]), float(span[1]))
