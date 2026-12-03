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
const NODE := 34.0              # a tier's number on the road: its disc
const ROAD := 8.0               # the road's thickness
const LANE := 92.0              # the lane names' column
const ROSETTE := 84.0
const BREATHE := 1.06           # a reward to claim swells to this..
const BREATHE_TIME := 0.6       # ..and back, every this many seconds each way
const CLAIMED_FADE := 0.5
const WAITING_FADE := 0.7
const PREMIUM_TINT := 0.72      # a premium tile's face: gold, this far toward the paper


static func build(content: VBoxContainer, hud: FarmHud) -> void:
	content.add_child(_hero(hud))
	content.add_child(BookPanel.text(TranslationServer.translate("PASS_HOW"), UiTheme.CAPTION, BookPanel.SOFT))
	content.add_child(_track(hud))


## The hero card: the tier on a rosette, the season, the bar to the next tier, unlock (or unlocked).
static func _hero(hud: FarmHud) -> Control:
	var fp := Game.farm_pass
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.card_box("card_face"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("section_gap")))
	card.add_child(row)
	var rosette := Rosette.make(ROSETTE)
	var number := BookPanel.text(str(fp.reached()), UiTheme.TITLE)
	number.set_meta(&"title", true)
	number.add_theme_font_override("font", UiTheme.heavy())
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number.size = Vector2(ROSETTE, ROSETTE)
	rosette.add_child(number)
	row.add_child(UiKit.centered(rosette))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	row.add_child(col)
	var title := BookPanel.text(TranslationServer.translate(str(fp.theme().get("name", "PASS_THEME_HARVEST"))),
		UiTheme.HEADING)   # (heading size: the panel's own title is its one larger text)
	title.add_theme_font_override("font", UiTheme.heavy())
	col.add_child(title)
	var line := TranslationServer.translate("PASS_HERO_LINE") % [fp.reached(), fp.tiers(), FarmPass.days_left()]
	col.add_child(BookPanel.text(UiTheme.tidy(line), UiTheme.BODY, BookPanel.SOFT))
	var bar := UiKit.word_bar()
	if fp.reached() >= fp.tiers():
		UiKit.set_bar(bar, 1, 1, TranslationServer.translate("PASS_ALL_TIERS"))
	else:
		var into := fp.points % fp.tier_points()
		var to_next := TranslationServer.translate("PASS_BAR") % [UiTheme.number(into), UiTheme.number(fp.tier_points()),
			fp.reached() + 1]
		UiKit.set_bar(bar, into, fp.tier_points(), UiTheme.tidy(to_next))
	col.add_child(bar)
	if fp.premium:
		col.add_child(BookPanel.text(TranslationServer.translate("PASS_PREMIUM_ON"), UiTheme.BODY, BookPanel.GOOD))
	else:
		var buy := UiKit.primary(Button.new())
		buy.text = UiTheme.tidy(TranslationServer.translate("PASS_UNLOCK") % int(fp.data.get("premium_gems", 0)))
		buy.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		buy.disabled = Game.gems < int(fp.data.get("premium_gems", 0))
		buy.pressed.connect(func() -> void:
			if Game.farm_pass.buy_premium():
				Feedback.moment("level_up_soft")
				hud.refresh_panels())
		col.add_child(buy)
	return card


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


static func _lane_name(words: String, tall: float, colour: Color) -> Label:
	var name := BookPanel.text(words, UiTheme.CAPTION, colour)
	name.add_theme_font_override("font", UiTheme.heavy())
	name.custom_minimum_size = Vector2(LANE, tall)
	name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return name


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
	var wide := TILE * (GRAND if grand else 1.0) + UiTheme.size("hud_gap") * 1.5
	piece.custom_minimum_size = Vector2(wide, NODE + 8.0)
	piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var reached := t <= fp.reached()
	var into := clampf(float(fp.points % fp.tier_points()) / fp.tier_points(), 0.0, 1.0) if t == fp.reached() + 1 \
		else (1.0 if reached else 0.0)
	var number := str(t)
	piece.draw.connect(func() -> void:
		var mid := piece.size / 2.0
		var track := UiTheme.color("track")
		var fill := UiTheme.color("accent")
		piece.draw_rect(Rect2(0, mid.y - ROAD / 2.0, piece.size.x, ROAD), track)
		if reached:
			piece.draw_rect(Rect2(0, mid.y - ROAD / 2.0, piece.size.x, ROAD), fill)
		elif into > 0.0:   # (the way to the next tier, as far as its points have come)
			piece.draw_rect(Rect2(0, mid.y - ROAD / 2.0, mid.x * into, ROAD), fill)
		piece.draw_circle(mid, NODE / 2.0, UiTheme.color("glow_gold") if reached else UiTheme.color("paper"))
		piece.draw_arc(mid, NODE / 2.0, 0.0, TAU, 32, UiTheme.color("frame"), 2.0, true)
		var font := UiTheme.heavy()
		var px := UiTheme.text_px("font_tab")
		var w := font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		piece.draw_string(font, mid + Vector2(-w / 2.0, px * 0.36), number, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
			UiTheme.color("ink")))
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
	if premium:
		face.bg_color = UiTheme.color("glow_gold").lerp(UiTheme.color("paper"), PREMIUM_TINT)
		face.border_color = UiTheme.color("glow_gold")
		face.set_border_width_all(2)
	if ready:
		face.border_color = UiTheme.color("accent")
		face.set_border_width_all(3)
		face.shadow_color = Color(UiTheme.color("accent"), 0.55)
		face.shadow_size = 8
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, face)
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
