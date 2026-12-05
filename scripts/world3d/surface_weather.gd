class_name SurfaceWeather
extends Node
## What the weather leaves on the farm's surfaces. Rain wets everything (darker, glossier, puddles in the
## hollows) and wetness lingers after it stops. The shaders read global values, `wetness` and `snow_cover`
## (0..1), eased here toward what the weather asks, so a shower darkens the farm over half a minute: never a
## jump. `rain` (0..1) is how hard it rains this moment: the rings on every water (shaders/water3d.gdshader).
## Snow is the season's (owner, 5 Dec; data/weather.json `snow`): it builds up through early winter, lies all
## winter in patches (never over the whole farm: `snow_cover` is at most `snow.most`), and thaws early in the
## season after; a snowfall tops it up to the most at once, and it settles back to the season's depth after.

const WET_RISE := 1.0 / 30.0      # per second while it rains
const WET_FALL := 1.0 / 150.0     # and drying out afterwards
const SNOW_RISE := 1.0 / 60.0      # of the most snow, per second, while a snowfall tops it up
const DAY := 86400
const WINTER := "Winter"           # not-ui: the season snow builds up in
const SEASON_DAYS_MAX := 120       # how far back a season's start is looked for, in days
const RAIN_FOR_FULL := 0.7        # a rain level (Weather's "rain") that soaks everything
const SNOW_FOR_FULL := 0.7
const RAIN_EASE := 1.0 / 4.0       # how fast the rain on the water comes on and lets up, per second
const MIN_CHANGE := 0.002         # globals are only set when they moved this much

static var _pack_day := -1
static var _pack := 0.0

var wet := 0.0
var snow := 0.0
var rain := 0.0                   # how hard it rains now, 0..1 (the rings on every water)
var _sent_wet := -1.0
var _sent_snow := -1.0
var _sent_rain := -1.0
var _started := false


func _process(delta: float) -> void:
	advance(Game.weather(), delta)


## Eases wetness and snow toward `weather` (the Weather dictionary) over `delta` seconds, and tells the shaders.
func advance(weather: Dictionary, delta: float) -> void:
	wet = ease_toward(wet, minf(float(weather.get("rain", 0.0)) / RAIN_FOR_FULL, 1.0), delta, WET_RISE, WET_FALL)
	var most := float(WeatherEvents.rule("snow", "most"))
	var pack := snow_pack(Game.now())
	var falling := minf(float(weather.get("snow", 0.0)) / SNOW_FOR_FULL, 1.0) * most
	if not _started:   # the farm opens on the snow that lies, not on a bare farm that whitens
		_started = true
		snow = pack
	var settle := float(WeatherEvents.rule("snow", "settle_per_minute")) / 60.0
	snow = ease_toward(snow, maxf(pack, falling), delta, SNOW_RISE * most, settle)
	if absf(wet - _sent_wet) > MIN_CHANGE:
		_sent_wet = wet
		ShaderGlobals.set_value(&"wetness", wet)
	if absf(snow - _sent_snow) > MIN_CHANGE:
		_sent_snow = snow
		ShaderGlobals.set_value(&"snow_cover", snow)
	rain = ease_toward(rain, minf(float(weather.get("rain", 0.0)) / RAIN_FOR_FULL, 1.0), delta, RAIN_EASE, RAIN_EASE)
	if absf(rain - _sent_rain) > MIN_CHANGE:
		_sent_rain = rain
		ShaderGlobals.set_value(&"rain", rain)


## `current` moved toward `target` at `rise` per second going up, `fall` going down.
static func ease_toward(current: float, target: float, delta: float, rise: float, fall: float) -> float:
	if target > current:
		return minf(current + rise * delta, target)
	return maxf(current - fall * delta, target)


## How much snow lies on the open ground at `unix_time` by the season alone (0..`snow.most`): nothing outside
## winter, building up over `build_days` of a winter whose weather has snow, thawing over `thaw_days` of the
## season after. Pure (a function of the date and the region), and worked out once a day.
static func snow_pack(unix_time: int) -> float:
	var day := unix_time / DAY
	if day == _pack_day:
		return _pack
	_pack_day = day
	_pack = 0.0
	if not Season.enabled() or not snowy_winter():
		return _pack
	var most := float(WeatherEvents.rule("snow", "most"))
	var bias := DayCycle.device_bias_minutes()
	var season := Season.at(unix_time, bias)
	var into := season_days(unix_time, bias)
	if season == WINTER:
		_pack = most * smoothstep(0.0, float(WeatherEvents.rule("snow", "build_days")), float(into))
	elif Season.at(unix_time - (into + 1) * DAY, bias) == WINTER:
		_pack = most * (1.0 - smoothstep(0.0, float(WeatherEvents.rule("snow", "thaw_days")), float(into)))
	return _pack


## Whether this region's winter has snow in its weather odds (an Indian winter has none).
static func snowy_winter() -> bool:
	var odds: Dictionary = (Balance.d("weather.odds") as Dictionary).get(Season.odds_key(WINTER), {})
	return float(odds.get("snow", 0.0)) > 0.0


## How many whole days the season at `unix_time` has run.
static func season_days(unix_time: int, bias: int) -> int:
	var season := Season.at(unix_time, bias)
	for d in SEASON_DAYS_MAX:
		if Season.at(unix_time - (d + 1) * DAY, bias) != season:
			return d
	return SEASON_DAYS_MAX


## Forgets the day's snow (a test that moves the clock or the region).
static func forget_pack() -> void:
	_pack_day = -1
