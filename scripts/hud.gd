class_name FarmHud
extends CanvasLayer
## The heads-up display, FarmVille's way, built from the kit (UiKit, data/ui_theme.json): the top (coins, cash,
## farm name, XP and level: HudTop), the tool panel (HudTools), the sides (view toggles, menu, zoom, neighbours'
## strip: HudSide), and short messages, the tutorial banner and the placing bar. The panels live in scripts/hud/.

signal tool_selected(tool: String, crop_id: String)
signal place_requested(item_id: String)
signal cancel_place_requested

signal place_stored_requested(index: int)


const SHAPE_WORDS := {Placement.LINE: "SHAPE_LINE", Placement.RING: "SHAPE_RING", Placement.ONE: "SHAPE_ONE",
	Placement.ROW: "SHAPE_ROW"}   # how the placing bar names each way to lay a purchase
const COME_IN := 0.7         # seconds the interface takes to come in over a farm just opened
const REST_FADE := 1.4     # seconds the interface takes to fade away over an idle farm..
const WAKE_FADE := 0.2     # ..and to come back at a touch
const ROLL_TIME := 0.75    # seconds a counter (coins, gems) takes to roll up to a new amount
const AWAY_WAIT := 0.5     # seconds between looks for a panel to close before the away card shows
const TOAST_SECONDS := 1.8 # seconds a message stays before it fades (FloatText.FADE_TIME)
const UPDATE_LOOK_SECONDS := 5.0   # how often a waiting update offer looks for the farm to be free
const TOAST_BELOW := 44.0  # px a message sits below the placing words' row (both at once overlapped, 28 Nov)

const WOOD := Color("#7a4f2c")
const WOOD_DARK := Color("#5c3a1e")
const CREAM := Color("#fbefd2")
const INK := Color("#3a2614")
const SUN := Color("#ffd34d")

const LOCKED := Color("#d8cbb0")
const BUTTON_EDGE := 0.5   # a panel button's edge, against the theme's button border
const PANEL_SCRIPTS := {   # a panel's name -> its script (loaded when first used: the var of that name)
	&"market": "res://scripts/hud/hud_market.gd", &"crafting": "res://scripts/hud/hud_crafting.gd",
	&"buildings": "res://scripts/hud/hud_buildings.gd", &"barn": "res://scripts/hud/hud_barn.gd",
	&"feed": "res://scripts/hud/hud_feed.gd", &"books": "res://scripts/hud/hud_books.gd",
	&"inbox": "res://scripts/hud/hud_inbox.gd", &"settings": "res://scripts/hud/hud_settings.gd",
	&"seeds": "res://scripts/hud/hud_seeds.gd", &"breeding": "res://scripts/hud/hud_breeding.gd",
	&"orders": "res://scripts/hud/hud_orders.gd"}
const STALL_SCRIPT := "res://scripts/hud/market_stall.gd"   # the Market (loaded when first opened)
const SHEET_SCRIPT := "res://scripts/hud/building_sheet.gd"   # a tapped building's sheet (loaded when first tapped)
const REVEAL_SCRIPT := "res://scripts/hud/reveal_card.gd"   # a mystery's reveal (made when first opened)
const AWAY_SCRIPT := "res://scripts/hud/away_card.gd"   # While you were away (made when first shown)
const LEVEL_SCRIPT := "res://scripts/level_up_popup.gd"   # the level-up celebration (made at the first level up)


var top: HudTop
var goals: HudGoals   # the goal faces under the coin meter and the goal sheet
var doors: HudDoors   # the player's card and the feature doors at the left (owner's pick A, 2 Dec)
var repairs: HudRepairs   # Repair all's price card (made when first opened, then kept)
var quests: HudQuests   # the compact quests pop-up beside the doors
var hub: HudHub   # the farm hub the player's card opens
var tips: HudTips   # one short tip the first time a feature is met
var intro: HudIntro   # a brand-new farm's first screen (its name, farmer and region)
var reveals: HudReveal   # the tools and menu buttons a new farm sees as goals need them
var sheet   # a tapped home's sheet, a BuildingSheet (made when first needed, then kept; untyped, not named here)
var bubble: HudBubble   # what a tapped thing says about itself, above it
var tray: HudTray       # the tools a tapped plot wants, beside it (and its vehicles)
var expand_tag: HudExpandTag   # the next land's tag on the farm's edge (its size and price; opens the land card)
var drift: SnowDrift      # snowflakes that drift down while it snows, to catch
var moments: HudMoments   # the game's moments told as cards (a find, a star, the farm grown)
var merge_check: MergeCheck   # the box before two homes merge: what goes to the Barn for it
var sell_check: SellCheck   # the sale's box before something worth keeping is sold (docs/QOL.md)
var undo: HudUndo         # Undo for rearranging (DecorEdits)
var login: HudLogin       # the daily login board (the week's gifts, VIP points)
var tools: HudTools
var side: HudSide
var ads: HudAds   # the rewarded ads on the farm: the Free gift button and Revive (owner's picks, 28 Nov)
var guide: HudGuide   # the guided start: a new farm's first steps, one at a time (owner's pick A, 28 Nov)
var helpers: HudHelpers   # the helpers' flower, bottom left
var interface_hidden := false
var camera: FarmCamera              # set by Main, for the zoom buttons
var grid: FarmGrid                  # set by Main: what is being moved (the placing bar's Turn button)
var travel_to: Callable             # set by Main: goes to a spot {at} (FarmGrid.spots_of)
var go_to: Callable                 # set by Main: goes to the nearest thing of a kind ("ripe", "hungry"...)
var make_room := Callable()         # set by Main: (uid, px): the view shows building `uid` over a panel that high
var resting := false                # the interface has faded away over an idle farm (set_resting)
var next_ready: Callable            # set by Main: goes to the next thing ready to take
var fit_view: Callable              # set by Main: shows the whole farm
var book: BookPanel      # every full panel opens in it (panels and the sheet reach it as hud.book)
var building_uid := -1   # the building whose panel is open
# Each panel's script is loaded by path the first time it is used (or soon after the first screen: _load_panels),
# never named as a class here: naming them compiled them and all they name (~3.6k lines) before the farm appeared
# (docs/PERF_RUN.md, the start).
var market:   # an untyped panel (its class is not named here)
	get: return _panel(&"market")
var crafting:
	get: return _panel(&"crafting")
var buildings:
	get: return _panel(&"buildings")
var barn:
	get: return _panel(&"barn")
var feed:
	get: return _panel(&"feed")
var breeding:
	get: return _panel(&"breeding")
var orders:
	get: return _panel(&"orders")
var books:
	get: return _panel(&"books")
var inbox:
	get: return _panel(&"inbox")
var settings:
	get: return _panel(&"settings")
var seeds:
	get: return _panel(&"seeds")

var _plant_at := -1        # the plowed plot whose tap opened the seeds (planted with the pick)
var _stall   # the Market, a MarketStall (made when first opened; untyped, not named here: compiled when first opened)
var _seed_for := ""   # a planting vehicle waiting for its seed from the seed list ("" for the Plant tool)
var _reveal: Variant   # (a RevealCard) the reveal of a mystery egg or box (made when first needed, then kept)
var _away: Variant   # (an AwayCard) the While you were away card (made when first needed, then kept)
var _rest_tween: Tween
var _toast: Label
var _toast_tween: Tween
var _toast_holder: CenterContainer
var _tutorial: Label
var _level_popup: Variant   # (a LevelUpPopup) made at the first level up, in _level_slot
var _level_slot: Control   # where the level-up stands among the HUD's layers
var _placing_bar: PanelContainer
var _placing_label: Label
var _turn_button: Button
var _shape_row: HBoxContainer   # the placing bar's way to lay a purchase: Line | Ring, One | Row (and its gap)
var _shape_key := ""            # what the chips show now: rebuilt only when it changes, not at every tile dragged


var _shown := {"coins": -1.0, "gems": -1.0}   # what each counter shows while it rolls toward the real amount

var _rolls := {}   # counter -> its rolling Tween

# The panels moved out of this class (scripts/hud/): each builds its content into the book.
var _root: Control   # the interface's root, kept inside the safe area
var _panels := {}   # a panel's name -> the panel, made the first time it is asked for



## The panel called `id` (PANEL_SCRIPTS), made the first time it is asked for.
func _panel(id: StringName) -> Variant:
	if not _panels.has(id):
		_panels[id] = (load(PANEL_SCRIPTS[id]) as GDScript).new(self)
	return _panels[id]


## The panels' scripts compiled soon after the first screen, one a frame (under the loading cover, while the farm
## builds), so the first tap on a menu does not wait for its script; first, the pictures' renderer (ItemIcons).
func _load_panels() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	ItemIcons.start(self)   # the shop's pictures, made from the models when first missing (shipped ones load at once)
	for path: String in PANEL_SCRIPTS.values() + [SHEET_SCRIPT, REVEAL_SCRIPT, AWAY_SCRIPT, LEVEL_SCRIPT]:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		load(path)


## The top strip the counters stand in (the camera keeps the farm's middle clear of it), at the interface's scale.
static func top_h() -> float:
	return UiTheme.size("top_height")


## And the bottom one the tool panel stands in.
static func bottom_h() -> float:
	return UiTheme.size("bottom_height")

func _ready() -> void:
	layer = 10 # above the sky, the farm and the night lights
	if not get_tree().node_added.is_connected(UiKit.let_drag_through):   # (every list scrolls under a finger's drag)
		get_tree().node_added.connect(UiKit.let_drag_through)
	if not get_tree().node_added.is_connected(UiKit.fit_finger):   # (every small button a fingertip's tap)
		get_tree().node_added.connect(UiKit.fit_finger)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _make_theme()
	add_child(root)
	_root = root
	_fit_safe_area()
	get_viewport().size_changed.connect(_fit_safe_area)
	doors = HudDoors.new(self)
	top = HudTop.new(self)
	top.build(root)
	top.sky_tapped.connect(_sky_tapped)
	side = HudSide.new(self)
	side.build(root)
	goals = HudGoals.new(self)
	intro = HudIntro.new(self)
	tools = HudTools.new(self)
	tools.build(root)
	reveals = HudReveal.new(self)
	reveals.build()
	helpers = HudHelpers.new(self)
	helpers.build(root)
	_build_tutorial(root)
	guide = HudGuide.new(self)
	guide.build(root, top_h() + 8)
	_build_toast(root)
	expand_tag = HudExpandTag.new(self)   # (on the farm's edge: under the bubbles, trays and panels)
	root.add_child(expand_tag)
	bubble = HudBubble.new(self)
	root.add_child(bubble)
	tray = HudTray.new(self)
	root.add_child(tray)
	drift = SnowDrift.new(self)   # (snowflakes drifting down while it snows, under the moments and panels)
	root.add_child(drift)
	moments = HudMoments.new(self)
	root.add_child(moments)
	Game.moment.connect(moments.tell)
	Game.building_upgraded.connect(_make_way)
	sell_check = SellCheck.new(self)
	root.add_child(sell_check)
	merge_check = MergeCheck.new(self)
	root.add_child(merge_check)
	login = HudLogin.new(self)
	root.add_child(login)
	undo = HudUndo.new(self)   # (over the tools, for a few seconds after a free edit: DecorEdits)
	root.add_child(undo)
	quests = HudQuests.new(self)
	root.add_child(quests)
	hub = HudHub.new(self)
	root.add_child(hub)
	tips = HudTips.new(self)
	_build_placing_bar(root)
	book = BookPanel.new()
	root.add_child(book)
	goals.build(root)   # (after the book: a goal change refreshes an open sheet)
	root.move_child(goals.column, expand_tag.get_index())   # ..but drawn under every box that opens (owner)
	doors.build(root)
	root.move_child(doors.column, expand_tag.get_index())
	ads = HudAds.new(self)   # (the Free gift door's, and Revive over the tools)
	ads.build(root)
	root.move_child(ads.rescue, expand_tag.get_index())
	# One window at a time: a panel opened from the HUD (Seeds, Market, the album...) puts a building's sheet away,
	# as a sheet opening closes the panel (show_building); else the sheet stayed drawn over the panel.
	book.opened.connect(func() -> void:
		if sheet != null and sheet.is_open():
			sheet.close())
	_level_slot = Control.new()   # (an empty full-screen layer: the level-up is made in it when first needed)
	_level_slot.name = "LevelSlot"   # not-ui
	_level_slot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_level_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_level_slot)
	Game.leveled_up.connect(_celebrate)
	Game.leveled_up.connect(func(_l: int) -> void:
		Feedback.moment("level_up"))
	Game.collections_changed.connect(_refresh_book)
	Game.ribbons_changed.connect(_refresh_book)
	Game.objects_changed.connect(_refresh_book)
	Game.object_changed.connect(func(_uid: int) -> void: _refresh_book())
	Game.coins_changed.connect(func(_c: int) -> void: _refresh_book())
	Game.coins_changed.connect(func(_c: int) -> void: _refresh())
	Game.gems_changed.connect(func(_g: int) -> void: _refresh())
	Game.gem_ask.connect(_gem_preview)
	Game.inventory_changed.connect(_refresh_book)
	Game.farm_expanded.connect(func(_s: int) -> void: _refresh_book())
	Game.xp_changed.connect(func(_x: int, _l: int) -> void: _refresh())
	Game.tutorial_changed.connect(func(_s: int) -> void: _refresh_tutorial())
	Game.goals_changed.connect(_refresh_tutorial)   # (a new farm's floating words are the Welcome chain's)
	Game.away_recap.connect(_show_away)
	var tick := Timer.new()
	tick.wait_time = 1.0
	tick.autostart = true
	tick.timeout.connect(_refresh_clock)
	add_child(tick)
	_refresh()
	_refresh_clock()
	_refresh_tutorial()
	_load_panels()


# ---------------------------------------------------------------- layout


## Keeps the whole interface inside the screen's safe area (clear of a notch, a camera hole, rounded corners
## and the gesture bar): the root's edges move in by the insets, and everything is laid out inside it.
func _fit_safe_area() -> void:
	var inset := Display.safe_insets(get_viewport())
	_root.offset_left = inset.x
	_root.offset_top = inset.y
	_root.offset_right = -inset.z
	_root.offset_bottom = -inset.w


func _build_placing_bar(root: Control) -> void:
	# The placing hint in floating words with Turn and Cancel as small round buttons beside it: no box.
	_placing_bar = PanelContainer.new()
	_placing_bar.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("section_gap")))
	_placing_bar.add_child(row)
	_placing_label = FloatText.label("", 20)
	_placing_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_placing_label)
	# How a purchase is laid (chips, as the Market's): rebuilt as the hand changes.
	_shape_row = HBoxContainer.new()
	_shape_row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	_shape_row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(_shape_row)
	# What is in hand turns here before it lands, a purchase as much as a piece being moved (FarmVille's rotate,
	# folded into placing); only the hand turns, so a cancelled move leaves the piece as it was.
	_turn_button = FloatText.action("turn", tr("TURN"))
	_turn_button.pressed.connect(func() -> void:
		if grid != null:
			grid.placement.turn_in_hand())
	row.add_child(_turn_button)
	var cancel := FloatText.action("cross", tr("CANCEL"))
	cancel.pressed.connect(func() -> void: cancel_place_requested.emit())
	row.add_child(cancel)
	UiFx.close(_placing_bar)   # (it starts hidden: off the screen it closes at once)
	_top_holder(root, top_h() + 10).add_child(_placing_bar)


## Shows the placement banner; empty text hides it.
func show_placing(text: String) -> void:
	if text != "":
		_placing_label.text = text
		_turn_button.visible = grid != null and grid.placement.can_turn_in_hand()
		_fill_shapes()
		UiFx.open_with(_placing_bar, UiFx.fade_look(_placing_bar))
	else:
		UiFx.close(_placing_bar)   # (its words and buttons stay as they fade)
	_refresh_tutorial()


## The placing bar's chips for how a purchase is laid: each shape `Placement.shapes()` offers, the one in hand lit,
## and for a row the gap between its pieces (a press steps it 0, 1, 2).
func _fill_shapes() -> void:
	var p: Placement = grid.placement if grid != null else null
	var offered: Array[String] = p.shapes() if p != null else []
	var key := "" if offered.is_empty() else "%s|%s|%d" % [",".join(offered), str(p.state.get("shape", "")),
		int(p.state.get("gap", 0))]   # not-ui
	if key == _shape_key:
		return
	_shape_key = key
	for c in _shape_row.get_children():
		_shape_row.remove_child(c)
		c.queue_free()
	_shape_row.visible = not offered.is_empty()
	for shape: String in offered:
		var chip := UiKit.chip_button(tr(SHAPE_WORDS[shape]), str(p.state.get("shape", "")) == shape)
		chip.name = "Shape_" + shape   # not-ui (a node's name)
		chip.pressed.connect(func() -> void: p.set_shape(shape))
		_shape_row.add_child(chip)
	if p != null and str(p.state.get("shape", "")) == Placement.ROW:
		var gap := UiKit.chip_button(tr("ROW_GAP") % int(p.state.get("gap", 0)), false)
		gap.name = "Shape_gap"   # not-ui (a node's name)
		gap.pressed.connect(func() -> void: p.next_gap())
		_shape_row.add_child(gap)


## The clock tapped: its words (the season and the sky); on the showcase farm it tries the next weather instead, so
## every weather can be seen there (owner, 19 Nov), then back to the real one.
func _sky_tapped() -> void:
	if Game.in_showcase():
		var states: Array = Weather.ORDER + ["fog"]
		var at := states.find(Game.weather_override)
		if at + 1 < states.size():
			ShowcaseFarm.try_weather(str(states[at + 1]))
			show_message(tr("SHOWCASE_WEATHER") % tr(str(Weather.NAMES[Game.weather_override])))
		else:
			ShowcaseFarm.try_weather("")
			show_message(tr("SHOWCASE_WEATHER_REAL"))
		Game.weather_fx.try_weather(Game.weather_override)   # (its spoiling shows at once: WeatherEffects)
		return
	var words := "%s · %s" % [tr("SEASON_" + Game.season().to_upper()), tr(Game.weather()["name"])]
	if top.forecast.text != "":   # (the forecast, read here: owner, 4 Dec, no line over the farm)
		words += "\n" + top.forecast.text
	show_message(UiTheme.tidy(words))


## Opens the seeds: the Market's Seeds page (FarmVille's way: the Plant tool and a plowed plot both open it).
func show_seeds() -> void:
	_seed_for = ""
	_plant_at = -1
	tray.forget_seed()
	stall().open(load(STALL_SCRIPT).SEEDS)


## A plowed plot tapped by hand (FarmGrid.seeds_wanted): the seeds open, and the one picked plants it.
func seeds_for_plot(plot: int) -> void:
	show_seeds()
	_plant_at = plot


## A planting vehicle (a seeder, the combine) chosen: its seed is picked first, from the same list, and the vehicle
## is then in hand with it (owner, 19 Nov: you had to pick a seed in the Seeds menu before choosing the combine,
## or it only plowed).
func use_vehicle(vehicle_id: String) -> void:
	var job := str(Game.item_data(vehicle_id).get("job", ""))
	if job in ["plant", "all"]:
		show_seeds()
		_seed_for = vehicle_id   # (after the seeds open: the pick goes to the vehicle)
		return
	close_panels()
	tool_selected.emit("vehicle", vehicle_id)


## A seed picked: it goes in hand, and the Plant tool lights; or, for a planting vehicle, it goes in the vehicle.
func choose_seed(crop_id: String) -> void:
	book.close_panel()
	if stall_up():
		_stall.close()
	if _seed_for != "":
		var vehicle := _seed_for
		_seed_for = ""
		if grid != null:
			grid.last_crop = crop_id
		tool_selected.emit("vehicle", vehicle)
		return
	if tray.take_seed(crop_id):   # (picked from the plot tray: back to its plot with that seed, hand still in hand)
		return
	tool_selected.emit("plant", crop_id)
	tools.show_tool("plant")
	tools.show_does_both()
	var at := _plant_at
	_plant_at = -1
	if at >= 0 and grid != null:
		grid.work_plot(at)   # (the plot that asked is planted at once; the seed stays in hand for the rest)
	show_message(tr("TAP_PLOWED_PLOTS_TO_PLANT") % Game.crops[crop_id]["name"])


## Hides the whole interface (for looking at the farm, or a screenshot), or shows it again.
func set_interface_hidden(on: bool) -> void:
	interface_hidden = on
	var all: Array[Control] = top.hideable()
	all.append(tools.panel)
	all.append_array(side.hideable())
	all.append(ads.rescue)
	for c in all:
		c.visible = not on
	if not on:
		ads.refresh()   # (its offers show only while an ad can be watched)
	guide.refresh()
	goals.update()


## Fades the whole interface away over an idle farm (Main, after Balance `feel.idle_view_seconds` with no touch),
## or brings it back at the next touch. Unlike the eye, nothing is hidden for good: it is a rest, not a mode.
func set_resting(on: bool) -> void:
	if resting == on:
		return
	resting = on
	if _rest_tween != null:
		_rest_tween.kill()
	_rest_tween = create_tween()
	_rest_tween.tween_property(_root, "modulate:a", 0.0 if on else 1.0, REST_FADE if on else WAKE_FADE)


## The interface comes in over a farm just opened, after `wait` seconds (FarmMain._settle_in).
func come_in(wait: float) -> void:
	if resting:
		return
	if _rest_tween != null:
		_rest_tween.kill()
	_root.modulate.a = 0.0
	_rest_tween = create_tween()
	_rest_tween.tween_property(_root, "modulate:a", 1.0, COME_IN).set_delay(wait)


## Whether something is up that a player may be reading (a home's sheet, the away card): the interface doesn't
## fade from under it.
func reading() -> bool:
	return (sheet != null and sheet.is_open()) or (_away != null and UiFx.is_open(_away))


## A level-up waits while a big card (a find, a visitor) is up, so one popup shows at a time (a level reached by
## the card's own Collect, or by a harvest while a find shows, once popped over it, 6 Dec).
func _celebrate(lvl: int) -> void:
	if moments.big_up():
		get_tree().create_timer(HudMoments.WAIT).timeout.connect(_celebrate.bind(lvl))
		return
	level_popup().call("celebrate", lvl)


## The level-up celebration (LevelUpPopup), made the first time it is needed.
func level_popup() -> Control:
	if _level_popup == null:
		_level_popup = (load(LEVEL_SCRIPT) as GDScript).new()
		_level_slot.add_child(_level_popup)
	return _level_popup


## The reveal of a mystery opened from a panel (an egg's colour name or RevealCard.BOX): it shakes, bursts, and
## what was inside is named in its rarity's colours, over everything.
func reveal(what: String, title: String, prize: String, rarity: String) -> void:
	if _reveal == null:
		_reveal = (load(REVEAL_SCRIPT) as GDScript).new()
		add_child(_reveal)   # (over the panels: it is the last thing added)
	_reveal.move_to_front()
	_reveal.play(what, title, prize, rarity)


## While you were away, as a card of rows (Game.away_recap). It waits for a panel that opened first (the daily
## gift) to close.
func _show_away(rows: Array, notes: Array) -> void:
	if Game.modal_open:
		get_tree().create_timer(AWAY_WAIT).timeout.connect(_show_away.bind(rows, notes))
		return
	if _away == null:
		_away = (load(AWAY_SCRIPT) as GDScript).new(self)
		_root.add_child(_away)
	_away.open(rows, notes)


## The zoom buttons: in or out about the middle of the screen, or 0 for the whole farm.
func zoom_view(factor: float) -> void:
	if factor <= 0.0:
		if fit_view.is_valid():
			fit_view.call()
	elif camera != null:
		camera.zoom_by(factor, get_viewport().get_visible_rect().size / 2.0)


func _build_tutorial(root: Control) -> void:
	_tutorial = FloatText.label("", 24, SUN)   # (the next step in floating words, sun-yellow: no box)
	_top_holder(root, top_h() + 12).add_child(_tutorial)


func _refresh_tutorial() -> void:
	var text := Game.tutorial_text()
	_tutorial.text = text
	_tutorial.visible = text != "" and not (_placing_bar and UiFx.is_open(_placing_bar)) and not HudGuide.guiding()
	# Keep messages clear of the tutorial banner while it shows.
	var y := top_h() + (80.0 if _tutorial.visible else 16.0)
	_toast_holder.offset_top = y
	_toast_holder.offset_bottom = y + 60.0


## A full-width strip under the top bar that keeps its child centred whatever its text.
func _top_holder(root: Control, y: float) -> CenterContainer:
	var holder := CenterContainer.new()
	holder.set_anchors_preset(Control.PRESET_TOP_WIDE)
	holder.offset_top = y
	holder.offset_bottom = y + 60.0
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(holder)
	return holder


func _build_toast(root: Control) -> void:
	_toast = FloatText.label("", 22)   # (floating words, no box: FloatText)
	_toast.modulate.a = 0.0
	_toast_holder = _top_holder(root, top_h() + 16 + TOAST_BELOW)   # (under the placing words, not over them)
	_toast_holder.add_child(_toast)


# ---------------------------------------------------------------- updates


## A newer test build (UpdateCheck): a short card offers it once the farm is free (no panel, no guided step),
## its Update opening the APK, which Android installs over this one with the farm kept.
func offer_update(url: String) -> void:
	while Game.modal_open or HudGuide.guiding():
		await get_tree().create_timer(UPDATE_LOOK_SECONDS).timeout
		if not is_inside_tree():
			return
	book.open_panel(tr("UPDATE_READY"), func(content: VBoxContainer) -> void:
		content.add_child(BookPanel.text(tr("UPDATE_READY_SAYS"), UiTheme.BODY))
		var go := UiKit.primary(panel_button(tr("UPDATE_NOW")))
		go.name = "UpdateNow"   # not-ui (a node's name)
		go.size_flags_horizontal = Control.SIZE_SHRINK_END
		go.pressed.connect(func() -> void:
			OS.shell_open(url)
			book.close_panel())
		content.add_child(go), BookPanel.Shape.LIST, true)


func show_message(text: String) -> void:
	_toast.text = UiTheme.tidy(text)
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, FloatText.RISE_TIME)
	_toast_tween.tween_interval(TOAST_SECONDS)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, FloatText.FADE_TIME)


# ---------------------------------------------------------------- rolling counters and reward targets


## Where flying coins and XP stars land (screen positions).
func coins_target() -> Vector2:
	return top.coins.get_global_rect().get_center()


func xp_target() -> Vector2:
	return top.xp.get_global_rect().position + top.xp.star_centre()


## A quick swell as a reward lands on a counter.
func pulse(which: String) -> void:
	if which == "coins":
		Feedback.moment("coin_land")  # each coin chinks as it lands
	UiFx.pulse(top.coins if which == "coins" else top.xp)


func _set_shown(which: String, v: float) -> void:
	_shown[which] = v
	(top.coins_label if which == "coins" else top.gems_label).text = UiTheme.number(int(round(v)))


## While a gem button is armed (GemAsk) the gem meter shows what would be left, in the short-of colour; then the
## amount there is again.
func _gem_preview(gems: int) -> void:
	if top == null or top.gems_label == null:
		return
	var left := Game.gems - gems if gems > 0 else Game.gems
	top.gems_label.text = UiTheme.number(left)
	top.gems_label.add_theme_color_override("font_color", UiTheme.color("price_short" if gems > 0 else "ink"))
	_shown["gems"] = float(left)
	if gems > 0:
		UiFx.pulse(top.gems)


## A counter (coins, gems) rolls up to the new amount instead of jumping; a spend snaps down at once.
func _roll(which: String, to: int) -> void:
	var at := float(_shown[which])
	var rolling: Tween = _rolls.get(which)
	if at < 0.0 or to < at:
		if rolling != null and rolling.is_valid():
			rolling.kill()
		_set_shown(which, to)
		return
	if is_equal_approx(at, float(to)):
		return
	if rolling != null and rolling.is_valid():
		rolling.kill()
	rolling = create_tween()
	rolling.tween_method(func(v: float) -> void: _set_shown(which, v),
		at, float(to), ROLL_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_rolls[which] = rolling


func _refresh() -> void:
	var lvl := Game.level()
	var lo := Game.xp_for_level(lvl)
	var hi := Game.xp_for_level(lvl + 1)
	_roll("coins", Game.coins)
	_roll("gems", Game.gems)
	var ratio := clampf(float(Game.xp - lo) / maxf(hi - lo, 1.0), 0.0, 1.0)
	# The bar fills smoothly; on a level-up it starts again from the new level.
	if top.xp.level != lvl or ratio < top.xp.ratio:
		top.xp.ratio = ratio
	else:
		var tw := top.xp.create_tween()
		tw.tween_property(top.xp, "ratio", ratio, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	top.xp.level = lvl
	top.xp.numbers = tr("XP_2") % [UiTheme.number(Game.xp), UiTheme.number(hi)]



func _refresh_clock() -> void:
	var hour := DayCycle.local_hour(Game.look_now(), DayCycle.device_bias_minutes())
	var weather := Game.weather()
	var state := str(weather.get("seen", "clear"))
	# (with "Always daytime" on, the sun icon: the icon follows the light, in this season's day)
	var lit := DayCycle.lit_hour(DayCycle.summer_hour(hour, Game.season()))
	var night := lit < DayCycle.SUNRISE or lit >= DayCycle.SUNSET
	top.weather_icon.kind = "moon" if state == "clear" and night else str(HudTop.WEATHER_ICONS.get(state, "sun"))
	top.clock.text = DayCycle.clock_text(hour)
	# One message at a time at the top (owner, 19 Nov: three lines stacked over the farm): while a step's hint
	# shows, the forecast waits.
	var hinting := _tutorial != null and _tutorial.visible
	top.show_forecast(Game.forecast() if Season.enabled() and not hinting else {})


# ---------------------------------------------------------------- menus


func _refresh_book() -> void:
	var pt := PerfReadout.start()
	_refresh_book_timed()
	PerfReadout.stop("hud_book_refresh", pt)


func _refresh_book_timed() -> void:
	if book.is_open():
		book.refresh()


func show_collections() -> void:
	book.open_panel(tr("COLLECTIONS"), books.build_collections)


## The panel named `panel` (DecorationDef.OPENS: a tap on the farm's mailbox opens the inbox).
func show_panel(panel: String) -> void:
	match panel:
		"inbox":
			show_inbox()
		"land":   # not-ui (the next land's strip on the farm's edge was tapped)
			show_land()


## The order board (OrderSystem, HudOrders).
func show_orders() -> void:
	book.open_panel(tr("ORDERS"), orders.build)   # (wide: the orders side by side as tiles)


func show_inbox() -> void:
	var note := Game.social.settle()
	if note != "":
		show_message(note)
	book.open_panel(tr("INBOX"), inbox.build_inbox)


func show_ribbons() -> void:
	book.open_panel(tr("RIBBONS"), books.build_ribbons)


func show_settings() -> void:
	book.open_panel(tr("SETTINGS"), settings.build_settings, BookPanel.Shape.LIST)


func show_market() -> void:
	stall().open()   # (the market stall, docs/MARKET.md: its front page of categories)


## The Market on its Gems page (the gem meter's +).
func show_gems() -> void:
	stall().open(load(STALL_SCRIPT).GEMS)


## The Market on the shelf that sells `id` (an item or a kind; the first shelf after Seeds for anything else).
func show_market_for(id: String) -> void:
	stall().open(id)


## The Market with its land card open (the expansion tag and the dashed land on the farm's edge).
func show_land() -> void:
	stall().open(load(STALL_SCRIPT).LAND)
	stall().show_detail(load(STALL_SCRIPT).LAND)


## The market stall (MarketStall), made when first opened.
## Whether the Market stall is up (without making it).
func stall_up() -> bool:
	return _stall != null and _stall.is_open()


func stall() -> Control:
	if _stall == null:
		_stall = load(STALL_SCRIPT).new(self)
		add_child(_stall)   # (over the interface: it is the last thing added)
	_stall.move_to_front()
	# The game's messages over the Market, not under it (a tester, 14 Dec: expanding from the Market "shows
	# nothing": its message and its card were drawn behind it).
	if _toast_holder.get_parent() != self:
		_toast_holder.reparent(self)
	_toast_holder.move_to_front()
	return _stall


## The goal sheet (Story, Today, Projects).
## Goes to where `id` is had, and lights it there (owner, 2 Dec: every "go" lands on the thing): a crop's seed on
## the Market's Seeds page, a good at the building that makes it (its recipe lit), anything else on its Market
## page. Whether there was somewhere to go.
func get_thing(id: String) -> bool:
	if id == "":
		return false
	if Game.crops.has(id):
		show_market_for(id)
		return true
	if Game.catalog.get_def(id) is RecipeDef:
		var at := HudGoals.craft_place(id)
		if at.has("building"):
			open_on(int(at["building"]), id)
		else:
			show_market_for(str(at["market"]))
		return true
	if Game.name_of(id) != "":
		show_market_for(id)
		return true
	return false


## Opens building `uid`'s sheet on `recipe`, lit in its list.
func open_on(uid: int, recipe: String) -> void:
	close_panels()
	if crafting != null and recipe != "":
		crafting.set("_recipe", recipe)
	show_building(uid)
	if recipe != "":
		_light_in_sheet(recipe)


func _light_in_sheet(id: String) -> void:
	for i in 3:
		await get_tree().process_frame   # (the sheet opens and fills first)
	if sheet != null and sheet.is_open():
		Spotlight.show(sheet, id)


## The price card of repairing everything worn (the Repair all button).
func show_repairs() -> void:
	if repairs == null:
		repairs = HudRepairs.new(self)
		quests.get_parent().add_child(repairs)
	repairs.open()


## The quests' door: the goal sheet on the tab with something to collect, else today's.
func show_quests(key := "") -> void:
	if key == "":
		for k: String in Game.goals.open_keys():
			if Game.goals.is_done(k):
				key = k
				break
	quests.open(HudQuests.kind_of(key) if key != "" else "daily", key)


## The player's card: the farm hub (who you are, VIP, the daily gift's week, the pass).
func show_hub(to := "me") -> void:
	hub.open(to)



## Opened when a building that isn't ready is tapped.
func show_building(uid: int) -> void:
	var pt := PerfReadout.start()
	show_building_timed(uid)
	PerfReadout.stop("open_building", pt)


func show_building_timed(uid: int) -> void:
	building_uid = uid
	var o := Game.object_by_uid(uid)
	PerfReadout.note(str(o.get("id", "")))   # (a building opened)
	if o.is_empty():
		return
	if not o.get(Game.WRECK, false) and Game.breeding.born(o) and breeding.greet(o):
		return   # (a newborn waiting, seen for the first time: straight to its page)
	if o.get(Game.WRECK, false):   # (the old Tractor: what rebuilds it, or when that begins)
		var key := "project:" + Game.WRECK_PROJECT
		if Game.goals.open_keys().has(key):
			goals.show_goal(key)
		else:
			show_message(tr("WRECK_LATER"))
		return
	if Game.merges.is_egg(o):   # (a merged home's egg: ready, it hatches; else its page says how long)
		if not Game.merges.can_hatch(o) or not Game.merges.hatch(uid):
			MergePage.open(self, str(o["id"]))
		return
	if Game.landmarks.is_landmark(o):   # (a landmark has its own page: LandmarkPage)
		LandmarkPage.open(self, uid)
		return
	var sheet_script: GDScript = load(SHEET_SCRIPT)
	if sheet_script.suits(o):
		# Every building (and an animal to feed, a young one, a bloom, a vehicle) opens as its sheet at the bottom,
		# the farm still in view: everything it does is in it.
		if sheet == null:
			sheet = sheet_script.new(self)
			book.get_parent().add_child(sheet)
		book.close_panel()
		sheet.open(uid)


## A building's everything: its sheet, tall. A building has no other window (the sheet holds its pages).
func open_full_panel(uid: int) -> void:
	show_building(uid)
	if sheet != null and sheet.is_open():
		sheet.make_tall()


## The panel or sheet on screen shows things as they are now (a card picked, a sale): built again, once a frame.
## (A building's pages are built by the same builders whether they are in the sheet or a panel.)
func refresh_panels() -> void:
	var pt := PerfReadout.start()
	refresh_panels_timed()
	PerfReadout.stop("refresh_panels", pt)


func refresh_panels_timed() -> void:
	if book.is_open():
		book.refresh()
	elif sheet != null and sheet.is_open():
		sheet.refill_soon()


## The panel or sheet on screen back at its top (a recipe picked shows at the top).
func scroll_panels_to_top() -> void:
	if book.is_open():
		book.scroll_to_top()
	elif sheet != null and sheet.is_open():
		sheet.scroll_to_top()


## Every panel and sheet away: something was taken in hand (to place, to drive), the farm comes back in view.
## Back (Android's, or Escape): closes what is on top, one thing a press: a reveal, a level-up, a card, the
## daily board, the away card, a pop-up, the Market (page by page), a panel, a building's sheet; then a thing in
## hand is put away and the tool goes back to the hand. On the bare farm: "Press Back again to leave" (Android
## games' way). Whether
## something was closed (false: nothing was up).
func go_back() -> bool:
	for card: Variant in [_reveal, _level_popup]:   # (made when first needed)
		if card != null and card.back():
			return true
	if sell_check.back() or merge_check.back() or moments.back() or login.back() or (guide != null and guide.back()):
		return true
	if _away != null and is_instance_valid(_away) and (_away as Control).visible:
		_away.close()
		return true
	if side.more.is_open():
		side.more.shut()
		return true
	if hub.is_open():
		hub.close()
		return true
	if quests.is_open():
		quests.close()
		return true
	if repairs != null and repairs.is_open():
		repairs.close()
		return true
	if _stall != null and _stall.back():
		return true
	if book.is_open():
		book.close_panel()
		return true
	if sheet != null and sheet.is_open():
		sheet.close()
		return true
	if grid != null and not grid.placing.is_empty():
		cancel_place_requested.emit()
		return true
	if grid != null and grid.tool != "hand":
		tool_selected.emit("hand", "")
		tools.show_tool("hand")
		return true
	return false


## Building `uid` has just been built or grown: its own sheet or page gets out of the way of the show over it.
func _make_way(uid: int, _level: int) -> void:
	if (sheet != null and sheet.is_open() and sheet.uid() == uid) or Game.landmarks.is_landmark(Game.object_by_uid(uid)):
		close_panels()


func close_panels() -> void:
	if repairs != null and repairs.visible:
		repairs.close()
	if quests != null and quests.visible:
		quests.close()
	if hub != null and hub.visible:
		hub.close()
	book.close_panel()
	if _stall != null and _stall.is_open():
		_stall.close()
	if sheet != null:
		sheet.close()


func panel_button(words: String) -> Button:
	var b := Button.new()
	b.text = UiTheme.tidy(words)
	b.custom_minimum_size = Vector2(UiTheme.size("panel_button_width"), UiTheme.size("panel_button_height"))
	b.focus_mode = Control.FOCUS_NONE
	UiFx.press_bounce(b)
	return b


# ---------------------------------------------------------------- theme


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = UiTheme.font(UiTheme.BODY)   # (panel words are body text; titles and headings say so)

	var panel := StyleBoxFlat.new()
	panel.bg_color = WOOD
	panel.border_color = WOOD_DARK
	panel.set_border_width_all(0)
	panel.border_width_bottom = 4
	panel.content_margin_left = 20
	panel.content_margin_right = 20
	panel.content_margin_top = 12
	panel.content_margin_bottom = 12
	t.set_stylebox("panel", "PanelContainer", panel)

	var edge := UiTheme.color("card_edge")
	t.set_stylebox("normal", "Button", _button_box(CREAM, edge))
	t.set_stylebox("hover", "Button", _button_box(CREAM.lightened(0.3), edge))
	t.set_stylebox("pressed", "Button", _button_box(SUN, SUN.darkened(0.25), true))
	t.set_stylebox("hover_pressed", "Button", _button_box(SUN, SUN.darkened(0.25), true))
	t.set_stylebox("disabled", "Button", _button_box(LOCKED, edge))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(state, "Button", INK)
	t.set_color("font_disabled_color", "Button", INK.lightened(0.45))

	t.set_color("font_color", "Label", CREAM)

	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = WOOD_DARK
	bar_bg.set_corner_radius_all(11)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color("#7ccf5a")
	bar_fill.set_corner_radius_all(11)
	t.set_stylebox("background", "ProgressBar", bar_bg)
	t.set_stylebox("fill", "ProgressBar", bar_fill)
	_theme_fields(t, bar_fill)
	return t


## Text boxes and sliders on the kit: a cream field with a wooden edge, a wooden groove with a green fill and
## a sun-yellow knob (the stock grey ones looked borrowed).
func _theme_fields(t: Theme, fill: StyleBoxFlat) -> void:
	for state in ["normal", "focus", "read_only"]:
		var field := _button_box(Color.WHITE.lerp(CREAM, 0.6) if state != "focus" else Color.WHITE, WOOD_DARK)
		field.content_margin_left = 12
		field.content_margin_right = 12
		t.set_stylebox(state, "LineEdit", field)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", INK.lightened(0.5))
	t.set_color("caret_color", "LineEdit", INK)
	var groove := StyleBoxFlat.new()
	groove.bg_color = WOOD_DARK
	groove.set_corner_radius_all(int(UiTheme.size("slider_groove") / 2.0))
	groove.content_margin_top = UiTheme.size("slider_groove") / 2.0
	groove.content_margin_bottom = UiTheme.size("slider_groove") / 2.0
	var filled := fill.duplicate() as StyleBoxFlat
	filled.content_margin_top = groove.content_margin_top
	filled.content_margin_bottom = groove.content_margin_bottom
	var slider := "HSlider"   # not-ui
	t.set_stylebox("slider", slider, groove)
	t.set_stylebox("grabber_area", slider, filled)
	t.set_stylebox("grabber_area_highlight", slider, filled)
	var knob := UiIcon.knob(int(UiTheme.size("slider_knob")), SUN, WOOD_DARK)
	t.set_icon("grabber", slider, knob)
	t.set_icon("grabber_highlight", slider, knob)


## A panel button (the modern look, as the cards): a flat pill with a thin edge, no lip or shadow; chosen (a
## toggle that is on) it takes the fill it is given. Its padding hugs its words: buttons are as big as they say.
func _button_box(fill: Color, border: Color, _down := false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(maxi(1, int(UiTheme.size("button_border") * BUTTON_EDGE)))
	sb.set_corner_radius_all(int(UiTheme.size("panel_button_height")))   # (a pill: rounder than it is high)
	sb.anti_aliasing_size = 1.2
	sb.content_margin_left = UiTheme.size("button_pad")
	sb.content_margin_right = UiTheme.size("button_pad")
	sb.content_margin_top = UiTheme.size("button_pad") * 0.35
	sb.content_margin_bottom = UiTheme.size("button_pad") * 0.35
	return sb
