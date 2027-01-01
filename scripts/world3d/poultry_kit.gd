class_name PoultryKit
extends RefCounted
## The Poultry Farm, what a full Chicken Coop and a full Duck Pond become together (the owner's layout, 31 Dec):
## the coop and the netted duck lodge at their grandest, a water wheel between them, a lake with an island and two
## bridges.
## Everything follows the water, which only ever runs down:
##   spring in the rocks -> flume -> over the wheel (its axle turns the feed mill on the coop's side) -> the stone race
##   under it -> the lake -> a brook out of the lake's front -> away under a stone arch at the fence.

const WATER := Color("#36c3dc")
const STONE := Color("#a7a195")
const ROCK_HIGH := Color("#e6d9bd")
const ROCK_LOW := Color("#94836c")
const CUTS := 7
const SPECK := 0.03  # a tree's fruit smaller than this is not drawn
const CORNER := 0.97  # how far out a stone's corners reach, of its half size..
const WORN := 0.55  # ..and how round the light falls on it: 0 as cut, 1 as a ball
# the golden goose's cast, for the exporter (goose_statue.py makes it)
const STATUE := "res://tools/parts/goose_statue.glb"
const TIMBER := Color("#9a6a3e")
const PLANK := Color("#c99a66")
const TERRACE := 0.46  # the coop's stone terrace stands this high..
const SHOULDER := 0.8  # ..the hill's shoulders..
const HILL := 1.34  # ..and its top, where the water rises
const YARD := Rect2(0.16, 0.6, 2.28, 2.96)  # the terrace (x and z)
const STAIR := Vector2(1.35, 0.27)  # its steps: their middle (x) and half width..
const STAIR_OUT := 0.62  # ..and how far they come out
const LAKE := Vector3(4.15, 0, 3.95)
const LAKE_AT := [
	[0, 1.5],
	[22, 1.62],
	[45, 1.74],
	[70, 1.62],
	[90, 1.52],
	[112, 1.6],
	[135, 1.7],
	[158, 1.66],
	[180, 1.62],
	[200, 1.5],
	[216, 1.74],
	[230, 1.62],
	[239, 2.1],
	[250, 2.62],
	[268, 2.6],
	[280, 2.2],
	[300, 1.86],
	[320, 1.78],
	[340, 1.58],
	[360, 1.5]
]  # its shore: [degrees round, tiles out]
const ISLE := 0.95
const WELL := 0.4  # the round hole dug out of its middle, to the outside of its kerb
const ISLE_AT := Vector3(4.2, 0, 3.98)
const SHARE := 5.0 / 6.0  # drawn on six tiles, stood on five
const RACE := 2.85  # the race and the wheel over it run along here (x)
const HUB := Vector3(RACE, 0.76, 2.34)
const WHEEL := 0.62
const FLUME := 1.46  # the water's height in the flume, a little over the wheel's top
const FALL_AT := 3.52  # the waterfall's middle (x), and its width
const FALL_WIDE := 0.86
const LODGE_AT := Vector3(5.12, 0, 1.76)
const LODGE_BIG := 1.5  # the lodge against the Duck Pond's own
const DECK := BuildingSpec.LODGE_STILTS * LODGE_BIG  # the duck house's floor
const ARCH := 5.3  # the arch the brook leaves by (z, in the right-hand fence)

static var _foam_mat: StandardMaterial3D = null


static func build(ctx: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	_lift(ctx)
	_hill(root)
	_terrace(root)
	_falls(root)
	_race(root)
	_flume(root)
	_wheel(root)
	_mill(ctx)
	_lodge(ctx)
	_island(root)
	_bridges(root)
	_brook(root, float(ctx["fw"]))
	_nests(ctx)
	_paths(root)
	_feed(root)
	_green(root)
	_lanterns(ctx)
	_bounds(root, float(ctx["fw"]))
	_grove(ctx)
	_nest(root)
	_coop_front(ctx)
	_woods(ctx)


## The coop, already built on the ground, stood on its terrace.
static func _lift(ctx: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	for k in range(int(ctx.get("yard_nodes", 0)), root.get_child_count()):
		(root.get_child(k) as Node3D).position.y += TERRACE
	var up := Vector3(0, TERRACE, 0)
	for key: String in ["upper_lo", "upper_hi"]:
		if ctx.has(key):
			ctx[key] += up
	ctx["top"] = float(ctx.get("top", 0.0)) + TERRACE
	var at: Array = ctx.get("window_at", [])
	for k in at.size():
		if at[k] is Vector3:
			at[k] += up
		elif at[k] is Transform3D:
			at[k] = (at[k] as Transform3D).translated(up)
		elif at[k] is Array and at[k][0] is Vector3:
			at[k][0] += up


## How far the lake's shore is out, `deg` round it, in tiles.
static func reach(deg: float) -> float:
	deg = fposmod(deg, 360.0)
	for k in LAKE_AT.size() - 1:
		if deg <= float(LAKE_AT[k + 1][0]):
			return lerpf(
				float(LAKE_AT[k][1]),
				float(LAKE_AT[k + 1][1]),
				smoothstep(0.0, 1.0, inverse_lerp(float(LAKE_AT[k][0]), float(LAKE_AT[k + 1][0]), deg))
			)
	return float(LAKE_AT[0][1])


## The same all round it, for the pond's own model.
static func shape() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for k in PondModel.SHORE_POINTS:
		out.append(reach(360.0 * k / PondModel.SHORE_POINTS))
	return out


## A place `share` of the way out to the shore, `deg` round the lake.
static func on_shore(deg: float, share := 1.0) -> Vector3:
	return LAKE + Vector3(cos(deg_to_rad(deg)), 0, sin(deg_to_rad(deg))) * reach(deg) * share


## The wooded hill at the back, in two steps: rock faces to the front and the sides, the farm's own grass over them.
static func _hill(root: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var low := [
		Vector2(0.14, 0.14),
		Vector2(0.14, 0.72),
		Vector2(0.9, 0.86),
		Vector2(1.7, 0.98),
		Vector2(2.3, 1.16),
		Vector2(4.35, 1.2),
		Vector2(4.6, 0.98),
		Vector2(5.3, 0.82),
		Vector2(5.86, 0.66),
		Vector2(5.86, 0.14)
	]
	var high := [
		Vector2(2.02, 0.14),
		Vector2(1.98, 0.62),
		Vector2(2.22, 1.02),
		Vector2(2.52, 1.34),
		Vector2(3.1, 1.42),
		Vector2(3.95, 1.42),
		Vector2(4.26, 1.16),
		Vector2(4.5, 0.7),
		Vector2(4.52, 0.14)
	]
	_cliff(st, low, 0.0, SHOULDER, 3)
	_cliff(st, high, 0.0, HILL, 8)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _paint(Color.WHITE)
	root.add_child(mi)
	_turf(root, low, SHOULDER, 4)
	_turf(root, high, HILL, 5)
	# the spring's pool on the top
	var pool := MeshInstance3D.new()
	var brim := PackedFloat32Array()  # (squared off: it reaches the lip along the whole of the fall and the channel)
	for k in PondModel.SHORE_POINTS:
		var a := TAU * k / PondModel.SHORE_POINTS
		brim.append(pow(pow(absf(cos(a)), 4.0) + pow(absf(sin(a)), 4.0), -0.25))
	pool.mesh = PondModel._surface(Vector3(3.36, HILL + 0.035, 1.0), 0.8, 0.45, brim)
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.material_override = ModelKit.pond_water()
	pool.set_meta(ModelKit.KEEP, true)  # (apart from the lake: the lake alone is what the ducks swim on)
	root.add_child(pool)
	var stones := SurfaceTool.new()
	stones.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for k in 24:
		var a := TAU * k / 24.0
		var far := pow(pow(absf(cos(a)), 4.0) + pow(absf(sin(a)), 4.0), -0.25)
		var at := Vector3(3.36 + cos(a) * far * 0.83, HILL + 0.03, 1.0 + sin(a) * far * 0.47)
		if at.z > 1.3:
			continue
		var big := rng.randf_range(0.1, 0.14) * (1.35 if at.z < 0.7 else 1.0)
		_boulder(
			stones,
			Transform3D(Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)), at),
			Vector3(big, big * 0.8, big * 0.85),
			k + 40
		)
	# (either side of the channel and of the fall, holding the water in; and at the ends of the fall's ledge)
	for row: Array in [
		[2.62, HILL + 0.03, 1.42, 0.12],
		[3.05, HILL + 0.03, 1.47, 0.08],
		[4.02, HILL + 0.03, 1.42, 0.13],
		[FALL_AT - 0.47, 0.72, 1.62, 0.12],
		[FALL_AT + 0.48, 0.72, 1.6, 0.15],
		[FALL_AT + 0.5, 0.42, 1.62, 0.17],
		[FALL_AT - 0.48, 0.36, 1.6, 0.12]
	]:
		_boulder(
			stones,
			Transform3D(Basis.from_euler(Vector3(0, float(row[0]) * 7.0, 0)), Vector3(row[0], row[1], row[2])),
			Vector3.ONE * float(row[3]),
			int(float(row[0]) * 17.0) + int(float(row[1]) * 9.0)
		)
	var rim := MeshInstance3D.new()
	rim.mesh = stones.commit()
	rim.material_override = _paint(Color.WHITE)
	root.add_child(rim)
	stones = SurfaceTool.new()
	stones.begin(Mesh.PRIMITIVE_TRIANGLES)
	# rocks at the feet of the falls, and here and there along the hill's foot and the shore
	for row: Array in [
		[2.99, 0.03, 1.62, 0.13],
		[4.08, 0.04, 1.6, 0.17],
		[4.24, 0.02, 1.78, 0.1],
		[3.12, 0.02, 1.78, 0.08],
		[3.92, 0.02, 1.74, 0.07],
		[2.42, 0.03, 4.72, 0.12],
		[2.32, 0.02, 4.9, 0.08],
		[5.72, 0.03, 3.05, 0.13],
		[5.8, 0.02, 3.24, 0.08],
		[3.42, 0.02, 5.6, 0.09],
		[5.76, 0.03, 4.55, 0.1]
	]:
		_boulder(
			stones,
			Transform3D(Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)), Vector3(row[0], row[1], row[2])),
			Vector3(row[3], float(row[3]) * 0.75, float(row[3]) * 0.85),
			int(float(row[0]) * 31.0)
		)
	var rocks := MeshInstance3D.new()
	rocks.mesh = stones.commit()
	rocks.material_override = _paint(Color.WHITE)
	root.add_child(rocks)


## A rock face round the outline `pts` (from its back left corner round the front to its back right one), of
## chiselled blocks
## standing in and out of each other, darker toward the foot.
static func _cliff(st: SurfaceTool, pts: Array, y0: float, y1: float, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var line: Array = _along(pts, 0.23)
	for k in line.size() - 1:
		var a: Vector2 = line[k]
		var b: Vector2 = line[k + 1]
		var d := (b - a).normalized()
		var out := Vector2(-d.y, d.x)
		var rows := maxi(2, roundi((y1 - y0) / 0.4))
		var split: Array = [y0]
		for j in range(1, rows):
			split.append(lerpf(y0, y1, (j + rng.randf_range(-0.28, 0.28)) / rows))
		split.append(y1)
		for j in rows:
			var foot := 0.075 * (1.0 - float(j) / rows) + rng.randf_range(-0.03, 0.07)
			var top: float = split[j + 1] + (0.02 if j < rows - 1 else -0.05)
			_block(st, a - d * 0.03, b + d * 0.03, out, foot, split[j], top, rng, float(j + 0.5) / rows)


## One chiselled block of a rock face, from `a` to `b` and `far` out of it.
static func _block(
	st: SurfaceTool,
	a: Vector2,
	b: Vector2,
	out: Vector2,
	far: float,
	y0: float,
	y1: float,
	rng: RandomNumberGenerator,
	up: float
) -> void:
	var v: Array[Vector3] = []
	for y: float in [y0, y1]:
		var lean := 0.0 if y == y0 else -0.03
		for p: Array in [[a, -0.16], [b, -0.16], [b, far + lean], [a, far + lean]]:
			var q: Vector2 = (
				p[0] + out * (float(p[1]) + (rng.randf_range(-0.025, 0.025) if float(p[1]) > -0.1 else 0.0))
			)
			v.append(Vector3(q.x, y + (rng.randf_range(-0.03, 0.03) if y == y1 else 0.0), q.y))
	var cut := 0.055  # (its upper front edge chamfered)
	var e := Vector3(out.x, 0, out.y) * cut
	var c6 := v[6] - Vector3(0, cut, 0)
	var c7 := v[7] - Vector3(0, cut, 0)
	var tone := ROCK_LOW.lerp(ROCK_HIGH, clampf(up * 0.7 + rng.randf_range(-0.2, 0.42), 0.0, 1.0))
	if rng.randf() < 0.3:  # (moss)
		tone = tone.lerp(Color("#6f8a3e"), 0.45)
	for face: Array in [
		[[v[3], v[2], c6, c7], 0.0],
		[[c7, c6, v[6] - e, v[7] - e], 0.16],
		[[v[7] - e, v[6] - e, v[5], v[4]], 0.1],
		[[v[0], v[3], c7, v[4]], -0.08],
		[[v[2], v[1], v[5], c6], -0.04]
	]:
		var q: Array = face[0]
		var col := tone.lightened(float(face[1])) if float(face[1]) > 0.0 else tone.darkened(-float(face[1]))
		for tri: Array in [[0, 2, 1], [0, 3, 2]]:
			for i: int in tri:
				st.set_smooth_group(-1)
				st.set_color(col)
				st.add_vertex(q[i])


## `pts` as a line of points about `every` apart.
static func _along(pts: Array, every: float) -> Array:
	var out: Array = []
	for k in pts.size() - 1:
		var n := maxi(1, roundi((pts[k] as Vector2).distance_to(pts[k + 1]) / every))
		for i in n:
			out.append((pts[k] as Vector2).lerp(pts[k + 1], float(i) / n))
	out.append(pts[-1])
	return out


## The farm's grass over a step of the hill, hanging a little over its edge.
static func _turf(root: Node3D, pts: Array, y: float, sd: int, holed := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var line: Array = _along(pts, 0.1)
	var rim := PackedVector2Array()
	var drop := PackedFloat32Array()
	for k in line.size():
		var d: Vector2 = (
			((line[mini(k + 1, line.size() - 1)] as Vector2) - (line[maxi(k - 1, 0)] as Vector2)).normalized()
		)
		rim.append(
			(line[k] as Vector2) + Vector2(-d.y, d.x) * ((0.13 if y > 0.3 else 0.075) + rng.randf_range(-0.015, 0.02))
		)
		var hang := rng.randf_range(0.03, 0.075) if k % 2 == 0 else rng.randf_range(0.09, 0.16)
		drop.append(hang if y > 0.3 else hang * 0.45)
	if (pts[0] as Vector2).distance_to(pts[-1]) < 0.001:  # (a ring: it meets itself)
		rim[-1] = rim[0]
		drop[-1] = drop[0]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.set_uv(Vector2.ZERO)
	var tris := Geometry2D.triangulate_polygon(rim if rim[0] != rim[-1] else rim.slice(0, -1))
	if holed:  # (a ring of grass: the island round its well)
		tris = PackedInt32Array()
		for k in rim.size() - 1:
			var mid := Vector2(ISLE_AT.x, ISLE_AT.z)
			var in_a := mid + (rim[k] - mid).normalized() * (WELL - 0.02)
			var in_b := mid + (rim[k + 1] - mid).normalized() * (WELL - 0.02)
			var quad: Array[Vector2] = [rim[k], rim[k + 1], in_b, rim[k], in_b, in_a]
			if (rim[k + 1] - rim[k]).cross(in_b - rim[k]) < 0.0:
				quad = [rim[k], in_b, rim[k + 1], rim[k], in_a, in_b]
			for q in quad:
				st.add_vertex(Vector3(q.x, y + 0.012, q.y))
	for i in tris:
		st.add_vertex(Vector3(rim[i].x, y + 0.012, rim[i].y))
	for k in rim.size() - 1:
		var a := Vector3(rim[k].x, y + 0.012, rim[k].y)
		var b := Vector3(rim[k + 1].x, y + 0.012, rim[k + 1].y)
		var a2 := a - Vector3(0, drop[k], 0)
		var b2 := b - Vector3(0, drop[k + 1], 0)
		for v: Vector3 in [a, b2, b, a, a2, b2]:
			st.add_vertex(v)
	st.index()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = ModelKit.yard_material()
	root.add_child(mi)


## The coop's terrace: a wall of dressed stone with a pale cap, its floor the farm's grass, and broad steps down to
## the yard.
static func _terrace(root: Node3D) -> void:
	var stone := ModelKit.surface(STONE, "stone", 0.22)
	var cap := _paint(STONE.lightened(0.3))
	var lo := Vector3(YARD.position.x, 0, YARD.position.y)
	var hi := Vector3(YARD.end.x, TERRACE, YARD.end.y)
	ModelKit.box(root, lo, hi - Vector3(0, 0.01, 0), stone)
	var turf := MeshInstance3D.new()
	var top := PlaneMesh.new()
	top.size = Vector2(YARD.size.x - 0.1, YARD.size.y - 0.1)
	turf.mesh = top
	turf.position = Vector3((lo.x + hi.x) / 2.0, TERRACE + 0.006, (lo.z + hi.z) / 2.0)
	turf.material_override = ModelKit.yard_material()
	root.add_child(turf)
	var x0 := STAIR.x - STAIR.y
	var x1 := STAIR.x + STAIR.y
	# (the front's cap, open at the steps)
	for run: Array in [[lo.x - 0.03, x0 - 0.09, hi.z], [x1 + 0.09, hi.x + 0.03, hi.z]]:
		ModelKit.box(
			root, Vector3(run[0], TERRACE - 0.01, hi.z - 0.08), Vector3(run[1], TERRACE + 0.05, hi.z + 0.035), cap
		)
	ModelKit.box(
		root,
		Vector3(hi.x - 0.08, TERRACE - 0.01, HUB.z + 0.36),
		Vector3(hi.x + 0.035, TERRACE + 0.05, hi.z + 0.035),
		cap
	)
	ModelKit.box(
		root, Vector3(lo.x - 0.035, TERRACE - 0.01, 0.75), Vector3(lo.x + 0.08, TERRACE + 0.05, hi.z + 0.035), cap
	)  # (its left side)
	ModelKit.box(
		root, Vector3(x0 - 0.02, TERRACE - 0.02, hi.z - 0.11), Vector3(x1 + 0.02, TERRACE + 0.014, hi.z + 0.02), cap
	)  # (the top step's sill)
	var n := 5
	for k in n:
		var y := TERRACE * float(n - k) / (n + 1)
		var z := hi.z + STAIR_OUT * k / n
		ModelKit.box(root, Vector3(x0, 0, z - 0.02), Vector3(x1, y, z + STAIR_OUT / n), stone)
		ModelKit.box(root, Vector3(x0, y - 0.022, z - 0.02), Vector3(x1, y + 0.004, z + STAIR_OUT / n + 0.014), cap)
	for x: float in [x0 - 0.05, x1 + 0.05]:  # (a low wall down either side, a pillar at its foot)
		for k in n:
			var y := TERRACE * float(n - k) / (n + 1) + 0.09
			var z := hi.z + STAIR_OUT * k / n
			ModelKit.box(root, Vector3(x - 0.045, 0, z), Vector3(x + 0.045, y, z + STAIR_OUT / n), stone, false)
			ModelKit.box(
				root,
				Vector3(x - 0.055, y, z - 0.004),
				Vector3(x + 0.055, y + 0.025, z + STAIR_OUT / n + 0.004),
				cap,
				false
			)
		for at: Array in [[hi.z + STAIR_OUT + 0.03, 0.0, 0.2], [hi.z - 0.02, TERRACE, 0.2]]:
			ModelKit.box(
				root, Vector3(x - 0.07, 0, at[0] - 0.07), Vector3(x + 0.07, at[1] + at[2], at[0] + 0.07), stone
			)
			ModelKit.box(
				root,
				Vector3(x - 0.085, at[1] + at[2], at[0] - 0.085),
				Vector3(x + 0.085, at[1] + at[2] + 0.035, at[0] + 0.085),
				cap
			)


## The waterfall beside the flume: over the hill's lip, onto a ledge halfway, and down into the lake.
static func _falls(root: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: Array in [
		[-0.34, 0.62, 1.5, 0.2],
		[-0.05, 0.6, 1.52, 0.22],
		[0.27, 0.62, 1.5, 0.21],
		[-0.2, 0.28, 1.5, 0.26],
		[0.2, 0.26, 1.52, 0.27]
	]:
		_boulder(
			st,
			Transform3D(
				Basis.from_euler(Vector3(0, float(row[0]) * 5.0, 0)), Vector3(FALL_AT + float(row[0]), row[1], row[2])
			),
			Vector3(row[3], 0.2, 0.16),
			int(float(row[0]) * 100.0) + 80
		)
	var ledge := MeshInstance3D.new()
	ledge.mesh = st.commit()
	ledge.material_override = _paint(Color.WHITE)
	root.add_child(ledge)
	var upper := [
		Vector3(FALL_AT, HILL + 0.066, 1.4),
		Vector3(FALL_AT, HILL + 0.066, 1.5),
		Vector3(FALL_AT, HILL + 0.05, 1.57),
		Vector3(FALL_AT, HILL - 0.01, 1.62),
		Vector3(FALL_AT, HILL - 0.2, 1.65),
		Vector3(FALL_AT, 0.8, 1.68)
	]
	var lower := [
		Vector3(FALL_AT, 0.83, 1.6),
		Vector3(FALL_AT, 0.82, 1.72),
		Vector3(FALL_AT, 0.77, 1.78),
		Vector3(FALL_AT, 0.62, 1.82),
		Vector3(FALL_AT, 0.3, 1.85),
		Vector3(FALL_AT, 0.02, 1.87)
	]
	for part: Array in [[upper, FALL_WIDE * 0.92], [lower, FALL_WIDE]]:
		var back: Array = []
		for p: Vector3 in part[0]:
			back.append(p - Vector3(0, 0.005, 0.01))
		_solid(root, back, float(part[1]) * 0.97)
		_sheet(root, part[0], Vector3(1, 0, 0), part[1], 0.5)
	var foam := _foam()
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	for row: Array in [
		[0.83, 1.74, FALL_WIDE * 0.44, 13, 0.042, FALL_AT],
		[0.045, 1.93, FALL_WIDE * 0.5, 17, 0.07, FALL_AT],
		[0.045, 3.12, 0.14, 6, 0.045, RACE]
	]:  # (all along where it lands)
		for k in int(row[3]):
			var r := float(row[4]) * rng.randf_range(0.75, 1.15)
			_bead(
				root,
				Vector3(
					float(row[5]) + lerpf(-1.0, 1.0, k / (float(row[3]) - 1.0)) * float(row[2]),
					row[0],
					float(row[1]) + rng.randf_range(-0.02, 0.035)
				),
				r,
				foam,
				Vector3(1.15, 0.6, 1.0),
				8,
				3
			)
	DecorMotion.landing(root, Vector3(FALL_AT, 0, 2.02), [[0.05, 0.16, 0.62]])


## White water: a mark for `_gather`, which draws it with the falls.
static func _foam() -> Material:
	if _foam_mat == null:
		_foam_mat = StandardMaterial3D.new()
	return _foam_mat


## The whole model built (its pond and all): the loose parts that share a look each made one mesh: what falls, runs and
## foams; the pools of light; the painted flowers; and all its leaves.
static func gather(root: Node3D) -> void:
	var blooms := Node3D.new()
	for n: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):  # not-ui
		if n.mesh == null:
			continue
		for k in n.mesh.get_surface_count():
			# (its bushes rustle as its trees do: one mesh of leaves)
			if ModelKit.is_leaves(n.get_active_material(k)):
				n.set_surface_override_material(k, ModelKit.built_crown())
				n.material_override = null
		var first := n.get_active_material(0)
		if first != null and first.resource_name.begins_with(ModelKit.LIVE_BLOOM):
			var at := ModelKit.relative(root, n)
			n.get_parent().remove_child(n)
			n.transform = at
			n.remove_meta(ModelKit.KEEP)
			blooms.add_child(n)
	var bed := ModelKit.bake(blooms)
	for n: MeshInstance3D in bed.get_children():
		bed.remove_child(n)
		n.set_meta(ModelKit.KEEP, true)
		root.add_child(n)
	bed.free()
	var water := SurfaceTool.new()
	var lights := SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	lights.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in root.get_children():
		var mi := c as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var mat := mi.get_active_material(0) as Material
		if mi.material_override != null:
			mat = mi.material_override
		var falls := (
			mat is ShaderMaterial and (mat as ShaderMaterial).shader.resource_path == DecorMotion.FALLS_SHADER
		)
		if mat == ModelKit.pond_water():  # (the lake: a piece of its own, never stuck to a wall's mesh)
			mi.set_meta(ModelKit.KEEP, true)
		if not falls and mat != _foam_mat and mat != ModelKit.glow_material():
			continue
		var into := lights if mat == ModelKit.glow_material() else water
		var kind := (
			3.0
			if mat == _foam_mat
			else (2.0 if falls and (mat as ShaderMaterial).get_shader_parameter("rings") == true else 1.0)
		)
		var arrays := mi.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: Variant = arrays[Mesh.ARRAY_INDEX]
		var eye := PaintedCrops.facing().z
		var order: Array = Array(index) if index != null else range(points.size())
		if kind == 3.0:  # (a ball's far half is never seen)
			var near := []
			for t in range(0, order.size(), 3):
				var p := [order[t], order[t + 1], order[t + 2]].map(
					func(n: int) -> Vector3: return mi.transform * points[n]
				)
				if (p[2] - p[0]).cross(p[1] - p[0]).dot(eye) > 0.0:
					near.append_array(order.slice(t, t + 3))
			order = near
		for k: int in order:
			into.set_normal((mi.transform.basis * (arrays[Mesh.ARRAY_NORMAL][k] as Vector3)).normalized())
			into.set_uv(arrays[Mesh.ARRAY_TEX_UV][k])
			if into == water:
				into.set_uv2(Vector2(kind, 0.0))
			into.add_vertex(mi.transform * points[k])
		root.remove_child(c)
		c.free()
	for made: Array in [[water, DecorMotion.falling(), 1], [lights, ModelKit.glow_material(), ModelKit.NIGHT_LAYER]]:
		(made[0] as SurfaceTool).index()
		var mi := MeshInstance3D.new()
		mi.mesh = (made[0] as SurfaceTool).commit()
		mi.material_override = made[1]
		mi.layers = made[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta(ModelKit.KEEP, true)
		root.add_child(mi)


## Its wood: every tree stands built into it, so all their leaves are one mesh, and their trunks part of its walls.
## (What
## falls from them, TreeLife asks the record: ZooKit.trees_of.)
static func _woods(ctx: Dictionary) -> void:
	var s: Dictionary = ctx["spec"]
	var was := ModelKit.detail
	ModelKit.detail = ZooKit.WOOD_DETAIL
	for row: Array in ZooKit.of(s, "zoo_wood")["trees"]:
		var how: Dictionary = s["wood"][row[2]]
		var tree := Node3D.new()
		TreeSpec.builder().build_at(
			tree,
			Vector3.ZERO,
			ZooKit._kind_of(how),
			float(how["size"]),
			false,
			int(how["turn"]),
			false,
			Color.html(str(how["leaf"])),
			0,
			true
		)
		for speck: MeshInstance3D in tree.find_children("*", "MeshInstance3D", true, false):  # not-ui
			if speck.mesh is SphereMesh and (speck.mesh as SphereMesh).radius < SPECK:  # (cherries of a pixel or two)
				speck.get_parent().remove_child(speck)
				speck.free()
		tree.position = Vector3(float(row[0]), float(row[3]), float(row[1]))
		tree.set_meta(SpaceFit.OVERHANGS, true)
		_shrink_cards(tree)
		(ctx["root"] as Node3D).add_child(tree)
	ModelKit.detail = was


## A solid sheet of water behind the running strands.
static func _solid(root: Node3D, pts: Array, wide: float, inside := Vector3.INF) -> void:
	for k in pts.size() - 1:
		var a: Vector3 = pts[k]
		var b: Vector3 = pts[k + 1]
		var s := Vector3(wide / 2.0, 0, 0)
		ModelKit.faces(
			root,
			[[a - s, a + s, b + s, b - s]],
			inside if inside != Vector3.INF else (a + b) / 2.0 - Vector3(0, 0.3, 0.3),
			_paint(Color("#7fcbe8"), 0.5)
		)


## The stone race the wheel stands in, from the rocks to the lake: two low walls and the water between them.
static func _race(root: Node3D) -> void:
	var stone := ModelKit.surface(STONE, "stone", 0.2)
	var cap := _paint(STONE.lightened(0.22))
	var z0 := 1.6
	var z1 := 2.96
	for s: float in [-1.0, 1.0]:
		var x := RACE + 0.235 * s
		ModelKit.box(root, Vector3(x - 0.05, 0, z0), Vector3(x + 0.05, 0.2, z1), stone)
		ModelKit.box(root, Vector3(x - 0.062, 0.2, z0 - 0.01), Vector3(x + 0.062, 0.232, z1 + 0.012), cap)
	ModelKit.box(root, Vector3(RACE - 0.29, 0, z0 - 0.06), Vector3(RACE + 0.29, 0.232, z0 + 0.04), stone)
	ModelKit.box(root, Vector3(RACE - 0.19, 0, z0), Vector3(RACE + 0.19, 0.07, z1 + 0.16), _paint(WATER, 0.5), false)
	_sheet(
		root,
		[
			Vector3(RACE, 0.075, 2.0),
			Vector3(RACE, 0.075, 2.8),
			Vector3(RACE, 0.074, z1 + 0.14),
			Vector3(RACE, 0.02, z1 + 0.22)
		],
		Vector3(1, 0, 0),
		0.34
	)
	DecorMotion.landing(root, Vector3(RACE + 0.03, 0, z1 + 0.36), [[0.05, 0.07, 0.3]])


## The flume: a plank trough on a trestle standing on the race's walls, from the spring's pool to the top of the wheel.
static func _flume(root: Node3D) -> void:
	var wood := _paint(TIMBER)
	var from := 1.4
	var to := HUB.z - 0.06
	ModelKit.box(
		root, Vector3(RACE - 0.13, FLUME - 0.07, from), Vector3(RACE + 0.13, FLUME - 0.04, to), _paint(PLANK)
	)
	for s: float in [-1.0, 1.0]:  # (its end held by a strut from the trestle)
		TimberKit.beam(
			root, Vector3(RACE + 0.17 * s, 0.95, 1.78), Vector3(RACE + 0.13 * s, FLUME - 0.06, 2.12), 0.035, wood
		)
		ModelKit.box(
			root,
			Vector3(RACE + 0.13 * s - 0.014, FLUME - 0.075, from),
			Vector3(RACE + 0.13 * s + 0.014, FLUME + 0.045, to),
			_paint(PLANK)
		)
	ModelKit.box(
		root, Vector3(RACE - 0.116, FLUME - 0.04, from), Vector3(RACE + 0.116, FLUME, to), _paint(WATER, 0.5), false
	)
	for z: float in [1.78]:
		for s: float in [-1.0, 1.0]:
			TimberKit.beam(
				root, Vector3(RACE + 0.235 * s, 0.23, z), Vector3(RACE + 0.12 * s, FLUME - 0.07, z), 0.045, wood
			)
		TimberKit.beam(
			root, Vector3(RACE - 0.19, FLUME - 0.095, z), Vector3(RACE + 0.19, FLUME - 0.095, z), 0.045, wood
		)
	# out of the pool, along the trough, onto the wheel and down with its buckets into the race: one unbroken run
	var run: Array = [
		Vector3(RACE, HILL + 0.066, 1.34),
		Vector3(RACE, FLUME + 0.01, 1.42),
		Vector3(RACE, FLUME + 0.008, 1.8),
		Vector3(RACE, FLUME + 0.006, to - 0.02),
		Vector3(RACE, FLUME - 0.012, to + 0.06)
	]
	for k in 16:
		var a := deg_to_rad(lerpf(82.0, -62.0, k / 15.0))
		run.append(HUB + Vector3(0, sin(a), cos(a)) * (WHEEL + 0.014))
	run.append(Vector3(RACE, 0.085, HUB.z + WHEEL * 0.5 + 0.1))
	var under: Array = []
	for k in range(4, run.size()):
		under.append((run[k] as Vector3) + (HUB - (run[k] as Vector3)).normalized() * 0.022)
	_solid(root, under, 0.165, HUB)
	_sheet(root, run, Vector3(1, 0, 0), 0.18)


## The wheel, turned by the water's weight in its buckets: down on the lake's side, so what it spills runs on that way.
static func _wheel(root: Node3D) -> void:
	var wood := _paint(TIMBER)
	var pale := _paint(PLANK)
	var wheel := Node3D.new()
	for s: float in [-0.1, 0.1]:
		for ring: Array in [[WHEEL, WHEEL - 0.05], [WHEEL - 0.12, WHEEL - 0.145]]:
			var sides := 28
			for k in sides:
				var a0 := TAU * k / sides
				var a1 := TAU * (k + 1) / sides
				var q: Array = []
				for c: Array in [[a0, ring[0]], [a1, ring[0]], [a1, ring[1]], [a0, ring[1]]]:
					q.append(Vector3(cos(c[0]) * c[1], 0, sin(c[0]) * c[1]))
				var up := Vector3(0, 0.014, 0)
				var at := Vector3(0, s, 0)
				var mid: Vector3 = at + (q[0] + q[2]) / 2.0
				ModelKit.faces(
					wheel,
					[
						[q[0] + at + up, q[1] + at + up, q[2] + at + up, q[3] + at + up],
						[q[0] + at - up, q[1] + at - up, q[2] + at - up, q[3] + at - up],
						[q[0] + at + up, q[1] + at + up, q[1] + at - up, q[0] + at - up],
						[q[3] + at + up, q[2] + at + up, q[2] + at - up, q[3] + at - up]
					],
					mid,
					wood
				)
		for k in 8:
			var a := TAU * k / 8.0
			var d := Vector3(cos(a), 0, sin(a))
			TimberKit.beam(wheel, d * 0.05 + Vector3(0, s, 0), d * (WHEEL - 0.03) + Vector3(0, s, 0), 0.032, wood)
	for k in 16:  # (buckets: a floor and a slanting lip)
		var a := TAU * k / 16.0
		var d := Vector3(cos(a), 0, sin(a))
		var on := Vector3(-sin(a), 0, cos(a))
		var p := d * (WHEEL - 0.13)
		var q := d * (WHEEL - 0.075) + on * 0.012
		var r := d * (WHEEL + 0.005) + on * 0.055
		for pair: Array in [[p, q], [q, r]]:
			var e := Vector3(0, 0.094, 0)
			for side: float in [1.0, -1.0]:
				ModelKit.faces(
					wheel,
					[[pair[0] - e, pair[1] - e, pair[1] + e, pair[0] + e]],
					(pair[0] + pair[1]) / 2.0 + on * side,
					pale
				)
	# (its upright along the axle)
	_turning(root, wheel, "spin_115_mill", Transform3D(Basis.from_euler(Vector3(0, 0, -PI / 2.0)), HUB))
	var axle := ModelKit.cylinder(root, Vector3.ZERO, 0.04, 0.52, wood, -1.0, 12)
	axle.position = HUB + Vector3(-0.06, 0, 0)
	axle.rotation.z = PI / 2.0
	var boss := ModelKit.cylinder(root, Vector3.ZERO, 0.075, 0.25, _paint(Color("#4a4a4e"), 0.3), -1.0, 14)
	boss.position = HUB
	boss.rotation.z = PI / 2.0
	# the outer bearing: an A-frame on the race's wall
	for s: float in [-1.0, 1.0]:
		TimberKit.beam(root, HUB + Vector3(0.21, 0, 0), Vector3(RACE + 0.235, 0.23, HUB.z + 0.2 * s), 0.045, wood)


## `made` as one mesh that turns (DecorMotion.SPIN: its name carries how fast), standing at `xf`. What never comes
## round to
## the farm's eye (the wheel's far side) is left out.
static func _turning(root: Node3D, made: Node3D, named: String, xf: Transform3D) -> void:
	for n: MeshInstance3D in made.find_children("*", "MeshInstance3D", true, false):  # not-ui
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var turns := ModelKit.bake(made)
	turns.name = named
	turns.transform = xf
	turns.set_meta(ModelKit.KEEP, true)
	var eye := xf.basis.inverse() * PaintedCrops.facing().z
	var round_it := Vector2(eye.x, eye.z).length()
	for c: MeshInstance3D in turns.get_children():
		c.set_meta(ModelKit.KEEP, true)
		var arrays := c.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for t in range(0, index.size(), 3):
			var way := (
				(points[index[t + 2]] - points[index[t]]).cross(points[index[t + 1]] - points[index[t]]).normalized()
			)
			if way.y * eye.y + Vector2(way.x, way.z).length() * round_it > 0.0:
				kept.append_array(index.slice(t, t + 3))
		arrays[Mesh.ARRAY_INDEX] = kept
		var mat := c.mesh.surface_get_material(0)
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, mat)
		c.mesh = mesh
	root.add_child(turns)


## The feed mill: a low stone room against the coop's side; the wheel's axle turns its stones.
static func _mill(ctx: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var hi: Vector3 = ctx["hi"]
	var a := Vector3(hi.x, 0, HUB.z - 0.44)
	var b := Vector3(RACE - 0.29, TERRACE + 0.6, HUB.z + 0.3)
	ModelKit.box(root, a, b, ModelKit.surface(STONE, "stone", 0.25))
	var trim := _paint(Color("#b8402f"))
	var x0 := a.x
	var x1 := b.x + 0.06
	var z0 := a.z - 0.06
	var z1 := b.z + 0.07
	var y0 := b.y + 0.24
	var y1 := b.y - 0.01
	var core := Vector3((x0 + x1) / 2.0, b.y - 0.2, (z0 + z1) / 2.0)
	ModelKit.faces(
		root,
		[[Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0)]],
		core,
		ModelKit.surface(Color("#c9452f"), "shingles", 0.0)
	)
	ModelKit.faces(
		root,
		[
			[Vector3(x0, y0 - 0.04, z1), Vector3(x0, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1 - 0.04, z1)],
			[Vector3(x1, y1 - 0.04, z0), Vector3(x1, y1 - 0.04, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0)]
		],
		core,
		_paint(BuildingDress.GOLD)
	)
	ModelKit.faces(
		root,
		[[Vector3(x0, b.y, b.z), Vector3(b.x, b.y, b.z), Vector3(x0, y0 - 0.03, b.z)]],
		core,
		ModelKit.surface(Color("#f2e4c4"), "boards", 0.0)
	)
	for k in range(1, 7):  # (its rows of tiles)
		var t := k / 7.0
		TimberKit.beam(
			root,
			Vector3(lerpf(x0, x1, t), lerpf(y0, y1, t) + 0.004, z0),
			Vector3(lerpf(x0, x1, t), lerpf(y0, y1, t) + 0.004, z1),
			0.016,
			_paint(Color("#a5321f"))
		)
	# its door, with a feed sack at it
	var mid := (a.x + b.x) / 2.0 - 0.02
	ModelKit.box(root, Vector3(mid - 0.1, TERRACE, b.z), Vector3(mid + 0.1, TERRACE + 0.44, b.z + 0.014), trim)
	ModelKit.box(
		root,
		Vector3(mid - 0.08, TERRACE, b.z),
		Vector3(mid + 0.08, TERRACE + 0.42, b.z + 0.02),
		ModelKit.surface(PLANK, "boards", 0.0)
	)


## The duck lodge, the Duck Pond's own at its biggest, half as big again.
static func _lodge(ctx: Dictionary) -> void:
	var hold := Node3D.new()
	(ctx["root"] as Node3D).add_child(hold)
	hold.position = LODGE_AT
	hold.scale = Vector3.ONE * LODGE_BIG
	var own := ctx.duplicate()
	own["root"] = hold
	own.erase("bridge_end")
	own["window_at"] = []
	# (the coop's own walls and trim)
	own["lodge_walls"] = Color.html(str((ctx["spec"] as Dictionary).get("lodge_walls", "#e9e6da")))
	own["lodge_trim"] = Color.html(str((ctx["spec"] as Dictionary).get("lodge_trim", "#a81f1f")))
	own["onto_bridge"] = true  # (its door leads onto the bridge: no ramp)
	own.erase("top")
	BuildingModel._duck_lodge(own, {"type": "duck_lodge", "at": [0.0, 0.0], "storeys": 2})
	var plot := deck()
	var front := entrance().z - 0.02  # (the house on a stone footing on the bank, only its deck over the water)
	ModelKit.box(
		ctx["root"],
		Vector3(plot.position.x + 0.02, 0, plot.position.y + 0.02),
		Vector3(plot.end.x - 0.012, DECK - 0.05, front),
		ModelKit.surface(STONE, "stone", 0.2)
	)
	ctx["lodge_top"] = float(own["top"]) * LODGE_BIG
	_entrance(ctx)


static func _island(root: Node3D) -> void:
	var ring: Array = []
	for k in 41:
		var a := -TAU * k / 40.0
		ring.append(Vector2(ISLE_AT.x + cos(a) * (ISLE - 0.05), ISLE_AT.z + sin(a) * (ISLE - 0.05)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 40:
		var a := TAU * k / 40.0
		_boulder(
			st,
			Transform3D(
				Basis.from_euler(Vector3(0, a * 3.0, 0)),
				ISLE_AT + Vector3(cos(a) * (ISLE + 0.01), 0.015, sin(a) * (ISLE + 0.01))
			),
			Vector3(0.12, 0.075 + 0.015 * (k % 3), 0.11),
			k + 60
		)
	var rocks := MeshInstance3D.new()
	rocks.mesh = st.commit()
	rocks.material_override = _paint(Color.WHITE)
	root.add_child(rocks)
	_turf(root, ring, 0.09, 6, true)


## The two bridges, one walk from the coop's yard over the island into the duck house: each [its bank end, its
## island end, its rise].
static func ways() -> Array:
	var bank := on_shore(180.0, 1.1) + Vector3(0, BuildingModel.LANDING_HIGH, 0)
	var door := deck()
	var out: Array = []
	for from: Vector3 in [bank, Vector3(entrance().x, DECK, door.end.y)]:
		var d := Vector3(from.x - ISLE_AT.x, 0, from.z - ISLE_AT.z).normalized()
		var to := ISLE_AT + d * (ISLE - 0.04) + Vector3(0, 0.085, 0)
		out.append([from, to, (0.14 if from == bank else 0.1) * from.distance_to(to)])
	return out


## The middle of the duck house's doorway, on its deck.
static func entrance() -> Vector3:
	var half := BuildingSpec.LODGE
	return Vector3(
		LODGE_AT.x + (DuckLodge.DOOR_BAY / 2.0 - half.x) * LODGE_BIG,
		DECK,
		LODGE_AT.z + (DuckLodge.DEPTH * 2.0 - 1.0) * half.z * LODGE_BIG
	)


## A porch before a door at `at`: two posts, a steep little gable between them edged in gold, a lamp under it.
## `over` half its
## width, its eaves `high`, `deep` out from the wall, its peak `rise` over them.
static func _porch(root: Node3D, at: Vector3, over: float, high: float, deep: float, rise: float) -> void:
	var x := at.x
	var z := at.z
	var red := _paint(Color("#a81f1f"))
	var out := z + deep
	var eave := at.y + high
	var top := eave + rise
	for s: float in [-1.0, 1.0]:
		ModelKit.box(
			root,
			Vector3(x + s * (over - 0.035) - 0.016, at.y, out - 0.045),
			Vector3(x + s * (over - 0.035) + 0.016, eave, out - 0.013),
			red
		)
		TimberKit.beam(
			root,
			Vector3(x + s * (over - 0.035), eave - 0.09, out - 0.03),
			Vector3(x + s * (over - 0.12), eave + 0.01, out - 0.03),
			0.018,
			red
		)
		var e := Vector3(x + s * (over + 0.03), eave - 0.035, 0)
		var q := [
			Vector3(x, top, z - 0.02),
			Vector3(x, top, out + 0.02),
			Vector3(e.x, e.y, out + 0.02),
			Vector3(e.x, e.y, z - 0.02)
		]
		var low: Array = q.map(func(v: Vector3) -> Vector3: return v - Vector3(0, 0.022, 0))
		var core := Vector3(x, eave - 0.1, (z + out) / 2.0)
		ModelKit.faces(
			root,
			[q, [low[1], low[2], q[2], q[1]], [low[2], low[3], q[3], q[2]]],
			core,
			_paint(BuildingModel.DUCK_ROOF)
		)
		TimberKit.beam(
			root, q[1] + Vector3(0, 0.004, 0.004), q[2] + Vector3(0, 0.004, 0.004), 0.02, _paint(BuildingDress.GOLD)
		)
	ModelKit.faces(
		root,
		[
			[
				Vector3(x - over, eave - 0.02, out - 0.025),
				Vector3(x + over, eave - 0.02, out - 0.025),
				Vector3(x, top - 0.02, out - 0.025)
			]
		],
		Vector3(x, eave, z),
		_paint(Color("#efece2"))
	)
	_bead(root, Vector3(x, eave - 0.06, z + deep * 0.6), 0.026, ModelKit.glass(), Vector3(1, 1.3, 1))
	ModelKit.box(
		root,
		Vector3(x - 0.004, eave - 0.03, z + deep * 0.6 - 0.004),
		Vector3(x + 0.004, eave + rise * 0.6, z + deep * 0.6 + 0.004),
		_paint(Color("#2a2a2e")),
		false
	)


## The coop's own porch, a golden egg in its gable, and the baskets its eggs are gathered in: one fills for every
## round that waits to be collected (the building's look when it holds that many: BuildingDress.when).
static func _coop_front(ctx: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var lo: Vector3 = ctx["lo"]
	var hi: Vector3 = ctx["hi"]
	var door := Vector3((lo.x + hi.x) / 2.0, TERRACE, hi.z)
	_porch(root, door, 0.44, 0.6, 0.42, 0.24)  # (clear over the whole door)
	_bead(root, door + Vector3(0, 0.67, 0.41), 0.05, _paint(BuildingDress.GOLD), Vector3(1.0, 1.3, 0.45))
	var wicker := _paint(Color("#b98246"))
	var rim := _paint(Color("#8f5f30"))
	var shells := [
		_paint(Color("#fbf3e2")), _paint(Color("#e2b07c")), _paint(Color("#ffffff")), _paint(Color("#cf9058"))
	]
	for k in 3:
		var at := Vector3(1.86 + 0.225 * k, TERRACE, 3.26 + 0.03 * (k % 2))
		ModelKit.lathe(root, [Vector2(0.07, 0.0), Vector2(0.088, 0.03), Vector2(0.1, 0.09), Vector2(0.092, 0.092),
			Vector2(0.0, 0.075)], wicker, 14).position = at
		for y: float in [0.032, 0.088]:
			ModelKit.lathe(root, [Vector2(0.086 + y * 0.12, y - 0.008), Vector2(0.1 + y * 0.12, y),
				Vector2(0.086 + y * 0.12, y + 0.01)], rim, 14).position = at
		for i in 9:
			var a := TAU * i / 6.0 + k
			var far := 0.052 if i < 6 else 0.02
			var egg := at + Vector3(cos(a) * far, 0.105 if i < 6 else 0.142, sin(a) * far)
			for waiting in range(k + 1, BuildingDress.FILLS):
				_bead(BuildingDress.when(ctx, "fill", waiting), egg, 0.029, shells[(i + k) % 4], Vector3(1.0, 1.25, 1.0))


## The heart of the island (owner, 1 Jan: "the middle of the island will have a circular hole and the goose statue
## will be in it
## and it will rotate"): a round well lined with dressed stone, the lake standing in it, and out of it a round stone
## table with
## a golden rim and a golden star let into its top, turning slowly with the goose upon it.
static func _nest(root: Node3D) -> void:
	var calm := ModelKit.gold(Color("#ffa51a"), true)  # (it turns and is finely carved: no gleam sweeping over it)
	var wall := _paint(STONE.darkened(0.12))
	var cap := _paint(STONE.lightened(0.36))
	var c := Vector3(ISLE_AT.x, 0, ISLE_AT.z)
	ModelKit.lathe(root, [Vector2(WELL - 0.075, 0.13), Vector2(WELL - 0.075, -0.06)], wall, 40).position = c
	ModelKit.lathe(root, [Vector2(WELL, 0.07), Vector2(WELL, 0.135), Vector2(WELL - 0.012, 0.148),
		Vector2(WELL - 0.073, 0.148), Vector2(WELL - 0.085, 0.135), Vector2(WELL - 0.085, 0.115),
		Vector2(WELL - 0.075, 0.115)], cap, 40).position = c
	for k in 20:  # (the joints of the kerb's stones)
		var a := TAU * k / 20.0
		var joint := ModelKit.box(
			root, Vector3(-0.044, 0, -0.0035), Vector3(0.044, 0.003, 0.0035), _paint(STONE.darkened(0.1))
		)
		joint.position = c + Vector3(cos(a) * (WELL - 0.042), 0.1475, sin(a) * (WELL - 0.042))
		joint.rotation.y = -a
	var table := Node3D.new()
	ModelKit.lathe(root, [Vector2(0.2, -0.04), Vector2(0.2, 0.05), Vector2(0.18, 0.07), Vector2(0.18, 0.12),
		Vector2(0.205, 0.14), Vector2(0.215, 0.14), Vector2(0.215, 0.165), Vector2(0.2, 0.172), Vector2(0.0,
		0.172)], cap, 48).position = c
	ModelKit.lathe(root, [Vector2(0.214, 0.143), Vector2(0.224, 0.146), Vector2(0.224, 0.162), Vector2(0.214,
		0.166)], calm, 48).position = c
	ModelKit.lathe(root, [Vector2(0.199, 0.012), Vector2(0.208, 0.016), Vector2(0.208, 0.04), Vector2(0.199,
		0.044)], calm, 48).position = c
	var star := SurfaceTool.new()
	star.begin(Mesh.PRIMITIVE_TRIANGLES)
	star.set_normal(Vector3.UP)
	for k in 8:
		var a := TAU * k / 8.0
		var tip := Vector3(cos(a), 0, sin(a)) * (0.185 if k % 2 == 0 else 0.135)
		var l := Vector3(cos(a - PI / 8.0), 0, sin(a - PI / 8.0)) * 0.06
		var r := Vector3(cos(a + PI / 8.0), 0, sin(a + PI / 8.0)) * 0.06
		for v: Vector3 in [Vector3.ZERO, l, tip, Vector3.ZERO, tip, r]:
			star.add_vertex(v + Vector3(0, 0.175, 0))
	var inlay := MeshInstance3D.new()
	inlay.mesh = star.commit()
	inlay.material_override = calm
	table.add_child(inlay)
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(STATUE, state) == OK:
		var figure := doc.generate_scene(state) as Node3D
		for n: Node in figure.find_children("*", "MeshInstance3D", true, false):  # not-ui
			(n as MeshInstance3D).material_override = calm
		figure.scale = Vector3.ONE * 0.48
		figure.position = Vector3(-0.01, 0.172, 0)
		table.add_child(figure)
	_turning(root, table, "spin_40_statue", Transform3D(Basis.from_euler(Vector3(0, -1.95, 0)), c))


## The way into the duck house, at the end of the bridge: a tall framed doorway, both its doors standing open, under
## a little
## gabled porch with the duck's golden sign.
static func _entrance(ctx: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var at := entrance()
	var x := at.x
	var y := at.y
	var z := at.z
	var red := _paint(Color("#a81f1f"))
	var pale := _paint(Color("#efece2"))
	var gold := _paint(BuildingDress.GOLD)
	var wide := 0.115
	var tall := 0.42
	ModelKit.box(
		root, Vector3(x - wide, y, z), Vector3(x + wide, y + tall, z + 0.008), _paint(Color("#3a2416")), false
	)
	ModelKit.box(
		root, Vector3(x - wide, y, z), Vector3(x + wide, y + 0.03, z + 0.05), _paint(Color("#d8b765")), false
	)  # (straw at the sill)
	for s: float in [-1.0, 1.0]:
		ModelKit.box(
			root,
			Vector3(x + s * (wide + 0.02) - 0.02, y, z),
			Vector3(x + s * (wide + 0.02) + 0.02, y + tall + 0.02, z + 0.035),
			red
		)
		var leaf := Node3D.new()  # (a door, hung on its post and open wide)
		leaf.position = Vector3(x + s * (wide + 0.03), y + 0.012, z + 0.035)
		leaf.rotation.y = -s * deg_to_rad(68.0)
		root.add_child(leaf)
		var a := minf(0.0, s * 0.13)
		var b := maxf(0.0, s * 0.13)
		ModelKit.box(leaf, Vector3(a, 0, -0.008), Vector3(b, tall - 0.03, 0.008), pale)
		for bar: float in [0.0, tall - 0.055]:
			ModelKit.box(leaf, Vector3(a, bar, -0.013), Vector3(b, bar + 0.025, 0.013), red, false)
		TimberKit.beam(leaf, Vector3(a + 0.012, 0.025, 0), Vector3(b - 0.012, tall - 0.055, 0), 0.024, red)
	ModelKit.box(
		root, Vector3(x - wide - 0.05, y + tall, z), Vector3(x + wide + 0.05, y + tall + 0.045, z + 0.045), red
	)
	var out := z + 0.27
	var eave := y + tall + 0.06
	var over := wide + 0.085
	_porch(root, at, over, tall + 0.06, 0.27, 0.2)
	# its sign: a little golden duck in the gable
	for bit: Array in [
		[0.0, 0.055, 0.045, Vector3(1.25, 0.8, 0.4)],
		[-0.045, 0.1, 0.027, Vector3(1, 1, 0.5)],
		[0.052, 0.075, 0.02, Vector3(1.3, 0.8, 0.4)]
	]:
		_bead(root, Vector3(x + float(bit[0]), eave + float(bit[1]) - 0.035, out - 0.012), bit[2], gold, bit[3])
	_bead(root, Vector3(x - 0.078, eave + 0.06, out - 0.012), 0.012, _paint(Color("#e8842c")), Vector3(1.6, 0.6, 0.5))
	for row: Array in [
		[x - over + 0.0, out + 0.05, "tulip", 0.5],
		[x + over + 0.06, out + 0.02, "tulip", 0.5],
		[deck().end.x - 0.12, z + 0.33, "rose", 0.8]
	]:
		var pot := FarmParts.pot_part(str(row[2]), Vector3.ZERO)
		pot["xf"] = (
			Transform3D(Basis.from_scale(Vector3.ONE * float(row[3])), Vector3(row[0], DECK, row[1]))
			* (pot["xf"] as Transform3D)
		)
		_stand(ctx["root"], pot)
	# its own golden vane over the roof
	var ridge := Vector3(LODGE_AT.x, 0, LODGE_AT.z + (DuckLodge.DEPTH - 1.0) * BuildingSpec.LODGE.z * LODGE_BIG)
	var high := float(ctx.get("lodge_top", 2.2))
	ModelKit.cylinder(root, Vector3(ridge.x, high - 0.05, ridge.z), 0.012, 0.2, _paint(Color("#2a2a2e")), -1.0, 8)
	_bead(root, Vector3(ridge.x, high + 0.02, ridge.z), 0.035, gold, Vector3.ONE)
	BuildingModel._vane_mark(root, "duck", Vector3(ridge.x, high + 0.14, ridge.z), 0.3)


## The duck house's deck (x and z), its planks at DECK.
static func deck() -> Rect2:
	var half := Vector2(BuildingSpec.LODGE.x, BuildingSpec.LODGE.z) * LODGE_BIG
	return Rect2(Vector2(LODGE_AT.x, LODGE_AT.z) - half, half * 2.0)


static func _bridges(root: Node3D) -> void:
	var both := ways()
	for k in 2:
		var from: Vector3 = both[k][0]
		if k == 0:  # (a stone step at the bank)
			var step := ModelKit.box(
				root, Vector3(-0.17, 0, -0.1), Vector3(0.17, BuildingModel.LANDING_HIGH, 0.1), _paint(STONE)
			)
			step.position = Vector3(from.x + 0.02, BuildingModel.LANDING_HIGH / 2.0, from.z)
			step.rotation.y = PI / 2.0
		BridgeKit.arched(root, from, both[k][1], 0.24, both[k][2], TIMBER, PLANK)


## The brook the lake runs out by: it winds round the corner of the yard between its own kerbs and leaves through a
## stone arch
## in the fence.
static func _brook(root: Node3D, fw: float) -> void:
	var stone := ModelKit.surface(STONE, "stone", 0.2)
	var cap := _paint(STONE.lightened(0.22))
	var line := Curve3D.new()  # (a soft bend, sampled evenly)
	line.add_point(on_shore(66.0, 0.985), Vector3.ZERO, Vector3(0.18, 0, 0.14))
	line.add_point(Vector3(5.34, 0, 5.62), Vector3(-0.24, 0, 0.0), Vector3(0.22, 0, 0.0))
	line.add_point(Vector3(fw - 0.07, 0, ARCH), Vector3(-0.2, 0, 0.06))
	var pts := line.tessellate(4, 3.0)
	var half := 0.13
	var left: Array = []
	var right: Array = []
	for k in pts.size():
		var d := (pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]).normalized()
		var side := Vector3(-d.z, 0, d.x)
		left.append(pts[k] + side * half)
		right.append(pts[k] - side * half)
	for bank: Array in [left, right]:  # (over the lake's sill, then down its own bed)
		for k in bank.size():
			bank[k] += Vector3(0, 0.034 * (1.0 - smoothstep(1.62, 1.95, (pts[k] as Vector3).distance_to(LAKE))), 0)
	var up := Vector3(0, 0.026, 0)
	for k in pts.size() - 1:
		ModelKit.faces(
			root,
			[[left[k] + up, left[k + 1] + up, right[k + 1] + up, right[k] + up]],
			pts[k] - Vector3(0, 1, 0),
			_paint(WATER, 0.5)
		)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for bank: Array in [left, right]:
		for k in range(1, bank.size() - 1):
			if (bank[k] as Vector3).distance_to(LAKE) < 1.86 or (bank[k] as Vector3).x > fw - 0.24:
				continue
			LinkModels.stone_kerb(
				root,
				(bank[k] as Vector3) * Vector3(1, 0, 1),
				(bank[k + 1] as Vector3) * Vector3(1, 0, 1),
				Color("#9aa4ad"),
				rng
			)
	_ribbon(root, left, right, 0.032)
	var st := SurfaceTool.new()  # (a rock either side of where it leaves the lake)
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for bank: Array in [left, right]:
		for k in bank.size():
			var far := (bank[k] as Vector3).distance_to(LAKE)
			if far > 1.66 and far < 1.9:
				var out := ((bank[k] as Vector3) - (pts[k] as Vector3)).normalized() * 0.07
				_boulder(
					st,
					Transform3D(
						Basis.from_euler(Vector3(0, k * 2.0, 0)),
						(bank[k] as Vector3) * Vector3(1, 0, 1) + Vector3(out.x, 0.02, out.z)
					),
					Vector3(0.09, 0.075, 0.08),
					k + 90
				)
	var rocks := MeshInstance3D.new()
	rocks.mesh = st.commit()
	rocks.material_override = _paint(Color.WHITE)
	root.add_child(rocks)
	# the arch, as high as the fence that runs up to it
	var way := Node3D.new()  # (built facing the front, turned to the side)
	root.add_child(way)
	way.position = Vector3(fw - 0.05, 0, ARCH)
	way.rotation.y = PI / 2.0
	var x := 0.0
	var z1 := 0.0
	var open := 0.13
	var h := 0.36
	var deep := 0.14
	for s: float in [-1.0, 1.0]:
		ModelKit.box(way, Vector3(x + 0.21 * s - 0.08, 0, z1 - deep), Vector3(x + 0.21 * s + 0.08, h, z1), stone)
	var core := Vector3(x, 0.22, z1 - deep / 2.0)
	for i in 10:
		var t0 := PI * i / 10.0
		var t1 := PI * (i + 1) / 10.0
		var p0 := Vector2(x - cos(t0) * open, 0.09 + sin(t0) * open)
		var p1 := Vector2(x - cos(t1) * open, 0.09 + sin(t1) * open)
		for z: float in [z1, z1 - deep]:
			ModelKit.faces(
				way,
				[[Vector3(p0.x, p0.y, z), Vector3(p1.x, p1.y, z), Vector3(p1.x, h, z), Vector3(p0.x, h, z)]],
				core,
				stone
			)
		ModelKit.faces(
			way,
			[
				[
					Vector3(p0.x, p0.y, z1),
					Vector3(p1.x, p1.y, z1),
					Vector3(p1.x, p1.y, z1 - deep),
					Vector3(p0.x, p0.y, z1 - deep)
				]
			],
			Vector3(x, 1.0, z1),
			stone
		)
	ModelKit.box(way, Vector3(x - 0.32, h, z1 - deep - 0.02), Vector3(x + 0.32, h + 0.04, z1 + 0.02), cap)


## Running water over a bending strip between two banks.
static func _ribbon(root: Node3D, left: Array, right: Array, y: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := left.size() - 1
	for k in n:
		for j: Array in [[k, 0], [k, 1], [k + 1, 1], [k, 0], [k + 1, 1], [k + 1, 0]]:
			var bank: Array = right if int(j[1]) == 1 else left
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(float(j[1]) * 0.22, float(j[0]) / n))
			st.add_vertex((bank[j[0]] as Vector3) + Vector3(0, y, 0))
	DecorMotion._water_part(root, Vector3.ZERO, st.commit(), DecorMotion._material(DecorMotion.FALLS_SHADER, {}))


## The coop's own nests along what the mill leaves free of its side.
static func _nests(ctx: Dictionary) -> void:
	var own := ctx.duplicate()
	var up := Node3D.new()
	up.position.y = TERRACE
	(ctx["root"] as Node3D).add_child(up)
	own["root"] = up
	own["lo"] = Vector3((ctx["lo"] as Vector3).x, (ctx["lo"] as Vector3).y, HUB.z + 0.34)
	if float((ctx["hi"] as Vector3).z) - float((own["lo"] as Vector3).z) > 0.2:
		CoopDress._nests(own, 1)


## Flagstones from the gate to the steps, and across to the bridge.
static func _paths(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var tones := [_paint(STONE.lightened(0.28)), _paint(STONE.lightened(0.16)), _paint(Color("#c9bda3"))]
	var foot := YARD.end.y + STAIR_OUT + 0.12
	var bank: Vector3 = ways()[0][0]
	for way: Array in [
		[Vector3(STAIR.x, 0, 5.9), Vector3(STAIR.x + 0.1, 0, 5.2), Vector3(STAIR.x, 0, foot)],
		[Vector3(STAIR.x + 0.2, 0, foot + 0.3), Vector3(1.9, 0, foot + 0.12), Vector3(bank.x - 0.14, 0, bank.z)]
	]:
		var line := Curve3D.new()
		line.add_point(way[0])
		line.add_point(way[1], (way[0] - way[2]) * 0.2, (way[2] - way[0]) * 0.2)
		line.add_point(way[2])
		var n := roundi(line.get_baked_length() / 0.17)
		for k in n + 1:
			var at := line.sample_baked(line.get_baked_length() * k / n)
			var next := line.sample_baked(minf(line.get_baked_length() * k / n + 0.05, line.get_baked_length()))
			var d := (next - at).normalized() if next != at else Vector3(0, 0, 1)
			var side := Vector3(-d.z, 0, d.x)
			for s: float in [-0.095, 0.095]:
				var r := rng.randf_range(0.075, 0.098)
				var flag := ModelKit.cylinder(
					root,
					(
						at
						+ side * s
						+ d * (0.045 if s > 0.0 else 0.0)
						+ Vector3(rng.randf_range(-0.012, 0.012), 0.006, rng.randf_range(-0.012, 0.012))
					),
					r,
					0.022,
					tones[rng.randi() % 3],
					r * 0.9,
					6
				)
				flag.rotation.y = rng.randf() * TAU
				flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The island's grove: a stone path under the blossom from one bridge to the other, a bench by it, a lantern, and
## petals on the grass.
static func _grove(ctx: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var both := ways()
	var from: Vector3 = (both[0][1] as Vector3) * Vector3(1, 0, 1)
	var to: Vector3 = (both[1][1] as Vector3) * Vector3(1, 0, 1)
	var line := Curve3D.new()
	line.add_point(from + Vector3(0.05, 0, 0.0))
	for deg: float in [150.0, 125.0, 100.0, 75.0, 50.0, 25.0, 0.0, 338.0]:
		line.add_point(ISLE_AT + Vector3(cos(deg_to_rad(deg)), 0, sin(deg_to_rad(deg))) * 0.545)
	line.add_point(to + Vector3(0.02, 0, 0.05))
	var tones := [_paint(STONE.lightened(0.3)), _paint(STONE.lightened(0.18)), _paint(Color("#cfc3a8"))]
	var n := roundi(line.get_baked_length() / 0.135)
	for k in n + 1:
		var at := line.sample_baked(line.get_baked_length() * k / n)
		var r := rng.randf_range(0.056, 0.07)
		var flag := ModelKit.cylinder(
			root,
			Vector3(at.x + rng.randf_range(-0.012, 0.012), 0.1, at.z + rng.randf_range(-0.012, 0.012)),
			r,
			0.016,
			tones[rng.randi() % 3],
			r * 0.9,
			6
		)
		flag.rotation.y = rng.randf() * TAU
		flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# what the grove lets fall: petals on its grass, and in autumn its leaves in their place (BuildingFill
	# shows the one or the other)
	for litter: Array in [
		["grove_petals", ["#ffb3cb", "#ffd9e4"], 26, 0.012, 0.02],
		["grove_leaves", ["#d6383d", "#ed8024", "#f7c23d", "#e65742"], 26, 0.018, 0.027]
	]:
		var fell := Node3D.new()
		for tone: String in litter[1]:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_normal(Vector3.UP)
			for k in int(litter[2]):
				var a := rng.randf() * TAU
				var p := (
					ISLE_AT
					+ Vector3(cos(a), 0, sin(a)) * sqrt(rng.randf_range(0.26, 0.7))
					+ Vector3(0, 0.112 + rng.randf() * 0.012, 0)
				)
				var way := rng.randf() * TAU
				var size := rng.randf_range(litter[3], litter[4])
				var u := Vector3(cos(way), 0, sin(way)) * size * 1.5
				var v := Vector3(-sin(way), rng.randf_range(-0.25, 0.25), cos(way)) * size * 0.8
				var ring := [
					p + u, p + u * 0.3 + v, p - u * 0.6 + v * 0.8, p - u, p - u * 0.6 - v * 0.8, p + u * 0.3 - v
				]
				for i in range(1, 5):
					for q: Vector3 in [ring[0], ring[i], ring[i + 1]]:
						st.add_vertex(q)
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = _paint(Color(tone))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fell.add_child(mi)
		var lies := ModelKit.bake(fell)
		lies.name = litter[0]
		lies.set_meta(ModelKit.KEEP, true)
		for c in lies.get_children():
			c.set_meta(ModelKit.KEEP, true)
		root.add_child(lies)
	var isle := Vector3(ISLE_AT.x, 0, ISLE_AT.z)
	# their light on the ground by night, all the way round the path
	ModelKit.glow_pools(root, [[isle, Vector2(2.3, 2.3)], [from + Vector3(0.1, 0, 0.1), Vector2(0.6, 0.6)],
		[to + Vector3(0.12, 0, 0.12), Vector2(0.6, 0.6)]]).position.y += 0.112
	ModelKit.glow_pools(root, [[Vector3(STAIR.x, 0, float(ctx["fd"]) - 0.35), Vector2(1.2, 0.9)]]).position.y += 0.014
	# little lights strung from tree to tree
	var hung := [
		isle + Vector3(-0.47, 0.6, 0.08),
		isle + Vector3(-0.22, 0.68, -0.23),
		isle + Vector3(0.1, 0.66, -0.42),
		isle + Vector3(0.45, 0.58, -0.45)
	]
	var cord := _paint(Color("#3a2a20"))
	for k in hung.size() - 1:
		var a: Vector3 = hung[k]
		var b: Vector3 = hung[k + 1]
		var before := a
		for i in range(1, 7):
			var t := i / 6.0
			var p := a.lerp(b, t) - Vector3(0, 0.06 * 4.0 * t * (1.0 - t), 0)
			TimberKit.beam(root, before, p, 0.007, cord)
			if i < 6 or k == hung.size() - 2:
				_bead(root, p - Vector3(0, 0.022, 0), 0.02, ModelKit.glass(), Vector3(1, 1.25, 1), 6, 2)
			before = p


## What the mill is for: sacks of ground feed at its door, and the trough they fill.
static func _feed(root: Node3D) -> void:
	for row: Array in [[2.16, 2.8, 0.0, 1.0, "#dcc48f"], [2.33, 2.92, 0.7, 0.86, "#cfb47c"]]:
		var bag := Node3D.new()
		bag.position = Vector3(row[0], TERRACE, row[1])
		bag.rotation.y = row[2]
		bag.scale = Vector3(1.0, 1.0, 0.85) * float(row[3])
		root.add_child(bag)
		var cloth := _paint(Color.html(str(row[4])))
		ModelKit.lathe(
			bag,
			[
				Vector2(0.075, 0.0),
				Vector2(0.105, 0.03),
				Vector2(0.112, 0.1),
				Vector2(0.1, 0.17),
				Vector2(0.06, 0.215),
				Vector2(0.03, 0.235),
				Vector2(0.05, 0.275),
				Vector2(0.0, 0.265)
			],
			cloth,
			12
		)
		ModelKit.cylinder(bag, Vector3(0, 0.226, 0), 0.036, 0.016, _paint(Color("#8a5a34")), -1.0, 10)
	FarmParts.trough(
		root,
		Vector3(0.62, TERRACE, 3.28),
		Vector3(0.5, 0.11, 0.2),
		ModelKit.surface(BuildingModel.WOOD, "boards", 0.2),
		_paint(Color("#d9b45a")),
		true
	)


## The garden: bushes at the walls' feet, flowers in borders along the fence and spilling over the terrace's wall.
static func _green(root: Node3D) -> void:
	var bushes: Array = []
	var drifts: Array = []
	var tones := ["#ff7aa8", "#ffffff", "#ffd23f", "#b388ff", "#ff9a5c"]
	var x := 0.35
	var k := 0
	while x < 5.0:  # (the front border, open at the gate)
		if absf(x - STAIR.x) > 0.42:
			drifts.append([x, 5.72, tones[k % 5], 5])
			if k % 3 == 1 and x < 4.4:
				bushes.append([x + 0.1, 5.62, 0.1, ""])
		x += 0.3
		k += 1
	for z in [2.7, 3.35, 3.75, 4.15, 4.85]:
		drifts.append([5.8, z, tones[k % 5], 5])
		k += 1
	for z in [3.9, 4.3, 4.75, 5.2, 5.55]:
		drifts.append([0.26, z, tones[k % 5], 5])
		k += 1
	for row: Array in [
		[0.32, 3.76, 0.14],
		[0.62, 3.72, 0.11],
		[0.88, 3.75, 0.09],
		[1.86, 3.74, 0.11],
		[2.12, 3.73, 0.14],
		[2.4, 3.66, 0.1],
		[2.55, 3.3, 0.1]
	]:  # (the terrace wall's foot)
		bushes.append([row[0], row[1], row[2], tones[k % 5] if k % 2 == 0 else ""])
		drifts.append([row[0], float(row[1]) + 0.16, tones[(k + 2) % 5], 4])
		k += 1
	for at: float in [0.28, 0.52, 0.8, 1.88, 2.1, 2.32]:  # (over its edge)
		bushes.append([at, YARD.end.y - 0.02, 0.075, tones[k % 5], TERRACE - 0.02])
		k += 1
	for row: Array in [
		[0.4, 0.62, 0.13, SHOULDER],
		[1.1, 0.74, 0.11, SHOULDER],
		[1.5, 0.84, 0.11, SHOULDER],
		[4.72, 0.78, 0.12, SHOULDER],
		[5.5, 0.62, 0.13, SHOULDER],
		[2.3, 0.86, 0.13, HILL],
		[2.5, 1.18, 0.09, HILL],
		[4.12, 1.1, 0.11, HILL],
		[4.32, 0.84, 0.13, HILL],
		[4.36, 1.36, 0.13, 0.0],
		[5.86, 2.36, 0.12, 0.0],
		[3.22, 1.6, 0.0, 0.0]
	]:
		if float(row[2]) > 0.0:
			bushes.append([row[0], row[1], row[2], "", row[3]])
	for row: Array in [
		[2.98, 1.5, 0.1, 0.62], [4.1, 1.42, 0.11, 0.84], [4.28, 1.26, 0.1, 0.46], [5.7, 0.86, 0.1, 0.4]
	]:  # (growing out of the rock)
		bushes.append([row[0], row[1], row[2], "", row[3]])
	for row: Array in [
		[0.75, 0.7, SHOULDER], [1.25, 0.8, SHOULDER], [5.15, 0.7, SHOULDER], [2.72, 1.3, HILL], [3.98, 1.28, HILL]
	]:
		drifts.append([row[0], row[1], tones[k % 5], 4, row[2]])
		k += 1
	for deg: float in [20.0, 110.0, 150.0, 340.0]:
		var p := on_shore(deg, 1.12)
		drifts.append([p.x, p.z, tones[k % 5], 5])
		k += 1
	# (at the grove's feet)
	for row: Array in [[0.52, 208.0], [0.52, 243.0], [0.52, 274.0], [0.76, 74.0], [0.52, 178.0]]:
		var p := ISLE_AT + Vector3(cos(deg_to_rad(row[1])), 0, sin(deg_to_rad(row[1]))) * float(row[0])
		drifts.append([p.x, p.z, tones[k % 5], 3, 0.09])
		k += 1
	for row: Array in [[0.86, 208.0, 0.1], [0.86, 274.0, 0.1]]:
		var p := ISLE_AT + Vector3(cos(deg_to_rad(row[1])), 0, sin(deg_to_rad(row[1]))) * float(row[0])
		bushes.append([p.x, p.z, row[2], "", 0.09])
	var side := deck().end.x + 0.02  # (roses climbing the duck house's side, up its front post and over its window)
	for row: Array in [
		[1.86, 0.1, 0.1],
		[1.9, 0.26, 0.075],
		[1.88, 0.4, 0.07],
		[1.9, 0.54, 0.07],
		[1.87, 0.67, 0.064],
		[1.76, 0.74, 0.058],
		[1.32, 0.42, 0.058],
		[1.28, 0.1, 0.09],
		[1.25, 0.26, 0.06]
	]:
		bushes.append([side, row[0], row[2], "#ff4f86" if k % 2 == 0 else "#ffb3cd", float(row[1]) - 0.05])
		k += 1
	var f := {"bushes": bushes, "drifts": drifts}
	ZooKit._plants(root, f, false)
	ZooKit._plants(root, f, true)


## The farm's edge: a low wall of the terrace's own stone, open at the gate and the brook's arch.
static func _bounds(root: Node3D, w: float) -> void:
	var stone := ModelKit.surface(STONE, "stone", 0.2)
	var cap := _paint(STONE.lightened(0.3))
	var e := w - 0.07
	var tall := 0.15
	for run: Array in [
		[Vector3(0.07, 0, e), Vector3(STAIR.x - 0.36, 0, e)],
		[Vector3(STAIR.x + 0.36, 0, e), Vector3(e, 0, e)],
		[Vector3(e, 0, 0.78), Vector3(e, 0, ARCH - 0.24)],
		[Vector3(e, 0, ARCH + 0.24), Vector3(e, 0, e)],
		[Vector3(0.07, 0, YARD.end.y), Vector3(0.07, 0, e)]
	]:
		var a: Vector3 = run[0]
		var b: Vector3 = run[1]
		var side := Vector3(0.045, 0, 0) if is_equal_approx(a.x, b.x) else Vector3(0, 0, 0.045)
		ModelKit.box(root, a - side, b + side + Vector3(0, tall, 0), stone)
		ModelKit.box(root, a - side * 1.35 + Vector3(0, tall, 0), b + side * 1.35 + Vector3(0, tall + 0.03, 0), cap)
	for at: Vector3 in [
		Vector3(0.07, 0, e),
		Vector3(e, 0, e),
		Vector3(e, 0, 0.78),
		Vector3(STAIR.x - 0.4, 0, e),
		Vector3(STAIR.x + 0.4, 0, e),
		Vector3(3.6, 0, e),
		Vector3(e, 0, 3.0)
	]:
		ModelKit.box(root, at - Vector3(0.075, 0, 0.075), at + Vector3(0.075, tall + 0.09, 0.075), stone)
		ModelKit.box(root, at + Vector3(-0.092, tall + 0.09, -0.092), at + Vector3(0.092, tall + 0.125, 0.092), cap)


## Lanterns at the gate, the steps and the bridges, and roses over the gate.
static func _lanterns(ctx: Dictionary) -> void:
	var bank: Vector3 = ways()[0][0]
	var z := YARD.end.y
	(ctx["yard"] as Array).append_array(lamps(float(ctx["fd"])))
	for row: Array in [
		[
			0.012,
			[
				[Vector3(STAIR.x, 0, z + STAIR_OUT + 0.25), Vector2(1.5, 1.1)],
				[Vector3(bank.x, 0, bank.z + 0.2), Vector2(1.1, 1.1)]
			]
		],
		[TERRACE + 0.012, [[Vector3(STAIR.x, 0, z - 0.32), Vector2(1.5, 0.6)]]],
		[DECK + 0.03, [[Vector3(entrance().x + 0.14, 0, deck().end.y - 0.22), Vector2(0.75, 0.5)]]]
	]:
		ModelKit.glow_pools(ctx["root"], row[1]).position.y += float(row[0])  # (their light on the ground, by night)
	_stand(ctx["root"], FarmParts.decor_part("arbor", Vector3(STAIR.x, 0, float(ctx["fd"]) - 0.06)))


## Its lamp posts, the farm's own (drawn in one batch with every other on the farm), on a plot `fd` deep: little
## ones on the
## pillars of the steps and the gate, taller ones on the bank, the island and the duck house's deck.
static func lamps(fd: float) -> Array:
	var both := ways()
	var bank: Vector3 = both[0][0]
	var from: Vector3 = (both[0][1] as Vector3) * Vector3(1, 0, 1)
	var to: Vector3 = (both[1][1] as Vector3) * Vector3(1, 0, 1)
	var x := STAIR.y + 0.05
	var z := YARD.end.y
	var out := []
	for row: Array in [
		[Vector3(STAIR.x - x, 0.235, z + STAIR_OUT + 0.03), 0.3],
		[Vector3(STAIR.x + x, 0.235, z + STAIR_OUT + 0.03), 0.3],
		[Vector3(STAIR.x - x, TERRACE + 0.235, z - 0.02), 0.3],
		[Vector3(STAIR.x + x, TERRACE + 0.235, z - 0.02), 0.3],
		[Vector3(bank.x - 0.05, 0, bank.z + 0.26), 0.5],
		[Vector3(deck().position.x, DECK + 0.3, deck().end.y), 0.3],
		[from + Vector3(0.0, 0.1, 0.24), 0.36],
		[to + Vector3(0.27, 0.1, 0.12), 0.36],
		[Vector3(STAIR.x - 0.4, 0.27, fd - 0.07), 0.32],
		[Vector3(STAIR.x + 0.4, 0.27, fd - 0.07), 0.32]
	]:
		var post := FarmParts.decor_part("lamp_post", Vector3.ZERO)
		post["xf"] = Transform3D(Basis.from_scale(Vector3.ONE * float(row[1])), row[0]) * (post["xf"] as Transform3D)
		out.append(post)
	return out


## Whether building `id` is a Poultry Farm.
static func is_one(id: String) -> bool:
	return not ZooKit.of(BuildingSpec.spec(id), "poultry_manor").is_empty() if BuildingSpec.has(id) else false


## Its yard's parts as it stands on its plot `fp` (BuildingModel.yard_parts).
static func yard(fp: Vector2i) -> Array:
	var to := Transform3D(Basis.from_scale(Vector3.ONE * SHARE), Vector3.ZERO)
	var out := lamps(float(fp.y) / SHARE)
	for part: Dictionary in out:
		part["xf"] = to * (part["xf"] as Transform3D)
	return out


## The leaf cards under `node` at the size they are drawn on the farm's plot (SHARE): a card's size is a number of
## its own
## (crown3d: UV2.x), which no scaling of the model it is built into reaches.
static func _shrink_cards(node: Node3D) -> void:
	for n: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):  # not-ui
		var out := ArrayMesh.new()
		for k in n.mesh.get_surface_count() if n.mesh is ArrayMesh else 0:
			var arrays := n.mesh.surface_get_arrays(k)
			var mat := n.get_active_material(k)
			if ModelKit.is_leaves(mat):
				var own: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
				for i in own.size():
					own[i].x *= SHARE
				arrays[Mesh.ARRAY_TEX_UV2] = own
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			out.surface_set_material(k, mat)
		if out.get_surface_count() > 0:
			n.mesh = out


## One of the farm's own things built into it (its rose arch, its pots): part of its walls, no piece of its own.
static func _stand(root: Node3D, part: Dictionary) -> void:
	var model := FarmParts.model_of(part)
	model.transform = (part["xf"] as Transform3D) * model.transform
	for n: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):  # not-ui
		for k in n.mesh.get_surface_count():
			var mat := n.get_active_material(k) as ShaderMaterial
			if (
				mat != null
				and mat.resource_name == ""
				and not mat in ModelKit.paint_like
				and not ModelKit.is_leaves(mat)
				and ModelKit.file_name_of(mat) == ""
			):
				ModelKit.paint_like.append(mat)  # (its vines' swaying paint: still, in a wall)
	_shrink_cards(model)
	root.add_child(model)


## How high a bird stands at `p` (x and z): on the terrace, its steps, a bridge's arch, the island, the duck house's
## deck, else the ground.
static func stands(p: Vector2) -> float:
	if YARD.has_point(p):
		return TERRACE
	if absf(p.x - STAIR.x) < STAIR.y and p.y < YARD.end.y + STAIR_OUT + 0.02 and p.y >= YARD.end.y:
		return TERRACE * (1.0 - (p.y - YARD.end.y) / STAIR_OUT)
	if deck().grow(0.01).has_point(p):
		return DECK
	for row: Array in ways():
		var a: Vector3 = row[0]
		var b: Vector3 = row[1]
		var way := Vector2(b.x - a.x, b.z - a.z)
		var t := (p - Vector2(a.x, a.z)).dot(way) / way.length_squared()
		var off := absf((p - Vector2(a.x, a.z)).cross(way.normalized()))
		if t > -0.08 and t < 1.0 and off < 0.14:
			t = clampf(t, 0.0, 1.0)
			return lerpf(a.y, b.y, t) + float(row[2]) * 4.0 * t * (1.0 - t)
	var off := p.distance_to(Vector2(ISLE_AT.x, ISLE_AT.z))
	return 0.1 if off < ISLE and off > WELL else 0.0


static func swims(p: Vector2) -> bool:
	var out := p - Vector2(LAKE.x, LAKE.z)
	return out.length() < reach(rad_to_deg(out.angle())) * 0.93 and stands(p) == 0.0


static func _paint(c: Color, shine := 0.0) -> Material:
	return ModelKit.paint(c, shine)


## A sheet of running water through `pts`, `wide` along `side`.
static func _sheet(root: Node3D, pts: Array, side: Vector3, wide: float, fine := 0.9) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := pts.size() - 1
	var along := [0.0]
	for k in n:
		along.append(float(along[k]) + (pts[k] as Vector3).distance_to(pts[k + 1]))
	for k in n:
		for j: Array in [[k, 0], [k, 1], [k + 1, 1], [k, 0], [k + 1, 1], [k + 1, 0]]:
			st.set_normal(Vector3(0.4, 0.7, 0.6).normalized())
			st.set_uv(Vector2(float(j[1]) * wide * fine, float(along[j[0]]) / float(along[n])))
			st.add_vertex((pts[j[0]] as Vector3) + side * wide * (float(j[1]) - 0.5))
	DecorMotion._water_part(root, Vector3.ZERO, st.commit(), DecorMotion._material(DecorMotion.FALLS_SHADER, {}))


static func _boulder(st: SurfaceTool, at: Transform3D, half: Vector3, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd * 97
	var cuts: Array[Plane] = [Plane(Vector3.UP, rng.randf_range(0.72, 0.84)), Plane(Vector3.DOWN, 0.7)]
	for k in CUTS:
		var a := TAU * (k + rng.randf_range(-0.25, 0.25)) / CUTS
		cuts.append(
			Plane(Vector3(cos(a), rng.randf_range(-0.25, 0.65), sin(a)).normalized(), rng.randf_range(0.7, 0.86))
		)
	var own := rng.randf_range(-0.06, 0.06)
	for one in cuts:  # (each cut is one flat face: a square of it, trimmed by the other cuts)
		var u := one.normal.cross(Vector3.RIGHT if absf(one.normal.x) < 0.8 else Vector3.FORWARD).normalized() * 2.0
		var v := one.normal.cross(u.normalized()) * 2.0
		var mid := one.normal * one.d
		var face := PackedVector3Array([mid - u - v, mid + u - v, mid + u + v, mid - u + v])
		for other in cuts:
			if other != one:
				face = Geometry3D.clip_polygon(face, other)
		if face.size() < 3:
			continue
		for k in face.size():  # (no corner further out than the round it was cut from)
			face[k] = face[k].limit_length(CORNER)
		if (face[1] - face[0]).cross(face[2] - face[0]).dot(one.normal) > 0.0:
			face.reverse()
		for k in range(1, face.size() - 1):
			for p: Vector3 in [face[0], face[k], face[k + 1]]:
				var tone := ROCK_LOW.lerp(ROCK_HIGH, smoothstep(-0.7, 0.75, p.y))
				tone = tone.darkened(0.1 * (0.5 + 0.5 * sin(p.y * 11.0 + sd))).lightened(maxf(own, 0.0)).darkened(
					maxf(-own, 0.0)
				)
				st.set_normal((at.basis * (one.normal.lerp(p.normalized(), WORN) / half)).normalized())
				st.set_color(tone)
				st.add_vertex(at * (p * half))


## A small round thing (an egg, a bulb, a knob): as round as its few pixels can show.
static func _bead(
	root: Node3D, c: Vector3, r: float, mat: Material, scale := Vector3.ONE, sides := 8, rings := 4
) -> MeshInstance3D:
	var mi := ModelKit.ball(root, c, r, mat, scale, true)
	(mi.mesh as SphereMesh).radial_segments = sides
	(mi.mesh as SphereMesh).rings = rings
	return mi
