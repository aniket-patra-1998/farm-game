class_name TimberKit
extends RefCounted
## The craft every building of the new look shares (owner, 15 Dec: the LowPoly_Farm_02 blueprints, "a distinct and
## massive step up" at about the same cost): battens with depth over the boards' joints, a sill board at the walls'
## foot, X-braced panels on a wall with no windows, rafter ends under the eaves. A building takes it with
## `"kit": "timber"` in data/building_models.json. Only the faces the camera sees (front +z, right +x) are
## dressed: the back two are never in view, and cost nothing. Openings (doors, stall doors) are left clear, so an
## open door shows the dark inside and not a batten.

const BATTEN_STEP := 0.11      # tiles between battens
const BATTEN_W := 0.018        # a batten's width..
const BATTEN_OUT := 0.012      # ..and how proud of the wall it stands
const BATTEN_DARKER := 0.14    # its shade against the wall (it throws a line of shadow, so it reads as a board)
const SILL_H := 0.05           # the sill board at the walls' foot: its height and how far it stands out
const SILL_OUT := 0.022
const OPENING_PAD := 0.05      # battens keep this far clear of an opening's edge
const PANEL := 0.5             # a braced wall is cut into panels about this wide, a post between each
const POST := 0.028            # half a panel post's width
const BRACE := 0.034           # a brace's thickness
const BRACE_OUT := 0.02        # how proud of the wall the frame stands
const RAFTER_STEP := 0.15      # tiles between rafter ends
const RAFTER := 0.036          # a rafter's thickness
const RAFTER_UNDER := 0.032    # how far under the roof's face its rafters run
const RAFTER_WOOD := Color("#7a4f30")
const STALL_X := 0.022
const BOARD_W := 0.1           # an upright wall board's width..
const BOARD_GAP := 0.007       # ..the gap either side of it (the wall behind shows dark)..
const BOARD_OUT := 0.014       # ..how proud of the wall it stands..
const BOARD_RAGGED := 0.025    # ..and how much shorter than the wall's top it may be cut
const BOARD_TONE := 0.09       # how much lighter or darker one board is than the next, at most
const ROOF_BOARD_W := 0.12     # a roof board's width, its thickness, how far it lies over the roof's face,
const ROOF_BOARD_T := 0.024
const ROOF_LIFT := 0.006
const ROOF_RAGGED := 0.025     # how uneven their ends are, and how far off square one may lie (radians)
const ROOF_SKEW := 0.018
const FRONT_HIDDEN: Array[Vector3] = [Vector3.FORWARD, Vector3.DOWN]   # a front board's back and underside
const SIDE_HIDDEN: Array[Vector3] = [Vector3.LEFT, Vector3.DOWN]       # a right side board's
const UNDER_HIDDEN: Array[Vector3] = [Vector3.DOWN]                    # a roof board's underside
const WOODEN: Array[String] = ["boards", "planks"]   # the walls the battens and braces go on         # the white X on a stall door's lower leaf: its thickness


static func on(spec: Dictionary) -> bool:
	return str(spec.get("kit", "")) == "timber"


## Whether the kit's boards cover this building's walls on the faces the camera sees: its wall block can then be
## a plain one (ModelKit.plain_box), its cut edges hidden under the boards anyway.
static func covers(spec: Dictionary) -> bool:
	return on(spec) and str((spec.get("body", {}) as Dictionary).get("walls", "boards")) in WOODEN


## The walls' craft for the block lo..hi (its walls' top at `top`, under the frieze): battens on the front and the
## right side, the sill board, and on a right side with no windows a framed and X-braced wall.
static func walls(root: Node3D, spec: Dictionary, lo: Vector3, hi: Vector3, top: float, wall: Color, trim: Color,
		bw: float) -> void:
	if str((spec.get("body", {}) as Dictionary).get("walls", "boards")) not in WOODEN:
		return   # (stone or plaster walls take no battens or braces; their roofs still show their rafters)
	var y0 := lo.y + (BuildingModel.PLINTH if lo.y <= 0.0 else 0.0)
	wall_boards(root, spec, lo, hi, top, wall, bw)
	var braced := int(spec.get("windows", 0)) == 0
	var frame := ModelKit.paint(trim)
	ModelKit.box(root, Vector3(lo.x - SILL_OUT, y0, lo.z - SILL_OUT), Vector3(hi.x + SILL_OUT, y0 + SILL_H,
		hi.z + SILL_OUT), frame, false)
	if braced:
		var panels := maxi(1, roundi((hi.z - lo.z) / PANEL))
		var y1 := top
		var face := hi.x + BRACE_OUT
		for k in panels + 1:
			var at := lerpf(lo.z, hi.z, float(k) / panels)
			if k > 0 and k < panels:
				ModelKit.box(root, Vector3(hi.x, y0, at - POST), Vector3(face, y1, at + POST), frame, false)
			if k < panels:
				var nxt := lerpf(lo.z, hi.z, float(k + 1) / panels)
				beam(root, Vector3(face, y0 + SILL_H, at + POST), Vector3(face, y1, nxt - POST), BRACE, frame)
				beam(root, Vector3(face, y0 + SILL_H, nxt - POST), Vector3(face, y1, at + POST), BRACE, frame)


## Upright boards over the walls of lo..hi on the two faces the camera sees, each its own tone with a dark gap
## either side (blueprint walls are boards, not paint): replaces the battens on a building with `"boards": true`.
static func wall_boards(root: Node3D, spec: Dictionary, lo: Vector3, hi: Vector3, top: float, wall: Color,
		bw: float) -> void:
	if str((spec.get("body", {}) as Dictionary).get("walls", "boards")) not in WOODEN:
		return
	var y0 := lo.y + (BuildingModel.PLINTH if lo.y <= 0.0 else 0.0)
	var open := openings(spec, lo, hi, bw)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(lo) + str(hi))
	var n := maxi(1, roundi((hi.x - lo.x) / BOARD_W))
	var w := (hi.x - lo.x) / n
	for k in n:
		var x := lo.x + w * (k + 0.5)
		if open.any(func(o: Vector2) -> bool: return x + w / 2.0 > o.x and x - w / 2.0 < o.y):
			continue
		ModelKit.faced_box(root, Vector3(x - w / 2.0 + BOARD_GAP, y0, hi.z), Vector3(x + w / 2.0 - BOARD_GAP,
			top + rng.randf_range(-BOARD_RAGGED, 0.0), hi.z + BOARD_OUT), ModelKit.surface(_tone(wall, rng), "plaster"),
			FRONT_HIDDEN)
	n = maxi(1, roundi((hi.z - lo.z) / BOARD_W))
	w = (hi.z - lo.z) / n
	for k in n:
		var z := lo.z + w * (k + 0.5)
		ModelKit.faced_box(root, Vector3(hi.x, y0, z - w / 2.0 + BOARD_GAP), Vector3(hi.x + BOARD_OUT,
			top + rng.randf_range(-BOARD_RAGGED, 0.0), z + w / 2.0 - BOARD_GAP), ModelKit.surface(_tone(wall, rng), "plaster"),
			SIDE_HIDDEN)


## Boards laid down every slope of a `kind` roof over lo..hi (as ModelKit.roof draws it), each its own tone, a
## little uneven in length and lie, the roof's own face showing dark in the gaps: a roof of `"style": "planks"`.
static func roof_boards(root: Node3D, kind: String, lo: Vector3, hi: Vector3, rise: float, over: float,
		col: Color) -> void:
	if not kind in ["gable", "gambrel"]:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(lo) + kind)
	for s: Array in ModelKit.roof_slopes(kind, lo, hi, rise, over):
		var e0: Vector3 = s[0]
		var along: Vector3 = s[1] - s[0]
		var up: Vector3 = s[3] - s[0]
		var length := along.length()
		var run := up.length()
		if length < 0.01 or run < 0.01:
			continue
		var u := along / length
		var v := up / run
		var normal := u.cross(v)
		if normal.y < 0.0:
			normal = -normal
		var n := maxi(1, roundi(length / ROOF_BOARD_W))
		var w := length / n
		for k in n:
			var long := run + rng.randf_range(-ROOF_RAGGED, ROOF_RAGGED)
			var mi := ModelKit.faced_box(root, Vector3(-w / 2.0 + BOARD_GAP, -ROOF_BOARD_T / 2.0, -long / 2.0),
				Vector3(w / 2.0 - BOARD_GAP, ROOF_BOARD_T / 2.0, long / 2.0), ModelKit.surface(_tone(col, rng), "plaster", 0.0),
				UNDER_HIDDEN)
			if mi == null:
				continue
			var basis := Basis(u, normal, v).rotated(normal, rng.randf_range(-ROOF_SKEW, ROOF_SKEW))
			mi.transform = Transform3D(basis, e0 + u * w * (k + 0.5) + v * (run / 2.0)
				+ normal * (ROOF_BOARD_T / 2.0 + ROOF_LIFT))


## A board's own tone: the paint a little lighter or darker, at random (each board cut from its own plank).
static func _tone(col: Color, rng: RandomNumberGenerator) -> Color:
	var t := rng.randf_range(-BOARD_TONE, BOARD_TONE)
	return col.lightened(t) if t > 0.0 else col.darkened(-t)


## The spans along the front (x from, x to) a door or a stall door takes: battens keep clear of them.
static func openings(spec: Dictionary, lo: Vector3, hi: Vector3, bw: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var door: Dictionary = spec.get("door", {})
	if str(door.get("style", "barn")) != "none":
		var w := float(door.get("w", 0.28)) * bw / 0.7
		var mid := (lo.x + hi.x) / 2.0
		out.append(Vector2(mid - w / 2.0 - 0.06, mid + w / 2.0 + 0.06))
	for f: Dictionary in spec.get("features", []):
		if f.get("type") == "stall_doors":
			var n := int(f.get("count", 4))
			for k in n:
				var cx := lerpf(lo.x, hi.x, (k + 0.5) / n)
				var w := (hi.x - lo.x) / n * 0.62
				out.append(Vector2(cx - w / 2.0 - 0.02, cx + w / 2.0 + 0.02))
	return out


## Rafter ends under the eaves of a `kind` roof over lo..hi (as ModelKit.roof draws it), on the eaves facing the
## camera: each a timber running from the wall out to the eave, just under the roof's face.
static func rafters(root: Node3D, kind: String, lo: Vector3, hi: Vector3, rise: float, over: float) -> void:
	if not kind in ["gable", "gambrel", "shed"] or over <= 0.01:
		return
	var slopes: Array = ModelKit.roof_slopes(kind, lo, hi, rise, over)
	if slopes.is_empty():
		return
	var wood := ModelKit.paint(RAFTER_WOOD)
	var eaves: Array = [slopes[0]] if kind == "shed" else [slopes[0], slopes[slopes.size() / 2]]
	for s: Array in eaves:
		var e0: Vector3 = s[0]
		var e1: Vector3 = s[1]
		var up: Vector3 = s[3] - s[0]
		var run := Vector2(up.x, up.z).length()
		if run < 0.001 or (-up.x - up.z) <= 0.0:   # (an eave facing away from the camera)
			continue
		var n := maxi(2, roundi(e0.distance_to(e1) / RAFTER_STEP))
		var inward := up * (over / run)
		var down := Vector3(0, -RAFTER_UNDER, 0)
		for k in range(1, n):
			var p := e0.lerp(e1, float(k) / n) + down
			beam(root, p + inward, p - inward.normalized() * 0.01, RAFTER, wood)


## The white X over a stall door's lower leaf (x0..x1, y0..y1, standing at z).
static func stall_x(root: Node3D, x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	var white := ModelKit.paint(Color("#f3eee2"))
	beam(root, Vector3(x0, y0, z), Vector3(x1, y1, z), STALL_X, white)
	beam(root, Vector3(x0, y1, z), Vector3(x1, y0, z), STALL_X, white)


## A square timber `t` thick from `a` to `b`.
static func beam(root: Node3D, a: Vector3, b: Vector3, t: float, mat: Material) -> void:
	var length := a.distance_to(b)
	if length < 0.001:
		return
	var mi := ModelKit.box(root, Vector3(-t / 2.0, -t / 2.0, -length / 2.0), Vector3(t / 2.0, t / 2.0, length / 2.0),
		mat, false)   # (a timber this thin throws no shadow worth drawing it twice for)
	if mi == null:
		return
	var dir := (b - a) / length
	var up := Vector3.UP if absf(dir.y) < 0.99 else Vector3.FORWARD
	mi.transform = Transform3D(Basis.looking_at(dir, up), (a + b) / 2.0)
