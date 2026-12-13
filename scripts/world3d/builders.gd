class_name Builders
extends RefCounted
## The heavy model builders, loaded by path the first time something is built from them, never named by the scripts
## the start compiles (docs/PERF_RUN.md, "The start"): naming a class compiles it, and everything it names, before
## the first screen. On the A05s the start spent 11 of its 34 s compiling ~2.8 MB of script (13 Dec); these are
## 460 KB of it that a farm drawn from kept models (ModelStore) never needs at all. A later load is the cached one.
## (A static function or constant is reached on the loaded script: `Builders.vehicle().build(...)`.)

const VEHICLE := "res://scripts/world3d/vehicle_model.gd"
const YOUNG := "res://scripts/world3d/young_model.gd"
const PRESTIGE := "res://scripts/world3d/prestige_model.gd"


## VehicleModel: a vehicle's model, its size, its moving parts' marks.
static func vehicle() -> GDScript:
	return load(VEHICLE)


## YoungModel: a young animal growing in a nursery.
static func young() -> GDScript:
	return load(YOUNG)


## PrestigeModel: the showpieces (castle, clock tower, balloon) and their ids.
static func prestige() -> GDScript:
	return load(PRESTIGE)
