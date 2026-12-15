class_name VipPage
extends RefCounted
## The Rewards page (the Hub's Rewards tab; owner, 3 Dec: "check how others have done it and replicate it"),
## laid out as mobile farm games lay out their VIP page:
## - a hero card: the VIP level on a prize rosette, whether VIP is active and for how long, a bar of the points to
##   the next level, and the one main action (keep VIP active for a week);
## - what VIP gives now: the bonus and every lucky chance, with VIP and without;
## - the levels in a row to scroll, each with the points it takes and its bonus: those reached ticked, this one
##   lit, the next ones waiting;
## - how to get points: the daily gift's streak, points for gems, the next level at once.
## Every rule is VipSystem's; this only shows it.

const ROSETTE := 92.0       # the level's rosette (px at the game's scale)
const LEVEL_CARD := Vector2(124.0, 112.0)   # a level's card in the row
const EARN_ICON := 40.0     # a way to earn's picture
const NUMBER := 0.5         # the level number, of the rosette's middle


static func build(content: VBoxContainer, hud: FarmHud, odds: Array) -> void:
	var vip := Game.vip
	content.add_child(_hero(hud))
	if vip.level() > 0:
		content.add_child(BookPanel.heading(TranslationServer.translate("VIP_PERKS_HEADING")))
		content.add_child(_perks(odds))
	content.add_child(BookPanel.heading(TranslationServer.translate("VIP_LEVELS_HEADING")))
	content.add_child(_levels())
	content.add_child(BookPanel.heading(TranslationServer.translate("VIP_EARN_HEADING")))
	for row in _earn(hud):
		content.add_child(row)


## The hero card: rosette, level, state, bar, main action.
static func _hero(hud: FarmHud) -> Control:
	var vip := Game.vip
	var at := vip.level()
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.card_box("card_face"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("section_gap")))
	card.add_child(row)
	var rosette := Rosette.make(ROSETTE)
	var number := BookPanel.text(str(at), UiTheme.TITLE)
	number.set_meta(&"title", true)
	number.add_theme_font_override("font", UiTheme.heavy())
	number.add_theme_font_size_override("font_size", int(ROSETTE * NUMBER * Rosette.MIDDLE * 1.6))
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
	var title := BookPanel.text(UiTheme.tidy(TranslationServer.translate("VIP_HERO_TITLE") % [at, vip.max_level()]),
		UiTheme.HEADING)   # (heading size: the panel's own title is its one larger text)
	title.add_theme_font_override("font", UiTheme.heavy())
	col.add_child(title)
	var state: Label
	if at <= 0:
		state = BookPanel.text(TranslationServer.translate("VIP_NONE_YET"), UiTheme.BODY, BookPanel.SOFT)
	elif vip.active():
		var left := FarmGrid.format_duration(vip.seconds_left())
		var more := roundi((vip.boost() - 1.0) * 100.0)   # (x1.25 said as +25%: owner, 13 Dec, plain words)
		state = BookPanel.text(UiTheme.tidy(TranslationServer.translate("VIP_HERO_ACTIVE") % [left, more]),
			UiTheme.BODY, BookPanel.GOOD)
	else:
		state = BookPanel.text(TranslationServer.translate("VIP_LAPSED"), UiTheme.BODY, BookPanel.SOFT)
	state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(state)
	var bar := UiKit.word_bar()
	var next := vip.next_level_points()
	if next < 0:
		UiKit.set_bar(bar, 1, 1, UiTheme.tidy(TranslationServer.translate("VIP_POINTS_TOP") % vip.points))
	else:
		var to_next := TranslationServer.translate("VIP_BAR") % [UiTheme.number(vip.points), UiTheme.number(next), at + 1]
		UiKit.set_bar(bar, vip.points, next, UiTheme.tidy(to_next))
	col.add_child(bar)
	if at > 0:
		var week := UiKit.primary(Button.new())
		UiKit.priced(week, TranslationServer.translate("VIP_BUY_WEEK") % Balance.i("vip.week_days"), vip.week_cost())
		week.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		week.disabled = Game.gems < vip.week_cost()
		GemAsk.on_press(week, func() -> void:
			if Game.vip.buy_week():
				Feedback.moment("level_up_soft")
			hud.refresh_panels())
		col.add_child(week)
	return card


## What active VIP gives now: the bonus, then each lucky chance with VIP and without.
static func _perks(odds: Array) -> Control:
	var vip := Game.vip
	var top := lerpf(1.0, Balance.f("vip.top_boost"), float(vip.level()) / maxi(vip.max_level(), 1))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", int(UiTheme.size("section_gap")))
	grid.add_theme_constant_override("v_separation", int(UiTheme.size("hud_gap") * 0.5))
	for words: String in [TranslationServer.translate("VIP_PERK"), TranslationServer.translate("VIP_WITH"),
			TranslationServer.translate("VIP_WITHOUT")]:
		_cell(grid, words, UiTheme.CAPTION, BookPanel.SOFT)
	_cell(grid, TranslationServer.translate("VIP_PERK_BONUS"), UiTheme.BODY, BookPanel.INK)
	_cell(grid, UiTheme.tidy("×%.2f" % top), UiTheme.BODY, BookPanel.GOOD)   # not-ui
	_cell(grid, "×1.00", UiTheme.BODY, BookPanel.SOFT)   # not-ui
	for odd: Array in odds:
		var base := Balance.f(str(odd[1]))
		_cell(grid, TranslationServer.translate(str(odd[0])), UiTheme.BODY, BookPanel.INK)
		_cell(grid, UiTheme.tidy("%.1f%%" % (minf(1.0, base * top) * 100.0)), UiTheme.BODY, BookPanel.GOOD)   # not-ui
		_cell(grid, UiTheme.tidy("%.1f%%" % (base * 100.0)), UiTheme.BODY, BookPanel.SOFT)   # not-ui
	return grid


## A cell of the perks' table: one line, never wrapped (a wrapping label in a grid stood a letter a line); the
## first column takes the room left.
static func _cell(grid: GridContainer, words: String, size: int, colour: Color) -> void:
	var cell := BookPanel.text(words, size, colour)
	cell.autowrap_mode = TextServer.AUTOWRAP_OFF
	if grid.get_child_count() % grid.columns == 0:
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(cell)


## The levels in a row: each its points and bonus; reached ones ticked, this one lit, the rest waiting.
static func _levels() -> Control:
	var vip := Game.vip
	var scroll := ScrollContainer.new()   # (not kept: it opens at this level on purpose)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = LEVEL_CARD.y + UiTheme.size("hud_gap") * 2.0
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	scroll.add_child(row)
	var steps: Array = Balance.a("vip.level_points")
	var current: Control = null
	for lvl in range(1, vip.max_level() + 1):
		var face := UiKit.card_box("count_tile" if lvl <= vip.level() + 1 else "tile_locked")
		if lvl == vip.level():
			face.border_color = UiTheme.color("accent")
			face.set_border_width_all(3)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", face)
		card.custom_minimum_size = LEVEL_CARD
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(col)
		var name := BookPanel.text(UiTheme.tidy(TranslationServer.translate("VIP_LEVEL_NAME") % lvl), UiTheme.HEADING)
		name.add_theme_font_override("font", UiTheme.heavy())
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(name)
		var need_words := TranslationServer.translate("VIP_LEVEL_POINTS") % UiTheme.number(int(steps[lvl - 1]))
		var need := BookPanel.text(UiTheme.tidy(need_words),
			UiTheme.CAPTION, BookPanel.SOFT)
		need.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(need)
		var boost := lerpf(1.0, Balance.f("vip.top_boost"), float(lvl) / maxi(vip.max_level(), 1))
		var gives := BookPanel.text(UiTheme.tidy("×%.2f" % boost), UiTheme.HEADING,   # not-ui
			BookPanel.GOOD if lvl <= vip.level() else BookPanel.INK)
		gives.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(gives)
		if lvl < vip.level():
			var tick := BookPanel.text(TranslationServer.translate("LOGIN_TICK"), UiTheme.BODY, UiTheme.color("done"))
			tick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col.add_child(tick)
		card.modulate.a = 1.0 if lvl <= vip.level() + 1 else 0.7
		row.add_child(card)
		if lvl == maxi(vip.level(), 1):
			current = card
	if current != null:   # (opened at this level, the one before it in view)
		var keep := current
		scroll.ready.connect(func() -> void:
			await scroll.get_tree().process_frame
			if is_instance_valid(keep):
				scroll.scroll_horizontal = int(maxf(0.0, keep.position.x - LEVEL_CARD.x)), CONNECT_ONE_SHOT)
	return scroll


## The ways to get points, each a row: its picture, what it gives, and its button where it is bought.
static func _earn(hud: FarmHud) -> Array[Control]:
	var vip := Game.vip
	var out: Array[Control] = []
	out.append(_earn_row("calendar", UiTheme.tidy(TranslationServer.translate("VIP_STREAK_LINE") % vip.streak_points(
		Balance.i("vip.streak_days"))), null))
	if vip.next_level_points() >= 0:
		var pack := Balance.i("vip.points_per_gem") * HudBarn.VIP_PACK_GEMS
		var some := UiKit.priced(hud.panel_button(""), TranslationServer.translate("VIP_BUY_POINTS") % pack,
			HudBarn.VIP_PACK_GEMS)
		some.disabled = Game.gems < HudBarn.VIP_PACK_GEMS
		GemAsk.on_press(some, func() -> void:
			Game.vip.buy_points(HudBarn.VIP_PACK_GEMS)
			hud.refresh_panels())
		var per_gem := TranslationServer.translate("VIP_EARN_GEMS") % Balance.i("vip.points_per_gem")
		out.append(_earn_row("gem", UiTheme.tidy(per_gem), some))
		var whole := UiKit.priced(hud.panel_button(""), TranslationServer.translate("VIP_BUY_LEVEL"),
			vip.gems_to_next_level())
		whole.disabled = Game.gems < vip.gems_to_next_level()
		GemAsk.on_press(whole, func() -> void:
			Game.vip.buy_points(Game.vip.gems_to_next_level())
			hud.refresh_panels())
		out.append(_earn_row("star", UiTheme.tidy(TranslationServer.translate("VIP_EARN_LEVEL") % (vip.level() + 1)), whole))
	return out


static func _earn_row(icon: String, words: String, button: Button) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("section_gap")))
	row.add_child(UiKit.centered(UiIcon.make(icon, EARN_ICON)))
	var line := BookPanel.text(words, UiTheme.BODY)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(line)
	if button != null:
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(button)
	return BookPanel.card_frame(row)
