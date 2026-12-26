class_name Weather
extends RefCounted
## The weather: one state per 3-hour block, picked from the date so it's the same every time you look,
## easing in and out at the edges of each block. Pure functions, so they're easy to test.
## Looks only for now (FarmVille had no weather); gameplay effects can hang off state() later.

const STATES := ["clear", "partly_cloudy", "cloudy", "rain", "storm", "fog", "snow", "leaf_fall"]
## From fair to foul: weather drifts along this line, so a clear spell clouds over, then rains, and clears again
## the same way, instead of jumping from sun to storm.
const ORDER := ["clear", "leaf_fall", "partly_cloudy", "cloudy", "rain", "snow", "storm"]
const FOGGY_BY := ["clear", "leaf_fall", "partly_cloudy", "cloudy"]   # fog forms out of these
# Display names, as keys in locale/strings.csv (shown with tr()).
const NAMES := {"clear": "WEATHER_SUNNY", "partly_cloudy": "WEATHER_PARTLY_CLOUDY", "cloudy": "WEATHER_CLOUDY",
	"rain": "WEATHER_RAIN", "storm": "WEATHER_STORM", "fog": "WEATHER_FOG", "snow": "WEATHER_SNOW",
	"leaf_fall": "WEATHER_LEAF_FALL"}
# What falls -> the spell it is part of.
const SPELL_OF := {"rain": "rain", "storm": "rain", "snow": "snow", "leaf_fall": "leaf_fall"}
const SPELL_MOST := 200         # blocks looked back for where a spell began (25 days: none is so long)
static var _spread: Dictionary = {}   # persistence -> sorted samples of the noise, to turn it into an even 0..1


## Seconds in one weather block.
static func block() -> int:
	return Balance.i("weather.block_seconds")


## The state for the block holding this time (hour = local hour, for the fog rule). A pure function of the time:
## a smooth noise over the blocks (so weather persists for `weather.correlation_blocks`), spread evenly over 0..1
## and read against the season's odds laid out from fair to foul, so each season's odds are the share of time
## each kind gets, and neighbouring blocks are alike. A long spell of snow or rain is broken up (`_broken`).
static func state_at(unix_time: int, season: String, hour: float) -> String:
	var length := block()
	var index := int(floor(unix_time / float(length)))
	var odds: Dictionary = (Balance.d("weather.odds") as Dictionary).get(
		season,
		(Balance.d("weather.odds") as Dictionary)["Summer"]
	)
	var pick := _broken(_pick(index, odds), index, odds)
	var fog := float(odds.get("fog", 0))
	var block_hour := fposmod(hour - (unix_time % length) / 3600.0, 24.0) # local hour when the block began
	var span := Balance.a("weather.fog_hours")
	var from := float(span[0])
	var until := float(span[1])
	if pick in FOGGY_BY and fog > 0.0 and block_hour >= from and block_hour < until:
		# Fog can only form in the morning, so it's likelier then by as much as the day is longer than the morning.
		var chance := fog / _total(odds) * 24.0 / maxf(until - from, 1.0)
		if _even(index / 2.0, 2.0, "fog") < chance:
			pick = "fog"
	return pick


static func _total(odds: Dictionary) -> float:
	var total := 0.0
	for s: String in odds:
		total += float(odds[s])
	return total


## What the noise makes of block `index` under a season's `odds`, fog aside.
static func _pick(index: int, odds: Dictionary) -> String:
	var corr := maxf(Balance.f("weather.correlation_blocks"), 1.0)
	var roll := _even(index / corr, corr, "sky") * (_total(odds) - float(odds.get("fog", 0)))
	for s: String in ORDER:
		roll -= float(odds.get(s, 0))
		if roll <= 0.0:
			return s
	return "clear"


## Block `index`'s `pick`, or the break in its spell: snow (or rain, storms with it) falls for at most `on` blocks on
## end, then holds off for `off`, and so on while the spell lasts (Balance weather.spells; owner, 27 Dec: "why does it
## always snow, can't it stop for some time?": one spell ran 48 hours on end, a monsoon's 84).
static func _broken(pick: String, index: int, odds: Dictionary) -> String:
	if not SPELL_OF.has(pick):
		return pick
	var spell: Dictionary = (Balance.d("weather.spells") as Dictionary)[SPELL_OF[pick]]
	var into := 0
	while into < SPELL_MOST and SPELL_OF.get(_pick(index - into - 1, odds), "") == SPELL_OF[pick]:
		into += 1
	return pick if into % (int(spell["on"]) + int(spell["off"])) < int(spell["on"]) else str(spell["between"])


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


## How much of its fall a weather has at a moment, 1 in a shower, 0 between two (data/weather.json `life.showers`): once
## in every `every` minutes it holds off for `rest` minutes (a range), at a time of its own, easing over `ease`. The
## same on every phone. A weather with no showers (a storm, a clear day) is always 1.
static func shower(state: String, unix_time: int) -> float:
	var rule: Dictionary = (WeatherEvents.data("life").get(state, {}) as Dictionary).get("showers", {})
	if rule.is_empty():
		return 1.0
	var every := float(rule["every"]) * 60.0
	var ease := float(rule["ease"]) * 60.0
	var turn := floori(unix_time / every)
	var into := unix_time - turn * every
	var span: Array = rule["rest"]
	var rest := lerpf(float(span[0]), float(span[1]), _hash01(turn, "rest:" + state)) * 60.0
	var from := lerpf(ease, every - rest - ease, _hash01(turn, "from:" + state))
	return smoothstep(0.0, ease, maxf(from - into, into - from - rest))


## A state's look as it is seen now: its own in a shower, the sky's between two showers.
static func _seen(state: String, unix_time: int, hour: float) -> Dictionary:
	var own := _lived(state, unix_time, hour)
	var falls := shower(state, unix_time)
	if falls >= 1.0:
		return own
	var between := look_of(str(WeatherEvents.data("life")[state]["showers"]["between"]))
	for k: String in own:
		own[k] = lerpf(float(between[k]), float(own[k]), falls)
	return own


## What each state does to the picture at full strength (data/weather.json `looks`: every key in every state).
static func look_of(state: String) -> Dictionary:
	return WeatherEvents.rule("looks", state)


## The look right now: the block's own look, blended at its edges straight into its neighbour's (rain into storm
## darkens, never brightening through clear between; until 15 Dec every block faded out to clear at its edges, so
## two rainy blocks cleared up for a moment between them). An override (the showcase, the debug button) is its
## look in full, with how hard it falls now (its day curve: the showcase's snow is light in the morning too).
## {state, name, cover, dim, desat, cool, rain, snow, leaves, fog, lightning, wind}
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
	# (A weather held by hand is that weather in full, with no pause: tests, the showcase, the debug button.)
	var mine := _seen(state, unix_time, hour) if override == "" else _lived(state, unix_time, hour)
	var theirs := _seen(other, unix_time, hour) if override == "" else mine
	# (`seen`: what the sky shows, for its picture, its name and its sounds; `state` is the spell it is, for the rules)
	var seen := state
	if override == "" and shower(state, unix_time) < 0.5:
		seen = str(WeatherEvents.data("life")[state]["showers"]["between"])
	var out := {"state": state, "seen": seen, "name": NAMES[seen]}
	for k: String in mine:
		out[k] = lerpf(float(theirs[k]), float(mine[k]), own)
	return out
