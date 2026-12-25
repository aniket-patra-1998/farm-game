class_name FarmPostcard
extends Control
## The end of the guided start (owner's pick C, 24 Dec): a postcard from Maple, whose letter opened the farm. The
## player's own farm in a photograph (FarmPhoto), its name and day, a line from her, what is open now, and Let's
## farm. Shown once, over everything, with confetti; it gives nothing (the last step has paid already).

const WIDE := 700.0        # the photograph across, at most..
const ASPECT := 1.95       # ..and its width for its height
const ROUND_IT := 0.86     # the card takes this much of the screen's height, at most
const TILT := -0.03        # it lies a little askew (radians), as if put down on a table
const WORDS_WIDE := 16.0 / 9.0   # the words as on a screen this wide at most: wider, the photograph is a strip
const DIM := 0.5           # how dark the farm goes behind it
const OPENS := 34.0        # the pictures of what is open now, across
const OPENS_FIRST := 2     # of what is open now, on the first line when it takes two: its words and one thing

var _dim: ColorRect
var _hold: Control         # what moves as it opens; the card lies on it, turned about its own middle
var _card: PanelContainer
var _shown: TextureRect    # the photograph's place on the card
var _photo: FarmPhoto
var _paper: Control        # the confetti


## Shows it over `hud`.
static func show_over(hud: FarmHud) -> FarmPostcard:
	var card := FarmPostcard.new()
	card.name = "FarmPostcard"   # not-ui (a node's name)
	card._build(hud)
	hud.add_child(card)
	card._open()
	return card


## A card up as the interface goes (a test's, or the game quitting) lets the farm go with it.
func _exit_tree() -> void:
	if not is_queued_for_deletion():
		Game.modal_open = false


func _build(hud: FarmHud) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, DIM)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	_hold = Control.new()
	_hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hold.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_hold)
	_card = PanelContainer.new()
	_card.theme = UiKit.paper_theme()
	UiKit.paper(_card, UiTheme.size("book_margin"))
	_card.resized.connect(_lie)
	_hold.add_child(_card)
	resized.connect(_fit)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(UiTheme.size("row_gap")))
	_card.add_child(col)
	_shown = TextureRect.new()
	_shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_shown.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	col.add_child(_shown)
	col.add_child(_from_maple())
	_paper = Control.new()
	_paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_paper)
	(find_child("GuideOpens", true, false) as Control).add_child(_opens(hud))   # not-ui


## Under the photograph: Maple, the farm's name and day, her line and what is open now, and the button.
func _from_maple() -> Control:
	var gap := int(UiTheme.size("row_gap"))
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", gap)
	var face := HudGoals.picture_of(HudGuide.KEY, UiTheme.size("guide_face"))
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(face)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") / 2.0))
	foot.add_child(words)
	var farm := Game.player.farm_name if Game.player.farm_name != "" else tr("MY_FARM")
	var title := BookPanel.text(UiTheme.tidy(tr("GUIDE_READY_TITLE") % [farm, Game.day_number() - Game.born_day + 1]),
		UiTheme.HEADING)
	title.name = "PostcardTitle"   # not-ui (a node's name)
	title.add_theme_font_override("font", UiTheme.heavy())
	words.add_child(title)
	words.add_child(BookPanel.text(tr("GUIDE_READY_SAYS"), UiTheme.BODY))
	for line: Label in words.get_children():   # (a line each: wrapped, they ask for the height of a narrow column)
		line.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS   # (a long name never widens the card)
	var opens := VBoxContainer.new()
	opens.add_theme_constant_override("separation", 0)
	opens.name = "GuideOpens"   # not-ui (a node's name)
	words.add_child(opens)
	var go := Button.new()
	go.name = "GuideGo"   # not-ui (a node's name)
	go.text = tr("GUIDE_READY_GO")
	go.custom_minimum_size = Vector2(UiTheme.size("button_size") * 2.8, UiTheme.size("button_size"))
	go.focus_mode = Control.FOCUS_NONE
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiKit.primary(go)
	UiFx.press_bounce(go)
	go.pressed.connect(close)
	foot.add_child(go)
	return foot


## What is open now that the guided start is over, as small pictures with their names.
func _opens(hud: FarmHud) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("row_gap")))
	row.add_child(BookPanel.text(tr("GUIDE_OPEN_NOW"), UiTheme.CAPTION, BookPanel.SOFT))
	var what := [["neighbours", tr("GUIDE_OPEN_GOALS")], ["star", tr("GUIDE_OPEN_DAILY")]]
	if Game.offers.gift_shown():
		what.append(["gift", tr("AD_GIFT_BUTTON")])
	for one: Array in what:
		var icon := UiIcon.new()
		icon.kind = one[0]
		icon.custom_minimum_size = Vector2.ONE * OPENS
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") / 2.0))
		pair.add_child(icon)
		pair.add_child(BookPanel.text(str(one[1]), UiTheme.CAPTION))
		row.add_child(pair)
	for words: Label in row.find_children("*", "Label", true, false):   # not-ui (a class name)
		words.autowrap_mode = TextServer.AUTOWRAP_OFF
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return row


func _open() -> void:
	Game.modal_open = true
	_fit()
	var sharp := get_window().size.y / maxf(get_viewport_rect().size.y, 1.0)   # screen px to one of the interface's
	_photo = FarmPhoto.take(self, _shown.custom_minimum_size * sharp)
	add_child(_photo)
	_shown.texture = _photo.get_texture()
	UiFx.open(self, _hold, _dim, true)
	Feedback.moment("level_up_soft")
	Confetti.burst(_paper)


## The photograph as wide as the screen lets it be with the card's words still under it.
func _fit() -> void:
	if not is_inside_tree():
		return
	var view := get_viewport_rect().size
	_break_opens(minf(view.x, view.y * WORDS_WIDE) * ROUND_IT)
	var high := view.y * ROUND_IT - (_card.get_combined_minimum_size().y - _shown.custom_minimum_size.y)
	var wide := minf(WIDE, minf(high * ASPECT, view.x * ROUND_IT))
	_shown.custom_minimum_size = Vector2.ZERO
	# (large words need more: so does it)
	wide = maxf(wide, (_shown.get_parent() as Control).get_combined_minimum_size().x)
	_shown.custom_minimum_size = Vector2(wide, minf(wide / ASPECT, high)).floor()
	_card.reset_size()
	_lie()


## What is open now goes on a second line where one line would make the card wider than `room` (a sharp phone's
## text at its largest: it ran off both sides of the screen, 25 Dec).
func _break_opens(room: float) -> void:
	var opens := find_child("GuideOpens", true, false) as Control   # not-ui
	var row := opens.get_child(0) as Control
	_shown.custom_minimum_size = Vector2.ZERO
	if opens.get_child_count() > 1 or _card.get_combined_minimum_size().x <= room:
		return
	var second := HBoxContainer.new()
	second.add_theme_constant_override("separation", int(UiTheme.size("row_gap")))
	opens.add_child(second)
	while row.get_child_count() > OPENS_FIRST:
		row.get_child(OPENS_FIRST).reparent(second)


func _lie() -> void:
	_card.pivot_offset = _card.size / 2.0
	_card.position = (size - _card.size) / 2.0
	_card.rotation = 0.0 if UiFx.calm() else TILT


func is_open() -> bool:
	return UiFx.is_open(self)


func close() -> void:
	Game.modal_open = false
	UiFx.close(self, queue_free)
