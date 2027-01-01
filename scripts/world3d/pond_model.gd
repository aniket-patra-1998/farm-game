class_name PondModel
extends RefCounted
## A pond that sits in the ground (our own look, beyond FarmVille's flat blue ovals): an uneven shoreline, a
## muddy bank sloping down from a grassy lip into a bowl, water standing a little below the ground that is
## clear and pale over the shallows and deep green-blue in the middle (shaders/water3d `shore_fade`, so the
## sloping bed shows through at the edge), pebbles in the shallows, clusters of stones, cattails and lily pads.
## Shared by the small pond decoration and the Duck Pond; `seed_value` makes each one its own.

const SHORE_POINTS := 36
const WOBBLE := [[3.0, 0.07], [5.0, 0.045], [8.0, 0.02]]   # the shoreline's bumps: [how many round, how big]
const LIP := 1.1             # the grassy lip, out from the shore (of the shore's radius)
# Every height stands above the farm's ground (y 0): the ground is one solid sheet that would hide anything
# below it, so the pond is a low raised bank round a shallow bowl, and the water shows its depth by colour.
const LIP_EDGE := 0.003      # the lip's outer edge, just above the lawn (no flicker against it)
const LIP_HEIGHT := 0.045    # the bank's top
const SHORE_HEIGHT := 0.035  # where it meets the water
const BED_IN := 0.88         # where the bank reaches the bed underwater (of the shore's radius)
const BED_HEIGHT := 0.012    # the bed there
const DEEP := 0.55           # where the bowl's floor begins (of the shore's radius)
const DEEP_HEIGHT := 0.005   # and its height: the lowest point, still above the ground
const WATER_LEVEL := 0.03    # the water stands a little under the bank's top
const GRASS := Color("#4f7a30")   # (close to the lawn, so the lip blends into it)
const MUD := Color("#6e5634")
const BED := Color("#3e3424")
const STONE := Color("#9a9588")
const REED := Color("#6f9a3c")
const CATTAIL := Color("#6b4423")
const PAD := Color("#4f9a3a")
const PAD_SIDES := 16        # a pad's wedges round..
const PAD_NOTCH := 2         # ..this many of them cut out for its notch
const PAD_INNER := 0.72      # where its flat middle gives way to its rim (of its radius)..
const PAD_CURL := 0.07       # ..which turns up this much (of its radius)
const REED_LEAVES := 13     # the reeds: this many long slim leaves to a clump..
const REED_WIDE := 0.022     # ..each this wide at its foot, tapering to a point, with..
const CATTAILS := 3          # ..this many cattails standing out of it
const LILY_WHITE := Color("#ffffff")   # a water lily in flower (the white one only: owner, 17 Dec)..
const LILY_BASE := Color("#f7ebe4")    # ..its petals a touch warmer at their foot..
const LILY_GOLD := Color("#f2c230")    # ..round its golden heart..
const LILY_SIZE := 0.85      # ..across its outer petals, of its pad's radius..
const LILY_RISE := 0.004     # ..sitting this far over the pad
# Its petals, the flat ring and the cupped one: [how many, length (of its size), width (of its length), lift
# (radians), turned (of one's share)].
const LILY_RINGS := [[8, 1.0, 0.36, 0.38, 0.0], [7, 0.72, 0.42, 0.95, 0.5]]
const LILY_HEART := 0.2      # its heart: this share of its size across..
const LILY_HEART_UP := 0.32  # ..and this high
const LILY_HEART_SIDES := 7
const GATE_CLEAR := 0.45     # reeds keep this far round (radians) from a gate in the kerb
const WALL_OUT := 1.04       # a walled pond's thin stone kerb runs round it here (of the shore's radius)..
const WALL_PIECES := 40      # ..drawn in this many straight pieces round
const PIER_CLEAR := 0.03     # the wall's ends either side of a way through stand clear of it by this much

static var _pad := {}   # the pads' one material, once made



## Builds a pond under `root`, centred at `c`, `rx` by `rz` at its shore. `still`: its reeds do not sway (a
## building made as a file moves only by its named parts).
## `wall`: a low stone wall round it (a built pond's shore is smooth), open at each angle of `gaps` for a way
## through `gap_wide` across (a bridge's end), a pier either side, and at each angle of `gates` for a plain gap
## `gate_wide` across (where animals walk in and out: claude/home-moments-staged-design-2026-12-17).
static func build(root: Node3D, c: Vector3, rx: float, rz: float, seed_value: int, lilies := 4,
		still := false, blooms := false, wall := false, gaps: Array[float] = [], gap_wide := 0.0,
		wall_col := LinkModels.WALL_STONE, gates: Array[float] = [], gate_wide := 0.0,
		lip := GRASS, shape := PackedFloat32Array()) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + 13
	var phase := rng.randf() * TAU
	var shore := PackedFloat32Array()   # the shore's reach at each point round, as a share of the ellipse
	for k in SHORE_POINTS:
		var a := TAU * k / SHORE_POINTS
		var r := 1.0
		if not wall:
			for w: Array in WOBBLE:
				r += float(w[1]) * sin(float(w[0]) * a + phase * float(w[0]))
		shore.append(r * (shape[k] if not shape.is_empty() else 1.0))
	if wall:
		var ways: Array[float] = gaps.duplicate()
		var wides: Array[float] = []
		for g in gaps:
			wides.append(gap_wide)
		for g in gates:   # (the gates: plain gaps where animals walk in and out: HomeEvents)
			ways.append(g)
			wides.append(gate_wide)
		_wall(root, c, rx, rz, rng, ways, wides, wall_col)
	root.add_child(_ground(c, rx, rz, shore, wall or not shape.is_empty(), lip))
	var water := MeshInstance3D.new()
	water.mesh = _surface(c, rx, rz, shore)
	water.material_override = ModelKit.pond_water()
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(water)
	_shallows(root, c, rx, rz, shore, rng)
	if not wall:   # (a walled pond's shore is its wall, no loose stones under it)
		_stones(root, c, rx, rz, shore, rng)
	_cattails(root, c, rx, rz, shore, rng, still, gates)
	_lilies(root, c, rx * (1.75 if not shape.is_empty() else 1.0), rz * (1.75 if not shape.is_empty() else 1.0),
		rng, lilies, blooms)


## The thin stone kerb round a built pond (owner, 16 Dec: walls "very thin"): the stone wall's cap stone
## (LinkModels.stone_kerb, `col` its colour) piece by piece round the shore, open at each angle of `gaps` for
## its `wides` across, its ends standing clear of what goes through (owner, 16 Dec: no pillars).
static func _wall(root: Node3D, c: Vector3, rx: float, rz: float, rng: RandomNumberGenerator, gaps: Array[float],
		wides: Array[float], col: Color) -> void:
	var opens: Array[float] = []   # (half of each opening, as an angle round, by the wall's reach there)
	var cuts_at: Array[float] = []   # (where the wall stops either side of each opening)
	for i in gaps.size():
		var g := gaps[i]
		var reach := Vector2(cos(g) * rx, sin(g) * rz).length() * WALL_OUT
		opens.append((wides[i] / 2.0 + PIER_CLEAR) / reach)
		cuts_at.append(g - opens[-1])
		cuts_at.append(g + opens[-1])
	var spans: Array = []   # [from, to] angles of wall: each stretch between cuts that is not an opening
	if gaps.is_empty():
		spans.append([0.0, TAU])
	else:
		var cuts: Array[float] = []
		for a in cuts_at:
			cuts.append(fposmod(a, TAU))
		cuts.sort()
		for k in cuts.size():
			var from := cuts[k]
			var to := cuts[(k + 1) % cuts.size()] + (TAU if k == cuts.size() - 1 else 0.0)
			var mid := (from + to) / 2.0
			var open := false
			for i in gaps.size():
				open = open or absf(angle_difference(mid, gaps[i])) < opens[i]
			if not open:
				spans.append([from, to])
	for span: Array in spans:
		var from: float = span[0]
		var to: float = span[1]
		var pieces := maxi(1, roundi((to - from) / TAU * WALL_PIECES))
		for k in pieces:
			var a0 := lerpf(from, to, float(k) / pieces)
			var a1 := lerpf(from, to, float(k + 1) / pieces)
			LinkModels.stone_kerb(root, c + Vector3(cos(a0) * rx * WALL_OUT, 0, sin(a0) * rz * WALL_OUT),
				c + Vector3(cos(a1) * rx * WALL_OUT, 0, sin(a1) * rz * WALL_OUT), col, rng)


## Where the shore is at point `k` round (on the ground), times `out`.
static func _at(c: Vector3, rx: float, rz: float, shore: PackedFloat32Array, k: int, out: float, y: float) -> Vector3:
	var a := TAU * (k % SHORE_POINTS) / SHORE_POINTS
	var r := shore[k % SHORE_POINTS] * out
	return c + Vector3(cos(a) * rx * r, y, sin(a) * rz * r)


## The bank and the bed: rings from the grassy lip down past the shore into a bowl, coloured grass to mud to
## the dark bed, in one mesh (its own colours, so it is one draw).
static func _ground(c: Vector3, rx: float, rz: float, shore: PackedFloat32Array, grassy := false,
		lip := GRASS) -> MeshInstance3D:
	# Each ring: [out, height, colour]. A walled pond's bank is grass down to the water (owner, 16 Dec: grassy).
	var bank := GRASS.darkened(0.12) if grassy else MUD
	var rings := [[LIP, LIP_EDGE, lip], [1.04, LIP_HEIGHT, GRASS if grassy else lip.lerp(MUD, 0.5)],
		[1.0, SHORE_HEIGHT, bank],
		[BED_IN, BED_HEIGHT, MUD.lerp(BED, 0.5)], [DEEP, DEEP_HEIGHT, BED]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in rings.size() - 1:
		var a: Array = rings[ring]
		var b: Array = rings[ring + 1]
		for k in SHORE_POINTS:
			var p0 := _at(c, rx, rz, shore, k, a[0], a[1])
			var p1 := _at(c, rx, rz, shore, k + 1, a[0], a[1])
			var q0 := _at(c, rx, rz, shore, k, b[0], b[1])
			var q1 := _at(c, rx, rz, shore, k + 1, b[0], b[1])
			for v: Array in [[p0, a[2]], [q1, b[2]], [q0, b[2]], [p0, a[2]], [p1, a[2]], [q1, b[2]]]:
				st.set_color(Color(v[1], 0.0))   # (alpha 0: matte, when a file draws it with the master shader)
				st.add_vertex(v[0])
	# The bowl's floor.
	var floor_y := DEEP_HEIGHT
	for k in SHORE_POINTS:
		for v: Vector3 in [c + Vector3(0, floor_y, 0), _at(c, rx, rz, shore, k, DEEP, floor_y),
				_at(c, rx, rz, shore, k + 1, DEEP, floor_y)]:
			st.set_color(Color(BED.darkened(0.15), 0.0))
			st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _pad_material()   # (one paint with the pads: one draw, not one of its own)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Water alone, its shore something else's (a frozen lake's ice: PolarKit).
static func still(c: Vector3, half: Vector2) -> MeshInstance3D:
	var shore := PackedFloat32Array()
	shore.resize(SHORE_POINTS)
	shore.fill(1.0)
	var mi := MeshInstance3D.new()
	mi.mesh = _surface(c, half.x, half.y, shore)
	mi.material_override = ModelKit.pond_water()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## The water's surface: a fan just under the ground, its UV.x the way out from the middle (0) to the shore (1)
## for the shader's shallows.
static func _surface(c: Vector3, rx: float, rz: float, shore: PackedFloat32Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for k in SHORE_POINTS:
		for v: Array in [[c + Vector3(0, WATER_LEVEL, 0), 0.0], [_at(c, rx, rz, shore, k, 1.01, WATER_LEVEL), 1.0],
				[_at(c, rx, rz, shore, k + 1, 1.01, WATER_LEVEL), 1.0]]:
			st.set_uv(Vector2(float(v[1]), 0.0))
			st.add_vertex(v[0])
	return st.commit()


## Pebbles on the bed in the shallows, seen through the clear edge of the water.
static func _shallows(root: Node3D, c: Vector3, rx: float, rz: float, shore: PackedFloat32Array,
		rng: RandomNumberGenerator) -> void:
	for k in 10:
		var i := rng.randi_range(0, SHORE_POINTS - 1)
		var out := rng.randf_range(0.82, 0.95)
		var p := _at(c, rx, rz, shore, i, out, lerpf(BED_HEIGHT, SHORE_HEIGHT, (out - BED_IN) / (1.0 - BED_IN)))
		ModelKit.facet_ball(root, p, rng.randf_range(0.015, 0.03), ModelKit.paint(STONE.darkened(rng.randf() * 0.3)),
			Vector3(1.3, 0.6, 1.0))


## Stones in a few clusters on the bank (not an even ring): a big one and smaller ones leaning on it.
static func _stones(root: Node3D, c: Vector3, rx: float, rz: float, shore: PackedFloat32Array,
		rng: RandomNumberGenerator) -> void:
	for cluster in 4:
		var i := int(SHORE_POINTS * (cluster + rng.randf() * 0.5) / 4.0)
		for k in rng.randi_range(3, 5):
			var p := _at(c, rx, rz, shore, i + k - 1, rng.randf_range(1.0, 1.12), LIP_HEIGHT * 0.6)
			var size := rng.randf_range(0.05, 0.1) if k == 0 else rng.randf_range(0.025, 0.055)
			var stone := ModelKit.facet_ball(root, p + Vector3(0, size * 0.25, 0), size,
				ModelKit.paint(STONE.darkened(rng.randf() * 0.25).lerp(Color("#8a8a6a"), rng.randf() * 0.3)),
				Vector3(1.25, 0.7, 1.0))
			stone.rotation.y = rng.randf() * TAU


## Cattails and reeds in clumps at the water's edge: thin leaves and stalks with brown heads.
static func _cattails(root: Node3D, c: Vector3, rx: float, rz: float, shore: PackedFloat32Array,
		rng: RandomNumberGenerator, still := false, gates: Array[float] = []) -> void:
	# Reeds: a clump of long slim leaves fanning out of the water's edge, in the farm's painted look, with a few
	# cattails standing out of it: a slim stalk and a soft, rounded brown head (owner, 17 Dec: the pond's plants in
	# one look, new not old; all of them painted parts, so the pond stays within a building's draws).
	for clump in 3:
		var i := int(SHORE_POINTS * (clump + 0.6 + rng.randf() * 0.3) / 3.0)
		for g in gates:   # (never in a gate: a clump there moves round the shore, clear of it)
			var a := TAU * i / SHORE_POINTS
			if absf(angle_difference(a, g)) < GATE_CLEAR:
				var away := 1.0 if angle_difference(g, a) >= 0.0 else -1.0
				i = int(SHORE_POINTS * fposmod(g + GATE_CLEAR * away, TAU) / TAU)
		var at := _at(c, rx, rz, shore, i, rng.randf_range(0.95, 1.03), WATER_LEVEL - 0.01)
		for k in REED_LEAVES:
			var leaf := Node3D.new()
			leaf.position = at + Vector3(rng.randf_range(-0.06, 0.06), 0.0, rng.randf_range(-0.05, 0.05))
			var fan := TAU * k / REED_LEAVES + rng.randf_range(-0.3, 0.3)
			leaf.rotation = Vector3(sin(fan), 0.0, cos(fan)) * rng.randf_range(0.15, 0.4)
			root.add_child(leaf)
			ModelKit.cylinder(leaf, Vector3.ZERO, REED_WIDE, rng.randf_range(0.14, 0.26),
				ModelKit.paint(REED.lightened(rng.randf_range(0.12, 0.38)), 0.0, 0.0 if still else 0.5), 0.0, 4)
		for k in CATTAILS:
			var h := rng.randf_range(0.2, 0.3)
			var foot := at + Vector3(rng.randf_range(-0.04, 0.04), 0.0, rng.randf_range(-0.04, 0.04))
			var lean := Vector3(rng.randf_range(-0.16, 0.16), 0.0, rng.randf_range(-0.16, 0.16))
			var stalk := Node3D.new()
			stalk.position = foot
			stalk.rotation = lean
			root.add_child(stalk)
			ModelKit.cylinder(stalk, Vector3.ZERO, 0.006, h, ModelKit.paint(REED.darkened(0.1), 0.0, 0.0 if still else 0.5),
				0.004, 5)
			ModelKit.ball(stalk, Vector3(0, h * 0.8, 0), 0.017, ModelKit.paint(CATTAIL, 0.0, 0.0 if still else 0.5),
				Vector3(1.0, 3.0, 1.0), true)


## Lily pads floating on the water in little clusters (a big pad with one or two smaller ones overlapping), one
## or two with a water lily in flower.
static func _lilies(root: Node3D, c: Vector3, rx: float, rz: float, rng: RandomNumberGenerator, n: int,
		blooms := false) -> void:
	for k in n:
		var a := TAU * k / maxf(n, 1.0) + rng.randf_range(-0.4, 0.4)
		var out := rng.randf_range(0.35, 0.7)
		var p := c + Vector3(cos(a) * rx * out, WATER_LEVEL + 0.004, sin(a) * rz * out)
		var r := rng.randf_range(0.08, 0.11)
		lily_pad(root, p, r, rng)
		for j in rng.randi_range(1, 2):   # (its little ones, tucked against it)
			var b := rng.randf() * TAU
			lily_pad(root, p + Vector3(cos(b) * r * 1.15, 0.002 * (j + 1), sin(b) * r * 1.15), r * rng.randf_range(0.45, 0.62),
				rng)
		# Water lilies in flower (owner, 17 Dec: white only, and lying on the pad as the pad lies, not a picture
		# facing the eye): a real flower of petals opening out of the pad's middle (lily_flower); most big pads
		# have one, a pond with `blooms` every one.
		if blooms or k % 3 != 2:
			lily_flower(root, p + Vector3(0, LILY_RISE, 0), r * LILY_SIZE, rng)


## One water lily in flower, `r` across its outer petals, sitting at `p` on its pad (owner, 17 Dec: it lies as its
## pad lies, seen from the same angle): a ring of long pointed white petals opening out flat, a ring of shorter ones
## cupped up inside them, and a golden heart, in one mesh of its own colours with the pads' paint (one draw for
## every pad and flower). Petals show both their faces, so the cupped ones read from any side.
static func lily_flower(root: Node3D, p: Vector3, r: float, rng: RandomNumberGenerator) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var turn := rng.randf() * TAU
	for ring: Array in LILY_RINGS:   # [petals, length (of r), width (of its length), lift (radians), offset]
		var n := int(ring[0])
		for j in n:
			var a := turn + TAU * (j + float(ring[4])) / n
			var out := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-out.z, 0, out.x)
			var len := r * float(ring[1])
			var up := Vector3(0, sin(float(ring[3])), 0) * len
			var along := out * cos(float(ring[3])) * len
			var tip := along + up
			var half := side * len * float(ring[2]) / 2.0
			var mid := along * 0.45 + up * 0.45
			for tri: Array in [[Vector3.ZERO, mid - half, tip], [Vector3.ZERO, tip, mid + half]]:
				for order: Array in [[0, 1, 2], [0, 2, 1]]:   # (both faces)
					for k: int in order:
						var v: Vector3 = tri[k]
						st.set_color(LILY_BASE.lerp(LILY_WHITE, clampf(v.length() / maxf(len, 0.001) * 1.6, 0.0, 1.0)))
						st.add_vertex(v)
	for j in LILY_HEART_SIDES:   # (the golden heart, a little raised)
		var b0 := TAU * j / LILY_HEART_SIDES
		var b1 := TAU * (j + 1) / LILY_HEART_SIDES
		st.set_color(LILY_GOLD.lightened(0.2))
		st.add_vertex(Vector3(0, r * LILY_HEART_UP, 0))
		st.set_color(LILY_GOLD)
		st.add_vertex(Vector3(cos(b0), 0.0, sin(b0)) * r * LILY_HEART + Vector3(0, r * LILY_HEART_UP * 0.5, 0))
		st.add_vertex(Vector3(cos(b1), 0.0, sin(b1)) * r * LILY_HEART + Vector3(0, r * LILY_HEART_UP * 0.5, 0))
	var flower := MeshInstance3D.new()
	flower.mesh = st.commit()
	flower.material_override = _pad_material()
	flower.position = p
	flower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(flower)
	return flower


## One lily pad of radius `r` floating at `p` (every pad on the farm): round with its
## notch, its rim turned up a little and lighter, its middle a shade deeper, veins running out from the notch's
## point, all in one mesh of the pad's own colours (owner, 17 Dec: not a flat green disc).
static func lily_pad(root: Node3D, p: Vector3, r: float, rng: RandomNumberGenerator) -> MeshInstance3D:
	var base := PAD.lightened(rng.randf() * 0.12)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var deep := base.darkened(0.14)
	var rim := base.lightened(0.2)
	var vein := base.lightened(0.1)
	for j in PAD_SIDES:
		if j < PAD_NOTCH:
			continue   # the notch
		var b0 := TAU * j / PAD_SIDES
		var b1 := TAU * (j + 1) / PAD_SIDES
		var o0 := Vector3(cos(b0), 0, sin(b0))
		var o1 := Vector3(cos(b1), 0, sin(b1))
		var m0 := o0 * r * PAD_INNER
		var m1 := o1 * r * PAD_INNER
		var e0 := o0 * r + Vector3(0, r * PAD_CURL, 0)
		var e1 := o1 * r + Vector3(0, r * PAD_CURL, 0)
		var heart := deep if j % 3 != 0 else vein   # (every third wedge a vein, lighter, out from the middle)
		st.set_color(deep)
		st.add_vertex(Vector3.ZERO)
		st.set_color(heart)
		st.add_vertex(m0)
		st.add_vertex(m1)
		for v: Array in [[m0, base], [e0, rim], [e1, rim], [m0, base], [e1, rim], [m1, base]]:
			st.set_color(v[1])
			st.add_vertex(v[0])
	var pad := MeshInstance3D.new()
	pad.mesh = st.commit()
	pad.material_override = _pad_material()
	pad.position = p
	pad.rotation.y = rng.randf() * TAU
	pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pad)
	return pad



## The pads' one material: their own painted colours, matte.
static func _pad_material() -> ShaderMaterial:
	if not _pad.has("m"):
		var m := ModelKit.paint(Color.WHITE).duplicate() as ShaderMaterial   # (its colours ride in the mesh: paint3d's tint)
		m.set_shader_parameter("ground_ao", 0.0)   # (afloat, not standing on the ground: no shade at its foot)
		m.set_shader_parameter("patches", 0.4)
		_pad["m"] = m
	return _pad["m"]


## Lets go of the looks kept in statics (Game, on quit), so none is still held when the engine shuts down.
static func release_statics() -> void:
	_pad.clear()
