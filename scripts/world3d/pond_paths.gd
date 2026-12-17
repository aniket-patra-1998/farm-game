class_name PondPaths
extends RefCounted
## The places a walled pond in a yard offers (claude/home-moments-staged-design-2026-12-17): its open water, its
## bridge (the ground it stands on, its deck's height at every point, its two steps), and the two gates in its
## kerb, each side of its front, where a straight line parallel to the bridge meets the kerb (the swimming
## lesson's way in and out: HomeEvents). Measured once from the pond's feature and the water the yard was given;
## all in the yard's own space (x and z, as the animals' spots are). Read by the yard (BuildingFill: its own ducks
## keep off the bridge, and stand on its deck at its height) and its moments (HomeEvents).

const OPEN := 0.78            # how far out open water reaches (of the pond's half sizes): clear of the kerb and bank
const BRIDGE_CLEAR := 0.05    # its own ducks keep this far off the bridge's side (tiles)
const GATE_WIDE := 0.26       # a gate in the kerb, across (tiles)
const FRONT_IN := 0.85       # the lesson swims about within this share of the open water..
const FRONT_OFF_BRIDGE := 0.14   # ..at least this far (tiles) in front of the bridge's side
const GATE_OUT := 0.16        # the lesson starts and ends this far out on the grass past a gate (tiles)

var c := Vector2.ZERO          # the water's middle
var r := Vector2.ONE           # its half sizes
var bridge := false
var ends: Array[Vector2] = []  # the bridge's two steps, outside the kerb
var along := Vector2.RIGHT     # from ends[0] to ends[1]
var across := Vector2.DOWN
var half_w := 0.0              # half the bridge's width
var rise := 0.0                # the arch's height at its middle, above its steps
var gates: Array[Vector2] = [] # the kerb's two gates (where the line crosses the kerb), or none


## The places of a yard's pond: `at` and `reach` its water (BuildingFill.set_water), `f` its pond feature
## (BuildingSpec.pond_of), `fp` the footprint. Null without water.
static func of(at: Vector3, reach: Vector2, f: Dictionary, fp: Vector2i) -> PondPaths:
	if reach.x <= 0.0 or reach.y <= 0.0:
		return null
	var p := PondPaths.new()
	p.c = Vector2(at.x, at.z)
	p.r = reach
	if f.has("bridge"):
		p.ends = ends_of(f, fp)
		p.bridge = true
		p.along = (p.ends[1] - p.ends[0]).normalized()
		p.across = Vector2(-p.along.y, p.along.x)
		p.half_w = BuildingSpec.POND_BRIDGE / 2.0
		p.rise = BuildingSpec.POND_ARCH * p.ends[0].distance_to(p.ends[1])
	for a in gate_angles(f, fp):
		p.gates.append(kerb_at(f, fp, a))
	return p


## The pond's middle and its kerb's half sizes (tiles), for feature `f` on a footprint `fp` (as BuildingModel lays
## it: `rx`, `rz` shares of the footprint, the kerb PondModel.WALL_OUT out).
static func _kerb(f: Dictionary, fp: Vector2i) -> Array:
	var mid := BuildingSpec.yard_spot(f, fp.x, fp.y)
	return [mid, Vector2(fp.x * float(f.get("rx", 0.3)), fp.y * float(f.get("rz", 0.3))) * PondModel.WALL_OUT]


## The point of the kerb at angle `a` round the pond.
static func kerb_at(f: Dictionary, fp: Vector2i, a: float) -> Vector2:
	var k := _kerb(f, fp)
	return (k[0] as Vector2) + Vector2(cos(a) * (k[1] as Vector2).x, sin(a) * (k[1] as Vector2).y)


## The angles round the pond of feature `f`'s two gates: where a line `lane` tiles in front of its middle,
## parallel to its bridge (along x), meets its kerb. None without a `lane`.
static func gate_angles(f: Dictionary, fp: Vector2i) -> Array[float]:
	var out: Array[float] = []
	if not f.has("lane"):
		return out
	var half: Vector2 = _kerb(f, fp)[1]
	var a := asin(clampf(float(f["lane"]) / half.y, -0.95, 0.95))
	out.append_array([a, PI - a])
	return out


## The two steps of pond feature `f`'s bridge on a footprint `fp`, as BuildingModel._pond_bridge lays it: through
## the kerb's two openings, a step out past each. Empty without a bridge.
static func ends_of(f: Dictionary, fp: Vector2i) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if not f.has("bridge"):
		return out
	var mid := BuildingSpec.yard_spot(f, fp.x, fp.y)
	var rx := fp.x * float(f.get("rx", 0.3))
	var rz := fp.y * float(f.get("rz", 0.3))
	var a := deg_to_rad(float(f["bridge"]))
	for g: float in [a + PI, a]:
		var reach := Vector2(cos(g) * rx, sin(g) * rz).length() * PondModel.WALL_OUT + BuildingSpec.LANDING_OUT
		out.append(mid + Vector2(cos(g), sin(g)) * reach)
	return out


## The ground pond feature `f`'s bridge stands on, steps and all (no animal's home spot is there).
static func bridge_room(f: Dictionary, fp: Vector2i) -> Rect2:
	var e := ends_of(f, fp)
	if e.is_empty():
		return Rect2()
	var run := (e[1] - e[0]).normalized()
	var side := Vector2(-run.y, run.x) * (BuildingSpec.POND_BRIDGE / 2.0 + BRIDGE_CLEAR * 2.0)
	var out := run * BuildingSpec.LANDING_DEEP
	var room := Rect2(e[0] - out + side, Vector2.ZERO)
	for p: Vector2 in [e[0] - out - side, e[1] + out + side, e[1] + out - side]:
		room = room.expand(p)
	return room


## Where the swimming lesson starts and ends: on the grass just outside each gate, on the line through both.
## Empty without two gates.
func gates_out() -> Array[Vector2]:
	var out: Array[Vector2] = []
	if gates.size() != 2:
		return out
	var run := (gates[1] - gates[0]).normalized()
	out.append_array([gates[0] - run * GATE_OUT, gates[1] + run * GATE_OUT])
	return out


## A point of the open water in front of the bridge (towards the camera), clear of its band and of the kerb: where
## the swimming lesson's mother swims about (HomeEvents).
func front_water(rng: RandomNumberGenerator) -> Vector2:
	var front := across if across.y >= 0.0 else -across   # (the side nearer the camera: further +z)
	for k in 12:
		var p := c + Vector2(rng.randf_range(-1.0, 1.0) * r.x, rng.randf_range(0.0, 1.0) * r.y) * FRONT_IN
		if in_water(p, FRONT_IN) and (p - c).dot(front) >= half_w + FRONT_OFF_BRIDGE:
			return p
	return c + front * (half_w + FRONT_OFF_BRIDGE + 0.1)


## Whether `p` is on the water, `inset` in from its open edge (1 = the open edge itself).
func in_water(p: Vector2, inset := 1.0) -> bool:
	return Vector2((p.x - c.x) / r.x, (p.y - c.y) / r.y).length() <= OPEN * inset


## How far along the bridge `p` is (0 at its first step, 1 at its second), and how far off its middle line.
func _on_line(p: Vector2) -> Vector2:
	var span := ends[0].distance_to(ends[1])
	return Vector2((p - ends[0]).dot(along) / maxf(span, 0.001), (p - ends[0]).dot(across))


## Whether `p` is on the bridge or its steps, `pad` wider each side.
func on_bridge(p: Vector2, pad := 0.0) -> bool:
	if not bridge:
		return false
	var t := _on_line(p)
	var over := BuildingSpec.LANDING_DEEP / ends[0].distance_to(ends[1])
	return t.x >= -over and t.x <= 1.0 + over and absf(t.y) <= half_w + pad


## The deck's height under `p` (its steps' at either end, the arch's between), for one standing on it.
func deck_height(p: Vector2) -> float:
	var t := clampf(_on_line(p).x, 0.0, 1.0)
	return BuildingSpec.LANDING_HIGH + rise * 4.0 * t * (1.0 - t)


## Whether a walk straight from `a` to `b` keeps clear of the bridge (its own ducks' wanderings).
func clear(a: Vector2, b: Vector2) -> bool:
	if not bridge:
		return true
	for k in range(1, 9):
		if on_bridge(a.lerp(b, k / 8.0), BRIDGE_CLEAR):
			return false
	return true
