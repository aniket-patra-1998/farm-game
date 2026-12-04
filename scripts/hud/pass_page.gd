class_name PassPage
extends RefCounted
## The Farm Pass as its own page (owner, 3-4 Dec: its own door on the HUD, not a tab of the quests; the country
## road, look A): a stage under the farm's live sky (SkyBand) with hills, in a living frame (PassFrame):
## - the head: the season on a ribbon card (its name, the tier, the days left, the bar to the next tier), the
##   one main action (Premium) or, once bought, what premium gives this month, and the grand prize in its own
##   velvet case with slow rays behind it;
## - the road (PassTrack): premium rewards on a velvet band above it, free ones on paper below, a signpost a tier;
## - after the last tier, the bonus chest's bar and its Open.
## Every rule is FarmPass's; this only shows it.

const STAGE_PAD := 1.6          # the stage's padding, in frame widths (the frame stands over its edge)
const CASE := Vector2(220.0, 150.0)   # the grand prize's case (px at the game's scale)
const PRIZE := 84.0             # the prize's picture in it
const RAYS := 12
const RAY_TIME := 40.0          # seconds for the rays to turn once
const HILL_TOP := 0.42          # the far hills' top, as a share of the stage's height
const HILL_NEAR := 0.5
const PERKS_WIDE := 300.0
const SKY_BASE := 110.0         # the stage's sun and clouds sized as on a strip this tall (px)
const TAIL := 26.0              # the season card's ribbon tails
const STITCH := 7.0             # its stitched line, in from its edge
const RIBBON_WIDE := 400.0      # the season's card       # the premium words' width (px at the game's scale)


static func open(hud: FarmHud) -> void:
	hud.book.open_panel(TranslationServer.translate("GOALS_PASS"), func(content: VBoxContainer) -> void:
		build(content, hud))


static func build(content: VBoxContainer, hud: FarmHud) -> void:
	var fp := Game.farm_pass
	fp.turn()
	if not fp.open():
		content.add_child(BookPanel.info(TranslationServer.translate("PASS_LOCKED") % int(fp.data.get("level", 1)),
			TranslationServer.translate("GOALS_NONE_INFO"), UiTheme.BODY, BookPanel.SOFT))
		return
	var stage := PanelContainer.new()
	var room := StyleBoxEmpty.new()
	room.set_content_margin_all(PassFrame.EDGE * STAGE_PAD)
	stage.add_theme_stylebox_override("panel", room)
	content.add_child(stage)
	var sky := SkyBand.add_to(stage, PassFrame.RADIUS, func() -> float: return stage.size.y)
	(sky.material as ShaderMaterial).set_shader_parameter("base_px", SKY_BASE)   # (a strip's sun: calm behind words)
	_quiet_header_sky(hud, content)
	stage.add_child(_hills())
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", int(UiTheme.size("section_gap")))
	stage.add_child(inner)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", int(UiTheme.size("section_gap")))
	inner.add_child(head)
	head.add_child(_ribbon_card())
	var middle := _premium_card(hud)
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(middle)
	head.add_child(_prize_case())
	inner.add_child(PassTrack.road(hud))
	if fp.reached() >= fp.tiers():
		inner.add_child(_bonus_row(hud))
	var steps: Array[float] = []
	var every := int((fp.data.get("milestones", {}) as Dictionary).get("every", 5))
	for t in range(every, fp.tiers() + 1, maxi(every, 1)):
		steps.append(float(t) / fp.tiers())
	stage.add_child(PassFrame.make(fp.premium, float(fp.reached()) / fp.tiers(), steps, Game.season(),
		PassFrame.EDGE * STAGE_PAD))   # (the frame hugs the stage's edge, out past its padding)


## The page has its own sky: the book's strip over its title is hidden while it shows (one sky, not two).
static func _quiet_header_sky(hud: FarmHud, content: Control) -> void:
	var panel := hud.book.get("_panel") as Control
	if panel == null or not panel.has_meta(SkyBand.META):
		return
	var band := panel.get_meta(SkyBand.META) as CanvasItem
	band.visible = false
	content.tree_exiting.connect(func() -> void:
		if is_instance_valid(band):
			band.visible = true)


## Two rolling hills under the sky, the far one paler (drawn: no picture to load).
static func _hills() -> Control:
	var hills := Control.new()
	hills.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var out := PassFrame.EDGE * STAGE_PAD   # (to the stage's edge, out past its padding)
	hills.draw.connect(func() -> void:
		var s := hills.size + Vector2.ONE * out
		for k in 2:
			var top := s.y * (HILL_TOP if k == 0 else HILL_NEAR)
			var pts := PackedVector2Array()
			for i in 25:
				var x := s.x * i / 24.0 - out
				pts.append(Vector2(x, top + sin(i * 0.55 + k * 1.7) * s.y * 0.03))
			pts.append(Vector2(s.x - out, s.y))
			pts.append(Vector2(-out, s.y))
			hills.draw_colored_polygon(pts, UiTheme.color("pass_hill_far" if k == 0 else "pass_hill")))
	return hills


## The season on a ribbon card: its name, the tier and days left, the bar to the next tier.
static func _ribbon_card() -> Control:
	var fp := Game.farm_pass
	var card := PanelContainer.new()
	card.custom_minimum_size.x = RIBBON_WIDE   # (its words wrap: they need a width of their own)
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var face := UiKit.card_box("card_face")
	face.border_color = UiTheme.color("pass_gold")
	face.set_border_width_all(3)
	face.set_content_margin_all(STITCH * 2.4)
	card.add_theme_stylebox_override("panel", face)
	card.draw.connect(func() -> void:   # (a cloth ribbon: tails out past both ends, a stitched line inside)
		var h := card.size.y
		var tail := UiTheme.color("pass_velvet")
		for side in [-1.0, 1.0]:
			var x := 0.0 if side < 0.0 else card.size.x
			card.draw_colored_polygon(PackedVector2Array([Vector2(x, h * 0.2), Vector2(x + side * TAIL, h * 0.2),
				Vector2(x + side * TAIL * 0.55, h * 0.5), Vector2(x + side * TAIL, h * 0.8), Vector2(x, h * 0.8)]), tail)
		var r := Rect2(Vector2.ONE * STITCH, card.size - Vector2.ONE * STITCH * 2.0)
		for e: Array in [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.end.x, r.position.y), r.end],
				[r.end, Vector2(r.position.x, r.end.y)], [Vector2(r.position.x, r.end.y), r.position]]:
			card.draw_dashed_line(e[0], e[1], UiTheme.color("pass_gold"), 1.5, 6.0))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") * 0.5))
	card.add_child(col)
	var title := BookPanel.text(TranslationServer.translate(str(fp.theme().get("name", "PASS_THEME_HARVEST"))),
		UiTheme.TITLE)
	title.add_theme_font_override("font", UiTheme.heavy())
	title.set_meta(&"title", true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var line := TranslationServer.translate("PASS_HERO_LINE") % [fp.reached(), fp.tiers(), FarmPass.days_left()]
	var says := BookPanel.text(UiTheme.tidy(line), UiTheme.BODY, UiTheme.color("pass_velvet"))
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(says)
	var bar := UiKit.word_bar()
	if fp.reached() >= fp.tiers():
		UiKit.set_bar(bar, 1, 1, TranslationServer.translate("PASS_ALL_TIERS"))
	else:
		var into := fp.points % fp.tier_points()
		UiKit.set_bar(bar, into, fp.tier_points(), UiTheme.tidy(TranslationServer.translate("PASS_BAR")
			% [UiTheme.number(into), UiTheme.number(fp.tier_points()), fp.reached() + 1]))
	col.add_child(bar)
	return card


## Premium: the one main action, or once bought, what it gives this month.
static func _premium_card(hud: FarmHud) -> Control:
	var fp := Game.farm_pass
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	if not fp.premium:
		var buy := UiKit.primary(Button.new())
		buy.text = UiTheme.tidy(TranslationServer.translate("PASS_UNLOCK") % int(fp.data.get("premium_gems", 0)))
		buy.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		buy.disabled = Game.gems < int(fp.data.get("premium_gems", 0))
		buy.pressed.connect(func() -> void:
			if Game.farm_pass.buy_premium():
				Feedback.moment("level_up_soft")
				hud.refresh_panels())
		box.add_child(buy)
	var perks := BookPanel.text(TranslationServer.translate("PASS_PERKS") if not fp.premium
		else TranslationServer.translate("PASS_PERKS_ON"), UiTheme.BODY, UiTheme.color("ink"))
	perks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	perks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	perks.custom_minimum_size.x = PERKS_WIDE   # (a wrapped line with no width of its own stands one word a line)
	var plate := UiKit.title_plate()
	plate.add_child(perks)
	box.add_child(plate)
	return box


## The grand prize in its own velvet case, gold edged, slow rays turning behind it.
static func _prize_case() -> Control:
	var fp := Game.farm_pass
	var r := fp.reward_of(fp.tiers(), true)
	var item := str(r.get("item", ""))
	var case := PanelContainer.new()
	case.custom_minimum_size = CASE
	var face := StyleBoxFlat.new()
	face.bg_color = UiTheme.color("pass_velvet")
	face.border_color = UiTheme.color("pass_gold")
	face.set_border_width_all(3)
	face.set_corner_radius_all(int(UiTheme.size("button_radius")))
	face.shadow_color = Color(UiTheme.color("frame"), 0.35)
	face.shadow_size = 6
	case.add_theme_stylebox_override("panel", face)
	var rays := Control.new()
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rays.draw.connect(func() -> void:
		var c := rays.size / 2.0
		var reach := rays.size.length() * 0.6
		for k in RAYS:
			var a := k * TAU / RAYS
			rays.draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - 0.1) * reach,
				c + Vector2.from_angle(a + 0.1) * reach]), Color(UiTheme.color("pass_gold_light"), 0.18)))
	rays.resized.connect(func() -> void: rays.pivot_offset = rays.size / 2.0)
	if not UiFx.calm():
		rays.ready.connect(func() -> void:
			var t := rays.create_tween().set_loops()
			t.tween_property(rays, "rotation", TAU, RAY_TIME).from(0.0), CONNECT_ONE_SHOT)
	rays.clip_contents = false
	case.add_child(rays)
	case.clip_contents = true
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	case.add_child(col)
	var tag := BookPanel.text(TranslationServer.translate("PASS_GRAND_AT") % fp.tiers(), UiTheme.CAPTION,
		UiTheme.color("pass_gold_light"))
	tag.add_theme_font_override("font", UiTheme.heavy())
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(tag)
	if item != "" and Game.items.has(item):
		var pic := TextureRect.new()
		pic.texture = ItemIcons.of(item)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2.ONE * PRIZE
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(pic)
		var animal := str(Game.item_data(item).get("kind", "")) == "animal"
		var name := Game.name_of(item)
		var says := BookPanel.text(UiTheme.tidy(TranslationServer.translate("PASS_BABY") % name if animal else name),
			UiTheme.BODY, UiTheme.color("pass_gold_light"))
		says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(says)
	return case


## After the last tier: the bonus chest, its bar and its Open.
static func _bonus_row(hud: FarmHud) -> Control:
	var fp := Game.farm_pass
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("section_gap")))
	row.add_child(UiIcon.make("gift", UiTheme.size("button_size")))
	var bar := UiKit.word_bar()
	var every := int((fp.data.get("bonus", {}) as Dictionary).get("every", 1))
	UiKit.set_bar(bar, fp.bonus_progress(), every, UiTheme.tidy(TranslationServer.translate("PASS_BONUS_BAR")
		% [UiTheme.number(fp.bonus_progress()), UiTheme.number(every)]))
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(bar)
	if fp.bonus_waiting() > 0:
		var go := UiKit.tappable(UiKit.primary(Button.new()))
		go.text = TranslationServer.translate("PASS_BONUS_OPEN") % fp.bonus_waiting()
		go.pressed.connect(func() -> void:
			var got := Game.farm_pass.claim_bonus()
			if not got.is_empty():
				Game.tell({"picture": "ui:gift", "title": TranslationServer.translate("PASS_BONUS"), "gains": got})
				hud.refresh_panels())
		row.add_child(go)
	return row
