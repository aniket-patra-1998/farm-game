class_name HudTop
extends RefCounted
## The top of the screen, FarmVille's way: the coin and cash bars at the left (their "+" opens the Market), the
## farm's name on a plaque in the middle with the season and the sky as icons and the time under it, and the XP
## bar with the level star at the right. Built from the kit (UiKit); the counters' values are set by FarmHud.

signal sky_tapped   # the season and sky icons tapped: their words are shown (FarmHud)

const SKY_ICON := 2.2   # the season and sky icons, as a share of the clock's text size
## The season's sign, by season (Season names): a flower, the sun, a leaf, a snowflake, rain drops.
const SEASON_ICONS := {"Spring": "flower", "Summer": "sun", "Autumn": "leaf", "Winter": "flake", "Monsoon": "drops"}
## The sky's picture, by weather state (Weather.NAMES); a clear night shows the moon.
const WEATHER_ICONS := {"clear": "sun", "partly_cloudy": "sun_cloud", "cloudy": "cloud", "rain": "rain",
	"storm": "storm", "fog": "fog", "snow": "snow", "leaf_fall": "leaf_wind"}

var hud: FarmHud
var coins: PanelContainer
var gems: PanelContainer
var coins_label: Label
var gems_label: Label
var plaque: PanelContainer
var clock: Label   # the time alone (the season and sky are the icons beside it)
var season_icon: UiIcon
var weather_icon: UiIcon
var forecast: Label   # the forecast's words ("Rain at 4:00 pm: watered crops pay +10%"), read on a tap, never shown
var xp: UiXpBar
var _forecast_dot: Label   # the dot on the sky icon while there is a forecast
var _forecast_key := ""   # the forecast last shown (its time, and the crops at risk)


func _init(owner: FarmHud) -> void:
	hud = owner


func build(root: Control) -> void:
	var margin := UiTheme.size("hud_margin")
	var money := HBoxContainer.new()
	money.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	money.position = Vector2(margin, margin)
	root.add_child(money)
	coins = UiKit.meter("coin", true)
	coins.custom_minimum_size.x = UiTheme.size("coin_bar_width")
	coins_label = coins.get_meta("value_label")
	(coins.get_meta("plus_button") as Button).pressed.connect(hud.show_market)
	money.add_child(coins)
	gems = UiKit.meter("gem", true)
	gems.custom_minimum_size.x = UiTheme.size("gem_bar_width")
	gems_label = gems.get_meta("value_label")
	(gems.get_meta("plus_button") as Button).pressed.connect(hud.show_gems)
	money.add_child(gems)

	# The farm's name in the middle, and the time of day under it.
	var middle := VBoxContainer.new()
	middle.set_anchors_preset(Control.PRESET_CENTER_TOP)
	middle.grow_horizontal = Control.GROW_DIRECTION_BOTH
	middle.offset_top = margin * 0.5
	middle.alignment = BoxContainer.ALIGNMENT_BEGIN
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_theme_constant_override("separation", 2)
	root.add_child(middle)
	plaque = UiKit.plaque(farm_name())
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(plaque)
	# The season and the sky as two icons and the time beside them: read at a glance, the words on a tap.
	var sky := HBoxContainer.new()
	sky.alignment = BoxContainer.ALIGNMENT_CENTER
	sky.add_theme_constant_override("separation", 4)
	sky.mouse_filter = Control.MOUSE_FILTER_STOP
	sky.gui_input.connect(func(e: InputEvent) -> void:   # (on the release, mouse only: one tap, one call; HudGoals)
		if e is InputEventMouseButton and not e.pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			sky_tapped.emit())
	middle.add_child(sky)
	var px := UiTheme.size("font_clock") * SKY_ICON
	season_icon = UiIcon.make("sun", px)
	weather_icon = UiIcon.make("sun", px)
	for icon: UiIcon in [season_icon, weather_icon]:
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sky.add_child(icon)
	clock = Label.new()
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clock.add_theme_font_size_override("font_size", UiTheme.text_px("font_clock"))
	clock.add_theme_color_override("font_color", UiTheme.color("hud_hint"))
	clock.add_theme_color_override("font_shadow_color", UiTheme.color("bar_text_shadow"))
	clock.add_theme_constant_override("shadow_offset_y", 1)
	sky.add_child(clock)
	clock.visible = false   # (owner, 4 Dec: fewer numbers on screen; the phone shows the time)
	# The forecast (our own touch): when rain is due or will stop, so a visit can be planned round it.
	forecast = Label.new()
	forecast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	forecast.add_theme_font_size_override("font_size", UiTheme.text_px("font_clock"))
	forecast.add_theme_color_override("font_color", UiTheme.color("hud_hint"))
	forecast.add_theme_color_override("font_shadow_color", UiTheme.color("bar_text_shadow"))
	forecast.add_theme_constant_override("shadow_offset_y", 1)
	forecast.visible = false   # (never shown as a line: a dot on the sky says there is one, a tap reads it)
	middle.add_child(forecast)
	_forecast_dot = UiKit.count_badge(weather_icon)
	_forecast_dot.text = "!"   # not-ui (a mark)
	(_forecast_dot.get_parent() as Control).visible = false

	xp = UiKit.xp_bar()
	xp.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	xp.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	xp.offset_right = -margin
	xp.offset_left = -margin - xp.custom_minimum_size.x
	xp.offset_top = margin * 0.5
	xp.offset_bottom = margin * 0.5 + xp.custom_minimum_size.y
	root.add_child(xp)


## The forecast for what the sky does next (Game.forecast: {name, at, starts}; {} has none): rain to come says what
## it is worth, rain falling says when it stops. Owner, 4 Dec (fewer numbers on screen): not a line over the farm but
## a dot on the sky icon; a tap on the sky reads it (FarmHud._sky_tapped).
func show_forecast(next: Dictionary) -> void:
	# Ripe crops the weather will spoil come first: when, and how many (WeatherEffects; owner, 27 Nov).
	var risk := Game.field.at_risk()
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
