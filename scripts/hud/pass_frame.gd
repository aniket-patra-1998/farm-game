class_name PassFrame
extends Control
## The Farm Pass page's living frame (owner's picks, 4 Dec: all three together), drawn over the page's edge:
## - the frame itself: dark wood with a gold line for everyone, all gold once the premium track is bought, a
##   shine sweeping slowly round it (gold on premium, faint on wood);
## - the vine: grows round the frame from the bottom left, as far as the tiers reached, a flower open at each
##   milestone passed and a bud at each one ahead (progress is the decoration);
## - the season's touch: snow settling on the top edge and flakes drifting in winter, petals in spring,
##   fireflies in summer, drops in the monsoon, leaves in autumn (Game.season).
## With Reduce motion nothing drifts or sweeps (UiFx.calm). It never takes a tap (mouse ignored).

const EDGE := 20.0              # the frame's width, px at the game's scale
const RADIUS := 22.0
const SWEEP_TIME := 6.0         # seconds for the shine to go round once
const SWEEP_SHARE := 0.08       # how much of the way round the shine covers
const VINE_WIDTH := 7.0
const LEAF_EVERY := 28.0        # px of vine between leaves
const LEAF := Vector2(12.0, 6.0)
const FLOWER := 10.0
const BITS := 26                # the season's drifting things round the frame
const DRIFT := 18.0             # px a second they fall or wander
## The season's drifting thing (its colour: UiTheme `pass_<thing>_bit`), and whether it falls (or wanders).
const SEASON_LOOK := {   # not-ui
	"Winter": ["flake", true], "Spring": ["petal", true], "Summer": ["firefly", false], "Monsoon": ["drop", true],
	"Autumn": ["leaf", true]}

var premium := false
var pad := 0.0                  # how far out past its own rect the frame stands (its box's padding: it hugs the box)
var grown := 0.0                # the share of the way round the vine has grown (tiers reached / tiers)
var milestones: Array[float] = []   # shares of the way round where a milestone stands
var season := Season.PLAIN
var _sweep := 0.0
var _bits: Array[Vector3] = []  # x, y on the frame's band, and a phase
var _rng := RandomNumberGenerator.new()


static func make(on_premium: bool, share: float, steps: Array[float], season_now: String, out := 0.0) -> PassFrame:
	var f := PassFrame.new()
	f.pad = out
	f.premium = on_premium
	f.grown = clampf(share, 0.0, 1.0)
	f.milestones = steps
	f.season = season_now if SEASON_LOOK.has(season_now) else Season.PLAIN
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	f._rng.seed = 7
	return f


func _ready() -> void:
	resized.connect(_scatter)
	_scatter()


func _process(delta: float) -> void:
	if UiFx.calm() or not is_visible_in_tree():
		return
	_sweep = fmod(_sweep + delta / SWEEP_TIME, 1.0)
	var look: Array = SEASON_LOOK[season]
	for i in _bits.size():
		var b := _bits[i]
		if bool(look[1]):
			b.y += DRIFT * delta
			b.x += sin(b.z + b.y * 0.05) * DRIFT * 0.3 * delta
			if b.y > size.y + EDGE:
				b = _new_bit(true)
		else:
			b.z += delta
			b.x += cos(b.z * 0.7) * DRIFT * 0.4 * delta
			b.y += sin(b.z * 0.9) * DRIFT * 0.4 * delta
		_bits[i] = b
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ONE * (EDGE / 2.0 - pad), size + Vector2.ONE * (pad * 2.0 - EDGE))
	var path := _round_rect(r, RADIUS)
	var body := _c("gold") if premium else _c("wood")
	draw_polyline(path, body, EDGE, true)
	var inlay := _c("gold_light") if premium else _c("gold")
	draw_polyline(_round_rect(r.grow(-EDGE * 0.35), RADIUS - EDGE * 0.35), inlay, 1.5, true)
	var rim := (_c("gold") if premium else _c("wood_light")).darkened(0.35)
	draw_polyline(_round_rect(r.grow(EDGE * 0.45), RADIUS + EDGE * 0.45), rim, 2.0, true)
	if not UiFx.calm():   # the shine, going round
		var shine := _part_of(path, _sweep, SWEEP_SHARE)
		if shine.size() > 1:
			draw_polyline(shine, Color(_c("gold_light"), 0.85 if premium else 0.35), EDGE * 0.7, true)
	_draw_vine(path)
	_draw_season()


func _draw_vine(path: PackedVector2Array) -> void:
	var start := _bottom_left_turn(path)
	var turned := PackedVector2Array(path.slice(start) + path.slice(0, start))
	var grown_path := _part_of(turned, 0.0, grown)
	if grown_path.size() > 1:
		draw_polyline(grown_path, _c("stem"), VINE_WIDTH, true)
		var walked := 0.0
		for i in range(1, grown_path.size()):
			var a := grown_path[i - 1]
			var b := grown_path[i]
			var step := a.distance_to(b)
			var at := walked
			while at + LEAF_EVERY < walked + step:
				at += LEAF_EVERY
				var p := a.lerp(b, (at - walked) / maxf(step, 0.001))
				var side := 1.0 if int(at / LEAF_EVERY) % 2 == 0 else -1.0
				var n := (b - a).normalized().orthogonal() * side
				draw_set_transform(p + n * LEAF.x, (b - a).angle() + side * 0.6, Vector2.ONE)
				draw_colored_polygon(_ellipse(LEAF), _c("leaf_colour"))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			walked += step
	for m in milestones:
		var p := _point_at(turned, m)
		if m <= grown:
			for k in 5:
				draw_circle(p + Vector2.from_angle(k * TAU / 5.0) * FLOWER, FLOWER * 0.8, _c("petal"))
			draw_circle(p, FLOWER * 0.7, _c("heart"))
		else:
			draw_circle(p, FLOWER * 0.75, Color(_c("bud"), 0.7))


func _draw_season() -> void:
	var look: Array = SEASON_LOOK[season]
	var kind := str(look[0])
	var colour := _c(kind + "_bit")
	if kind == "flake":   # snow settled along the top edge
		var y := EDGE * 0.2 - pad
		var x := RADIUS - pad
		while x < size.x + pad - RADIUS:
			draw_circle(Vector2(x, y), EDGE * 0.55, colour)
			draw_circle(Vector2(x + EDGE * 0.35, y - EDGE * 0.2), EDGE * 0.4, colour)
			x += EDGE * 0.7
	for b in _bits:
		var p := Vector2(b.x, b.y)
		match kind:
			"flake":
				draw_circle(p, 4.0, Color(colour, 0.95))
			"petal":
				draw_set_transform(p, b.z + b.y * 0.02, Vector2.ONE)
				draw_colored_polygon(_ellipse(Vector2(8.0, 4.5)), colour)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"firefly":
				var glow := 0.5 + 0.5 * sin(b.z * 3.0)
				draw_circle(p, 7.0, Color(colour, 0.25 * glow))
				draw_circle(p, 2.5, Color(colour, 0.6 + 0.4 * glow))
			"drop":
				draw_line(p, p + Vector2(0, 7), Color(colour, 0.8), 2.0, true)
			_:
				draw_set_transform(p, b.z + b.y * 0.03, Vector2.ONE)
				draw_colored_polygon(_ellipse(Vector2(9.0, 5.0)), colour)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The season's things, scattered along the frame's band (never over the page's middle).
func _scatter() -> void:
	_bits.clear()
	for i in BITS:
		_bits.append(_new_bit(false))


func _new_bit(from_top: bool) -> Vector3:
	var band := EDGE * 2.5
	var x := _rng.randf_range(0.0, size.x)
	var y := -EDGE if from_top else _rng.randf_range(0.0, size.y)
	if not from_top and _rng.randf() < 0.6:   # (most down the sides, the rest along the top and bottom)
		x = _side_x(band)
	elif not from_top:
		y = _rng.randf_range(-band * 0.3, band) if _rng.randf() < 0.5 else _rng.randf_range(size.y - band, size.y)
	else:
		x = _side_x(band)
	return Vector3(x, y, _rng.randf() * TAU)


func _side_x(band: float) -> float:
	if _rng.randf() < 0.5:
		return _rng.randf_range(-band * 0.3, band)
	return _rng.randf_range(size.x - band, size.x + band * 0.3)


static func _round_rect(r: Rect2, radius: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var rad := minf(radius, minf(r.size.x, r.size.y) / 2.0)
	var corners := [[r.end.x - rad, r.position.y + rad, -PI / 2.0], [r.end.x - rad, r.end.y - rad, 0.0],
		[r.position.x + rad, r.end.y - rad, PI / 2.0], [r.position.x + rad, r.position.y + rad, PI]]
	for c: Array in corners:
		for k in 7:
			var a := float(c[2]) + k * (PI / 2.0) / 6.0
			out.append(Vector2(float(c[0]), float(c[1])) + Vector2.from_angle(a) * rad)
	out.append(out[0])
	return out


## Where the bottom-left corner begins (the vine starts there and grows up the left side first): the path goes
## round from the top right (`_round_rect`), seven points a corner.
static func _bottom_left_turn(_path: PackedVector2Array) -> int:
	return 2 * 7


static func _length(path: PackedVector2Array) -> float:
	var n := 0.0
	for i in range(1, path.size()):
		n += path[i - 1].distance_to(path[i])
	return n


static func _point_at(path: PackedVector2Array, share: float) -> Vector2:
	var goal := _length(path) * clampf(share, 0.0, 1.0)
	var walked := 0.0
	for i in range(1, path.size()):
		var step := path[i - 1].distance_to(path[i])
		if walked + step >= goal:
			return path[i - 1].lerp(path[i], (goal - walked) / maxf(step, 0.001))
		walked += step
	return path[path.size() - 1]


## The piece of `path` from `from` (share of its length) for `share` of it.
static func _part_of(path: PackedVector2Array, from: float, share: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if share <= 0.0 or path.size() < 2:
		return out
	var whole := _length(path)
	var a := whole * from
	var b := minf(whole * (from + share), whole)
	var walked := 0.0
	for i in range(1, path.size()):
		var p := path[i - 1]
		var q := path[i]
		var step := p.distance_to(q)
		var s := walked
		var e := walked + step
		if e >= a and s <= b:
			out.append(p.lerp(q, clampf((a - s) / maxf(step, 0.001), 0.0, 1.0)) if s < a else p)
			if e >= b:
				out.append(p.lerp(q, clampf((b - s) / maxf(step, 0.001), 0.0, 1.0)))
				return out
		walked = e
	return out


static func _ellipse(r: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 10:
		out.append(Vector2(cos(k * TAU / 10.0) * r.x, sin(k * TAU / 10.0) * r.y))
	return out


static func _c(name: String) -> Color:
	return UiTheme.color("pass_" + name)
