class_name YardLife
extends RefCounted
## What makes an animals' home look lived in (owner, 22 Dec: "the animal house should look like brimming with life"):
## who stands where when many share a yard, who looks out of the door or over a stall, and who strolls where next.
## The animals themselves are the farm's (Animal3D, AnimalBehaviour): they walk, rest and play their tricks here as at
## large; this only gives them places. Run by the yard (BuildingFill).

const GRID := 0.1           # tiles between the places tried
const ROW := 0.2             # how deep the rows are taken when they are filled from the front
const SIZE_STEP := 0.05      # animals' sizes are taken to the next of these, so near ones share their answers
const FENCE_CLEAR := 0.03    # tiles kept clear inside the fence
const DOOR_WIDE := 0.4       # a doorway's width kept free of those lying down
const HIDDEN_BEHIND := 1.1   # tiles behind a building's body that it hides from the view
const CHANCE := 2.0          # how far chance moves a place in the order they are tried
const STANDS_WORTH := 2      # of two ways to stand in a yard the better: this for each that fits..
const TROUGH_WORTH := 3      # ..and this for each trough with one at it
const TRIES := 10            # ways tried to fit all of them in
const KEEP := 128            # answers kept (a home asks again each time what is inside changes)
const CLUMP := 0.35           # how much nearness to a trough, a feeder or the door counts against chance, a tile
const STROLL_EVERY := Vector2(1.5, 4.0)   # seconds between two strolls in one yard
const STROLL_TRIES := 6      # places looked at for one stroll
const STROLL_FAR := 0.7      # tiles a stroll covers at least..
const STROLL_LENGTHS := 2.2  # ..or this many times its own length, for a small animal in a small yard
const TRICK_EVERY := Vector2(5.0, 12.0)   # seconds between one of a yard doing its trick and the next
const OUT_OF_DOOR := 0.16    # how far out of a doorway one stands, against its length
const STALL_BACK := -0.03    # ..and its chest this far behind a stall's lower leaf, only head and neck out over it
const BACK_IN := 0.5         # how far back in one steps to be out of sight, against its length
const LOOKS_OVER := 0.22    # one stands at a stall when it is this much taller than the lower leaf, in tiles
const SPARE := 6             # places of a yard beyond its animals', to stroll to
const AWAY_MSEC := 4000     # out of view this long, a yard is set to the hour at once when it is seen again
const OUT_LEAST := 3         # out by day however hot it is
const CALL_EVERY := Vector2(1.0, 3.0)   # seconds between two going in or coming out as the day turns
## What each of a yard's animals does in turn, those that stay out at noon first: many homes, one rule.
const DOINGS: Array[String] = ["rest", "drink", "eat", "", "rest", "eat", "drink", "", "rest", "", "", "rest", ""]
## ..and in a yard so full of big animals that they do not all fit that way.
const CROWDED: Array[String] = ["drink", "eat", "rest"]
const TO_WATER := PI + 0.35  # the heading of one at the water trough (it stands along the left fence)..
const TO_FOOD := -0.35       # ..and at the food trough, across the yard from it: each turned a little to the view
const ALONG := 0.3           # how far from a trough's middle two stand at it, of its length
const NOSE := 0.5            # from an animal's middle to its muzzle, against its length..
const CHEST := 0.3           # ..and to its chest
const MUZZLE := 0.62         # how high an animal's muzzle is, standing, against its height
const SIP_LEAST := 0.35      # it always lowers its head this much to drink
const WALL_CHANCE := 0.8     # tiles further from the wall one may lie so that more fit in
const TURN_ROOM := 0.8       # it may turn this near something, of its half length
const DOOR_CLEAR := 0.7      # tiles before a home's door where nobody lies down
const TURNS := 1.15          # the room an animal needs to turn round in, against half its length
const STAYS_DOWN := 0.75     # how often one lying down is left to lie when it could stroll
const ALIKE := 0.15          # one takes another's place at a trough when their lengths differ by less than this share
const BATHE := 0.08          # how many of a yard's strolls are to its wallow (if it has one)
const TOWARD := -PI / 2.0    # the heading out of a home's front

static var _kept := {}
static var _cells := {}

var _yard: BuildingFill
var _places: Array[Dictionary] = []  # every place of the yard (`places`), taken or not
var _bather: Animal3D                # the one on its way to the wallow, or in it
var _next := 2.0
var _call_next := 0.0
var _trick_next := 4.0
var _seen_at := -AWAY_MSEC - 1        # when the yard was last in view
var _rng := RandomNumberGenerator.new()


func _init(yard: BuildingFill, seed_value: int) -> void:
	_yard = yard
	_rng.seed = hash(seed_value)


## Where animals of these sizes (length and width) stand in a yard, in turn, as many as fit, and what each does
## there: {"at": Vector2, "habit": "rest" by the wall, "drink" at the water trough, "eat" at the food trough, or ""
## anywhere else in front of the building or beside it, "face": the heading it stands with, "high": how high what
## it drinks or eats is, "size": for one how big, "box": the ground it takes}. No two share any ground, nor any
## with a wall or the fence, and the building hides none; a herd stands close together. The fixed places are the
## same whatever the seed. The same question always gets the same answer.
static func places(spec: Dictionary, fp: Vector2i, posts: Array[Dictionary], sizes: Array[Vector2],
		seed_value: int, tries := TRIES) -> Array[Dictionary]:
	var first := posts.map(func(p: Dictionary) -> String: return (p["box"] as BodyBox).words())
	var key := "%s|%s|%s|%d|%d" % [_ground_words(spec, fp), first, sizes, seed_value, tries]
	if _kept.has(key):
		return (_kept[key] as Array[Dictionary]).duplicate()
	var best: Array[Dictionary] = []
	var most := 0
	# (big animals fit a yard better some ways than others; one at each trough is worth more than one more)
	for k in tries:
		var out := _stand(spec, fp, posts, sizes, hash(seed_value + k * 101), k)
		var worth := out.size() * STANDS_WORTH
		for habit: String in ["drink", "eat"]:
			var used := out.any(func(spot: Dictionary) -> bool: return spot["habit"] == habit)
			worth += TROUGH_WORTH * int(used)
		if worth > most or k == 0:
			best = out
			most = worth
		if best.size() == sizes.size():
			break
	if _kept.size() > KEEP:
		_kept.clear()
	_kept[key] = best
	return best.duplicate()


## Where one of `size` can stand to drink from the yard's water trough (or `habit` "eat": from its food trough): beside
## it, turned to it and a little to the view, its muzzle over the middle.
static func at_the(habit: String, spec: Dictionary, fp: Vector2i, size: Vector2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var face := TO_WATER if habit == "drink" else TO_FOOD
	var way := Vector2(cos(face), -sin(face))
	for f: Dictionary in spec.get("features", []):
		if f.get("type") != ("water_trough" if habit == "drink" else "food_trough"):
			continue
		var mid := BuildingSpec.trough_at(f, fp.x, fp.y)
		var pan := BuildingSpec.trough_size(f)
		var back := maxf(size.x * NOSE, pan.z / 2.0 + size.x * CHEST)
		for k: float in [ALONG, -ALONG, 0.0]:
			out.append(_spot(mid + Vector2(0.0, pan.x * k) - way * back, habit, face, size, pan.y))
	return out


static func _spot(at: Vector2, habit: String, face: float, size: Vector2, high := 0.0) -> Dictionary:
	return {"at": at, "habit": habit, "face": face, "high": high, "size": size, "box": BodyBox.of(at, face, size)}


## All of a building that decides where there is room in its yard, in words (a key: the same words, the same room).
static func _ground_words(spec: Dictionary, fp: Vector2i) -> String:
	return "%s|%s|%s" % [spec["body"], spec.get("features"), fp]


## Every place of a yard in view where one of `size` can stand, whichever of its two ways round fits: clear of walls,
## troughs and the fence. [how near a trough or the door it is, how near the wall, the place (`_spot`)]. Kept: homes of
## one kind and look share them.
static func _open(spec: Dictionary, fp: Vector2i, size: Vector2) -> Array:
	var key := "%s|%s" % [_ground_words(spec, fp), size]
	if _cells.has(key):
		return _cells[key]
	var blocked := BuildingFill.kept_clear(spec, fp)
	var walls := blocked.map(BodyBox.rect)
	var room := _inside_fence(fp)
	var body := blocked[0] if not blocked.is_empty() else Rect2()
	var draw := BuildingSpec.troughs(spec, fp)
	draw.append(Vector2(body.get_center().x, body.end.y + 0.3))
	var out: Array = []
	for i in int(room.size.x / GRID):
		for j in int(room.size.y / GRID):
			var c := room.position + Vector2(i + 0.5, j + 0.5) * GRID
			if _hidden(c, body) or blocked.any(func(q: Rect2) -> bool: return q.has_point(c)):
				continue
			var near := INF
			for d: Vector2 in draw:
				near = minf(near, c.distance_to(d))
			for face: float in [Animal3D.REST_RIGHT, Animal3D.REST_LEFT]:
				var spot := _spot(c, "", face, size)
				var box: BodyBox = spot["box"]
				if box.inside(room) and not walls.any(box.crosses):
					out.append([near * CLUMP, c.distance_to(c.clamp(body.position, body.end)), spot])
	if _cells.size() > KEEP:
		_cells.clear()
	_cells[key] = out
	return out


static func _inside_fence(fp: Vector2i) -> Rect2:
	return SpaceFit.tile_room(fp).grow(-FENCE_CLEAR)


static func _stand(spec: Dictionary, fp: Vector2i, posts: Array[Dictionary], sizes: Array[Vector2],
		seed_value: int, go: int) -> Array[Dictionary]:
	var taken: Array[BodyBox] = []
	for post in posts:   # (nobody crowds the one in the doorway)
		taken.append(post["box"])
	var rng := RandomNumberGenerator.new()
	var walls := BuildingFill.kept_clear(spec, fp).map(BodyBox.rect)
	var out: Array[Dictionary] = []
	var orders := {}
	for i in sizes.size():
		var size := sizes[i]
		var doings := DOINGS if go <= TRIES / 2 else CROWDED
		var habit: String = doings[i] if i < doings.size() else ""
		if seed_value % 2 != 0:   # (one yard drinks first, the next eats: where only one big animal has room, both are seen)
			habit = str({"drink": "eat", "eat": "drink"}.get(habit, habit))
		var got := {}
		if habit in ["drink", "eat"]:
			got = _beside(habit, spec, fp, size, taken, walls)
		elif habit == "rest":
			var key := ["rest", size]
			if not orders.has(key):   # (the nearest to the wall; where too few fit so, others near it, and at last anywhere)
				rng.seed = hash(go)
				orders[key] = _in_order(_open(spec, fp, size), 1, rng, WALL_CHANCE if go > 0 else 0.0,
					go > TRIES / 2 and go % 2 == 1)
			got = _first(orders[key], "rest", taken, _door_way(spec, fp))
		if got.is_empty():
			var key := ["", size]
			if not orders.has(key):
				rng.seed = seed_value
				orders[key] = _in_order(_open(spec, fp, size), 0, rng, CHANCE, go % 2 == 1)
			got = _first(orders[key], "", taken, null)
		for trough: String in ["drink", "eat"]:
			if got.is_empty():   # (nowhere else: by a trough, if there is room for another)
				got = _beside(trough, spec, fp, size, taken, walls)
		if got.is_empty():
			break
		taken.append(got["box"])
		out.append(got)
	return out


## The first free place to drink (or eat) at for one of `size`; {} when there is none.
static func _beside(habit: String, spec: Dictionary, fp: Vector2i, size: Vector2, taken: Array[BodyBox],
		walls: Array) -> Dictionary:
	var trough: Array = BuildingSpec.troughs(spec, fp)
	# (its muzzle is over the trough, by the fence)
	var room := _inside_fence(fp).grow_side(SIDE_LEFT if habit == "drink" else SIDE_RIGHT, size.x)
	for spot in at_the(habit, spec, fp, size):
		var box: BodyBox = spot["box"]
		var hits := walls.any(func(w: BodyBox) -> bool:
			return box.crosses(w) and not trough.any(func(m: Vector2) -> bool: return m.distance_to(w.at) < 0.1))
		if box.inside(room) and not hits and not taken.any(box.crosses):
			return spot
	return {}


## The `open` places by how near they are (their `by`th number) and chance; or (`rows`) from the front fence back, which
## fits the most big animals in.
static func _in_order(open: Array, by: int, rng: RandomNumberGenerator, chance: float, rows := false) -> Array:
	var order: Array = []
	for k in open.size():
		var one: Array = open[k]
		var near: float = one[by]
		if rows:
			var at: Vector2 = one[2]["at"]
			near = snappedf(-at.y, ROW) * 10.0 + at.x
		order.append([near + rng.randf() * (ROW if rows else chance), k])
	order.sort()   # (by the first number)
	return order.map(func(c: Array) -> Array: return [c[0], open[c[1]][2]])


## The ground before a home's door, where nobody lies down.
static func _door_way(spec: Dictionary, fp: Vector2i) -> BodyBox:
	var body := BuildingFill.kept_clear(spec, fp)[0]
	return BodyBox.rect(Rect2(body.get_center().x - DOOR_WIDE / 2.0, body.end.y, DOOR_WIDE, DOOR_CLEAR))


## The first place of `order` that shares no ground with those `taken` (nor with `off`); {} when there is none.
static func _first(order: Array, habit: String, taken: Array[BodyBox], off: BodyBox) -> Dictionary:
	for cell: Array in order:
		var box: BodyBox = cell[1]["box"]
		if taken.any(box.crosses) or (off != null and box.crosses(off)):
			continue
		var spot := (cell[1] as Dictionary).duplicate()
		spot["habit"] = habit
		return spot
	return {}


## Whether the building's body stands between `c` and the view (which looks from the front corner).
static func _hidden(c: Vector2, body: Rect2) -> bool:
	if not body.has_area():
		return false
	for k in 8:
		if body.has_point(c + Vector2.ONE * HIDDEN_BEHIND / sqrt(2.0) * (k + 1) / 8.0):
			return true
	return false


## Where animals stand in their home itself: {"at": Vector3, "stall": bool}: one in an open doorway, and one at each
## second stall's lower leaf (a home whose doors are a hatch or a mesh has none),
## then on the tables of a goats' climbing stand ("table": the highest first).
static func doorways(spec: Dictionary, fp: Vector2i, most: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var body: Dictionary = spec["body"]
	var at: Array = body.get("at", [0.5, 0.42])
	var w := float(body.get("w", 0.0)) * fp.x
	var front := (float(at[1]) + float(body.get("d", 0.0)) / 2.0) * fp.y
	for f: Dictionary in spec.get("features", []):
		if f.get("type") == "stall_doors":
			var n := int(f.get("count", 4))
			for k in n:
				var x := float(at[0]) * fp.x + w * ((k + 0.5) / n - 0.5)
				out.append({"at": Vector3(x, BuildingSpec.PLINTH, front), "stall": true})
	var door: Dictionary = spec.get("door", {})
	if float(door.get("h", 0.0)) >= 0.4 and out.is_empty():
		out.append({"at": Vector3(float(at[0]) * fp.x, BuildingSpec.PLINTH, front), "stall": false})
	for f: Dictionary in spec.get("features", []):
		if f.get("type") == "climb":
			var tables := BuildingSpec.climb_tables(f, fp.x, fp.y)
			tables.reverse()
			for table: Array in tables.slice(0, 2):
				out.append({"at": table[0], "stall": false, "table": true})
	return out.slice(0, most)


## Who of a home's animals (their `sizes`, length and width, in the order they matter) goes where: {"posts": those in
## the home's own doorway and stalls (`doorways`, the first of them), "stood": where the next stand in the yard
## (`places`: as many as fit), "places": every place of the yard to stroll to, more than are taken}. Only the first
## `over` can look out.
static func crowd(spec: Dictionary, fp: Vector2i, sizes: Array[Vector2], seed_value: int, over := 99) -> Dictionary:
	var posts := doorways(spec, fp, mini(maxi(sizes.size() / 2, 1), mini(over, sizes.size())))
	for k in posts.size():
		var at: Vector3 = posts[k]["at"]
		var out_by := sizes[k].x * (-CHEST if posts[k]["stall"] else (0.0 if posts[k].has("table") else OUT_OF_DOOR))
		posts[k]["box"] = BodyBox.of(Vector2(at.x, at.z + out_by), TOWARD, sizes[k])
	var out: Array[Vector2] = []
	for size in sizes.slice(posts.size()):
		out.append(size.snappedf(SIZE_STEP) + (Vector2.ONE * SIZE_STEP / 2.0))
	var more := out.duplicate()
	for k in SPARE:
		more.append(more[-1] if not more.is_empty() else Vector2(0.5, 0.25))
	var stood := places(spec, fp, posts, out, seed_value)
	return {"posts": posts, "stood": stood, "places": stood + places(spec, fp, posts, more, seed_value + 1, 1)}


func set_places(all: Array[Dictionary]) -> void:
	_places = all


## How many of `n` are out at this hour (AnimalRig.out_at): the same share for every home, a few at least by day.
static func out_now(n: int) -> int:
	return mini(n, maxi(OUT_LEAST, roundi(n * AnimalRig.out_at(AnimalBehaviour.hour))))


## Sends in, or calls out, whoever the hour says: one at a time by the door as the day turns, or (`at_once`) all
## as they should be when the yard is first seen. Those in the doorway and the stalls are the last to go.
func call_by_hour(at_once: bool) -> void:
	var stay := out_now(_yard.residents.size())
	for k in _yard.residents.size():
		var mind := _yard.residents[k].behaviour
		if at_once and mind.shelter_at.is_finite() and not mind.roost_in_rain:
			mind.called_in = k >= stay
			var inside := mind._wants_in()
			if inside != mind.indoors:
				mind.indoors = inside
				mind.offset = mind.shelter_at if inside else Vector2.ZERO
				mind.go_on()
			_yard.residents[k].visible = not inside
			continue
		if mind.called_in == (k >= stay) or not (mind.shelter_at.is_finite() or mind.roost_in_rain):
			continue
		mind.called_in = k >= stay
		if not at_once:
			return


## Now and then one of the yard walks over to another free place, so somebody is always on the move.
func step(delta: float) -> void:
	var now := Time.get_ticks_msec()
	if now - _seen_at > AWAY_MSEC:   # (first seen, or looked at again: as the hour has it, with nobody caught running)
		call_by_hour(true)
	_seen_at = now
	_call_next -= delta
	if _call_next <= 0.0:
		_call_next = _rng.randf_range(CALL_EVERY.x, CALL_EVERY.y)
		call_by_hour(false)
	_trick_next -= delta
	if _trick_next <= 0.0:
		_trick_next = _rng.randf_range(TRICK_EVERY.x, TRICK_EVERY.y)
		perform()
	_next -= delta
	if _next > 0.0 or _places.is_empty() or AnimalBehaviour.night or AnimalBehaviour.rain > 0.0:
		return
	_next = _rng.randf_range(STROLL_EVERY.x, STROLL_EVERY.y)
	var free: Array = _yard.residents.filter(func(a: Animal3D) -> bool:
		return a.visible and not a.behaviour.posted and a.behaviour.tour.is_empty() and not a.behaviour.indoors \
			and not a.behaviour.called_in and a.behaviour.at_rest())
	if free.is_empty():
		return
	var who := free[_rng.randi() % free.size()] as Animal3D
	if _rng.randf() < BATHE and bathe(free):
		return
	_next /= who.behaviour.nimble   # (small, quick ones are on the move more: a rabbit's hutch is the liveliest)
	if who.behaviour.habit == "rest" and _rng.randf() < STAYS_DOWN / who.behaviour.nimble:
		return
	for k in STROLL_TRIES:
		var to: Dictionary = _places[_rng.randi() % _places.size()]
		if _may_go(who, to):
			_yard.rehome(who, to)
			return


## One of the yard does its trick where it stands (a goat's leap, a rabbit's kick): somebody up and about, by day and
## in the dry, with room about it if the trick takes it round or over. (Settled at its place an animal only ever
## did what the place is for, so at home nobody did theirs: owner, 23 Dec, "I don't see any rabbit animation".)
func perform() -> bool:
	if AnimalBehaviour.night or AnimalBehaviour.rain > 0.0:
		return false
	var up: Array = _yard.residents.filter(func(a: Animal3D) -> bool:
		return a.visible and not a.behaviour.posted and a.behaviour.tour.is_empty() and not a.behaviour.indoors \
			and a.behaviour.at_rest() and a.behaviour.pose.lie <= 0.0)
	while not up.is_empty():
		var who: Animal3D = up.pop_at(_rng.randi() % up.size())
		var trick := AnimalTrick.any_of(who.rig.family, _rng.randf())
		if trick.is_empty() or AnimalTrick.sweeps(trick) and not _room_about(who):
			continue
		if who.behaviour.do_trick(trick):
			return true
	return false


## Whether `who` could turn right round where it stands and touch nothing and nobody.
func _room_about(who: Animal3D) -> bool:
	var at := Vector2(who.position.x, who.position.z)
	var r := who.length() / 2.0
	for wall in _yard.blocked():
		if at.distance_to(at.clamp(wall.position, wall.end)) < r * TURN_ROOM:
			return false
	return _yard.residents.all(func(a: Animal3D) -> bool:
		var apart := at.distance_to(Vector2(a.position.x, a.position.z))
		return a == who or a.behaviour.indoors or apart > (r + a.length() / 2.0) * TURN_ROOM)


## The one of `free` nearest its yard's wallow walks into it by the near end, plays its trick there (a pig flops
## over and wriggles), walks out at the far end and back to its place. One at a time.
func bathe(free: Array) -> bool:
	var f := _yard.feature("wallow")
	if free.is_empty() or not f.has("len") or (is_instance_valid(_bather) and not _bather.behaviour.tour.is_empty()):
		return false
	var fp := _yard.footprint()
	var mid := BuildingSpec.yard_spot(f, fp.x, fp.y)
	var who: Animal3D = free.reduce(func(a: Animal3D, b: Animal3D) -> Animal3D:
		return a if Vector2(a.home.x, a.home.z).distance_to(mid) <= Vector2(b.home.x, b.home.z).distance_to(mid) else b)
	var out := Vector2(BuildingSpec.trough_size(f).x / 2.0 + who.length() * 0.5, 0.0)
	var home := Vector2(who.home.x, who.home.z)
	if home.distance_to(mid - out) > home.distance_to(mid + out):
		out = -out
	var wallow := BuildingFill.kept_clear(_yard.spec(), fp).filter(func(r: Rect2) -> bool: return r.has_point(mid))
	for leg: Array in [[home, mid - out], [mid - out, mid + out], [mid + out, home]]:
		if not way_clear(who, leg[0], leg[1], wallow):
			return false
	_bather = who
	var tour: Array[Vector2] = []
	for p: Vector2 in [mid - out, mid, mid + out, home]:
		tour.append(IsoProjection.grid_of(Vector3(p.x - home.x, 0, p.y - home.y)))
	var mind := who.behaviour
	mind.tour = tour
	mind.tour_rests = [0.0, 1.0, 0.0, 0.5] as Array[float]
	mind.tour_acts = ["", "trick", "", "look"] as Array[String]
	mind.go_on()
	return true


## `a` has the place `spot` (`places`): what it does there, how it stands, and how low its head goes to drink.
static func give(a: Animal3D, spot: Dictionary) -> void:
	var mind := a.behaviour
	mind.habit = spot["habit"]
	mind.face = spot["face"]
	mind.sip = clampf(1.0 - float(spot["high"]) / maxf(a.reach().y * MUZZLE, 0.001), SIP_LEAST, 1.0)


## Whether `who` may walk to the place `spot` and stand there: nobody has it or is on the way to it, and its way there
## is clear.
func _may_go(who: Animal3D, spot: Dictionary) -> bool:
	var from := Vector2(who.position.x, who.position.z)
	var to: Vector2 = spot["at"]
	var most: Vector2 = spot["size"]
	var size := who.ground()
	if from.distance_to(to) < minf(STROLL_FAR, who.length() * STROLL_LENGTHS):
		return false
	# (its size to the step places are measured in: a share alone called every place of a rabbit's yard too big for it)
	if absf(size.x - most.x) > maxf(most.x * ALIKE, SIZE_STEP) or size.y > most.y * (1.0 + ALIKE):
		return false
	var box: BodyBox = spot["box"]
	for a in _yard.residents:
		if a != who and not a.behaviour.indoors and box.crosses(_place_of(a)):
			return false
	var fixed := _yard.blocked().filter(func(r: Rect2) -> bool:   # (the trough it goes to, or leaves)
		return BodyBox.rect(r).crosses(box) or BodyBox.rect(r).crosses(BodyBox.of(from, who.heading, size)))
	return way_clear(who, from, to, fixed)


## The ground `a` takes at its own place.
static func _place_of(a: Animal3D) -> BodyBox:
	return BodyBox.of(Vector2(a.home.x, a.home.z), a.behaviour.face, a.ground())


## Whether nothing is in the way of `who` walking from `from` to `to`: no wall or trough (but those of `but`), nobody
## standing or lying there, nobody's place, and nobody else's way.
func way_clear(who: Animal3D, from: Vector2, to: Vector2, but: Array = []) -> bool:
	var way := BodyBox.path(from, to, who.ground())
	for r in _yard.blocked():
		if not but.has(r) and way.crosses(BodyBox.rect(r)):
			return false
	for a in _yard.residents:
		if a == who or a.behaviour.indoors:
			continue
		var at := Vector2(a.position.x, a.position.z)
		var goes := a.behaviour.goes_to()
		if way.crosses(BodyBox.of(at, a.heading, a.ground())) or way.crosses(_place_of(a)):
			return false
		if goes.is_finite():
			var there := IsoProjection.ground_of(goes)
			if way.crosses(BodyBox.path(at, Vector2(a.home.x + there.x, a.home.z + there.z), a.ground())):
				return false
	return true


## Where `who` can stand again: its own place `spot` while it is still free, another nobody has when it is not; {} when
## the yard is full.
func free_place(who: Animal3D, spot: Dictionary) -> Dictionary:
	var taken: Array = _yard.residents.filter(func(a: Animal3D) -> bool: return a != who).map(_place_of)
	if not taken.any(BodyBox.of(spot["at"], spot["face"], who.ground()).crosses):
		return spot
	for one in _places:
		var most: Vector2 = one["size"]
		if one["habit"] == "" and most.x >= who.length() * (1.0 - ALIKE) and not taken.any((one["box"] as BodyBox).crosses):
			return {"at": one["at"], "habit": "", "face": one["face"], "sip": 1.0}
	return {}


## `who`'s own steps about its place (AnimalBehaviour.walk_ok: from and to in the farm grid's px, from its home).
func step_ok(from: Vector2, to: Vector2, who: Animal3D) -> bool:
	var f := IsoProjection.ground_of(from) + who.home
	var t := IsoProjection.ground_of(to) + who.home
	var there := BodyBox.of(Vector2(t.x, t.z), who.behaviour.face, who.ground())
	there.half.y = there.half.x * TURNS   # (room to come round on the spot, too)
	if _yard.blocked().any(func(r: Rect2) -> bool: return there.crosses(BodyBox.rect(r))) \
			or _yard.residents.any(func(a: Animal3D) -> bool: return a != who and there.crosses(_place_of(a))):
		return false
	return way_clear(who, Vector2(f.x, f.z), Vector2(t.x, t.z))
