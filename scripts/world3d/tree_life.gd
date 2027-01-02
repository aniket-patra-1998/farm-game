class_name TreeLife
extends Node3D
## The small life of the farm's trees (owner, 20 Nov): a leaf drifts down from one now and then; a gust crosses the
## farm as a front (shaders/gust.gdshaderinc): each tree leans before it as it comes and swings back, and leaves
## blow off those it is passing; one the farmer or a vehicle goes by is brushed, sways and lets a leaf go; a ripe
## tree drops a fruit; a harvested one shakes, its fruit leaps off and leaves fall. A limited tree has more: a
## hummingbird calls at one now and then (Hummingbird), and a Cotton Candy tree shivers and lets a few petals go,
## as a Cotton Candy animal shakes its coat. All of it is for show: nothing is picked up, and nothing here changes
## the game. Farm3D adds one, hands it the weather's wind (`calm`) and tells it of harvests (`harvested`).

const LEAF_EVERY := Vector2(1.5, 4.0)    # seconds between one idle leaf and the next, somewhere on the farm
const DROP_EVERY := Vector2(9.0, 20.0)   # ..and between one ripe tree dropping a fruit and the next
const GUST_EVERY := Vector2(25.0, 50.0)  # ..and between gusts
const GUST_PACE := 8.0        # how fast a gust's front crosses the farm (tiles a second)
const GUST_WIND := Vector2(1.5, 2.4)   # the wind a gust adds as it passes, from the least to the most (calm: 0.6)
const GUST_BEFORE := 3.0      # it comes up this far outside the farm (tiles)..
const GUST_AFTER := 18.0      # ..and has died away this far past it
const GUST_BLOWS := 4.0       # a tree is in the thick of it till the front is this far past (tiles)
const BRUSH_EVERY := 0.2      # seconds between looks at who passes the trees..
const BRUSH_REACH := 0.85     # ..who brushes one this near its trunk (tiles)..
const BRUSH_AGAIN := 3.0      # ..not again for this many seconds..
const BRUSH_LEAVES := 2       # ..and shakes down up to this many leaves
const GUST_LEAF_EVERY := 0.12  # seconds between leaves blown off one tree at a gust's height..
const GUST_TREES := 8         # ..from this many of the trees it is passing at most
const BREATH_EVERY := Vector2(8.0, 13.0)   # seconds of Leaf Fall from one soft breath of air to the next..
const BREATH_WIND := 0.75     # ..how hard it blows (a gust: GUST_WIND)..
const BREATH_PACE := 3.4      # ..and how fast it crosses the farm
const BREATH_BEFORE := 2.5     # ..from this far outside the view (tiles)
const BREATH_VIEW := 0.8      # ..whose edge is this much of its height from its middle, the way it blows
const BREATH_LEAF_EVERY := 0.1   # seconds between the leaves it lifts off the trees it is passing
const GLIDES := 0.5           # at its height, how many of the leaves let go between breaths glide too
const GUST_PUSH := 1.9        # how fast a gust carries a leaf (tiles a second)
const BLOWS := Vector3(0.7071, 0, -0.7071)   # the way the wind blows: across the screen
const CROWN_AT := 0.68        # where a tree's crown is, of its height..
const CROWN_WIDE := 0.4       # ..how far out it reaches, of the tree's height..
const RIM := Vector2(0.12, 0.24)   # its lower rim is this far under its middle, of the tree's height
const FRONT := PI / 4.0       # the way to the eye over the ground, and how far to each side of it still shows
const FRONT_WIDE := 1.2
const LANDS_OFF := 0.2        # a leaf let go comes down about this far out from where it left
const BEFORE := 0.1           # ..and at least this far before it
const HIDES := 0.4            # a tree this little to one side of another's front stands before it (tiles)
const CROWN_R := 0.5          # ..and how far out its leaves reach (tiles)
const LEAF_SIZE := Vector2(0.045, 0.07)   # a falling leaf's radius (tiles), off a full grown tree
const LEAF_OVER := 1.25       # ..and off a smaller one it is as its crown's own leaves are, this much over
const LEAF_VARY := 0.12       # how much lighter or darker one fallen leaf is than the next
const FRUIT_SIZE := 0.085     # ..and a dropped fruit's
const SHAKE_LEAVES := 12      # leaves that fall when a tree is harvested..
const SHAKE_FRUIT := 6        # ..and fruit that leap off it
const SHAKE_PUSH := 0.9       # how fast they leave the crown (tiles a second)
const LEAP := 2.3             # how fast a harvested fruit leaps up
const BIRD_EVERY := Vector2(14.0, 30.0)   # seconds from a hummingbird leaving to its next call at a limited tree
const SHIVER_EVERY := Vector2(7.0, 15.0)  # ..and between one Cotton Candy tree's shiver and the next
const SHIVER_PETALS := 5      # petals a shiver lets go
const WHIRL_EVERY := Vector2(45.0, 100.0)   # seconds of Leaf Fall from one whirl of leaves to the next..
const WHIRL_LEAVES := 18      # ..how many leaves are in it..
const WHIRL_GOES := 3.2       # ..how far it goes (tiles)..
const WHIRL_FROM := 2.2       # ..and how far from its tree it starts
const WHIRL_HIGH := Vector2(0.35, 1.3)
const TO_WATER := 0.5         # how often a leaf of a tree at a home with water sets off over it..
const TO_WATER_PUSH := Vector2(0.4, 0.9)   # ..and how fast (tiles a second)
const RINGS_MOST := 6         # leaves about to land on water that are watched at once
const RING_WIDE := 0.55       # how wide a ring a leaf landing on water makes (tiles, of a pond's splash)
const SHIVER_PUSH := 0.5      # ..and how fast they leave the crown (tiles a second)
const SHAKES := "shake"       # the touch of a variety that shivers (data/varieties.json)   # not-ui
const TREELESS: Array[String] = ["animal", "vehicle"]   # kinds no tree stands at

var objects: Objects3D        # the farm's things (a harvested tree shakes there)
var winds: Array = []         # what takes the wind (the ground, the crops: anything with `wind`)
var calm := 0.6: set = _set_calm   # the weather's own wind
var leaf_fall := 0.0          # how hard Leaf Fall blows now, 0..1 (the weather's `leaves`)
var gust := 0.0               # how hard the gust crossing the farm blows (0: none)
var front := 0.0              # how far along the way it blows its front is (tiles)
var passers := Callable()     # -> who is moving about the farm now: their places on the ground (Array[Vector2])
var leaves := FallingLeaves.new()
var fruit := FallingBits.new()
var looked := 0               # how many buildings' trees have been looked at (tests)
var stood := 0                # how often the trees at buildings have been looked at again (FallenLeaves)
var bird := Hummingbird.new()

var _breath := false           # whether that is a soft breath (`breathe`), not a gust
var _breath_in := 2.0          # seconds to the next
var _breath_to := 0.0          # where its front is when it has passed
var _breath_trees: Array = []  # [how far along its way, the tree] of those it passes
var _rng := RandomNumberGenerator.new()
var _trees: Array = []        # the farm's lone trees, kept until the farm changes
var _shade: Array = []        # ..and its shade trees that turn in autumn
var _turning: Array = []      # ..and all of both that do
var _shedding: Array = []     # ..and every tree there is, those at buildings too (Objects3D.stands)
var _open: Array = []         # ..and of those the ones whose near side is seen (_hidden)
var _homes: Array = []        # those at buildings that turn
var _homes_stale := true
var _at_homes := {}           # a building's uid -> its trees (Objects3D.stands_of), each marked `deep` when _hidden
var _due := {}                # the buildings whose trees are looked at again: their uids..
var _all_due := true          # ..or every one's
var _loose: Array = []        # the shade trees that shed
var _rings: Array = []        # leaves about to land on water: [where, seconds left]
var _stale := true
var _leaf_in := 2.0
var _autumn_in := 0.0
var _whirl_in := 20.0
var _drop_in := 6.0
var _gust_in := 12.0
var _brush_in := 0.0
var _brushed := {}            # a tree brushed lately: its uid -> seconds until it can be again
var _blown := 0.0
var _bird_in := 8.0
var _tops := {}   # a tree's id -> how tall its kind stands, measured once (top_of, when there is no farm to ask)
var _shiver_in := 5.0


func _ready() -> void:
	add_child(leaves)
	add_child(fruit)
	add_child(bird)
	Game.objects_changed.connect(_look_again)
	if objects != null:
		objects.trees_stood.connect(_home_stood)
	Game.farm_opened.connect(func() -> void:
		_look_again()
		_all_due = true
		bird.leave())
	_rng.randomize()


## The farm has changed: what the change says it touched is looked at again, or everything.
func _look_again() -> void:
	_all_due = _all_due or Game.changed_uids.is_empty()
	var any := Game.changed_uids.is_empty() or Game.changed_uids.any(_has_trees)
	_stale = _stale or any
	_homes_stale = _homes_stale or any
	for uid: int in Game.changed_uids:
		_due[uid] = true


## Whether thing `uid` is a tree, sheds like one, or may have trees at it (one gone: it may have been any).
func _has_trees(uid: int) -> bool:
	var o := Game.object_by_uid(uid)
	if o.is_empty():
		return true
	if Game.kind_of(o) == "decor":
		var it := Game.item_data(str(o["id"]))
		return Autumn.hue_of(it) > 0 or Autumn.sheds(it)
	return not TREELESS.has(Game.kind_of(o))


## The trees of building `uid` have come up.
func _home_stood(uid: int) -> void:
	_homes_stale = true
	_due[uid] = true


func _exit_tree() -> void:
	ShaderGlobals.set_value(&"gust_front", Vector2.ZERO)   # (a gust ends with its farm)


func _process(delta: float) -> void:
	tick(delta)


## One step of `delta` seconds (the frame's own; tests step it).
func tick(delta: float) -> void:
	var trees := trees()
	if gust > 0.0:   # (with or without trees: the crops and the grass lean before it too)
		_blow_on(delta, trees)
	_autumn(delta)
	if trees.is_empty():
		return
	_leaf_in -= delta
	if _leaf_in <= 0.0:
		_leaf_in = _rng.randf_range(LEAF_EVERY.x, LEAF_EVERY.y)
		shed(trees[_rng.randi() % trees.size()])
	_drop_in -= delta
	if _drop_in <= 0.0:
		_drop_in = _rng.randf_range(DROP_EVERY.x, DROP_EVERY.y)
		var ripe := trees.filter(func(o: Dictionary) -> bool: return Game.is_ready(o))
		if not ripe.is_empty():
			drop_fruit(ripe[_rng.randi() % ripe.size()])
	_gust_in -= delta * (1.0 + leaf_fall)   # (Leaf Fall is gusty)
	if _gust_in <= 0.0 and gust <= 0.0:
		blow()
	_breath_in -= delta * minf(leaf_fall * 2.0, 1.0)
	if _breath_in <= 0.0 and gust <= 0.0:
		_breath_in = _rng.randf_range(BREATH_EVERY.x, BREATH_EVERY.y)
		breathe()
	_brush(delta, trees)
	_limited(delta, trees)


## The farm's lone trees (an Orchard's are its own).
func trees() -> Array:
	if _stale:
		_stale = false
		_trees = Game.objects.filter(func(o: Dictionary) -> bool: return Game.kind_of(o) == "tree")
		_shade = Game.objects.filter(func(o: Dictionary) -> bool:
			return Game.kind_of(o) == "decor" and Autumn.hue_of(Game.item_data(str(o["id"]))) > 0)
		_loose = Game.objects.filter(func(o: Dictionary) -> bool:
			return Game.kind_of(o) == "decor" and Autumn.sheds(Game.item_data(str(o["id"]))))
		_turning = _shade + _trees.filter(func(o: Dictionary) -> bool:
			return Autumn.hue_of(Game.item_data(str(o["id"]))) > 0)
	return _trees


## The trees autumn has turned, fruit trees and shade trees alike, and those that stand at buildings (none outside it).
func turned() -> Array:
	if Autumn.turned(Game.now()) <= 0.0:
		return []
	_look_at_homes()
	return _turning + _homes


## Every tree there is, whether it turns or not: in autumn all of them shed (owner, 30 Dec).
func shedding() -> Array:
	_look_at_homes()
	return _shedding


## The farm's trees and those at its buildings, looked up again if the farm has changed. Only autumn asks.
func _look_at_homes() -> void:
	trees()
	if not _homes_stale:
		return
	_homes_stale = false
	if _all_due:
		_at_homes.clear()
	if objects != null:
		for uid: int in (objects.standing() if _all_due else _due.keys()):
			_look_at_home(uid)
	_all_due = false
	_due.clear()
	var at_homes: Array = []
	for uid: int in _at_homes:
		at_homes.append_array(_at_homes[uid])
	_homes = at_homes.filter(func(o: Dictionary) -> bool: return Autumn.hue_of(o["it"]) > 0)
	_shedding = _trees + _loose + at_homes
	_open = _shedding.filter(func(o: Dictionary) -> bool: return not o.get("deep", false))
	stood += 1


func _look_at_home(uid: int) -> void:
	looked += 1
	var theirs := objects.stands_of(uid)
	if theirs.is_empty():
		_at_homes.erase(uid)
		return
	for o in theirs:
		o["deep"] = _hidden(o, theirs)
	_at_homes[uid] = theirs


## Whether another of the same home's trees (`theirs`) stands before tree `o`, toward the eye: one deep in an orchard,
## whose leaves fall where nobody sees them.
func _hidden(o: Dictionary, theirs: Array) -> bool:
	if o.has("ground"):   # (a hill's and an island's: each higher than the one before it, or beside open water)
		return false
	var at := Vector2(o["crown"].x, o["crown"].z)
	var way := Vector2.from_angle(FRONT)
	return theirs.any(func(by: Dictionary) -> bool:
		var off := Vector2(by["crown"].x, by["crown"].z) - at
		return off.dot(way) > BEFORE and absf(off.cross(way)) < HIDES)


## What kind of tree `o` is: one at a building says itself (Objects3D.stands).
static func item_of(o: Dictionary) -> Dictionary:
	return o["it"] if o.has("it") else Game.item_data(str(o["id"]))


## In autumn every tree in view lets a leaf go now and then (data/autumn.json `falling`), in the colour it has, those
## at buildings too; one that lands on water rings it.
func _autumn(delta: float) -> void:
	for k in range(_rings.size() - 1, -1, -1):
		_rings[k][1] -= delta
		if _rings[k][1] <= 0.0:
			if objects != null:
				objects.ring_at(_rings[k][0], RING_WIDE)
			_rings.remove_at(k)
	var season := maxf(Autumn.shown(), leaf_fall)
	if season <= 0.0:
		return
	var all := shedding()
	if all.is_empty():
		return
	_whirl_in -= delta * minf(leaf_fall * 2.0, 1.0)
	if _whirl_in <= 0.0:
		_whirl_in = _rng.randf_range(WHIRL_EVERY.x, WHIRL_EVERY.y)
		# (a whirl is of leaves that lie: those of the trees that show their colour)
		var bright := turned().filter(func(o: Dictionary) -> bool:
			return Autumn.turned_at(Autumn.hue_of(item_of(o)), crown_of(o)) >= Autumn.ALL_BUT)
		if not bright.is_empty():
			whirl(bright[_rng.randi() % bright.size()])
	_autumn_in -= delta
	if _autumn_in > 0.0:
		return
	# (a slow, even fall: owner, 30 Dec, "slow and soothing". Every tree in view lets one go every few seconds)
	var camera := get_viewport().get_camera_3d()
	var seen := _open.filter(func(o: Dictionary) -> bool:
		return camera == null or camera.is_position_in_frustum(global_transform * crown_of(o)))
	var often := seen.size() * season * lerpf(1.0, float(Autumn.rule("falling", "leaf_fall")), leaf_fall)
	_autumn_in = clampf(float(Autumn.rule("falling", "every")) / maxf(often, 0.01), float(Autumn.rule("falling", "least")),
		lerpf(float(Autumn.rule("falling", "longest")), float(Autumn.rule("falling", "longest_leaf_fall")), leaf_fall)) \
		* _rng.randf_range(0.75, 1.25)
	if not seen.is_empty():
		var o: Dictionary = seen[_rng.randi() % seen.size()]
		if _rng.randf() < GLIDES * leaf_fall:
			glide(o)
		else:
			shed(o)


## Leaves lying by turned tree `o` go up in a small whirl that crosses the open grass, and come down again (Leaf Fall).
## Returns whether there was room for it: only over open grass, and only in view.
func whirl(o: Dictionary) -> bool:
	var foot := crown_of(o)
	var from := Vector2(foot.x, foot.z) + Vector2.from_angle(_rng.randf() * TAU) * WHIRL_FROM
	var way := Vector2(BLOWS.x, BLOWS.z)
	for k in 5:
		if not FallenLeaves.open_grass(from + way * WHIRL_GOES * k / 4.0):
			return false
	var camera := get_viewport().get_camera_3d()
	if camera != null and not camera.is_position_in_frustum(global_transform * Vector3(from.x, 0.5, from.y)):
		return false
	var it := item_of(o)
	for k in WHIRL_LEAVES:
		leaves.whirl(Vector3(from.x, _rng.randf_range(WHIRL_HIGH.x, WHIRL_HIGH.y), from.y),
			Autumn.fallen(Autumn.hue_of(it), _rng), _rng.randf_range(LEAF_SIZE.x, LEAF_SIZE.y) * leaf_share(o),
			_rng.randf(), Autumn.shape_of(it))
	return true


## How big a leaf off tree `o` is, of one off a full grown tree: a small tree at a home has small leaves on its crown,
## and what falls from it, and lies under it or on the water by it, is the same leaf.
static func leaf_share(o: Dictionary) -> float:
	if not o.has("half"):
		return 1.0
	return minf(float(o["half"]) * TreeModel.SPRAY_LEAF / 2.0 * LEAF_OVER / ((LEAF_SIZE.x + LEAF_SIZE.y) / 2.0), 1.0)


## A leaf leaves tree `o`'s crown: let go (`push`), or carried off by the wind (`blown`).
func shed(o: Dictionary, push := 0.0, blown := 0.0) -> void:
	# (from the crown's own edge, and one let go on the side the farm is seen from: from inside it, the tree hid them all)
	var a := _rng.randf() * TAU if push > 0.0 or blown > 0.0 else FRONT + _rng.randf_range(-FRONT_WIDE, FRONT_WIDE)
	var out := Vector3(cos(a), 0, sin(a))
	var crown := crown_of(o)
	var reach := float(o["half"]) if o.has("half") else maxf(CROWN_R, top_of(o) * CROWN_WIDE)
	var at := crown + out * reach * _rng.randf_range(0.85, 1.05) + Vector3(0, _rng.randf_range(-0.12, 0.15), 0)
	if push <= 0.0 and blown <= 0.0:   # (off its lower rim: against its own crown a leaf cannot be told)
		at.y = crown.y - top_of(o) * _rng.randf_range(RIM.x, RIM.y)
	var it := item_of(o)
	var over := Vector3.ZERO
	if o.has("to") and _rng.randf() < TO_WATER:
		over = ((o["to"] as Vector3) - crown) * Vector3(1, 0, 1)
		over = over.normalized() * _rng.randf_range(TO_WATER_PUSH.x, TO_WATER_PUSH.y)
	var lands := leaves.drop(at, out * push * _rng.randf_range(0.4, 1.0) + Vector3(0, push * 0.5, 0) + BLOWS * blown
		+ over,
		leaf_shown(o, at), _rng.randf_range(LEAF_SIZE.x, LEAF_SIZE.y) * leaf_share(o), _rng.randf(),
		Autumn.shape_of(it), true, float(o["ground"].call(at + out * LANDS_OFF)) if o.has("ground") else -1.0)
	if objects != null and _rings.size() < RINGS_MOST:
		var on := objects.water_at(lands[0])
		if on != Vector3.INF:
			_rings.append([on, lands[1]])


## A ripe tree lets one fruit fall: it bounces, rolls a little and is gone.
func drop_fruit(o: Dictionary) -> void:
	var a := _rng.randf() * TAU
	var out := Vector3(cos(a), 0, sin(a))
	fruit.drop(crown_of(o) + out * CROWN_R * 0.8 + Vector3(0, -0.2, 0), out * 0.35, fruit_colour(o), FRUIT_SIZE)
	shed(o)


## Tree `uid` was harvested: it shakes, its fruit leaps off and leaves fall.
func harvested(uid: int) -> void:
	var o := Game.object_by_uid(uid)
	if o.is_empty() or Game.kind_of(o) != "tree":
		return
	if objects != null:
		objects.shake(uid)
	for i in SHAKE_LEAVES:
		shed(o, SHAKE_PUSH)
	var crown := crown_of(o)
	for i in SHAKE_FRUIT:
		var a := TAU * i / SHAKE_FRUIT + 0.3
		var out := Vector3(cos(a), 0, sin(a))
		fruit.drop(crown + out * CROWN_R * 0.85, out * 0.5 + Vector3(0, LEAP, 0), fruit_colour(o), FRUIT_SIZE)


## A hummingbird calls at limited tree `o`: round its crown, in among the leaves, out and away.
func call_at(o: Dictionary) -> void:
	var stay := Hummingbird.NEST_TIME
	bird.visit(crown_of(o), CROWN_R, _rng.randf() * TAU, _rng.randf_range(stay.x, stay.y))


## Tree `o` shivers and lets a few petals go (a Cotton Candy tree's own touch).
func shiver(o: Dictionary) -> void:
	if objects != null:
		objects.shake(int(o["uid"]))
	for i in SHIVER_PETALS:
		shed(o, SHIVER_PUSH)


## A gust begins: its front sets off from just outside the farm, across it the way the wind blows.
func blow() -> void:
	gust = _rng.randf_range(GUST_WIND.x, GUST_WIND.y)
	front = -_reach() - GUST_BEFORE
	_blown = 0.0
	_gust_in = _rng.randf_range(GUST_EVERY.x, GUST_EVERY.y)


## A soft breath of air crosses the farm (Leaf Fall): the trees lean a little as it comes by, and each lets a few leaves
## go from its top, that glide off on it (owner, 31 Dec: the fall "still looks off and feels like it lacks something":
## leaves only dropped from under a crown, and the air between the trees was empty).
func breathe() -> void:
	gust = BREATH_WIND
	# (from just outside what is looked at till it has died away past it: a breath nobody sees is none)
	var camera := get_viewport().get_camera_3d()
	front = -_reach() - GUST_BEFORE
	_breath_to = _reach() + GUST_AFTER
	if camera != null:
		var mid := to_local(camera.global_position - camera.global_basis.z * IsoProjection.CAMERA_DISTANCE)
		front = maxf(front, along(mid) - camera.size * BREATH_VIEW - BREATH_BEFORE)
		_breath_to = minf(_breath_to, along(mid) + camera.size * BREATH_VIEW + GUST_AFTER)   # (died away, not cut off)
	# (the trees it will pass, looked up once: whose tops are seen, and how far along its way each stands)
	_breath_trees = []
	shedding()
	for o: Dictionary in _open:
		if camera == null or camera.is_position_in_frustum(global_transform * crown_of(o)):
			_breath_trees.append([along(crown_of(o)), o])
	_blown = 0.0
	_breath = true


## A leaf lifts off the top of tree `o` and glides away on the breath.
func glide(o: Dictionary) -> void:
	var crown := crown_of(o)
	var reach := float(o["half"]) if o.has("half") else maxf(CROWN_R, top_of(o) * CROWN_WIDE)
	var a := _rng.randf() * TAU
	var at := crown + Vector3(cos(a), 0, sin(a)) * reach * _rng.randf_range(0.3, 0.8)
	at.y = crown.y + top_of(o) * _rng.randf_range(0.1, 0.24)
	var it := item_of(o)
	leaves.drop(at, Vector3(0, _rng.randf_range(0.2, 0.5), 0), leaf_shown(o, at),
		_rng.randf_range(LEAF_SIZE.x, LEAF_SIZE.y) * leaf_share(o), _rng.randf(), Autumn.shape_of(it), true, -1.0,
		FallingLeaves.Motion.GLIDE)


## Where tree `o`'s crown is, in the farm's space.
func crown_of(o: Dictionary) -> Vector3:
	if o.has("crown"):
		return o["crown"]
	var fp := Game.footprint(str(o["id"]))
	return Vector3(int(o["col"]) + fp.x * 0.5, top_of(o) * CROWN_AT, int(o["row"]) + fp.y * 0.5)


## How tall tree `o` stands: its own height on the farm, which the farm already knows (Objects3D.height_of). Nothing
## is built to find it: a leaf falls every few seconds and dozens in a gust, and measuring a kind builds its whole
## model (ScaleGuide). Only with no farm to ask (tests, tools) is its kind measured, once.
func top_of(o: Dictionary) -> float:
	if o.has("top"):
		return o["top"]
	var top := objects.height_of(int(o["uid"])) if objects != null else 0.0
	if top > 0.0:
		return top
	var id := str(o["id"])
	if not _tops.has(id):
		_tops[id] = ScaleGuide.height_of(id)
	return _tops[id]


## The colour of tree `o`'s fruit: this tree's own (a kind may have several: TreeModel.picks).
func fruit_colour(o: Dictionary) -> Color:
	return _picks(o)[1]


## ..and of its leaves, each a shade of its own (a limited tree's: one of its variety's colours).
func leaf_colour(o: Dictionary, luck: RandomNumberGenerator = _rng) -> Color:
	var own := item_of(o)
	var variety := str(own.get("variety", ""))
	var hues := Varieties.leaves(variety)
	var toned: Color
	if hues.is_empty():
		toned = TreeSpec.builder().call(&"tone", Color.html(own["leaf_tone"]) if own.has("leaf_tone") else _picks(o)[0])
	else:
		toned = hues[luck.randi() % hues.size()].darkened(float(Varieties.of(variety).get("darken", 0.0)))
	return toned.lightened(luck.randf_range(-LEAF_VARY, LEAF_VARY))


## The colour of a leaf off tree `o` that hung at `at`, as the screen shows it: the tree's own there now, green, turning
## or turned (owner, 30 Dec: "the falling leaves color is not matching the tree leaf color").
func leaf_shown(o: Dictionary, at: Vector3) -> Color:
	var own := leaf_colour(o)
	var green := Color(own.r, own.g, own.b) * FallingLeaves.painted()
	green.a = 1.0
	var hue := Autumn.hue_of(item_of(o))
	return green.lerp(Autumn.fallen(hue, _rng), Autumn.turned_at(hue, at)) if hue > 0 else green


func _picks(o: Dictionary) -> Array:
	var it := item_of(o)
	var look := Instancer.variant(int(o["row"]), int(o["col"])) % Objects3D.TREE_LOOKS
	return TreeSpec.builder().call(&"picks", it, TreeSpec.shape_of(it), look)


## The limited trees' own life: the hummingbird's calls and the Cotton Candy trees' shivers.
func _limited(delta: float, trees: Array) -> void:
	bird.tick(delta)
	_bird_in -= delta if bird.away() else 0.0   # (the wait for the next call starts when the bird has left)
	if _bird_in <= 0.0 and bird.away():
		_bird_in = _rng.randf_range(BIRD_EVERY.x, BIRD_EVERY.y)
		var limited := trees.filter(func(o: Dictionary) -> bool: return Game.limited.is_limited(str(o["id"])))
		if not limited.is_empty():
			call_at(limited[_rng.randi() % limited.size()])
	_shiver_in -= delta
	if _shiver_in <= 0.0:
		_shiver_in = _rng.randf_range(SHIVER_EVERY.x, SHIVER_EVERY.y)
		var shy := trees.filter(func(o: Dictionary) -> bool:
			return str(Game.item_data(str(o["id"])).get("touch", "")) == SHAKES)
		if not shy.is_empty():
			shiver(shy[_rng.randi() % shy.size()])


## How far the farm reaches from its corner at the origin, either way along the wind (which blows across it).
func _reach() -> float:
	return Game.farm_size * BLOWS.x


## How far along the way the wind blows a place on the ground is (tiles), as the shaders have it.
static func along(at: Vector3) -> float:
	return at.x * BLOWS.x + at.z * BLOWS.z


## The gust blowing now, at its hardest, `share` (0..1) of its way over the farm (the speed tests': a frame there is
## as long as it is, so they place it themselves).
func cross(share: float) -> void:
	gust = GUST_WIND.y
	_breath = false
	front = lerpf(-_reach(), _reach() + GUST_BLOWS, share)


func _blow_on(delta: float, trees: Array) -> void:
	front += (BREATH_PACE if _breath else GUST_PACE) * delta
	if front > (_breath_to if _breath else _reach() + GUST_AFTER):
		gust = 0.0
		_breath = false
	ShaderGlobals.set_value(&"gust_front", Vector2(front, gust))
	_blown += delta
	if gust <= 0.0 or _blown < (BREATH_LEAF_EVERY if _breath else GUST_LEAF_EVERY):
		return
	_blown = 0.0
	if _breath:
		var near := _breath_trees.filter(func(o: Array) -> bool: return front > o[0] and front < o[0] + GUST_BLOWS)
		if not near.is_empty():
			glide(near[_rng.randi() % near.size()][1])
		return
	var passing := (shedding() if Autumn.turned(Game.now()) > 0.0 else trees).filter(func(o: Dictionary) -> bool:
		var behind := front - along(Vector3(float(o["col"]) + 0.5, 0, float(o["row"]) + 0.5))
		return behind > 0.0 and behind < GUST_BLOWS)
	for k in mini(passing.size(), GUST_TREES):
		shed(passing[(k * 7) % passing.size()], 0.0, GUST_PUSH * gust / GUST_WIND.y)


## Whoever goes by close to a tree brushes it: it sways away from them once and lets a leaf or two go.
func _brush(delta: float, trees: Array) -> void:
	_brush_in -= delta
	if _brush_in > 0.0 or not passers.is_valid():
		return
	_brush_in = BRUSH_EVERY
	for uid: int in _brushed.keys():
		_brushed[uid] = float(_brushed[uid]) - maxf(BRUSH_EVERY, delta)
		if _brushed[uid] <= 0.0:
			_brushed.erase(uid)
	var going: Array = passers.call()
	if going.is_empty():
		return
	for o: Dictionary in trees:
		var uid := int(o["uid"])
		if _brushed.has(uid):
			continue
		var at := Vector2(float(o["col"]) + 0.5, float(o["row"]) + 0.5)
		for who: Vector2 in going:
			if who.distance_squared_to(at) < BRUSH_REACH * BRUSH_REACH:
				_brushed[uid] = BRUSH_AGAIN
				if objects != null:
					objects.brush(uid, at - who)
				for k in _rng.randi_range(1, BRUSH_LEAVES):
					shed(o)
				break


func _set_calm(v: float) -> void:
	calm = v
	for w: Object in winds:
		w.set("wind", calm)
