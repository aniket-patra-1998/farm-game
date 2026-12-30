class_name PassPage
extends RefCounted
## The Farm Pass as its own page (owner, 9 Dec: "professional, simple yet sophisticated"; his pick: the design
## "Farm Pass redesign", laid out for a phone's big type): plain paper in the book's own frame, navy and gold,
## no scenery. The season's name stands in the title.
## - on top, two cards: where the farm stands (its tier on a medal, the bar to the next one) and Premium (what
##   it gives in a line, and its price on the page's one gold button, or that it is on);
## - the track (PassTrack): premium rewards over one rail of numbered tiers, free ones under it, the days left
##   by the rail; the grand prize stands at its right, always in view;
## - a foot: everything waiting claimed at once, what becomes of what is left (after the last tier, the bonus
##   chest's bar and its Open instead), and the way to the quests, where points come from.
## Every rule is FarmPass's; this only shows it. What holds words is sized from its type (a phone's is big).

const GAP := 12.0               # between the page's cards, side by side (px at the game's scale)
const ROW_GAP := 8.0            # between its rows
const TIGHT := -4               # two lines of words in a card sit this close (their type's own room is plenty)
const PAD := 12.0               # a card's padding
const SNUG := 8.0               # ..and over and under the Premium card's words
const RADIUS := 16              # a card's corners
const EDGE := 2                 # a card's line
const LINE_GAP := 4             # between a card's lines of words
const MEDAL_FIT := 1.6          # the tier's medal, against its two lines of type together
const MEDAL_RING := 5.0         # its gold ring
const CAP := 0.8                # a line of type's capitals, of its size (the medal's words are placed by it)
const BAR_WIDE := 220.0         # the bar to the next tier, at least
const PRIZE := 72.0             # the grand prize's picture
const PRIZE_WIDE := 150.0       # its card's words, at least
const PILL_PAD := 10.0          # a pill's room left and right of its words
const CLAIM_ALL_FROM := 2       # "Claim all" shows from this many rewards waiting (one is its own tap)
const PRESSED := 0.12           # a button of the page's own darkens this much held down


static func open(hud: FarmHud) -> void:
	var fp := Game.farm_pass
	var title := str(TranslationServer.translate("GOALS_PASS"))
	if fp.open():
		title = TranslationServer.translate("PASS_TITLE") % [title,
			TranslationServer.translate(str(fp.theme().get("name", "PASS_THEME_HARVEST")))]
	PassTrack.start_where_due()
	hud.book.open_panel(title, func(content: VBoxContainer) -> void: build(content, hud))


static func build(content: VBoxContainer, hud: FarmHud) -> void:
	var fp := Game.farm_pass
	fp.turn()
	if not fp.open():
		content.add_child(BookPanel.info(TranslationServer.translate("PASS_LOCKED") % int(fp.data.get("level", 1)),
			TranslationServer.translate("GOALS_NONE_INFO"), UiTheme.BODY, BookPanel.SOFT))
		return
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", int(ROW_GAP))
	content.add_child(page)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", int(GAP))
	page.add_child(top)
	top.add_child(_progress())
	var premium := _premium(hud)
	premium.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(premium)
	var middle := HBoxContainer.new()
	middle.add_theme_constant_override("separation", int(GAP))
	page.add_child(middle)
	var road := PassTrack.road(hud)
	road.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_child(road)
	middle.add_child(_prize())
	page.add_child(_foot(hud))


## A card of the page: `face` with a thin `edge`.
static func card(face: Color, edge: Color) -> PanelContainer:
	var box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = face
	sb.border_color = edge
	sb.set_border_width_all(EDGE)
	sb.set_corner_radius_all(RADIUS)
	sb.set_content_margin_all(PAD)
	box.add_theme_stylebox_override("panel", sb)
	return box


## One line of words that never wraps (`font`: the page's plain one if none).
static func words(said: String, px: int, colour: Color, font: Font = null) -> Label:
	var l := BookPanel.text(said, px, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font != null:
		l.add_theme_font_override("font", font)
	return l


## A small pill with a word on it (the season, a milestone, Claim).
static func pill(said: String, face: Color, ink: Color) -> PanelContainer:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = face
	sb.set_corner_radius_all(RADIUS)
	sb.content_margin_left = PILL_PAD
	sb.content_margin_right = PILL_PAD
	box.add_theme_stylebox_override("panel", sb)
	box.add_child(words(said, UiTheme.CAPTION, ink, UiTheme.heavy()))
	return box


## Draws `said` on `c`, centred on `at.x`, its baseline at `at.y`.
static func centred(c: CanvasItem, font: Font, said: String, px: int, at: Vector2, ink: Color) -> void:
	var w := font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	c.draw_string(font, at - Vector2(w / 2.0, 0.0), said, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


## A button of the page's own: `face` with a thin `edge`, its words in `ink` (a finger tall).
static func button(said: String, face: Color, edge: Color, ink: Color) -> Button:
	var b := Button.new()
	b.text = UiTheme.tidy(said)
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = face.darkened(PRESSED) if state.contains("pressed") else face
		sb.border_color = edge
		sb.set_border_width_all(EDGE)
		sb.set_corner_radius_all(RADIUS)
		sb.content_margin_left = PAD * 1.5
		sb.content_margin_right = PAD * 1.5
		b.add_theme_stylebox_override(state, sb)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, ink)
	b.add_theme_font_override("font", UiTheme.bold())
	b.add_theme_font_size_override("font_size", UiTheme.font(UiTheme.BODY))
	UiFx.press_bounce(b)
	return UiKit.tappable(b) as Button


## Where the farm stands: its tier on a medal, the next tier and the points to it on a bar.
static func _progress() -> Control:
	var fp := Game.farm_pass
	var box := card(UiTheme.color("card_face"), UiTheme.color("card_edge"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(GAP))
	box.add_child(row)
	row.add_child(_medal())
	var mid := VBoxContainer.new()
	mid.custom_minimum_size.x = BAR_WIDE
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", LINE_GAP)
	row.add_child(mid)
	var done := fp.reached() >= fp.tiers()
	var next := words(TranslationServer.translate("PASS_ALL_TIERS") if done
		else TranslationServer.translate("PASS_NEXT") % (fp.reached() + 1), UiTheme.HEADING, UiTheme.color("ink"),
		UiTheme.bold())
	mid.add_child(next)
	var bar := UiKit.word_bar()
	var most := fp.tier_points()
	var have := most if done else fp.points % most
	UiKit.set_bar(bar, have, most, "" if done else UiTheme.tidy(TranslationServer.translate("PASS_POINTS")
		% [UiTheme.number(have), UiTheme.number(most)]))
	mid.add_child(bar)
	return box


## The farm's tier on a navy medal in a gold ring, as big as its two lines of type need.
static func _medal() -> Control:
	var small := UiTheme.font(UiTheme.CAPTION)
	var big := UiTheme.font(UiTheme.HEADING)
	var medal := Control.new()
	medal.custom_minimum_size = Vector2.ONE * (small + big) * MEDAL_FIT
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	medal.draw.connect(func() -> void:
		var c := medal.size / 2.0
		var r := medal.custom_minimum_size.x / 2.0
		medal.draw_circle(c, r, UiTheme.color("frame_line"))
		medal.draw_circle(c, r - MEDAL_RING, UiTheme.color("frame"))
		var top := c.y - (small + big * CAP) / 2.0
		centred(medal, UiTheme.bold(), TranslationServer.translate("PASS_MEDAL"), small,
			Vector2(c.x, top + small * CAP), UiTheme.color("frame_line"))
		centred(medal, UiTheme.heavy(), str(Game.farm_pass.reached()), big,
			Vector2(c.x, top + small + big * CAP), UiTheme.color("cream")))
	return medal


## Premium, on navy with a gold line: what it gives, in a line, and its price (the page's one gold button) or
## that it is on.
static func _premium(hud: FarmHud) -> Control:
	var fp := Game.farm_pass
	var box := card(UiTheme.color("frame"), UiTheme.color("frame_line"))
	var paper := box.get_theme_stylebox("panel") as StyleBoxFlat   # (three lines of type: less room over and under)
	paper.content_margin_top = SNUG
	paper.content_margin_bottom = SNUG
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(GAP))
	box.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", TIGHT)
	row.add_child(left)
	var name := words(TranslationServer.translate("PASS_LANE_PREMIUM"), UiTheme.CAPTION,
		UiTheme.color("frame_line"), UiTheme.heavy())
	name.uppercase = true
	left.add_child(name)
	left.add_child(BookPanel.text(TranslationServer.translate("PASS_GIVES"), UiTheme.CAPTION,
		UiTheme.color("cream")))
	if fp.premium:
		row.add_child(pill(TranslationServer.translate("PASS_PREMIUM_ON"), UiTheme.color("frame_line"),
			UiTheme.color("ink")))
		return box
	var gems := int(fp.data.get("premium_gems", 0))
	var buy := UiKit.tappable(UiKit.primary(Button.new())) as Button
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiKit.priced(buy, TranslationServer.translate("PASS_UNLOCK"), gems)
	buy.disabled = Game.gems < gems
	GemAsk.on_press(buy, func() -> void:
		if Game.farm_pass.buy_premium():
			Feedback.moment("level_up_soft")
			hud.refresh_panels())
	row.add_child(buy)
	return box


## The grand prize on cream with a gold line, beside the track: its picture, what it is and where it waits.
static func _prize() -> Control:
	var fp := Game.farm_pass
	var item := str(fp.reward_of(fp.tiers(), true).get("item", ""))
	var box := card(UiTheme.color("cream"), UiTheme.color("frame_line"))
	if item == "" or not Game.items.has(item):
		box.visible = false
		return box
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = PRIZE_WIDE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	box.add_child(col)
	var label := words(TranslationServer.translate("PASS_GRAND"), UiTheme.CAPTION, UiTheme.color("soft"),
		UiTheme.heavy())
	label.uppercase = true
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(label)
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
		UiTheme.CAPTION, UiTheme.color("ink"))
	says.add_theme_font_override("font", UiTheme.heavy())
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(says)
	var where := BookPanel.text(TranslationServer.translate("PASS_GRAND_AT") % fp.tiers(), UiTheme.CAPTION,
		UiTheme.color("soft"))
	where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(where)
	return box


## The foot: everything waiting claimed at once, what becomes of what is left at the season's end (after the last
## tier: the bonus chest instead), and the way to the quests.
static func _foot(hud: FarmHud) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(GAP))
	var n := PassTrack.waiting()
	if n >= CLAIM_ALL_FROM:
		var all := button(TranslationServer.translate("PASS_CLAIM_ALL") % n, UiTheme.color("done"),
			UiTheme.color("done").darkened(PRESSED), UiTheme.color("paper"))
		all.pressed.connect(func() -> void:
			var got := PassTrack.claim_all()
			if not got.is_empty():
				Game.tell({"picture": str(got.get("item", "ui:ribbon")),
					"title": TranslationServer.translate("GOALS_PASS"), "gains": got})
				hud.refresh_panels())
		row.add_child(all)
	if Game.farm_pass.reached() >= Game.farm_pass.tiers():
		_bonus(row, hud)
	else:
		var note := BookPanel.text(TranslationServer.translate("PASS_KEEPS"), UiTheme.CAPTION,
			UiTheme.color("soft"))
		note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(note)
	var quests := button(TranslationServer.translate("PASS_EARN"), UiTheme.color("card_face"),
		UiTheme.color("frame"), UiTheme.color("frame"))
	quests.pressed.connect(func() -> void: hud.show_quests())
	row.add_child(quests)
	return row


## After the last tier, on the foot: the bonus chest, its bar and its Open.
static func _bonus(row: HBoxContainer, hud: FarmHud) -> void:
	var fp := Game.farm_pass
	var chest := UiIcon.make("gift", UiTheme.size("panel_button_height"))
	chest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(chest)
	var bar := UiKit.word_bar()
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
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
