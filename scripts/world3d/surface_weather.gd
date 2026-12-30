class_name SurfaceWeather
extends Node
## What the weather leaves on the farm's surfaces. Rain wets everything (darker, glossier, puddles in the
## hollows) and wetness lingers after it stops. The shaders read global values, `wetness` and `snow_cover`
## (0..1), eased here toward what the weather asks, so a shower darkens the farm over half a minute: never a
## jump. `rain` (0..1) is how hard it rains this moment: the rings on every water (shaders/water3d.gdshader).
## Snow is the season's (owner, 5 Dec; data/weather.json `snow`): it builds up through early winter, lies all
## winter in patches (never over the whole farm: `snow_cover` is at most `snow.most`) but for what rain has washed
## off and warm sunny hours have melted since it last fell (SnowPack `keep`: owner, 27 Dec, "sunny but the ice is
## still there"), and thaws early in the season after; a snowfall tops it up to the most at once, and it settles
## back to the season's depth after.
## `ice` (0..1) is the ponds' and troughs' ice: it forms once deep winter's snow lies (`snow.ice_from` of the most)
## and goes with the thaw (shaders/water3d.gdshader; PondLife.frozen: the pond's birds sit out on the bank).

const WET_RISE := 1.0 / 30.0      # per second while it rains
const SNOW_RISE := 1.0 / 60.0      # of the most snow, per second, while a snowfall tops it up
const DAY := 86400
const LAST_SNOW := Vector2(0.15, 0.3)   # of the most: below the first none is shown, from the second all of it
const WINTER := "Winter"           # not-ui: the season snow builds up in
const SEASON_DAYS_MAX := 120       # how far back a season's start is looked for, in days
const ICE_EASE := 1.0 / 20.0       # how fast the ice forms and goes, per second (a day's change, not a jump)
const RAIN_FOR_FULL := 0.7        # a rain level (Weather's "rain") that soaks everything
const SNOW_FOR_FULL := 0.7
const RAIN_EASE := 1.0 / 4.0       # how fast the rain on the water comes on and lets up, per second
const MIN_CHANGE := 0.002         # globals are only set when they moved this much

static var _pack_day := -1
static var _pack := 0.0

var wet := 0.0
var snow := 0.0
var rain := 0.0                   # how hard it rains now, 0..1 (the rings on every water)
var flakes := 0.0                 # how hard it snows now, 0..1 (flakes landing on every water)
var ice := 0.0                    # the ponds' ice, 0..1 (deep winter)
var rainbow := 0.0                # the rainbow after a shower, 0..1 (our own touch; data/weather.json `rainbow`)
var _showered := false            # a real shower has fallen since the sky was last clear
var _bow_left := 0.0              # seconds the rainbow still shows
var _sent_bow := -1.0
var _bow_luck := RandomNumberGenerator.new()   # (its own: the game's shared one stays as seeded plays expect)
var _sent_wet := -1.0
var _sent_snow := -1.0
var _sent_rain := -1.0
var _sent_flakes := -1.0
var _sent_ice := -1.0
var _sent_autumn := -1.0
var _started := false
var _held := ""                   # the season held by hand when this last looked (Season.held)
var _by_hand := false             # a season or an hour was picked by hand: its snow comes and goes in a minute
var _keep := 1.0                  # the share of the season's snow that still lies (SnowPack)
var _keep_at := -1                # the second it was last asked for (-1: ask anew)


func _process(delta: float) -> void:
	advance(Game.weather(), delta)


## How much of the lying snow each surface keeps, for every shader (data/weather.json snow.budget): the one place.
static func apply_budget() -> void:
	var b: Dictionary = WeatherEvents.rule("snow", "budget")
	for k: String in ["ground", "around", "tops", "edge_fade"]:
		ShaderGlobals.set_value(StringName("snow_" + k), float(b[k]))


## Eases wetness and snow toward `weather` (the Weather dictionary) over `delta` seconds, and tells the shaders.
func advance(weather: Dictionary, delta: float) -> void:
	var turn := Game.look_turn
	if _held != Season.held:   # (another season by hand: it is all here at once, or over the look's turn)
		_held = Season.held
		forget_pack()
		_started = _started and turn.on()
		_by_hand = _started
		_keep_at = -1
	var turned := Autumn.turned(Game.now())
	if _started:   # (the trees turn one after another: the season's own change is by the day)
		var trees := 1.0 / float(WeatherEvents.rule("gather", "trees"))
		turned = ease_toward(maxf(_sent_autumn, 0.0), turned, delta, trees, trees)
	if absf(turned - _sent_autumn) > MIN_CHANGE:
		_sent_autumn = turned
		Autumn.tell_hues()
		ShaderGlobals.set_value(&"autumn", turned)
	var tried := Game.weather_tried()
	var tried_rate := 1.0 / float(WeatherEvents.rule("snow", "tried_seconds"))
	var dry := 1.0 / (60.0 * float(WeatherEvents.rule("rain", "dry_minutes")))   # (drying out: data, owner 15 Dec)
	wet = ease_toward(wet, minf(float(weather.get("rain", 0.0)) / RAIN_FOR_FULL, 1.0), delta, WET_RISE,
		tried_rate if tried else dry)
	var most := float(WeatherEvents.rule("snow", "most"))
	var pack := snow_pack(Game.now())
	if pack > 0.0:
		pack *= _kept(weather, tried_rate if tried else 0.0, delta)
	var falling := minf(float(weather.get("snow", 0.0)) / SNOW_FOR_FULL, 1.0) * most
	if not _started:   # the farm opens on the snow that lies, not on a bare farm that whitens
		_started = true
		apply_budget()
		snow = pack
		ice = ice_for(pack)
	var settle := float(WeatherEvents.rule("snow", "settle_per_minute")) / 60.0
	_by_hand = _by_hand or turn.on(&"snow")
	var lies := maxf(pack, falling)
	snow = ease_toward(snow, lies, delta, SNOW_RISE * most, most * tried_rate if tried or _by_hand else settle)
	_by_hand = _by_hand and (snow != lies or turn.on(&"snow"))
	if absf(wet - _sent_wet) > MIN_CHANGE:
		_sent_wet = wet
		ShaderGlobals.set_value(&"wetness", wet)
	ice = ease_toward(ice, ice_for(pack), delta, ICE_EASE, ICE_EASE)
	if absf(ice - _sent_ice) > MIN_CHANGE:
		_sent_ice = ice
		ShaderGlobals.set_value(&"water_ice", ice)
	var shown := shown_snow(snow, most)
	if absf(shown - _sent_snow) > MIN_CHANGE:
		_sent_snow = shown
		ShaderGlobals.set_value(&"snow_cover", shown)
	flakes = ease_toward(flakes, minf(float(weather.get("snow", 0.0)) / SNOW_FOR_FULL, 1.0), delta, RAIN_EASE, RAIN_EASE)
	if absf(flakes - _sent_flakes) > MIN_CHANGE:
		_sent_flakes = flakes
		ShaderGlobals.set_value(&"snowfall", flakes)
	rain = ease_toward(rain, minf(float(weather.get("rain", 0.0)) / RAIN_FOR_FULL, 1.0), delta, RAIN_EASE, RAIN_EASE)
	if absf(rain - _sent_rain) > MIN_CHANGE:
		_sent_rain = rain
		ShaderGlobals.set_value(&"rain", rain)
	_bow(float(weather.get("rain", 0.0)), delta)


## The share of the season's snow that still lies: by the real weather's last days (SnowPack), or, while a weather is
## tried by hand (`tried_rate` per second, else 0), what that one leaves: rain and a clear sky take it, snow brings
## it back.
func _kept(weather: Dictionary, tried_rate: float, delta: float) -> float:
	if tried_rate > 0.0:
		# (a look that says nothing of its clouds counts as overcast: only a sky known to be clear melts snow)
		var goes := float(weather.get("rain", 0.0)) > 0.0 or float(weather.get("cover", 1.0)) \
			<= float(WeatherEvents.rule("snow", "clear_cover"))
		var falls := float(weather.get("snow", 0.0)) > 0.0
		var to := 1.0 if falls else (0.0 if goes else _keep)
		_keep = ease_toward(_keep, to, delta, tried_rate, tried_rate)
		_keep_at = -1
	elif Game.now() != _keep_at:
		_keep_at = Game.now()
		_keep = float(SnowPack.levels(_keep_at)["keep"])
	return _keep


## A rainbow, now and then, when a real shower ends by day: it fades in, shows a while and fades out (the skies
## draw it from the `rainbow` global: every panel's live sky strip, SkyBand).
func _bow(raining: float, delta: float) -> void:
	if raining >= float(WeatherEvents.rule("rainbow", "after_rain")):
		_showered = true
		_bow_left = 0.0
	elif raining <= 0.0 and _showered:
		_showered = false
		var day := float(ShaderGlobals.value(&"dark")) < float(WeatherEvents.rule("rainbow", "day_until_dark"))
		if day and _bow_luck.randf() < float(WeatherEvents.rule("rainbow", "chance")):
			_bow_left = float(WeatherEvents.rule("rainbow", "seconds"))
	_bow_left = maxf(_bow_left - delta, 0.0)
	var pace := 1.0 / maxf(float(WeatherEvents.rule("rainbow", "fade")), 0.01)
	rainbow = ease_toward(rainbow, 1.0 if _bow_left > 0.0 else 0.0, delta, pace, pace)
	if absf(rainbow - _sent_bow) > MIN_CHANGE or (rainbow == 0.0 and _sent_bow > 0.0):
		_sent_bow = rainbow
		ShaderGlobals.set_value(&"rainbow", rainbow)


## The snow the farm shows of `lying`: the last of it goes altogether, as a few white grains on every roof read as
## faults in the picture and not as snow.
static func shown_snow(lying: float, most: float) -> float:
	return lying * smoothstep(LAST_SNOW.x, LAST_SNOW.y, lying / maxf(most, 0.001))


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


## The ice on still water (0..1) for the season's snow `pack`: none until it is `snow.ice_from` of the most.
static func ice_for(pack: float) -> float:
	if not bool(WeatherEvents.rule("snow", "freeze")):
		return 0.0   # (owner, 17 Dec: in the snow water stays water, flakes landing on it, not a white sheet)
	var most := float(WeatherEvents.rule("snow", "most"))
	var from := float(WeatherEvents.rule("snow", "ice_from"))
	return 1.0 if most > 0.0 and pack >= most * from else 0.0


## Whether this region's winter has snow in its weather odds.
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


## Forgets the day's snow, and how far the trees have turned (a test that moves the clock or the region).
static func forget_pack() -> void:
	Autumn.forget()
	_pack_day = -1
