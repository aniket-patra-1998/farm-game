class_name HudQuests
extends Control
## The quests, compact (owner's pick, round two, 2 Dec; FarmVille's Quest Manager beside its icons, and the newer
## games' Go that takes you to the place): a small paper pop-up beside the left doors, never the whole screen.
## Tabs Today, Week and Story as chips (the Farm Pass keeps its own page); one tight row a quest: its picture, what
## to do with a thin bar and the count, its coins, and Go (the way there, the pop-up out of it) or Collect. A tap
## outside closes it. The rules are GoalSystem's; the words and pictures HudGoals'.

const TABS := [["daily", "GOALS_TODAY"], ["weekly", "GOALS_WEEK"], ["chain", "GOALS_STORY"]]
const WIDTH_SHARE := 0.44   # of the screen's width, at most
const MOST_WIDTH := 640.0
const ROW_PICTURE := 0.75   # a row's picture, as a share of a goal face

var hud: FarmHud
var kind := "daily"
var lit := ""               # the quest to light (the one asked for)
var _catch: Control
var _box: PanelContainer
var _list: VBoxContainer
var _scroll: ScrollContainer   # the rows, scrolling when they are taller than the room below the doors
var _tabs: HBoxContainer
var _foot: Label


func _init(owner: FarmHud) -> void:
	hud = owner
	name = "Quests"   # not-ui
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	theme = UiKit.paper_theme()
	_catch = Control.new()   # (a tap outside the pop-up closes it)
	_catch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_catch.mouse_filter = Control.MOUSE_FILTER_STOP
	_catch.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			close())
	add_child(_catch)
	_box = PanelContainer.new()
	UiKit.paper(_box, UiTheme.size("row_gap"), false)
	add_child(_box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	_box.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	var title := BookPanel.text(tr("DOOR_QUESTS"), UiTheme.HEADING, BookPanel.HEAD)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	var plate := UiKit.title_plate()   # (words stand on paper over the sky: docs/UI.md)
	plate.add_child(title)
	head.add_child(plate)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") * 0.5))
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_tabs)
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
	_list.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") * 0.5))
	_scroll.add_child(_list)
	_foot = BookPanel.text("", UiTheme.CAPTION, BookPanel.SOFT)
	_foot.autowrap_mode = TextServer.AUTOWRAP_OFF   # (one line: a wrapping line with no width yet stood a letter a line)
	col.add_child(_foot)
	_box.minimum_size_changed.connect(_shrink)
	Game.goals_changed.connect(func() -> void:
		if is_open():
			_fill())


func _exit_tree() -> void:
	if visible:
		Game.modal_open = false


func is_open() -> bool:
	return visible and UiFx.is_open(self)


## Opens on `to_kind` ("daily", "weekly", "chain"), `key` lit when given.
func open(to_kind := "daily", key := "") -> void:
	kind = to_kind
	lit = key
	hud.close_panels()
	Game.modal_open = true
	Game.goals.refresh()
	_fill()
	UiFx.open_with(self, UiFx.fade_look(self), true)
	Feedback.moment("tap")
	_tell_guide()


func close() -> void:
	if not visible:
		return
	Game.modal_open = false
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
	var wide := minf(view.x * WIDTH_SHARE, MOST_WIDTH)
	_box.custom_minimum_size.x = wide
	var doors := hud.doors.column
	_box.position = Vector2(doors.position.x + doors.size.x + UiTheme.size("row_gap"), doors.position.y)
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
	_foot.visible = _foot.text != ""
	_shrink.call_deferred()


## As tall as its rows (a container keeps the size it once had: set it again once laid out).
## Fits the pop-up to its rows, no taller than the room from the doors' top to the screen's foot: past that the rows
## scroll (and a lit quest is scrolled to).
func _shrink() -> void:
	_scroll.custom_minimum_size.y = 0.0
	var rest := _box.get_combined_minimum_size().y   # (the pop-up without its rows: head, foot, margins)
	var room := get_viewport_rect().size.y - _box.position.y - UiTheme.size("row_gap") - rest
	_scroll.custom_minimum_size.y = clampf(_list.get_combined_minimum_size().y, 0.0,
		maxf(room, UiTheme.size("panel_button_height")))
	_box.size = Vector2(_box.custom_minimum_size.x, 0)
	_box.size = _box.get_combined_minimum_size()
	var shown := _list.find_child("Quest_" + lit.replace(":", "_"), false, false) as Control   # not-ui (a node's name)
	if lit != "" and shown != null:
		_scroll.ensure_control_visible.call_deferred(shown)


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
	var line := PanelContainer.new()
	line.name = "Quest_" + key.replace(":", "_")   # not-ui (a node's name)
	var sb := UiKit.card_box("card_face")
	sb.content_margin_left = UiTheme.size("hud_gap")
	sb.content_margin_right = UiTheme.size("hud_gap")
	sb.content_margin_top = UiTheme.size("hud_gap") * 0.5
	sb.content_margin_bottom = UiTheme.size("hud_gap") * 0.5
	if key == lit:
		sb.border_color = UiTheme.color("glow_gold")
		sb.set_border_width_all(3)
	line.add_theme_stylebox_override("panel", sb)
	Spotlight.tag(line, key)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	line.add_child(h)
	var px := UiTheme.size("goal_face") * ROW_PICTURE
	var pic := HudGoals._task_picture(task, px) if not task.is_empty() else HudGoals.picture_of(key, px)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pic)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	var what := HudGoals.task_words(task) if not task.is_empty() else HudGoals.title_of(key)
	if tasks.size() > 1:
		what = tr("QUEST_ROW_MORE") % [what, tasks.size() - 1]
	var name_l := BookPanel.text(UiTheme.tidy(what), UiTheme.BODY, BookPanel.INK)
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
	var count := BookPanel.text("%s / %s" % [UiTheme.number(have), UiTheme.number(need)], UiTheme.CAPTION,
		BookPanel.SOFT)
	count.autowrap_mode = TextServer.AUTOWRAP_OFF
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
	var b := UiKit.primary(hud.panel_button(tr("GOAL_COLLECT") if done else tr("GOAL_GO")))
	b.name = "Collect" if done else "Go"   # not-ui (a node's name)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size.x = UiTheme.size("panel_button_width") * 0.7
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
