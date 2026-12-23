class_name GoodsKit
extends RefCounted
## The goods on a building's shelves, tables and counters: each drawn as the thing itself, by its outline (a tapered
## egg in a nest, a milk churn with its shoulders, a tin loaf with its crust and cuts), few of them and as large as
## the shelf allows, in as few faces as tell it. The same goods stand on every shelf, table and counter of the farm.
## (GoodsModel is their close-up for the item pictures: far too many faces for a shelf.)

const HAY := Color("#e8c65c")
const SHELL: Array[Color] = [Color("#fff4de"), Color("#d6925c"), Color("#fbe2bd")]   # eggs: white, brown, cream
const CRUMB := Color("#f3c987")   # a loaf's pale sides..
const CRUST := Color("#c9702a")   # ..its baked top..
const CUT := Color("#ffe3ad")     # ..and the cuts across it
const TIN := Color("#c9d3da")
const TIN_BAND := Color("#8796a3")
const FLEECE := Color("#fdf8ec")
const TWINE := Color("#c0573f")
const WICKER := Color("#b97a3c")
const WICKER_RIM := Color("#d79a55")
const TRUFFLE := Color("#4b3123")
const HONEY := Color("#f6a514")
const LABEL := Color("#fff6e0")
const LID_CLOTH := Color("#d8483a")
const CORK := Color("#a8713f")
const IRON := Color("#aab6c0")
const GLASS: Array[Color] = [Color("#3f9fc2"), Color("#e87fa8"), Color("#7cc3a2")]
const WINE := Color("#3c5236")
const WINE_LABEL := Color("#8a3f86")
const CRATE := Color("#b9824c")
const FRUIT: Array[Color] = [Color("#d93a2b"), Color("#f0b32e"), Color("#7fb23a")]
const BLOOMS: Array[Color] = [Color("#ff6f9f"), Color("#ffd23f"), Color("#a97bff")]
const LEAF := Color("#5fa53f")
const SACKING := Color("#c9ad78")
## How wide and tall each is, in the units it is drawn in: `put` fits it to the room it is given.
const SIZE := {"eggs": Vector2(1.0, 0.62), "loaves": Vector2(1.2, 0.62), "cans": Vector2(0.72, 1.1),
	"wool": Vector2(1.0,
	0.74), "truffles": Vector2(1.0, 0.7), "pots": Vector2(0.8, 0.92), "bottles": Vector2(0.56, 1.1),
			"wine": Vector2(0.56, 1.1), "horseshoes":
	Vector2(0.9, 0.96), "crates": Vector2(1.0, 0.72), "baskets": Vector2(1.0, 0.85), "sacks": Vector2(0.8, 0.95)}
## How many stand side by side on a shelf: the wide ones two, the narrow ones three.
const ABREAST := {"cans": 3, "bottles": 3, "wine": 3, "pots": 3}


## How many of `kind` stand side by side on a shelf of a rack.
static func abreast(kind: String) -> int:
	return int(ABREAST.get(kind, 2))


## One of `kind` standing at `at`, as large as `room` (its width and height) lets it be; `n` tells one from the next.
static func put(root: Node3D, at: Vector3, kind: String, n: int, room: Vector2) -> void:
	var size: Vector2 = SIZE.get(kind, SIZE["loaves"])
	var good := Node3D.new()
	good.position = at
	good.scale = Vector3.ONE * minf(room.x / size.x, room.y / size.y)
	root.add_child(good)
	match kind:
		"eggs":
			_turned(good, [Vector2(0.3, 0.0), Vector2(0.48, 0.16), Vector2(0.4, 0.2), Vector2(0.0, 0.1)], HAY, 9)
			for k in 3:
				var a := TAU * k / 3.0 + 0.5 + n
				egg(good, Vector3(cos(a) * 0.18, 0.1, sin(a) * 0.18), 0.46, k + n).rotation = Vector3(sin(a) * 0.3,
					0, -cos(a) * 0.3)
		"cans":
			_turned(good, [Vector2(0.3, 0.0), Vector2(0.34, 0.05), Vector2(0.34, 0.6), Vector2(0.18, 0.82),
				Vector2(0.18, 0.92)], TIN,
				9, 0.6)
			_turned(good, [Vector2(0.18, 0.92), Vector2(0.27, 0.94), Vector2(0.25, 1.05), Vector2(0.0, 1.08)], TIN_BAND, 9, 0.5)
			_turned(good, [Vector2(0.355, 0.44), Vector2(0.355, 0.54)], TIN_BAND, 9, 0.5)
		"wool":
			# (a fleece: one soft cloud of it, wide at the foot)
			for k in 5:
				var spot: Vector3 = [Vector3(-0.27, 0.2, 0.02), Vector3(0.27, 0.2, 0.02), Vector3(0.0, 0.2, 0.17),
					Vector3(-0.12, 0.42,
					-0.04), Vector3(0.14, 0.44, -0.02)][k]
				_puff(good, spot, 0.23 if k < 2 else 0.25, FLEECE.darkened(0.04 * (k % 2)))
		"truffles", "baskets":
			_turned(good, [Vector2(0.32, 0.0), Vector2(0.43, 0.32)], WICKER, 9)
			_turned(good, [Vector2(0.43, 0.3), Vector2(0.49, 0.36), Vector2(0.39, 0.37), Vector2(0.0, 0.3)],
				WICKER_RIM if kind == "truffles" else LEAF, 9)
			for k in 3:
				var a := TAU * k / 3.0 + 0.4
				if kind == "truffles":
					ModelKit.facet_ball(good, Vector3(cos(a) * 0.19, 0.43, sin(a) * 0.19), 0.2, ModelKit.paint(TRUFFLE.lightened(0.07
						* k)), Vector3(1.0, 0.9, 1.0))
				else:
					# (an open flower leaning out over the rim, its yellow heart up)
					var flower := Node3D.new()
					flower.position = Vector3(cos(a) * 0.22, 0.42, sin(a) * 0.22)
					flower.rotation = Vector3(sin(a) * 0.55, 0, -cos(a) * 0.55)
					good.add_child(flower)
					_turned(flower, [Vector2(0.05, 0.0), Vector2(0.27, 0.2), Vector2(0.24, 0.25), Vector2(0.08,
						0.14)], BLOOMS[(k + n) % 3],
						6)
					_turned(flower, [Vector2(0.11, 0.12), Vector2(0.08, 0.22), Vector2(0.0, 0.25)], HAY, 6)
		"pots":
			_turned(good, [Vector2(0.3, 0.0), Vector2(0.36, 0.06), Vector2(0.37, 0.52), Vector2(0.26, 0.68)], HONEY, 10, 0.7)
			_turned(good, [Vector2(0.385, 0.18), Vector2(0.385, 0.42)], LABEL, 10)
			_turned(good, [Vector2(0.38, 0.62), Vector2(0.3, 0.72), Vector2(0.28, 0.84), Vector2(0.0, 0.9)], LID_CLOTH, 10)
		"bottles", "wine":
			_turned(good, [Vector2(0.24, 0.0), Vector2(0.27, 0.04), Vector2(0.27, 0.55), Vector2(0.11, 0.78),
				Vector2(0.11, 0.95)],
				GLASS[n % 3] if kind == "bottles" else WINE, 8, 0.8)
			_turned(good, [Vector2(0.28, 0.16), Vector2(0.28, 0.42)],
				LABEL if kind == "bottles" or n % 2 == 0 else WINE_LABEL, 8)
			_turned(good, [Vector2(0.12, 0.94), Vector2(0.12, 1.06), Vector2(0.0, 1.07)], CORK, 6)
		"horseshoes":
			_horseshoe(good, ModelKit.paint(IRON.darkened(0.1 * (n % 2)), 0.6))
		"crates":
			for z: float in [-0.3, 0.3]:
				for y: float in [0.02, 0.21]:
					ModelKit.plain_box(good, Vector3(-0.5, y, z - 0.025), Vector3(0.5, y + 0.15, z + 0.025),
						ModelKit.paint(CRATE), false)
			for x: float in [-0.47, 0.47]:
				ModelKit.plain_box(good, Vector3(x - 0.03, 0.0, -0.3), Vector3(x + 0.03, 0.4, 0.3),
					ModelKit.paint(CRATE.darkened(0.15)),
					false)
			for k in 5:
				_puff(good, Vector3((k % 3 - 1) * 0.29 + (0.145 if k > 2 else 0.0), 0.36 if k < 3 else 0.52,
					0.08 if k < 3 else -0.1), 0.19,
					FRUIT[n % 3].lightened(0.06 * (k % 2)))
		"sacks":
			_turned(good, [Vector2(0.28, 0.0), Vector2(0.39, 0.14), Vector2(0.36, 0.5), Vector2(0.14, 0.7), Vector2(0.25, 0.9),
				Vector2(0.0, 0.84)], SACKING.lightened(0.08 * (n % 2)), 8)
			_turned(good, [Vector2(0.165, 0.67), Vector2(0.165, 0.74)], TWINE, 7)
		_:
			_loaf(good, n)


## An egg `tall` high standing on its broad end at `at`; `n` tells its colour.
static func egg(root: Node3D, at: Vector3, tall: float, n: int) -> MeshInstance3D:
	var shell := _turned(root, [Vector2(0.0, 0.0), Vector2(0.3, 0.15), Vector2(0.37, 0.42), Vector2(0.25, 0.83),
		Vector2(0.0, 1.0)], SHELL[n % SHELL.size()], 7, 0.3)
	shell.position = at
	shell.scale = Vector3.ONE * tall
	return shell


## A shape turned round its upright from its outline, in one colour.
static func _turned(root: Node3D, outline: Array, col: Color, sides: int, shine := 0.0) -> MeshInstance3D:
	return ModelKit.lathe(root, outline, ModelKit.paint(col, shine), sides, false)


## A soft round thing of few faces.
static func _puff(root: Node3D, at: Vector3, r: float, col: Color) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 1.9
	mesh.radial_segments = 7
	mesh.rings = 3
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.material_override = ModelKit.paint(col)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## A tin loaf along x: straight pale sides, a dark crust swelling out over them and three cuts across its back.
static func _loaf(root: Node3D, n: int) -> void:
	var under: Array[Vector2] = [Vector2(0.24, 0.0), Vector2(0.27, 0.3)]
	var over: Array[Vector2] = [Vector2(0.27, 0.28), Vector2(0.335, 0.38), Vector2(0.27, 0.54), Vector2(0.0, 0.62)]
	_swept(root, under, 0.5, CRUMB)
	_swept(root, over, 0.58, CRUST.lightened(0.07 * (n % 2)))
	for k in 3:
		var cut := ModelKit.plain_box(root, Vector3(-0.035, -0.02, -0.2), Vector3(0.035, 0.02, 0.2),
			ModelKit.paint(CUT), false)
		cut.transform = Transform3D(Basis(Vector3.UP, 0.45) * Basis(Vector3.RIGHT, 0.3), Vector3((k - 1) * 0.29, 0.58, 0.08))


## Half an outline (z, y from below to the top) mirrored and swept along x to `long` each way, its ends drawn in.
static func _swept(root: Node3D, half: Array[Vector2], long: float, col: Color) -> void:
	var line: Array[Vector2] = half.duplicate()
	for k in range(half.size() - 1, -1, -1):
		if half[k].x > 0.0:
			line.append(Vector2(-half[k].x, half[k].y))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var rings := [[-1.0, 0.72], [-0.78, 1.0], [0.78, 1.0], [1.0, 0.72]]
	var mid := half[0].y
	var spot := func(ring: int, k: int) -> Vector3:
		var slim := float(rings[ring][1])
		return Vector3(float(rings[ring][0]) * long, mid + (line[k].y - mid) * lerpf(1.0, slim, 0.6), line[k].x * slim)
	for ring in rings.size() - 1:
		for k in line.size() - 1:
			var a: Vector3 = spot.call(ring, k)
			var b: Vector3 = spot.call(ring + 1, k)
			var c: Vector3 = spot.call(ring + 1, k + 1)
			var d: Vector3 = spot.call(ring, k + 1)
			for v: Vector3 in [a, c, b, a, d, c]:
				st.add_vertex(v)
	st.set_smooth_group(-1)
	for end: int in [0, rings.size() - 1]:
		for k in range(1, line.size() - 1):
			var fan: Array[Vector3] = [spot.call(end, 0), spot.call(end, k), spot.call(end, k + 1)]
			if end == 0:
				fan.reverse()
			for v in fan:
				st.add_vertex(v)
	st.generate_normals()
	_show(root, st.commit(), ModelKit.paint(col, 0.1))


## A horseshoe leaning back on its two ends: one bent bar.
static func _horseshoe(root: Node3D, mat: Material) -> void:
	var spine: Array[Vector2] = [Vector2(0.27, 0.0)]
	for k in 7:
		spine.append(Vector2(cos(PI * k / 6.0) * 0.34, 0.42 + sin(PI * k / 6.0) * 0.4))
	spine.append(Vector2(-0.27, 0.0))
	var corners: Array[PackedVector3Array] = []
	for k in spine.size():
		var way := (spine[mini(k + 1, spine.size() - 1)] - spine[maxi(k - 1, 0)]).normalized()
		var out := Vector2(way.y, -way.x) * 0.1
		var p := spine[k]
		corners.append(PackedVector3Array([Vector3(p.x + out.x, p.y + out.y, 0.07), Vector3(p.x + out.x, p.y + out.y, -0.07),
			Vector3(p.x - out.x, p.y - out.y, -0.07), Vector3(p.x - out.x, p.y - out.y, 0.07)]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for k in spine.size() - 1:
		for e in 4:
			var f := (e + 1) % 4
			for v: Vector3 in [corners[k][e], corners[k + 1][e], corners[k + 1][f], corners[k][e],
					corners[k + 1][f], corners[k][f]]:
				st.add_vertex(v)
	st.generate_normals()
	_show(root, st.commit(), mat).rotation.x = -0.25


static func _show(root: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi
