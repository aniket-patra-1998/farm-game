class_name Tufts
extends RefCounted
## The farm's own grass where a thing stands (docs/ASSETS.md "One of each part"): the thin-bladed tufts of the lawn
## (Ground3D's, owner 12 Dec), for decorations, so nothing on the farm draws grass of its own (owner, 13 Dec:
## decorations still had blobs). A thing's tufts are one mesh, each card standing on its own foot and turned to the
## eye in the shader (grass_tuft3d `feet_in_mesh`), shared by every thing and kept out of the bake. The lawn's little
## flower is built here too (Ground3D's). Painted flowers (a bed's roses) are PaintedBloom's.

const GRASS_SHADER := "res://shaders/grass_tuft3d.gdshader"
const TUFT_ART := "res://art/textures/grass_tuft.png"
const REACH := 0.35            # how far above its foot a tuft may reach (its culling box)
const STALK := Color("#4c7d2a")
const FLOWER_TALL := 0.16      # a wildflower at its own size 1: its stalk..
const PETAL_REACH := 0.035     # ..and how far its four petals reach
## Each tuft's four corners as the card's picture coordinates (two triangles).
const CARD := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]

static var _grass: ShaderMaterial


## The one material every thing's tufts share (ModelKit.LIVE_TUFTS: a kept model finds it again by name).
static func grass_material() -> ShaderMaterial:
	if _grass == null:
		_grass = ShaderMaterial.new()
		_grass.resource_name = ModelKit.LIVE_TUFTS
		_grass.shader = load(GRASS_SHADER)
		_grass.set_shader_parameter("tuft", load(TUFT_ART))
		_grass.set_shader_parameter("feet_in_mesh", true)
	return _grass


## Tufts of grass standing at `feet` (in `root`'s space), each `size` of a lawn tuft, as one part under `root` that
## the bake leaves whole; null for no feet.
static func grass(root: Node3D, feet: Array, size := 1.0) -> MeshInstance3D:
	if feet.is_empty():
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := AABB(feet[0], Vector3.ZERO)
	for foot: Vector3 in feet:
		box = box.expand(foot)
		for uv: Vector2 in CARD:
			st.set_normal(Vector3.UP)
			st.set_color(Color.WHITE)
			st.set_uv(uv)
			st.set_uv2(Vector2(size, 0.0))
			st.add_vertex(foot)
	var mesh := st.commit()
	mesh.custom_aabb = box.grow(REACH * size)
	var mi := MeshInstance3D.new()
	mi.name = "tufts"
	mi.mesh = mesh
	mi.material_override = grass_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta(ModelKit.KEEP, true)
	root.add_child(mi)
	return mi


## `count` feet scattered in a ring between `inner` and `outer` round `c` (a thing's foot), the same every time
## for the same `rng`.
static func ring(c: Vector3, inner: float, outer: float, count: int, rng: RandomNumberGenerator) -> Array:
	var out := []
	for k in count:
		var a := TAU * (k + rng.randf() * 0.8) / count
		out.append(c + Vector3(cos(a), 0, sin(a)) * rng.randf_range(inner, outer))
	return out


## The lawn's flower into `st` at `at`, `size` of its own: its petals `petal` (alpha 0: the lawn's, which takes each
## flower's colour from its instance).
static func flower_into(st: SurfaceTool, at: Vector3, petal: Color, size := 1.0) -> void:
	var h := FLOWER_TALL * size
	st.set_normal(Vector3.UP)
	for v: Vector3 in [Vector3(-0.008, 0, 0), Vector3(0.008, 0, 0), Vector3(0, h, 0)]:
		st.set_color(STALK)
		st.add_vertex(at + v * Vector3(size, 1.0, size))
	for side: float in [-1.0, 1.0]:
		for v: Vector3 in [Vector3(0, 0.03, 0), Vector3(0.045 * side, 0.07, 0.01), Vector3(0, 0.07, 0)]:
			st.set_color(STALK.lightened(0.15))
			st.add_vertex(at + v * size)
	for k in 4:
		var a := TAU * k / 4.0
		var out := Vector3(cos(a), 0, sin(a)) * PETAL_REACH * size
		var side := Vector3(-sin(a), 0, cos(a)) * 0.016 * size
		st.set_color(petal)
		for v: Vector3 in [Vector3(0, h, 0) - side, Vector3(0, h, 0) + side, Vector3(0, h + 0.012 * size, 0) + out]:
			st.add_vertex(at + v)
