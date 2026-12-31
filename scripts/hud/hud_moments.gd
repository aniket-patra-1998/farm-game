class_name HudMoments
extends Control
## The game's moments as cards, not a line of words (owner's pick A + C, 2 Dec; FarmVille told every find,
## star and reward in a box): Game.tell(card) shows one. A big moment (a first find, a collection done, a
## mastered crop, the farm grown, a home grown) is a card in the middle over a light dim: its title on a plaque,
## its picture swelling in over slowly turning rays and twinkles, a line of what it means, what it gave as tiles
## popping in one after another, and Collect, which sends the coins and XP flying to their counters. A small
## one (a first or second star) slides up at the bottom with its picture and gains, and goes by itself. Moments
## wait their turn: one card at a time, and none over a panel, the level-up or a reveal.
##
## A card: {big, title, name, count, words, picture (an item id, or "ui:<icon kind>"), look (a drawn thing's look,
## ThingIcon: a collection's item), gains: {coins, xp, gems, parts: {..}, item}, merge}. `name` and `count` sit
## under the picture ("Ladybug Pin  x2"); cards with the same `merge` waiting their turn are one card with their
## counts added (a swipe that finds three of a thing shows one card). One that says `grew` (a building built or
## grown) waits for the show over the building itself (Fireworks3D.TIME): it used to open at once and hide it.
## Sounds go through Feedback.

const DIM := 0.45              # how dark the farm goes behind a big card
const PICTURE := 132.0         # a big card's picture (px at the game's scale)..
const RAYS := 12               # ..and the rays behind it, turning at..
const RAY_TURN := 0.18         # ..radians a second
const RAY_REACH := 1.25        # rays reach this share of the picture past its middle
const TWINKLES := 7            # small stars about the picture
const CARD_W := 420.0          # a big card's width (px)
const SMALL_W := 460.0         # a small card's width
const SMALL_STAY := 3.6        # seconds a small card stays untouched
const SMALL_GAP := 92.0        # px a small card sits above the screen's bottom (over the tool bar)
const GAIN_STAGGER := 0.08     # seconds between one gain tile popping in and the next
const WAIT := 0.4              # seconds between asking again while something else is up
const PICTURE_SWELL := 1.12    # the picture overshoots to this as it arrives..
const PICTURE_TIME := 0.42     # ..in this
const PAD := 22.0              # a big card's paper margin
const GAIN_LOOKS := {"coins": ["coin", "MOMENT_COINS"], "xp": ["star", "MOMENT_XP"], "gems": ["gem", "MOMENT_GEMS"]}

var hud: FarmHud
var fly := Callable()          # (from: Vector2, coins: int, xp: int) -> sends them to the counters (FxLayer)

var _queue: Array[Dictionary] = []
var _dim: ColorRect
var _card: PanelContainer      # the big card
var _rays: Control
var _picture: TextureRect
var _icon_holder: CenterContainer
var _title: PanelContainer
var _words: Label
var _name: Label               # the thing's name and how many, under its picture
var _thing: Control            # a drawn thing's picture (ThingIcon), in place of _picture
var _gains: HBoxContainer
var _collect: Button
var _later: Button             # a card that asks something (adopt this stray?) can be left for later
var _small: PanelContainer     # the small card
var _small_pic: TextureRect
var _small_title: Label
var _small_line: Label
var _small_left := 0.0
var _showing := {}             # the card up now ({} none)
var _spin := 0.0
var _waiting := false
var _held_till := 0            # when the next card may come (msec: _hold)
var _home := -1                # where it sits among the interface's layers when no big card is up


## A card up as the interface goes (a test's, or the game quitting) lets the farm go with it.
func _exit_tree() -> void:
	Game.cover(self, false)


func _init(owner: FarmHud) -> void:
	hud = owner
	name = "Moments"   # not-ui
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_big()
	_build_small()


## Queues a moment (Game.moment); it shows when nothing else is up. One like a card already waiting (its
## `merge`) adds its count to that one; one like the small card up now adds to it there.
func tell(card: Dictionary) -> void:
	var key := str(card.get("merge", ""))
	if key != "":
		for waiting: Dictionary in _queue:
			if str(waiting.get("merge", "")) == key and bool(waiting.get("big", false)) == bool(card.get("big", false)):
				waiting["count"] = int(waiting.get("count", 1)) + int(card.get("count", 1))
				return
		var small_up := not bool(_showing.get("big", false)) and UiFx.is_open(_small)
		if str(_showing.get("merge", "")) == key and small_up and not bool(card.get("big", false)):
			_showing["count"] = int(_showing.get("count", 1)) + int(card.get("count", 1))
			_small_title.text = UiTheme.tidy(_named(_showing))
			_small_left = SMALL_STAY
			return
	_queue.append(card)
	if card.get("grew", false):
		_hold(BuildingWorks.lead() + Fireworks3D.TIME)   # (it is seen, then its fireworks, then its card)
	_next()


## A card's name with how many ("Ladybug Pin  x3"), or its title when it names nothing.
func _named(card: Dictionary) -> String:
	var name := str(card.get("name", ""))
	if name == "":
		return str(card.get("title", ""))
	var n := int(card.get("count", 1))
	return name if n <= 1 else tr("MOMENT_COUNT") % [name, n]


## Back on a card: a big one goes as its Later would (or its Collect when it has no other choice), a small one
## goes at once. Whether there was a card.
func back() -> bool:
	if _showing.is_empty():
		return false
	if _dim != null and _dim.visible:
		if (_showing.get("action", {}) as Dictionary).has("do"):
			_close_big()
		else:
			_collect_big()
		return true
	return false


func busy() -> bool:
	return not _showing.is_empty()


## Whether a big card (with its dim) is up: nothing else pops over it.
func big_up() -> bool:
	return bool(_showing.get("big", false))


## No card for `seconds` (longer, when one is already held longer), then the next one.
func _hold(seconds: float) -> void:
	_held_till = maxi(_held_till, Time.get_ticks_msec() + int(seconds * 1000.0))
	if not _waiting:
		_waiting = true
		get_tree().create_timer(seconds).timeout.connect(_held)


func _held() -> void:
	var left := (_held_till - Time.get_ticks_msec()) / 1000.0
	if left > 0.0:   # (a building grew meanwhile: its show is still on)
		get_tree().create_timer(left).timeout.connect(_held)
		return
	_waiting = false
	_next()


func _next() -> void:
	if busy() or _queue.is_empty() or _waiting:
		return
	if Game.modal_open or hud.reading():
		_hold(WAIT)
		return
	_showing = _queue.pop_front()
	if bool(_showing.get("big", false)):
		_show_big(_showing)
	else:
		_show_small(_showing)


# ---------------------------------------------------------------- the big card


func _build_big() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, DIM)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP   # (the farm waits: Collect closes it)
	_dim.visible = false
	add_child(_dim)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.add_child(middle)
	_card = PanelContainer.new()
	UiKit.paper(_card, PAD)
	_card.custom_minimum_size.x = CARD_W
	_card.theme = UiKit.paper_theme()
	middle.add_child(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.add_child(col)
	_title = UiKit.plaque("")   # (a green ribbon, the title large on it)
	_title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var ribbon := (_title.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	ribbon.bg_color = UiTheme.color("accent")
	ribbon.border_color = UiTheme.color("accent").darkened(0.25)
	ribbon.content_margin_left = PAD
	ribbon.content_margin_right = PAD
	ribbon.content_margin_top = 6
	ribbon.content_margin_bottom = 6
	_title.add_theme_stylebox_override("panel", ribbon)
	var words := _title.get_meta("label") as Label
	words.add_theme_font_size_override("font_size", UiTheme.text_px("font_moment"))
	words.add_theme_color_override("font_color", UiTheme.color("accent_text"))
	col.add_child(_title)
	SkyBand.under(_card, _title)   # (the farm's sky behind its ribbon, as every panel has it: docs/UI.md)
	var stage := Control.new()   # (the picture over its rays)
	stage.custom_minimum_size = Vector2(PICTURE * 1.6, PICTURE * 1.2)
	stage.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(stage)
	_rays = Control.new()
	_rays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rays.draw.connect(_draw_rays)
	stage.add_child(_rays)
	_icon_holder = CenterContainer.new()
	_icon_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_icon_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_icon_holder)
	_picture = TextureRect.new()
	_picture.custom_minimum_size = Vector2.ONE * PICTURE
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon_holder.add_child(_picture)
	_name = BookPanel.text("", UiTheme.TITLE)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_name)
	_words = BookPanel.text("", UiTheme.BODY)
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.custom_minimum_size.x = CARD_W - 2.0 * PAD
	col.add_child(_words)
	_gains = HBoxContainer.new()
	_gains.alignment = BoxContainer.ALIGNMENT_CENTER
	_gains.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	col.add_child(_gains)
	_collect = UiKit.primary(Button.new())
	_collect.text = tr("MOMENT_COLLECT")
	_collect.custom_minimum_size = Vector2(UiTheme.size("button_size") * 3.0, UiTheme.size("button_size"))
	_collect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_collect.focus_mode = Control.FOCUS_NONE
	UiFx.press_bounce(_collect)
	_collect.pressed.connect(_collect_big)
	_later = Button.new()
	_later.text = tr("MOMENT_LATER")
	_later.focus_mode = Control.FOCUS_NONE
	_later.custom_minimum_size = Vector2(UiTheme.size("button_size") * 2.2, UiTheme.size("button_size"))
	_later.pressed.connect(_later_big)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", int(UiTheme.size("row_gap")))
	buttons.add_child(_later)
	buttons.add_child(_collect)
	col.add_child(buttons)


func _show_big(card: Dictionary) -> void:
	# Over everything while it is up, its dim catching every tap (the quest board, the left-hand doors, a panel
	# opened by the guide): one window at a time. A render, 14 Dec: a visitor's card drawn under an open panel.
	if get_parent() != null:
		_home = get_index()
		get_parent().move_child(self, -1)
	(_title.get_meta("label") as Label).text = UiTheme.tidy(str(card.get("title", "")))
	_name.text = UiTheme.tidy(str(card.get("name", "")) if not card.has("count") else tr("MOMENT_COUNT") % [
		str(card["name"]), int(card["count"])])   # (a find says how many, one too; a visitor just its name)
	_name.visible = _name.text != ""
	_words.text = UiTheme.tidy(str(card.get("words", "")))
	_words.visible = _words.text != ""
	_set_picture(card)
	for c in _gains.get_children():
		_gains.remove_child(c)
		c.queue_free()
	var k := 0
	for tile: Control in gain_tiles(card.get("gains", {})):
		_gains.add_child(tile)
		_pop(tile, 0.25 + k * GAIN_STAGGER)
		k += 1
	_gains.visible = k > 0
	var act: Dictionary = card.get("action", {})   # ({words, do}: what the card's button does, Collect else)
	_collect.text = str(act.get("words", tr("MOMENT_COLLECT")))
	_collect.icon = UiSvg.of("ad", float(_collect.get_theme_font_size("font_size")) * UiKit.AD_ICON) \
		if act.get("ad", false) else null
	_later.visible = not act.is_empty()
	var later: Dictionary = card.get("later", {})   # ({words, do}: what Later says and does, when not just later)
	_later.text = str(later.get("words", tr("MOMENT_LATER")))
	Game.cover(self, true)
	_dim.visible = true
	UiFx.open(_dim, _card, null, true)
	_icon_holder.pivot_offset = _icon_holder.size / 2.0
	_icon_holder.scale = Vector2.ONE * 0.2
	var t := _icon_holder.create_tween()
	t.tween_property(_icon_holder, "scale", Vector2.ONE * PICTURE_SWELL, PICTURE_TIME * 0.6).set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)
	t.tween_property(_icon_holder, "scale", Vector2.ONE, PICTURE_TIME * 0.4).set_trans(Tween.TRANS_SINE)
	Feedback.moment(str(card.get("sound", "level_up_soft")))


func _collect_big() -> void:
	var gains: Dictionary = _showing.get("gains", {})
	if fly.is_valid():
		fly.call(_gains.get_global_rect().get_center(), int(gains.get("coins", 0)), int(gains.get("xp", 0)))
	var act: Dictionary = _showing.get("action", {})
	if act.has("do"):
		(act["do"] as Callable).call.call_deferred()   # (after this card goes: what it does may tell its own)
	_close_big()


## Later: the card goes; its "later" deed, if it has one, is done (CloudSave's Keep this one).
func _later_big() -> void:
	var later: Dictionary = _showing.get("later", {})
	if later.has("do"):
		(later["do"] as Callable).call.call_deferred()
	_close_big()


func _close_big() -> void:
	Game.cover(self, false)
	UiFx.close(_dim, func() -> void:
		_dim.visible = false
		_showing = {}
		if _home >= 0 and get_parent() != null:   # (back among the interface's layers, under the panels)
			get_parent().move_child(self, mini(_home, get_parent().get_child_count() - 1))
			_home = -1
		_next())


func _draw_rays() -> void:
	var c := _rays.size / 2.0
	var reach := PICTURE * RAY_REACH
	var gold := UiTheme.color("glow_gold")
	for k in RAYS:
		var a := _spin + TAU * k / RAYS
		var half := PI / RAYS * 0.45
		_rays.draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - half) * reach,
			c + Vector2.from_angle(a + half) * reach]), Color(gold, 0.22))
	_rays.draw_circle(c, PICTURE * 0.42, Color(gold, 0.28))
	for k in TWINKLES:   # (small stars breathing about it)
		var a := TAU * k / TWINKLES + 0.4
		var r := PICTURE * (0.6 + 0.12 * sin(k * 2.3))
		var beat := 0.5 + 0.5 * sin(_spin * 9.0 + k * 1.7)
		_star(c + Vector2.from_angle(a) * r, 3.0 + 3.0 * beat, Color(1, 1, 1, 0.35 + 0.55 * beat))


func _star(at: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 8:
		pts.append(at + Vector2.from_angle(PI / 4.0 * k) * (r if k % 2 == 0 else r * 0.35))
	_rays.draw_colored_polygon(pts, col)


# ---------------------------------------------------------------- the small card


func _build_small() -> void:
	_small = PanelContainer.new()
	UiKit.paper(_small, UiTheme.size("hud_gap"))
	_small.custom_minimum_size.x = SMALL_W
	_small.visible = false
	_small.mouse_filter = Control.MOUSE_FILTER_STOP
	_small.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			_small_left = 0.0)
	add_child(_small)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	_small.add_child(row)
	var tile := PanelContainer.new()   # (its picture on a tile, as the Market's cards)
	tile.add_theme_stylebox_override("panel", UiKit.card_box("count_tile"))
	tile.custom_minimum_size = Vector2.ONE * UiTheme.size("count_tile")
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(tile)
	_small_pic = TextureRect.new()
	_small_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_small_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_small_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(_small_pic)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(col)
	col.custom_minimum_size.x = SMALL_W - UiTheme.size("count_tile") - 4.0 * UiTheme.size("hud_gap")
	_small_title = BookPanel.text("", UiTheme.HEADING)
	_small_title.autowrap_mode = TextServer.AUTOWRAP_OFF   # (one line each: a wrapping label with no width yet
	_small_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS   # would stand a letter a line tall)
	col.add_child(_small_title)
	_small_line = BookPanel.text("", UiTheme.BODY, BookPanel.SOFT)
	_small_line.autowrap_mode = TextServer.AUTOWRAP_OFF
	_small_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(_small_line)


func _show_small(card: Dictionary) -> void:
	var look: Array = card.get("look", [])
	var tile := _small_pic.get_parent()
	for c in tile.get_children():
		if c != _small_pic:
			c.queue_free()
	_small_pic.visible = look.is_empty()
	_small_pic.texture = _picture_of(str(card.get("picture", ""))) if look.is_empty() else null
	if not look.is_empty():
		tile.add_child(ThingIcon.of(look, UiTheme.size("count_tile") * 0.8))
	_small_title.text = UiTheme.tidy(_named(card))
	var line := gains_line(card.get("gains", {}))
	_small_line.text = UiTheme.tidy(line if line != "" else str(card.get("words", "")))
	_small_line.visible = _small_line.text != ""
	_small_left = SMALL_STAY
	var view := get_viewport_rect().size
	_small.reset_size()
	_small.position = Vector2((view.x - _small.size.x) / 2.0, view.y - SMALL_GAP - _small.size.y)
	UiFx.open(_small, null, null, true)
	Feedback.moment(str(card.get("sound", "collect_soft")))
	var gains: Dictionary = card.get("gains", {})
	if fly.is_valid():
		fly.call(_small.get_global_rect().get_center(), int(gains.get("coins", 0)), int(gains.get("xp", 0)))


func _process(delta: float) -> void:
	if _dim.visible:
		_spin += delta * RAY_TURN
		_rays.queue_redraw()
	if _small.visible and UiFx.is_open(_small):
		_small_left -= delta
		if _small_left <= 0.0:
			UiFx.close(_small, func() -> void:
				_showing = {}
				_next())


# ---------------------------------------------------------------- pictures and gains


func _set_picture(card: Dictionary) -> void:
	if _thing != null:
		_thing.queue_free()
		_thing = null
	var look: Array = card.get("look", [])
	_picture.visible = look.is_empty()
	if look.is_empty():
		_picture.texture = _picture_of(str(card.get("picture", "")))
		return
	_thing = ThingIcon.of(look, PICTURE)   # (a collection's item: drawn, as its page in Collections draws it)
	_icon_holder.add_child(_thing)


## The picture for a card: an item's (ItemIcons, its 3D model drawn), or an interface icon ("ui:<kind>").
static func _picture_of(what: String) -> Texture2D:
	if what == "":
		return null
	if what.begins_with(ItemIcons.UI):
		return UiSvg.of(what.trim_prefix(ItemIcons.UI), PICTURE)
	return ItemIcons.of(what)


## What a reward gave, as count tiles (coins, XP, gems, each material, a thing).
static func gain_tiles(gains: Dictionary) -> Array[Control]:
	var out: Array[Control] = []
	for kind: String in GAIN_LOOKS:
		if int(gains.get(kind, 0)) > 0:
			out.append(UiKit.count_tile(UiIcon.make(str(GAIN_LOOKS[kind][0]), UiTheme.size("count_tile") * 0.7),
				UiTheme.number(int(gains[kind])), TranslationServer.translate(str(GAIN_LOOKS[kind][1]))))
	var parts: Dictionary = gains.get("parts", {})
	for m: String in parts:
		var tile := UiKit.count_tile(ItemIcons.of(m), str(int(parts[m])), "")   # (its name on a long press)
		tile.tooltip_text = str(GameState.part_names.get(m, m))
		out.append(tile)
	if str(gains.get("item", "")) != "":
		out.append(UiKit.count_tile(ItemIcons.of(str(gains["item"])), "", Game.name_of(str(gains["item"]))))
	return out


## The same as words, for a small card: "+100 coins  +10 XP  +2 materials".
static func gains_line(gains: Dictionary) -> String:
	var bits: Array[String] = []
	if int(gains.get("coins", 0)) > 0:
		bits.append(TranslationServer.translate("MOMENT_PLUS_COINS") % UiTheme.number(int(gains["coins"])))
	if int(gains.get("xp", 0)) > 0:
		bits.append(TranslationServer.translate("MOMENT_PLUS_XP") % int(gains["xp"]))
	if int(gains.get("gems", 0)) > 0:
		bits.append(TranslationServer.translate("MOMENT_PLUS_GEMS") % int(gains["gems"]))
	var parts := 0
	for m in gains.get("parts", {}):
		parts += int(gains["parts"][m])
	if parts > 0:
		bits.append(TranslationServer.translate("MOMENT_PLUS_PARTS") % parts)
	return "   ".join(PackedStringArray(bits))


func _pop(c: Control, wait: float) -> void:
	c.pivot_offset = c.custom_minimum_size / 2.0
	c.scale = Vector2.ONE * 0.3
	c.modulate.a = 0.0
	var t := c.create_tween().set_parallel()
	t.tween_property(c, "scale", Vector2.ONE, UiFx.POP_TIME).set_delay(wait).set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)
	t.tween_property(c, "modulate:a", 1.0, UiFx.POP_TIME * 0.6).set_delay(wait)
