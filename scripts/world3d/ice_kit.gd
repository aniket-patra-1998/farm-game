class_name IceKit
extends RefCounted
## Ice and lasting snow (owner, 25 Dec: the polar home, claude/polar-home-design-2026-12-25; ice "B", snowy with clear
## edges): plates of ice and their foot in the water, floes that give under whoever stands on them, a ground of powder,
## icicles, a pine under snow, and the snow a thing always wears (`wear_snow`). What is built of them is PolarKit's.

const FLOE := "floe"         # not-ui (a part's name: it is moved by IceLife)
const SOLID := {"snowy_paint": "coat", "snowy_wall": "wall", "swept_wall": "wall"}   # not-ui (each snowy coat, of what)
const SNOWY := "snowy"       # not-ui
const SWEPT := "swept"       # not-ui
const COAT := &"snow_coat"   # meta: which of them a part's own material merges into
const CUTS := [[1.03, -0.03, 0.0], [0.97, 0.74, 0.75], [0.885, 1.0, 1.0]]  # a plate's sides: width, height, how lit
const TOPS := [[0.0, 0.016], [0.45, 0.012], [0.885, 0.0]]                  # ..and its top's rings: width, how domed
const FOOT_WIDE := 0.085     # how far a plate's foot shows through the water, in tiles
const FOOT_LIFT := 0.0035    # ..and over the water's own surface
const FOOT_IN := 0.95
const FLOE_TALL := 0.07
const FLOE_SITS := 0.02      # a floe's foot over the ground
const ICICLE := Color("#bfe3f4")
const PINE_LOW := Color("#2c7468")
const PINE_HIGH := Color("#3a8a72")
const PINE_UNDER := Color("#2a5f52")
const PINE_SNOW := Color("#dcebfa")
const SNOW_IN := 0.76        # a skirt's snow, against its leaves: how wide, how tall, how high up it, how big, how many
const SNOW_TALL := 0.74
const SNOW_UP := 0.3
const SNOW_CLUMP := 0.92
const SNOW_CLUMPS := 0.42
const GRID := 40             # the powder's sheet, squares a side
const POWDER_SEED := 4

static var _coats := {}      # a coat's name -> its material
static var _worn := {}       # a material's id and coat -> the same under snow


# ---------------------------------------------------------------- the snow a thing always wears


## The shared material the parts of a snowy thing merge into (`named` one of SOLID), as a file names it.
static func coat_named(named: String) -> ShaderMaterial:
	if not _coats.has(named):
		var from := ModelKit.coat() if SOLID[named] == "coat" else ModelKit.wall_coat()
		var m := from.duplicate() as ShaderMaterial
		m.set_shader_parameter("snow_own", (AssetRegistry.NAMED[named] as Dictionary)["snow_own"])
		m.set_meta(ModelKit.WHITE_TWIN, true)
		m.resource_name = named
		_coats[named] = m
	return _coats[named]


## Every painted and patterned part under `root` wears snow whatever the weather (`how`: SNOWY, or SWEPT for one people
## walk on). What already does keeps its own. `deep`: its colours as deep as its paints name them (the owner's pick was
## drawn so, unmerged: a merged part's colour comes out paler), else as pale as the farm's other things.
static func wear_snow(root: Node, how := SNOWY, deep := true) -> void:
	var parts := root.find_children("*", "MeshInstance3D", true, false)   # not-ui (a node class)
	if root is MeshInstance3D:
		parts.append(root)
	for mi: MeshInstance3D in parts:
		if mi.mesh == null:
			continue
		if mi.material_override != null:
			mi.material_override = _snowed(mi.material_override, how, deep)
			continue
		for k in mi.mesh.get_surface_count():
			var was := mi.get_active_material(k)
			var now := _snowed(was, how, deep)
			if now != was:
				mi.set_surface_override_material(k, now)


## A building of the ice, once built: it wears snow, and has no soft shade round its foot (the powder lies over it).
static func settle(root: Node3D) -> void:
	for c in root.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).material_override == ModelKit.shade_material():
			root.remove_child(c)
			c.free()
	wear_snow(root)


static func _snowed(mat: Material, how: String, deep: bool) -> Material:
	var sm := mat as ShaderMaterial
	if sm == null or sm.shader == null or sm.has_meta(COAT):
		return mat
	var named := ""
	if sm.shader.resource_path == ModelKit.WALL_SHADER:
		named = how + "_wall"
	elif ModelKit.is_coatable(sm):
		named = "snowy_paint"   # not-ui
	if named == "":
		return mat
	var key := "%d|%s|%s" % [sm.get_instance_id(), named, deep]
	if not _worn.has(key):
		var m := sm.duplicate() as ShaderMaterial
		m.set_meta(COAT, named)
		if deep:
			var param: String = ModelKit.TINT_PARAMS[sm.shader.resource_path]
			m.set_shader_parameter(param, (sm.get_shader_parameter(param) as Color).srgb_to_linear())
		_worn[key] = m
	return _worn[key]


# ---------------------------------------------------------------- ice


## A plate of ice at `at` (its foot), `r` wide each way: an uneven many-sided slab, a cut edge all round, its top a
## little domed. Vertex colour: how far out, how high (shaders/ice3d).
static func plate(root: Node3D, at: Vector3, r: Vector2, tall: float, turn: float, which: int) -> void:
	var rim := _rim(r, turn, which)
	var n := rim.size()
	var ring := func(wide: float, y: float, k: int) -> Vector3:
		var p := rim[k % n] * wide
		return at + Vector3(p.x, y, p.y)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in n:
		for c in 2:   # (flat sides and a bright cut edge, each face its own)
			var low: Array = CUTS[c]
			var high: Array = CUTS[c + 1]
			var y0 := float(low[1]) * (tall if c > 0 else 1.0)
			var y1 := float(high[1]) * tall
			_quad(st, [ring.call(low[0], y0, k), ring.call(low[0], y0, k + 1), ring.call(high[0], y1, k + 1),
				ring.call(high[0], y1, k)], at, [low[2], low[2], high[2], high[2]], 1.0 if c == 0 else 0.93)
	for k in n:
		for c in 2:
			var a: Array = TOPS[c]
			var b: Array = TOPS[c + 1]
			var q := [ring.call(a[0], tall + float(a[1]), k), ring.call(a[0], tall + float(a[1]), k + 1),
				ring.call(b[0], tall + float(b[1]), k + 1), ring.call(b[0], tall + float(b[1]), k)]
			for i: int in [0, 2, 1, 0, 3, 2]:
				st.set_normal(Vector3.UP)
				st.set_color(Color(a[0] if i < 2 else b[0], 1.0, 0.0))
				st.add_vertex(q[i])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = DecorMotion.ice()
	root.add_child(mi)


## A flat face of a plate's side, facing away from its middle `at`.
static func _quad(st: SurfaceTool, q: Array, at: Vector3, lit: Array, out_by: float) -> void:
	var out: Vector3 = ((q[1] as Vector3) - (q[0] as Vector3)).cross((q[3] as Vector3) - (q[0] as Vector3)).normalized()
	var order := [0, 2, 1, 0, 3, 2]   # (Godot's front is clockwise)
	if out.dot(((q[0] as Vector3) + (q[1] as Vector3)) / 2.0 - at) < 0.0:
		out = -out
		order = [0, 1, 2, 0, 2, 3]
	for i: int in order:
		st.set_normal(out)
		st.set_color(Color(out_by, lit[i], 0.0))
		st.add_vertex(q[i])


static func _rim(r: Vector2, turn: float, which: int) -> Array[Vector2]:
	var rng := RandomNumberGenerator.new()
	rng.seed = which
	var n := rng.randi_range(6, 8)
	var out: Array[Vector2] = []
	for k in n:
		var a := TAU * (k + rng.randf_range(-0.28, 0.28)) / n
		var far := rng.randf_range(0.82, 1.08)
		out.append((Vector2(cos(a), sin(a)) * r * far).rotated(turn))
	return out


## The foot of that plate seen through the water round it.
static func foot(root: Node3D, at: Vector3, r: Vector2, turn: float, which: int) -> void:
	var rim := _rim(r, turn, which)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in rim.size():
		var a := rim[k]
		var b := rim[(k + 1) % rim.size()]
		var a2 := a + a.normalized() * FOOT_WIDE
		var b2 := b + b.normalized() * FOOT_WIDE
		for v: Array in [[a * FOOT_IN, 1.0], [b * FOOT_IN, 1.0], [b2, 0.0], [a * FOOT_IN, 1.0], [b2, 0.0], [a2, 0.0]]:
			st.set_normal(Vector3.UP)
			st.set_color(Color(1, 1, 1, v[1]))
			st.add_vertex(Vector3(at.x + v[0].x, PondModel.WATER_LEVEL + FOOT_LIFT, at.z + v[0].y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = DecorMotion.ice_foot()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## A plate adrift: with `number` at least 0 a part of its own (`floe_<number>_<its width in hundredths>`), which IceLife
## moves; else one of the rest.
static func floe(root: Node3D, at: Vector3, r: Vector2, turn: float, which: int, number := -1) -> void:
	foot(root, at, r, turn, which)
	if number < 0:
		plate(root, at + Vector3(0, FLOE_SITS, 0), r, FLOE_TALL, turn, which)
		return
	var part := Node3D.new()
	part.name = "%s_%d_%d" % [FLOE, number, roundi((r.x + r.y) * 50.0)]
	plate(part, Vector3.ZERO, r, FLOE_TALL, turn, which)
	part.position = at + Vector3(0, FLOE_SITS, 0)
	part.set_meta(ModelKit.KEEP, true)
	root.add_child(part)


static func icicles(root: Node3D, a: Vector3, b: Vector3, which: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = which
	var n := roundi(a.distance_to(b) / 0.085)
	for k in n:
		if rng.randf() < 0.3:
			continue
		var long := rng.randf_range(0.05, 0.15)
		var p := a.lerp(b, (k + rng.randf_range(0.2, 0.8)) / n)
		ModelKit.cylinder(root, p - Vector3(0, long, 0), 0.003, long, ModelKit.paint(ICICLE),
			rng.randf_range(0.011, 0.018), 5)


# ---------------------------------------------------------------- powder


## Snow on the ground from `lo` to `hi` (x and z): one lying sheet with soft swells, a heap at each of `heaps` ([x, z,
## half width, half depth, height]), open where the lake is (`lake`: its middle, its half sizes), its edge ragged.
static func ground(root: Node3D, lo: Vector2, hi: Vector2, lake: Vector4, heaps: Array) -> void:
	var swell := FastNoiseLite.new()
	swell.seed = POWDER_SEED
	swell.frequency = 0.55
	var off := func(x: float, z: float) -> float: return Vector2((x - lake.x) / lake.z, (z - lake.y) / lake.w).length()
	var high := func(x: float, z: float) -> float:
		var edge := minf(minf(x - lo.x, hi.x - x), minf(z - lo.y, hi.y - z))
		var h := 0.045 + 0.035 * swell.get_noise_2d(x * 2.0, z * 2.0) + 0.012 * swell.get_noise_2d(x * 9.0, z * 9.0)
		for q: Array in heaps:
			var d := Vector2((x - float(q[0])) / float(q[2]), (z - float(q[1])) / float(q[3])).length()
			h += float(q[4]) * pow(clampf(1.0 - d, 0.0, 1.0), 1.5)
		h = lerpf(0.02, h, smoothstep(1.0, 1.22, off.call(x, z)))
		return h * smoothstep(-0.02, 0.16, edge + 0.05 * swell.get_noise_2d(x * 5.0 + 9.0, z * 5.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := (hi - lo) / GRID
	for i in GRID:
		for k in GRID:
			var a := lo + step * Vector2(i, k)
			var b := a + step
			if off.call((a.x + b.x) / 2.0, (a.y + b.y) / 2.0) < 0.95:
				continue
			var q := [Vector3(a.x, high.call(a.x, a.y), a.y), Vector3(b.x, high.call(b.x, a.y), a.y),
				Vector3(b.x, high.call(b.x, b.y), b.y), Vector3(a.x, high.call(a.x, b.y), b.y)]
			for v: int in [0, 1, 2, 0, 2, 3]:
				st.set_smooth_group(0)
				st.add_vertex(q[v])
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = SnowDrifts.lasting()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


# ---------------------------------------------------------------- a pine under snow


## The farm's pine (Objects3D.pine) in a colder green, snow on its skirts.
static func pine() -> Node3D:
	var made := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	ModelKit.cylinder(made, Vector3.ZERO, Objects3D.PINE_TRUNK_R, Objects3D.PINE_TALL,
		ModelKit.paint(Objects3D.PINE_BARK), Objects3D.PINE_TRUNK_R * 0.3, 6)
	var leaves := LeafClumps.begin()
	var snow := LeafClumps.begin()
	for k in Objects3D.PINE_TIERS:
		var up := float(k) / (Objects3D.PINE_TIERS - 1)
		var y := lerpf(Objects3D.PINE_SKIRTS.x, Objects3D.PINE_SKIRTS.y, up)
		var r := lerpf(Objects3D.PINE_WIDE.x, Objects3D.PINE_WIDE.y, up)
		var tall := lerpf(Objects3D.PINE_SKIRT_TALL.x, Objects3D.PINE_SKIRT_TALL.y, up)
		var clumps := lerpf(Objects3D.PINE_CLUMPS.x, Objects3D.PINE_CLUMPS.y, up)
		ModelKit.cylinder(made, Vector3(0, y, 0), r * Objects3D.PINE_UNDER, tall, ModelKit.paint(PINE_UNDER), 0.0, 8)
		LeafClumps.over_cone(leaves, Vector3(0, y, 0), r, tall, Objects3D.PINE_CLUMP, int(clumps),
			PINE_LOW.lerp(PINE_HIGH, rng.randf()), rng, Vector2(up * 0.8, up * 0.8 + 0.2))
		LeafClumps.over_cone(snow, Vector3(0, y + tall * SNOW_UP, 0), r * SNOW_IN, tall * SNOW_TALL,
			Objects3D.PINE_CLUMP * SNOW_CLUMP, int(clumps * SNOW_CLUMPS), PINE_SNOW, rng, Vector2(0.8, 1.0))
	# (no snow on the cones: a weak phone draws a share of the leaves, and between them it read as bare white)
	wear_snow(made.get_child(0))
	LeafCull.seen(leaves, PaintedCrops.facing().z, Objects3D.PINE_CLUMP)
	LeafCull.seen(snow, PaintedCrops.facing().z, Objects3D.PINE_CLUMP)
	for b: Array in [[LeafClumps.end(made, leaves), false], [LeafClumps.end(made, snow), true]]:
		(b[0] as MeshInstance3D).material_override = _leaves(b[1])
	return ModelKit.bake(made)


## The farm's leaves, swaying, that always wear snow as a tree does in winter, or (`white`) are all snow.
static func _leaves(white: bool) -> ShaderMaterial:
	var key := "leaves %s" % white   # not-ui
	if not _coats.has(key):
		var m := ModelKit.sprays(0.0, TreeSpec.SWAY).duplicate() as ShaderMaterial
		m.set_shader_parameter("snow_own", (AssetRegistry.NAMED["snowy_paint"] as Dictionary)["snow_own"])
		if white:
			m.set_shader_parameter("snow_from", -2.0)
			m.set_shader_parameter("snow_leaf", -1.0)
		_coats[key] = m
	return _coats[key]
