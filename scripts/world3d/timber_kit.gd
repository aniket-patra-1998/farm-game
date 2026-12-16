class_name TimberKit
extends RefCounted
## The craft every building of the new look shares (owner, 15 Dec: the LowPoly_Farm_02 blueprints, "a distinct and
## massive step up" at about the same cost): upright boards of their own tones on the walls, boards down a plank
## roof, a sill board at the walls' foot, X-braced panels on a wall with no windows, rafter ends under the eaves.
## A building takes it with `"kit": "timber"` in data/building_models.json. Only the faces the camera sees (front
## +z, right +x) are dressed: the back two are never in view, and cost nothing. Openings (doors, stall doors) are
## left clear, so an open door shows the dark inside and not a board.

const SILL_H := 0.05           # the sill board at the walls' foot: its height and how far it stands out
const SILL_OUT := 0.014
const PANEL := 0.5             # a braced wall is cut into panels about this wide, a post between each
const POST := 0.02            # half a panel post's width
const BRACE := 0.022           # a brace's thickness
const BRACE_OUT := 0.012        # how proud of the wall the frame stands
const STALL_X := 0.022         # the white X on a stall door's lower leaf: its thickness
const BOARD_W := 0.09           # an upright wall board's width (a batten at each joint, this half wide)..
const BATTEN := 0.004
const PLANK_W := 0.15          # a barn's wall plank's width
const BATTEN_DARK := 0.18      # ..a shade darker than the wall; the corner posts and plate darker still, this half
const FRAME_DARK := 0.3        # wide (and the plate this high)
const CORNER := 0.012
const PLATE := 0.018
const BOARD_GAP := 0.004       # ..the gap either side of it (the wall behind shows dark)..
const BOARD_OUT := 0.008       # ..how proud of the wall it stands..
const BOARD_TONE := 0.05       # how much lighter or darker one board is than the next, at most
const FRONT_HIDDEN: Array[Vector3] = [Vector3.FORWARD, Vector3.DOWN]   # a front plank's back and underside
const SIDE_HIDDEN: Array[Vector3] = [Vector3.LEFT, Vector3.DOWN]       # a right side plank's
const ROOF_BOARD_W := 0.16     # a roof board's width, its thickness, how far it lies over the roof's face,
const ROOF_BOARD_T := 0.014
const ROOF_LIFT := 0.006
const ROOF_RAGGED := 0.01     # how uneven their ends are, and how far off square one may lie (radians)
const ROOF_SKEW := 0.006
const UNDER_HIDDEN: Array[Vector3] = [Vector3.DOWN]                    # a roof board's underside
const WOODEN: Array[String] = ["boards", "planks"]   # the walls the boards and braces go on

const SPINDLE_GAP := 0.05  # a railing's spindles this far apart, each this half wide (too thin to bevel), its rails
const SPINDLE := 0.0035
const RAIL := 0.009


static func on(spec: Dictionary) -> bool:
	return str(spec.get("kit", "")) == "timber"


## Whether the kit's boards cover this building's walls on the faces the camera sees: its wall block can then be
## a plain one (ModelKit.plain_box), its cut edges hidden under the boards anyway.
static func covers(spec: Dictionary) -> bool:
	return on(spec) and str((spec.get("body", {}) as Dictionary).get("walls", "boards")) in WOODEN


## The walls' craft for the block lo..hi (its walls' top at `top`, under the frieze): boards on the front and the
## right side, the sill board, and on a right side with no windows a framed and X-braced wall.
static func walls(root: Node3D, spec: Dictionary, lo: Vector3, hi: Vector3, top: float, wall: Color, trim: Color,
		bw: float) -> void:
	if str((spec.get("body", {}) as Dictionary).get("walls", "boards")) not in WOODEN:
		return   # (stone or plaster walls take no boards or braces; their roofs still show their rafters)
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


## The walls' boards on the two faces of lo..hi the camera sees, the pack's way (owner, 16 Dec: a box per board
## read as Lego): the plain wall with a thin batten at each board's joint, a slim post at each front corner and a
## plate along the top, clear of the doors.
static func wall_boards(root: Node3D, spec: Dictionary, lo: Vector3, hi: Vector3, top: float, wall: Color,
		bw: float) -> void:
	if str((spec.get("body", {}) as Dictionary).get("walls", "boards")) not in WOODEN:
		return
	var y0 := lo.y + (BuildingModel.PLINTH if lo.y <= 0.0 else 0.0)
	var open := openings(spec, lo, hi, bw)
	var frame := ModelKit.paint(wall.darkened(FRAME_DARK))
	if str((spec.get("body", {}) as Dictionary).get("walls", "")) == "planks":
		_planks(root, lo, hi, y0, top, wall, open)   # (a barn's big walls: each plank its own shade, owner 16 Dec)
	else:
		_battens(root, lo, hi, y0, top, ModelKit.paint(wall.darkened(BATTEN_DARK)), open)
	for c: Vector2 in [Vector2(lo.x, hi.z), Vector2(hi.x, hi.z), Vector2(hi.x, lo.z)]:
		ModelKit.bar(root, Vector3(c.x - CORNER, y0, c.y - CORNER), Vector3(c.x + CORNER, top, c.y + CORNER), frame)
	ModelKit.bar(root, Vector3(lo.x, top - PLATE, hi.z), Vector3(hi.x, top, hi.z + CORNER), frame)
	ModelKit.bar(root, Vector3(hi.x, top - PLATE, lo.z), Vector3(hi.x + CORNER, top, hi.z), frame)


## A thin batten at each board's joint over the plain wall, on the faces the camera sees, clear of `open`.
static func _battens(root: Node3D, lo: Vector3, hi: Vector3, y0: float, top: float, batten: Material,
		open: Array[Vector2]) -> void:
	var n := maxi(2, roundi((hi.x - lo.x) / BOARD_W))
	for k in range(1, n):
		var x := lerpf(lo.x, hi.x, float(k) / n)
		if open.any(func(o: Vector2) -> bool: return x > o.x and x < o.y):
			continue
		ModelKit.box(root, Vector3(x - BATTEN, y0, hi.z), Vector3(x + BATTEN, top, hi.z + BOARD_OUT), batten, false)
	n = maxi(2, roundi((hi.z - lo.z) / BOARD_W))
	for k in range(1, n):
		var z := lerpf(lo.z, hi.z, float(k) / n)
		ModelKit.box(root, Vector3(hi.x, y0, z - BATTEN), Vector3(hi.x + BOARD_OUT, top, z + BATTEN), batten, false)


## Wide upright planks over a barn's walls on the faces the camera sees, each its own shade with a hairline gap,
## their tops even, clear of `open`.
static func _planks(root: Node3D, lo: Vector3, hi: Vector3, y0: float, top: float, wall: Color,
		open: Array[Vector2]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(lo) + str(hi))
	var n := maxi(1, roundi((hi.x - lo.x) / PLANK_W))
	var w := (hi.x - lo.x) / n
	for k in n:
		var x := lo.x + w * (k + 0.5)
		if open.any(func(o: Vector2) -> bool: return x + w / 2.0 > o.x and x - w / 2.0 < o.y):
			continue
		ModelKit.faced_box(root, Vector3(x - w / 2.0 + BOARD_GAP, y0, hi.z), Vector3(x + w / 2.0 - BOARD_GAP, top,
			hi.z + BOARD_OUT), ModelKit.paint(_tone(wall, rng)), FRONT_HIDDEN)   # (paints: every plank one draw)
	n = maxi(1, roundi((hi.z - lo.z) / PLANK_W))
	w = (hi.z - lo.z) / n
	for k in n:
		var z := lo.z + w * (k + 0.5)
		ModelKit.faced_box(root, Vector3(hi.x, y0, z - w / 2.0 + BOARD_GAP), Vector3(hi.x + BOARD_OUT, top,
			z + w / 2.0 - BOARD_GAP), ModelKit.paint(_tone(wall, rng)), SIDE_HIDDEN)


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
				Vector3(w / 2.0 - BOARD_GAP, ROOF_BOARD_T / 2.0, long / 2.0), ModelKit.paint(_tone(col, rng)),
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


## The spans along the front (x from, x to) a door or a stall door takes: boards keep clear of them.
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


## A spindle railing from `a` to `b` (on the floor it stands on), `h` high (the pack's porch railings): a rail at
## its foot and one along its top, slim spindles between, every SPINDLE_GAP.
static func balustrade(root: Node3D, a: Vector3, b: Vector3, h: float, mat: Material) -> void:
	var length := a.distance_to(b)
	if length < SPINDLE_GAP:
		return
	for y: float in [0.015, h - RAIL]:
		beam(root, a + Vector3(0, y, 0), b + Vector3(0, y, 0), RAIL * 2.0, mat)
	var n := maxi(1, roundi(length / SPINDLE_GAP))
	for k in range(1, n):
		var at := a.lerp(b, float(k) / n)
		ModelKit.plain_box(root, at + Vector3(-SPINDLE, 0.015, -SPINDLE), at + Vector3(SPINDLE, h - RAIL, SPINDLE), mat)
