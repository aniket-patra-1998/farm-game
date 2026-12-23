class_name RoofPerch
extends RefCounted
## A bird of a home that flies up now and then to sit on its roof's ridge (owner, 22 Dec: "a rooster can sometimes climb
## to the top of the building and sit there or sleep there"): it beats its wings all the way up, calls, sits a while
## and flies down to its place. One that is up there in the evening stays and sleeps the night on the roof. One at a
## time, in no hurry, never in the rain. Who and how often: data/home_events.json `roofs`. Run by the yard.

enum Way { HOME, UP, SITS, DOWN }

const UP := 1.5               # seconds a flight up takes..
const DOWN := 1.1             # ..and one down
const ARC := 0.35             # tiles a flight goes over the straight line
const RIDGE_NEAR := 0.07      # a roof's points this near the ridge's line (tiles) are the ridge
const RIDGE_LEAST := 0.5      # of the building's length a ridge runs at the least (a weathervane does not)
const VANE_ROOM := 0.16       # tiles left either side of a weathervane
# how far towards the ridge's end it sits, of the ridge's half (below 0: the other end): the first clear of a vane
const ALONG: Array[float] = [0.42, 0.6, 0.75, -0.42, -0.6, -0.75]
const WET := 0.05             # rain it will not sit in
const WAITS := 5.0            # seconds it stays up when nobody has left it a place below, before it looks again

static var _ridges := {}      # a building and its look -> where on its ridge a bird sits (INF: nowhere)

var who: Animal3D             ## the one up there or on its way (null: none)
var way := Way.HOME

var _yard: BuildingFill
var _row := {}
var _look := ""
var _rng := RandomNumberGenerator.new()
var _next := 0.0
var _t := 0.0
var _wet := false             # it is raining on it
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _spot := {}               # its place in the yard, kept for it
var _ridge := Vector3.INF


static func of(yard: BuildingFill, id: String, look := 1) -> RoofPerch:
	var row: Dictionary = HomeEvents.roofs().get(id, {})
	if row.is_empty():
		return null
	var r := RoofPerch.new()
	r._yard = yard
	r._row = row
	r._look = "%s|%d" % [id, look]
	r._rng.seed = hash(id) + yard.uid * 3
	r._next = r._between("every")
	return r


## Where on its building a bird can sit: on the ridge, towards the end you see, clear of a weathervane. Measured from
## the model, once for each look of a building however many of it stand on the farm.
func ridge(model: Node3D) -> Vector3:
	if _ridge.is_finite() or model == null:
		return _ridge
	if not _ridges.has(_look):
		var fp := _yard.footprint()
		var body := BuildingFill.kept_clear(_yard.spec(), fp)[0]
		var line := _along_the_top(model, body)
		if line.is_empty():
			return _ridge   # (nothing of it to see yet)
		_ridges[_look] = ridge_of(line, body)
	_ridge = _ridges[_look]
	return _ridge


## The model's points (how far along, how high) over the middle line of `body`, where the ridge runs.
func _along_the_top(model: Node3D, body: Rect2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var mid := body.get_center()
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):   # not-ui (a class)
		if mi.mesh == null or _yard.is_ancestor_of(mi) or not mi.is_visible_in_tree():
			continue
		var xf := ModelKit.relative(model, mi)
		var box := xf * mi.mesh.get_aabb()
		if box.position.z > mid.y + RIDGE_NEAR or box.end.z < mid.y - RIDGE_NEAR:
			continue
		for s in mi.mesh.get_surface_count():
			var points: PackedVector3Array = xf * (mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			for p in points:
				if absf(p.z - mid.y) <= RIDGE_NEAR and absf(p.x - mid.x) <= body.size.x:
					out.append(Vector2(p.x, p.y))
	return out


## The place on a ridge given what stands along it (`line`): the ridge is the highest thing that runs a good part of
## `body`'s length (RIDGE_LEAST); what stands above it, a weathervane, is narrow and is sat clear of. INF: no ridge.
static func ridge_of(line: PackedVector2Array, body: Rect2) -> Vector3:
	var high: Array = Array(line)
	high.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y > b.y)
	var least := body.size.x * RIDGE_LEAST
	var from := 0
	while from < high.size():
		var top: float = high[from].y
		var ends := Vector2(INF, -INF)
		var k := from
		while k < high.size() and high[k].y > top - RIDGE_NEAR:
			ends = Vector2(minf(ends.x, high[k].x), maxf(ends.y, high[k].x))
			k += 1
		if ends.y - ends.x >= least:
			top = 0.0
			for p: Vector2 in high.slice(from, k):   # (its own height is that at its ends, not of a knob on it)
				if p.x < ends.x + RIDGE_NEAR or p.x > ends.y - RIDGE_NEAR:
					top = maxf(top, p.y)
			var over: Array = high.slice(0, from)
			for share: float in ALONG:
				var x := lerpf(ends.x, ends.y, 0.5 + share * 0.5)
				if not over.any(func(p: Vector2) -> bool: return absf(p.x - x) < VANE_ROOM):
					return Vector3(x, top, body.get_center().y)
			return Vector3.INF
		from += 1
	return Vector3.INF


## Each frame the yard is in view.
func step(delta: float, model: Node3D) -> void:
	if way != Way.HOME and not is_instance_valid(who):
		way = Way.HOME   # (its yard was stood afresh)
		who = null
	match way:
		Way.HOME:
			_next -= delta
			if _next <= 0.0:
				_next = _between("every")
				var late := AnimalBehaviour.hour >= float(_row.get("evening", 24.0))
				if late or _rng.randf() < float(_row.get("chance", 0.5)):
					go_up(model)
		Way.UP, Way.DOWN:
			_fly(delta)
		Way.SITS:
			_t -= delta
			if AnimalBehaviour.rain > WET and not _wet:   # (it starts to rain: it does not see its stay out)
				_t = 0.0
			_wet = AnimalBehaviour.rain > WET
			var by_day := not AnimalBehaviour.night and AnimalBehaviour.hour < float(_row.get("evening", 24.0))
			if _t <= 0.0 and (by_day or AnimalBehaviour.rain > WET):
				_go_down()


## One of its birds sets off for the ridge now: whether one could.
func go_up(model: Node3D) -> bool:
	if way != Way.HOME or AnimalBehaviour.night or AnimalBehaviour.rain > WET or not ridge(model).is_finite():
		return false
	var able: Array = _yard.residents.filter(func(a: Animal3D) -> bool:
		return _may_climb(a.item_id()) and a.visible and not a.behaviour.posted and not a.behaviour.indoors \
			and not a.behaviour.called_in and a.behaviour.tour.is_empty() and a.behaviour.at_rest())
	if able.is_empty():
		return false
	who = able[_rng.randi() % able.size()]
	var mind := who.behaviour
	_spot = {"at": Vector2(who.home.x, who.home.z), "habit": mind.habit, "face": mind.face, "sip": mind.sip}
	mind.posted = true              # (up there it is nobody's to call or to send for a stroll)
	mind.habit = ""
	mind.shelter_at = Vector2.INF   # (it does not go in for the night: it sleeps up there)
	_set_off(Way.UP, _ridge)
	return true


## A kind the row names, in any coat (a bred one's id begins with its kind's).
func _may_climb(id: String) -> bool:
	return (_row.get("who", []) as Array).any(func(kind: String) -> bool: return id.begins_with(kind))


func _go_down() -> void:
	var other := _yard.free_place(who, _spot)
	if other.is_empty():   # (its own was taken while it was away and no other is free: it stays up for now)
		_t = WAITS
		return
	_spot.merge(other, true)
	var at: Vector2 = _spot["at"]
	_set_off(Way.DOWN, Vector3(at.x, 0.0, at.y))


func _set_off(to_way: Way, to: Vector3) -> void:
	way = to_way
	_t = 0.0
	_from = Vector3(who.position.x, who.perch, who.position.z)
	_to = to
	who.behaviour.offset = Vector2.ZERO
	who.behaviour.flying = true
	who.behaviour.face = atan2(-(to.z - _from.z), to.x - _from.x)


func _fly(delta: float) -> void:
	_t = minf(_t + delta / (UP if way == Way.UP else DOWN), 1.0)
	var on := smoothstep(0.0, 1.0, _t)
	var at := _from.lerp(_to, on)
	# (up first and then over, so it clears the eaves; down the same way back)
	var high := lerpf(_from.y, _to.y, sqrt(on) if way == Way.UP else on * on) + ARC * sin(on * PI)
	who.home = Vector3(at.x, 0.0, at.z)
	who.perch = high
	if _t < 1.0:
		return
	var mind := who.behaviour
	mind.flying = false
	who.perch = _to.y
	mind.go_on()
	if way == Way.UP:
		way = Way.SITS
		_t = _between("stay")
		mind.habit = "rest"
		mind.face = Animal3D.REST_RIGHT
		mind.calling = true   # (it crows)
	else:
		way = Way.HOME
		mind.habit = _spot["habit"]
		mind.face = _spot["face"]
		mind.sip = _spot["sip"]
		mind.shelter_at = _yard.way_in(_spot["at"])
		mind.posted = false
		who = null


func _between(what: String) -> float:
	var span: Array = _row.get(what, [60, 120])
	return _rng.randf_range(float(span[0]), float(span[1]))
