class_name PassTrack
extends RefCounted
## The Farm Pass page (owner, 3 Dec: "a well established system, should not be hard to copy"), laid out as the
## season passes of Hay Day, Township and Clash are:
## - a hero card: the season's name and days left, the tier reached on a prize rosette, a bar of the points to
##   the next tier, and the one main action (unlock the premium track) or that it is unlocked;
## - the track: tiers along a road that scrolls sideways, the premium reward above the road on gold, the free one
##   under it; the road is filled up to the tier reached and each tier's number sits on it; a reward to claim
##   glows and breathes, a claimed one is ticked and faded, a premium one not yet unlocked carries a lock, one not
##   reached yet waits dimmed; the last tier is the grand prize, wider; it opens at the first reward to claim (or
##   the tier reached).
## Every rule is FarmPass's; this only shows it and claims through it.

const TILE := 76.0              # a reward's tile (px at the game's scale)
const GRAND := 1.5              # the last tier's tile, of a tile's width
const NODE := 42.0              # a tier's signpost on the road
const ROAD := 10.0              # the road's half thickness
const POST := 6.0               # a signpost's post
const LANE := 110.0             # the lane names' column
const BAND_PAD := 3.0           # the lanes' bands stand out past their tiles this many half gaps
const SPACE := 3.0              # room between tiers, in gaps (UiTheme hud_gap)
const SHINE := 0.32             # a premium tile's light band, its share of the tile's height
const BREATHE := 1.06           # a reward to claim swells to this..
const BREATHE_TIME := 0.6       # ..and back, every this many seconds each way
const CLAIMED_FADE := 0.5
const WAITING_FADE := 0.7
const PREMIUM_TINT := 0.35      # a premium tile's face: gold, this far toward the paper


## The road with its lanes (the Pass page's middle: PassPage).
static func road(hud: FarmHud) -> Control:
	return _track(hud)


## The track: the lanes' names, then a column a tier (premium above the road, the tier on it, free under it).
static func _track(hud: FarmHud) -> Control:
	var fp := Game.farm_pass
	var outer := HBoxContainer.new()
	outer.add_theme_constant_override("separation", 0)
	var lanes := VBoxContainer.new()
	lanes.custom_minimum_size.x = LANE
	lanes.add_theme_constant_override("separation", 0)
	var gold := UiTheme.color("glow_gold").darkened(0.35)
	lanes.add_child(_lane_name(TranslationServer.translate("PASS_LANE_PREMIUM"), TILE, gold))
	lanes.add_child(_lane_name("", NODE + 8.0, BookPanel.SOFT))
	lanes.add_child(_lane_name(TranslationServer.translate("PASS_LANE_FREE"), TILE, BookPanel.SOFT))
	outer.add_child(lanes)
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size.y = TILE * 2.0 + NODE + 8.0 + UiTheme.size("hud_gap") * 3.0
	outer.add_child(scroll)
	var road := HBoxContainer.new()
	road.add_theme_constant_override("separation", 0)
	scroll.add_child(road)
	road.draw.connect(func() -> void:   # (the lanes' bands under the tiles: velvet for premium, paper for free)
		var gap := UiTheme.size("hud_gap") * 0.5
		var pad := gap * BAND_PAD
		road.draw_style_box(_band(true), Rect2(0, -pad * 0.5, road.size.x, TILE + pad))
		var free_top := TILE + gap * 2.0 + NODE + 8.0
		road.draw_style_box(_band(false), Rect2(0, free_top - pad * 0.5, road.size.x, TILE + pad)))
	var focus: Control = null
	for t in range(1, fp.tiers() + 1):
		var column := _column(t, hud)
		road.add_child(column)
		if focus == null and (fp.can_claim(t, false) or fp.can_claim(t, true)):
			focus = column
	if focus == null and road.get_child_count() > 0:
		focus = road.get_child(clampi(fp.reached() - 1, 0, road.get_child_count() - 1))
	var keep := focus
	scroll.ready.connect(func() -> void:   # (opened where there is something to do, a tier before it in view)
		await scroll.get_tree().process_frame
		if is_instance_valid(keep):
			scroll.scroll_horizontal = int(maxf(0.0, keep.position.x - TILE)), CONNECT_ONE_SHOT)
	return outer


static func _lane_name(words: String, tall: float, colour: Color) -> Control:
	var room := CenterContainer.new()
	room.custom_minimum_size = Vector2(LANE, tall)
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if words == "":
		return room
	var pill := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	var gold := colour != BookPanel.SOFT
	sb.bg_color = UiTheme.color("pass_gold") if gold else UiTheme.color("paper")
	sb.border_color = UiTheme.color("pass_gold").darkened(0.35) if gold else UiTheme.color("pass_wood_light")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(int(tall))
	sb.content_margin_left = UiTheme.size("tab_pad") * 0.7
	sb.content_margin_right = UiTheme.size("tab_pad") * 0.7
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	pill.add_theme_stylebox_override("panel", sb)
	var name := BookPanel.text(words, UiTheme.CAPTION, UiTheme.color("ink"))
	name.add_theme_font_override("font", UiTheme.heavy())
	name.autowrap_mode = TextServer.AUTOWRAP_OFF
	pill.add_child(name)
	room.add_child(pill)
	return room


static func _column(t: int, hud: FarmHud) -> Control:
	var fp := Game.farm_pass
	var grand := t == fp.tiers()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") * 0.5))
	col.add_child(UiKit.centered(_tile(t, true, grand, hud)))
	col.add_child(_road_piece(t, grand))
	col.add_child(UiKit.centered(_tile(t, false, grand, hud)))
	return col


## The road under a tier: filled up to the tier reached, its number on a disc (gold once reached).
static func _road_piece(t: int, grand: bool) -> Control:
	var fp := Game.farm_pass
	var piece := Control.new()
	var wide := TILE * (GRAND if grand else 1.0) + UiTheme.size("hud_gap") * SPACE
	piece.custom_minimum_size = Vector2(wide, NODE + 8.0)
	piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var reached := t <= fp.reached()
	var into := clampf(float(fp.points % fp.tier_points()) / fp.tier_points(), 0.0, 1.0) if t == fp.reached() + 1 \
		else (1.0 if reached else 0.0)
	var number := str(t)
	piece.draw.connect(func() -> void:   # (a dirt road, a signpost a tier: wood once reached, grey ahead)
		var mid := piece.size / 2.0
		piece.draw_rect(Rect2(0, mid.y - ROAD, piece.size.x, ROAD * 2.0), UiTheme.color("pass_road"))
		var wood := UiTheme.color("pass_wood_light") if reached else UiTheme.color("tile_locked")
		piece.draw_rect(Rect2(mid.x - POST / 2.0, mid.y - NODE * 0.1, POST, NODE * 0.6), wood.darkened(0.3))
		var board := Rect2(mid - Vector2(NODE * 0.75, NODE * 0.5), Vector2(NODE * 1.5, NODE * 0.8))
		var sb := StyleBoxFlat.new()
		sb.bg_color = wood
		sb.border_color = wood.darkened(0.45)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(int(NODE * 0.15))
		piece.draw_style_box(sb, board)
		if t == fp.reached() and t < fp.tiers():   # (where the farm stands: a glowing ring round its post)
			var glow := UiTheme.color("pass_gold_light")
			piece.draw_circle(board.get_center(), NODE * 1.0, Color(glow, 0.25))
			piece.draw_arc(board.get_center(), NODE * 1.0, 0.0, TAU, 48, glow, 4.0, true)
		elif into > 0.0:
			piece.draw_rect(Rect2(board.position.x, board.end.y + 2.0, board.size.x * into, 3.0), UiTheme.color("accent"))
		var font := UiTheme.heavy()
		var px := UiTheme.font(UiTheme.HEADING)
		var w := font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		piece.draw_string(font, board.get_center() + Vector2(-w / 2.0, px * 0.36), number, HORIZONTAL_ALIGNMENT_LEFT,
			-1, px, UiTheme.color("ink")))
	return piece


## A tier's reward on its lane: what it gives, how it stands (to claim, claimed, locked, waiting), claimed on a tap.
static func _tile(t: int, premium: bool, grand: bool, hud: FarmHud) -> Control:
	var fp := Game.farm_pass
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(TILE * (GRAND if grand else 1.0), TILE)
	var claimed := (fp.claimed_premium if premium else fp.claimed_free).has(t)
	var ready := fp.can_claim(t, premium)
	var face := UiKit.card_box("count_tile" if t <= fp.reached() else "tile_locked")
	if premium:   # (gold, a darker gold edge: the premium lane's own)
		face.bg_color = UiTheme.color("pass_gold").lerp(UiTheme.color("paper"), PREMIUM_TINT)
		face.border_color = UiTheme.color("pass_gold").darkened(0.3)
		face.set_border_width_all(3)
	else:
		face.border_color = UiTheme.color("pass_wood_light")
		face.set_border_width_all(2)
	if ready:   # (to claim: a warm gold glow, not a lane of green outlines)
		face.border_color = UiTheme.color("pass_gold_light") if premium else UiTheme.color("pass_gold")
		face.shadow_color = Color(UiTheme.color("pass_gold_light"), 0.6)
		face.shadow_size = 6
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, face)
	if premium:   # (its shine: a soft light band across its top)
		b.draw.connect(func() -> void:
			var inset := 4.0
			b.draw_rect(Rect2(inset, inset, b.size.x - inset * 2.0, b.size.y * SHINE), Color(1, 1, 1, 0.22)))
	b.add_child(HudGoals._tier_face(fp.reward_of(t, premium)))
	if grand:
		var tag := BookPanel.text(TranslationServer.translate("PASS_GRAND"), UiTheme.CAPTION,
			UiTheme.color("glow_gold").darkened(0.4))
		tag.add_theme_font_override("font", UiTheme.heavy())
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tag)
	if claimed:
		var tick := BookPanel.text(TranslationServer.translate("LOGIN_TICK"), UiTheme.HEADING, UiTheme.color("done"))
		tick.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tick.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tick)
	elif premium and not fp.premium:
		var lock := UiIcon.make("lock", TILE * 0.3)
		lock.position = Vector2(b.custom_minimum_size.x - lock.custom_minimum_size.x - 4, 4)
		b.add_child(lock)
	b.modulate.a = CLAIMED_FADE if claimed else (1.0 if t <= fp.reached() or ready else WAITING_FADE)
	b.disabled = not ready
	if ready:   # (a reward waiting breathes, as today's gift does on the login board)
		b.pivot_offset = b.custom_minimum_size / 2.0
		b.ready.connect(func() -> void:
			var pulse := b.create_tween().set_loops()
			pulse.tween_property(b, "scale", Vector2.ONE * BREATHE, BREATHE_TIME).set_trans(Tween.TRANS_SINE)
			pulse.tween_property(b, "scale", Vector2.ONE, BREATHE_TIME).set_trans(Tween.TRANS_SINE), CONNECT_ONE_SHOT)
	b.pressed.connect(func() -> void:
		var got := Game.farm_pass.claim(t, premium)
		if not got.is_empty():
			Game.tell({"big": grand, "picture": str(got.get("item", "ui:ribbon")),
				"title": TranslationServer.translate("PASS_TIER") % t, "gains": got})
			hud.refresh_panels())
	return b


## A lane's band: velvet with a gold edge for premium, paper for free.
static func _band(premium: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiTheme.color("pass_velvet") if premium else Color(UiTheme.color("paper"), 0.9)
	sb.border_color = UiTheme.color("pass_gold") if premium else UiTheme.color("pass_wood_light")
	sb.set_border_width_all(3 if premium else 2)
	sb.set_corner_radius_all(int(UiTheme.size("button_radius")))
	return sb
