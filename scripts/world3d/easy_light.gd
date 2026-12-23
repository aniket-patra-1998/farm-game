class_name EasyLight
extends RefCounted
## The farm lit by its own shaders and not by the engine (Quality `easy_light`: the low level). A weak phone spent 65
## of a frame's 163 ms on the engine's lighting (an A05s, 23 Dec); the same sun, fill and sky, worked out in one line
## at the end of each shader (shaders/easy_light.gdshaderinc), look the same for far less.
##
## Each lit shader has an easy twin under shaders/easy, written by tools/make_easy_shaders.gd from the shader itself
## (`code_of`; a test holds them to it), so the twins come in the game made ready as every shader does. `use` gives the
## shaders their twins' code in place: every material keeps its shader, and nothing else on the farm need know.

const FROM := "res://shaders/%s.gdshader"
const TWIN := "res://shaders/easy/%s.gdshader"
## The shaders the farm's things are lit by. (Not the water's: its shine is its look, and there is little of it.)
const LIT: Array[String] = ["crown3d", "frame3d", "frond3d", "fruit3d", "grass_tuft3d", "ground3d", "ground3d_vertex",
	"master_solid", "paint3d", "painted3d", "shine3d", "sign3d", "snow_drift3d", "soil3d", "statue3d", "tuft3d",
	"vane3d", "wall3d", "yard3d"]
const PICTURE := "crown_picture3d"   # crown3d as it is drawn for its own picture (CrownPictures): no light, no weather
const FINISH := "finish.gdshaderinc"   # a shader with the shared finish is lit as the finish lights

static var on := false
static var _engine_lit := {}   # shader name -> its own code, kept while its twin's is in its place


## Lights the farm the easy way, or as the engine does.
static func use(easy: bool) -> void:
	if easy == on:
		return
	on = easy
	for name in LIT:
		var shader: Shader = load(FROM % name)
		if easy:
			_engine_lit[name] = [shader, shader.code]   # (held: the code is on this one resource)
			shader.code = (load(TWIN % name) as Shader).code
		else:
			shader.code = str(_engine_lit[name][1])
	if not easy:
		_engine_lit.clear()


## Tells the easy light where the farm's lights are and how strong (Farm3D, whenever it sets them).
static func tell(sun: DirectionalLight3D, fill: DirectionalLight3D, sky: Color, sky_energy: float) -> void:
	ShaderGlobals.set_value(&"easy_sun_from", sun.basis.z.normalized())
	ShaderGlobals.set_value(&"easy_sun", _light(sun.light_color, sun.light_energy))
	ShaderGlobals.set_value(&"easy_fill_from", fill.basis.z.normalized())
	ShaderGlobals.set_value(&"easy_fill", _light(fill.light_color, fill.light_energy))
	tell_sky(sky, sky_energy)


## ..and the light from all round alone (a lightning flash).
static func tell_sky(sky: Color, energy: float) -> void:
	ShaderGlobals.set_value(&"easy_sky", _light(sky, energy))


static func _light(colour: Color, energy: float) -> Vector3:
	var c := colour.srgb_to_linear() * energy
	return Vector3(c.r, c.g, c.b)


## The easy twin of a shader whose text is `code`: unshaded, its light worked out in its last line.
static func code_of(code: String) -> String:
	var finish := code.contains(FINISH)
	var defines := "#define EASY_LIGHT\n" + ("#define EASY_FINISH\n" if finish else "")   # not-ui
	var out := lit_as(code, "unshaded")   # not-ui
	var body := out.find("void fragment()")   # not-ui
	if body < 0:   # (its fragment is in its own include, which lights itself: EASY_LIGHT)
		var first := out.find("#include")   # not-ui
		return out.insert(first, defines + '#include "res://shaders/easy_light.gdshaderinc"\n')
	var end := _end_of(out, body)
	var light := "easy_finish" if finish else "easy_plain"   # not-ui
	out = out.insert(end, "\tALBEDO = ALBEDO * %s(INV_VIEW_MATRIX, NORMAL) + EMISSION;\n" % light)   # not-ui
	return out.insert(body, defines + '#include "res://shaders/easy_light.gdshaderinc"\n')


## A 3D shader's `code` with `mode` among its render modes.
static func lit_as(code: String, mode: String) -> String:
	var modes := RegEx.create_from_string("(?m)^render_mode ([^;]*);")   # not-ui
	if modes.search(code) != null:
		return modes.sub(code, "render_mode $1, %s;" % mode)   # not-ui
	return code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode %s;" % mode)   # not-ui


## Where the function starting at `from` closes.
static func _end_of(code: String, from: int) -> int:
	var depth := 0
	for i in range(code.find("{", from), code.length()):
		if code[i] == "{":
			depth += 1
		elif code[i] == "}":
			depth -= 1
			if depth == 0:
				return i
	return code.length()


## Every twin's text, by the file it is kept in (tools/make_easy_shaders.gd writes them; a test compares).
static func twins() -> Dictionary:
	var out := {}
	for name in LIT:
		out[TWIN % name] = code_of(_text(name))
	var plain := lit_as(_text("crown3d"), "unshaded")   # not-ui
	out[TWIN % PICTURE] = plain.replace("uniform vec3 albedo", "#define CROWN_PICTURE\nuniform vec3 albedo")   # not-ui
	return out


static func _text(name: String) -> String:
	return FileAccess.get_file_as_string(FROM % name)


## `model` lit by the engine's lights whatever the farm is lit by: an item's picture is taken under a studio's own
## lights, which the easy light knows nothing of (IconMaker).
static func engine_lit(model: Node) -> void:
	if not on:
		return
	for n: Node in model.find_children("*", "GeometryInstance3D", true, false) + [model]:   # not-ui
		var g := n as GeometryInstance3D
		if g == null:
			continue
		if g.material_override != null:
			g.material_override = _own_light(g.material_override)
		elif g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
			for k in (g as MeshInstance3D).mesh.get_surface_count():
				(g as MeshInstance3D).set_surface_override_material(k, _own_light((g as MeshInstance3D).get_active_material(k)))


static func _own_light(m: Material) -> Material:
	var made := m as ShaderMaterial
	if made == null or made.shader == null:
		return m
	var name := made.shader.resource_path.get_file().get_basename()
	if not _engine_lit.has(name):
		return m
	if _engine_lit[name].size() == 2:
		var shader := Shader.new()
		shader.code = str(_engine_lit[name][1])
		_engine_lit[name].append(shader)
	var out := made.duplicate() as ShaderMaterial
	out.shader = _engine_lit[name][2]
	return out
