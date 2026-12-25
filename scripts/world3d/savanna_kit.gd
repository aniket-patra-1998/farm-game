class_name SavannaKit
extends RefCounted
## The Savanna Habitat (owner, 25 Dec: "way simpler and better"): one lodge under thatch, one round lake, calm dry
## ground, three boulders, and the farm's own trees and bushes along the fence. Its house is the homes' own
## (BuildingModel, the timber kit), its rooms the Zoo's (ZooKit.room), its water the farm's (PondModel). What is its own
## is here, each a feature of its record in data/building_models.json:
##   savanna_front   the thatch, and two open rooms under one low roof (`lofts`: two more above them)
##   savanna_ground  dry grass, sandier by the water
##   watering_hole   the lake (`at`, `rx`, `rz`), its shore open where its animals come in (WAY_IN)
##   savanna_rocks   boulders
##   zoo_wood, zoo_plants   the trees and bushes, in the record's own colours (`wood`, `leaf`), as a Zoo's are
## Places are in tiles from the plot's back left corner.

const LINING := Color("#8f6238")
const STONE := Color("#a87f55")
const PLASTER := Color("#bd6a26")
const DARK := Color("#3a1f10")
const DEEP := 0.52
const EDGE := 0.05
const HALF := 0.05           # half the post between its two rooms
const LEAF := 0.25
const TALL := 0.9
const PENT_RISE := 0.13
const PENT_RUN := 0.58
const COURSE := 0.15         # the thatch: each course of it covers this much of the slope, its bundles are this wide,
const BUNDLE := 0.1        # ..this long and this thick, and hang this unevenly
const BUNDLE_LONG := 0.25
const BUNDLE_THICK := 0.046
const RAGGED := 0.01
const EAVE_OVER := 0.05     # ..and hangs this far over the eave
const GOLDS := ["#c98f34", "#c2872f", "#cf963a", "#b87c28"]   # not-ui
const GRID := 36
const WAY_IN: Array[float] = [-1.0, -0.45, 0.05]   # the lake's open shore, where its animals come in: no reeds
const DRY := Color("#d9b660")
const DRIER := Color("#c49a4c")
const SAND := Color("#e6c891")
const LAWN := Color("#6f9238")
const SHORE := Color("#b07c3e")
const ROCK_HIGH := Color("#e0b27c")
const ROCK_LOW := Color("#8f5836")
const CUTS := 7             # a boulder's flat faces round it; how finely it is made
const BOULDER_SIDES := 16
const BOULDER_RINGS := 10
const TUFT_GOLD := Color("#d8b45a")

const UNSEEN: Array[Vector3] = [Vector3.DOWN, Vector3.BACK]   # a bundle's under side, and its head

const FEATURES := ["savanna_front", "savanna_ground", "watering_hole", "savanna_rocks"]   # not-ui (record keys)
const LOFT_UP := 0.03        # its upper rooms, at its biggest: over the low roof, this far each side of the middle..
const LOFT_ALONG := 0.6
const LOFT_HALF := 0.44      # ..half this wide, this tall and deep
const LOFT_TALL := 0.5
const LOFT_DEEP := 0.14
const LOFT_LEAF := 0.16
const TUFTS := 46            # dry grass standing along its fence: how many, how big
const TUFT := 0.75

static var _tufts: ShaderMaterial
static var _tops := {}       # a pile and a place on it -> how high it is there


static func feature(ctx: Dictionary, f: Dictionary) -> bool:
	match str(f.get("type", "")):
		"savanna_front":
			_front(ctx, f)
		"savanna_ground":
			_ground(ctx)
		"watering_hole":
			PondModel.build(ctx["root"], Vector3(f["at"][0], 0.0, f["at"][1]), f["rx"], f["rz"], int(f.get("seed", 5)), 2, true,
				false, false, [] as Array[float], 0.0, LinkModels.WALL_STONE, WAY_IN, 0.9, SHORE)
		"savanna_rocks":
			_rocks(ctx["root"], f)
		_:
			return false
	return true


static func measures(s: Dictionary, fp: Vector2i) -> Dictionary:
	var body: Dictionary = s["body"]
	var mid := float(body["at"][0]) * fp.x
	var half_w := float(body["w"]) * fp.x / 2.0
	return {"mid": mid, "left": mid - half_w + EDGE, "right": mid + half_w - EDGE,
		"loft": BuildingSpec.PLINTH + TALL + 0.07 + PENT_RISE + LOFT_UP,
		"front": (float(body["at"][1]) + float(body["d"]) / 2.0) * fp.y}


## Its rooms, in ZooKit.rooms' own terms.
static func rooms(s: Dictionary, fp: Vector2i) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var m := measures(s, fp)
	for side: float in [-1.0, 1.0]:
		var end: float = m["left"] if side < 0.0 else m["right"]
		var post: float = float(m["mid"]) + side * HALF
		out.append({"at": Vector3((end + post) / 2.0, BuildingSpec.PLINTH + ZooKit.FLOOR, float(m["front"]) + DEEP),
			"leaf": LEAF, "loft": false, "wide": absf(end - post), "tall": TALL - ZooKit.FLOOR})
	if ZooKit.of(s, "savanna_front").get("lofts", false):
		for side: float in [-1.0, 1.0]:
			out.append({"at": Vector3(float(m["mid"]) + side * LOFT_ALONG, float(m["loft"]) + ZooKit.FLOOR,
				float(m["front"]) + LOFT_DEEP), "leaf": LOFT_LEAF, "loft": true, "wide": LOFT_HALF * 2.0,
				"tall": LOFT_TALL - ZooKit.FLOOR})
	return out


## Before its rooms: where the home's "z z z" rises at night.
static func doorstep(s: Dictionary, fp: Vector2i) -> Vector3:
	var m := measures(s, fp)
	return Vector3(m["mid"], 0.0, float(m["front"]) + DEEP + 0.1)


# ---------------------------------------------------------------- thatch


## Thatch over the slope from the eave's end `e0` along `along` and up `up`: courses of bundles, each course over the
## one below it, ragged at their feet.
static func _course_over(root: Node3D, e0: Vector3, along: Vector3, up: Vector3, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var u := along.normalized()
	var v := up.normalized()
	var normal := u.cross(v)
	if normal.y < 0.0:
		normal = -normal
	var courses := maxi(2, roundi(up.length() / COURSE))
	var n := maxi(2, roundi(along.length() / BUNDLE))
	e0 -= v * EAVE_OVER
	up += v * EAVE_OVER
	var wide := along.length() / n
	for k in courses:
		var foot := up.length() * k / courses
		for q in n:
			var long := BUNDLE_LONG + rng.randf_range(-RAGGED, RAGGED)
			var tone := Color.html(GOLDS[rng.randi() % GOLDS.size()]).darkened(0.05 * (1.0 - float(k) / courses))
			var mi := ModelKit.faced_box(root, Vector3(-wide * 0.51, 0.0, 0.0), Vector3(wide * 0.51, BUNDLE_THICK, long),
				ModelKit.paint(tone), UNSEEN)
			if mi == null:
				continue
			# (each lies on the course under it: its foot lifted, its head tucked in)
			var lean := Basis(u, normal, v) * Basis(Vector3.RIGHT, 0.12)
			mi.transform = Transform3D(lean.rotated(normal, rng.randf_range(-0.012, 0.012)),
				e0 + u * wide * (q + 0.5) + v * (foot - 0.02 - rng.randf() * RAGGED)
				+ normal * (0.022 + 0.005 * rng.randf()))


	# (a roll along its eave, so the edge is clean and thick)
	TimberKit.beam(root, e0 - v * 0.012 + normal * 0.012, e0 + along - v * 0.012 + normal * 0.012, 0.062,
		ModelKit.paint(Color.html(GOLDS[3])))


## A roof's slope, and not the narrow strip its eaves kick out in (the thatch hangs over that).
static func _broad(slope: Array) -> bool:
	return (slope[0] as Vector3).distance_to(slope[3]) > COURSE


## A ridge's roll of thatch from `a` to `b`, tied down.
static func _ridge(root: Node3D, a: Vector3, b: Vector3, r: float) -> void:
	TimberKit.beam(root, a, b, r * 1.7, ModelKit.paint(Color.html(GOLDS[2])))
	var n := maxi(2, roundi(a.distance_to(b) / 0.26))
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		var way := (b - a).normalized() * 0.014
		TimberKit.beam(root, p - way, p + way, r * 2.0, ModelKit.paint(DARK.lightened(0.15)))


# ---------------------------------------------------------------- the house's front


static func _front(ctx: Dictionary, f: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var s: Dictionary = ctx["spec"]
	var m := measures(s, Vector2i(roundi(float(ctx["fw"])), roundi(float(ctx["fd"]))))
	var trim := ModelKit.paint(Color.html(str(s["trim"])))
	var wall := ModelKit.surface(PLASTER, "plaster")
	var stone := ModelKit.surface(STONE, "stone")
	var mid: float = m["mid"]
	var y0 := BuildingSpec.PLINTH
	var z0: float = m["front"]
	var z1 := z0 + DEEP
	var r: Dictionary = s["roof"]
	var lo: Vector3 = ctx.get("upper_lo", ctx["lo"])   # (what its high roof stands on: the storey above, once it has one)
	var hi: Vector3 = ctx.get("upper_hi", ctx["hi"])
	var rise := float(r["pitch"]) * minf(hi.x - lo.x, hi.z - lo.z) / 2.0
	var slopes := ModelKit.roof_slopes("gable", lo, hi, rise, float(r["overhang"]))
	for q: Array in slopes:
		# (its back is never seen)
		if ((q[0] as Vector3).z + (q[1] as Vector3).z) / 2.0 > (lo.z + hi.z) / 2.0 + 0.01 and _broad(q):
			_course_over(root, q[0], q[1] - q[0], q[3] - q[0], 11)
			_ridge(root, (q[3] as Vector3) + Vector3(0, 0.05, 0), (q[2] as Vector3) + Vector3(0, 0.05, 0), 0.055)
	ModelKit.box(root, Vector3(float(m["left"]) - 0.06, 0, z0), Vector3(float(m["right"]) + 0.06, y0, z1 + 0.06), stone)
	for x: Array in [[m["left"], mid - HALF], [mid + HALF, m["right"]]]:
		ZooKit.room(root, Vector3(x[0], y0, z0), Vector3(x[1], y0 + TALL, z1), LEAF, trim, wall, LINING)
	# (one roof over both: a long low slope on under the high one)
	var a := Vector3(float(m["left"]) - 0.12, y0 + TALL + 0.07, z0 + PENT_RUN)
	var long := float(m["right"]) + 0.12 - a.x
	var up := Vector3(0, PENT_RISE, -PENT_RUN)
	ModelKit.box(root, Vector3(a.x, y0 + TALL + 0.05, z0), Vector3(a.x + long, y0 + TALL + 0.08, a.z - 0.05), trim)
	var under := ModelKit.box(root, Vector3(0, -0.03, -up.length()), Vector3(long, 0.012, 0.03),
		ModelKit.paint(Color.html(GOLDS[3]).darkened(0.2)))
	under.transform = Transform3D(Basis(Vector3.RIGHT, atan2(PENT_RISE, PENT_RUN)), a) * under.transform
	_course_over(root, a, Vector3(long, 0, 0), up, 20)
	if f.get("lofts", false):
		for side: float in [-1.0, 1.0]:
			var x := mid + side * LOFT_ALONG
			ZooKit.room(root, Vector3(x - LOFT_HALF, m["loft"], z0 - 0.02), Vector3(x + LOFT_HALF, float(m["loft"]) + LOFT_TALL,
				z0 + LOFT_DEEP), LOFT_LEAF, trim, wall, LINING)


# ---------------------------------------------------------------- the ground


## How far (`x`, `z`) is from the middle of the lake `f`: 1 at its shore.
static func off_middle(f: Dictionary, x: float, z: float) -> float:
	return Vector2((x - float(f["at"][0])) / float(f["rx"]), (z - float(f["at"][1])) / float(f["rz"])).length()


static func _ground(ctx: Dictionary) -> void:
	var root: Node3D = ctx["root"]
	var hole := ZooKit.of(ctx["spec"], "watering_hole")
	var blot := FastNoiseLite.new()
	blot.seed = 4
	blot.frequency = 0.6
	var fine := FastNoiseLite.new()
	fine.seed = 9
	fine.frequency = 2.6
	var size := Vector2(float(ctx["fw"]), float(ctx["fd"]))
	var tone := func(x: float, z: float) -> Color:
		var c := DRY.lerp(DRIER, smoothstep(-0.25, 0.35, blot.get_noise_2d(x, z)))
		var off := off_middle(hole, x, z)
		c = c.lerp(SAND, 1.0 - smoothstep(1.08, 1.42, off + 0.1 * fine.get_noise_2d(x, z)))
		var edge := minf(minf(x, size.x - x), minf(z, size.y - z)) + 0.1 * fine.get_noise_2d(x, z)
		return LAWN.lerp(c, smoothstep(0.1, 0.34, edge))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lo := Vector2(0.08, 0.08)
	var step := (size - lo * 2.0) / GRID
	for i in GRID:
		for k in GRID:
			for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var p := lo + step * (Vector2(i, k) + c)
				st.set_normal(Vector3.UP)
				st.set_color((tone.call(p.x, p.y) as Color).srgb_to_linear())
				st.add_vertex(Vector3(p.x, 0.0145, p.y))
	st.index()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = ModelKit.paint(Color.WHITE)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## The dry grass along the fence of its land: made anew for each (its gold is not a kept model's), one draw.
static func tufts() -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var feet := []
	for k in TUFTS:
		feet.append([Vector3(rng.randf_range(0.5, 4.6), 0.015, rng.randf_range(4.72, 4.86)),
			Vector3(rng.randf_range(4.6, 4.85), 0.015, rng.randf_range(0.6, 4.8)),
			Vector3(rng.randf_range(0.2, 0.5), 0.015, rng.randf_range(0.5, 4.7))][k % 3])
	var made := Node3D.new()
	grass(made, feet, TUFT)
	return made


## Dry grass standing about: the lawn's own tufts in gold.
static func grass(root: Node3D, feet: Array, size: float) -> void:
	if _tufts == null:
		_tufts = Tufts.grass_material().duplicate() as ShaderMaterial
		_tufts.set_shader_parameter("lawn_rect", Vector4.ZERO)
		_tufts.set_shader_parameter("meadow_rect", Vector4.ZERO)
		_tufts.set_shader_parameter("plain", TUFT_GOLD)
		_tufts.set_shader_parameter("foot_tone", Vector3(0.78, 0.7, 0.55))
	var mi := Tufts.grass(root, feet, size)
	if mi != null:
		mi.material_override = _tufts
		mi.mesh.surface_set_material(0, _tufts)


## A pile of boulders leaning on one another: `rocks`: [x, height of its middle, z, half sizes x y z, turn, lean].
static func _rocks(root: Node3D, f: Dictionary) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in (f["rocks"] as Array).size():
		var row: Array = f["rocks"][k]
		_boulder(st, Transform3D(Basis.from_euler(Vector3(float(row[7]), float(row[6]), float(row[7]) * 0.6)),
			Vector3(row[0], row[1], row[2])), Vector3(row[3], row[4], row[5]), k + 1)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = ModelKit.paint(Color.WHITE)
	root.add_child(mi)


## How high the pile `f` stands at `x`, `z`: where one on it has its feet.
static func top_of(f: Dictionary, x: float, z: float) -> float:
	var key := [f["rocks"], x, z]
	if not _tops.has(key):
		_tops[key] = _measured_top(f, x, z)
	return _tops[key]


static func _measured_top(f: Dictionary, x: float, z: float) -> float:
	var holder := Node3D.new()
	_rocks(holder, f)
	var points := (holder.get_child(0) as MeshInstance3D).mesh.get_faces()
	holder.free()
	var top := 0.0
	for k in range(0, points.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(x, 5.0, z), Vector3.DOWN, points[k],
			points[k + 1], points[k + 2])
		if hit != null:
			top = maxf(top, (hit as Vector3).y)
	return top


## One boulder: a ball with flat faces cut off it, as weather splits stone; paler where the sun and rain reach, darker
## and redder low down, faint bands across it.
static func _boulder(st: SurfaceTool, at: Transform3D, half: Vector3, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd * 97
	var cuts: Array[Plane] = [Plane(Vector3.UP, rng.randf_range(0.72, 0.84)), Plane(Vector3.DOWN, 0.7)]
	for k in CUTS:
		var a := TAU * (k + rng.randf_range(-0.25, 0.25)) / CUTS
		cuts.append(Plane(Vector3(cos(a), rng.randf_range(-0.25, 0.65), sin(a)).normalized(), rng.randf_range(0.7, 0.86)))
	var own := rng.randf_range(-0.06, 0.06)
	var spot := func(i: int, j: int) -> Vector3:
		var up := PI * j / BOULDER_RINGS
		var d := Vector3(sin(up) * cos(TAU * i / BOULDER_SIDES), cos(up), sin(up) * sin(TAU * i / BOULDER_SIDES))
		var r := 1.0
		for c in cuts:
			var facing := d.dot(c.normal)
			if facing > 0.01:
				r = minf(r, c.d / facing)
		return d * r
	for j in BOULDER_RINGS:
		for i in BOULDER_SIDES:
			var q: Array[Vector3] = [spot.call(i, j), spot.call(i + 1, j), spot.call(i + 1, j + 1), spot.call(i, j + 1)]
			for tri: Array in [[0, 2, 1], [0, 3, 2]]:
				if (q[tri[1]] - q[tri[0]]).cross(q[tri[2]] - q[tri[0]]).length() < 0.00001:
					continue
				for v: int in tri:
					var p := q[v]
					var tone := ROCK_LOW.lerp(ROCK_HIGH, smoothstep(-0.7, 0.75, p.y))
					tone = tone.darkened(0.1 * (0.5 + 0.5 * sin(p.y * 11.0 + sd))).lightened(maxf(own, 0.0)).darkened(maxf(-own, 0.0))
					st.set_smooth_group(-1)
					st.set_color(tone.srgb_to_linear())
					st.add_vertex(at * (p * half))
