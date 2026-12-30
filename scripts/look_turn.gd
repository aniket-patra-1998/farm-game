class_name LookTurn
extends RefCounted
## The farm's look turning from one thing to another: a weather or a season picked by hand, an hour skipped, a clear
## spell or a held weather running out. The day's own changes are slow (Weather blends its blocks), but these used to
## jump in one frame, light, cloud, sun, snow and leaves together (owner, 30 Dec: "it's like an abrupt start"). Whoever
## makes such a change calls `start`; each thing that shows it asks `toward` for where it is on the way, from what it
## showed before to what it is now, all over the same `weather.turn_seconds` (what gathers on the ground, leaves, snow
## and wet, takes its own longer time: Autumn and SurfaceWeather). With no turn under way a thing is simply
## what it is.

var clock: Callable = Time.get_ticks_msec   # (a test turns its own)
var _at := -1                  # when it began (msec), -1: none
var _only := &""               # the one thing that turns, "": all
var _from := {}                # what each thing showed as it began, by name


## `only`: the one thing that turns ("Always daytime" the hour), the rest going its own pace; all of it when not given,
## and when all of it is on its way already.
func start(only := &"") -> void:
	_only = &"" if on() and _only == &"" else only
	_at = int(clock.call())
	_from.clear()


## Whether a turn is under way (of thing `key`, when given).
func on(key := &"") -> bool:
	return _at >= 0 and (key == &"" or _turns(key)) and share() < 1.0


func _turns(key: StringName) -> bool:
	return _only == &"" or _only == key


## How far the turn is, 0 to 1 (1: over, or none); it sets off and arrives gently.
func share() -> float:
	if _at < 0:
		return 1.0
	var u := smoothstep(0.0, 1.0, (int(clock.call()) - _at) / (1000.0 * Balance.f("weather.turn_seconds")))
	if u >= 1.0:
		_at = -1
		_from.clear()
	return u


## What thing `key` shows now on its way to `target`: `shown` is what it shows (kept as the turn's first asking finds
## it).
func toward(key: StringName, shown: float, target: float) -> float:
	var u := share()
	if u >= 1.0 or not _turns(key):
		return target
	if not _from.has(key):
		_from[key] = shown
	return lerpf(float(_from[key]), target, u)


## The same for a look of many numbers (a weather): each on its way; its words are the new one's at once.
func toward_all(key: StringName, shown: Dictionary, target: Dictionary) -> Dictionary:
	var u := share()
	if u >= 1.0 or shown.is_empty() or not _turns(key):
		return target
	if not _from.has(key):
		_from[key] = shown
	var was: Dictionary = _from[key]
	var out := target.duplicate()
	for k: String in target:
		if target[k] is float and was.get(k) is float:
			out[k] = lerpf(float(was[k]), float(target[k]), u)
	return out
