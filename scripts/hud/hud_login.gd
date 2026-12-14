class_name HudLogin
extends Control
## The daily login board (owner's pick A, 2 Dec): on the first visit of a day, before anything else, a card over
## a light dim with the week's seven days in a row (DailySystem: the calendar's gifts, day 7 the biggest), the
## days claimed ticked, today lit and swelling gently, the days ahead waiting; each day says its VIP points, and
## a VIP bar shows how far to the next level. Claim gives today's gift: its tile stamps a tick, the coins fly to
## their counter, the bar fills, and the board goes. A missed day only pauses the calendar (its line says so).

const DIM := 0.45
const PAD := 22.0
const TILE := 92.0          # a day's tile (px at the game's scale); the 7th is wider
const BIG_DAY := 1.6        # day 7's width, of a tile
const EXTRA_PX := 13        # a tile's second line (what it gives besides coins)
const PULSE := 1.06         # today's tile breathes to this..
const PULSE_TIME := 0.7     # ..every this many seconds, out and back
const STAMP_TIME := 0.35    # the tick stamping onto a claimed day
const CLOSE_AFTER := 0.9    # seconds the claimed board stays before it goes
const EXTRA_WORDS := {"gems": "LOGIN_GEMS", "fertilizer": "LOGIN_FERTILIZER", "unwither": "LOGIN_UNWITHER"}
const ICONS := {"coins": "coin", "gems": "gem", "fertilizer": "fertilizer", "unwither": "unwither", "box": "gift"}

var hud: FarmHud
var fly := Callable()       # (from: Vector2, coins: int, xp: int): the coins to their counter (FxLayer)

var _dim: ColorRect
var _card: PanelContainer
var _row: HBoxContainer
var _vip_bar: ProgressBar
var _vip_words: Label
var _claim: Button
var _double: Button   # beside Claim: watch an ad and the coins come twice (AdOffers, owner 3 Dec)
var _shut: Button   # the close: shown only while the board is looked at, with nothing to claim
var _today: Control
var _pulse: Tween


## A card up as the interface goes (a test's, or the game quitting) lets the farm go with it.
func _exit_tree() -> void:
	if _dim.visible:
		Game.modal_open = false


func _init(owner: FarmHud) -> void:
	hud = owner
	name = "Login"   # not-ui
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, DIM)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.visible = false
	add_child(_dim)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.add_child(middle)
	_card = PanelContainer.new()
	UiKit.paper(_card, PAD)
	_card.theme = UiKit.paper_theme()
	middle.add_child(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(UiTheme.size("row_gap")))
	_card.add_child(col)
	var title := UiKit.plaque(tr("LOGIN_TITLE"))
	title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var ribbon := (title.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	ribbon.bg_color = UiTheme.color("accent")
	ribbon.border_color = UiTheme.color("accent").darkened(0.25)
	ribbon.content_margin_left = PAD
	ribbon.content_margin_right = PAD
	title.add_theme_stylebox_override("panel", ribbon)
	(title.get_meta("label") as Label).add_theme_font_size_override("font_size", UiTheme.text_px("font_moment"))
	(title.get_meta("label") as Label).add_theme_color_override("font_color", UiTheme.color("accent_text"))
	col.add_child(title)
	SkyBand.under(_card, title)   # (the farm's sky behind its title, as every panel has it: docs/UI.md)
	var says := BookPanel.text(tr("LOGIN_SAYS"), UiTheme.BODY, BookPanel.SOFT)
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(says)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	col.add_child(_row)
	var vip := HBoxContainer.new()
	vip.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	_vip_words = BookPanel.text("", UiTheme.HEADING)
	vip.add_child(_vip_words)
	_vip_bar = UiKit.thin_bar(0, 1)
	_vip_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vip_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vip.add_child(_vip_bar)
	col.add_child(vip)
	_claim = UiKit.primary(Button.new())
	_claim.custom_minimum_size = Vector2(UiTheme.size("button_size") * 4.0, UiTheme.size("button_size"))
	_claim.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_claim.focus_mode = Control.FOCUS_NONE
	UiFx.press_bounce(_claim)
	_claim.pressed.connect(claim)
	col.add_child(_claim)
	_double = UiKit.ad_mark(hud.panel_button(tr("AD_DOUBLE")))
	_double.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_double.pressed.connect(func() -> void: claim(true))
	col.add_child(_double)
	Game.login_gift.connect(open)
	# One way out of the board (owner, 7 Dec): Claim while today's gift waits, the close when only looking.
	_shut = UiKit.corner_close(_card, func() -> void:
		if not UiFx.is_closing(_dim) and not Game.daily.gift_waiting:
			Game.modal_open = false
			UiFx.close(_dim, func() -> void: _dim.visible = false))

func _ready() -> void:
	if Game.daily.gift_waiting:   # (a gift waiting from before this board was made: shown when the farm is up)
		open.call_deferred()


func is_open() -> bool:
	return _dim.visible


## Back on the board: today's gift is claimed (as Claim would), or the board looked at closes. Whether it was up.
func back() -> bool:
	if not is_open() or UiFx.is_closing(_dim):
		return false
	if Game.daily.gift_waiting and not _claim.disabled:
		claim()
	elif not Game.daily.gift_waiting:
		Game.modal_open = false
		UiFx.close(_dim, func() -> void: _dim.visible = false)
	return true


## The daily gift's door: the board, with today's gift to claim, or the week so far and when the next comes (a
## tap anywhere then closes it).
func view() -> void:
	if Game.daily.gift_waiting:
		open()
		return
	if is_open():
		return
	_fill()
	_shut.visible = true
	_claim.text = tr("LOGIN_TOMORROW") % (Game.daily.login_day % DailySystem.CALENDAR + 1)
	_claim.disabled = true
	_double.visible = false
	if _pulse != null:
		_pulse.kill()
	Game.modal_open = true
	_dim.visible = true
	UiFx.open(_dim, _card, null, true)


## Shows the board for today's gift (waits while something else holds the screen).
func open() -> void:
	if not Game.daily.gift_waiting or is_open():
		return
	if Game.modal_open or hud.reading() or not farm_quiet(get_tree()):
		# One thing at a time as the game opens: the away card first, and never while the farm is still being
		# built (its loading cover up, its models still arriving): the board's own motion then has the frames to
		# itself and stays smooth (owner, 3 Dec: it lagged because it opened while the farm loaded).
		get_tree().create_timer(HudMoments.WAIT).timeout.connect(open)
		return
	_fill()
	_shut.visible = false
	Game.modal_open = true
	_dim.visible = true
	UiFx.open(_dim, _card, null, true)
	Feedback.moment("level_up_soft")


## Whether the farm is up and still: no loading cover, every farm's models built (Objects3D.settled), so a board
## opened now animates on frames of its own.
static func farm_quiet(tree: SceneTree) -> bool:
	if tree == null or LoadingCover.covering > 0:
		return false
	for o: Objects3D in tree.get_nodes_in_group(Objects3D.GROUP):
		if not o.settled():
			return false
	return true


func _fill() -> void:
	for c in _row.get_children():
		_row.remove_child(c)
		c.queue_free()
	var today := Game.daily.login_day
	for day in range(1, DailySystem.CALENDAR + 1):
		var tile := _day_tile(day, today)
		_row.add_child(tile)
		if day == today:
			_today = tile
	_claim.text = tr("LOGIN_CLAIM") % [today, _vip_of(Game.daily.daily_streak + 1)]
	_claim.disabled = false
	_double.visible = Game.offers.double_shown(Game.daily.daily_reward(today))
	_set_vip(Game.vip.points)
	_breathe()


## The VIP points a claim on the streak's `n`th day gives (none while VIP is off).
static func _vip_of(n: int) -> int:
	return Game.vip.streak_points(n) if Game.vip.is_on() else 0


func _day_tile(day: int, today: int) -> Control:
	var reward := Game.daily.daily_reward(day)
	var done := day < today
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var name := BookPanel.text(tr("LOGIN_DAY") % day, UiTheme.HEADING, BookPanel.INK if day == today else BookPanel.SOFT)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(name)
	var face := PanelContainer.new()
	var box := UiKit.card_box("count_tile" if day <= today else "tile_locked")
	if day == today:
		box.border_color = UiTheme.color("accent")
		box.set_border_width_all(3)
	face.add_theme_stylebox_override("panel", box)
	var wide := BIG_DAY if day == DailySystem.CALENDAR else 1.0
	face.custom_minimum_size = Vector2(TILE * wide, TILE)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inside := VBoxContainer.new()
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	inside.add_theme_constant_override("separation", 0)
	face.add_child(inside)
	var key := _main_of(reward)
	var icon := UiIcon.make(str(ICONS.get(key, "coin")), TILE * (0.62 if wide > 1.0 else 0.5))
	inside.add_child(UiKit.centered(icon))
	var coins := BookPanel.text(UiTheme.number(int(reward.get("coins", 0))), UiTheme.HEADING)
	coins.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inside.add_child(coins)
	var extra := _amount_of(reward)
	if extra != "":
		var more := BookPanel.text(extra, EXTRA_PX, BookPanel.SOFT)
		more.autowrap_mode = TextServer.AUTOWRAP_OFF
		more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inside.add_child(more)
	if day == DailySystem.CALENDAR:   # (the week's prize: a gold edge)
		box.border_color = UiTheme.color("glow_gold")
		box.set_border_width_all(3)
	face.modulate = Color(1, 1, 1, 1.0 if day >= today else 0.6)
	col.add_child(face)
	var under := BookPanel.text(tr("LOGIN_DONE") if done else tr("LOGIN_VIP") % _vip_of(
		Game.daily.daily_streak + 1 + day - today), UiTheme.BODY, UiTheme.color("done") if done else BookPanel.SOFT)
	under.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(under)
	col.set_meta("face", face)
	return col


## The thing a day's tile shows: its best (a box, then gems, then fertilizer or unwither, else coins).
static func _main_of(reward: Dictionary) -> String:
	for k: String in ["box", "gems", "unwither", "fertilizer"]:
		if reward.has(k):
			return k
	return "coins"


## A day's second line on its tile: what it gives besides coins ("" for coins alone).
static func _amount_of(reward: Dictionary) -> String:
	var bits: Array[String] = []
	for k: String in ["gems", "fertilizer", "unwither"]:
		if reward.has(k):
			var n := int(reward[k])
			var word := "LOGIN_GEM" if k == "gems" and n == 1 else str(EXTRA_WORDS[k])   # ("+1 gem", "+3 gems")
			bits.append(TranslationServer.translate("LOGIN_PLUS") % [n, TranslationServer.translate(word)])
	return UiTheme.tidy(" ".join(PackedStringArray(bits)))


func _set_vip(points: int) -> void:
	(_vip_bar.get_parent() as Control).visible = Game.vip.is_on()
	var lvl := Game.vip.level()
	var next := Game.vip.next_level_points()
	if next < 0:   # (the top level: a full bar)
		next = points
	_vip_words.text = UiTheme.tidy(tr("LOGIN_VIP_LEVEL") % lvl)
	_vip_bar.max_value = maxf(next, 1.0)
	_vip_bar.value = minf(points, next)
	_vip_bar.tooltip_text = UiTheme.tidy(tr("LOGIN_VIP_NEXT") % [UiTheme.number(points), UiTheme.number(next)])


func _breathe() -> void:
	if _pulse != null:
		_pulse.kill()
	if _today == null:
		return
	var face: Control = _today.get_meta("face")
	face.pivot_offset = face.custom_minimum_size / 2.0
	_pulse = face.create_tween().set_loops()
	_pulse.tween_property(face, "scale", Vector2.ONE * PULSE, PULSE_TIME).set_trans(Tween.TRANS_SINE)
	_pulse.tween_property(face, "scale", Vector2.ONE, PULSE_TIME).set_trans(Tween.TRANS_SINE)


## Claims today's gift: a tick stamps onto today, the coins fly, the VIP bar fills, then the board goes. `doubled`:
## an ad then gives its coins again (AdOffers.watch_double).
func claim(doubled := false) -> void:
	var got := Game.daily.claim_daily_gift()
	_claim.disabled = true
	_double.visible = false
	if doubled and not got.is_empty():
		Game.offers.watch_double.call_deferred(got)   # (after the board's own moment)
	if _pulse != null:
		_pulse.kill()
	if _today != null:
		var face: Control = _today.get_meta("face")
		face.scale = Vector2.ONE
		var tick := BookPanel.text(tr("LOGIN_TICK"), int(TILE * 0.6), UiTheme.color("done"))
		tick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tick.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tick.size = face.custom_minimum_size
		tick.pivot_offset = tick.size / 2.0
		tick.scale = Vector2.ONE * 2.2
		tick.modulate.a = 0.0
		face.add_child(tick)
		var t := tick.create_tween().set_parallel()
		t.tween_property(tick, "scale", Vector2.ONE, STAMP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(tick, "modulate:a", 1.0, STAMP_TIME * 0.5)
		if fly.is_valid():
			fly.call(face.get_global_rect().get_center(), int(got.get("coins", 0)), 0)
	# The bar fills to the new points; only its value moves (its words are set once, at the end), so the board is
	# not laid out again every frame of the fill.
	var to := Game.vip.points
	_set_vip(to)
	var filled := _vip_bar.value
	_vip_bar.value = minf(to - int(got.get("vip", 0)), filled)
	create_tween().tween_property(_vip_bar, "value", filled, CLOSE_AFTER * 0.8).set_trans(Tween.TRANS_CUBIC) \
		.set_ease(Tween.EASE_OUT)
	Feedback.moment("collect")
	get_tree().create_timer(CLOSE_AFTER).timeout.connect(func() -> void:
		Game.modal_open = false
		UiFx.close(_dim, func() -> void: _dim.visible = false))
