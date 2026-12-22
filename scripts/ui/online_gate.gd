class_name OnlineGate
extends CanvasLayer
## The game plays only online (owner, 25 Nov; docs/PACKS.md, Online): on a phone, the packs' list is fetched
## while the farm opens (AssetPacks.reach), so an online player waits for nothing. Without an answer, this covers
## the game, paused, with the loading screens' night farm behind one of the interface's boxes: "You're offline",
## why, and Retry, until the list comes. A
## connection lost later lets play go on (packs wait and are tried again). It also tries again by itself every few
## seconds, so a phone that was slow to find its network opens without a tap. Off without a phone (tests, CI,
## desktop), when data/packs.json says the game may play offline, and in the benchmark build, which has every file
## and measured nothing under it (two of three phones of the nightly run, seen 22 Dec).

const LAYER := 110   # over the loading cover
const SCENE := "night"   # not-ui (the loading picture behind the box: a farm with its lights on, waiting)
const AGAIN_SECONDS := 6.0   # between its own tries
const VEIL := 0.35       # how far that picture is dimmed, so the box reads first

var _word: Label
var _retry: Button


## Asks the source at the start, and covers the game under `parent` if it does not answer.
static func check(parent: Node) -> void:
	var packs := AssetPacks.shared
	if packs == null or not packs.online_only or not OS.has_feature("android") \
			or StartMarks.benchmark_wanted():   # not-ui
		return
	packs.reach(func(ok: bool) -> void:
		if not ok and is_instance_valid(parent):
			var gate := OnlineGate.new()
			parent.add_child(gate)
			gate._build())


func _build() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	var back := ColorRect.new()
	back.color = UiTheme.color("loading_back")
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(back)
	back.add_child(LoadingScene.make(SCENE))
	var veil := ColorRect.new()
	veil.color = Color(UiTheme.color("frame"), VEIL)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(veil)
	var box := PanelContainer.new()
	UiKit.paper(box, UiTheme.size("book_margin"))
	box.theme = UiKit.paper_theme()
	UiKit.centered(box)
	back.add_child(box)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", UiTheme.size("loading_gap"))
	box.add_child(col)
	var title := Label.new()
	title.text = UiTheme.tidy(tr("OFFLINE_TITLE"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_meta(&"title", true)
	title.add_theme_font_override("font", UiTheme.heavy())
	title.add_theme_font_size_override("font_size", UiTheme.font(UiTheme.TITLE))
	title.add_theme_color_override("font_color", UiTheme.color("ink"))
	var plate := UiKit.title_plate()   # (words stand on paper over the sky: docs/UI.md)
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plate.add_child(title)
	col.add_child(plate)
	SkyBand.under(box, plate)
	_word = Label.new()
	_word.text = UiTheme.tidy(tr("OFFLINE_WHY"))
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_word.custom_minimum_size.x = UiTheme.size("loading_text_w")
	_word.add_theme_color_override("font_color", UiTheme.color("ink"))
	col.add_child(_word)
	_retry = UiKit.primary(Button.new())
	_retry.text = UiTheme.tidy(tr("OFFLINE_RETRY"))
	_retry.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_retry.pressed.connect(_try)
	col.add_child(_retry)
	var again := Timer.new()
	again.wait_time = AGAIN_SECONDS
	again.autostart = true
	again.timeout.connect(_try)
	add_child(again)


func _try() -> void:
	if _retry.disabled:   # (a try is under way)
		return
	_retry.disabled = true
	_word.text = UiTheme.tidy(tr("OFFLINE_TRYING"))
	AssetPacks.shared.reach(func(ok: bool) -> void:
		if ok:
			Game.clock.sync()   # (the time too, now there is a connection: TrustedClock)
			get_tree().paused = false
			queue_free()
		else:
			_retry.disabled = false
			_word.text = UiTheme.tidy(tr("OFFLINE_WHY")))
