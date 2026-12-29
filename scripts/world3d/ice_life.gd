class_name IceLife
extends StageLife
## The animals of the Winter Habitat (owner, 25 Dec; claude/polar-home-design-2026-12-25): StageLife's shows on the
## snow, the ice and in the water. Here is that ground: the floes that give under them, the shore, the snow.

const SNOW := 0.07           # how high the snow lies where they walk
const SHORE := 0.055         # ..and at the lake's edge
const FLOE_TOP := 0.08       # a floe's top over its foot
const FLOE_BACK := 24.0      # a floe on the water: how hard it comes back level, and how soon it is still..
const FLOE_CALMS := 2.0
const TILT_BACK := 11.0      # ..and the same of its tilt
const TILT_CALMS := 1.4
const FLOE_SINKS := 0.16     # how far one's weight presses it down, and tips it
const FLOE_TIPS := 2.6
const FLOE_BOB := 0.004
const STEP_MOST := 0.034     # seconds a floe is moved on by at once

var _floes: Array[Dictionary] = []   # {"node", "at", "r", "y", "vy", "tilt", "vt"}


func _set_stage(model: Node3D) -> void:
	for part: Node3D in model.find_children(IceKit.FLOE + "_*", "Node3D", true, false):   # not-ui (a node class)
		var words := String(part.name).split("_")
		_floes.append({"node": part, "at": part.position, "r": int(words[2]) / 100.0, "y": 0.0, "vy": 0.0,
			"tilt": Vector2.ZERO, "vt": Vector2.ZERO, "number": int(words[1])})
	_floes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["number"] < b["number"])


## (on the snow)
func ground() -> float:
	return SNOW


func _family() -> String:
	return "polar"


## Where `p` ([x, z]) is: on a floe, in the lake, at its edge or on the snow.
func place(p: Array) -> Vector3:
	var at := Vector3(float(p[0]), SNOW, float(p[1]))
	var floe := footing_at(at)
	if floe >= 0:
		at.y = footing_top(floe, at)
		return at
	var lake := ZooKit.of(_yard.spec(), "ice_lake")
	var off := Vector2((at.x - float(lake["at"][0])) / float(lake["rx"]),
		(at.z - float(lake["at"][1])) / float(lake["rz"]))
	at.y = StageActor.WATER if off.length() < 0.93 else (SHORE if off.length() < 1.2 else SNOW)
	return at


## The floe under `at`, -1 for none.
func footing_at(at: Vector3) -> int:
	for k in _floes.size():
		if Vector2(at.x - _floes[k]["at"].x, at.z - _floes[k]["at"].z).length() < float(_floes[k]["r"]):
			return k
	return -1


## How high floe `k`'s top is at `at`.
func footing_top(k: int, at: Vector3) -> float:
	var f := _floes[k]
	return f["at"].y + FLOE_TOP + f["y"] + (at.x - f["at"].x) * f["tilt"].x - (at.z - f["at"].z) * f["tilt"].y


func footing_tilt(k: int) -> Vector2:
	return _floes[k]["tilt"] if k >= 0 else Vector2.ZERO


## One lands on floe `k`, or springs off it, at `at`: it dips and tips, and the water round it rings.
func press_footing(k: int, at: Vector3, hard: float) -> void:
	var f := _floes[k]
	f["vy"] -= hard
	f["vt"] += Vector2(f["at"].x - at.x, at.z - f["at"].z) * hard * 9.0
	ring(f["at"], float(f["r"]) * 1.7, float(f["r"]) * 3.4, 1.5)


func _move_ground(delta: float) -> void:
	var press: Array[float] = []
	var tip: Array[Vector2] = []
	for k in _floes.size():
		press.append(0.0)
		tip.append(Vector2.ZERO)
	for show in _shows:
		for one: StageActor in show["actors"]:
			if one.footing >= 0 and not one.over:
				var f := _floes[one.footing]
				press[one.footing] += one.weight
				tip[one.footing] += Vector2(f["at"].x - one.at.x, one.at.z - f["at"].z) * one.weight
	var steps := maxi(ceili(delta / STEP_MOST), 1)
	var dt := delta / steps
	for k in _floes.size():
		var f := _floes[k]
		for s in steps:
			f["vy"] += (-FLOE_BACK * f["y"] - FLOE_CALMS * f["vy"] - press[k] * FLOE_SINKS / f["r"]) * dt
			f["y"] += f["vy"] * dt
			f["vt"] += (-TILT_BACK * f["tilt"] - TILT_CALMS * f["vt"] + tip[k] * FLOE_TIPS / f["r"]) * dt
			f["tilt"] += f["vt"] * dt
		if is_instance_valid(f["node"]):
			var node: Node3D = f["node"]
			node.position = f["at"] + Vector3(0, f["y"] + sin(_clock * 1.3 + f["at"].x * 5.0) * FLOE_BOB, 0)
			node.rotation = Vector3(f["tilt"].y, 0.0, f["tilt"].x)
