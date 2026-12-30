class_name SnowFall
extends GPUParticles3D
## Falling powder snow in the farm's own 3D (owner, 14 Dec: the snow sheet's C, "fine powder, steady"; the old
## flakes were dots on the screen). Fine flakes fall through the farm in front of and behind things, drifting a
## little, over the camera's view wherever it goes, more as the snow grows heavy; sized in screen pixels and lit
## as everything is (shaders/snowflake3d.gdshader), so they never flicker and suit every hour. How many: Quality
## `snow_flakes`; how they fall: data/weather.json `snow.fall`.

const SHADER := "res://shaders/snowflake3d.gdshader"
const LOOK_EVERY := 0.5     # seconds between looks at the weather
const SHOWN_FROM := 0.005   # a snowfall lighter than this: none
const SPREAD_DEG := 8.0     # how far a flake's fall leans from straight down

var camera: Camera3D        # whose view the snow covers (Farm3D)
var _wait := 0.0
var _looked := false   # (the first look: a farm opened while it snows starts with the air full)
var _snow := 0.0
var _flake := 0.0      # the flake's own size and sway, as made (the peak's: data/weather.json snow.fall)
var _sway := 0.0


func _ready() -> void:
	local_coords = false   # (flakes keep their own place as the view moves)
	amount = maxi(1, int(Quality.value("snow_flakes")))
	var fall: Dictionary = WeatherEvents.rule("snow", "fall")
	var speed := float(fall["speed"])
	lifetime = float(fall["height"]) / speed
	preprocess = lifetime   # (a farm opened while it snows has its air already full, not empty for a flake's fall)
	visibility_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.direction = Vector3(float(fall["lean"]), -1, 0)
	pm.spread = SPREAD_DEG
	pm.gravity = Vector3.ZERO
	pm.initial_velocity_min = speed * 0.8
	pm.initial_velocity_max = speed * 1.2
	# (no turbulence: it turns each flake's way toward a random one, so flakes wandered off up and the air
	# emptied; the flake's shader sways it side to side instead, as it keeps falling)
	pm.scale_min = float(fall["size"][0])
	pm.scale_max = float(fall["size"][1])
	process_material = pm
	var quad := QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER)
	_flake = float(fall["screen"])
	_sway = float(fall["sway"])
	mat.set_shader_parameter("flake_share", _flake)
	mat.set_shader_parameter("sway", _sway)
	quad.surface_set_material(0, mat)   # (on the mesh: its pipeline is made with it, not at the first flake)
	draw_pass_1 = quad
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emitting = false
	_fit()


func _process(delta: float) -> void:
	_fit()
	_wait = 0.0 if Game.look_turn.on() else _wait - delta
	if _wait > 0.0:
		return
	_wait = LOOK_EVERY
	_snow = float(Game.weather().get("snow", 0.0))
	var on := _snow > SHOWN_FROM
	amount_ratio = clampf(_snow, 0.0, 1.0)   # (how many: Weather's snow, already as hard as it falls now)
	_shape(Weather.intensity("snow", Game.now(), DayCycle.local_hour(Game.now(), DayCycle.device_bias_minutes())))
	if on != emitting:
		emitting = on
		if on and not _looked:
			restart()   # (fills the air at once, as `preprocess` says; snow that starts later falls from the top)
	_looked = true
	visible = on or emitting


## How a fall `intensity` (0..1; 1 the peak, everything as made) falls: a light one slower (the whole fall's clock,
## so a flake still reaches the ground and as many hang in the air), its flakes a little smaller and swaying more
## (data/weather.json `life.snow.light`; owner, 15 Dec: one rate all day felt monotonous).
func _shape(intensity: float) -> void:
	var light: Dictionary = (WeatherEvents.data("life")["snow"] as Dictionary)["light"]
	speed_scale = lerpf(float(light["speed"]), 1.0, intensity)
	var mat := (draw_pass_1 as QuadMesh).surface_get_material(0) as ShaderMaterial
	mat.set_shader_parameter("flake_share", _flake * lerpf(float(light["size"]), 1.0, intensity))
	mat.set_shader_parameter("sway", _sway * lerpf(float(light["drift"]), 1.0, intensity))


## Over the camera's view: a box as wide as what it shows, its top HEIGHT above the ground it looks at.
func _fit() -> void:
	if camera == null:
		return
	var fall: Dictionary = WeatherEvents.rule("snow", "fall")
	var target := camera.global_position + (-camera.global_transform.basis.z) * IsoProjection.CAMERA_DISTANCE
	var reach := camera.size * float(fall["reach"])
	global_position = Vector3(target.x, float(fall["height"]), target.z)
	(process_material as ParticleProcessMaterial).emission_box_extents = Vector3(reach, 0.5, reach)
