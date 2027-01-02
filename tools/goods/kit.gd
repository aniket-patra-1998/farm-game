extends RefCounted
## What the goods' models are made with (tools/goods/studio.gd; owner, 2 Jan 2027, pick A and B): turned, drawn out,
## boxed and rounded parts in the game's own paints. They are only ever photographed, never in the game, so they may be
## as fine as a picture needs. A model is built round its `root`: x to the viewer's right, z toward him, the table at
## y 0, the good itself about half a unit tall on the left and what it is made from beside it on the right.

const GOLDEN := 2.39996   # the angle between one scattered bit and the next

var root: Node3D
var luck := RandomNumberGenerator.new()


func paint(col: String, shine := 0.0) -> Material:
	return ModelKit.paint(Color(col), shine)


## Everything `make` builds goes into a group of its own, put `at`, turned by `turn` and `size` times as large.
func group(at: Vector3, turn: Vector3, size: float, make: Callable) -> Node3D:
	var was := root
	root = Node3D.new()
	was.add_child(root)
	root.position = at
	root.rotation = turn
	root.scale = Vector3.ONE * size
	make.call()
	var made := root
	root = was
	return made


func ball(at: Vector3, r: float, col: String, squash := Vector3.ONE, shine := 0.15) -> MeshInstance3D:
	return ModelKit.ball(root, at, r, paint(col, shine), squash, true)


func box(lo: Vector3, hi: Vector3, col: String, bevel := 0.012, shine := 0.0) -> MeshInstance3D:
	return ModelKit.soft_box(root, lo, hi, paint(col, shine), bevel)


## A curve through `points` (numbers in space or in a plane), `steps` between each two.
static func smooth(points: Array, steps := 6) -> Array:
	var out := []
	for i in points.size() - 1:
		var a: Variant = points[maxi(i - 1, 0)]
		var b: Variant = points[i]
		var c: Variant = points[i + 1]
		var d: Variant = points[mini(i + 2, points.size() - 1)]
		for k in steps:
			var t := float(k) / steps
			out.append(0.5 * ((2.0 * b) + (c - a) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t
				+ (3.0 * b - a - 3.0 * c + d) * t * t * t))
	out.append(points[-1])
	return out


## A shape turned round the up axis from [[radius, height], ...], bottom to top; `soft`: its corners rounded off.
func turned(profile: Array, col: String, at := Vector3.ZERO, shine := 0.3, soft := true) -> MeshInstance3D:
	var points := profile.map(func(p: Array) -> Vector2: return Vector2(p[0], p[1]))
	var m := ModelKit.lathe(root, smooth(points) if soft else points, paint(col, shine), 40)
	m.position = at
	return m


## A clear vessel turned from `profile`, `drink` standing in it up to `level`: seen through the glass, so drawn a hair
## outside it, in bands when `drink` is several colours from the bottom up.
func glass(at: Vector3, profile: Array, from: float, level: float, drink: Array, clear := "e6f1f4") -> void:
	turned(profile, clear, at, 0.8)
	var wall := smooth(profile.map(func(p: Array) -> Vector2: return Vector2(p[0], p[1])), 10)
	for k in drink.size():
		var lo := lerpf(from, level, float(k) / drink.size())
		var hi := lerpf(from, level, float(k + 1) / drink.size())
		var side := []
		for p: Vector2 in wall:
			if p.y > hi and not side.is_empty():
				side.append([p.x + 0.0035, p.y])   # (up to the next band, no gap between)
				break
			if p.y >= lo:
				side.append([p.x + 0.0035, p.y])
		if k == drink.size() - 1:
			side.append([0.0, side[-1][1]])
		turned(side, drink[k], at, 0.7, false)


func drum(at: Vector3, r: float, high: float, col: String, shine := 0.1, top := -1.0) -> MeshInstance3D:
	var r2 := r if top < 0.0 else top
	var e := minf(high * 0.25, 0.012)
	return turned([[0, 0], [r - e, 0], [r, e], [r2, high - e], [r2 - e, high], [0, high]], col, at, shine, false)


## A round rod through `points`, as thick as `radii` say along it.
func rod(points: Array, radii: Array, col: String, shine := 0.1, sides := 12) -> MeshInstance3D:
	var line := smooth(points)
	var thick := smooth(radii.map(func(x: float) -> Vector2: return Vector2(x, 0)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := Vector3.ZERO
	var rings := []
	for i in line.size():
		var u := float(i) / (line.size() - 1) * (thick.size() - 1)
		var r := (thick[int(u)] as Vector2).lerp(thick[mini(int(u) + 1, thick.size() - 1)], u - int(u)).x
		var along: Vector3 = (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		if i == 0:
			side = along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT)
		side = (side - along * side.dot(along)).normalized()
		var up := side.cross(along)
		var ring := []
		for s in sides + 1:
			var out := side * cos(TAU * s / sides) + up * sin(TAU * s / sides)
			ring.append([line[i] + out * maxf(r, 0.0005), out])
		rings.append(ring)
	for i in rings.size() - 1:
		for s in sides:
			for q: Array in [[i, s], [i + 1, s + 1], [i + 1, s], [i, s], [i, s + 1], [i + 1, s + 1]]:
				st.set_normal(rings[q[0]][q[1]][1])
				st.add_vertex(rings[q[0]][q[1]][0])
	return _shown(st.commit(), paint(col, shine))


func ring(at: Vector3, r: float, thick: float, col: String, shine := 0.1, squash := 1.0) -> void:
	var points := []
	for s in 33:
		points.append(at + Vector3(cos(TAU * s / 32) * r, 0.0, sin(TAU * s / 32) * r * squash))
	rod(points, [thick, thick], col, shine, 10)


## A paper label: part of a turned wall facing the viewer, `r0` wide round at its foot and `r1` at its top.
func label(at: Vector3, r0: float, r1: float, y0: float, y1: float, half: float, col: String, turn := 0.0) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 16:
		for q: Array in [[k, 0], [k, 1], [k + 1, 1], [k, 0], [k + 1, 1], [k + 1, 0], [k, 0], [k + 1, 1], [k, 1], [k, 0],
				[k + 1, 0], [k + 1, 1]]:
			var a := lerpf(-half, half, q[0] / 16.0) + turn
			var out := Vector3(sin(a), 0, cos(a))
			st.set_normal(out)
			st.add_vertex(out * (r1 if q[1] else r0) + Vector3(0, y1 if q[1] else y0, 0))
	var it := _shown(st.commit(), paint(col, 0.02))   # (a hair outside the wall: both are of flat sides)
	it.position = at
	it.scale = Vector3(1.022, 1, 1.022)


## A solid drawn as its side `outline` and pushed out `half` to each side (ModelKit.extrude), facing the viewer.
func slab(outline: Array, half: float, col: String, bevel := 0.02, shine := 0.0) -> MeshInstance3D:
	return ModelKit.extrude(root, outline, half, paint(col, shine), bevel)


func leaf(at: Vector3, size: float, turn: float, col := "5f9f3c", lift := 0.35) -> void:
	group(at, Vector3(-lift, turn, 0), 1.0, func() -> void:
		ball(Vector3(0, 0, size * 0.5), size * 0.5, col, Vector3(0.56, 0.1, 1.0), 0.05)
		rod([Vector3(0, size * 0.05, 0), Vector3(0, size * 0.056, size * 0.9)], [size * 0.05, 0.002], "84bb55", 0.0, 6))


func twine(at: Vector3, r: float, col := "b98b5a") -> void:
	ring(at, r, 0.007, col, 0.0)
	ring(at + Vector3(0, 0.011, 0), r, 0.007, col, 0.0)


## A ribbon's bow, facing the viewer.
func bow(at: Vector3, size: float, col: String) -> void:
	for side: float in [-1.0, 1.0]:
		var lobe := ball(at + Vector3(0.55 * side, 0.1, 0) * size, 0.5 * size, col, Vector3(1.0, 0.62, 0.35), 0.2)
		lobe.rotation.z = 0.35 * side
		rod([at, at + Vector3(0.35 * side, -0.55, 0.1) * size, at + Vector3(0.5 * side, -1.1, 0.05) * size],
			[0.12 * size, 0.17 * size, 0.2 * size], col, 0.1, 8)
	ball(at + Vector3(0, 0.05, 0.1) * size, 0.24 * size, col, Vector3.ONE, 0.2)


## The `k`th of `n` places spread evenly over a round ball.
static func spread(k: int, n: int) -> Vector3:
	var y := 1.0 - 2.0 * (k + 0.5) / n
	return Vector3(cos(k * GOLDEN) * sqrt(1 - y * y), y, sin(k * GOLDEN) * sqrt(1 - y * y))


## ..and over a round plate of radius `r`, from its middle out.
static func strewn(k: int, n: int, r: float) -> Vector3:
	var far := r * sqrt((k + 0.5) / n)
	return Vector3(cos(k * GOLDEN) * far, 0, sin(k * GOLDEN) * far)


func _shown(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	root.add_child(m)
	return m
