class_name HomeEvents
extends RefCounted
## Rare moments at an animal's own home (owner, 17 Dec: "random occurring events with a probability, not all the
## time"; claude/home-moments-staged-design-2026-12-17). Now and then, by chance, only while the yard is in view,
## one at a time, and never at night or in the rain. Each home's row (its moments and their weights, how often it
## is asked, its chance, its family and young) is in data/home_events.json. Two kinds:
##   staged (parade, lesson, mud): a small scene with its own animals, for show. They appear one after another at
##   the start of one straight line, walk it (through the home's gateways: the bridge's ends, the kerb's gates, the
##   mud trough's open ends), do one thing on the way, and disappear one by one at its end. Nothing turns and
##   nothing is owned, saved or counted.
##   with the yard's own animals: a hen walks out with her chicks trailing her (chicks).
## Run by the yard (BuildingFill); a line's followers keep behind the one ahead (AnimalBehaviour.leader), its
## leader walks its points (AnimalBehaviour.tour).

const PATH := "res://data/home_events.json"
const HOME_ARRIVED := 2.0   # px: the chicks' mother is back at her spot, the chicks may go
const STAGED := ["parade", "lesson", "mud"]
const AT_END := 0.05        # tiles: a staged animal this near its line's end disappears..
const WALK_ON := 0.15       # ..and walks on this far past it while it goes
const MOST_AT_ONCE := 2     # homes playing a moment at the same time, the farm over (the draw budget)
const POP_FROM := 0.04      # a staged animal comes from (and goes to) this share of its size..
const POP_OVER := 1.08      # ..swelling a touch past it..
const POP_GROW := 0.45      # ..over these seconds..
const POP_SETTLE := 0.2     # ..and settling (or swelling, as it goes) over these
const TWINKLE_SIZE := 2.2   # a twinkle's size against the animal's height (tiles)..
const TWINKLE_FOR := 1.1    # ..and the seconds it lasts
const ROUND_TRIES := 8       # ways looked at for each stop of a hen's round
const ROUND_OFF := 0.3        # tiles off a place she may stop at..
const ROUND_LEG := 0.35       # ..and the least she walks between two

static var _data := {}
static var _playing := 0    # homes playing a moment now

var _yard: BuildingFill
var _row := {}
var _rng := RandomNumberGenerator.new()
var _ask_in := 0.0          # seconds to the next chance
var _moment := ""           # the moment playing, or ""
# The chicks: one of the yard's own.
var _mother: Animal3D
var _young: Array[Animal3D] = []
var _left := 0.0            # seconds the chicks' walk still runs
var _ending := false
# A staged line.
var _line := {}             # {"s", "p" (or none), "e": Vector2 (x and z), "pause": seconds, "sit": bool}
var _cast: Array[Animal3D] = []   # its animals on the line now, first to last
var _to_come := 0           # followers still to appear at its start
var _kind := {}             # {"lead": id, "young": id, "size": the lead's size, "young_size": a follower's}


## The moments of building `id`'s yard, or null when it has none.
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


## Which homes have birds that sit on the roof, and how often (RoofPerch).
static func roofs() -> Dictionary:
	rows()
	return _data.get("roofs", {})


## Whether a moment is playing now (tests).
func running() -> bool:
	return _moment != ""


## The moment playing ("" when none).
func moment() -> String:
	return _moment


## The young out now with the chicks' mother (tests).
func young() -> Array[Animal3D]:
	return _young


## A staged line's animals on it now (tests).
func cast() -> Array[Animal3D]:
	return _cast


## Each frame of the yard: `seen` it is in view. Asks its chance now and then; runs the moment while it plays.
func step(delta: float, seen: bool) -> void:
	if _moment != "":
		if not seen:
			finish(false)   # (nobody sees it go)
		elif _line.is_empty():
			_run_own(delta)
		else:
			_run_line()
		return
	_ask_in -= delta
	if _ask_in > 0.0:
		return
	_ask_in = _between()
	if seen and _rng.randf() < float(_row.get("chance", 0.0)):
		start()


## Starts a moment now (the chance aside: tests, the clips): `moment` one of its home's `moments`, or "" for one
## picked by their weights. Returns whether it did.
func start(moment := "") -> bool:
	if _moment != "" or _playing >= MOST_AT_ONCE or _closed():
		return false
	var m := _fit(moment if moment != "" else _pick())
	var started := false
	if m in STAGED:
		started = _start_line(m)
	else:
		started = _start_chicks()
	if started:
		_moment = m
		_playing += 1
	return started


## Ends the moment now: a staged line's animals disappear (`softly`: as they would at its end; else at once), the
## chicks go, the chicks' mother carries on as before.
func finish(softly := true) -> void:
	if _moment == "":
		return
	for c in _cast:
		_leave(c, softly)
	_cast.clear()
	_to_come = 0
	_line = {}
	for c in _young:
		_leave(c, false)
	_young.clear()
	if is_instance_valid(_mother) and _mother.behaviour != null:
		_mother.behaviour.tour.clear()
		_mother.behaviour.tour_rests.clear()
	_mother = null
	_ending = false
	_moment = ""
	_playing = maxi(_playing - 1, 0)


# ---------------------------------------------------------------- staged lines


## Starts staged moment `m`: its line, and its leader appearing at the line's start.
func _start_line(m: String) -> bool:
	var model := _one_of_family()
	if model == null:
		return false
	_line = _line_of(m)
	if _line.is_empty():
		return false
	var young_id := str(_row.get("young", ""))
	var count := _rng.randi_range(int(_row["count"][0]), int(_row["count"][1])) if _row.has("count") else 0
	# (as big as the yard draws its own: Animal3D.create takes the size before its kind's own scale)
	var base := model.drawn_size() / maxf(ScaleGuide.animal_scale(model.item_id()), 0.001)
	_kind = {"lead": model.item_id(), "young": young_id, "size": base,
		"young_size": base * float(ScaleGuide._animal_sizes().get("young", 0.72))
			* ScaleGuide.animal_scale(model.item_id()) / maxf(ScaleGuide.animal_scale(young_id), 0.001)}
	_to_come = count
	var lead := _appear(str(_kind["lead"]), float(_kind["size"]), null)
	if lead == null:
		_line = {}
		return false
	var s: Vector2 = _line["s"]
	var e: Vector2 = _line["e"]
	var way: Array[Vector2] = []
	var rests: Array[float] = []
	var acts: Array[String] = []
	for stop: Array in _line["way"]:   # ([where, seconds, what it does there])
		way.append(stop[0])
		rests.append(stop[1])
		acts.append(stop[2])
	way.append(e + (e - s).normalized() * WALK_ON)
	rests.append(0.0)
	acts.append("")
	lead.behaviour.tour = _px(way, s)
	lead.behaviour.tour_rests = rests
	lead.behaviour.tour_acts = acts
	if m == "lesson":   # (on the water she swims about as the pond's ducks do, turning as she likes)
		lead.behaviour.keep_facing = false
	return true


## Each frame of a staged line: the next follower appears once the last is a gap along; each animal at the line's
## end disappears; the moment is over when the last has gone. Dusk or rain: they all go now.
func _run_line() -> void:
	if _closed():
		finish()
		return
	var s: Vector2 = _line["s"]
	var e: Vector2 = _line["e"]
	if _to_come > 0:
		var last: Animal3D = _cast.back() if not _cast.is_empty() else null
		if last == null or _xz(last).distance_to(s) >= float(_row.get("gap", 0.2)):
			_to_come -= 1
			_appear(str(_kind["young"]), float(_kind["young_size"]), last)
	for c in _cast.duplicate():
		if _xz(c).distance_to(e) > AT_END and (e - s).dot(_xz(c) - e) < 0.0:
			continue
		_cast.erase(c)
		_leave(c, true)
		for f in _cast:   # (whoever followed it walks on to the end by itself)
			if f.behaviour.leader == c.behaviour:
				f.behaviour.leader = null
				f.behaviour.tour = _px([e + (e - s).normalized() * WALK_ON], f.get_meta(BuildingFill.SPOT))
	if _cast.is_empty() and _to_come == 0:
		finish()


## One of the line's animals of `id`, `size` as big as the yard draws it, appearing at the line's start facing
## along it; behind `ahead` (null: it leads). It joins the yard's animals while it lasts (so it floats, stands on
## the deck and rings the water as theirs do: BuildingFill), but is not one of them: not tappable, not counted.
func _appear(id: String, size: float, ahead: Animal3D) -> Animal3D:
	var it := Game.item_data(id)
	if it.is_empty():   # (young for show only, not in the catalog: the ducklings)
		it = {"id": id, "family": str(_row["family"]), "young": true, "kind": "animal"}
	var s: Vector2 = _line["s"]
	var way: Vector2 = (_line["e"] as Vector2) - s
	var mind := AnimalBehaviour.new(AnimalRig.of(it), _yard.uid * 37 + _cast.size() * 11, Vector2.ONE)
	mind.pace = float(_row.get("pace", 1.0))
	mind.keep_facing = true
	mind._left = 0.0   # (it sets off at once: no standing about first)
	var c := Animal3D.create(it, mind, Vector3(s.x, 0.0, s.y), size)
	if c == null:
		return null
	c.heading = atan2(-way.y, way.x)   # (already facing its way: it never turns)
	c.set_meta(BuildingFill.SPOT, s)
	c.set_meta(&"staged", true)
	if ahead != null:
		mind.leader = ahead.behaviour
		mind.gap = IsoProjection.grid_of(Vector3(float(_row.get("gap", 0.2)), 0, 0)).length()
	_yard.add_child(c)
	c.update(0.0)
	c.housed = true
	_yard.residents.append(c)
	_cast.append(c)
	_pop_in(c)
	return c


## Staged moment `m`'s line in this yard (x and z): {"s": where they appear, "e": where they go, "way": the
## leader's stops between, each [where, seconds, what it does there]}; empty when its home lacks what it needs.
##   parade: from one of the bridge's steps to the other along its deck's middle; at its top she looks down.
##   lesson: in through one of the kerb's gates; on the water she swims about its front a while as the pond's ducks
##   do (owner, 17 Dec: "inside, the existing duck behaviour is fine"), dabbling now and then; out through the
##   other gate.
##   mud: in at one open end of the mud trough to its middle; there the pig does as pigs do where it stands
##   (roots, looks about, sits: it is too narrow to wander), then on out of the other end.
func _line_of(m: String) -> Dictionary:
	match m:
		"parade", "lesson":
			var paths := _yard.paths()
			if paths == null:
				return {}
			var ends: Array[Vector2] = paths.ends if m == "parade" else paths.gates_out()
			if ends.size() != 2:
				return {}
			var k := _rng.randi() % 2
			var s := ends[k]
			var e := ends[1 - k]
			if m == "parade":
				return {"s": s, "e": e, "way": [[s.lerp(e, 0.5), float(_row.get("pause", 1.0)), "graze"]]}
			var gate_in := paths.gates[k]
			var gate_out := paths.gates[1 - k]
			var way: Array = [[gate_in, 0.0, ""]]
			var stops: Array = _row.get("swim_stops", [3, 4])
			for n in _rng.randi_range(int(stops[0]), int(stops[1])):
				way.append([paths.front_water(_rng), _rng.randf_range(0.5, 1.5), ""])
			way.append([gate_out, 0.0, ""])
			return {"s": s, "e": e, "way": way}
	return {}


## Its home's moment `m`, or one it can play instead (a parade without a bridge, a lesson on ice: the other one).
func _fit(m: String) -> String:
	var paths := _yard.paths()
	if m == "lesson" and (paths == null or paths.gates_out().size() != 2 or PondLife.frozen()):
		return "parade" if paths != null and paths.bridge else ""
	if m == "parade" and (paths == null or not paths.bridge):
		return "lesson" if paths != null and paths.gates_out().size() == 2 and not PondLife.frozen() else ""
	return m


# ---------------------------------------------------------------- the yard's own


## A hen walks out about the yard with her chicks trailing her (accepted as it is, 17 Dec).
func _start_chicks() -> bool:
	var mothers := _family()
	var best: Animal3D = null
	# (whoever has the most room to walk: a full yard's ways are few)
	var round_of: Array[Vector2] = []
	var longest := 0.0
	for hen in mothers:
		_mother = hen
		var way := _round(hen.get_meta(BuildingFill.SPOT))
		var far := 0.0
		for k in way.size():
			far += way[k].distance_to(way[k - 1] if k > 0 else Vector2.ZERO)
		if far > longest:
			longest = far
			round_of = way
			best = hen
	_mother = best
	if round_of.is_empty():
		_mother = null
		return false
	_left = _rng.randf_range(float(_row["length"][0]), float(_row["length"][1]))
	_ending = false
	_line_up(_row)
	_mother.behaviour.tour = round_of
	_mother.behaviour.go_on()   # (up at once, if she was lying down or drinking)
	return true


## The young of `row` (who they are, how many, how close) come out behind the mother, each after the one before.
func _line_up(row: Dictionary) -> void:
	var count := _rng.randi_range(int(row["count"][0]), int(row["count"][1]))
	var gap := IsoProjection.grid_of(Vector3(float(row.get("gap", 0.2)), 0, 0)).length()
	var ahead := _mother.behaviour
	for k in count:
		var chick := _chick(row, k)
		if chick == null:
			break
		chick.behaviour.leader = ahead
		chick.behaviour.pace = maxf(_mother.behaviour.walk_speed() / maxf(chick.behaviour.walk_speed(), 0.001), 1.0) \
			* float(row.get("brisk", 1.0))
		var step := _spot_of(ahead) - (chick.get_meta(BuildingFill.SPOT) as Vector2)
		chick.behaviour.leader_from = IsoProjection.grid_of(Vector3(step.x, 0.0, step.y))
		chick.behaviour.gap = gap * (1.4 if k == 0 else 1.0)
		ahead = chick.behaviour


## Each frame of the chicks' walk: it runs its time, then the hen goes back to her spot, her line behind her, and
## the chicks go.
func _run_own(delta: float) -> void:
	_left -= delta
	var quit := _closed() or not is_instance_valid(_mother) or not _yard.residents.has(_mother)
	if not _ending and (_left <= 0.0 or quit) and (quit or _mother.behaviour.tour.is_empty()):   # (her round done)
		_ending = true
		if is_instance_valid(_mother) and _mother.behaviour != null:
			_mother.behaviour.tour = [Vector2.ZERO]
	if _ending and (quit or (_mother.behaviour.tour.is_empty() and _mother.behaviour.offset.length() <= HOME_ARRIVED
			and _mother.behaviour.state != AnimalBehaviour.State.WALK)):
		finish()


## One of `row`'s young, standing just behind the mother, in the line's place `k`.
func _chick(row: Dictionary, k: int) -> Animal3D:
	var id := str(row["young"])
	var it := Game.item_data(id)
	if it.is_empty():
		it = {"id": id, "family": str(row["family"]), "young": true, "kind": "animal"}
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
	c.set_meta(&"staged", true)
	mind.set_meta(&"line_spot", Vector2(start.x, start.z))
	_yard.add_child(c)
	c.perch = _mother.perch   # (on a terrace or a deck, as she is)
	c.update(0.0)
	c.housed = true
	_yard.residents.append(c)
	_young.append(c)
	_pop_in(c)
	return c


## Where `b` stands at home (its spot), in the yard's px.
func _spot_of(b: AnimalBehaviour) -> Vector2:
	if b.has_meta(&"line_spot"):
		return b.get_meta(&"line_spot")
	return _mother.get_meta(BuildingFill.SPOT)


## The hen's round, from her spot, in px: from spot to spot of the yard's open ground, a little off each, only by
## ways clear of the others (YardLife.way_clear), and back again the way she came.
func _round(spot: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var stops := int(_row.get("stops", 5))
	var open: Array = _yard.spots()
	var wander := _mother.behaviour.range_px * float(_row.get("roam", 1.4))
	var at := spot
	for k in stops * ROUND_TRIES:
		if out.size() >= stops:
			break
		if open.is_empty():
			var a := _rng.randf() * TAU
			out.append(Vector2(cos(a) * wander.x, sin(a) * wander.y) * sqrt(_rng.randf_range(0.3, 1.0)))
			continue
		var p: Vector2 = open[_rng.randi() % open.size()]
		p += Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * ROUND_OFF
		if p.distance_to(at) < ROUND_LEG or not _yard.way_clear(_mother, at, p):
			continue
		at = p
		out.append(IsoProjection.grid_of(Vector3(p.x - spot.x, 0.0, p.y - spot.y)))
	if not open.is_empty() and not out.is_empty():
		for k in range(out.size() - 2, -1, -1):
			out.append(out[k])
		out.append(Vector2.ZERO)
	return out


# ---------------------------------------------------------------- coming and going


## `c` comes into the moment (owner, 17 Dec: "a nice gradual spawn with a light pop"): it grows out of a twinkle
## (a ring, on the water) a touch past its size and settles, with a little hop; it walks all the while.
func _pop_in(c: Animal3D) -> void:
	var full := c.scale
	c.scale = full * POP_FROM
	_twinkle(c)
	if c.behaviour != null:
		c.behaviour.hop()
	var tw := _yard.create_tween()   # (the yard runs it: its animals do not process themselves)
	tw.tween_property(c, "scale", full * POP_OVER, POP_GROW).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", full, POP_SETTLE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## `c` leaves the moment: `softly`, a little hop and a swell, then it shrinks away into a twinkle (a ring, on the
## water), walking on as it goes; else it is gone at once.
func _leave(c: Animal3D, softly: bool) -> void:
	if not is_instance_valid(c):
		return
	if not softly or not c.is_inside_tree() or not c.visible:
		_yard.residents.erase(c)
		c.queue_free()
		return
	if c.behaviour != null:
		c.behaviour.hop()
	var full := c.scale
	var tw := _yard.create_tween()   # (the yard runs it: its animals do not process themselves)
	tw.tween_property(c, "scale", full * POP_OVER, POP_SETTLE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: _twinkle(c))
	tw.tween_property(c, "scale", full * POP_FROM, POP_GROW).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_yard.residents.erase(c)
		c.queue_free())


## A soft twinkle where `c` stands (stars on land, a ring on the water), gone again in a moment.
func _twinkle(c: Animal3D) -> void:
	var p := _xz(c)
	if c.afloat:
		_yard.splash(p)
		return
	if not _yard.is_inside_tree():
		return
	var glint := DecorMotion.effect(_yard, "sparkle", Vector3(p.x, c.position.y + c.reach().y * 0.5, p.y))
	glint.scale = Vector3.ONE * clampf(c.reach().y * TWINKLE_SIZE, 0.3, 1.0)
	_yard.get_tree().create_timer(TWINKLE_FOR).timeout.connect(glint.queue_free)


# ---------------------------------------------------------------- helpers


## Whether moments may not play now: at night, or in the rain.
func _closed() -> bool:
	return AnimalBehaviour.night or AnimalBehaviour.rain >= AnimalRig.weather("turn_from", 0.3)


## The yard's own grown animals of its row's family, out (not indoors).
func _family() -> Array[Animal3D]:
	var family := str(_row.get("family", ""))
	var out: Array[Animal3D] = []
	for a in _yard.residents:
		if a.behaviour != null and not a.rig.young and not a.behaviour.indoors and not a.behaviour.posted \
				and not a.has_meta(&"staged") and str(Game.item_data(a.item_id()).get("family", "")) == family:
			out.append(a)
	return out


## One of the yard's own of its family, whose look and size a staged line takes; or, with none out, null.
func _one_of_family() -> Animal3D:
	var all := _family()
	return all[_rng.randi() % all.size()] if not all.is_empty() else null


## One of its home's moments, by their weights (data: `moments`); its one moment without them.
func _pick() -> String:
	var weights: Dictionary = _row.get("moments", {})
	var total := 0.0
	for w: float in weights.values():
		total += w
	var roll := _rng.randf() * total
	for m: String in weights:
		roll -= float(weights[m])
		if roll <= 0.0:
			return m
	return "chicks"


## Places of the yard (x and z) as a tour from `spot`: px.
func _px(pts: Array[Vector2], spot: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for p in pts:
		out.append(IsoProjection.grid_of(Vector3(p.x - spot.x, 0.0, p.y - spot.y)))
	return out


func _xz(c: Animal3D) -> Vector2:
	return Vector2(c.position.x, c.position.z)


func _between() -> float:
	var every: Array = _row.get("every", [120, 300])
	return _rng.randf_range(float(every[0]), float(every[1]))
