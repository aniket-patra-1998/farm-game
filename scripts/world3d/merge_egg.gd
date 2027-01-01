class_name MergeEgg
extends Node3D
## The golden egg a merged home warms in (MergeSystem): on a straw nest in the middle of the ground it has taken (bare
## earth, as under any building). Warm enough, it rocks now and then until it is tapped; the show
## of its hatching (HatchShow) cracks it. Its meshes are made once and kept (`release_statics`).

const TALL := 1.25           # the egg, in tiles..
const WIDE := 0.47           # ..and half its widest
const POINTED := 0.2         # how much narrower its top is
const SIDES := 28
const RINGS := 12
const STEP := 0.01           # how near two spots are that tell its slope
const EDGE := 0.54           # where it breaks, of its height..
const TEETH := 0.05          # ..and how deep the break's teeth go
const SEAM := 0.024          # half the height of the light along the break..
const SEAM_OUT := 1.03       # ..just outside the shell
const LIFTS := 0.55          # its cap flies this high as it opens..
const TIPS := 0.5            # ..and tips this far
const SITS := 0.05           # its foot over the ground, in the straw
const STRAWS := 84           # the nest..
const STRAW_THICK := 0.014
const NEST_WIDE := 0.62
const NEST_TALL := 0.26
const STRAW := Color("#e2bf62")
const SHELL := Color("#ffb22c")
const SEAM_LIGHT := Color(1.0, 0.98, 0.82)
const ROCK_EVERY := 4.0      # seconds between its rocks, when it can hatch
const ROCK_TIME := 0.9
const ROCKS := 0.13          # how far it leans, in radians
const ROCK_TURNS := 2.5
const LIES := 0.35           # the gift of the day leans in the grass
const LEAN_AXIS := Vector3(-0.7071, 0, -0.7071)   # it leans across the farm's view

static var _nest: Mesh
static var _shells: Array[Mesh] = []   # [cup, cap, seam]

var uid := -1
var _egg: Node3D
var _cap: Node3D
var _seam: StandardMaterial3D
var _wait := 0.0
var _rocking := -1.0         # seconds into a rock (-1: still)


## The egg of `o` on its ground, its corner at 0,0 as a building's model has it.
static func create(o: Dictionary) -> MergeEgg:
	var egg := MergeEgg.new()
	egg.uid = int(o["uid"])
	egg._make(Game.footprint(str(o["id"])))
	AssetRegistry.file_ready(str(o["id"]))   # (what hatches is read by then: the show never waits on the file)
	return egg


func _make(fp: Vector2i) -> void:
	var middle := Node3D.new()
	middle.position = Vector3(fp.x / 2.0, 0, fp.y / 2.0)
	add_child(middle)
	if _nest == null:
		_nest = _straw()
	if _shells.is_empty():
		_shells = [_half(true), _half(false), _break()]
	_part(middle, _nest, ModelKit.paint(STRAW))
	_egg = Node3D.new()
	_egg.position.y = SITS
	middle.add_child(_egg)
	var gold := ModelKit.gold(SHELL, true)   # (the goose's own gold: no gleam sweeps over it)
	_part(_egg, _shells[0], gold)
	_cap = _part(_egg, _shells[1], gold)
	_seam = StandardMaterial3D.new()
	_seam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_seam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_seam.cull_mode = BaseMaterial3D.CULL_DISABLED
	_seam.albedo_color = Color(SEAM_LIGHT, 0.0)
	var light := _part(_egg, _shells[2], _seam)
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A whole golden egg `tall` high, lying where it was laid: a merged home's gift of the day.
static func laid(tall: float) -> Node3D:
	if _shells.is_empty():
		_shells = [_half(true), _half(false), _break()]
	var egg := Node3D.new()
	for k in 2:
		_part(egg, _shells[k], ModelKit.gold(SHELL, true))
	egg.transform = Transform3D(Basis(LEAN_AXIS, LIES) * Basis.from_scale(Vector3.ONE * tall / TALL), Vector3.ZERO)
	return egg


static func _part(at: Node3D, mesh: Mesh, look: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = look
	at.add_child(mi)
	return mi


func _process(delta: float) -> void:
	if _rocking >= 0.0:
		_rocking += delta
		var u := _rocking / ROCK_TIME
		if u >= 1.0:
			_rocking = -1.0
		lean(ROCKS * sin(u * TAU * ROCK_TURNS) * (1.0 - u) if u < 1.0 else 0.0)
		return
	_wait += delta
	if _wait < ROCK_EVERY:
		return
	_wait = 0.0
	var o := Game.object_by_uid(uid)
	if not o.is_empty() and Game.merges.can_hatch(o) and not UiFx.calm():
		_rocking = 0.0
		Feedback.moment("egg_rocks")


## Leans the egg `angle` radians from upright, on its foot.
func lean(angle: float) -> void:
	_egg.basis = Basis(LEAN_AXIS, angle)


## The light in its crack (0..1), and how far it is open (0..1: its cap flies off).
func open(light: float, opened: float) -> void:
	set_process(false)   # (it is hatching: no more rocking of its own)
	_seam.albedo_color.a = light
	_cap.position.y = LIFTS * opened
	_cap.rotation.z = TIPS * opened


# ---------------------------------------------------------------- its meshes


## How far the shell stands from its axis at share `v` of its height.
static func _round(v: float) -> float:
	var w := 2.0 * v - 1.0
	return WIDE * sqrt(maxf(1.0 - w * w, 0.0)) * (1.0 - POINTED * w)


static func _spot(i: int, v: float) -> Vector3:
	return Vector3(cos(TAU * i / SIDES) * _round(v), v * TALL, sin(TAU * i / SIDES) * _round(v))


## Which way the shell faces there: worked out from its curve, so no edge of a face shows on it.
static func _out(i: int, v: float) -> Vector3:
	var low := clampf(v - STEP, 0.0, 1.0)
	var high := clampf(v + STEP, 0.0, 1.0)
	var rise := (high - low) * TALL
	var falls := _round(low) - _round(high)
	return Vector3(cos(TAU * i / SIDES) * rise, falls, sin(TAU * i / SIDES) * rise).normalized()


## Where the break is on side `i`: up and down by turns.
static func _edge(i: int) -> float:
	return EDGE + (TEETH if (i % SIDES) % 2 == 0 else -TEETH)


## Its cup (`low`) or its cap, up to the break.
static func _half(low: bool) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SIDES:
		for j in RINGS:
			var q: Array[Vector2] = []   # (the side, and how high up)
			for c: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var up := float(c.y) / RINGS
				q.append(Vector2(c.x, lerpf(0.0, _edge(c.x), up) if low else lerpf(_edge(c.x), 1.0, up)))
			for v: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(_out(int(q[v].x), q[v].y))
				st.add_vertex(_spot(int(q[v].x), q[v].y))
	st.index()
	return st.commit()


## The line of light along the break.
static func _break() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector3(0, SEAM, 0)
	for i in SIDES:
		var a := _spot(i, _edge(i)) * Vector3(SEAM_OUT, 1, SEAM_OUT)
		var b := _spot(i + 1, _edge(i + 1)) * Vector3(SEAM_OUT, 1, SEAM_OUT)
		for v: Vector3 in [a - up, b - up, b + up, a - up, b + up, a + up]:
			st.add_vertex(v)
	return st.commit()


## The nest: straws laid round in a ring, higher at its rim than within.
static func _straw() -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = STRAWS
	var root := Node3D.new()
	for k in STRAWS:
		var a := rng.randf() * TAU
		var out := rng.randf()
		var r := NEST_WIDE * lerpf(0.62, 1.0, out)
		var high := NEST_TALL * sin(PI * lerpf(0.25, 0.85, out)) * rng.randf_range(0.35, 1.0)
		var at := Vector3(cos(a) * r, high, sin(a) * r)
		var along := Vector3(-sin(a), rng.randf_range(-0.28, 0.28), cos(a)).rotated(Vector3.UP, rng.randf_range(-0.45, 0.45))
		var long := rng.randf_range(0.32, 0.54)
		var straw := ModelKit.cylinder(root, Vector3.ZERO, STRAW_THICK, long, ModelKit.paint(STRAW), -1.0, 4)
		straw.transform = Transform3D(Basis(Quaternion(Vector3.UP, along.normalized())), at)
	ModelKit.cylinder(root, Vector3.ZERO, NEST_WIDE * 0.86, NEST_TALL * 0.55, ModelKit.paint(STRAW), NEST_WIDE * 0.7, 18)
	var baked := ModelKit.bake(root)
	var mesh: Mesh = (baked.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh   # not-ui
	baked.free()
	return mesh


static func release_statics() -> void:
	_nest = null
	_shells = []
