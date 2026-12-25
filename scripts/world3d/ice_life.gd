class_name IceLife
extends ZooLife
## The animals of the Polar Lodge (owner, 25 Dec; claude/polar-home-design-2026-12-25).
## In its rooms they stand in little groups, two or three of a kind close together, the middle one higher on the straw,
## and hardly move: they blink and turn their heads (owner, 25 Dec: "very minimal animation"). A group changes only
## while nobody is looking.
## Out on the snow, the ice and in the water a little happens at a time (owner, 25 Dec: "parts of it throughout the day
## randomly"): at most one lively show and one calm one (data/zoo.json, the Lodge's `shows`), then a rest, then another.
## Nobody is in two places: never more of a kind are seen than live there (but for the young, which are for show).
## Nothing runs while the yard is not seen; at night all are in and the door has its "z z z". Who moves how is
## IceActor's; here are the floes that give under them, and the water.

const SNOW := 0.07           # how high the snow lies where they walk
const SHORE := 0.055         # ..and at the lake's edge
const FLOE_TOP := 0.08       # a floe's top over its foot
const FLOE_BACK := 24.0      # a floe on the water: how hard it comes back level, and how soon it is still..
const FLOE_CALMS := 2.0
const TILT_BACK := 11.0      # ..and the same of its tilt
const TILT_CALMS := 1.4
const FLOE_SINKS := 0.16     # how far one's weight presses it down, and tips it
const FLOE_TIPS := 2.6
const FLOE_BOB := 0.004
const STEP_MOST := 0.034     # seconds a floe is moved on by at once
const FRAME_MOST := 0.05
const OUT_SHARE := 0.7       # of those that live there, how many may be out at once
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
const BED_BACK := 0.07       # their chests, and the straw, this far behind the half door
const LOOK_FOR := Vector2(2.5, 7.0)   # seconds a head keeps the way it is turned..
const LOOK_FAR := 0.55       # ..how far it turns, and how fast
const LOOK_RATE := 0.8
const HEAD_LOW := 0.07       # it tips down a little as it turns
const LIVE_EVERY := 1.0 / 15.0
const KEPT_OUT := 4          # as many are kept for the shows, or half of those who live there
const STAGGER := 0.6         # seconds between two shows beginning: neither is a hitch
const LINE_GAP := 0.4        # seconds between two of a file going in
const DROPS := 9
const DROP := Color(0.93, 0.98, 1.0, 1.0)
const FLAKE := Color(1.0, 1.0, 1.0, 0.95)

var _floes: Array[Dictionary] = []   # {"node", "at", "r", "y", "vy", "tilt", "vt"}
var _groups: Array[Dictionary] = []  # in its rooms: {"room" (its place in ZooKit.rooms), "id", "kin", "straw"}
var _shows: Array[Dictionary] = []   # playing: {"name", "place", "actors", "line", "to_come"}
var _last := ""                      # the show that ended last
var _spray: DustPuffs                # drops of water and thrown snow (made at the first)
var _clock := 0.0


func _floes_of(model: Node3D) -> void:
	for part: Node3D in model.find_children(IceKit.FLOE + "_*", "Node3D", true, false):   # not-ui (a node class)
		var words := String(part.name).split("_")
		_floes.append({"node": part, "at": part.position, "r": int(words[2]) / 100.0, "y": 0.0, "vy": 0.0,
			"tilt": Vector2.ZERO, "vt": Vector2.ZERO, "number": int(words[1])})
	_floes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["number"] < b["number"])


## The shows playing now, by name (tests, and the picture tools).
func playing() -> Array:
	return _shows.map(func(show: Dictionary) -> String: return show["name"])


func outing() -> String:
	return "" if _shows.is_empty() else str(_shows[0]["name"])


func live_here(inside: Dictionary) -> void:
	_rooms.clear()   # (a Zoo's: its own groups stand here)
	_settled = 0
	_owned = {}
	for id: String in inside:
		if int(inside[id]) > 0:
			_owned[id] = int(inside[id])
	for group in _groups.duplicate():
		if _shown(group["id"]) > int(_owned.get(group["id"], 0)):
			_leave_room(group, true)
	for show in _shows.duplicate():
		for id: String in _ids_of(show):
			if _shown(id) > int(_owned.get(id, 0)) and not _for_show(id):
				_end(show, true)
				break
	if not AnimalBehaviour.night:
		_fill_rooms(true)
	_wait = minf(_wait, STAGGER)


func step(delta: float, seen: bool, cam: Camera3D) -> void:
	if seen and not AnimalBehaviour.night:
		if _settled != 0 or _groups.is_empty():
			_settled = 0
			_fill_rooms(true)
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
		_fill_rooms(true)   # (others look out when it is seen again)


func looking_out() -> Array[String]:
	var out: Array[String] = []
	for group in _groups:
		for k in (group["kin"] as Array).size():
			out.append(group["id"])
	return out


# ---------------------------------------------------------------- the rooms


## Every empty room gets a group of one kind, as long as enough are left for the shows.
func _fill_rooms(_at_once: bool) -> void:
	var places := ZooKit.rooms(_yard.spec(), _yard.footprint())
	for k in places.size():
		if _groups.any(func(group: Dictionary) -> bool: return group["room"] == k):
			continue
		var living := _living()
		var room := living - mini(KEPT_OUT, ceili(living / 2.0)) - looking_out().size()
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


## How well `n` of `id` suit room `k`: two or three better than one, a kind not in another room, the small ones up in a
## loft.
func _fits_well(places: Array[Dictionary], k: int, id: String, n: int) -> float:
	var out := 1.0 if n > 1 else 0.01
	if _groups.any(func(group: Dictionary) -> bool: return _kind(group["id"]) == _kind(id)):
		out *= 0.05
	if not places[k]["loft"] and places[-1]["loft"] and BuildingFill.height_of(id) < BIG:
		out *= 0.2
	return out


## How many of `id` stand side by side in `place` (0: too big for it).
func _slots(place: Dictionary, id: String) -> int:
	if place["loft"] and BuildingFill.height_of(id) >= BIG:
		return 0
	var most := GROUP if int(Quality.value("yard_most")) > KEPT_OUT else GROUP_WEAK
	return mini(most, int((float(place["wide"]) - OFF_WALL * 2.0) / BuildingFill.size_of(id).y))


func _group(k: int, place: Dictionary, id: String, n: int) -> Dictionary:
	var wide := BuildingFill.size_of(id).y * float(SLIM.get(_kind(id), 1.0))
	var back := SET_BACK if SLIM.has(_kind(id)) else 0.0
	var each := minf((float(place["wide"]) - OFF_WALL * 2.0) / n, wide + APART)
	var left := OFF_WALL + each / 2.0 - float(place["wide"]) / 2.0
	var bed: Vector2 = BED["loft" if place["loft"] else ("big" if BuildingFill.height_of(id) >= BIG else "small")]
	var at: Vector3 = place["at"] - Vector3(0, 0, BED_BACK)
	var straw := Instancer.copy_of(Instancer.key_of(["ice_straw", n, each, bed]), _straw.bind(n, each, bed))
	straw.position = at + Vector3(left, 0, 0)
	_yard.add_child(straw)
	var kin: Array[Dictionary] = []
	for i in n:
		var mind := AnimalBehaviour.new(AnimalRig.of(Game.item_data(id)), _rng.randi(), Vector2.ZERO)
		var a := Animal3D.create(Game.item_data(id), mind, at, 1.0)
		mind.face = YardLife.TOWARD
		mind.keep_facing = true
		mind.posted = true
		a.heading = YardLife.TOWARD
		a.housed = true
		a.home = at + Vector3(left + i * each, _straw_high(i, n, bed),
			-Animal3D.chest_of(id, LYING_CHEST) * a.drawn_size() - back * i)
		_yard.add_child(a)
		a.update(0.0)
		kin.append({"a": a, "look": 0.0, "to": 0.0, "in": _rng.randf_range(0.5, LOOK_FOR.y),
			"due": _rng.randf() * LIVE_EVERY})
	return {"room": k, "id": id, "kin": kin, "straw": straw}


static func _straw_high(i: int, n: int, bed: Vector2) -> float:
	return bed.x + (bed.y if n > 1 and i == 1 else 0.0)


## The straw `n` of them stand on, each on its own block, the first's front in the middle of it at the origin.
static func _straw(n: int, each: float, bed: Vector2) -> Node3D:
	var made := Node3D.new()
	for i in n:
		var x := (i - 0.5) * each
		ModelKit.box(made, Vector3(x + 0.004, 0, -BED_DEEP), Vector3(x + each - 0.004, _straw_high(i, n, bed), 0),
			ModelKit.paint(ZooKit.STRAW.darkened(0.06 * (i % 2))))
	return ModelKit.bake(made)


## They stand still, blink, and now and then turn their heads: one that does neither is not posed at all.
func _step_rooms(delta: float) -> void:
	for group in _groups:
		for one: Dictionary in group["kin"]:
			one["due"] += delta
			if one["due"] < LIVE_EVERY:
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


# ---------------------------------------------------------------- the shows


func _step_outing(delta: float, _cam: Camera3D) -> void:
	var dt := minf(delta, FRAME_MOST)
	_clock += dt
	for show in _shows.duplicate():
		_play(show, dt)
	_move_floes(dt)
	_wait -= delta
	if _wait <= 0.0:
		_wait = STAGGER if start() else _between("rest")


## A show begins now: `which`, or one by their weights of those whose places are free and whose animals live here and
## may go out. Whether one did.
func start(which := "") -> bool:
	var rows: Dictionary = _data["shows"]
	if which == "":
		var able: Array = rows.keys().filter(func(k: String) -> bool: return not _cast_of(rows[k]).is_empty())
		if able.size() > 1:
			able.erase(_last)   # (not the same one again while there is another)
		var k := RollSystem.weighted_index(_rng, able.map(func(k: String) -> float: return float(rows[k]["weight"])))
		if k < 0:
			return false
		which = able[k]
	var cast := _cast_of(rows[which])
	if cast.is_empty():
		return false
	var show := {"name": which, "place": rows[which]["place"], "actors": [], "line": [], "to_come": cast, "in": 0.0}
	_shows.append(show)
	return true


## Who plays in show `row`: [{"id", and the row of its `cast`}], as many as may be out and live here, or [] when its
## places are taken or its first is not to be had.
func _cast_of(row: Dictionary) -> Array:
	for show in _shows:
		if (show["place"] as Array).any(func(at: String) -> bool: return at in (row["place"] as Array)):
			return []
	var room := _may_be_out() - _out_now()
	var taken := {}
	var out := []
	for part: Dictionary in row["cast"]:
		if room <= 0:
			break
		var id := str(part.get("young", ""))
		if id == "":
			var able := _free_to_go(part["kinds"], taken)
			if able.is_empty():
				if out.is_empty():
					return []
				continue
			id = able[_rng.randi() % able.size()]
			taken[id] = int(taken.get(id, 0)) + 1
			room -= 1
		out.append({"id": id, "part": part})
	return out


## Those of `kinds` who live here and are neither out nor in a room, `taken` ({id: how many}) spoken for.
func _free_to_go(kinds: Array, taken: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for id: String in _owned:
		if _kind(id) in kinds and _shown(id) + int(taken.get(id, 0)) < int(_owned[id]):
			out.append(id)
	return out


## How many may be out at once, the young ones for show not counted.
func _may_be_out() -> int:
	return mini(int(Quality.value("yard_most")) - 1, ceili(_living() * OUT_SHARE))


func _out_now() -> int:
	var n := 0
	for show in _shows:
		for id: String in _ids_of(show):
			n += int(not _for_show(id))
	return n


func _outside(id: String) -> int:
	var n := 0
	for show in _shows:
		n += _ids_of(show).count(id)
	return n


static func _ids_of(show: Dictionary) -> Array:
	return (show["actors"] as Array).map(func(one: IceActor) -> String: return one.id) \
		+ (show["line"] as Array).map(func(one: Dictionary) -> String: return (one["a"] as Animal3D).item_id()) \
		+ (show["to_come"] as Array).map(func(one: Dictionary) -> String: return one["id"])


## Whether `id` is one of the young, which are not in the catalog.
static func _for_show(id: String) -> bool:
	return Game.item_data(id).is_empty()


func _shown(id: String) -> int:
	return _outside(id) + looking_out().count(id)


func _play(show: Dictionary, dt: float) -> void:
	if not (show["to_come"] as Array).is_empty():
		show["in"] -= dt
		if show["in"] <= 0.0:
			_enter(show)
		return
	var over := true
	for one: IceActor in show["actors"]:
		if not one.over:
			one.step(self, dt)
			if one.over:
				_leave(one.animal, one.softly)
		over = over and one.over
	for one: Dictionary in show["line"]:
		if over and not one.has("left"):
			one["left"] = LINE_GAP * float(one["place"])
		if one.has("left"):
			one["left"] -= dt
			if one["left"] <= 0.0:
				if not one.get("gone", false):
					one["gone"] = true
					_leave(one["a"], true)
				continue
			over = false
		_follow(one, dt)
	if over:
		_shows.erase(show)
		_last = show["name"]
		_wait = maxf(_wait, _between("rest"))


## Its cast comes out: the actors, then those who walk behind one of them.
func _enter(show: Dictionary) -> void:
	var all: Array[Animal3D] = []
	for one: Dictionary in show["to_come"]:
		var part: Dictionary = one["part"]
		var face := IceActor.faces(float(part["face"]))
		var a := _stand_out(one["id"], place(part["at"]), face, float(part.get("high", SNOW)))
		if part.has("behind"):
			var ahead := all[int(part["behind"])] if int(part["behind"]) < all.size() else all[-1]
			var mind := a.behaviour
			mind.leader = ahead.behaviour
			mind.gap = IsoProjection.grid_of(Vector3(float(part["gap"]), 0, 0)).length()
			mind.pace = 1.0
			(show["line"] as Array).append({"a": a, "ahead": ahead, "place": (show["line"] as Array).size() + 1})
		else:
			var actor := IceActor.create(a, part["plan"], face, float(part.get("heavy", 0.12)))
			actor.on = floe_at(a.home)
			(show["actors"] as Array).append(actor)
		all.append(a)
	(show["to_come"] as Array).clear()


## `id` stands out at `at`, growing in softly.
func _stand_out(id: String, at: Vector3, face: float, high: float) -> Animal3D:
	var it := Game.item_data(id)
	if it.is_empty():   # (the young, for show: not in the catalog)
		it = {"id": id, "family": "polar", "young": true, "kind": "animal"}
	at.y = high
	var a := Animal3D.create(it, AnimalBehaviour.new(AnimalRig.of(it), _rng.randi(), Vector2.ZERO), at, 1.0)
	a.behaviour.offset = Vector2.ZERO
	a.behaviour.face = face
	a.heading = face
	a.housed = true
	_yard.add_child(a)
	a.update(0.0)
	_cast.append(a)
	if high >= 0.0:
		var full := a.scale
		a.scale = full * HomeEvents.POP_FROM
		_yard.create_tween().tween_property(a, "scale", full, HomeEvents.POP_GROW).set_trans(Tween.TRANS_SINE)
	return a


## One of a file keeps behind the one ahead, at its pace.
func _follow(one: Dictionary, dt: float) -> void:
	var a: Animal3D = one["a"]
	var ahead: Animal3D = one["ahead"]
	if is_instance_valid(ahead):
		a.behaviour.leader_from = IsoProjection.grid_of(ahead.home - a.home)
		a.behaviour.pace = ahead.behaviour.pace
	a.behaviour.update(dt)
	a.update(dt)


func _leave(a: Animal3D, softly: bool) -> void:
	_cast.erase(a)
	if softly:
		_go(a)
	else:
		a.queue_free()


func _end(show: Dictionary, softly: bool) -> void:
	for one: IceActor in show["actors"]:
		if not one.over:
			_leave(one.animal, softly)
	for one: Dictionary in show["line"]:
		if not one.get("gone", false):
			_leave(one["a"], softly)
	_shows.erase(show)


func _finish(softly: bool) -> void:
	for show in _shows.duplicate():
		_end(show, softly)
	_wait = STAGGER


# ---------------------------------------------------------------- the floes, the water, the snow


## Where `p` ([x, z]) is: on a floe, in the lake, at its edge or on the snow.
func place(p: Array) -> Vector3:
	var at := Vector3(float(p[0]), SNOW, float(p[1]))
	var floe := floe_at(at)
	if floe >= 0:
		at.y = top_of(floe, at)
		return at
	var lake := ZooKit.of(_yard.spec(), "ice_lake")
	var off := Vector2((at.x - float(lake["at"][0])) / float(lake["rx"]),
		(at.z - float(lake["at"][1])) / float(lake["rz"]))
	at.y = IceActor.WATER if off.length() < 0.93 else (SHORE if off.length() < 1.2 else SNOW)
	return at


## The floe under `at`, -1 for none.
func floe_at(at: Vector3) -> int:
	for k in _floes.size():
		if Vector2(at.x - _floes[k]["at"].x, at.z - _floes[k]["at"].z).length() < float(_floes[k]["r"]):
			return k
	return -1


## How high floe `k`'s top is at `at`.
func top_of(k: int, at: Vector3) -> float:
	var f := _floes[k]
	return f["at"].y + FLOE_TOP + f["y"] + (at.x - f["at"].x) * f["tilt"].x - (at.z - f["at"].z) * f["tilt"].y


func tilt_of(k: int) -> Vector2:
	return _floes[k]["tilt"] if k >= 0 else Vector2.ZERO


## One lands on floe `k`, or springs off it, at `at`: it dips and tips, and the water round it rings.
func knock(k: int, at: Vector3, hard: float) -> void:
	var f := _floes[k]
	f["vy"] -= hard
	f["vt"] += Vector2(f["at"].x - at.x, at.z - f["at"].z) * hard * 9.0
	ring(f["at"], float(f["r"]) * 1.7, float(f["r"]) * 3.4, 1.5)


func _move_floes(delta: float) -> void:
	var press: Array[float] = []
	var tip: Array[Vector2] = []
	for k in _floes.size():
		press.append(0.0)
		tip.append(Vector2.ZERO)
	for show in _shows:
		for one: IceActor in show["actors"]:
			if one.on >= 0 and not one.over:
				var f := _floes[one.on]
				press[one.on] += one.heavy
				tip[one.on] += Vector2(f["at"].x - one.at.x, one.at.z - f["at"].z) * one.heavy
	var steps := maxi(ceili(delta / STEP_MOST), 1)
	var dt := delta / steps
	for k in _floes.size():
		var f := _floes[k]
		for s in steps:
			f["vy"] += (-FLOE_BACK * f["y"] - FLOE_CALMS * f["vy"] - press[k] * FLOE_SINKS / f["r"]) * dt
			f["y"] += f["vy"] * dt
			f["vt"] += (-TILT_BACK * f["tilt"] - TILT_CALMS * f["vt"] + tip[k] * FLOE_TIPS / f["r"]) * dt
			f["tilt"] += f["vt"] * dt
		var node: Node3D = f["node"]
		if is_instance_valid(node):
			node.position = f["at"] + Vector3(0, f["y"] + sin(_clock * 1.3 + f["at"].x * 5.0) * FLOE_BOB, 0)
			node.rotation = Vector3(f["tilt"].y, 0.0, f["tilt"].x)


func ring(at: Vector3, from: float, to: float, life: float) -> void:
	var rings := _yard.rings()
	if rings != null:
		rings.ring(_yard.to_global(Vector3(at.x, IceActor.WATER + 0.005, at.z)), from, to, life)


## Something goes into the water at `at`, or comes out: rings, and drops thrown up.
func splash(at: Vector3, big: float) -> void:
	var rings := _yard.rings()
	if rings != null:
		rings.splash(_yard.to_global(Vector3(at.x, IceActor.WATER + 0.006, at.z)), big)
	for k in int(DROPS * big) + 3:
		var way := _rng.randf() * TAU
		var out := _rng.randf_range(0.12, 0.42) * big
		var up := _rng.randf_range(0.7, 1.45) * sqrt(big)
		_throw(Vector3(at.x, IceActor.WATER, at.z), Vector3(cos(way) * out, up, sin(way) * out),
			_rng.randf_range(0.026, 0.05) * big, 2.0 * up / IceActor.GRAVITY, DROP, 1.0)


## A little snow thrown up at `at`.
func powder(at: Vector3, way: Vector3) -> void:
	_throw(at, way * 1.6 + Vector3(0, 0.12, 0), 0.05, 0.45, FLAKE, 1.4)


func _throw(at: Vector3, way: Vector3, size: float, life: float, tint: Color, grow: float) -> void:
	if _spray == null:
		_spray = DustPuffs.new()
		_spray.fall = IceActor.GRAVITY
		_yard.add_child(_spray)
	_spray.emit(at, way, size, life, tint, grow)
