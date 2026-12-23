class_name AnimalTrick
extends RefCounted
## One small trick for each family of animals (owner, 17 Dec: "simple but unique that immediately catches the eye and
## very easy to implement correctly"; 22 Dec: "unique animal specific animations when they are kept in housing"): a
## goat's leap with a twist, a horse rearing, a dog after its tail. A trick is data (data/animal_tricks.json): how
## long it takes and, for each thing it moves (a value of AnimalPose), what it is at which share of that time, eased
## between; `hops` are leaps, each [from, to, height], thrown and falling as a body does.

const PATH := "res://data/animal_tricks.json"

static var _tricks := {}


## The trick of `family` ({} when it has none).
static func of(family: String) -> Dictionary:
	if _tricks.is_empty():
		_tricks = DataFile.read(PATH)
	var all: Dictionary = _tricks["tricks"]
	return all.get((_tricks["as"] as Dictionary).get(family, family), {})


## One of `family`'s tricks, as `roll` (0..1) falls: its own, or one of the `more` it knows.
static func any_of(family: String, roll: float) -> Dictionary:
	var own := of(family)
	var all: Array = [own] + (own.get("more", []) as Array)
	return all[mini(int(roll * all.size()), all.size() - 1)]


## Whether `trick` takes its whole body round or over, so it needs room about it.
static func sweeps(trick: Dictionary) -> bool:
	var moves: Dictionary = trick.get("moves", {})
	return moves.has("spin") or moves.has("tumble")


## Puts `pose` at share `u` (0..1) of `trick`.
static func pose_at(trick: Dictionary, u: float, pose: AnimalPose) -> void:
	var moves: Dictionary = trick["moves"]
	for part: String in moves:
		pose.set(part, value(moves[part], u))
	var up := 0.0
	for hop: Array in trick.get("hops", []):
		var t := inverse_lerp(float(hop[0]), float(hop[1]), u)
		if t > 0.0 and t < 1.0:
			up = float(hop[2]) * 4.0 * t * (1.0 - t)
	pose.lift = up
	pose.in_trick = true


## `pose` as it was before any trick: what a trick moves that nothing else puts back.
static func clear(pose: AnimalPose) -> void:
	for part: String in ["crouch", "fore", "hind", "kick", "maw", "nose_up", "stretch", "howl", "upright", "lift", "spin", "rear", "tumble", "puff", "press"]:
		pose.set(part, 0.0)
	pose.in_trick = false


## What a track of [share, value] pairs is at share `u`, eased in and out between them.
static func value(track: Array, u: float) -> float:
	var last: Array = track[0]
	for next: Array in track:
		if u <= float(next[0]):
			var span := float(next[0]) - float(last[0])
			var along := smoothstep(0.0, 1.0, (u - float(last[0])) / span) if span > 0.0 else 1.0
			return lerpf(float(last[1]), float(next[1]), along)
		last = next
	return float(last[1])
