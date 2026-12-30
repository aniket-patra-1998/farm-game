class_name CoatLook
extends RefCounted
## A breeding animal's coat (docs/BREEDING.md): its pattern and colours, drawn by the master material's shader
## (shaders/coat_pattern.gdshaderinc) on its family's own file. A coat is a material's values: every animal of a file
## wearing the same coat shares one material, made from the file's own the first time that coat is seen and dropped
## once nothing wears it (`drop_unused`); nothing new to compile, no extra draw, and no value per animal (a rule:
## finds_test 375; the renderer has room for few). The library of patterns and colours is data/coats.json; the
## colours each file was painted in, which a coat is tinted from, are data/animal_coats.json (written by
## tools/animal_art's export).
##
## A look is {"pattern", "coat", "mark", "second"}: names in the library ("" or missing: the file's own).

const DATA := "res://data/coats.json"
const FILES := "res://data/animal_coats.json"
const KEEP_UNWORN := 64   # coat materials kept before the unworn ones are dropped

static var _data := {}
static var _files := {}
static var _worn := {}    # "<file material id> <look>" -> its coat material


static func _load() -> void:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		_files = JSON.parse_string(FileAccess.get_file_as_string(FILES)).get("files", {})


## The library's pattern of that name ({} for none).
static func pattern(name: String) -> Dictionary:
	_load()
	return _data["patterns"].get(name, {})


static func patterns() -> Array:
	_load()
	return _data["patterns"].keys()


## The library's colour of that name, as given (white for one it does not have, with a warning: a coat or mark
## named in data that the library lacks is a data error, not a white animal).
static func colour(name: String) -> Color:
	_load()
	if not (_data["colours"] as Dictionary).has(name):
		push_warning("CoatLook: no colour %s in %s" % [name, DATA])
		return Color.WHITE
	return Color(str(_data["colours"][name]))


## Which two colours mix to which: [one, the other, what they make] each (BreedingSystem.mixes).
static func mixes() -> Array:
	_load()
	return _data["mixes"]


## A colour as three numbers (a shader's vec3: a canvas compares colours as the file gives them, not as light).
static func rgb(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


static func colours() -> Array:
	_load()
	return _data["colours"].keys()


## Whether the file `file` (an animal's file id: "sheep", "horse"...) can wear a coat.
static func wears(file: String) -> bool:
	_load()
	return _files.has(file)


## Puts the coat `look` on `mi`, an animal drawn from its family's file `file`: the coat's material in place of
## the file's own. A file that wears no coat, or an empty look, is left as painted.
static func dress(mi: MeshInstance3D, file: String, look: Dictionary) -> void:
	_load()
	var base := mi.mesh.surface_get_material(0) as ShaderMaterial if mi.mesh != null and mi.mesh.get_surface_count() > 0 \
		else null
	if base == null or not _files.has(file) or look.is_empty():
		return
	var key := "%d %s" % [base.get_instance_id(), JSON.stringify(look)]
	if not _worn.has(key):
		if _worn.size() >= KEEP_UNWORN:
			drop_unused()
		_worn[key] = _made(base, file, look)
	mi.set_surface_override_material(0, _worn[key])


## The coat materials nothing wears any more, forgotten (each is held only here). Returns how many are kept.
static func drop_unused() -> int:
	for key in _worn.keys():
		if (_worn[key] as ShaderMaterial).get_reference_count() <= 1:
			_worn.erase(key)
	return _worn.size()


## The file material `base` with coat `look` on it.
static func _made(base: ShaderMaterial, file: String, look: Dictionary) -> ShaderMaterial:
	var m := base.duplicate() as ShaderMaterial
	var was: Dictionary = _files[file]
	var coat := Color(str(was["coat"]))
	var pat := pattern(str(look.get("pattern", "plain")))
	m.set_shader_parameter(&"coat_look", Vector4(float(pat.get("layout", 0)), float(pat.get("shape", 0)),
			float(pat.get("size", 0.4)) * float(was.get("scale", 1.0)), 1.0))
	m.set_shader_parameter(&"coat_tint", _tint(look.get("coat", ""), coat))
	m.set_shader_parameter(&"mark_tint", _tint(look.get("mark", ""), coat))
	m.set_shader_parameter(&"second_tint", _tint(look.get("second", ""), Color(str(was.get("second", "#ffffff")))))
	return m


## How much a colour named `name` is of the file's colour `was`, channel by channel, as the files' colours are
## drawn (vivid): what the shader multiplies the painted colour (with its light) by. One for no name.
static func _tint(name: Variant, was: Color) -> Vector3:
	if str(name) == "":
		return Vector3.ONE
	var c := _vivid(colour(str(name)))
	return Vector3(c.r / maxf(was.r, 0.02), c.g / maxf(was.g, 0.02), c.b / maxf(was.b, 0.02))


static func _vivid(c: Color) -> Color:
	var grey := (c.r + c.g + c.b) / 3.0
	var k := float(_data.get("vivid", 1.0))
	return Color(clampf(grey + (c.r - grey) * k, 0, 1), clampf(grey + (c.g - grey) * k, 0, 1),
			clampf(grey + (c.b - grey) * k, 0, 1))
