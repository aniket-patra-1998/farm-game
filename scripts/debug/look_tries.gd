class_name LookTries
extends RefCounted
## What each way of drawing the farm more cheaply saves on the phone it runs on (LoadBenchmark's "tries": owner,
## 23 Dec: "making low even lighter"): the same view timed as it is and with one thing changed, turn about, everything
## put back after. GPU milliseconds a frame, so a cut is kept for what a phone
## saves by it and not for what it should save.

const UNLIT := "unshaded"                  # not-ui (shader render modes)
const BY_CORNER := "vertex_lighting"       # not-ui
const SCALES: Array[float] = [0.6, 0.5]    # shares of the screen's resolution the 3D is drawn at
const LOWEST := "low"
const ROUNDS := 5              # a change is timed against the view without it this many times
const LIGHT_WAIT := 600                    # frames a level's light may take to change over (EasyLight.tick)
const EACH := {"shadows": false, "msaa": 0, "water_mirror": false, "finish_grain": false, "ground_grain": false,
	"snow_patches": false, "night_lights": 0, "shadow_size": 1024}   # not-ui (one Quality field at a time)
# What is drawn after all else that is solid, by its shader: a pixel already covered then costs nothing (26 Dec).
const LAST := {"ground_last": ["ground3d", "yard3d", "soil3d"], "leaves_last": ["crown3d", "painted3d", "frond3d"]}
const LAST_OF_ALL := 100                   # (a material's render priority: the highest is drawn last)
const COARSER := 24.0                      # Quality `lod_pixels`

var _bench: Node
var _measure: Callable    # -> the view's median GPU time (awaited)


func _init(bench: Node, measure: Callable) -> void:
	_bench = bench
	_measure = measure


## What each try saves (ms a frame; below nothing: it costs), and the view's own time first and last.
func run() -> Dictionary:
	var vp := _bench.get_viewport()
	var out := {"now": await _measure.call(), "scale_now": snappedf(vp.scaling_3d_scale, 0.01)}
	var lowest := Quality.level() == LOWEST   # (it is unlit and has no leaf cards already: nothing to try)
	for mode: String in ([] if lowest else [BY_CORNER, UNLIT]):
		var was := {}
		out[mode] = await _saves(func() -> void: was.merge(_light_all(mode), true), func() -> void: _put_back(was))
	var scale := vp.scaling_3d_scale
	for s in SCALES:
		out["scale_%d" % roundi(s * 100.0)] = await _saves(func() -> void: vp.scaling_3d_scale = s,
			func() -> void: vp.scaling_3d_scale = scale)
	var lod := vp.mesh_lod_threshold
	out["lod_%d" % roundi(COARSER)] = await _saves(func() -> void: vp.mesh_lod_threshold = COARSER,
		func() -> void: vp.mesh_lod_threshold = lod)
	for name: StringName in ([&"snow_cover"] if lowest else [&"leaf_cards", &"grass_tufts", &"snow_cover"]):
		var kept: Variant = ShaderGlobals.value(name)
		out["no_" + name] = await _saves(func() -> void: ShaderGlobals.set_value(name, 0.0),
			func() -> void: ShaderGlobals.set_value(name, kept))
	if not lowest:   # (what each of its own effects costs, and what a better phone would gain by the low level as it is)
		for key: String in LAST:
			var order := {}
			out[key] = await _saves(func() -> void: order.merge(_drawn_last(_materials(), LAST[key]), true),
				func() -> void: _put_order_back(order))
		var fill := _fill()
		if fill != null:   # (the soft second light: what it costs to have the engine add it to every pixel)
			out["no_fill"] = await _saves(func() -> void: fill.visible = false, func() -> void: fill.visible = true)
		for key: String in EACH:
			out["%s_%s" % [key, EACH[key]]] = await _saves(func() -> void: Quality.try_value(key, EACH[key]), Quality.untry)
		var level := Quality.level()
		var before: float = await _measure.call()
		await _at(LOWEST)
		out["as_low"] = snappedf(before - float(await _measure.call()), 0.1)
		await _at(level)
	out["now_again"] = await _measure.call()
	return out


## How much less the view takes with a change made (`on`) than without (`off` puts it back): ROUNDS times one after the
## other, the middle one told. A phone's clocks move by half within a second (24 Dec: a Galaxy S26's same view
## took 6 ms,
## then 11), so one reading against another long before it says nothing.
func _saves(on: Callable, off: Callable) -> float:
	var out: Array[float] = []
	for k in ROUNDS:
		var plain: float = await _measure.call()
		on.call()
		await _bench.get_tree().process_frame
		out.append(plain - float(await _measure.call()))
		off.call()
		await _bench.get_tree().process_frame
	out.sort()
	return snappedf(out[ROUNDS / 2], 0.1)


## The farm at graphics level `name`, once everything on it is drawn so.
func _at(name: String) -> void:
	Quality.use(name)
	Quality.notifier.emitted.emit()
	await _bench.get_tree().process_frame
	await Objects3D.until_settled(_bench.get_tree())
	for i in LIGHT_WAIT:
		if EasyLight.settled():
			break
		await _bench.get_tree().process_frame


## Every lit material on screen lit the way `mode` says. What it was, for `_put_back`.
func _light_all(mode: String) -> Dictionary:
	var was := {}
	var made := {}   # shader -> its copy lit that way
	for m in _materials():
		if m is StandardMaterial3D:
			var plain := m as StandardMaterial3D
			if plain.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL:
				was[m] = plain.shading_mode
				plain.shading_mode = (BaseMaterial3D.SHADING_MODE_PER_VERTEX if mode == BY_CORNER
					else BaseMaterial3D.SHADING_MODE_UNSHADED)
			continue
		var shader := (m as ShaderMaterial).shader
		if shader == null or shader.code.contains(UNLIT) or shader.code.contains(BY_CORNER):
			continue
		if not made.has(shader):
			made[shader] = Shader.new()
			(made[shader] as Shader).code = EasyLight.lit_as(shader.code, mode)
		was[m] = shader
		(m as ShaderMaterial).shader = made[shader]
	return was


static func _put_back(was: Dictionary) -> void:
	for m: Material in was:
		if m is ShaderMaterial:
			(m as ShaderMaterial).shader = was[m]
		else:
			(m as StandardMaterial3D).shading_mode = was[m]


## Has those of `materials` that use one of `shaders` drawn after all else that is solid. Returns each one's own turn.
static func _drawn_last(materials: Array, shaders: Array) -> Dictionary:
	var was := {}
	for m: Material in materials:
		var shader := (m as ShaderMaterial).shader if m is ShaderMaterial else null
		if shader != null and shaders.has(shader.resource_path.get_file().get_basename()):
			was[m] = m.render_priority
			m.render_priority = LAST_OF_ALL
	return was


static func _put_order_back(was: Dictionary) -> void:
	for m: Material in was:
		m.render_priority = was[m]


## The farm's soft light from the side away from the sun.
func _fill() -> DirectionalLight3D:
	var farm := _bench.get_tree().root.find_children("*", "Farm3D", true, false)   # not-ui
	return (farm[0] as Farm3D).fill if not farm.is_empty() else null


## Every material the farm is drawn with.
func _materials() -> Array:
	var out := {}
	for n: Node in _bench.get_tree().root.find_children("*", "GeometryInstance3D", true, false):   # not-ui
		var g := n as GeometryInstance3D
		out[g.material_override] = true
		out[g.material_overlay] = true
		var mesh: Mesh = null
		if g is MeshInstance3D:
			mesh = (g as MeshInstance3D).mesh
			for k in (g as MeshInstance3D).get_surface_override_material_count():
				out[(g as MeshInstance3D).get_surface_override_material(k)] = true
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
			mesh = (g as MultiMeshInstance3D).multimesh.mesh
		if mesh != null:
			for k in mesh.get_surface_count():
				out[mesh.surface_get_material(k)] = true
	return out.keys().filter(func(m: Variant) -> bool: return m is ShaderMaterial or m is StandardMaterial3D)
