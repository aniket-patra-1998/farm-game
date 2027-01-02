class_name SavannaLife
extends StageLife
## The animals of the Savanna Habitat (our own touch; owner, 25 Dec; claude/savanna-habitat-design-2026-12-25): its lake
## is the stage, and one kind of animal visits it at a time, by the hour of the day. A visit (data/zoo.json, its
## `shows`) is always the same: in along one straight line, side-on to us, one thing done, and out again. Round it some
## only stand (HourPosts, its `posts`): the flock on one leg, the lookouts on their stones, by night the hippo.
## In its rooms they are as a Zoo's are (ZooLife); who may be out, the rests and "never more than live there" are
## StageLife's. Nothing runs while the yard is not seen.

const GROUND := 0.015
const DEEP_MOST := 0.1       # how far one as tall as TALLEST stands in the water, a smaller one less by its height..
const TALLEST := 0.72
const SHELVES := Vector2(0.62, 1.04)   # ..the bed falling from the shore to here, in shares of the lake
const RING_EVERY := 0.9      # seconds between the rings of one wading
const RING := Vector3(0.28, 0.95, 1.6)   # from and to, by its height, and how long
const DAY := Vector2(6.0, 19.0)
const POSTS_WEAK := 5        # this many stand about at the most on a level that shows few animals (Quality yard_most)

var _posts: HourPosts
var _tufts: Node3D
var _held := {}              # animal id -> how many of it stand at posts by day: not in the rooms, nor on a visit
var _ring_in := {}
var _rows: Array[Dictionary] = []   # what its posts were made from
var _hour_of := ""           # the visit whose hour it was when last looked


func _set_stage(_model: Node3D) -> void:
	_tufts = SavannaKit.tufts()
	_yard.add_child(_tufts)


func live_here(inside: Dictionary) -> void:
	_man_posts(inside)
	super(inside)


## Each post gets one of its kind that lives here, whatever its coat, as far as there are any.
func _man_posts(inside: Dictionary) -> void:
	var left := inside.duplicate()
	var rows: Array[Dictionary] = []
	_held = {}
	var most := 99 if int(Quality.value("yard_most")) > KEPT_OUT else POSTS_WEAK
	for row: Dictionary in _data.get("posts", []):
		for id: String in left:
			if int(left[id]) <= 0 or _kind(id) != str(row["kind"]) or rows.size() >= most:
				continue
			left[id] -= 1
			var made := row.duplicate()
			made["id"] = str(row.get("model", id)) if id == str(row["kind"]) else id
			made["size"] = float(row["size"]) * ScaleGuide.animal_scale(str(row["kind"])) \
				* ScaleGuide.home_scale(str(row["kind"]))
			if row.has("stone"):   # (its feet on the stone's own top)
				var at: Array = row["at"]
				made["at"] = [at[0], SavannaKit.top_of(ZooKit.of(_yard.spec(), "savanna_rocks"), at[0], at[1]) - 0.006, at[1]]
			rows.append(made)
			if float(row["hours"][0]) < DAY.y and (float(row["hours"][1]) > DAY.x or row["hours"][0] > row["hours"][1]):
				_held[id] = int(_held.get(id, 0)) + 1
			break
	if _posts != null:
		if rows == _rows and _posts.whole:   # (the same ones at the same places: another animal came or went)
			return
		_posts.queue_free()
	_rows = rows
	_posts = HourPosts.of(rows, AnimalBehaviour.hour)
	_yard.add_child(_posts)


## Those whose hour it is to visit the lake do not stand in a room instead.
func _fits_well(places: Array[Dictionary], k: int, id: String, n: int) -> float:
	return 0.0 if _its_hour(id) else super(places, k, id, n)


## Whether it is `id`'s hour to visit the lake.
func _its_hour(id: String) -> bool:
	var row: Dictionary = _data["shows"].get(_visit_now(), {"cast": []})
	return row["cast"].any(func(part: Dictionary) -> bool: return _kind(id) in part["kinds"])


## The visit whose hour it is ("" for none): no two share an hour (test 951).
func _visit_now() -> String:
	for which: String in _data["shows"]:
		if HourPosts.on(_data["shows"][which], AnimalBehaviour.hour):
			return which
	return ""


## The hour of another visit has come while we watch: its animals step back from the rooms, and others take their place.
func _turn_the_hour() -> void:
	var now := _visit_now()
	if now == _hour_of:
		return
	_hour_of = now
	for group in _groups.duplicate():
		if _its_hour(group["id"]):
			_leave_room(group, true)
	_fill_rooms()


## Those who stand at a post are out, whatever the hour.
func _shown(id: String) -> int:
	return super(id) + int(_held.get(id, 0))


func step(delta: float, seen: bool, cam: Camera3D) -> void:
	super(delta, seen, cam)
	if _posts == null:
		return
	_posts.visible = seen
	if seen:
		_posts.step(delta, AnimalBehaviour.hour, PondLife.frozen())


## Who stands about now (tests, and the picture tools).
func standing() -> int:
	return _posts.here() if _posts != null else 0


## This hour's visit, or another's when nobody of this hour's can come.
func _cast_of(row: Dictionary) -> Array:
	if not HourPosts.on(row, AnimalBehaviour.hour):
		for other: Dictionary in (_data["shows"] as Dictionary).values():
			if HourPosts.on(other, AnimalBehaviour.hour) and not _able(other).is_empty():
				return []
	return _able(row)


## Who could make the visit `row` now; none wades into a frozen lake.
func _able(row: Dictionary) -> Array:
	return [] if row.get("wades", false) and PondLife.frozen() else super._cast_of(row)


func _step_outing(delta: float, cam: Camera3D) -> void:
	_turn_the_hour()
	super(delta, cam)
	for show in _shows:
		for one: StageActor in show["actors"]:
			if not one.over:
				_wade(one, delta)


## One in the lake stands on its bed, and rings go out round it as it walks.
func _wade(one: StageActor, delta: float) -> void:
	var deep := DEEP_MOST * one.tall() / TALLEST * (1.0 - smoothstep(SHELVES.x, SHELVES.y, off_middle(one.at)))
	if PondLife.frozen():
		deep = 0.0
	one.at.y = GROUND - deep
	one.animal.position.y = one.at.y
	one.animal.shade(deep < 0.02)
	if deep < 0.02 or not one.walks():
		return
	_ring_in[one] = float(_ring_in.get(one, 0.0)) - delta
	if _ring_in[one] <= 0.0:
		_ring_in[one] = RING_EVERY
		ring(one.at, RING.x * one.tall(), RING.y * one.tall(), RING.z)


func _finish(softly: bool) -> void:
	super(softly)
	_ring_in.clear()


## How far `at` is from the lake's middle: 1 at its shore.
func off_middle(at: Vector3) -> float:
	return SavannaKit.off_middle(ZooKit.of(_yard.spec(), "watering_hole"), at.x, at.z)


func ground() -> float:
	return GROUND
