class_name LeafClumps
extends RefCounted
## Soft clumps of leaves over a shape that is not a tree's crown: a hedge, a clipped bush, a pine's skirts. The same
## cut-out cards and three tones as a tree's (TreeModel._sprayed, shaders/crown3d.gdshader), but each turns to
## face the eye in the shader (its second UV's x is minus its size), since these things are turned after they are
## built. A caller lays a plain, darker shape of its own underneath; `begin`, the `over_` shapes, then `end`.

const FACING := 0.72      # how lit a clump is: this much by how far its side faces up..
const HIGH := 0.28        # ..and this much by how high on its shape it is
const SIZE_VARY := Vector2(0.85, 1.2)
const CORNERS: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
const GOLDEN_TURN := 2.399963


## A batch of clumps being laid.
class Batch:
	extends RefCounted
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var i := PackedInt32Array()
	var widest := 0.0   # its biggest clump: how far its leaves reach past the mesh's own box


## An empty batch of clumps.
static func begin() -> Batch:
	return Batch.new()


## One clump at `p` on a side facing `normal`, `size` across, `high` (0..1) up its shape, of `leaf`.
static func add(b: Batch, p: Vector3, normal: Vector3, size: float, high: float, leaf: Color,
		rng: RandomNumberGenerator) -> void:
	var light := clampf((normal.y * 0.5 + 0.5) * FACING + clampf(high, 0.0, 1.0) * HIGH, 0.0, 1.0)
	var own := rng.randf()
	var across := size * rng.randf_range(SIZE_VARY.x, SIZE_VARY.y)
	b.widest = maxf(b.widest, across)
	var first := b.v.size()
	for corner: Vector2 in CORNERS:
		b.v.append(p)
		b.n.append(normal)
		b.c.append(Color(leaf.r, leaf.g, leaf.b, light))
		b.uv.append(corner)
		b.uv2.append(Vector2(-across, own))
	b.i.append_array(PackedInt32Array([first, first + 1, first + 2, first, first + 2, first + 3]))


## `count` clumps over a ball at `c` (not its underside).
static func over_ball(b: Batch, c: Vector3, radii: Vector3, size: float, count: int, leaf: Color,
		rng: RandomNumberGenerator) -> void:
	for k in count:
		var y := 1.0 - 1.75 * (k + 0.5) / count
		var r := sqrt(maxf(0.0, 1.0 - y * y))
		var a := k * GOLDEN_TURN + rng.randf() * 0.4
		var d := Vector3(cos(a) * r, y, sin(a) * r)
		add(b, c + d * radii, d, size, y * 0.5 + 0.5, leaf, rng)


## Clumps over a box's top and four sides, about `step` apart (`sides`: which of its -x, +x, -z, +z sides).
static func over_box(b: Batch, lo: Vector3, hi: Vector3, size: float, step: float, leaf: Color,
		rng: RandomNumberGenerator, sides := [true, true, true, true]) -> void:
	var span := hi - lo
	var nx := maxi(1, roundi(span.x / step))
	var ny := maxi(1, roundi(span.y / step))
	var nz := maxi(1, roundi(span.z / step))
	var jig := step * 0.3
	for ix in nx:
		for iz in nz:
			add(b, Vector3(lo.x + span.x * (ix + 0.5) / nx, hi.y, lo.z + span.z * (iz + 0.5) / nz)
				+ Vector3(rng.randf_range(-jig, jig), 0, rng.randf_range(-jig, jig)), Vector3.UP, size, 1.0, leaf, rng)
	for iy in ny:
		var up := (iy + 0.5) / ny
		for ix in nx:
			for face in 2:
				if sides[2 + face]:
					add(b, Vector3(lo.x + span.x * (ix + 0.5) / nx + rng.randf_range(-jig, jig), lo.y + span.y * up,
						lo.z if face == 0 else hi.z), Vector3(0, 0.25, -1.0 if face == 0 else 1.0).normalized(), size,
						up, leaf, rng)
		for iz in nz:
			for face in 2:
				if sides[face]:
					add(b, Vector3(lo.x if face == 0 else hi.x, lo.y + span.y * up,
						lo.z + span.z * (iz + 0.5) / nz + rng.randf_range(-jig, jig)),
						Vector3(-1.0 if face == 0 else 1.0, 0.25, 0).normalized(), size, up, leaf, rng)


## `count` clumps over a cone standing on `foot`, `r` wide there and `h` tall, thicker toward its rim.
static func over_cone(b: Batch, foot: Vector3, r: float, h: float, size: float, count: int, leaf: Color,
		rng: RandomNumberGenerator, high := Vector2(0.0, 1.0)) -> void:
	for k in count:
		var u := sqrt((k + 0.5) / count)   # 0 at its tip, 1 at its rim
		var a := k * GOLDEN_TURN + rng.randf() * 0.5
		add(b, foot + Vector3(cos(a) * r * u, h * (1.0 - u), sin(a) * r * u), Vector3(cos(a), 0.55, sin(a)).normalized(),
			size, lerpf(high.x, high.y, 1.0 - u * 0.9), leaf, rng)


## The batch as one mesh under `root` (nothing, if it is empty).
static func end(root: Node3D, b: Batch) -> MeshInstance3D:
	if b.v.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = b.v
	arrays[Mesh.ARRAY_NORMAL] = b.n
	arrays[Mesh.ARRAY_COLOR] = b.c
	arrays[Mesh.ARRAY_TEX_UV] = b.uv
	arrays[Mesh.ARRAY_TEX_UV2] = b.uv2
	arrays[Mesh.ARRAY_INDEX] = b.i
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.extra_cull_margin = b.widest
	mi.material_override = ModelKit.sprays()
	root.add_child(mi)
	return mi
