class_name TapReactions
extends Node3D
## How each kind of thing answers a finger (owner, 25 Dec: "Everything reacts the same way when tapped"): a tree shakes
## and lets a few leaves go, a building's doors swing, crops and grass bend away and spring back, a vehicle shudders and
## puffs, straw flies off a bale, a bench rocks on its feet, a statue glints. Animals and water have their own
## (AnimalBehaviour.poke, Objects3D.splash), and what is gathered its harvest's show. Which decoration does what
## is data (data/taps.json, by its shape).

const FILE := "res://data/taps.json"
const TREE_LEAVES := 14
const TREE_SHAKE := 0.55       # of a harvested tree's shake
const BITS := 12                # leaves or straws that fly off a leafy or straw thing
const BIT_PUSH := 0.7
const STRAW := Color("#f7d774")
const LEAF := Color("#a6dc52")
const HIGH := Vector2(0.45, 0.85)     # how high up it they leave, of its height
const SIZE := Vector2(0.04, 0.065)   # a bit's radius (tiles)
const BRIGHT := 1.5             # a bit is this much brighter than its colour, or it is a dark speck against the lawn
const PUFFS := 4               # puffs from a vehicle's exhaust..
const PUFF_EVERY := 0.09       # ..this far apart, in seconds
const SMOKE := Color(0.3, 0.3, 0.32, 0.7)
const WAVE := 10.0              # how far a tap pushes what grows (gust.gdshaderinc tap_wave)..
const WAVE_PACE := 11.0        # ..how fast it swings back and forth..
const WAVE_DIES := 3.2         # ..and dies away

static var _by_shape := {}

var objects: Objects3D
var trees: TreeLife
var sparkle := Callable()      # (at: Vector3): a glint over a thing (WorldFx)
var _dust: DustPuffs
var _rng := RandomNumberGenerator.new()
var _wave := -1.0              # seconds since the finger touched what grows (-1: nothing swings)
var _wave_at := Vector2.ZERO
var _puffs: Array = []         # [when, where] puffs still to come


func _ready() -> void:
	_dust = DustPuffs.new()
	add_child(_dust)
	set_process(false)   # (nothing going on till something is tapped)


static func of_shape(shape: String) -> String:
	if _by_shape.is_empty():
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		for how: String in d["shapes"]:
			for s: String in d["shapes"][how]:
				_by_shape[s] = how
	return str(_by_shape.get(shape, "rock"))


## What `o` does when tapped: "tree", "home", "vehicle", "leaves", "straw", "glint", "rock" or "" (its own already).
static func kind_of(o: Dictionary) -> String:
	match Game.kind_of(o):
		"tree":
			return "tree"
		"animal", "":
			return ""
		"vehicle":
			return "vehicle"
	if Game.is_building_item(str(o.get("id", ""))):
		return "home"
	return of_shape(str(Game.item_data(str(o.get("id", ""))).get("shape", "")))


## Thing `o` was tapped at `at` (the farm's space).
func react(o: Dictionary, at: Vector3) -> void:
	var uid := int(o.get("uid", -1))
	var how := kind_of(o)
	if UiFx.calm():   # (Reduce motion: the small swell alone)
		objects.bounce(uid)
		return
	match how:
		"tree":
			objects.shake(uid, TREE_SHAKE)
			_fly(o, trees.leaf_colour(o).lerp(LEAF, 0.45), TREE_LEAVES)
		"home":
			var fill := objects.fill_of(uid)
			if fill != null:
				fill.knock()
			objects.bounce(uid)
		"vehicle":
			objects.bounce(uid, true)
			var fp := Game.footprint(str(o["id"]))
			var back := Vector3(int(o["col"]) + fp.x * 0.68, objects.height_of(uid) * 0.85, int(o["row"]) + fp.y * 0.38)
			for k in (0 if o.get(GameState.WRECK, false) else PUFFS):   # (the old broken Tractor only shudders)
				_puffs.append([k * PUFF_EVERY, back])
			set_process(true)
		"leaves", "straw":
			objects.bounce(uid, true)
			_fly(o, STRAW if how == "straw" else LEAF, BITS)
		"glint":
			objects.bounce(uid)
			if sparkle.is_valid():
				sparkle.call(_middle(o) + Vector3(0, objects.height_of(uid) * 0.6, 0))
		"rock":
			objects.bounce(uid, true)
		_:
			objects.bounce(uid)
	rustle(at)


## What grows at `at` is pushed over and swings back.
func rustle(at: Vector3) -> void:
	if UiFx.calm():
		return
	_wave = 0.0
	_wave_at = Vector2(at.x, at.z)
	set_process(true)


func _middle(o: Dictionary) -> Vector3:
	var fp := Game.footprint(str(o["id"]))
	return Vector3(int(o["col"]) + fp.x / 2.0, 0, int(o["row"]) + fp.y / 2.0)


## `n` leaves or straws fly off `o`, from the side of it that is seen: out from its face, up a little, and down.
func _fly(o: Dictionary, col: Color, n: int) -> void:
	var box := objects.box_of(int(o["uid"]))
	var out := minf(box.size.x, box.size.z) / 2.0
	var foot := _middle(o)
	for k in n:
		# (to either side, seen against the lawn)
		var a := PI / 4.0 + _rng.randf_range(0.3, 1.75) * (1.0 if k % 2 == 0 else -1.0)
		var way := Vector3(cos(a), 0, sin(a))
		var high := box.end.y * _rng.randf_range(HIGH.x, HIGH.y)
		var shade := _rng.randf_range(0.9, 1.25) * BRIGHT
		trees.leaves.drop(foot + way * out * _rng.randf_range(0.75, 0.95) + Vector3(0, high, 0),
			way * BIT_PUSH * _rng.randf_range(0.4, 1.0) + Vector3(0, BIT_PUSH, 0),
			Color(col.r * shade, col.g * shade, col.b * shade), _rng.randf_range(SIZE.x, SIZE.y), _rng.randf(),
			FallingLeaves.SLIM)


func _exit_tree() -> void:
	ShaderGlobals.set_value(&"tap_wave", Vector3.ZERO)   # (a push ends with its farm)


func _process(delta: float) -> void:
	tick(delta)


## Moves what a tap set going on by `delta` seconds (the frame's own; tests step it).
func tick(delta: float) -> void:
	if _wave >= 0.0:
		_wave += delta
		var left := WAVE * exp(-_wave * WAVE_DIES)
		if left < 0.02:
			_wave = -1.0
			left = 0.0
		ShaderGlobals.set_value(&"tap_wave", Vector3(_wave_at.x, _wave_at.y, left * sin(maxf(_wave, 0.0) * WAVE_PACE)))
	for p: Array in _puffs.duplicate():
		p[0] -= delta
		if p[0] <= 0.0:
			_puffs.erase(p)
			_dust.emit(p[1], Vector3(_rng.randf_range(-0.1, 0.1), 0.55, _rng.randf_range(-0.1, 0.1)), 0.2, 1.0, SMOKE)
	if _wave < 0.0 and _puffs.is_empty():
		set_process(false)
