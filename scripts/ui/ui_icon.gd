class_name UiIcon
extends Control
## The game's icons, drawn in code so they are sharp at any size, in one soft-lit style (the owner's pick "A",
## Dec 2026): a soft shadow under the whole, each shape rimmed in a darker shade of its own colour, no ink line
## and no sticker edge (the vector files, tools/make_ui_icons.py, the same). Money (coin, gem, star), the view
## buttons (eye, speaker, note, zoom in and out, frame all, camera), the tools (arrow, hoe, seeds, basket,
## fertilizer, move, barn, tag), the menu (market, album, ribbon,
## neighbours, gear) and the small marks (plus, cross, lock). Square; it fills the smaller side. A ribbon takes
## its colour from `tint` (the tiers: yellow, white, red, blue). `knob` makes a round slider grabber.

const KINDS: Array[String] = ["coin", "gem", "star", "eye", "speaker", "note", "zoom_in", "zoom_out", "fit", "camera",
	"arrow", "ribbon", "plus", "hoe", "seeds", "basket", "fertilizer", "move", "barn", "tag", "market", "album",
	"neighbours", "inbox", "gear", "cross", "lock", "ready", "helpers", "farmhand", "arborist", "gardener", "unwither",
	"fuel", "search", "calendar", "gift", "crown", "ticket", "ad", "close", "clock", "land", "up", "repair",
	"golden_egg"]
const READY_PINK := Color(1.0, 0.48, 0.72)   # the ready sign's pink (shaders/ready3d.gdshader)
const STAR_POINTS := 5
const STAR_INNER := 0.45   # the inner radius of a star, of its outer
const KNOB_RING := 0.12    # a knob's ring, of its width
const OUTLINE := 0.075     # the outline's width, of the icon's size
const ARC_POINTS := 16     # the points along a drawn arc (a sound wave, a shackle)
const RIM := 0.4           # each shape's rim: its own colour this much darker
const SHADOW_AT := Vector2(0.02, 0.04)   # the soft shadow under the icon, of its size
const SHADOW := Color(0, 0, 0, 0.22)
const ROUND := 20          # points on a circle
const RENDER_INSET := 0.04 # a rendered picture sits this far in from the icon's edge (room for its outline)
const RENDER_RECHECK := 0.3   # seconds before looking again for a rendered picture still being made
## Drawn icons that drew smaller than the set's one visual size (the vector icons are fitted by
## tools/make_ui_icons.py): the music note and the lock sat about 12% smaller than the speaker and eye beside them.
const GROW := {"note": 1.12, "lock": 1.12}
const PRESS_ROOM := 1.24   # a drawn icon's picture is this much wider than it (its outline and shadow reach past it)
const GLOW_PX := 64   # the shared glow image's side (drawn scaled, filtered: soft at any size)

static var _glow_tex: ImageTexture   # the one soft round image every icon's glow is drawn from
@export var kind := "coin": set = _set_kind
## A muted icon (sound off, UI hidden) is drawn with a slash through it.
@export var struck := false: set = _set_struck
## A ribbon's colour (Color(0, 0, 0, 0): the theme's gold).
@export var tint := Color(0, 0, 0, 0): set = _set_tint
## Drawn from its rendered 3D picture when it has one (UiModels); false keeps the drawn glyph (tools, tests).
@export var rendered := true
## It marks something new waiting (a letter in the inbox, new items in the Market): a soft blue-white glow behind
## it. Money and rewards glow gold by their kind (UiTheme.glow).
@export var fresh := false: set = _set_fresh

var _s := 1.0   # the icon's size this draw
var _c := Vector2.ZERO
var _r := 1.0
var _pen := PackedStringArray()   # its shapes as they are written into its picture (`_pressed`)
var _pressing := false
var _edge_pass := false   # this draw's first pass: only the shadows (see `_painted`)


static func make(icon_kind: String, px := 0.0, colour := Color(0, 0, 0, 0)) -> UiIcon:
	var icon := UiIcon.new()
	icon.kind = icon_kind
	icon.tint = colour
	var s := px if px > 0.0 else UiTheme.size("icon_size")
	icon.custom_minimum_size = Vector2(s, s)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


## A round knob as a texture (a slider's grabber): `fill` inside a ring of `edge`, softened at its rim.
static func knob(px: int, fill: Color, edge: Color) -> ImageTexture:
	var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
	var r := px / 2.0
	var ring := maxf(2.0, px * KNOB_RING)
	for y in px:
		for x in px:
			var d := Vector2(x + 0.5 - r, y + 0.5 - r).length()
			var col := fill if d < r - ring else edge
			col.a = clampf(r - d, 0.0, 1.0)   # (one pixel of soft edge)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


## The points of a star of `points` tips about `c`.
static func star_points(c: Vector2, r: float, points := STAR_POINTS) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in points * 2:
		var a := -PI / 2.0 + PI * k / points
		var rr := r if k % 2 == 0 else r * STAR_INNER
		out.append(c + Vector2(cos(a), sin(a)) * rr)
	return out


func _set_kind(v: String) -> void:
	kind = v
	queue_redraw()


func _set_struck(v: bool) -> void:
	struck = v
	queue_redraw()


func _set_tint(v: Color) -> void:
	tint = v
	queue_redraw()


func _set_fresh(v: bool) -> void:
	if fresh != v:
		fresh = v
		queue_redraw()


## The shared glow: white at the middle fading softly to nothing at the rim (drawn tinted, never animated).
static func glow_texture() -> ImageTexture:
	if _glow_tex == null:
		var img := Image.create(GLOW_PX, GLOW_PX, false, Image.FORMAT_RGBA8)
		var r := GLOW_PX / 2.0
		for y in GLOW_PX:
			for x in GLOW_PX:
				var t := clampf(1.0 - Vector2(x + 0.5 - r, y + 0.5 - r).length() / r, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, t * t * (3.0 - 2.0 * t)))   # (smoothstep: no edge)
		_glow_tex = ImageTexture.create_from_image(img)
	return _glow_tex


## The soft still glow behind the icon, when its kind or `fresh` asks for one (UiTheme.glow).
func _draw_glow() -> void:
	draw_glow(self, _c, _s, UiTheme.glow(kind, fresh, _s))


## Draws the shared glow on `on`, behind an icon `px` across centred at `at`, in `col` (clear: nothing). Anything
## that draws a money or reward icon of its own (the level's star) draws its glow through here.
static func draw_glow(on: CanvasItem, at: Vector2, px: float, col: Color) -> void:
	if col.a <= 0.0:
		return
	var w := px * UiTheme.glow_spread()
	on.draw_texture_rect(glow_texture(), Rect2(at - Vector2.ONE * w / 2.0, Vector2.ONE * w), false, col)


# ---------------------------------------------------------------- the sticker style


## A point of the icon from unit coordinates (-1..1 across, y down).
func _p(x: float, y: float) -> Vector2:
	return _c + Vector2(x, y) * _r


func _pts(coords: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in range(0, coords.size(), 2):
		out.append(_p(coords[k], coords[k + 1]))
	return out


## A circle's outline points about (x, y), radius `rr`, squashed by `squash` in height.
func _ring(x: float, y: float, rr: float, squash := 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in ROUND:
		var a := TAU * k / ROUND
		out.append(_p(x + cos(a) * rr, y + sin(a) * rr * squash))
	return out


## One shape in the sticker style: shadow, outline, a fill lighter at the top, and a gloss on its upper part.
func _shape(pts: PackedVector2Array, fill: Color, _gloss := true, _shadow := true) -> void:
	if pts.size() < 3:
		return
	# The soft-lit look of the set (tools/make_ui_icons.py): a soft shadow down and right under the whole, each
	# shape rimmed in a darker shade of its own colour; no ink line, no sticker edge (the last two arguments are
	# kept for the callers, and ask for nothing now).
	var w := maxf(1.5, _s * OUTLINE)
	var closed := pts.duplicate()
	closed.append(pts[0])
	if _edge_pass:
		var drop := Transform2D(0.0, Vector2(_s, _s) * SHADOW_AT)
		_wire(drop * closed, SHADOW, w, true)
		_fill(drop * pts, SHADOW)
		return
	_wire(closed, fill.darkened(RIM), w, true)
	_fill(pts, fill)


## A thick stroke that stands out like a shape: the white sticker edge round it, then the stroke (a speaker's
## sound waves, a lock's shackle: without the edge they vanished on the panels' brown).
func _arc(at: Vector2, radius: float, from: float, to: float, width: float, col: Color) -> void:
	if _edge_pass:
		_bow(at + Vector2(_s, _s) * SHADOW_AT, radius, from, to, ARC_POINTS, SHADOW, width, true)
		return
	_bow(at, radius, from, to, ARC_POINTS, col, width, true)


## A line of detail in the outline's ink (or `col`).
func _line(a: Vector2, b: Vector2, width := 0.06, col := Color(0, 0, 0, 0)) -> void:
	if _edge_pass:   # (a detail line lies on a shape: no edge of its own)
		return
	_stroke(a, b, col if col.a > 0.0 else UiTheme.color("icon_outline"), maxf(1.2, _s * width), true)


func _dot(at: Vector2, rr: float, col: Color) -> void:
	if _edge_pass:
		return
	_disc(at, rr * _r, col)


func _draw() -> void:
	_s = minf(size.x, size.y)
	if _s <= 0.0:
		return
	_c = size / 2.0
	_r = _s / 2.0 * 0.86 * GROW.get(kind, 1.0)   # (room for the outline and the shadow)
	_draw_glow()
	if _draw_svg() or _draw_rendered():
		return
	_painted()


## Paints the drawn icon in two passes: first every shape's shadow, then the rims and fills over them, so the
## shadow lies under the whole silhouette and never across a part laid on another (a hat's
## crown on its brim, a coin's star on its face). Subclasses paint in `_paint`.
func _painted() -> void:
	var picture := _pressed()
	if picture != null:
		draw_texture_rect(picture, Rect2(_c - Vector2.ONE * _s * PRESS_ROOM / 2.0, Vector2.ONE * _s * PRESS_ROOM), false)
		return
	_paint_both()


func _paint_both() -> void:
	_edge_pass = true
	_paint()
	_edge_pass = false
	_paint()


## What this icon draws, in words: two that say the same are one picture (`_pressed`). "" when it must be drawn here
## each time.
func _says() -> String:
	return "%s|%s|%s" % [kind, tint.to_html(), struck]


## The drawn icon as one picture, made once from the very shapes `_paint` draws (as a vector file: UiSvg.drawn) and
## shared by every icon that says the same: drawn shape by shape a ribbon was some twenty draws, and the ribbons' page
## nine hundred (30 Dec).
func _pressed() -> Texture2D:
	var says := _says()
	if says == "":
		return null
	return UiSvg.drawn(says, _s * PRESS_ROOM, func() -> String:
		var kept := [_s, _c, _r]
		_c = Vector2.ONE * UiSvg.UNITS / 2.0
		_r *= UiSvg.UNITS / PRESS_ROOM / _s
		_s = UiSvg.UNITS / PRESS_ROOM
		_pen = PackedStringArray()
		_pressing = true
		_paint_both()
		_pressing = false
		_s = kept[0]
		_c = kept[1]
		_r = kept[2]
		return "".join(_pen))


# The strokes every icon is drawn with: onto the screen, or, while its picture is made, into it.


func _fill(pts: PackedVector2Array, col: Color) -> void:
	if _pressing:
		_pen.append('<path d="%s Z" %s/>' % [_path(pts), _ink("fill", col)])
	else:
		draw_colored_polygon(pts, col)


func _wire(pts: PackedVector2Array, col: Color, width: float, smooth := false) -> void:
	if not _pressing:
		draw_polyline(pts, col, width, smooth)
		return
	var closed := pts.size() > 2 and pts[0].is_equal_approx(pts[-1])
	_pen.append('<path d="%s%s" fill="none" stroke-width="%.2f" %s/>' % [_path(pts), " Z" if closed else "", width,
		_ink("stroke", col)])


func _bow(at: Vector2, radius: float, from: float, to: float, points: int, col: Color, width := -1.0,
		smooth := false) -> void:
	if not _pressing:
		draw_arc(at, radius, from, to, points, col, width, smooth)
		return
	var pts := PackedVector2Array()
	for k in points:
		pts.append(at + Vector2.from_angle(lerpf(from, to, float(k) / (points - 1))) * radius)
	_wire(pts, col, maxf(width, 1.0))


func _stroke(a: Vector2, b: Vector2, col: Color, width := -1.0, smooth := false) -> void:
	if _pressing:
		_wire(PackedVector2Array([a, b]), col, maxf(width, 1.0))
	else:
		draw_line(a, b, col, width, smooth)


func _disc(at: Vector2, radius: float, col: Color) -> void:
	if _pressing:
		_pen.append('<circle cx="%.2f" cy="%.2f" r="%.2f" %s/>' % [at.x, at.y, radius, _ink("fill", col)])
	else:
		draw_circle(at, radius, col)


static func _path(pts: PackedVector2Array) -> String:
	var out := PackedStringArray()
	for p in pts:
		out.append("%.2f %.2f" % [p.x, p.y])
	return "M" + " L".join(out)


static func _ink(what: String, col: Color) -> String:
	return '%s="#%s" %s-opacity="%.3f"' % [what, col.to_html(false), what, col.a]


## The drawn icon (called once per pass: see `_painted`).
func _paint() -> void:
	var light := UiTheme.color("icon_light")
	match kind:
		"coin":
			_shape(_ring(0, 0, 0.92), UiTheme.color("coin"))
			_bow(_c, _r * 0.62, 0.0, TAU, ROUND * 2, UiTheme.color("coin_edge"), maxf(1.0, _s * 0.05), true)
			_shape(star_points(_c + Vector2(0, _r * 0.04), _r * 0.36), UiTheme.color("coin").lightened(0.15), false,
				false)
		"gem":
			var outline := _pts([-0.85, -0.25, -0.45, -0.8, 0.45, -0.8, 0.85, -0.25, 0.0, 0.9])
			_shape(outline, UiTheme.color("gem"), false)
			_fill(_pts([-0.45, -0.8, 0.0, -0.25, -0.85, -0.25]), Color(1, 1, 1, 0.45))
			_fill(_pts([0.45, -0.8, 0.85, -0.25, 0.0, -0.25]), UiTheme.color("gem").darkened(0.15))
			_fill(_pts([0.0, -0.25, 0.85, -0.25, 0.0, 0.9]), UiTheme.color("gem").darkened(0.25))
			_line(_p(-0.85, -0.25), _p(0.85, -0.25), 0.04, UiTheme.color("gem_edge"))
			_line(_p(-0.45, -0.8), _p(0.0, -0.25), 0.035, UiTheme.color("gem_edge"))
			_line(_p(0.45, -0.8), _p(0.0, -0.25), 0.035, UiTheme.color("gem_edge"))
			_line(_p(0.0, -0.25), _p(0.0, 0.9), 0.035, UiTheme.color("gem_edge"))
		"star":
			_shape(star_points(_p(0, 0.06), _r * 1.0), UiTheme.color("star"))
		"eye":
			var lid := PackedVector2Array()
			for k in 13:
				var t := float(k) / 12.0
				lid.append(_p(lerpf(-0.95, 0.95, t), -sin(t * PI) * 0.6))
			for k in 13:
				var t := 1.0 - float(k) / 12.0
				lid.append(_p(lerpf(-0.95, 0.95, t), sin(t * PI) * 0.6))
			_shape(lid, light, false)
			_shape(_ring(0, 0, 0.38), UiTheme.color("sky_ink"), false, false)
			_dot(_c, 0.18, UiTheme.color("icon_outline"))
			_dot(_p(-0.12, -0.14), 0.09, Color.WHITE)
		"speaker":
			_shape(_pts([-0.85, -0.3, -0.4, -0.3, 0.1, -0.75, 0.1, 0.75, -0.4, 0.3, -0.85, 0.3]), UiTheme.color("metal"))
			for k in 2:
				_arc(_p(0.15, 0), _r * (0.38 + 0.3 * k), -0.85, 0.85, maxf(1.5, _s * 0.08), UiTheme.color("icon_outline"))
		"note":
			_shape(_ring(-0.32, 0.5, 0.3, 0.8), UiTheme.color("sky_ink"))
			_shape(_pts([0.0, 0.45, -0.02, -0.75, 0.12, -0.75, 0.12, 0.45]), UiTheme.color("sky_ink"), false)
			_shape(_pts([0.05, -0.78, 0.7, -0.5, 0.7, -0.15, 0.08, -0.4]), UiTheme.color("sky_ink"))
		"zoom_in", "zoom_out", "fit":
			_shape(_pts([0.3, 0.42, 0.45, 0.28, 0.95, 0.78, 0.8, 0.93]), UiTheme.color("wood_light"), false)
			_shape(_ring(-0.15, -0.15, 0.62), UiTheme.color("gem").lightened(0.4))
			var lens := _p(-0.15, -0.15)
			if kind != "fit":
				_line(lens + Vector2(-_r * 0.32, 0), lens + Vector2(_r * 0.32, 0), 0.09)
			if kind == "zoom_in":
				_line(lens + Vector2(0, -_r * 0.32), lens + Vector2(0, _r * 0.32), 0.09)
			if kind == "fit":
				draw_rect(Rect2(lens - Vector2(_r * 0.28, _r * 0.28), Vector2(_r * 0.56, _r * 0.56)),
					UiTheme.color("icon_outline"), false, maxf(1.5, _s * 0.07))
		"ready":   # the farm's ready sign: a soft pink triangle pointing down (ReadyMarks)
			_shape(_pts([-0.82, -0.62, 0.82, -0.62, 0.0, 0.8]), READY_PINK)
			_shape(_pts([-0.5, -0.44, 0.5, -0.44, 0.0, 0.42]), READY_PINK.lightened(0.45), false, false)
		"camera":
			_shape(_pts([-0.9, -0.45, -0.35, -0.45, -0.25, -0.7, 0.3, -0.7, 0.4, -0.45, 0.9, -0.45, 0.9, 0.7,
				-0.9, 0.7]), UiTheme.color("metal").darkened(0.25))
			_shape(_ring(0, 0.1, 0.4), UiTheme.color("sky_ink"), true, false)
			_dot(_p(-0.12, -0.02), 0.1, Color(1, 1, 1, 0.8))
		"arrow":
			_shape(_pts([-0.5, -0.9, -0.5, 0.55, -0.15, 0.25, 0.1, 0.88, 0.38, 0.76, 0.12, 0.18, 0.55, 0.15]), Color.WHITE)
		"ribbon":
			var col := tint if tint.a > 0.0 else UiTheme.color("star")
			_shape(_pts([-0.35, 0.05, -0.65, 0.95, -0.25, 0.75, -0.02, 0.98, 0.05, 0.05]), col.darkened(0.2))
			_shape(_pts([0.35, 0.05, 0.65, 0.95, 0.25, 0.75, 0.02, 0.98, -0.05, 0.05]), col.darkened(0.1))
			var pleats := PackedVector2Array()
			for k in 24:
				var a := TAU * k / 24.0
				var rr := 0.62 if k % 2 == 0 else 0.52
				pleats.append(_p(cos(a) * rr, -0.25 + sin(a) * rr))
			_shape(pleats, col)
			_shape(_ring(0, -0.25, 0.32), col.lightened(0.25), true, false)
		"plus":
			_shape(_pts([-0.25, -0.75, 0.25, -0.75, 0.25, -0.25, 0.75, -0.25, 0.75, 0.25, 0.25, 0.25, 0.25, 0.75,
				-0.25, 0.75, -0.25, 0.25, -0.75, 0.25, -0.75, -0.25, -0.25, -0.25]), UiTheme.color("plus"), false)
		"hoe", "seeds", "basket", "fertilizer", "move", "barn", "tag":
			_draw_tool(light)
		"market", "album", "neighbours", "inbox", "gear", "gift":
			_draw_menu(light)
		"sun", "moon", "cloud", "rain", "storm", "fog", "snow", "sun_cloud", "flower", "leaf", "flake", "drops", "leaf_wind":
			_draw_sky()
		"clock":   # a clock face: what is on its way (an order's waiting slot)
			_shape(_ring(0, 0, 0.9), UiTheme.color("soft"))
			_shape(_ring(0, 0, 0.72), UiTheme.color("cream"), false, false)
			_shape(_pts([-0.07, 0.06, -0.07, -0.56, 0.07, -0.56, 0.07, 0.06]), UiTheme.color("soft"), false, false)
			_shape(_pts([-0.04, -0.05, 0.42, 0.22, 0.36, 0.32, -0.1, 0.05]), UiTheme.color("soft"), false, false)
		"close":   # the close button's white cross (UiKit.close_button: on its round red face)
			_shape(_pts([-0.62, -0.42, -0.42, -0.62, 0.0, -0.2, 0.42, -0.62, 0.62, -0.42, 0.2, 0.0, 0.62, 0.42,
				0.42, 0.62, 0.0, 0.2, -0.42, 0.62, -0.62, 0.42, -0.2, 0.0]), UiTheme.color("close_mark"), false)
		"cross":
			_shape(_pts([-0.62, -0.42, -0.42, -0.62, 0.0, -0.2, 0.42, -0.62, 0.62, -0.42, 0.2, 0.0, 0.62, 0.42,
				0.42, 0.62, 0.0, 0.2, -0.42, 0.62, -0.62, 0.42, -0.2, 0.0]), UiTheme.color("berry"), false)
		"feed":   # a bowl heaped with grain (feed an animal or a home)
			_shape(_pts([-0.85, -0.05, 0.85, -0.05, 0.6, 0.6, -0.6, 0.6]), UiTheme.color("wood_light"))
			_shape(_ring(0, -0.12, 0.62, 0.45), UiTheme.color("sack"), false, false)
			for k in 5:
				_dot(_p(-0.4 + k * 0.2, -0.22 - absf(k - 2) * -0.04), 0.07, UiTheme.color("coin_edge"))
		"turn":   # a curved arrow (turn a thing round)
			_bow(_c, _r * 0.55, PI * 0.15, PI * 1.6, 20, UiTheme.color("icon_outline"), maxf(4.0, _s * 0.2), true)
			_bow(_c, _r * 0.55, PI * 0.15, PI * 1.6, 20, UiTheme.color("gem"), maxf(2.0, _s * 0.11), true)
			_shape(_pts([0.25, -0.05, 0.85, -0.05, 0.55, 0.45]), UiTheme.color("gem"))
		"info":   # ⓘ: more words behind a tap (BookPanel.info)
			_shape(_ring(0, 0, 0.85), UiTheme.color("sky_ink"))
			_dot(_p(0, -0.42), 0.13, Color.WHITE)
			_line(_p(0, -0.12), _p(0, 0.5), 0.17, Color.WHITE)
		"land":   # (more land: a plot of grass, soil showing, four arrows pushing out of its corners)
			for k in 4:
				var d := Vector2.from_angle(k * PI / 2.0)
				var side := Vector2(-d.y, d.x)
				_shape(PackedVector2Array([_c + d * _r * 0.95, _c + (d * 0.62 + side * 0.22) * _r,
					_c + (d * 0.62 - side * 0.22) * _r]), UiTheme.color("star"))
			_shape(_pts([0, -0.52, 0.72, 0, 0, 0.52, -0.72, 0]), UiTheme.color("accent"))
			_shape(_pts([0, -0.25, 0.36, 0, 0, 0.25, -0.36, 0]), UiTheme.color("wood_light"), false, false)
		"lock":
			_arc(_p(0, -0.2), _r * 0.4, PI, TAU, maxf(2.5, _s * 0.16), UiTheme.color("icon_outline"))
			_bow(_p(0, -0.2), _r * 0.4, PI, TAU, 16, UiTheme.color("metal"), maxf(1.2, _s * 0.07), true)
			_shape(_pts([-0.65, -0.2, 0.65, -0.2, 0.65, 0.85, -0.65, 0.85]), UiTheme.color("coin"))
			_dot(_p(0, 0.25), 0.13, UiTheme.color("icon_outline"))
			_line(_p(0, 0.3), _p(0, 0.55), 0.08)
		_:
			draw_rect(Rect2(Vector2.ZERO, Vector2(_s, _s)), Color.MAGENTA, false, 2.0)
	if struck:
		_line(_p(-0.95, -0.95), _p(0.95, 0.95), 0.16)
		_line(_p(-0.95, -0.95), _p(0.95, 0.95), 0.09, Color("#e0493a"))


## The sky's and the seasons' icons (the clock's line, HudTop): the weather (sun, moon, cloud, rain, storm, fog,
## snow, sun behind a cloud) and a sign for each season (a flower, the sun, a leaf, a snowflake, rain drops).
func _draw_sky() -> void:
	var sun := UiTheme.color("coin")
	var cloud := UiTheme.color("icon_light")
	var drop := UiTheme.color("sky_ink").lightened(0.2)
	match kind:
		"sun":
			for k in 8:
				var a := TAU * k / 8.0
				_line(_p(cos(a) * 0.62, sin(a) * 0.62), _p(cos(a) * 0.92, sin(a) * 0.92), 0.11, sun.darkened(0.1))
			_shape(_ring(0, 0, 0.5), sun)
		"moon":   # a crescent: the outer edge's arc, then back along a smaller circle set off to one side
			var cres := PackedVector2Array()
			for k in 17:
				var a := lerpf(0.45 * PI, 1.55 * PI, k / 16.0)
				cres.append(_p(cos(a) * 0.78, sin(a) * 0.78))
			for k in 17:
				var a := lerpf(1.45 * PI, 0.55 * PI, k / 16.0)
				cres.append(_p(0.3 + cos(a) * 0.62, sin(a) * 0.62))
			_shape(cres, UiTheme.color("icon_light"))
		"cloud", "rain", "storm", "snow", "sun_cloud":
			if kind == "sun_cloud":
				_shape(_ring(0.28, -0.3, 0.42), sun)
			var lift := -0.18 if kind in ["rain", "storm", "snow"] else 0.0
			var puffs := PackedVector2Array()
			for k in 24:
				var a := TAU * k / 24.0
				var bump := 0.12 * maxf(0.0, sin(a * 3.0 + 0.6))
				puffs.append(_p(cos(a) * (0.72 + bump), lift + 0.1 + sin(a) * (0.42 + bump)))
			_shape(puffs, cloud)
			if kind == "rain":
				for x: float in [-0.4, 0.0, 0.4]:
					_line(_p(x, 0.42), _p(x - 0.12, 0.8), 0.09, drop)
			elif kind == "storm":
				_shape(_pts([0.05, 0.3, -0.25, 0.65, 0.0, 0.65, -0.15, 0.98, 0.3, 0.52, 0.05, 0.52, 0.2, 0.3]), sun)
			elif kind == "snow":
				for x: float in [-0.4, 0.0, 0.4]:
					_dot(_p(x, 0.62 + absf(x) * 0.2), 0.11, Color.WHITE)
		"fog":
			for k in 4:
				var y := -0.55 + k * 0.36
				_line(_p(-0.8 + (k % 2) * 0.2, y), _p(0.8 - ((k + 1) % 2) * 0.2, y), 0.13, cloud)
		"flower":   # spring
			for k in 5:
				var a := TAU * k / 5.0 - PI / 2.0
				_shape(_ring(cos(a) * 0.42, sin(a) * 0.42, 0.34), UiTheme.color("berry").lightened(0.35))
			_shape(_ring(0, 0, 0.3), sun, true, false)
		"leaf_wind":   # Leaf Fall: a gust with a leaf in it
			for k in 3:
				var y := -0.25 + k * 0.42
				_line(_p(-0.85 + k * 0.14, y), _p(0.1 + (k % 2) * 0.3, y), 0.1, cloud)
			_shape(_pts([0.35, -0.95, 0.8, -0.6, 0.82, -0.15, 0.3, 0.2, 0.02, -0.25, 0.0, -0.7]), Color("#d9822b"))
			_line(_p(0.5, -0.75), _p(0.18, 0.34), 0.06, Color("#8a4a17"))
		"leaf":   # autumn
			_shape(_pts([0.0, -0.9, 0.55, -0.35, 0.6, 0.25, 0.0, 0.8, -0.6, 0.25, -0.55, -0.35]), Color("#d9822b"))
			_line(_p(0.0, -0.7), _p(0.0, 0.95), 0.07, Color("#8a4a17"))
		"flake":   # winter
			for k in 3:
				var a := PI * k / 3.0
				_line(_p(cos(a) * -0.85, sin(a) * -0.85), _p(cos(a) * 0.85, sin(a) * 0.85), 0.12, Color("#e8f4ff"))
			_dot(_c, 0.18, Color("#e8f4ff"))
		"drops":   # the monsoon
			for d: Array in [[-0.35, -0.2, 0.42], [0.35, 0.15, 0.42], [-0.05, 0.55, 0.3]]:
				var x: float = d[0]
				var y: float = d[1]
				var rr: float = d[2]
				_shape(_pts([x, y - rr * 1.6, x + rr, y, x + rr * 0.7, y + rr * 0.7, x, y + rr, x - rr * 0.7, y + rr * 0.7,
					x - rr, y]), drop)


## Draws this icon from its vector file (UiSvg) when it has one: the look of every HUD icon. A tinted ribbon (a
## tier's colour) keeps its drawn shape.
func _draw_svg() -> bool:
	if not rendered or (kind == "ribbon" and tint.a > 0.0) or not UiSvg.has(kind):
		return false
	var tex := UiSvg.of(kind, _s)
	if tex == null:
		return false
	draw_texture_rect(tex, Rect2(_c - Vector2.ONE * _s / 2.0, Vector2.ONE * _s), false)
	if struck:
		_line(_p(-0.95, -0.95), _p(0.95, 0.95), 0.16)
		_line(_p(-0.95, -0.95), _p(0.95, 0.95), 0.09, Color("#e0493a"))
	return true


## Draws this icon's rendered picture (UiModels, made once by ItemIcons) when it has one and it is ready: its
## shadow, a dark outline all round (the picture stamped in the outline's colour a little off each way), then
## the picture. Until it is ready the drawn version shows and this looks again shortly. Returns whether it drew.
func _draw_rendered() -> bool:
	if not rendered or not UiModels.KINDS.has(kind) or (kind == "ribbon" and tint.a > 0.0):
		return false
	var id := ItemIcons.UI + kind
	var tex := ItemIcons.of(id)
	if not ItemIcons.is_made(id):
		get_tree().create_timer(RENDER_RECHECK).timeout.connect(queue_redraw, CONNECT_ONE_SHOT)
		return false
	# (the picture carries its own outline and white edge: IconStyle's flat look, no shadow under it)
	var rect := Rect2(_c - Vector2.ONE * _s / 2.0, Vector2.ONE * _s).grow(-_s * RENDER_INSET)
	draw_texture_rect(tex, rect, false)
	if struck:
		_line(_p(-0.95, -0.95), _p(0.95, 0.95), 0.16)
		_line(_p(-0.95, -0.95), _p(0.95, 0.95), 0.09, Color("#e0493a"))
	return true


## The farm tools: a hoe, a seed bag, a basket of produce, a fertilizer sack, four-way arrows, a red barn, a price
## tag.
func _draw_tool(light: Color) -> void:
	match kind:
		"hoe":
			_shape(_pts([-0.82, 0.74, -0.72, 0.86, 0.42, -0.32, 0.32, -0.44]), UiTheme.color("wood_light"), false)
			_shape(_pts([0.1, -0.78, 0.9, -0.5, 0.66, -0.12, 0.28, -0.36]), UiTheme.color("metal"))
			_line(_p(0.3, -0.62), _p(0.72, -0.44), 0.035, Color(1, 1, 1, 0.7))
		"seeds":
			_shape(_pts([-0.62, -0.3, -0.36, -0.62, 0.36, -0.62, 0.62, -0.3, 0.72, 0.88, -0.72, 0.88]), UiTheme.color("sack"))
			_shape(_pts([-0.45, -0.62, -0.2, -0.95, 0.0, -0.7, 0.2, -0.95, 0.45, -0.62]), UiTheme.color("sack").darkened(0.08),
				false, false)
			_line(_p(-0.42, -0.58), _p(0.42, -0.58), 0.07, UiTheme.color("berry"))
			_shape(_ring(0, 0.3, 0.34), light, false, false)
			_line(_p(0.0, 0.52), _p(0.0, 0.18), 0.05, UiTheme.color("leaf").darkened(0.35))
			_shape(_ring(-0.13, 0.14, 0.13, 0.6), UiTheme.color("leaf"), false, false)
			_shape(_ring(0.13, 0.1, 0.13, 0.6), UiTheme.color("leaf").lightened(0.15), false, false)
		"basket":
			_shape(_ring(-0.42, -0.18, 0.3), UiTheme.color("berry"))
			_shape(_pts([0.0, -0.75, 0.18, -0.2, -0.16, -0.2]), UiTheme.color("coin"))
			_shape(_ring(0.42, -0.16, 0.28), UiTheme.color("leaf").lightened(0.2))
			_line(_p(-0.4, -0.46), _p(-0.32, -0.62), 0.05, UiTheme.color("leaf"))
			var b := _pts([-0.92, -0.02, 0.92, -0.02, 0.66, 0.9, -0.66, 0.9])
			_shape(b, UiTheme.color("wood_light"))
			for k in 3:   # the weave
				var y := 0.2 + 0.24 * k
				_line(_p(-0.8 + 0.08 * k, y), _p(0.8 - 0.08 * k, y), 0.03)
			for k in 5:
				var x := -0.5 + 0.25 * k
				_line(_p(x * 1.2, 0.0), _p(x, 0.88), 0.03)
		"fertilizer":
			_shape(_pts([-0.6, -0.65, 0.6, -0.65, 0.68, 0.88, -0.68, 0.88]), UiTheme.color("sack"))
			_shape(_pts([-0.6, -0.65, 0.6, -0.65, 0.5, -0.9, -0.5, -0.9]), UiTheme.color("sack").darkened(0.12), false,
				false)
			_shape(_ring(0, 0.12, 0.38), UiTheme.color("leaf").lightened(0.35), false, false)
			_shape(_pts([0.0, 0.42, -0.26, 0.0, 0.0, -0.22, 0.24, 0.0]), UiTheme.color("leaf"), false, false)
			_line(_p(0.0, 0.42), _p(0.0, -0.12), 0.035, UiTheme.color("leaf").darkened(0.4))
		"move":
			var col := UiTheme.color("sky_ink")
			_shape(_pts([-0.16, -0.62, -0.42, -0.62, 0.0, -0.98, 0.42, -0.62, 0.16, -0.62, 0.16, -0.16, 0.62, -0.16,
				0.62, -0.42, 0.98, 0.0, 0.62, 0.42, 0.62, 0.16, 0.16, 0.16, 0.16, 0.62, 0.42, 0.62, 0.0, 0.98,
				-0.42, 0.62, -0.16, 0.62, -0.16, 0.16, -0.62, 0.16, -0.62, 0.42, -0.98, 0.0, -0.62, -0.42, -0.62, -0.16,
				-0.16, -0.16]), col)
		"barn":
			_shape(_pts([-0.9, -0.1, -0.62, -0.62, 0.0, -0.92, 0.62, -0.62, 0.9, -0.1, 0.82, 0.88, -0.82, 0.88]),
				UiTheme.color("barn_red"))
			_shape(_pts([-0.98, -0.06, -0.66, -0.7, 0.0, -1.02, 0.66, -0.7, 0.98, -0.06, 0.86, 0.02, 0.58, -0.54,
				0.0, -0.82, -0.58, -0.54, -0.86, 0.02]), UiTheme.color("icon_outline").lightened(0.15), false, false)
			_shape(_pts([-0.36, 0.1, 0.36, 0.1, 0.36, 0.88, -0.36, 0.88]), light, false, false)
			_line(_p(-0.32, 0.14), _p(0.32, 0.84), 0.05, UiTheme.color("barn_red"))
			_line(_p(0.32, 0.14), _p(-0.32, 0.84), 0.05, UiTheme.color("barn_red"))
			_shape(_ring(0, -0.36, 0.13), light, false, false)
		"tag":
			_shape(_pts([-0.9, 0.08, -0.08, -0.82, 0.82, -0.82, 0.82, 0.02, -0.02, 0.9]), UiTheme.color("coin"))
			_shape(_ring(0.5, -0.5, 0.13), UiTheme.color("icon_light"), false, false)
			_bow(_p(0.5, -0.5), _r * 0.13, 0.0, TAU, 12, UiTheme.color("icon_outline"), maxf(1.0, _s * 0.04), true)
			_shape(star_points(_p(0.0, 0.08), _r * 0.3), UiTheme.color("coin_edge"), false, false)


## The menu: a market stall under a striped awning, the collections album, two neighbours, a gear.
func _draw_menu(light: Color) -> void:
	match kind:
		"market":
			_shape(_pts([-0.78, -0.1, 0.78, -0.1, 0.78, 0.9, -0.78, 0.9]), UiTheme.color("wood_light"))
			_shape(_pts([-0.62, 0.18, 0.62, 0.18, 0.62, 0.5, -0.62, 0.5]), UiTheme.color("wood_light").darkened(0.25),
				false, false)
			for k in 3:   # produce on the counter
				_shape(_ring(-0.42 + 0.42 * k, 0.22, 0.17), [UiTheme.color("berry"), UiTheme.color("coin"),
					UiTheme.color("leaf").lightened(0.2)][k], true, false)
			var awning := PackedVector2Array([_p(-0.95, -0.78), _p(0.95, -0.78), _p(0.95, -0.12)])
			for k in 5:   # its scalloped edge, right to left
				var x := 0.95 - 0.38 * k
				for j in 5:
					var a := PI * j / 4.0
					awning.append(_p(x - 0.19 + cos(a) * 0.19, -0.12 + sin(a) * 0.14))
			awning.append(_p(-0.95, -0.12))
			_shape(awning, light)
			for k in 3:   # its red stripes
				var x := -0.95 + 0.76 * k
				_fill(_pts([x, -0.78, x + 0.38, -0.78, x + 0.38, -0.12, x, -0.12]),
					UiTheme.color("barn_red"))
			_line(_p(-0.95, -0.78), _p(0.95, -0.78), 0.06)
		"album":
			_shape(_pts([-0.9, -0.7, 0.0, -0.56, 0.9, -0.7, 0.9, 0.78, 0.0, 0.92, -0.9, 0.78]), UiTheme.color("sky_ink"))
			_shape(_pts([-0.78, -0.58, -0.06, -0.46, -0.06, 0.74, -0.78, 0.64]), light, false, false)
			_shape(_pts([0.06, -0.46, 0.78, -0.58, 0.78, 0.64, 0.06, 0.74]), light, false, false)
			_line(_p(0.0, -0.56), _p(0.0, 0.92), 0.05)
			_shape(star_points(_p(-0.42, 0.06), _r * 0.24), UiTheme.color("star"), false, false)
			_shape(_ring(0.42, 0.06, 0.2), UiTheme.color("berry"), false, false)
		"gift":   # the free gift (rewarded ads, owner's pick 1, 28 Nov): a box with a ribbon and a bow
			_shape(_pts([-0.78, -0.18, 0.78, -0.18, 0.78, 0.9, -0.78, 0.9]), UiTheme.color("barn_red"))
			_shape(_pts([-0.9, -0.46, 0.9, -0.46, 0.9, -0.12, -0.9, -0.12]), UiTheme.color("barn_red").lightened(0.15))
			_fill(_pts([-0.14, -0.46, 0.14, -0.46, 0.14, 0.9, -0.14, 0.9]), UiTheme.color("coin"))
			for k in 2:   # the bow's two loops
				var sx := -1.0 if k == 0 else 1.0
				_shape(_pts([0.0, -0.48, sx * 0.5, -0.92, sx * 0.62, -0.58, sx * 0.2, -0.46]), UiTheme.color("coin"),
					false, false)
			_shape(_ring(0.0, -0.5, 0.14), UiTheme.color("coin").darkened(0.1), false, false)
		"inbox":   # (drawn when its file is missing) an envelope shut with a red seal
			_shape(_pts([-0.9, -0.6, 0.9, -0.6, 0.9, 0.8, -0.9, 0.8]), UiTheme.color("paper"))
			_shape(_pts([-0.9, -0.6, 0.0, 0.2, 0.9, -0.6]), UiTheme.color("paper").darkened(0.08), false, false)
			_shape(_ring(0.0, 0.2, 0.26), UiTheme.color("berry"))
		"neighbours":
			for k in 2:
				var x := 0.34 if k == 0 else -0.34
				var shirt := UiTheme.color("cash_bar") if k == 0 else UiTheme.color("coin_bar")
				_shape(_pts([x - 0.46, 0.92, x - 0.36, 0.2, x + 0.36, 0.2, x + 0.46, 0.92]), shirt)
				_shape(_ring(x, -0.3, 0.32), UiTheme.color("skin"))
				var hair := PackedVector2Array()   # a cap of hair over the top half of the head
				for j in 9:
					var a := PI + PI * j / 8.0
					hair.append(_p(x + cos(a) * 0.34, -0.32 + sin(a) * 0.34))
				hair.append(_p(x + 0.3, -0.28))
				hair.append(_p(x - 0.3, -0.28))
				_shape(hair, UiTheme.color("wood_light").darkened(0.15 + 0.2 * k), false, false)
				for e in 2:
					_dot(_p(x - 0.11 + 0.22 * e, -0.16), 0.045, UiTheme.color("icon_outline"))
				_bow(_p(x, -0.12), _r * 0.13, 0.4, PI - 0.4, 8, UiTheme.color("icon_outline"), maxf(1.0, _s * 0.03), true)
		"gear":
			var teeth := PackedVector2Array()
			for k in 32:
				var a := TAU * (k / 32.0)
				var out := 0.95 if (k / 2) % 2 == 0 else 0.7
				teeth.append(_p(cos(a) * out, sin(a) * out))
			_shape(teeth, UiTheme.color("metal").darkened(0.15))
			_shape(_ring(0, 0, 0.3), light, false, false)
			_bow(_c, _r * 0.3, 0.0, TAU, ROUND, UiTheme.color("icon_outline"), maxf(1.2, _s * 0.05), true)


## Lets go of the glow's image at exit (Game: nothing held by a static outlives the renderer).
static func release_statics() -> void:
	_glow_tex = null
