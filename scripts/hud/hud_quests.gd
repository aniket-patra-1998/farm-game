class_name HudQuests
extends Control
## The quests, one of the pages' family (owner's pick of the pages' sheet, 31 Dec; before, a small pop-up beside the
## doors): in the header the tabs Today, Week and Story (the Farm Pass keeps its own page) and what is done and
## when new
## ones come; one roomy card a quest: its picture, what to do with a bar and the count, its pay, and Go (the way
## there,
## the page out of it) or Collect. A tap outside closes it. The rules are GoalSystem's; the words and pictures
## HudGoals'.

const TABS := [["daily", "GOALS_TODAY"], ["weekly", "GOALS_WEEK"], ["chain", "GOALS_STORY"]]
const LEAST_ROOM := 0.42    # the rows' room is at least this much of the screen's height: a page, not a strip
const ROW_PICTURE := 1.1    # a row's picture, as a share of a goal face
const BUTTON := 1.9         # a row's button, in panel buttons' widths

var hud: FarmHud
var kind := "daily"
var lit := ""               # the quest to light (the one asked for)
var _catch: Control
var _box: PanelContainer
var _list: VBoxContainer
var _scroll: ScrollContainer   # the rows, scrolling when they are taller than the room below the doors
var _tabs: HBoxContainer
var _foot: Label          # what is done and when new ones come, in the header..
var _foot_pill: Control   # ..on its pill


func _init(owner: FarmHud) -> void:
	hud = owner
	name = "Quests"   # not-ui
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	theme = UiKit.paper_theme()
	_catch = ColorRect.new()   # (a tap outside the page closes it)
	(_catch as ColorRect).color = Color(0, 0, 0, BookPanel.DIM)
	_catch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_catch.mouse_filter = Control.MOUSE_FILTER_STOP
	_catch.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			close())
	add_child(_catch)
	_box = PanelContainer.new()
	UiKit.paper(_box, UiTheme.size("book_margin"), false)
	add_child(_box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	_box.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	var title := PageKit.line(tr("DOOR_QUESTS"), UiTheme.TITLE, BookPanel.HEAD)
	title.set_meta(&"title", true)   # (a page's title: tests/suites/menus_test.gd)
	title.add_theme_font_override("font", UiTheme.heavy())
	var plate := UiKit.title_plate()   # (words stand on paper over the sky: docs/UI.md)
	plate.add_child(title)
	head.add_child(plate)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") * 0.5))
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_tabs)
	_foot = PageKit.line("", UiTheme.BODY)
	_foot_pill = PageKit.pill([UiIcon.make("clock", UiTheme.size("tab_icon")), _foot])
	head.add_child(_foot_pill)
	var shut := UiKit.close_button()
	shut.pressed.connect(close)
	head.add_child(shut)
	col.add_child(head)
	SkyBand.under(_box, head)
	# (as a book page's: the Story tab's quests ran off the screen, tester 10 Dec)
	_scroll = ScrollContainer.new()   # (not kept: made once with the page)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", int(UiTheme.size("row_gap")))
	_scroll.add_child(_list)
	_box.minimum_size_changed.connect(_shrink)
	Game.goals_changed.connect(func() -> void:
		if is_open():
			_fill())


func _exit_tree() -> void:
	Game.cover(self, false)


func is_open() -> bool:
	return visible and UiFx.is_open(self)


## Opens on `to_kind` ("daily", "weekly", "chain"), `key` lit when given.
func open(to_kind := "daily", key := "") -> void:
	kind = to_kind
	lit = key
	hud.close_panels()
	Game.cover(self, true)
	Game.goals.refresh()
	_fill()
	UiFx.open_with(self, UiFx.fade_look(self), true)
	Feedback.moment("tap")
	_tell_guide()


func close() -> void:
	if not visible:
		return
	Game.cover(self, false)
	UiFx.close(self)
	_tell_guide()


## Maple's card steps aside while the pop-up is up and comes back after (HudGuide._covered), at once.
func _tell_guide() -> void:
	if hud.guide != null:
		hud.guide.refresh.call_deferred()


## The quest's tab: a project goes with the story.
static func kind_of(key: String) -> String:
	var k := key.split(":")[0]
	return "chain" if k == "project" else k


func _fill() -> void:
	var view := get_viewport_rect().size
	var wide := BookPanel.width_for(view.x, view.y)
	_box.custom_minimum_size.x = wide
	for c in _tabs.get_children():
		_tabs.remove_child(c)
		c.queue_free()
	for t: Array in TABS:
		var k := str(t[0])
		var chip := UiKit.chip_button(tr(str(t[1])), k == kind)
		chip.pressed.connect(func() -> void:
			kind = k
			_fill())
		_tabs.add_child(chip)
	var pass_chip := UiKit.chip_button(tr("GOALS_PASS"), false)   # (the pass is its own page: the tier row)
	pass_chip.pressed.connect(func() -> void:
		close()
		PassPage.open(hud))
	_tabs.add_child(pass_chip)
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var keys := Game.goals.open_keys().filter(func(k: String) -> bool: return kind_of(k) == kind)
	for key: String in keys:
		_list.add_child(row(key, wide))
	if keys.is_empty():
		_list.add_child(BookPanel.text(tr("GOALS_NONE_INFO"), UiTheme.BODY, BookPanel.SOFT))
	_foot.text = ""
	if kind == "daily":
		_foot.text = UiTheme.tidy(tr("GOALS_TODAY_HEAD") % [Game.goals.daily_claimed.count(true),
			Game.goals.daily_jobs.size(), FarmGrid.format_duration(HudGoals._to_midnight())])
	elif kind == "weekly":
		_foot.text = UiTheme.tidy(tr("GOALS_WEEK_HEAD") % [Game.goals.weekly_claimed.count(true),
			Game.goals.weekly_jobs.size(), FarmGrid.format_duration(HudGoals._to_midnight() + 86400 *
			(6 - posmod(Game.day_number() + 3, 7)))])
	_foot_pill.visible = _foot.text != ""
	_shrink.call_deferred()


## As tall as its rows (a container keeps the size it once had: set it again once laid out), between LEAST_ROOM and
## the
## screen's height, in the middle of it: past that the rows scroll (and a lit quest is scrolled to).
func _shrink() -> void:
	_scroll.custom_minimum_size.y = 0.0
	var rest := _box.get_combined_minimum_size().y   # (the page without its rows: head, margins)
	var view := get_viewport_rect().size
	var room := view.y - 2.0 * UiTheme.size("row_gap") - rest
	_scroll.custom_minimum_size.y = clampf(_list.get_combined_minimum_size().y, minf(view.y * LEAST_ROOM, room),
		maxf(room, UiTheme.size("panel_button_height")))
	_box.size = Vector2(_box.custom_minimum_size.x, 0)
	_box.size = _box.get_combined_minimum_size()
	_box.position = ((view - _box.size) / 2.0).max(Vector2.ZERO).round()
	var shown := _list.find_child("Quest_" + lit.replace(":", "_"), false, false) as Control   # not-ui (a node's name)
	if lit != "" and shown != null:
		UiKit.bring_into_view(_scroll, shown)


## One quest in one row: picture, what to do (the first task not done, and how many more), a thin bar and count,
## its coins and XP, and Go or Collect.
func row(key: String, wide: float) -> Control:
	var tasks := Game.goals.tasks_of(key)
	var at := Game.goals.progress_of(key)
	var first := 0
	for t in tasks.size():
		if int(at[t][0]) < int(at[t][1]):
			first = t
			break
	var task: Dictionary = tasks[first] if not tasks.is_empty() else {}
	var have := mini(int(at[first][0]), int(at[first][1])) if not at.is_empty() else 0
	var need := int(at[first][1]) if not at.is_empty() else 1
	var line := PageKit.card()
	line.name = "Quest_" + key.replace(":", "_")   # not-ui (a node's name)
	var sb := line.get_theme_stylebox("panel") as StyleBoxFlat
	if key == lit:
		sb.border_color = UiTheme.color("glow_gold")
		sb.set_border_width_all(3)
	Spotlight.tag(line, key)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(UiTheme.size("section_gap")))
	line.add_child(h)
	var px := UiTheme.size("goal_face") * ROW_PICTURE
	var pic := HudGoals._task_picture(task, px) if not task.is_empty() else HudGoals.picture_of(key, px)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pic)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", int(UiTheme.size("card_pad")))
	var what := HudGoals.task_words(task) if not task.is_empty() else HudGoals.title_of(key)
	if tasks.size() > 1:
		what = tr("QUEST_ROW_MORE") % [what, tasks.size() - 1]
	var name_l := BookPanel.text(UiTheme.tidy(what), UiTheme.HEADING, BookPanel.INK)
	name_l.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_l.custom_minimum_size.x = wide * 0.38
	words.add_child(name_l)
	var bar_row := HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	var bar := UiKit.thin_bar(have, need)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar_row.add_child(bar)
	var count := PageKit.line(tr("PAGE_OF") % [UiTheme.number(have), UiTheme.number(need)], UiTheme.BODY, BookPanel.SOFT)
	bar_row.add_child(count)
	words.add_child(bar_row)
	h.add_child(words)
	var reward := Game.goals.reward_of(key)
	var pay := {}
	for f in ["coins", "xp"]:
		if reward.has(f):
			pay[f] = reward[f]
	var bits := HudGoals.reward_row(pay)
	bits.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(bits)
	var done := Game.goals.is_done(key)
	var b := UiKit.primary(hud.panel_button(tr("GOAL_COLLECT") if done else tr("GOAL_GO")), done)
	b.name = "Collect" if done else "Go"   # not-ui (a node's name)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size.x = UiTheme.size("panel_button_width") * BUTTON
	if done:
		b.pressed.connect(func() -> void: hud.goals.collect(key))
	elif not task.is_empty() and not HudGoals.show_of(task).is_empty():
		b.pressed.connect(func() -> void:
			close()
			hud.goals.show_me(task))
	else:
		b.disabled = true
	h.add_child(b)
	if key.begins_with("daily:") and not done:
		for s: Array in HudGoals.swaps(key):
			var swap := UiKit.quiet_button(s[0], BookPanel.font_px(UiTheme.CAPTION))
			if s.size() > 2 and bool(s[2]):
				UiKit.ad_mark(swap)
			GemAsk.on_press(swap, s[1], int(s[3]) if s.size() > 3 else 0)
			h.add_child(swap)
	return line
