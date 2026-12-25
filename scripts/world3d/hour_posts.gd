class_name HourPosts
extends Node3D
## Who stands about a home at which hour (our own touch; owner, 25 Dec: "it should vary with day time... to make it less
## heavy"): still models at their posts, each kind one batch however many stand there, so a flock costs what one bird
## does. They live by moving whole: a bird sways on its one leg, a lookout turns its head's way in quick starts and now
## and then drops out of sight, one in the water rises and sinks. They come and go softly. Nothing runs while unseen.
## Who may stand there is its home's to say (SavannaLife: only those who live there).
## A row: {"id": the model, "at": [x, y, z] in tiles, "face": degrees, "size", "hours": [from, to] (over midnight when
## from is the later), "does": "sway", "watch" or "float" (in the water: not there while it is frozen)}.

const EVERY := 1.0 / 20.0        # seconds between two moves: a sway is slow, a farm has many
const COMES := 0.7               # seconds one takes to come or go..
const APART := 0.35              # ..and between two of them
const SWAY := 0.022              # radians a bird leans either way, and how fast (radians a second)
const SWAY_RATE := 1.1
const FLOAT := 0.012             # tiles one in the water rises and sinks, and how fast
const FLOAT_RATE := 0.8
const TURN_MOST := 1.1           # radians a lookout turns from its post's way, how fast, and how long it holds
const TURN_RATE := 9.0
const HOLDS := Vector2(0.7, 2.6)
const DUCKS := 0.14              # how often a lookout ducks instead of turning; how long it is gone; how fast it goes
const GONE := Vector2(0.9, 2.2)
const DUCK_RATE := 7.0
const DUCK_DEEP := 0.42           # how far down into its rock, of its size: out of sight, whole

var whole := true                # every model was there to be drawn
var _posts: Array[Dictionary] = []
var _batches := {}               # model id -> its MultiMesh
var _rng := RandomNumberGenerator.new()
var _clock := 0.0
var _due := 0.0


static func of(rows: Array, hour: float) -> HourPosts:
	var made := HourPosts.new()
	made._rng.seed = 11
	var counts := {}
	for row: Dictionary in rows:
		var id := str(row["id"])
		made._posts.append({"row": row, "id": id, "slot": int(counts.get(id, 0)), "in": 0.0,
			"wait": 0.0, "turn": 0.0, "to": 0.0, "holds": made._rng.randf_range(HOLDS.x, HOLDS.y), "down": 0.0, "gone": 0.0,
			"phase": made._rng.randf() * TAU})
		counts[id] = int(counts.get(id, 0)) + 1
	for id: String in counts:
		made._batch(id, counts[id])
	for p in made._posts:
		p["in"] = 1.0 if on(p["row"], hour) else 0.0
	made._put()
	return made


## Whether the post `row` is held at `hour`.
static func on(row: Dictionary, hour: float) -> bool:
	var a := float(row["hours"][0])
	var b := float(row["hours"][1])
	return hour >= a and hour < b if a <= b else hour >= a or hour < b


## How many are at their posts (tests, and the picture tools).
func here() -> int:
	return _posts.filter(func(p: Dictionary) -> bool: return float(p["in"]) > 0.5).size()


func _batch(id: String, n: int) -> void:
	var model := AssetRegistry.instance(id)
	if model == null:   # (its pack is still to come)
		whole = false
		return
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):   # not-ui (a node class)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = part.mesh
		many.instance_count = n
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = many
		mi.material_override = part.material_override if part.material_override != null else part.get_active_material(0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3.ZERO, Vector3(6, 2, 6))
		add_child(mi)
		_batches[id] = many
		break
	model.free()


## Each frame while it is seen: the hour, and what each does.
func step(delta: float, hour: float, frozen := false) -> void:
	_due += delta
	if _due < EVERY:
		return
	var dt := _due
	_due = 0.0
	_clock += dt
	var late := 0
	for p in _posts:
		var want := 1.0 if on(p["row"], hour) and not (frozen and p["row"].get("does") == "float") else 0.0
		if float(p["in"]) != want:
			if float(p["wait"]) <= 0.0 and float(p["in"]) in [0.0, 1.0]:
				p["wait"] = APART * late + 0.001
			late += 1
			p["wait"] = float(p["wait"]) - dt
			if float(p["wait"]) <= 0.0:
				p["in"] = move_toward(float(p["in"]), want, dt / COMES)
		if (p["row"] as Dictionary).get("does") == "watch":
			_watch(p, dt)
	_put()


func _watch(p: Dictionary, dt: float) -> void:
	p["holds"] = float(p["holds"]) - dt
	if float(p["gone"]) > 0.0:
		p["gone"] = float(p["gone"]) - dt
	elif float(p["holds"]) <= 0.0:
		p["holds"] = _rng.randf_range(HOLDS.x, HOLDS.y)
		if _rng.randf() < DUCKS:
			p["gone"] = _rng.randf_range(GONE.x, GONE.y)
		else:
			p["to"] = _rng.randf_range(-TURN_MOST, TURN_MOST)
	p["turn"] = lerpf(float(p["turn"]), float(p["to"]), 1.0 - exp(-TURN_RATE * dt))
	p["down"] = move_toward(float(p["down"]), 1.0 if float(p["gone"]) > 0.0 else 0.0, DUCK_RATE * dt)


func _put() -> void:
	for p in _posts:
		if not _batches.has(p["id"]):
			continue
		var row: Dictionary = p["row"]
		var at := Vector3(row["at"][0], row["at"][1], row["at"][2])
		var size := float(row["size"])
		var yaw := deg_to_rad(float(row["face"])) + float(p["turn"])
		var grown := smoothstep(0.0, 1.0, float(p["in"]))
		at.y -= DUCK_DEEP * size * float(p["down"])
		var lean := 0.0
		match str(row.get("does", "")):
			"sway":
				lean = SWAY * sin(_clock * SWAY_RATE + float(p["phase"]))
			"float":
				at.y += FLOAT * sin(_clock * FLOAT_RATE + float(p["phase"]))
		var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean)
		var shown := size * (0.0001 if float(p["down"]) >= 1.0 else maxf(grown, 0.0001))
		(_batches[p["id"]] as MultiMesh).set_instance_transform(int(p["slot"]),
			Transform3D(basis.scaled_local(Vector3.ONE * shown), at))
