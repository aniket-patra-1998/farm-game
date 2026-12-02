class_name LoadingScene
extends Control
## The picture behind the loading cover (data/loading_screens.json; drawn by tools/make_loading_art.py): the app
## icon's farm, wide, at dusk, dawn or night, one picked at random each time the cover comes, each with a slow
## life of its own over the still picture. Dusk: the windmill turns, birds cross the sky, the first stars
## twinkle. Dawn: a flock flies over and mist drifts across the field. Night: a sky of stars, fireflies, now and
## then a shooting star. In all three the barn's light breathes (the light in Barnlight).
## Everything is placed by the clock, never by counting frames: under the cover the farm is being built and frames
## come unevenly, and motion this slow hides a late one. It costs one picture and a few dozen small ones a frame.

const PATH := "res://data/loading_screens.json"
const SOFT_PX := 64               # the one soft round light every glow is drawn with: its side
const SOFT_MID := 0.45            # ..and how bright it still is this far out..
const SOFT_MID_AT := 0.4          # ..of the way to its edge
const STAR_TOP := 20.0            # twinkling stars lie from this height down to the picture's `sky`
const STAR_GLOW := 9.0            # a star's radius (the drawing's units), and each one's its own within..
const STAR_VARY := 0.5            # ..this share more
const STAR_BEAT := 1.6            # how fast one twinkles (radians a second; each its own, up to twice this)
const STAR_LEAST := 0.12          # how bright it is at its dimmest
const BIRD_SPEED := 52.0          # units a second a loose bird crosses the sky at; each one a little faster..
const BIRD_FASTER := 0.22         # ..by this share, than the one before
const BIRD_MARGIN := 80.0         # how far past the picture's edge one flies before it comes round again
const BIRD_HIGH := 190.0          # the highest bird's height, each next one this much lower..
const BIRD_ROW := 55.0
const BIRD_RISE := 14.0           # ..and how far each rises and falls on the air
const BIRD_BOB := 0.5             # (radians a second)
const BIRD_SPAN := 30.0           # half a bird's wingspan
const BIRD_FLAP := 5.0            # wingbeats: radians a second
const BIRD_LINE := 5.5            # how thick a bird is drawn
const FLOCK_HIGH := 270.0         # a flock's height, its speed..
const FLOCK_SPEED := 70.0
const FLOCK_BACK := 40.0          # ..and how far back and to the side each next pair flies (a V)
const FLOCK_SIDE := 20.0
const FLOCK_SMALLER := 0.8        # a flock's birds, of a loose bird's size (they are further off)
const MIST_BANDS := 3             # bands of mist over the field..
const MIST_SIZE := Vector2(1100, 150)
const MIST_TOP := 800.0           # ..the first this high, each next one lower by..
const MIST_ROW := 52.0
const MIST_SPEED := 16.0          # units a second the first drifts, each next one faster by this share..
const MIST_FASTER := 0.35
const MIST_ALPHA := 0.22          # ..and how much of it shows
const FLY_HIGH := 790.0           # fireflies keep between these heights (over the field)
const FLY_LOW := 1000.0
const FLY_ROAM := Vector2(46, 20) # how far one wanders from its place
const FLY_DRIFT := 0.45           # ..how fast (radians a second)..
const FLY_BLINK := 1.3            # ..and how fast it glows and fades
const FLY_GLOW := 20.0            # its glow's radius, and its heart's
const FLY_HEART := 6.0
const FLY_GLOW_ALPHA := 0.5
const SHOOT_FOR := 0.9            # seconds a shooting star lasts..
const SHOOT_RUN := 420.0          # ..how far it goes..
const SHOOT_TAIL := 150.0         # ..its tail's length at its longest, and its thickness
const SHOOT_LINE := 3.0
const SHOOT_FALL := 0.38          # how steeply it falls (down for each unit across)
const SHOOT_TOP := Vector2(50, 150)   # the heights one starts between
const WINGS := 6                  # points along each of a bird's wings

static var _data := {}
static var _soft: Texture2D

var scene_name := ""              # which of the scenes this is
var _spec := {}
var _picture: Texture2D
var _sails: Texture2D
var _paint: Control               # the picture and what moves in front of it
var _lights: Control              # what glows: drawn adding its light to what is under it
var _stars: Array[Vector3] = []   # each twinkling star: x, y and where in its beat it starts
var _flies: Array[Vector3] = []   # each firefly: its place, and where in its beat it starts
var _began := 0.0


static func data() -> Dictionary:
	if _data.is_empty():
		_data = DataFile.read(PATH)
	return _data


static func names() -> Array:
	return (data()["scenes"] as Dictionary).keys()


## The scene `named` (none: one of them at random).
static func make(named := "") -> LoadingScene:
	var s := LoadingScene.new()
	s.scene_name = named if names().has(named) else str(names().pick_random())
	return s


## The one soft round light every glow is drawn with (white, fading out to its edge).
static func soft() -> Texture2D:
	if _soft == null:
		var fade := Gradient.new()
		fade.set_color(0, Color.WHITE)
		fade.set_color(1, Color(Color.WHITE, 0.0))
		fade.add_point(SOFT_MID_AT, Color(Color.WHITE, SOFT_MID))
		var tex := GradientTexture2D.new()
		tex.gradient = fade
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = SOFT_PX
		tex.height = SOFT_PX
		_soft = tex
	return _soft


func _ready() -> void:
	_spec = data()["scenes"][scene_name]
	_picture = load(str(_spec["file"]))
	_sails = load(str(data()["sails"]["file"]))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_paint = _layer(_draw_paint, false)
	_lights = _layer(_draw_lights, true)
	var pic: Dictionary = data()["picture"]
	var left := float(pic["left"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(scene_name)
	for i in int(_spec.get("stars", 0)):
		_stars.append(Vector3(rng.randf_range(left, left + float(pic["width"])),
			rng.randf_range(STAR_TOP, float(pic["sky"])), rng.randf() * TAU))
	for i in int(_spec.get("fireflies", 0)):
		_flies.append(Vector3(rng.randf_range(left, left + float(pic["width"])), rng.randf_range(FLY_HIGH, FLY_LOW),
			rng.randf() * TAU))
	_began = Time.get_ticks_msec() / 1000.0


func _process(_delta: float) -> void:
	_paint.queue_redraw()
	_lights.queue_redraw()


## One of the two sheets the scene is drawn on (`adds`: its light is added to what is under it).
func _layer(painter: Callable, adds: bool) -> Control:
	var sheet := Control.new()
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if adds:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		sheet.material = mat
	sheet.draw.connect(painter.bind(sheet))
	add_child(sheet)
	return sheet


## Seconds since the scene came.
func _now() -> float:
	return Time.get_ticks_msec() / 1000.0 - _began


## From the drawing's units to the screen: the picture fills the screen whatever its shape (what does not fit is
## cut off evenly round `look_x`, never showing past the picture's own edges).
func fit(screen: Vector2) -> Transform2D:
	var pic: Dictionary = data()["picture"]
	var left := float(pic["left"])
	var wide := float(pic["width"])
	var s := maxf(screen.x / wide, screen.y / float(pic["height"]))
	var x := clampf(screen.x / 2.0 - float(pic["look_x"]) * s, screen.x - (left + wide) * s, -left * s)
	return Transform2D(0.0, Vector2(s, s), 0.0, Vector2(x, (screen.y - float(pic["height"]) * s) / 2.0))


func _draw_paint(on: Control) -> void:
	var t := _now()
	var m := fit(size)
	var pic: Dictionary = data()["picture"]
	var left := float(pic["left"])
	var wide := float(pic["width"])
	var ink := Color.html(str(_spec["ink"]))
	on.draw_set_transform_matrix(m)
	on.draw_texture_rect(_picture, Rect2(left, 0, wide, float(pic["height"])), false)
	var sails: Dictionary = data()["sails"]
	var reach := float(sails["reach"])
	var turned := t * float(sails["turn"]) * float(_spec.get("sails", 1.0))
	on.draw_set_transform_matrix(m * Transform2D(turned, Vector2(float(sails["hub"][0]), float(sails["hub"][1]))))
	on.draw_texture_rect(_sails, Rect2(-reach, -reach, reach * 2.0, reach * 2.0), false, ink)
	on.draw_set_transform_matrix(m)
	var lap := wide + BIRD_MARGIN * 2.0
	for i in int(_spec.get("birds", 0)):
		var along := fposmod(lap * fposmod(i * 0.37 + 0.2, 1.0) + BIRD_SPEED * (1.0 + BIRD_FASTER * i) * t, lap)
		_bird(on, Vector2(left - BIRD_MARGIN + along, BIRD_HIGH + BIRD_ROW * i + sin(t * BIRD_BOB + i * 2.1) * BIRD_RISE),
			BIRD_SPAN, t * BIRD_FLAP + i * 1.7, ink)
	var lead := Vector2(left - BIRD_MARGIN + fposmod(lap * 0.3 + FLOCK_SPEED * t, lap),
		FLOCK_HIGH + sin(t * BIRD_BOB) * BIRD_RISE)
	for i in int(_spec.get("flock", 0)):
		var rank := (i + 1) / 2
		var side := 1.0 if i % 2 == 1 else -1.0
		_bird(on, lead + Vector2(-FLOCK_BACK * rank, FLOCK_SIDE * rank * side), BIRD_SPAN * FLOCK_SMALLER,
			t * BIRD_FLAP + i * 0.9, ink)
	if _spec.has("mist"):
		var mist := Color(Color.html(str(_spec["mist"])), MIST_ALPHA)
		for k in MIST_BANDS:
			var span := wide + MIST_SIZE.x
			var at := left - MIST_SIZE.x + fposmod(span * k / MIST_BANDS + MIST_SPEED * (1.0 + MIST_FASTER * k) * t, span)
			on.draw_texture_rect(soft(), Rect2(Vector2(at, MIST_TOP + MIST_ROW * k), MIST_SIZE), false, mist)


## A bird far off: two arched wings, beating (`beat`: where in its wingbeat it is).
func _bird(on: Control, at: Vector2, span: float, beat: float, ink: Color) -> void:
	var lift := sin(beat)
	var points := PackedVector2Array()
	for wing: float in [-1.0, 1.0]:
		var tip := Vector2(wing * span, -span * 0.3 * lift)
		var bend := Vector2(wing * span * 0.5, -span * (0.3 + 0.35 * lift))
		var row := PackedVector2Array()
		for k in WINGS + 1:
			var f := float(k) / WINGS
			row.append(at + bend * 2.0 * f * (1.0 - f) + tip * f * f)
		if wing < 0.0:
			row.reverse()   # (from the left wing's tip in to the body, then out along the right)
		points.append_array(row)
	on.draw_polyline(points, ink, BIRD_LINE, true)


func _draw_lights(on: Control) -> void:
	var t := _now()
	on.draw_set_transform_matrix(fit(size))
	var colours: Dictionary = data()["colours"]
	var light: Dictionary = data()["light"]
	var glow := lerpf(float(light["least"]), float(light["most"]), 0.5 + 0.5 * sin(t * float(light["beat"])))
	_glow(on, Vector2(float(light["at"][0]), float(light["at"][1])), float(light["reach"]),
		Color(Color.html(str(light["colour"])), glow))
	var star := Color.html(str(colours["star"]))
	for s in _stars:
		var own := fposmod(s.z * 7.3, 1.0)   # (each star its own size and pace, from where its beat starts)
		var lit := pow(0.5 + 0.5 * sin(t * STAR_BEAT * (1.0 + own) + s.z), 3.0)
		_glow(on, Vector2(s.x, s.y), STAR_GLOW * (1.0 + STAR_VARY * own), Color(star, lerpf(STAR_LEAST, 1.0, lit)))
	for f in _flies:
		var at := Vector2(f.x + sin(t * FLY_DRIFT + f.z) * FLY_ROAM.x + sin(t * FLY_DRIFT * 0.37 + f.z * 2.0)
			* FLY_ROAM.x * 0.5, f.y + cos(t * FLY_DRIFT * 0.8 + f.z * 1.3) * FLY_ROAM.y)
		var lit := smoothstep(0.1, 0.7, 0.5 + 0.5 * sin(t * FLY_BLINK + f.z * 3.0))
		_glow(on, at, FLY_GLOW, Color(Color.html(str(colours["firefly"])), FLY_GLOW_ALPHA * lit))
		_glow(on, at, FLY_HEART, Color(Color.html(str(colours["firefly_heart"])), lit))
	var every := float(_spec.get("shooting", 0.0))
	if every > 0.0 and fposmod(t, every) < SHOOT_FOR:
		var pic: Dictionary = data()["picture"]
		var nth := floorf(t / every) + 1.0
		var k := fposmod(t, every) / SHOOT_FOR
		var way := Vector2(1.0 if int(nth) % 2 == 0 else -1.0, SHOOT_FALL).normalized()
		var from := Vector2(float(pic["look_x"]) + float(pic["width"]) * (fposmod(nth * 0.618, 1.0) - 0.5) * 0.5,
			lerpf(SHOOT_TOP.x, SHOOT_TOP.y, fposmod(nth * 0.37, 1.0)))
		var head := from + way * SHOOT_RUN * k
		on.draw_line(head - way * SHOOT_TAIL * sin(k * PI), head, Color(star, sin(k * PI)), SHOOT_LINE, true)
		_glow(on, head, STAR_GLOW, Color(star, sin(k * PI)))


## The soft round light, `reach` wide each way about `at`.
func _glow(on: Control, at: Vector2, reach: float, colour: Color) -> void:
	on.draw_texture_rect(soft(), Rect2(at - Vector2(reach, reach), Vector2(reach, reach) * 2.0), false, colour)
