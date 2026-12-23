class_name PondLife
extends MultiMeshInstance3D
## What lives over a pond (our own touch; the small pond and the Duck Pond): fireflies by night, which move by
## themselves (shaders/firefly3d.gdshader), one draw and none by day. Objects3D gives one to every pond standing on
## the farm, never to a picture of one. (Its dragonflies, frog and leaping fish were balls and boxes, each its own
## draws, and are gone: owner, 23 Dec, "do we really need the dragon flies? Also they don't look very nice".)

const FIREFLIES := 6
const FIREFLY_SIZE := 0.07        # a firefly's light, in tiles across
const OVER := 0.22                # how far over the water they fly, in tiles
const LOOK_EVERY := 1.5           # seconds between looks at the hour
const NIGHT := 0.35               # how dark it is when they come out

static var _light: ShaderMaterial


## The life of a pond whose water's middle is at `centre` (in the parent's space), `reach` its half sizes.
static func create(centre: Vector3, reach: Vector2, seed_value: int) -> PondLife:
	var life := PondLife.new()
	life._build(centre, reach, seed_value * 977 + 5)
	return life


func _build(centre: Vector3, reach: Vector2, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * FIREFLY_SIZE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true   # (the compatibility renderer reads an unset instance colour as black)
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = FIREFLIES
	for k in FIREFLIES:
		var way := rng.randf() * TAU
		var out := rng.randf_range(0.1, 0.95)
		multimesh.set_instance_transform(k, Transform3D(Basis.IDENTITY, centre + Vector3(cos(way) * reach.x * out,
			OVER * rng.randf_range(0.6, 1.8), sin(way) * reach.y * out)))
		multimesh.set_instance_color(k, Color.WHITE)
		multimesh.set_instance_custom_data(k, Color(rng.randf(), 0, 0, 0))
	if _light == null:
		_light = ShaderMaterial.new()
		_light.shader = load("res://shaders/firefly3d.gdshader")
	material_override = _light
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var clock := Timer.new()
	clock.wait_time = LOOK_EVERY
	clock.autostart = true
	clock.timeout.connect(_look)
	add_child(clock)
	_look()


## Whether the pond is frozen over (deep winter: SurfaceWeather's `ice`, the water's shader shows it).
static func frozen() -> bool:
	return float(ShaderGlobals.value(&"water_ice", 0.0)) > 0.5


func _look() -> void:
	visible = float(ShaderGlobals.value(&"dark", 0.0)) > NIGHT
