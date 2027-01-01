class_name HudTop
extends RefCounted
## The top of the screen (the owner's pick, 31 Dec): at the left the farmer's picture with the level round it
## (PlayerBadge; our own touch: FarmVille had an XP bar) and beside it the coins and the gems (a tap on one opens
## where more come from); the farm's name in the middle with the sky's sign on it (a tap says the season, the sky
## and what comes next). The counters' values are set by FarmHud.

signal sky_tapped   # the season and sky icons tapped: their words are shown (FarmHud)

const SKY_ICON := 1.9   # the sky's sign, as a share of the name's text size
## The sky's picture, by weather state (Weather.NAMES); a clear night shows the moon.
const WEATHER_ICONS := {"clear": "sun", "partly_cloudy": "sun_cloud", "cloudy": "cloud", "rain": "rain",
	"storm": "storm", "fog": "fog", "snow": "snow", "leaf_fall": "leaf_wind"}

var hud: FarmHud
var coins: PanelContainer
var gems: PanelContainer
var coins_label: Label
var gems_label: Label
var plaque: PanelContainer
var clock: Label   # the time (never shown: owner, 4 Dec, the phone shows it)
var weather_icon: UiIcon
var forecast: Label   # the forecast's words ("Rain at 4:00 pm: watered crops pay +10%"), read on a tap, never shown
var xp: PlayerBadge   # the farmer's picture, the level and how far to the next
var _forecast_dot: Label   # the dot on the sky icon while there is a forecast
var _forecast_key := ""   # the forecast last shown (its time, and the crops at risk)


func _init(owner: FarmHud) -> void:
	hud = owner


func build(root: Control) -> void:
	var margin := UiTheme.size("hud_margin")
	xp = PlayerBadge.new()
	xp.position = Vector2(margin, margin)
	xp.pressed.connect(func() -> void: hud.show_hub())
	root.add_child(xp)
	var money := HBoxContainer.new()
	money.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	money.position = Vector2(margin + xp.custom_minimum_size.x + UiTheme.size("hud_gap"), margin)
	root.add_child(money)
	coins = _counter("coin", "coin_bar_width", hud.show_market)
	coins_label = coins.get_meta("value_label")
	money.add_child(coins)
	gems = _counter("gem", "gem_bar_width", hud.show_gems)
	gems_label = gems.get_meta("value_label")
	money.add_child(gems)

	# The farm's name in the middle with the sky's sign on it: read at a glance, the words on a tap.
	var middle := VBoxContainer.new()
	middle.set_anchors_preset(Control.PRESET_CENTER_TOP)
	middle.grow_horizontal = Control.GROW_DIRECTION_BOTH
	middle.offset_top = margin
	middle.alignment = BoxContainer.ALIGNMENT_BEGIN
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(middle)
	plaque = UiKit.plaque(farm_name())
	_on_tap(plaque, sky_tapped.emit, true)
	middle.add_child(plaque)
	var label := plaque.get_meta("label") as Label
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	plaque.remove_child(label)
	plaque.add_child(row)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	weather_icon = UiIcon.make("sun", UiTheme.size("font_plaque") * SKY_ICON)
	weather_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weather_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(weather_icon)
	clock = Label.new()
	clock.visible = false   # (owner, 4 Dec: fewer numbers on screen; the phone shows the time)
	row.add_child(clock)
	# The forecast (our own touch): when rain is due or will stop, so a visit can be planned round it.
	forecast = Label.new()
	forecast.visible = false   # (never shown as a line: a dot on the name says there is one, a tap reads it)
	middle.add_child(forecast)
	_forecast_dot = UiKit.count_badge(middle_mark(plaque))
	_forecast_dot.text = "!"   # not-ui (a mark)
	(_forecast_dot.get_parent() as Control).visible = false


## A counter whose whole pill opens `where`.
func _counter(kind: String, width: String, where: Callable) -> PanelContainer:
	var pill := UiKit.meter(kind)
	pill.custom_minimum_size.x = UiTheme.size(width)
	_on_tap(pill, where)
	return pill


## `c` tapped (on the release, mouse only: one tap, one call; HudGoals) calls `what`; `heard` when that makes no sound
## of its own (a page that opens does).
static func _on_tap(c: Control, what: Callable, heard := false) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and not e.pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			if heard:
				Feedback.moment("tap")
			what.call())


## A plain layer over `pill` for its dot (a dot put in a pill itself would be laid out in its row).
static func middle_mark(pill: Control) -> Control:
	var layer := Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.draw.connect(func() -> void:
		layer.position = Vector2.ZERO
		layer.size = pill.size)
	var holder := Node2D.new()   # (a Node2D: the pill lays out only Controls)
	pill.add_child(holder)
	holder.add_child(layer)
	return layer


## How far down the badge reaches: the doors and the guided start's face stand under it.
static func below() -> float:
	return UiTheme.size("hud_margin") + UiTheme.size("player_badge") * (PlayerBadge.STAR_AT.y + PlayerBadge.STAR * 0.5) \
		+ UiTheme.size("row_gap")


## The forecast for what the sky does next (Game.forecast: {name, at, starts}; {} has none): rain to come says what
## it is worth, rain falling says when it stops. Owner, 4 Dec (fewer numbers on screen): not a line over the farm but
## a dot on the farm's name; a tap on it reads it (FarmHud._sky_tapped).
func show_forecast(next: Dictionary) -> void:
	# Ripe crops the weather will spoil come first: when, and how many (WeatherEffects; owner, 27 Nov).
	var risk: Dictionary = (Game.field.trouble()["risk"] as Dictionary)
	var key := "%d:%d:%d" % [int(next.get("at", -1)), int(risk.get("count", 0)), int(risk.get("at", 0))]
	if key == _forecast_key:
		return   # (asked every second; it changes every few hours, or when a crop at risk is picked)
	_forecast_key = key
	forecast.text = ""
	if not risk.is_empty():
		forecast.text = tr("FORECAST_SPOILS") % [int(risk["count"]),
			DayCycle.clock_text(DayCycle.local_hour(int(risk["at"]), DayCycle.device_bias_minutes()))]
	elif not next.is_empty():
		var at := DayCycle.clock_text(DayCycle.local_hour(int(next["at"]), DayCycle.device_bias_minutes()))
		if next["starts"]:
			forecast.text = tr("FORECAST_STARTS") % [tr(str(next["name"])), at,
				roundi(Balance.f("seasons.rain_bonus") * 100.0)]
		else:
			forecast.text = tr("FORECAST_ENDS") % [tr(str(next["name"])), at]
	(_forecast_dot.get_parent() as Control).visible = forecast.text != ""


## The farm's name as the player set it (Settings), or "My Farm".
static func farm_name() -> String:
	var own := Game.player.farm_name.strip_edges()
	return own if own != "" else TranslationServer.translate("MY_FARM")


## What hides with the interface (the eye toggle).
func hideable() -> Array[Control]:
	var out: Array[Control] = [coins.get_parent(), plaque.get_parent(), xp]
	return out


## Shows a new name on the plaque.
func show_name() -> void:
	(plaque.get_meta("label") as Label).text = farm_name()
