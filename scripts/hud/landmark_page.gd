class_name LandmarkPage
extends RefCounted
## A landmark's own page (claude/landmarks-system-design.md, "The page"), opened by a tap on it: its stages as a
## rail, the stage it is working toward with what building it unlocks, the three materials that stage needs (how
## many are in, Give), and one row under them: its daily harvest, and the one thing to do next (give all, build
## with its time, or the time left and Now). Laid out for a phone's type; the rules are LandmarkSystem's.

const PICTURE := 150.0      # the landmark's picture
const MATERIAL := 54.0      # a material's picture in its row
const UNLOCK := 44.0        # what the stage unlocks, pictured
const DOT_ALPHA := 0.5      # a stage still to come, on the rail
const TICK := 1.0           # seconds between the page's looks at the clock


## Opens the page of landmark `uid`.
static func open(hud: FarmHud, uid: int) -> void:
	var o := Game.object_by_uid(uid)
	if o.is_empty() or not Game.landmarks.is_landmark(o):
		return
	hud.close_panels()
	hud.book.open_panel(Game.name_of(str(o["id"])), func(content: VBoxContainer) -> void:
		var now := Game.object_by_uid(uid)
		if not now.is_empty():
			build(hud, content, now))


static func build(hud: FarmHud, page: VBoxContainer, o: Dictionary) -> void:
	Game.landmarks.finish_due()
	var uid := int(o["uid"])
	page.add_child(_rail(o))
	var middle := HBoxContainer.new()
	middle.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	middle.add_child(_toward(o))
	middle.add_child(_work(hud, o, uid))
	page.add_child(middle)
	page.add_child(_foot(hud, o, uid))
	var busy := Game.landmarks.building(o)
	var waits := Game.landmarks.harvest_left(o) > 0
	var clock := Timer.new()   # (the times count down; a stage built or a harvest come builds the page again)
	clock.wait_time = TICK
	clock.autostart = true
	clock.timeout.connect(func() -> void:
		var now := Game.object_by_uid(uid)
		if now.is_empty():
			return
		Game.landmarks.finish_due()
		if busy != Game.landmarks.building(now) or waits != (Game.landmarks.harvest_left(now) > 0):
			hud.refresh_panels()
			return
		var left := page.find_child("Left", true, false) as Label   # not-ui (a node's name)
		if left != null:
			left.text = FarmGrid.format_duration(Game.landmarks.left(now))
		var bar := page.find_child("Bar", true, false) as ProgressBar   # not-ui (a node's name)
		if bar != null:
			bar.value = bar.max_value - Game.landmarks.left(now)
		var next := page.find_child("HarvestIn", true, false) as Label   # not-ui (a node's name)
		if next != null:
			next.text = TranslationServer.translate("LANDMARK_HARVEST_IN") \
				% FarmGrid.format_duration(Game.landmarks.harvest_left(now)))
	page.add_child(clock)


static func _line(words: String, font_size := UiTheme.BODY, colour := BookPanel.INK) -> Label:
	var t := BookPanel.text(words, font_size, colour)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	return t


static func _box(child: Control, face := "card_face", gold := false) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := UiKit.card_box(face)
	sb.set_content_margin_all(UiTheme.size("hud_gap") * 0.5)
	if gold:
		sb.border_color = UiTheme.color("glow_gold")
		sb.set_border_width_all(int(UiTheme.size("button_border")) + 1)
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(child)
	return p


static func _picture(id: String, side: float) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = ItemIcons.of(id)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2.ONE * side
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pic


## The stages as a rail: one pill a stage (built: gold with a tick; the one it stands at: the page's accent; those
## to come: faint), and "Stage 3 of 6" with the stage's name at its end.
static func _rail(o: Dictionary) -> Control:
	var id := str(o["id"])
	var at := Game.landmarks.stage(o)
	var row := HBoxContainer.new()
	row.name = "Rail"   # not-ui (a node's name)
	row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") * 0.5))
	for k in range(1, Game.landmarks.top(id) + 1):
		var pill := _box(_line("✓" if k <= at else str(k), UiTheme.CAPTION), "glow_gold" if k <= at else "track")
		pill.custom_minimum_size.x = UiTheme.size("panel_button_height")
		(pill.get_child(0) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if k > at + 1:
			pill.modulate.a = DOT_ALPHA
		row.add_child(pill)
	var stages := Game.landmarks.stages(id)
	var says := _line(TranslationServer.translate("LANDMARK_STAGE_OF") % [at, Game.landmarks.top(id),
		TranslationServer.translate(str(stages[at].get("name", "")))], UiTheme.BODY)
	says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(says)
	return row


## What it is working toward: the landmark's picture, the next stage's name, and what building it unlocks.
static func _toward(o: Dictionary) -> Control:
	var id := str(o["id"])
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var pic := _picture(id, PICTURE)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(pic)
	var next := Game.landmarks.next(o)
	if next.is_empty():
		var done := _line(TranslationServer.translate("LANDMARK_FINISHED"), UiTheme.BODY, BookPanel.GOOD)
		done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(done)
		return _box(col, "card_face", true)
	var head := _line(TranslationServer.translate("LANDMARK_NEXT"), UiTheme.CAPTION, UiTheme.color("soft"))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var name := _line(TranslationServer.translate(str(next.get("name", ""))), UiTheme.BODY)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(name)
	for thing: String in next.get("unlocks", []):
		if not Game.items.has(thing):
			continue
		var gift := HBoxContainer.new()
		gift.name = "Unlocks"   # not-ui (a node's name)
		gift.alignment = BoxContainer.ALIGNMENT_CENTER
		gift.add_child(_picture(thing, UNLOCK))
		gift.add_child(_line(TranslationServer.translate("LANDMARK_UNLOCKS") % Game.name_of(thing), UiTheme.CAPTION,
			BookPanel.GOOD))
		col.add_child(gift)
	return _box(col)


## The stage's work: its three materials (picture, name, how many are in on a bar, Give with how many are held),
## and Fill with gems; while it is being built, its time on a bar and Now; finished, that there is no more to build.
static func _work(hud: FarmHud, o: Dictionary, uid: int) -> Control:
	var col := VBoxContainer.new()
	col.name = "Work"   # not-ui (a node's name)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") * 0.5))
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var next := Game.landmarks.next(o)
	if next.is_empty():
		var words := BookPanel.text(TranslationServer.translate("LANDMARK_FINISHED_WORDS") % Game.name_of(str(o["id"])),
			UiTheme.BODY, UiTheme.color("soft"))
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(words)
		return col
	if Game.landmarks.building(o):
		col.add_child(_line(TranslationServer.translate("LANDMARK_BUILDING")
			% TranslationServer.translate(str(next.get("name", ""))), UiTheme.HEADING))
		var bar := UiKit.thin_bar(float(int(next.get("seconds", 0)) - Game.landmarks.left(o)), float(next.get("seconds", 1)))
		bar.name = "Bar"   # not-ui (a node's name)
		col.add_child(bar)
		var left := _line(FarmGrid.format_duration(Game.landmarks.left(o)), UiTheme.BODY, UiTheme.color("soft"))
		left.name = "Left"   # not-ui (a node's name)
		col.add_child(left)
		return col
	var need := int(next.get("needs", 0))
	for m in Game.landmarks.materials(str(o["id"])):
		var have := need - Game.landmarks.missing(o, m)
		var held := int(Game.parts.get(m, 0))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
		row.add_child(_picture(m, MATERIAL))
		var says := VBoxContainer.new()
		says.add_theme_constant_override("separation", 0)
		says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		says.alignment = BoxContainer.ALIGNMENT_CENTER
		var top := HBoxContainer.new()
		var name := _line(Game.name_of(m), UiTheme.BODY)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(name)
		top.add_child(_line(TranslationServer.translate("LANDMARK_IN") % [have, need], UiTheme.CAPTION,
			BookPanel.GOOD if have >= need else UiTheme.color("soft")))
		says.add_child(top)
		says.add_child(UiKit.thin_bar(float(have), float(need)))
		row.add_child(says)
		var give := hud.panel_button(TranslationServer.translate("LANDMARK_GIVE") % mini(held, need - have))
		give.name = "Give_" + m   # not-ui (a node's name)
		give.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		give.disabled = held <= 0 or have >= need
		if have >= need:
			give.text = "✓"
		give.pressed.connect(func() -> void:
			if Game.landmarks.give(uid, m, need) > 0:
				Feedback.moment("place")
			hud.refresh_panels())
		row.add_child(give)
		col.add_child(_box(row, "card_face", have >= need))
	return col


## The page's foot: the daily harvest (Collect, or when it comes), and the one thing to do next for the stage.
static func _foot(hud: FarmHud, o: Dictionary, uid: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	var pay := Game.landmarks.harvest_of(o)
	var daily := VBoxContainer.new()
	daily.add_theme_constant_override("separation", 0)
	daily.alignment = BoxContainer.ALIGNMENT_CENTER
	daily.add_child(_line(TranslationServer.translate("LANDMARK_DAILY") % [UiTheme.number(int(pay[0])), int(pay[1])],
		UiTheme.CAPTION, UiTheme.color("soft")))
	row.add_child(daily)
	if Game.landmarks.harvest_left(o) == 0:
		var collect := hud.panel_button(TranslationServer.translate("LANDMARK_COLLECT"))
		collect.name = "Collect"   # not-ui (a node's name)
		collect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		collect.pressed.connect(func() -> void:
			var got := Game.landmarks.harvest(uid)
			if not got.is_empty():
				Feedback.moment("collect")
				if got.has("material"):
					Game.message.emit(TranslationServer.translate("LANDMARK_FOUND") % Game.name_of(str(got["material"])))
			hud.refresh_panels())
		row.add_child(collect)
	else:
		var wait := _line(TranslationServer.translate("LANDMARK_HARVEST_IN")
			% FarmGrid.format_duration(Game.landmarks.harvest_left(o)), UiTheme.CAPTION, UiTheme.color("soft"))
		wait.name = "HarvestIn"   # not-ui (a node's name)
		daily.add_child(wait)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	if Game.landmarks.finished(o):
		return row
	if Game.landmarks.building(o):
		var now := UiKit.priced(hud.panel_button(""), TranslationServer.translate("LANDMARK_NOW"), Game.landmarks.gems_now(o))
		now.name = "Now"   # not-ui (a node's name)
		now.disabled = Game.gems < Game.landmarks.gems_now(o)
		GemAsk.on_press(now, func() -> void:
			Game.landmarks.finish_now(uid)
			hud.refresh_panels())
		row.add_child(now)
		return row
	if Game.landmarks.can_build(o):
		var go := UiKit.primary(hud.panel_button(TranslationServer.translate("LANDMARK_BUILD")
			% FarmGrid.format_duration(int(Game.landmarks.next(o).get("seconds", 0)))))
		go.name = "Build"   # not-ui (a node's name)
		go.pressed.connect(func() -> void:
			if Game.landmarks.build(uid):
				Feedback.moment("place")
			hud.refresh_panels())
		row.add_child(go)
		return row
	var cost := Game.landmarks.gems_to_fill(o)
	if cost > 0:
		var fill := UiKit.priced(hud.panel_button(""), TranslationServer.translate("LANDMARK_FILL"), cost)
		fill.name = "Fill"   # not-ui (a node's name)
		fill.disabled = Game.gems < cost
		GemAsk.on_press(fill, func() -> void:
			Game.landmarks.fill_with_gems(uid)
			hud.refresh_panels())
		row.add_child(fill)
	if Game.landmarks.can_ask(o):
		var ask := hud.panel_button(TranslationServer.translate("LANDMARK_ASK"))
		ask.name = "Ask"   # not-ui (a node's name)
		ask.pressed.connect(func() -> void:
			Game.landmarks.ask(uid)
			hud.refresh_panels())
		row.add_child(ask)
	if Game.offers.material_shown():
		var ad := UiKit.ad_round(TranslationServer.translate("LANDMARK_AD"))
		ad.name = "MaterialAd"   # not-ui (a node's name)
		ad.pressed.connect(func() -> void:
			Game.offers.watch_material()
			hud.refresh_panels())
		row.add_child(ad)
	var all := UiKit.primary(hud.panel_button(TranslationServer.translate("LANDMARK_GIVE_ALL")))
	all.name = "GiveAll"   # not-ui (a node's name)
	all.disabled = cost >= Game.landmarks.missing_all(o) * int(Game.landmarks.data.get("gems_each", 0))
	all.pressed.connect(func() -> void:
		if Game.landmarks.give_all(uid) > 0:
			Feedback.moment("place")
		hud.refresh_panels())
	row.add_child(all)
	return row
