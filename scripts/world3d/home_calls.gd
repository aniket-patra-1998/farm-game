class_name HomeCalls
extends RefCounted
## A home is heard (owner, 24 Dec: "I hope some sounds will be used for the housing too"): tapped, one of the animals
## that live in it calls; and now and then, while its yard is in view by day and dry, one calls by itself, softer,
## the farm at most once each `call_gap` seconds (Animal3D.call_out, shared with the ready animals' calls). Who calls
## goes by how many of a kind live there, so a Zoo's big cats are heard seldom. How often and how soft: the `life`
## of data/animal_rigs.json (home_call_min, home_call_max, home_call_db). Run by the yard (BuildingFill).

const RAINING := 0.05   # rain or snow over this: they are in, and quiet

var _uid := 0
var _rng := RandomNumberGenerator.new()
var _in := 0.0   # seconds to its next call


static func of(uid: int) -> HomeCalls:
	var c := HomeCalls.new()
	c._uid = uid
	c._rng.seed = uid * 13 + 5
	c._in = c._between()
	return c


## Each frame of the yard: `seen` it is in view, near enough to tell.
func step(delta: float, seen: bool) -> void:
	if not seen:
		return
	_in -= delta
	if _in > 0.0:
		return
	_in = _between()
	var id := caller(Game.object_by_uid(_uid), _rng.randf())
	if id != "" and not asleep():
		Animal3D.call_out(id, AnimalRig.life("home_call_db", -7.0))


## The home `o` was tapped: one of its animals calls (not at night, when they sleep).
static func tapped(o: Dictionary) -> void:
	var id := caller(o, randf())
	if id != "" and not AnimalBehaviour.night:
		var rig := AnimalRig.of(Game.item_data(id))
		Sound.voice(rig.family, rig.young, id)


## Which of the animals inside `o` calls, by `at` (0..1) along all of them that have a call; "" when none has.
static func caller(o: Dictionary, at: float) -> String:
	var who: Array[String] = []
	var inside: Dictionary = o.get("inside", {})
	for id: String in inside:
		if int(inside[id]) > 0 and Sound.has_voice(str(Game.item_data(id).get("family", "")), id):
			for k in int(inside[id]):
				who.append(id)
	return who[mini(int(at * who.size()), who.size() - 1)] if not who.is_empty() else ""


static func asleep() -> bool:
	var w := Game.weather()
	return AnimalBehaviour.night or float(w.get("rain", 0.0)) > RAINING or float(w.get("snow", 0.0)) > RAINING


func _between() -> float:
	return _rng.randf_range(AnimalRig.life("home_call_min", 20.0), AnimalRig.life("home_call_max", 70.0))
