class_name HomeEvents
extends RefCounted
## Rare moments at an animal's own home (owner, 17 Dec: "random occurring events with a probability, not all the
## time"): at the Duck Pond a mother duck leads her ducklings into the water and round the pond in a line; at the
## Chicken Coop a hen walks out with her chicks trailing her, pecking as she goes. Now and then, by chance, only
## while the yard is in view, one at a time, and never at night or in the rain. The young are for show: they come
## for the moment and go again, and nothing is owned or saved. Each home's row (its chance, how often it is
## asked, how long it lasts, the young and how many) is in data/home_events.json.
## Run by the yard (BuildingFill.step_events); the young walk in a line behind the mother (AnimalBehaviour.leader)
## and she walks her round (AnimalBehaviour.tour).

const PATH := "res://data/home_events.json"
const HOME_ARRIVED := 2.0   # px: the mother is back at her spot, the young may go

static var _data := {}

var _yard: BuildingFill
var _row := {}
var _rng := RandomNumberGenerator.new()
var _ask_in := 0.0          # seconds to the next chance
var _left := 0.0            # seconds the moment still runs
var _mother: Animal3D
var _young: Array[Animal3D] = []
var _ending := false


## The moment of building `id`'s yard, or null when it has none.
static func of(yard: BuildingFill, id: String) -> HomeEvents:
	var row: Dictionary = rows().get(id, {})
	if row.is_empty():
		return null
	var e := HomeEvents.new()
	e._yard = yard
	e._row = row
	e._rng.seed = hash(id) + yard.uid
	e._ask_in = e._between()
	return e


## Every home's row (data/home_events.json `events`).
static func rows() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = parsed if parsed is Dictionary else {"events": {}}
	return _data.get("events", {})


## Whether the moment is playing now (tests).
func running() -> bool:
	return _mother != null


## The young out now (tests).
func young() -> Array[Animal3D]:
	return _young


## Each frame of the yard: `seen` it is in view. Asks its chance now and then; runs the moment while it plays.
func step(delta: float, seen: bool) -> void:
	if _mother != null:
		_run(delta)
		return
	_ask_in -= delta
	if _ask_in > 0.0:
		return
	_ask_in = _between()
	if seen and _rng.randf() < float(_row.get("chance", 0.0)):
		start()


## Starts the moment now, if a mother is out to lead it (the chance aside: tests, the showcase). Returns whether it
## did.
func start() -> bool:
	if _mother != null or AnimalBehaviour.night or AnimalBehaviour.rain >= AnimalRig.weather("turn_from", 0.3):
		return false
	var family := str(_row.get("family", ""))
	var mothers: Array[Animal3D] = []
	for a in _yard.residents:
		if a.behaviour != null and not a.rig.young and not a.behaviour.indoors \
				and str(Game.item_data(a.item_id()).get("family", "")) == family:
			mothers.append(a)
	if mothers.is_empty():
		return false
	_mother = mothers[_rng.randi() % mothers.size()]
	_left = _rng.randf_range(float(_row["length"][0]), float(_row["length"][1]))
	_ending = false
	var spot: Vector2 = _mother.get_meta(BuildingFill.SPOT)
	var count := _rng.randi_range(int(_row["count"][0]), int(_row["count"][1]))
	var gap := IsoProjection.grid_of(Vector3(float(_row.get("gap", 0.2)), 0, 0)).length()
	var ahead := _mother.behaviour
	for k in count:
		var chick := _spawn(spot, k)
		if chick == null:
			break
		chick.behaviour.leader = ahead
		var step := _spot_of(ahead) - (chick.get_meta(BuildingFill.SPOT) as Vector2)
		chick.behaviour.leader_from = IsoProjection.grid_of(Vector3(step.x, 0.0, step.y))
		chick.behaviour.gap = gap * (1.4 if k == 0 else 1.0)
		ahead = chick.behaviour
	_mother.behaviour.tour = _round(spot)
	return true


func _run(delta: float) -> void:
	_left -= delta
	var quit := AnimalBehaviour.night or AnimalBehaviour.rain >= AnimalRig.weather("turn_from", 0.3) \
		or not is_instance_valid(_mother) or not _yard.residents.has(_mother)
	if not _ending and (_left <= 0.0 or quit):
		_ending = true   # (home again: the mother goes back to her spot, the line behind her)
		if is_instance_valid(_mother) and _mother.behaviour != null:
			_mother.behaviour.tour = [Vector2.ZERO]
	if _ending and (quit or (_mother.behaviour.tour.is_empty() and _mother.behaviour.offset.length() <= HOME_ARRIVED
			and _mother.behaviour.state != AnimalBehaviour.State.WALK)):
		finish()


## Ends the moment now: the young go, the mother carries on as before.
func finish() -> void:
	for c in _young:
		if is_instance_valid(c):
			_yard.residents.erase(c)
			c.queue_free()
	_young.clear()
	if is_instance_valid(_mother) and _mother.behaviour != null:
		_mother.behaviour.tour.clear()
	_mother = null
	_ending = false


## One of the young, standing just behind the mother, in the line's place `k`.
func _spawn(spot: Vector2, k: int) -> Animal3D:
	var id := str(_row["young"])
	var it := Game.item_data(id)
	if it.is_empty():   # (young only for show, not in the catalog: the ducklings)
		it = {"id": id, "family": str(_row["family"]), "young": true, "kind": "animal"}
	var mind := AnimalBehaviour.new(AnimalRig.of(it), _yard.uid * 31 + k * 7, Vector2.ONE)
	# (as big beside its mother as a young one of its family is: ScaleGuide's `young` share of hers)
	var size := ScaleGuide.animal_scale(_mother.item_id()) * float(ScaleGuide._animal_sizes().get("young", 0.72)) \
		/ maxf(ScaleGuide.animal_scale(id), 0.001) * ScaleGuide.yard_scale(id)
	var back := Vector3(_mother.behaviour.shown_facing * -0.12 * (k + 1), 0.0, 0.04 * (k % 2))
	var start := _mother.position - Vector3(0.0, _mother.position.y, 0.0) + back
	var c := Animal3D.create(it, mind, start, size)
	if c == null:
		return null
	c.set_meta(BuildingFill.SPOT, Vector2(start.x, start.z))
	mind.set_meta(&"line_spot", Vector2(start.x, start.z))
	_yard.add_child(c)
	c.update(0.0)
	c.housed = true
	_yard.residents.append(c)
	_young.append(c)
	return c


## Where `b` stands at home (its spot), in the yard's px.
func _spot_of(b: AnimalBehaviour) -> Vector2:
	if b.has_meta(&"line_spot"):
		return b.get_meta(&"line_spot")
	return _mother.get_meta(BuildingFill.SPOT)


## The mother's round, from her spot, in px: round the pond's water (a duck), or about the yard (a hen).
func _round(spot: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var water := _yard.pond()
	var stops := int(_row.get("stops", 5))
	if str(_row.get("where", "")) == "pond" and not water.is_empty():
		var at: Vector3 = water["at"]
		var reach: Vector2 = water["reach"]
		var from := atan2(spot.y - at.z, spot.x - at.x)
		var way := 1.0 if _rng.randf() < 0.5 else -1.0
		for k in stops:
			var a := from + way * TAU * (k + 1) / float(stops)
			var p := Vector3(at.x + cos(a) * reach.x * 0.55, 0.0, at.z + sin(a) * reach.y * 0.55)
			out.append(IsoProjection.grid_of(p - Vector3(spot.x, 0.0, spot.y)))
	else:
		# (about the yard's open ground, where its animals stand: never under the house or into the fence)
		var open: Array = _yard.spots()
		var wander := _mother.behaviour.range_px * float(_row.get("roam", 1.4))
		for k in stops:
			if open.is_empty():
				var a := _rng.randf() * TAU
				out.append(Vector2(cos(a) * wander.x, sin(a) * wander.y) * sqrt(_rng.randf_range(0.3, 1.0)))
				continue
			var p: Vector2 = open[_rng.randi() % open.size()]
			var jitter := Vector2(_rng.randf_range(-1.0, 1.0) * wander.x, _rng.randf_range(-1.0, 1.0) * wander.y) * 0.4
			out.append(IsoProjection.grid_of(Vector3(p.x - spot.x, 0.0, p.y - spot.y)) + jitter)
	return out


func _between() -> float:
	var every: Array = _row.get("every", [120, 300])
	return _rng.randf_range(float(every[0]), float(every[1]))
