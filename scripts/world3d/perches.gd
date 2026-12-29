class_name Perches
extends Node3D
## Birds that come down to sit on things (owner, 3 Dec; data/farm_life.json `perches`): a fence, a hedge, a
## scarecrow, a statue, an arch, a hay bale. A few at a time; each flies in, sits a while and flies off, at once
## when the farmer comes close, at dusk, or when rain or snow starts. All for show. A new thing to sit on is its
## shape in the data: its top is measured from its own model.

const FLY_FROM := 5.0         # tiles away a bird comes from and goes to..
const FLY_HIGH := 3.5         # ..and how high
const FLY_IN := 1.5           # seconds to come down
const FLY_OFF := 1.3          # seconds to be gone
const FLAP := 0.11            # seconds a wingbeat's half takes
const DARK_MOST := 0.5        # no bird sits when it is darker than this
const COATS: Array[Color] = [Color("#7a5a3c"), Color("#4d5b78"), Color("#b5523a"), Color("#3f3f44")]
const BEAK := Color("#e8a23a")
const SIZE := 0.11            # a bird's body, in tiles (big enough to read as a bird from the farm's view)
const WILD_LONG := 0.3        # a wild bird (WildBird), beak to tail in tiles (owner, 17 Dec: smaller than before)
const BREAST := Color("#f2e3c4")
const EYE := Color("#1c1a1a")
const WING_DARK := 0.28       # its wings and tail, this much darker than its coat
const TAIL_UP := 0.5          # its tail cocked up (radians)
const FOLDED := 1.35          # a sitting bird's wings turned down along its sides (radians)..
const FOLDED_SPAN := 0.55     # ..and drawn in

var farm: Farm3D              # (for where the farmer stands)

var _birds: Array = []        # each {node, uid, until}
var _tops := {}               # item id -> how high its model stands
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	var clock := Timer.new()
	clock.wait_time = 1.0
	clock.autostart = true
	clock.timeout.connect(_tick)
	add_child(clock)


## Whether a bird may sit on the placed thing `o`.
static func is_perch(o: Dictionary) -> bool:
	var rules: Dictionary = SmallLife.data()["perches"]
	var shape := str(Game.item_data(str(o.get("id", ""))).get("shape", ""))
	return shape in rules.get("shapes", []) or (rules.get("heights", {}) as Dictionary).has(shape)


## How high the top of an item's model stands, in tiles: a run's from the data, anything else's measured once
## from its own model as the farm draws it.
func top_of(id: String) -> float:
	if not _tops.has(id):
		var heights: Dictionary = SmallLife.data()["perches"].get("heights", {})
		var shape := str(Game.item_data(id).get("shape", ""))
		var top := float(heights.get(shape, 0.0))
		if not heights.has(shape):
			var built := Objects3D._decor_built(id, 0, "")
			for mesh: MeshInstance3D in built.find_children("*", "MeshInstance3D", true, false):   # not-ui (a class)
				top = maxf(top, (ModelKit.relative(built, mesh) * mesh.get_aabb()).end.y * built.scale.y)
			built.free()
		_tops[id] = top
	return _tops[id]


func _tick() -> void:
	var rules: Dictionary = SmallLife.data()["perches"]
	var w := Game.weather()
	var away := float(ShaderGlobals.value(&"dark")) > DARK_MOST or float(w.get("rain", 0.0)) > 0.05 \
		or float(w.get("snow", 0.0)) > 0.05 or LoadingCover.covering > 0
	var farmer := farm.farmer.position if farm != null and farm.farmer != null else Vector3.INF
	for bird: Dictionary in _birds.duplicate():
		var node: Node3D = bird["node"]
		var near := Vector2(node.position.x - farmer.x, node.position.z - farmer.z).length() < float(rules["shy"])
		if away or near or Game.now() > int(bird["until"]) or Game.object_by_uid(int(bird["uid"])).is_empty():
			_birds.erase(bird)
			_fly_off(node)
	if not away and _sung_out():
		Feedback.moment("bird_sings")   # not-ui (a moment's name)
	if away or _birds.size() >= int(rules["birds"]) or _rng.randf() > 1.0 / float(rules["every"]):
		return
	var taken: Array = _birds.map(func(b: Dictionary) -> int: return int(b["uid"]))
	var free: Array = Game.objects.filter(func(o: Dictionary) -> bool: return is_perch(o) and not int(o["uid"]) in taken)
	if free.is_empty():
		return
	var o: Dictionary = free[_rng.randi() % free.size()]
	var mid := SmallLife.middle(o)
	var at := Vector3(mid.x, top_of(str(o["id"])), mid.y)
	if Vector2(at.x - farmer.x, at.z - farmer.z).length() < float(rules["shy"]):
		return
	var stay: Array = rules["stay"]
	var until := Game.now() + _rng.randi_range(int(stay[0]), int(stay[1]))
	_birds.append({"node": _fly_in(at), "uid": int(o["uid"]), "until": until})


## Whether one of the birds sitting sings now: one in view does, about once each `sing_every` seconds.
func _sung_out() -> bool:
	if _birds.is_empty() or _rng.randf() > 1.0 / float(SmallLife.data()["perches"]["sing_every"]):
		return false
	var cam := get_viewport().get_camera_3d()
	var node: Variant = _birds[_rng.randi() % _birds.size()]["node"]
	return cam != null and is_instance_valid(node) and cam.is_position_in_frustum((node as Node3D).global_position)


## A wild bird (WildBird) facing +X: its folded look ("rest") and its wings-up look ("up"), swapped as it beats.
## Without the birds' files, the small bird drawn here.
func _bird() -> Node3D:
	var kind := WildBird.any_kind(_rng)
	var rest := WildBird.make(kind, WILD_LONG)
	var up := WildBird.make(kind, WILD_LONG, true)
	if rest == null or up == null:
		return _drawn_bird()
	var bird := Node3D.new()
	rest.name = "rest"   # not-ui (a node's name)
	up.name = "up"   # not-ui (a node's name)
	up.visible = false
	bird.add_child(rest)
	bird.add_child(up)
	return bird


## A small bird: a round body and head, a beak, a tail, and two wings that beat while it flies. It faces +X.
func _drawn_bird() -> Node3D:
	var bird := Node3D.new()
	var colour := COATS[_rng.randi() % COATS.size()]
	var coat := ModelKit.paint(colour)
	var dark := ModelKit.paint(colour.darkened(WING_DARK))
	var beak := ModelKit.paint(BEAK)
	# (a round body tipped up at the breast, a pale breast, a head with two eyes and a beak, a tail cocked up,
	# two legs: a songbird's outline at a glance, a tester could not tell the first one was a bird, 8 Dec)
	ModelKit.ball(bird, Vector3(0, SIZE * 1.25, 0), SIZE, coat, Vector3(1.25, 1.0, 1.0))
	ModelKit.ball(bird, Vector3(SIZE * 0.42, SIZE * 1.05, 0), SIZE * 0.78, ModelKit.paint(BREAST),
		Vector3(1.0, 1.0, 0.9))
	ModelKit.ball(bird, Vector3(SIZE * 0.95, SIZE * 2.25, 0), SIZE * 0.66, coat)
	ModelKit.box(bird, Vector3(SIZE * 1.5, SIZE * 2.08, -SIZE * 0.13), Vector3(SIZE * 2.0, SIZE * 2.3, SIZE * 0.13),
		beak)
	var eye := ModelKit.paint(EYE)
	for side: float in [-1.0, 1.0]:
		ModelKit.ball(bird, Vector3(SIZE * 1.25, SIZE * 2.42, side * SIZE * 0.48), SIZE * 0.13, eye)
		ModelKit.box(bird, Vector3(SIZE * 0.1, 0, side * SIZE * 0.3 - SIZE * 0.05), Vector3(SIZE * 0.2, SIZE * 0.5,
			side * SIZE * 0.3 + SIZE * 0.05), beak)
	var tail := Node3D.new()
	tail.position = Vector3(-SIZE * 1.0, SIZE * 1.3, 0)
	tail.rotation.z = -TAIL_UP
	ModelKit.box(tail, Vector3(-SIZE * 1.5, -SIZE * 0.1, -SIZE * 0.32), Vector3(0, SIZE * 0.1, SIZE * 0.32), dark)
	bird.add_child(tail)
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "wing%d" % int(side + 1.0)   # not-ui (a node's name)
		wing.position = Vector3(-SIZE * 0.1, SIZE * 1.75, side * SIZE * 0.72)
		ModelKit.box(wing, Vector3(-SIZE * 0.9, -SIZE * 0.08, 0), Vector3(SIZE * 0.8, SIZE * 0.08, side * SIZE * 1.9),
			dark)
		bird.add_child(wing)
	return bird


## Folds a sitting bird's wings down along its sides.
func _fold(bird: Node3D) -> void:
	if bird.has_node("rest"):
		_beat(bird, false)
		return
	for side: float in [-1.0, 1.0]:
		var wing := bird.get_node_or_null("wing%d" % int(side + 1.0)) as Node3D   # not-ui (a node's name)
		if wing != null:
			wing.rotation.x = side * FOLDED
			wing.scale = Vector3(1.0, 1.0, FOLDED_SPAN)


## Sets a bird's wings beating (they stop when the returned tween is killed).
func _flap(bird: Node3D) -> Tween:
	var beat := bird.create_tween().set_loops()
	if bird.has_node("rest"):   # (a wild bird: its two looks in turn)
		beat.tween_callback(_beat.bind(bird, true)).set_delay(FLAP)
		beat.tween_callback(_beat.bind(bird, false)).set_delay(FLAP)
		return beat
	for up: float in [0.9, -0.5]:
		beat.tween_method(func(a: float) -> void:
			for side: float in [-1.0, 1.0]:
				var wing := bird.get_node_or_null("wing%d" % int(side + 1.0)) as Node3D   # not-ui (a node's name)
				if wing != null:
					wing.rotation.x = -side * a, -up, up, FLAP)
	return beat


## A wild bird's wings up (`up`) or folded.
func _beat(bird: Node3D, up: bool) -> void:
	if not is_instance_valid(bird):
		return
	(bird.get_node("rest") as Node3D).visible = not up
	(bird.get_node("up") as Node3D).visible = up


func _from(at: Vector3) -> Vector3:
	var turn := _rng.randf_range(0.0, TAU)
	return at + Vector3(cos(turn) * FLY_FROM, FLY_HIGH, sin(turn) * FLY_FROM)


func _fly_in(at: Vector3) -> Node3D:
	var bird := _bird()
	var from := _from(at)
	bird.position = from
	bird.rotation.y = atan2(-(at.z - from.z), at.x - from.x)
	add_child(bird)
	var beat := _flap(bird)
	var come := bird.create_tween()
	come.tween_property(bird, "position", at, FLY_IN).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	come.tween_callback(beat.kill)
	come.tween_callback(_fold.bind(bird))
	return bird


func _fly_off(bird: Node3D) -> void:
	var to := _from(bird.position)
	bird.rotation.y = atan2(-(to.z - bird.position.z), to.x - bird.position.x)
	for wing in bird.get_children():
		if str(wing.name).begins_with("wing"):   # not-ui (a node's name)
			(wing as Node3D).scale = Vector3.ONE
	_flap(bird)
	var go := bird.create_tween()
	go.tween_property(bird, "position", to, FLY_OFF).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	go.tween_callback(bird.queue_free)
