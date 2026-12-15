class_name VehicleModel
extends RefCounted
## FarmVille's four vehicles in 3D, facing down the farm toward the camera's right (+x), each its own machine
## drawn from its side silhouette (the owner's pick, 12 Dec: designed from the ground up, not stacked blocks;
## ModelKit.extrude, lathe): the Tractor (big back wheels under curved guards, a long bonnet to a rounded nose,
## a glass cab, a plough), the Harvester (low and long, a pickup drum in front, the cab forward, a spout arched
## over it), the Seeder (a small open tractor under a sun canopy towing a drill with a big seed box) and the
## Combine (a tall body, the cab high in front, a wide header with a turning reel). Paint is matte (a gloss
## shone white in the sun). Drawn in "sheet units" (the farmer about 0.6 tall), so a vehicle stands as big as
## it is on the farm, well over its tile (owner, 12 Dec: "way bigger"). The node's origin is its tile's back
## corner. The Combine still being built is a bare chassis on blocks.

const RUST := Color("#7a4a2a")      # what a vehicle's paint turns towards as it rusts
const RUST_STEP := 0.17             # ..and how far at each level of rust
const TYRE := Color("#2c2c30")
const RIM := Color("#d4ad52")       # yellow wheels, a tractor's own
const MUD := Color("#5b4731")       # the caked dirt on a tread
const METAL := Color("#8f979c")     # (a mid grey: a light one goes white in the sun)
const SEAT := Color("#3a3a3a")
const GRAIN := Color("#d9a93a")     # grain in a tank or hopper
const STRIPE := Color("#cfbf98")    # the pale band on a livery, a canopy (cream: never paper white)
const FRAME := Color("#34343a")     # the frame, cab posts and hitch
const GRILLE := Color("#26262a")
const LAMP := Color("#f2d48a")
const EXHAUST_PIPE := Color("#6a6a6e")
const BEACON := Color("#f39a1e")    # the amber light on a cab roof
const TAIL := Color("#c8322a")      # the red lamps at the back
const HOSE := Color("#2f2f33")
const STEEL := Color("#6c7479")     # a blade, a disc: worn steel
const ACCENT_BAT := Color("#e0b23a")   # the Combine reel's bats
const CAB_GLASS := Color("#3e5664")    # a cab's glass: dark, so a cab reads open and not a white box
const ROOF_DARK := 0.18             # a cab roof is its paint this much darker
const SCALE := 3.4                  # how big a vehicle stands on the farm, of a model drawn in model units..
const UNIT := 0.21                  # ..and model units to a sheet unit (owner, 12 Dec: the first full size was too big)
const DRIVER := 3.6                 # the little farmer at the wheel, drawn in model units, to sheet units
# Meta on the pivot of a wheel (its radius in sheet units) or of a reel (its radius, negative).
const SPIN := &"vehicle_spin"
# Meta on the pivot of an implement: the angle (radians about the across axis) it is lifted by when not working.
const LIFT := &"vehicle_lift"
const LIFTED := 0.5
const EXHAUST := {"tractor": Vector3(0.65, 1.47, -0.16), "seeder": Vector3(0.55, 1.18, -0.14),
	"harvester": Vector3(-0.3, 1.56, 0.28), "combine": Vector3(-0.8, 2.36, 0.3)}   # where the smoke leaves
const WIDTH := {"tractor": 1.18, "seeder": 1.5, "harvester": 1.2, "combine": 2.45}  # across, in sheet units

static var _rig := false  # while a rig is being built, wheels and reels are pivots that can turn


## How big the whole model stands on the farm (sheet units to tiles).
static func scale_of(it: Dictionary) -> float:
	return SCALE * UNIT * ScaleGuide.vehicle_size(str(it.get("id", "")))   # (the scale bible's height: test 825)


## The middle of vehicle `it`'s footprint (two tiles long, one across: the scale bible), where its model stands.
static func middle_of(it: Dictionary) -> Vector3:
	return Vector3(float(it.get("w", 1)) / 2.0, 0, float(it.get("h", 1)) / 2.0)


## How wide the vehicle stands across its direction of travel, in tiles.
static func width_of(it: Dictionary) -> float:
	return float(WIDTH.get(str(it.get("id", "")), 1.2)) * scale_of(it)


## The model of vehicle `it`. A `rig` keeps each wheel and reel as a pivot of its own (VehicleRun turns them);
## otherwise everything is merged into a few draws.
static func build(it: Dictionary, chassis := false, rig := false, rust := 0) -> Node3D:
	_rig = rig and not chassis
	var root := Node3D.new()
	var body := Node3D.new()
	body.position = middle_of(it)
	body.scale = Vector3.ONE * scale_of(it)
	root.add_child(body)
	# Rust spreads through the paint it has (docs/RUST.md): browner and duller at each level.
	var col := Color.html(str(it.get("color", "#c0392b"))).lerp(RUST, minf(1.0, RUST_STEP * rust))
	if chassis:
		var old := Node3D.new()   # (the chassis is drawn in model units)
		old.scale = Vector3.ONE / UNIT
		body.add_child(old)
		_chassis(old, col)
		return ModelKit.bake(root)
	match str(it.get("id", "")):
		"harvester":
			_harvester(body, col)
		"seeder":
			_seeder(body, col)
		"combine":
			_combine(body, col)
		_:
			_tractor(body, col)
	# Its middle over its tiles' middle (built off its centre, a long one overhung an end of its tiles).
	var reach := SpaceFit.reach(root)
	var mid := middle_of(it)
	body.position += Vector3(mid.x - reach.get_center().x, 0, mid.z - reach.get_center().y)
	return ModelKit.bake(root)


static func _paint(col: Color) -> Material:
	return ModelKit.vehicle_paint(col)


## A cab's roof: the vehicle's own paint a shade darker.
static func _roof(col: Color) -> Material:
	return _paint(col.darkened(ROOF_DARK))


## A wheel standing on the ground at `at` (its centre's x and z), its axle across (along z): a tyre with
## bulging sides and chevron lugs cut round it, a yellow rim and a dark hub. Its parts hang on a pivot at its
## centre, which a rig keeps whole so it can turn.
static func _wheel(parent: Node3D, at: Vector3, r: float, w: float) -> void:
	var hub := Node3D.new()
	hub.position = Vector3(at.x, r, at.z)
	parent.add_child(hub)
	var h := w / 2.0
	var tyre := ModelKit.lathe(hub, [Vector2(r * 0.58, -h), Vector2(r * 0.84, -h), Vector2(r * 0.95, -h * 0.75),
		Vector2(r, -h * 0.3), Vector2(r, h * 0.3), Vector2(r * 0.95, h * 0.75), Vector2(r * 0.84, h),
		Vector2(r * 0.58, h)], _paint(TYRE), 20)
	tyre.rotation.x = PI / 2.0
	var rim := ModelKit.lathe(hub, [Vector2(r * 0.6, -h * 0.8), Vector2(r * 0.56, -h * 0.55), Vector2(r * 0.3, -h * 0.5),
		Vector2(r * 0.3, h * 0.5), Vector2(r * 0.56, h * 0.55), Vector2(r * 0.6, h * 0.8)], _paint(RIM), 16)
	rim.rotation.x = PI / 2.0
	var cap := ModelKit.lathe(hub, [Vector2(r * 0.24, -h * 0.62), Vector2(r * 0.18, -h * 0.72), Vector2(0.0, -h * 0.74),
		Vector2(0.0, h * 0.74), Vector2(r * 0.18, h * 0.72), Vector2(r * 0.24, h * 0.62)], _paint(GRILLE), 10)
	cap.rotation.x = PI / 2.0
	# Chevron lugs: two blocks to a lug, slanted toward the middle, so the tread reads as a tractor's.
	var lugs := 18 if r > 0.4 else 12
	var lug_mat := _paint(TYRE.lerp(MUD, 0.35))
	for k in lugs:
		var a := TAU * k / float(lugs)
		for side: float in [-1.0, 1.0]:
			var lug := ModelKit.soft_box(hub, Vector3(-r * 0.03, -r * 0.06, -h * 0.4), Vector3(r * 0.03, r * 0.06, h * 0.4),
				lug_mat, r * 0.02)
			lug.position = Vector3(cos(a) * r * 0.99, sin(a) * r * 0.99, side * h * 0.42)
			lug.rotation = Vector3(0.0, side * 0.45, a)
	_pivot(hub, r)


## In a rig, a pivot is left whole (not merged) and marked with its radius, so it can turn.
static func _pivot(node: Node3D, radius: float) -> void:
	if _rig:
		node.set_meta(ModelKit.KEEP, true)
		node.set_meta(SPIN, radius)


## A part's own node standing at `at` (an extrusion is drawn round z = 0: this puts it to one side).
static func _at(parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	return n


## A cab: four posts, dark glass, and a domed roof in the vehicle's paint, `lo`..`hi` its glass box.
static func _cab(b: Node3D, lo: Vector3, hi: Vector3, col: Color, beacon := true) -> void:
	ModelKit.soft_box(b, lo + Vector3(0.02, 0.0, 0.02), hi - Vector3(0.02, 0.0, 0.02), _paint(CAB_GLASS), 0.02)
	for x: float in [lo.x, hi.x]:
		for z: float in [lo.z, hi.z]:
			ModelKit.soft_box(b, Vector3(x - 0.03, lo.y, z - 0.03), Vector3(x + 0.03, hi.y + 0.03, z + 0.03),
				_paint(FRAME), 0.012)
	var span := hi.x - lo.x
	var roof: Array = [Vector2(lo.x - 0.1, hi.y + 0.02)]
	roof.append_array(ModelKit.curve(Vector2(lo.x - 0.1, hi.y + 0.02), Vector2(lo.x + span * 0.15, hi.y + 0.16),
		Vector2(hi.x - span * 0.15, hi.y + 0.16), Vector2(hi.x + 0.12, hi.y + 0.02), 10))
	roof.append(Vector2(hi.x + 0.12, hi.y - 0.02))
	roof.append(Vector2(lo.x - 0.1, hi.y - 0.02))
	ModelKit.extrude(_at(b, Vector3(0, 0, (lo.z + hi.z) / 2.0)), roof, (hi.z - lo.z) / 2.0 + 0.08, _roof(col), 0.04)
	if beacon:
		ModelKit.lathe(b, [Vector2(0.06, 0.0), Vector2(0.06, 0.06), Vector2(0.04, 0.1), Vector2(0.0, 0.11)],
			_paint(BEACON), 10).position = Vector3(lo.x + span * 0.3, hi.y + 0.13, hi.z - 0.1)
	# The glass in frames: a rail round it at elbow height and a pillar down each side's middle, so a cab reads as
	# glazed panes, not a dark box; a door handle; work lamps along the roof's front edge; a mirror on each side.
	var frame := _paint(FRAME)
	var rail := lo.y + (hi.y - lo.y) * 0.38
	for z: float in [lo.z, hi.z]:
		ModelKit.soft_box(b, Vector3(lo.x, rail - 0.018, z - 0.022), Vector3(hi.x, rail + 0.018, z + 0.022), frame, 0.008)
		ModelKit.soft_box(b, Vector3((lo.x + hi.x) / 2.0 - 0.018, lo.y, z - 0.022),
			Vector3((lo.x + hi.x) / 2.0 + 0.018, hi.y, z + 0.022), frame, 0.008)
		var side := signf(z - (lo.z + hi.z) / 2.0)
		ModelKit.soft_box(b, Vector3(hi.x - 0.14, rail - 0.07, z + side * 0.02), Vector3(hi.x - 0.08, rail - 0.04,
			z + side * 0.045), _paint(METAL), 0.008)
		var arm := Vector3(hi.x + 0.02, hi.y - 0.18, z + side * 0.12)
		ModelKit.soft_box(b, Vector3(hi.x, hi.y - 0.17, z), Vector3(hi.x + 0.03, hi.y - 0.15, z + side * 0.12), frame, 0.006)
		ModelKit.soft_box(b, arm - Vector3(0.015, 0.07, 0.04), arm + Vector3(0.015, 0.07, 0.04), frame, 0.012)
	for x: float in [lo.x, hi.x]:
		ModelKit.soft_box(b, Vector3(x - 0.022, rail - 0.018, lo.z), Vector3(x + 0.022, rail + 0.018, hi.z), frame, 0.008)
	for z: float in [lo.z + 0.12, hi.z - 0.12]:
		_lamp(b, Vector3(hi.x + 0.1, hi.y + 0.06, z), 0.03)
	_driver(b, Vector3((lo.x + hi.x) / 2.0 - 0.05, lo.y + 0.02, (lo.z + hi.z) / 2.0))


## Red lamps at the back, one each side, `half` apart from the middle, at height `y`, facing back (-x) from `x`.
static func _tail_lights(b: Node3D, x: float, y: float, half: float) -> void:
	for z: float in [-half, half]:
		ModelKit.soft_box(b, Vector3(x - 0.02, y - 0.05, z - 0.06), Vector3(x + 0.03, y + 0.05, z + 0.06), _paint(GRILLE),
			0.012)
		ModelKit.soft_box(b, Vector3(x - 0.035, y - 0.035, z - 0.045), Vector3(x, y + 0.035, z + 0.045), _paint(TAIL), 0.01)


## Cooling slots along a panel at `z` (a side), from x `x0` to `x1`, `y0`..`y1` tall.
static func _louvres(b: Node3D, x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	var count := maxi(2, int((x1 - x0) / 0.08))
	for k in count:
		var x := lerpf(x0, x1, (k + 0.5) / count)
		ModelKit.soft_box(b, Vector3(x - 0.018, y0, z - 0.012), Vector3(x + 0.018, y1, z + 0.012), _paint(GRILLE), 0.008)


## A darker band along the foot of a body's side at `z`: two tones, so it has weight at the bottom.
static func _skirt(b: Node3D, x0: float, x1: float, y0: float, y1: float, z: float, col: Color) -> void:
	ModelKit.soft_box(b, Vector3(x0, y0, z - 0.012), Vector3(x1, y1, z + 0.012), _paint(col.darkened(0.3)), 0.01)


## The maker's badge on a nose: a cream oval.
static func _badge(b: Node3D, at: Vector3) -> void:
	ModelKit.ball(b, at, 0.045, _paint(STRIPE), Vector3(0.35, 0.7, 1.0))


## A curved guard over a wheel at x `cx` (radius `r`), `half` wide, at `z`.
static func _guard(b: Node3D, cx: float, r: float, z: float, half: float, col: Color) -> void:
	var c := Vector2(cx, r)
	var band: Array = ModelKit.arc(c, r + 0.1, 0.14 * PI, 0.9 * PI, 14)
	band.append_array(ModelKit.arc(c, r + 0.03, 0.9 * PI, 0.14 * PI, 14))
	ModelKit.extrude(_at(b, Vector3(0, 0, z)), band, half, _paint(col), 0.025)


## A stack up from `at`, `tall`, with a cap bent at the top.
static func _stack(b: Node3D, at: Vector3, tall: float) -> void:
	ModelKit.cylinder(b, at, 0.035, tall, _paint(EXHAUST_PIPE), -1.0, 10)
	ModelKit.lathe(b, [Vector2(0.05, 0.0), Vector2(0.05, 0.05), Vector2(0.03, 0.07)], _paint(GRILLE), 10).position = \
		at + Vector3(0, tall, 0)


## A lamp facing forward (+x) at `at`, in a dark housing.
static func _lamp(b: Node3D, at: Vector3, r: float) -> void:
	var room := Vector3(0.0, r + 0.02, r + 0.02)
	ModelKit.soft_box(b, at - room - Vector3(0.05, 0, 0), at + room, _paint(GRILLE), 0.015)
	ModelKit.ball(b, at, r, _paint(LAMP), Vector3(0.6, 1.0, 1.0))


static func _tractor(b: Node3D, col: Color) -> void:
	var paint := _paint(col)
	ModelKit.soft_box(b, Vector3(-0.6, 0.3, -0.2), Vector3(0.98, 0.52, 0.2), _paint(FRAME), 0.04)
	ModelKit.soft_box(b, Vector3(0.0, 0.42, -0.2), Vector3(0.9, 0.6, 0.2), _paint(METAL), 0.04)
	# The bonnet: its side drawn as a curve sloping down to a rounded nose, narrowing toward it.
	var bonnet: Array = [Vector2(-0.05, 0.45), Vector2(-0.05, 0.95)]
	bonnet.append_array(ModelKit.curve(Vector2(-0.05, 0.95), Vector2(0.35, 0.99), Vector2(0.8, 0.93), Vector2(1.02, 0.8)))
	bonnet.append_array(ModelKit.curve(Vector2(1.02, 0.8), Vector2(1.1, 0.7), Vector2(1.08, 0.5), Vector2(1.0, 0.45)))
	ModelKit.extrude(b, bonnet, 0.28, paint, 0.07, 0.8)
	for z: float in [-0.284, 0.284]:   # the livery band along it
		ModelKit.soft_box(b, Vector3(0.0, 0.7, z - 0.008), Vector3(0.85, 0.75, z + 0.008), _paint(STRIPE), 0.004)
	ModelKit.soft_box(b, Vector3(0.98, 0.5, -0.17), Vector3(1.07, 0.76, 0.17), _paint(GRILLE), 0.03)
	for k in 4:
		var y := 0.54 + 0.055 * k
		ModelKit.soft_box(b, Vector3(1.05, y, -0.14), Vector3(1.085, y + 0.022, 0.14), _paint(METAL), 0.006)
	for z: float in [-0.17, 0.17]:
		_lamp(b, Vector3(1.0, 0.84, z), 0.045)
	ModelKit.soft_box(b, Vector3(0.98, 0.3, -0.26), Vector3(1.12, 0.46, 0.26), _paint(FRAME), 0.03)   # front weight
	_stack(b, Vector3(0.65, 0.95, -0.16), 0.48)
	# The cab on its base over the big wheels, a step up to it each side.
	ModelKit.extrude(b, [Vector2(-0.74, 0.42), Vector2(0.06, 0.42), Vector2(0.06, 1.0), Vector2(-0.74, 1.0)], 0.36, paint,
		0.05)
	for z: float in [-0.38, 0.38]:
		for y: float in [0.28, 0.45]:
			ModelKit.soft_box(b, Vector3(0.02, y, z - 0.05), Vector3(0.16, y + 0.03, z + 0.05), _paint(FRAME), 0.01)
	_cab(b, Vector3(-0.64, 1.0, -0.33), Vector3(0.02, 1.72, 0.33), col)
	_guard(b, -0.25, 0.6, -0.44, 0.16, col)
	_guard(b, -0.25, 0.6, 0.44, 0.16, col)
	_wheel(b, Vector3(-0.25, 0, -0.44), 0.6, 0.28)
	_wheel(b, Vector3(-0.25, 0, 0.44), 0.6, 0.28)
	_wheel(b, Vector3(0.82, 0, -0.33), 0.32, 0.18)
	_wheel(b, Vector3(0.82, 0, 0.33), 0.32, 0.18)
	# Guards over the front wheels, the front axle, the badge, louvres along the bonnet, a toolbox on the step,
	# lights at the back, and the hitch's lifting arms.
	_guard(b, 0.82, 0.32, -0.33, 0.1, col)
	_guard(b, 0.82, 0.32, 0.33, 0.1, col)
	ModelKit.soft_box(b, Vector3(0.78, 0.26, -0.33), Vector3(0.86, 0.34, 0.33), _paint(FRAME), 0.02)
	_badge(b, Vector3(1.1, 0.68, 0.0))
	for z: float in [-0.25, 0.25]:
		_louvres(b, 0.25, 0.7, 0.55, 0.66, z * 1.03)
	ModelKit.soft_box(b, Vector3(-0.16, 0.48, 0.36), Vector3(0.04, 0.62, 0.46), _paint(FRAME), 0.02)
	_tail_lights(b, -0.74, 0.88, 0.3)
	for z: float in [-0.14, 0.14]:
		var link := ModelKit.soft_box(b, Vector3(-0.2, -0.02, -0.025), Vector3(0.0, 0.02, 0.025), _paint(FRAME), 0.008)
		link.position = Vector3(-0.68, 0.5, z)
		link.rotation.z = 0.5
	_plough(b, col)


## A three-furrow plough behind the tractor: a beam on the hitch and three slanted blades that bite the ground.
static func _plough(b: Node3D, col: Color) -> void:
	var hitch := _hang_implement(b, Vector3(-0.76, 0.42, 0))
	var deep := _paint(col.darkened(0.3))
	ModelKit.soft_box(hitch, Vector3(-0.4, -0.04, -0.045), Vector3(0.05, 0.04, 0.045), deep, 0.015)
	ModelKit.soft_box(hitch, Vector3(-0.48, -0.05, -0.5), Vector3(-0.38, 0.03, 0.5), deep, 0.02)
	for k in 3:
		var z := -0.36 + 0.36 * k
		ModelKit.soft_box(hitch, Vector3(-0.46, -0.3, z - 0.02), Vector3(-0.42, -0.02, z + 0.02), deep, 0.008)
		var share := ModelKit.soft_box(hitch, Vector3(-0.18, -0.03, -0.12), Vector3(0.18, 0.01, 0.12),
			_paint(STEEL), 0.012)
		share.position = Vector3(-0.58, -0.34, z)
		share.rotation = Vector3(0.0, 0.0, -0.35)


## In a rig, an implement hangs on a pivot that VehicleRun lifts when the vehicle isn't working.
static func _hang_implement(parent: Node3D, at: Vector3) -> Node3D:
	var hitch := Node3D.new()
	hitch.position = at
	parent.add_child(hitch)
	if _rig:
		hitch.set_meta(ModelKit.KEEP, true)
		hitch.set_meta(LIFT, LIFTED)
	return hitch


static func _harvester(b: Node3D, col: Color) -> void:
	var paint := _paint(col)
	var deep := _paint(col.darkened(0.22))
	# The long low body, rounded at the back, and the engine block under the cab.
	var hull: Array = [Vector2(0.35, 0.35), Vector2(-1.15, 0.35)]
	hull.append_array(ModelKit.curve(Vector2(-1.15, 0.35), Vector2(-1.22, 0.9), Vector2(-1.0, 1.18), Vector2(-0.6, 1.18)))
	hull.append(Vector2(0.3, 1.18))
	ModelKit.extrude(b, hull, 0.42, paint, 0.09)
	ModelKit.soft_box(b, Vector3(-1.1, 0.28, -0.3), Vector3(0.45, 0.42, 0.3), _paint(FRAME), 0.04)
	for z: float in [-0.425, 0.425]:
		ModelKit.soft_box(b, Vector3(-1.0, 0.72, z - 0.008), Vector3(0.2, 0.78, z + 0.008), _paint(STRIPE), 0.004)
		for k in 4:
			var x := -0.85 + 0.14 * k
			ModelKit.soft_box(b, Vector3(x, 0.86, z - 0.01), Vector3(x + 0.08, 1.06, z + 0.01), _paint(GRILLE), 0.01)
	ModelKit.extrude(b, [Vector2(0.2, 0.35), Vector2(0.88, 0.35), Vector2(0.88, 1.18), Vector2(0.2, 1.18)], 0.38, paint,
		0.06)
	_cab(b, Vector3(0.26, 1.18, -0.3), Vector3(0.78, 1.86, 0.3), col)
	_stack(b, Vector3(-0.3, 1.18, 0.28), 0.36)
	# The spout: a chute arching up from the back, over the cab, its mouth turned down at the front.
	var path: Array = [Vector2(-0.5, 1.15)]
	path.append_array(ModelKit.curve(Vector2(-0.5, 1.15), Vector2(-0.55, 2.1), Vector2(0.3, 2.38), Vector2(0.98, 2.05),
		12))
	for i in path.size() - 1:
		var p0: Vector2 = path[i]
		var p1: Vector2 = path[i + 1]
		var seg := ModelKit.cylinder(b, Vector3.ZERO, 0.085, p0.distance_to(p1) + 0.03, paint, -1.0, 10)
		seg.position = Vector3((p0.x + p1.x) / 2.0, (p0.y + p1.y) / 2.0, 0.0)
		seg.rotation.z = atan2(p1.y - p0.y, p1.x - p0.x) - PI / 2.0
	ModelKit.soft_box(b, Vector3(0.92, 1.88, -0.11), Vector3(1.06, 2.08, 0.11), deep, 0.03)
	# The pickup in front: a drum with tines in a low dark frame, turning as it works.
	ModelKit.soft_box(b, Vector3(0.86, 0.1, -0.52), Vector3(1.0, 0.5, 0.52), deep, 0.04)
	for z: float in [-0.52, 0.52]:
		ModelKit.soft_box(b, Vector3(0.9, 0.08, z - 0.03), Vector3(1.42, 0.5, z + 0.03), deep, 0.02)
	var reel := Node3D.new()
	reel.position = Vector3(1.18, 0.3, 0)
	b.add_child(reel)
	var drum := ModelKit.cylinder(reel, Vector3.ZERO, 0.17, 1.0, _paint(FRAME), -1.0, 14)
	drum.rotation.x = PI / 2.0
	drum.position = Vector3.ZERO
	for k in 8:
		var a := TAU * k / 8.0
		for j in 5:
			var tine := ModelKit.soft_box(reel, Vector3(-0.012, 0.0, -0.012), Vector3(0.012, 0.09, 0.012), _paint(STEEL), 0.004)
			tine.position = Vector3(cos(a) * 0.17, sin(a) * 0.17, -0.4 + 0.2 * j)
			tine.rotation.z = a - PI / 2.0
	_pivot(reel, -0.24)
	for z: float in [-0.43, 0.43]:
		_skirt(b, -1.1, 0.2, 0.36, 0.52, z, col)
	_tail_lights(b, -1.2, 0.7, 0.3)
	_guard(b, 0.45, 0.5, -0.44, 0.15, col)
	_guard(b, 0.45, 0.5, 0.44, 0.15, col)
	for k in 4:   # a ladder up to the cab
		ModelKit.soft_box(b, Vector3(0.0, 0.42 + 0.19 * k, 0.4), Vector3(0.16, 0.45 + 0.19 * k, 0.46), _paint(FRAME), 0.008)
	_wheel(b, Vector3(0.45, 0, -0.44), 0.5, 0.26)
	_wheel(b, Vector3(0.45, 0, 0.44), 0.5, 0.26)
	_wheel(b, Vector3(-0.8, 0, -0.36), 0.34, 0.2)
	_wheel(b, Vector3(-0.8, 0, 0.36), 0.34, 0.2)


static func _seeder(b: Node3D, col: Color) -> void:
	var paint := _paint(col)
	# A small open tractor: a short bonnet, a seat under a sun canopy on a frame of two hoops.
	ModelKit.soft_box(b, Vector3(-0.5, 0.26, -0.16), Vector3(0.92, 0.42, 0.16), _paint(FRAME), 0.03)
	var bonnet: Array = [Vector2(0.05, 0.38), Vector2(0.05, 0.85)]
	bonnet.append_array(ModelKit.curve(Vector2(0.05, 0.85), Vector2(0.4, 0.9), Vector2(0.75, 0.82), Vector2(0.88, 0.62)))
	bonnet.append(Vector2(0.9, 0.38))
	ModelKit.extrude(b, bonnet, 0.22, paint, 0.06, 0.85)
	ModelKit.soft_box(b, Vector3(0.86, 0.42, -0.15), Vector3(0.93, 0.7, 0.15), _paint(GRILLE), 0.02)
	for z: float in [-0.12, 0.12]:
		_lamp(b, Vector3(0.88, 0.76, z), 0.035)
	_stack(b, Vector3(0.55, 0.86, -0.14), 0.32)
	var seat_base := [Vector2(-0.47, 0.36), Vector2(0.08, 0.36), Vector2(0.08, 0.78), Vector2(-0.47, 0.78)]
	ModelKit.extrude(b, seat_base, 0.28, paint, 0.05)
	ModelKit.soft_box(b, Vector3(-0.36, 0.78, -0.14), Vector3(-0.1, 0.86, 0.14), _paint(SEAT), 0.03)
	ModelKit.soft_box(b, Vector3(-0.4, 0.84, -0.14), Vector3(-0.34, 1.12, 0.14), _paint(SEAT), 0.025)
	var steer := ModelKit.lathe(b, [Vector2(0.1, 0.0), Vector2(0.1, 0.02), Vector2(0.07, 0.03), Vector2(0.07, 0.0)],
		_paint(SEAT), 12)
	steer.position = Vector3(0.0, 1.0, 0.0)
	steer.rotation.z = -0.6
	for x: float in [-0.44, 0.04]:
		for z: float in [-0.27, 0.27]:
			ModelKit.soft_box(b, Vector3(x - 0.025, 0.78, z - 0.025), Vector3(x + 0.025, 1.48, z + 0.025), _paint(FRAME), 0.01)
	var canopy: Array = [Vector2(-0.58, 1.5)]
	canopy.append_array(ModelKit.curve(Vector2(-0.58, 1.5), Vector2(-0.42, 1.62), Vector2(0.02, 1.62), Vector2(0.16, 1.5)))
	canopy.append(Vector2(0.16, 1.46))
	canopy.append(Vector2(-0.58, 1.46))
	ModelKit.extrude(_at(b, Vector3.ZERO), canopy, 0.36, _roof(col), 0.03)
	_driver(b, Vector3(-0.22, 0.8, 0.0))
	_guard(b, -0.2, 0.45, -0.36, 0.13, col)
	_guard(b, -0.2, 0.45, 0.36, 0.13, col)
	_wheel(b, Vector3(-0.2, 0, -0.36), 0.45, 0.22)
	_wheel(b, Vector3(-0.2, 0, 0.36), 0.45, 0.22)
	_wheel(b, Vector3(0.68, 0, -0.27), 0.26, 0.14)
	_wheel(b, Vector3(0.68, 0, 0.27), 0.26, 0.14)
	_badge(b, Vector3(0.92, 0.6, 0.0))
	for z: float in [-0.2, 0.2]:
		_louvres(b, 0.25, 0.65, 0.5, 0.6, z * 1.04)
	_tail_lights(b, -0.49, 0.66, 0.22)
	_drill(b, col)


## The seeder's drill, towed behind: a wide frame of cutting discs under a big seed box with a rounded lid.
static func _drill(b: Node3D, col: Color) -> void:
	var hitch := _hang_implement(b, Vector3(-0.9, 0.36, 0))
	ModelKit.soft_box(hitch, Vector3(-0.1, -0.03, -0.035), Vector3(0.42, 0.03, 0.035), _paint(FRAME), 0.012)
	ModelKit.soft_box(hitch, Vector3(-1.05, 0.04, -0.72), Vector3(-0.05, 0.24, 0.72), _paint(FRAME), 0.04)
	var box: Array = [Vector2(-0.05, 0.24), Vector2(-0.98, 0.24)]
	box.append_array(ModelKit.curve(Vector2(-0.98, 0.24), Vector2(-1.02, 0.8), Vector2(-0.95, 0.9), Vector2(-0.5, 0.92)))
	box.append_array(ModelKit.curve(Vector2(-0.5, 0.92), Vector2(-0.1, 0.9), Vector2(-0.02, 0.8), Vector2(-0.05, 0.24)))
	ModelKit.extrude(hitch, box, 0.64, _paint(col.darkened(0.12)), 0.08)
	var lid: Array = [Vector2(-1.02, 0.86)]
	lid.append_array(ModelKit.curve(Vector2(-1.02, 0.86), Vector2(-0.95, 1.04), Vector2(-0.1, 1.04), Vector2(0.0, 0.86)))
	ModelKit.extrude(hitch, lid, 0.67, _paint(col), 0.05)
	for z: float in [-0.645, 0.645]:
		ModelKit.soft_box(hitch, Vector3(-0.9, 0.5, z - 0.008), Vector3(-0.1, 0.56, z + 0.008), _paint(STRIPE), 0.004)
	for k in 6:
		var z := -0.55 + 0.22 * k
		var disc := ModelKit.lathe(hitch, [Vector2(0.12, -0.012), Vector2(0.12, 0.012), Vector2(0.0, 0.03)],
			_paint(STEEL), 14)
		disc.position = Vector3(-0.55, -0.14, z)
		disc.rotation = Vector3(PI / 2.0 - 0.12, 0.0, 0.0)
	# A hose from the seed box down to each disc, handles on the lid, and a row marker folded up each side.
	for k in 6:
		var z := -0.55 + 0.22 * k
		var hose := ModelKit.cylinder(hitch, Vector3.ZERO, 0.018, 0.4, _paint(HOSE), -1.0, 8)
		hose.position = Vector3(-0.45, 0.06, z)
		hose.rotation.z = 0.3
	for z: float in [-0.3, 0.3]:
		ModelKit.soft_box(hitch, Vector3(-0.56, 1.0, z - 0.06), Vector3(-0.44, 1.04, z + 0.06), _paint(FRAME), 0.01)
	for z: float in [-0.72, 0.72]:
		var arm := ModelKit.soft_box(hitch, Vector3(-0.02, 0.0, -0.02), Vector3(0.02, 0.62, 0.02), _paint(col), 0.008)
		arm.position = Vector3(-0.2, 0.2, z)
		arm.rotation.x = -0.25 * signf(z)
		ModelKit.lathe(hitch, [Vector2(0.07, -0.01), Vector2(0.07, 0.01), Vector2(0.0, 0.02)], _paint(STEEL), 10) \
			.position = Vector3(-0.2, 0.8, z * 1.2)
	for z: float in [-0.76, 0.76]:
		var w := Node3D.new()
		w.position = Vector3(-0.55, -0.36, 0.0)
		hitch.add_child(w)
		_wheel(w, Vector3(0.0, 0, z), 0.2, 0.12)


static func _combine(b: Node3D, col: Color) -> void:
	var paint := _paint(col)
	var deep := _paint(col.darkened(0.22))
	# The tall body, rounded at the back, vents along its sides, a cream band, the grain tank heaped on top.
	var hull: Array = [Vector2(0.62, 0.45), Vector2(-1.3, 0.45)]
	hull.append_array(ModelKit.curve(Vector2(-1.3, 0.45), Vector2(-1.46, 1.2), Vector2(-1.36, 1.76), Vector2(-0.9, 1.86)))
	hull.append(Vector2(0.58, 1.86))
	ModelKit.extrude(b, hull, 0.62, paint, 0.12)
	ModelKit.soft_box(b, Vector3(-1.32, 0.3, -0.5), Vector3(0.72, 0.5, 0.5), _paint(FRAME), 0.05)
	for z: float in [-0.625, 0.625]:
		ModelKit.soft_box(b, Vector3(-1.25, 0.82, z - 0.01), Vector3(0.5, 0.92, z + 0.01), _paint(STRIPE), 0.006)
		for k in 5:
			var x := -1.0 + 0.16 * k
			ModelKit.soft_box(b, Vector3(x, 1.1, z - 0.012), Vector3(x + 0.09, 1.52, z + 0.012), _paint(GRILLE), 0.012)
	var tank: Array = [Vector2(0.1, 1.84), Vector2(-1.12, 1.84)]
	tank.append_array(ModelKit.curve(Vector2(-1.12, 1.84), Vector2(-1.08, 2.2), Vector2(-0.2, 2.26), Vector2(0.1, 1.84)))
	ModelKit.extrude(b, tank, 0.5, paint, 0.08)
	ModelKit.ball(b, Vector3(-0.5, 2.18, 0.0), 0.42, _paint(GRAIN), Vector3(1.2, 0.25, 1.0))
	# The cab perched up front on its own block, a ladder up to it.
	ModelKit.extrude(b, [Vector2(0.48, 0.95), Vector2(1.0, 0.95), Vector2(1.0, 1.86), Vector2(0.48, 1.86)], 0.44, paint,
		0.07)
	_cab(b, Vector3(0.46, 1.86, -0.38), Vector3(1.04, 2.58, 0.38), col)
	for z: float in [-0.12, 0.12]:
		_lamp(b, Vector3(1.0, 1.7, z * 2.5), 0.045)
	for k in 6:
		ModelKit.soft_box(b, Vector3(0.62, 0.55 + 0.21 * k, 0.6), Vector3(0.82, 0.58 + 0.21 * k, 0.68), _paint(FRAME), 0.008)
	for x: float in [0.62, 0.82]:
		ModelKit.soft_box(b, Vector3(x - 0.015, 0.5, 0.6), Vector3(x + 0.015, 1.86, 0.68), _paint(FRAME), 0.008)
	_stack(b, Vector3(-0.8, 1.86, 0.3), 0.46)
	# The unloading auger folded back along the top, its spout turned down at the end.
	var auger := ModelKit.cylinder(b, Vector3.ZERO, 0.075, 1.5, deep, -1.0, 12)
	auger.position = Vector3(-0.5, 2.2, -0.5)
	auger.rotation.z = PI / 2.0 - 0.17
	ModelKit.soft_box(b, Vector3(0.2, 2.18, -0.58), Vector3(0.36, 2.42, -0.42), deep, 0.04)
	# The header: wide and low on the front, pointed dividers along it, and the reel turning over it.
	ModelKit.extrude(_at(b, Vector3.ZERO), [Vector2(0.95, 0.15), Vector2(2.05, 0.15), Vector2(2.15, 0.3),
		Vector2(2.05, 0.72), Vector2(0.95, 0.95)], 1.2, deep, 0.05)
	for k in 8:
		var tip := ModelKit.cylinder(b, Vector3.ZERO, 0.06, 0.3, paint, 0.0, 10)
		tip.rotation.z = -PI / 2.0
		tip.position = Vector3(2.25, 0.2, -1.05 + 0.3 * k)
	for z: float in [-1.2, 1.2]:
		ModelKit.soft_box(b, Vector3(1.0, 0.15, z - 0.04), Vector3(1.85, 1.15, z + 0.04), paint, 0.03)
	var reel := Node3D.new()
	reel.position = Vector3(1.55, 1.0, 0)
	b.add_child(reel)
	var drum := ModelKit.cylinder(reel, Vector3.ZERO, 0.05, 2.4, _paint(METAL), -1.0, 10)
	drum.rotation.x = PI / 2.0
	drum.position = Vector3.ZERO
	for k in 5:
		var a := TAU * k / 5.0
		var bat := ModelKit.soft_box(reel, Vector3(-0.025, -0.05, -1.15), Vector3(0.025, 0.05, 1.15), _paint(ACCENT_BAT),
			0.012)
		bat.position = Vector3(cos(a) * 0.28, sin(a) * 0.28, 0)
		bat.rotation.z = a
		for z: float in [-1.0, 0.0, 1.0]:
			var arm := ModelKit.soft_box(reel, Vector3(-0.015, 0.0, -0.015), Vector3(0.015, 0.28, 0.015), _paint(METAL), 0.005)
			arm.position = Vector3(0.0, 0.0, z)
			arm.rotation.z = a - PI / 2.0
	_pivot(reel, -0.34)
	# The auger inside the header (a drum with a spiral of flights), the chopper at the back, two tones, lights,
	# a rail round the cab's platform, the maker's badge.
	var auger_in := ModelKit.cylinder(b, Vector3.ZERO, 0.09, 2.2, _paint(METAL), -1.0, 10)
	auger_in.rotation.x = PI / 2.0
	auger_in.position = Vector3(1.25, 0.32, 0)
	for k in 22:
		var flight := ModelKit.soft_box(b, Vector3(-0.012, -0.15, -0.012), Vector3(0.012, 0.15, 0.012), _paint(STEEL),
			0.004)
		flight.position = Vector3(1.25, 0.32, -1.05 + 0.1 * k)
		flight.rotation = Vector3(0.0, 0.0, k * 0.9)
	ModelKit.soft_box(b, Vector3(-1.5, 0.45, -0.4), Vector3(-1.28, 0.8, 0.4), _paint(FRAME), 0.04)
	for k in 5:
		ModelKit.soft_box(b, Vector3(-1.52, 0.48 + 0.06 * k, -0.36), Vector3(-1.48, 0.5 + 0.06 * k, 0.36), _paint(METAL),
			0.006)
	for z: float in [-0.625, 0.625]:
		_skirt(b, -1.25, 0.5, 0.5, 0.74, z, col)
	_tail_lights(b, -1.38, 1.5, 0.45)
	for x: float in [0.42, 1.08]:
		ModelKit.soft_box(b, Vector3(x - 0.015, 1.86, -0.47), Vector3(x + 0.015, 2.1, -0.44), _paint(FRAME), 0.006)
	ModelKit.soft_box(b, Vector3(0.42, 2.08, -0.47), Vector3(1.08, 2.11, -0.44), _paint(FRAME), 0.006)
	_badge(b, Vector3(1.01, 1.4, 0.0))
	_wheel(b, Vector3(0.15, 0, -0.66), 0.62, 0.32)
	_wheel(b, Vector3(0.15, 0, 0.66), 0.62, 0.32)
	_wheel(b, Vector3(-1.0, 0, -0.55), 0.36, 0.22)
	_wheel(b, Vector3(-1.0, 0, 0.55), 0.36, 0.22)


## A little farmer at the wheel: shirt, a round head and a straw hat with a brim (drawn in model units).
static func _driver(b: Node3D, at: Vector3) -> void:
	var n := _at(b, at)
	n.scale = Vector3.ONE * DRIVER
	ModelKit.box(n, Vector3(-0.025, 0.0, -0.04), Vector3(0.025, 0.09, 0.04), ModelKit.paint(Color("#3f6fb5")))
	ModelKit.ball(n, Vector3(0.0, 0.12, 0.0), 0.032, ModelKit.paint(Color("#e8b48a")))
	ModelKit.cylinder(n, Vector3(0.0, 0.14, 0.0), 0.05, 0.006, ModelKit.paint(Color("#d8b85a")), -1.0, 10)
	ModelKit.cylinder(n, Vector3(0.0, 0.145, 0.0), 0.03, 0.025, ModelKit.paint(Color("#d8b85a")), 0.026, 10)


## A vehicle being built: its frame and axles on wooden blocks, a toolbox beside it.
static func _chassis(b: Node3D, col: Color) -> void:
	var frame := ModelKit.paint(col.darkened(0.3))
	for z: float in [-0.12, 0.12]:
		ModelKit.box(b, Vector3(-0.3, 0.14, z - 0.02), Vector3(0.25, 0.18, z + 0.02), frame)
	for x: float in [-0.2, 0.15]:
		ModelKit.box(b, Vector3(x - 0.015, 0.12, -0.2), Vector3(x + 0.015, 0.15, 0.2), ModelKit.paint(METAL))
		for z: float in [-0.14, 0.14]:
			ModelKit.box(b, Vector3(x - 0.05, 0, z - 0.04), Vector3(x + 0.05, 0.12, z + 0.04),
				ModelKit.surface(Color("#b07a4c"), "boards", 0.0))
	ModelKit.box(b, Vector3(0.28, 0, 0.15), Vector3(0.4, 0.07, 0.22), ModelKit.paint(Color("#c0392b"), 0.4))
