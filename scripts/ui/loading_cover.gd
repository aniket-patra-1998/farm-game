class_name LoadingCover
extends CanvasLayer
## What the player sees while a farm is built and drawn (the game's first, and one opened in place: the showcase,
## back to your own): one of the loading pictures, alive (LoadingScene: the app icon's farm at dusk, dawn or
## night), with the game's name over its sky and, on a plate, the farm's name, a soft pulsing word and a bar that
## fills as the farm is built, over everything, until every thing stands (Objects3D.all_settled) and the frames
## that draw it have settled (`SETTLE_FRAMES` in a row that are quick or steady: `settled_frame`; or
## `MOST_SECONDS` at the latest), then it fades away. While it
## covers, the farm builds for most of every frame (Objects3D.COVERED_BUDGET_MS: as much as leaves the cover's own
## picture moving smoothly) and is not drawn until it stands (so the frames cost nothing but the cover); then, whole
## and in view, every material is drawn (its shaders made) under
## the cover: the farm appears whole, never thing by thing.
## Our own touch (FarmVille showed a loading bar). Off without a screen (tests, CI).

## The farm is ready and the cover begins to fade.
signal lifting

## The tips (locale/strings.csv): one is shown, by chance, each time the farm opens.
const TIPS: Array[String] = ["LOADING_TIP_1", "LOADING_TIP_2", "LOADING_TIP_3", "LOADING_TIP_4", "LOADING_TIP_5",
	"LOADING_TIP_6"]
const SETTLE_FRAMES := 8      # frames in a row this quick..
const SETTLE_MS := 40.0       # ..mean the farm is ready to be seen
const STEADY_MOST_MS := 150.0 # a slow phone's frame this long or shorter, close to the one before, is its pace..
const STEADY_RATIO := 0.25    # ..when it is within this share of the frame before (a first draw's stall is not)
const MOST_SECONDS := 30.0    # never cover the farm longer than this
const FADE_SECONDS := 0.6
const PULSE_RATE := 3.0

const MAKING := 0.5          # the share of the bar that fills while the farm's parts are made (`made`)

static var covering := 0      # covers on the screen now (Objects3D builds at full speed while any is)

## How far along the making of the farm's parts is (FarmMain._open), 0..1; after it its things are built (progress_in).
var made := 1.0:
	set(share):
		made = share
		_parts = true
		process_mode = Node.PROCESS_MODE_ALWAYS   # (all around it stands still meanwhile)

var _parts := false   # it has been up since before the farm was made
var _world: Node3D   # the 3D farm: not drawn while it is still being built under the cover (frames stay cheap)
var _quick := 0
var _last_ms := -1.0
var _shown := 0.0
var _word: Label
var _bar: ProgressBar
var _fading := false


## Covers the screen under `parent` until the farm has settled (nothing without a screen).
static func cover(parent: Node, farm_name: String, world: Node3D = null) -> LoadingCover:
	if DisplayServer.get_name() == "headless":
		return null
	var c := LoadingCover.new()
	c._world = world
	c.layer = 100
	covering += 1
	parent.add_child(c)
	c._build(farm_name)
	return c


## The farm's parts are all made: `world` is watched from here on, and uncovered once its things stand.
func lift_from(world: Node3D) -> void:
	made = 1.0
	process_mode = Node.PROCESS_MODE_INHERIT
	_world = world
	_shown = 0.0
	_show_progress()   # (at once, not a frame later: a farm not built yet is not drawn)


func _build(farm_name: String) -> void:
	var back := ColorRect.new()
	back.color = UiTheme.color("loading_back")
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_STOP   # (no taps reach the farm under it)
	add_child(back)
	back.add_child(LoadingScene.make())
	var edge := UiTheme.size("loading_edge")
	# The game's name over the sky.
	var title := _words(tr("GAME_NAME"), "loading_game")
	title.add_theme_color_override("font_outline_color", UiTheme.color("loading_ink"))
	title.add_theme_constant_override("outline_size", int(UiTheme.size("loading_outline")))
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title.offset_top = edge
	back.add_child(title)
	# The farm's name, how far along it is and a bar, on a dark plate: they read over any of the pictures.
	var plate := PanelContainer.new()
	var pad := int(UiTheme.size("loading_plate_pad"))
	var look := StyleBoxFlat.new()
	look.bg_color = UiTheme.color("loading_plate")
	look.set_corner_radius_all(pad)
	look.set_content_margin_all(pad)
	plate.add_theme_stylebox_override("panel", look)
	plate.custom_minimum_size.x = UiTheme.size("loading_plate_w")
	plate.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	plate.grow_horizontal = Control.GROW_DIRECTION_BOTH
	plate.grow_vertical = Control.GROW_DIRECTION_BEGIN
	plate.offset_top = -edge
	plate.offset_bottom = -edge
	back.add_child(plate)
	var col := VBoxContainer.new()
	plate.add_child(col)
	col.add_child(_words(farm_name, "loading_name"))
	_word = Label.new()
	_word.text = tr("LOADING_FARM")
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.add_theme_color_override("font_color", UiTheme.color("icon_light"))
	col.add_child(_word)
	_bar = UiKit.thin_bar(0.0, 1.0)
	col.add_child(_bar)
	# One thing worth knowing while the farm opens, a different one each time.
	var tip := Label.new()
	tip.name = "LoadingTip"   # not-ui (a node's name)
	tip.text = UiTheme.tidy(tr(TIPS.pick_random()))
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_font_size_override("font_size", UiTheme.font(UiTheme.CAPTION))
	tip.add_theme_color_override("font_color", UiTheme.color("loading_tip"))
	col.add_child(tip)


## A line of bold light words, centred, at the theme's size `role`.
func _words(text: String, role: String) -> Label:
	var words := Label.new()
	words.text = text
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_theme_font_override("font", UiTheme.bold())
	words.add_theme_font_size_override("font_size", UiTheme.text_px(role))
	words.add_theme_color_override("font_color", UiTheme.color("icon_light"))
	return words


## Whether a frame of `ms` (after one of `last_ms`; negative: none) says the farm is drawn and settled: quick
## (under SETTLE_MS), or a slow phone's own steady pace (under STEADY_MOST_MS and within STEADY_RATIO of the frame
## before). A low-end phone that never draws under SETTLE_MS (the Galaxy A05s: ~70-95 ms a frame) was covered for
## MOST_SECONDS at every farm opening; a shader made the first time is a lone long frame, never steady.
static func settled_frame(ms: float, last_ms: float) -> bool:
	if ms < SETTLE_MS:
		return true
	return last_ms > 0.0 and ms <= STEADY_MOST_MS and absf(ms - last_ms) <= last_ms * STEADY_RATIO


## Fills the bar as far as the farm is; returns how much of its things stand (0 while its parts are being made).
func _show_progress() -> float:
	var built := Objects3D.progress_in(get_tree()) if made >= 1.0 else 0.0
	var share := lerpf(MAKING, 1.0, built) if _parts and made >= 1.0 else (made * MAKING if _parts else built)
	_bar.value = share
	if _world != null:
		# Drawing a farm half built is work nobody sees: while it builds, frames draw only the cover, so each
		# gives its time to building. Built, it is drawn under the cover (its materials made) until frames settle.
		_world.visible = built >= 1.0
	_word.text = tr("LOADING_FARM_PERCENT") % UiTheme.number(roundi(share * 100.0)) if built < 1.0 else tr("LOADING_FARM")
	return built


func _process(delta: float) -> void:
	_shown += delta
	if _fading:
		return
	_word.modulate.a = 0.55 + 0.45 * sin(_shown * PULSE_RATE)
	var built := _show_progress()
	if made < 1.0:
		return   # (however long the parts take, there is nothing to uncover yet)
	var ms := delta * 1000.0
	_quick = _quick + 1 if built >= 1.0 and settled_frame(ms, _last_ms) else 0
	_last_ms = ms
	if built >= 1.0:
		StartMarks.mark("things")   # not-ui (every thing stands; what is left is their first drawing)
	if _quick >= SETTLE_FRAMES or _shown >= MOST_SECONDS:
		_fading = true
		StartMarks.mark("lifted")   # not-ui
		lifting.emit()
		covering = maxi(covering - 1, 0)
		if _world != null:
			_world.visible = true
		var fade := create_tween()
		for child in get_children():
			fade.parallel().tween_property(child, "modulate:a", 0.0, FADE_SECONDS)
		fade.finished.connect(queue_free)
