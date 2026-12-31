class_name PlayerBadge
extends Button
## The farmer's picture at the top left with the level round it (the owner's pick, 31 Dec): the green ring is how far
## to the next level, the star the level itself, VIP a small tag under it. A tap opens the farm hub; held, it says the
## XP in numbers. Our own touch: it took the place of FarmVille's XP bar and the player's card.

const RING := 0.085       # the ring's width, of the badge's
const FACE := 0.80        # the picture's size, of the badge's
const STAR := 0.52        # the star's size, of the badge's..
const STAR_AT := Vector2(0.90, 0.80)   # ..and its middle
const STAR_LABEL := 0.62  # the widest the level's number may be, of the star
const LEVEL_OUTLINE := 5
const POINTS := 64
const VIP_AT := 0.98      # the VIP tag's middle, down the badge

## How far to the next level, 0 to 1.
var ratio := 0.0: set = _set_ratio
var level := 1: set = _set_level
## The XP so far and to go, said when it is held.
var numbers := "": set = _set_numbers

var _side := 0.0
var _face_key := ""
var _over: Control   # (the star, over the picture)
var _vip: Label


func _init() -> void:
	name = "PlayerBadge"   # not-ui (a node's name)
	focus_mode = Control.FOCUS_NONE
	_side = UiTheme.size("player_badge")
	custom_minimum_size = Vector2(_side * (STAR_AT.x + STAR * 0.5), _side * (STAR_AT.y + STAR * 0.5))
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_over = Control.new()
	_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_star)
	add_child(_over)
	UiKit.long_press_name(self, "")
	UiFx.press_bounce(self)


## The picture and frame the player wears, and VIP's level (0: no tag). Made again only when one has changed.
func show_player(vip: int) -> void:
	var key := "%s|%s" % [Game.player.look.get("body", ""), HudHub.frame_now().get("id", "")]
	if key != _face_key:
		_face_key = key
		var old := get_node_or_null("Face")   # not-ui (a node's name)
		if old != null:
			remove_child(old)
			old.queue_free()
		var px := _side * FACE
		var face := HudHub.framed(px, HudHub.frame_now())
		face.name = "Face"   # not-ui
		add_child(face)
		move_child(face, 0)
		face.position = Vector2.ONE * (_side - px) / 2.0
		face.size = Vector2(px, px)
	if vip > 0 and _vip == null:
		_vip = UiKit.vip_tag()
		add_child(_vip)
	if _vip != null:
		_vip.visible = vip > 0
		_vip.text = UiTheme.tidy(tr("PLAYER_VIP") % vip)
		_vip.reset_size()
		_vip.position = Vector2(0.0, _side * VIP_AT - _vip.size.y * 0.5)


## Where the star's middle is (what a reward of XP flies to).
func star_centre() -> Vector2:
	return STAR_AT * _side


func _set_ratio(v: float) -> void:
	ratio = clampf(v, 0.0, 1.0)
	queue_redraw()


func _set_level(v: int) -> void:
	level = v
	_over.queue_redraw()


func _set_numbers(v: String) -> void:
	numbers = v
	tooltip_text = v


func _draw() -> void:
	var c := Vector2.ONE * _side / 2.0
	var wide := _side * RING
	draw_circle(c, _side * 0.5, UiTheme.color("frame"), true, -1.0, true)
	draw_arc(c, _side * 0.5 - wide * 0.8, 0.0, TAU, POINTS, UiTheme.color("track"), wide, true)
	if ratio > 0.0:
		draw_arc(c, _side * 0.5 - wide * 0.8, -PI / 2.0, -PI / 2.0 + TAU * ratio, POINTS, UiTheme.color("xp_fill"),
			wide, true)


func _draw_star() -> void:
	var c := star_centre()
	var px := _side * STAR
	var art := UiSvg.of("star", px)
	if art != null:
		_over.draw_texture_rect(art, Rect2(c - Vector2.ONE * px / 2.0, Vector2.ONE * px), false)
	var font := UiTheme.bold()
	var fs := int(UiTheme.size("font_star"))
	var words := str(level)
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if wide > px * STAR_LABEL:   # (a long level, 104, is set smaller to stay on the star)
		fs = maxi(int(fs * px * STAR_LABEL / wide), 8)
		wide = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at := c + Vector2(-wide / 2.0, fs * 0.42)
	_over.draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, LEVEL_OUTLINE,
		UiTheme.color("icon_outline"))
	_over.draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
