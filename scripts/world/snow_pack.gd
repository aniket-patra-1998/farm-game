class_name SnowPack
extends RefCounted
## The lying snow's life day to day (claude.ai project `claude/snow-complete-design-2026-12-15.md`; owner, 15 Dec:
## snow fully thought through, all its parts and how they meet, before rain). One warmth decides it all: above 0
## the snow melts, below 0 water freezes. Its levels, each 0..1, are worked out over the last `pack.history_hours`
## from the time alone (data/weather.json `warmth`, `pack`), always from the same start, so they are the same on
## every phone, after any path through time, and right after time away:
##  melt     how wet and soft the lying snow is now (the warm hours of a sunny day)
##  keep     the share of the season's snow still lying, after the warm afternoons since it last fell
##  water    melt water running to the eaves and dripping (the water system's snow source)
##  icicles  how far the icicles have grown: melt water frozen on cold nights after warm days
##  frost    the glaze of a clear night below 0, burnt off by the morning
##  ice      on still water, by the day's mean warmth
## Numbers only: the parts that show them come one by one after this.

const LEVELS: Array[String] = ["melt", "keep", "water", "icicles", "frost", "ice"]   # not-ui
const MAX_STEPS := 4096           # warmths kept (one per step): far more than a history needs
const FULL_SNOW := 0.8           # a snowfall (Weather's "snow") that counts whole here, for warmth and new snow

static var _warmths := {}         # "<odds key>:<step>" -> [warmth, snowing, lit, clear, snowy season] of that step
static var _last := {}            # "<odds key>:<step>" -> the levels at that step's start (the last few)


## How warm it is at `unix_time` (0: freezing). `odds_key` the season's weather odds key ("": the farm's own).
static func warmth(unix_time: int, odds_key := "") -> float:
	var bias := DayCycle.device_bias_minutes()
	var key := odds_key if odds_key != "" else Season.odds_key(Season.at(unix_time, bias))
	var hour := DayCycle.local_hour(unix_time, bias)
	return warmth_for(key, hour, Weather.current(unix_time, key, hour))


## How warm an hour is in a season (by its odds key) under a weather `look` (Weather.current).
static func warmth_for(odds_key: String, hour: float, look: Dictionary) -> float:
	var w := WeatherEvents.data("warmth")
	var bases: Dictionary = w["base"]
	var base := float(bases.get(odds_key, bases["Summer"]))
	var clear := 1.0 - clampf(float(look.get("cover", 0.0)), 0.0, 1.0)
	var lit := 1.0 - DayCycle.darkness(hour)
	var out := base + _swing(hour) * float(w["swing"]) * (1.0 - float(w["cloud_damp"]) * (1.0 - clear)) \
		+ clear * (float(w["sun"]) * lit + float(w["clear_night"]) * (1.0 - lit))
	# (snow keeps it at freezing and rain brings a little warmth: eased by how hard each falls, so a block's edge is
	# smooth; a cold night's rain stays below 0, freezing rain)
	out = lerpf(out, minf(out, float(w["snowing_most"])), clampf(float(look.get("snow", 0.0)) / FULL_SNOW, 0.0, 1.0))
	return out + float(w["rain_warms"]) * clampf(float(look.get("rain", 0.0)) / SurfaceWeather.RAIN_FOR_FULL, 0.0, 1.0)


## The day's swing, -1 at the coldest hour to 1 at the warmest and back: a half cosine up, a longer one down.
static func _swing(hour: float) -> float:
	var w := WeatherEvents.data("warmth")
	var up := fposmod(float(w["warmest"]) - float(w["coldest"]), 24.0)
	var h := fposmod(hour - float(w["coldest"]), 24.0)
	if h <= up:
		return -cos(PI * h / up)
	return -cos(PI * (1.0 + (h - up) / (24.0 - up)))


## The levels at `unix_time` ({LEVELS}), eased from its step's start to the next's.
static func levels(unix_time: int, odds_key := "") -> Dictionary:
	var step := int(WeatherEvents.rule("pack", "step_minutes")) * 60
	var at := floori(unix_time / float(step))
	var into := (unix_time - at * step) / float(step)
	var a := _levels_at(at, odds_key)
	var b := _levels_at(at + 1, odds_key)
	var out := {}
	for k: String in LEVELS:
		out[k] = lerpf(float(a[k]), float(b[k]), into)
	return out


## The levels at the start of step `at` (worked out over the history before it, always from the same start).
static func _levels_at(at: int, odds_key: String) -> Dictionary:
	var p := WeatherEvents.data("pack")
	var step := int(p["step_minutes"]) * 60
	var id := "%s:%d" % [odds_key, at]
	if _last.has(id):
		return _last[id]
	var steps := int(float(p["history_hours"]) * 3600.0) / step
	var mean_steps := maxi(1, int(float(p["ice_hours"]) * 3600.0) / step)
	var hours := step / 3600.0
	var out := {"melt": 0.0, "keep": 1.0, "water": 0.0, "icicles": 0.0, "frost": 0.0, "ice": 0.0}
	var sum := 0.0
	for s in range(at - steps, at):
		var here := _at(s * step + step / 2, odds_key)   # (a step goes by its middle's weather, not its start's)
		var warm := float(here[0])
		var snowing := float(here[1])
		var lit := float(here[2])
		var clear := float(here[3])
		var lying := bool(here[4])
		var raining := float(here[5])
		# melt: toward warmth / melt_full while snow lies
		var target := clampf(warm / float(p["melt_full"]), 0.0, 1.0) if lying else 0.0
		out["melt"] = SurfaceWeather.ease_toward(float(out["melt"]), target, hours, float(p["melt_rise"]),
			float(p["melt_fall"]))
		var melt := float(out["melt"])
		# keep: lost to melt and washed off by rain, back with a fall
		out["keep"] = clampf(float(out["keep"]) - (melt * float(p["melt_loss"]) + raining * float(p["rain_loss"])) * hours
			+ snowing * float(p["refill"]) * hours, float(p["keep_least"]), 1.0)
		# water at the eaves: made by melt, dripping away; as it drips into the cold it freezes onto the icicles
		var water := float(out["water"]) + melt * float(p["water_make"]) * hours
		var freeze: Array = p["icicle_freeze"]
		var freezing := smoothstep(float(freeze[0]), float(freeze[1]), warm)
		var frozen := minf(water, water * freezing * float(p["icicle_grow"]) * hours * 4.0)
		out["icicles"] = minf(1.0, float(out["icicles"]) + frozen * float(p["icicle_grow"]))
		out["water"] = clampf(water - frozen - float(p["drain"]) * hours, 0.0, 1.0)
		var wear := float(out["icicles"]) * float(p["icicle_wear"]) * hours   # (they break and drip off over days)
		if warm > 0.0 and melt <= 0.0:   # (no snow melting to feed them: they go)
			wear += float(p["icicle_shrink"]) * hours
		out["icicles"] = maxf(0.0, float(out["icicles"]) - wear)
		# frost: a clear night below 0 forms it; day or warmth burns it off
		if warm < 0.0 and lit < 0.5:
			out["frost"] = minf(1.0, float(out["frost"]) + clear * float(p["frost_form"]) * hours)
		elif warm > 0.0 or lit >= 0.5:   # (it goes as the morning warms, faster in sun: not at first light)
			var burn: Array = p["frost_burn_from"]
			out["frost"] = maxf(0.0, float(out["frost"]) - (0.25 + clear) * float(p["frost_burn"]) * hours
				* smoothstep(float(burn[0]), float(burn[1]), warm))
		if s >= at - mean_steps:
			sum += warm
	var mean := sum / mean_steps
	out["ice"] = smoothstep(float(p["ice_from"]), float(p["ice_full"]), mean)
	if _last.size() > 8:   # (the steps around now: the rest are worked out again if ever asked)
		_last.clear()
	_last[id] = out
	return out


## [warmth, snowing 0..1, lit 0..1, clear 0..1, a season it snows in, raining 0..1] of the step
## starting at `unix_time` (kept: a step's never changes).
static func _at(unix_time: int, odds_key: String) -> Array:
	var bias := DayCycle.device_bias_minutes()
	var key := odds_key if odds_key != "" else Season.odds_key(Season.at(unix_time, bias))
	var id := "%s:%d" % [key, unix_time]
	if _warmths.has(id):
		return _warmths[id]
	var hour := DayCycle.local_hour(unix_time, bias)
	var look := Weather.current(unix_time, key, hour)
	var odds: Dictionary = (Balance.d("weather.odds") as Dictionary).get(key, {})
	var out := [warmth_for(key, hour, look), clampf(float(look.get("snow", 0.0)) / FULL_SNOW, 0.0, 1.0),
		1.0 - DayCycle.darkness(hour), 1.0 - clampf(float(look.get("cover", 0.0)), 0.0, 1.0),
		float(odds.get("snow", 0.0)) > 0.0, clampf(float(look.get("rain", 0.0)) / SurfaceWeather.RAIN_FOR_FULL, 0.0, 1.0)]
	if _warmths.size() >= MAX_STEPS:
		_warmths.clear()
	_warmths[id] = out
	return out
