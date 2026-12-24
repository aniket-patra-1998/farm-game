class_name CropClock
extends Node
## The farm's growing clock, and what a plot's crop looks like by it. The clock is the `crop_clock` shader global
## (seconds since the farm opened), set here every frame: what grows on its own reads it (a tree's ripening fruit,
## Objects3D.ripen). A crop has four looks (PaintedCrops): seeds under the soil, sprouts, part grown, ripe; then
## withered.

const SPROUT_FROM := 0.2    # of the growing time: the seeds have sprouted
const YOUNG_FROM := 0.45    # and the sprouts are young plants, until the crop is ripe

## The clock's zero (Game.now seconds): what a time is counted from for the `crop_clock` shader global.
static var clock_base := 0.0

var _base := 0.0


func _ready() -> void:
	_base = floorf(now())
	clock_base = _base


func _process(_delta: float) -> void:
	RenderingServer.global_shader_parameter_set(&"crop_clock", now() - _base)  # every frame: see ShaderGlobals


## The game's time as a float (whole seconds are too coarse for a fruit to swell by).
static func now() -> float:
	return Game.clock.now_f() + Game.debug_time_offset


## The look of plot `i`'s crop: "seeds", "sprout", "young", "ripe" or "withered"; "" for none.
static func stage_of(i: int) -> String:
	return str(stage_and_next(i)[0])


## When plot `i`'s crop next changes look on its own (Game.now), or -1: a growing crop's next look, a ripe one's
## withering.
static func next_change(i: int) -> int:
	return int(stage_and_next(i)[1])


## Both at once, worked out together: a field's redraw asks them of every crop in it (24 Dec: asked apart, each worked
## out when the crop ripens and withers again, 9 ms of a harvest's longest frame).
static func stage_and_next(i: int) -> Array:
	var plot: Dictionary = Game.plots[i]
	if plot.get("state") != "planted":
		return ["", -1]
	var crop: Dictionary = Game.crops[plot["crop"]]
	var planted := int(plot["planted_at"])
	var ripe := planted + int(crop["grow_seconds"])
	var at := Game.now()
	if at < ripe:
		var grow := float(crop["grow_seconds"])
		var grown := (at - planted) / grow
		if grown < SPROUT_FROM:
			return ["seeds", planted + ceili(SPROUT_FROM * grow)]
		return ["sprout", planted + ceili(YOUNG_FROM * grow)] if grown < YOUNG_FROM else ["young", ripe]
	var withers := Game.field.withers_at(i, ripe, crop)
	return ["ripe", withers] if at < withers else ["withered", -1]


## How far a crop is mastered, 0..1 (its stars of all it can earn): its plots take a golden cast in the field.
static func mastered(crop_id: String) -> float:
	var most := Game.mastery.thresholds(crop_id).size()
	return float(Game.mastery.stars(crop_id)) / most if most > 0 else 0.0


## Every plot of the farm, by index.
static func all_plots() -> Array:
	var out := []
	var n := Game.farm_size
	for r in n:
		for c in n:
			out.append(Game.index_of(r, c))
	return out
