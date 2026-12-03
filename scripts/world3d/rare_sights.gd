class_name RareSights
extends Node3D
## Rare short moments on the farm (owner, 3 Dec; data/farm_life.json `sights`): now and then, when the hour is
## right, one shows for a while and goes: a soft light hovering over a pond at night, a wild gopher looking out of
## the grass by day. One at a time, all for show. A new sight is a row of data and a few lines in `_show`.

const LIGHT := Color("#bfeee0")   # the pond light's colour
const LIGHT_WIDE := 0.7           # ..its glow's width, in tiles
const LIGHT_HIGH := 0.45          # ..how high over the water it hovers
const LIGHT_BOB := 0.12           # ..how far it rises and falls
const LIGHT_BOB_TIME := 2.4       # ..seconds each way
const FADE := 3.0                 # seconds a light takes to come and to go
const TRIES := 40                 # random tiles tried for a free one of grass

var _showing: Node3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	var clock := Timer.new()
	clock.wait_time = float(SmallLife.data().get("sights_check", 30))
	clock.autostart = true
	clock.timeout.connect(_look)
	add_child(clock)


## The sights the hour allows now (`dark`: 0 by day, 1 at night), from the data.
static func due(dark: float) -> Array:
	return (SmallLife.data().get("sights", []) as Array).filter(func(s: Dictionary) -> bool:
		return dark >= float(s["dark"][0]) and dark <= float(s["dark"][1]))


## A place of kind `at` on the farm for a sight, in the world (Vector3.INF when there is none): over a pond, or
## on a free tile of grass.
func place(at: String) -> Vector3:
	if at == "pond":   # not-ui (a kind of place)
		var ponds := SmallLife.places(SmallLife.data()["attract"]["fireflies"])
		if ponds.is_empty():
			return Vector3.INF
		var p: Vector2 = ponds[_rng.randi() % ponds.size()]
		return Vector3(p.x, 0.0, p.y)
	for k in TRIES:
		var i := _rng.randi() % Game.plots.size()
		var row := GameState.row_of(i)
		var col := GameState.col_of(i)
		if Game.in_farm(row, col) and str(Game.plots[i].get("state", "grass")) == "grass" and Game.object_at(i).is_empty():
			return Vector3(col + 0.5, 0.0, row + 0.5)
	return Vector3.INF


func _look() -> void:
	if is_instance_valid(_showing) or LoadingCover.covering > 0:
		return
	for sight: Dictionary in due(float(ShaderGlobals.value(&"dark"))):
		if _rng.randf() >= float(sight["chance"]):
			continue
		var at := place(str(sight["at"]))
		if at == Vector3.INF:
			continue
		_show(str(sight["id"]), at, _rng.randf_range(float(sight["lasts"][0]), float(sight["lasts"][1])))
		return


func _show(id: String, at: Vector3, lasts: float) -> void:
	_showing = Node3D.new()
	_showing.position = at
	add_child(_showing)
	if id == "pond_light":   # not-ui (a sight's id)
		_pond_light(_showing, lasts)
	else:
		_wild_gopher(_showing, lasts)


## A soft light that comes, hovers over the water rising and falling, and goes.
func _pond_light(node: Node3D, lasts: float) -> void:
	var glow := GradientTexture2D.new()
	glow.gradient = Gradient.new()
	glow.gradient.set_color(0, Color.WHITE)
	glow.gradient.set_color(1, Color(1, 1, 1, 0))
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = glow
	mat.albedo_color = Color(LIGHT, 0.0)
	for wide: float in [LIGHT_WIDE, LIGHT_WIDE * 0.3]:   # (the glow, and a brighter heart)
		var quad := MeshInstance3D.new()
		quad.mesh = QuadMesh.new()
		(quad.mesh as QuadMesh).size = Vector2(wide, wide)
		quad.material_override = mat
		quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(quad)
	node.position.y = LIGHT_HIGH
	var bob := node.create_tween().set_loops()
	bob.tween_property(node, "position:y", LIGHT_HIGH + LIGHT_BOB, LIGHT_BOB_TIME).set_trans(Tween.TRANS_SINE)
	bob.tween_property(node, "position:y", LIGHT_HIGH, LIGHT_BOB_TIME).set_trans(Tween.TRANS_SINE)
	var life := node.create_tween()
	life.tween_property(mat, "albedo_color:a", 0.9, FADE)
	life.tween_interval(maxf(lasts - FADE * 2.0, 0.0))
	life.tween_property(mat, "albedo_color:a", 0.0, FADE)
	life.tween_callback(node.queue_free)


## A wild gopher that comes up out of the grass, looks about for a while, and goes down again.
func _wild_gopher(node: Node3D, lasts: float) -> void:
	node.position.y = Plots3D.HEIGHT
	ModelKit.ball(node, Vector3.ZERO, GopherPops.MOUND, ModelKit.paint(GopherPops.SOIL), Vector3(1.0, 0.34, 1.0))
	ModelKit.ball(node, Vector3(0, 0.03, 0), GopherPops.MOUND * 0.55, ModelKit.paint(GopherPops.HOLE),
		Vector3(1.0, 0.25, 1.0))
	var gopher := GopherPops.figure("plain_gopher", GopherPops.LONG)   # not-ui (a kind's id)
	if gopher == null:
		node.queue_free()
		return
	gopher.rotation.y = GopherPops.FACING
	gopher.position.y = -GopherPops.LONG
	node.add_child(gopher)
	var life := node.create_tween()
	life.tween_property(gopher, "position:y", 0.0, GopherPops.RISE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	life.tween_interval(lasts)
	life.tween_property(gopher, "position:y", -GopherPops.LONG, GopherPops.DUCK).set_ease(Tween.EASE_IN)
	life.tween_callback(node.queue_free)
