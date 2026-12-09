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
const LONG := 0.3             # a bird, beak to tail, in tiles (big enough to read as a bird from the farm's view)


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
				top = maxf(top, (DecorModel._relative(built, mesh) * mesh.get_aabb()).end.y * built.scale.y)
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
		var node: WildBird = bird["node"]
		var near := Vector2(node.position.x - farmer.x, node.position.z - farmer.z).length() < float(rules["shy"])
		if away or near or Game.now() > int(bird["until"]) or Game.object_by_uid(int(bird["uid"])).is_empty():
			_birds.erase(bird)
			_fly_off(node)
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


## A bird come to sit: one of the farm's songbirds (WildBird), facing +X.
func _bird() -> WildBird:
	return WildBird.any(_rng, LONG)


## Sets a bird's wings beating (they stop when the returned tween is killed).
func _flap(bird: WildBird) -> Tween:
	var beat := bird.create_tween().set_loops()
	beat.tween_method(bird.open, 0.0, 1.0, FLAP)
	beat.tween_method(bird.open, 1.0, 0.0, FLAP)
	return beat


func _from(at: Vector3) -> Vector3:
	var turn := _rng.randf_range(0.0, TAU)
	return at + Vector3(cos(turn) * FLY_FROM, FLY_HIGH, sin(turn) * FLY_FROM)


func _fly_in(at: Vector3) -> WildBird:
	var bird := _bird()
	var from := _from(at)
	bird.position = from
	bird.rotation.y = atan2(-(at.z - from.z), at.x - from.x)
	add_child(bird)
	var beat := _flap(bird)
	var come := bird.create_tween()
	come.tween_property(bird, "position", at, FLY_IN).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	come.tween_callback(beat.kill)
	come.tween_callback(bird.open.bind(0.0))
	return bird


func _fly_off(bird: WildBird) -> void:
	var to := _from(bird.position)
	bird.rotation.y = atan2(-(to.z - bird.position.z), to.x - bird.position.x)
	_flap(bird)
	var go := bird.create_tween()
	go.tween_property(bird, "position", to, FLY_OFF).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	go.tween_callback(bird.queue_free)
