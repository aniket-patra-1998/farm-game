class_name StageLife
extends ZooLife
## The animals of a home of wild ones that puts on little shows outside (our own touch; owner, 25 Dec), whatever its
## ground is: the ice's (IceLife), the savanna's (SavannaLife). In its rooms they are as a Zoo's are (ZooLife).
## A little happens at a time ("parts of it throughout the day randomly"): the shows of the home's row in data/zoo.json,
## one at each place, then a rest, then another. Nobody is in two places: never more of a kind are seen than live there
## (but for the young, which are for show). Nothing runs while the yard is not seen; at night all are in and the door
## has its "z z z". Who moves how is StageActor's. What a home says of its own ground: `place`, `ground`,
## `footing_at` and its fellows, `_move_ground`.

const FRAME_MOST := 0.05
const OUT_SHARE := 0.7       # of those that live there, how many may be out at once
const STAGGER := 0.6         # seconds between two shows beginning: neither is a hitch
const LINE_GAP := 0.4        # seconds between two of a file going in
const GO_IN := [["go"]]      # the plan of one who was to follow another that is not there any more
const DROPS := 9
const DROP := Color(0.93, 0.98, 1.0, 1.0)
const SHOWER := Color(0.5, 0.82, 1.0, 1.0)   # (a shower's drops: seen against pale grass as well as the water)
const FLAKE := Color(1.0, 1.0, 1.0, 0.95)

var showering := 0                   # how many shower (they share the drops there are), counted once a step
var _shows: Array[Dictionary] = []   # playing: {"name", "place", "actors", "line", "to_come"}
var _last := ""                      # the show that ended last
var _spray: DustPuffs                # drops of water and thrown snow (made at the first)
var _clock := 0.0
var _late := 0.0                     # seconds not played yet
var _skipped := false                # whether the last frame was let go by


## The shows playing now, by name (tests, and the picture tools).
func playing() -> Array:
	return _shows.map(func(show: Dictionary) -> String: return show["name"])


func outing() -> String:
	return "" if _shows.is_empty() else str(_shows[0]["name"])


func live_here(inside: Dictionary) -> void:
	super(inside)
	for show in _shows.duplicate():
		for id: String in _ids_of(show):
			if _shown(id) > int(_owned.get(id, 0)) and not _for_show(id):
				_end(show, true)
				break
	_wait = minf(_wait, STAGGER)


# ---------------------------------------------------------------- the shows


func _step_outing(delta: float, _cam: Camera3D) -> void:
	# (not among the nearest homes, every other frame does, while two together are no more than a step may be)
	_late += delta
	if not _yard.near and not _skipped and _late + delta <= FRAME_MOST:
		_skipped = true
		return
	_skipped = false
	var dt := minf(_late, FRAME_MOST)
	_wait -= _late
	_late = 0.0
	_clock += dt
	showering = _showers()
	for show in _shows.duplicate():
		_play(show, dt)
	_move_ground(dt)
	if _wait <= 0.0 and _yard.may_show:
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


## (one alone is out on the snow, not in a room)
func _kept_out(living: int) -> int:
	return ceili(living / 2.0)


func _shown(id: String) -> int:
	return looking_out().count(id) + _out(id)


## How many may be out at once, the young ones for show not counted.
func _may_be_out() -> int:
	return mini(int(Quality.value("yard_most")) - 1, ceili(_living() * OUT_SHARE))


func _out_now() -> int:
	var n := 0
	for show in _shows:
		for id: String in _ids_of(show):
			n += int(not _for_show(id))
	return n


func _out(id: String) -> int:
	var n := 0
	for show in _shows:
		n += _ids_of(show).count(id)
	return n


static func _ids_of(show: Dictionary) -> Array:
	return (show["actors"] as Array).map(func(one: StageActor) -> String: return one.id) \
		+ (show["line"] as Array).map(func(one: Dictionary) -> String: return one["id"]) \
		+ (show["to_come"] as Array).map(func(one: Dictionary) -> String: return one["id"])


## Whether `id` is one of the young, which are not in the catalog.
static func _for_show(id: String) -> bool:
	return Game.item_data(id).is_empty()


func _play(show: Dictionary, dt: float) -> void:
	if not (show["to_come"] as Array).is_empty():
		show["in"] += dt
		var none_yet := (show["actors"] as Array).is_empty()
		_enter(show)
		if none_yet:
			return
	var over := (show["to_come"] as Array).is_empty()
	for one: StageActor in show["actors"]:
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


## The next of its cast whose time it is comes out (`after`: this many seconds into the show): the actors, then those
## who walk behind one of them.
func _enter(show: Dictionary) -> void:
	var all: Array = show.get_or_add("all", [])   # (who has come out so far)
	for one: Dictionary in (show["to_come"] as Array).duplicate():
		var part: Dictionary = one["part"]
		if float(part.get("after", 0.0)) > float(show["in"]):
			continue
		(show["to_come"] as Array).erase(one)
		var face := StageActor.faces(float(part["face"]))
		var a := _stand_out(one["id"], place(part["at"]), face, float(part.get("high", ground())),
			float(part.get("size", 1.0)))
		# (untyped: the one ahead may have gone in and been freed, and a freed one cannot be put in a typed variable)
		var ahead: Variant = null
		if part.has("behind"):
			ahead = all[int(part["behind"])] if int(part["behind"]) < all.size() else all[-1]
		if is_instance_valid(ahead):
			var mind := a.behaviour
			mind.leader = ahead.behaviour
			mind.gap = IsoProjection.grid_of(Vector3(float(part["gap"]), 0, 0)).length()
			mind.pace = 1.0
			(show["line"] as Array).append({"a": a, "id": one["id"], "ahead": ahead,
				"place": (show["line"] as Array).size() + 1})
		else:
			var actor := StageActor.create(a, part.get("plan", GO_IN), face, float(part.get("heavy", 0.12)))
			actor.footing = footing_at(a.home)
			(show["actors"] as Array).append(actor)
		all.append(a)
		return   # (one a frame: making four at once was a hitch)


## `id` stands out at `at`, growing in softly.
func _stand_out(id: String, at: Vector3, face: float, high: float, size := 1.0) -> Animal3D:
	var it := Game.item_data(id)
	if it.is_empty():   # (the young, for show: not in the catalog)
		it = {"id": id, "family": _family(), "young": true, "kind": "animal"}
	at.y = high
	var a := Animal3D.create(it, AnimalBehaviour.new(AnimalRig.of(it), _rng.randi(), Vector2.ZERO), at,
		size * ScaleGuide.home_scale(str(it.get("id", ""))))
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


## One of a file keeps behind the one ahead, at its pace; when that one has gone in and been freed, it goes on alone.
func _follow(one: Dictionary, dt: float) -> void:
	var a: Animal3D = one["a"]
	var ahead: Variant = one["ahead"]
	if is_instance_valid(ahead):
		a.behaviour.leader_from = IsoProjection.grid_of((ahead as Animal3D).home - a.home)
		a.behaviour.pace = (ahead as Animal3D).behaviour.pace
	a.behaviour.update(dt)
	a.go(dt)


func _leave(a: Animal3D, softly: bool) -> void:
	_cast.erase(a)
	if softly:
		_go(a)
	else:
		a.queue_free()


func _end(show: Dictionary, softly: bool) -> void:
	for one: StageActor in show["actors"]:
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


# ---------------------------------------------------------------- the home's own ground


## How high they walk.
func ground() -> float:
	return 0.0


## Where `p` ([x, z]) is.
func place(p: Array) -> Vector3:
	return Vector3(float(p[0]), ground(), float(p[1]))


## Something that gives under them (a floe) at `at`, -1 for none; how high it is there; how it is tipped; one
## lands on it.
func footing_at(_at: Vector3) -> int:
	return -1


func footing_top(_k: int, _at: Vector3) -> float:
	return ground()


func footing_tilt(_k: int) -> Vector2:
	return Vector2.ZERO


func press_footing(_k: int, _at: Vector3, _hard: float) -> void:
	pass


func _move_ground(_delta: float) -> void:
	pass


## Whose the young ones for show are (AnimalRig's family).
func _family() -> String:
	return "wild"


# ---------------------------------------------------------------- the water, the snow in the air


func ring(at: Vector3, from: float, to: float, life: float) -> void:
	var rings := _yard.rings()
	if rings != null:
		rings.ring(_yard.to_global(Vector3(at.x, StageActor.WATER + 0.005, at.z)), from, to, life)


## Something goes into the water at `at`, or comes out: rings, and drops thrown up.
func splash(at: Vector3, big: float) -> void:
	var rings := _yard.rings()
	if rings != null:
		rings.splash(_yard.to_global(Vector3(at.x, StageActor.WATER + 0.006, at.z)), big)
	for k in int(DROPS * big) + 3:
		var way := _rng.randf() * TAU
		var out := _rng.randf_range(0.12, 0.42) * big
		var up := _rng.randf_range(0.7, 1.45) * sqrt(big)
		_throw(Vector3(at.x, StageActor.WATER, at.z), Vector3(cos(way) * out, up, sin(way) * out),
			_rng.randf_range(0.026, 0.05) * big, 2.0 * up / StageActor.GRAVITY, DROP, 1.0)


## One drop of an elephant's shower, out of its trunk at `at` by `way`; `tall` is how tall it stands.
func spray(at: Vector3, way: Vector3, tall: float) -> void:
	var off := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.6, 0.6), _rng.randf_range(-1, 1)) * 0.17 * sqrt(tall)
	_throw(at, way + off, _rng.randf_range(0.045, 0.1) * tall, drop_lasts(way.y),
		SHOWER if _rng.randf() < 0.6 else DROP, 1.0)


## The seconds a shower's drop is in the air, thrown up at `up` tiles a second.
static func drop_lasts(up: float) -> float:
	return 2.4 * up / StageActor.GRAVITY + 0.1


## How many shower now.
func _showers() -> int:
	var n := 0
	for show in _shows:
		n += (show["actors"] as Array).filter(func(one: StageActor) -> bool: return one.showers()).size()
	return n


## A little snow thrown up at `at`.
func powder(at: Vector3, way: Vector3) -> void:
	_throw(at, way * 1.6 + Vector3(0, 0.12, 0), 0.05, 0.45, FLAKE, 1.4)


func _throw(at: Vector3, way: Vector3, size: float, life: float, tint: Color, grow: float) -> void:
	if _spray == null:
		_spray = DustPuffs.new()
		_spray.fall = StageActor.GRAVITY
		_yard.add_child(_spray)
	_spray.emit(at, way, size, life, tint, grow)
