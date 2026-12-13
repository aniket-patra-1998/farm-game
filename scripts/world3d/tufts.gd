class_name Tufts
extends RefCounted
## The farm's own grass where a thing stands (docs/ASSETS.md "One of each part"): the thin-bladed tufts of the lawn
## (Ground3D's, owner 12 Dec), for decorations, so nothing on the farm draws grass of its own (owner, 13 Dec:
## decorations still had blobs). A thing's tufts are one mesh, each card standing on its own foot and turned to the
## eye in the shader (grass_tuft3d `feet_in_mesh`), shared by every thing and kept out of the bake. Painted flowers
## (a bed's roses) are PaintedBloom's.

const GRASS_SHADER := "res://shaders/grass_tuft3d.gdshader"
const TUFT_ART := "res://art/textures/grass_tuft.png"
const REACH := 0.35            # how far above its foot a tuft may reach (its culling box)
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
	mesh.surface_set_material(0, grass_material())   # (on the mesh: compiled when it is made, ModelKit.bake)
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
