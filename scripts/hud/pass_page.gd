class_name PassPage
extends RefCounted
## The Farm Pass as its own page (owner, 3-4 Dec: its own door on the HUD; 4 Dec: calm, "the vine is the track"):
## a stage under the farm's live sky (SkyBand, the page's one moving thing) with still hills, in the book's own
## frame (no frame of its own):
## - the head, one line: the season's name and days left (the points to the next tier small under it), the one
##   main action (Premium, its perks behind an i) or that it is on, and the grand prize, small, on a soft glow;
## - the vine (PassTrack): a branch and a flower a tier, premium rewards above it, free ones below;
## - after the last tier, the bonus chest's bar and its Open.
## Every rule is FarmPass's; this only shows it.

const STAGE_PAD := 18.0         # the stage's padding (px at the game's scale)
const RADIUS := 18.0            # the stage's corners
const PRIZE := 72.0             # the grand prize's picture
const HILL_TOP := 0.42          # the far hills' top, as a share of the stage's height
const HILL_NEAR := 0.5
const SKY_BASE := 110.0         # the stage's sun and clouds sized as on a strip this tall (px)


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
	room.set_content_margin_all(STAGE_PAD)
	stage.add_theme_stylebox_override("panel", room)
	content.add_child(stage)
	var sky := SkyBand.add_to(stage, RADIUS, func() -> float: return stage.size.y)
	(sky.material as ShaderMaterial).set_shader_parameter("base_px", SKY_BASE)   # (a strip's sun: calm behind words)
	_quiet_header_sky(hud, content)
	stage.add_child(_hills())
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", int(UiTheme.size("section_gap")))
	stage.add_child(inner)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", int(UiTheme.size("section_gap")))
	inner.add_child(head)
	var season := _season()
	season.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(season)
	head.add_child(_premium(hud))
	head.add_child(_prize())
	inner.add_child(PassTrack.road(hud))
	if fp.reached() >= fp.tiers():
		inner.add_child(_bonus_row(hud))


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
	var out := STAGE_PAD   # (to the stage's edge, out past its padding)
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


## The season: its name, the days left on a small chip, and the points to the next tier under it.
static func _season() -> Control:
	var fp := Game.farm_pass
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	col.add_child(row)
	var title := BookPanel.text(TranslationServer.translate(str(fp.theme().get("name", "PASS_THEME_HARVEST"))),
		UiTheme.TITLE, UiTheme.color("paper"))
	title.add_theme_font_override("font", UiTheme.heavy())
	title.add_theme_color_override("font_outline_color", UiTheme.color("pass_wood"))
	title.add_theme_constant_override("outline_size", 8)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.set_meta(&"title", true)
	row.add_child(title)
	var chip := UiKit.title_plate()
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var days := BookPanel.text(UiTheme.tidy(TranslationServer.translate("PASS_DAYS") % FarmPass.days_left()),
		UiTheme.CAPTION)
	days.add_theme_font_override("font", UiTheme.bold())
	days.autowrap_mode = TextServer.AUTOWRAP_OFF
	chip.add_child(days)
	row.add_child(chip)
	var line: String = TranslationServer.translate("PASS_ALL_TIERS") if fp.reached() >= fp.tiers() \
		else TranslationServer.translate("PASS_BAR") % [UiTheme.number(fp.points % fp.tier_points()),
			UiTheme.number(fp.tier_points()), fp.reached() + 1]
	var says := BookPanel.text(UiTheme.tidy(line), UiTheme.CAPTION, UiTheme.color("paper"))
	says.add_theme_color_override("font_outline_color", UiTheme.color("pass_wood"))
	says.add_theme_constant_override("outline_size", 5)
	says.autowrap_mode = TextServer.AUTOWRAP_OFF
	col.add_child(says)
	return col


## Premium: the one main action (its perks behind an i), or once bought a gold chip that says it is on.
static func _premium(hud: FarmHud) -> Control:
	var fp := Game.farm_pass
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not fp.premium:
		var buy := UiKit.primary(Button.new())
		buy.text = UiTheme.tidy(TranslationServer.translate("PASS_UNLOCK") % int(fp.data.get("premium_gems", 0)))
		buy.disabled = Game.gems < int(fp.data.get("premium_gems", 0))
		buy.pressed.connect(func() -> void:
			if Game.farm_pass.buy_premium():
				Feedback.moment("level_up_soft")
				hud.refresh_panels())
		row.add_child(buy)
	else:
		var on := UiKit.title_plate()
		var words := BookPanel.text(TranslationServer.translate("PASS_PREMIUM_ON"), UiTheme.BODY,
			UiTheme.color("pass_wood"))
		words.add_theme_font_override("font", UiTheme.heavy())
		words.autowrap_mode = TextServer.AUTOWRAP_OFF
		on.add_child(words)
		row.add_child(on)
	row.add_child(BookPanel.more_button(PackedStringArray([TranslationServer.translate(
		"PASS_PERKS_ON" if fp.premium else "PASS_PERKS")])))
	return row


## The grand prize, small: its picture on a soft gold glow and what it is.
static func _prize() -> Control:
	var fp := Game.farm_pass
	var item := str(fp.reward_of(fp.tiers(), true).get("item", ""))
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	if item == "" or not Game.items.has(item):
		return col
	var pic := TextureRect.new()
	pic.texture = ItemIcons.of(item)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2.ONE * PRIZE
	var glow := CenterContainer.new()   # (behind it: a soft gold glow)
	glow.draw.connect(func() -> void:
		for k in 4:
			glow.draw_circle(glow.size / 2.0, PRIZE * (0.62 - k * 0.1), Color(UiTheme.color("pass_gold_light"), 0.16)))
	glow.add_child(pic)
	col.add_child(glow)
	var animal := str(Game.item_data(item).get("kind", "")) == "animal"
	var name := Game.name_of(item)
	var says := BookPanel.text(UiTheme.tidy(TranslationServer.translate("PASS_BABY") % name if animal else name),
		UiTheme.CAPTION, UiTheme.color("paper"))
	says.add_theme_font_override("font", UiTheme.heavy())
	says.add_theme_color_override("font_outline_color", UiTheme.color("pass_wood"))
	says.add_theme_constant_override("outline_size", 5)
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	says.autowrap_mode = TextServer.AUTOWRAP_OFF
	col.add_child(says)
	return col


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
