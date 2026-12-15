class_name Weather
extends RefCounted
## The weather: one state per 3-hour block, picked from the date so it's the same every time you look,
## easing in and out at the edges of each block. Pure functions, so they're easy to test.
## Looks only for now (FarmVille had no weather); gameplay effects can hang off state() later.

const STATES := ["clear", "partly_cloudy", "cloudy", "rain", "storm", "fog", "snow"]
## From fair to foul: weather drifts along this line, so a clear spell clouds over, then rains, and clears again
## the same way, instead of jumping from sun to storm.
const ORDER := ["clear", "partly_cloudy", "cloudy", "rain", "snow", "storm"]
const FOGGY_BY := ["clear", "partly_cloudy", "cloudy"]   # fog forms out of these
# Display names, as keys in locale/strings.csv (shown with tr()).
const NAMES := {"clear": "WEATHER_SUNNY", "partly_cloudy": "WEATHER_PARTLY_CLOUDY", "cloudy": "WEATHER_CLOUDY",
	"rain": "WEATHER_RAIN", "storm": "WEATHER_STORM", "fog": "WEATHER_FOG", "snow": "WEATHER_SNOW"}
static var _spread: Dictionary = {}   # persistence -> sorted samples of the noise, to turn it into an even 0..1


## Seconds in one weather block.
static func block() -> int:
	return Balance.i("weather.block_seconds")


## The state for the block holding this time (hour = local hour, for the fog rule). A pure function of the time:
## a smooth noise over the blocks (so weather persists for `weather.correlation_blocks`), spread evenly over 0..1
## and read against the season's odds laid out from fair to foul, so each season's odds are the share of time
## each kind really gets, and neighbouring blocks are alike.
static func state_at(unix_time: int, season: String, hour: float) -> String:
	var length := block()
	var index := int(floor(unix_time / float(length)))
	var odds: Dictionary = (Balance.d("weather.odds") as Dictionary).get(
		season,
		(Balance.d("weather.odds") as Dictionary)["Summer"]
	)
	var corr := maxf(Balance.f("weather.correlation_blocks"), 1.0)
	var fog := float(odds.get("fog", 0))
	var total := 0.0
	for s: String in odds:
		total += float(odds[s])
	var rest := total - fog
	var pick := "clear"
	var roll := _even(index / corr, corr, "sky") * rest
	for s: String in ORDER:
		roll -= float(odds.get(s, 0))
		if roll <= 0.0:
			pick = s
			break
	var block_hour := fposmod(hour - (unix_time % length) / 3600.0, 24.0) # local hour when the block began
	var span := Balance.a("weather.fog_hours")
	var from := float(span[0])
	var until := float(span[1])
	if pick in FOGGY_BY and fog > 0.0 and block_hour >= from and block_hour < until:
		# Fog can only form in the morning, so it's likelier then by as much as the day is longer than the morning.
		var chance := fog / total * 24.0 / maxf(until - from, 1.0)
		if _even(index / 2.0, 2.0, "fog") < chance:
			pick = "fog"
	elif pick == "fog":
		pick = "partly_cloudy"
	return pick


## A smooth value in 0..1 along `x` (blocks over the persistence length), the same for the same salt and x.
static func _smooth(x: float, salt: String) -> float:
	var i := int(floor(x))
	var f := x - i
	f = f * f * (3.0 - 2.0 * f)
	return lerpf(_hash01(i, salt), _hash01(i + 1, salt), f)


static func _hash01(n: int, salt: String) -> float:
	# (a string hash alone moves only its low bits between neighbours: mixed here so each block is its own roll)
	var h := (hash(salt) + n * 2654435761) & 0xFFFFFFFF
	h = ((h ^ (h >> 16)) * 0x45d9f3b) & 0xFFFFFFFF
	h = ((h ^ (h >> 16)) * 0x45d9f3b) & 0xFFFFFFFF
	h = h ^ (h >> 16)
	return float(h & 0xFFFFFF) / 16777216.0


## `_smooth`, spread evenly over 0..1 (smoothing bunches values at the middle; ranking them against a long
## run of the same noise undoes that, so the odds come out as written).
static func _even(x: float, corr: float, salt: String) -> float:
	var key := "%s|%.2f" % [salt, corr]
	if not _spread.has(key):
		var samples := PackedFloat32Array()
		for k in 4096:
			samples.append(_smooth(k * 0.6180339 + 1000.0, "spread"))
		samples.sort()
		_spread[key] = samples
	var sorted: PackedFloat32Array = _spread[key]
	return float(sorted.bsearch(_smooth(x, salt))) / float(sorted.size())


## 0 to 1: how far into its block a time is, from either edge, over `weather.ease_seconds` (1: the block's own look).
static func strength_at(unix_time: int) -> float:
	var length := block()
	var into := unix_time % length
	return clampf(minf(into, length - into) / Balance.f("weather.ease_seconds"), 0.0, 1.0)


## How hard a weather is now, 0..1 (1 its peak; data/weather.json `life`; a weather with no life of its own is always
## at its peak): its day curve at `hour` times its breath, a slow wander of the time (the same on every phone).
static func intensity(state: String, unix_time: int, hour: float) -> float:
	var life: Dictionary = WeatherEvents.data("life").get(state, {})
	if life.is_empty():
		return 1.0
	var breath: Dictionary = life["breath"]
	var x := unix_time / (float(breath["minutes"]) * 60.0)
	var i := floori(x)
	var f := x - i
	var wander := lerpf(_hash01(i, "breath:" + state), _hash01(i + 1, "breath:" + state), f * f * (3.0 - 2.0 * f))
	return clampf(_day_curve(life["day"], hour) * (1.0 - float(breath["depth"]) * wander), 0.0, 1.0)


## A day curve's level at `hour`: its points [hour, level], eased from one to the next (flat at each point, so a
## point's level is the most or least around it).
static func _day_curve(points: Array, hour: float) -> float:
	var h := fposmod(hour, 24.0)
	for k in range(1, points.size()):
		var a: Array = points[k - 1]
		var b: Array = points[k]
		if h <= float(b[0]):
			var u := (h - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001)
			return lerpf(float(a[1]), float(b[1]), 0.5 - 0.5 * cos(PI * u))
	return float((points[points.size() - 1] as Array)[1])


## A state's look with how hard it falls now: the part its life `scales` (snow's snow, rain's rain) from its `light`
## `count` of the peak at intensity 0 to all of it at 1 (rain: drizzle at 0, rain at 1).
static func _lived(state: String, unix_time: int, hour: float) -> Dictionary:
	var look := look_of(state)
	if not WeatherEvents.data("life").has(state):
		return look
	var life: Dictionary = WeatherEvents.data("life")[state]
	var key := str(life["scales"])
	var out := look.duplicate()
	out[key] = float(look[key]) * lerpf(float((life["light"] as Dictionary)["count"]), 1.0,
		intensity(state, unix_time, hour))
	return out


## What each state does to the picture at full strength (data/weather.json `looks`: every key in every state).
static func look_of(state: String) -> Dictionary:
	return WeatherEvents.rule("looks", state)


## The look right now: the block's own look, blended at its edges straight into its neighbour's (rain into storm
## darkens, never brightening through clear between; until 15 Dec every block faded out to clear at its edges, so
## two rainy blocks cleared up for a moment between them). An override (the showcase, the debug button) is its
## look in full, with how hard it falls now (its day curve: the showcase's snow is light in the morning too).
## {state, name, cover, dim, desat, cool, rain, snow, fog, lightning, wind}
static func current(unix_time: int, season: String, hour: float, override := "") -> Dictionary:
	var state := override if override != "" else state_at(unix_time, season, hour)
	var other := state
	var own := 1.0
	if override == "":
		var length := block()
		var into := unix_time % length
		var ease := minf(Balance.f("weather.ease_seconds"), length / 2.0)
		if into < ease:   # (at the edge half each: the two blocks meet on the same look)
			other = state_at(unix_time - length, season, hour - length / 3600.0)
			own = 0.5 + 0.5 * into / ease
		elif length - into < ease:
			other = state_at(unix_time + length, season, hour + length / 3600.0)
			own = 0.5 + 0.5 * (length - into) / ease
	var mine := _lived(state, unix_time, hour)
	var theirs := _lived(other, unix_time, hour)
	var out := {"state": state, "name": NAMES[state]}
	for k: String in mine:
		out[k] = lerpf(float(theirs[k]), float(mine[k]), own)
	return out
