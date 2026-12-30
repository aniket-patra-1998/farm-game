class_name RainFall
extends Node3D
## Rain falling in the farm's own 3D (owner, 15 Dec: the rain sheet's C, soft cozy dashes with rings where they
## land, as drizzle, rain and heavy rain like real weather; the old rain was streaks on the screen, splashing
## anywhere). Drops fall through the farm in front of and behind things over the camera's view wherever it goes,
## and rings spread on the ground where they land in view (hidden by whatever stands in front). How hard it rains
## (the weather's `rain`, which follows the rain's day curve: Weather.intensity) picks the look between the kinds
## in data/weather.json `rain.fall` (drizzle, rain, heavy), eased in between; how many at most: Quality
## `rain_drops`, `rain_rings`. Sized in screen pixels and lit as everything is (shaders/raindrop3d.gdshader,
## shaders/rain_ring3d.gdshader).

const DROP_SHADER := "res://shaders/raindrop3d.gdshader"
const RING_SHADER := "res://shaders/rain_ring3d.gdshader"
const LOOK_EVERY := 0.5     # seconds between looks at the weather (every frame under the loading cover: Main warms it)
const SHOWN_FROM := 0.02    # rain lighter than this: none
const SPREAD_DEG := 1.5     # how far a drop's fall strays from its lean
const RING_BRIGHTER := 1.1  # a ring shows this much brighter than a drop (on the sheet: 1.2 to 1.1)

var camera: Camera3D        # whose view the rain covers (Farm3D)
var drops: GPUParticles3D
var rings: GPUParticles3D
var _wait := 0.0
var _looked := false        # (the first look: a farm opened while it rains starts with the air full)
var _kind := {}             # the look it falls with now (kind_at)


func _ready() -> void:
	drops = _particles(int(Quality.value("rain_drops")), DROP_SHADER)
	rings = _particles(int(Quality.value("rain_rings")), RING_SHADER)
	var ramp := Gradient.new()   # (a ring's age as its colour's red: it spreads and fades by it)
	ramp.set_color(0, Color(0, 0, 0, 1))
	ramp.set_color(1, Color(1, 1, 1, 1))
	var ages := GradientTexture1D.new()
	ages.gradient = ramp
	(rings.process_material as ParticleProcessMaterial).color_ramp = ages
	(rings.process_material as ParticleProcessMaterial).initial_velocity_max = 0.0
	rings.randomness = 0.5
	# (a life each, set once at rain's: setting it again restarts them; how fast is each one's clock, `shape`)
	var fall: Dictionary = WeatherEvents.rule("rain", "fall")
	drops.lifetime = float(fall["height"]) / float(_rain_kind()["speed"])
	drops.preprocess = drops.lifetime
	rings.lifetime = float(_rain_kind()["ring_life"])
	shape(0.0)
	_fit()


func _particles(amount: int, shader: String) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.local_coords = false   # (they keep their own place as the view moves)
	p.amount = maxi(1, amount)
	p.visibility_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.7
	pm.scale_max = 1.2
	p.process_material = pm
	var quad := QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = load(shader)
	quad.surface_set_material(0, mat)   # (on the mesh: its pipeline is made with it, not at the first drop)
	p.draw_pass_1 = quad
	add_child(p)
	return p


func _process(delta: float) -> void:
	_fit()
	_wait = 0.0 if Game.look_turn.on() else _wait - delta
	if _wait > 0.0 and LoadingCover.covering == 0:
		return
	_wait = LOOK_EVERY
	var rain := float(Game.weather().get("rain", 0.0))
	shape(rain)
	_light(DayCycle.sample(DayCycle.local_hour(Game.now(), DayCycle.device_bias_minutes()))["dark"])
	var on := rain > SHOWN_FROM
	for p: GPUParticles3D in [drops, rings]:
		if on != p.emitting:
			p.emitting = on
			if on and not _looked:
				p.restart()   # (fills the air at once, as `preprocess` says; rain that starts later falls from the top)
	_looked = true
	visible = on or drops.emitting


## The look rain `rain` hard falls with (0: none; the kinds in data at their `at`, eased in between; under the
## lightest kind, it with fewer drops): {drops, rings, speed, width, length, alpha, lean, ring_size, ring_life}.
static func kind_at(rain: float) -> Dictionary:
	var kinds: Dictionary = (WeatherEvents.rule("rain", "fall") as Dictionary)["kinds"]
	var order: Array = kinds.values()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["at"]) < float(b["at"]))
	var first: Dictionary = order[0]
	if rain <= float(first["at"]):
		var some := first.duplicate()
		var share := clampf(rain / float(first["at"]), 0.0, 1.0)
		some["drops"] = float(first["drops"]) * share
		some["rings"] = float(first["rings"]) * share
		return some
	for k in range(1, order.size()):
		var a: Dictionary = order[k - 1]
		var b: Dictionary = order[k]
		if rain <= float(b["at"]) or k == order.size() - 1:
			var u := clampf((rain - float(a["at"])) / (float(b["at"]) - float(a["at"])), 0.0, 1.0)
			var out := {}
			for key: String in a:
				out[key] = lerpf(float(a[key]), float(b[key]), u)
			return out
	return first


## Falls as rain `rain` hard does (kind_at): how many, how fast, how long and how slanted.
func shape(rain: float) -> void:
	_kind = kind_at(rain)
	var speed := float(_kind["speed"])
	var lean := Vector3(float(_kind["lean"]), -1.0, 0.0)
	drops.amount_ratio = clampf(float(_kind["drops"]), 0.0, 1.0)
	rings.amount_ratio = clampf(float(_kind["rings"]), 0.0, 1.0)
	# (how fast through the fall's own clock, made at rain's speed: a drop still reaches the ground, the air stays
	# as full, and nothing restarts as it eases from drizzle to a downpour)
	var base := float(_rain_kind()["speed"])
	drops.speed_scale = speed / base
	var dm := drops.process_material as ParticleProcessMaterial
	dm.direction = lean
	dm.spread = SPREAD_DEG
	dm.initial_velocity_min = base * 0.9
	dm.initial_velocity_max = base * 1.1
	var drop := (drops.draw_pass_1 as QuadMesh).surface_get_material(0) as ShaderMaterial
	drop.set_shader_parameter("width_px", float(_kind["width"]))
	drop.set_shader_parameter("length_px", float(_kind["length"]))
	drop.set_shader_parameter("fall_dir", lean)
	drop.set_shader_parameter("alpha", float(_kind["alpha"]))
	rings.speed_scale = float(_rain_kind()["ring_life"]) / maxf(float(_kind["ring_life"]), 0.05)   # (as drops)
	var ring := (rings.draw_pass_1 as QuadMesh).surface_get_material(0) as ShaderMaterial
	ring.set_shader_parameter("ring_size", float(_kind["ring_size"]))


## How bright drops and rings show at darkness `dark` (0 day, 1 night; data/weather.json rain.fall.light).
func _light(dark: float) -> void:
	var light: Array = (WeatherEvents.rule("rain", "fall") as Dictionary)["light"]
	var k := lerpf(float(light[1]), float(light[0]), clampf(dark, 0.0, 1.0))
	((drops.draw_pass_1 as QuadMesh).surface_get_material(0) as ShaderMaterial).set_shader_parameter("light", k)
	((rings.draw_pass_1 as QuadMesh).surface_get_material(0) as ShaderMaterial).set_shader_parameter("light",
		k * RING_BRIGHTER)


## The rain kind's own look (data/weather.json rain.fall.kinds.rain): what the fall is made at.
static func _rain_kind() -> Dictionary:
	return ((WeatherEvents.rule("rain", "fall") as Dictionary)["kinds"] as Dictionary)["rain"]


## Over the camera's view: drops from a box `height` up, rings on the ground under it, as wide as the view.
func _fit() -> void:
	if camera == null:
		return
	var fall: Dictionary = WeatherEvents.rule("rain", "fall")
	var target := camera.global_position + (-camera.global_transform.basis.z) * IsoProjection.CAMERA_DISTANCE
	var reach := camera.size * float(fall["reach"])
	drops.global_position = Vector3(target.x, float(fall["height"]), target.z)
	(drops.process_material as ParticleProcessMaterial).emission_box_extents = Vector3(reach, 0.5, reach)
	rings.global_position = Vector3(target.x, 0.03, target.z)
	(rings.process_material as ParticleProcessMaterial).emission_box_extents = Vector3(reach, 0.0, reach)
