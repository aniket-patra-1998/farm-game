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
const WOODEN: Array[String] = ["boards", "planks"]   # the walls the battens and braces go on         # the white X on a stall door's lower leaf: its thickness


static func on(spec: Dictionary) -> bool:
	return str(spec.get("kit", "")) == "timber"


## The walls' craft for the block lo..hi (its walls' top at `top`, under the frieze): battens on the front and the
## right side, the sill board, and on a right side with no windows a framed and X-braced wall.
static func walls(root: Node3D, spec: Dictionary, lo: Vector3, hi: Vector3, top: float, wall: Color, trim: Color,
		bw: float) -> void:
	if str((spec.get("body", {}) as Dictionary).get("walls", "boards")) not in WOODEN:
		return   # (stone or plaster walls take no battens or braces; their roofs still show their rafters)
	var y0 := lo.y + (BuildingModel.PLINTH if lo.y <= 0.0 else 0.0)
	var batten := ModelKit.paint(wall.darkened(BATTEN_DARKER))
	var open := openings(spec, lo, hi, bw)
	var x := lo.x + BATTEN_STEP
	while x < hi.x - BATTEN_STEP * 0.5:
		if not open.any(func(o: Vector2) -> bool: return x > o.x - OPENING_PAD and x < o.y + OPENING_PAD):
			ModelKit.box(root, Vector3(x - BATTEN_W / 2.0, y0, hi.z), Vector3(x + BATTEN_W / 2.0, top, hi.z + BATTEN_OUT),
				batten)
		x += BATTEN_STEP
	var braced := int(spec.get("windows", 0)) == 0
	var z := lo.z + BATTEN_STEP
	while z < hi.z - BATTEN_STEP * 0.5:
		ModelKit.box(root, Vector3(hi.x, y0, z - BATTEN_W / 2.0), Vector3(hi.x + BATTEN_OUT, top, z + BATTEN_W / 2.0),
			batten)
		z += BATTEN_STEP
	var frame := ModelKit.paint(trim)
	ModelKit.box(root, Vector3(lo.x - SILL_OUT, y0, lo.z - SILL_OUT), Vector3(hi.x + SILL_OUT, y0 + SILL_H,
		hi.z + SILL_OUT), frame)
	if braced:
		var panels := maxi(1, roundi((hi.z - lo.z) / PANEL))
		var y1 := top
		var face := hi.x + BRACE_OUT
		for k in panels + 1:
			var at := lerpf(lo.z, hi.z, float(k) / panels)
			if k > 0 and k < panels:
				ModelKit.box(root, Vector3(hi.x, y0, at - POST), Vector3(face, y1, at + POST), frame)
			if k < panels:
				var nxt := lerpf(lo.z, hi.z, float(k + 1) / panels)
				beam(root, Vector3(face, y0 + SILL_H, at + POST), Vector3(face, y1, nxt - POST), BRACE, frame)
				beam(root, Vector3(face, y0 + SILL_H, nxt - POST), Vector3(face, y1, at + POST), BRACE, frame)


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
		mat)
	if mi == null:
		return
	var dir := (b - a) / length
	var up := Vector3.UP if absf(dir.y) < 0.99 else Vector3.FORWARD
	mi.transform = Transform3D(Basis.looking_at(dir, up), (a + b) / 2.0)
